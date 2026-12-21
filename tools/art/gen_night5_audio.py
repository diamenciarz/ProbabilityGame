"""Night 5 (the Constant) audio: the Precentor's and the monsters' sounds, the Tuning Weight clang,
the intent wind-ups, the story cues and the combat stems (art guide section 40).

Run: python3 tools/art/gen_night5_audio.py [--only sfx,windups,music]   (needs numpy, and ffmpeg with libvorbis for music)

Synthesised from fixed seeds, so reruns give identical files. 44.1 kHz 16-bit mono WAV:
- assets/sfx/bosses/precentor_*.wav, leviathan_*.wav, assets/sfx/enemies/<monster>_*.wav and
  assets/sfx/props/tuning_weight_clang.wav, peak -3 dBFS.
- assets/sfx/windups/<monster>/<intent>.wav, 2.5 s, from gen_night1_audio.windup with a voice per Night 5
  monster: the body loops every 0.625 s, the last 0.75 s escalates; peak -12 dBFS.
Stereo OGG Vorbis in assets/music/night5/, built from gen_music.py's instruments at 96 BPM in D minor:
- intro.ogg, 30 s (6 Bells); approach.ogg, 25 s (5 Bells).
- looping combat stems: ambience, night, boss, peal (the rising wrong Choir chord under the toll).
- one-shot stings: phase_sting, boss_defeated (the Constant ringing in time and true).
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
rng = np.random.default_rng(5505)
CONSTANT_HZ = 293.66            # the Constant's D4
CHOIR_HZ = 311.0                # the Choir's wrong chord, a flat E-flat against D
FORK_HZ = 293.0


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


def constant_bell(d: float = 3.2, f: float = CONSTANT_HZ, wrong: float = 0.0) -> np.ndarray:
    """The Constant: true D, or pulled off by `wrong` (split partials)."""
    split = 1.0 + 0.012 * wrong
    return partials(f, d, ((0.5, .5), (1, 1), (split, .45 * wrong), (2.0, .4), (2.66, .4), (2.71, .25 * (1 + wrong)), (4.9, .12)), 1.4)


def choir_chord(d: float, rise: float = 0.0) -> np.ndarray:
    t = t_(d)
    freqs = (CHOIR_HZ * (1 + 0.04 * rise), CHOIR_HZ * 1.5 * 0.992, CHOIR_HZ * 1.2)
    sig = sum(np.sin(2 * np.pi * f * t) * (0.7 - 0.15 * k) for k, f in enumerate(freqs))
    return sig * (0.7 + 0.3 * np.sin(2 * np.pi * (0.4 + rise) * t)) * np.minimum(t / 0.2, 1) * np.exp(-t * 0.4)


def fork_hum(d: float, f: float = FORK_HZ) -> np.ndarray:
    t = t_(d)
    return (np.sin(2 * np.pi * f * t) + 0.25 * np.sin(2 * np.pi * f * 6.3 * t) * np.exp(-t * 3)) * (0.85 + 0.15 * np.sin(2 * np.pi * 1.6 * t))


def water(d: float, boil: float = 1.0) -> np.ndarray:
    t = t_(d)
    gurgle = 0.6 + 0.4 * np.sin(2 * np.pi * (4 + 6 * boil * t / d) * t)
    return band(noise(d), 0.008, 0.1 * boil) * gurgle * np.sin(np.pi * t / d) ** 0.5


def bronze_clang(d: float = 1.4) -> np.ndarray:
    """Identical deep bronze/iron clang for hitting either Weight."""
    return mix(d, [(partials(92, d, ((1, 1), (2.15, .55), (3.4, .3), (5.1, .15)), 3.2), 0, 1.0),
                   (thud(70, 0.35, 10), 0, 0.7),
                   (band(noise(0.03), 0.08, 0.6) * env(0.03, 0.0004, 140), 0, 0.5)])


def sounds() -> dict[str, np.ndarray]:
    out: dict[str, np.ndarray] = {}
    out["bosses/precentor_rise"] = mix(2.6, [(constant_bell(2.4, CONSTANT_HZ, 0.6), 0.1, 0.7), (choir_chord(2.2, 0.2), 0.2, 0.35),
                                             (thud(55, 1.6, 2.2), 0.0, 0.8), (water(2.0, 0.8), 0.2, 0.4)])
    out["bosses/precentor_phase2"] = mix(2.2, [(choir_chord(2.0, 0.6), 0, 0.7), (constant_bell(2.0, CONSTANT_HZ, 1.0), 0.05, 0.5),
                                               (water(1.8, 1.4), 0.1, 0.6), (thud(60, 1.0, 4), 0, 0.6)])
    out["bosses/precentor_phase3"] = mix(2.4, [(choir_chord(2.2, 1.0), 0, 0.55), (sweep(180, 90, 1.2) * env(1.2, 0.05, 2), 0, 0.5),
                                               (constant_bell(2.2, CONSTANT_HZ, 1.3), 0.1, 0.45), (water(2.0, 1.6), 0.15, 0.55)])
    out["bosses/precentor_downbeat"] = mix(0.9, [(thud(80, 0.35, 12), 0, 1.0), (constant_bell(0.8, CONSTANT_HZ * 0.5, 0.4), 0.02, 0.45),
                                                 (band(noise(0.04), 0.1, 0.7) * env(0.04, 0.0004, 90), 0, 0.5)])
    out["bosses/precentor_detune"] = mix(1.4, [(fork_hum(1.3), 0, 0.7), (sweep(FORK_HZ, FORK_HZ * 0.94, 1.0) * env(1.0, 0.05, 2), 0.1, 0.4),
                                               (choir_chord(1.2, 0.3), 0.05, 0.25)])
    out["bosses/precentor_choir_chord"] = mix(1.8, [(choir_chord(1.7, 0.8), 0, 0.9), (constant_bell(1.6, CONSTANT_HZ, 1.1), 0.05, 0.35)])
    out["bosses/precentor_defeat"] = mix(3.6, [(choir_chord(1.4, 0.4), 0, 0.35), (sweep(CHOIR_HZ, CHOIR_HZ * 0.5, 1.2) * env(1.2, 0.02, 2.5), 0.1, 0.3),
                                               (thud(50, 1.4, 2.4), 0.2, 0.5), (constant_bell(2.8, CONSTANT_HZ, 0.0), 1.0, 0.7)])
    out["bosses/precentor_approach"] = mix(3.4, [(constant_bell(3.2, CONSTANT_HZ, 1.0), 0.0, 0.7), (choir_chord(3.0, 0.5), 0.15, 0.35),
                                                 (thud(48, 2.4, 1.6), 0.0, 0.75), (water(2.6, 1.2), 0.3, 0.45)])
    out["bosses/leviathan_surge"] = mix(2.4, [(water(2.2, 1.8), 0, 1.0), (thud(40, 1.8, 2.0), 0.1, 0.9),
                                              (sweep(60, 30, 1.6) * env(1.6, 0.1, 1.5), 0.2, 0.5)])
    out["bosses/leviathan_eye_close"] = mix(2.0, [(water(1.8, 0.6), 0, 0.6), (sweep(220, 80, 1.4) * env(1.4, 0.2, 1.8), 0.1, 0.4),
                                                  (constant_bell(1.6), 0.4, 0.25)])
    out["enemies/hush_acolyte_detune"] = mix(1.1, [(fork_hum(1.0), 0, 0.8), (band(noise(0.4), 0.02, 0.15) * env(0.4, 0.1, 6), 0, 0.3)])
    out["enemies/hush_acolyte_call_deep"] = mix(1.3, [(water(1.2, 1.3), 0, 0.8), (sweep(90, 50, 0.8) * env(0.8, 0.05, 3), 0.1, 0.5),
                                                      (choir_chord(1.0, 0.2), 0.15, 0.25)])
    out["enemies/hush_acolyte_surface"] = mix(0.9, [(water(0.8, 1.1), 0, 0.9), (thud(90, 0.3, 12), 0.05, 0.5)])
    out["enemies/leviathan_tendril_slam"] = mix(1.0, [(thud(55, 0.5, 8), 0, 1.0), (water(0.8, 1.6), 0.02, 0.8),
                                                      (band(noise(0.06), 0.04, 0.4) * env(0.06, 0.001, 40), 0, 0.6)])
    out["enemies/leviathan_tendril_sweep"] = mix(1.1, [(water(0.9, 1.4), 0, 0.7), (sweep(140, 50, 0.7) * env(0.7, 0.04, 3), 0.05, 0.6),
                                                       (thud(70, 0.35, 10), 0.55, 0.7)])
    out["enemies/leviathan_tendril_surface"] = mix(1.2, [(water(1.1, 1.5), 0, 1.0), (thud(45, 0.8, 4), 0.1, 0.7)])
    out["props/tuning_weight_clang"] = bronze_clang(1.4)
    return out


def save(rel: str, buf: np.ndarray, peak_db: float, fade: bool = True) -> None:
    buf = buf / (np.max(np.abs(buf)) or 1) * 10 ** (peak_db / 20)
    if fade:
        n = min(int(0.015 * SR), len(buf) // 4)
        buf[-n:] *= np.linspace(1, 0, n)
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
        save(f"assets/sfx/{name}.wav", buf, PEAK_DB)
        names.append(name)
    return names


VOICES = {
    "hush_acolyte": {"f0": 196.0, "partials": [(1, 1), (2, .35), (3, .15)], "noise": (400, 1800, .35),
                     "desc": "a silent singer: a thin hummed tone with almost no breath"},
    "leviathan_tendril": {"f0": 55.0, "partials": [(1, 1), (2, .4), (3.1, .2)], "noise": (40, 280, .7), "fm": (3, .08),
                          "desc": "deep canal surge: a wet sub tone under boiling water"},
    "precentor": {"f0": 98.0, "partials": [(1, 1), (2, .6), (2.66, .4), (3, .3), (4.9, .15)], "noise": (80, 500, .25),
                  "fm": (2, .02), "desc": "the Precentor's ruined voice under the Constant's D"},
}
WINDUPS = [
    ("hush_acolyte", "detune", "expose", 0), ("hush_acolyte", "call_the_deep", "burst", 0),
    ("leviathan_tendril", "tendril_slam", "heavy", 0), ("leviathan_tendril", "tendril_sweep", "strike", 0),
    ("precentor", "precentor_downbeat", "heavy", 0), ("precentor", "precentor_detune", "expose", 0),
    ("precentor", "precentor_choir_chord", "burst", 0),
]


def write_windups() -> list[str]:
    A.VOICES.update(VOICES)
    A.EXTRAS.update({"precentor_choir_chord": {"pings": [(0.0, .4), (0.5, .3)]},
                     "call_the_deep": {"pings": [(0.0, .35), (0.5, .25)]},
                     "tendril_slam": {"strikes": [(0.0, 1.0)], "wash": True}})
    names = []
    for monster, intent, kind, variant in WINDUPS:
        rel = f"{A.WINDUP_DIR}/{monster}/{intent}.wav"
        A.save(rel, A.windup(monster, intent, kind, variant), A.WINDUP_PEAK_DB)
        names.append(rel)
    return names


# ------------------------------------------------------------------ music cues

BELL = M.BELL_SECONDS
BEAT = M.BEAT
LOOP_BELLS = 20
LOOP = BELL * LOOP_BELLS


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


def tower_bed(c: Cue, length: float, gain: float, boil: float = 1.0) -> None:
    n = int(length * SR)
    t = np.arange(n) / SR
    for ch, pan in ((0, -0.6), (1, 0.6)):
        w = np.cumsum(M.rng.uniform(-1, 1, n))
        w -= M.smooth(w, 2001)
        w /= np.max(np.abs(w)) or 1
        c.add(0, muffle(w, 28) * (0.55 + 0.45 * np.sin(2 * np.pi * t / (BELL * (2 + ch) / boil) + ch)), gain, pan)


def render_intro() -> np.ndarray:
    bells = 6
    length = BELL * bells
    c = Cue(length)
    tower_bed(c, length, 0.28, 1.1)
    for b in range(bells):
        wrong = 0.3 + 0.15 * b
        late = 0.12 + 0.06 * b
        c.add(b * BELL + late, muffle(constant_bell(4.2, CONSTANT_HZ, wrong), 4), 0.34, 0.0)
        c.add(b * BELL, M.thud(M.hz(-12), 0.8, 6), 0.12)
    chords = [(0, (0, 3, 7)), (0, (0, 3, 7)), (-4, (0, 4, 7)), (5, (0, 3, 7)), (-4, (0, 4, 7)), (7, (0, 4, 7))]
    for b, (root, tones) in enumerate(chords):
        for k, iv in enumerate(tones):
            c.add(b * BELL, M.tone(M.hz(root + iv + (12 if iv else 0)), BELL + 1.0, M.STRINGS, a=1.4, r=1.4, vib=0.002, vib_hz=0.3 + k * 0.1),
                  0.05, (-0.45, 0.0, 0.45)[k])
    t0 = 3 * BELL
    c.add(t0, choir_chord(length - t0, 0.5), 0.06, -0.25)
    return c.buf


def render_approach() -> np.ndarray:
    bells = 5
    length = BELL * bells
    c = Cue(length)
    tower_bed(c, length, 0.34, 1.3)
    n = int(length * SR)
    t = np.arange(n) / SR
    hum = choir_chord(length, 0.4)[:n] * np.clip(t / 6, 0, 1)
    c.add(0, muffle(hum, 4), 0.08, 0.2)
    for b in range(bells):
        last = b == bells - 1
        tt = b * BELL + (0.0 if last else 0.28 + 0.16 * b)
        sb = constant_bell(4.6, CONSTANT_HZ, 0.4 if last else 1.1)
        c.add(tt, sb if last else muffle(sb, 10), 0.5 if last else 0.4, 0.0)
    t0 = (bells - 1) * BELL
    for k, iv in enumerate((7, 14, 19)):
        c.add(t0 + 0.5, M.tone(M.hz(iv), BELL - 0.5, M.BRASS, a=3.2, r=0.3), 0.15, (-0.3, 0.0, 0.3)[k])
    tb = t0 + 4 * BEAT
    for beat, fq in ((0, 70), (2, 70), (3.5, 95), (3.75, 110)):
        c.add(tb + beat * BEAT, M.thud(fq, 0.5, 9), 0.4 + 0.1 * (beat > 3), -0.1)
    return c.buf


def fold_loop(buf: np.ndarray) -> np.ndarray:
    n = int(LOOP * SR)
    if len(buf) <= n:
        out = np.zeros((n, 2))
        out[:len(buf)] = buf
        return out
    out = buf[:n].copy()
    tail = buf[n:]
    out[:len(tail)] += tail
    return out


def render_stem(kind: str) -> np.ndarray:
    extra = 6.0
    c = Cue(LOOP + extra)
    if kind == "ambience":
        tower_bed(c, LOOP + extra, 0.45, 1.2)
    elif kind == "night":
        tower_bed(c, LOOP + extra, 0.18, 1.0)
        chords = [(0, (0, 3, 7)), (-4, (0, 4, 7)), (5, (0, 3, 7)), (7, (0, 4, 7))]
        for b in range(LOOP_BELLS + 1):
            c.add(b * BELL, M.bell(M.hz(12), 4.6, 0.5), 0.22, 0.0)
            root, tones = chords[b % 4]
            for k, iv in enumerate(tones):
                c.add(b * BELL, M.tone(M.hz(root + iv), BELL + 0.8, M.STRINGS, a=0.8, r=1.0), 0.045, (-0.4, 0, 0.4)[k])
            c.add(b * BELL + BEAT * 2, M.tone(M.hz(root - 12), BEAT * 1.6, M.BRASS, a=0.02, r=0.4), 0.06, 0.1)
    elif kind == "boss":
        for b in range(LOOP_BELLS + 1):
            c.add(b * BELL, constant_bell(4.4, CONSTANT_HZ, 0.9), 0.2, 0.0)
            c.add(b * BELL, M.thud(68, 0.45, 8), 0.18, -0.15)
            c.add(b * BELL + BEAT * 4, M.thud(90, 0.35, 10), 0.12, 0.2)
            c.add(b * BELL + 0.2, choir_chord(BELL, 0.4), 0.05, 0.3)
    elif kind == "peal":
        for b in range(LOOP_BELLS + 1):
            rise = 0.3 + 0.7 * ((b % 4) / 3)
            c.add(b * BELL, choir_chord(BELL + 0.4, rise), 0.12 + 0.04 * rise, 0.0)
            c.add(b * BELL, constant_bell(3.8, CONSTANT_HZ, 1.2), 0.16, -0.1)
            for k in range(4):
                c.add(b * BELL + k * BEAT, M.bell(M.hz(17 + (0, 3, 6, 10)[k]), 0.7, 4), 0.08, (k % 3) / 1.5 - 0.6)
    return fold_loop(c.buf)


def render_phase_sting() -> np.ndarray:
    c = Cue(4.0)
    c.add(0, choir_chord(3.2, 1.0), 0.35, 0.0)
    c.add(0.05, constant_bell(3.4, CONSTANT_HZ, 1.2), 0.4, 0.0)
    c.add(0, water(2.4, 1.6), 0.3, 0.2)
    c.add(0.1, M.thud(55, 1.2, 3), 0.35)
    return c.buf


def render_boss_defeated() -> np.ndarray:
    """The Constant ringing in time and true: the fullest, warmest bell chord in the game."""
    c = Cue(6.5)
    c.add(0, M.bell(M.hz(0), 5.8, 0.55), 0.45, 0.0)
    c.add(0.02, constant_bell(6.0, CONSTANT_HZ, 0.0), 0.55, 0.0)
    for k, iv in enumerate((12, 16, 19, 24, 28)):  # D major, stacked warm
        c.add(0.35 + k * 0.12, M.tone(M.hz(iv + 12), 5.0, M.BRASS, a=0.25, r=2.0), 0.12, (k - 2) / 3)
        c.add(0.35 + k * 0.12, M.bell(M.hz(iv + 24), 4.2, 1.0), 0.14, (2 - k) / 3)
        c.add(0.5 + k * 0.1, M.tone(M.hz(iv), 4.6, M.STRINGS, a=0.4, r=1.8), 0.08, (k - 2) / 4)
    c.add(0.2, M.bell(M.hz(12), 5.5, 0.7), 0.3, 0.15)
    return c.buf


MUSIC_PEAK = {
    "intro": (render_intro, 0.48, 150, False),
    "approach": (render_approach, 0.78, 150, False),
    "ambience": (lambda: render_stem("ambience"), 0.55, 0, True),
    "night": (lambda: render_stem("night"), 0.62, 0, True),
    "boss": (lambda: render_stem("boss"), 0.62, 0, True),
    "peal": (lambda: render_stem("peal"), 0.62, 0, True),
    "phase_sting": (render_phase_sting, 0.8, 80, False),
    "boss_defeated": (render_boss_defeated, 0.85, 200, False),
}


def write_music() -> list[str]:
    M.OUT = ROOT / "assets/music/night5"
    names = []
    for name, (fn, peak, fade, _loop) in MUSIC_PEAK.items():
        buf = fn()
        M.write_ogg(name, buf, peak / max(np.max(np.abs(buf)), 1e-9), fade_ms=fade)
        names.append(f"assets/music/night5/{name}.ogg")
    return names


LOOPING_MUSIC = ["ambience", "night", "boss", "peal"]


if __name__ == "__main__":
    only = set(sys.argv[sys.argv.index("--only") + 1].split(",")) if "--only" in sys.argv else {"sfx", "windups", "music"}
    done = []
    if "sfx" in only:
        done += write_sfx()
    if "windups" in only:
        done += write_windups()
    if "music" in only:
        done += write_music()
    print(f"{len(done)} Night 5 sounds written")
