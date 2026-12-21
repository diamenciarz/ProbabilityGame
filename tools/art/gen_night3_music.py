"""Night 3 (the Chancery Cut) combat music: four looping stems and two stings.

Run: python3 tools/art/gen_night3_music.py
     (needs numpy, and ffmpeg with libvorbis)

Does not write intro.ogg or approach.ogg (those cues live with the Night 3 art pass).
Stereo OGG Vorbis, 44.1 kHz, 96 BPM in D Dorian / D minor, 5 s Bell grid:

- ambience, night, boss, peal: 100 s (20 Bells), same length and tempo as Nights 1 and 2,
  so NightMusic can fade layers on a Bell downbeat. Gain keeps the stacked mix under
  0 dBFS; stem peaks sit near -6.5 to -5.5 dBFS after Vorbis encode.
- phase_sting.ogg (~4 s): brass stamp and Closing Bell swell for Auditor phase shifts.
- boss_defeated.ogg (~6.5 s): ledger-seal crack and resolving brass/bell cadence.

Fixed seed, so reruns give identical files.
"""
from __future__ import annotations

import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
import gen_music as M

ROOT = Path(__file__).resolve().parents[2]

SR = M.SR
BELL = M.BELL_SECONDS
BEAT = M.BEAT
LOOP = M.LOOP
BELLS = M.BELLS
OUT = ROOT / "assets/music/night3"
COMBAT_STEMS = ("ambience", "night", "boss", "peal")
COMBAT_STINGS = ("phase_sting", "boss_defeated")
# Closing Bell: civic C-sharp, a little under the Constant's D (same as the Night 3 art pass).
CLOSING_HZ = 277.0
STING_PEAK = 10 ** (-2.2 / 20)      # about -2.2 dBFS, inside -3 to -1.5
rng = np.random.default_rng(3904)

# D Dorian with a minor colour: one chord per Bell, 8-Bell cycle.
CHORDS = [
    (0, (0, 3, 7)),     # Dm
    (5, (0, 4, 7)),     # G  (Dorian major IV)
    (-2, (0, 4, 7)),    # C
    (7, (0, 3, 7)),     # Am
    (0, (0, 3, 7)),     # Dm
    (2, (0, 3, 7)),     # Em
    (5, (0, 4, 7)),     # G
    (7, (0, 4, 7)),     # A
]


def chord(bell: int) -> tuple[int, tuple[int, ...]]:
    return CHORDS[bell % len(CHORDS)]


def t_(d: float) -> np.ndarray:
    return np.arange(int(d * SR)) / SR


def env(d: float, a: float, dec: float) -> np.ndarray:
    t = t_(d)
    return np.minimum(t / max(a, 1e-4), 1.0) * np.exp(-t * dec)


def noise(d: float) -> np.ndarray:
    return rng.uniform(-1, 1, int(d * SR))


def muffle(sig: np.ndarray, width: int = 24) -> np.ndarray:
    return M.smooth(M.smooth(sig, width), width)


def closing_bell(d: float = 3.0, f: float = CLOSING_HZ) -> np.ndarray:
    t = t_(d)
    parts = ((0.5, .4), (1, 1), (2.0, .45), (2.76, .4), (5.4, .18))
    s = sum(a * np.sin(2 * np.pi * f * r * t) * np.exp(-t * 1.5 * (0.6 + 0.4 * r)) for r, a in parts)
    s[: int(0.002 * SR)] *= np.linspace(0, 1, int(0.002 * SR))
    return s


def escapement(bright: bool = False) -> np.ndarray:
    """Dry clockwork tick: a short high click plus a dull gear knock."""
    d = 0.028
    t = t_(d)
    click_hz = 4200.0 if bright else 3100.0
    click = np.sin(2 * np.pi * click_hz * t) * np.exp(-t * 280)
    knock = np.sin(2 * np.pi * (780 if bright else 540) * t) * np.exp(-t * 90)
    grit = noise(d) * np.exp(-t * 160)
    return click * 0.7 + knock * 0.45 + grit * 0.12


def press_thump(f0: float = 58.0) -> np.ndarray:
    """Stamping-press hit: low thud, wood slap, paper burst."""
    thud = M.thud(f0, 0.42, 8.5)
    slap = noise(0.06) * env(0.06, 0.0006, 55)
    paper = muffle(noise(0.18), 6) * env(0.18, 0.002, 18)
    out = np.zeros(int(0.42 * SR))
    out[: len(thud)] += thud
    out[: len(slap)] += slap * 0.55
    out[: len(paper)] += paper * 0.35
    return out


def brass_stamp() -> np.ndarray:
    """A clerk's brass stamp: metal clack and a short low ring."""
    d = 0.35
    t = t_(d)
    clack = noise(0.03) * env(0.03, 0.0004, 90)
    ring = (np.sin(2 * np.pi * 620 * t) + 0.4 * np.sin(2 * np.pi * 1240 * t)) * np.exp(-t * 14)
    body = M.thud(90, d, 12)
    out = np.zeros(int(d * SR))
    out[: len(clack)] += clack * 0.8
    out[: len(ring)] += ring * 0.55
    out[: len(body)] += body * 0.7
    return out


def scale_chime(f: float) -> np.ndarray:
    """Small brass balance-scale chime."""
    return M.bell(f, 0.7, 6.5, ((1, 1), (2.01, .35), (2.76, .22), (5.4, .08)))


def ink_hum(d: float, f: float) -> np.ndarray:
    t = t_(d)
    wobble = 1.0 + 0.004 * np.sin(2 * np.pi * 0.17 * t)
    return (np.sin(2 * np.pi * f * wobble * t) + 0.22 * np.sin(2 * np.pi * f * 2 * t)) * (
        0.82 + 0.18 * np.sin(2 * np.pi * 0.11 * t)
    )


def rain_bed(n: int) -> np.ndarray:
    """Canal rain: filtered noise plus sparse droplets."""
    hiss = M.smooth(rng.uniform(-1, 1, n), 8)
    hiss /= np.max(np.abs(hiss)) or 1
    drops = np.zeros(n)
    for _ in range(int(LOOP * 18)):
        i = int(rng.uniform(0, max(1, n - 2500)))
        f0 = rng.uniform(1400, 3800)
        k = int(rng.uniform(0.012, 0.03) * SR)
        tt = np.arange(k) / SR
        end = min(n, i + k)
        drops[i:end] += (np.sin(2 * np.pi * f0 * tt) * np.exp(-tt * 90) * rng.uniform(0.2, 1.0))[: end - i]
    return hiss * 0.55 + muffle(drops, 3) * 0.7


def stem_ambience() -> np.ndarray:
    """Chancery canal rain, distant counting-house clockwork, wet-ink stone hum."""
    m = M.Mix()
    n = int((LOOP + M.TAIL) * SR)
    t = np.arange(n) / SR
    for ch, pan in ((0, -0.55), (1, 0.55)):
        w = np.cumsum(rng.uniform(-1, 1, n))
        w -= M.smooth(w, 2001)
        w /= np.max(np.abs(w)) or 1
        swell = 0.55 + 0.45 * np.sin(2 * np.pi * t / (BELL * (2 + ch)) + ch)
        m.add(0, muffle(w, 26) * swell, 0.32, pan)
        rain = rain_bed(n)
        m.add(0, rain, 0.28, pan * 0.8)
    hum = ink_hum(n / SR, M.hz(-12))
    m.add(0, hum, 0.16, 0.0)
    m.add(0, ink_hum(n / SR, M.hz(0) * 0.5), 0.10, 0.15)
    # distant clockwork, quieter than the night stem's escapement
    for b in range(BELLS + 1):
        t0 = b * BELL
        for e in range(8):
            m.add(t0 + e * BEAT + 0.31, escapement(False), 0.045 if e == 3 else 0.022, 0.55 if e % 2 else -0.4)
        if b % 4 == 2:
            m.add(t0 + 3 * BEAT, muffle(closing_bell(2.4), 18), 0.04, 0.3)
    # Keep the bed's loudest moment off the Bell downbeat so stacked layers keep headroom.
    return m.looped()


def stem_night() -> np.ndarray:
    """Tense chamber/ledger pulse: escapement, bowed strings/harmonium, sparse scale chimes."""
    m = M.Mix()
    for b in range(BELLS + 1):
        t0 = b * BELL
        root, tones = chord(b)
        # harmonium / bowed pad
        for k, iv in enumerate(tones):
            f = M.hz(root + iv + (12 if iv else 0))
            m.add(
                t0,
                M.tone(f, BELL + 1.0, ((1, 1), (2, .22), (3, .18), (4, .08), (5, .06)), a=1.1, r=1.1, vib=0.002, vib_hz=0.25 + k * 0.08),
                0.055,
                (-0.4, 0.0, 0.4)[k],
            )
        m.add(t0, M.tone(M.hz(root - 12 if root > 4 else root), BELL + 1.0, ((1, 1), (2, .4), (3, .12)), a=0.7, r=1.0), 0.08)
        # low bowed line on the fifth
        m.add(t0, M.tone(M.hz(root + 7), BELL + 0.8, M.STRINGS, a=0.9, r=0.9, vib=0.003, vib_hz=4.0), 0.045, -0.25)
        # Closing Bell, dry, just after the downbeat so it does not stack with the boss press
        m.add(t0 + 0.04, closing_bell(3.6), 0.11, 0.18)
        m.add(t0 + 0.04, M.thud(M.hz(-12), 0.65, 6), 0.07)
        # ledger bass: root, fifth, octave
        for bar in range(2):
            for beat, interval in ((0, 0), (1.5, 7), (2, 0), (3, 12 if bar else 9)):
                m.add(t0 + (bar * 4 + beat) * BEAT, M.pluck(M.hz(root + interval), 0.5), 0.13, -0.22)
        # dry escapement on 8ths
        for e in range(16):
            m.add(t0 + e * BEAT / 2, escapement(e % 4 == 0), 0.09 if e % 2 else 0.16, 0.42)
        # sparse brass scale chimes
        if b % 2 == 1:
            m.add(t0 + 2 * BEAT, scale_chime(M.hz(root + tones[2] + 24)), 0.07, 0.35)
            m.add(t0 + 5 * BEAT, scale_chime(M.hz(root + 24)), 0.05, -0.3)
        if b % 4 == 3:
            for k, iv in enumerate(tones[1:]):
                m.add(
                    t0 + 4 * BEAT,
                    M.tone(M.hz(root + iv + 12), 4 * BEAT, M.BRASS, a=0.45, r=0.7, vib=0.003, vib_hz=4.0),
                    0.04,
                    (-0.3, 0.3)[k],
                )
    return m.looped()


def stem_boss() -> np.ndarray:
    """The Auditor's march: press-thump, dissonant brass ledger chords, mechanical ostinato."""
    m = M.Mix()
    for b in range(BELLS + 1):
        t0 = b * BELL
        root, tones = chord(b)
        m.add(t0 + 0.08, closing_bell(3.4, CLOSING_HZ * 0.985), 0.12)
        m.add(t0, M.tone(M.hz(root), BELL + 0.6, M.BRASS, a=0.45, r=0.55), 0.055)
        for bar in range(2):
            tb = t0 + bar * 4 * BEAT
            # Press lands just after the beat so its attack does not pile onto the other stems at t=0.
            for beat, f in ((0, 54), (2, 54), (3.5, 78)) + (((3.75, 96),) if bar else ()):
                m.add(tb + beat * BEAT + 0.03, press_thump(f), 0.42 if beat == 0 else 0.30, -0.08)
            # dissonant ledger chord: root, minor second, tritone
            for beat in (0.5, 2.5) if bar == 0 else (0.5, 1.5, 3):
                m.add(tb + beat * BEAT, M.tone(M.hz(root + 12), 0.32, M.BRASS, a=0.012, r=0.14), 0.13, 0.28)
                m.add(tb + beat * BEAT, M.tone(M.hz(root + 13), 0.28, M.BRASS, a=0.012, r=0.12), 0.07, -0.22)
                m.add(tb + beat * BEAT, M.tone(M.hz(root + 18), 0.26, M.BRASS, a=0.012, r=0.12), 0.06, 0.05)
            # mechanical ostinato: 16th ticks with a stamp on the bar
            for s in range(16):
                m.add(tb + s * BEAT / 4, escapement(s % 4 == 0), 0.04 if s % 4 else 0.07, 0.5)
            m.add(tb, brass_stamp(), 0.10, 0.2)
        # eight-arm pen ostinato: a dry pluck figure
        for s in range(8):
            iv = (0, 3, 7, 9, 7, 3, 0, 10)[s]
            m.add(t0 + s * BEAT, M.pluck(M.hz(root + iv + 12), 0.28), 0.07, (s % 3) / 2 - 0.5)
    return m.looped()


def stem_peal() -> np.ndarray:
    """Closing Bell climax: bell-tower counter-rhythm, driving strings and percussion."""
    m = M.Mix()
    for b in range(BELLS + 1):
        t0 = b * BELL
        root, tones = chord(b)
        notes = [root + iv + 24 + 12 * o for o in (0, 1) for iv in tones]
        # 16th bell arpeggio
        for s in range(32):
            f = M.hz(notes[(s * 3 + (s // 8)) % len(notes)])
            m.add(t0 + s * BEAT / 4, M.bell(f, 0.5, 7.2, ((1, 1), (2.0, .28), (2.76, .2), (5.4, .07))), 0.042 if s % 4 else 0.07, (s % 5) / 2.5 - 0.8)
        # counter-rhythm: Closing Bell on the off-beats of the Bell
        for k, off in enumerate((1.5, 3.0, 4.5, 6.5)):
            m.add(t0 + off * BEAT, closing_bell(1.6, CLOSING_HZ * (1.0 + 0.004 * k)), 0.11, -0.15 + 0.1 * k)
        # driving tremolo strings
        for k, iv in enumerate(tones):
            sig = M.tone(M.hz(root + iv + 12), BELL + 0.3, M.STRINGS, a=0.12, r=0.28, vib=0.004, vib_hz=6.2)
            sig *= 0.55 + 0.45 * np.sin(2 * np.pi * (M.BPM / 60 * 4) * t_(len(sig) / SR)) ** 2
            m.add(t0, sig, 0.038, (-0.5, 0.0, 0.5)[k])
        # driving press/toms
        for bar in range(2):
            tb = t0 + bar * 4 * BEAT
            for beat in (0, 1, 2, 3):
                m.add(tb + beat * BEAT + 0.05, press_thump(62 if beat % 2 == 0 else 84), 0.14, -0.12)
            for s in range(8):
                m.add(tb + s * BEAT / 2, escapement(True), 0.035, 0.45)
        # Counter-bell after the downbeat; the 16th arpeggio carries the peak later in the Bell.
        m.add(t0 + 0.12, closing_bell(2.6, CLOSING_HZ * 1.01), 0.10, -0.1)
        m.add(t0 + 0.18, M.bell(M.hz(root + 36), 2.6, 1.3), 0.28, 0.2)
    return m.looped()


def sting_phase() -> np.ndarray:
    """Auditor phase shift: brass stamp and Closing Bell swell."""
    length = 4.0
    m = M.Mix()
    m.add(0, brass_stamp(), 0.7)
    m.add(0.02, press_thump(50), 0.45)
    m.add(0.04, closing_bell(3.6, CLOSING_HZ * 0.97), 0.55)
    m.add(0.08, noise(0.18) * env(0.18, 0.0006, 22), 0.22)
    swell = M.smooth(noise(1.8), 20) * np.linspace(0.1, 1.0, int(1.8 * SR))
    m.add(0.15, swell, 0.18)
    for k, iv in enumerate((0, 1, 6)):
        m.add(0.06, M.tone(M.hz(12 + iv), 2.2, M.BRASS, a=0.02, r=0.95), 0.12, (-0.4, 0, 0.4)[k])
    m.add(0.9, closing_bell(2.8), 0.28, 0.15)
    return m.buf[: int(length * SR)]


def sting_defeated() -> np.ndarray:
    """Auditor down: ledger-seal crack and resolving brass/bell cadence."""
    length = 6.5
    m = M.Mix()
    crack = noise(0.22) * env(0.22, 0.0005, 16)
    m.add(0, crack, 0.45)
    m.add(0.02, brass_stamp(), 0.4)
    m.add(0.05, closing_bell(4.2), 0.38)
    m.add(0.12, M.thud(52, 1.6, 2.4), 0.28)
    # seal breaks, then the Constant rings in tune
    m.add(1.05, M.bell(M.hz(12), 4.2, 0.65), 0.42)
    for k, iv in enumerate((12, 15, 19, 24)):  # D major: the books close
        m.add(1.25 + k * 0.18, M.tone(M.hz(iv + 12), 4.0, M.BRASS, a=0.28, r=1.6), 0.09, (k - 1.5) / 2)
        m.add(1.25 + k * 0.18, M.bell(M.hz(iv + 24), 3.2, 1.15), 0.10, (1.5 - k) / 2)
    m.add(2.4, scale_chime(M.hz(36)), 0.12, 0.25)
    return m.buf[: int(length * SR)]


def _peak(buf: np.ndarray) -> float:
    return float(np.max(np.abs(buf)))


def _db(peak: float) -> float:
    return 20.0 * np.log10(max(peak, 1e-12))


def _fit_stem_peaks(stems: dict[str, np.ndarray]) -> dict[str, np.ndarray]:
    """Scale each stem into the -6 to -3.5 dBFS band, then trim together if the stack would clip."""
    targets = {
        "ambience": 10 ** (-4.8 / 20),
        "night": 10 ** (-4.5 / 20),
        "boss": 10 ** (-4.0 / 20),
        "peal": 10 ** (-4.2 / 20),
    }
    fitted = {name: buf * (targets[name] / max(_peak(buf), 1e-9)) for name, buf in stems.items()}
    stacked_peak = _peak(fitted["night"] + fitted["boss"] + fitted["peal"] + fitted["ambience"])
    # Leave headroom for Vorbis overshoot so the four stems can play together without clipping.
    if stacked_peak > 0.935:
        trim = 0.935 / stacked_peak
        fitted = {name: buf * trim for name, buf in fitted.items()}
    for name, buf in fitted.items():
        peak = _peak(buf)
        if peak >= 0.999:
            raise SystemExit(f"{name} clips at {peak:.4f}")
        print(f"  {name:16} peak {_db(peak):6.2f} dBFS")
    print(f"  {'stacked':16} peak {_db(_peak(fitted['night'] + fitted['boss'] + fitted['peal'] + fitted['ambience'])):6.2f} dBFS")
    return fitted


def write_music() -> list[str]:
    M.OUT = OUT
    OUT.mkdir(parents=True, exist_ok=True)
    print("Night 3 combat stems:")
    stems = _fit_stem_peaks({
        "ambience": stem_ambience(),
        "night": stem_night(),
        "boss": stem_boss(),
        "peal": stem_peal(),
    })
    written = []
    for name in COMBAT_STEMS:
        M.write_ogg(name, stems[name], 1.0)
        written.append(f"assets/music/night3/{name}.ogg")
    print("Night 3 stings:")
    for name, buf, fade in (("phase_sting", sting_phase(), 280), ("boss_defeated", sting_defeated(), 320)):
        peak = _peak(buf)
        scale = STING_PEAK / max(peak, 1e-9)
        M.write_ogg(name, buf, scale, fade_ms=fade)
        print(f"  {name:16} peak {_db(STING_PEAK):6.2f} dBFS  {len(buf) / SR:.2f} s")
        written.append(f"assets/music/night3/{name}.ogg")
    return written


def main() -> None:
    written = write_music()
    print(f"{len(written)} Night 3 combat tracks written to {OUT.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
