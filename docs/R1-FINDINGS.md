# R1 — asset pipeline: findings

Status: **the plaintext thesis survives, with one structural caveat.**

Prototype: the west corridor, rendered as a pre-rendered 3D plate with depth-based
character occlusion, plus a real font and two audio files as genuine imports.

Verification: 38 new checks, 0 failures. The original 14 room-graph checks still
pass unchanged.

---

## 1. What the plate is, and what it is not

The plate is **not** the source of truth. `bake/build_corridor_3d.py` reads the
hand-owned `scenes/rooms/west_corridor.tscn` and generates the 3D bake scene
from it. Collision, doors, spawns, region data and the room graph never leave
plaintext.

Consequence: **the art cannot drift from the collision.** Move a pillar in the
room file and the next bake moves it in the art. This is the opposite of the
usual arrangement, where art and collision are two hand-maintained things that
slowly disagree.

At runtime `Room._apply_plate()` hides 38 block polygons and draws the plate in
their place. Every block still collides. `tests/smoke.tscn` is unmodified and
still green.

## 2. Structure cannot be derived; props can

A 2D `Floor` block is a flat side-on stand-in for a surface that has no 3D form
to recover — seen edge-on, a floor is a coloured band, not a surface.

- **Authored in the bake script** (`_structure()`): floor, ceiling, side walls,
  back wall with real window openings.
- **Derived from the room file**: pillars, wainscot, rail, cornice band, bench,
  locker, window positions and spacing.

This is the same local-declaration / global-derivation split as D3's region
edges, one level down. The declarations are local, few, and eyeballable; the
structure they feed stays machine-checkable.

## 3. The camera is the load-bearing decision

**A dead-on orthographic camera renders no floor at all.** Every horizontal
surface is edge-on. The tilt is where the depth comes from.

The full projection collapses to one affine expression:

```
row = ROOM_H/2 + (room_y - ROOM_H/2) * cos(tilt) + z * sin(tilt)
```

Exactly linear, exactly invertible. Verified against Godot's own
`unproject_position` to two decimal places, not merely asserted. **This is what
keeps the plate checkable against room coordinates**, and it was the property
most at risk from moving to pre-rendered art.

Tilt angle is not a cosmetic choice. Filling the bottom quarter of the frame
needs:

| tilt | floor depth required |
|---|---|
| 13° | 433 units |
| 34° | 148 units |
| 42° | 111 units |

Shallow tilts silently demand enormous amounts of modelled floor. 34° chosen.

**Orthographic also shows the top face of the ceiling**, which reads as a roof
seen from above — an impossible room. Fixed-camera games crop the ceiling; the
bake does the same and leaves a cornice on the back wall instead.

## 4. The cost that D4 is now paying

The tilt puts the rendered floor line at plate row **282.9** while collision
sits at **y=300**. This is absorbed as a constant sprite offset
(`Plate.plate_origin`), which works **only because the player is floor-locked**.

Give the character a jump and the offset stops being constant: rendering then
needs a real projection step, `room_y -> screen_y`, applied per frame. Gameplay
coordinates stay unchanged either way — it is a render-time transform, not a
physics change — but it is no longer free.

D4 ("depth is punctuation, not an axis") was chosen for combat legibility. It
is now also holding up the art pipeline. Worth knowing before revisiting the
verticality question in section 5 of the main notes.

## 5. Depth plates work, and beat masks

Two plates render from one camera in one pass pair: a lit colour plate, then
the same scene with every material swapped for a depth encoder. Registered by
construction — same scene, same camera, same frame size.

The character samples the depth plate and discards fragments the scene occludes.
Measured, not assumed:

| character position | pixels drawn |
|---|---|
| behind a pillar | 0 |
| open floor | 447 |
| on a pillar edge | 220 |

Roughly half at the edge, which is what per-fragment comparison should give.

A binary occlusion mask would have been sufficient under D4 and is more robust,
but the depth plate carries a smooth floor gradient and generalises to props at
arbitrary depths. Worth the extra care.

**8-bit precision is ample here** — layers sit ~30 units apart in a ~485-unit
window. Verified by calibration: an unshaded shader's output reaches the PNG
untouched (0.5 in, 128 out) under `gl_compatibility` with linear tonemapping.
A room with finer depth separation would need 16-bit packing across two
channels; the encoder is one line away from that.

## 6. Reviewability under binaries — the R1 question proper

- Every binary carries a **plaintext `.import` sidecar**. Checked for all five.
- `.godot/` remains cache and stays out of version control, as before.
- The plates are **regenerable output**, not originals. `bake.sh` reproduces
  them from the room file.
- The font is the only true irreplaceable binary: a real 396 KB TTF fetched
  from Google Fonts with its OFL licence, not generated. Audio is synthesised
  and therefore regenerable.

Verdict: reviewability degrades far less than feared, **provided the binary is
a build artifact rather than an original**. The moment someone paints over a
plate by hand, that property is gone and the project is in option E without
having chosen it. This should be a rule, not a habit.

## 7. Wrinkles found

- **Uniforms silently defaulting.** The depth encoder's `z_near_enc`/`z_far_enc`
  were not set on the swapped materials, so it used its declared defaults and
  clamped most of the room to "infinitely far". The plate rendered without
  error and looked plausibly empty. Shader uniforms that must be set should
  have no sensible default.
- **Stale imports.** A regenerated `.tscn` needs `--headless --import` before it
  takes effect; skipping it renders the previous version with no warning. Cost
  one confusing black frame.
- **`KEEP_HEIGHT` and aspect.** Setting the orthographic `size` to
  `ROOM_H * cos(tilt)` squeezed the plate horizontally by 1/cos and destretched
  everything. For a plate with square pixels, the camera's *horizontal* extent
  must equal `ROOM_W`, which under `KEEP_HEIGHT` means `size = ROOM_H`.
- **Hand-written `Transform3D` bases.** Suspected transposed, and were not —
  but the suspicion cost real time. `bake.gd` now sets the camera by position
  and rotation and prints the resulting basis.
- **Pixel-counting a character by colour does not work.** The plate is full of
  blue-grey window light and the count came back larger than the character.
  Render twice, once with the character hidden, and diff.
- **MSAA must be off for the depth pass.** Antialiasing blends depth values
  across silhouettes and invents surfaces that are not there.

## 8. What this does not yet prove

- **One room only.** Whether `build_corridor_3d.py` generalises past the
  corridor is untested. The `PLACEMENT` table and `_structure()` are corridor-
  shaped; the hall is a tall atrium and will stress both.
- **No sprite atlas.** Characters are still `Polygon2D`. Atlas import settings,
  filter mode and compression — named in R1 as the tedium — remain untouched.
- **No animation.** Section 2 of the plan (live 3D character vs baked sprite
  sheet, and matching character lighting to the baked plate) is entirely
  unexplored, and the lighting match is the ugliest problem in this pipeline.
- **The courtyard is a stand-in.** Three emissive planes placed by target
  screen row, not real geometry. The two-way window view from section 5 of the
  main notes is not yet earned.

## 9. Files

```
bake/build_corridor_3d.py   reads the room file, emits the 3D bake scene
bake/bake.gd                two-pass render: colour plate, then depth plate
bake/bake_meta.json         projection constants; single source for runtime
shaders/depth_encode.gdshader   linear camera distance -> greyscale
shaders/occlude.gdshader        per-fragment discard against the depth plate
scripts/plate.gd            loads meta, builds the occlusion material
scripts/room.gd             +plate support; hides block art, keeps collision
tests/plate_test.gd         38 checks: imports, registration, occlusion
tests/compare_capture.gd    before/after frames from one camera
```

Rebuild: section 7 of the main notes, then

```bash
python3 bake/build_corridor_3d.py
godot --headless --import
xvfb-run -a -s "-screen 0 640x360x24" godot --rendering-driver opengl3 res://bake/bake.tscn
xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 res://tests/plate_test.tscn
```
