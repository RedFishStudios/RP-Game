#!/usr/bin/env node
// Pushes the repo's Luau source tree into the open Roblox Studio place (Edit DataModel) through the
// Studio MCP bridge. Mirrors Lync's mapping rules (see CLAUDE.md / tools/gen-sourcemap.js):
//   src/shared -> ReplicatedStorage.Shared
//   src/server -> ServerScriptService.Server        (init.luau with --@script makes it a Script)
//   src/client -> StarterPlayer.StarterPlayerScripts.Client (init.luau with --@localscript)
//
// It compares Adler-32 checksums of every script with what Studio has, sends only changed files,
// creates missing Folders/scripts, fixes class mismatches, and deletes stale scripts/folders under the
// three managed roots. Use it whenever Lync is not connected, and ALWAYS before starting a playtest.
//
// Usage:
//   node tools/sync-studio.js            # sync changed files
//   node tools/sync-studio.js --full     # resend every file
//   node tools/sync-studio.js --dry-run  # show what would change
//
// Never send HTTP requests to the Lync port (34873): Lync terminates its session on keyless requests.

"use strict";
const { execFileSync } = require("child_process");
const fs = require("fs");
const os = require("os");
const path = require("path");

const root = path.resolve(__dirname, "..");
const args = new Set(process.argv.slice(2));
const FULL = args.has("--full");
const DRY = args.has("--dry-run");
const BATCH_CHARS = Number(process.env.SYNC_BATCH_CHARS || 250000);

const ROOTS = [
	{ key: "Shared", dir: "src/shared", parentExpr: 'game:GetService("ReplicatedStorage")' },
	{ key: "Server", dir: "src/server", parentExpr: 'game:GetService("ServerScriptService")' },
	{ key: "Client", dir: "src/client", parentExpr: 'game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts")' },
];

const SCRIPT_EXT = /\.(luau|lua)$/;

function classFromDirectives(text) {
	for (const raw of text.split(/\r?\n/)) {
		const line = raw.trim();
		if (line === "") continue;
		if (!line.startsWith("--")) break;
		if (/^--@script(:client|:server|:legacy)?\b/.test(line)) return "Script";
		if (/^--@localscript\b/.test(line)) return "LocalScript";
	}
	return "ModuleScript";
}

function readSource(file) {
	return fs.readFileSync(file, "utf8").replace(/\r\n/g, "\n");
}

function jsonModuleSource(file) {
	const text = readSource(file);
	let level = 1;
	while (text.includes("]" + "=".repeat(level) + "]")) level++;
	const eq = "=".repeat(level);
	return `return game:GetService("HttpService"):JSONDecode([${eq}[${text}]${eq}])\n`;
}

// Returns a flat list of { path: [rootKey, ...names], className, source? }
function collect(rootKey, absDir) {
	const out = [];
	function walkDir(names, dir) {
		const entries = fs.readdirSync(dir).sort();
		const initName = entries.find((e) => e === "init.luau" || e === "init.lua");
		if (initName) {
			const src = readSource(path.join(dir, initName));
			out.push({ path: names, className: classFromDirectives(src), source: src, file: path.join(dir, initName) });
		} else {
			out.push({ path: names, className: "Folder" });
		}
		for (const entry of entries) {
			if (entry === initName) continue;
			const abs = path.join(dir, entry);
			const st = fs.statSync(abs);
			if (st.isDirectory()) {
				walkDir([...names, entry], abs);
			} else if (SCRIPT_EXT.test(entry)) {
				const src = readSource(abs);
				out.push({ path: [...names, entry.replace(SCRIPT_EXT, "")], className: classFromDirectives(src), source: src, file: abs });
			} else if (entry.endsWith(".json") && !/\.(meta|model|project)\.json$/.test(entry)) {
				out.push({ path: [...names, entry.replace(/\.json$/, "")], className: "ModuleScript", source: jsonModuleSource(abs), file: abs });
			}
		}
	}
	walkDir([rootKey], absDir);
	return out;
}

function adler32(str) {
	const bytes = Buffer.from(str, "utf8");
	let a = 1;
	let b = 0;
	for (let i = 0; i < bytes.length; i++) {
		a = (a + bytes[i]) % 65521;
		b = (b + a) % 65521;
	}
	return b * 65536 + a;
}

function longString(text) {
	let level = 1;
	while (text.includes("]" + "=".repeat(level) + "]")) level++;
	const eq = "=".repeat(level);
	return `[${eq}[${text}]${eq}]`;
}

const LUAU_HELPERS = `
local HttpService = game:GetService("HttpService")
local ROOT_PARENTS = {
${ROOTS.map((r) => `\t${r.key} = ${r.parentExpr},`).join("\n")}
}
local function adler(s)
	local a, b = 1, 0
	local n = #s
	local i = 1
	while i <= n do
		local j = math.min(i + 1999, n)
		local bytes = { string.byte(s, i, j) }
		for k = 1, #bytes do
			a = (a + bytes[k]) % 65521
			b = (b + a) % 65521
		end
		i = j + 1
	end
	return b * 65536 + a
end
local function isManaged(inst)
	return inst:IsA("LuaSourceContainer") or inst:IsA("Folder")
end
`;

function runLuau(code) {
	const tmp = path.join(os.tmpdir(), `sync-studio-${process.pid}-${Date.now()}.luau`);
	fs.writeFileSync(tmp, code);
	try {
		return execFileSync("node", [path.join(__dirname, "studio-mcp.js"), "luau", tmp, "Edit"], {
			encoding: "utf8",
			maxBuffer: 64 * 1024 * 1024,
		});
	} finally {
		fs.unlinkSync(tmp);
	}
}

function parseReturned(out) {
	const idx = out.lastIndexOf("=> ");
	if (idx < 0) throw new Error("Unexpected Studio output:\n" + out.slice(0, 2000));
	return out.slice(idx + 3).trim();
}

// Serialize concurrent syncs from parallel agents with an atomic lock directory.
const LOCK_DIR = path.join(root, "tools", ".sync-lock");
function acquireLock() {
	const deadline = Date.now() + 180000;
	for (;;) {
		try {
			fs.mkdirSync(LOCK_DIR);
			fs.writeFileSync(path.join(LOCK_DIR, "owner"), `${process.pid} ${new Date().toISOString()}`);
			return;
		} catch (e) {
			if (e.code !== "EEXIST") throw e;
			try {
				const age = Date.now() - fs.statSync(LOCK_DIR).mtimeMs;
				if (age > 5 * 60 * 1000) {
					fs.rmSync(LOCK_DIR, { recursive: true, force: true });
					continue;
				}
			} catch {}
			if (Date.now() > deadline) throw new Error("Timed out waiting for another sync-studio run (tools/.sync-lock)");
			execFileSync(process.execPath, ["-e", "setTimeout(()=>{}, 1000)"]);
		}
	}
}
function releaseLock() {
	try {
		fs.rmSync(LOCK_DIR, { recursive: true, force: true });
	} catch {}
}

function main() {
	const entries = [];
	for (const r of ROOTS) entries.push(...collect(r.key, path.join(root, r.dir)));

	// 1. Ask Studio for its current manifest under the managed roots (and remove duplicate siblings).
	const manifestCode =
		LUAU_HELPERS +
		`
local result = {}
local dupes = 0
for key, parent in ROOT_PARENTS do
	local rootInst = parent:FindFirstChild(key)
	if rootInst then
		local function visit(inst, prefix)
			local p = prefix .. "/" .. inst.Name
			local seen = {}
			for _, child in inst:GetChildren() do
				if isManaged(child) then
					if seen[child.Name] then
						child:Destroy()
						dupes += 1
					else
						seen[child.Name] = true
					end
				end
			end
			if isManaged(inst) then
				local entry = { class = inst.ClassName }
				if inst:IsA("LuaSourceContainer") then
					local src = (inst :: any).Source
					entry.len = #src
					entry.sum = adler(src)
				end
				result[p] = entry
			end
			for _, child in inst:GetChildren() do
				visit(child, p)
			end
		end
		visit(rootInst, "")
	end
end
return HttpService:JSONEncode(result)
`;
	const studio = JSON.parse(parseReturned(runLuau(manifestCode)));

	const expected = new Set();
	const toSend = [];
	for (const e of entries) {
		const key = "/" + e.path.join("/");
		expected.add(key);
		const have = studio[key];
		const classOk = have && have.class === e.className;
		const srcOk = e.source === undefined || (have && have.sum === adler32(e.source) && have.len === Buffer.byteLength(e.source, "utf8"));
		if (FULL || !classOk || !srcOk) toSend.push(e);
	}
	const stale = Object.keys(studio).filter((k) => !expected.has(k));

	console.log(`files: ${entries.filter((e) => e.source !== undefined).length}, to update: ${toSend.length}, stale to delete: ${stale.length}`);
	if (DRY) {
		toSend.slice(0, 50).forEach((e) => console.log("  update " + e.path.join(".") + " (" + e.className + ")"));
		stale.slice(0, 50).forEach((k) => console.log("  delete " + k));
		return;
	}

	// 2. Send updates in batches (parents first).
	toSend.sort((a, b) => a.path.length - b.path.length);
	let batch = [];
	let size = 0;
	let sent = 0;
	const flush = () => {
		if (batch.length === 0) return;
		const payload = JSON.stringify(batch.map((e) => ({ path: e.path, className: e.className, source: e.source })));
		const code =
			LUAU_HELPERS +
			`
local entries = HttpService:JSONDecode(${longString(payload)})
local count = 0
for _, e in entries do
	local parent = ROOT_PARENTS[e.path[1]]
	local inst = nil
	for i, name in e.path do
		local isLast = i == #e.path
		local existing = parent:FindFirstChild(name)
		local wantClass = if isLast then e.className else nil
		if existing and wantClass and existing.ClassName ~= wantClass then
			local replacement = Instance.new(wantClass)
			replacement.Name = name
			for _, c in existing:GetChildren() do
				c.Parent = replacement
			end
			existing:Destroy()
			replacement.Parent = parent
			existing = replacement
		end
		if not existing then
			existing = Instance.new(wantClass or "Folder")
			existing.Name = name
			existing.Parent = parent
		end
		inst = existing
		parent = existing
	end
	if e.source ~= nil and inst and inst:IsA("LuaSourceContainer") then
		(inst :: any).Source = e.source
	end
	count += 1
end
return "applied " .. count
`;
		const out = parseReturned(runLuau(code));
		sent += batch.length;
		process.stdout.write(`  ${out} (${sent}/${toSend.length})\n`);
		batch = [];
		size = 0;
	};
	for (const e of toSend) {
		const len = (e.source || "").length + 200;
		if (size + len > BATCH_CHARS && batch.length > 0) flush();
		batch.push(e);
		size += len;
	}
	flush();

	// 3. Delete stale managed instances (deepest first).
	if (stale.length > 0) {
		stale.sort((a, b) => b.split("/").length - a.split("/").length);
		const code =
			LUAU_HELPERS +
			`
local paths = HttpService:JSONDecode(${longString(JSON.stringify(stale))})
local removed = 0
for _, p in paths do
	local parts = string.split(string.sub(p, 2), "/")
	local inst = ROOT_PARENTS[parts[1]]
	for _, name in parts do
		inst = inst and inst:FindFirstChild(name)
	end
	if inst and isManaged(inst) then
		inst:Destroy()
		removed += 1
	end
end
return "removed " .. removed
`;
		console.log("  " + parseReturned(runLuau(code)));
	}
	console.log("sync complete");
}

try {
	acquireLock();
	main();
} catch (e) {
	console.error(e.message || e);
	process.exitCode = 1;
} finally {
	releaseLock();
}
