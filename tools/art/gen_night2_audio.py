"""Night 2 (the Brewery Wharves) audio: the Vat-Mother's and the monsters' sounds, the Rolling Keg's projectile
sounds, the intent wind-ups, the story cues and the combat stems (art guide section 38).

Run: python3 tools/art/gen_night2_audio.py [--only sfx,windups,music]   (needs numpy, and ffmpeg with libvorbis for music)

Synthesised from fixed seeds, so reruns give identical files. 44.1 kHz 16-bit mono WAV:
- assets/sfx/bosses/vat_mother_*.wav, assets/sfx/bosses/vat_ladle_sweep.wav and
  assets/sfx/enemies/<monster>_*.wav, peak -3 dBFS.
- assets/sfx/projectiles/rolling_keg_{launch,hit,wall,fizzle}.wav, each under 0.4 s, peak -3 dBFS
  (gen_projectiles conventions, so AssetLookup.projectile_sound works for the keg).
- assets/sfx/windups/<monster>/<intent>.wav, 2.5 s, from gen_night1_audio.windup with a voice per Night 2
  monster: the body loops every 0.625 s, the last 0.75 s escalates; peak -12 dBFS.
Stereo OGG Vorbis in assets/music/night2/, built from gen_music.py's instruments at 96 BPM in D minor:
- intro.ogg, 30 s (6 Bells): the Constant's toll, and the brewery's shift bell striking a little off the
  beat and a little flat, the two rubbing against each other; vat bubbling, a crane creak, the Choir's hum.
- approach.ogg, 25 s (5 Bells): the shift bell from inside the vat, later each Bell, over the fork's
  humming fifth; the last Bell lands on the beat and ends on A on the Bell grid, like Night 1's approach.
- ambience, night, boss, peal: four looping combat stems of 100 s (20 Bells), same length and tempo as
  Night 1, so NightMusic can fade layers on a Bell downbeat. One shared gain keeps the stacked mix
  under 0 dBFS.
- phase_sting.ogg (4 s): Vat-Mother Boiling Over. boss_defeated.ogg (5.5 s): the shift bell settling.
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
rng = np.random.default_rng(2802)
SHIFT_BELL_HZ = 311.0           # the dented shift bell: a flat E-flat against the Constant's D
FORK_HZ = 293.0                 # the Choir's fork, a hair flat of the Constant's D4: it beats against it


# ------------------------------------------------------------------ building blocks

def t_(d: float) -> np.ndarray:
    return np.arange(int(d * SR)) / SR


def env(d: float, a: float, dec: float) -> np.ndarray:
    t = t_(d)
    return np.minimum(t / max(a, 1e-4), 1.0) * np.exp(-t * dec)


def noise(d: float) -> np.ndarray:
    return rng.uniform(-1, 1, int(d * SR))


def lowpass(x: np.ndarray, a: float) -> np.ndarray:
    """One-pole low-pass; a is the coefficient (0..1, smaller is darker)."""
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


def wood_knock(f0: float, d: float = 0.18) -> np.ndarray:
    """A hollow oak knock: two damped modes and a click."""
    return mix(d, [(partials(f0, d, ((1, 1), (2.3, .5), (3.9, .2)), 22), 0, 1.0),
                   (band(noise(0.02), 0.08, 0.5) * env(0.02, 0.0005, 160), 0, 0.6)])


def slosh(d: float, wet: float = 1.0) -> np.ndarray:
    """Beer sloshing: low band noise with a gurgling amplitude wobble."""
    t = t_(d)
    gurgle = 0.6 + 0.4 * np.sin(2 * np.pi * (6 + 5 * t / d) * t + 3 * np.sin(2 * np.pi * 2.3 * t))
    return band(noise(d), 0.01, 0.12 * wet) * gurgle * np.sin(np.pi * t / d) ** 0.6


def bubbles(d: float, rate: float) -> np.ndarray:
    """Pops of rising pitch, like froth bursting."""
    out = np.zeros(int(d * SR))
    for _ in range(int(rate * d)):
        i = int(rng.uniform(0, len(out) - 3000))
        f0 = rng.uniform(500, 1400)
        n = int(rng.uniform(0.015, 0.04) * SR)
        tt = np.arange(n) / SR
        out[i:i + n] += np.sin(2 * np.pi * np.cumsum(f0 * (1 + 3 * tt / (n / SR))) / SR) * np.exp(-tt * 90) * rng.uniform(0.3, 1)
    return out


def shift_bell(d: float = 3.0, f: float = SHIFT_BELL_HZ) -> np.ndarray:
    """The dented shift bell: bright, a little out of true (split partials)."""
    return partials(f, d, ((0.5, .45), (1, 1), (1.012, .6), (2.0, .4), (2.66, .45), (2.71, .3), (4.9, .15)), 1.6)


def fork_hum(d: float, f: float = FORK_HZ) -> np.ndarray:
    t = t_(d)
    return (np.sin(2 * np.pi * f * t) + 0.25 * np.sin(2 * np.pi * f * 6.3 * t) * np.exp(-t * 3)) * (0.85 + 0.15 * np.sin(2 * np.pi * 1.6 * t))


def burst(big: float = 1.0) -> np.ndarray:
    """A keg bursting: staves cracking, a hoop ringing, beer and froth sloshing out."""
    return mix(0.9, [(band(noise(0.06), 0.05, 0.6) * env(0.06, 0.0005, 70), 0, 1.0),
                     (thud(90 * big, 0.3, 12), 0, 0.9),
                     (wood_knock(240), 0.01, 0.6), (wood_knock(330), 0.05, 0.45), (wood_knock(200), 0.09, 0.35),
                     (partials(560, 0.6, ((1, 1), (2.4, .5), (3.8, .3)), 9), 0.02, 0.25),
                     (slosh(0.7), 0.06, 0.9), (bubbles(0.6, 40), 0.2, 0.25)])


# ------------------------------------------------------------------ sounds

def sounds() -> dict[str, np.ndarray]:
    out: dict[str, np.ndarray] = {}
    beat = M.BEAT
    # The Vat-Mother
    out["bosses/vat_mother_shift_bell"] = mix(3.2, [(shift_bell(3.0), 0.0, 1.0), (fork_hum(3.0), 0.0, 0.18), (slosh(1.2), 0.05, 0.35)])
    n = int(round(4 * beat * SR))                            # the fork's hum, 2.5 s, exactly 4 beats: loops seamlessly
    tt = np.arange(n) / SR
    cyc = round(FORK_HZ * n / SR) * SR / n
    out["bosses/vat_mother_fork_hum"] = (np.sin(2 * np.pi * cyc * tt) + 0.5 * np.sin(2 * np.pi * cyc * 1.5 * tt)
                                         ) * (0.8 + 0.2 * np.sin(2 * np.pi * 4 * tt / (n / SR)))
    n = int(round(2 * beat * SR))                            # the keg rolling, 1.25 s loop: knocks of the staves on the planks
    roll = np.zeros(n)
    rumble = np.tile(band(rng.uniform(-1, 1, n // 4 + 1), 0.004, 0.05), 5)[:n]
    roll += rumble * (0.7 + 0.3 * np.sin(2 * np.pi * 8 * np.arange(n) / n))
    for k in range(8):
        i = int(k * n / 8)
        kn = wood_knock(150 + 20 * (k % 3), 0.12)
        m = min(len(kn), n - i)
        roll[i:i + m] += kn[:m] * 0.5
        roll[:len(kn) - m] += kn[m:] * 0.5                 # wrap the tail round so the loop is seamless
    out["bosses/vat_mother_keg_roll"] = roll
    out["bosses/vat_mother_keg_reverse"] = mix(0.7, [(band(noise(0.03), 0.1, 0.8) * env(0.03, 0.0003, 200), 0, 1.0),
                                                       (wood_knock(260, 0.3), 0, 1.0), (thud(130, 0.25, 16), 0, 0.8),
                                                       (partials(880, 0.6, ((1, 1), (2.76, .5), (5.4, .25)), 7), 0.01, 0.55),   # the brass hoop
                                                       (sweep(300, 900, 0.18) * env(0.18, 0.01, 12), 0.04, 0.3)])                 # the keg spinning back
    out["bosses/vat_mother_keg_burst"] = burst(1.0)
    out["bosses/vat_mother_rise"] = mix(2.6, [(slosh(2.4, 1.3), 0, 1.0), (bubbles(2.4, 30), 0, 0.4), (thud(55, 1.6, 2.2), 0.2, 0.9),
                                              (shift_bell(2.0), 0.6, 0.45)])
    out["bosses/vat_mother_phase2"] = mix(2.0, [(shift_bell(1.8, SHIFT_BELL_HZ * 0.97), 0, 0.8), (wood_knock(180, 0.3), 0, 0.9),
                                                (partials(420, 0.9, ((1, 1), (1.5, .6)), 6) * (1 + 0.3 * np.sin(2 * np.pi * 30 * t_(0.9))), 0.05, 0.4),  # a hoop springing
                                                (slosh(1.4), 0.1, 0.7)])
    out["bosses/vat_mother_phase3"] = mix(2.4, [(shift_bell(2.2, SHIFT_BELL_HZ * 0.94), 0, 0.8), (band(noise(0.08), 0.05, 0.6) * env(0.08, 0.001, 40), 0, 0.8),
                                                (thud(70, 1.0, 4), 0, 0.8), (slosh(2.0, 1.4), 0.1, 0.9)])
    out["bosses/vat_mother_approach"] = mix(3.4, [(shift_bell(3.2), 0.0, 0.8), (shift_bell(3.0), 0.42, 0.5), (fork_hum(3.2), 0.1, 0.25),
                                                  (thud(50, 2.4, 1.6), 0.0, 0.8), (slosh(2.6), 0.3, 0.5)])
    out["bosses/vat_mother_defeat"] = mix(4.2, [(shift_bell(4.0), 0.0, 0.8), (sweep(FORK_HZ, FORK_HZ * 0.5, 1.4) * env(1.4, 0.01, 2.5), 0.1, 0.4),   # the fork winding down
                                                (slosh(3.0), 0.2, 0.8), (bubbles(3.0, 24), 0.4, 0.3), (thud(60, 2.0, 2.0), 0.05, 0.8),
                                                (M.bell(M.hz(12), 3.0, 1.0)[:int(3.0 * SR)], 1.2, 0.35)])   # and then the Constant, clean
    # Monsters
    out["enemies/drayman_cask_lob"] = mix(0.8, [(band(noise(0.25), 0.02, 0.25) * env(0.25, 0.08, 8), 0, 0.8),          # the grunt and heave
                                                (sweep(160, 110, 0.25) * env(0.25, 0.03, 9), 0, 0.5),
                                                (band(noise(0.5), 0.05, 0.3) * np.sin(np.pi * t_(0.5) / 0.5) ** 2, 0.2, 0.5)])   # whoosh up the arc
    out["enemies/drayman_cask_land"] = mix(0.7, [(thud(110, 0.3, 14), 0, 1.0), (wood_knock(220), 0, 0.8), (slosh(0.5), 0.03, 0.6)])
    out["enemies/hop_bine_pull"] = mix(0.9, [(band(noise(0.5), 0.05, 0.4) * env(0.5, 0.25, 4), 0, 0.7),              # leaves rustling as the vine tightens
                                             (sweep(380, 140, 0.6) * env(0.6, 0.02, 4) * (1 + 0.5 * np.sin(2 * np.pi * 40 * t_(0.6))), 0.1, 0.6),  # creaking stretch
                                             (band(noise(0.05), 0.1, 0.7) * env(0.05, 0.0005, 80), 0.62, 0.9), (thud(140, 0.2, 18), 0.62, 0.6)])   # the snap in
    out["enemies/head_of_froth_split"] = mix(0.9, [(band(noise(0.06), 0.03, 0.4) * env(0.06, 0.001, 50), 0, 0.9), (slosh(0.6, 1.5), 0, 1.0),
                                                   (sweep(500, 1300, 0.2) * env(0.2, 0.005, 10), 0.04, 0.35), (sweep(520, 1400, 0.2) * env(0.2, 0.005, 10), 0.1, 0.3),
                                                   (bubbles(0.7, 60), 0.05, 0.5)])
    out["enemies/head_of_froth_slosh"] = mix(0.6, [(slosh(0.5), 0, 1.0), (bubbles(0.5, 30), 0.05, 0.4), (thud(120, 0.2, 18), 0.02, 0.4)])
    # Rolling Keg projectile sounds (under 0.4 s each)
    out["projectiles/rolling_keg_launch"] = mix(0.38, [(wood_knock(170, 0.2), 0, 0.9), (wood_knock(200, 0.2), 0.11, 0.7), (wood_knock(185, 0.2), 0.22, 0.6),
                                                       (band(noise(0.36), 0.004, 0.05) * env(0.36, 0.02, 4), 0, 0.8)])
    out["projectiles/rolling_keg_hit"] = burst(1.0)[:int(0.38 * SR)]
    out["projectiles/rolling_keg_wall"] = mix(0.38, [(wood_knock(150, 0.3), 0, 1.0), (thud(90, 0.3, 12), 0, 0.8), (wood_knock(300), 0.04, 0.5),
                                                     (slosh(0.3), 0.04, 0.7)])
    out["projectiles/rolling_keg_fizzle"] = mix(0.38, [(wood_knock(160, 0.18), 0, 0.7), (wood_knock(160, 0.18), 0.14, 0.45), (wood_knock(160, 0.18), 0.24, 0.3),
                                                       (band(noise(0.3), 0.004, 0.04) * env(0.3, 0.01, 8), 0, 0.6)])
    # Resolve and surface one-shots named by data/art/night2_art.tres. Appended after the
    # earlier Night 2 sounds so those files stay byte-identical on a rerun.
    scrape = band(noise(0.42), 0.06, 0.4) * (0.45 + 0.55 * np.abs(np.sin(2 * np.pi * 22 * t_(0.42)))) * env(0.42, 0.02, 6)
    leather = band(noise(0.34), 0.12, 0.55) * env(0.34, 0.01, 8)
    out["enemies/drayman_shove"] = mix(0.70, [(thud(78, 0.38, 9), 0, 1.0), (thud(52, 0.34, 8), 0.02, 0.7),
                                              (scrape, 0.04, 0.55), (leather, 0.06, 0.4),
                                              (band(noise(0.05), 0.08, 0.5) * env(0.05, 0.0005, 90), 0, 0.45)])
    boot = mix(0.22, [(thud(68, 0.18, 16), 0, 1.0), (wood_knock(145, 0.12), 0.01, 0.4),
                      (band(noise(0.08), 0.04, 0.22) * env(0.08, 0.001, 40), 0, 0.45)])
    canal = slosh(0.7, 0.7)
    out["enemies/drayman_surface"] = mix(1.05, [(canal, 0, 0.85), (boot, 0.18, 0.9), (boot, 0.48, 0.75),
                                                (band(noise(0.5), 0.01, 0.08) * env(0.5, 0.04, 4), 0.12, 0.4)])
    whip = mix(0.38, [(band(noise(0.04), 0.15, 0.85) * env(0.04, 0.0003, 140), 0, 1.0),
                      (sweep(1800, 420, 0.16) * env(0.16, 0.001, 14), 0.01, 0.55),
                      (band(noise(0.28), 0.08, 0.5) * env(0.28, 0.002, 12), 0.03, 0.45)])
    out["enemies/hop_bine_lash"] = mix(0.60, [(whip, 0, 1.0), (slosh(0.48, 1.2), 0.02, 0.45),
                                              (band(noise(0.28), 0.2, 0.7) * env(0.28, 0.001, 18), 0.04, 0.25)])  # thorns
    roots = mix(0.7, [(band(noise(0.7), 0.02, 0.18) * env(0.7, 0.08, 3), 0, 0.8),
                      (sweep(90, 160, 0.55) * env(0.55, 0.06, 4) * (1 + 0.4 * np.sin(2 * np.pi * 14 * t_(0.55))), 0.05, 0.5)])
    out["enemies/hop_bine_surface"] = mix(1.15, [(slosh(0.9, 0.85), 0, 1.0), (roots, 0.08, 0.7),
                                                 (band(noise(0.25), 0.04, 0.3) * env(0.25, 0.02, 10), 0.55, 0.55),  # splash onto planks
                                                 (wood_knock(170, 0.16), 0.62, 0.35)])
    swell_env = np.sin(np.pi * t_(0.95) / 0.95) ** 0.7
    out["enemies/froth_swell"] = mix(1.05, [(bubbles(0.95, 55) * swell_env, 0, 0.7), (slosh(0.95, 1.6) * swell_env, 0, 0.85),
                                            (sweep(140, 280, 0.8) * env(0.8, 0.25, 2.2), 0.05, 0.35)])
    out["enemies/froth_spatter"] = mix(0.55, [(band(noise(0.08), 0.04, 0.45) * env(0.08, 0.0008, 55), 0, 0.9),
                                              (slosh(0.5, 1.7), 0.02, 1.0), (bubbles(0.5, 80), 0.03, 0.55),
                                              (thud(130, 0.18, 16), 0, 0.35)])
    out["enemies/head_of_froth_surface"] = mix(1.05, [(bubbles(1.0, 48), 0, 0.7), (slosh(0.95, 1.5), 0.02, 0.9),
                                                      (sweep(90, 180, 0.7) * env(0.7, 0.12, 2.5), 0.05, 0.4),
                                                      (thud(100, 0.22, 12), 0.55, 0.3)])
    ladle_whoosh = band(noise(0.55), 0.03, 0.22) * np.sin(np.pi * t_(0.55) / 0.55) ** 1.4
    brass = partials(420, 0.7, ((1, 1), (2.4, .55), (3.8, .3), (5.4, .15)), 7)
    out["bosses/vat_ladle_sweep"] = mix(1.05, [(ladle_whoosh, 0, 0.7), (slosh(0.8, 1.35), 0.04, 0.95),
                                               (brass, 0.18, 0.4), (wood_knock(190, 0.2), 0.22, 0.35),
                                               (thud(85, 0.28, 10), 0.2, 0.45)])
    for k, v in out.items():
        if k.startswith("projectiles/"):
            assert len(v) < int(SR * 0.4), k
        peak = float(np.max(np.abs(v))) if len(v) else 0.0
        assert peak > 1e-4, k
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


LOOPS = {"bosses/vat_mother_fork_hum", "bosses/vat_mother_keg_roll"}


def write_sfx() -> list[str]:
    names = []
    for name, buf in sounds().items():
        save(f"assets/sfx/{name}.wav", buf, PEAK_DB, fade=name not in LOOPS)
        names.append(name)
    return names


# ------------------------------------------------------------------ wind-ups (gen_night1_audio voices and families)

VOICES = {
    "drayman": {"f0": 131.0, "partials": [(k, (1 / k) * (1 + 1.8 * np.exp(-((k * 131 - 520) / 240) ** 2))) for k in range(1, 10)],
                "noise": (200, 700, .2), "desc": "a heaving working man's grunt: buzzy low voice"},
    "hop_bine": {"f0": 196.0, "partials": [(1, 1), (2.1, .4), (3.3, .25)], "noise": (1500, 4000, .9), "am": (12, .35),
                 "desc": "rustling creak: leaves hissing over a stretched-wood tone"},
    "head_of_froth": {"f0": 110.0, "partials": [(1, 1), (2, .25)], "noise": (200, 1200, .6), "fm": (10, .12),
                      "desc": "fizzing gurgle: a wobbling low tone in a hiss of bubbles"},
    "head_of_froth_split": {"f0": 220.0, "partials": [(1, 1), (2, .25)], "noise": (400, 2400, .6), "fm": (14, .12),
                            "desc": "the same fizz an octave up"},
    "vat_mother": {"f0": 77.8, "partials": [(1, 1), (2, .7), (2.66, .5), (3, .4), (4.9, .25), (6.2, .1)], "noise": (80, 500, .3),
                   "fm": (2, .01), "desc": "the shift bell in the wort: deep flat E-flat bell hum, gurgling"},
}
# (monster, intent, kind, variant)
WINDUPS = [
    ("drayman", "drayman_cask_lob", "leap", 0), ("drayman", "drayman_shove", "push", 0),
    ("hop_bine", "hop_bine_pull", "pull", 0), ("hop_bine", "hop_bine_lash", "strike", 0),
    ("head_of_froth", "froth_slosh", "strike", 0), ("head_of_froth", "froth_swell", "burst", 0),
    ("head_of_froth_split", "froth_spatter", "strike", 0),
    ("vat_mother", "vat_keg_roll", "push", 0), ("vat_mother", "vat_ladle_sweep", "strike", 0), ("vat_mother", "vat_keg_volley", "push", 1),
    ("vat_mother", "vat_froth_surge", "burst", 0), ("vat_mother", "vat_last_orders", "heavy", 0),
]


def write_windups() -> list[str]:
    A.VOICES.update(VOICES)
    A.EXTRAS.update({"vat_keg_roll": {"strikes": [(0.0, .5)]}, "vat_keg_volley": {"strikes": [(0.0, .5), (0.5, .4)]},
                     "vat_last_orders": {"strikes": [(0.0, 1.0)], "wash": True}, "froth_swell": {"pings": [(0.0, .4), (0.5, .3)]}})
    names = []
    for monster, intent, kind, variant in WINDUPS:
        rel = f"{A.WINDUP_DIR}/{monster}/{intent}.wav"
        A.save(rel, A.windup(monster, intent, kind, variant), A.WINDUP_PEAK_DB)
        names.append(rel)
    return names


# ------------------------------------------------------------------ music cues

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


def brewery_bed(c: Cue, length: float, gain: float) -> None:
    """The wharf at night: the vat bubbling, water against the piles, a crane chain now and then."""
    n = int(length * SR)
    t = np.arange(n) / SR
    for ch, pan in ((0, -0.6), (1, 0.6)):
        w = np.cumsum(M.rng.uniform(-1, 1, n))
        w -= M.smooth(w, 2001)
        w /= np.max(np.abs(w)) or 1
        c.add(0, muffle(w, 30) * (0.6 + 0.4 * np.sin(2 * np.pi * t / (BELL * (2 + ch)) + ch)), gain, pan)
    pops = np.zeros(n)
    for _ in range(int(length * 6)):
        i = int(M.rng.uniform(0, n - 4000))
        f0 = M.rng.uniform(180, 420)
        k = int(0.05 * SR)
        tt = np.arange(k) / SR
        pops[i:i + k] += np.sin(2 * np.pi * np.cumsum(f0 * (1 + 2 * tt / 0.05)) / SR) * np.exp(-tt * 50) * M.rng.uniform(0.2, 1)
    c.add(0, muffle(pops, 6), gain * 0.9, 0.2)
    for at in (length * 0.31, length * 0.73):       # a crane chain creaking somewhere on the wharf
        d = 1.4
        tt = M.t_(d)
        creak = np.sign(np.sin(2 * np.pi * (36 + 8 * np.sin(2 * np.pi * 0.7 * tt)) * tt)) * M.smooth(M.noise(d), 20) * 4
        c.add(at, muffle(creak, 8) * np.sin(np.pi * tt / d), gain * 0.5, -0.7)


def render_intro() -> np.ndarray:
    bells = 6
    length = BELL * bells
    c = Cue(length)
    brewery_bed(c, length, 0.25)
    for b in range(bells):
        c.add(b * BELL, M.bell(M.hz(12), 4.9, 0.55), 0.38, 0.0)              # the Constant, on the beat
        c.add(b * BELL, M.thud(M.hz(-12), 0.8, 6), 0.16)
        late = 0.27 + 0.03 * b                                               # the shift bell, close but not quite
        c.add(b * BELL + late, muffle(shift_bell(4.0), 3), 0.2 + 0.03 * b, 0.45)
    # a low pad: D minor, darkening to Bb, back to A on the last Bell
    chords = [(0, (0, 3, 7)), (0, (0, 3, 7)), (-4, (0, 4, 7)), (5, (0, 3, 7)), (-4, (0, 4, 7)), (7, (0, 4, 7))]
    for b, (root, tones) in enumerate(chords):
        for k, iv in enumerate(tones):
            c.add(b * BELL, M.tone(M.hz(root + iv + (12 if iv else 0)), BELL + 1.0, M.STRINGS, a=1.4, r=1.4, vib=0.002, vib_hz=0.3 + k * 0.1),
                  0.05, (-0.45, 0.0, 0.45)[k])
    # panel 4, the rooftops (from 22.5 s): the Choir's silent hum, the fork's flat D rubbing against the Constant
    t0 = 3 * BELL + 2.5 + 2.5 * 2
    d = length - t0
    c.add(t0, M.tone(FORK_HZ, d, ((1, 1), (2, .15)), a=2.0, r=0.6, vib=0.003, vib_hz=0.2), 0.05, -0.3)
    c.add(t0, M.tone(FORK_HZ * 1.5 * 0.995, d, ((1, 1),), a=2.5, r=0.6), 0.03, 0.3)
    return c.buf


def render_approach() -> np.ndarray:
    bells = 5
    length = BELL * bells
    c = Cue(length)
    brewery_bed(c, length, 0.32)
    n = int(length * SR)
    t = np.arange(n) / SR
    hum = (np.sin(2 * np.pi * FORK_HZ * t) + 0.5 * np.sin(2 * np.pi * FORK_HZ * 1.5 * t)) * np.clip(t / 6, 0, 1)
    c.add(0, muffle(hum, 4), 0.07, 0.2)                                       # the fork humming in the vat, louder as it nears
    for b in range(bells):
        last = b == bells - 1
        tt = b * BELL + (0.0 if last else 0.33 + 0.18 * b)
        sb = shift_bell(4.6)
        c.add(tt, sb if last else muffle(sb, 10), 0.5 if last else 0.4, 0.0)
        c.add(b * BELL, muffle(M.bell(M.hz(12), 4.8, 0.6), 40), 0.18, -0.2)  # the Constant, far off across the city
    t0 = (bells - 1) * BELL
    for k, iv in enumerate((7, 14, 19)):                                      # a low brass A swelling under the last Bell
        c.add(t0 + 0.5, M.tone(M.hz(iv), BELL - 0.5, M.BRASS, a=3.2, r=0.3), 0.15, (-0.3, 0.0, 0.3)[k])
    tb = t0 + 4 * BEAT
    for beat, fq in ((0, 70), (2, 70), (3.5, 95), (3.75, 110)):               # the boss toms' pickup, like Night 1's approach
        c.add(tb + beat * BEAT, M.thud(fq, 0.5, 9), 0.4 + 0.1 * (beat > 3), -0.1)
    return c.buf


# Combat stems share Night 1's 100 s / 20-Bell loop so NightMusic can keep layers in sync.
COMBAT_RNG = np.random.default_rng(2803)
COMBAT_BELLS = M.BELLS
COMBAT_LOOP = M.LOOP
COMBAT_STEMS = ("ambience", "night", "boss", "peal")
COMBAT_STINGS = ("phase_sting", "boss_defeated")


def _cnoise(d: float) -> np.ndarray:
    return COMBAT_RNG.uniform(-1, 1, int(d * SR))


def _cband(d: float, lo: float, hi: float) -> np.ndarray:
    return band(_cnoise(d), lo, hi)


def _cwood(f0: float, d: float = 0.18) -> np.ndarray:
    return mix(d, [(partials(f0, d, ((1, 1), (2.3, .5), (3.9, .2)), 22), 0, 1.0),
                   (_cband(0.02, 0.08, 0.5) * env(0.02, 0.0005, 160), 0, 0.6)])


def _cslosh(d: float, wet: float = 1.0) -> np.ndarray:
    t = t_(d)
    gurgle = 0.6 + 0.4 * np.sin(2 * np.pi * (6 + 5 * t / d) * t + 3 * np.sin(2 * np.pi * 2.3 * t))
    return _cband(d, 0.01, 0.12 * wet) * gurgle * np.sin(np.pi * t / d) ** 0.6


def _cbubbles(d: float, rate: float) -> np.ndarray:
    out = np.zeros(int(d * SR))
    for _ in range(int(rate * d)):
        i = int(COMBAT_RNG.uniform(0, max(1, len(out) - 3000)))
        f0 = COMBAT_RNG.uniform(500, 1400)
        n = int(COMBAT_RNG.uniform(0.015, 0.04) * SR)
        tt = np.arange(n) / SR
        end = min(len(out), i + n)
        out[i:end] += (np.sin(2 * np.pi * np.cumsum(f0 * (1 + 3 * tt / (n / SR))) / SR) * np.exp(-tt * 90)
                       * COMBAT_RNG.uniform(0.3, 1))[:end - i]
    return out


def stem_ambience() -> np.ndarray:
    """The brewery wharf at night: wort canal, vat bubbles, steam, a crane chain."""
    m = M.Mix()
    n = int((COMBAT_LOOP + M.TAIL) * SR)
    t = np.arange(n) / SR
    for ch, pan in ((0, -0.6), (1, 0.6)):
        w = np.cumsum(_cnoise(n / SR))
        w -= M.smooth(w, 2001)
        w /= np.max(np.abs(w)) or 1
        swell = 0.6 + 0.4 * np.sin(2 * np.pi * t / (BELL * (2 + ch)) + ch)
        m.add(0, muffle(w, 28) * swell, 0.55, pan)
    steam = M.smooth(_cnoise(n / SR), 50)
    steam *= 0.45 + 0.55 * np.sin(2 * np.pi * t / 22.0) ** 2
    m.add(0, steam / (np.max(np.abs(steam)) or 1), 0.22, 0.15)
    pops = np.zeros(n)
    for _ in range(int(COMBAT_LOOP * 7)):
        i = int(COMBAT_RNG.uniform(0, n - 4000))
        f0 = COMBAT_RNG.uniform(160, 400)
        k = int(0.05 * SR)
        tt = np.arange(k) / SR
        pops[i:i + k] += np.sin(2 * np.pi * np.cumsum(f0 * (1 + 2 * tt / 0.05)) / SR) * np.exp(-tt * 50) * COMBAT_RNG.uniform(0.2, 1)
    m.add(0, muffle(pops, 6), 0.28, 0.25)
    for _ in range(16):
        at = float(COMBAT_RNG.uniform(0, COMBAT_LOOP))
        d = float(COMBAT_RNG.uniform(0.5, 1.1))
        tt = M.t_(d)
        creak = np.sign(np.sin(2 * np.pi * (34 + 7 * np.sin(2 * np.pi * 0.6 * tt)) * tt)) * M.smooth(M.noise(d), 18) * 3
        m.add(at, muffle(creak, 8) * np.sin(np.pi * tt / d), 0.035, float(COMBAT_RNG.uniform(-0.8, 0.8)))
    return m.looped()


def stem_night() -> np.ndarray:
    """Night 2 combat loop: wort drone, barrel ticks, the shift bell on each Bell, hop-pluck bass."""
    m = M.Mix()
    for b in range(COMBAT_BELLS + 1):
        t0 = b * BELL
        root, tones = M.chord(b)
        for k, iv in enumerate(tones):
            f = M.hz(root + iv + (12 if iv else 0))
            m.add(t0, M.tone(f, BELL + 1.0, ((1, 1), (2, .28), (3, .1)), a=1.2, r=1.2, vib=0.002, vib_hz=0.28 + k * 0.1),
                  0.065, (-0.4, 0.0, 0.4)[k])
        m.add(t0, M.tone(M.hz(root - 12 if root > 4 else root), BELL + 1.0, ((1, 1), (2, .45)), a=0.8, r=1.0), 0.09)
        m.add(t0, muffle(shift_bell(4.2), 4), 0.16, 0.2)                       # the dented shift bell, not the Constant
        m.add(t0, M.thud(M.hz(-12), 0.7, 6), 0.12)
        for bar in range(2):
            for beat, interval in ((0, 0), (1.5, 7), (2, 0), (3, 12 if bar else 10)):
                m.add(t0 + (bar * 4 + beat) * BEAT, M.pluck(M.hz(root + interval), 0.55), 0.14, -0.25)
        for e in range(16):                                                   # barrel-hoop ticks, duller than Night 1's clockwork
            click = _cwood(210 if e % 2 else 170, 0.05)
            m.add(t0 + e * BEAT / 2, click, 0.028 if e % 2 else 0.042, 0.45)
        if b % 2 == 1:
            for k, iv in enumerate(tones[1:]):
                m.add(t0 + 2 * BEAT, M.tone(M.hz(root + iv + 12), 5 * BEAT, M.BRASS, a=0.55, r=0.8, vib=0.003, vib_hz=4.2),
                      0.045, (-0.3, 0.3)[k])
        if b % 8 in (2, 3, 6, 7):
            m.add(t0 + BEAT, muffle(fork_hum(3.2), 3), 0.04, -0.35)
        gurgle = _cslosh(BELL, 1.1)
        m.add(t0, muffle(gurgle, 10), 0.05, 0.3)
    return m.looped()


def stem_boss() -> np.ndarray:
    """The Vat-Mother's layer: barrel toms, brass stabs, a flatter shift bell, the fork beating."""
    m = M.Mix()
    for b in range(COMBAT_BELLS + 1):
        t0 = b * BELL
        root, tones = M.chord(b)
        m.add(t0, shift_bell(3.8, SHIFT_BELL_HZ * 0.97), 0.18)
        m.add(t0, muffle(fork_hum(BELL + 0.4), 2), 0.05, -0.2)
        for bar in range(2):
            tb = t0 + bar * 4 * BEAT
            for beat, f in ((0, 62), (2, 62), (3.5, 88)) + (((3.75, 104),) if bar else ()):
                m.add(tb + beat * BEAT, M.thud(f, 0.5, 9), 0.26, -0.1)
                m.add(tb + beat * BEAT, _cwood(150, 0.12), 0.08, 0.15)
            for beat in (0.5, 2.5) if bar == 0 else (0.5, 1.5, 3):
                m.add(tb + beat * BEAT, M.tone(M.hz(root + 12), 0.28, M.BRASS, a=0.01, r=0.12), 0.13, 0.25)
                m.add(tb + beat * BEAT, M.tone(M.hz(root + tones[2] + 12), 0.28, M.BRASS, a=0.01, r=0.12), 0.085, -0.25)
            for s in range(16):
                sh = np.diff(_cnoise(0.05), prepend=0) * np.exp(-t_(0.05) * 70)
                m.add(tb + s * BEAT / 4, sh, 0.028 if s % 4 else 0.045, 0.55)
        m.add(t0, M.tone(M.hz(root), BELL + 0.6, M.BRASS, a=0.5, r=0.6), 0.05)
        m.add(t0, _cslosh(BELL, 1.25), 0.06, 0.2)
    return m.looped()


def stem_peal() -> np.ndarray:
    """Boiling Over: faster froth, bright brass, the shift bell climbing."""
    m = M.Mix()
    for b in range(COMBAT_BELLS + 1):
        t0 = b * BELL
        root, tones = M.chord(b)
        notes = [root + iv + 24 + 12 * o for o in (0, 1) for iv in tones]
        for s in range(32):
            f = M.hz(notes[(s * 2 + (s // 8)) % len(notes)])
            m.add(t0 + s * BEAT / 4, M.bell(f, 0.55, 7, ((1, 1), (2.0, .28), (2.76, .22), (5.4, .07))),
                  0.06 if s % 4 else 0.1, (s % 5) / 2.5 - 0.8)
        for k, iv in enumerate(tones):
            sig = M.tone(M.hz(root + iv + 12), BELL + 0.3, M.STRINGS, a=0.15, r=0.3, vib=0.004, vib_hz=6)
            sig *= 0.6 + 0.4 * np.sin(2 * np.pi * (M.BPM / 60 * 4) * t_(len(sig) / SR)) ** 2
            m.add(t0, sig, 0.048, (-0.5, 0.0, 0.5)[k])
        m.add(t0, shift_bell(2.8, SHIFT_BELL_HZ * 1.01), 0.14, -0.1)
        boil = _cbubbles(BELL, 36)
        m.add(t0, muffle(boil, 4), 0.08, 0.25)
    return m.looped()


def sting_phase() -> np.ndarray:
    """Boiling Over: a hoop springs, the shift bell goes flatter, wort surges."""
    m = M.Mix()
    m.add(0, shift_bell(3.6, SHIFT_BELL_HZ * 0.96), 0.55)
    m.add(0, _cband(0.12, 0.05, 0.55) * env(0.12, 0.0006, 40), 0.28)
    m.add(0.04, _cwood(175, 0.28), 0.35)
    m.add(0.08, partials(420, 0.9, ((1, 1), (1.5, .55)), 6), 0.22, 0.2)
    m.add(0.12, _cslosh(2.4, 1.4), 0.4)
    m.add(0.2, _cbubbles(2.2, 40), 0.18)
    for k, iv in enumerate((0, 1, 6)):
        m.add(0.06, M.tone(M.hz(12 + iv), 2.0, M.BRASS, a=0.02, r=0.9), 0.1, (-0.4, 0, 0.4)[k])
    return m.buf[:int(4.0 * SR)]


def sting_defeated() -> np.ndarray:
    """The Vat-Mother is down: the shift bell settles, the fork winds down, the Constant rings clean."""
    m = M.Mix()
    m.add(0, shift_bell(4.4), 0.42)
    m.add(0.08, M.tone(FORK_HZ, 1.6, ((1, 1), (2, .12)), a=0.02, r=1.2), 0.12, -0.2)
    m.add(0.15, _cslosh(2.8), 0.35)
    m.add(0.25, _cbubbles(2.6, 22), 0.14)
    m.add(0.1, M.thud(58, 1.8, 2.2), 0.28)
    m.add(1.15, M.bell(M.hz(12), 3.4, 0.7), 0.38)                              # the Constant, in tune
    for k, iv in enumerate((12, 16, 19, 24)):
        m.add(1.3 + k * 0.15, M.tone(M.hz(iv + 12), 3.4, M.BRASS, a=0.28, r=1.5), 0.08, (k - 1.5) / 2)
    return m.buf[:int(5.5 * SR)]


def write_music() -> list[str]:
    M.OUT = ROOT / "assets/music/night2"
    written = []
    for name, buf, peak in (("intro", render_intro(), 0.48), ("approach", render_approach(), 0.78)):
        M.write_ogg(name, buf, peak / max(np.max(np.abs(buf)), 1e-9), fade_ms=150)
        written.append(f"assets/music/night2/{name}.ogg")
    stems = {"ambience": stem_ambience(), "night": stem_night(), "boss": stem_boss(), "peal": stem_peal()}
    stacked = stems["night"] + stems["boss"] + stems["peal"] + stems["ambience"]
    scale = 0.89 / max(np.max(np.abs(stacked)), 1e-9)
    for name in COMBAT_STEMS:
        M.write_ogg(name, stems[name], scale)
        written.append(f"assets/music/night2/{name}.ogg")
    for name, buf in (("phase_sting", sting_phase()), ("boss_defeated", sting_defeated())):
        M.write_ogg(name, buf, 0.8 / max(np.max(np.abs(buf)), 1e-9), fade_ms=300)
        written.append(f"assets/music/night2/{name}.ogg")
    return written


if __name__ == "__main__":
    only = set(sys.argv[sys.argv.index("--only") + 1].split(",")) if "--only" in sys.argv else {"sfx", "windups", "music"}
    done = []
    if "sfx" in only:
        done += write_sfx()
    if "windups" in only:
        done += write_windups()
    if "music" in only:
        done += write_music()
    print(f"{len(done)} Night 2 sounds written")
