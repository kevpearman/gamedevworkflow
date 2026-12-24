# Guard, falling

The Tripo guard's three deaths (`../anims/SOURCE.md`) in 416 px cells, because a body lying down was
cut off by the 320 px cells in `../guard_topdown/`. Same camera and scale.
Source model and licence: `../guard/SOURCE.md`. Re-bake (about a minute):

    xvfb-run -a -s "-screen 0 1280x720x24" ./Godot_v4.7.2-stable_linux.x86_64 \
      --rendering-driver opengl3 res://bake/sprite/sprite_bake.tscn \
      -- config=res://bake/sprite/guard_fall_topdown.json
