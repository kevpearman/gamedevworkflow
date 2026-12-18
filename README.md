# gamedevworkflow (rpd) — cyberpunk exploration action-adventure

A 2D action / adventure / exploration game in Godot 4.7.2. Level design in the
Souls-like and Resident Evil mould: a dense interconnected map, key-and-shortcut
gating, shortcuts that only open from the far side. Ranged combat first.

The real subject of this repo is **the workflow** — how much of a game pipeline
can be delegated to AI agents and generative asset tools while keeping the
project reviewable and machine-verifiable.

Read `docs/project-notes.md` first. It carries every decision and why.

---

## Quick start

```bash
# 1. Get the engine and import the project (idempotent, ~5s).
#    The sandbox resets between sessions, so this is every session's first step.
./setup.sh

# 2. Room-graph tests. Pure headless, exits non-zero on failure.
./Godot_v4.7.2-stable_linux.x86_64 --headless res://tests/smoke.tscn
```

Re-run the import after editing any `.tscn` -- skipping it silently runs the
previous version:

```bash
./Godot_v4.7.2-stable_linux.x86_64 --headless --import
```

Anything that renders needs a virtual display — `--headless` alone does **not**
render frames:

```bash
# Re-bake the corridor plates from the room file
python3 bake/build_corridor_3d.py
./Godot_v4.7.2-stable_linux.x86_64 --headless --import
xvfb-run -a -s "-screen 0 640x360x24" \
  ./Godot_v4.7.2-stable_linux.x86_64 --rendering-driver opengl3 res://bake/bake.tscn

# Asset-pipeline tests (38 checks)
xvfb-run -a -s "-screen 0 1280x720x24" \
  ./Godot_v4.7.2-stable_linux.x86_64 --rendering-driver opengl3 res://tests/plate_test.tscn

# Environment kit (R11): bake pieces, pack atlases, skyline, then check
xvfb-run -a -s "-screen 0 640x360x24" \
  ./Godot_v4.7.2-stable_linux.x86_64 --rendering-driver opengl3 res://bake/kit_bake.tscn
python3 bake/build_kit_atlas.py && python3 bake/build_skyline.py
./Godot_v4.7.2-stable_linux.x86_64 --headless --import
./Godot_v4.7.2-stable_linux.x86_64 --headless res://tests/scenery_test.tscn   # 26 checks
# West office in blocks / smooth / pixel -> art/dbg_scenery_*.png (gitignored)
xvfb-run -a -s "-screen 0 1280x720x24" \
  ./Godot_v4.7.2-stable_linux.x86_64 --rendering-driver opengl3 res://tests/scenery_capture.tscn

# Diagnostic frames -> art/2x_*.png (gitignored)
xvfb-run -a -s "-screen 0 1280x720x24" \
  ./Godot_v4.7.2-stable_linux.x86_64 --rendering-driver opengl3 res://tests/compare_capture.tscn
```

`xvfb` and Pillow are needed for the render paths:
`apt-get install xvfb` and `pip install pillow`.

---

## Layout

```
scenes/rooms/       Hand-owned room files. Collision, doors, spawns, regions.
                    THE SOURCE OF TRUTH. Everything else derives from these.
scripts/            Game code. rooms_data.gd holds the room graph.
shaders/            depth_encode (bake-side), occlude (runtime).
bake/               build_corridor_3d.py reads a room file and emits a 3D
                    scene; bake.gd renders it to plates. bake_meta.json is
                    the single source for projection constants.
art/                Baked output. Build artifacts, not originals.
assets/             Real binaries: font (OFL), audio.
tests/              smoke = room graph (14). plate_test = asset pipeline (38).
                    *_capture = diagnostic frames, not assertions.
docs/               Decisions, findings.
```

## Rules that matter

**Binaries are build artifacts, not originals.** Plates and sprite sheets are
regenerable from plaintext sources in this repo. Re-bake; never hand-edit a
baked PNG. The moment someone paints over one, the reviewability property is
gone. Externally-sourced originals (fonts, generated models) are the exception
and should be few, catalogued and licence-tracked.

**Rooms are hand-owned.** A generator may scaffold a room once, then it
relinquishes the file. Nothing overwrites a room afterwards.

**Tests read level constants, never restate them.** Duplicated constants
between level and test is this project's recurring bug class. That is what
`bake_meta.json` exists for.

**Always `--headless --import` after touching a `.tscn`.** It fails silently.

---

## State

| Area | Status |
|---|---|
| Room graph, doors, transitions | Working, 14 checks |
| Baked art + depth occlusion | Working, 38 checks |
| Binary asset import | Proven — font, audio, textures, all with plaintext `.import` sidecars |
| Character sprites | Not started (R10, next) |
| Tileset bake | Not started (R11) |
| Combat | Not started (R8) |
| Region solver | Not started (R2) |

**Note on the plate pipeline.** `bake/` implements pre-rendered backgrounds
with depth-plate occlusion. It works and is fully tested, but decision D10 in
the notes supersedes it as the shipping direction: pre-rendered backgrounds do
not tile and force a camera tilt. What transfers is the bake harness, the
projection maths and the import findings. Kept as a working reference.

## Licences

- `assets/PT_Sans-Narrow-Regular.ttf` — SIL Open Font Licence, see
  `assets/OFL.txt`. Fetched from Google Fonts; not authored here.
- `assets/*.wav` — synthesised for this project, regenerable.
- Everything else — project code.

Track the licence of every externally-sourced asset here as it lands. Doing it
retroactively across a generated asset library is miserable.
