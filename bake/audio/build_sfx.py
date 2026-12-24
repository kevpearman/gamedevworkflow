#!/usr/bin/env python3
"""Builds the slice's sound effects from code. Output: assets/sfx/*.wav.

    pip install numpy
    python3 bake/audio/build_sfx.py

Every sound is layered from filtered noise, falling sine thumps and ringing
metal partials, then a short concrete-room echo. The seed is fixed, so a
rebuild gives the same files. Names ending in _0, _1, _2 are variations that
SliceFx picks from at random. To replace one with a recorded sound, drop a WAV
in under the same name and take it out of this script.
"""
import pathlib
import wave

import numpy as np

SR = 44100
OUT = pathlib.Path(__file__).resolve().parents[2] / "assets" / "sfx"
rng = np.random.default_rng(1982)


def t(sec):
    return np.arange(int(SR * sec)) / SR


def noise(sec, lo, hi):
    """White noise kept between lo and hi Hz, with soft filter edges."""
    n = int(SR * sec)
    spec = np.fft.rfft(rng.standard_normal(n))
    f = np.fft.rfftfreq(n, 1 / SR)
    gain = 1 / (1 + (lo / np.maximum(f, 1.0)) ** 4) / (1 + (f / hi) ** 4)
    x = np.fft.irfft(spec * gain, n)
    return x / np.abs(x).max()


def env(sec, decay, attack=0.0005):
    x = t(sec)
    return np.minimum(1.0, x / attack) * np.exp(-x / decay)


def thump(sec, f0, f1, sweep, decay):
    """A sine falling from f0 to f1 Hz: the weight under a hit."""
    x = t(sec)
    freq = f1 + (f0 - f1) * np.exp(-x / sweep)
    return np.sin(2 * np.pi * np.cumsum(freq) / SR) * env(sec, decay, 0.001)


def ring(sec, partials, decay):
    """Struck metal: uneven partials, the high ones dying first."""
    x = t(sec)
    y = np.zeros_like(x)
    for i, f in enumerate(partials):
        f = f * rng.uniform(0.98, 1.02)
        y += np.sin(2 * np.pi * f * x + rng.uniform(0, 6.28)) * np.exp(-x / (decay / (1 + 0.5 * i))) / (1 + 0.4 * i)
    return y / np.abs(y).max() * np.minimum(1.0, x / 0.0005)


def mix(sec, *layers):
    """layers: (gain, samples) or (gain, samples, start seconds)"""
    out = np.zeros(int(SR * sec))
    for layer in layers:
        gain, x = layer[0], layer[1]
        at = int(SR * (layer[2] if len(layer) > 2 else 0.0))
        n = min(len(x), len(out) - at)
        out[at:at + n] += gain * x[:n]
    return out


def drive(x, k):
    return np.tanh(x * k) / np.tanh(k)


def room(x, wet, tail=0.45):
    """Echo of a concrete bay: a few early slaps, then a dark tail."""
    ir = noise(tail, 120, 2600) * np.exp(-t(tail) / (tail / 5)) * 0.12
    for ms, g in ((17, 0.5), (29, 0.38), (43, 0.3), (71, 0.2)):
        ir[int(SR * ms / 1000)] += g
    n = len(x) + len(ir)
    echo = np.fft.irfft(np.fft.rfft(x, n) * np.fft.rfft(ir, n), n)
    return np.concatenate([x, np.zeros(len(ir))]) + wet * echo


def save(name, x, peak):
    x = x / np.abs(x).max() * peak
    fade = int(SR * 0.02)
    x[-fade:] *= np.linspace(1, 0, fade)
    with wave.open(str(OUT / f"{name}.wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32767).astype("<i2").tobytes())


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for i in range(3):
        # Player's pistol: crack, chesty body, deep thump
        x = mix(0.35,
                (0.9, noise(0.35, 1400, 9000) * env(0.35, 0.014)),
                (0.8, noise(0.35, 180, 1500) * env(0.35, 0.045)),
                (1.1, thump(0.35, 170, 48, 0.03, 0.10)))
        save(f"shot_{i}", room(drive(x, 2.4), 0.45), 0.85)
        # Guard's SMG: thinner and drier, so you can tell whose shot it was
        x = mix(0.25,
                (0.9, noise(0.25, 900, 6000) * env(0.25, 0.018)),
                (0.5, thump(0.25, 240, 95, 0.02, 0.045)))
        save(f"guard_shot_{i}", room(drive(x, 1.8), 0.4), 0.55)
        # Bullet into an armoured body
        x = mix(0.22,
                (1.0, thump(0.22, 210, 75, 0.02, 0.05)),
                (0.7, noise(0.22, 300, 2200) * env(0.22, 0.022)),
                (0.18, ring(0.22, (1450, 2310, 3890), 0.05)))
        save(f"hit_body_{i}", drive(x, 2.0), 0.65)
        x = mix(0.4,
                (0.8, noise(0.4, 1800, 9000) * env(0.4, 0.008)),
                (0.6, ring(0.4, (880, 1490, 2270, 3610, 5200), 0.11)),
                (0.4, thump(0.4, 260, 120, 0.02, 0.04)))
        save(f"hit_metal_{i}", room(x, 0.25), 0.5)
        x = mix(0.3,
                (1.0, noise(0.3, 500, 5000) * env(0.3, 0.02)),
                (0.5, thump(0.3, 180, 80, 0.02, 0.04)),
                (0.25, noise(0.24, 2500, 9000) * env(0.24, 0.06), 0.05))   # crumbs
        save(f"hit_concrete_{i}", room(x, 0.25), 0.5)
        # Boot on concrete: heel, then sole
        x = mix(0.22,
                (1.0, thump(0.2, 130, 62, 0.02, 0.035)),
                (0.35, noise(0.2, 300, 2400) * env(0.2, 0.016)),
                (0.2, noise(0.15, 900, 4500) * env(0.15, 0.02), 0.045))
        save(f"step_{i}", room(x, 0.2, 0.25), 0.5)
        # Fist and forearm into armour: the heaviest sound here
        x = mix(0.5,
                (1.3, thump(0.5, 150, 38, 0.04, 0.15)),
                (0.9, noise(0.5, 150, 1100) * env(0.5, 0.05)),
                (0.5, noise(0.5, 1200, 6000) * env(0.5, 0.012)),
                (0.28, ring(0.5, (410, 677, 1130, 1890), 0.16)))
        save(f"strike_{i}", room(drive(x, 2.8), 0.35), 0.9)
        x = mix(0.3,
                (0.8, ring(0.12, (3900, 5650, 7800), 0.03)),
                (0.5, ring(0.12, (4100, 5900, 8100), 0.025), 0.09),
                (0.3, ring(0.1, (4300, 6100), 0.02), 0.15))
        save(f"casing_{i}", x, 0.22)

    # Body thrown into a crate, rack or wall
    x = mix(0.8,
            (1.3, thump(0.8, 110, 34, 0.05, 0.2)),
            (0.7, noise(0.8, 120, 1400) * env(0.8, 0.07)),
            (0.55, ring(0.8, (190, 317, 523, 871, 1340), 0.3)),
            (0.25, noise(0.4, 1500, 6000) * env(0.4, 0.05), 0.06))
    save("slam", room(drive(x, 2.2), 0.45), 0.9)
    # Body hitting the floor
    x = mix(0.5,
            (1.2, thump(0.4, 105, 42, 0.03, 0.09)),
            (0.5, noise(0.4, 150, 1200) * env(0.4, 0.04)),
            (0.6, thump(0.3, 90, 45, 0.03, 0.06), 0.11),
            (0.15, ring(0.3, (720, 1210, 2030), 0.06), 0.10))
    save("fall", room(drive(x, 1.6), 0.3), 0.7)
    sweep = np.sin(np.pi * np.clip(t(0.22) / 0.2, 0, 1)) ** 2
    save("swing", mix(0.24, (1.0, noise(0.22, 350, 1800) * sweep)), 0.35)
    x = mix(0.35,
            (1.0, thump(0.3, 140, 55, 0.03, 0.06)),
            (0.7, noise(0.32, 250, 2600) * env(0.32, 0.08, 0.012)))
    save("dash", room(x, 0.2, 0.25), 0.55)
    x = mix(0.35,
            (1.2, thump(0.35, 120, 44, 0.03, 0.08)),
            (0.5, noise(0.35, 200, 1800) * env(0.35, 0.03)))
    save("land", room(drive(x, 1.6), 0.25, 0.3), 0.65)
    grit = np.abs(noise(0.2, 20, 90)) ** 0.7
    save("skid", mix(0.22, (1.0, noise(0.2, 900, 5200) * grit * env(0.2, 0.07, 0.01))), 0.22)
    x = mix(0.5,
            (1.2, thump(0.5, 190, 50, 0.05, 0.12)),
            (0.6, noise(0.5, 300, 3000) * env(0.5, 0.03)),
            (0.35, ring(0.5, (610, 640, 1270), 0.18)))
    save("hurt", room(drive(x, 2.5), 0.3), 0.8)
    # The sword: a thin, fast whistle
    for i in range(2):
        sweep = np.sin(np.pi * np.clip(t(0.2) / 0.16, 0, 1)) ** 3
        save(f"slash_{i}", mix(0.3, (1.0, noise(0.2, 1500, 7000) * sweep),
                               (0.12, ring(0.3, (2900, 4350, 6100), 0.12))), 0.4)
    # The sword through armour: a sharp edge, then a low, short body
    for i in range(3):
        x = mix(0.45,
                (1.0, noise(0.45, 2600, 11000) * env(0.45, 0.022)),
                (0.45, noise(0.3, 900, 5000) * env(0.3, 0.05, 0.01), 0.015),
                (0.9, thump(0.45, 165, 48, 0.03, 0.08)),
                (0.22, ring(0.45, (1870, 3010, 4730), 0.16)))
        save(f"cut_{i}", room(drive(x, 2.2), 0.3), 0.85)
    # A shot cut out of the air
    x = mix(0.9,
            (0.7, noise(0.2, 3000, 11000) * env(0.2, 0.01)),
            (1.0, ring(0.9, (1240, 2090, 3320, 4870, 6650), 0.32)))
    save("parry", room(x, 0.35), 0.75)
    save("empty", mix(0.09, (1.0, ring(0.08, (2100, 3400), 0.012)),
                      (0.6, noise(0.08, 1500, 6000) * env(0.08, 0.008), 0.02)), 0.3)


if __name__ == "__main__":
    main()
