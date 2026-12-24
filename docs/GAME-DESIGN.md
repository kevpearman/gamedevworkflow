# Game design: first draft (19 Dec 2026)

Everything here is a **draft for Kev to cut, change or approve**. Only what
`PREMISE.md` marks as agreed is settled. Names are placeholders. Avoid
Shadowrun IP names (corps, Red Samurai and so on) and use original ones.

---

## 1. Core loop

```
Van (hub) -> pick chassis + loadout -> jack in at the loading dock
  -> climb floors: fight, hack, loot, plant relays
  -> zone boss -> elevator shortcut unlocked
  -> body destroyed / trace maxed / jack out
  -> back in the van: spend paydata on upgrades -> repeat
```

- **A run** is one breach of the tower. It ends when you run out of bodies,
  jack out voluntarily, or the trace forces the van to flee.
- **Bodies are lives.** The van holds a small stock of chassis (2-3 at the
  start). When a body is destroyed, the next one deploys at the most recent
  relay. The trace keeps counting.
- **Bodies are lost, the runner isn't.** That's the in-world reason runs repeat.

## 2. The tower

Four zones of about three floors each. Each zone ends in a mini-boss, and the
final boss waits at the top. That's sized for a first game.

| Zone | Floors | Feel | Mini-boss (idea) |
|---|---|---|---|
| 1. Sublevels | Loading dock, parking, maintenance | Concrete, sodium light, freight | Security chief in a cargo loader mech |
| 2. Offices | Open-plan, server rooms, atrium | Amber CRTs, glass, rain on windows | Twin bodyguards |
| 3. R&D | Labs, test ranges, clean rooms | Cyan light, prototypes, quarantine | Prototype combat android |
| 4. Executive | Penthouse, boardroom, rooftop pad | Luxury, art, private army | Final boss |

- **Floors are reshuffled every run** from hand-authored rooms (the room kit),
  not fully procedural. Same zone, same rules, different layout. This keeps the
  D3/D5 room-graph work useful.
- **Exits** need a keycard (found on the floor) or a hack.
- **Elevator shortcut:** after you beat a zone's mini-boss, later runs can
  start at that zone (Souls-style shortcut). The cost: you skip that zone's loot.

## 3. Moment-to-moment play

- **Shooting is the main verb** (ranged first, per D8). Aim, shoot, dodge or
  dash, use cover.
- **Camera (agreed 19 Dec): top-down, Binding of Isaac style.** You move
  room to room. A room's doors lock until it's cleared or hacked open.
- **Hacking is the second verb.** It uses a **bandwidth** meter that refills
  over time. You hack cameras, doors, turrets, drones and terminals, but
  hacking is loud, so it raises the trace. This is where the deckbuilder idea
  can live later as hacking programs you pick like cards.
- **What hacking does (draft):**
  - Doors: open a locked door or secret room, or seal one to trap enemies.
  - Cameras: blind them so they don't raise the trace.
  - Turrets and drones: take one over so it fights for you.
  - Cyber enemies: stun, overheat or jam their smart weapons.
  - Room systems: kill the lights, electrify the floor, trigger sprinklers.
  - Terminals: reveal the floor map, find paydata, make vending machines pay out.
  - Programs work like Isaac's active item: one equipped, recharged by
    clearing rooms. Quick hacks use bandwidth and take a second or two while
    you stand exposed.
- **Loot:** weapons, cyberware mods, programs, keycards, scrip (spent during
  the run) and paydata (kept between runs).
- **Relays:** you carry a few relay charges and plant them at relay points.
  A relay is your respawn point for the rest of the run and an exit point
  where you can jack out and keep your loot.

### Trace (soft clock)
- Rises over time, and faster when you set off alarms, get seen by cameras
  or hack.
- Thresholds: **Alert** (more patrols) -> **Lockdown** (doors seal, turrets
  arm) -> **Hunters** (a corp kill team comes after you).
- At max, the van has to move. The run ends, but you keep whatever you've
  already banked.

## 4. Upgrade paths

**Per run (lost when the run ends)**
- Weapons: pistol, SMG, shotgun, rifle, then exotics (rail gun, smart gun).
  These are separate models attached to the hand bone.
- Cyberware mods in body slots: head (sensors, smartlink aim assist),
  torso (armour plating), arms (recoil, arm blade), legs (dash, speed).
- Programs: Spoof (blind a camera), Possess (take over a turret or drone),
  Overload (stun), Breaker (open a door without a keycard), Blackout (kill
  the lights).

**Rogue Legacy-style progression (Kev's preferred model, 19 Dec)**
- Paydata buys upgrades on a **hideout/van upgrade tree**, like Rogue
  Legacy's manor. Each node unlocks a stat, a chassis type or a service.
- **Pick 1 of 3 bodies** before each run. Each body is randomly rolled with
  **quirks**, good and bad (cheap street bodies with glitches): overclocked
  reflexes, colour-blind optics, faulty gyros, a loud servo that makes noise.
  - **Every body has at least one pro and one con**, so no body is strictly
    best and the choice always matters.
  - **Junk bonus:** the worse a body's overall roll, the bigger its paydata
    multiplier (Rogue Legacy 2 gives gold for negative traits). Playing a
    wreck is a deliberate high-risk, high-reward choice.
- Unspent scrip is lost when you jack in (the fence takes a cut), so you
  spend before each run.
- Possible extra: pay to lock last run's floor layout (Rogue Legacy's architect).

**Permanent (bought with paydata in the van)**
- **Chassis:** unlock new body types.
  - Courier: fast, light armour, extra dash.
  - Frame: slow, heavy armour, two weapon mounts.
  - Ghost: weak, but can cloak, and hacks are quieter.
  - Later: a drone-carrier chassis that deploys its own mini-drone.
- **Van:**
  - Rig: more bandwidth.
  - Cooling: slower trace.
  - Antenna: more relay charges, longer range.
  - Fabricator: more spare bodies per run, or better starting gear.
  - Decoy: resets the trace once per run.
- **The crew:** the team in the van unlock hub services, help during runs and
  deliver story between runs. Draft line-up in `TEAM.md`.

## 5. Enemies

| Enemy | Role | Zones |
|---|---|---|
| Security guard | Basic pistol grunt | 1-2 |
| Riot trooper | Shield, pushes forward, flank him | 1-3 |
| Heavy | Minigun, slow, area denial | 2-4 |
| Hover drone | Light flying shooter, comes in groups | 1-4 |
| Swarm | Tiny drones, rush you, weak alone | 3-4 |
| Spider mine | Crawls to you and explodes | 2-3 |
| Cyber hound | Fast melee, tracks hidden bodies | 2-4 |
| Turret / camera | Static. Cameras raise the trace, turrets shoot. Both hackable | 1-4 |
| Lab prototype | Glitchy android, unpredictable | 3 |
| Elite guard | The corp's private army, uses tactics and cover | 4 |
| **Hunter team** | Trace response. Tough, relentless | any |

**Final boss candidates** (Streets of Rage 3 / Final Fight energy):
1. **The corp leader in a super-robot** (RoboCop / ED-209). Big, readable,
   phased fight, and the most arcade-like.
2. **The tower's AI.** It possesses the building itself (turrets, doors,
   drones) and finally a body of its own. More Gibson.
3. **Both:** you beat the leader's robot, then the AI takes over the wreck.

## 6. Story elements

- **Setting:** an unnamed megacity in a Blade Runner-style perpetual night.
  The Spire is a corp arcology (placeholder corp name: Halcyon Dynamics).
- **The runner:** a decker/runner, maybe with a small team, working from the van.
- **Delivery:** light-touch, so it never stops a run. Kev isn't sold on
  Hades-style "story advances through death", so story moves with
  progress up the tower and with upgrades.
  - Comms chatter from the team during runs.
  - Paydata fragments found on floors (emails, logs, voice memos).
  - Short hub conversations in the van between runs (Hades-style).
  - Boss encounters.
- **The tower AI** is watching the whole time and comments now and then.
  That lets you hint at a twist.
- **Why climb? (open).** Seeds to pick from later:
  1. A routine extraction job goes wrong and a teammate is trapped inside.
  2. The AI itself hired you through a fixer, and you don't know it yet.
  3. Revenge: the corp burned your old crew, and the leader is at the top.
- **Later:** magic, metahumans, outdoor areas.

## 7. Reference games (Kev, 19 Dec)

- **Rogue Legacy:** the progression model (see section 4). Adopted.
- **Hades:** worth considering for van conversations between runs and
  choosing 1 of 3 upgrade offers. Not for story-through-death.
- **Syndicate (1993):** the theme. Corp towers, cold corporate menace,
  cybernetic agents.
- **Hotline Miami:** noise drawing enemies, in some form (gunshots,
  alarms, loud body quirks).
- **Binding of Isaac:** camera and room structure.
- **Arkham Asylum:** predator rooms and height layers in top-down (Kev liked this, 19 Dec).
- **Deus Ex:** rooms with more than one solution (shoot, hack, sneak, or
  find another way such as a vent or a side door). Adopted.
- **Returnal:** corrupted pickups. Strong cyberware or programs that carry a
  malfunction (it jams, leaks noise, raises the trace) until you cleanse it
  at a terminal or clear enough rooms. Adopted.
- Studied and rejected: **Enter the Gungeon**.
- Still to look at: Invisible Inc. (alarm level), Dead Cells (blueprints),
  Ruiner (closest existing game).

## 8. Open questions

- Run length target: 20-40 minutes for a full climb?
- Is melee in at launch, or ranged only (D8)?
- Final boss and the motive.

## 9. Next design work (proposed 19 Dec)

1. **Room catalogue** (drafted in `ROOMS.md`). Floors are built from hand-made rooms, like Isaac,
   plus fixed set pieces (intro loading dock, zone boss floors, penthouse).
   Draft room types: combat, security hub (cameras off for the floor),
   server room (big hack), black-market terminal (shop), relay room, vault
   (treasure), vent or secret room, elevator or boss room.
2. **Movement in top-down** doesn't have to be flat. Draft ideas: vents and
   crawlspaces under walls, catwalks and mezzanines as a second height layer
   (shoot down from above), holes to drop to the floor below, vaulting low
   cover, and leg mods like a grapple. This fits D4 (depth as punctuation).
3. **Hacking minigame** for big hacks only (terminals, vaults, security
   hubs). Quick combat hacks stay instant. Draft: an original grid where you
   route a signal past ICE, and the programs you've looted act like cards in
   it, which is where Kev's deckbuilder interest lives. Under 10 seconds,
   and the trace rises while you're hacking. Inspired by Deus Ex and
   Cyberpunk 2077's breach protocol, but not a copy of either.
4. Then: the quirk list for bodies, enemy behaviour specs, and a
   vertical slice plan (one floor of zone 1).

## 10. First Tripo shopping list (when approved)

Characters (rigged, about 95 credits each): base proxy chassis, guard, riot
trooper, heavy, cyber hound. Mechanical (about 55-95): hover drone, turret,
camera, spider mine. Props (about 55 each): around 15 for the sublevels and
offices, plus the van. **Rough total: 1,800-2,200 credits** of the ~5,950.
