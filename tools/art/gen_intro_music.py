"""Night 1 story intro music: one 60 s cue under the eight intro panels.

Run: python3 tools/art/gen_intro_music.py   (needs numpy and ffmpeg with libvorbis)

Writes assets/music/night1/intro.ogg (stereo OGG Vorbis, 60.0 s, 12 Bells of 5 s at 96 BPM in
D minor, the Night 1 music's tempo, key and Bell grid). Built from gen_music.py's instruments.

- The Constant tolls on every Bell downbeat (0, 5, ... 55 s): a low bronze bell on D, the same
  5 s stroke the game Bell keeps.
- The Leviathan's drone: D1 and A1 with a sub rumble, breathing on a 10 s swell, entering quietly
  and full from the Leviathan panel (15 s).
- The Quiet Choir's wrong-tuned bells creep in from 24 s: small bells a quarter-tone sharp, struck
  off the beat and drifting later each Bell, louder through the Choir and Precentor panels (39 to
  54 s), then gone for the bridge.
- The bridge (54 to 60 s) clears to the Constant, the plucked bass and the clockwork ticks of the
  Night 1 loop on an A chord, so the cue ends on the dominant of the Night loop's opening D minor:
  the Night 1 music starts cleanly on its first Bell after the cue's last beat.
"""
from __future__ import annotations

import numpy as np

import gen_music as M

SR = M.SR
BELL = M.BELL_SECONDS      # 5.0 s
BEAT = M.BEAT              # 0.625 s
BELLS = 12
LENGTH = BELL * BELLS      # 60.0 s
CHOIR_FROM = 24.0          # first wrong bell
CHOIR_LOUD = 39.0          # the Choir panel
BRIDGE = 54.0              # the bridge panel: the Choir drops out
WRONG_CENTS = 45.0         # how far sharp the Choir's bells are
OUT_NAME = "intro"
PEAK = 0.48

# One chord per Bell (root semitones above D2, chord tones): from the quiet city, through the
# dark middle, to A on the last Bell, which leads into the Night loop's first chord (Dm).
CHORDS = [(0, (0, 3, 7)), (0, (0, 3, 7)), (-4, (0, 4, 7)), (-4, (0, 4, 7)), (5, (0, 3, 7)), (1, (0, 4, 7)),
          (0, (0, 3, 7)), (1, (0, 4, 7)), (-4, (0, 4, 7)), (5, (0, 3, 7)), (0, (0, 3, 7)), (7, (0, 4, 7))]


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


def ramp(t: float, t0: float, t1: float) -> float:
    return float(np.clip((t - t0) / (t1 - t0), 0, 1))


def constant(c: Cue) -> None:
    for b in range(BELLS):
        c.add(b * BELL, M.bell(M.hz(12), 4.9, 0.55), 0.42, 0.0)      # D3, with its hum an octave down
        c.add(b * BELL, M.thud(M.hz(-12), 0.8, 6), 0.18)               # the weight of the stroke


def leviathan(c: Cue) -> None:
    t = M.t_(LENGTH)
    breath = 0.55 + 0.45 * np.sin(2 * np.pi * t / (2 * BELL) - np.pi / 2) ** 2
    level = np.clip(0.25 + 0.75 * (t - 6) / 9, 0.25, 1.0)              # full from the Leviathan panel
    level *= 1 - 0.35 * np.clip((t - BRIDGE) / 2, 0, 1)                 # steps back for the bridge
    d1 = M.hz(-12) * (1 + 0.003 * np.sin(2 * np.pi * 0.07 * t))
    drone = (np.sin(2 * np.pi * np.cumsum(d1) / SR) + 0.6 * np.sin(2 * np.pi * np.cumsum(d1 * 1.5) / SR)
             + 0.35 * np.sin(2 * np.pi * np.cumsum(d1 * 2) / SR))
    rumble = M.smooth(M.noise(LENGTH), 400) * 6
    sig = (drone * 0.8 + rumble * 0.5) * breath * level
    c.add(0, sig, 0.22, -0.1)
    c.add(0, np.roll(sig, int(0.03 * SR)), 0.22, 0.1)


def pad(c: Cue) -> None:
    for b, (root, tones) in enumerate(CHORDS):
        t0 = b * BELL
        g = 0.05 + 0.03 * ramp(t0, 0, 20)
        for k, iv in enumerate(tones):
            f = M.hz(root + iv + (12 if iv else 0))
            c.add(t0, M.tone(f, BELL + 1.0, M.STRINGS, a=1.4, r=1.4, vib=0.002, vib_hz=0.3 + k * 0.1), g, (-0.45, 0.0, 0.45)[k])


def choir(c: Cue) -> None:
    """Wrong-tuned small bells: a quarter-tone sharp, off the beat, drifting later each Bell."""
    sharp = 2 ** (WRONG_CENTS / 1200)
    notes = [M.hz(24 + 3), M.hz(24 + 8), M.hz(24 + 1), M.hz(24 + 6)]   # F4, Bb4, Eb4, Ab4: against D minor
    rng = np.random.default_rng(7)
    k = 0
    for b in range(BELLS):
        t0 = b * BELL
        if t0 + BELL <= CHOIR_FROM or t0 >= BRIDGE:
            continue
        hits = 1 if t0 < CHOIR_LOUD - 5 else (2 if t0 < CHOIR_LOUD else 4)
        drift = 0.18 * (b - CHOIR_FROM / BELL)                          # later each Bell
        for h in range(hits):
            t = t0 + 1.3 + h * 0.95 + drift + rng.uniform(-0.05, 0.05)
            if t < CHOIR_FROM or t >= BRIDGE - 0.4:
                continue
            g = 0.05 + 0.13 * ramp(t, CHOIR_FROM, CHOIR_LOUD + 6)
            f = notes[k % len(notes)] * sharp
            sig = M.bell(f, 2.6, 1.6, parts=((1, 1), (2.03, .45), (2.9, .3), (4.1, .2)))
            c.add(t, sig, g, (-0.6, 0.5, -0.2, 0.7)[k % 4])
            k += 1
        if t0 >= CHOIR_LOUD - 5:  # a low hummed cluster under the louder bells
            for i, iv in enumerate((24 + 1, 24 + 2)):
                c.add(t0 + 0.6, M.tone(M.hz(iv) * sharp, BELL - 0.8, ((1, 1), (2, .2)), a=1.0, r=1.0, vib=0.01, vib_hz=5.2),
                      0.03 + 0.03 * ramp(t0, CHOIR_LOUD - 5, CHOIR_LOUD + 5), (-0.5, 0.5)[i])


def bridge(c: Cue) -> None:
    """The last Bell: the Night loop's plucked bass and clockwork, on A, leading into its first Dm."""
    t0 = BRIDGE + 1.0
    root = 7
    for bar in range(2):
        for beat, interval in ((0, 0), (1.5, 7), (2, 0), (3, 12 if bar else 10)):
            t = BELL * (BELLS - 1) + (bar * 4 + beat) * BEAT
            if t >= t0 - 1.0:
                c.add(t, M.pluck(M.hz(root + interval), 0.6), 0.14, -0.2)
    for e in range(16):
        t = BELL * (BELLS - 1) + e * BEAT / 2
        click = np.sin(2 * np.pi * (3400 if e % 2 else 2600) * M.t_(0.02)) * np.exp(-M.t_(0.02) * 300)
        c.add(t, click, (0.012 + 0.025 * e / 15) * (1 if e % 2 else 1.4), 0.5)


def render() -> np.ndarray:
    c = Cue()
    constant(c)
    leviathan(c)
    pad(c)
    choir(c)
    bridge(c)
    return c.buf


def main() -> None:
    buf = render()
    # Level-matched to the Night 1 loop: the last Bell sits at the night stem's loudness (about -22 dB RMS).
    M.write_ogg(OUT_NAME, buf, PEAK / max(np.max(np.abs(buf)), 1e-9), fade_ms=600)
    print(f"intro cue of {LENGTH:g} s ({BELLS} Bells at {M.BPM:g} BPM) written to assets/music/night1/{OUT_NAME}.ogg")


if __name__ == "__main__":
    main()
