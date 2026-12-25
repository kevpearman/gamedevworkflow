# AI-assisted game development — decisions, evidence, open work

> **Resuming in a new chat?** Read `docs/HANDOVER.md` first. This file carries all the reasoning. The code
> lives in **github.com/kevpearman/gamedevworkflow** (Claude has push access).
> Clone it, run `./setup.sh`, and you are ready — see section 9.
>
> **Next up, in order:** (1) the core slice from D14: movement and two rooms
> done; next one enemy and shooting, so "clear the room" can unlock doors;
> (2) art bake-off — PixelLab-style direct 2D
> generation vs. the 3D→sprite bake, which decides how much of R10 to build;
> (3) R10 / R2 as before.

Working notes. Four prototypes built so far, all Godot 4.7.2, all verified
headlessly. This document records what was decided and why, what has actually
been demonstrated, and what is still unproven.

---

## 1. The project

A **2D action / adventure / exploration game with a cyberpunk aesthetic**,
taking level-design principles from Souls-likes and Resident Evil: a dense
interconnected map, key-and-shortcut gating, and shortcuts that only open from
the far side. **Ranged combat first**, with a hybrid melee/ranged pivot left
open.

**The actual crux is the workflow, not the game.** The goal is to find out how
much can be delegated to AI — this agent for code, systems and tooling;
external generative tools for assets — so that the human role stays *designer
and director* rather than implementer. Kev is a 20-year software developer and
can do any of it by hand; the point is not to have to.

Scope discipline still applies: RE1's mansion is ~30 rooms; the Burg–Firelink
loop is a handful of areas. **Density, not size.** Build one mansion, not a
world.

Target milestone: a **playtest area** where new mechanics can be tried. Not
imminent, but it is what the pipeline work is for.

## 2. Current status

| Artifact | What it proves | Verification |
|---|---|---|
| `plaintext-platformer` | 2D platformer, zero binary assets | 7 headless checks + rendered frame |
| `plaintext-3d` | Same architecture in 3D | 11 headless checks + 2 rendered frames |
| `rpd-atrium` | Room graph, depth transitions, sightlines | 14 checks (4 static, 10 runtime) + 5 frames |
| `rpd-atrium.html` | Playable web port | 23 node checks + rasterized frame diff |
| `rpd-atrium-plated` | Baked art over the same room, real binaries | 38 checks + before/after frames |

The first three platformers were scaffolding; only `rpd-atrium-plated` matters
now. Its 38 new checks pass **and** the original 14 room-graph checks still
pass unmodified, which is the result that matters: the art layer did not
disturb the layer the verification story rests on.

---

## 3. Decisions

### D1 — 2D, not 3D
3D was not meaningfully harder to *author*; it was harder to **verify**. The
worst 3D bug was a transposed light basis that lit every surface from below —
invisible to assertions, catchable only by looking at a frame. 3D also produced
the only *false pass* in the project.

> Cost curve is not authoring effort. It is the degradation of an agent's
> ability to check its own work.

### D2 — Key-and-shortcut gating, not ability gating
The locks are keys, one-way doors, and ignorance of topology. The signature
move is the shortcut that only opens from the far side.

An ability gate is **global** — adding a double jump forces a re-audit of every
room already built. A key gate is **local** and verifiable in isolation. This
is the decision that keeps completability tractable.

### D3 — Traversal gates must be declared in the graph, not implicit
> **The graph node is a region, not a room.** A room may contain several
> regions (upper walkway, pit floor). Regions connect by edges carrying the
> same annotations as inter-room edges: one-way, or gated on an item or flag.

The Souls-style drop-down is a one-way intra-room edge; the ladder lowered from
below is the return edge, gated on `ladder_down`.

**Cost.** Intra-room connectivity must be *declared* rather than inferred. An
agent cannot derive it from geometry without physics search. But the assertion
is local and cheap to eyeball, and the global structure stays machine-checkable.

**What it buys.** One-way edges are the softlock generator, and softlocks are
the worst bug class in this genre. Reachability analysis finds them;
playtesting finds them badly, because they only surface on unusual route orders.

**The check** is a fixpoint: expand reachable regions, collect items, expand
again, repeat until stable. For every one-way edge, confirm an exit is
reachable given every item-set you could plausibly arrive holding.

**Prior art worth borrowing:** randomizer logic files. Hollow Knight, Super
Metroid and Souls randomizers encode exactly this. Do not reinvent the format.

### D4 — Depth is punctuation, not an axis
Doors trigger a scripted turn-away-and-shrink. The player never steers in depth.

Rejected: free depth lanes (Inside, Little Nightmares). Those games have
essentially no combat, which is not a coincidence — a lane-behind enemy makes
"did my attack connect?" ambiguous.

**D4 is now load-bearing twice over.** It was chosen for combat legibility; the
plate prototype showed it is also what lets rendered position be a constant
offset from collision position. See R1 findings, section 5.

### D5 — Two transition classes, in the data from day one
- **Seam** — screen-edge crossing, no fade, continuous camera. Souls-style.
- **Door** — fade to black. RE-style.

One engine, one room graph, an enum on the edge. A shortcut can *change class*
when unlocked. Currently only `door` is implemented.

### D6 — The room graph is embedded in building coordinates
Every room has a floorplan origin, footprint and floor index. Three jobs: the
map reads as a *place*; parallax and window-into-adjacent-room tricks fall out
automatically; geometric absurdity becomes testable. Already caught the west
corridor running physically underneath the main hall.

### D7 — Zero binary assets *(RETIRED)*
This was a deliberate constraint for the investigation, and it has served its
purpose. R1 is closed. Binary assets are in.

The rule that replaces it is D9.

### D8 — Ranged combat first
Cheaper animation budget than melee — no commitment frames, no hitbox timing,
no telegraph choreography.

More importantly it is **the branch that can be verified headlessly**. Line of
sight, cover geometry, projectile travel and collision are spatial predicates
over room geometry, testable exactly like the region graph. Melee would need a
human eye on every change.

Note the overlap: cover and sightlines are geometric queries over a room;
reachability is a graph query over regions. **Building R2's solver may pay for
combat too.** Hybrid melee remains open as a later pivot.

### D9 — Binaries must be build artifacts, not originals
The plaintext thesis survives contact with real assets **only** while every
binary is regenerable from a plaintext source that lives in version control.

- Plates and sprite sheets are **output**. Re-bake, never hand-edit.
- The moment someone paints over a baked PNG, the property is gone.
- `.import` sidecars are plaintext and diffable; `.godot/` stays out of VCS.

The single exception class is externally-sourced originals — fonts, and
anything a generative tool produces that is not itself reproducible from a
prompt plus seed. Those are genuine originals and should be few, catalogued,
and licence-tracked.

### D10 — Generate characters, bake environments
*(supersedes the earlier "pre-rendered backgrounds" direction)*

The earlier choice of RE-style pre-rendered backgrounds was **a mis-selection**.
RE was a reference for room graphs, gating and door punctuation — level design
and gameplay — and got promoted to an art reference because its pipeline
happened to be the one already provable in the sandbox. Reasoning backwards
from the tool.

Research (Aug 2026) shows a clear asymmetry in what generative tooling can do:

- **Characters and props: solved enough.** Text/image-to-3D plus auto-rigging
  plus retargetable animation libraries is close to commodity. A rigged,
  animated humanoid is minutes of work, not weeks.
- **Tilesets: not solved.** Independent sources agree that seamless tiling and
  multi-piece Wang/blob sets are a *grid* problem that image models do not
  understand. Multi-variant connecting sets are described as unsolved.

Our game is a **level-design** game. The weakest link in generative tooling
sits exactly on the critical path. So:

> **Characters and props → generate in 3D externally, bake to sprites.
> Environments → author as 3D kit pieces, bake to a tile atlas with normal
> maps, assemble in Godot's tilemap.**

Edge matching becomes geometric rather than hoped-for. Both halves are bakes,
so both obey D9.

**Why cyberpunk helps.** Emissive neon, wet reflective surfaces, heavy darkness
and hard rim light hide crude geometry and let lighting do the work. Normal
maps fall straight out of a 3D source into Godot's 2D lights. The flip side:
cyberpunk is the most over-represented aesthetic in every generative model, so
default output will be competent and generic. Differentiation has to come from
art direction — restricted palette, specific tech era, consistent material
language. That is director work, which is the point.

### D12 — Phone-first, repo-backed workflow *(Dec 2026)*
The project stalled for four months on one manual step: pushing a zip to
GitHub. Friction in the loop is the real threat to an AI-delegated workflow,
so the loop was fixed before resuming any research items.

- **Repo with push access.** The Claude GitHub App is installed on
  `kevpearman/gamedevworkflow`; sessions clone, commit and push directly.
  No manual commit step.
- **Cloud sandbox is the default.** Headless build → test → screenshot already
  works there, and it works from a phone with the PC off. `setup.sh` makes a
  fresh sandbox ready in ~5s.
- **Home PC as the second tier.** Kev's always-on Windows 11 Plex box, linked
  through the Claude desktop app, gives phone sessions a shell on that machine
  and access to local MCP servers — chiefly a Godot MCP server, so the editor
  is live when Kev is at the PC. Candidate: `godot-mcp-enhanced` (headless by
  default, optional editor tier, runtime control, screenshots, input
  simulation; claims to be tested on 4.5–4.7). Fallback for editor-heavy work:
  `godot-ai`. Verify claims on install — both are young projects.
- **Claude Code now runs on the subscription** (shared usage limits with the
  Claude apps; the desktop app's Code tab includes it). The earlier objection
  to it no longer holds. Watch for a stray `ANTHROPIC_API_KEY` env var, which
  switches it to API billing.

**Status (18 Dec 2026): working end to end.** From a cloud session, the Godot
MCP server on jeff ran `tests/smoke.tscn` with Godot 4.7.2: 14/14. Windows
setup, recorded because every step was a trap:

- **Claude desktop is a Microsoft Store (MSIX) install.** The live MCP config
  is `%LOCALAPPDATA%\Claude-Data\claude_pzs8sxrjxfjjc\claude_desktop_config.json`
  — *not* `%APPDATA%\Claude\` and not the `Packages\...\LocalCache` copy.
  This app version has no Settings → Developer page. Logs:
  `%LOCALAPPDATA%\Claude\logs\mcp-server-godot.log`. Edit the JSON with
  PowerShell (`ConvertFrom-Json` → `[IO.File]::WriteAllText`) to avoid a BOM.
  Restart means **Quit from the tray**, not closing the window.
- **Don't launch with `npx`.** Kev's npm cache is in `C:\ProgramData\npm`,
  which the app's process can't write (EPERM). The server is installed pinned
  at `C:\dev\tools\godot-mcp` (`npm install godot-mcp-enhanced@0.41.2
  --prefix ... --cache C:\dev\tools\npm-cache`) and launched as
  `C:\Program Files\nodejs\node.exe ...\build\index.js`. No download at start.
- **Env:** `GODOT_PATH=C:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe`
  (console build, so stdout comes back); `ALLOWED_PROJECT_PATHS=C:\dev\gamedevworkflow`;
  memory guard lowered to `GODOT_MCP_MIN_FREE_MB=1024`,
  `GODOT_MCP_MEM_PRESSURE_SOFT_MB=1024`, `GODOT_MCP_MEM_PRESSURE_HARD_MB=512`
  (default 3 GB blocks every launch on a busy 16 GB Plex box);
  `GODOT_MCP_ALLOW_UNSAFE_CONFIRM=true` (Kev's decision: the confirmation gate
  needs MCP elicitation, which the desktop app's connection doesn't support,
  so guarded actions were simply blocked).
- **First run on a new machine needs a full import** before any scene runs, or
  every `class_name` reference fails to parse:
  `Godot_..._console.exe --headless --import --path C:\dev\gamedevworkflow`.
- MCP tools take `project_path` explicitly; there is no default. Scenes run via
  `validation.run_and_verify` with `scene=res://tests/...`.
- Desktop app settings: **Run on startup** and **Keep computer awake** on.
- The device shell (`device_bash`) is a Linux VM, not Windows — the Godot
  editor is reached only through the MCP server.
- **Editor plugin working** (`addons/godot_mcp_server`, committed, enabled in
  `project.godot`). Server env `GODOT_MCP_MODE=editor` +
  `GODOT_PROJECT_PATH`; falls back to headless when the editor is closed, so
  phone sessions still work. Open the editor *before* starting Claude.
  `ALLOW_UNSAFE_CONFIRM` also needs `NODE_ENV=development` or the server exits
  at start (do **not** use `GODOT_MCP_ALLOW_UNSAFE=true` — it also disables
  the GDScript sandbox). Verified: a live `scene.edit_node` on
  `HUD/RoomTitle` appeared in the open editor, undoable with Ctrl+Z; and
  `runtime.run_project preview=true` opened a playable window on the PC.
- Plugin quirks: `add_node` only accepts a strict whitelist (Node2D, Sprite2D,
  physics bodies, audio, timers…) — **not Polygon2D**, which the atrium uses;
  Control nodes (Label etc.) need the `ui` tool, which the default `basic`
  tool profile hides (`GODOT_MCP_PROFILE=full` to expose). Editing existing
  nodes works. Headless `--import` with the plugin enabled logs one harmless
  shutdown error from `sync_commands.gd`.

Gameplay/fun is deliberately *not* on the critical path: if the workflow is
proven, it transfers to whatever game concept follows.

### D11 — Style consistency comes from the lighting rig, not the prompt
Frame-to-frame and asset-to-asset drift is the characteristic failure of
generative art, and it is what makes a game look amateur regardless of how good
any single asset is.

Rendering a 3D source from a fixed camera converts that weakness into a
rendering problem, which is solved. Coherence across animation frames is free;
new animations need no regeneration.

LoRA training (~15–50 reference images, ~20 minutes on hosted platforms) is the
mature answer for **2D** consistency and is the right tool for concept art, key
frames and art-direction artefacts — the director's own outputs. It is not the
mechanism for in-game asset consistency under D10.

### D13 — 2.5D look: smooth sprites baked from 3D, lit live through normal maps *(Kev, 19 Dec 2026)*
Settles the smooth-against-hard-pixel style test: **smooth, not pixel art.**
Characters (and later props) come from 3D models, generated (Meshy) or bought
from a store, and are baked to sprites by the R10 harness. The lighting rig
(amber key, cyan rim, D11) is baked into the sprite; the bake's normal maps let
Godot's 2D lights (lamps, alarms, screens) light it live on top. Middle ground
between fully baked (fixed, easy to control) and live 3D (flexible, costly).

- The game stays 2D (D1 holds: 2D output is what Claude can verify reliably).
  Real-time 3D characters with a side-on camera stay possible later, since the
  models are the same either way.
- **Resolution (Kev, 19 Dec):** design resolution **1920x1080**, `stretch/mode =
  canvas_items` so Godot scales up for 1440p and 4K. Art is baked at 1440p scale
  (4/3 of the 1080p size) so it stays sharp there. Characters roughly 180-200 px
  tall at 1080p; the exact size is a camera choice for the first real level.
- **The prototype rooms are disposable (Kev, 19 Dec).** They tested a theory
  (RE-style gating, depth plates); nothing new has to fit them. Leave
  `project.godot` and the tests as they are until the first real level is
  scaffolded, then switch resolution there.
- Risk to watch: store-bought and generated models looking like different games.
  The palette snap and the shared lighting rig are the counter.

---

### D14 — First game: a roguelite shooter in one building *(19 Dec 2026)*
Kev's call, settling the first-game scope question. PC only (Steam, itch,
GOG); mobile and ad-funded models are out.

- **Dream games, parked:** the Resident Evil / Souls-style building (section 1),
  a Shadowrun-style RPG or immersive sim, and long-term a large JRPG or
  old-school (top-down) Zelda-like.
- **First release:** a roguelite shooter set in one cyberpunk building. It
  forces combat, enemies and the room kit to exist (R8 was untouched), and all
  of that carries into the dream games. Noir detective was rejected.
- **First milestone, the core slice:** movement with one or two obstacles,
  one enemy, two rooms joined by a transition, and one locked door plus key.
  Then the roguelite layer: room pool, shuffle, pickups, reset on death.
- **Camera (DECIDED, Kev 19 Dec): top-down / 3/4 view,** the genre
  norm and the view of both dream RPGs. Characters bake at 8 facings.
  Kev: "Binding of Isaac style for now", so screen-sized rooms whose doors
  lock until the room is cleared; step 3 builds that.
- Story and theme are being decided separately, before Tripo models are
  generated.

**Step 1 (movement) is in `scenes/slice/`:** eight-way walk, mouse or stick
aim, a dash (~306 px, 0.45 s cooldown) that crosses pits and vaults low
railings (physics layer 4). Walking into a pit drops you back to the last safe
spot. The player is the Tripo courier baked at 8 facings from a 35 degree
camera (`bake/sprite/courier_tripo_topdown.json`), drawn at 0.75 (~190 px);
it faces where it walks (no sliding), faces the aim when standing or
when `face_aim()` is called (for shooting), and backpedals with a reversed
walk cycle. Strafing would need its own clips.
**Step 2 (two rooms) is in too:** `scripts/slice/slice_floor.gd` holds the
floor plan (rooms by id at grid cells, doors by wall side). Rooms sit side by
side in one world; walking through a door gap slides the camera to the next
room (0.35 s, player held). An uncleared combat room shuts its doors behind
you until it's cleared or its terminal is hacked (E); a "sealed" door (the
exit, keycard later) stays shut. Loading dock (entry) → storage bay (combat).
**Step 3 (look):** `bake/room/room_bake.tscn` builds each room in 3D from
its SliceFloor data and renders it from the courier's camera (ortho, 35
degrees, 1440p). Floor point (x, y) = world (x, y / sin), height lifts by
cos, so collision rects are the 3D footprints. Output in `art/rooms/<id>/`:
background (floor, walls, pits, prop shadows), one sprite per prop (y-sorted
against the player by footprint bottom), shutter sprites; then
`bake/room/add_detail_normals.py` adds surface detail to the normal maps.
Top-down normals are written in the game's 2D frame (shader `topdown`), so a
floor faces the viewer. In game: CanvasModulate dark ambient + PointLight2D
per room (`lights` in SliceFloor: sodium wall lamps, cyan screens, red sealed
exit, pulsing red alarm while locked); courier frames are CanvasTextures with
his normal sheet. Materials are procedural placeholders until Tripo props.
**Atmosphere (layer 4)** is `scripts/slice/slice_atmosphere.gd`, all made in
code from each room's `atmos` data: additive light cones and dust under wall
lamps, steam from floor grates, puddles with a specular CanvasTexture, seeded
grime, painted markings (squashed by sin 35 for the 3/4 view), one flickering
lamp per room, and a vignette + grain screen layer.
**Live 3D player (25 Dec, a trial):** `scripts/slice/slice_model.gd` draws the player from the
3D model every frame instead of a baked sheet; V switches between the two (`SliceKit.live`). It
reads the same bake configs, blends every pose, runs the legs any way while the chest and gun
stay on the cursor, and feeds colour, normals and glow into a CanvasTexture so the room's 2D
lights still work. The camera's slant flattens angles, so a figure must turn by `floor_angle()`
to look as if it points along the shot. A gun body faces the cursor all the time
(`faces_aim`), and shots leave from the barrel as drawn. The slice runs physics at 120 Hz with
interpolation on, set in `slice_main.gd`, so anything that teleports must call
`reset_physics_interpolation()`. The guards are still sheets.

**Bodies (24 Dec):** `scripts/slice/slice_kit.gd` lists the playable bodies (Q switches): sheets,
the row of blows on the strike button, rounds and the bullet-cutting window. A new body or blade
is a new entry there plus a bake. Not built yet from the samurai's design: slowed time after a
kill, the second dash as an ability, and takedowns.

**Feel (24 Dec):** `scripts/slice/slice_feel.gd` holds every weight number in
four presets, switched in game with Tab (quick, today, heavy, very heavy). Quick is
the default: the world reacts hard and nothing slows the controls. The bug
fixes apply to all of them. `slice_fx.gd` plays the reactions: camera, freeze
frames, muzzle light, sparks, litter, sound (`assets/sfx/`, SFX bus). A freeze
slows `Engine.time_scale` and is timed in physics ticks, which keep their real
rate. Presses are buffered 0.2 s. The player's
action set is `bake/sprite/player_topdown.json`: Mixamo clips on the player's
rig (all import with the same BoneMap; `art/characters/anims/SOURCE.md` lists
them). Fast moves (strike, dive roll, push-off, stop) show moments picked from a
clip ("poses"), because the game plays them quicker than the clip; the start,
rise and settle only dress the movement and never delay a press. Player and
guards share three deaths, picked by where the blow came from. Clip speed follows ground speed, so
feet don't slide. His body is the work-frame Shell
(`art/characters/workframe/`, how it was made: `docs/PLAYER-MODEL.md`), with a
"glow" sheet that keeps his cyan lights bright in the dark. `tests/feel_demo.tscn`
plays one scripted fight in a chosen preset, to film or grab frames.
`tests/slice_test.tscn` (166 checks) and `tests/slice_capture.tscn` (frames).
The project now runs at 1920x1080 with `canvas_items` stretch and linear
filtering; the atrium tests still pass.

## 4. What has actually been demonstrated

- An agent can build, run, test and screenshot a Godot project end-to-end from
  a shell, with no editor and no GUI.
- Headless input driving works: real `Input` singleton calls, real physics.
- Offscreen rendering works via `xvfb` + `--rendering-driver opengl3`.
  Headless alone does not render frames.
- Static analysis of a room graph catches design bugs playtesting is bad at.
- The atrium sightline works; the collapsed staircase communicates the gate
  with no text.
- Foreground occlusion is the cheapest strong depth cue, but only once
  occluders have a lit edge. Pure black against a dark wall reads as nothing.
- Level data survives a port: the web build extracts coordinates from `.tscn`.
- **Art can be generated *from* the room file**, so it cannot drift from
  collision. See R1 below.
- **Binary assets import, verify and stay reviewable.** Fonts, audio and
  textures all carry plaintext `.import` sidecars.

---

## 5. R1 — asset pipeline: CLOSED

Prototype: the west corridor rendered as a pre-rendered plate with depth-based
occlusion, plus a real font and two audio files. 38 checks, 0 failures.

Kept for the findings, **not** as the shipping direction — D10 supersedes it.
What transfers is the bake harness, the projection maths, the import findings
and D9. What does not transfer is the depth plate and the camera tilt.

**1. Direction of derivation is everything.** `build_corridor_3d.py` reads the
hand-owned `.tscn` and generates the 3D bake scene from it. Move a pillar in
the room file and the next bake moves it in the art. This is the opposite of
the usual arrangement where art and collision slowly disagree.

**2. Structure cannot be derived; props can.** A 2D `Floor` block is a flat
side-on stand-in for a surface with no 3D form to recover. Floor, ceiling and
walls must be authored; pillars, wainscot, bench, locker translate
automatically. Same local-declaration / global-derivation split as D3, one
level down.

**3. A dead-on orthographic camera renders no floor at all.** Every horizontal
surface is edge-on. The tilt is where depth comes from, and the whole
projection collapses to one affine expression:

```
row = ROOM_H/2 + (room_y - ROOM_H/2) * cos(tilt) + z * sin(tilt)
```

Verified against Godot's `unproject_position` to two decimals. Tilt angle is
not cosmetic: filling the bottom quarter of the frame needs 433 units of floor
depth at 13°, 148 at 34°.

**4. Orthographic shows the ceiling's top face**, which reads as a roof seen
from above. Crop the ceiling, as fixed-camera games do.

**5. The tilt costs a projection step.** Rendered floor line landed at plate
row 282.9 while collision sat at y=300. Absorbed as a constant sprite offset —
valid **only because the character is floor-locked**. This is D4 paying out.

**6. Depth plates work and beat masks.** Measured: 0 pixels behind a pillar,
447 on open floor, 220 on a pillar edge. 8-bit precision was ample; verified by
calibration that an unshaded shader's output reaches the PNG untouched
(0.5 in → 128 out) under `gl_compatibility` with linear tonemapping.

**7. Reviewability degrades far less than feared** — provided D9 holds.

---

## 6. Fundamentals still to prove

### R10 — 3D→sprite bake *(next)*
The character half of D10. Godot 4 has built-in retargeting via
`SkeletonProfileHumanoid` + `BoneMap`, and the sprite bake is a headless render
with a fixed camera — the same shape as the plate bake, so **this agent can own
it end to end**. That is the reason to do it in Godot rather than Blender.

Prove: placeholder rigged humanoid → retargeted animation → sprite sheet, with
assertions on frame count, pivot, dimensions and palette. Normal-map pass
alongside albedo. The conformance tooling falls out as a side effect, and that
is the real antidote to generative drift.

**Status (18 Dec):** harness built in `bake/sprite/` against a placeholder
humanoid made in code (17 humanoid-profile bones, idle + walk). Bakes hard-pixel
48 px and smooth 192 px sheets, palette-snapped, with normal maps;
`tests/sprite_bake_test` checks frame count, pivot, height, palette, alpha and
normals (25 checks). Retargeting a real GLB is still unproven: waits for the
Meshy courier file.

Known landmine: a reported Godot 4.3–4.4 regression silently renames bones in
multi-skeleton GLB files, breaking bone maps. May be fixed in 4.7.2; fails
quietly if not.

### R2 — Region graph + solver *(after R10)*
See D3. Closes the verification gap open since the first platformer. Now also
underwrites D8's combat sightlines — same geometric substrate.

### R11 — Tileset bake
The environment half of D10. Author kit pieces as 3D, bake to a tile atlas with
matching edges. Unproven, and the thing generative tools are worst at, so it is
the one to own rather than outsource.

### R12 — Asset conformance tooling
A manifest plus a checker: every sprite has the right pivot, frame count,
dimensions, palette; every asset has a licence record. Fails the build on
drift. Ordinary software, high leverage, directly counters the characteristic
weakness of generated assets.

### R3 — Deployment *(deprioritised)*
Godot web export needs export templates plus COOP/COEP headers for
`SharedArrayBuffer`, which is why `rpd-atrium.html` is a hand-written port.

### R4 — Map screen *(deprioritised — solvable)*
Keep recording room coordinates as D6 does and the map stays cheap.

### R5 — Save/load and scale *(deprioritised — solved elsewhere)*

### R6 — Authoring at scale *(partly resolved)*
The crafted-world decision resolves the ownership question: **the generator
scaffolds a room once, then relinquishes the file.** After that the `.tscn` is
hand-owned and nothing overwrites it. Still needs a real level format or editor
integration at thirty rooms.

### R7 — Intra-room traversability
Under D3 this is *declared*, not derived. Whether an agent can verify "this pit
is escapable by jumping" from geometry alone remains open.

### R8 — Combat, enemies, items, inventory
Ranged first per D8. Movement is still a stub.

### R9 — Performance
Late-stage concern.

---

## 7. Open questions

- **First-game scope.** *(RESOLVED 19 Dec, see D14)* The current design is ambitious and
  Kev is tempted to keep it that way; the conventional advice is a small game
  shipped first, but that route has historically killed his enthusiasm.
  Deliberately deferred. One middle path to weigh: keep this project, but
  define a small *publishable slice* of it as the first release.
- **Art direction.** Unresolved and now blocking-ish: the sprite bake wants a
  real target. Restricted palette? Which era of cyberpunk tech? What material
  language? This is the director decision that everything else serves.
- **Transition cost.** Door budget ~1.32s, already clunky. Backtracking is a
  genre requirement, so this taxes the core loop.
- **Verticality.** Needs a vertical verb. Unconstrained under D3 provided every
  edge is declared — but note D4/R1-5: a jump breaks the constant render offset
  and needs a real projection step.
- **The two-way window view.** West corridor's backdrop is the courtyard; later
  the courtyard should be playable with the corridor windows visible from
  below. Currently faked with three emissive planes placed by target screen row.
- **Optional rewards give slack, not strength.** Ammo and healing, not flat
  power. Adopt as a rule — and it fits D8.
- **Licensing.** Varies sharply by tool and tier and needs tracking from the
  first asset, not retroactively. Verify current terms before committing.
- **Editor control from claude.ai.** Engine MCP servers are almost all local
  stdio/localhost and unreachable. `ai-game.dev` is the one cloud-hosted relay
  found. Claude Desktop / Claude Code take local servers and unlock the list —
  and see section 10, this is also the better answer for binary asset volume.
- **JRPG project.** Parked.

---

## 8. Known wrinkles

- Room `.tscn` files were generated; edit `build_rooms.py`, not the output.
  Under the crafted-world rule, generated-then-owned is the pattern.
- Godot's GitHub release API rate-limits unauthenticated; construct download
  URLs directly.
- `resource_local_to_scene = true` is required on shapes and meshes inside
  instanced scenes.
- The input map in `project.godot` is technically text but not human-editable.
- **Constants duplicated between level and test** is the recurring bug class.
  Tests must read level constants. `bake_meta.json` exists for this reason.
- **Shader uniforms that must be set should have no sensible default.** The
  depth encoder's range uniforms went unset, used their declared defaults, and
  clamped the room to "infinitely far" — rendering without error.
- **A regenerated `.tscn` needs `--headless --import` before it takes effect.**
  Skipping it silently renders the previous version.
- **`KEEP_HEIGHT` and aspect.** For a plate with square pixels the camera's
  *horizontal* extent must equal `ROOM_W`; under `KEEP_HEIGHT` that means
  `size = ROOM_H`.
- **Set camera transforms by position and rotation, not a hand-written basis.**
- **Pixel-counting a character by colour does not work.** Render twice, once
  with the character hidden, and diff.
- **MSAA must be off for any data pass.** It blends values across silhouettes
  and invents surfaces that are not there.
- **Texture imports must not auto-detect.** By default the editor rewrites a
  texture's `.import` file the first time the texture is drawn in 3D or used as
  a normal map, which leaves the tree dirty and blocks `git switch`. Every
  texture pins `detect_3d/compress_to=0`, `compress/normal_map=2` and
  `roughness/mode=1`; `[importer_defaults]` in `project.godot` gives new
  textures the same values. Don't delete that section.
- **`project.godot` is kept exactly as the editor saves it**, so opening the
  project doesn't change it. After a hand edit, open and save it once in the
  editor (or call `ProjectSettings.save()`) and commit the result. Comments and
  settings equal to the default don't survive.

---

## 9. Rebuilding the sandbox

The container filesystem does not persist between sessions. The short version:

```bash
git clone https://github.com/kevpearman/gamedevworkflow && cd gamedevworkflow
./setup.sh          # downloads Godot 4.7.2 if missing, installs xvfb, imports
```

What `setup.sh` does by hand:

```bash
# The GitHub release API rate-limits unauthenticated requests — construct the
# download URL directly for a known stable version.
curl -L -o godot.zip \
  https://github.com/godotengine/godot/releases/download/4.7.2-stable/Godot_v4.7.2-stable_linux.x86_64.zip
unzip -q godot.zip && chmod +x Godot_v4.7.2-stable_linux.x86_64
./Godot_v4.7.2-stable_linux.x86_64 --headless --version   # 4.7.2.stable.official

# Always import before running anything, including after editing .tscn files.
./Godot_v4.7.2-stable_linux.x86_64 --headless --import

# Headless tests. Exits non-zero on failure, so it drops straight into CI.
./Godot_v4.7.2-stable_linux.x86_64 --headless res://tests/smoke.tscn

# Anything that renders needs a virtual display; --headless does NOT render.
xvfb-run -a -s "-screen 0 640x360x24" \
  ./Godot_v4.7.2-stable_linux.x86_64 --rendering-driver opengl3 res://bake/bake.tscn
xvfb-run -a -s "-screen 0 1280x720x24" \
  ./Godot_v4.7.2-stable_linux.x86_64 --rendering-driver opengl3 res://tests/plate_test.tscn
```

Node 22 and Python 3.12 are present. Pillow needs
`pip install pillow --break-system-packages`. Exclude `.godot/` from zips.

---

## 10. Getting assets into a session

**The sandbox has a domain whitelist.** Reachable: `github.com`,
`api.github.com`, `codeload.github.com`, `raw.githubusercontent.com`,
`release-assets.githubusercontent.com`, `pypi.org`, `registry.npmjs.org`,
`api.anthropic.com`, Ubuntu archives. **Not reachable:** Google Drive, Dropbox,
Meshy, Tripo, Scenario, or any other asset host.

That constraint decides the workflow.

**Primary: the GitHub repo** (`kevpearman/gamedevworkflow`). Push generated
assets there; sessions clone it. With the Claude GitHub App installed on the
repo, sessions can also **push**, private or public — no tokens in chat. The
app must be *installed* (Settings → Applications → Installed GitHub Apps), not
merely authorised; new repos must be added to its repository list.

**Secondary: direct chat upload.** Files land in `/mnt/user-data/uploads` and
are readable with bash — this is how `rpd-atrium.zip` arrived, and it works
fine. Best for one-offs and small bundles. Published limits are inconsistent
across sources; assume a few tens of MB per file and don't plan a bulk asset
pipeline around it.

**Second tier: the home PC via the Claude desktop app** (see D12). A folder on
the PC added to a chat makes it reachable from any device, phone included:
local files, a shell, and local MCP servers. This is the answer for binary
asset volume and for editor control.

**Google Drive is not a good fit here** — the sandbox cannot reach it, and Drive
integrations are oriented to documents rather than binary game assets.

---

## 11. What to carry into a new chat

| Item | Where it goes | Why |
|---|---|---|
| `project-notes.md` (this file) | **Project files** | Reasoning and decisions; wanted in every chat |
| `R1-FINDINGS.md` | **Project files** (optional) | Full detail behind section 5 |
| Code and assets | **The repo** — `kevpearman/gamedevworkflow` | Sessions clone and push it directly; no uploads |
| Everything else | Nothing to do | Recoverable from this file or rebuildable |
