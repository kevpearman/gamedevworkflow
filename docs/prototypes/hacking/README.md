# Hacking minigame test page

Rules and reasons: `docs/HACKING.md`.

- `index.html`: open it in a browser to play. It needs the files beside it.
- `engine.js`: the rules, with no drawing in them.
- `sim.mjs`: automatic players. `node docs/prototypes/hacking/sim.mjs 2000 3` runs 2,000 boards of hack 3.
- `room.jpg`, `guard.png`: from the slice's Storage room and `art/characters/guard_topdown`.

Godot skips this folder because of the `.gdignore` file above it.
