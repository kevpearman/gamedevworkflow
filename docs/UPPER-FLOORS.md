# The tower above Freight Receiving (draft, 23 Dec 2026)

**DECIDED (Kev, 24 Dec): a run is 7 floors, and the exit you take picks the next
one.** Everything else is PROPOSED unless marked DECIDED. Names and floor numbers are placeholders.

- This doc: the whole tower at a glance, how floors connect, run length, assets.
- Room by room: [UPPER-FLOORS-ROOMS.md](UPPER-FLOORS-ROOMS.md).
- The first floor is designed separately in `FREIGHT-FLOOR-DESIGN.md`.
- This replaces the zone table in `GAME-DESIGN.md` section 2.
- Prompts for the essential models: [UPPER-FLOORS-TRIPO.md](UPPER-FLOORS-TRIPO.md).

![The tower at a glance](upper-floors/tower-stack.png)

## The tower at a glance

The Spire is about 120 storeys. A run visits **7 floors and 4 bosses**, because
the lifts only stop where the runner can force them to.

| Step | Floor | What it is | What makes it play differently |
|---|---|---|---|
| **Zone 1: Undercroft** | | *Dirty, amber, underpaid* | |
| 1 | **Freight Receiving** (DECIDED, one floor) | Goods come in | Conveyors, crates, forklifts |
| 2 | **The Plant** *or* **Motor Pool** | Burns the tower's rubbish for power / keeps its vehicles | Cut the power / car alarms and cover you can move |
| Boss | Lower Lift Lobby | | Security chief in a cargo loader |
| **Zone 2: The Public Face** | | *Neon, glass, rain on windows* | |
| 3 | **Concourse** *or* **Offices** | Shops and food for residents / desk work | Crowds / glass and long sightlines |
| 4 | **Offices**, a different department | | |
| Boss | Sky Lobby | | Twin bodyguards |
| **Zone 3: What They Really Make** | | *Cold, clean, cyan* | |
| 5 | **Labs** *or* **Proxy Works** | Research / the factory that builds the bodies you pilot | Airlocks and gas / dormant bodies that wake up |
| 6 | The one you didn't pick, *or* a second **Labs** wing | | |
| Boss | Test Range | | Prototype combat android |
| **Zone 4: The Top** | | *Warm, quiet, expensive* | |
| 7 | **Executive Floor** | Where the board lives and meets | Silent carpet, elite guards, secret staff passages |
| Final | Penthouse and Roof Pad | | The big boss |

**Two places found later:**

- **The Old Precinct.** The tower was built around an old civic building and
  sealed it in. It would sit in zone 1 as a third choice for step 2. It uses the
  old atrium look and fits "retro-fitted old stone" in `ART-DIRECTION.md`.
- **The Core.** The comms and mast room at the very top, reached by beating the
  final boss. It holds the sixty copied staff's racks and the desk where the
  runner's copy works. It's a story room, not another fight.

**Why floors change between runs:** the building's facilities staff move
partitions and re-lock doors after every breach (`STORY.md`). Fresh plaster,
stacked partition panels and "we've moved!" signs can show it.

## The climb tells a story without words

Going up, you see who the tower is for. Freight workers never see daylight.
Office staff get a window. Labs get clean air. The top gets silence. Light,
floor surface and staff behaviour all change with height:

| Zone | Light | Underfoot | Noise you make | Staff when they see you |
|---|---|---|---|---|
| Undercroft | Amber sodium, steam | Concrete, steel grating | Grating is loud | Slow to report; they aren't paid enough |
| Public Face | Amber CRTs, shop neon, rain through glass | Tile, carpet tiles | Normal | Panic and run in crowds |
| What They Make | Cyan and white, no shadows until you break a lamp | Sealed vinyl | Footsteps carry | Lock the airlock first, then call it in |
| The Top | Low brass lamps, city glow | Deep carpet, marble | Carpet is silent, marble is loud | Trained: straight to the silent alarm |

Palette stays inside `art/palette.hex`. Red is still only for danger.

## How floors connect

**Your exit is your next entrance.** The four agreed exits from Freight
Receiving run the whole height of the tower, dressed for each floor. One or two
are open on each floor per run, in different corners of the map.

| Route | How you take it | Where you arrive | Usually leads to |
|---|---|---|---|
| **Freight lift** | Loud. Hack or keycard, then hold the platform | Service side, enemies already facing the lift | Motor Pool, Concourse, Proxy Works |
| **Personnel lift** | Staff ID or call-panel hack | Front door: reception or gatehouse | Offices, Labs |
| **Stairwell** | Nothing needed, but the door alarms | A side corridor. Trace goes up and the first room is awake | Any |
| **Crawl** (chute, riser, dumbwaiter, duct) | Find it first; cramped, no shooting | Hidden, mid-floor, skips the first room | Plant, Labs |

The call panel shows where each open exit goes, so taking an exit is a choice
between a floor you want and an entrance you want. That gives the feel of
picking a door in Hades, using lifts and stairs that make sense in the building.

Zones 1 to 3 end at a **lift transfer**, because tall towers really do split
their lifts into stacks. The boss holds the transfer. Beat it once and later
runs can start there (the shortcut already in `GAME-DESIGN.md`).

One-off local exits, for flavour: the **window cleaners' cradle** outside the
Offices in the rain, and a **shipping pod** out of Proxy Works.

## Run length

Estimates only, to check against playtest timings. They assume Freight
Receiving's ~10 minutes, about 6 minutes for each floor above it (6-7 rooms
seen), 2 minutes a mini-boss and 5 for the last boss.

| Start | Full climb |
|---|---|
| Street | ~57 min |
| After zone 1 boss | ~39 min |
| After zone 2 boss | ~25 min |
| After zone 3 boss | ~11 min |

Four zones of three full-size floors, as first drafted, would be about two
hours. That is why upper floors are smaller and a run sees 7 of them.
A street-to-roof climb still overshoots the 20-40 minute target; most runs will
end early or start from a shortcut. If it drags, cut step 4 or step 6 first.

## Rules every floor follows

Carried over from Freight Receiving (DECIDED there): real working order, props
where they would really be, entry and exit vary per run, staff doing their
jobs, rooms bigger than a screen. In addition:

1. **9-11 rooms on the map, 6-7 seen.** Four to six spine rooms in working order
   (some runs skip one), the rest are side rooms drawn from a pool.
2. **One signature hazard or toy per floor**, taught in its first room, used
   hard in its largest.
3. **One new enemy per floor**, so the roster grows as you climb.
4. **One hub, one relay, and at least two ways through** every locked room.
5. **Repeating floors change department, not just layout.** See Offices and Labs.
6. **Optional objective** on every floor above Freight, one line on arrival,
   with a real reward. This is what keeps repeated floors fresh.

7. **Being spotted locks the room** (DECIDED by Kev, 24 Dec; details in
   `RUN-GAMEPLAY.md` section 7). Rooms start calm, with staff at work and doors
   open. Only ambush, elite and boss rooms lock as you enter. On these floors
   that means the four boss arenas and the Boardroom (elite guards), plus any
   room that rolls an ambush that run. That list is PROPOSED. Any other room can
   be crossed unseen, including the Boot Hall.

## Floor cards

| Floor | Working order | Signature | New enemy | Staff | Optional objective |
|---|---|---|---|---|---|
| **Plant** | Refuse Intake > Furnace Hall > Turbine Hall > Switchgear > Riser | **Power.** Trip breakers to darken rooms, kill turrets, open mag-locks | Turret, drones in groups | Stokers, engineers | Shut down turbine 2: the next floor starts in the dark |
| **Motor Pool** | Ramp Gate > Staff Parking > Workshop > Charging Hall > Dispatch | **Vehicles.** Alarms lure guards, cars roll when the brake is hacked | Riot trooper | Mechanics, drivers | Steal the courier van's manifest: marks a vault upstairs |
| **Concourse** | Street Gate > Grand Plaza > Arcade Row > Food Court > Resident Gates | **Crowds.** Holster and blend in; shoot and they stampede | Riot squads with a drone | Shoppers, cooks, cleaners | Reach Resident Gates without the crowd panicking |
| **Offices** | Reception > Open Plan > Meeting Suite > Records > Corner Offices | **Glass and blinds.** See through it, shoot through it, everyone hears it break | Cyber hound; heavy on the second visit | Night shift, cleaners | Per department |
| **Labs** | Decon Airlock > Wet Lab > Cold Store > Observation > Containment | **Airlocks and gas.** Seal, vent or flood a room | Spider mine, swarm | Technicians | Release or destroy the specimen |
| **Proxy Works** | Moulding > Frame Line > Fit-Out > Boot Hall > Quality Range > Packing | **Bodies.** Dormant ones wake; you can repair or swap yours | Lab prototype | Few people, mostly machines | Copy a chassis pattern (unlocks a body type) |
| **Executive** | Private Lobby > Gallery > Dining > Boardroom > Residence | **Quiet.** Silent carpet, staff passages, silent alarms | Elite guard | Butler, chefs, residents | Take the board minutes (story) |

## Repeating floors

**Offices** is seen once or twice a run, so it is built as one kit with
departments. Each one swaps the props, the objective and one room:

| Department | Twist | Special room | Objective |
|---|---|---|---|
| **Claims** | Paper everywhere, tall stacks as soft cover | Call floor with ringing phones that mask noise | Approve one claim they buried |
| **Accounts** | Cash and safes, more cameras | Counting room | Skim the payroll run (paydata) |
| **People** (HR) | Interview rooms, one-way mirrors | Termination suite | Find the runner's own personnel file |
| **Legal** | Dark wood, few staff, best guards | Evidence library | Shred the warrant: lowers the trace |

**Labs** has two wings: **Biotech** (tanks, cold, hounds) and **Weapons**
(plinths, turrets, blast doors).

## Assets and credits

Prices as before: 60 credits a prop, about 95 a rigged character. Tier 1 is
what each floor needs to read as itself. Anything already on the Freight list
(desk, chair, CRT, card reader, alarm panel, camera, monitor bank, turnstile,
scanner arch) is reused and not counted here.

| Floor | Tier 1 props | Tier 2 props |
|---|---|---|
| Plant | Furnace front, turbine generator, switchgear cabinet, valve manifold, pump unit, water tank | Gauge panel, battery rack, grab claw |
| Motor Pool | Corp saloon car, armoured van, charging post, tool chest | Engine on stand, tyre stack, wash brush |
| Concourse | Noodle stall, food court table set, planter, info kiosk, shop mannequin | Statue, cleaning cart |
| Offices | Corner desk, filing cabinet, photocopier, reception counter, meeting table, server rack | Water cooler, pot plant, coffee machine, floor safe |
| Labs | Lab bench, fume hood, specimen tank, cryo cabinet, body scanner | Gas cylinder rack, steel trolley, hound kennel |
| Proxy Works | Robot arm, moulding press, calibration cradle, shipping pod | Limb bin, spray booth, test dummy |
| Executive | Boardroom table, sofa, sculpture, bar, executive desk, aquarium | Grand piano, bed, wine rack, framed painting |

**Totals:** 36 Tier 1 props (2,160 credits) plus two new rigged characters,
a civilian and a lab technician (~190), comes to **~2,350 credits**. Tier 2 is
22 more props (1,320). With Freight's Tier 1 (~815 now its racking is built in
code) that is ~3,165 of the 5,950 credits Kev had on 19 Dec, leaving
~2,785 for enemies, bosses and the player's body. Kev thinks those credits
expire on 1 January 2027 (not confirmed).

**Built in code, no credits:** decon arch, body rail, barrier arm, car lift,
cubicle partitions, shelves, ladders and other thin or open shapes, because Tripo
hung on Freight's racking. Among Tier 2, the hound kennel and wine rack go the
same way if they're made.

Vehicles were the weakest models in the earlier Tripo tests, so make one saloon
car first. If it fails, Motor Pool drops back to parked cars under dust covers.

## Build order

1. Finish **Freight Receiving**.
2. **Offices.** Seen most often, shows the first big change of look, and shares
   its desk, chair and CRT with Freight.
3. **The Plant.** Mostly reuses Freight's pipes, catwalks and walls.
4. **Labs**, then **Executive**. That gives one full street-to-roof climb with
   no choices yet.
5. **Proxy Works**, **Concourse**, **Motor Pool** add the choices. Crowds are
   the most new code, so Concourse can wait.
6. Locked floors last.

## Open questions for Kev

1. Does the tower building the bodies you pilot (Proxy Works) fit the story?
2. Final boss: the arena is built for the story draft's founder in the Topping
   Rig, which Kev hasn't confirmed. It would suit another boss too.

## Fit with the other drafts

Kev picked story direction A, "Still at Work", for now (DECIDED 23 Dec). Most
details in `STORY.md`, `TEAM.md` and `UPGRADES.md` are still proposals. These
rooms already have a place for them:

| Their idea | Where it goes |
|---|---|
| "Gaffer" Boyle, zone 1 boss who later joins | Lower Lift Lobby |
| Copied staff at work | Records (Offices), Data Lab (Labs), Study (Executive) |
| The staff clinic that scanned people | Walk-in Clinic (Concourse) |
| Kit Sorley's hunters | Arrive by the floor's nearest lift, never out of thin air |
| Stray, met after the zone 3 boss | Test Range |
| Designer of the service bodies, Carrier chassis | Pattern Vault (Proxy Works) |
| The runner's personnel file (lead 4) | Records, in the People department |
| Old Precinct clues (lead 6) | Ash Tunnel (Plant), then the evidence library (Legal) |
| Executive deck part | Data Lab (Labs) |
| Final boss in the Topping Rig | On display in the Penthouse, so you see it before you fight it |
| The runner's copy, "Dayshift", and the copies' racks | The Core |

A lead's room must turn up within two runs, so the exit panel should mark which
floor holds it. Otherwise a player could keep missing it by picking the other lift.

**Combat** (`RUN-GAMEPLAY.md`) already uses this stack: its enemies and hazards
are first met on the floors listed here. It also asks for one new machine to jump
into per floor. Suggested:

| Floor | Machine | Good for |
|---|---|---|
| Plant | Overhead grab | Lift cover or guards out of the way |
| Motor Pool | Parked van | Ram, or block a lane |
| Concourse | Cleaning robot | Cross the crowd unnoticed |
| Offices | Mail trolley robot | Goes through every locked office |
| Labs | Glovebox arms, specimen drone | Work inside a sealed or gassed room |
| Proxy Works | Dormant body | A second body for a few seconds |
| Executive | Serving robot | Nobody at the top looks at the staff |
