# First playable version: what goes in, and in what order

Second draft for Kev, 24 Dec 2026. **Everything here is PROPOSED** unless marked DECIDED.
It picks from the other design docs and doesn't redesign them. Where two of
them disagree about what comes first, section 4 says which one this follows.

## 1. The short version

**DECIDED (Kev, 24 Dec): Freight and the van, no boss.** One floor and one van, played
over and over. You pick a body, fight or sneak through Freight Receiving, get out by
whichever exit is open, and spend what you banked. A run should take about 10 minutes.
Boyle and his cargo loader come straight after this version.

It has one question to answer: **when a run ends, do you want another go?**

- If yes, the rest of the tower is more of something that works.
- If no, we find out after one floor instead of seven.

**It's finished when:**

1. Kev plays five runs in a sitting because he wants to, not to test it.
2. Those runs felt different from each other.
3. Someone who has never seen it can finish a run without being told how.

## 2. What's in

| Area | In the first version | Already there |
|---|---|---|
| **Floor** | Freight Receiving: the 8 greybox rooms, plus the Crew Break Room (relay) | 8 rooms as grey boxes (PR 6) |
| **What changes each run** | 3 ways in, 1-2 of 3 exits, guard numbers and patrols, one possible ambush, salvage, the bodies on offer | Entries and exits |
| **Rooms** | Calm until you're spotted, then locked (DECIDED). Staff run for the alarm | Staff who spot you and run |
| **Body** | Courier. One life (DECIDED). Dash, second dash, bare strike, repair patches, last-second burnout | Moving, dash, health |
| **Guns** | Sidearm, plus SMG or shotgun found on the floor | One gun |
| **Hacking** | Quick hacks on doors, cameras, guards and drones. Bandwidth refills with kills | Hold E to open a door |
| **Machine to jump into** | Hover drone only. No warning when your body is found (DECIDED), with test switches for both warnings | Nothing |
| **Enemies** | Guard, hover drone, camera | Guard |
| **Trace** | One meter: Alert at 25, Lockdown at 50. At 75, an extra guard patrol stands in for the hunters | Nothing |
| **Salvage** | Pick 1 of 3, from six mods | Nothing |
| **The end of a run** | A last stand at the exit, different for each one (below) | Exit rooms you walk into |
| **Van** | A menu: 3 rolled Couriers (4 perks, 6 faults), six upgrades, progress saved | Nothing |
| **Story** | The opening call, 36 short radio lines shared by Mags, Pell and the copy, and Moss to rescue. Draft words: `SCRIPT-FIRST-PLAYABLE.md` | Nothing |
| **Sound** | Combat and movement sounds, one room ambience, the hold tune in two versions | Being built now |

### How a run ends without a boss

A run that just stops at a lift door would feel flat, so **the exit is the finale**.
Each one asks for something different, using ideas already in the designs:

| Exit | The last stand |
|---|---|
| **Freight lift** | Hold the platform for 40 seconds while it charges and guards arrive |
| **Personnel lift** | Needs a staff ID from a guard, or a hack at the call panel while you're exposed |
| **Stairwell** | No key, but the fire door alarms and a patrol chases you up |

Getting out pays a bonus, and the end screen shows what you banked. All three lead
home to the van for now.

### The six upgrades

| Upgrade | Paydata | Why this one |
|---|---|---|
| Bandwidth I | 40 | More hacking, felt at once |
| Plating I | 50 | +2 health, helps anyone who's stuck |
| Corner eye | 60 | Tests whether riding a drone blind is too harsh |
| Burst upload | 80 | Tests whether the relay is worth a detour |
| Second look | 90 | Tests whether choosing a body matters. Opens after Plating I |
| Hot loads I | 50 | +35% gun damage. On sale from the start until Boyle exists to sell it |

That's 370 in all. Prices are from `UPGRADES.md`. As a first guess, a typical run
should bank about 50, and getting out should add 40, so there's something to buy
after most runs and all six take about six or seven runs.

## 3. What waits

None of this is cancelled. It waits because it needs the loop to work first.

| Waiting | Until |
|---|---|
| Boyle and the cargo loader fight | Next, as soon as this version passes |
| Floors 2-7, and exits that choose the next floor | The first version passes. For now every exit leads back to the van |
| Rooms shuffled into a new order | Playtests say the floor feels the same each run |
| Other bodies, including Badge | The next version. Badge first, since it reuses the guard |
| Other weapons, melee weapons and melee versions of abilities | Kev likes the bare strike |
| Other machines (forklift next) | Riding the drone is fun |
| Hunters, turrets, shield guards | The second floor |
| Teo, Quill's scenes, Stray, crew calls | The next version. Mags, Pell and the copy are voices only, for now |
| Leads, Headcount, vacancies, heat | There are enough floors to find things on |
| Programs, corrupted salvage, black market | The six mods prove salvage is worth picking up |
| Moving conveyors and walking on catwalks | After the first version, unless the Sorting Hall is dull without them |

**The hacking minigame** has its own thread. Big terminals start as a few seconds of
holding a button while exposed. The minigame drops into that same spot when it's
ready, and nothing waits for it.

## 4. Where the drafts disagreed

| Clash | This plan |
|---|---|
| `UPGRADES.md` puts the Badge body in the first build. `RUN-GAMEPLAY.md` tests a drone jump first | **Drone.** It's the game's own idea and the biggest unknown. Badge also needs a disguise system and a room nobody has designed |
| The first upgrade menu had Hot loads I, but the Locker only opens after Boyle | **On sale from the start.** It moves to Boyle's Locker when he's built |
| The first menu had Cooling I (10% less trace) | **Swapped for Corner eye.** Over one floor it would save about 3 points out of 100, which nobody would notice |
| `TEAM.md` has you choose who's on the radio | **No choice yet.** Mags covers the trace, Pell his body and the copy the building |
| `STORY.md` had about 10 radio lines | **36: three versions of 12 moments.** Ten would wear out within five runs |
| Relays belong in the Break Room, but the greybox has none | **Add it** as a small side room, so banking means a detour |

## 5. Build order

Each step ends with Kev playing it and answering one question. If the answer is no,
we fix that step before starting the next. Everything is grey boxes until a room's
layout has passed.

### Step 0. One branch to build on
Merge the greybox (PR 6) and the design docs (PRs 7-11). Tested on 24 Dec: all of
those plus the Freight design branch merge together with no conflicts.

### Step 1. Weight (being built now)
The feel pass, then the same feel in the greybox floor, since both use the same
player and guard. Enemy health and damage go up ten times here, so that
small upgrades can count later.
**Kev judges:** do shooting, moving and the strike feel heavy enough?

### Step 2. Rooms that notice you
Calm, suspicious, fight and settled rooms. Noise. Cameras. The alarm panel brings a
patrol. No shots from off-screen, and only two guards shoot at once.
**Kev judges:** is sneaking through a room as tempting as fighting in it?

### Step 3. Hacking and the drone
Time slows, point, release. Bandwidth. Then the hover drone as an enemy, and jumping
into it while your body waits.
**Kev judges:** is it a thrill to leave your body behind, or a chore? *If it's a
chore, stop and rethink. The van and the later floors lean on this.*

### Step 4. A whole run
One life, found guns, patches, the Break Room relay, six mods, trace, exits that need
a key or a hack, their last stands, the last-second burnout, and an end-of-run screen.
**Kev judges:** does one run hold up for about 10 minutes, and does the exit feel like an ending?

### Step 5. The van
Three rolled bodies, paydata, six upgrades, saved progress.
**Kev judges:** the big one. Do you want another go?

### Step 6. Story and finish
The opening call, the radio lines, music, and the last of the art. Moss waits in the
Loading Bay's dock office from run two. Carry him the whole way with only your
sidearm, or leave him and come back.
**Kev judges:** would you show this to someone? Then show it to someone.

**After that:** Boyle. A boss is a lot of work, so he goes on top of a loop we already
know is fun.

**If we need to cut:** Moss first, then the camera.
Never the van.

## 6. Alongside the build

These don't hold up the steps, and the steps don't hold them up:

| Work | Needed by | What the first version needs from it |
|---|---|---|
| Freight floor design | Step 4 | Break Room layout, and proper layouts for the three exit rooms and the Cage |
| Screens and portraits | Step 5 | Health, bandwidth and trace display. Van menu. Call screen with Pell, Mags, the copy and Moss |
| Sound and music | Step 6 | Ambience, and the hold tune with its action version |
| Hacking minigame | Any time | One version that takes under 10 seconds |
| Art for each room | After step 2 passes | Order: Loading Bay, Scanning, Storage, Sorting Hall, then the rest |

### Models to generate in Tripo

| Model | Credits |
|---|---|
| Freight Tier 1: 13 props and the dock worker (prompts are written) | ~875 |
| Hover drone | ~60 |
| SMG and shotgun | ~120 |
| Relay | ~60 |
| **Total** | **~1,115** |

The test courier stays as the player's body for now. Its replacement needs a
design session first.

Kev thinks the current credits (5,950 on 19 Dec) run out on 1 January 2027. This list is safe to
spend on now, because the first version uses all of it. Boyle's loader (~95) and the
upper-floor models aren't needed yet, so they're only worth making early if the credits would be lost.

## 7. The main risks

1. **The floor feels the same every time.** One fixed layout is the biggest saving
   here and the biggest gamble. Watch for it from step 4. The first fix is a
   second layout for the Sorting Hall and Storage, then shuffling the order.
2. **Losing your only body to something you never saw.** That's what the no-warning
   rule risks. The test switches are in from step 3.
3. **Sneaking skips the game.** Exits always need a key or a hack, and loot needs a
   settled room, so a silent dash to the lift should leave you poor.
4. **A flat ending.** With no boss, the exits have to carry it. If they don't by step
   4, bring Boyle forward.
5. **Art before fun.** Dressing a room makes it costly to change, so no
   room gets its models until its layout has passed.
