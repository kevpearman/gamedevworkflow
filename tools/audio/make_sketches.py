#!/usr/bin/env python3
"""Render the music sketches described in docs/SOUND.md.

One original tune (TUNE) is arranged twice: as chirpy hold music and as an
80s action theme. Both run at 120 bpm so one can turn into the other.
These are demos to judge the idea, not finished tracks.

Needs: fluidsynth, fluid-soundfont-gm (MIT), ffmpeg, and pip numpy scipy mido.
Usage: python3 tools/audio/make_sketches.py OUTPUT_DIR
"""
import subprocess
import sys
import tempfile
from pathlib import Path

import mido
import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, sosfilt

SR = 44100
BPM = 120
BEAT = 60 / BPM
BAR = 4 * BEAT
SOUNDFONT = "/usr/share/sounds/sf2/FluidR3_GM.sf2"
RNG = np.random.default_rng(7)

# General MIDI programs, numbered from 0.
EPIANO, VIBES, NYLON, OVERDRIVE, DISTORTION = 4, 11, 24, 29, 30
BASS, SYNTH_BASS, TIMPANI, STRINGS, ORCH_HIT = 33, 38, 47, 48, 55
SYNTH_BRASS, FLUTE, SAW, PAD = 62, 73, 81, 89
KICK, RIM, SNARE, TOM_LO, HAT, TOM_MID, OPEN_HAT = 36, 37, 40, 41, 42, 45, 46
TOM_HI, CRASH, SHAKER = 48, 49, 70

NOTE = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}

# The tune: 16 bars of (note, beats). "-" is a rest.
TUNE = """
G4 .5 C5 .5 E5 1.5 D5 .5 C5 1 | A4 .5 C5 .5 A4 .5 C5 2.5
A4 .5 D5 .5 F5 1.5 E5 .5 D5 1 | B4 .5 D5 .5 B4 .5 D5 2.5
G4 .5 C5 .5 E5 1.5 D5 .5 C5 1 | A5 1.5 G5 .5 F5 1 E5 1
D5 1 F5 .5 E5 .5 D5 1 B4 1    | C5 3 - 1
A5 1 A5 .5 G5 .5 F5 1 A5 1    | G5 1 G5 .5 D5 .5 B4 .5 D5 1.5
E5 1 E5 .5 D5 .5 C5 1 E5 1    | D5 3 - 1
A5 1 C6 .5 B5 .5 A5 1 F5 1    | G5 3 - 1
F5 1 E5 .5 D5 .5 B4 1 D5 1    | C5 3 - 1
"""
# Two half-bar chords per bar, as (root, chord tones above C).
HOLD_CHORDS = "C C Am Am Dm Dm G G C C F F Dm G C C F F Em Em Am Am D7 G F F Em Em Dm G C C".split()
ACTION_CHORDS = "Am Am F F Dm Dm G G Am Am F F Dm G Am Am F F G G Am Am G G F F G G F G C C".split()
CHORDS = {
    "C": (0, [4, 7, 11]), "Am": (9, [0, 4, 7]), "Dm": (2, [5, 9, 0]),
    "G": (7, [11, 2, 5]), "F": (5, [9, 0, 4]), "Em": (4, [7, 11, 2]),
    "D7": (2, [6, 0, 4]),
}


def parse_tune(first_bar=0, bars=16, transpose=0):
    """Return TUNE as (start beat, length, pitch), starting from beat 0."""
    tokens = TUNE.replace("|", " ").split()
    notes, beat = [], 0.0
    for name, length in zip(tokens[::2], map(float, tokens[1::2])):
        if name != "-" and first_bar * 4 <= beat < (first_bar + bars) * 4:
            pitch = 12 * (int(name[1]) + 1) + NOTE[name[0]] + transpose
            notes.append((beat - first_bar * 4, length, pitch))
        beat += length
    return notes


def render(program, notes, seconds, drums=False, loose=0.008):
    """Play (beat, length, pitch, velocity) notes; return a stereo array."""
    channel = 9 if drums else 0
    events = []
    for beat, length, pitch, velocity in notes:
        start = max(0, beat * BEAT + RNG.normal(0, loose))
        velocity = int(np.clip(velocity + RNG.normal(0, 4), 1, 127))
        events.append((start, 1, pitch, velocity))
        events.append((start + length * BEAT * 0.95, 0, pitch, 0))
    events.sort()

    track = mido.MidiTrack()
    if not drums:
        track.append(mido.Message("program_change", program=program, channel=channel))
    now = 0
    for time, is_on, pitch, velocity in events:
        tick = round(mido.second2tick(time, 480, mido.bpm2tempo(BPM)))
        kind = "note_on" if is_on else "note_off"
        track.append(mido.Message(kind, note=pitch, velocity=velocity,
                                  channel=channel, time=tick - now))
        now = tick
    midi = mido.MidiFile(ticks_per_beat=480)
    midi.tracks.append(track)

    with tempfile.TemporaryDirectory() as tmp:
        mid, wav = Path(tmp, "a.mid"), Path(tmp, "a.wav")
        midi.save(mid)
        subprocess.run(["fluidsynth", "-ni", "-g", "0.6", "-r", str(SR), "-F",
                        str(wav), SOUNDFONT, str(mid)],
                       check=True, capture_output=True)
        audio = wavfile.read(wav)[1].astype(np.float32) / 32768
    return fit(audio, seconds)


def fit(audio, seconds):
    size = round(seconds * SR)
    return np.pad(audio[:size], ((0, max(0, size - len(audio))), (0, 0)))


def silence(seconds):
    return np.zeros((round(seconds * SR), 2), np.float32)


def band(audio, low=None, high=None, order=2):
    if low and high:
        sos = butter(order, [low, high], "bandpass", fs=SR, output="sos")
    elif low:
        sos = butter(order, low, "highpass", fs=SR, output="sos")
    else:
        sos = butter(order, high, "lowpass", fs=SR, output="sos")
    return sosfilt(sos, audio, axis=0).astype(np.float32)


def level(audio, peak):
    return audio * (peak / max(np.abs(audio).max(), 1e-6))


def squash(audio, drive):
    """Soft-clip the peaks so the whole thing sounds louder and denser."""
    return level(np.tanh(level(audio, 1.0) * drive), 1.0)


def loop_tail(audio, size):
    """Fold whatever rings past the loop point back onto its start."""
    looped = audio[:size].copy()
    looped[:len(audio) - size] += audio[size:]
    return looped


def fade(audio, fade_in=0.0, fade_out=0.0):
    audio = audio.copy()
    a, b = round(fade_in * SR), round(fade_out * SR)
    if a:
        audio[:a] *= np.linspace(0, 1, a)[:, None]
    if b:
        audio[-b:] *= np.linspace(1, 0, b)[:, None]
    return audio


def place(mix, audio, seconds):
    start = round(seconds * SR)
    end = min(len(mix), start + len(audio))
    mix[start:end] += audio[:end - start]


def telephone(audio):
    """Mono, narrow and slightly crushed, like a handset."""
    mono = audio.mean(axis=1, keepdims=True).repeat(2, axis=1)
    return squash(band(mono, 400, 3000, 3), 1.2) * 0.5


def tone(freqs, seconds):
    t = np.arange(round(seconds * SR)) / SR
    wave = sum(np.sin(2 * np.pi * f * t) for f in freqs) / len(freqs)
    return np.stack([wave, wave], axis=1).astype(np.float32)


def each_half_bar(chords, bars):
    """Yield (beat, root pitch class, chord tones), looping the chords."""
    for i in range(bars * 2):
        root, tones = CHORDS[chords[i % len(chords)]]
        yield i * 2, root, tones


def hold_music(bars):
    length = bars * BAR
    tune = parse_tune(bars=bars)
    lead = render(FLUTE, [(b, d, p + 12, 88) for b, d, p in tune], length)
    vibes = render(VIBES, [(b, d, p, 62) for b, d, p in tune], length)
    comp, bass, drums = [], [], []
    for beat, root, tones in each_half_bar(HOLD_CHORDS, bars):
        for offset in (0, 0.75, 1.5):
            comp += [(beat + offset, 0.4, 60 + t, 62) for t in tones]
        bass += [(beat, 1.4, 36 + root, 90), (beat + 1.5, 0.5, 43 + root, 74)]
        drums += [(beat + o, 0.2, RIM, 70) for o in (0, 1.5)]
        drums += [(beat + o / 2, 0.1, SHAKER, 50 + 14 * (o % 2)) for o in range(4)]
    return level(lead * 0.9 + vibes * 0.6
                 + render(NYLON, comp, length) * 0.8
                 + render(BASS, bass, length)
                 + render(0, drums, length, drums=True) * 0.6, 0.8)


def drum_fill():
    hits = [(i / 4, 0.2, p, 96 + i * 2) for i, p in enumerate(
        [SNARE] * 4 + [TOM_HI] * 4 + [TOM_MID] * 4 + [TOM_LO] * 4)]
    return level(gated(render(0, hits, BAR, drums=True, loose=0.002)), 0.85)


def gated(drums):
    """The big 80s drum sound: a short dense room that stops dead."""
    size = round(0.22 * SR)
    room = RNG.normal(0, 1, (size, 2)) * np.linspace(1, 0.6, size)[:, None]
    n = len(drums) + size
    wet = np.fft.irfft(np.fft.rfft(drums, n, axis=0)
                       * np.fft.rfft(room, n, axis=0), n, axis=0)[:len(drums)]
    wet = band(wet.astype(np.float32), 180, 6000)
    return drums + level(wet, np.abs(drums).max() * 0.45)


def rock_drums(bars):
    hits = [(0, 1, CRASH, 112)]
    for bar in range(bars):
        b = bar * 4
        if bar and bar % 8 == 0:
            hits.append((b, 1, CRASH, 112))
        hits += [(b + o, 0.3, KICK, 118) for o in (0, 1.5, 2, 3.5)]
        hits += [(b + o, 0.3, SNARE, 118) for o in (1, 3)]
        hits += [(b + i / 2, 0.2, HAT, 82 - 18 * (i % 2)) for i in range(8)]
    return gated(render(0, hits, bars * BAR, drums=True, loose=0.003))


def guitar_chug(chords, bars):
    """Palm-muted eighths with an open power chord on each change."""
    notes, previous = [], None
    for beat, root, _ in each_half_bar(chords, bars):
        low = 40 + (root - 4) % 12
        for i in range(4):
            ring = i == 0 and root != previous
            for interval in (0, 7, 12) if ring else (0, 7):
                notes.append((beat + i / 2, 0.48 if ring else 0.22,
                              low + interval, 108 if ring else 84))
        previous = root
    left = render(DISTORTION, notes, bars * BAR)
    right = render(OVERDRIVE, notes, bars * BAR, loose=0.014)
    wide = np.stack([left[:, 0], right[:, 1]], axis=1)
    return band(np.tanh(level(wide, 1.0) * 2.5), 90, 6500)


def action_theme(bars):
    length = bars * BAR
    tune = parse_tune(bars=bars)
    lead = level(np.tanh(level(
        render(DISTORTION, [(b, d, p, 112) for b, d, p in tune], length), 1.0) * 2), 1)
    delay = round(0.75 * BEAT * SR)
    lead[delay:] += lead[:-delay] * 0.25
    brass, bass, pad = [], [], []
    for beat, root, tones in each_half_bar(ACTION_CHORDS, bars):
        brass += [(beat, 0.5, 60 + t, 104) for t in tones]
        pad += [(beat, 2, 60 + t, 74) for t in tones]
        bass += [(beat + i / 2, 0.4, 28 + (root - 4) % 12 + 12 * (i % 2), 104)
                 for i in range(4)]
    saw = render(SAW, [(b, d, p, 92) for b, d, p in tune], length)
    return squash(level(lead, 0.42) + level(saw, 0.22)
                  + level(guitar_chug(ACTION_CHORDS, bars), 0.30)
                  + level(render(SYNTH_BRASS, brass, length), 0.26)
                  + level(render(STRINGS, pad, length), 0.16)
                  + level(render(SYNTH_BASS, bass, length), 0.34)
                  + squash(rock_drums(bars), 2.5) * 0.62, 1.8) * 0.9


def final_hit():
    hit = render(ORCH_HIT, [(0, 2, p, 120) for p in (48, 60, 67)], 4)
    chord = render(DISTORTION, [(0, 6, p, 112) for p in (36, 43, 48, 52)], 4)
    drums = render(0, [(0, 1, CRASH, 120), (0, 1, KICK, 120)], 4, drums=True)
    return fade(level(hit + chord + drums, 0.85), fade_out=2.5)


def kitchen_radio(bars):
    """Easy listening for Pell's flat. A different tune from the hold music."""
    notes, bass, lead = [], [], []
    for beat, root, tones in each_half_bar("F F Em Am Dm G C C".split(), bars):
        notes += [(beat, 1.8, 60 + t, 58) for t in tones]
        bass.append((beat, 1.8, 36 + root, 70))
        lead.append((beat + 0.5, 1.2, 72 + tones[(beat // 2) % 3], 66))
    length = bars * BAR
    brushes = [(b + 1, 0.2, RIM, 44) for b in range(0, bars * 4, 2)]
    mix = (render(EPIANO, notes, length) + render(BASS, bass, length)
           + render(NYLON, lead, length) + render(0, brushes, length, drums=True))
    return level(band(mix, 250, 4500), 0.32)


def dryers(bars):
    """A drum turning downstairs: a thump on each beat and a loose button."""
    mix = silence(bars * BAR)
    t = np.arange(round(0.3 * SR)) / SR
    thump = np.sin(2 * np.pi * (48 * t + 1.5 * (1 - np.exp(-t * 30)))) * np.exp(-t * 14)
    thump = np.stack([thump, thump], axis=1).astype(np.float32)
    click = band(RNG.normal(0, 1, (round(0.03 * SR), 2)), 2000, 5000)
    for beat in range(bars * 4):
        place(mix, thump * (1.0 if beat % 2 == 0 else 0.7), beat * BEAT)
        place(mix, level(click, 0.10), (beat + 0.62) * BEAT)
    rumble = band(RNG.normal(0, 1, mix.shape), 40, 160)
    return mix + level(rumble, 0.12)


def telephone_ring():
    burst = level(tone([1050, 1320, 2100], 0.4) * (0.6 + 0.4 * np.sign(tone([22], 0.4))), 0.3)
    ring = silence(3)
    place(ring, fade(burst, 0.005, 0.03), 0)
    place(ring, fade(burst, 0.005, 0.03), 0.6)
    return ring


def opening():
    """The opening call, following the beat table in STORY.md section 3."""
    mix = silence(90)
    # The flat: radio on, dryers thumping, the phone rings.
    place(mix, fade(kitchen_radio(8), 1.0, 0.05), 0)
    place(mix, fade(dryers(8) * 0.18, 1.0, 0.05), 0)
    place(mix, telephone_ring(), 7)
    place(mix, telephone_ring(), 10)
    # "Doug Pell. Comms, nights." Only line hum is left.
    place(mix, fade(level(tone([50, 100, 150, 250], 8), 0.07), 0.3, 1.5), 16)
    # "Signing a form." Nothing, then one low note.
    low = render(PAD, [(0, 10, 33, 100), (0, 10, 45, 70)], 6)
    place(mix, fade(level(low, 0.4), 0.4, 2.0), 24.5)
    # On hold, and the dryers become the beat.
    place(mix, telephone(hold_music(12)) * 0.55, 31)
    place(mix, fade(dryers(12), 7.0) * 0.5, 31)
    pulse = [(i / 2, 0.4, 33, 60 + i) for i in range(28)]
    place(mix, fade(level(render(SYNTH_BASS, pulse, 14), 0.3), 5.0), 41)
    # "I've left something at work."
    place(mix, drum_fill(), 53)
    theme_start = 55
    place(mix, action_theme(15), theme_start)
    place(mix, final_hit(), theme_start + 15 * BAR)
    return mix


def freight_layers():
    """Three loops of equal length for Freight Receiving, quietest first."""
    bars = 8
    size, length = round(bars * BAR * SR), bars * BAR + 3
    chords = "Am Am Am Am F F F F Dm Dm Dm Dm G G G G".split()
    # Calm: a slow memory of the tune over a pad and distant metal.
    pad = [(b, 2, 48 + t, 66) for b, _, ts in each_half_bar(chords, bars) for t in ts]
    slow = [(b * 2, d * 2, p, 70) for b, d, p in parse_tune(bars=4)]
    metal = [(b, 1, p, 58) for b, p in ((6, 45), (15, 40), (22.5, 45), (31, 40))]
    calm = (level(render(PAD, pad, length), 0.22)
            + level(render(EPIANO, slow, length), 0.20)
            + level(band(render(TIMPANI, metal, length), high=900), 0.18))
    # Suspicious: a bass pulse and a ticking hat.
    pulse = [(i / 2, 0.35, 33 + (12 if i % 8 == 7 else 0), 92) for i in range(bars * 8)]
    ticks = [(i / 4, 0.1, HAT, 40 + 30 * (i % 4 == 0)) for i in range(bars * 16)]
    suspicious = (level(render(SYNTH_BASS, pulse, length), 0.30)
                  + level(render(0, ticks, length, drums=True), 0.10))
    # Fight: drums, guitars and the tune's first four bars as brass stabs.
    stabs = [(b + 4 * (b // 4), d, p, 108)
             for b, d, p in parse_tune(bars=4, transpose=-12)]
    fight = (squash(fit(rock_drums(bars), length), 2.5) * 0.60
             + level(fit(guitar_chug(chords, bars), length), 0.34)
             + level(render(SYNTH_BRASS, stabs, length), 0.34))
    layers = {"calm": calm, "suspicious": suspicious, "fight": fight}
    return {name: loop_tail(audio, size) for name, audio in layers.items()}


def freight_demo(layers):
    """Calm 16 s, suspicious 8 s, fight 32 s, then settled 16 s."""
    def loop(name, start, end, fade_in, fade_out):
        repeats = int(np.ceil((end + fade_out) / (8 * BAR)))
        audio = np.tile(layers[name], (repeats, 1))
        a, b = round(start * SR), round((end + fade_out) * SR)
        return start, fade(audio[a:b], fade_in, fade_out)

    mix = silence(72)
    for start, audio in (loop("calm", 0, 70, 1.0, 2.0),
                         loop("suspicious", 16, 56, 0.5, 2.0),
                         loop("fight", 24, 56, 0.0, 0.4)):
        place(mix, audio, start)
    return mix


def save(audio, path):
    """Write an MP3 at a consistent loudness, with headroom for the encoder."""
    with tempfile.TemporaryDirectory() as tmp:
        wav = Path(tmp, "a.wav")
        pcm = (level(audio, 0.95) * 32767).astype(np.int16)
        wavfile.write(wav, SR, pcm)
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(wav),
                        "-af", "loudnorm=I=-16:TP=-1.5:LRA=30", "-ar", str(SR),
                        "-b:a", "192k", str(path)], check=True)
    print(f"{path}  {len(audio) / SR:.0f} s")


def main():
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    save(opening(), out / "1-opening-call.mp3")
    save(telephone(hold_music(16)), out / "2-hold-music.mp3")
    theme = silence(16 * BAR + 4)
    place(theme, action_theme(16), 0)
    place(theme, final_hit(), 16 * BAR)
    save(theme, out / "3-action-theme.mp3")
    save(freight_demo(freight_layers()), out / "4-freight-calm-to-fight.mp3")


if __name__ == "__main__":
    main()
