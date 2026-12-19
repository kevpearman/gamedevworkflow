# Courier, top-down bake

Built from `../courier_tripo/source/courier.glb` (see that folder's SOURCE.md
for origin and licence) by:

    xvfb-run -a -s "-screen 0 1280x720x24" ./Godot_v4.7.2-stable_linux.x86_64 \
      --rendering-driver opengl3 res://bake/sprite/sprite_bake.tscn \
      -- config=res://bake/sprite/courier_tripo_topdown.json

Rows are the 8 facings (0 = east, counter-clockwise), columns are 6 idle then
12 walk frames. The slice player uses `sheet_smooth_grade50.png`. Never
hand-edit; re-bake.
