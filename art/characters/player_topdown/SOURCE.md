# Player action set

The Tripo courier (stand-in, see `../courier_tripo/SOURCE.md` for its licence
note) with the guard's Mixamo clips (`../guard/SOURCE.md`). `player_fall_topdown/`
is his fall, in bigger cells. Re-bake after changing the model or a clip:

    xvfb-run -a -s "-screen 0 640x360x24" ./Godot_v4.7.2-stable_linux.x86_64 \
      --rendering-driver opengl3 res://bake/sprite/sprite_bake.tscn \
      -- config=res://bake/sprite/player_topdown.json

The gun is the placeholder SMG until there is a model for it.
