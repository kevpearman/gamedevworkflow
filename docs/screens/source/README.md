# Portraits and screen hardware

Scripts that make the faces and the panels in `../`. They need Python 3.13 and two downloads,
neither kept in this repo.

1. `pip install bpy numpy pillow` (Blender as a Python module, version 5.3.1 was used)
2. The public-domain (CC0) human data: `npm pack ara3d-data@1.4.0`, unpack it, and set
   `HUMAN_DATA` to its `package` folder. Only its data files are read.
3. Set `PORTRAIT_WORK` to a scratch folder. Renders go to its `r`, `p` and `b` folders.

| Command | Makes |
|---|---|
| `python portrait.py pell neutral,grim 1 40` | Heads: names, expressions, scale, quality |
| `python game_model.py guard:-60,shell:100 720 840 24 idle 200` | The guard or Shell, turned by that many degrees |
| `python tint.py` | Greyscale and amber, cyan or green versions of every head |
| `python screens.py call,rack 1 12` | A screen's panels, without words |
| `python feeds.py`, then `python van_top.py 1 14` | The van, from the game's camera. Run `tint.py` and the guard first |
| `python van.py main 1 14` | The title street |

- **Change a person** in `people.py`. Pell's hair, beard and jacket are in `pell.py`. **Glasses, hats, headsets** are in `worn.py`.
- `van.py` and `van_top.py` also need Poly Haven models (CC0, glTF, 1k) in the scratch folder's `ph`:
  metal_office_desk, vintage_radio_transceiver, metal_stool_01, metal_tool_chest,
  desk_lamp_arm_01, retro_multimeter, circuit_board, boombox, cassette_player,
  caged_hanging_light, drawer_cabinet, vintage_electric_kettle, potted_plant_04,
  wooden_crate_01, plastic_crate_01, Television_01, korean_fire_extinguisher_01,
  concrete_road_barrier, trashbag, old_tyre, water_manhole_cover.
- `screens.py` reads two extra pictures, `p/dead.jpg` and `p/eye.jpg`, for the lost-signal
  and drone screens.
