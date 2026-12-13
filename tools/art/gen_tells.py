"""Routine tells: one pose and one sound per monster routine (docs/rules/monsters.md, art guide section 20).

Run: python3 tools/art/gen_tells.py && node tools/art/render_batch.js /tmp/bb_tells/jobs.json
     python3 tools/art/gen_tells.py --tres    (adds the tell_<routine id> animations to each SpriteFrames)
     python3 tools/art/gen_tells.py --sfx     (writes assets/sfx/routines/<routine id>.wav)
     python3 tools/art/gen_tells.py --table   (writes data/art/routine_tells.tres)

Each tell is a 2-frame animation `tell_<routine id>` in the monster's SpriteFrames,
on the same canvas and feet anchor as its other frames: frame 0 is the wind-up,
frame 1 the held pose. The pose is the monster's own draw function with its pose
curves set for the tell, the whole body squashed, stretched or turned about the
feet so each tell of one monster has its own silhouette (up, down, wide, coiled,
tipped), plus a small accent (sound arcs, ripples, a glint) drawn in Bone or the
monster's own colours. No new signal colour is used.
"""
from __future__ import annotations

import json
import math
import sys
from pathlib import Path

import numpy as np

import gen_sprites as G
import gen_sfx as S
from svgkit import ROOT, f

TMP = Path("/tmp/bb_tells")
BONE, INK, LAMP = "#E6E0D2", "#0E1420", "#FFE08A"
# Seconds after the Bell toll at which a tell sound starts: one eighth note at 96 BPM.
SOUND_DELAY = 0.3125
HOLD_SECONDS = 0.6


# ------------------------------------------------------------------ accents (sprite space: feet at 0,0, up is -y)

def arcs(x, y, n=3, r0=14, dr=12, a0=-60, a1=60, c=BONE, dash="") -> str:
    out = []
    for k in range(n):
        r = r0 + k * dr
        p0 = (x + r * math.cos(math.radians(a0)), y + r * math.sin(math.radians(a0)))
        p1 = (x + r * math.cos(math.radians(a1)), y + r * math.sin(math.radians(a1)))
        da = f' stroke-dasharray="{dash}"' if dash else ""
        out.append(f'<path d="M {f(p0[0])} {f(p0[1])} A {r} {r} 0 0 1 {f(p1[0])} {f(p1[1])}" stroke="{c}" stroke-width="4" fill="none" '
                   f'stroke-linecap="round" opacity="{f(0.9 - k * 0.2)}"{da}/>')
    return "".join(out)


def ticks(x, y, n=3, ln=10, spread=40, ang=-90) -> str:
    out = []
    for k in range(n):
        a = math.radians(ang - spread / 2 + k * spread / max(1, n - 1))
        x0, y0 = x + 8 * math.cos(a), y + 8 * math.sin(a)
        out.append(f'<path d="M {f(x0)} {f(y0)} l {f(ln * math.cos(a))} {f(ln * math.sin(a))}" stroke="{BONE}" stroke-width="4" stroke-linecap="round"/>')
    return "".join(out)


def drops(pts, c="#7FB2BC") -> str:
    return "".join(f'<ellipse cx="{f(x)}" cy="{f(y)}" rx="3.5" ry="6" fill="{c}" stroke="{INK}" stroke-width="1.5"/>' for x, y in pts)


def ripples(y=0, rx=60, ry=12, n=3) -> str:
    return "".join(f'<ellipse cx="0" cy="{y}" rx="{rx + k * 22}" ry="{ry + k * 5}" fill="none" stroke="{BONE}" stroke-width="3" opacity="{f(0.8 - k * 0.22)}"/>'
                   for k in range(n))


def glow(x, y, r, c=LAMP, op=0.5) -> str:
    return "".join(f'<circle cx="{f(x)}" cy="{f(y)}" r="{f(r * k)}" fill="{c}" opacity="{f(op * (1.2 - k) )}"/>' for k in (1.0, 0.7, 0.45))


def coin(x, y, r=8) -> str:
    return f'<ellipse cx="{f(x)}" cy="{f(y)}" rx="{r}" ry="{f(r * 0.85)}" fill="{LAMP}" stroke="#6A4A10" stroke-width="2"/>'


def note_rise(x, y) -> str:
    return (f'<path d="M {x} {y} l 14 0 M {x + 20} {y - 14} l 14 0" stroke="{BONE}" stroke-width="5" stroke-linecap="round"/>'
            f'<path d="M {x + 6} {y - 4} l 18 -8" stroke="{BONE}" stroke-width="2.5" stroke-dasharray="3 4"/>')


def wave_line(x, y, w=60, amp=5) -> str:
    return f'<path d="M {x} {y} q {w / 8} {-amp} {w / 4} 0 t {w / 4} 0 t {w / 4} 0 t {w / 4} 0" stroke="{BONE}" stroke-width="4" fill="none" stroke-linecap="round"/>'


def grind(x, y) -> str:
    return "".join(f'<path d="M {x + k * 8} {y - k * 3} l 8 -6 l -2 8" stroke="{BONE}" stroke-width="3" fill="none"/>' for k in range(3))


def gravel(y=0) -> str:
    return "".join(f'<circle cx="{x}" cy="{y - (x * 7) % 9}" r="{2 + (x % 3)}" fill="#8F897C" stroke="{INK}" stroke-width="1"/>' for x in range(60, 140, 11))


def palm(x, y) -> str:
    return (f'<path d="M {x} {y} q 8 -10 18 -4 l 10 -12 m -10 12 l 12 -6 m -12 6 l 12 2" stroke="#A9B8AE" stroke-width="5" fill="none" stroke-linecap="round"/>'
            + coin(x + 26, y - 22, 7) + arcs(x + 26, y - 22, 2, 12, 8, -150, -30))


def star(x, y, r=18) -> str:
    pts = " ".join(f"{f(x + (r if k % 2 == 0 else r * 0.45) * math.cos(k * math.pi / 5))},{f(y + (r if k % 2 == 0 else r * 0.45) * math.sin(k * math.pi / 5))}"
                   for k in range(10))
    return f'<polygon points="{pts}" fill="{BONE}" stroke="{INK}" stroke-width="3"/>'


def circle_arrow(x, y, r) -> str:
    return (f'<path d="M {x + r} {y} A {r} {r} 0 1 1 {x} {y - r}" stroke="{BONE}" stroke-width="6" fill="none" stroke-linecap="round"/>'
            f'<path d="M {x - 10} {y - r - 10} L {x + 4} {y - r} L {x - 10} {y - r + 12}" stroke="{BONE}" stroke-width="6" fill="none" stroke-linecap="round"/>')


# ------------------------------------------------------------------ the tells

# routine id -> (sprite key, frames name, pose overrides, body transform, accent)
# body transform (sx, sy, rot, dx, dy) is the held pose; frame 0 goes 60% of the way.
# For "sway" tells frame 0 turns the other way instead.
TELLS: dict[str, dict] = {
    "spawnling_gnaw": dict(m="spawnling", q=dict(reach=0.25), t=(0.92, 1.14, -6, 0, 0), acc=lambda: ticks(30, -40, 3, 10, 70, 0)),
    "spawnling_pounce": dict(m="spawnling", q=dict(step=1, reach=0), t=(1.28, 0.66, 0, -8, 0), acc=lambda: ticks(-56, -14, 3, 12, 50, 180)),
    "brinebloat_nibble": dict(m="brinebloat", q=dict(reach=0.1), t=(0.86, 1.1, 18, 0, 0), sway=True, acc=lambda: ticks(32, -62, 2, 8, 40, -30)),
    "brinebloat_belch": dict(m="brinebloat", q=dict(reach=0.3), t=(1.26, 1.22, 0, 0, 0), acc=lambda: "".join(
        f'<circle cx="{x}" cy="{y}" r="{r}" fill="#59622A" stroke="{INK}" stroke-width="2" opacity="0.85"/>' for x, y, r in ((-10, -132, 9), (10, -150, 7), (-4, -168, 5)))),
    "citizen_old_habits": dict(m="drowned_citizen", q=dict(arm=-10), t=(1.2, 1.06, -16, -4, 0), acc=lambda: drops([(46, -146), (56, -134), (40, -128)])),
    # arms flung out to both sides, body upright and narrow so the span fits the canvas
    "citizen_last_embrace": dict(m="drowned_citizen", q=dict(arm=-70), t=(0.92, 1.0, -10, -14, 0), acc=lambda: drops([(22, -128), (26, -116)], "#7FB2BC")
                                 + f'<path d="M -24 -140 Q -60 -132 -86 -112" stroke="#2E3A44" stroke-width="12" fill="none" stroke-linecap="round"/>'
                                 + f'<path d="M -86 -112 l -8 12 M -86 -112 l -12 2 M -86 -112 l -4 14" stroke="#7F8F86" stroke-width="4" stroke-linecap="round"/>'),
    "toll_taker_collect": dict(m="toll_taker", q=dict(arm=300, reach=0.3), t=(1.0, 0.94, 6, 0, 0), sway=True, acc=lambda: star(88, -12, 12) + coin(66, -24)),
    "toll_taker_final_demand": dict(m="toll_taker", q=dict(arm=-60), t=(0.9, 1.06, 4, -10, 0), acc=lambda: f'<g transform="translate(22 -150) scale(1.4) translate(-58 150)">{palm(58, -150)}</g>'),
    "toll_taker_lamp_sweep": dict(m="toll_taker", q=dict(arm=-420), t=(0.95, 1.1, -4, 0, 0), acc=lambda: glow(68, -232, 36)),
    "lamprey_lunge_thrash": dict(m="lamprey", q=dict(reach=0.0, wig=0.3), t=(0.86, 1.2, -6, 0, 0), acc=lambda: ticks(70, -200, 3, 10, 60, -45)),
    "lamprey_leap": dict(m="lamprey", q=dict(wig=2.4), t=(1.14, 0.72, 0, 0, 0), acc=lambda: "".join(
        f'<path d="M {x} -20 q 4 -10 0 -20" stroke="{BONE}" stroke-width="3" fill="none"/>' for x in (-60, -48, 52, 64))),
    "lamprey_hurl": dict(m="lamprey", q=dict(wig=4.2, reach=-0.3), t=(0.84, 0.86, -22, 0, 0), acc=lambda:
                         f'<path d="M -46 -60 q -22 -30 6 -48 q 28 -10 24 24" stroke="#33453A" stroke-width="14" fill="none" stroke-linecap="round"/>'
                         + arcs(-40, -70, 2, 30, 10, 160, 260)),
    "choir_dirge_echo": dict(m="choir_singer", q=dict(reach=1.0), t=(0.94, 1.12, -4, 0, 0), acc=lambda:
                             f'<path d="M 10 -256 l 70 0" stroke="{BONE}" stroke-width="5" stroke-linecap="round"/>'),
    "choir_call": dict(m="choir_singer", q=dict(reach=0.6, wig=1.6), t=(1.34, 0.96, 0, 0, 0), acc=lambda: note_rise(40, -200)),
    "choir_harmony": dict(m="choir_singer", q=dict(reach=0.2), t=(0.94, 0.94, 15, 0, 0), sway=True, acc=lambda: wave_line(-30, -230)),
    "dredger_dredge": dict(m="dredger", q=dict(reach=1.0), t=(1.06, 0.92, 8, 0, 0), acc=lambda: gravel(0)),
    "dredger_backwash": dict(m="dredger", q=dict(reach=-0.9), t=(0.94, 1.1, -6, 0, 0), acc=lambda:
                             f'<path d="M -40 -4 a 40 10 0 1 0 80 0 a 26 6 0 1 0 -52 0" stroke="{BONE}" stroke-width="4" fill="none"/>'),
    # hunched flat under its shell, rake folded in: low and wide by squashing, not stretching
    "dredger_dump": dict(m="dredger", q=dict(reach=0.85), t=(1.0, 0.72, 0, -16, 0), acc=lambda: grind(-40, -110)),
    # both arms raised to the jar; the ringing goes out to the sides, not above the head
    "abbess_vespers": dict(m="bell_jar_abbess", q=dict(reach=0.85), t=(0.96, 0.96, 0, 0, 0), acc=lambda: arcs(-40, -186, 2, 22, 12, 150, 230) + arcs(40, -186, 2, 22, 12, -50, 30)
                           + star(-74, -206, 8) + star(74, -206, 8)),
    "abbess_compline": dict(m="bell_jar_abbess", q=dict(reach=0.0), t=(1.08, 0.9, 0, 0, 0), acc=lambda: arcs(0, -160, 2, 80, 14, -160, -20, BONE, "8 8")),
    "abbess_procession": dict(m="bell_jar_abbess", q=dict(reach=-0.35, step=1), t=(1.0, 0.84, 6, 0, 0), acc=lambda: "".join(
        f'<path d="M {x} -2 l 10 -6 l 8 6" stroke="#C9D8D4" stroke-width="3" fill="none"/>' for x in (-70, -40, 30, 60))),
    "gloam_clapper_drill": dict(m="old_gloam", q=dict(reach=-1.0, arm=-60), t=(0.94, 1.04, -10, 0, 0), acc=lambda: star(-90, -150, 22)),
    "gloam_muffled_toll": dict(m="old_gloam", q=dict(arm=90), t=(1.08, 0.86, -8, 0, 0), sway=True, acc=lambda: ripples(-2, 120, 22)),
    "gloam_undertoll": dict(m="old_gloam_phase2", q=dict(), t=(1.02, 0.86, 0, 0, 24), acc=lambda:
                            f'<path d="M 18 -308 L 4 -252 L 30 -216 L 8 -162 L 26 -98" stroke="#9DD07A" stroke-width="12" fill="none" opacity="0.6"/>'
                            + wave_line(-160, -60, 80, 6) + wave_line(90, -60, 80, 6)),
    "gloam_verdigris_swing": dict(m="old_gloam_phase2", q=dict(wig=3.0, arm=-40), t=(1.14, 0.96, -9, 0, 0), acc=lambda: grind(-110, -240) + grind(80, -220)),
    "gloam_last_peal": dict(m="old_gloam_phase3", q=dict(arm=200, reach=0.3), t=(1.0, 1.04, 0, 0, 0), sway=True, acc=lambda: circle_arrow(0, -250, 170)),
    "gloam_knell": dict(m="old_gloam_phase3", q=dict(reach=1.0), t=(0.94, 1.06, 6, 0, 0), sway=True, acc=lambda: arcs(-200, -230, 2, 30, 16, 150, 210) + arcs(200, -230, 2, 30, 16, -30, 30)),
}

# Uniform shrink about the feet so a stretched tell stays inside the canvas,
# per (routine id, frame); found by `--fit` and written here.
FIT: dict[str, float] = {
    "abbess_compline/1": 0.88,
    "choir_call/0": 0.92,
    "choir_call/1": 0.92,
    "choir_dirge_echo/0": 0.84,
    "choir_dirge_echo/1": 0.8,
    "choir_harmony/1": 0.96,
    "dredger_backwash/0": 0.96,
    "dredger_backwash/1": 0.92,
    "dredger_dredge/1": 0.88,
    "gloam_knell/0": 0.92,
    "gloam_knell/1": 0.92,
    "gloam_last_peal/0": 0.92,
    "gloam_last_peal/1": 0.84,
    "gloam_verdigris_swing/1": 0.96,
    "lamprey_lunge_thrash/1": 0.96,
    "toll_taker_lamp_sweep/1": 0.84,
}

# sprite frames name -> folder (the boss phases share old_gloam's folder)
def folder(name: str) -> str:
    return "enemies/old_gloam" if name.startswith("old_gloam") else f"enemies/{name}"


def draw_fn(name: str):
    return getattr(G, name)


def tell_svg(rid: str, frame: int) -> str:
    t = TELLS[rid]
    name = t["m"]
    q = G.pose("idle", 1)
    q.update(t["q"])
    sx, sy, rot, dx, dy = t["t"]
    k = 1.0 if frame == 1 else 0.6
    if t.get("sway") and frame == 0:
        rot = -rot
        k = 1.0
    sx, sy, rot, dx, dy = 1 + (sx - 1) * k, 1 + (sy - 1) * k, rot * k, dx * k, dy * k
    fit = FIT.get(f"{rid}/{frame}", 1.0)
    base = draw_fn(name)

    def draw(P, qq):
        body = f'<g transform="translate({f(dx)} {f(dy)}) rotate({f(rot)}) scale({f(sx)} {f(sy)})">{base(P, qq)}</g>' + (t["acc"]() if frame == 1 else "")
        return f'<g transform="scale({f(fit)})">{body}</g>' if fit != 1.0 else body

    size = G.canvas(name)
    seed = 60 + list(TELLS).index(rid)
    return G.frame_svg(draw, seed, q, size, name in G.SINKERS)


def png_path(rid: str, frame: int) -> Path:
    name = TELLS[rid]["m"]
    return ROOT / f"assets/sprites/{folder(name)}/{name}_tell_{rid}_{frame}.png"


def jobs() -> list[dict]:
    TMP.mkdir(parents=True, exist_ok=True)
    out = []
    for rid, t in TELLS.items():
        w, h, _ = G.canvas(t["m"])
        for fr in (0, 1):
            src = TMP / f"{rid}_{fr}.svg"
            src.write_text(tell_svg(rid, fr))
            out.append({"in": str(src), "out": str(png_path(rid, fr)), "w": w, "h": h})
    return out


def tells_for(frames_name: str) -> list[str]:
    """Routine ids whose tell lives in this SpriteFrames (gen_sprites --tres keeps them)."""
    return [rid for rid, t in TELLS.items() if t["m"] == frames_name]


# ------------------------------------------------------------------ sounds (0.3 to 0.6 s, mono)

def sounds() -> dict[str, np.ndarray]:
    t_, env, noise, lp, bell, sweep, thud, mix = S.t_, S.env, S.noise, S.lowpass, S.bell, S.sweep, S.thud, S.mixdown

    def click(at, f0=2400, d=0.025):
        return (np.sin(2 * np.pi * f0 * t_(d)) * env(d, 0.001, 160) + noise(d) * env(d, 0.001, 200) * 0.5, at, 0.8)

    def tone(f0, f1, d, a=0.02, dec=4.0, g=1.0, at=0.0, harm=0.3):
        s = sweep(f0, f1, d) + harm * sweep(f0 * 2, f1 * 2, d)
        return (s * env(d, a, dec), at, g)

    def wet(d, a=0.3, dec=8, g=0.6, at=0.0):
        return (lp(noise(d), a) * env(d, 0.01, dec), at, g)

    o: dict[str, np.ndarray] = {}
    # Spawnling: dry clicking chatter (falling) vs a long tail rattle (flat)
    o["spawnling_gnaw"] = mix(0.4, [click(i * 0.06, 2600 - i * 200) for i in range(6)])
    o["spawnling_pounce"] = mix(0.5, [click(i * 0.035, 1500, 0.02) for i in range(12)] + [wet(0.4, 0.5, 6, 0.3)])
    # Brinebloat: a wet squeak (rising, short) vs a deep gurgle (falling, long)
    o["brinebloat_nibble"] = mix(0.35, [tone(500, 1100, 0.18, 0.01, 10, 0.8), wet(0.3, 0.3, 10, 0.4, 0.04)])
    o["brinebloat_belch"] = mix(0.6, [(sweep(120, 60, 0.55) * (0.6 + 0.4 * np.sin(2 * np.pi * 28 * t_(0.55))) * env(0.55, 0.03, 4), 0, 1.0), wet(0.5, 0.08, 4, 0.6)])
    # Drowned Citizen: a short cough (two bursts) vs a falling sob
    o["citizen_old_habits"] = mix(0.45, [wet(0.12, 0.4, 20, 0.9), wet(0.14, 0.3, 18, 0.8, 0.18), tone(180, 140, 0.1, 0.005, 20, 0.4, 0.18)])
    o["citizen_last_embrace"] = mix(0.6, [tone(420, 260, 0.5, 0.05, 3, 0.8, 0.0, 0.5), wet(0.5, 0.15, 5, 0.3)])
    # Toll-Taker: two taps and a clink / one ringing coin / a lamp creak
    o["toll_taker_collect"] = mix(0.5, [(thud(220, 0.08, 40), 0, 0.9), (thud(220, 0.08, 40), 0.14, 0.9), (bell(2900, 0.2, 18), 0.28, 0.5)])
    o["toll_taker_final_demand"] = mix(0.6, [(bell(2100, 0.55, 5), 0.02, 1.0)])
    o["toll_taker_lamp_sweep"] = mix(0.5, [(sweep(300, 520, 0.4) * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 34 * t_(0.4)))) * env(0.4, 0.05, 4), 0, 0.6), (bell(1300, 0.3, 12), 0.36, 0.3)])
    # Lamprey: jaw clicks (two, high) / rattling hiss (noise, rising) / a creak of wet rope (low, falling)
    o["lamprey_lunge_thrash"] = mix(0.35, [click(0, 3200, 0.03), click(0.12, 3400, 0.03), click(0.2, 3000, 0.03)])
    o["lamprey_leap"] = mix(0.55, [(lp(noise(0.5), 0.9) * env(0.5, 0.25, 2) * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 22 * t_(0.5)))), 0, 0.8)])
    o["lamprey_hurl"] = mix(0.55, [(sweep(260, 150, 0.5) * (0.5 + 0.5 * np.sin(2 * np.pi * 15 * t_(0.5))) * env(0.5, 0.05, 3), 0, 0.8), wet(0.5, 0.2, 5, 0.4)])
    # Choir Singer: one long note / a rising two-note call / a held, wavering hum
    o["choir_dirge_echo"] = mix(0.6, [tone(330, 330, 0.58, 0.06, 1.5, 0.9, 0, 0.4)])
    o["choir_call"] = mix(0.6, [tone(294, 294, 0.26, 0.03, 3, 0.8, 0, 0.4), tone(440, 440, 0.3, 0.03, 3, 0.9, 0.28, 0.4)])
    o["choir_harmony"] = mix(0.6, [(np.sin(2 * np.pi * np.cumsum(220 + 6 * np.sin(2 * np.pi * 5 * t_(0.58))) / S.SR) * env(0.58, 0.12, 1.2), 0, 0.7),
                                   (np.sin(2 * np.pi * 277 * t_(0.58)) * env(0.58, 0.15, 1.2), 0, 0.4)])
    # Dredger: gravel scrape / sucking drain (falling) / grinding shell (low pulses)
    o["dredger_dredge"] = mix(0.55, [(lp(noise(0.5), 0.6) * (0.5 + 0.5 * np.abs(np.sin(2 * np.pi * 18 * t_(0.5)))) * env(0.5, 0.04, 3), 0, 0.9)])
    o["dredger_backwash"] = mix(0.6, [(lp(noise(0.55), 0.25) * np.linspace(0.3, 1, int(S.SR * 0.55)) * env(0.55, 0.02, 2), 0, 0.8), tone(400, 90, 0.5, 0.02, 3, 0.5)])
    o["dredger_dump"] = mix(0.5, [(thud(70, 0.1, 25), i * 0.12, 0.8) for i in range(4)] + [wet(0.45, 0.1, 4, 0.4)])
    # Bell-Jar Abbess: ringing glass / muffled hum / glass footsteps
    o["abbess_vespers"] = mix(0.6, [(bell(1760, 0.58, 4, ((1, 1), (2.4, .3), (3.9, .15))), 0, 1.0)])
    o["abbess_compline"] = mix(0.6, [(lp(np.sin(2 * np.pi * 196 * t_(0.58)) + 0.4 * np.sin(2 * np.pi * 392 * t_(0.58)), 0.08) * env(0.58, 0.1, 1.5), 0, 1.0)])
    o["abbess_procession"] = mix(0.6, [(bell(2600, 0.1, 30, ((1, 1), (2.7, .3))), i * 0.15, 0.7) for i in range(4)])
    # Old Gloam: dull clank / a soundless rock with water / an off-key hum / barnacle grind / a full swing / two in-tune tolls
    parts = ((0.5, .6), (1, 1), (1.19, .5), (1.5, .3), (2.0, .4), (2.74, .2))
    o["gloam_clapper_drill"] = mix(0.5, [(thud(110, 0.3, 14), 0, 1.0), (bell(320, 0.3, 14, ((1, 1), (1.7, .6), (2.3, .4))), 0.01, 0.6)])
    o["gloam_muffled_toll"] = mix(0.6, [wet(0.55, 0.12, 3, 0.9), (thud(55, 0.4, 6), 0.02, 0.6)])
    o["gloam_undertoll"] = mix(0.6, [(np.sin(2 * np.pi * 61 * t_(0.58)) + 0.6 * np.sin(2 * np.pi * 64.5 * t_(0.58)), 0, 0.5)])
    o["gloam_undertoll"] *= np.concatenate([env(0.58, 0.12, 1.0), np.zeros(len(o["gloam_undertoll"]) - int(S.SR * 0.58))])
    o["gloam_verdigris_swing"] = mix(0.5, [(lp(noise(0.45), 0.5) * (0.4 + 0.6 * np.abs(np.sin(2 * np.pi * 9 * t_(0.45)))) * env(0.45, 0.03, 3), 0, 0.9), (thud(80, 0.2, 10), 0.3, 0.5)])
    o["gloam_last_peal"] = mix(0.6, [(lp(noise(0.55), 0.3) * np.sin(np.linspace(0, np.pi, int(S.SR * 0.55))), 0, 0.6), tone(150, 300, 0.5, 0.1, 2, 0.5)])
    o["gloam_knell"] = mix(0.6, [(bell(147, 0.3, 6, parts), 0, 1.0), (bell(147, 0.3, 6, parts), 0.28, 1.0)])
    return o


def write_sfx() -> None:
    (ROOT / "assets/sfx/routines").mkdir(parents=True, exist_ok=True)
    for rid, buf in sounds().items():
        S.save(f"routines/{rid}", buf, -3.0)
    print(f"{len(TELLS)} tell sounds written")


# ------------------------------------------------------------------ lookup table

ROUTINE_UI = {
    "pip_empty": "routine_pip_empty", "pip_filled": "routine_pip_filled", "pip_lulled": "routine_pip_lulled",
    "quiet_windup": "quiet_windup_badge", "quiet_winded": "quiet_winded_badge", "leap_arc": "paths/leap_arc_enemy",
    "boss_plate": "res://assets/ui/hud/boss_routine_plate.svg",
}


def table_tres() -> str:
    def d(pairs: dict) -> str:
        return "{\n" + ",\n".join(f"{k}: {v}" for k, v in pairs.items()) + "\n}"
    tells = {}
    for rid, t in TELLS.items():
        name = t["m"]
        tells[f'&"{rid}"'] = ("{" + f'"monster": &"{name.replace("_phase2", "").replace("_phase3", "")}", "frames": "res://assets/sprites/{folder(name)}/{name}_frames.tres", '
                              f'"anim": &"tell_{rid}", "sfx": "routines/{rid}"' + "}")
    ui = {f'"{k}"': f'"{v}"' for k, v in ROUTINE_UI.items()}
    return (f'[gd_resource type="Resource" script_class="RoutineTellArt" format=3]\n\n'
            f'[ext_resource type="Script" path="res://ui/fight/routine_tell_art.gd" id="1"]\n\n[resource]\nscript = ExtResource("1")\n'
            f'tells = Dictionary[StringName, Dictionary]({d(tells)})\nui = Dictionary[String, String]({d(ui)})\nsound_delay = {SOUND_DELAY}\nhold_seconds = {HOLD_SECONDS}\n')


def fit_search() -> None:
    """Shrink each clipped tell frame in steps of 4% until nothing touches the top or sides, then save FIT into this file."""
    import subprocess
    from PIL import Image
    FIT.clear()
    for _ in range(12):
        j = jobs()
        (TMP / "jobs.json").write_text(json.dumps(j))
        subprocess.run(["node", str(ROOT / "tools/art/render_batch.js"), str(TMP / "jobs.json")], check=True, capture_output=True)
        clipped = 0
        for rid in TELLS:
            for fr in (0, 1):
                im = Image.open(png_path(rid, fr))
                x0, y0, x1, _ = im.getbbox()
                if x0 <= 1 or y0 <= 1 or x1 >= im.width - 1:
                    FIT[f"{rid}/{fr}"] = round(FIT.get(f"{rid}/{fr}", 1.0) - 0.04, 2)
                    clipped += 1
        if not clipped:
            break
    src = Path(__file__).read_text()
    start = src.index("FIT: dict[str, float] = {")
    end = src.index("}", start) + 1
    body = "FIT: dict[str, float] = {" + "".join(f'\n    "{k}": {v},' for k, v in sorted(FIT.items())) + ("\n}" if FIT else "}")
    Path(__file__).write_text(src[:start] + body + src[end:])
    print(f"{len(FIT)} tell frames shrunk to fit")


if __name__ == "__main__":
    if "--fit" in sys.argv:
        fit_search()
        sys.exit(0)
    if "--sfx" in sys.argv:
        write_sfx()
    elif "--table" in sys.argv:
        (ROOT / "data/art").mkdir(parents=True, exist_ok=True)
        (ROOT / "data/art/routine_tells.tres").write_text(table_tres())
        print("routine tell table written")
    elif "--tres" in sys.argv:
        for name in sorted({t["m"] for t in TELLS.values()}):
            key = next(k for k in G.CHARACTERS if G.split_key(k)[1] == name)
            fold, _ = G.split_key(key)
            (ROOT / f"assets/sprites/{fold}/{name}_frames.tres").write_text(G.sprite_frames_tres(key))
        print("SpriteFrames updated with tell animations")
    else:
        j = jobs()
        (TMP / "jobs.json").write_text(json.dumps(j))
        print(f"{len(j)} tell frame jobs written to {TMP / 'jobs.json'}")
