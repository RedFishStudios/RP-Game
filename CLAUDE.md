# RP Game — Roblox game

Roblox experience built with AI. Code lives as files in this repo and is synced into Roblox Studio with **Lync**. Claude also controls Studio directly through the **Roblox Studio MCP server**.

- Place: local file only for now, **not published** (`placeId`/`experienceId` are `0` in `default.project.json`; fill them in after the first publish).
- GitHub: `RedFishStudios/RP-Game` (branch `main`, public repo).
- Folder layout: the repo is `Desktop/RP Game/RP-Game/`; the outer `Desktop/RP Game/` holds the working place `RP Game.rbxl` (not in git).
- Other Roblox games are often open in Studio at the same time (e.g. Animals VS Animals). **Always target the Studio whose place is `RP Game.rbxl`**: check `list_roblox_studios` and pick by name, never by position.

## Toolchain (Rokit, see `rokit.toml`)

Run `rokit install` after cloning. Tools: `lync` (sync), `luau-lsp` (types/sourcemap), `selene` (lint), `stylua` (format), `lune` (standalone Luau scripts). Node.js is used for the scripts in `tools/`.

```bash
lync serve                  # start syncing; then click Connect in the Lync plugin in Studio
bash tools/check.sh         # luau-lsp type check + selene + stylua --check
stylua src                  # format
node tools/gen-sourcemap.js # regenerate sourcemap.json when Lync isn't running
```

The Lync Studio plugin is installed at `%LOCALAPPDATA%/Roblox/Plugins/Lync.rbxm`. This project's Lync port is **34920** (each game uses its own port so several can serve at once).

`tools/check.sh` needs `tools/types/globalTypes.None.d.luau` (git-ignored). If missing:
`curl -sSfL -o tools/types/globalTypes.None.d.luau https://raw.githubusercontent.com/JohnnyMorganz/luau-lsp/main/scripts/globalTypes.None.d.luau`

## Lync project (`default.project.json`)

| Folder        | Synced to                                   |
|---------------|---------------------------------------------|
| `src/shared`  | `ReplicatedStorage.Shared`                  |
| `src/server`  | `ServerScriptService.Server`                |
| `src/client`  | `StarterPlayer.StarterPlayerScripts.Client` |

Lync differs from Rojo. **Do not use `.server.luau` / `.client.luau` suffixes** (Lync rejects them). Script type comes from a directive on the first lines of the file:

- no directive → `ModuleScript`
- `--@script` → server `Script` (legacy run context); `--@script:server` / `--@script:client` set RunContext
- `--@localscript` → `LocalScript`
- `--@disabled` → `Enabled = false`

Directives must come before any code (they may be mixed with `--!strict` lines). `init.luau` makes the folder itself the script. Instance properties use `*.meta.json`; models use `*.model.json`, `.rbxm`, `.rbxmx`. Project keys `experienceId` / `placeId` / `port` are required. Use `$clearOnSync`, not Rojo's `$ignoreUnknownInstances`.

**The world is built by code.** `src/server/World` generates the hub atrium and three copies each of the Front Desk (z 0), Kitchen (z −160) and Revenue Office (z −320) rooms into `Workspace.World` when the server starts (it deletes the default Baseplate/SpawnLocation). To preview it in Edit mode, build from a fresh clone of the World module over MCP (`require` caches modules in Edit mode). Design source of truth: `docs/GDD.md`; content tables live in `src/shared/Content`, and the pure, testable rules in `src/shared/FrontDeskRules.luau`, `KitchenRules.luau` and `RevenueRules.luau`.

**Server services.** `Jobs` registers each job (`FrontDesk`, `Kitchen`, `Revenue`); `Lobby` runs ready checks and the queue and calls a job's `start`. `Economy` (on `Store`) settles Gold with receipts, stamps and personal bests; `Records` keeps the leaderboards; `Shop` runs the cosmetics kiosk. `Debug` (Studio only) exposes `ServerStorage.RPGameDebug` (grant, settle, profile, save, forceFull).

**Saves in Studio.** The place is unpublished, so Studio uses an in-memory store by default. Set the `ServerScriptService` attribute `RPGame_StoreMode` to `"fail"` to simulate a DataStore outage, or `"datastore"` once the place is published.

**Source of truth:** scripts under `src/` are owned by the repo. Edit the files, not the synced copies in Studio (sync overwrites them). Things built in Studio (parts, terrain, hand-made UI) that aren't in the tree live only in the place file until exported to the repo.

## Roblox Studio MCP

Configured in `.mcp.json` as `Roblox_Studio`: `cmd /c %LOCALAPPDATA%\Roblox\mcp.bat`, which launches Studio's bundled `StudioMCP.exe`. Studio must be open with the MCP server enabled in its Assistant settings.

Before Roblox work, call `list_roblox_skills` / `get_best_practices` and prefer the engine systems they recommend.

Useful tools: `list_roblox_studios` (get `studio_id` first), `get_studio_state`, `execute_luau` (needs `studio_id` + `datamodel_type` Edit/Server/Client; return a value to see output, since `print` isn't returned), `search_game_tree`, `inspect_instance`, `script_read` / `script_grep`, `start_stop_play`, `get_console_output`, `screen_capture`, `save_place`, `insert_asset` / `search_asset`.

Use MCP for building/inspecting the world and playtesting; use repo files (via Lync) for code.

**CLI bridge (works without a native MCP client, e.g. for subagents):** `node tools/studio-mcp.js <command>`: `state`, `luau <file|-> [Edit|Server|Client]` (captures `print`/`warn`, returns errors with traceback and the chunk's return value), `play start|stop`, `console [--tail N] [--grep TEXT]`, `screenshot <out.png> [cx cy cz lx ly lz]`, `tree`, `call <tool> <args.json>`. It only targets a Studio whose place name matches "RP Game" (override with `STUDIO_ID`), and errors out rather than touching another game. Rules:

- **Sync before Studio work:** `node tools/sync-studio.js` pushes `src/` into the open place over MCP (checksums, only changed files, lock-protected, removes stale scripts). Lync may not be connected; always run this before a playtest or an Edit-mode check of new code.
- **Never send HTTP requests to the Lync port (34920).** Lync kills its session on keyless requests.
- Only **one** playtest exists at a time. Never start/stop play while another process may be testing.
- Code run through MCP has plugin/command-bar security. `require()` of a game ModuleScript from it returns a **separate copy**, not the running game's state.

## Git

Work on branches for features; commit and push only when asked. The user also uses GitHub Desktop on this repo, and `gh` is logged in as `RedFishStudios`.
