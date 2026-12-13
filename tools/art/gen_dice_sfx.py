"""Dice tumble and landing sounds, one set per die material, with variants.

Run: python3 tools/art/gen_dice_sfx.py  (needs numpy)

Writes res://assets/sfx/dice/<material>_tumble_<n>.wav and
<material>_land_<n>.wav for n = 1..VARIANTS, and the generic
res://assets/sfx/dice_tumble.wav (brass, played when a die has no material). 44.1 kHz, 16-bit mono, peak
-3 dBFS. Every file comes from a fixed seed, so reruns give identical files.

Timing matches the dice sprites (gen_tabletop.py): a tumble is 0.5 s (4 frames
at 8 fps), a run of bounces that get quicker and softer as the die settles on
the wooden table; the landing is the final settle, played as the landed frame
shows (0.5 s after the roll starts). Materials follow the guide's section 11:
iron clank, brass ring, copper tap, bone click, moonstone chime, coin spin.
"""
from __future__ import annotations

import wave

import numpy as np

from svgkit import ROOT

SR = 44100
VARIANTS = 3
TUMBLE_S = 0.5
LAND_S = 0.35

# material: (base Hz, partial ratios, partial gains, ring decay per s, click
# brightness 0..1, gain of the wooden-table knock)
MATERIALS = {
    "iron": (330.0, (1.0, 2.32, 3.87, 5.12), (1.0, 0.6, 0.35, 0.2), 38.0, 0.45, 0.9),
    "brass": (880.0, (1.0, 2.0, 2.76, 4.07), (1.0, 0.55, 0.45, 0.2), 14.0, 0.6, 0.5),
    "copper": (620.0, (1.0, 2.13, 3.3), (1.0, 0.4, 0.2), 30.0, 0.4, 0.6),
    "bone": (1900.0, (1.0, 1.7, 2.9), (0.5, 0.3, 0.15), 90.0, 0.9, 0.8),
    "moonstone": (1480.0, (1.0, 2.76, 5.4, 8.93), (1.0, 0.5, 0.25, 0.1), 9.0, 0.7, 0.35),
    "coin": (2350.0, (1.0, 1.59, 2.14, 2.65), (1.0, 0.6, 0.45, 0.3), 11.0, 0.8, 0.3),
}
# Die category (face count, as AssetLookup.dice_category) -> material; also in
# AssetLookup.DICE_MATERIAL.
DICE_MATERIAL = {"d2": "coin", "d4": "iron", "d6": "brass", "d8": "copper", "d10": "bone", "d12": "moonstone"}


def t_(d: float) -> np.ndarray:
    return np.arange(int(SR * d)) / SR


def onepole(x: np.ndarray, a: float) -> np.ndarray:
    """One-pole low-pass, vectorised enough for short sounds."""
    y = np.empty_like(x)
    acc = 0.0
    for i in range(len(x)):
        acc += a * (x[i] - acc)
        y[i] = acc
    return y


def ring(mat: str, d: float, rng: np.random.Generator, strength: float) -> np.ndarray:
    base, ratios, gains, decay, _, _ = MATERIALS[mat]
    t = t_(d)
    detune = 1.0 + rng.uniform(-0.025, 0.025)
    out = np.zeros_like(t)
    for r, g in zip(ratios, gains):
        ph = rng.uniform(0, 2 * np.pi)
        out += g * np.sin(2 * np.pi * base * detune * r * t + ph) * np.exp(-t * decay * (0.7 + 0.3 * r) / (0.6 + 0.4 * strength))
    return out * np.minimum(t / 0.0015, 1.0)


def click(mat: str, d: float, rng: np.random.Generator) -> np.ndarray:
    bright = MATERIALS[mat][4]
    n = rng.uniform(-1, 1, int(SR * d))
    lp = onepole(n, 0.15 + 0.7 * bright)
    hp = n - onepole(n, 0.08)
    sig = lp * (1 - bright) + hp * bright
    return sig * np.exp(-t_(d) * 400)


def knock(d: float, rng: np.random.Generator) -> np.ndarray:
    """The wooden table under the die: a short, low, damped body."""
    t = t_(d)
    f = 140 * np.exp(-t * 30) + 95 + rng.uniform(-8, 8)
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 55)


def impact(mat: str, strength: float, rng: np.random.Generator, d: float = 0.25) -> np.ndarray:
    tbl = MATERIALS[mat][5]
    return (ring(mat, d, rng, strength) * 0.55 + click(mat, d, rng) * 0.5 + knock(d, rng) * tbl * 0.7) * strength


def place(buf: np.ndarray, sig: np.ndarray, at: float) -> None:
    i = int(at * SR)
    n = min(len(sig), len(buf) - i)
    if n > 0:
        buf[i:i + n] += sig[:n]


def coin_spin(d: float, rng: np.random.Generator) -> np.ndarray:
    """A coin settling: a wobble ring whose rate rises as it falls flat."""
    t = t_(d)
    rate = 9 + 50 * (t / d) ** 2
    wob = 0.5 + 0.5 * np.sin(2 * np.pi * np.cumsum(rate) / SR)
    return ring("coin", d, rng, 0.6) * wob * np.exp(-t * 2.0) * 0.5


def tumble(mat: str, seed: int) -> np.ndarray:
    """0.5 s of bounces: the first hit is firm, then gaps shrink and hits soften."""
    rng = np.random.default_rng(seed)
    buf = np.zeros(int(SR * (TUMBLE_S + 0.12)))
    at, gap, s = 0.0, rng.uniform(0.085, 0.11), 1.0
    while at < TUMBLE_S - 0.03:
        place(buf, impact(mat, s, rng), at)
        # a quick double rattle now and then, as an edge catches
        if rng.random() < 0.35:
            place(buf, impact(mat, s * 0.4, rng, 0.12), at + rng.uniform(0.012, 0.025))
        at += gap * rng.uniform(0.85, 1.15)
        gap = max(gap * rng.uniform(0.78, 0.88), 0.022)
        s *= rng.uniform(0.72, 0.85)
        s = max(s, 0.18)
    if mat == "coin":
        place(buf, coin_spin(TUMBLE_S, rng), 0.05)
    return buf


def land(mat: str, seed: int) -> np.ndarray:
    """The settle: one firm thunk, a tiny rattle, then the material rings out."""
    rng = np.random.default_rng(seed)
    buf = np.zeros(int(SR * LAND_S))
    place(buf, impact(mat, 1.0, rng, LAND_S), 0.0)
    for k in range(rng.integers(1, 3)):
        place(buf, impact(mat, 0.25 / (k + 1), rng, 0.1), 0.03 + k * rng.uniform(0.018, 0.03))
    return buf


def save(rel: str, buf: np.ndarray, peak_db: float = -3.0) -> None:
    buf = buf / (np.max(np.abs(buf)) or 1) * 10 ** (peak_db / 20)
    fade = int(0.02 * SR)
    buf[-fade:] *= np.linspace(1, 0, fade)
    path = ROOT / rel
    path.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(path), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((buf * 32767).astype("<i2").tobytes())


def main() -> None:
    n = 0
    for k, mat in enumerate(MATERIALS):
        for v in range(1, VARIANTS + 1):
            save(f"assets/sfx/dice/{mat}_tumble_{v}.wav", tumble(mat, 1000 + k * 10 + v))
            save(f"assets/sfx/dice/{mat}_land_{v}.wav", land(mat, 2000 + k * 10 + v), -2.0)
            n += 2
    save("assets/sfx/dice_tumble.wav", tumble("brass", 999))
    n += 1
    print(f"{n} dice sounds written")


if __name__ == "__main__":
    main()
