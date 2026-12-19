# Sprite bake (R10)

Turns a rigged 3D character into side-view sprite sheets, in two styles, from
one source. Built and verified in the cloud sandbox on 18 Dec 2026 against a
placeholder figure, because the Meshy courier couldn't be downloaded yet.

## Run it

```bash
# 1. Bake (needs a display: xvfb in the cloud, or just run it on the PC)
xvfb-run -a -s "-screen 0 640x360x24" \
  ./Godot_v4.7.2-stable_linux.x86_64 --rendering-driver opengl3 res://bake/sprite/sprite_bake.tscn
# Another config (e.g. the Tripo courier at 1440p scale): add after the scene
#   -- config=res://bake/sprite/courier_tripo.json
# 2. Check (headless, 25 checks; same -- config=... argument)
./Godot_v4.7.2-stable_linux.x86_64 --headless res://tests/sprite_bake_test.tscn
# 3. Review images (Pillow)
python3 bake/sprite/build_comparison.py
```

The bake takes about 5 seconds for 12 frames.

## Files

| File | What |
|---|---|
| `bake_config.json` | Every setting: model, facing, cell size, figure height, ground row, clips and frame counts, palette, output folder |
| `placeholder_humanoid.gd` | Stand-in figure built in code: 17-bone humanoid skeleton, rigid body parts, `idle` and `walk` clips |
| `sprite_bake.gd` / `.tscn` | The harness: render colour + normal passes through a SubViewport, then write sheets and `sheet_meta.json` |
| `sprite_post.gd` | Hard-pixel downsample (coverage vote), smooth downsample (premultiplied box filter), OKLab palette snap, normal downsample |
| `../../shaders/view_normal.gdshader` | Normal pass: view-space normals, Godot 2D convention |
| `../../art/palette.hex` | The 16 colours from ART-DIRECTION.md; single source for bake and test |
| `build_comparison.py` | `comparison.png` and `walk_compare.gif` for review |
| `courier_tripo.json` | The Tripo courier (19 Dec) at D13's 1440p scale: 288 px smooth cells, 252 px figure, idle (first 2 s of the clip) and walk |
| `build_courier_compare.py` | Review images for the Tripo courier against PixelLab |
| `courier_tripo_topdown.json` | The same courier for the top-down slice (D14): `"directions": 8`, 35 degree camera, `"register": "pivot"`. One sheet row per facing (0 = east, counter-clockwise: 2 = away, 6 = towards camera) |
| `prop_terminal.json` | A static prop: `"animations": []` bakes one "still" frame, no rig needed. 12 degree camera tilt so the top shows |
| `build_sprite_frames.py` | Writes a SpriteFrames `.tres` from a bake, for `AnimatedSprite2D` (the player uses it) |

Output goes to `art/characters/placeholder/`: `sheet_pixel.png` (48 px cells),
`sheet_smooth.png` (192 px cells), a matching `_normal` sheet for each, and
`sheet_meta.json` (frame ranges, pivot, cell sizes). One row per sheet: idle
frames first, then walk. Never hand-edit these; re-bake.

## How it works

- **Scale is measured.** The model's rest-pose height is mapped to
  `figure_px` (46, matching the PixelLab courier) and its lowest point to the
  bottom of `ground_row`, so model units (metres, centimetres) never matter.
- **Camera:** orthographic, looking along -Z, figure turned by
  `facing_yaw_deg` so it faces screen-right. `camera_elevation_deg` tilts it
  for a "low top-down" look; the ground is re-registered after the tilt.
- **Lights:** amber key from the front, cyan rim from behind, dark ambient,
  per the art brief.
- **Tilted camera:** height and ground are measured along the camera's up axis
  (all 8 corners of the bounds), so a tilted prop still fits `figure_px` and
  sits on `ground_row`.
- **Scale between assets:** keep px per metre equal. The courier is 63 px for
  1.8 m (35 px/m in pixel-cell units); set a prop's `figure_px` from its real
  height, and draw every baked sprite at the same in-game scale (0.1825 for
  the smooth sheet).
- **Walk in place:** `lock_root_xz` pins the root bone's horizontal position
  after each pose, which strips root motion from any clip.
- **Hard pixel:** render at 8x, then each 8x8 block becomes one pixel if at
  least `pixel_coverage` of it is covered; its colour is the most common
  palette colour among the covered samples. Alpha is 0 or 1.
- **Smooth:** box-filtered from 8x to 4x with premultiplied alpha, then every
  colour snapped to the palette. Soft alpha edges, cel-like banding.
  `smooth_variants` (e.g. `[0.0, 0.5]`) also writes `sheet_smooth_gradeNN.png`:
  colours pulled only NN% toward the palette, for textured models where a hard
  16-colour snap looks blotchy. Not test-checked; review aids until Kev picks.
- **Facings (top-down):** `"directions": N` turns the model N times around
  its feet while camera and lights stay fixed, so light comes from the same
  side of the world in every facing. Sheets get one row per facing.
  `"register": "pivot"` scales by standing height x cos(elevation) and puts
  the feet centre (not the lowest pixel) on `ground_row`, so the pivot is the
  same in every facing. The side-view checks in `sprite_bake_test` don't fit
  this layout; `tests/slice_test` checks the top-down sheet in game.
- **Clip window:** an animation can set `"start"` and `"span"` (seconds) to
  sample part of a long clip, e.g. the first 2 s of a 15 s idle.

## Swapping in the Meshy courier (or any GLB/FBX)

1. Put the file under `art/characters/courier/source/` and record it in
   `SOURCE.md` (it's an external original, licence-tracked).
2. In Godot's import dock for the file: Skeleton3D → **Retarget → Bone Map**,
   new `BoneMap` with **SkeletonProfileHumanoid**, check the bones mapped
   (Hips must be found). Leave Rest Fixer on defaults. Reimport.
3. In `bake_config.json` set `"model"` to the file's `res://` path and each
   animation's `"clip"` to the clip name the file has (Meshy may use names
   like `Armature|walking`; the bake prints the list it finds). Set
   `"out_dir"` to a new folder so the placeholder output stays for reference.
4. Run the three commands above.

Not yet proven, to check on the first real model: the reported Godot 4.3-4.4
regression that renames bones in multi-skeleton GLBs (project-notes R10);
whether Meshy's clips include root motion on Hips (handled by `lock_root_xz`);
skinned-mesh bounds in rest pose; and playing the placeholder's clips on the
Meshy rig, which would need the retargeted rest poses to line up.

## Known limits

- **Smooth sprites can't show smooth in the game yet.** The project renders
  at 640x360 and scales up (`stretch/mode="viewport"`), so a 192 px sprite is
  shrunk back to pixels. Showing smooth sprites in the atrium needs
  `stretch/mode="canvas_items"` or a separate high-res layer. That's a
  project-wide choice, so it waits for the style decision.
- Lighting was retuned on the Tripo courier (19 Dec): the cyan rim now sits
  behind and away from the camera so it only catches back edges. With the
  rim on the camera side it flooded the whole visible side cyan.
- The normal maps are baked and checked but not yet wired to a
  `CanvasTexture` in game.
