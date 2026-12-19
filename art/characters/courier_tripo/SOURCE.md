# Courier, Tripo version (bake-off throwaway): source record

| File | What |
|---|---|
| `source/courier.glb` | Tripo export, downloaded by Kev on 19 Dec 2026. 11k verts, 2k textures (basecolor, normal, roughness/metal), Mixamo-named 65-bone rig, clips `walk` (2.33 s) and `idle` (15.3 s) |
| `sheet_*.png`, `sheet_meta.json` | Built by `bake/sprite/sprite_bake.tscn -- config=res://bake/sprite/courier_tripo.json` |
| `comparison.png`, `walk_compare.gif` | Built by `bake/sprite/build_courier_compare.py` (review only) |

- Generated from the same street-courier prompt as the PixelLab courier
  (`art/characters/courier/source/pixellab_metadata.json`), via Tripo's
  image-first route, then reduced to ~10k polygons for auto-rigging.
- The pistol is part of the hand mesh (it bent during rigging). Real
  characters should be generated empty-handed with the gun as a separate model.
- **Licence:** depends on the Tripo plan the file was exported under. Free-tier
  models are public and non-commercial; paid plans are private with commercial
  use. Confirm before anything built from it ships.
- Godot renames the bones `mixamorig:X` to `mixamorig_X`; the config uses that.
- The model faces +X in the file (not glTF's +Z), hence `facing_yaw_deg: 0`.
