# Mixamo clips shared by every character

Downloaded by Kev from www.mixamo.com on 24 Dec 2026 (free to use in games). They import with
`../mixamo_bone_map.tres`, so each one plays on any Mixamo-rigged model. The guard's own first
set is in `../guard/anims/`. In a bake config, name them `file.fbx#mixamo_com`: two of the files
hold an empty clip first.

| File | Used for |
|---|---|
| rifle_punch | Player: strike |
| dive_roll | Player: dash, and getting up from it |
| idle_to_running | Player: pushing off |
| running_to_stop | Player: skid and settle |
| death_from_front_headshot | Player and guard: `fall_back` |
| death_from_the_front | Player and guard: `fall_fold` |
| walking_to_dying | Player and guard: `fall_forward`, when hit from behind |
| check_shoe | Not used yet. Kept for bored guards, once they're casual until an alarm |

## Dock workers

Used by `bake/sprite/dock_worker_topdown.json`: loco_idle, loco_walking, carrying,
standing_using_touchscreen_tablet, rummaging, smoking, wiping_sweat, leaning, terrified, running,
button_pushing, hiding.

The rest of Kev's 54 worker clips (desks, meetings, phones) wait in the project's shared files
(`worker-anims/`, with pictures) for an office clerk model. Still to find: two people chatting
(`talking`), pushing a trolley, lifting a box and putting it down, and an unarmed death.
