"""Night 3 (the Chancery Cut) audio: the Auditor's and the monsters' sounds, the intent wind-ups and the story cues
(art guide section 39).

Run: python3 tools/art/gen_night3_audio.py [--only sfx,windups,music]   (needs numpy, and ffmpeg with libvorbis for music)

Synthesised from fixed seeds, so reruns give identical files. 44.1 kHz 16-bit mono WAV:
- assets/sfx/bosses/auditor_*.wav and assets/sfx/enemies/<monster>_*.wav, peak -3 dBFS.
- assets/sfx/windups/<monster>/<intent>.wav, 2.5 s, from gen_night1_audio.windup with a voice per Night 3
  monster: the body loops every beat, the last 0.75 s escalates; peak -12 dBFS.
Stereo OGG Vorbis in assets/music/night3/, built from gen_music.py's instruments at 96 BPM in D minor:
- intro.ogg, 30 s (6 Bells): the Constant on each Bell, the Closing Bell striking at the wrong hour, clerks'
  pens and the canal under the counting-houses.
- approach.ogg, 25 s (5 Bells): the Closing Bell heard from the trading floor, over ledger-paper rustle;
  the last Bell lands on the beat and ends on A, like Night 1 and Night 2.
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
rng = np.random.default_rng(3903)
CLOSING_HZ = 277.0             # the Closing Bell: a little under the Constant's D, a civic C-sharp
PEN_HZ = 880.0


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


def paper(d: float) -> np.ndarray:
    return band(noise(d), 0.08, 0.45) * env(d, 0.01, 6)


def tape_snap() -> np.ndarray:
    return mix(0.45, [(band(noise(0.04), 0.1, 0.8) * env(0.04, 0.0004, 90), 0, 1.0),
                      (sweep(420, 180, 0.18) * env(0.18, 0.002, 14), 0.02, 0.7),
                      (thud(140, 0.2, 16), 0.03, 0.5)])


def closing_bell(d: float = 3.0, f: float = CLOSING_HZ) -> np.ndarray:
    return partials(f, d, ((0.5, .4), (1, 1), (2.0, .45), (2.76, .4), (5.4, .18)), 1.5)


def sounds() -> dict[str, np.ndarray]:
    out: dict[str, np.ndarray] = {}
    out["bosses/auditor_rise"] = mix(2.6, [(thud(48, 1.8, 2.0), 0, 1.0), (paper(1.4), 0.1, 0.5),
                                           (closing_bell(2.2), 0.5, 0.45), (band(noise(1.6), 0.02, 0.2) * env(1.6, 0.2, 2), 0, 0.4)])
    out["bosses/auditor_phase2"] = mix(2.2, [(closing_bell(2.0, CLOSING_HZ * 0.97), 0, 0.85),
                                             (thud(70, 0.8, 5), 0, 0.8), (band(noise(0.12), 0.05, 0.5) * env(0.12, 0.001, 30), 0, 0.7),
                                             (paper(1.2), 0.15, 0.4)])
    out["bosses/auditor_closing_bell"] = mix(3.2, [(closing_bell(3.0), 0, 1.0), (closing_bell(2.6, CLOSING_HZ * 1.01), 0.08, 0.4)])
    out["bosses/auditor_cosign"] = mix(1.1, [(paper(0.5), 0, 0.7), (tape_snap(), 0.15, 0.8),
                                             (partials(PEN_HZ, 0.3, ((1, 1), (2, .3)), 12), 0.05, 0.25)])
    out["bosses/auditor_tape_snap"] = tape_snap()
    out["bosses/auditor_ledger_row"] = mix(1.0, [(paper(0.6), 0, 0.8),
                                                 (sweep(200, 90, 0.4) * env(0.4, 0.01, 6), 0.05, 0.5),
                                                 (thud(90, 0.3, 12), 0.35, 0.6)])
    out["bosses/auditor_defeat"] = mix(4.0, [(closing_bell(3.6), 0, 0.7), (paper(2.0), 0.2, 0.5),
                                             (thud(55, 1.8, 2.2), 0.05, 0.8),
                                             (M.bell(M.hz(12), 3.0, 1.0)[:int(3.0 * SR)], 1.1, 0.35)])
    out["bosses/auditor_approach"] = mix(3.4, [(closing_bell(3.2), 0, 0.8), (closing_bell(3.0), 0.45, 0.45),
                                               (paper(2.4), 0.2, 0.4), (thud(50, 2.2, 1.6), 0, 0.7)])
    out["enemies/witness_tape_snap"] = tape_snap()
    out["enemies/witness_blot"] = mix(0.7, [(band(noise(0.08), 0.04, 0.35) * env(0.08, 0.001, 40), 0, 0.9),
                                            (thud(100, 0.25, 14), 0.02, 0.6), (paper(0.4), 0.05, 0.4)])
    out["enemies/witness_surface"] = mix(1.2, [(band(noise(0.8), 0.01, 0.12) * env(0.8, 0.15, 3), 0, 0.8),
                                               (paper(0.6), 0.2, 0.4), (thud(80, 0.4, 8), 0.1, 0.5)])
    out["enemies/repossessor_foreclose"] = mix(1.2, [(thud(60, 0.5, 8), 0, 1.0),
                                                     (partials(220, 0.6, ((1, 1), (2.4, .4)), 8), 0.05, 0.4),
                                                     (band(noise(0.08), 0.08, 0.5) * env(0.08, 0.001, 40), 0.4, 0.7)])
    out["enemies/repossessor_swing"] = mix(0.8, [(band(noise(0.35), 0.04, 0.3) * np.sin(np.pi * t_(0.35) / 0.35) ** 2, 0, 0.8),
                                                 (sweep(180, 80, 0.3) * env(0.3, 0.02, 8), 0, 0.5),
                                                 (thud(90, 0.25, 14), 0.32, 0.7)])
    out["enemies/repossessor_surface"] = mix(1.3, [(thud(55, 0.6, 6), 0, 0.8),
                                                   (band(noise(0.9), 0.01, 0.1) * env(0.9, 0.2, 2.5), 0, 0.7)])
    out["enemies/galley_press_roll"] = mix(0.9, [(band(noise(0.7), 0.02, 0.15) * env(0.7, 0.05, 3), 0, 0.8),
                                                 (partials(90, 0.7, ((1, 1), (2, .4)), 4), 0, 0.35),
                                                 (thud(70, 0.2, 12), 0.15, 0.4), (thud(70, 0.2, 12), 0.45, 0.4)])
    out["enemies/galley_press_type_line"] = mix(1.1, [(band(noise(0.8), 0.03, 0.2) * env(0.8, 0.04, 2.5), 0, 0.7)]
                                                + [(thud(120, 0.08, 30), 0.08 * k, 0.35) for k in range(8)])
    out["enemies/galley_press_surface"] = mix(1.4, [(thud(40, 0.8, 4), 0, 1.0),
                                                    (band(noise(1.0), 0.01, 0.08) * env(1.0, 0.2, 2), 0, 0.6),
                                                    (partials(70, 0.8, ((1, 1), (2.1, .3)), 3), 0.1, 0.3)])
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
    "witness_clerk": {"f0": 174.0, "partials": [(k, (1 / k) * (1 + 1.2 * np.exp(-((k * 174 - 700) / 260) ** 2))) for k in range(1, 8)],
                      "noise": (400, 1800, .35), "desc": "a junior clerk's thin voice over paper rustle"},
    "repossessor": {"f0": 98.0, "partials": [(1, 1), (2, .55), (3, .3), (4.2, .15)], "noise": (80, 400, .4),
                    "desc": "a bailiff's low grunt and brass-button clack"},
    "galley_press": {"f0": 62.0, "partials": [(1, 1), (2.05, .5), (3.1, .25)], "noise": (60, 500, .7), "am": (8, .4),
                     "desc": "cast-iron rollers: a mechanical rumble"},
    "auditor": {"f0": 69.3, "partials": [(1, 1), (2, .7), (2.76, .45), (4.0, .25), (5.4, .12)], "noise": (70, 420, .28),
                "fm": (2, .012), "desc": "the Closing Bell in the ribcage: civic C-sharp bell hum"},
}
WINDUPS = [
    ("auditor", "auditor_ledger_row", "strike", 0),
    ("auditor", "auditor_cosign", "pull", 0),
    ("auditor", "auditor_closing_bell", "heavy", 0),
    ("witness_clerk", "witness_tape_line", "strike", 0),
    ("witness_clerk", "witness_blot", "burst", 0),
    ("repossessor", "repossessor_foreclose", "heavy", 0),
    ("repossessor", "repossessor_swing", "strike", 0),
    ("galley_press", "galley_press_type_line", "push", 0),
]


def write_windups() -> list[str]:
    A.VOICES.update(VOICES)
    A.EXTRAS.update({"auditor_closing_bell": {"strikes": [(0.0, 1.0)], "wash": True},
                     "auditor_cosign": {"pings": [(0.0, .4), (0.5, .3)]},
                     "galley_press_type_line": {"strikes": [(0.0, .5), (0.5, .4)]}})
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


def chancery_bed(c: Cue, length: float, gain: float) -> None:
    n = int(length * SR)
    t = np.arange(n) / SR
    for ch, pan in ((0, -0.55), (1, 0.55)):
        w = np.cumsum(M.rng.uniform(-1, 1, n))
        w -= M.smooth(w, 2001)
        w /= np.max(np.abs(w)) or 1
        c.add(0, muffle(w, 28) * (0.55 + 0.35 * np.sin(2 * np.pi * t / (BELL * (2 + ch)) + ch)), gain, pan)
    rustle = np.zeros(n)
    for _ in range(int(length * 5)):
        i = int(M.rng.uniform(0, n - 3000))
        k = int(0.08 * SR)
        rustle[i:i + k] += M.rng.uniform(-1, 1, k) * np.hanning(k) * M.rng.uniform(0.15, 0.6)
    c.add(0, muffle(rustle, 4), gain * 0.7, 0.15)


def render_intro() -> np.ndarray:
    bells = 6
    length = BELL * bells
    c = Cue(length)
    chancery_bed(c, length, 0.24)
    for b in range(bells):
        c.add(b * BELL, M.bell(M.hz(12), 4.9, 0.55), 0.36, 0.0)
        c.add(b * BELL, M.thud(M.hz(-12), 0.8, 6), 0.14)
        # the Closing Bell, at the wrong hour: late and a little under the Constant
        late = 0.22 + 0.04 * b
        c.add(b * BELL + late, muffle(closing_bell(4.0), 3), 0.18 + 0.03 * b, 0.4)
    chords = [(0, (0, 3, 7)), (0, (0, 3, 7)), (-2, (0, 3, 7)), (5, (0, 3, 7)), (-2, (0, 4, 7)), (7, (0, 4, 7))]
    for b, (root, tones) in enumerate(chords):
        for k, iv in enumerate(tones):
            c.add(b * BELL, M.tone(M.hz(root + iv + (12 if iv else 0)), BELL + 1.0, M.STRINGS, a=1.4, r=1.4, vib=0.002, vib_hz=0.3 + k * 0.1),
                  0.05, (-0.45, 0.0, 0.45)[k])
    return c.buf


def render_approach() -> np.ndarray:
    bells = 5
    length = BELL * bells
    c = Cue(length)
    chancery_bed(c, length, 0.3)
    for b in range(bells):
        last = b == bells - 1
        tt = b * BELL + (0.0 if last else 0.3 + 0.16 * b)
        sb = closing_bell(4.6)
        c.add(tt, sb if last else muffle(sb, 10), 0.5 if last else 0.4, 0.0)
        c.add(b * BELL, muffle(M.bell(M.hz(12), 4.8, 0.6), 40), 0.16, -0.2)
    t0 = (bells - 1) * BELL
    for k, iv in enumerate((7, 14, 19)):
        c.add(t0 + 0.5, M.tone(M.hz(iv), BELL - 0.5, M.BRASS, a=3.2, r=0.3), 0.15, (-0.3, 0.0, 0.3)[k])
    tb = t0 + 4 * BEAT
    for beat, fq in ((0, 70), (2, 70), (3.5, 95), (3.75, 110)):
        c.add(tb + beat * BEAT, M.thud(fq, 0.5, 9), 0.4 + 0.1 * (beat > 3), -0.1)
    return c.buf


def write_music() -> list[str]:
    M.OUT = ROOT / "assets/music/night3"
    for name, buf, peak in (("intro", render_intro(), 0.48), ("approach", render_approach(), 0.78)):
        M.write_ogg(name, buf, peak / max(np.max(np.abs(buf)), 1e-9), fade_ms=150)
    return ["assets/music/night3/intro.ogg", "assets/music/night3/approach.ogg"]


if __name__ == "__main__":
    only = set(sys.argv[sys.argv.index("--only") + 1].split(",")) if "--only" in sys.argv else {"sfx", "windups", "music"}
    done = []
    if "sfx" in only:
        done += write_sfx()
    if "windups" in only:
        done += write_windups()
    if "music" in only:
        done += write_music()
    print(f"{len(done)} Night 3 sounds written")
