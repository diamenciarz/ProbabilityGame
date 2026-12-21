"""Night 4 (the Foundry Locks) sprites: the Unrung's two phases, the Slag Hauler, the Riveter, the Kiln Toad
and their intent wind-ups (art guide section 40).

Run: python3 tools/art/gen_night4_sprites.py && node tools/art/render_batch.js /tmp/bb_night4_sprites/jobs.json
     python3 tools/art/gen_night4_sprites.py --tres    (SpriteFrames for the sprites and wind-ups)
     Add `--only slag_hauler,unrung` to either command to redo only those.

Conventions are Night 1's and Night 2's (gen_sprites.py, gen_night2_sprites.py):
- Monsters: 256 x 296 PNG at 2x, feet at (128, 232); the Unrung uses the boss canvas, 512 x 592 with
  the feet (the base of the casting pit) at (256, 380). Animations idle 4, move 4, attack 4, hit 2, down 3
  in `<id>_frames.tres`; each Unrung phase has its own SpriteFrames like the Vat-Mother's.
- Wind-ups: `windups/<frames>_<intent id>_{0,1}.png` and `<frames>_<intent id>.tres` with `windup`
  (frame 0 anticipation, frame 1 held) and `idle` (frame 1 looping), plus a Bone accent naming the attack.
Painted with the sprite paint filter (displacement and grain), so the output is PNG.
"""
from __future__ import annotations

import json
import math
import sys
from pathlib import Path

import gen_sprites as G
from svgkit import ROOT, bell_path, f

TMP = Path("/tmp/bb_night4_sprites")
INK, BONE, LAMP = "#0E1420", "#E6E0D2", "#FFE08A"
BRASS, BRASS_D, BRASS_L = "#C9A04A", "#6E5020", "#F0D48A"
CLAY, CLAY_D, CLAY_L = "#8A5A3A", "#4A2A18", "#C48A5A"
IRON, IRON_L = "#3A3E46", "#8A909A"
SLAG, SLAG_D, SLAG_GLOW = "#E07020", "#7A2808", "#FFB040"
STEAM = "#C8D0D4"
BARNACLE, BARNACLE_D = "#6A7A62", "#2E3A2A"
TOAD, TOAD_D = "#4A6A3A", "#243820"
CANAL_BLACK = "#05080C"
SKIN, APRON, CAP = "#B9A48E", "#4A3A28", "#2A2622"
EYE = "#FFD27A"
BOSS = {"unrung", "unrung_phase2"}
BIG = G.BIG


def rot(deg, x, y, inner):
    return G.rot(deg, x, y, inner)


def steam_puffs(cx, cy, n, seed, puff=0.0) -> str:
    import random
    r = random.Random(seed)
    out = []
    for k in range(n):
        t = (puff + k / max(n, 1)) % 1
        x = cx + r.uniform(-18, 18) + 8 * t
        y = cy - 10 - 36 * t
        out.append(f'<circle cx="{f(x)}" cy="{f(y)}" r="{f(6 + 10 * t)}" fill="{STEAM}" opacity="{f(0.55 * (1 - t))}"/>')
    return "".join(out)


def sonic_rings(cx, cy, near: float, far: float) -> str:
    out = []
    for k, (rx, ry, op) in enumerate(((48 + near * 18, 14 + near * 4, 0.85),
                                      (78 + near * 22, 22 + near * 5, 0.55),
                                      (118 + far * 36, 32 + far * 8, 0.4),
                                      (168 + far * 48, 44 + far * 10, 0.25))):
        out.append(f'<ellipse cx="{f(cx)}" cy="{f(cy)}" rx="{f(rx)}" ry="{f(ry)}" fill="none" stroke="{BONE}" '
                   f'stroke-width="{4 - k * 0.6}" opacity="{f(op)}"/>')
    return "".join(out)


# ------------------------------------------------------------------ the Unrung (boss canvas, feet = base of the pit)

def casting_pit(P, glow: float, tank: bool = False) -> str:
    water = "#1A3A44" if tank else SLAG_D
    rim = IRON if tank else "#4A3020"
    return (f'<ellipse cx="0" cy="-8" rx="168" ry="28" fill="{CANAL_BLACK}" opacity="0.7"/>'
            f'<ellipse cx="0" cy="-18" rx="150" ry="22" fill="{water}"/>'
            f'<ellipse cx="0" cy="-22" rx="130" ry="16" fill="{SLAG if not tank else "#2A5A66"}" opacity="{f(0.35 + 0.4 * glow)}"/>'
            f'<path d="M -168 -18 Q 0 18 168 -18 L 156 8 Q 0 36 -156 8 Z" fill="{P(rim)}" stroke="{INK}" stroke-width="3"/>')


def crane_hook(P, sway: float) -> str:
    return (f'<path d="M {f(sway)} -360 L {f(sway * 0.4)} -250" stroke="{IRON}" stroke-width="6"/>'
            f'<path d="M {f(sway)} -360 L {f(sway * 0.4)} -250" stroke="{IRON_L}" stroke-width="2" opacity="0.5"/>'
            f'<path d="M {f(sway * 0.4 - 16)} -250 Q {f(sway * 0.4)} -228 {f(sway * 0.4 + 18)} -246 '
            f'Q {f(sway * 0.4 + 8)} -258 {f(sway * 0.4)} -248" fill="none" stroke="{IRON_L}" stroke-width="8" stroke-linecap="round"/>'
            f'<circle cx="{f(sway * 0.4)}" cy="-252" r="6" fill="{IRON}" stroke="{INK}" stroke-width="2"/>')


def brass_bell(P, cx, top, h, cracked: bool, quenched: bool, ring: float) -> str:
    b = bell_path(cx, top, h)
    x, y, r = (float(v) for v in b["clapper"].split(","))
    body_c = "#8A7040" if quenched else BRASS
    glow = "#FFB040" if not quenched else "#C9A04A"
    out = [f'<g transform="rotate({f(ring * 5)} {f(cx)} {f(top)})">',
           f'<path d="{b["crown"]}" fill="{P(body_c)}" stroke="{P.edge(body_c)}" stroke-width="3"/>',
           f'<path d="{b["body"]}" fill="{P(body_c)}" stroke="{P.edge(body_c)}" stroke-width="3.5"/>',
           f'<path d="{b["band"]}" fill="{BRASS_D}" opacity="0.6"/><path d="{b["shine"]}" fill="{BRASS_L}" opacity="0.55"/>',
           f'<path d="{b["lip"]}" fill="{P(body_c)}" stroke="{P.edge(body_c)}" stroke-width="3"/>',
           f'<circle cx="{f(x)}" cy="{f(y)}" r="{f(r)}" fill="#4A3418"/>',
           f'<ellipse cx="{f(cx)}" cy="{f(top + h * 0.45)}" rx="{f(h * 0.28)}" ry="{f(h * 0.22)}" fill="{glow}" opacity="0.28"/>']
    if cracked:
        out.append(f'<path d="M {f(cx - 6)} {f(top + h * 0.18)} l 10 {f(h * 0.22)} l -12 {f(h * 0.2)} l 10 {f(h * 0.28)}" '
                   f'stroke="{SLAG}" stroke-width="4" fill="none"/>')
        out.append(f'<path d="M {f(cx + 18)} {f(top + h * 0.35)} l -8 {f(h * 0.18)} l 10 {f(h * 0.16)}" '
                   f'stroke="{INK}" stroke-width="3" fill="none"/>')
    out.append("</g>")
    return "".join(out)


def clay_mould(P, cracks: float, glow: float) -> str:
    out = [G.shape(P, "M -118 -40 Q -138 -160 -90 -250 Q -50 -310 0 -318 Q 50 -310 90 -250 Q 138 -160 118 -40 "
                   "Q 0 -8 -118 -40 Z", CLAY, 3.5)]
    out.append(f'<path d="M -70 -80 Q 0 -50 70 -80" stroke="{CLAY_D}" stroke-width="6" fill="none" opacity="0.7"/>')
    out.append(f'<path d="M -90 -160 Q 0 -130 90 -160" stroke="{CLAY_L}" stroke-width="4" fill="none" opacity="0.45"/>')
    # glowing seams
    seams = [(-40, -220, -20, -80), (30, -240, 18, -90), (-10, -180, 8, -50), (50, -140, 70, -60)]
    for x0, y0, x1, y1 in seams:
        out.append(f'<path d="M {x0} {y0} Q {(x0 + x1) / 2 + 8} {(y0 + y1) / 2} {x1} {y1}" stroke="{SLAG}" '
                   f'stroke-width="{f(3 + 3 * glow)}" fill="none" opacity="{f(0.55 + 0.4 * glow)}"/>')
    if cracks > 0.4:
        out.append(f'<path d="M -80 -200 l 18 40 l -10 36 l 16 28" stroke="{INK}" stroke-width="3" fill="none"/>')
        out.append(f'<path d="M 60 -190 l -14 34 l 12 30" stroke="{INK}" stroke-width="3" fill="none"/>')
    return "".join(out)


def _unrung(P, q: dict, phase: int) -> str:
    w, d = q["wig"], q["down"]
    bob = q["bob"] * 1.2
    glow = 0.45 + 0.35 * (0.5 + 0.5 * math.sin(w * 2)) + 0.3 * q["reach"]
    sway = math.sin(w) * 6
    out = [casting_pit(P, glow if d < 0.5 else 0.1, tank=d > 0.4 or phase == 2 and d > 0)]
    body = []
    if d > 0.55:  # cooled and cracked in the quench tank
        body.append(f'<ellipse cx="0" cy="-40" rx="140" ry="36" fill="#1A3A44" stroke="{IRON}" stroke-width="6"/>')
        body.append(brass_bell(P, 0, -210, 150, True, True, 0.0))
        body.append(steam_puffs(0, -80, 8, 9, q["puff"]))
        body.append(f'<path d="M -40 -90 l 12 40 l -16 30" stroke="{INK}" stroke-width="3" fill="none"/>')
    elif phase == 1:
        body.append(clay_mould(P, 0.2 + 0.5 * q["reach"], glow))
        body.append(f'<ellipse cx="0" cy="-200" rx="36" ry="50" fill="{SLAG}" opacity="{f(0.25 + 0.35 * glow)}"/>')
        if q["reach"] > 0.4:  # slag pouring from the mould's lip
            body.append(f'<path d="M 70 -80 Q 110 -40 90 10" stroke="{SLAG}" stroke-width="14" fill="none" stroke-linecap="round"/>'
                        f'<path d="M 70 -80 Q 110 -40 90 10" stroke="{SLAG_GLOW}" stroke-width="6" fill="none"/>')
    else:
        # shattered mould shards around the quenched, rung bell
        for x, y, a in ((-110, -40, -30), (100, -50, 25), (-90, -180, -50), (95, -200, 40), (-40, -280, -10)):
            body.append(rot(a, x, y, G.shape(P, f"M {x} {y} l 28 -8 l 10 22 l -26 10 Z", CLAY, 2.5)))
        body.append(brass_bell(P, 0, -268, 210, True, True, math.sin(w * 2) * (0.4 + q["reach"])))
        body.append(sonic_rings(0, -140, 0.4 + q["reach"], 0.3 + 0.5 * abs(math.sin(w))))
        body.append(steam_puffs(-20, -60, 5, 4, q["puff"]))
    knock = q["knock"] * 0.5
    sink = 40 * d
    out.append(crane_hook(P, sway))
    out.append(f'<g transform="translate({f(knock)} {f(bob + sink)})">{"".join(body)}</g>')
    if d:
        out.append(steam_puffs(0, -30, 6, 11, q["puff"]))
    return "".join(out)


def unrung(P, q):
    return _unrung(P, q, 1)


def unrung_phase2(P, q):
    return _unrung(P, q, 2)


# ------------------------------------------------------------------ Night 4 monsters (256 x 296, feet at 0, 0)

def slag_hauler(P, q: dict) -> str:
    """Corrupted citizen: a foundryman hauling a glowing crucible barrow, black eyes, steam rising."""
    shirt, trousers = "#5A4A3A", "#33302C"
    rim = "#E8B866"
    out = [G.legs(P, q, (-28, 8), -74, 20, trousers, "#1C1814", 8)]
    torso = "M -42 -72 L 42 -72 Q 52 -124 36 -156 Q 0 -170 -36 -156 Q -52 -124 -42 -72 Z"
    out.append(f'<path d="{torso}" fill="none" stroke="{rim}" stroke-width="8" stroke-linejoin="round" opacity="0.55"/>')
    out.append(G.shape(P, torso, shirt))
    out.append(G.shape(P, "M -30 -148 L 30 -148 L 34 -64 Q 0 -54 -34 -64 Z", APRON, 2.5))
    out.append(G.circ(P, 0, -180, 20, SKIN))
    out.append(G.shape(P, "M -24 -188 Q 0 -210 26 -190 L 30 -184 L -22 -182 Z", CAP, 2.5))
    for ex in (-7, 7):
        out.append(f'<ellipse cx="{ex}" cy="-178" rx="4.5" ry="5" fill="{CANAL_BLACK}"/>')
    # the barrow: two handles, a wheel, a glowing crucible
    dump = q["reach"]
    bx = 28 + q["step"] * 4
    by = -40 + dump * 18
    out.append(f'<path d="M -10 -110 L {f(bx - 10)} {f(by - 20)} M 18 -110 L {f(bx + 18)} {f(by - 20)}" '
               f'stroke="#5A4630" stroke-width="6" stroke-linecap="round"/>')
    out.append(G.shape(P, f"M {f(bx - 36)} {f(by - 8)} L {f(bx + 40)} {f(by - 8)} L {f(bx + 32)} {f(by + 28)} L {f(bx - 28)} {f(by + 28)} Z", IRON, 2.5))
    out.append(f'<ellipse cx="{f(bx + 4)}" cy="{f(by - 4)}" rx="28" ry="10" fill="{SLAG}" stroke="{SLAG_D}" stroke-width="2"/>'
               f'<ellipse cx="{f(bx + 4)}" cy="{f(by - 6)}" rx="18" ry="6" fill="{SLAG_GLOW}" opacity="0.8"/>')
    out.append(f'<circle cx="{f(bx + 36)}" cy="{f(by + 30)}" r="14" fill="{IRON}" stroke="{INK}" stroke-width="2.5"/>'
               f'<circle cx="{f(bx + 36)}" cy="{f(by + 30)}" r="5" fill="{IRON_L}"/>')
    if dump > 0.5:
        out.append(f'<path d="M {f(bx + 20)} {f(by)} Q {f(bx + 50)} {f(by + 30)} {f(bx + 30)} {f(by + 50)}" '
                   f'stroke="{SLAG}" stroke-width="10" fill="none" stroke-linecap="round"/>')
    out.append(steam_puffs(0, -200, 5, 17, q["puff"]))
    out.append(steam_puffs(bx, by - 20, 4, 19, q["puff"]))
    return f'<g transform="scale(0.86)">{"".join(out)}</g>'


def riveter(P, q: dict) -> str:
    """Canal-born: a barnacled creature with a heavy riveting hammer that plates neighbours."""
    w = q["wig"]
    sway = math.sin(w) * 3
    out = [f'<ellipse cx="0" cy="0" rx="62" ry="14" fill="{CANAL_BLACK}" opacity="0.75"/>']
    body = G.shape(P, "M -48 -20 Q -60 -90 -30 -140 Q 0 -168 30 -140 Q 60 -90 48 -20 Q 0 8 -48 -20 Z", BARNACLE, 3)
    out.append(body)
    for x, y, r in ((-28, -70, 10), (22, -88, 12), (-8, -120, 9), (30, -50, 8), (-34, -40, 7), (8, -40, 11)):
        out.append(f'<circle cx="{x}" cy="{y}" r="{r}" fill="{BARNACLE_D}" stroke="{INK}" stroke-width="1.5"/>'
                   f'<circle cx="{x - 2}" cy="{y - 2}" r="{r * 0.35}" fill="{BARNACLE}"/>')
    for ex in (-12, 10):
        out.append(f'<ellipse cx="{ex}" cy="-118" rx="6" ry="7" fill="{CANAL_BLACK}"/>'
                   f'<circle cx="{ex + 2}" cy="-120" r="1.8" fill="{EYE}"/>')
    # hammer arm: wind-up lifts (arm < 0), attack swings (reach)
    lift = q["arm"]
    hx, hy = 54 + q["reach"] * 30, -90 + lift * 0.4
    out.append(f'<path d="M 30 -110 Q {f(50 + sway)} -130 {f(hx)} {f(hy)}" stroke="{BARNACLE}" stroke-width="14" fill="none" stroke-linecap="round"/>')
    hammer = (f'<path d="M {f(hx)} {f(hy)} L {f(hx + 8)} {f(hy + 46)}" stroke="#5A4630" stroke-width="7" stroke-linecap="round"/>'
              + G.shape(P, f"M {f(hx - 16)} {f(hy - 10)} L {f(hx + 28)} {f(hy - 10)} L {f(hx + 28)} {f(hy + 10)} L {f(hx - 16)} {f(hy + 10)} Z", IRON, 2.5)
              + f'<rect x="{f(hx - 14)}" y="{f(hy - 8)}" width="8" height="16" fill="{IRON_L}"/>')
    out.append(rot(lift * 0.4 + q["reach"] * 50, hx, hy, hammer))
    if q["reach"] > 0.5:
        out.append(f'<rect x="70" y="-70" width="22" height="16" rx="2" fill="{IRON_L}" stroke="{INK}" stroke-width="2"/>')
    return f'<g transform="scale(0.84)">{"".join(out)}</g>'


def kiln_toad(P, q: dict) -> str:
    """Canal-born: a steam-swollen toad that blasts every unit around it outward."""
    w = q["wig"]
    swell = 1 + 0.08 * math.sin(w * 1.4) + 0.18 * q["reach"]
    out = [f'<ellipse cx="0" cy="-2" rx="70" ry="14" fill="{CANAL_BLACK}" opacity="0.8"/>']
    body = []
    body.append(G.shape(P, "M -62 -18 Q -78 -70 -40 -110 Q 0 -138 40 -110 Q 78 -70 62 -18 Q 0 10 -62 -18 Z", TOAD, 3))
    body.append(f'<ellipse cx="0" cy="-70" rx="36" ry="28" fill="{TOAD_D}" opacity="0.45"/>')
    # kiln-mouth glow
    body.append(f'<ellipse cx="0" cy="-48" rx="{f(16 + 8 * q["reach"])}" ry="{f(10 + 6 * q["reach"])}" fill="{SLAG}" opacity="0.85"/>'
                f'<ellipse cx="0" cy="-48" rx="8" ry="5" fill="{SLAG_GLOW}"/>')
    for ex, ey in ((-22, -108), (22, -108)):
        body.append(f'<ellipse cx="{ex}" cy="{ey}" rx="12" ry="14" fill="{TOAD}"/>'
                    f'<ellipse cx="{ex}" cy="{ey}" rx="6" ry="7" fill="{CANAL_BLACK}"/>'
                    f'<circle cx="{ex + 2}" cy="{ey - 2}" r="2" fill="{EYE}"/>')
    # stubby legs
    for x in (-40, 28):
        body.append(G.shape(P, f"M {x} -20 L {x + 18} -20 L {x + 22} 4 L {x - 4} 4 Z", TOAD_D, 2.5))
    out.append(f'<g transform="translate(0 -40) scale({f(swell)}) translate(0 40)">{"".join(body)}</g>')
    out.append(steam_puffs(0, -130, 6, 23, q["puff"]))
    if q["reach"] > 0.45:
        for a in range(0, 360, 45):
            rad = math.radians(a)
            out.append(f'<path d="M {f(20 * math.cos(rad))} {f(-50 + 12 * math.sin(rad))} '
                       f'L {f(70 * math.cos(rad))} {f(-50 + 40 * math.sin(rad))}" stroke="{STEAM}" stroke-width="5" '
                       f'opacity="0.7" stroke-linecap="round"/>')
    return "".join(out)


CHARACTERS = {
    "enemies/slag_hauler": (slag_hauler, 71),
    "enemies/riveter": (riveter, 72),
    "enemies/kiln_toad": (kiln_toad, 73),
    "enemies/unrung": (unrung, 81),
    "enemies/unrung/unrung_phase2": (unrung_phase2, 82),
}


def canvas(name: str):
    return BIG if name in BOSS else (G.W, G.H, G.FEET)


def frame_svg(draw, seed: int, q: dict, size) -> str:
    if size != BIG:
        return G.frame_svg(draw, seed, q, size)
    qq = dict(q)
    d = q["down"]
    svg = G.frame_svg(lambda P, _q: draw(P, q), seed, dict(qq, down=0.0), size, sink=True)
    if d:
        svg = svg.replace('<g opacity="1"', f'<g opacity="{f(1 - 0.2 * d)}"', 1)
    return svg


# ------------------------------------------------------------------ wind-ups

def swoosh(cx, cy, r, a0, a1, w=8) -> str:
    p0 = (cx + r * math.cos(math.radians(a0)), cy + r * math.sin(math.radians(a0)))
    p1 = (cx + r * math.cos(math.radians(a1)), cy + r * math.sin(math.radians(a1)))
    return (f'<path d="M {f(p0[0])} {f(p0[1])} A {r} {r} 0 0 1 {f(p1[0])} {f(p1[1])}" stroke="{INK}" stroke-width="{w + 6}" fill="none" stroke-linecap="round"/>'
            f'<path d="M {f(p0[0])} {f(p0[1])} A {r} {r} 0 0 1 {f(p1[0])} {f(p1[1])}" stroke="{BONE}" stroke-width="{w}" fill="none" stroke-linecap="round"/>')


def swell_ring(y, rx, ry) -> str:
    return "".join(f'<ellipse cx="0" cy="{y}" rx="{rx + k * 16}" ry="{ry + k * 5}" fill="none" stroke="{BONE}" stroke-width="{4 - k}" opacity="{0.9 - k * 0.25}"/>' for k in range(3))


def roll_lines(x, y, n=3) -> str:
    return "".join(f'<path d="M {x + k * 22} {y - 18 + k * 6} l 30 0" stroke="{BONE}" stroke-width="5" stroke-linecap="round" opacity="{0.9 - k * 0.2}"/>' for k in range(n))


def pour_arc() -> str:
    return (f'<path d="M 80 -90 Q 130 -40 100 20" stroke="{INK}" stroke-width="12" fill="none" stroke-dasharray="14 10"/>'
            f'<path d="M 80 -90 Q 130 -40 100 20" stroke="{BONE}" stroke-width="6" fill="none" stroke-dasharray="14 10"/>')


POSES: dict[tuple[str, str], dict] = {
    ("slag_hauler", "slag_hauler_charge"): dict(q=dict(arm=20, reach=0.35), t=(1.12, 0.9, 12, 8, 0), acc=lambda: roll_lines(40, -40), fit=0.9),
    ("slag_hauler", "slag_hauler_dump"): dict(q=dict(reach=1.0, arm=40), t=(1.05, 0.92, 8, 4, 0), acc=lambda: pour_arc(), fit=0.9),
    ("riveter", "riveter_plate"): dict(q=dict(arm=-70), t=(1.0, 1.06, -6, 0, 0), acc=lambda: swoosh(40, -80, 70, -80, 20)),
    ("riveter", "riveter_hammer"): dict(q=dict(reach=0.6, arm=30), t=(1.1, 0.92, 10, 4, 0), acc=lambda: swoosh(50, -70, 64, -40, 50)),
    ("kiln_toad", "kiln_toad_vent"): dict(q=dict(reach=0.7), t=(1.22, 1.18, 0, 0, 0), acc=lambda: swell_ring(-8, 84, 16)),
    ("kiln_toad", "kiln_toad_slam"): dict(q=dict(reach=0.4, arm=20), t=(1.18, 0.86, 6, 0, 0), acc=lambda: swell_ring(-4, 70, 14)),
    ("unrung", "unrung_mould_pour"): dict(q=dict(reach=1.0), acc=lambda: pour_arc() + swell_ring(-20, 180, 30)),
    ("unrung_phase2", "unrung_near_ring"): dict(q=dict(reach=0.6, wig=2.0), acc=lambda: swell_ring(-140, 120, 28)),
    ("unrung_phase2", "unrung_far_ring"): dict(q=dict(reach=1.0, wig=3.0), acc=lambda: swell_ring(-140, 200, 44)),
}


def folder(frames: str) -> str:
    return "enemies/unrung" if frames.startswith("unrung") else f"enemies/{frames}"


def windup_png(frames: str, iid: str, fr: int) -> Path:
    return ROOT / f"assets/sprites/{folder(frames)}/windups/{frames}_{iid}_{fr}.png"


def windup_svg(frames: str, iid: str, fr: int) -> str:
    p = POSES[(frames, iid)]
    q = G.pose("idle", 1)
    q.update(p["q"])
    sx, sy, rt, dx, dy = p.get("t", (1, 1, 0, 0, 0))
    k = 1.0 if fr == 1 else 0.5
    sx, sy, rt, dx, dy = 1 + (sx - 1) * k, 1 + (sy - 1) * k, rt * k, dx * k, dy * k
    if fr == 0:
        q = {key: (v * 0.5 if key in p["q"] else v) for key, v in q.items()}
    base = globals()[frames]
    boss = frames in BOSS

    def draw(P, qq):
        body = base(P, qq)
        if not boss:
            body = f'<g transform="translate({f(dx)} {f(dy)}) rotate({f(rt)}) scale({f(sx)} {f(sy)})">{body}</g>'
        body += p["acc"]() if fr == 1 else ""
        fit = p.get("fit", 1.0)
        return f'<g transform="scale({f(fit)})">{body}</g>' if fit != 1.0 else body

    seed = 600 + list(POSES).index((frames, iid))
    return frame_svg(draw, seed, q, canvas(frames))


def windup_frames_tres(frames: str, iid: str) -> str:
    rel = f"assets/sprites/{folder(frames)}/windups/{frames}_{iid}"
    return ('[gd_resource type="SpriteFrames" load_steps=3 format=3]\n\n'
            f'[ext_resource type="Texture2D" path="res://{rel}_0.png" id="1"]\n'
            f'[ext_resource type="Texture2D" path="res://{rel}_1.png" id="2"]\n\n'
            '[resource]\nanimations = [{\n"frames": [{\n"duration": 1.0,\n"texture": ExtResource("1")\n}, '
            '{\n"duration": 1.0,\n"texture": ExtResource("2")\n}],\n"loop": false,\n"name": &"windup",\n"speed": 6.6667\n}, '
            '{\n"frames": [{\n"duration": 1.0,\n"texture": ExtResource("2")\n}],\n"loop": true,\n"name": &"idle",\n"speed": 1.0\n}]\n')


def selected() -> tuple[list[str], list[tuple[str, str]]]:
    keys, poses = list(CHARACTERS), list(POSES)
    if "--only" in sys.argv:
        names = sys.argv[sys.argv.index("--only") + 1].split(",")
        keys = [k for k in keys if any(G.split_key(k)[1].startswith(n) for n in names)]
        poses = [p for p in poses if any(p[0].startswith(n) for n in names)]
    return keys, poses


def jobs() -> list[dict]:
    TMP.mkdir(parents=True, exist_ok=True)
    out = []
    keys, poses = selected()
    for key in keys:
        draw, seed = CHARACTERS[key]
        fold, name = G.split_key(key)
        w, h, _ = size = canvas(name)
        for anim, (n, _, _) in G.ANIMS.items():
            for i in range(n):
                src = TMP / f"{name}_{anim}_{i}.svg"
                src.write_text(frame_svg(draw, seed, G.pose(anim, i), size))
                out.append({"in": str(src), "out": str(ROOT / f"assets/sprites/{fold}/{name}_{anim}_{i}.png"), "w": w, "h": h})
    for frames, iid in poses:
        w, h, _ = canvas(frames)
        for fr in (0, 1):
            src = TMP / f"{frames}_{iid}_{fr}.svg"
            src.write_text(windup_svg(frames, iid, fr))
            out.append({"in": str(src), "out": str(windup_png(frames, iid, fr)), "w": w, "h": h})
    return out


def write_tres() -> None:
    keys, poses = selected()
    for key in keys:
        fold, name = G.split_key(key)
        (ROOT / f"assets/sprites/{fold}/{name}_frames.tres").write_text(G.sprite_frames_tres(key))
    for frames, iid in poses:
        p = ROOT / f"assets/sprites/{folder(frames)}/windups/{frames}_{iid}.tres"
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_text(windup_frames_tres(frames, iid))


if __name__ == "__main__":
    if "--tres" in sys.argv:
        write_tres()
        print("SpriteFrames written")
    else:
        j = jobs()
        (TMP / "jobs.json").write_text(json.dumps(j))
        print(f"{len(j)} frame jobs written to {TMP / 'jobs.json'}")
