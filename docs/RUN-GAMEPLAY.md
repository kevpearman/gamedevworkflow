# What happens in a run: first draft (23 Dec 2026)

**Everything here is PROPOSED** unless marked DECIDED.
Numbers are starting values for playtesting, not settled.

This doc owns what a body can do and face during a run: movement, combat,
hacking, enemies, hazards, and anything found and lost in the same run.
Anything kept between runs belongs to `UPGRADES.md`, rooms to the floor docs,
crew to `TEAM.md` and plot to `STORY.md`. All of those are also drafts.

---

## 1. The idea in five lines

1. **You are the signal, not the body.** The runner is in the van. That one fact
   gives us our own mechanics instead of borrowed ones.
2. **Shoot to hack, hack to shoot.** Kills refill the hacking meter, and hacks set
   up kills. Neither works well alone.
3. **Jump into machines.** Leave your body slumped behind a crate and drive a
   drone, a turret or a forklift for a few seconds.
4. **The tower is at work until you're seen.** Rooms start calm. Being spotted
   is what locks the doors and starts the fight.
5. **One body, one life, one last move.** At zero health you get three seconds to
   blow the room and maybe walk away.

## 2. Fix the feel first

**Kev, 24 Dec:** *"Both shoot and moving feel too light, there's no oomph behind
anything."* Melee must feel "more solid and visceral" too. So this pass has two
jobs: remove the faults, then add weight.

**Kev, 25 Dec, after playing the samurai build:** it feels clunkier than before.
**Gun fighting comes first, then melee,** which currently has more problems.

### The body fires the way it faces

**Kev's rule:** you fire the way you're facing, or you turn to face where you want to
fire, depending on the controls. Shots and cuts never leave at an odd angle.

The odd angles have a cause. The baked body has only 8 facings, so it can be up to
22 degrees away from where the shot goes.

| Controls | What happens |
|---|---|
| **Mouse** | The chest and gun follow the cursor **all the time**, not just when you fire. Shots leave along the gun |
| **Gamepad, right stick in use** | The body faces the right stick |
| **Gamepad, right stick at rest** | The body faces the way you move, and shots and cuts go that way |

- The turn is fast, about 0.08 s for a full half-turn, so it's seen but not waited for.
- The legs follow the movement and the chest follows the aim. Past about 90 degrees
  apart, the legs run backwards instead of the waist twisting further.
- A committed cut keeps its direction. You can turn again between cuts.
- **On trial:** a live 3D player in place of the baked one, which can turn to any angle
  and blend between moves. If the baked body stays, it needs at least 16 facings.

### The disconnect

**Kev, 25 Dec:** the clunkiness isn't the weight. There's "something of a disconnect
when controlling the character". Reading the code turned up five places where what you
do and what you see come apart. Which one matters most is for playtesting to say.

| What you do | What the build does | Fix |
|---|---|---|
| Move the mouse while running | **Nothing.** The body faces where it runs, flips to the cursor for 0.4 s when you fire, then flips back | Chest and gun always follow the cursor |
| Look for where you're aiming | There's no crosshair, only the Windows pointer | A crosshair that kicks when you fire and marks hits |
| Turn | The body jumps between 8 poses with nothing in between | Smooth turning, in the live 3D trial |
| Run | The legs show about 17 pictures a second while the body slides at 60 | Live 3D animation, at the screen's own rate |
| Fire on a gamepad with the right stick at rest | The shot goes towards wherever the **mouse** was left | Fire the way the body faces |

Also to check: the game moves things 60 times a second with no smoothing between steps,
which judders on a faster screen.

### Faults

These are in the code on `main` today. Only the last needs new animation.

| Problem | What happens now | Fix |
|---|---|---|
| **Shots miss what you point at** | Shooting sideways with the cursor on a guard's head or feet misses. Tested: only the middle ~100 px of a ~190 px figure counts | If the cursor is on an enemy, aim at that enemy. Slight aim pull on gamepad |
| **No sound** | Shots, hits, dashes and deaths are silent | About 12 sounds. Probably the biggest gain for the least work |
| **Hits have no weight** | No muzzle flash, camera kick or pause on a kill. The enemy does flash and slide | Flash, 2-4 px kick, 40 ms freeze on a kill |
| **Shooting an aiming guard does nothing** | A guard who has started to aim can't be made to flinch | Enough damage during the aim cancels the shot |
| **Dash presses get lost** | Pressing dash slightly early is ignored | Remember the press for 0.15 s |
| **Guards can shoot from off-screen** | They fire from up to ~810 px away, and the top of the screen is ~540 px from you | Off-screen enemies may move but not shoot |
| **The body slides** | It has only idle and walk clips, played at 1.7x speed to keep up, with no sideways step | Run and strafe clips from Mixamo, as the guard already has |

### Weight

**The rule: the world reacts, the controls don't slow down.** Heaviness comes from
what everything else does when you act. Delay between pressing and acting
only ever feels sluggish, so there is none.

**Shooting.** Every shot does all of this at once:

| What | Start with |
|---|---|
| Sound | A crack with a deep thump under it, plus the room's echo |
| Muzzle flash | One bright frame that **lights the room**. The 2D lights and normal maps are already there |
| Recoil | Body rocks back 4 px, gun kicks up, camera jolts 3 px away from the shot (10 px for a shotgun) |
| Your movement | 20% slower while firing, so you plant your feet |
| The hit | Guard is knocked back about three times as far as now, with a stagger. Chips and sparks fly off metal and concrete |
| The kill | 50 ms freeze, body thrown the way the shot went. **It stays on the floor** (today it fades after 1.6 s) |
| Afterwards | Casings, bullet holes and smoke stay in the room |

**Moving.**

| What | Start with |
|---|---|
| Top speed | 480, down from 560. That's still about 4.6 m/s, a run and not a sprint |
| Stopping | A short skid step of about 0.1 s, so the body has mass. Starting stays instant |
| Footsteps | Heard and different on concrete, metal and carpet. Small dust puffs |
| Dash | Push-off burst, a landing thud, 6 px camera drop. Light props get knocked aside |
| Animation | Run, strafe and stop clips to replace the sped-up walk |

**Melee.** The heaviest thing in the game, because you're closest to it:

| What | Start with |
|---|---|
| Wind-up | 60 ms, just enough to read |
| Contact | 80 ms freeze (120 ms for the axe), 8 px camera jolt, a meaty sound with metal in it |
| The victim | Thrown 1.5 m. **Hitting a wall, rack or railing hurts them again** and knocks the prop about |
| Follow-through | Your body carries on a step, so it never looks like a tap |
| Finishing blow | Slightly slower and closer. About 0.3 s, never a cutscene |

**How we'll choose.** One key in the test room switches between three presets while you
play: **today**, **heavy** and **very heavy**. Kev picks by feel, not from numbers.
Shake and flash each get a slider in the settings.

**What it needs:** about 20 sounds, and Mixamo clips for the player: run, strafe left
and right, stop, shoot, shove, axe swing, hit and fall. The guard already has most
of its own. The test body uses the same kind of rig, so clips can be tried
before the real Shell model exists.

Do this pass before adding anything below. Every later system sits on it.

## 3. Controls

| Action | Mouse and keyboard | Gamepad |
|---|---|---|
| Move / aim | WASD / mouse | Sticks |
| Shoot | Left click | RT |
| **Hack** (hold, point, release) | Right click | LT |
| Dash | Space | A |
| Strike | F | RB |
| Body ability | Shift | LB |
| Program | Q | B |
| Swap weapon | Wheel | Y |
| Use / reload | E / R | X |
| Repair patch | 1 | D-pad up |
| Crew call | C | D-pad down |

Right click and Shift are both dash today, so those two move. Nothing else is
added after this list. New content changes what a button does, never adds one.

## 4. The body

- **Health: 5 pips** on both starting bodies, as today. Most hits cost 1, heavy hits 2.
  It doesn't refill by itself. A **repair patch** gives back half of full health, rounded up
  (3 of 5, or 6 of 11 with a full van). It takes 0.8 s and you can carry two.
- **No single hit kills from full health.** It leaves you on 1 instead. Otherwise a
  heavy hit in the top zones would delete a 3-health Ghost.
- **Dash:** 2.9 m, untouchable while it lasts, crosses pits, rails and low cover.
  Already built.
- **Strike:** one button, no timing to learn. It staggers, cancels a shot being
  aimed, knocks people into hazards, and is a **silent takedown from behind** on
  anyone who hasn't noticed you. With the right body, weapon and upgrades, it
  carries a whole run (section 5, "Fighting up close").

### Body abilities, one per type

`UPGRADES.md` decides how bodies are unlocked and how much health they have.
This is what each one's ability button does. Gun bodies use the gun version. A body
carrying a forearm blade can use either. The Work-frame replaces the Courier, which
was only ever a test character.

| Body | Gun version | Melee version | Why you'd pick it |
|---|---|---|---|
| **Work-frame** (starter) | Brace: 3 s of frontal armour while you shoot | **Counter:** the first hit you take while braced is answered with a cut | Steady, tough to rush |
| **Samurai** (starter) | None. It's a blade body | **Dash strike:** a second dash that cuts everyone it passes through | Fast and up close |
| **Frame** | Charge: its dash is a shoulder charge that can't cross pits | **Ram:** the charge carries people along and into walls or pits | The heavy one. Walks through a fight |
| **Badge** | Give an order: one guard who hasn't seen through you walks away | **Arrest:** takedown from the front on anyone still fooled | Calm rooms, in uniform |
| **Ghost** | Cloak for 4 s, broken by shooting | **Knife work:** a takedown doesn't break the cloak | Calm rooms and takedowns |
| **Stray** | Let go: it fights by itself for 4 s | **Reflex:** for 4 s it dodges and counters anyone close | Unpredictable, but quick |
| **Carrier** (later) | Launches a small drone you can jump into at any time | **Tether:** the drone drags one enemy to you | Always has a machine to ride |

### One life

**DECIDED (Kev, 24 Dec):** one body per run. When it dies, the run is over. A
second life is an upgrade (*Spare body*, `UPGRADES.md` section 3), and the tower is
balanced without it.

- **Last second.** At zero health you get about 3 s of failing signal. You can
  still stagger, and pressing *ability* **burns out the core**: a 4 m blast, big
  damage.
- **Win the room and you live.** If nobody is left standing when those 3 s end, the
  body restarts on 1 pip. **Once per run.** So the move is worth positioning for,
  and it turns some deaths into the best story of the run. After that, zero is zero.

**Getting health back.** One life needs steady repair, or every early mistake
decides the run:

| Source | Gives back |
|---|---|
| Repair patch, about one found per floor. You start with one | Half |
| Planting the floor's relay | Half |
| Beating a zone boss | All of it |

For a starting body with an empty van that allows roughly **one hit a minute** over a full
climb. If playtests feel stingy, change the patch rate first.

**With Spare body.** The second body arrives at your last relay on half health, and
cleared rooms stay cleared. If it reaches the first one's **wreck** before you leave
the floor, it can take back the carried weapon, one mod and the lost paydata.
The restart isn't refreshed. (`PREMISE.md` says everything carried is lost, so
the wreck softens an agreed rule. It now matters only to people who bought the
upgrade.)

## 5. Weapons

**Two guns:** a sidearm with endless ammo and a reload, plus one found weapon with
limited ammo. When it's empty, throw it (staggers) and take another. That keeps
people swapping guns without a pile of ammo types to manage.

Seconds to kill, all shots hitting. Enemy health and damage are ten times today's
numbers so that small percentage upgrades count. Guard 40 health, shield guard 70, heavy 160.

| Weapon | Damage per shot | Shots/s | Magazine | Guard | Shield guard | Heavy | Good for | Noise |
|---|---|---|---|---|---|---|---|---|
| Sidearm | 10 | 5 | 12 | 0.6 | 1.2 | 3.9 | Always there | 10 m |
| SMG | 8 | 11 | 30 | 0.4 | 0.7 | 1.7 | Moving targets, drones | 18 m |
| Shotgun | 8 x 8 | 1.2 | 6 | 1 shot | 0.8 | 1.7 | Up close, shoves | 25 m |
| Rifle | 35 | 2.5 | 10 | 0.4 | 0.4 | 1.6 | Long aisles, goes through one target | 25 m |
| Rail gun | 120 | 0.7 | 4 | 1 shot | 1 shot | 1.4 | Through walls you've scanned | 30 m |
| Arc coil | 6, chains to 3 | 10 | 40 | 0.6 | 1.1 | 2.6 | Groups, wet floors | 10 m |
| Nail driver | 25, pins | 2 | 8 | 0.5 | 1.0 | 3.0 | Quiet. Pins people to racks | 5 m |

The first five sit within a narrow band of raw power on purpose. You choose for
the room, not for the bigger number. A found gun can hold **one attachment**:
suppressor (half noise), long magazine, smart link (rounds bend towards
hacked targets) or shock rounds.

### Getting stronger, and the tower keeping up

**DECIDED (Kev, 23 Dec):** a fully upgraded van makes you four times as tough or
more. `UPGRADES.md` section 4 doubles gun damage and takes a starting body from 5
to 11 health. So enemies toughen by zone, and the table above is zone 1 with an
empty van. The zone numbers below are proposed.

Seconds for a sidearm to kill, then a rifle:

| Zone | Enemy health | Guard, empty van | Guard, full van | Heavy, empty van | Heavy, full van |
|---|---|---|---|---|---|
| 1 | Normal | 0.6 / 0.4 | 0.2 / 1 shot | 3.9 / 1.6 | 1.4 / 0.8 |
| 2 | +25% | 0.8 / 0.4 | 0.4 / 1 shot | 4.7 / 2.0 | 1.8 / 0.8 |
| 3 | +60% | 1.2 / 0.4 | 0.6 / 1 shot | 6.8 / 2.8 | 3.3 / 1.2 |
| 4 | Double | 1.4 / 0.8 | 0.6 / 0.4 | 8.0 / 3.6 | 3.9 / 1.6 |

At the top, a full van kills at the pace a new player does in Freight, with more
than twice the health. Heavy hits cost 3, not 2, in zones 3 and 4.

**A weak van is a harder run, never a hopeless one.** Four things ignore the
tougher health, so skill can always beat numbers:

- **Takedowns** always kill ordinary enemies.
- **Hazards and burning out your core** take a share of the target's health, not a
  fixed amount.
- **Hacks** last as long in zone 4 as in zone 1, and a turned machine hits as
  hard as its zone.
- **Found guns.** A rifle still drops a zone 3 guard in two shots with no upgrades.

This comes from the zone only. Vacancies (section 9) still never add health.

### Three ways to build a body

**DECIDED (Kev, 24 Dec):** a melee build, a ranged build and one in between. The
street samurai is **its own body**, and other bodies can still use a blade. The
rules and numbers are proposed. All three hack, dash and use the same buttons.

| | **Blade** | **Gun** | **Both** |
|---|---|---|---|
| Which body | The Samurai | Work-frame and other gun bodies | Any gun body that finds a forearm blade |
| In one line | Never stop moving | Own the room from a good spot | Shoot to open, cut to close |
| Strike button | **A long sword, from the first run** | The plain shove | A short forearm blade |
| Sidearm | 6 rounds and no reload. Each melee kill loads 3 | Endless, with a reload | Endless, with a reload |
| Special rule | **Reflexes:** each blade kill slows the world to 70% for 1.5 s, while you stay at full speed | **Steady:** stand still for half a second and shots bend slightly to the target and hit 25% harder | **Opening:** a target you've shot takes 50% more from your next cut, and a melee kill reloads the sidearm at once |
| Good at | Crowds, tight rooms, silence | Heavies, drones, long aisles | Single tough guards, funding hacks |
| Bad at | Drones, open floor, heavies firing | Being rushed, noise | No standout strength |
| Loot to want | Legs and arms mods, axe for shields | Rifle, smart link, head mods | Forearm blade, any mix of mods |

- **The body decides the build.** Both starting bodies are free from run 1, and the three
  on offer always include at least one Samurai and one gun body.
- **The sword comes with the Samurai.** It doesn't use the found-weapon slot, which stays
  free for a gun or a rescued person.
- **Both starts with a find.** A forearm blade takes the found-weapon slot, so you fight
  with it and your sidearm. A later upgrade lets you start with one.
- `UPGRADES.md` covers how each one improves.

### The street samurai

**Kev, 24 Dec:** melee should feel like a street samurai from cyberpunk and Shadowrun
tabletop games. That means chrome, speed and a sword, not a brawler. The
details here are proposed.

- **The look.** Bare metal forearms and a long sword, carried on the back when it isn't
  in use. The sword is a separate model. The Samurai
  needs a body model of its own.
- **Three cuts on one button.** Tap for left, right, then a harder finishing cut that
  throws the target. No timing to learn, and stopping early is fine.
- **Draw cut.** Strike during a dash and you end it with a cut through the target.
- **Cut the bullet.** Strike just as a shot reaches you (0.15 s) and it goes back at
  whoever fired it. Both blades can do it, the sword more easily. The guard's red laser already tells you when. Missing the moment
  means taking the hit. It works on single shots, not on a heavy's stream or a rail gun.
- **Precise, then violent.** The blade's hits are clean: a short freeze, a bright line, a
  beat of quiet, then the target drops. The axe and the shove are the ones that
  throw people into walls.
- **Never called that in the game.** The crew need their own word for it.

**Found melee weapons** (forearm blade, baton and axe) take the found-weapon slot and
never run out. Any body can use one, and it replaces what the strike button does.

| Weapon | Damage | Swing | Guard | Shield guard | Heavy | What it adds |
|---|---|---|---|---|---|---|
| Shove (gun bodies) | 20 | 0.45 s | 2 hits | 4 hits | 8 hits | Throws people |
| **Forearm blade** (found) | 20, 20, 30 | 0.4 s | 2 | 3 | 7 | Silent |
| **Long sword** (Samurai) | 25, 25, 40 | 0.45 s | 2 | 3 | 6 | Silent, reaches further, and a longer moment to cut bullets (0.25 s) |
| Shock baton | 20 | 0.35 s | 2 | 4 | 8 | Shocks: can't shoot for 1 s |
| Fire axe | 50 | 0.9 s, 0.3 s wind-up | 1 | 2 | 4 | Breaks shields, locks and glass |

These are zone 1 hits with no upgrades. Each takes about as long to kill as a gun does. Melee's edge is
elsewhere, and it applies to every build:

- **A melee kill gives 2 bandwidth bars, not 1,** whoever softened the target up.
- **A melee kill readies your dash at once.** That's how you cross to the next guard.
- **The strike steps in for you,** up to 1.5 m towards the nearest enemy you're facing.
  Without this, top-down melee mostly misses and feels bad.

**What keeps it honest:** a swing roots you for its length, though a dash cancels it. Some
enemies are poor targets up close, so even a samurai carries a pistol:

| Enemy | Up close |
|---|---|
| Hover drone | In reach only when it dips to shoot, but you can cut its shots back |
| Spider mine | Strike kicks it away, still ticking |
| Shield guard | Strike opens the shield for 1 s. The axe breaks it |
| Heavy | Can't be staggered while firing. Get round the back |
| Company Shell | Explodes when it dies. Kill it and dash |

**Cost:** two cut animations, a finishing cut and a draw cut for each body in eight
directions, plus four weapon models. Test the three cuts and cutting bullets on one
body first. The project notes chose guns first (D8) because melee needs a person to
judge the feel, so this needs Kev's hands on it early.

## 6. Hacking in a fight

**Hold the hack button and time drops to about a third.** Everything hackable
lights up. Point, release, done. The upload then runs for about half a second
while you keep moving, and breaks if you lose sight of the target.

- **Bandwidth: 4 bars.** One comes back per kill (two by hand), plus one every 8 s. So
  aggression pays for hacking.
- **Each target has one obvious hack.** No menu in a fight.
- **Fight hacks don't raise the trace.** They already cost bandwidth, and charging
  twice would teach people not to use the best part. Terminals, vaults and hubs
  still do. *(Changes `GAME-DESIGN.md`, which had all hacking raise it.)*

| Target | Bars | What happens |
|---|---|---|
| Door | 1 | Opens or seals |
| Camera | 1 | Loops for 20 s |
| Guard | 1 | Earpiece screams: stunned 1.5 s |
| Shield guard | 2 | Shield powers down for 5 s |
| Drone, turret | 2 | Fights for you for 10 s |
| Heavy | 2 | Gun overheats: 3 s without firing |
| Room system | 1-2 | Lights, sprinklers, conveyors, steam, shutters |

### Jumping into a machine

**Kev likes the concept (24 Dec)** and wants options to choose from. **Keep holding**
hack on a machine and your signal moves into it. The body stays behind, and
**it can be hurt the whole time**. Kev's addition: it's scarier when the machine is
somewhere you can't see your body.

#### The choices

**DECIDED (Kev, 24 Dec):** a machine can go anywhere on the floor (1C), and
nothing warns you when your body is found (2C). A warning is an upgrade, and both
versions stay available for testing because 2C may prove too harsh.

| Question | A (recommended) | B | C |
|---|---|---|---|
| **1. How far can you drive?** | Into neighbouring rooms, with the signal weakening | Same room only | **Anywhere on the floor (chosen)** |
| **2. What happens when a guard finds your body?** | About 3 s to get back before he shoots | The first hit throws you back into it | **Nothing tells you. You find out when it dies (chosen)** |
| **3. What ends the ride?** | Bandwidth drains, and kills top it up | A fixed 10 s | Only the machine breaking |
| **4. Can you hide the body first?** | Yes: lockers, crates, under desks | It always kneels where you stood | It's hidden automatically |
| **5. What happens to the machine after?** | It burns out, so each one is used once | You can jump back in | You choose: leave it, or blow it up |

#### How it plays

1. You stuff the body in a locker in the Scanning room and jump into a drone.
2. The drone flies through a duct into the Sorting Hall. You can't see your body and
   **you don't know what's happening to it**.
3. Your bandwidth drains, one bar every 4 s. Do you take the second guard, or go back
   and check?
4. You go back. There's a guard at the locker with his hand on the door. Or there isn't
   a body to go back to.

- **The guard is fair even if the game is silent.** He takes about 3 s from finding the
  body to shooting. Nothing announces it, but going back on a hunch can save you.
- **The warning is bought** (`UPGRADES.md` sets place and price). Step one, *Corner eye*: a small corner
  picture of what your body sees, such as boots going past. Step two, *Tripwire*: an
  alert the moment it's found.
- **Test it three ways,** on a switch: no warning, picture only, picture and alert. If
  no warning ends too many runs, step one becomes free.
- **Hidden is not safe.** Guards search lockers once they're suspicious. A hidden
  body takes 1 s longer to get out.
- **Anywhere on the floor, but distance costs.** If you have the corner picture, it
  gets more static the further you go. Your aim is never affected.
- **So a drone can't clear the floor for you** while the body hides: kills only top
  up your bandwidth in the body's room or the one next to it. Further out you
  have what you brought, about 12-16 s, or more with van upgrades. Machines also
  can't pick up salvage, so the body still has to go there.
- **It starts by sight.** You jump into a machine you can see, then drive it
  out. No picking machines from a map.
- **Costs one bar to enter,** and the usual slow refill pauses while you ride.
- **Locked doors stop machines too,** but a duct or conveyor may not.
- **You can always leave instantly.** Being stuck in a machine while the body dies would
  feel unfair.
- **A calm room stays calm.** Guards ignore a ridden machine until it does something odd.

With one life per run, the body matters more than any machine, so 2C is the thing to
watch most closely in testing.

#### The machines

Each one needs a use in a fight and a use outside one:

| Machine | In a fight | Outside a fight | Floor |
|---|---|---|---|
| **Hover drone** | Shoots from above | Crosses pits, fits through ducts | Freight |
| **Forklift** | Rams, or lifts a crate as a moving shield | Clears a blocked door, lifts you to a catwalk | Freight |
| **Turret** | Heavy fire from one spot | Watches a corridor | Plant |
| **Parked car** | One big charge | Alarm draws everyone to it | Motor Pool |
| **Serving robot** | Explodes among guards | Goes unnoticed through crowds, carries a keycard back | Concourse |
| **Cleaning robot** | Trips people, slicks the floor | Vents, and under desks to unlock from inside | Offices |
| **Lab arm** | Grabs and throws | Works a sealed room from outside | Labs |
| **Dormant Shell** | A second body with a gun | Walks in the factory line, unseen | Proxy Works |
| **Camera** | None. Marks everyone it sees | Look before you enter | Any |

**First test:** the hover drone, across three rooms, with all three warning settings. If leaving
your body behind isn't tense there, the idea needs rethinking.

### Programs

One slot, charged by clearing rooms (3 rooms from empty, the Isaac model Kev
has already seen). Found in server rooms and shops.

| Program | Effect |
|---|---|
| Overload | Everything electronic within 6 m is stunned for 3 s |
| Blackout | Lights out in the room for 12 s. Guards lose you |
| Decoy | A false body that draws fire for 6 s |
| Breaker | Opens any lock, no keycard, no minigame |
| Slow Lane | Enemy bullets crawl for 4 s |
| Spoof | Guards treat you as staff for 8 s, or until you shoot |
| Sweep | Shows everything through walls in this room and the next |
| Daisy Chain | Your next hack spreads to three targets |

### Big hacks

Terminals, vaults and hubs use the short minigame in `GAME-DESIGN.md` section
9. It should stay under 10 s, never pause the room, and be skippable with
Breaker or by shooting the lock. It needs its own design session.

## 7. Calm rooms, and what locks a door

**DECIDED (Kev, 24 Dec):** being spotted is what locks a room.

Three agreed ideas pull against each other: doors lock until a room is cleared,
staff are quietly at work, and some rooms can be sneaked. One rule fixes it:

> **Being detected is what locks the room.** The tower seals the doors
> because it saw you.

| State | What it looks like | Doors |
|---|---|---|
| **Calm** | Staff work, guards patrol | Open. You can walk through |
| **Suspicious** | One guard comes to look. About 0.6 s to a few seconds | Open |
| **Fight** | Alarm light, everyone engages, staff run | Locked until cleared or hacked |
| **Settled** | Quiet. Loot is available | Open |

- **Sneaking past is allowed but earns nothing.** Loot needs the room
  settled: everyone down, loudly or quietly.
- **Settling a room without a fight** gives a bonus: one free bandwidth bar and
  better salvage.
- **Some rooms always lock:** ambushes, elites and bosses. So pure stealth
  can't skip the game.
- **Noise** is a ring on the floor, sized from the weapon table. Anyone inside
  it comes to look.

## 8. Trace: the only alarm number

One meter for the whole run. A separate floor alert would be a second thing to
watch, so alarms simply feed this one. It goes from 0 to 100.

| Raises it | By | | Lowers it | By |
|---|---|---|---|---|
| Every minute | 1 | | Zone boss beaten | 25 |
| Camera sees you | 3 | | Crew call: move the van | 25 |
| Alarm panel pulled | 6, and a patrol arrives | | Legal's warrant shredded | 10 |
| Big hack | 4 | | | |
| Staff harmed | 5 | | | |
| Stairwell exit | 6, and the first room is awake | | | |

| At | Level | Change |
|---|---|---|
| 25 | **Alert** | One extra enemy per room |
| 50 | **Lockdown** | Turrets on, keycard doors need a hack |
| 75 | **Hunters** | A squad enters the floor and follows you room to room |
| 100 | **Full trace** | A new squad each time you beat one |

It never ends the run by itself. That follows the "hunters, not a fail" idea in
`PREMISE.md` rather than the line in `GAME-DESIGN.md` where the van flees.

**Why it's slow:** tracing the signal is Dayshift's own job, and he does it as
slowly as he dares (`STORY.md`).

Worked through for the 7-floor tower in `UPPER-FLOORS.md`: a careful player
stays at about 25 or below, a typical one reaches Lockdown in zone 3, and a
messy one meets Hunters by zone 2 or 3. That's the spread we want.

## 9. Enemies

**Every enemy asks one question.** Mixing two questions makes a fight, so we need
fewer types than it looks.

| Enemy | The question | How you see it coming | Best answers | First met |
|---|---|---|---|---|
| **Guard** (built) | Can you sidestep? | Red laser, 0.45 s | Anything | Freight |
| **Hover drone** | Can you look up? | Whine, light turns red | SMG, hack | Freight |
| **Camera** | Did you check the corners? | Visible cone | Loop it, stay behind it | Freight |
| **Turret** | Can you break the line? | Spins up 0.6 s | Hack, cover | Plant |
| **Shield guard** | Can you get behind? | Slow advance, shield up | Strike, hack, flank | Motor Pool |
| **Cyber hound** | Can you stop kiting? | Crouches 0.5 s, then leaps | Dash through, shotgun | Offices |
| **Heavy** | Can you use the room? | Barrel spin 1 s, then a sweeping line | Overheat, hazards | Offices, 2nd visit |
| **Spider mine** | Are you watching the floor? | Ticking, blinking | Shoot it near others | Labs |
| **Swarm** | Can you handle many? | Loud cloud | Arc coil, steam | Labs |
| **Lab prototype** | Can you react? | Copies the last thing you did | Bait it | Proxy Works |
| **Elite guard** | Can you do it all? | Moves in pairs, one covers | Split them up | Executive |
| **Jammer** | Who do you kill first? | Antenna pack, static ring 6 m wide | Rifle, rush | Hunters, zone 3 |

The **jammer** is new. No hacking works inside its ring and any machine you're
riding drops out. It threatens the thing that makes us different. It must
**never** touch your aim or movement, because fake lag would just feel broken.

**Hunter squad:** a lead with a rail gun, a hound and a jammer.

### Vacancies: enemies you cause

Kev's idea: rescue someone, and the company fills their job with something nastier
(`STORY.md` section 9). Each one is a new question, never more health, and each
machine can also be used by you. They replace an enemy in the room budget, so rooms
get trickier and not more crowded.

| After you rescue | You start meeting | The question | How you see it coming | How you use it |
|---|---|---|---|---|
| **Moss** | **Driverless loader** (2): follows its lane and never stops | Are you standing in the road? | Lane lights up, horn, 1 s | Ride it, or lure guards into the lane |
| **Halina** | **Vent sweeper** (1): patrols the crawl routes | Is your secret way still safe? | Brushes heard two turns away | Ride it through the vents, unseen |
| **Femi** | **Company Shell** (2): an armed body like yours. It dashes, and detonates when it dies | Can you beat your own tricks? | Red optic; 3 s of flicker before the blast | Shove it into its friends as it goes, or jump into it once it's glitched |
| **Percival** | **Auto-announcer**: calls in one extra patrol per fight | Can you shut it up? | Chime, then it names the door they'll use | It gives away where guards are. Hack it to send the patrol elsewhere |
| **Joan** | **Auto-switchboard**: once per fight a wall phone rings to call backup | Can you break off? | Loud ringing, a lit phone, 6 s | Shoot it, hack it, or reach it. Joan says which one |
| **Oona** | **Employee of the Month** (2): one guard per floor with a found weapon and one mod | Is the prize worth it? | Gold badge, and marked in Headcount | Drops what they carry, plus extra paydata |
| **Kit's copy** | **Undercover hunter** (2): one member of staff per floor isn't | Who is really working? | They never touch their tools, then draw: 0.8 s | Headcount marks them. A takedown before they draw |

Only the floors where they make sense get them: loaders in freight areas, sweepers
wherever there are vents. Company Shells can turn up from zone 3.

**Marchetti, the rival hunter.** Meets you at most once a run, in place of a
hunter squad's lead. Once
you've rescued his copies he uses whichever of their two dash moves you didn't
pick, so you know the move before it's used on you. At a third of his health he leaves, and he
remembers: next time he opens with a counter to the weapon that hurt him most.

### Fair-fight rules

1. **Two shooters at once**, three in a large room. The others reposition.
2. Nothing off-screen attacks. An edge marker shows where it is.
3. Every attack has at least 0.45 s of warning, with its own sound.
4. Guards who lose sight of you go to where they last saw you.
5. Reinforcements come through doors, never out of the air.
6. Hazards and explosions hurt everyone.

### How many

Each room has a budget: guard, drone, hound, turret and swarm 1; mine half;
shield guard, elite and jammer 2; heavy 3.

| Room | Zone 1 | Each zone above |
|---|---|---|
| Small | 2 | +1 |
| Standard | 3-4 | +1 |
| Large | 5-6, in two waves | +2 |

The greybox already has 3 guards in standard rooms and 4 in the Sorting Hall, so
zone 1 needs little change.

## 10. Obstacles and hazards

**The rule: every hazard can be turned on the enemy.** If it only ever hurts the
player, cut it.

| Hazard | What it does | Turned around | Main floor |
|---|---|---|---|
| **Pit** | Costs 1 pip and puts you back (free today) | Strike someone in | Freight |
| **Conveyor** | Carries you, enemies and crates | Reverse it under them | Freight |
| **Forklift lane** | A working forklift doesn't stop | Ride it | Freight |
| **Leaning rack** | Shoot the leg and it falls | Onto a patrol | Freight |
| **Steam vent** | Bursts every 3 s, blocks sight | Hold it open as a smokescreen | Plant |
| **Live floor** | Shocks when powered, worse if wet | Sprinklers, then power | Plant |
| **Darkness** | You and they see less | Cut the breaker | Plant |
| **Cars** | Alarms, rolling, fuel | Lure, crush, burn | Motor Pool |
| **Crowd** | Blocks shots, panics | Hide in it | Concourse |
| **Glass** | Seen through, breaks loudly | Shoot through it | Offices |
| **Laser grid** | Trips an alarm | Move it with a hack | Offices |
| **Gas and airlocks** | Hurts over time, or burns | Seal them in | Labs |
| **Assembly arm** | Swings on a beat | Speed it up | Proxy Works |
| **Loud marble** | Footsteps carry | Lead them off | Executive |

**Ways of moving through a room:** dash gaps, catwalks (guards rarely look up, but
you're exposed), vents (hidden, no shooting), glass you can break, and shutters
you can hold with a crate. Each big room gets two of these.

*Drop holes:* `ROOMS.md` has them dropping to the floor below. We only climb, so
I'd make them drop into a hidden crawl on the same floor instead.

**Three effects, no more:** *shock* (can't shoot for 1 s, spreads through water),
*burn* (damage over time, shields don't help) and *glitch* (hacked: takes 25%
more damage). Mods and weapons combine through these three.

## 11. What you pick up

After a settled fight, some rooms offer **1 of 3 pieces of salvage**. About three
offers per floor. Beating the security hub shows which rooms have one.

**Mods**, one per body slot. A second in the same slot replaces the first.

| Slot | Examples |
|---|---|
| **Head** | Kills show the next enemy through walls / glitched targets can't dodge / hack from 50% further |
| **Torso** | First hit in each room is free / patches heal three quarters / a stronger, wider last-second blast |
| **Arms** | The finishing cut hits everyone around you / reload by striking / every tenth shot shocks |
| **Legs** | Dash leaves a decoy / dash through someone glitches them / silent steps |

**Corrupted salvage** (agreed idea, from Returnal): much stronger, with one
fault until you settle 3 rooms or clean it at a terminal.

| Fault | Effect |
|---|---|
| Loud servo | Your footsteps make noise |
| Sticky trigger | Can't stop a burst early |
| Leaky battery | Bandwidth holds one bar fewer |
| Hot core | Dashing three times in a row costs 1 pip |
| Chatty radio | Trace rises twice as fast |
| Static | No minimap |
| Bad weld | Patches heal a third, not half |
| Wrong address | A patrol visits every third room |

Faults never make your aim or movement disobey you, for the same reason as the
jammer. The same goes for body faults: a faulty gyro should widen your shots
while you move, not drag the cursor.

**Also found:** scrip, keycards, patches, relay charges and paydata.

**Big things you carry** (a lead item, or a rescued person) take the **found-weapon slot**. You're down to your sidearm until you bank
the item at a relay or get the person to an exit. If the body dies, a person
goes back to their desk, as `STORY.md` says.

## 12. Room events

What a room asks of you, on top of its layout:

| Event | You have to |
|---|---|
| **Patrol** (most common) | Deal with a working room your way |
| **Ambush** | Survive. It locks as you enter |
| **Predator** | Take them one by one from above. A gunshot turns it into a fight |
| **Hold** | Keep the lift platform for 40 s while it charges |
| **Smash and grab** | Empty the vault before shutters fall in 20 s |
| **Elite** | Beat one tough enemy for guaranteed salvage |
| **Quiet carry** | Bring someone or something out, with only a sidearm |

### Overheard calls

Kev's idea, unlocked by rescuing Joan (`STORY.md`). A short guard call plays in a
small portrait strip while you keep playing, and it holds one true tip.

- **About once a floor**, and only while the room is calm or settled, so it's never
  lost under gunfire.
- **The tip is always about something you haven't reached yet:** a patrol route,
  an ambush next door, or a door code.
- **It marks the room on the map**, so missing the words doesn't lose the tip. 

## 13. First boss: the cargo loader

Freight mini-boss, sized for about 100 seconds. Whoever is driving it is up to
the story and crew docs.

1. **Forks.** It charges in straight lines. Get it stuck in the racking, then
   shoot the battery on its back.
2. **Stock.** It throws crates and the conveyors start. Crates become cover until
   it runs them over. Hack a line to feed it a fuel drum.
3. **Cab open.** The front is torn off and the driver shoots back. Faster charges,
   and each one now breaks a rack for good.

You can't jump into the loader. You **can** jump into the forklift and ram it.

## 14. How the crew's calls fit

Checked against `TEAM.md`. None of the five clash. Small notes:

- **Move the van:** takes 25 off the trace. "No hacking" includes jumping.
- **Hot patch:** half of full health, the same as a patch.
- **False order:** 6 s is strong. It shouldn't work on hunters or bosses.
- **Let me drive:** your bandwidth pauses too, so it can't refill hacks for free.

## 15. What to build first

**On hold, Kev, 25 Dec:** nothing past step 1 starts until the character feels good to
move and shoot with. If that can't be made fun, the game goes back to the drawing board.

1. **Gun fighting feel:** facing and the 3D body trial (section 2), then running,
   turning and shooting, in the existing Storage room. Kev judges whether this is fun
   before anything else is added.
2. **Melee feel:** the three cuts, the dash cut and cutting bullets, against guards.
   The fight hack comes after both.
3. **Calm rooms** in the greybox, which already has staff who spot you.
4. **One jump:** the hover drone. If that isn't fun, rethink section 6 before
   making more machines.
5. **The last-second burnout**, then salvage with six mods.

Everything else waits until those five are fun with grey boxes.

**Look into later (Kev, 24 Dec), once the feel is better:** more natural, casual
guards until an alarm sounds. Chatting, leaning, smoking, wandering off their
route, and slouching rather than marching with the gun up.

## 16. Open for Kev

1. Machines: what ends a ride, whether you can hide the body, and what happens to the
   machine afterwards (section 6, choices 3 to 5).
2. With *Spare body*, can you recover some things from the wreck, or is everything lost?
3. Should winning the room with your last second bring you back, once per run?
