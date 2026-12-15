#!/usr/bin/env node
// Regenerates sourcemap.json from default.project.json using Lync's mapping rules.
//
// `lync serve` normally keeps sourcemap.json current. Use this when Lync is not running in this
// directory (for example in a fresh clone or a headless agent session) so that luau-lsp can resolve
// instance-path requires during `bash tools/check.sh`.
//
// Usage: node tools/gen-sourcemap.js [project.json] [out.json]
//
// Rules mirrored from Lync (see CLAUDE.md):
// - A directory becomes a Folder, unless it contains init.luau/init.lua, in which case the directory
//   itself is the script and the init file decides its class.
// - A .luau/.lua file becomes a ModuleScript, or a Script/LocalScript when its leading comment lines
//   contain --@script / --@localscript. "Name.spec.luau" keeps the ".spec" suffix in the instance name.
// - *.json data files (other than *.meta.json / *.model.json / *.project.json) become ModuleScripts.

"use strict";
const fs = require("fs");
const path = require("path");

const root = path.resolve(__dirname, "..");
const projectFile = process.argv[2] || "default.project.json";
const outFile = process.argv[3] || "sourcemap.json";

function rel(p) {
	return path.relative(root, p).split(path.sep).join("/");
}

function classFromDirectives(file) {
	let text;
	try {
		text = fs.readFileSync(file, "utf8");
	} catch {
		return "ModuleScript";
	}
	const lines = text.split(/\r?\n/);
	for (const raw of lines) {
		const line = raw.trim();
		if (line === "") continue;
		if (!line.startsWith("--")) break;
		if (/^--@script(:client)?\b/.test(line) || line === "--@script:server") return "Script";
		if (/^--@localscript\b/.test(line)) return "LocalScript";
	}
	return "ModuleScript";
}

const SCRIPT_EXT = /\.(luau|lua)$/;

function nodeForPath(name, absPath, extraFilePaths) {
	const stat = fs.statSync(absPath);
	if (stat.isFile()) {
		return {
			name,
			className: SCRIPT_EXT.test(absPath) ? classFromDirectives(absPath) : "ModuleScript",
			filePaths: [rel(absPath), ...extraFilePaths],
		};
	}
	const entries = fs.readdirSync(absPath).sort();
	const initName = entries.find((e) => e === "init.luau" || e === "init.lua");
	const node = {
		name,
		className: initName ? classFromDirectives(path.join(absPath, initName)) : "Folder",
		children: [],
		filePaths: initName ? [rel(path.join(absPath, initName)), ...extraFilePaths] : [rel(absPath), ...extraFilePaths],
	};
	for (const entry of entries) {
		if (entry === initName) continue;
		const childAbs = path.join(absPath, entry);
		const childStat = fs.statSync(childAbs);
		if (childStat.isDirectory()) {
			node.children.push(nodeForPath(entry, childAbs, []));
		} else if (SCRIPT_EXT.test(entry)) {
			node.children.push(nodeForPath(entry.replace(SCRIPT_EXT, ""), childAbs, []));
		} else if (entry.endsWith(".json") && !/\.(meta|model|project)\.json$/.test(entry)) {
			node.children.push({ name: entry.replace(/\.json$/, ""), className: "ModuleScript", filePaths: [rel(childAbs)] });
		}
	}
	return node;
}

function walkTree(name, tree, className) {
	if (tree.$path) {
		const node = nodeForPath(name, path.join(root, tree.$path), [projectFile]);
		if (tree.$className) node.className = tree.$className;
		return node;
	}
	const node = { name, className: tree.$className || className || "Folder", children: [], filePaths: [projectFile] };
	for (const key of Object.keys(tree)) {
		if (key.startsWith("$")) continue;
		node.children.push(walkTree(key, tree[key], key));
	}
	return node;
}

const project = JSON.parse(fs.readFileSync(path.join(root, projectFile), "utf8"));
const map = walkTree(project.name, project.tree, "DataModel");
map.className = "DataModel";
// Services keep their class name equal to their key, which walkTree already did.
// Write atomically (temp file + rename) because parallel agents may regenerate and read it concurrently.
const outPath = path.join(root, outFile);
const tmpPath = `${outPath}.${process.pid}.tmp`;
fs.writeFileSync(tmpPath, JSON.stringify(map, null, "\t") + "\n");
fs.renameSync(tmpPath, outPath);
console.log(`wrote ${outFile}`);
