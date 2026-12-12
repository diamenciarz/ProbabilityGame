"""Synthesises the Volley cue sounds (brass pings that climb with the counter).

Run: python3 tools/art/gen_volley_sfx.py  (needs numpy)
volley_x2.wav: two quick rising pings (2nd card, x1.25).
volley_x3.wav: three rising pings, a low thud and a bright shimmer (3rd and later, x1.75).
44.1 kHz, 16-bit mono, peak -3 dBFS.
"""
from __future__ import annotations

import wave

import numpy as np

from svgkit import ROOT

SR = 44100


def ping(freq: float, dur: float, decay: float) -> np.ndarray:
    t = np.arange(int(SR * dur)) / SR
    # inharmonic bell partials give the brass "ting"
    parts = [(1.0, 1.0), (2.76, 0.45), (5.40, 0.22), (8.93, 0.08)]
    sig = sum(a * np.sin(2 * np.pi * freq * r * t) * np.exp(-t * decay * (1 + r * 0.35)) for r, a in parts)
    attack = np.minimum(t / 0.002, 1.0)
    return sig * attack


def thud(dur: float) -> np.ndarray:
    t = np.arange(int(SR * dur)) / SR
    f = 90 * np.exp(-t * 9) + 45
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 14)


def place(buf: np.ndarray, sig: np.ndarray, at: float, gain: float) -> None:
    i = int(at * SR)
    n = min(len(sig), len(buf) - i)
    buf[i:i + n] += sig[:n] * gain


def save(name: str, buf: np.ndarray) -> None:
    buf = buf / np.max(np.abs(buf)) * 10 ** (-3 / 20)
    fade = int(0.02 * SR)
    buf[-fade:] *= np.linspace(1, 0, fade)
    data = (buf * 32767).astype("<i2").tobytes()
    path = ROOT / "assets/sfx" / name
    path.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(path), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data)


def main() -> None:
    e5, b5, e6 = 659.25, 987.77, 1318.51
    x2 = np.zeros(int(SR * 0.6))
    place(x2, ping(e5, 0.6, 9), 0.0, 0.7)
    place(x2, ping(b5, 0.55, 9), 0.07, 0.8)
    save("volley_x2.wav", x2)

    x3 = np.zeros(int(SR * 0.95))
    place(x3, thud(0.3), 0.0, 0.9)
    place(x3, ping(e5, 0.8, 7), 0.0, 0.6)
    place(x3, ping(b5, 0.8, 7), 0.06, 0.7)
    place(x3, ping(e6, 0.85, 6), 0.12, 0.85)
    rng = np.random.default_rng(7)
    for k in range(6):  # shimmer: short detuned high pings
        place(x3, ping(e6 * 2 * (1 + rng.uniform(-0.01, 0.01)), 0.3, 18), 0.16 + k * 0.035, 0.18)
    save("volley_x3.wav", x3)
    print("volley sounds written")


if __name__ == "__main__":
    main()
