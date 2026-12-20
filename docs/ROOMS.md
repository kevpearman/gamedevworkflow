# Room catalogue: first draft (19 Dec 2026)

This is a draft for Kev to review. It supports `GAME-DESIGN.md` section 9.

Floors are built from **hand-made rooms shuffled each run** (Isaac-style),
plus **fixed set pieces**. Every room is authored once and reused across
floors, with randomised enemy spawns, loot and quirks.

## Room sizes

Measured in screens at 1920x1080, top-down:

- **1x1:** standard room.
- **2x1 / 1x2:** long halls and corridors.
- **2x2:** big rooms such as atriums, labs and boss rooms.
- **L-shapes:** these come later.

## Height layers (top-down that isn't flat)

These are inspired by Arkham Asylum's predator rooms. Each room can use some
of these layers:

- **Floor:** the main layer.
- **Catwalk or mezzanine:** an upper layer. You can shoot down from it, and
  enemies below have trouble seeing you there. Reached by ladders, stairs or
  a grapple.
- **Vents and crawlspaces:** a hidden layer under the floor or walls. It
  joins rooms and lets you skip doors, but you can't shoot from inside.
- **Drop holes:** a broken floor or a lift shaft. You fall to the room below.
  One-way. It's a shortcut or an escape.
- **Low cover:** desks, crates and rails. They block shots and can be vaulted.

Rendering: the bake rig already handles a fixed camera. Upper layers are
drawn over the floor and fade out when you're under them.

## Room types

| Type | What happens | Per floor |
|---|---|---|
| **Entry** | Elevator or stairwell arrival. Safe, no enemies | 1 |
| **Combat** | Doors lock until cleared or hacked open. The basic room | 4-8 |
| **Predator** | Arkham-style. Guards patrol, and you have catwalks, vents and lights to use. Clear it silently for a bonus; a gunshot turns it into a combat room | 0-1 |
| **Security hub** | Hack or destroy it to switch off the floor's cameras and reveal the map | 1 |
| **Server room** | The hacking minigame. Paydata and programs | 0-1 |
| **Black market** | A hacked vending terminal or a fixer's drop. Spend scrip | 0-1 |
| **Relay point** | Plant a relay: respawn point and jack-out point | 1 |
| **Vault** | Locked loot. Needs a keycard, a big hack or explosives | 0-1 |
| **Secret** | Reached through vents or a breakable wall. Rare loot or story fragments | 0-1 |
| **Corrupted** | Returnal-style. Strong loot that carries a malfunction | 0-1 |
| **Exit** | Elevator or stairs up. Needs a keycard or a hack | 1 |
| **Boss** | The zone's last floor only. A fixed set piece | 1 per zone |

Deus Ex rule: every combat, predator, vault and exit room has **at least two
ways through**. Pick from guns, hacking, stealth and an alternate route
(vent, drop hole, side door).

## Fixed set pieces

- **Loading dock (intro):** the first room of every run. It teaches the
  basics and leads to zone 1. The van is visible outside.
- **Zone boss floors:** one hand-made floor per zone.
- **Penthouse:** the final boss arena.
- **Elevator shaft:** a transition between zones. Possibly a short event
  where the lift is attacked on the way up.

## Floor generation (draft)

1. Place Entry and Exit at least 4 rooms apart.
2. Fill the main path with combat and predator rooms.
3. Hang side rooms off the path: security hub, relay, shop, vault.
4. Link vent routes between some rooms. A secret room goes at the end of one.
5. Check every floor with the room-graph solver (D3/R2): the exit has to
   be reachable without secrets.

## Zone 1 starter set (first build target)

About 12 rooms is enough for a vertical slice:

- 1 entry, 1 exit, 5 combat (one 2x1), 1 predator, 1 security hub,
  1 relay, 1 vault, 1 secret
- Kit pieces: concrete walls, roller shutters, crates, a forklift, pipes,
  a catwalk, a vent grate, sodium lamps.
