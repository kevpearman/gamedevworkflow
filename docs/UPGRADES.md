# Upgrades and unlocks: sixth draft (24 Dec 2026)

Everything kept between runs: bodies, the van, and what you unlock by finding
things in the tower. It builds on `GAME-DESIGN.md` section 4.

**Status:** draft for Kev. **AGREED** marks what he has already settled.
Everything else is a proposal, and names and numbers are placeholders.

## 1. The idea in four lines

1. **Paydata makes you stronger. Finds give you new options.** You buy steady
   upgrades in the van. New bodies, people, weapons and ways in come from
   things you do in the tower.
2. **One body, one life.** You pick 1 of 3 flawed bodies for each run, and the
   choice is new every time. A second life is something you earn.
3. **The van is the upgrade tree.** Five stations, each run by a crew member.
   Three are there from the start, and two open when their owner joins.
4. **You always have a lead.** A pinboard in the van says what to look for next,
   so a failed run can still move something forward.

## 2. What you carry and what you keep

| Thing | Where it's from | If the body dies | When the run ends |
|---|---|---|---|
| Scrip | Enemies, lockers | Lost | Lost |
| Weapons, mods, programs | Rooms, black market | Lost* | Lost |
| Paydata | Terminals, vaults, bosses | Half of what isn't banked is lost* | Kept |
| Finds (blueprints, parts, lead items) | Special rooms, leads, bosses | Lost if not banked | Kept |
| Lead progress, people met | Leads | Kept | Kept |

*With the *Spare body* upgrade, `RUN-GAMEPLAY.md` proposes that your second body can reach the wreck and take
back the carried weapon, one mod and the lost paydata, until you leave the floor.

**Banking.** Planting a relay uploads your paydata and finds, and from then on
they're safe. This gives relays a second job and makes every floor a small bet:
detour to the relay now, or push on with full pockets.

**No tax on saving.** The earlier draft suggested losing unspent money at
jack-in, as in Rogue Legacy. I'd leave that out, because unbanked paydata is
already at risk, and two penalties on the same currency would feel mean.

## 3. Bodies

**DECIDED (Kev, 24 Dec):** pick 1 of 3 bodies each run. All three are rolled fresh
every run, and you can't keep one for later unless an upgrade lets you. Every
body has an upside and a downside.

### The rack

- Before a run the van holds **three rolled bodies**. Pick one. If it dies, the
  run is over and the other two are gone.
- **The tower is balanced to be beaten on one life.**
- Two upgrades at the Bench bend those rules. Both are **Kev's ideas (24 Dec)**:

| Upgrade | What it does | The catch |
|---|---|---|
| **Hold that one** | Keep one body you didn't use for the next run | It takes one of the next run's three places |
| **Spare body** | A second life: when your body dies, send in one of the other two at your last relay | It arrives on half health and earns no bonus pay |

### Does a second life make it too easy?

**No, if the tower is built for one life.** It mostly helps the players who need it.
Rough simulation, using the same guesses as section 6:

| Player | First win on one life | With the spare | Chance of winning with a full van: one life | With the spare |
|---|---|---|---|---|
| Weaker | run 28 | run 23 | 35% | 56% |
| Average | run 20 | run 17 | 58% | 79% |
| Strong | run 13 | run 11 | 79% | 93% |

These rates don't include the last-second restart proposed in `RUN-GAMEPLAY.md`
(clear the room as your body fails and it restarts on 1 health), which would raise
them all a little.

Three things keep it fair and fun:

1. **It comes early, but not free.** It's tier 2 and needs no boss part, so someone
   who's stuck can reach it by about run 10.
2. **The spare is weaker.** A full-strength one would push a strong player with a
   full van to 97%, and the boss would stop being a threat.
3. **You can leave it in the van for 20% more pay.** Good players get a reason to
   skip it, and nobody has to pick "easy" from a menu.

### Rolling a body

Each body is a **chassis** + **one perk** + **one or two faults**. Faults raise
the paydata you collect while using that body, so a wreck pays best.

| Perk | Effect |
|---|---|
| Overclocked | 15% faster fire rate |
| Fresh cells | Dash recharges 25% faster |
| Ex-military frame | +2 health |
| Soft soles | Footsteps make no noise |
| Clean signal | Everything adds 20% less trace |
| Deep pockets | Carries a second found weapon |
| Good hands | Reloads 30% faster |
| Open ports | One of the four mod slots holds two mods |
| Hot spare | The last-second restart works twice a run, not once |
| Wired | +1 bandwidth |
| Quick nerves | Time slows for half a second when someone starts aiming at you |
| Long arms | Strikes reach 40% further |
| Live knuckles | Strikes shock whoever they hit |

| Fault | Effect | Bonus pay |
|---|---|---|
| Sticky trigger | Automatic weapons keep firing for a moment | +10% |
| Cheap optics | You see less far ahead when aiming | +10% |
| Talkative | A stuck advert jingle plays now and then, making noise | +10% |
| Leaky coolant | Leaves a trail that hounds and hunters follow | +15% |
| Loud servos | Footsteps make noise | +15% |
| Faulty gyro | Shots spread wider while moving | +20% |
| Bad knee | Dash is 30% shorter | +20% |
| Honour chip | Refuses to do takedowns from behind | +20% |
| Known serial | Cameras spot you twice as fast | +20% |
| Jammed port | One of the four mod slots doesn't work | +20% |
| Stiff shoulder | Strikes are 30% slower | +10% |
| Weak battery | Bandwidth refills 25% slower | +25% |
| Cracked casing | -2 health | +35% |
| Empty holster | No sidearm, but strikes do 10 more damage | +35% |
| Ownership dispute | One hunter arrives early on each floor | +35% |

Rules: no perk and fault that cancel out (Soft soles with Loud servos), at most one
fault about strikes or takedowns, and
nothing that relies on telling colours apart, and nothing that takes aim or
movement out of the player's hands.

**Showing it.** Each rack card shows the chassis, one green line, one or two
red lines and the pay bonus. In the world, start with tints, glows and sparks
laid over the existing sprites. Extra baked parts come later, because each new
body part means a full set of baked sheets.

### Chassis

| Chassis | Plays as | How you get it | Art cost |
|---|---|---|---|
| **Work-frame** | The gunner. 5 health, steady, braces behind frontal armour for 3 s while it shoots. It takes the place of the Courier in earlier drafts | Start | Done: Kev's model is in the game |
| **Samurai** | The melee body. 5 health, long sword, a second dash that cuts everyone it passes through | Start | New model, a sword and sword animations |
| **Frame** | 8 health, slow, two weapons at once, no dash (shoulder charge) | Bought at the Bench | New model |
| **Badge** | A body in guard uniform. Guards and staff ignore you until you shoot, hack in view or get scanned. 4 health | Lead 3 | Reuses the guard already in the game |
| **Ghost** | 3 health, short cloak, quiet hacks | Lead 1 | New model |
| **Stray** | The Shell with no pilot, from `TEAM.md`. Dodges some shots by itself, won't fire on staff | Beat the zone 3 boss | Mostly the base Shell |
| **Halcyon One** | The corp's own executive body. No faults, no bonus pay | Beat the tower | New model |

**Stray is provisional.** Kev (24 Dec) wants them kept in the game for now, and will
decide what form they take nearer to building that part. Nothing else here depends
on Stray being a playable body.

**Later:** the Carrier (launches a small drone that fights for you), copied
from the Proxy Works floor.

New chassis join the rolls. You don't pick them from a menu. The rack always holds at
least one Samurai and one gun body, and the third is any chassis you've unlocked.

**Service record.** Each chassis has three ranks, earned by using it: bank a
total amount of paydata with it, then beat a zone boss with it, then clear a
floor on its last point of health. Each rank adds one small trick (the Samurai's
second dash passes through bullets, for example). It's a reason to try a body
you'd normally skip.

## 4. The van tree

**AGREED:** Rogue Legacy-style tree, and the van has its own upgrade path.

![The van upgrade tree](van-upgrade-tree.png)

Five stations and 34 upgrades. Owners follow the `TEAM.md` draft. You start
with the Rig, Bench and Mast. Beating the zone 1 boss brings Boyle and the
Locker. Sparing the freight staff brings Teo and the Board. Two tier 1 upgrades
at a station open its tier 2. Tier 3 also needs a **part** found in the tower, so money alone can't finish the
tree.

**Rig.** The runner: hacking. Tier 3 part: Executive deck (zone 3 server room).

| Tier | Upgrade | What it does | Melee side | Paydata |
|---|---|---|---|---|
| 1 | Bandwidth I | +1 bandwidth |  | 40 |
| 1 | Quiet hands | Big hacks add half as much trace |  | 90 |
| 1 | Corner eye | While you ride a machine, a small picture shows what your body sees |  | 60 |
| 2 | Bandwidth II | +1 bandwidth |  | 110 |
| 2 | Tripwire | An alert sounds when a guard finds your body |  | 120 |
| 2 | Old login | First hack on each floor is free | Touch login: your first strike in each room also hacks what it hits | 140 |
| 3 | Second program | Carry two programs, not one |  | 200 |
| 3 | Bandwidth III | +1 bandwidth |  | 240 |

**Bench.** Quill: bodies. Tier 3 part: Loader arm (zone 1 boss).

| Tier | Upgrade | What it does | Melee side | Paydata |
|---|---|---|---|---|
| 1 | Plating I | Every body +2 health |  | 50 |
| 1 | Frame | Unlocks the heavy chassis |  | 120 |
| 2 | Plating II | Every body +2 health |  | 120 |
| 2 | Second look | Swap one body on the rack each run |  | 90 |
| 2 | Hold that one | Keep one body you didn't use for the next run |  | 110 |
| 2 | Spare body | A second life, on half health. Leave it behind for 20% more pay |  | 180 |
| 3 | Refit | Fix one fault per run (lose its bonus pay) |  | 220 |
| 3 | Plating III | Every body +2 health |  | 260 |

**Mast.** Mags: trace and relays. Tier 3 part: Military transponder (zone 3 boss).

| Tier | Upgrade | What it does | Melee side | Paydata |
|---|---|---|---|---|
| 1 | Cooling I | Everything adds 10% less trace |  | 50 |
| 1 | Burst upload | Keep 75% of unbanked paydata, not 50% |  | 80 |
| 2 | Cooling II | Everything adds 10% less trace |  | 120 |
| 2 | Spare relay | +1 relay charge |  | 140 |
| 3 | Floor plan | Exits and one special room shown on arrival |  | 200 |
| 3 | Ghost signal | Drops the trace to zero, once per run |  | 260 |

**Locker.** Opens when Boyle joins. Tier 3 part: Twin smartlink (zone 2 boss).

| Tier | Upgrade | What it does | Melee side | Paydata |
|---|---|---|---|---|
| 1 | Hot loads I | +35% gun damage | Heavy hands I: +7 damage to every strike | 50 |
| 1 | Off the shelf | Start with a second gun, of any type you've found | Toolbox: start with a forearm blade, baton or axe, once you've found one | 90 |
| 2 | Hot loads II | +70% gun damage in total | Heavy hands II: +15 in total | 120 |
| 2 | Leave it out | Remove up to 3 items from the drop pool |  | 100 |
| 3 | Fitted | Choose 1 of 3 mods before each run | Close work: the 3 mods offered are all melee ones | 220 |
| 3 | Hot loads III | Double gun damage in total | Heavy hands III: +20 in total. One cut drops a zone 1 guard | 260 |

**Board.** Opens when Teo joins. Tier 3 part: Teo's debt file (Offices).

| Tier | Upgrade | What it does | Melee side | Paydata |
|---|---|---|---|---|
| 1 | Second lead | Follow two leads at once |  | 50 |
| 1 | Pick the way in | Choose your entry, if you've used it before |  | 90 |
| 2 | Tip-off | A room for your lead always turns up |  | 120 |
| 2 | Standing order | Black market 15% cheaper |  | 110 |
| 3 | Same again | Keep last run's floor layouts, for 30% less pay |  | 180 |
| 3 | Finder's fee | +15% paydata |  | 240 |

### Warnings while you ride a machine

**Kev (24 Dec):** the starting rule is no warning at all when a guard finds the body
you left behind. That may be too harsh, so he wants a warning available as an
upgrade, as an option to test. It's two steps at the Rig:

- **Corner eye** (tier 1): a small picture of what your body sees. You still have to
  notice the danger yourself. It's cheap, so a new player can have it by run 2.
- **Tripwire** (tier 2): an alert the moment a guard finds you.

**What to test:** play with neither, then one, then both. If most early runs end
with a body nobody saw being shot, make Corner eye free from the start. If Tripwire
takes away the tension, cut it.

### Three builds: Samurai, Gunner and in between

**DECIDED (Kev, 24 Dec):** there's a melee build, a ranged build and maybe one in
between. Melee should feel like a street samurai from cyberpunk and Shadowrun
tabletop games. **The samurai is its own body, and any body can pick up a blade.**
The details below are proposed.

**Your build comes from the body you pick,** plus what you put in its hands:

| | **Samurai** | **Gunner** | **In between** |
|---|---|---|---|
| **Body** | The Samurai | The Work-frame, or any other body | Any other body with a blade |
| **How you get it** | On the rack from run 1 | On the rack from run 1 | Find a forearm blade in a run. Later, start with one through *Off the shelf* |
| **Strike button** | A long sword | A plain shove | A short forearm blade |
| **Sidearm** | A few rounds; melee kills load more | Never runs out | Never runs out |
| **Hot loads / Heavy hands, all bought** | +20 strike damage | Double gun damage | +13 strike damage and +67% gun damage |
| **Other two-sided upgrades** | Melee side | Gun side | Pick a side for each |
| **How it plays** | Never stop moving | Own the room from a good spot | Shoot to open, cut to close |

- **You can always play the build you want.** The bodies are random, but the rack of
  three always holds at least one Samurai and one gun body. The third can be
  anything you've unlocked.
- **The Samurai's sword is part of the body,** so they can still carry a rescued
  person, a lead item or a found gun.
- **In between is something you grow into.** The first forearm blade is always in
  Freight's Quarantine Cage. It takes the found-weapon slot, so you give up a second
  gun for it.
- **It's weaker at each half on purpose,** at two thirds of each side's damage. It
  earns that back by using both. If it still beats the other two in playtests,
  lower this first.
- **Upgrades are never wasted.** Six have two sides, shown in the tables above. You
  buy each once and own both, and your build decides which side counts.
- **"Street samurai" describes the feel.** The crew should have their own name for
  this body.

**Melee versions of the other bodies' abilities.** A body that starts with a blade can
take either version:

| Body | Normal version | Melee version |
|---|---|---|
| **Work-frame** | Brace: 3 s of frontal armour while you shoot | **Counter:** the first hit you take while braced is answered with a cut |
| **Frame** | Shoulder charge in place of a dash; can't cross pits | **Ram:** the charge carries people into walls or pits |
| **Badge** | Order a guard away | **Arrest:** silent takedown from the front on anyone still fooled |
| **Ghost** | Cloak, broken by shooting | **Knife work:** a takedown doesn't break the cloak |
| **Stray** | Fights by itself for 4 s | **Reflex:** for 4 s it dodges and counters anyone who gets close |
| **Carrier** (later) | Launches a drone | **Tether:** the drone drags one enemy to you |

The Samurai has one ability, the **dash strike:** a second dash that cuts everyone it
passes through.

**Heavy hands** adds the same damage to every kind of strike. Long sword cuts needed
in zone 1 as the upgrades go in:

| Enemy | None | I | II | III |
|---|---|---|---|---|
| Guard (40) | 2 | 2 | 1 | 1 |
| Shield guard (70) | 3 | 3 | 2 | 2 |
| Heavy (160) | 6 | 5 | 4 | 4 |

**How it plays** is in `RUN-GAMEPLAY.md` section 5: three cuts on one button, a cut
out of a dash, cutting bullets back at whoever fired them, weapon numbers, and why
it's worth getting close. The cost of the animations is there too. Test it on one
body first. If that isn't fun, none of this will be.

### How much stronger it makes you

**DECIDED (Kev, 23 Dec): much stronger, 4x or more,** as in Rogue Legacy.

- **A full tree makes you about 4.4 times as tough.** The Work-frame goes from 5
  health to 11, and gun damage doubles. (Perks and mods come on
  top. The Samurai adds 20 to every strike instead.)
- **You feel it early.** A Freight guard takes 4 sidearm shots with an empty van, 3
  after the first damage upgrade and 2 after the last. The middle one shows on
  tougher enemies: a shield guard goes from 6 shots to 5.
- **The upper floors are built for an upgraded van.** Otherwise a full tree would
  make the whole tower easy.

| Zone | Enemy health | Sidearm shots on a guard: empty van | Full van |
|---|---|---|---|
| 1 | Normal | 4 | 2 |
| 2 | +25% | 5 | 3 |
| 3 | +60%, heavy hits cost 1 more health | 7 | 4 |
| 4 | Double, heavy hits cost 1 more health | 8 | 4 |

So early on you hit a wall in zone 2 or 3, buy upgrades and break through it. The
risk of this choice is early runs feeling hopeless. Three things guard against it:

1. **Zone 1 is always fair with an empty van.** It never gets the tougher numbers.
2. **The first upgrades are cheap,** so run 1 should buy one.
3. **Zone shortcuts** skip the floors you've outgrown.

**The crew grow too.** In `TEAM.md` each person has three scenes: meet, trust
and choice. Each scene should also improve what they do for you:

- **Meet:** their station opens, and you can put them on the line in a run.
- **Trust:** the catch on their call is halved.
- **Choice:** their passive gets stronger, and they help on the final climb.

These come from progress and leads, never from paydata, so you can't buy trust.

**What you see.** Each station has three looks: bare, working, fully fitted.
By the end, a van with a folding chair and a laptop has become a proper rig.

## 5. Finding things: how new options open

Six kinds of find, each opening something different:

| Find | Example | What opens |
|---|---|---|
| **People** | Teo, who loads freight on nights, or Oona from payroll | A crew member with a station, or a rescued person who opens one thing |
| **Bodies** | A crate that shouldn't be there | A new chassis in the rolls |
| **Blueprints** | A rail gun drawing in an R&D vault | That item starts appearing in the tower |
| **Parts** | The loader mech's arm | Tier 3 at one station |
| **Floors** | A bricked-up stone arch | A locked floor joins the climb |
| **Ways in** | Leaving by the vent you came past | You can choose that entry later (with *Pick the way in*) |

### Leads

A lead is a short trail over **several runs**, like FTL's hidden ships, but
with the next step always written on the board in plain words. FTL's best
secrets were easy to miss for good, so here a step you miss just comes round again.

- You follow one lead at a time (two with *Second lead*).
- Finished steps are kept, even if you die.
- Night shift (lead 2) counts even when you aren't following it, so mercy is
  never wasted.
- The room a lead needs turns up **within two runs** (every run with *Tip-off*).
- Lead items take up your found-weapon slot until you bank them, so carrying
  one is a real risk.

| # | Lead | Steps | Opens |
|---|---|---|---|
| 1 | **The wrong crate** | See a body shape on the frozen X-ray in Goods-In Scanning. Trace its number in Manifest Servers. Open the Quarantine Cage and get the crate's core to a relay. | **Ghost** chassis |
| 2 | **Night shift** | Finish Freight without hurting any staff. Next time, the Smuggler's Stash is open, with a note. Bank the parcel inside for its owner. | **Teo** joins and opens the Board |
| 3 | **Dress code** | Take a staff ID from a guard with no alarm raised. Find a uniform in the Old Locker Room. Leave by the personnel lift wearing it. | **Badge** chassis |
| 4 | **Still on the payroll** | Find a phone line with Pell's name on it in Manifest Servers. Pull his personnel file from Offices (HR). Open the clinic room it leads to in zone 3. | **Night Supervisor** program (staff and machines in the room obey you for 10 s), and the truth about what Pell heard |
| 5 | **Someone else's body** | Find another crew's dead body. Bank its memory core. Meet its pilot over comms, then win the race to a vault, or let them have it. | **The rival**: friend (sells rare mods) or enemy (hunts you, drops rare mods) |
| 6 | **Older than the tower** | Spot the bricked-up stone arch in the Plant. Find the original plans in Offices (Legal). Break through. | **The Old Precinct** floor, as a new choice in zone 1 |

Lead 1 uses the X-ray story Kev agreed for the Scanning room. Lead 4
follows Pell's secret in `STORY.md`, which is still a proposal.

### Rescues

**DECIDED (Kev, 23 Dec, "for now"):** story direction A in `STORY.md`. Runs are
rescues, and each person you bring out opens something. Who they are belongs to
that doc. This one sets what they unlock and when.

Rules:

- **One person per run** until the true ending, then three.
- They use the found-weapon slot, so you can't carry a lead item as well.
- They're too big for a relay. You have to carry them out through a floor exit.
- If the body dies, they wake up back at their desk. You can try again next run.
- Paydata never buys a rescue or speeds one up.

| Rescued | Found from | Opens |
|---|---|---|
| **Moss** | Start | One more exit open on every floor |
| **Oona** | Offices | **Headcount**, the almanac (below) |
| **Halina** | Offices | Vents and secret rooms on the map |
| **Femi** | R&D | The Carrier chassis |
| **Marchetti, twice** | R&D | Two dash variants: pick one per run. They change the normal dash, so they work on every body except the Frame |
| **Kit's copy** | R&D | The first hunter squad each run lets you go |
| **Joan** | Offices, once the zone 3 boss is beaten | **Intercepts:** about once a floor you overhear a guard call with a real tip |
| **Percival** | Executive | A fake-announcement program that draws guards away |
| **Dayshift** | The Core, once the other eight are out | The true ending |

### Vacancies: what each rescue costs

**Kev's idea (23 Dec):** take someone out and the company replaces them with
something nastier. It starts on the next run. Three rules:

1. **A rescue gives more than it costs.** The replacement never takes away the
   thing you just unlocked.
2. **It brings something new to deal with,** not the same guards with more health.
3. **You see it coming.** The job advert goes up in the van as soon as you know
   where the person is, so you can choose who to fetch first.

| You take out | You get | The vacancy is filled by | Why it's still worth it |
|---|---|---|---|
| **Moss** | An extra exit | Automated loaders that don't stop for people | They flatten guards too, and you can ride them |
| **Oona** | Headcount | An automatic bonus scheme: one Employee of the Month per floor, with better kit | Headcount says where, and they drop extra paydata |
| **Halina** | Vents and secret rooms on the map | Cleaning robots that patrol the vents | Her map shows their rounds as well |
| **Femi** | The Carrier | Armed Shells on the company's side | They're Shells, so you can jump into one |
| **Marchetti, twice** | Two dash variants | The original Marchetti, a hunter who uses whichever dash you didn't pick | You know the move before it's used on you |
| **Kit's copy** | The first hunter squad each run lets you go | A stricter captain, once Kit changes sides, who hides one hunter among the staff | One squad fewer, and Headcount marks impostors |
| **Joan** | Overheard tips | An automatic switchboard: a wall phone rings to call for backup, and you have a few seconds to stop it | Her tips stay complete, and she says which phone |
| **Percival** | Fake announcements | An automatic announcer that sends guards to your room | It says out loud where it's sending them |

After the true ending the other fifty-one share the Heat steps in section 7.

### Headcount, the almanac

**Kev's idea (23 Dec):** a *Plants vs. Zombies*-style collection book, opened by
rescuing Oona. The name and the entries are in `STORY.md`. How it fills:

| Page | First entry | Full entry |
|---|---|---|
| **Enemies and machines** | Meet one | Beat 10 of them, then ride one if it's a machine |
| **Bosses** | Reach one | Beat it |
| **Bodies** | Unlock the chassis | Reach the top of its service record |
| **Weapons, mods, programs** | Pick one up | Finish a floor with it |
| **People** | Learn their name | Bring them out |

- **It counts from run 1,** so pages you've already earned fill in at once when
  Oona arrives.
- **It shows who's trapped on which floor.** That makes it the map for rescues,
  while the van's board stays the map for leads.
- **A full page gives information, never power,** such as exact health and what
  a thing is weak to. Collecting is for its own sake, so nobody has to grind it.
- **Tidbits (Kev's idea):** interesting characters have three blanked-out lines
  on their page. One clears when you meet them, one from something you find, one
  from something you do. About 20 characters makes 60 small unlocks, or two a
  run up to the true ending.
- **Tidbits work before Oona too.** Until she arrives they're scraps pinned to
  the van's board, and she files them. Otherwise the early runs, which need small
  rewards most, would have none you can read.
- **Blank silhouettes** show what's still out there, which is a hint in itself.

### First-time boss rewards

The first win against each zone boss gives a permanent part, plus the elevator
shortcut already in the design. Zone 1: loader arm (Bench), and Boyle joins.
Zone 2: twin smartlink (Locker). Zone 3: military transponder (Mast), and Stray
joins. Boss rewards are kept at once, with no need to bank them.

### Keeping the drops good

Adding blueprints can make runs worse if good items get buried. So the starting
pool is small and solid, blueprints replace weak items where they can, and
*Leave it out* lets you remove three you don't like.

## 6. How the first runs should feel

| Run | What's new |
|---|---|
| 1 | Samurai or Work-frame, each with its own faults. Die in Freight, buy one upgrade |
| 2-3 | First lead appears. Second and third upgrades |
| 3-5 | First zone boss beaten. Boyle and the Locker, elevator shortcut |
| 6-10 | Frame bought. Teo and the Board, Oona and Headcount, then Ghost or Badge |
| 11-16 | Zone 3 regularly. Three or four chassis in the rolls |
| ~20 | First win for an average player |
| ~37 | Tree full, and the true ending |

**The promise:** every run ends with something new, big or small.

- **Big:** an upgrade, a lead step, a rescue or a new conversation.
- **Small:** a tidbit. Every floor has at least one you could still earn, so even
  a run that dies in Freight can find one.

**Where the numbers come from.** I ran a rough simulation (4,000 players per skill
level, 7 floors, guessed pay per floor and chance of clearing each one).

| Player | First win | Tree full | Upgrades after 10 runs |
|---|---|---|---|
| Weaker | run 28 | run 48 | 6 of 34 |
| Average | run 20 | run 37 | 8 of 34 |
| Strong | run 13 | run 28 | 11 of 34 |

These are for one life. Buying *Spare body* early brings an average player's
first win forward to about run 17.

A second pass added rescues, assuming the person you need turns up in 70% of the
runs that get far enough. That's where the finishing lines in section 7 come from.

**Vacancies are the number to watch.** Those finishing lines assume each rescue
helps as much as its replacement hurts. If each vacancy instead cuts the chance of
clearing a floor by just one percentage point, the true ending slips by
about 7 runs and the full list by about 10. So err on the generous side.

This only shows the costs hang together. It ignores the parts and station
unlocks, and real playtests should replace it.

## 7. After the first win

There are three finishing lines, each optional after the one before:

| Finish | What it takes | Average player |
|---|---|---|
| **First win** | Beat Crane once | about run 20 (17 with the spare) |
| **True ending** | Bring out the other eight, then win again | about run 37 (29) |
| **Everyone out** | Cross all sixty names off | about run 56 (47) |

The true ending lands at about the same time as a full upgrade tree, so money
and story run out together. After that the list takes over as the reason to play.

**The list of sixty.** Nine people have names and stories, which leaves fifty-one.
Each body can now carry three at a time. The main reward is the phone call home
in `STORY.md`. On top of that, the list opens something about every ten people:

| Out | Opens |
|---|---|
| 9 | Heat switches, and three seats instead of one |
| 20 | A second perk on one body in every rack |
| 30 | The Core as a floor you can visit |
| 40 | Choose the chassis of one body on the rack |
| 50 | A body with no perks and five faults, for very high pay |
| 60 | The last scene |

**Heat.** The tower gets harder as the list gets shorter: each step at 20, 30, 40
and 50 adds one permanent change, such as more cameras, faster hunters or an
extra boss phase. You pick which one comes next. Extra switches can be turned on
by choice for more paydata.

**Paydata after the tree is full** buys looks, not power: van decoration, body
paint and music for the van radio.

**Halcyon One** joins the rolls after the first win.

## 8. Build this first

The smallest version that shows whether the loop is fun, using what's already
in the game:

1. Paydata drops, and banking at one relay.
2. The rack: pick 1 of 3 Work-frames, with 4 perks and 6 faults between them. The
   Samurai joins once its model and sword animations are ready.
3. A plain menu with six upgrades: Plating I, Hot loads I, Cooling I,
   Bandwidth I, Second look, Burst upload.
4. Moss as the only rescue, matching the first playable in `STORY.md`.
5. Lead 3 (**Badge**), because it reuses the guard art.

Two number problems to avoid. Enemy health and damage are small whole numbers now
(a guard has 4), so both need multiplying by 10, as `RUN-GAMEPLAY.md` proposes.
Damage upgrades also only count when they save a shot, so check each step
against the shots-to-kill table in section 4.

## 9. Links to the other designs

- **In a run** (`RUN-GAMEPLAY.md`): each chassis's ability, wrecks, mods and
  programs, and what the trace does.
- **Team** (`TEAM.md`): station owners, the three scenes and the calls.
- **Story** (`STORY.md`): who gets rescued, what Headcount says, the phone
  calls home, and the plots of leads 4 and 5.
- **Floors** (`UPPER-FLOORS.md`): where parts and lead rooms sit, the locked
  floors and the floor count.
