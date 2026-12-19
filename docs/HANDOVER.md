# Handover — AI-assisted game dev (as of 18 Dec 2026)

Start here in a new chat. Game premise: `docs/PREMISE.md`. `docs/project-notes.md` holds the full reasoning
(D1–D12, R-items); this file is the short version plus how to get going.

---

## 1. What this project is

- A 2D cyberpunk exploration action game in **Godot 4.7.2** (Resident Evil /
  Souls-style level design: key-and-shortcut gating, dense interconnected map).
- The real goal is **the workflow**: Kev directs, Claude builds. Proving the
  workflow matters more than whether this particular game is fun.
- Kev usually works **from his phone**.

## 2. Where everything lives

| Thing | Where |
|---|---|
| Code, assets, notes | **github.com/kevpearman/gamedevworkflow** (branch `main`) |
| Full decision log | `docs/project-notes.md` (repo; synced copy in the Project) |
| Home PC | **jeff**, Windows 11, always on (Plex box), repo at `C:\dev\gamedevworkflow` |
| Godot on PC | `C:\Tools\Godot\` (`..._win64.exe` editor, `..._win64_console.exe` headless) |
| Godot MCP server | `C:\dev\tools\godot-mcp` (godot-mcp-enhanced **0.41.2**, pinned) |

## 3. Starting a session

**Cloud sandbox (works with the PC off):**
1. Attach the repo with push access (`add_repo kevpearman/gamedevworkflow`,
   access `push`). The Claude GitHub App is installed on it.
2. Clone, then `./setup.sh` (downloads Godot, installs xvfb, imports; ~5s).
3. Tests: `./Godot_v4.7.2-stable_linux.x86_64 --headless res://tests/smoke.tscn`
   (14 checks) and the plate test under xvfb (38 checks) — see README.
4. Commit and push directly. No manual step for Kev.

**Home PC (when Kev has linked the chat):**
- The chat must be linked from the **Claude desktop app on jeff** (+ → Add
  folder → `C:\dev\gamedevworkflow`). A new chat needs linking again.
- Godot tools appear as `mcp__remote-devices__godot__*`. Check with
  `godot_get_context`: `mode: editor` + `connected: true` means the editor is
  open and live; `headless` means the editor is closed (still usable).
- `device_bash` is a **Linux VM**, not Windows; the Windows Godot is reached
  only through the MCP server.

**Beta Project (Code tab) — preferred from 18 Dec:** Kev created a beta
Project with this repo attached. One ongoing conversation; tasks run as
threads, so chats no longer get "too long". Cloud threads clone the repo
automatically. For PC work, ask for a thread to **work locally**: it runs on
jeff through Remote Control as a Claude Code session and reads the repo's
**`.mcp.json`** (committed; same Godot settings as the desktop config).
Cloud threads ignore `.mcp.json`. Setup on jeff: desktop app → Settings →
Claude Code → Remote Control "Continue and start new sessions", folder in
its Folders list, Keep awake "While Remote Control is on"; Project settings →
Environment → "Folders Claude can use without asking". **Untested on
Windows** — verify the first local thread gets the `godot` tools.

## 4. Verified on 18 Dec

- Cloud: smoke **14/14**, plate test **38/38**, push working.
- PC via MCP: `validation.run_and_verify scene=res://tests/smoke.tscn` →
  **14/14** on jeff.
- Live editor edit (`scene.edit_node` on `HUD/RoomTitle`) appeared in the open
  editor and undid with Ctrl+Z.
- `runtime.run_project preview=true` opened a playable window on the PC.
- Full tool profile (`ui`, `editor`, `tilemap`, `physics`, `testing`…) loaded.

## 5. PC config (Claude desktop, Microsoft Store install)

Live file: `%LOCALAPPDATA%\Claude-Data\claude_pzs8sxrjxfjjc\claude_desktop_config.json`
(not `%APPDATA%\Claude`; this app version has no Developer settings page).
Kev edits it with PowerShell (`ConvertFrom-Json` → `[IO.File]::WriteAllText`);
Claude can't touch that folder. Restart = **Quit from the tray**, with the
Godot editor opened first.

The `godot` server entry, with no secrets in it:

```json
"godot": {
  "command": "C:\\Program Files\\nodejs\\node.exe",
  "args": ["C:\\dev\\tools\\godot-mcp\\node_modules\\godot-mcp-enhanced\\build\\index.js"],
  "env": {
    "ALLOWED_PROJECT_PATHS": "C:\\dev\\gamedevworkflow",
    "GODOT_PROJECT_PATH": "C:\\dev\\gamedevworkflow",
    "GODOT_PATH": "C:\\Tools\\Godot\\Godot_v4.7.2-stable_win64_console.exe",
    "GODOT_MCP_MODE": "editor",
    "GODOT_MCP_PROFILE": "full",
    "GODOT_MCP_MIN_FREE_MB": "1024",
    "GODOT_MCP_MEM_PRESSURE_SOFT_MB": "1024",
    "GODOT_MCP_MEM_PRESSURE_HARD_MB": "512",
    "GODOT_MCP_ALLOW_UNSAFE_CONFIRM": "true",
    "NODE_ENV": "development"
  }
}
```

Logs: `%LOCALAPPDATA%\Claude\logs\mcp-server-godot.log` — check this first
when the server shows `failed`.

## 6. Gotchas (each one cost time)

- **Never launch the server with `npx`**: npm's cache is in
  `C:\ProgramData\npm`, which the app's process can't write (EPERM).
- The memory guard's 3 GB default blocks every launch on the Plex box, which
  is why it's lowered to 1 GB.
- `ALLOW_UNSAFE_CONFIRM` (Kev's choice) needs `NODE_ENV=development` or the
  server exits at start. **Don't** use `GODOT_MCP_ALLOW_UNSAFE=true`: it also
  switches off the GDScript sandbox.
- Guarded actions return a `confirmation_token`; call
  `confirm_and_execute` with it.
- Pass `project_path` explicitly in headless mode.
- **A new machine needs a full import first**, or every `class_name` fails:
  `..._console.exe --headless --import --path C:\dev\gamedevworkflow`
  (or `validation.import_resources`).
- The plugin's `add_node` allows a whitelist only (Node2D, Sprite2D, physics
  bodies, audio, timers…). **Not Polygon2D**, which the atrium uses. Control
  nodes go through the `ui` tool. Editing existing nodes works.
- MCP-launched game instances run alongside Kev's own.
- Never put API keys or tokens in chat; they go in the desktop config's `env`.

## 7. Open decisions (Kev's)

1. **Bake-off character**: proposed "street courier, hooded jacket, pistol"
   (a throwaway, not a hero asset). Not yet confirmed.
2. **Meshy**: pay for Pro (the API needs it, so Claude can drive it) or Kev
   clicks through the free web tier for route B.
3. **First-game scope**: keep the ambitious design, or ship something small
   first. Deliberately deferred. Middle path: a publishable *slice* of this
   project.

## 8. Next up: the art bake-off

Compare two ways of making character sprites with the **same** throwaway
character: side view, ~64 px tall, idle + walk + one aim pose.

- **Route A, direct 2D: PixelLab.** It has an official MCP server
  (`https://api.pixellab.ai/mcp`, bearer token) that can create characters,
  animate them (walk/idle/run) and make Wang tilesets. Test the tilesets too,
  because they challenge D10's assumption that seamless tilesets are unsolved.
- **Route B, 3D → sprite bake: Meshy + our harness.** Meshy's API covers
  text-to-3D, auto-rigging and animation (Pro plan). Claude builds the Godot
  bake harness: headless side-on render → pixel-snap/palette → sprite sheet,
  with checks.
- **Judge both side by side in the atrium**, run on the PC, scored on frame
  consistency, readability at 64 px, lighting/normal maps, the cost of a new
  animation, how far Claude can drive it alone, regenerability (D9), and
  cost/licence.

**Can start now, with no accounts:** build the bake harness against a
placeholder humanoid made in Godot (R10's core; useful whichever route wins).

**Needs Kev:** PixelLab account (and Meshy, if going the API route). Claude
then adds their MCP servers to the PC config, keys in `env` only.

## 9. Later

- Region-graph solver (R2) — borrow the randomizer logic-file format.
- R11 tileset bake, R12 asset conformance tooling.
- Combat, movement, enemies (R8): still entirely unexplored.
