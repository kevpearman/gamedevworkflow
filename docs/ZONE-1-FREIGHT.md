# Zone 1, floor 1: Freight Receiving (draft, 19 Dec 2026)

Proposal for Kev to review. It fits `GAME-DESIGN.md` (zone 1 = sublevels:
loading dock, parking, maintenance) and `ROOMS.md` (room types, the starter set
of about 12 rooms). Map: [zone1-freight-map.png](zone1-freight-map.png).

## What this floor is for

**Spire Logistics, Goods-In.** Everything the arcology consumes arrives here by
truck: food, parts, lab supplies, and things that never appear on a manifest.
Freight is unloaded, scanned, sorted, stored and sent up the freight elevators.
It runs around the clock on a skeleton crew, under-lit and badly maintained,
because nobody important ever comes down here.

That gives the floor one coherent identity:

- **Look:** industrial and functional. Corrugated cladding, painted concrete
  block, steel pillars, hazard stripes, amber sodium lamps. Cold light only
  comes from corporate tech: cyan CRTs, scanners, the vending machine.
- **Story hooks:** the runner gets in through the dock because freight is the
  tower's weak point. The Quarantine Cage holds seized goods (good loot). The
  Smuggler's Stash shows the crew has been running a side business.
- **Enemies:** dock security guards, hover drones, cameras. The zone boss (the
  security chief in a cargo loader mech) fits the freight theme.

The other zone 1 floors could be **Parking** (cars, ramps, booths) and **Plant**
(boilers, generators, water). They'd use the same shell with different dressing.

## Rooms (example layout; floors reshuffle each run)

| Room | Type | What it is in the corp | Dressing |
|---|---|---|---|
| Loading Bay | Entry (set piece) | Trucks back up to the roller doors | Forklift, drums, crates, roller doors |
| Overflow Storage | Combat | Freight that's waiting to be sorted (the slice's "Storage B") | Crates, stacks, counters, hack terminal |
| Quarantine Cage | Vault | Seized and flagged goods behind mesh | Mesh cage, tagged crates, evidence bags |
| Sorting Hall (2x1) | Combat | Conveyor lines that route parcels | Conveyors, catwalk above, scanner gantry |
| Goods-In Scanning | Security hub | Customs-style checkpoint, guard booth | Scanner arch, CRT bank, turnstile |
| Crew Break Room | Relay | Where the night shift hides | Lockers, vending, table, couch |
| Old Locker Room | Black market | Disused; a fixer's drop | Broken lockers, hacked terminal |
| Manifest Servers | Server room | Logistics database: what goes where | Server racks, cable trays |
| Boiler Room | Predator | Plant that heats the lower floors | Boiler, tanks, valves, steam |
| Maintenance Tunnel (2x1) | Combat | Service corridor behind the walls | Pipes, junction boxes, vent grates |
| Smuggler's Stash | Secret | The crew's side business | Contraband, a cot, cash box |
| Freight Elevator | Exit | Up to zone 2 | Lift cage, call panel, keycard reader |

Main path: Loading Bay > Overflow Storage > Sorting Hall > Boiler Room >
Freight Elevator (entry and exit four rooms apart, per ROOMS.md).

## Making it modular

Every room = **shell + area + dressing set**, all data, baked by
`bake/room/room_bake.gd` (it already places Tripo props from room data).

1. **Shell (shared by every zone 1 room):** back wall, side walls with steel
   caps, pillars, wall lamps, lightbox signs, doors (roller shutter, security
   door, sealed roller door). Already built.
2. **Area colour (wayfinding, very corporate):** each area paints a colour band
   and a stencil code along the lower back wall, and its signs use the same
   colour. Freight = amber, Security = cyan, Plant = green, Staff = grey. One
   wall piece, tinted per area, gives coherence and variety at no extra cost.
3. **Back wall:** proposed modular version is painted concrete block on the
   lower part (where the colour band goes) and corrugated steel cladding above.
   It replaces the all-green corrugated wall, which reads more like a farm shed
   than a corporate tower.
4. **Dressing sets:** a short Tripo list per room type (see table). Shared props
   (crates, drums, pipes, junction boxes) are reused everywhere.
5. **Room templates:** a few layouts per type (cover positions, doors, height
   layers), so the floor generator can shuffle them.

## Layout rules: every prop has a reason to be where it is

Kev's point (19 Dec): the hack terminal stood in open floor, which nothing in
the real world does. Placement follows function first, then gameplay:

1. **Anchored to what it serves.** Wall equipment sits on or against a wall,
   wired to something (a terminal by the junction box or door it controls; a
   lamp over a work area; pipes run to the boiler). Cables and conduit show
   the connection.
2. **Furniture comes in sets, facing its user.** A desk has a chair on the
   working side, the screen faces the chair, and the lamp and clutter sit on
   the desk. Place the set as one unit, never the pieces alone.
3. **Work flow shapes the room.** Freight moves dock > scan > sort > store >
   lift, so forklift lanes stay clear and are marked on the floor; storage
   sits in rows along walls or in bays, not scattered.
4. **Security gets a screen.** Sensitive kit (terminals, servers, the
   quarantine cage) sits behind mesh, glass or a counter, or in a booth.
5. **Gameplay second, but always.** Cover still has to work for combat. When
   function and gameplay clash, find a reason (crates mid-unload, a
   toppled rack, a barricade the guards built) rather than placing at random.
6. **One story per room.** Each room shows what its shift was doing when the
   runner arrived (half-sorted parcels, a cold coffee, an alarm left on).

The room data will carry these as "sets" (for example desk + chair + terminal)
with a facing, so the bake places them together.

## Next steps (once Kev agrees the direction)

1. New back wall with the colour band, then retint the two slice rooms
   (Loading Bay = Freight amber, Storage = Freight amber with Security signs).
2. Tripo dressing for the next two rooms to build (suggest Sorting Hall and
   Crew Break Room).
3. Grow the slice along the main path.
