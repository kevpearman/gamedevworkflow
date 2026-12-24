#!/usr/bin/env python3
"""Convert picked library sounds into game files, and record their sources.

Each game sound gets one or more versions (NAME_0.wav, NAME_1.wav ...), mono,
44.1 kHz, trimmed and set to the same peak level. SOURCE.md is rewritten to
match. To swap a sound, change PICKS and run this again.

Needs: ffmpeg, and the packs below unzipped side by side in PACKS_DIR.
Usage: python3 tools/audio/import_library.py PACKS_DIR
"""
import re
import subprocess
import sys
from pathlib import Path

OUT = Path(__file__).resolve().parents[2] / "assets"
PAGE = "https://opengameart.org/content/"
PACKS = {
    "ui": "interface-sounds",
    "switch": "51-ui-sound-effects-buttons-switches-and-clicks",
    "rpg": "50-rpg-sound-effects",
    "scifi": "sci-fi-sounds",
}

# game sound: (pack, source files, what it is for)
PICKS = {
    "ui/move": ("switch", ["switch12", "switch13", "switch14"], "Moving through a menu"),
    "ui/select": ("switch", ["switch7", "switch26", "switch28"], "Choosing something"),
    "ui/back": ("ui", ["back_001", "back_003"], "Going back"),
    "ui/confirm": ("ui", ["confirmation_001"], "Buying, or starting a run"),
    "ui/denied": ("ui", ["error_005"], "Can't afford it, or locked"),
    "ui/open": ("ui", ["open_002"], "Opening a screen"),
    "ui/close": ("ui", ["close_002"], "Closing a screen"),
    "ui/stamp": ("rpg", ["bookPlace1", "bookPlace2", "bookPlace3"], "Headcount: file updated"),
    "world/door_open": ("scifi", ["doorOpen_000", "doorOpen_001", "doorOpen_002"], "Powered door opens"),
    "world/door_close": ("scifi", ["doorClose_000", "doorClose_001", "doorClose_002"], "Powered door closes"),
    "world/door_lock": ("rpg", ["metalLatch", "metalClick"], "Doors lock when you're spotted"),
    "world/staff_door": ("rpg", ["doorOpen_1", "doorOpen_2"], "Ordinary door, such as the break room"),
    "world/hack_upload": ("scifi", ["computerNoise_000", "computerNoise_001"], "Hack in progress"),
    "world/hack_done": ("ui", ["confirmation_002", "confirmation_004"], "Hack worked"),
    "world/hack_broken": ("ui", ["error_003", "error_006"], "Lost sight of the target"),
    "world/pickup": ("rpg", ["beltHandle1", "beltHandle2"], "Picking up a gun or part"),
    "world/scrip": ("rpg", ["handleCoins", "handleCoins2"], "Picking up money"),
    "world/relay_plant": ("scifi", ["forceField_000", "forceField_003"], "Planting a relay"),
    "world/drone_rotor": ("scifi", ["spaceEngineSmall_000"], "Hover drone, looping"),
    "world/lift_motor": ("scifi", ["spaceEngineLow_000"], "Freight lift, looping"),
    "world/burnout": ("scifi", ["explosionCrunch_003", "explosionCrunch_004"], "Last-second blast"),
}
LOOPS = {"world/drone_rotor", "world/lift_motor"}


def find(pack_dir, name):
    matches = [p for p in pack_dir.rglob(name + ".*")
               if p.suffix in (".ogg", ".wav") and "__MACOSX" not in p.parts]
    if len(matches) != 1:
        raise SystemExit(f"Expected one file called {name} in {pack_dir}, found {len(matches)}")
    return matches[0]


def ffmpeg(source, filters, *output):
    run = subprocess.run(["ffmpeg", "-y", "-hide_banner", "-i", str(source),
                          "-af", filters, *output],
                         check=True, capture_output=True, text=True)
    return run.stderr


def convert(source, target, loop):
    filters = "aformat=channel_layouts=mono"
    if not loop:
        filters += ",silenceremove=start_periods=1:start_threshold=-50dB"
    peak = float(re.search(r"max_volume: (\S+) dB",
                           ffmpeg(source, filters + ",volumedetect", "-f", "null", "-"))[1])
    ffmpeg(source, f"{filters},volume={-3 - peak:.2f}dB", "-ar", "44100",
           "-c:a", "pcm_s16le", str(target))


def main():
    packs = Path(sys.argv[1])
    rows = {}
    for sound, (pack, sources, use) in PICKS.items():
        folder, name = sound.split("/")
        (OUT / folder).mkdir(parents=True, exist_ok=True)
        for old in (OUT / folder).glob(f"{name}_[0-9].wav"):
            old.unlink()
        for i, source in enumerate(sources):
            path = find(packs / PACKS[pack], source)
            convert(path, OUT / folder / f"{name}_{i}.wav", sound in LOOPS)
            rows.setdefault(folder, []).append(
                f"| `{name}_{i}.wav` | {use} | [{PACKS[pack]}]({PAGE}{PACKS[pack]}) | `{path.name}` |")
    for folder, lines in rows.items():
        (OUT / folder / "SOURCE.md").write_text(
            f"# Where the sounds in assets/{folder} came from\n\n"
            "All by Kenney (kenney.nl), from the packs uploaded to OpenGameArt by Kenney.\n"
            "Licence: CC0, no credit needed. Downloaded 24 Dec 2026.\n"
            "Changes: made mono, trimmed, and set to the same peak level.\n\n"
            "Written by `tools/audio/import_library.py`. Edit the list there, not here.\n\n"
            "| File | Used for | Pack | Original |\n|---|---|---|---|\n"
            + "\n".join(lines) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
