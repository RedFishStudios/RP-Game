#!/usr/bin/env node
// Command-line bridge to Roblox Studio's built-in MCP server (StudioMCP.exe via %LOCALAPPDATA%\Roblox\mcp.bat).
// Lets scripts and agents drive Studio without a native MCP client.
//
// Usage:
//   node tools/studio-mcp.js list                         List open Studio instances
//   node tools/studio-mcp.js state                        Play state + available DataModels
//   node tools/studio-mcp.js luau <file.luau|-> [Edit|Server|Client]
//        Runs Luau (file or stdin). print()/warn() inside the code are captured and returned,
//        errors come back with a traceback, and the chunk's return value is shown after "=>".
//   node tools/studio-mcp.js play start|stop              Start or stop a playtest
//   node tools/studio-mcp.js console [--tail N] [--grep TEXT]
//   node tools/studio-mcp.js screenshot <out.png> [cx cy cz lx ly lz]
//   node tools/studio-mcp.js tree [Edit|Server|Client] [path] [maxDepth]
//   node tools/studio-mcp.js call <tool> <args.json|->    Any MCP tool; studio_id is filled in automatically
//   node tools/studio-mcp.js tools                        List MCP tool names
//
// Notes:
// - Only one Studio playtest exists at a time. Do not start/stop play while another process is testing.
// - Code run with `luau` executes at plugin/command-bar level. Requiring a game ModuleScript from it gives a
//   SEPARATE copy of the module (not the running game's state). Talk to the live game through the
//   ServerStorage.DevBridge / client DevBridge BindableFunctions instead (see docs/ARCHITECTURE.md).

"use strict";
const { spawn } = require("child_process");
const fs = require("fs");
const path = require("path");

const MCP_ARGS = ["/c", "%LOCALAPPDATA%\\Roblox\\mcp.bat"];
const TIMEOUT_MS = Number(process.env.STUDIO_MCP_TIMEOUT_MS || 180000);

function startServer() {
	const proc = spawn("cmd", MCP_ARGS, { stdio: ["pipe", "pipe", "pipe"], windowsHide: true });
	let buf = "";
	let nextId = 1;
	const pending = new Map();
	proc.stdout.on("data", (d) => {
		buf += d;
		let i;
		while ((i = buf.indexOf("\n")) >= 0) {
			const line = buf.slice(0, i).trim();
			buf = buf.slice(i + 1);
			if (!line) continue;
			let msg;
			try {
				msg = JSON.parse(line);
			} catch {
				continue;
			}
			if (msg.id !== undefined && pending.has(msg.id)) {
				const { resolve, reject } = pending.get(msg.id);
				pending.delete(msg.id);
				if (msg.error) reject(new Error(JSON.stringify(msg.error)));
				else resolve(msg.result);
			}
		}
	});
	let stderr = "";
	proc.stderr.on("data", (d) => (stderr += d));
	function request(method, params) {
		const id = nextId++;
		proc.stdin.write(JSON.stringify({ jsonrpc: "2.0", id, method, params }) + "\n");
		return new Promise((resolve, reject) => {
			pending.set(id, { resolve, reject });
			setTimeout(() => {
				if (pending.has(id)) {
					pending.delete(id);
					reject(new Error(`Timed out after ${TIMEOUT_MS}ms waiting for ${method}. stderr: ${stderr.slice(-500)}`));
				}
			}, TIMEOUT_MS);
		});
	}
	function notify(method, params) {
		proc.stdin.write(JSON.stringify({ jsonrpc: "2.0", method, params }) + "\n");
	}
	return { proc, request, notify };
}

function textOf(result) {
	if (!result || !Array.isArray(result.content)) return JSON.stringify(result);
	return result.content
		.filter((c) => c.type === "text")
		.map((c) => c.text)
		.join("\n");
}

async function main() {
	const [cmd, ...rest] = process.argv.slice(2);
	if (!cmd || cmd === "-h" || cmd === "--help") {
		console.log(fs.readFileSync(__filename, "utf8").split("\n").slice(1, 22).join("\n"));
		process.exit(0);
	}
	const server = startServer();
	const cleanup = () => {
		try {
			server.proc.kill();
		} catch {}
	};
	try {
		await server.request("initialize", {
			protocolVersion: "2025-06-18",
			capabilities: {},
			clientInfo: { name: "studio-mcp-cli", version: "1.0" },
		});
		server.notify("notifications/initialized", {});

		const call = (name, args) => server.request("tools/call", { name, arguments: args || {} });

		if (cmd === "tools") {
			const r = await server.request("tools/list", {});
			// `tools <name>` prints that tool's full description and input schema
			if (rest[0]) console.log(JSON.stringify(r.tools.filter((t) => t.name === rest[0]), null, 1));
			else console.log(r.tools.map((t) => t.name).join("\n"));
			return;
		}

		const studios = JSON.parse(textOf(await call("list_roblox_studios", {}))).studios || [];
		if (cmd === "list") {
			console.log(JSON.stringify(studios, null, 2));
			return;
		}
		if (studios.length === 0) throw new Error("No Roblox Studio instance is connected to MCP. Open Studio and enable the MCP server.");
		// Only ever target this project's place: other games are often open in Studio at the same time.
		// Matches "RP Game.rbxl" (local file) or a published place whose name contains "RP Game"/"RP-Game".
		const PLACE_NAME = /rp[ _-]?game/i;
		let preferred = process.env.STUDIO_ID;
		if (!preferred) {
			const match = studios.find((s) => s.name && PLACE_NAME.test(s.name));
			if (!match) {
				const names = studios.map((s) => `${s.id}  ${s.name || "(no place open)"}`).join("\n  ");
				throw new Error(`RP Game is not open in any connected Studio. Open "RP Game.rbxl", or set STUDIO_ID.\n  ${names}`);
			}
			preferred = match.id;
		}
		const withId = (args) => Object.assign({ studio_id: preferred }, args);

		switch (cmd) {
			case "state": {
				console.log(textOf(await call("get_studio_state", withId({}))));
				break;
			}
			case "luau": {
				const [file, dm = "Edit"] = rest;
				if (!file) throw new Error("luau needs a file path or - for stdin");
				let code = file === "-" ? fs.readFileSync(0, "utf8") : fs.readFileSync(file, "utf8");
				code = code
					.split(/\r?\n/)
					.filter((l) => !/^\s*--!/.test(l))
					.join("\n");
				const wrapped = [
					"local __buf = {}",
					"local function __fmt(...) local t = table.pack(...) for i = 1, t.n do t[i] = tostring(t[i]) end return table.concat(t, ' ') end",
					"local print = function(...) table.insert(__buf, __fmt(...)) end",
					"local warn = function(...) table.insert(__buf, 'WARN: ' .. __fmt(...)) end",
					"local __ok, __ret = xpcall(function()",
					code,
					"end, function(e) return 'ERROR: ' .. tostring(e) .. string.char(10) .. debug.traceback() end)",
					"local __out = table.concat(__buf, string.char(10))",
					"if not __ok then return __out .. string.char(10) .. tostring(__ret) end",
					"if __ret ~= nil then __out = __out .. string.char(10) .. '=> ' .. tostring(__ret) end",
					"return __out",
				].join("\n");
				const r = await call("execute_luau", withId({ code: wrapped, datamodel_type: dm }));
				const out = textOf(r);
				console.log(out);
				if (r.isError || /^ERROR: /m.test(out)) process.exitCode = 2;
				break;
			}
			case "play": {
				const which = rest[0];
				if (which !== "start" && which !== "stop") throw new Error("play start|stop");
				console.log(textOf(await call("start_stop_play", withId({ is_start: which === "start" }))));
				break;
			}
			case "console": {
				let out = textOf(await call("get_console_output", withId({})));
				const gi = rest.indexOf("--grep");
				if (gi >= 0) {
					const needle = (rest[gi + 1] || "").toLowerCase();
					out = out
						.split("\n")
						.filter((l) => l.toLowerCase().includes(needle))
						.join("\n");
				}
				const ti = rest.indexOf("--tail");
				if (ti >= 0) {
					const n = Number(rest[ti + 1] || 50);
					out = out.split("\n").slice(-n).join("\n");
				}
				console.log(out);
				break;
			}
			case "screenshot": {
				const [out, ...nums] = rest;
				if (!out) throw new Error("screenshot <out.png> [cx cy cz lx ly lz]");
				const args = { capture_id: "cli-" + process.pid };
				if (nums.length === 6) {
					const n = nums.map(Number);
					args.camera_position = n.slice(0, 3);
					args.look_at_position = n.slice(3, 6);
				}
				const r = await call("screen_capture", withId(args));
				const img = (r.content || []).find((c) => c.type === "image");
				if (!img) {
					console.log(textOf(r));
					process.exitCode = 2;
					break;
				}
				fs.mkdirSync(path.dirname(path.resolve(out)), { recursive: true });
				fs.writeFileSync(out, Buffer.from(img.data, "base64"));
				console.log("saved " + path.resolve(out) + " (" + (img.mimeType || "image") + ")");
				break;
			}
			case "tree": {
				const [dm = "Edit", p, depth] = rest;
				const args = { datamodel_type: dm };
				if (p) args.path = p;
				if (depth) args.max_depth = Number(depth);
				console.log(textOf(await call("search_game_tree", withId(args))));
				break;
			}
			case "call": {
				const [tool, argFile] = rest;
				if (!tool) throw new Error("call <tool> <args.json|->");
				let args = {};
				if (argFile) args = JSON.parse(argFile === "-" ? fs.readFileSync(0, "utf8") : fs.readFileSync(argFile, "utf8"));
				const r = await call(tool, withId(args));
				const imgs = (r.content || []).filter((c) => c.type === "image");
				console.log(textOf(r));
				if (imgs.length) console.log(`[${imgs.length} image result(s) omitted; use the screenshot command]`);
				if (r.isError) process.exitCode = 2;
				break;
			}
			default:
				throw new Error("Unknown command: " + cmd);
		}
	} finally {
		cleanup();
	}
}

main().then(
	() => process.exit(process.exitCode || 0),
	(e) => {
		console.error(e.message || e);
		process.exit(1);
	}
);
