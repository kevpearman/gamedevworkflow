# Sound and music (first draft, 24 Dec 2026)

**Everything here is PROPOSED** unless marked DECIDED or KEV'S IDEA.

This doc owns music, ambience, interface sounds, voices, the mix, and where
every sound comes from. Combat and movement sounds are listed in
`RUN-GAMEPLAY.md` section 2 and are being built with the feel pass. Story beats
belong to `STORY.md`.

## 1. The short version

1. **One tune runs through the whole game.** It's the company's hold music. It's
   also the action theme and, at the end, the final boss.
2. **Being spotted is what starts the music.** Calm rooms are mostly room noise. The
   drums arrive when the doors lock.
3. **Anything that can hurt you has its own sound**, heard before it acts.
4. **Effects come from free libraries** that allow commercial games. They cost nothing.
5. **Kev is trying an AI generator for the music** (24 Dec). Prompts are in
   [MUSIC-PROMPTS.md](MUSIC-PROMPTS.md).

## 2. The tune

**KEV'S IDEA:** everyday music in the opening that shifts with the mood and ends on
cheesy late 80s action-movie music. `STORY.md` proposed that the hold music and the
action theme be the same tune.

**Kev, 24 Dec:** the first sketches are too *Stardew Valley*. So that tune and its cosy sound
are out, and he's looking for a better one with an AI generator. The one-tune idea
below still stands as a proposal. Lean on dark analog synths, with acoustic
instruments only where a scene needs to feel ordinary.

The trick is that the melody stays
the same and only the chords under it change, from major to mostly minor. Both versions run at the
same speed, so one can turn into the other in the middle of a scene.

| Where it turns up | How it sounds | What it tells you |
|---|---|---|
| On hold, in the opening call | Flute and vibraphone, down a phone line | The company is cheerful and doesn't care |
| Title, and the first big fight | Lead guitar, brass, huge drums | Pell is going in |
| Lift doors, Steward's announcements | Only the first three notes, as a chime | The company is about to speak |
| Calm rooms | Half speed, on a deep brass-like synth | You're inside its building |
| The van | Slow, on worn synths and a sleepy saxophone | Home, and off the clock |
| Someone you've rescued, on the phone | A few bars, on one instrument | The tune belongs to them now |
| Crane's fight | Full orchestra and guitars | It was hers all along |
| The last scene | One voice humming it, then nothing | Nobody is on hold any more |

**Don't wear it out.** Play the whole tune only in the opening, at the title, at bosses and in the
endings. Everywhere else, use a phrase or less.

### The first sketches (rejected, kept for the structure)

Made from code with a free set of sampled instruments. Still useful for hearing how the
scenes and layers change.

| File | What to listen for |
|---|---|
| `1-opening-call.mp3` (90 s) | The opening without its words. Radio, line hum, one low note, hold music, then the dryers become the beat |
| `2-hold-music.mp3` (32 s) | The tune with cheerful chords |
| `3-action-theme.mp3` (36 s) | The same tune with darker chords |
| `4-freight-calm-to-fight.mp3` (72 s) | Calm, then suspicious at 0:16, fight at 0:24, settled at 0:56 |

They're in the project files under `audio/sketches`. To remake them, run
`python3 tools/audio/make_sketches.py OUTPUT_DIR`.

## 3. Music during a run

It follows the four room states in `RUN-GAMEPLAY.md` section 7. Three layers of the
same length play together and are turned up or down.

| Room | Music | Change happens |
|---|---|---|
| **Calm** | A thin pad, distant metal, a few notes of the tune | |
| **Suspicious** | Adds a bass pulse and a ticking hat | At once, over half a second |
| **Fight** | Adds drums, guitars and brass | On the next beat, with a hit as the doors lock |
| **Settled** | Back to calm. The drums stop dead | On the last kill |
| **Last second** (zero health) | Everything drops to a heartbeat and line noise | At once |

- **The trace is heard too.** At Alert, Lockdown and Hunters, the calm layer gains one uneasy
  note each time. You can tell how bad things are without looking.
- **Jumping into a machine** muffles the music and swaps the room for that machine's own
  noise. **Your body's sounds are gone.** That fits the rule that nothing warns you.
  The *Corner eye* upgrade brings back its faint footsteps along with the picture.
- **Quiet is allowed.** A calm room can play 30-60 seconds with no music at all.

### Each zone

| Zone | Style | Room noise |
|---|---|---|
| 1. Undercroft | Heavy, slow synths and struck metal | Conveyors, extractor fans, a radio in the break room |
| 2. Public Face | Shop pop heard through walls, slap bass | Rain on glass, crowds, phones, photocopiers |
| 3. What They Make | Cold, precise electronics with gaps | Air handling, pumps, bodies being tested |
| 4. The Top | A string quartet, politely. Guitars crash in when you're seen | Clocks, carpet, wind |
| The van | Warm synths and saxophone, rain on the roof | Kettle, cooling fans, the rescued chatting |

**Bosses:** Boyle gets a work song with a forklift reversing beep in time with
the drums. The Auditors get two instruments that finish each other's lines. The
Model Employee gets the tune played by forty office phones. Crane gets the
orchestra.

## 4. Sounds that matter in play

`RUN-GAMEPLAY.md` promises at least 0.45 s of warning before every attack, with its own
sound. These have to be recognisable without looking:

| Danger | Sound |
|---|---|
| Guard aiming | Rising whine, then a click |
| Hover drone | Rotor whine that jumps in pitch when it locks on |
| Turret | Spin-up in three steps |
| Heavy | Barrel growl for a full second |
| Spider mine | Ticking that speeds up |
| Cyber hound | Claws on the floor, then a snarl |
| Jammer | Radio static that gets louder the closer it is |
| Vent sweeper | Brushes, heard two turns away |
| Driverless loader | Horn |
| Auto-switchboard | An old phone bell |
| Auto-announcer | The three-note chime, then the voice |

**Rules**

1. **Danger beats everything.** When one of these plays, the music and room noise
   dip for a moment.
2. **Sound comes from where it is**, left or right, and is muffled from the next room.
3. **Everything repeated has three or more versions** and small pitch changes, or
   gunfire and footsteps soon grate.
4. **At most two of the same sound at once** for shots and hits. Otherwise the shotgun
   turns to mush.
5. **Never sound alone.** Each danger already has something to see. Off-screen
   ones also get a marker and an optional caption.

**Interface.** The style is old office equipment: relay clicks, tape
buttons, receipt printers. Paydata prints a receipt. A crossed-off name in the van
gets a pen stroke. Headcount's "file updated" is a rubber stamp. No sci-fi bleeps.

## 5. Voices

| Who | First version | Later |
|---|---|---|
| Crew and calls | Text with a short murmur in each person's own pitch, through a radio filter | Actors for the opening call and the endings |
| Steward | The chime, then text and a smooth hum | One actor, cut up as it breaks down. **The most worthwhile voice to pay for** |
| Guards | Grunts and "hey!" | About 20 short shouts |

There are about 150 radio lines and still changing, so recording them now would be wasted money.
AI voices are possible, but in a story about a company that copies its
staff and doesn't pay them, players would notice. **I'd avoid them.**

## 6. Where it all comes from

Checked on 24 Dec 2026. I'm not a lawyer, and terms change, so check again before release.

### Sound effects

| Source | Cost | Can we sell the game with it? | Watch out for |
|---|---|---|---|
| **Kenney** | Free | Yes. CC0, no credit needed | Simple sounds. Good for menus |
| **Freesound, CC0 only** | Free | Yes | Each sound has its own licence. Skip "NonCommercial". Note the link for every file |
| **Sonniss GDC bundles** | Free | Yes. No credit needed, unlimited projects | **The raw files can't be shared.** See below |
| **ElevenLabs effects** | Paid plan | Yes, on a plan that allows commercial use | Counts as AI on Steam. Only for gaps |
| **Made from code** | Free | Yes, ours | Already used for the combat placeholders |

**Our GitHub repo is public.** Sonniss's licence says you can't supply its sounds to
other people as sounds, even edited. Putting them in a public repo looks like exactly
that. So:

- **For now, commit only CC0 and our own sounds.**
- Before using Sonniss, either make the repo private or keep those files outside it
  and add them when the game is built.

### Music

| Route | Cost | Rights | My view |
|---|---|---|---|
| **Our own sketches** | Free | Written by an AI model, so our copyright in them may be weak. The instruments are MIT licensed | Rejected on feel |
| **AI: Suno, paid plan** | Subscription | Suno says you own the song and keep commercial rights after you cancel. Its free plan is non-commercial | Fine for background tracks |
| **AI: ElevenLabs Music** | Subscription | Allowed in games that have earned under $500,000. Above that you need an Enterprise plan | Fine, but success changes the deal |
| **Library music** | Free to tens of dollars a track | Usually fine, but not exclusive | Kitchen radio, shops |
| **A composer** | Roughly $50 to several hundred dollars a finished minute | Whatever the contract says. Get full game and soundtrack rights in writing | **Best for the tune** |

- **Steam asks you to disclose** AI-made content that players see or hear, sound
  included. The Tripo models probably mean we tick that box anyway, so
  AI music wouldn't change it, but some players do mind.
- **AI music may not be ours to protect.** The US Copyright Office says a prompt alone
  isn't enough authorship. That matters most for the one tune the game is known by.
- itch.io's disclosure rule, as reported, is aimed at people selling assets. I
  didn't find a published GOG policy, so ask them before submitting.

**Now:** Kev tries an AI generator, starting with Suno. **Later, if a tune sticks:** a
composer could re-record it properly, which also gives us firmer rights. About 4
minutes would be very roughly $200-$2,000 at the rates above.

### Keeping records

Each folder of sounds has a `SOURCE.md`, as the art folders do: file, where it came
from, licence, date, and what we changed. **A sound with no entry doesn't ship.**

## 7. How it's wired up

Agreed with the feel pass on 24 Dec:

- **Volume groups (buses):** Master, with Music, SFX, Ambience, UI and Voice under it. Each gets a
  slider in the settings.
- **Combat and movement files** live in `assets/sfx/`, named by event (`shot`,
  `hit_metal`, `step`, `dash` and so on), with `_0`, `_1`, `_2` for versions. A better
  file with the same name replaces the old one with no code change.
- **Menus, doors, hacking and pickups** are in `assets/ui/` and `assets/world/`, named the same
  way. The first 41 files (21 sounds) are CC0, from Kenney. Nothing plays them yet. To swap one,
  change the list in `tools/audio/import_library.py`.
- **Music** uses Godot's own tools: `AudioStreamSynchronized` for the layers and
  `AudioStreamInteractive` for moving between pieces on a beat or bar. **Music has to be
  OGG or MP3**, because WAV can't store the tempo those need.

| Group | Starting level | Notes |
|---|---|---|
| SFX | 0 dB | The loudest thing in the game |
| Voice | -3 dB | Music dips 6 dB under it |
| UI | -8 dB | |
| Music, fight | -8 dB | |
| Music, calm | -16 dB | |
| Ambience | -18 dB | |

These are guesses to tune by ear. Settings also need a mono switch, captions and a
"reduce loud noises" option.

## 8. What the first playable needs

This matches `FIRST-PLAYABLE.md` (PR 12), which puts music in step 6. Sounds that tell you
something in play need to arrive with the feature they belong to.

| Step there | Sound |
|---|---|
| 1. Weight | Combat and movement: 15 events, placeholders being built now |
| 2. Rooms that notice you | Suspicious, spotted and doors-lock sounds, camera, alarm, room noise for Freight. **The three music layers fit here**, so you can hear a room change |
| 3. Hacking and the drone | Hack start, success and fail, drone rotor, the muffled view from inside |
| 4. A whole run | Pickups, patch, relay, trace stings, last-second heartbeat, exits |
| 5. The van | Menu sounds, receipt printer, one quiet loop |
| 6. Story and finish | Opening call, murmur voices for Pell, Doug, Mags and Moss, better versions of the worst placeholders |

About 45 sounds and three pieces of music in all.

## 9. Open for Kev

1. Which AI-made action theme do you want to build on?
2. Later: have a composer re-record the main tune, or keep the AI version?
3. Later: public or private repo, before we use anything from Sonniss?

## Sources

- [Sonniss bundle licence](https://sonniss.com/gdc-bundle-license/) and [bundles](https://gdc.sonniss.com/)
- [Kenney sci-fi sounds](https://kenney.nl/assets/sci-fi-sounds)
- [ElevenLabs music terms](https://elevenlabs.io/eleven-music-model-specific-terms) (9 Oct 2026) and [sound effects terms](https://elevenlabs.io/sound-effects-terms) (18 Dec 2026)
- Suno: [ownership](https://help.suno.com/en/articles/2416769) and [download limits](https://help.suno.com/en/articles/13614785)
- [Steam's AI disclosure wording](https://www.pcgamer.com/software/ai/steam-updates-ai-disclosure-form-to-specify-that-its-focused-on-ai-generated-content-that-is-consumed-by-players-not-efficiency-tools-used-behind-the-scenes/) (PC Gamer)
- [itch.io's rule for asset sellers](https://www.engadget.com/ai/itchio-marketplace-now-requires-asset-creators-to-disclose-their-use-of-generative-ai-130031999.html) (Engadget)
- [US Copyright Office on AI and authorship](https://www.copyright.gov/newsnet/2025/1060.html)
- [What game music costs](https://bugnet.io/blog/how-much-does-game-music-cost) (June 2026)
- [Adaptive music in Godot](https://uhiyama-lab.com/en/notes/godot/adaptive-music-system/)
