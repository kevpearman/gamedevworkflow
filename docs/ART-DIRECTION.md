# Art direction brief (draft, updated 18 Dec 2026)

**References:** Blade Runner, Shadowrun, William Gibson (Neuromancer, the Sprawl books).
Lines marked **[guess]** are Claude's proposals and need Kev's yes or no.

## The one-line pitch

**A used future, seen at night, from the street.** Technology from the
1982 idea of tomorrow, bolted onto old buildings, worn down by rain and
nobody's maintenance budget. Lonely and quiet, not loud.

This matters because cyberpunk is the most common style in every
generative model (D10). The default output is purple synthwave with
holograms. Everything below is there to pull away from that default.

## Era of tech

- **Retro-fitted, not sleek.** Old stone, brick and concrete buildings
  with ducts, cable runs, junction boxes and cheap panels added later.
  You can see where the new stuff was screwed into the old.
- **The early-80s future.** CRT monitors with green or amber text, chunky
  keyboards, coiled cables, analogue dials, tape, beige and gunmetal
  cases. No touchscreens, no floating holograms, no smooth white plastic.
- **Gibson's rule: "the street finds its own uses for things."** Tech is
  repaired, taped, rewired and repurposed. Corporate kit is clean and
  rare; street kit is everywhere and filthy.
- **Working assumption (Kev, 18 Dec):** the building we already have
  (atrium, west corridor, west office) is a **retro-fitted old civic
  building**, such as a precinct or a city hall, now run by a
  corporation. There is no story yet, so this holds until one exists.

## Palette (16 colours)

A restricted palette that the sprite bake snaps to, which R10 and R12 can
check automatically. The darks and the amber come from the placeholder
rooms already in the repo, so nothing built so far is off-palette.

| Role | Colours |
|---|---|
| Darks (most of the screen) | `#0B0C14` `#161826` `#23243A` `#2F3044` |
| Concrete, lit | `#474A61` `#6E7088` `#A9A8B8` |
| Rust, brass, old wood | `#3A2A22` `#6B573D` `#A87A4A` |
| Sodium amber (warm light) | `#F2B866` `#FFE9C2` |
| Cyan neon (cold light) | `#1E5A6B` `#3FC6D6` `#D8FBFF` |
| Alarm red | `#E0384A` |

- **Two light colours, not a rainbow.** Warm sodium amber from old
  street lamps and desk lamps; cold cyan from corporate screens and
  signs. Blade Runner's look is mostly this pairing.
- **[guess] Colour carries meaning,** which helps a level-design game:
  amber means human, old, safe or usable; cyan means corporate, locked or
  watched; red is kept only for danger and hostiles. Nothing else may use
  red.
- No purple or pink gradients. **[guess]** If we want a third neon hue
  later, add one magenta and give it one job.

## Materials

Wet concrete, stained tile, corrugated and riveted metal, scratched
brass, old wood panelling, cheap plastic housings, rubber cable, frosted
and wired glass, chain-link. Everything is a little dirty. Surfaces are
mostly **matte**; only wet floors, glass and chrome are shiny, so the
shine reads as an event. Corporate surfaces are the only clean ones,
which makes them look wrong in a good way.

## Lighting

- **Mostly dark.** 60 to 70 percent of a frame sits in the four darks.
  Light is scarce, so where it falls is where the player looks.
- **Practical lights only:** lamps, screens, signs and windows. Every
  light has a visible source in the room.
- **Light through things:** blinds, grilles, fans and rain-streaked
  windows, cast as shafts and slats (the corridor plate already does this
  with window light on the floor).
- **Characters get a cold rim and a warm key.** Cyan rim from behind,
  amber from the front or side. This separates a 64 px figure from a dark
  background, and it falls out of the 3D bake plus normal maps (D11).
- Haze and smoke soften distant layers; rain is a separate overlay, not
  baked into tiles. How much of the game is outdoors waits for the story.

## Mood

Noir, damp, 3 a.m. Gibson's tone: precise, tactile, brand-named, slightly
tired. The world is busy, but the places the player goes are emptied out.
Shadowrun adds the street-level crew feel: trench coats, armour plates
over street clothes, guns that look heavy and used. Shadowrun's magic,
elves and orks are **out for now** and may come back later (Kev).

## Sprites (characters and props)

- Side view, snapped to the palette.
- **Style: smooth 2.5D, not pixel art (Kev, 19 Dec; project-notes D13).**
  3D models, generated or bought, baked to sprites with the lighting rig
  baked in and normal maps so the room's 2D lights still affect them.
  Design resolution 1920x1080; characters about 180-200 px tall there,
  baked at 1440p scale so they stay sharp on bigger screens.
- **Silhouette first.** Each character type must read in solid black:
  coat shape, hood, gun, posture. Test it in the bake by rendering a
  flat-black pass.
- Chunky shapes, few details, one or two accent colours each. A coat
  collar or a cyber-eye can glow; the whole figure can't.
- Emissive bits (screens, eyes, sign letters) live in a separate
  emission layer so the 2D lights don't darken them.

## Tilesets (environments)

- Built as 3D kit pieces and baked to a tile atlas with normals (D10,
  R11). Kit list to start: concrete wall, tiled wall, wood panel, floor
  (dry and wet), pillar, window with blinds, doorframe, duct, cable run,
  junction box, vent, pipe.
- **The base tiles stay plain and dark;** variety comes from a decal
  layer on top: grime, posters, stencils, cables and signage.
- Signs use **invented corporate brands** and readable text. **[guess]**
  avoid the fake-kanji wallpaper that every generated cyberpunk image has.
- One light source per tile edge at most, so baked lighting doesn't
  break across tile seams; real lighting comes from Godot's 2D lights.

## Avoid

Synthwave purple, holograms everywhere, clean chrome cities, glowing
everything, generic neon kanji, mirror-shiny floors in every room.

## Decided so far (Kev, 18 Dec)

1. Magic, elves and orks: later, not now.
2. The building is a retro-fitted old civic building, for now.
3. Sprite style: smooth 2.5D from baked 3D models, baked lighting plus
   normal maps (19 Dec, after the style test).
4. Indoors against outdoors: wait for the story.
5. Resolution: 1920x1080 design resolution, art baked for 1440p (19 Dec).

## Still open

- Story, which will settle the setting and the outdoors question.
