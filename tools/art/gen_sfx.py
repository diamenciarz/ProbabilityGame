"""Procedural placeholder SFX for the playable slice (short and punchy).

Run: python3 tools/art/gen_sfx.py  (needs numpy)
44.1 kHz, 16-bit mono WAV in assets/sfx/, peak -1 dBFS (-3 for the stings).
Every sound is synthesised from a fixed seed, so reruns give identical files.
"""
from __future__ import annotations

import wave

import numpy as np

from svgkit import ROOT

SR = 44100
rng = np.random.default_rng(1234)


def t_(d: float) -> np.ndarray:
    return np.arange(int(SR * d)) / SR


def env(d: float, attack: float, decay: float) -> np.ndarray:
    t = t_(d)
    return np.minimum(t / max(attack, 1e-4), 1.0) * np.exp(-t * decay)


def noise(d: float) -> np.ndarray:
    return rng.uniform(-1, 1, int(SR * d))


def lowpass(x: np.ndarray, a: float) -> np.ndarray:
    y = np.zeros_like(x)
    acc = 0.0
    for i, v in enumerate(x):
        acc += a * (v - acc)
        y[i] = acc
    return y


def bell(freq: float, d: float, decay: float, parts=((1, 1), (2.0, .5), (2.76, .4), (5.4, .2), (8.9, .08))) -> np.ndarray:
    t = t_(d)
    return sum(a * np.sin(2 * np.pi * freq * r * t) * np.exp(-t * decay * (0.6 + r * 0.25)) for r, a in parts) * np.minimum(t / 0.002, 1)


def sweep(f0: float, f1: float, d: float) -> np.ndarray:
    t = t_(d)
    f = f0 * (f1 / f0) ** (t / d)
    return np.sin(2 * np.pi * np.cumsum(f) / SR)


def thud(f0: float, d: float, decay: float) -> np.ndarray:
    t = t_(d)
    f = f0 * np.exp(-t * 8) + f0 * 0.5
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * decay)


def mixdown(total: float, parts: list[tuple[np.ndarray, float, float]]) -> np.ndarray:
    buf = np.zeros(int(SR * total))
    for sig, at, gain in parts:
        i = int(at * SR)
        n = min(len(sig), len(buf) - i)
        buf[i:i + n] += sig[:n] * gain
    return buf


def save(name: str, buf: np.ndarray, peak_db: float = -1.0) -> None:
    buf = buf / (np.max(np.abs(buf)) or 1) * 10 ** (peak_db / 20)
    fade = min(int(0.015 * SR), len(buf) // 4)
    buf[-fade:] *= np.linspace(1, 0, fade)
    path = ROOT / "assets/sfx" / f"{name}.wav"
    with wave.open(str(path), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((buf * 32767).astype("<i2").tobytes())


def main() -> None:
    # card play: paper flick plus a small brass chime
    flick = lowpass(noise(0.08), 0.5) * env(0.08, 0.002, 50)
    save("card_play", mixdown(0.35, [(flick, 0, 0.9), (bell(1567, 0.3, 14), 0.02, 0.35)]))

    # dice roll: a burst of irregular clicks on brass
    parts = []
    at = 0.0
    for k in range(14):
        click = bell(rng.uniform(1800, 3200), 0.05, 60, ((1, 1), (2.3, .4)))
        click[:441] += lowpass(noise(0.01), 0.6) * 0.6
        parts.append((click, at, rng.uniform(0.3, 0.8) * (1 - k / 20)))
        at += rng.uniform(0.015, 0.04)
    save("dice_roll", mixdown(0.55, parts))

    # dice land: a wooden thunk and a short brass ring
    save("dice_land", mixdown(0.4, [(thud(180, 0.2, 30), 0, 1.0), (bell(1318, 0.35, 12), 0.005, 0.35)]))

    # slot draw pop: a bubbly pop rising into a blip
    pop = sweep(300, 900, 0.06) * env(0.06, 0.001, 30)
    blip = np.sin(2 * np.pi * 1760 * t_(0.12)) * env(0.12, 0.002, 35)
    save("slot_draw_pop", mixdown(0.22, [(pop, 0, 0.9), (blip, 0.05, 0.5)]))

    # hits: noise crack over a low punch
    crack = lowpass(noise(0.06), 0.7) * env(0.06, 0.0005, 60)
    save("hit_light", mixdown(0.2, [(crack, 0, 0.8), (thud(220, 0.15, 30), 0, 0.8)]))
    crack2 = lowpass(noise(0.12), 0.45) * env(0.12, 0.0005, 30)
    save("hit_heavy", mixdown(0.45, [(crack2, 0, 0.9), (thud(110, 0.4, 12), 0, 1.0), (thud(60, 0.4, 9), 0.01, 0.7)]))

    # enemy telegraph warn: rising ticks over the last second
    parts = [(bell(1200 + k * 160, 0.06, 50, ((1, 1), (2, .3))), k * 0.2, 0.5 + k * 0.1) for k in range(5)]
    save("enemy_telegraph_warn", mixdown(1.0, parts))

    # enemy strike: a wet whoosh into a slap
    whoosh = lowpass(noise(0.25), 0.15) * np.sin(np.linspace(0, np.pi, int(SR * 0.25)))
    slap = lowpass(noise(0.1), 0.35) * env(0.1, 0.001, 35)
    save("enemy_strike", mixdown(0.45, [(whoosh, 0, 0.8), (slap, 0.2, 1.0), (thud(90, 0.25, 14), 0.2, 0.8)]))

    # hero hurt: a muffled body thud with a short vocal-ish formant
    grunt = sweep(170, 110, 0.18) * env(0.18, 0.01, 12)
    grunt = grunt + 0.4 * np.sin(2 * np.pi * 700 * t_(0.18)) * env(0.18, 0.01, 25)
    save("hero_hurt", mixdown(0.3, [(thud(140, 0.25, 18), 0, 0.9), (grunt, 0.01, 0.6)]))

    # enemy death: descending gurgle and a splash
    gurgle = sweep(320, 70, 0.5) * (0.6 + 0.4 * np.sin(2 * np.pi * 28 * t_(0.5))) * env(0.5, 0.01, 5)
    splash = lowpass(noise(0.35), 0.3) * env(0.35, 0.003, 10)
    save("enemy_death", mixdown(0.8, [(gurgle, 0, 0.8), (splash, 0.25, 0.7)]))

    # Bell toll: deep bell with a long tail, the strongest sound in the mix
    toll = bell(196, 2.6, 1.6, ((0.5, .6), (1, 1), (1.19, .45), (1.5, .35), (2.0, .4), (2.74, .2), (3.76, .08)))
    save("bell_toll", mixdown(2.6, [(toll, 0, 1.0), (thud(70, 0.5, 6), 0, 0.5)]))

    # win sting: rising major arpeggio of brass pings, a held chord
    notes = [392.0, 493.9, 587.3, 784.0]
    parts = [(bell(n, 1.2, 3.5), k * 0.11, 0.8) for k, n in enumerate(notes)]
    parts += [(bell(n, 1.5, 2.2), 0.5, 0.35) for n in notes[1:]]
    save("win_sting", mixdown(2.0, parts), -3.0)

    # lose sting: descending minor line over a low drone
    notes = [392.0, 349.2, 311.1, 261.6]
    parts = [(bell(n, 0.9, 3.0), k * 0.22, 0.7) for k, n in enumerate(notes)]
    drone = np.sin(2 * np.pi * 65.4 * t_(2.0)) * env(2.0, 0.3, 1.2)
    parts.append((drone, 0.0, 0.6))
    save("lose_sting", mixdown(2.0, parts), -3.0)

    # die loaded (Witness): a pocket-watch tick-tock, two dry metal clicks
    # with a faint high ring, the second a little lower. Its own seed, so the
    # sounds above stay the same.
    tick_rng = np.random.default_rng(4321)
    parts = []
    for k, f in enumerate((4200.0, 3600.0)):
        click = tick_rng.standard_normal(int(0.004 * SR)) * np.linspace(1, 0, int(0.004 * SR))
        ring = bell(f, 0.05, 90, ((1, 1), (1.5, .35)))
        parts.append((click, k * 0.13, 0.7))
        parts.append((ring, k * 0.13, 0.35))
    save("die_loaded_tick", mixdown(0.22, parts), -4.0)
    print("14 SFX written")


if __name__ == "__main__":
    main()
