"""Night 1 music: four looping stems that share tempo and length, plus phase stings.

Run: python3 tools/art/gen_music.py   (needs numpy and ffmpeg with libvorbis)

Tempo is 96 BPM, so one Bell (5 s) is 8 beats, 2 bars of 4/4. The loop is 20 Bells
(100 s). Every stem has a bell accent or a rest on each Bell downbeat, so a phase change
can restart the layers on the next Bell. If the Bell length changes, change BELL_SECONDS
here and in ui/audio/night_music.gd (NightMusic.BELL_SECONDS) and regenerate.

Stems (assets/music/night1/, OGG Vorbis, stereo):
- ambience: canal water, wind, creaking moorings and far drips. Plays alone during a phase break.
- night: the Night 1 loop. Low drone, plucked bass, clockwork ticks, soft brass,
  a whole-tone "witch" voice and a tubular bell on every Bell downbeat.
- boss: Old Gloam's layer on top of night: toms, brass stabs, a cracked low bell on each Bell.
- peal: the Last Peal intensity layer on top of both: fast bell arpeggios and tremolo strings.
Stings: sting_cracked, sting_last_peal, sting_defeated.
"""
from __future__ import annotations

import subprocess
import tempfile
import wave
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/music/night1"
SR = 44100
BPM = 96.0
BEAT = 60.0 / BPM            # 0.625 s
BEATS_PER_BELL = 8
BELL_SECONDS = BEAT * BEATS_PER_BELL   # 5.0 s
BELLS = 20
LOOP = BELL_SECONDS * BELLS  # 100 s
TAIL = 6.0                   # rendered past the end and folded back to the start
rng = np.random.default_rng(96)

# D minor with a Phrygian edge. One chord per Bell, 4-Bell cycle.
D2 = 73.42
def hz(semis_from_d2: float) -> float:
    return D2 * 2 ** (semis_from_d2 / 12)

CHORDS = [  # (root semitones above D2, chord tones above root)
    (0, (0, 3, 7)),     # Dm
    (-4, (0, 4, 7)),    # Bb
    (5, (0, 3, 7)),     # Gm
    (7, (0, 4, 7)),     # A
    (0, (0, 3, 7)),     # Dm
    (3, (0, 4, 7)),     # F
    (1, (0, 4, 7)),     # Eb (Phrygian b2)
    (7, (0, 4, 7)),     # A
]


def chord(bell: int) -> tuple[int, tuple[int, ...]]:
    return CHORDS[bell % len(CHORDS)]


class Mix:
    def __init__(self) -> None:
        self.buf = np.zeros((int((LOOP + TAIL) * SR), 2))

    def add(self, t: float, sig: np.ndarray, gain: float = 1.0, pan: float = 0.0) -> None:
        i = int(round(t * SR))
        n = min(len(sig), len(self.buf) - i)
        if n <= 0:
            return
        left, right = np.cos((pan + 1) * np.pi / 4), np.sin((pan + 1) * np.pi / 4)
        self.buf[i:i + n, 0] += sig[:n] * gain * left
        self.buf[i:i + n, 1] += sig[:n] * gain * right

    def looped(self) -> np.ndarray:
        n = int(LOOP * SR)
        out = self.buf[:n].copy()
        out[:len(self.buf) - n] += self.buf[n:]
        return out


def t_(d: float) -> np.ndarray:
    return np.arange(int(d * SR)) / SR


def adsr(d: float, a: float, r: float) -> np.ndarray:
    n = int(d * SR)
    e = np.ones(n)
    na, nr = max(1, int(a * SR)), max(1, int(r * SR))
    e[:na] = np.linspace(0, 1, na)
    e[-nr:] *= np.linspace(1, 0, nr)
    return e


def tone(f: float, d: float, harm=((1, 1.0),), a: float = 0.02, r: float = 0.2, vib: float = 0.0, vib_hz: float = 5.0) -> np.ndarray:
    t = t_(d)
    phase = 2 * np.pi * f * (t + (vib / (2 * np.pi * vib_hz)) * np.sin(2 * np.pi * vib_hz * t) if vib else t)
    s = sum(amp * np.sin(n * phase) for n, amp in harm)
    return s * adsr(d, a, r)


def bell(f: float, d: float, decay: float, parts=((0.5, .5), (1, 1), (2.0, .5), (2.76, .4), (5.4, .2), (8.9, .08))) -> np.ndarray:
    t = t_(d)
    s = sum(a * np.sin(2 * np.pi * f * p * t) * np.exp(-t * decay * (0.6 + p * 0.25)) for p, a in parts)
    s[:int(0.002 * SR)] *= np.linspace(0, 1, int(0.002 * SR))
    return s


def noise(d: float) -> np.ndarray:
    return rng.uniform(-1, 1, int(d * SR))


def smooth(x: np.ndarray, width: int) -> np.ndarray:
    k = np.ones(width) / width
    return np.convolve(x, k, mode="same")


def thud(f0: float, d: float, decay: float) -> np.ndarray:
    t = t_(d)
    f = f0 * (1 + 1.5 * np.exp(-t * 30))
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * decay)


def pluck(f: float, d: float) -> np.ndarray:
    t = t_(d)
    return (np.sin(2 * np.pi * f * t) + 0.5 * np.sin(4 * np.pi * f * t) + 0.25 * np.sin(6 * np.pi * f * t)) * np.exp(-t * 6) * adsr(d, 0.004, 0.05)


BRASS = ((1, 1), (2, .7), (3, .5), (4, .35), (5, .22), (6, .14), (7, .08))
STRINGS = ((1, 1), (2, .5), (3, .33), (4, .25), (5, .2), (6, .16))


# ------------------------------------------------------------------ stems

def stem_night() -> np.ndarray:
    m = Mix()
    for b in range(BELLS + 1):
        t0 = b * BELL_SECONDS
        root, tones = chord(b)
        # drone pad: chord in a low voicing with a slow swell, crossfading Bell to Bell
        for k, iv in enumerate(tones):
            f = hz(root + iv + (12 if iv else 0))
            m.add(t0, tone(f, BELL_SECONDS + 1.0, ((1, 1), (2, .3), (3, .12)), a=1.2, r=1.2, vib=0.002, vib_hz=0.3 + k * 0.1), 0.07, (-0.4, 0.0, 0.4)[k])
        m.add(t0, tone(hz(root - 12 if root > 4 else root), BELL_SECONDS + 1.0, ((1, 1), (2, .5)), a=0.8, r=1.0), 0.10)
        # tubular bell accent on the Bell downbeat
        m.add(t0, bell(hz(root + 24), 4.5, 0.8), 0.22, 0.15)
        # plucked bass ostinato: 1, 2+, 3, 4 of each bar
        for bar in range(2):
            for beat, interval in ((0, 0), (1.5, 7), (2, 0), (3, 12 if bar else 10)):
                m.add(t0 + (bar * 4 + beat) * BEAT, pluck(hz(root + interval), 0.6), 0.16, -0.2)
        # clockwork ticks on 8ths, accent on beats
        for e in range(16):
            click = np.sin(2 * np.pi * (3400 if e % 2 else 2600) * t_(0.02)) * np.exp(-t_(0.02) * 300)
            m.add(t0 + e * BEAT / 2, click, 0.035 if e % 2 else 0.05, 0.5)
        # soft brass on every other Bell: the third and fifth, swelling
        if b % 2 == 1:
            for k, iv in enumerate(tones[1:]):
                m.add(t0 + 2 * BEAT, tone(hz(root + iv + 12), 5 * BEAT, BRASS, a=0.6, r=0.8, vib=0.003, vib_hz=4.5), 0.05, (-0.3, 0.3)[k])
        # witch voice: whole-tone wander, 2 notes per Bell, on 4 of every 8 Bells
        if b % 8 in (2, 3, 6, 7):
            for k in range(2):
                step = (b * 3 + k * 5) % 6
                f = hz(24 + 2 * step)
                m.add(t0 + (1 + 4 * k) * BEAT, tone(f, 3.4 * BEAT, ((1, 1), (2, .08)), a=0.35, r=0.6, vib=0.012, vib_hz=5.5), 0.06, 0.35 - 0.7 * k)
    return m.looped()


def stem_boss() -> np.ndarray:
    m = Mix()
    for b in range(BELLS + 1):
        t0 = b * BELL_SECONDS
        root, tones = chord(b)
        # cracked low bell on the Bell downbeat: detuned partials
        m.add(t0, bell(hz(root), 4.0, 0.9, ((0.5, .6), (1, 1), (1.07, .8), (1.33, .5), (2.21, .4), (3.1, .2))), 0.22)
        for bar in range(2):
            tb = t0 + bar * 4 * BEAT
            # toms: 1, 3, 4+, and a pickup in bar 2
            for beat, f in ((0, 70), (2, 70), (3.5, 95)) + (((3.75, 110),) if bar else ()):
                m.add(tb + beat * BEAT, thud(f, 0.5, 9), 0.28, -0.1)
            # brass stabs, syncopated
            for beat in (0.5, 2.5) if bar == 0 else (0.5, 1.5, 3):
                stab = tone(hz(root + 12), 0.28, BRASS, a=0.01, r=0.12)
                m.add(tb + beat * BEAT, stab, 0.14, 0.25)
                m.add(tb + beat * BEAT, tone(hz(root + tones[2] + 12), 0.28, BRASS, a=0.01, r=0.12), 0.09, -0.25)
            # shaker 16ths
            for s in range(16):
                sh = np.diff(noise(0.05), prepend=0) * np.exp(-t_(0.05) * 70)
                m.add(tb + s * BEAT / 4, sh, 0.03 if s % 4 else 0.05, 0.6)
        # low brass drone under the boss
        m.add(t0, tone(hz(root), BELL_SECONDS + 0.6, BRASS, a=0.5, r=0.6), 0.05)
    return m.looped()


def stem_peal() -> np.ndarray:
    m = Mix()
    for b in range(BELLS + 1):
        t0 = b * BELL_SECONDS
        root, tones = chord(b)
        # fast bell arpeggio in 16ths across two octaves
        notes = [root + iv + 24 + 12 * o for o in (0, 1) for iv in tones]
        for s in range(32):
            f = hz(notes[(s * 2 + (s // 8)) % len(notes)])
            m.add(t0 + s * BEAT / 4, bell(f, 0.6, 7, ((1, 1), (2.0, .3), (2.76, .25), (5.4, .08))), 0.07 if s % 4 else 0.11, (s % 5) / 2.5 - 0.8)
        # tremolo strings on the chord
        for k, iv in enumerate(tones):
            sig = tone(hz(root + iv + 12), BELL_SECONDS + 0.3, STRINGS, a=0.15, r=0.3, vib=0.004, vib_hz=6)
            sig *= 0.6 + 0.4 * np.sin(2 * np.pi * (BPM / 60 * 4) * t_(len(sig) / SR)) ** 2
            m.add(t0, sig, 0.05, (-0.5, 0.0, 0.5)[k])
        # a big high bell on the downbeat
        m.add(t0, bell(hz(root + 36), 3.0, 1.4), 0.18, -0.15)
    return m.looped()


def stem_ambience() -> np.ndarray:
    m = Mix()
    n = int((LOOP + TAIL) * SR)
    # canal water: brown-ish noise with slow swells, one per stereo side
    for ch, pan in ((0, -0.6), (1, 0.6)):
        w = np.cumsum(rng.uniform(-1, 1, n))
        w -= smooth(w, 2001)
        w /= np.max(np.abs(w)) or 1
        swell = 0.6 + 0.4 * np.sin(2 * np.pi * np.arange(n) / SR / (BELL_SECONDS * (2 + ch)) + ch)
        m.add(0, w * swell, 0.6, pan)
    # wind: smoothed noise with a long envelope
    wind = smooth(rng.uniform(-1, 1, n), 60)
    wind *= 0.5 + 0.5 * np.sin(2 * np.pi * np.arange(n) / SR / 25.0) ** 2
    m.add(0, wind / (np.max(np.abs(wind)) or 1), 0.3)
    # drips and creaks
    for _ in range(70):
        t = rng.uniform(0, LOOP)
        f = rng.uniform(900, 1700)
        drip = np.sin(2 * np.pi * np.cumsum(f * (1 + 0.6 * np.exp(-t_(0.12) * 40))) / SR) * np.exp(-t_(0.12) * 35)
        m.add(t, drip, 0.05, rng.uniform(-0.9, 0.9))
    for _ in range(14):
        t = rng.uniform(0, LOOP)
        f = rng.uniform(140, 260)
        d = rng.uniform(0.4, 0.9)
        creak = np.sin(2 * np.pi * np.cumsum(f + 25 * np.sin(2 * np.pi * 9 * t_(d))) / SR) * adsr(d, 0.1, 0.3)
        creak *= np.sign(np.sin(2 * np.pi * 31 * t_(d))) * 0.5 + 0.5
        m.add(t, creak, 0.03, rng.uniform(-0.8, 0.8))
    return m.looped()


# ------------------------------------------------------------------ stings

def sting_cracked() -> np.ndarray:
    m = Mix()
    off = ((0.5, .6), (1, 1), (1.07, .9), (1.33, .5), (2.21, .4), (3.1, .2))
    m.add(0, bell(hz(5), 4.0, 0.9, off), 0.6)
    m.add(0, noise(0.3) * np.exp(-t_(0.3) * 14), 0.25)
    for k, iv in enumerate((0, 1, 6)):  # a cluster falling a semitone
        m.add(0.05, tone(hz(12 + iv), 2.2, BRASS, a=0.02, r=1.0), 0.12, (-0.4, 0, 0.4)[k])
    return m.buf[:int(4.0 * SR)]


def sting_last_peal() -> np.ndarray:
    m = Mix()
    surge = smooth(noise(1.6), 30) * adsr(1.6, 1.2, 0.3)
    m.add(0, surge, 0.4)
    for k in range(8):
        m.add(0.4 + k * BEAT / 4, bell(hz(29 + (0, 3, 7, 12)[k % 4]), 0.8, 5), 0.2, (k % 3) / 1.5 - 0.6)
    m.add(1.65, bell(hz(17), 2.5, 1.0), 0.5)
    return m.buf[:int(4.0 * SR)]


def sting_defeated() -> np.ndarray:
    m = Mix()
    m.add(0, bell(hz(0), 5.0, 0.6), 0.5)
    for k, iv in enumerate((12, 16, 19, 24)):  # D major: the bell in tune at last
        m.add(0.6 + k * 0.15, tone(hz(iv + 12), 3.8, BRASS, a=0.3, r=1.6), 0.1, (k - 1.5) / 2)
        m.add(0.6 + k * 0.15, bell(hz(iv + 24), 3.0, 1.2), 0.12, (1.5 - k) / 2)
    return m.buf[:int(5.5 * SR)]


# ------------------------------------------------------------------ output

def write_ogg(name: str, buf: np.ndarray, scale: float, fade_ms: float = 0.0) -> None:
    buf = buf * scale
    if fade_ms:
        n = int(fade_ms / 1000 * SR)
        buf[-n:] *= np.linspace(1, 0, n)[:, None]
    OUT.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as td:
        wav = Path(td) / f"{name}.wav"
        with wave.open(str(wav), "wb") as w:
            w.setnchannels(2)
            w.setsampwidth(2)
            w.setframerate(SR)
            w.writeframes((np.clip(buf, -1, 1) * 32767).astype("<i2").tobytes())
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(wav), "-c:a", "libvorbis", "-q:a", "3",
                        str(OUT / f"{name}.ogg")], check=True)


def main() -> None:
    stems = {"night": stem_night(), "boss": stem_boss(), "peal": stem_peal(), "ambience": stem_ambience()}
    # one gain for every stem so the layers keep their balance when stacked
    stacked = stems["night"] + stems["boss"] + stems["peal"] + stems["ambience"]
    scale = 0.89 / max(np.max(np.abs(stacked)), 1e-9)
    for name, buf in stems.items():
        write_ogg(name, buf, scale)
    for name, buf in (("sting_cracked", sting_cracked()), ("sting_last_peal", sting_last_peal()), ("sting_defeated", sting_defeated())):
        write_ogg(name, buf, 0.8 / max(np.max(np.abs(buf)), 1e-9), fade_ms=300)
    print(f"{len(stems)} stems of {LOOP:g} s ({BELLS} Bells at {BPM:g} BPM) and 3 stings written to {OUT.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
