"""Night 1 audio pass: intent wind-up sounds and class hit-confirms (art guide section 36).

Run: python3 tools/art/gen_night1_audio.py [--only id,id] [--audit]   (needs numpy)

Writes 44.1 kHz 16-bit mono WAV files, synthesised from fixed seeds so reruns give identical files:

- `assets/sfx/windups/<monster>/<intent>.wav`, one per Night 1 intent (36). Each is 2.5 s long: the
  body (0 to 1.75 s) repeats exactly every 0.625 s (one beat at 96 BPM), so the player can loop it
  through a longer warning; the last 0.75 s escalates (twice the pulse rate, +5 semitones, louder,
  brighter) in step with the overlay. Peak -12 dBFS, so the sounds sit under the music.
- `assets/sfx/hit_confirm/<class>.wav`, one per class (10), under 0.3 s, peak -6 dBFS.

Each attack kind (the glyph kinds of section 35) has its own rhythm family and each monster its own
voice (register and timbre), so two wind-ups at once stay apart. Kinds and intents come from
gen_intent_telegraphs.INTENTS. `--audit` prints the closest pairs by a spectrum-plus-rhythm feature.
"""
from __future__ import annotations

import argparse
import wave

import numpy as np

from svgkit import ROOT
from gen_intent_telegraphs import INTENTS

SR = 44100
LEN = 2.5                      # file length: the default warning
ESC = 0.75                     # escalation: the overlay's final window
BEAT = 0.625                   # one beat at 96 BPM; the body repeats every beat
NP = int(round(BEAT * SR))     # samples per beat (the loop period)
NB = int(round((LEN - ESC) * SR))
BEAT_S = NP / SR                # the beat as the loop actually repeats (0.62499 s)
NT = int(round(LEN * SR))
ESC_SEMIS = 5.0
ESC_GAIN = 1.9
WINDUP_PEAK_DB = -12.0
HIT_PEAK_DB = -6.0
WINDUP_DIR = "assets/sfx/windups"
HIT_DIR = "assets/sfx/hit_confirm"

# --- Voices: one per monster --------------------------------------------------------------------
# f0 in Hz; partials (ratio, amp); noise (lo Hz, hi Hz, amount); am/fm (cycles per beat, depth);
# chorus adds copies one loop-step either side (a slow beating).
VOICES: dict[str, dict] = {
    "spawnling": {"f0": 470.0, "partials": [(1, 1), (3, .35), (5, .15)], "noise": (900, 1800, .12),
                  "am": (20, .5), "desc": "high chitter: hollow square-ish tone with a fast flutter"},
    "drowned_citizen": {"f0": 147.0, "partials": [(k, (1 / k) * (1 + 2.2 * np.exp(-((k * 147 - 620) / 260) ** 2)))
                                                    for k in range(1, 11)],
                        "noise": (300, 900, .15), "desc": "low human groan: buzzy voice with an 'aw' vowel"},
    "brinebloat": {"f0": 88.0, "partials": [(1, 1), (2, .3), (3, .1)], "noise": (90, 450, .35),
                   "fm": (8, .08), "desc": "gurgling bass: wobbling sine with bubbly low noise"},
    "lamprey": {"f0": 250.0, "partials": [(1, 1), (3, .5), (5, .3), (7, .2)], "noise": (600, 1400, 1.1),
                "desc": "wet nasal hiss: hollow reed tone in a hiss of water"},
    "choir_singer": {"f0": 432.0, "partials": [(1, 1), (2, .5), (3, .3), (4, .15)], "noise": None,
                     "fm": (4, .008), "chorus": True, "desc": "sung choir 'ah': three beating voices with vibrato"},
    "toll_taker": {"f0": 390.0, "partials": [(1, 1), (2.4, .6), (3.9, .35), (5.3, .2)], "noise": None, "am": (12, .3), "decay_mul": .45,
                   "desc": "brass and coin: inharmonic metal ring"},
    "old_gloam": {"f0": 65.0, "partials": [(1, 1), (2, .8), (2.4, .55), (3, .45), (4.2, .35), (5.4, .2), (6.8, .1)],
                  "noise": (60, 300, .15), "desc": "great bell: deep hum with bell partials"},
}

# --- Kind families: rhythm within one beat --------------------------------------------------------
# shape: (attack s, decay /s or None, length s, glide semitones, semis offset, noise mul, brightness)
SHAPES = {
    "hit":    (0.006, 18.0, 0.30, 0.0, 0.0, 0.8, 1.0),
    "drive":  (0.005, 30.0, 0.14, 2.0, 0.0, 0.4, 1.0),
    "suck":   (0.22, None, 0.25, -5.0, 0.0, 1.0, 0.8),
    "spring": (0.15, None, 0.30, 12.0, 0.0, 0.3, 1.0),
    "ping":   (0.002, 10.0, 0.20, 0.0, 7.0, 0.0, 1.3),
    "creak":  (0.001, 80.0, 0.05, -1.0, -12.0, 1.2, 1.0),
    "thud":   (0.005, 4.0, 0.60, -2.0, -12.0, 0.6, 0.7),
    "breath": (0.30, None, 0.60, 0.0, -5.0, 1.4, 0.4),
}
# kind -> (pattern [(beat fraction, shape, amp)], drone (cycles of tremolo per beat, depth, gain) or None, family)
FAMILIES: dict[str, tuple[list, tuple | None, str]] = {
    "strike": ([(0.0, "hit", .55), (0.25, "hit", 1.0)], None, "melee: a lurching da-DUM, two hits a beat"),
    "push":   ([(0.0, "drive", 1.0), (0.25, "drive", .7), (0.5, "drive", .85), (0.75, "drive", .7)], None,
               "line: four even driving pulses a beat, each flicking up"),
    "pull":   ([(0.0, "suck", 1.0), (0.5, "suck", .8)], None, "pull: two reversed swells a beat, gliding down, cut short"),
    "leap":   ([(0.0, "spring", 1.0), (0.625, "drive", .3)], None, "leap: one rising octave sweep a beat"),
    "burst":  ([(0.0, "breath", .5)], (4, .55, .9), "area: a sustained tremolo drone that swells each beat"),
    "expose": ([(0.0, "ping", 1.0), (1 / 3, "ping", .7), (2 / 3, "ping", .7)], None,
               "mark: three ringing pings a beat (triplets), a fifth up"),
    "snap":   ([(i / 6, "creak", 1.0 if i == 0 else .6) for i in range(6)], None, "snap: a six-click ratchet creak"),
    "heavy":  ([(0.0, "thud", 1.0)], (1, .2, .5), "heavy: one slow deep thud a beat over a sub drone"),
    "quiet":  ([(0.0, "breath", .6)], None, "quiet: one soft breath a beat, low and dull"),
}
# Extra layers for the boss's five area attacks (and phase-3 peals): a struck bell, a muffled drone,
# a noise wash. Same keys work for any intent.
EXTRAS: dict[str, dict] = {
    "gloam_toll_ring": {"strikes": [(0.0, 1.0)]},
    "gloam_toll_ring_peal": {"strikes": [(0.0, 1.0), (1 / 3, .7), (2 / 3, .7)]},
    "gloam_hush": {"muffle": True},
    "gloam_hush_peal": {"muffle": True, "strikes": [(0.0, .6), (0.5, .6)]},
    "gloam_backwash": {"wash": True},
    "choir_dirge": {"muffle": True},
    "choir_echo": {"pings": [(0.0, .8), (0.25, .45), (0.5, .25)]},
    "choir_crescendo": {"rise": True},
}
# Same kind twice on one monster: later ones shift pitch, swap accents and change the tremolo rate.
VARIANT_SEMIS = [0.0, 3.0, -3.0, 5.0, -5.0]
VARIANT_TREM = [4, 3, 6, 2, 8]


def monster_of(intent_id: str) -> str:
    return INTENTS[intent_id][3][0].replace("_phase2", "").replace("_phase3", "")


def intent_list() -> list[tuple[str, str, str, int]]:
    """(monster, intent, kind, variant) for every Night 1 intent, in table order."""
    seen: dict[tuple[str, str], int] = {}
    out = []
    for iid, (kind, _anchor, _offs, _frames) in INTENTS.items():
        m = monster_of(iid)
        v = seen.get((m, kind), 0)
        seen[(m, kind)] = v + 1
        out.append((m, iid, kind, v))
    return out


# --- Synthesis --------------------------------------------------------------------------------------

def loop_freq(f: float) -> float:
    """Nearest frequency with a whole number of cycles per beat (keeps the body loop seamless)."""
    return max(1, round(f * NP / SR)) * SR / NP


def band_noise(n: int, lo: float, hi: float, seed: int) -> np.ndarray:
    """Circular band-limited noise: exactly periodic in n samples."""
    rng = np.random.default_rng(seed)
    spec = np.fft.rfft(rng.standard_normal(n))
    f = np.fft.rfftfreq(n, 1 / SR)
    spec[(f < lo) | (f > hi)] = 0
    x = np.fft.irfft(spec, n)
    return x / (np.max(np.abs(x)) or 1)


def voice_tone(v: dict, freq: np.ndarray, t_abs: np.ndarray, bright: float = 1.0) -> np.ndarray:
    """The monster's tone for an instantaneous frequency curve. AM/FM run on absolute time."""
    if "fm" in v:
        cyc, depth = v["fm"]
        freq = freq * (1 + depth * np.sin(2 * np.pi * cyc / BEAT_S * t_abs))
    copies = [(0.0, 1.0)]
    if v.get("chorus"):
        step = SR / NP
        copies += [(-step, .6), (step, .6)]
    out = np.zeros(len(freq))
    for shift, g in copies:
        ph = 2 * np.pi * np.cumsum(freq + shift) / SR
        for i, (r, a) in enumerate(v["partials"]):
            out += g * a * (bright ** i) * np.sin(r * ph)
    if "am" in v:
        cyc, depth = v["am"]
        out *= 1 - depth * (0.5 + 0.5 * np.sin(2 * np.pi * cyc / BEAT_S * t_abs))
    return out


def shape_env(shape: str, n: int, decay_mul: float = 1.0) -> np.ndarray:
    attack, decay, length, *_ = SHAPES[shape]
    t = np.arange(n) / SR
    if shape == "suck":
        return np.clip(t / attack, 0, 1) ** 2 * np.clip((attack + 0.03 - t) / 0.03, 0, 1)
    if shape in ("spring", "breath"):
        return np.sin(np.pi * np.clip(t / length, 0, 1)) ** 2
    return np.minimum(t / attack, 1.0) * np.exp(-t * decay * decay_mul) * np.clip((length - t) / 0.01, 0, 1)


def pulse(v: dict, monster: str, shape: str, semis: float, bright_mul: float, seed: int) -> np.ndarray:
    _a, _d, length, glide, offset, noise_mul, bright = SHAPES[shape]
    n = int(length * SR)
    t = np.arange(n) / SR
    f0 = v["f0"] * 2 ** ((semis + offset) / 12)
    freq = f0 * 2 ** (glide * (t / length) / 12)
    sig = voice_tone(v, freq, t, bright * bright_mul)
    sig /= np.max(np.abs(sig)) or 1
    if v.get("noise") and noise_mul > 0:
        lo, hi, amt = v["noise"]
        sig += band_noise(n, lo, hi, seed) * amt * noise_mul
    if shape == "thud":
        sig += 1.2 * np.sin(2 * np.pi * np.cumsum(np.full(n, f0 * 0.5)) / SR) * np.exp(-t * 6)
    return sig * shape_env(shape, n, v.get("decay_mul", 1.0))


def strike(v: dict, semis: float) -> np.ndarray:
    """A struck bell two octaves above the voice: the boss's ringing area attacks."""
    n = int(0.6 * SR)
    t = np.arange(n) / SR
    f = v["f0"] * 4 * 2 ** (semis / 12)
    sig = sum(a * np.sin(2 * np.pi * f * r * t) * np.exp(-t * 6 * (0.6 + 0.3 * r))
              for r, a in [(1, 1), (2, .45), (2.76, .35), (5.4, .12)])
    return sig * np.minimum(t / 0.003, 1) * np.clip((0.6 - t) / 0.02, 0, 1)


def place(buf: np.ndarray, sig: np.ndarray, at: int, gain: float) -> None:
    s0 = max(0, -at)
    b0 = max(0, at)
    n = min(len(sig) - s0, len(buf) - b0)
    if n > 0:
        buf[b0:b0 + n] += sig[s0:s0 + n] * gain


def vary(pattern: list, variant: int) -> list:
    """A rhythm variant of the family pattern, so two intents of one kind on one monster differ."""
    v = variant % 5
    if v == 1 and len(pattern) > 1:      # accents swapped
        amps = [p[2] for p in pattern]
        return [(p[0], p[1], amps[-1 - i]) for i, p in enumerate(pattern)]
    if v == 2:                           # an extra off-beat pulse
        return pattern + [(0.5 if len(pattern) < 4 else 0.125, pattern[0][1], 0.5)]
    if v == 3:                           # syncopated: later pulses pushed late
        return [(p[0] + (0.125 if i else 0.0), p[1], p[2]) for i, p in enumerate(pattern)]
    if v == 4:                           # sparse: the downbeat alone, doubled
        return [pattern[0], (0.5, pattern[0][1], pattern[0][2] * 0.7)]
    return pattern


def windup(monster: str, intent: str, kind: str, variant: int) -> np.ndarray:
    v = VOICES[monster]
    pattern, drone, _desc = FAMILIES[kind]
    vs = VARIANT_SEMIS[variant % len(VARIANT_SEMIS)]
    seed = sum(map(ord, intent)) * 7 + variant
    pattern = vary(pattern, variant)
    buf = np.zeros(NT)
    # Body: the beat pattern, beats -1 .. 2 (beat -1 only adds its tails), identical every beat.
    for k in range(-1, int(np.ceil(NB / NP)) + 1):
        for frac, shape, amp in pattern:
            at = k * NP + int(round(frac * NP))
            if at >= NB:
                continue
            place(buf, pulse(v, monster, shape, vs, 1.0, seed), at, amp)
    # Escalation: the pattern at twice the rate, rising in pitch, louder and brighter.
    half = NP // 2
    k = 0
    while True:
        base = NB + k * half
        if base >= NT:
            break
        for frac, shape, amp in pattern:
            at = base + int(round(frac * half))
            if at >= NT:
                continue
            r = (at - NB) / (NT - NB)
            place(buf, pulse(v, monster, shape, vs + ESC_SEMIS * r, 1.0 + 0.5 * r, seed),
                  at, amp * (1 + (ESC_GAIN - 1) * r))
        k += 1
    extra = EXTRAS.get(intent, {})
    layers = [(f, a, lambda sm: strike(v, sm)) for f, a in extra.get("strikes", [])]
    layers += [(f, a, lambda sm: pulse(v, monster, "ping", sm, 1.0, seed)) for f, a in extra.get("pings", [])]
    for frac, amp, render in layers:
        for k in range(-1, int(np.ceil(NB / NP)) + 1):          # body: once a beat
            at = k * NP + int(round(frac * NP))
            if at < NB:
                place(buf, render(vs), at, amp * 1.4)
        for k in range(int(np.ceil((NT - NB) / (NP // 2))) + 1):  # escalation: twice a beat, rising
            at = NB + k * (NP // 2) + int(round(frac * (NP // 2)))
            if at < NT:
                r = (at - NB) / (NT - NB)
                place(buf, render(vs + ESC_SEMIS * r), at, amp * 1.4 * (1 + (ESC_GAIN - 1) * r))
    if extra.get("wash"):
        t = np.arange(NT) / SR
        r = np.clip((t - (LEN - ESC)) / ESC, 0, 1)
        nz = np.tile(band_noise(NP, 150, 1200, seed + 2), NT // NP + 1)[:NT]
        swell = np.sin(np.pi * ((np.cumsum(1 + (t > LEN - ESC)) / NP) % 1.0)) ** 2
        buf += nz * swell * 0.9 * (1 + (ESC_GAIN - 1) * r)
    if drone is not None:
        cyc, depth, gain = drone
        if extra.get("muffle"):
            gain *= 0.6
        cyc = VARIANT_TREM[variant % len(VARIANT_TREM)] if kind == "burst" else cyc
        t = np.arange(NT) / SR
        r = np.clip((t - (LEN - ESC)) / ESC, 0, 1)
        semis = (vs - (12 if kind == "heavy" else 0)) + ESC_SEMIS * r
        base_f = loop_freq(v["f0"] * 2 ** ((vs - (12 if kind == "heavy" else 0)) / 12))
        freq = base_f * 2 ** ((semis - semis[0]) / 12)
        cycles = base_f * NP / SR      # whole cycles per beat: round each partial to keep the loop seamless
        dv = dict(v, partials=[(max(1, round(r * cycles)) / cycles, a) for r, a in v["partials"]])
        tone = voice_tone(dv, freq, t, (0.35 if extra.get("muffle") else 0.8) + 0.5 * r)
        tone /= np.max(np.abs(tone[:NB])) or 1
        trem_rate = cyc / BEAT_S * (1 + r)            # tremolo doubles in the escalation
        trem = 1 - depth * (0.5 + 0.5 * np.cos(2 * np.pi * np.cumsum(trem_rate) / SR))
        dr = tone * trem * gain * (1 + (ESC_GAIN - 1) * r)
        if extra.get("rise"):           # each beat swells from soft to full, then drops
            ph = (np.cumsum(1 + (t > LEN - ESC)) / NP) % 1.0
            dr *= 0.3 + 0.7 * ph ** 3 * (1 - ph) / 0.1055
        if v.get("noise"):
            lo, hi, amt = v["noise"]
            nz = np.tile(band_noise(NP, lo, hi, seed + 1), NT // NP + 1)[:NT]
            dr += nz * amt * 0.5 * trem * (1 + (ESC_GAIN - 1) * r)
        buf += dr
    return buf


def save(rel: str, buf: np.ndarray, peak_db: float) -> None:
    buf = buf / (np.max(np.abs(buf)) or 1) * 10 ** (peak_db / 20)
    fade = min(int(0.015 * SR), len(buf) // 4)
    buf[-fade:] *= np.linspace(1, 0, fade)
    path = ROOT / rel
    path.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(path), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((np.clip(buf, -1, 1) * 32767).astype("<i2").tobytes())


# --- Class hit-confirms ---------------------------------------------------------------------------

def _t(d: float) -> np.ndarray:
    return np.arange(int(d * SR)) / SR


def _partials(f: float, ratios, d: float, decay: float) -> np.ndarray:
    t = _t(d)
    return sum(a * np.sin(2 * np.pi * f * r * t) * np.exp(-t * decay * (0.7 + 0.3 * r)) for r, a in ratios)


def _sweep(f0: float, f1: float, d: float) -> np.ndarray:
    t = _t(d)
    return np.sin(2 * np.pi * np.cumsum(f0 * (f1 / f0) ** (t / d)) / SR)


def _noise(d: float, lo: float, hi: float, seed: int) -> np.ndarray:
    return band_noise(int(d * SR), lo, hi, seed)


def _env(d: float, attack: float, decay: float) -> np.ndarray:
    t = _t(d)
    return np.minimum(t / attack, 1) * np.exp(-t * decay)


def _mix(d: float, parts) -> np.ndarray:
    buf = np.zeros(int(d * SR))
    for sig, at, g in parts:
        place(buf, sig, int(at * SR), g)
    return buf


def hit_stoker() -> np.ndarray:
    d = 0.22
    clank = _partials(180, [(1, 1), (2.7, .6), (4.1, .35)], d, 25)
    hiss = _noise(0.18, 2500, 6000, 11) * _env(0.18, 0.01, 18)
    return _mix(d, [(clank, 0, 1), (hiss, 0.02, .45)])


def hit_kitchen_witch() -> np.ndarray:
    d = 0.2
    t = _t(d)
    bonk = (np.sin(2 * np.pi * np.cumsum(620 * (1 - .08 * np.minimum(t / .05, 1))) / SR)
            + .5 * np.sin(2 * np.pi * 620 * 1.52 * t)) * _env(d, .002, 22)
    blip = _sweep(300, 900, 0.05) * _env(0.05, .005, 30)
    return _mix(d, [(bonk, 0, 1), (blip, 0.08, .5)])


def hit_affineur() -> np.ndarray:
    d = 0.18
    thwack = _noise(0.08, 80, 700, 21) * _env(0.08, .002, 40)
    twang = _sweep(420, 300, 0.16) * _env(0.16, .002, 20)
    return _mix(d, [(thwack, 0, 1), (twang, 0.01, .55)])


def hit_lamplighter() -> np.ndarray:
    d = 0.25
    whoomp = _noise(0.25, 200, 900, 31) * _env(0.25, .02, 14)
    tink = _partials(1320, [(1, 1), (2.76, .3)], 0.12, 40)
    return _mix(d, [(whoomp, 0, 1), (tink, 0.03, .45)])


def hit_lockkeeper() -> np.ndarray:
    d = 0.24
    click = _noise(0.04, 800, 2500, 41) * _env(0.04, .001, 120)
    thump = _partials(110, [(1, 1), (2, .3)], 0.2, 18)
    slosh = _noise(0.16, 150, 700, 42) * np.sin(np.pi * np.clip(_t(0.16) / 0.16, 0, 1))
    return _mix(d, [(click, 0, 1), (click, 0.05, .8), (thump, 0, .9), (slosh, 0.07, .35)])


def hit_bellringer() -> np.ndarray:
    d = 0.28
    # E-flat 4: below the Layered pop's status notes (D5 to D6), so the two never blur
    return _partials(311, [(1, 1), (2.0, .5), (2.76, .4), (5.4, .15)], d, 12)


def hit_scrap_shepherd() -> np.ndarray:
    d = 0.2
    tin = _partials(1050, [(1, 1), (1.6, .7), (2.3, .5)], 0.08, 50)
    knock = _partials(240, [(1, 1)], 0.06, 60)
    return _mix(d, [(tin, 0, 1), (tin, 0.035, .7), (tin, 0.07, .5), (knock, 0, .6)])


def hit_underwriter() -> np.ndarray:
    d = 0.2
    stamp = _partials(120, [(1, 1), (1.5, .3)], 0.12, 30)
    paper = _noise(0.03, 1000, 3000, 51) * _env(0.03, .001, 90)
    ching = _partials(1180, [(1, 1), (2.4, .4)], 0.14, 30)
    return _mix(d, [(stamp, 0, 1), (paper, 0, .7), (ching, 0.03, .35)])


def hit_notary_of_the_deep() -> np.ndarray:
    d = 0.18
    t = _t(0.1)
    scratch = _noise(0.1, 2000, 5000, 61) * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 60 * t))) * np.exp(-t * 15)
    plip = _sweep(500, 200, 0.05) * _env(0.05, .002, 40)
    return _mix(d, [(scratch, 0, .6), (plip, 0.09, 1)])


def hit_the_half_drowned() -> np.ndarray:
    d = 0.26
    t = _t(0.22)
    slap = _noise(0.08, 200, 1500, 71) * _env(0.08, .001, 35)
    gurgle = np.sin(2 * np.pi * np.cumsum(180 * (1 + .4 * np.sin(2 * np.pi * 30 * t))) / SR) * np.exp(-t * 12)
    return _mix(d, [(slap, 0, 1), (gurgle, 0.02, .7)])


HITS: dict[str, tuple] = {
    "stoker": (hit_stoker, "shovel clank on iron with a puff of steam"),
    "kitchen_witch": (hit_kitchen_witch, "ladle bonk on a pot, then a bubble"),
    "affineur": (hit_affineur, "dull rind thwack with a cheese-wire twang"),
    "lamplighter": (hit_lamplighter, "gas whoomp with a glass tink"),
    "lockkeeper": (hit_lockkeeper, "double latch clack, iron thump, splash of canal water"),
    "bellringer": (hit_bellringer, "bronze handbell ding (E-flat 4), short"),
    "scrap_shepherd": (hit_scrap_shepherd, "tin rattle of three quick clinks on a crook knock"),
    "underwriter": (hit_underwriter, "ledger stamp thump, paper snap, soft coin ching"),
    "notary_of_the_deep": (hit_notary_of_the_deep, "quill scratch, then an ink plip"),
    "the_half_drowned": (hit_the_half_drowned, "wet brine slap with a gurgle"),
}


# --- Audit ----------------------------------------------------------------------------------------

def features(buf: np.ndarray) -> np.ndarray:
    spec = np.abs(np.fft.rfft(buf[:NB] if len(buf) > NB else buf))
    f = np.fft.rfftfreq(min(len(buf), NB), 1 / SR)
    edges = np.geomspace(30, 8000, 25)
    bands = np.array([spec[(f >= lo) & (f < hi)].sum() + 1e-9 for lo, hi in zip(edges[:-1], edges[1:])])
    bands = np.log(bands / bands.sum())
    frame = int(0.01 * SR)
    seg = buf[:NB] if len(buf) > NB else buf
    rms = np.sqrt(np.mean(seg[: len(seg) // frame * frame].reshape(-1, frame) ** 2, axis=1))
    mod = np.abs(np.fft.rfft(rms - rms.mean(), n=256))[1:33]
    mod = mod / (mod.sum() or 1) * 10
    return np.concatenate([bands / 3, mod])


def audit(sounds: dict[str, np.ndarray]) -> None:
    keys = list(sounds)
    feats = {k: features(sounds[k]) for k in keys}
    pairs = sorted((float(np.linalg.norm(feats[a] - feats[b])), a, b)
                   for i, a in enumerate(keys) for b in keys[i + 1:])
    print("closest pairs (feature distance):")
    print(f"  median {pairs[len(pairs) // 2][0]:.2f}")
    for dist, a, b in pairs[:8]:
        print(f"  {dist:6.2f}  {a}  ~  {b}")
    for k, buf in sounds.items():
        if len(buf) == NT:
            body = np.sqrt(np.mean(buf[:NB] ** 2))
            esc = np.sqrt(np.mean(buf[NB:] ** 2))
            if esc <= body:
                print(f"  WARNING {k}: escalation not louder ({20 * np.log10(esc / body):+.1f} dB)")


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", default="")
    ap.add_argument("--audit", action="store_true")
    args = ap.parse_args()
    only = {s for s in args.only.split(",") if s}
    sounds: dict[str, np.ndarray] = {}
    for monster, intent, kind, variant in intent_list():
        if only and intent not in only and monster not in only:
            continue
        buf = windup(monster, intent, kind, variant)
        sounds[f"{monster}/{intent}"] = buf
        save(f"{WINDUP_DIR}/{monster}/{intent}.wav", buf, WINDUP_PEAK_DB)
    for cls, (fn, _desc) in HITS.items():
        if only and cls not in only:
            continue
        buf = fn()
        assert len(buf) < 0.3 * SR, cls
        sounds[f"hit/{cls}"] = buf
        save(f"{HIT_DIR}/{cls}.wav", buf, HIT_PEAK_DB)
    print(f"wrote {len(sounds)} sounds")
    if args.audit:
        audit(sounds)


if __name__ == "__main__":
    main()
