"""Makes the app's short sounds (app/assets/sounds/*.wav).

All sounds are made here from plain tones, so they are ours to use and very
small. "correct" and "wrong" are older files and are not made here.

Run: python3 tools/sounds/make_sounds.py
"""

import math
import random
import struct
import wave
from pathlib import Path

RATE = 22050
OUT = Path(__file__).resolve().parents[2] / "app/assets/sounds"

C5, D5, E5, F5, G5, A5, C6, D6, E6, G6, C7 = (
    523.25, 587.33, 659.25, 698.46, 783.99, 880.0,
    1046.5, 1174.66, 1318.51, 1567.98, 2093.0,
)


def tone(freq, length, volume=1.0, end=None, decay=5.0, bell=0.3):
    """One soft note. [end]: slides to this pitch. [bell]: brighter start."""
    n = int(length * RATE)
    out, phase = [], 0.0
    for i in range(n):
        t = i / n
        phase += 2 * math.pi * (freq + ((end or freq) - freq) * t) / RATE
        wave_ = (
            math.sin(phase)
            + bell * math.sin(2 * phase) * math.exp(-6 * t)
            + bell * 0.5 * math.sin(3 * phase) * math.exp(-10 * t)
        )
        attack = min(1.0, i / (0.004 * RATE))
        fade = min(1.0, (n - i) / (0.01 * RATE))
        out.append(volume * wave_ * math.exp(-decay * t) * attack * fade)
    return out


def noise(length, volume=1.0, decay=8.0, soft=0.5):
    """A short breath of noise. [soft] near 1 is darker."""
    rnd, last, n = random.Random(5), 0.0, int(length * RATE)
    out = []
    for i in range(n):
        last = soft * last + (1 - soft) * rnd.uniform(-1, 1)
        out.append(volume * last * math.exp(-decay * i / n))
    return out


def mix(*parts):
    """Puts sounds together. Each part: (start in seconds, sound)."""
    size = max(int(at * RATE) + len(s) for at, s in parts)
    out = [0.0] * size
    for at, s in parts:
        first = int(at * RATE)
        for i, v in enumerate(s):
            out[first + i] += v
    return out


def notes(freqs, step, length, **kw):
    return [(i * step, tone(f, length, **kw)) for i, f in enumerate(freqs)]


# name: (loudness from 0 to 1, sound)
SOUNDS = {
    # A finger on a button, an answer or a tab. Very short and quiet.
    "tap": (0.28, tone(620, 0.05, end=430, decay=6, bell=0.1)),
    # 3, 5 or 10 right answers in a row: a quick climb.
    "combo": (0.62, mix(*notes([E5, G5, C6, E6], 0.07, 0.3))),
    # A lesson, story or test is done.
    "complete": (0.75, mix(
        *notes([C5, E5, G5], 0.12, 0.35),
        *[(0.36, tone(f, 0.95, 0.75, decay=4)) for f in (C5, G5, C6, E6)],
    )),
    # The daily goal: a longer win with sparkles.
    "goal": (0.78, mix(
        *notes([G5, G5, C6], 0.13, 0.3),
        *[(0.4, tone(f, 0.5, 0.7)) for f in (F5, A5, C6)],
        *[(0.68, tone(f, 1.1, 0.7, decay=4)) for f in (C5, G5, C6, E6)],
        *[(0.8 + i * 0.09, tone(f, 0.3, 0.3)) for i, f in
          enumerate([G6, C7, G6, C7])],
    )),
    # A test that was not passed, or no hearts left: soft, not angry.
    "fail": (0.5, mix(
        (0, tone(E5, 0.3, decay=4, bell=0.1)),
        (0.2, tone(D5, 0.3, decay=4, bell=0.1)),
        (0.4, tone(C5 * 0.75, 0.6, end=C5 * 0.7, decay=4, bell=0.1)),
    )),
    # A chest opens on the map.
    "chest": (0.68, mix(
        (0, noise(0.12, 0.8, soft=0.8)),
        (0, tone(180, 0.12, end=320, decay=3)),
        *[(0.1 + at, s) for at, s in notes([C6, E6, G6, C7], 0.06, 0.4)],
    )),
    # Points were spent and something was bought.
    "coin": (0.55, mix((0, tone(A5 * 1.5, 0.09, decay=2)),
                       (0.08, tone(A5 * 2, 0.4)))),
    # Geelo's 3 hops to the next lesson (one each 350 ms, like he moves).
    "hop": (0.45, mix(*[
        (i * 0.35, tone(240 + 40 * i, 0.2, end=520 + 60 * i, decay=4, bell=0.1))
        for i in range(3)
    ])),
}


def save(name, loudness, sound):
    top = max(abs(v) for v in sound)
    data = b"".join(
        struct.pack("<h", int(v / top * loudness * 32000)) for v in sound
    )
    with wave.open(str(OUT / f"{name}.wav"), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(data)


if __name__ == "__main__":
    for name, (loudness, sound) in SOUNDS.items():
        save(name, loudness, sound)
        print(f"{name}.wav  {len(sound) / RATE:.2f} s")
