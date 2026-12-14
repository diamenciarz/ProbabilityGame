"""Night 1 boss-approach cue: the wrong Bell's toll under the water, before Old Gloam.

Run: python3 tools/art/gen_approach_music.py   (needs numpy and ffmpeg with libvorbis)

Writes assets/music/night1/approach.ogg (stereo OGG Vorbis, 25.0 s: 5 Bells of 5 s at 96 BPM in D minor,
the Night 1 music's tempo, key and Bell grid). Built from gen_music.py's instruments, like intro.ogg.

- The wrong Bell: the Constant's low D toll with cracked, detuned partials (the boss stem's bell),
  heard through water (low-passed, with a slow pitch sag), striking late: 0.4 s behind the Bell grid on
  the first Bell and later each Bell, with a smeared echo.
- The Leviathan's drone from the intro (D1 and A1, a sub rumble, a 10 s breath), and muffled canal water.
- The last Bell (20 to 25 s) rises out of the water: the toll lands on the beat, a low brass A swells and
  the boss stem's toms play their pickup (beats 3.5 and 3.75 of the last bar), so the cue ends on the
  dominant of boss.ogg's first chord, D minor, on the Bell grid. Its last Bell is level-matched to the
  Night loop with the boss layer (night + boss stems), which plays from the boss fight's first Bell.
"""
from __future__ import annotations

import numpy as np

import gen_music as M

SR = M.SR
BELL = M.BELL_SECONDS      # 5.0 s
BEAT = M.BEAT              # 0.625 s
BELLS = 5
LENGTH = BELL * BELLS      # 25.0 s
LATE = 0.4                 # the wrong toll's lateness on the first Bell, in seconds
LATE_STEP = 0.22           # and how much later each Bell
OUT_NAME = "approach"
PEAK = 0.78
CRACKED = ((0.5, .6), (1, 1), (1.07, .8), (1.33, .5), (2.21, .4), (3.1, .2))   # the boss stem's cracked bell


class Cue:
    def __init__(self) -> None:
        self.buf = np.zeros((int(LENGTH * SR), 2))

    def add(self, t: float, sig: np.ndarray, gain: float = 1.0, pan: float = 0.0) -> None:
        i = int(round(t * SR))
        n = min(len(sig), len(self.buf) - i)
        if n <= 0:
            return
        left, right = np.cos((pan + 1) * np.pi / 4), np.sin((pan + 1) * np.pi / 4)
        self.buf[i:i + n, 0] += sig[:n] * gain * left
        self.buf[i:i + n, 1] += sig[:n] * gain * right


def underwater(sig: np.ndarray, width: int = 24) -> np.ndarray:
    """Muffle: a box low-pass twice over (about 900 Hz and falling), as if heard through the canal."""
    return M.smooth(M.smooth(sig, width), width)


def wrong_toll(c: Cue) -> None:
    for b in range(BELLS):
        last = b == BELLS - 1
        t = b * BELL + (0.0 if last else LATE + LATE_STEP * b)
        toll = M.bell(M.hz(12) * (0.985 if not last else 1.0), 4.8, 0.6, CRACKED)
        sag = 1 - 0.02 * np.minimum(M.t_(len(toll) / SR) / 3, 1)            # the pitch sinks as it rings
        idx = np.minimum((np.cumsum(sag)).astype(int), len(toll) - 1)
        toll = toll[idx]
        if last:
            c.add(t, toll, 0.9, 0.0)                                          # out of the water, on the beat
        else:
            c.add(t, underwater(toll), 0.75, 0.0)
            c.add(t + 0.37, underwater(toll, 40), 0.25, -0.5)                 # smeared echo off the quay walls
            c.add(t + 0.61, underwater(toll, 60), 0.15, 0.5)


def leviathan(c: Cue) -> None:
    t = M.t_(LENGTH)
    breath = 0.55 + 0.45 * np.sin(2 * np.pi * t / (2 * BELL) - np.pi / 2) ** 2
    d1 = M.hz(-12) * (1 + 0.003 * np.sin(2 * np.pi * 0.07 * t))
    drone = (np.sin(2 * np.pi * np.cumsum(d1) / SR) + 0.6 * np.sin(2 * np.pi * np.cumsum(d1 * 1.5) / SR)
             + 0.35 * np.sin(2 * np.pi * np.cumsum(d1 * 2) / SR))
    rumble = M.smooth(M.noise(LENGTH), 400) * 6
    sig = (drone * 0.8 + rumble * 0.5) * breath
    c.add(0, sig, 0.24, -0.1)
    c.add(0, np.roll(sig, int(0.03 * SR)), 0.24, 0.1)


def water(c: Cue) -> None:
    n = int(LENGTH * SR)
    for ch, pan in ((0, -0.6), (1, 0.6)):
        w = np.cumsum(M.rng.uniform(-1, 1, n))
        w -= M.smooth(w, 2001)
        w /= np.max(np.abs(w)) or 1
        swell = 0.6 + 0.4 * np.sin(2 * np.pi * np.arange(n) / SR / (BELL * (2 + ch)) + ch)
        c.add(0, underwater(w, 30) * swell, 0.35, pan)


def rise(c: Cue) -> None:
    """The last Bell: a low brass A swelling and the boss toms' pickup into boss.ogg's first Bell."""
    t0 = (BELLS - 1) * BELL
    for k, iv in enumerate((7, 14, 19)):  # A, E, A: the dominant, open
        c.add(t0 + 0.5, M.tone(M.hz(iv), BELL - 0.5, M.BRASS, a=3.2, r=0.3), 0.16, (-0.3, 0.0, 0.3)[k])
    tb = t0 + 4 * BEAT
    for beat, fq in ((0, 70), (2, 70), (3.5, 95), (3.75, 110)):
        c.add(tb + beat * BEAT, M.thud(fq, 0.5, 9), 0.4 + 0.1 * (beat > 3), -0.1)


def render() -> np.ndarray:
    c = Cue()
    water(c)
    leviathan(c)
    wrong_toll(c)
    rise(c)
    return c.buf


def main() -> None:
    buf = render()
    M.write_ogg(OUT_NAME, buf, PEAK / max(np.max(np.abs(buf)), 1e-9), fade_ms=150)
    print(f"approach cue of {LENGTH:g} s ({BELLS} Bells at {M.BPM:g} BPM) written to assets/music/night1/{OUT_NAME}.ogg")


if __name__ == "__main__":
    main()
