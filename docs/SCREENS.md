# Screens and portraits: second draft (24 Dec 2026)

**Status:** Kev likes the layouts (24 Dec). He turned down the first look as too blocky
and PowerPoint-like, and asked for portraits made from 3D models, like the guards. This
draft keeps the layouts and changes the look. The rest is PROPOSED unless marked DECIDED.
Names, numbers and sample text are placeholders.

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

**Proposal: you don't walk around it.** The van is one picture, cut open. Move left and
right between the stations. It gets you from a lost body to the next run in seconds, and
needs one background, not a walkable room.

| Spot | Opens |
|---|---|
| **Mast, Rig, Bench, Locker, Board** | That person's upgrades and conversation |
| **Board** | Also leads, scraps and the job adverts for vacancies |
| **The list** | The sixty names, and Headcount once Oona is aboard |
| **The rail** | Pick a body |

It fills up as `TEAM.md` describes: people, rescued copies on small green screens, and
a barcode on the wall for each lost body. A label glows when there's something new.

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

### The two routes

| | A. 3D models only (recommended) | B. 3D model, then an image generator |
|---|---|---|
| **State** | Working: ten people, the guard and the Shell | Not tried. Claude has no image generator here |
| **Looks like** | The picture above: clean, a bit smooth, like the guards | More skin, hair and cloth detail |
| **Tripo credits** | 0 | 0, plus whatever the image generator charges |
| **Same face, five expressions** | Exact | Each picture can drift, so each needs checking |
| **A new person** | A few lines of settings and about a minute to render | The same, then a generator pass for each expression |

**Why A:** it already matches the guards, costs nothing and stays consistent. B can be
added later to any face without redoing work, because A's picture is what it starts from.

**Making the heads in Tripo isn't worth it.** Our 10k-polygon characters are too coarse for
a close-up, so each person would need a separate head model: about 60 credits each at the
HighDetail setting, so **about 960 credits for 16 faces**. They also come without a movable
face, so there'd be no expressions.

### To try route B on one face

1. Take `game-design/portrait-bases/pell_neutral.png` from the project files.
2. Give it to an image generator that accepts a starting picture, with a low change
   strength (about 30%).
3. Use this prompt, plus the person's line below:

> Keep this exact face, pose, clothes and lighting. Turn it into a painterly realistic
> portrait: real skin texture, individual hairs, woven cloth, worn metal. Black and white,
> plain near-black background, one strong light from the upper left. 1980s, no holograms,
> no text.

| Person | Add |
|---|---|
| **Pell** | A man in his fifties, wire-frame glasses, chrome sockets at the temple with a cable, knit cardigan, light stubble, tired sharp eyes |
| **Dayshift** | The same man eleven years younger, suit, tie and telephone headset, hopeful |
| **Mags** | A woman in her sixties, short grey hair, weathered brown skin, reading glasses pushed up, one earpiece, faintly amused |
| **Quill** | A slim, androgynous surgeon in their late thirties, shaved head, magnifier lens on a headband, apron, dark circles under the eyes |
| **Moss** | A stout dock foreman in his late fifties, woollen hat, pencil behind the ear, looking off to one side |
| **Teo** | A man in his early twenties, hi-vis vest, lanyard, messy dark hair |
| **Boyle** | A heavyset man in his fifties, grey moustache, ear defenders, dungarees, offended |
| **Joan** | A woman in her forties, set hair, operator's headset, striped blouse, knowing half-smile |

If the result still looks like Pell, repeat it with `pell_concerned.png`. **The test is
whether both pictures are clearly the same man.**

### Who, and when

| When | Faces | Modelled |
|---|---|---|
| **First playable** | Pell, Dayshift, Mags, Quill, Moss, a guard | All |
| **With zone 1 finished** | Boyle, Teo | Both |
| **Offices** | Oona, Halina, Joan, Kit | Oona, Joan |
| **R&D and up** | Femi, Marchetti (one face, used three times), Stray, Percival, Crane | Crane |
| **The other fifty-one** | The same heads with different settings, hair and clothes | Not yet |

**Still rough:** clothes come from a small free wardrobe, so Pell's cardigan is really a
jacket and Moss has no work coat.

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
6. A plain list for upgrades. The van picture can wait.

## 8. Open for Kev

1. Portraits: 3D models only, or test an image generator on top (section 6).
2. Is it right that you pick stations in the van and don't walk around it?
