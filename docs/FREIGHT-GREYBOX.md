# Freight Receiving greybox (19 Dec 2026)

Every room discussed so far, blocked out with labelled placeholder boxes so
the layouts can be walked before the Tripo models exist. Source of truth for
the design is `FREIGHT-FLOOR-DESIGN.md` (branch `claude/project-thread-bfzbn3`);
the greybox follows it.

Run: it is now the main scene (`scenes/greybox/freight_floor.tscn`), so F5
in the editor. The old two-room slice is still at `scenes/slice/slice.tscn`.

## What's in it

| Room | Size | Status | Notes |
|---|---|---|---|
| Loading Bay | Standard 2x2 | DECIDED | Lorry at door 1, door 2 shut with lifted leveller (pit), pallet bays, forklift lane, glass office NE (desk faces the window), forklift on charger. Safe room, lorry entry. |
| Goods-In Scanning | Standard 2x2 | DECIDED | Conveyor through the X-ray tunnel, diverter to the cage, raised glass booth with CRT bank (hack = open room), staff lane with arch, turnstile, badge reader. Vent entry. 3 guards. |
| Sorting Hall | Large 3x2 | DECIDED | Feed splits into lines A/B/C with roll cages and packing stations, jammed line B, catwalk + cabin drawn as an upper level. 4 guards. |
| Storage | Standard 2x2 | PROPOSED | Five racking rows, collapsed rack mid-room as cover, half-empty bay, forklift aisle, sealed roller door + card reader + terminal on the north wall, fenced high-value bay. Crate entry. 3 guards. |
| Quarantine Cage | Small 1.5x1.5 | Named only | First guess: three mesh pens, flagged crates, inspection table. Off Scanning's mesh door. |
| Personnel lift / Stairwell / Freight lift | Small 1.5x1.5 | AGREED IDEA | Exit rooms off Scanning, Sorting and Storage. One or two are open per run; closed ones are sealed. Stairwell raises the floor alert on entry. Stand in the green zone and press E. |

Workers (12, Kev's Tripo dock worker) walk loops between work spots, carrying boxes or walking, and play a job clip at each stop (tablet, rummage, smoke, wipe). They startle, run, hit the alarm, then hide; shot, they fall.
They notice the runner in a ~120 degree cone within 7 m (or within 2 m from
any side), stare for 0.6 s, then run for the room's alarm panel; a shot in
the room sends them straight away. Reaching the panel raises the floor alert
(HUD turns red). Nothing reacts to the alert yet.

## Controls

1 / 2 / 3 restart at the lorry / vent / crate entry. R restarts and re-rolls
the open exits. Tab shows the big map. E hacks and takes exits.

## Reading the boxes

Boxes are drawn in the game's 3/4 view: the light top face and darker front
together show height, the collision is the footprint at the bottom. Grey =
solid, brown = low (dash over), green stripes = conveyor (low for now, a
moving floor later), black = pit, blue outline = upper level (not walkable
yet, you walk underneath), see-through = glass and mesh. The floor grid is
1 m, brighter every 5 m. Tall boxes go see-through when you stand behind them.

## Not done yet (for later passes)

Upper level (catwalks, cabin), conveyors that move, glass that stops walking
but not bullets, guards firing through booth slots, alarm consequences,
off-screen enemy markers, keycards, side rooms beyond the cage, fillers.

Tests: `tests/greybox_test.tscn` (18 checks, headless). Review frames:
`xvfb-run ... res://tests/greybox_capture.tscn` writes `art/dbg_gb_*.png`.
