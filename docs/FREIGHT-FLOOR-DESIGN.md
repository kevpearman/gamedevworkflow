# Freight Receiving floor: room-by-room design (living doc)

Worked through with Kev in the "Design the Freight Receiving floor" thread,
starting 19 Dec 2026. Builds on `ZONE-1-FREIGHT.md` (floor identity, area
colours, modular shell, layout rules). Status tags: **DECIDED**, **AGREED IDEA**
(keep and refine), **PROPOSED** (waiting for Kev).

## Floor structure

- **DECIDED:** rooms follow the real goods-in order, **Dock > Scan > Sort >
  Store > Lift**, with some leeway. Side rooms (break room, servers, cage,
  boiler, maintenance) hang off that spine.
- **DECIDED:** the entry and exit change per run, so no two runs play the same.

### Room size and scrolling — DECIDED direction (Kev, 19 Dec), sizes PROPOSED

Rooms are bigger than one screen. The camera follows the runner inside the
room (with a little lookahead towards the aim), clamped to the room's edges;
doors still lock Isaac-style. One screen at 1920x1080 is about **18 x 10 m**
(105 px per metre).

| Size | Screens | Real size | Used for |
|---|---|---|---|
| Small | 1.5 x 1.5 | ~27 x 15 m | Offices, break room, stash, lift lobbies |
| Standard | 2 x 2 | ~36 x 20 m | Loading Bay, Scanning, Storage, servers |
| Large | 3 x 2 | ~54 x 20 m | Sorting Hall, boiler room |
| Corridor | 3 x 1 or 1 x 3 | ~54 x 10 m | Maintenance tunnel, fillers |

What it needs: off-screen enemy markers at the screen edge, a minimap,
pillars and walls between camera and runner fade out (same as catwalks), and
room data/bakes that handle bigger floors. The two prototype rooms are
one screen and will be rebuilt anyway.

### Room count — PROPOSED

About **12-14 rooms on the map**, of which a player sees **8-10** (5-6 on the
critical path plus a few side rooms). Roughly 1 minute a room = ~10 minutes a
floor.

| Kind | Count | Examples |
|---|---|---|
| Set pieces (entry/exit variants, boss on the zone's last floor) | 2-3 | Lorry bay, vent drop, freight lift, stairwell |
| Floor-unique spine, random inside | 3-4 | Goods-In Scanning, Sorting Hall, Storage, Loading Bay |
| Side specials (drawn from a pool each run) | 2-3 | Servers, break room relay, black market, boiler predator, secret stash |
| Repeatable fillers (shared across zone 1, redressed) | 4-5 | Corridors, storage aisles, small offices, maintenance runs |

Authoring: ~3 layouts per filler and 2 per spine room keeps runs fresh,
so roughly 20-25 room layouts for the floor over time.

**DECIDED (Kev, 19 Dec):** Freight Receiving is a **single floor**: it's too
specialised to repeat higher up. Other biomes can repeat across several
floors, with more optional rooms and objectives to keep them fresh.
Floor length and floor count are **revisited after playtest timings**, once
more gameplay is in (`GAME-DESIGN.md`'s 4 zones x ~3 floors and 20-40 minute
run are not settled).

### Entry variants (one per run) — AGREED IDEAS

| Entry | How it plays |
|---|---|
| Lorry bay | Walk in through the open roller door behind a lorry being unloaded. Loud, standard start. |
| Vent | Drop out of a wall vent into a patrolled room. Stealth start, bonus for staying unseen. |
| Inside a crate | Arrive as freight; the crate opens mid-Storage. Starts deeper in, but surrounded. |

### Exit variants (one or two open per run) — AGREED IDEAS

| Exit | How it plays |
|---|---|
| Freight lift | Big, slow, heavy duty. Needs the manifest hacked or a keycard; hold the platform while it rises. |
| Personnel lift | Quick. Needs a staff ID from a guard or a hack at the call panel. |
| Stairwell | No key, but the fire door alarms: next floor starts on alert. |
| Parcel chute / dumbwaiter | Cramped climb that skips a room upstairs. |

Each exit sits in a different part of the floor, so the route changes too.

## Living floor: staff at work — AGREED IDEA (Kev, 19 Dec)

Non-combat staff go about their jobs and react when they see the runner.

- **Jobs as loops:** each room has work spots (desk, forklift, conveyor,
  pallet bay) that staff move between, using Mixamo clips (carry, type,
  push trolley, lean and chat, smoke break).
- **Reactions:** on seeing the runner or hearing a shot they freeze, then
  either flee to the nearest exit, cower behind cover, or run for a wall
  **alarm panel**. Reaching it raises the floor alert. Stopping them (scare,
  stun, hack the panel first) prevents it.
- **Ties to existing systems:** noise draws enemies; harming staff adds to
  the trace timer (corp security cares more about witnesses than bodies).
- **Cost:** one rigged worker in Tripo (~95 credits) with colour/headgear
  variants (hi-vis, overalls, clerk shirt), plus Mixamo clips. A forklift
  driver reuses the forklift prop.

## Rooms

### 1. Loading Bay — DECIDED (Kev, 19 Dec)

- **Corp purpose:** lorries reverse up to the dock, the shift unloads
  pallets, a clerk checks them against the manifest, forklifts move them on
  to scanning.
- **Layout:** west wall = two dock doors with bumpers; one has a lorry backed
  in mid-unload, one is shut. Each door's up/down panel is on the wall beside
  it. A painted forklift lane runs west to east to the exit. Staged pallets
  sit in marked bays along the north wall. Glass-fronted dock office in the
  NE corner: desk faces the window over the dock, chair behind it, CRT on
  the desk facing the chair (this is the hack terminal; it runs the doors).
  Forklift parked at its charger on a wall. One dock leveller is lifted for
  repair: the dash-over-pit obstacle.
- **Staff:** two dock hands unloading, forklift driver, clerk in the office.
- **Story:** lorry half-emptied, cold coffee in the office, door 2's warning
  light flashing.
- **Tripo (new):** dock bumper/leveller plate, dock door control panel,
  office desk, office chair, desk CRT terminal, pallet jack, forklift
  charger, shrink-wrapped pallet of boxes. Reuses crates, drums, pallets,
  forklift, lamps, pillars, railing.

### 2. Goods-In Scanning (security hub) — DECIDED (Kev, 19 Dec)

- **Corp purpose:** customs-style checkpoint. Every pallet from the dock is
  X-rayed before it goes further into the tower; flagged goods are diverted
  to the Quarantine Cage. Staff also badge in here.
- **Layout:** two lanes with a guard booth between them.
  - *Freight lane (north):* roller conveyor from the dock door (west) runs
    through a boxy X-ray tunnel mid-room and out east to Sorting. A diverter
    branch turns north to a mesh door: the Quarantine Cage.
  - *Staff lane (south):* turnstile, walk-through scanner arch and badge
    reader on the wall beside it.
  - *Guard booth (centre):* raised, armoured glass on both sides, desk facing
    the X-ray screens, chair, CRT bank on the back wall showing camera feeds.
    Keypad door at the back. Cameras in the corners.
- **Security hub:** the CRT bank. Hack it from the booth (or from the cable
  junction outside, slower) to kill the floor's cameras and reveal the map;
  shoot it to do the same, loudly.
- **Ways through:** fight the booth guards (they fire through slots); hack
  from outside; crawl through the X-ray tunnel along the conveyor (sets off
  the scanner unless it's hacked first).
- **Staff:** scanner operator in the booth, guard at the turnstile, worker
  pushing a pallet jack through.
- **Story:** the X-ray screen is frozen on a crate holding something odd
  (a body shape? a gun?), and a magazine is left open on the desk.
- **Tripo (new):** X-ray scan tunnel, straight roller conveyor (reused in
  Sorting), walk-through scanner arch, turnstile, wall CRT monitor bank,
  badge reader, ceiling security camera, wall alarm panel (reused on every
  floor for the staff alarm). Booth walls built from shell kit glass panels.
  Reuses desk, chair, junction box, pallet jack.

### 3. Sorting Hall (combat, large 3x2) — PROPOSED

- **Corp purpose:** pallets are broken down into cartons and routed by
  conveyor to each tower department.
- **Layout:** the conveyor from Scanning enters west and splits into three
  parallel lines running east. Chutes along each line drop into labelled roll
  cages (LABS, EXEC, FOOD COURT). Packing stations at the line ends: table,
  scale, label printer, tape. Painted walkways between the lines. A catwalk
  runs along the north wall and crosses the lines mid-hall, reached by
  stairs at one end and a ladder at the other. On it, the line-control cabin
  overlooks the floor: desk faces the window, chair behind it, CRT on the
  desk (the hack point: stop, start or reverse the lines).
- **Gameplay:** conveyors are moving floors that carry the runner, enemies
  and crates (moving cover); hacking reverses or stops them. Catwalk = upper
  layer to shoot down from. Ways through: fight across the lines, go over on
  the catwalk, or hack the lines and ride them.
- **Staff:** three or four pickers at stations, supervisor in the cabin.
- **Story:** one line is jammed, cartons piled up, an amber beacon
  spinning, a split carton spilling its contents.
- **Tripo (new):** catwalk section, stair section, wall ladder, conveyor
  chute/diverter, roll cage, packing station, carton pile, rotating warning
  beacon. Reuses roller conveyor, desk, chair, CRT, pillars, lamps.

### 4. Storage — next
