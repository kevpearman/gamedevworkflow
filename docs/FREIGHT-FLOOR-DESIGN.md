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

### 1. Loading Bay — PROPOSED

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

### 2. Goods-In Scanning — next
