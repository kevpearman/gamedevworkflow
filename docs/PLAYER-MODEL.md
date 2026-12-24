# Making the player's real body

For Kev, 24 Dec 2026. **Done the same day:** Kev's work-frame model is
in the game (`art/characters/workframe/`). These are the steps, for the next body.
The game side needs one re-bake per model.

## 1. The look: C, the work-frame Shell (chosen by Kev, 24 Dec)

A and B are kept for later body variants. All three are the Shell from `CHARACTERS.md`: a cheap synthetic body the runner
drives from the van. What matters in play is that he stands out from the guards.
They're dark, and so is the floor, so **every option has pale parts and a cyan
light**.

**A. Bare Shell (the look already drafted).** Pale panels, dark joints, vest.

> Full-body character concept of a cheap humanoid synthetic android body,
> standing in A-pose, front view, plain light grey background. Smooth
> featureless mannequin face plate with a single glowing cyan optic and a small
> printed barcode on the cheek. Off-white polymer body panels with dark
> mechanical joints at the neck, shoulders, elbows, wrists and knees. Sleeveless
> black padded tactical vest, dark cargo trousers, worn boots, bare synthetic
> arms. A glowing cyan data spine runs down the back of the neck between the
> shoulder blades. Lean build, empty open hands. 1980s retro-futurist cyberpunk,
> realistic proportions, clean readable silhouette, game asset concept.

**B. Shell in street clothes.** The same machine passing for a person.

> Full-body character concept of a humanoid synthetic android disguised in street
> clothes, standing in A-pose, front view, plain light grey background. Smooth
> off-white mannequin face plate with a single glowing cyan optic, half shadowed
> by a rust-orange hood. Short cropped rust-orange hooded jacket with the sleeves
> pushed up, showing off-white polymer forearms with dark joints. Dark cargo
> trousers, heavy worn boots. A glowing cyan data spine shows through the back of
> the collar. Lean build, empty open hands. 1980s retro-futurist cyberpunk,
> realistic proportions, clean readable silhouette, game asset concept.

**C. Work-frame Shell.** Broader and heavier, closest to "more weight".

> Full-body character concept of a heavy-duty humanoid synthetic labour android,
> standing in A-pose, front view, plain light grey background. Broad shoulders,
> thick forearms and large boots. Off-white industrial polymer panels, chipped and
> scuffed, with faded amber hazard stripes on the shoulders and dark mechanical
> joints. Smooth face plate with a single glowing cyan optic. Black padded chest
> rig, dark work trousers. A glowing cyan data spine between the shoulder blades.
> Empty open hands. 1980s retro-futurist cyberpunk, realistic proportions, clean
> readable silhouette, game asset concept.

## 2. Make it in Tripo

1. Make the concept image first and check it: A-pose, empty hands, whole figure.
2. Image to 3D, about 10,000 polygons, 2k textures.
3. Auto-rig, choosing the Mixamo-style skeleton, as for the guard.
4. Download the GLB.

No coat and no gun in the hands. The gun is a separate model.

## 3. Clips from www.mixamo.com

The player already borrows the guard's rifle run, both sidesteps, aim, fire, hit
and fall. His strike, dash and skid are poses composed from those. Real clips
for these would beat the composed ones, most useful first:

| Clip | Search for | Look for |
|---|---|---|
| Strike | rifle melee, or rifle butt | One hard swing with both hands on the gun, stepping forward |
| Dash | dive, or roll | Low and quick, ends on the feet |
| Stop | rifle run stop | Weight thrown back, one or two steps |
| Death | rifle death | Falls backwards |

Download each as FBX Binary, **Without Skin**, 30 frames per second. Any Mixamo
clip fits any model rigged this way, so these can be fetched before the model.
