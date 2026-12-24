# Characters: prototype (19 Dec 2026)

There are two characters per run: **the runner** (a real person, in the van)
and **the Shell** (the remote body you play in the tower).

---

## The runner: the ex-insider (agreed 19 Dec)

- In his 50s. He spent 19 years in the Spire's comms section, and was very good at
  that one job. He doesn't know the rest of the building (Kev, 23 Dec). His old
  section's lines are how he jacks in. Name and story: `STORY.md`.
- Look: wire-frame glasses, two chrome datajack ports at the temple, a worn
  knit cardigan over a work shirt, a homebuilt cyberdeck covered in tape and
  cables, tired, sharp eyes.
- Gender: man, for now (Kev, 19 Dec).
- **Uses:**
  - **Codec portraits:** comms during runs, in Metal Gear Solid / Final
    Fantasy dialogue style. 2D, made with image generation, no Tripo
    credits. Set: neutral, talking (2 frames), concerned, grim, smirk.
  - **Full 3D model:** seated at the rig in the van hub. Tripo, later.

### Portrait prompt (draft)
> Head-and-shoulders portrait of a man in his fifties, a former
> corporate systems engineer turned decker. Wire-frame glasses, two small
> chrome datajack ports at the temple with a thin cable plugged in, a worn
> grey knit cardigan over a collared work shirt, tired intelligent eyes,
> slight stubble or lines. Lit by amber CRT glow from the front and cool cyan
> from the side, dark background. 1980s retro-futurist cyberpunk, Blade
> Runner and William Gibson mood, painterly realism, muted palette with amber
> and cyan accents. Facing three-quarters to camera, neutral expression.

Then generate the same face in the other expressions, keeping the seed and
reference image the same.

---

## The Shell: the base proxy body (draft)

**Kev chose the heavier "work-frame" look on 24 Dec.** Its prompt and the steps
to get it into the game are in `PLAYER-MODEL.md`. Where the draft below says lean,
that wins.

A cheap mass-made synthetic labour body, repurposed. **No long coat**,
because it would hide the frame, the joints and the upgrades, and cloth is
hard to rig. A coat can come back later as a variant or quirk.

- A smooth mannequin face plate with a **single cyan optic** and a printed
  serial barcode.
- A visible synthetic frame: grey-white polymer panels and dark joints at
  the neck, shoulders, elbows, wrists and knees.
- Minimal clothing: a sleeveless padded tactical vest, dark cargo trousers,
  boots. The arms stay bare, so arm mods show.
- **A cyan uplink spine** glowing down the back of the neck and between the
  shoulders. It reads from above and can show signal or trace in-game.
- Lean, average height. Pistol-ready hands. Weapons are separate models.

### Concept image prompt (for Tripo image-to-3D)
> Full-body character concept of a cheap humanoid synthetic android body,
> standing in A-pose, front view, plain light grey background. Smooth
> featureless mannequin face plate with a single glowing cyan optic and a
> small printed barcode on the cheek. Grey-white polymer body panels with
> dark mechanical joints at the neck, shoulders, elbows, wrists and knees.
> Wearing a sleeveless black padded tactical vest, dark cargo trousers and
> worn boots, bare synthetic arms. A glowing cyan data spine runs down the
> back of the neck between the shoulder blades. Lean build, empty hands.
> 1980s retro-futurist cyberpunk, Blade Runner and Shadowrun style,
> realistic proportions, clean readable silhouette, game asset concept.

Tripo settings: image-to-3D, about 10k polys, 2k textures, auto-rig, then
the walk/idle/aim animations. Bake per the R10 harness.

### Variants later (quirks and upgrades)
Swap parts rather than making whole new models: different arms (heavy,
blade), optic colour or a cracked plate, a coat or hoodie variant, exposed
damage.
