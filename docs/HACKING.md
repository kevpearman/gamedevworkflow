# Hacking minigame: first draft (24 Dec 2026)

**Everything here is PROPOSED.** Kev hasn't approved any of it yet. The numbers are
starting values, and come from automatic players rather than people.

This covers **big hacks**: terminals, server rooms, vaults and security hubs. Quick
hacks in a fight are in `RUN-GAMEPLAY.md` section 6 and don't change.

**Play it:** open the "Hacking minigame test" page, or `docs/prototypes/hacking/index.html`.
It's five hacks in a row, from Freight up to Executive.

![The hacking screen over a live room](prototypes/hacking/screenshot.jpg)

## 1. The idea in four lines

1. **Your cards are routes.** Each one moves your signal a fixed shape across a grid.
   Get it to a port on the far side.
2. **You choose when to stop.** One port is a success. The others are extra, and the
   longer you stay the more likely you are to be thrown out.
3. **The room doesn't wait.** Your body stands there while you play, and guards can
   walk in on it.
4. **Your deck grows during the run.** Every hack you win offers a new card, and
   every program you find adds one too.

## 2. How a hack plays

1. Press *use* at a terminal. The grid opens over the side of the screen away from
   your body, so you can still see the room around you.
2. You hold **three cards**. Every spot they can reach glows. Pick one, the signal
   goes there, and you draw another card.
3. Behind you, the **purge** wipes the grid column by column from the left.
4. Reach a port and you have it, whatever happens next. Then pull out or go for another.

A typical hack is **5 cards and 8 to 9 seconds**.

### What's on the grid

| Thing | What it does |
|---|---|
| **Wall** | Blocks the way. Only smashing cards get through |
| **Sensor** | Crossing it adds 2 trace |
| **Data** | Crossing it gives 10 paydata |
| **ICE** (zone 2 and up) | Steps towards you after every second card. If it reaches you, you're thrown out. Its centre turns white when it's about to move |
| **Port** | What you came for. Two or three per hack |

### Ports are the reason to hack

Each port is a different reward, marked before you start, so the choice is about what
this run needs.

| Where | Ports to choose from |
|---|---|
| **Terminal** | Doors or machines in this room, paydata |
| **Security hub** | Cameras off, floor map, paydata |
| **Server room** | An extra card, paydata, a lift code |
| **Vault** | The door, the room's hazard off, paydata |

### Getting thrown out

If the purge or ICE catches you:

- You keep any port you'd already reached.
- 4 more trace, and the nearest guard comes to look.
- That terminal is dead, and you get no new card.

It never blocks the run. `ROOMS.md` already gives every vault and exit two ways
through, so a failed hack means taking the other one.

## 3. The cards

### Where they come from

- **You start every run with 8:** three Push, three Slip, a Climb and a Spike.
- **Win a hack, choose 1 of 3.** You can also take none.
- **Find a program, get its card.** It stays in your deck all run, even if you swap
  the program for another. So no program is a wasted find.
- **The deck resets with each run,** like weapons and mods.

### Route cards

| Card | Route | Start with |
|---|---|---|
| **Push** | Two ahead | 3 |
| **Slip** | One ahead, one across | 3 |
| **Climb** | Two across | 1 |
| **Spike** | One ahead, smashes a wall or ICE | 1 |
| **Long haul** | Three ahead | Found |
| **Zigzag** | Ahead, across, ahead | Found |
| **Crawlspace** | Jumps two ahead over anything | Found |
| **Sidestep** | One across, then draw an extra card | Found |
| **Double back** | One back, two across. For reaching a second port | Found |

"Across" can go up or down.

### Program cards

These match the eight programs in `RUN-GAMEPLAY.md`. Each does in the grid roughly what
it does in the room, so there's little new to learn. **They're free:** playing one doesn't
count as a turn, so ICE doesn't move.

| Program | In the room | In a hack |
|---|---|---|
| **Overload** | Stuns electronics nearby | Clears every wall, sensor and ICE next to you |
| **Blackout** | Lights out, guards lose you | ICE stands still for 4 cards |
| **Decoy** | A false body draws fire | ICE hunts this spot for 3 cards |
| **Breaker** | Opens any lock | Three ahead, smashing everything |
| **Slow Lane** | Bullets crawl | The purge stops for 3 seconds |
| **Spoof** | Guards treat you as staff | Sensors ignore you for 3 cards |
| **Sweep** | See through walls | Draw 2 extra cards |
| **Daisy Chain** | Next hack hits three targets | Your next card stays in your hand |

Using a program in the room to skip a hack still works: Breaker opens the lock, but
you miss the other ports and the new card.

## 4. The room while you hack

- **Nothing pauses.** Time runs at full speed.
- **Being shot doesn't end the hack.** You lose the health and decide whether to stay.
- **Dash pulls you out at once,** with the ports you've reached.
- **Clear the room first and it's calm.** Then the purge is the only pressure. Hacking
  with guards around is the risky, faster choice.

## 5. Controls

| | Mouse and keyboard | Gamepad |
|---|---|---|
| Choose where to go | Point at a glowing spot | Left stick towards it |
| Play it | Left click | A |
| Choose a particular card | 1 to 5, again to flip it | LB / RB, then stick up or down |
| Play a program | Click its card | Choose it, then A |
| Redraw (3 new cards, 1 trace, counts as a turn) | R | X |
| Pull out | Space or right click | B |

In the test page, Space plays the chosen card and Escape pulls out. A gamepad isn't
wired up there.

## 6. How it gets harder

| Hack | Grid | Walls | Sensors | ICE | Purge starts | Then a column every |
|---|---|---|---|---|---|---|
| Freight terminal | 8 x 5 | 5 | 2 | 0 | 5 s | 1.6 s |
| Freight hub | 8 x 5 | 6 | 4 | 0 | 5 s | 1.5 s |
| Offices | 8 x 5 | 6 | 4 | 1 | 4.5 s | 1.5 s |
| Labs | 9 x 5 | 8 | 5 | 1 | 4.5 s | 1.4 s |
| Executive | 9 x 5 | 8 | 6 | 2 | 4.5 s | 1.3 s |

Boards are random, but every port always has an open road to it.

### Checked with automatic players

2,000 boards per row, starter deck, pulling out at the first port. The players are
guesses at how fast people choose: 1.1, 1.6 and 2.3 seconds a card.

| Hack | Quick | Average | Slow | Random cards |
|---|---|---|---|---|
| Freight terminal | 100% | 96% | 79% | 66% |
| Freight hub | 100% | 95% | 71% | 69% |
| Offices | 84% | 74% | 45% | 46% |
| Labs | 81% | 67% | 31% | 35% |
| Executive | 56% | 41% | 13% | 22% |

- **Freight forgives beginners,** and choosing well matters more as you climb.
- **Pushing on is a real bet.** An average player who tries for everything in the Freight
  hub gets 2.1 of 3 ports, but is thrown out 68% of the time and adds nearly twice the trace.
- **Four found cards lift Executive from 41% to 52%.** That undersells them, because the
  automatic player plans its route with starter cards only.
- **Slow players struggle** from the Offices on. If real people do too, slow the purge
  first. A setting to turn the purge off should ship either way.

## 7. Trace

| What | Trace |
|---|---|
| Starting a big hack (as in `RUN-GAMEPLAY.md`) | 4 |
| Each sensor crossed | 2 |
| Each redraw | 1 |
| Thrown out | 4 |

The *Quiet hands* upgrade halves all of these.

**The number to watch:** for an average player a hack really costs 5 trace in Freight and
9 to 10 in Executive, not 4. One a floor adds about 50 over a full climb. If people do two
or three a floor, drop the starting cost to 2.

## 8. Where it fits the story

The runner spent years as a Spire systems engineer, so the grids are partly their own
old work. That gives cheap, optional flavour: old comments on walls, a colleague's
initials on a port. The purge belongs to the tower. `STORY.md` has Dayshift tracing you
as slowly as he dares, which is a good reason for the few seconds' head start.

"ICE" is a common cyberpunk word, from the Gibson era. It stays a working name.

## 9. Build order

1. **Play the test page** and settle the choices below.
2. **One terminal in the slice's Storage room,** with walls and sensors only, over the
   live room.
3. **ICE and the 1 of 3 card choice.**
4. **Program cards,** once programs exist in the game.

`engine.js` holds the rules apart from the drawing, so it can be carried over to
Godot closely. `sim.mjs` reruns the table above after any change to the numbers.

**Not in this draft:** removing cards from the deck, upgraded cards, faults that affect
hacking, and a special grid for the tower AI. Each could be added later.

## 10. Open for Kev

1. Is moving a signal with route cards fun enough to be the hacking game?
2. Does the purge make it exciting or just stressful? The page has a switch.
3. Should the room stay live while you hack? The page has a switch for this too.
