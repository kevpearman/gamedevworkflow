# Screens and portraits: first draft (24 Dec 2026)

**Status:** everything here is PROPOSED for Kev, unless marked DECIDED. Names, numbers
and sample text are placeholders.

This doc owns how information is shown: the in-run display, the calls, the van, the
menus and the portraits. What the information *is* belongs to `RUN-GAMEPLAY.md`,
`UPGRADES.md`, `TEAM.md` and `STORY.md`.

**Clickable version:** https://claude.ai/artifact/3ZXvxej1r7P2ffsSr4Cyvo (private to Kev).
The pictures below are the same screens, at 1920x1080. The rooms are real frames from
the game. The van, the drone and the faces are stand-ins.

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
- **Health is slanted blocks and bandwidth is rising bars**, like phone signal. Different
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

The one bright screen in the game, because it's the company's software. Tidbits sit
under the review as three blanked-out lines, for named characters only.

### Title and end of a run

![Title](screens/01-title.jpg)
![End of a run](screens/13-end-of-run.jpg)

"Signal lost", not "You died", because Pell is fine. It always lists something new,
which keeps the promise in `UPGRADES.md` section 6. One button goes straight to the next body.

## 5. Look

**Colours** come from the 16 in `ART-DIRECTION.md`, with **one addition: phosphor green
`#7FD48A`, used only for the copies.**

| Colour | Means |
|---|---|
| Amber `#F2B866` | You, the crew, the thing to press |
| Cyan `#3FC6D6` | The company, and hacking into it |
| Green `#7FD48A` | The copies |
| Red `#E0384A` | Danger only |
| Cream `#FFE9C2` | Reading text, and the outline of what's selected |

**Never colour alone.** Crew portraits have slightly rounded corners, the company's are
square and the copies' are very round, like an old screen.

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

**Every face is made once in greyscale. The game adds the colour, scan lines and glow.**
So one picture works in any colour, and faces made at different times still match.

- **Size:** 720x840, head and shoulders, light from the upper left, eyes about 45% down.
  Shown at about 540x600 in a call and 120x136 in a run.
- **Set:** neutral, talking, concerned, grim, smirk. Talking swaps with neutral.
- **Guards come from their 3D models,** so any enemy we've built can be on a call for free.

### Which style: open, for Kev

| | A. Flat and graphic (recommended) | B. Painted and realistic |
|---|---|---|
| Looks like | The mock-ups | The draft prompt in `CHARACTERS.md` |
| Made by | Claude, from `screens/source/portraits.py` | Kev, in an image generator |
| Reads at 120 px | Yes | Needs care |
| Same face, five expressions | Exact | The hard part |

### Who, and when

| When | Faces |
|---|---|
| **First playable** | Pell, Dayshift, Mags, Quill, Moss, a guard (from the model) |
| **With zone 1 finished** | Boyle, Teo |
| **Offices** | Oona, Halina, Joan, Kit |
| **R&D and up** | Femi, Marchetti (one face, used three times), Stray, Percival, Crane |
| **The other fifty-one** | A few heads with swapped hair, glasses and clothes |

### Prompts, if Kev picks B

**Use this first part every time,** then add a person:

> Head-and-shoulders portrait, three-quarters to camera, plain near-black background.
> Black and white, strong single light from the upper left, right half of the face in
> shadow. Painterly realism with broad, simple shapes that stay readable when very small.
> 1980s retro-futurist, worn and practical, no holograms. Neutral expression. No text.

| Person | Add |
|---|---|
| **Pell** | A man in his fifties, wire-frame glasses, two small chrome sockets at the temple with a cable plugged in, worn knit cardigan over a work shirt, receding hair, tired sharp eyes, light stubble |
| **Dayshift** | The same man eleven years younger, fuller dark hair, wire-frame glasses, pressed white shirt and tie, staff badge, telephone headset, hopeful look. Use Pell's picture as the reference |
| **Mags** | A woman in her sixties, short grey hair, weathered brown skin, faded transit-company jacket, one earpiece, reading glasses pushed up on her head, faintly amused |
| **Quill** | A slim, androgynous surgeon in their late thirties, shaved head, magnifier lens on a headband, stained apron over an old hospital top, dark circles under the eyes |
| **Moss** | A stout dock foreman in his late fifties, woollen hat, high-collared work jacket, pencil behind the ear, looking off to one side as if for a late lorry |
| **Teo** | A man in his early twenties, hi-vis vest over a hoodie, ID tag on a lanyard, messy dark hair, glancing sideways |
| **Boyle** | A heavyset man in his fifties, grey moustache, ear defenders round his neck, work jacket with the logo torn off, offended look |
| **Joan** | A woman in her forties, early-1980s set hair, telephone operator's headset, blouse with a round collar, knowing half-smile |

For the other expressions, feed the neutral picture back in and ask only for the change:
"same person, same light and clothes, now worried".

## 7. Build this first

1. The four corners and the crosshair, replacing today's one-line text.
2. The voice strip, with Mags.
3. The full-screen call, enough for the opening.
4. Pick a body, with the voice row hidden.
5. The end-of-run screen.
6. A plain list for upgrades. The van picture can wait.

## 8. Open for Kev

1. Portrait style, A or B (section 6).
2. Is it right that you pick stations in the van and don't walk around it?
