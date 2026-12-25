# Screens and portraits: second draft (24 Dec 2026)

**Status:** Kev likes the layouts, and says the 3D-model look is good enough for now
(DECIDED, 24 Dec). He asked for the van in the game's own view, bigger and with decent gear:
that version is in section 4. The rest is PROPOSED unless marked DECIDED. Names, numbers and
sample text are placeholders.

This doc owns how information is shown: the in-run display, the calls, the van, the
menus and the portraits. What the information *is* belongs to `RUN-GAMEPLAY.md`,
`UPGRADES.md`, `TEAM.md` and `STORY.md`.

**Clickable version:** https://claude.ai/artifact/3ZXvxej1r7P2ffsSr4Cyvo (private to Kev).
The pictures below are the same screens, at 1920x1080. The rooms are real frames from
the game. The panels, the van and the faces are 3D models, rendered and lit.

---

## 1. The idea in five lines

1. **Each corner has one job.** Voices top left, the tower top right, your body bottom
   left, your weapon bottom right. The middle belongs to the fight.
2. **What you need mid-fight sits on the crosshair.** Bullets and bandwidth are drawn
   around it, so you never look away to check.
3. **A portrait's colour says whose side it's on.** Amber for the crew, cyan for the
   company, green for the copies.
4. **The van is a place, not a menu.** You pick from what's in it.
5. **The Spire's lit windows are the people still inside.** Bring someone out and a
   window goes dark, on the title screen and from the van.

## 2. In a run

![Fight](screens/07-fight.jpg)

| Corner | Shows | When |
|---|---|---|
| **Top left: voices** | Portrait, name, one line | Only while someone speaks |
| **Top right: the tower** | Rooms nearby, floor and room, trace, "3 left" with a lock | Always. The lock only while sealed in |
| **Bottom left: your body** | Health, patches, bandwidth, program | Always |
| **Bottom right: your weapon** | Bullets, magazine, the other gun | Always |
| **Crosshair** | Bullets on the right, bandwidth on the left | Always |
| **Screen edge** | Red arrow towards an enemy you can't see | While they're off screen |

- **Trace is four blocks**, one per level: Quiet, Alert, Lockdown, Hunters. The current
  level is written beside them.
- **Health is a row of wide lamps and bandwidth is rising tubes**, like phone signal. Different
  shapes, so nobody has to tell amber from cyan.
- **Doors sit in the middle of each wall,** so nothing permanent goes there.
- Scrip, paydata and mods live on the pause screen. They show for 2 seconds when they change.

### Holding the hack button

![Hacking](screens/09-hacking.jpg)

The room loses its colour and everything hackable gets a box, its cost in bars and
what will happen. The map and trace hide, because terminals are often on the back wall
behind them. The big-hack minigame has its own design thread.

### Riding a machine

![Riding a drone](screens/10-riding-a-drone.jpg)

- A cyan edge means "this isn't your body".
- Bottom right shows the machine, seconds left and the way back.
- Bottom left keeps your body's health. **The picture is the *Corner eye* upgrade.**
  Without it that space reads only "Your body, in a locker, 2 rooms back".
- Health never flashes when the body is hit, because Kev chose no warning. *Tripwire*
  adds a red frame and a sound.

### Overheard calls

![Overheard call](screens/08-overheard-call.jpg)

Two guards in cyan, then Joan in green. The room she means is outlined on the map, so
missing the words doesn't lose the tip. Play never stops.

### Salvage, pause and map

![Salvage](screens/11-salvage.jpg)
![Pause and map](screens/12-pause-map.jpg)

Each salvage card says what it replaces. Pausing shows the floor map, the body's
faults, its mods and what you'd lose.

## 3. The full-screen call

![Call](screens/02-call.jpg)

For the opening, story scenes and bosses. The nod is to *Metal Gear Solid*, but the
picture is a phone line: two faces joined by a cable, because Pell and his copy are
both telephone men.

- **Two clocks.** Pell's moves. The copy's always says 3:10.
- **The speaker is lit** and the listener dims slightly. Two mouth frames and a voice blip.
- Space for the next line, Tab to read back, hold Esc to skip.
- On hold, the copy's picture is swapped for the company logo while the hold music plays.
- **Steward has no face:** a cyan screen with a polite smile drawn as one line. As people
  are rescued, bits of other faces show through it.

## 4. The van

![The van](screens/03-van.jpg)

**DECIDED (Kev, 24 Dec): the van uses the same view as the game, and it's bigger.** The crew
are breaking into a megacorporation, so it's a serious mobile base, not a small van. It's
drawn as an old outside-broadcast lorry; the crew still call it "the van".

- **Same camera and scale as a run:** 35 degrees down, 128 pixels to the metre. It's about
  12 m by 6 m inside and fits one screen, so the camera never moves.
- **Good gear from the start.** Upgrades improve working equipment, they don't fill an empty van.
  It stays early 80s: glass monitors, tape reels, cables. Cyan light is equipment, amber is people.

**PROPOSED: you walk Pell around it,** with the same controls as a run. **Tab** goes straight to
picking a body from anywhere, so a quick restart never needs the walk.

| Spot | What it is | Opens |
|---|---|---|
| **Mast** | Mags at the wheel, dish on the roof | Mags's upgrades and conversation |
| **Rig** | Reclined jack-in couch, video wall, server racks | Rig upgrades |
| **Bench** | Quill's workbench with a robot arm | Body upgrades |
| **Bodies** | Three lit charging bays (was "the rail") | Pick a body |
| **Plan table** | The tower drawn in light (was "the board") | Leads, scraps, job adverts for vacancies |
| **The list** | The sixty names on the wall | The names, and Headcount once Oona is aboard |
| **Rescued** | Green monitors, one per copy | Their conversations |
| **Locker** | Empty until Boyle joins | Weapons |

The sofa end leaves room for more crew. It fills up as `TEAM.md` describes, with a barcode on
the wall for each lost body. A label glows when there's something new.

**What walking needs:** Pell as a walking sprite, baked like the guard. The first playable can
start with this picture and jump between spots, then add the walk.

**Not matched yet:** the title screen still shows the smaller van.

### Pick a body and a voice

![Pick a body](screens/04-pick-a-body.jpg)

Both choices on one screen. **Plus and minus signs mark perks and faults,** not green and
red: red is kept for danger, and green now means copies.

### An upgrade station

![Upgrade station](screens/05-upgrade-station.jpg)

All five stations share this layout. Each tier says in words what opens it.

### Headcount

![Headcount](screens/06-headcount.jpg)

One big company monitor filling the screen, because it's the company's software. Tidbits sit
under the review as three blanked-out lines, for named characters only.

### Title and end of a run

![Title](screens/01-title.jpg)
![End of a run](screens/13-end-of-run.jpg)

"Signal lost", not "You died", because Pell is fine. It always lists something new,
which keeps the promise in `UPGRADES.md` section 6. One button goes straight to the next body.

## 5. Look

**Everything on screen is a thing you could touch.** Menus are hardware bolted to the
van's wall: monitors, worn metal plates, paper tags, tape labels and backlit buttons,
under one warm lamp. No flat rectangles.

| It is | Used for |
|---|---|
| **A monitor** | Faces, maps, Headcount |
| **Paper, held by tape or a clip** | Details, notes, totals, what a body is like |
| **A metal plate with a lamp** | An upgrade. A cream lamp means fitted, amber means you can buy it, dark means locked |
| **A lit amber button** | The main thing to press |
| **Lamps and tubes in a strip** | Health, bandwidth and trace during a run |

**How it's made:** each panel is modelled in Blender at its exact place on screen,
rendered once and used as a picture. The game draws the words on top, so text stays
sharp and can be resized or translated. Lamps and buttons will need on and off versions.
The scripts are in `screens/source/`, and the greyscale faces are in `screens/portraits/`.

**Colours** come from the 16 in `ART-DIRECTION.md`, with **one addition: phosphor green
`#7FD48A`, used only for the copies.**

| Colour | Means |
|---|---|
| Amber `#F2B866` | You, the crew, what's selected, the thing to press |
| Cyan `#3FC6D6` | The company, and hacking into it |
| Green `#7FD48A` | The copies |
| Red `#E0384A` | Danger only |
| Cream `#FFE9C2` | Reading text on metal. On paper, text is dark brown ink |

**Never colour alone.** Every portrait has the name written beside it, and the company's
own screens use a typewriter-style font.

**Fonts,** both free to ship under the SIL Open Font License: IBM Plex Sans Condensed for
nearly everything, IBM Plex Mono for company screens and clocks.

**Size.** Nothing is under 24 px at 1080p. Xbox's guideline asks for at least 18 px on
PC and 26 px on console, and for text that scales up to 200%
([XAG 101](https://learn.microsoft.com/en-us/xbox/accessibility/xbox-accessibility-guidelines/101)).
A later console version would need the smallest text raised.

**Settings to have from the start:** text size, screen shake, flash, call speed, hold or
press for hacking, and rebinding. Button pictures change with the device in use.

## 6. Portraits

![Portraits](screens/14-portraits.jpg)

**Every face is a 3D head, lit by the same three lights as the guard.** It's rendered
once in greyscale, and the game adds the colour, scan lines and glow. So everyone
matches, and one picture works in any colour.

- **Size:** 720x840, head and shoulders, light from the upper left. Shown at about 520x580
  in a call and 120x136 in a run.
- **Set:** neutral, talking, concerned, grim, smirk. It's the same head each time, so the
  face never drifts between expressions.
- **Dayshift is Pell's own head,** made younger, with different hair and clothes.
- **Guards and Shells** use the models already in the game.

### Pell

**DECIDED (Kev, 25 Dec): the whole cast keeps the 3D portraits.** Kev's own picture of Pell is the
reference for his face, and for his Tripo model later. It isn't used directly.

- **Face, from Kev's picture:** cropped grey-brown hair, short grey beard, square wire glasses,
  temple sockets with a cable, heavy brow and jaw.
- **Clothes (Kev, 24 Dec): a B-movie action hero with something about him, but not streetwise.**
  PROPOSED: a worn navy company jacket over a work shirt, with his old telephone headset round his neck.
- The reference is `game-design/references/pell-face-kev.png` in the project files.

### Which models

**DECIDED (Kev, 24 Dec):** these 3D models are good enough for now. Each character gets their
own Tripo model eventually, and these stand in until then. **Tripo credits go to the game first.**

A Tripo character has no movable face, so its portrait would have one expression. Check
that on the first one before replacing these.

**Parked:** running the pictures through an image generator for more skin and cloth detail. The
starting pictures are in `game-design/portrait-bases/` in the project files if it's wanted later.

### Who, and when

| When | Faces | Modelled |
|---|---|---|
| **First playable** | Pell, Dayshift, Mags, Quill, Moss, a guard | All |
| **With zone 1 finished** | Boyle, Teo | Both |
| **Offices** | Oona, Halina, Joan, Kit | Oona, Joan |
| **R&D and up** | Femi, Marchetti (one face, used three times), Stray, Percival, Crane | Crane |
| **The other fifty-one** | The same heads with different settings, hair and clothes | Not yet |

**Still rough:** clothes come from a small free wardrobe, so Moss has no work coat.

### Where the parts come from

Heads, skin, hair and clothes are from the MakeHuman project's public-domain (CC0) data,
taken from the npm package `ara3d-data` 1.4.0. The desk, lamps, radio and other van props
are from [Poly Haven](https://polyhaven.com), also CC0. Both can be used in a sold game
with no credit needed.

## 7. Build this first

1. The four corners and the crosshair, replacing today's one-line text.
2. The voice strip, with Mags.
3. The full-screen call, enough for the opening.
4. Pick a body, with the voice row hidden.
5. The end-of-run screen.
6. The van picture, jumping between spots. Walking comes after.

## 8. Open for Kev

1. Walk Pell around the van, or jump between the spots?
