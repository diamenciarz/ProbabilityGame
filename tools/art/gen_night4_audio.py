"""Night 4 (the Foundry Locks) audio: the Unrung's and the monsters' sounds, the intent wind-ups, the story cues
and the combat stems (art guide section 40).

Run: python3 tools/art/gen_night4_audio.py [--only sfx,windups,music]   (needs numpy, and ffmpeg with libvorbis for music)

Synthesised from fixed seeds, so reruns give identical files. 44.1 kHz 16-bit mono WAV:
- assets/sfx/bosses/unrung_*.wav and assets/sfx/enemies/<monster>_*.wav, peak -3 dBFS.
- assets/sfx/windups/<monster>/<intent>.wav, 2.5 s, from gen_night1_audio.windup with a voice per Night 4
  monster: the body loops every 0.625 s, the last 0.75 s escalates; peak -12 dBFS.
Stereo OGG Vorbis in assets/music/night4/, built from gen_music.py's instruments at 96 BPM in D minor:
- intro.ogg, 30 s (6 Bells); approach.ogg, 25 s (5 Bells).
- looping combat stems ambience, night, boss, peal (100 s, 20 Bells).
- one-shot stings phase_sting.ogg and boss_defeated.ogg.
"""
from __future__ import annotations

import sys
import wave

import numpy as np

import gen_music as M
import gen_night1_audio as A
from svgkit import ROOT

SR = 44100
PEAK_DB = -3.0
rng = np.random.default_rng(4404)
UNRUNG_HZ = 146.8              # a new bell, still unrung: a dull D3 that wants to ring
CONSTANT_HZ = 293.66           # the Constant's D4


def t_(d: float) -> np.ndarray:
    return np.arange(int(d * SR)) / SR


def env(d: float, a: float, dec: float) -> np.ndarray:
    t = t_(d)
    return np.minimum(t / max(a, 1e-4), 1.0) * np.exp(-t * dec)


def noise(d: float) -> np.ndarray:
    return rng.uniform(-1, 1, int(d * SR))


def lowpass(x: np.ndarray, a: float) -> np.ndarray:
    y = np.empty_like(x)
    acc = 0.0
    for i, v in enumerate(x):
        acc += a * (v - acc)
        y[i] = acc
    return y


def band(x: np.ndarray, lo: float, hi: float) -> np.ndarray:
    return lowpass(x, hi) - lowpass(x, lo)


def partials(f: float, d: float, parts, dec: float) -> np.ndarray:
    t = t_(d)
    return sum(a * np.sin(2 * np.pi * f * r * t) * np.exp(-t * dec * (0.6 + 0.4 * r)) for r, a in parts) * np.minimum(t / 0.002, 1)


def sweep(f0: float, f1: float, d: float) -> np.ndarray:
    t = t_(d)
    fr = f0 * (f1 / f0) ** (t / d)
    return np.sin(2 * np.pi * np.cumsum(fr) / SR)


def thud(f0: float, d: float, dec: float) -> np.ndarray:
    return sweep(f0 * 1.6, f0 * 0.7, d) * env(d, 0.002, dec)


def mix(total: float, parts) -> np.ndarray:
    out = np.zeros(int(total * SR))
    for sig, at, g in parts:
        i = int(at * SR)
        n = min(len(sig), len(out) - i)
        if n > 0:
            out[i:i + n] += sig[:n] * g
    return out


def metal_hit(f0: float, d: float = 0.22) -> np.ndarray:
    return mix(d, [(partials(f0, d, ((1, 1), (2.4, .5), (3.8, .25)), 18), 0, 1.0),
                   (band(noise(0.02), 0.1, 0.7) * env(0.02, 0.0004, 180), 0, 0.7)])


def steam_hiss(d: float) -> np.ndarray:
    return band(noise(d), 0.08, 0.45) * np.sin(np.pi * t_(d) / d) ** 0.5


def slag_pour(d: float) -> np.ndarray:
    t = t_(d)
    gurgle = 0.55 + 0.45 * np.sin(2 * np.pi * (5 + 4 * t / d) * t)
    return band(noise(d), 0.01, 0.1) * gurgle * np.sin(np.pi * t / d) ** 0.5


def unrung_bell(d: float = 3.0, f: float = UNRUNG_HZ, cracked: bool = False) -> np.ndarray:
    parts = ((0.5, .5), (1, 1), (2.0, .4), (2.76, .35), (5.4, .12))
    if cracked:
        parts = ((0.5, .55), (1, 1), (1.04, .7), (2.1, .4), (2.8, .3), (5.5, .1))
    return partials(f, d, parts, 1.5)


def sounds() -> dict[str, np.ndarray]:
    out: dict[str, np.ndarray] = {}
    out["bosses/unrung_rise"] = mix(2.6, [(slag_pour(2.2), 0, 0.9), (thud(48, 1.6, 2.0), 0.1, 0.9),
                                          (unrung_bell(2.2), 0.4, 0.45), (steam_hiss(1.8), 0.2, 0.4)])
    out["bosses/unrung_mould_shatter"] = mix(1.4, [(band(noise(0.08), 0.05, 0.7) * env(0.08, 0.0005, 50), 0, 1.0),
                                                    (metal_hit(180), 0.02, 0.6), (metal_hit(240), 0.08, 0.5),
                                                    (slag_pour(0.9), 0.05, 0.7), (unrung_bell(1.2, cracked=True), 0.1, 0.5)])
    out["bosses/unrung_phase2"] = mix(2.2, [(unrung_bell(2.0, cracked=True), 0, 0.8), (steam_hiss(1.6), 0, 0.6),
                                            (thud(60, 1.2, 3.5), 0.05, 0.8), (sweep(180, 420, 0.6) * env(0.6, 0.05, 4), 0.3, 0.35)])
    out["bosses/unrung_near_ring"] = mix(1.6, [(unrung_bell(1.5, UNRUNG_HZ * 2), 0, 0.9),
                                               (sweep(400, 180, 0.5) * env(0.5, 0.01, 6), 0, 0.4)])
    out["bosses/unrung_far_ring"] = mix(2.0, [(unrung_bell(1.9, UNRUNG_HZ * 1.5, True), 0, 0.85),
                                              (sweep(220, 90, 0.8) * env(0.8, 0.02, 4), 0.05, 0.45)])
    out["bosses/unrung_slag_pour"] = mix(1.5, [(slag_pour(1.4), 0, 1.0), (steam_hiss(1.2), 0.1, 0.5), (thud(80, 0.4, 10), 0.8, 0.4)])
    out["bosses/unrung_defeat"] = mix(4.2, [(unrung_bell(3.6, cracked=True), 0, 0.8), (steam_hiss(2.4), 0.1, 0.5),
                                            (slag_pour(2.0), 0.2, 0.5), (thud(55, 2.0, 2.0), 0.05, 0.8),
                                            (M.bell(M.hz(12), 3.0, 1.0)[:int(3.0 * SR)], 1.2, 0.35)])
    out["bosses/unrung_approach"] = mix(3.4, [(unrung_bell(3.2), 0.0, 0.7), (unrung_bell(3.0, UNRUNG_HZ * 0.98), 0.42, 0.45),
                                              (steam_hiss(2.8), 0.1, 0.35), (thud(50, 2.4, 1.6), 0.0, 0.8)])
    out["enemies/slag_hauler_charge"] = mix(0.9, [(band(noise(0.4), 0.02, 0.2) * env(0.4, 0.05, 6), 0, 0.7),
                                                  (thud(90, 0.35, 10), 0.35, 0.8), (metal_hit(160), 0.4, 0.4)])
    out["enemies/slag_hauler_dump"] = mix(1.0, [(slag_pour(0.9), 0, 1.0), (steam_hiss(0.7), 0.05, 0.5), (thud(100, 0.3, 12), 0.5, 0.5)])
    out["enemies/slag_hauler_surface"] = mix(0.8, [(steam_hiss(0.6), 0, 0.7), (thud(80, 0.4, 10), 0.1, 0.7), (slag_pour(0.5), 0.15, 0.4)])
    out["enemies/riveter_plate"] = mix(0.8, [(metal_hit(320), 0, 0.9), (metal_hit(280), 0.12, 0.7), (metal_hit(360), 0.24, 0.5)])
    out["enemies/riveter_hammer"] = mix(0.7, [(metal_hit(200, 0.3), 0, 1.0), (thud(110, 0.25, 14), 0, 0.7)])
    out["enemies/riveter_surface"] = mix(0.8, [(band(noise(0.5), 0.03, 0.25) * env(0.5, 0.1, 5), 0, 0.7),
                                               (metal_hit(180), 0.3, 0.4)])
    out["enemies/kiln_toad_vent"] = mix(1.0, [(steam_hiss(0.9), 0, 1.0), (sweep(200, 600, 0.4) * env(0.4, 0.05, 6), 0.1, 0.4)])
    out["enemies/kiln_toad_slam"] = mix(0.8, [(thud(70, 0.4, 10), 0, 1.0), (steam_hiss(0.5), 0.05, 0.6), (metal_hit(140), 0.02, 0.3)])
    out["enemies/kiln_toad_surface"] = mix(0.8, [(steam_hiss(0.7), 0, 0.8), (thud(90, 0.35, 11), 0.15, 0.6)])
    return out


def save(rel: str, buf: np.ndarray, peak_db: float, fade: bool = True) -> None:
    buf = buf / (np.max(np.abs(buf)) or 1) * 10 ** (peak_db / 20)
    if fade:
        n = min(int(0.015 * SR), len(buf) // 4)
        buf[-n:] *= np.linspace(1, 0, n)
    # keep a little energy at the start so the file is never silent
    if np.max(np.abs(buf)) < 1e-6:
        buf[0] = 10 ** (peak_db / 20)
    path = ROOT / rel
    path.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(path), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((np.clip(buf, -1, 1) * 32767).astype("<i2").tobytes())


def write_sfx() -> list[str]:
    names = []
    for name, buf in sounds().items():
        save(f"assets/sfx/{name}.wav", buf, PEAK_DB, fade=True)
        names.append(name)
    return names


VOICES = {
    "slag_hauler": {"f0": 123.0, "partials": [(k, (1 / k) * (1 + 1.6 * np.exp(-((k * 123 - 480) / 220) ** 2))) for k in range(1, 10)],
                    "noise": (180, 700, .25), "desc": "a foundryman's heave: buzzy grunt over steam"},
    "riveter": {"f0": 210.0, "partials": [(1, 1), (2.4, .45), (3.8, .2)], "noise": (800, 2400, .5),
                "desc": "barnacle scrape and iron tick"},
    "kiln_toad": {"f0": 98.0, "partials": [(1, 1), (2, .3)], "noise": (200, 1400, .7), "fm": (8, .14),
                  "desc": "steam-swollen croak: a wobbling low tone in a hiss"},
    "unrung": {"f0": 73.4, "partials": [(1, 1), (2, .7), (2.76, .45), (5.4, .15)], "noise": (60, 400, .25),
               "fm": (1.5, .01), "desc": "the unrung bell: dull D hum inside clay"},
}
WINDUPS = [
    ("slag_hauler", "slag_hauler_charge", "push", 0), ("slag_hauler", "slag_hauler_dump", "burst", 0),
    ("riveter", "riveter_plate", "expose", 0), ("riveter", "riveter_hammer", "strike", 0),
    ("kiln_toad", "kiln_toad_vent", "burst", 0), ("kiln_toad", "kiln_toad_slam", "heavy", 0),
    ("unrung", "unrung_mould_pour", "burst", 0),
    ("unrung", "unrung_near_ring", "burst", 1), ("unrung", "unrung_far_ring", "heavy", 0),
]


def write_windups() -> list[str]:
    A.VOICES.update(VOICES)
    A.EXTRAS.update({"unrung_mould_pour": {"wash": True}, "unrung_near_ring": {"pings": [(0.0, .5)]},
                     "unrung_far_ring": {"strikes": [(0.0, 1.0)]}, "kiln_toad_vent": {"pings": [(0.0, .4), (0.5, .3)]}})
    names = []
    for monster, intent, kind, variant in WINDUPS:
        rel = f"{A.WINDUP_DIR}/{monster}/{intent}.wav"
        A.save(rel, A.windup(monster, intent, kind, variant), A.WINDUP_PEAK_DB)
        names.append(rel)
    return names


BELL = M.BELL_SECONDS
BEAT = M.BEAT


class Cue:
    def __init__(self, length: float) -> None:
        self.buf = np.zeros((int(length * SR), 2))

    def add(self, t: float, sig: np.ndarray, gain: float = 1.0, pan: float = 0.0) -> None:
        i = int(round(t * SR))
        n = min(len(sig), len(self.buf) - i)
        if n <= 0:
            return
        left, right = np.cos((pan + 1) * np.pi / 4), np.sin((pan + 1) * np.pi / 4)
        self.buf[i:i + n, 0] += sig[:n] * gain * left
        self.buf[i:i + n, 1] += sig[:n] * gain * right


def muffle(sig: np.ndarray, width: int = 24) -> np.ndarray:
    return M.smooth(M.smooth(sig, width), width)


def foundry_bed(c: Cue, length: float, gain: float) -> None:
    n = int(length * SR)
    t = np.arange(n) / SR
    for ch, pan in ((0, -0.6), (1, 0.6)):
        w = np.cumsum(M.rng.uniform(-1, 1, n))
        w -= M.smooth(w, 2001)
        w /= np.max(np.abs(w)) or 1
        c.add(0, muffle(w, 28) * (0.55 + 0.45 * np.sin(2 * np.pi * t / (BELL * (2 + ch)) + ch)), gain, pan)
    hiss = muffle(M.rng.uniform(-1, 1, n), 8) * (0.4 + 0.6 * np.sin(2 * np.pi * t / 7.0) ** 2)
    c.add(0, hiss / (np.max(np.abs(hiss)) or 1), gain * 0.45, 0.15)
    for at in (length * 0.28, length * 0.61, length * 0.84):
        d = 0.18
        c.add(at, metal_hit(190 + 20 * at, d), gain * 0.35, -0.5)


def render_intro() -> np.ndarray:
    bells = 6
    length = BELL * bells
    c = Cue(length)
    foundry_bed(c, length, 0.26)
    for b in range(bells):
        c.add(b * BELL, M.bell(M.hz(12), 4.9, 0.55), 0.36, 0.0)
        c.add(b * BELL, M.thud(M.hz(-12), 0.8, 6), 0.16)
        c.add(b * BELL + 0.08, muffle(unrung_bell(3.6), 6), 0.16 + 0.02 * b, 0.4)
    chords = [(0, (0, 3, 7)), (0, (0, 3, 7)), (-4, (0, 4, 7)), (5, (0, 3, 7)), (-4, (0, 4, 7)), (7, (0, 4, 7))]
    for b, (root, tones) in enumerate(chords):
        for k, iv in enumerate(tones):
            c.add(b * BELL, M.tone(M.hz(root + iv + (12 if iv else 0)), BELL + 1.0, M.STRINGS, a=1.4, r=1.4, vib=0.002, vib_hz=0.3 + k * 0.1),
                  0.05, (-0.45, 0.0, 0.45)[k])
    t0 = 3 * BELL
    d = length - t0
    c.add(t0, M.tone(UNRUNG_HZ, d, ((1, 1), (2, .2)), a=2.0, r=0.6, vib=0.004, vib_hz=0.25), 0.06, 0.2)
    return c.buf


def render_approach() -> np.ndarray:
    bells = 5
    length = BELL * bells
    c = Cue(length)
    foundry_bed(c, length, 0.32)
    n = int(length * SR)
    t = np.arange(n) / SR
    hum = np.sin(2 * np.pi * UNRUNG_HZ * t) * np.clip(t / 6, 0, 1)
    c.add(0, muffle(hum, 4), 0.08, 0.2)
    for b in range(bells):
        last = b == bells - 1
        tt = b * BELL + (0.0 if last else 0.3 + 0.16 * b)
        sb = unrung_bell(4.4)
        c.add(tt, sb if last else muffle(sb, 10), 0.48 if last else 0.38, 0.0)
        c.add(b * BELL, muffle(M.bell(M.hz(12), 4.8, 0.6), 40), 0.18, -0.2)
    t0 = (bells - 1) * BELL
    for k, iv in enumerate((7, 14, 19)):
        c.add(t0 + 0.5, M.tone(M.hz(iv), BELL - 0.5, M.BRASS, a=3.2, r=0.3), 0.15, (-0.3, 0.0, 0.3)[k])
    tb = t0 + 4 * BEAT
    for beat, fq in ((0, 70), (2, 70), (3.5, 95), (3.75, 110)):
        c.add(tb + beat * BEAT, M.thud(fq, 0.5, 9), 0.4 + 0.1 * (beat > 3), -0.1)
    return c.buf


def stem_ambience() -> np.ndarray:
    m = M.Mix()
    n = int((M.LOOP + M.TAIL) * SR)
    for ch, pan in ((0, -0.6), (1, 0.6)):
        w = np.cumsum(M.rng.uniform(-1, 1, n))
        w -= M.smooth(w, 2001)
        w /= np.max(np.abs(w)) or 1
        swell = 0.6 + 0.4 * np.sin(2 * np.pi * np.arange(n) / SR / (M.BELL_SECONDS * (2 + ch)) + ch)
        m.add(0, w * swell, 0.55, pan)
    hiss = M.smooth(M.rng.uniform(-1, 1, n), 10)
    hiss *= 0.45 + 0.55 * np.sin(2 * np.pi * np.arange(n) / SR / 18.0) ** 2
    m.add(0, hiss / (np.max(np.abs(hiss)) or 1), 0.28)
    for _ in range(40):
        t = M.rng.uniform(0, M.LOOP)
        m.add(t, metal_hit(M.rng.uniform(160, 280), 0.16), 0.04, M.rng.uniform(-0.8, 0.8))
    return m.looped()


def stem_night() -> np.ndarray:
    m = M.Mix()
    for b in range(M.BELLS + 1):
        t0 = b * M.BELL_SECONDS
        root, tones = M.chord(b)
        for k, iv in enumerate(tones):
            f = M.hz(root + iv + (12 if iv else 0))
            m.add(t0, M.tone(f, M.BELL_SECONDS + 1.0, ((1, 1), (2, .3), (3, .12)), a=1.2, r=1.2, vib=0.002, vib_hz=0.3 + k * 0.1), 0.07, (-0.4, 0.0, 0.4)[k])
        m.add(t0, M.bell(M.hz(root + 24), 4.5, 0.8), 0.2, 0.15)
        for bar in range(2):
            for beat, interval in ((0, 0), (1.5, 7), (2, 0), (3, 12 if bar else 10)):
                m.add(t0 + (bar * 4 + beat) * M.BEAT, M.pluck(M.hz(root + interval), 0.6), 0.14, -0.2)
            m.add(t0 + bar * 4 * M.BEAT, metal_hit(170, 0.14), 0.06, 0.4)
        if b % 2 == 1:
            for k, iv in enumerate(tones[1:]):
                m.add(t0 + 2 * M.BEAT, M.tone(M.hz(root + iv + 12), 5 * M.BEAT, M.BRASS, a=0.6, r=0.8, vib=0.003, vib_hz=4.5), 0.05, (-0.3, 0.3)[k])
    return m.looped()


def stem_boss() -> np.ndarray:
    m = M.Mix()
    for b in range(M.BELLS + 1):
        t0 = b * M.BELL_SECONDS
        root, tones = M.chord(b)
        m.add(t0, M.bell(M.hz(root), 4.0, 0.9, ((0.5, .6), (1, 1), (1.05, .75), (2.2, .4), (3.0, .2))), 0.22)
        for bar in range(2):
            tb = t0 + bar * 4 * M.BEAT
            for beat, f in ((0, 70), (2, 70), (3.5, 95)) + (((3.75, 110),) if bar else ()):
                m.add(tb + beat * M.BEAT, M.thud(f, 0.5, 9), 0.28, -0.1)
            for beat in (0.5, 2.5) if bar == 0 else (0.5, 1.5, 3):
                m.add(tb + beat * M.BEAT, M.tone(M.hz(root + 12), 0.28, M.BRASS, a=0.01, r=0.12), 0.14, 0.25)
        m.add(t0, M.tone(M.hz(root), M.BELL_SECONDS + 0.6, M.BRASS, a=0.5, r=0.6), 0.05)
    return m.looped()


def stem_peal() -> np.ndarray:
    m = M.Mix()
    for b in range(M.BELLS + 1):
        t0 = b * M.BELL_SECONDS
        root, tones = M.chord(b)
        notes = [root + iv + 24 + 12 * o for o in (0, 1) for iv in tones]
        for s in range(32):
            f = M.hz(notes[(s * 2 + (s // 8)) % len(notes)])
            m.add(t0 + s * M.BEAT / 4, M.bell(f, 0.6, 7, ((1, 1), (2.0, .3), (2.76, .25), (5.4, .08))), 0.07 if s % 4 else 0.11, (s % 5) / 2.5 - 0.8)
        for k, iv in enumerate(tones):
            sig = M.tone(M.hz(root + iv + 12), M.BELL_SECONDS + 0.3, M.STRINGS, a=0.15, r=0.3, vib=0.004, vib_hz=6)
            sig *= 0.6 + 0.4 * np.sin(2 * np.pi * (M.BPM / 60 * 4) * M.t_(len(sig) / SR)) ** 2
            m.add(t0, sig, 0.05, (-0.5, 0.0, 0.5)[k])
        m.add(t0, M.bell(M.hz(root + 36), 3.0, 1.4), 0.18, -0.15)
    return m.looped()


def sting_phase() -> np.ndarray:
    m = M.Mix()
    m.add(0, M.bell(M.hz(5), 4.0, 0.9, ((0.5, .6), (1, 1), (1.06, .85), (2.2, .4))), 0.6)
    m.add(0, M.noise(0.3) * np.exp(-M.t_(0.3) * 14), 0.25)
    m.add(0.05, steam_hiss(1.4), 0.3)
    return m.buf[:int(4.0 * SR)]


def sting_defeated() -> np.ndarray:
    m = M.Mix()
    m.add(0, M.bell(M.hz(0), 5.0, 0.6), 0.5)
    for k, iv in enumerate((12, 16, 19, 24)):
        m.add(0.6 + k * 0.15, M.tone(M.hz(iv + 12), 3.8, M.BRASS, a=0.3, r=1.6), 0.1, (k - 1.5) / 2)
        m.add(0.6 + k * 0.15, M.bell(M.hz(iv + 24), 3.0, 1.2), 0.12, (1.5 - k) / 2)
    return m.buf[:int(5.5 * SR)]


def write_music() -> list[str]:
    M.OUT = ROOT / "assets/music/night4"
    for name, buf, peak, fade in (("intro", render_intro(), 0.48, 150), ("approach", render_approach(), 0.78, 150)):
        M.write_ogg(name, buf, peak / max(np.max(np.abs(buf)), 1e-9), fade_ms=fade)
    stems = {"night": stem_night(), "boss": stem_boss(), "peal": stem_peal(), "ambience": stem_ambience()}
    stacked = stems["night"] + stems["boss"] + stems["peal"] + stems["ambience"]
    scale = 0.89 / max(np.max(np.abs(stacked)), 1e-9)
    for name, buf in stems.items():
        M.write_ogg(name, buf, scale)
    for name, buf in (("phase_sting", sting_phase()), ("boss_defeated", sting_defeated())):
        M.write_ogg(name, buf, 0.8 / max(np.max(np.abs(buf)), 1e-9), fade_ms=300)
    return [f"assets/music/night4/{n}.ogg" for n in
            ("intro", "approach", "ambience", "night", "boss", "peal", "phase_sting", "boss_defeated")]


if __name__ == "__main__":
    only = set(sys.argv[sys.argv.index("--only") + 1].split(",")) if "--only" in sys.argv else {"sfx", "windups", "music"}
    done = []
    if "sfx" in only:
        done += write_sfx()
    if "windups" in only:
        done += write_windups()
    if "music" in only:
        done += write_music()
    print(f"{len(done)} Night 4 sounds written")
