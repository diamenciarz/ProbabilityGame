"""Placeholder sprites: all ten heroes, the enemies and the Move summons.

Run: python3 tools/art/gen_sprites.py && node tools/art/render_batch.js /tmp/bb_sprites/jobs.json
     python3 tools/art/gen_sprites.py --tres   (writes the SpriteFrames .tres files)
     Add `--only stoker,lamp` to either command to redo only those characters.

Each frame is an SVG drawn from a pose, rasterised to a 256 x 296 PNG (2x).
The feet sit at (128, 232) in every frame, so an AnimatedSprite2D with
centered = true needs offset (0, -84) to put the feet on the hex centre.
SVG filters (displacement and grain) are allowed here because the output is PNG.
"""
from __future__ import annotations

import json
import math
import sys
from pathlib import Path

from svgkit import ROOT, f, polyline, tapered

W, H = 256, 296
FEET = (128, 232)
TMP = Path("/tmp/bb_sprites")

LAMP = "#D9B98A"
SHADOW_TEAL = "#16343A"

# animation name: (frame count, fps, loop)
ANIMS = {"idle": (4, 4.0, True), "move": (4, 8.0, True), "attack": (4, 10.0, False),
         "hit": (2, 10.0, False), "down": (3, 6.0, False)}


def mix(a: str, b: str, t: float) -> str:
    a_, b_ = a.lstrip("#"), b.lstrip("#")
    ca = [int(a_[i:i + 2], 16) for i in (0, 2, 4)]
    cb = [int(b_[i:i + 2], 16) for i in (0, 2, 4)]
    return "#" + "".join(f"{round(x + (y - x) * t):02X}" for x, y in zip(ca, cb))


class Paint:
    """Collects one lit gradient per base colour: Lamp rim upper-left, teal shadow lower-right."""

    def __init__(self) -> None:
        self.defs: dict[str, str] = {}

    def __call__(self, c: str) -> str:
        gid = "g" + c.lstrip("#")
        if gid not in self.defs:
            self.defs[gid] = (
                f'<linearGradient id="{gid}" x1="0" y1="0" x2="1" y2="1">'
                f'<stop offset="0" stop-color="{mix(c, LAMP, 0.38)}"/><stop offset="0.45" stop-color="{c}"/>'
                f'<stop offset="1" stop-color="{mix(c, SHADOW_TEAL, 0.55)}"/></linearGradient>')
        return f"url(#{gid})"

    def edge(self, c: str) -> str:
        return mix(c, "#05070B", 0.65)


def shape(p: Paint, d: str, c: str, sw: float = 3.0, extra: str = "") -> str:
    return f'<path d="{d}" fill="{p(c)}" stroke="{p.edge(c)}" stroke-width="{f(sw)}" stroke-linejoin="round"{extra}/>'


def circ(p: Paint, x, y, r, c: str, sw: float = 3.0) -> str:
    return f'<circle cx="{f(x)}" cy="{f(y)}" r="{f(r)}" fill="{p(c)}" stroke="{p.edge(c)}" stroke-width="{f(sw)}"/>'


def flat(d: str, c: str, op: float = 1.0) -> str:
    return f'<path d="{d}" fill="{c}" opacity="{f(op)}"/>'


def rot(deg: float, x: float, y: float, inner: str) -> str:
    return f'<g transform="rotate({f(deg)} {f(x)} {f(y)})">{inner}</g>'


def tentacle(p: Paint, segs, w0, w1, c, suck: bool = True) -> str:
    d, s = tapered(polyline(segs, 24), w0, w1)
    out = shape(p, d, c, 2.5)
    if suck:
        out += "".join(f'<circle cx="{f(x)}" cy="{f(y)}" r="{f(r)}" fill="#C9B9A0" opacity="0.6"/>' for x, y, r in s)
    return out


# ------------------------------------------------------------------ poses

def pose(anim: str, i: int) -> dict:
    """Shared pose curves. Characters read the fields they need."""
    p = {"bob": 0.0, "lean": 0.0, "arm": 0.0, "step": 0.0, "wig": 0.0, "flash": 0.0, "knock": 0.0, "down": 0.0, "puff": 0.0, "reach": 0.0}
    if anim == "idle":
        p["bob"] = [0, -2, -3, -1][i]
        p["wig"] = i * math.pi / 2
        p["puff"] = i / 4
        p["arm"] = [0, 4, 8, 4][i]
    elif anim == "move":
        p["bob"] = [0, -6, 0, -6][i]
        p["step"] = [1, 0, -1, 0][i]
        p["lean"] = 5
        p["wig"] = i * math.pi / 2 + 0.6
    elif anim == "attack":
        p["arm"] = [-45, 70, 95, 20][i]
        p["lean"] = [-6, 8, 10, 2][i]
        p["reach"] = [0, 0.8, 1.0, 0.3][i]
        p["wig"] = i
    elif anim == "hit":
        p["flash"] = [0.85, 0.25][i]
        p["knock"] = [-10, -4][i]
        p["lean"] = [-10, -4][i]
    elif anim == "down":
        p["down"] = [0.35, 0.75, 1.0][i]
    return p


# ------------------------------------------------------------------ heroes

def stoker(P: Paint, q: dict) -> str:
    iron, rust, steam, soot, skin, brass = "#6D747B", "#7A3A1E", "#A9B1B8", "#1A1A1C", "#B98463", "#B08D46"
    s = q["step"] * 8
    out = []
    # boiler on the back with chimney stack on the right shoulder
    out.append(shape(P, "M -52 -182 Q -52 -196 -38 -196 L 38 -196 Q 52 -196 52 -182 L 52 -96 L -52 -96 Z", iron))
    out.append(shape(P, "M 30 -244 L 52 -244 L 52 -186 L 30 -186 Z", "#4A4F55"))
    out.append(shape(P, "M 26 -252 L 56 -252 L 56 -242 L 26 -242 Z", soot))
    for k in range(3):  # steam puffs leaking from the stack
        t = (q["puff"] + k / 3) % 1
        out.append(f'<circle cx="{f(41 + 10 * t + k * 4)}" cy="{f(-258 - 40 * t)}" r="{f(7 + 10 * t)}" fill="{steam}" opacity="{f(0.7 * (1 - t))}"/>')
    # legs and boots
    for x, dy in ((-30, s), (14, -s)):
        out.append(shape(P, f"M {x} {-64 + dy * 0.3} L {x + 20} {-64 + dy * 0.3} L {x + 20} {-14 + min(dy, 0)} L {x} {-14 + min(dy, 0)} Z", "#3A3A40"))
        out.append(shape(P, f"M {x - 4} {-16 + min(dy, 0)} L {x + 26} {-16 + min(dy, 0)} L {x + 26} {min(dy, 0)} L {x - 4} {min(dy, 0)} Z", soot))
    # top-heavy torso: rust jacket, soot apron
    out.append(shape(P, "M -64 -160 L 64 -160 L 50 -58 L -50 -58 Z", rust))
    out.append(shape(P, "M -36 -130 L 36 -130 L 32 -58 L -32 -58 Z", "#2B2522"))
    out.append(f'<rect x="-50" y="-74" width="100" height="10" fill="{brass}" stroke="#2B2010" stroke-width="2"/>')
    # gauge on the boiler, peeking over the left shoulder
    out.append(circ(P, -40, -184, 13, "#E6E0D2", 2.5))
    out.append(f'<path d="M -40 -184 L -32 -192" stroke="#1A1A1C" stroke-width="3"/>')
    # head with goggles
    out.append(circ(P, 0, -174, 20, skin))
    out.append(f'<rect x="-21" y="-182" width="42" height="9" rx="4" fill="#4A3A20"/>')
    out.append(f'<circle cx="-8" cy="-178" r="6" fill="{brass}" stroke="#2B2010" stroke-width="2"/><circle cx="8" cy="-178" r="6" fill="{brass}" stroke="#2B2010" stroke-width="2"/>')
    # left arm hangs
    out.append(shape(P, "M -70 -154 L -50 -154 L -48 -90 L -70 -90 Z", rust))
    out.append(circ(P, -59, -84, 12, "#5A3A26"))
    # right arm with the coal shovel swings from the shoulder
    arm = (shape(P, "M 50 -154 L 72 -154 L 72 -90 L 50 -90 Z", rust)
           + circ(P, 61, -84, 12, "#5A3A26")
           + f'<path d="M 61 -84 L 61 0" stroke="#5A4630" stroke-width="7" stroke-linecap="round"/>'
           + shape(P, "M 46 -6 L 76 -6 L 80 26 L 42 26 Z", "#55595E"))
    out.append(rot(q["arm"], 61, -150, arm))
    if q["reach"] > 0.5:  # hot coals thrown by the swing
        for k in range(4):
            out.append(f'<circle cx="{f(96 + k * 12)}" cy="{f(-40 - k * 10)}" r="5" fill="#F0A050" opacity="{f(0.9 - k * 0.15)}"/>')
    return "".join(out)


def kitchen_witch(P: Paint, q: dict) -> str:
    cream, mustard, olive, copper, skin, iron = "#D8CDB4", "#B39A3A", "#4C5427", "#9A5E36", "#C99A78", "#55595E"
    sway = q["step"] * 6
    out = []
    # cauldron on a hip chain (left)
    out.append(f'<path d="M -30 -92 L -52 -60" stroke="#3A3530" stroke-width="3"/>')
    out.append(circ(P, -58, -42, 20, copper))
    out.append(f'<rect x="-80" y="-62" width="44" height="7" rx="3" fill="#5E3A20"/>')
    for k in range(2):
        t = (q["puff"] + k / 2) % 1
        out.append(f'<circle cx="{f(-58 + 6 * math.sin(t * 6))}" cy="{f(-70 - 30 * t)}" r="{f(5 + 6 * t)}" fill="#E6E0D2" opacity="{f(0.6 * (1 - t))}"/>')
    # bell skirt and apron
    out.append(shape(P, f"M -14 -112 L 14 -112 Q 40 -60 {f(62 + sway)} -6 Q 0 6 {f(-62 + sway)} -6 Q -40 -60 -14 -112 Z", olive))
    out.append(shape(P, f"M -12 -98 L 12 -98 L {f(30 + sway / 2)} -16 Q 0 -8 {f(-30 + sway / 2)} -16 Z", cream, 2.5))
    # shawl and head
    out.append(shape(P, "M -34 -108 Q 0 -134 34 -108 L 22 -90 Q 0 -100 -22 -90 Z", mustard))
    out.append(circ(P, 0, -130, 15, skin))
    # bent-tipped hat
    out.append(shape(P, "M -40 -142 Q 0 -154 40 -142 Q 0 -132 -40 -142 Z", "#2E3318"))
    out.append(shape(P, "M -20 -145 Q -10 -190 10 -214 Q 22 -224 34 -212 Q 20 -206 16 -190 Q 14 -168 20 -145 Z", "#363C1C"))
    out.append(f'<path d="M -18 -148 Q 0 -152 19 -148" stroke="{mustard}" stroke-width="5" fill="none"/>')
    # arm with the long ladle held out sideways
    arm = (shape(P, "M 14 -112 L 54 -102 L 52 -92 L 12 -98 Z", mustard, 2.5)
           + circ(P, 56, -97, 7, skin, 2)
           + f'<path d="M 50 -97 L 128 -110" stroke="{iron}" stroke-width="5" stroke-linecap="round"/>'
           + circ(P, 132, -104, 10, iron, 2.5))
    out.append(rot(-q["arm"] * 0.8, 14, -106, arm))
    if q["reach"] > 0.5:  # flung stew
        for k in range(4):
            out.append(f'<circle cx="{f(150 + k * 10)}" cy="{f(-130 - k * 8)}" r="{f(6 - k)}" fill="{cream}" opacity="0.85"/>')
    return "".join(out)


def affineur(P: Paint, q: dict) -> str:
    rind, apron, smock, brown, skin, iron = "#C9A93C", "#3E6E5C", "#E3DCCB", "#4A3A2A", "#C08F6E", "#55595E"
    s = q["step"] * 7
    crouch = 14 * q["reach"]
    out = []
    # short planted legs
    for x, dy in ((-26, s), (8, -s)):
        out.append(shape(P, f"M {x} {-52 + crouch} L {x + 18} {-52 + crouch} L {x + 18} {-12 + min(dy, 0)} L {x} {-12 + min(dy, 0)} Z", brown))
        out.append(shape(P, f"M {x - 3} {-14 + min(dy, 0)} L {x + 22} {-14 + min(dy, 0)} L {x + 22} {min(dy, 0)} L {x - 3} {min(dy, 0)} Z", "#2A2018"))
    # stocky smock body with the cellar-green apron
    out.append(shape(P, f"M -46 {-128 + crouch} L 46 {-128 + crouch} L 50 {-46 + crouch} L -50 {-46 + crouch} Z", smock))
    out.append(shape(P, f"M -30 {-108 + crouch} L 30 {-108 + crouch} L 36 {-44 + crouch} L -36 {-44 + crouch} Z", apron, 2.5))
    out.append(f'<path d="M -8 {-60 + crouch} L -8 {-30 + crouch}" stroke="{iron}" stroke-width="4" stroke-linecap="round"/>')
    out.append(f'<path d="M -44 {-128 + crouch} L -20 {-96 + crouch}" stroke="#8FA8A0" stroke-width="8" stroke-linecap="round"/>')
    # head and flat beret
    out.append(circ(P, 0, -142 + crouch, 17, skin))
    out.append(shape(P, f"M -24 {-152 + crouch} Q 0 {-170 + crouch} 26 {-154 + crouch} Q 2 {-146 + crouch} -24 {-152 + crouch} Z", brown, 2.5))
    # the wheel at the right side, rolled out on attack
    wx = 62 + 36 * q["reach"]
    wy = -70 + crouch * 0.5 + 38 * q["reach"]
    spin = q["arm"] * 2
    wheel = (circ(P, wx, wy, 42, rind)
             + f'<circle cx="{f(wx)}" cy="{f(wy)}" r="28" fill="none" stroke="#8A7020" stroke-width="3"/>'
             + f'<path d="M {f(wx - 20)} {f(wy - 8)} l 12 6 M {f(wx + 6)} {f(wy + 14)} l 10 -4" stroke="#8A7020" stroke-width="3"/>')
    out.append(rot(spin, wx, wy, wheel))
    if q["reach"] < 0.5:
        out.append(circ(P, wx - 34, wy - 4, 10, skin, 2))
    return "".join(out)


# ------------------------------------------------------------------ enemies

def spawnling(P: Paint, q: dict) -> str:
    body, belly = "#1E3A36", "#2F5A4C"
    w = q["wig"]
    out = []
    for k, sx in enumerate((-1, -0.4, 0.4, 1)):
        ph = math.sin(w + k) * 8 + q["step"] * 6 * sx
        out.append(tentacle(P, [((sx * 14, -26), (sx * 30, -16), (sx * 44 + ph, -6), (sx * 50 + ph, 0))], 14, 3, body, False))
    lunge = q["reach"] * 22
    out.append(shape(P, f"M {f(-34 + lunge)} -30 Q {f(-34 + lunge)} -78 {f(4 + lunge)} -80 Q {f(40 + lunge)} -78 {f(40 + lunge)} -32 Q {f(4 + lunge)} -14 {f(-34 + lunge)} -30 Z", body))
    out.append(flat(f"M {f(-18 + lunge)} -36 Q {f(4 + lunge)} -24 {f(26 + lunge)} -36 Q {f(4 + lunge)} -30 {f(-18 + lunge)} -36 Z", belly))
    # one big bile eye and a toothed mouth
    out.append(f'<circle cx="{f(6 + lunge)}" cy="-56" r="13" fill="#0B1410"/><circle cx="{f(6 + lunge)}" cy="-56" r="10" fill="#9DD07A"/>'
               f'<ellipse cx="{f(8 + lunge)}" cy="-56" rx="3" ry="8" fill="#0B1410"/>')
    out.append(f'<path d="M {f(-6 + lunge)} -34 L {f(24 + lunge)} -34" stroke="#0B1410" stroke-width="5"/>'
               + "".join(f'<path d="M {f(-4 + lunge + t * 6)} -36 l 3 6 l 3 -6 Z" fill="#E6E0D2"/>' for t in range(5)))
    for x, y in ((-20, -60), (-26, -48), (22, -70)):  # barnacles
        out.append(f'<circle cx="{f(x + lunge)}" cy="{y}" r="3.5" fill="#C9B9A0"/>')
    return "".join(out)


def drowned_citizen(P: Paint, q: dict) -> str:
    coat, skin, bile, hat = "#2E3A44", "#7F8F86", "#4F8A3A", "#1C2026"
    s = q["step"] * 10
    out = []
    # long thin legs
    out.append(f'<path d="M -10 -74 L {f(-16 + s)} 0" stroke="#1C2026" stroke-width="10" stroke-linecap="round"/>')
    out.append(f'<path d="M 10 -74 L {f(14 - s)} 0" stroke="#1C2026" stroke-width="10" stroke-linecap="round"/>')
    # hunched coat leaning forward
    out.append(shape(P, "M -30 -80 L 22 -80 Q 40 -130 18 -158 Q -8 -170 -26 -146 Q -40 -116 -30 -80 Z", coat))
    out.append(f'<path d="M -30 -80 L -36 -62 L -20 -76 L -12 -60 L 0 -78 L 10 -60 L 22 -80" fill="{coat}" stroke="#121820" stroke-width="2"/>')
    # bile growth bursting from the shoulder
    out.append(circ(P, -16, -156, 16, bile, 2.5) + circ(P, -30, -146, 10, bile, 2) + circ(P, -4, -170, 8, bile, 2))
    out.append(f'<circle cx="-18" cy="-158" r="4" fill="#B6E38F"/>')
    # drooping head and crushed hat, pushed forward
    out.append(circ(P, 30, -150, 14, skin))
    out.append(f'<path d="M 18 -160 L 42 -168 L 46 -190 L 26 -184 Z" fill="{hat}" stroke="#05070B" stroke-width="2"/>'
               f'<path d="M 14 -160 L 48 -170" stroke="{hat}" stroke-width="5"/>')
    out.append(f'<circle cx="36" cy="-150" r="3" fill="#B6E38F"/>')
    # one too-long arm that drags, swung on attack
    arm = (f'<path d="M 18 -140 Q 40 -100 44 -40" stroke="{coat}" stroke-width="12" fill="none" stroke-linecap="round"/>'
           + f'<path d="M 44 -40 l 6 14 M 44 -40 l -2 16 M 44 -40 l 12 8" stroke="{skin}" stroke-width="4" stroke-linecap="round"/>')
    out.append(rot(q["arm"] * 0.9, 18, -140, arm))
    for k in range(3):  # drips
        out.append(f'<ellipse cx="{-20 + k * 16}" cy="{f(-56 + ((q["puff"] * 40 + k * 13) % 40))}" rx="2" ry="4" fill="#5A8A90" opacity="0.7"/>')
    return "".join(out)


def lamprey(P: Paint, q: dict) -> str:
    body, belly = "#33453A", "#6A7A5C"
    w = q["wig"]
    lx = q["reach"] * 40
    sw = math.sin(w) * 10
    out = [f'<ellipse cx="0" cy="-4" rx="58" ry="14" fill="#12343B" stroke="#0A1A1E" stroke-width="3"/>',
           f'<ellipse cx="0" cy="-6" rx="44" ry="8" fill="#1E4A50"/>']
    segs = [((0, -6), (-30 + sw, -50), (40 - sw, -90), (10 + lx, -130)),
            ((10 + lx, -130), (0 + lx, -150), (20 + lx, -166), (36 + lx, -168))]
    d, _ = tapered(polyline(segs, 30), 46, 30)
    out.append(shape(P, d, body))
    d2, _ = tapered(polyline([((6, -10), (-20 + sw, -50), (46 - sw, -90), (18 + lx, -128))], 30), 14, 8)
    out.append(flat(d2, belly, 0.7))
    for k in range(5):  # gill slits
        out.append(f'<path d="M {f(-6 + lx * 0.6 + k * 3)} {-100 - k * 7} l 10 -3" stroke="#0C140F" stroke-width="3"/>')
    # round toothed mouth facing forward
    mx, my = 46 + lx, -168
    out.append(f'<ellipse cx="{f(mx)}" cy="{my}" rx="{f(18 + q["reach"] * 6)}" ry="22" fill="#2A0E10" stroke="#0A0506" stroke-width="3"/>')
    for k in range(10):
        a = k * math.pi / 5
        out.append(f'<path d="M {f(mx + math.cos(a) * 16)} {f(my + math.sin(a) * 19)} L {f(mx + math.cos(a + 0.2) * 8)} {f(my + math.sin(a + 0.2) * 10)} '
                   f'L {f(mx + math.cos(a - 0.2) * 8)} {f(my + math.sin(a - 0.2) * 10)} Z" fill="#E6E0D2"/>')
    out.append(f'<circle cx="{f(24 + lx)}" cy="-176" r="4" fill="#9DD07A"/>')
    return "".join(out)


def choir_singer(P: Paint, q: dict) -> str:
    robe, surplice, skin = "#2B2238", "#B7AE9C", "#8C9A90"
    sing = 1 if q["reach"] > 0.5 else 0
    out = []
    for k, sx in enumerate((-1, 1)):  # tendrils from the sleeves
        ph = math.sin(q["wig"] + k * 2) * 10
        out.append(tentacle(P, [((sx * 34, -110), (sx * 60, -90 + ph), (sx * 54, -50), (sx * 70, -30 + ph))], 12, 3, "#3A3050", False))
    out.append(shape(P, f"M -16 -150 L 16 -150 L 42 -4 Q 0 6 -42 -4 Z", robe))
    out.append(shape(P, "M -30 -150 Q 0 -166 30 -150 L 36 -112 Q 0 -100 -36 -112 Z", surplice))
    out.append(f'<path d="M -20 -112 L 20 -112 L 0 -96 Z" fill="{surplice}" stroke="#4A453C" stroke-width="2"/>')
    # hymnal held at the chest
    out.append(f'<rect x="-18" y="-96" width="36" height="24" rx="2" fill="#3A2B14" stroke="#B08D46" stroke-width="2"/>')
    # long eyeless head, tipped back and gaping when it sings
    tilt = -18 * sing
    head = (shape(P, "M -15 -160 Q -18 -204 0 -212 Q 18 -204 15 -160 Q 0 -150 -15 -160 Z", skin)
            + f'<ellipse cx="0" cy="-178" rx="{f(7 + 4 * sing)}" ry="{f(10 + 8 * sing)}" fill="#0A0608"/>')
    out.append(rot(tilt, 0, -158, head))
    if sing:  # sound rings
        for r in (18, 30, 44):
            out.append(f'<circle cx="8" cy="-206" r="{r}" fill="none" stroke="#E6E0D2" stroke-width="3" opacity="{f(0.7 - r / 80)}"/>')
    for x, y in ((-24, -60), (20, -40), (-10, -28)):  # extra mouths on the robe
        out.append(f'<ellipse cx="{x}" cy="{y}" rx="7" ry="4" fill="#0A0608"/><path d="M {x - 5} {y} l 2 -2 l 2 2 l 2 -2 l 2 2" stroke="#C9B9A0" stroke-width="1.5" fill="none"/>')
    return "".join(out)


def bell_jar_abbess(P: Paint, q: dict) -> str:
    habit, wimple, brass, bile = "#1E1A26", "#C9C0AC", "#B08D46", "#4F8A3A"
    w = q["wig"]
    raise_ = q["reach"]
    out = []
    for k in range(5):  # tentacles from under the hem
        x = -64 + k * 32
        ph = math.sin(w + k * 1.3) * 10
        out.append(tentacle(P, [((x, -16), (x + ph, 0), (x * 1.3 + ph, 6), (x * 1.5, 2))], 16, 3, "#2A3A30", True))
    out.append(shape(P, "M -36 -170 L 36 -170 L 84 -10 Q 0 6 -84 -10 Z", habit))
    out.append(shape(P, "M -44 -176 Q 0 -196 44 -176 L 50 -136 Q 0 -120 -50 -136 Z", wimple))
    # a brass bell hung at the waist
    out.append(shape(P, "M 0 -112 C 14 -112 15 -96 16 -86 L 22 -76 L -22 -76 L -16 -86 C -15 -96 -14 -112 0 -112 Z", brass, 2.5))
    out.append(f'<circle cx="0" cy="-70" r="4" fill="{brass}"/>')
    # arms raise to toll
    for sx in (-1, 1):
        arm = shape(P, f"M {sx * 40} -160 L {sx * 76} -116 L {sx * 66} -104 L {sx * 32} -140 Z", habit)
        arm += f'<circle cx="{sx * 74}" cy="-108" r="8" fill="#8C9A90" stroke="#3A403C" stroke-width="2"/>'
        out.append(rot(-sx * 70 * raise_, sx * 36, -156, arm))
    # the bell jar head with something inside
    glow = 0.25 + 0.45 * raise_
    out.append(f'<path d="M -34 -186 L -34 -228 Q -34 -262 0 -264 Q 34 -262 34 -228 L 34 -186 Z" fill="#2F5A5A" opacity="0.45" stroke="#C9D8D4" stroke-width="3"/>')
    out.append(f'<circle cx="0" cy="-222" r="28" fill="{bile}" opacity="{f(glow)}"/>')
    out.append(tentacle(P, [((-14, -192), (-24, -210), (-10, -232), (-2, -226))], 8, 2, "#3A5A40", False))
    out.append(tentacle(P, [((16, -192), (26, -214), (12, -236), (6, -228))], 8, 2, "#3A5A40", False))
    out.append(f'<circle cx="2" cy="-222" r="11" fill="#E6E0D2"/><circle cx="4" cy="-222" r="6" fill="#9DD07A"/><circle cx="5" cy="-222" r="3" fill="#0A0608"/>')
    out.append(f'<path d="M -24 -246 Q -20 -256 -10 -258" stroke="#FFFFFF" stroke-width="4" fill="none" opacity="0.7"/>')
    out.append(f'<rect x="-40" y="-190" width="80" height="8" rx="3" fill="{brass}" stroke="#2B2010" stroke-width="2"/>')
    return '<g transform="scale(0.85)">' + "".join(out) + "</g>"


# ------------------------------------------------------------------ heroes: the other seven classes

def legs(P: Paint, q: dict, xs, top: float, w: float, c: str, boot: str, step: float = 8) -> str:
    """Two straight legs with boots; feet on y = 0, stepping with q['step']."""
    s = q["step"] * step
    out = []
    for x, dy in zip(xs, (s, -s)):
        lift = min(dy, 0)
        out.append(shape(P, f"M {f(x)} {f(top)} L {f(x + w)} {f(top)} L {f(x + w)} {f(-12 + lift)} L {f(x)} {f(-12 + lift)} Z", c))
        out.append(shape(P, f"M {f(x - 3)} {f(-14 + lift)} L {f(x + w + 5)} {f(-14 + lift)} L {f(x + w + 5)} {f(lift)} L {f(x - 3)} {f(lift)} Z", boot, 2.5))
    return "".join(out)


def bellringer(P: Paint, q: dict) -> str:
    cassock, bronze, amber, cloak, skin, wood = "#D6CCB5", "#A87A3D", "#C9963F", "#2C3550", "#C99A78", "#5A4630"
    out = []
    # night-blue cloak behind, small cassocked body
    out.append(shape(P, "M -24 -112 L 24 -112 L 42 -6 L -42 -6 Z", cloak))
    out.append(legs(P, q, (-16, 2), -30, 13, "#2A2620", "#1A1612", 5))
    out.append(shape(P, "M -18 -110 L 18 -110 L 30 -22 L -30 -22 Z", cassock))
    out.append(f'<path d="M 0 -108 L 0 -24" stroke="{amber}" stroke-width="4"/>')
    out.append(f'<path d="M -30 -24 L 30 -24" stroke="{amber}" stroke-width="5"/>')
    # pocket watch on a chain
    out.append(f'<path d="M -6 -70 Q -14 -60 -16 -52" stroke="{bronze}" stroke-width="2" fill="none"/>' + circ(P, -16, -48, 5, bronze, 1.5))
    out.append(circ(P, 0, -124, 14, skin))
    # wooden yoke on the shoulders, posts up to a crossbar above the head
    out.append(f'<path d="M -30 -106 L 30 -106" stroke="{wood}" stroke-width="8" stroke-linecap="round"/>')
    out.append(f'<path d="M -26 -106 L -26 -214 M 26 -106 L 26 -214" stroke="{wood}" stroke-width="6"/>')
    out.append(f'<path d="M -34 -214 L 34 -214" stroke="{wood}" stroke-width="8" stroke-linecap="round"/>')
    # the bell, swinging slightly; rung on attack
    swing = math.sin(q["wig"]) * 4 + (12 if q["reach"] > 0.5 else 0) * (1 if q["arm"] > 80 else -1)
    bell = (shape(P, "M 0 -210 C 18 -210 20 -190 21 -176 L 30 -158 L -30 -158 L -21 -176 C -20 -190 -18 -210 0 -210 Z", bronze)
            + f'<path d="M -30 -158 L 30 -158" stroke="{amber}" stroke-width="4"/>' + circ(P, 0, -152, 5, "#6A4A20", 2))
    out.append(rot(swing, 0, -212, bell))
    # left hand on a bell rope, right hand with the leather mallet
    out.append(f'<path d="M -20 -100 Q -30 -130 -24 -160" stroke="#8A7A5A" stroke-width="3" fill="none"/>')
    out.append(shape(P, "M -18 -104 L -34 -80 L -26 -74 L -12 -98 Z", cassock, 2.5) + circ(P, -32, -74, 6, skin, 2))
    arm = (shape(P, "M 14 -104 L 36 -84 L 30 -76 L 10 -96 Z", cassock, 2.5) + circ(P, 34, -78, 6, skin, 2)
           + f'<path d="M 34 -78 L 54 -104" stroke="{wood}" stroke-width="5" stroke-linecap="round"/>'
           + shape(P, "M 48 -116 L 64 -104 L 58 -96 L 42 -108 Z", "#6A4A2A", 2))
    out.append(rot(-q["arm"] * 0.9, 14, -100, arm))
    if q["reach"] > 0.5:  # sound rings from the bell
        for r in (40, 56, 72):
            out.append(f'<circle cx="0" cy="-184" r="{r}" fill="none" stroke="{amber}" stroke-width="3" opacity="{f(0.9 - r / 90)}"/>')
    return "".join(out)


def lamplighter(P: Paint, q: dict) -> str:
    coat, amber, soot, scarf, skin, brass = "#59636E", "#C98F3A", "#1E2128", "#A9B1B8", "#C4977A", "#B08D46"
    out = []
    # gas canister on the back with a hose
    out.append(shape(P, "M -30 -142 L -14 -142 L -14 -96 L -30 -96 Z", "#4A3A28", 2.5))
    out.append(legs(P, q, (-14, 2), -64, 11, soot, "#121418", 7))
    # tall thin greatcoat with split tails
    out.append(shape(P, "M -18 -150 L 18 -150 L 22 -48 L 4 -40 L 0 -56 L -4 -40 L -22 -48 Z", coat))
    out.append(f'<path d="M 0 -146 L 0 -64" stroke="#3E454E" stroke-width="3"/>')
    out.append(f'<path d="M -20 -150 Q 0 -140 20 -150 L 14 -136 Q 0 -130 -14 -136 Z" fill="{scarf}" stroke="#4E555C" stroke-width="2"/>')
    out.append(f'<rect x="-18" y="-90" width="36" height="6" fill="{soot}"/>')
    out.append(circ(P, -12, -84, 5, amber, 1.5))  # spare mantle on the belt
    out.append(circ(P, 0, -162, 12, skin))
    out.append(shape(P, "M -18 -170 L 18 -170 L 18 -166 L -18 -166 Z", soot, 2) + shape(P, "M -11 -194 L 11 -194 L 11 -170 L -11 -170 Z", soot, 2))
    # the pole: 1.5x body height, flame at the tip; thrust forward on attack
    fl = 1 + 0.15 * math.sin(q["wig"] * 2)
    pole = (f'<path d="M -22 -132 Q -40 -128 -34 -110 Q -30 -100 18 -112" stroke="#2E2A24" stroke-width="3" fill="none"/>'
            + f'<path d="M 24 -10 L 24 -206" stroke="{brass}" stroke-width="6" stroke-linecap="round"/>'
            + f'<path d="M 24 -206 Q 34 -206 34 -214" stroke="{brass}" stroke-width="4" fill="none"/>'
            + f'<path d="M 34 {f(-214 - 16 * fl)} C 40 -224 42 -214 34 -208 C 26 -214 28 -224 34 {f(-214 - 16 * fl)} Z" fill="#FFD27A" stroke="{amber}" stroke-width="2"/>'
            + circ(P, 24, -112, 6, skin, 2))
    out.append(rot(q["arm"] * 0.75, 24, -112, pole))
    out.append(shape(P, "M 14 -146 L 26 -118 L 18 -112 L 8 -140 Z", coat, 2.5))
    if q["reach"] > 0.5:  # flame racing out along the line
        for k in range(5):
            out.append(f'<circle cx="{f(120 + k * 22)}" cy="{f(-118 - k * 2)}" r="{f(9 - k)}" fill="#FFD27A" opacity="{f(0.9 - k * 0.15)}"/>')
    return "".join(out)


def lockkeeper(P: Paint, q: dict) -> str:
    oil, rust, salt, tar, skin = "#3F7D63", "#6A3520", "#CFD6D0", "#1C2325", "#B88A6A"
    out = []
    # L-shaped windlass crank over the left shoulder (behind the body)
    crank = (f'<path d="M -20 -132 L -78 -202" stroke="{rust}" stroke-width="10" stroke-linecap="round"/>'
             + f'<path d="M -78 -202 L -104 -180" stroke="{rust}" stroke-width="10" stroke-linecap="round"/>'
             + shape(P, "M -110 -186 L -98 -176 L -112 -160 L -124 -170 Z", "#4A2414", 2))
    out.append(rot(-q["arm"] * 0.5, -20, -132, crank))
    # chest waders and broad oilskin coat
    out.append(legs(P, q, (-40, 6), -64, 32, tar, "#0E1214", 6))
    out.append(shape(P, "M -52 -148 L 52 -148 L 52 -56 L -52 -56 Z", oil))
    out.append(shape(P, "M -40 -96 L 40 -96 L 40 -40 L -40 -40 Z", tar, 2.5))
    out.append(f'<path d="M -40 -96 L -30 -140 M 40 -96 L 30 -140" stroke="{tar}" stroke-width="6"/>')
    # rope coil and key ring on the belt
    out.append(f'<ellipse cx="30" cy="-74" rx="12" ry="9" fill="none" stroke="#9A8058" stroke-width="5"/>')
    out.append(f'<path d="M -30 -80 l 0 14 M -24 -80 l 2 12 M -36 -80 l -2 12" stroke="#8A8A80" stroke-width="3"/>')
    # salt crust on the boots
    out.append(f'<path d="M -42 -6 l 8 -4 l 6 4 l 8 -3 M 8 -6 l 8 -4 l 6 4 l 8 -3" stroke="{salt}" stroke-width="3" fill="none"/>')
    # arms: both hands on the crank handle in attack, else hanging
    for sx in (-1, 1):
        a = shape(P, f"M {sx * 46} -146 L {sx * 64} -146 L {sx * 62} -92 L {sx * 46} -92 Z", oil, 2.5) + circ(P, sx * 55, -88, 9, skin, 2)
        out.append(rot(sx * q["arm"] * 0.3, sx * 55, -146, a))
    # head with a wide sou'wester
    out.append(circ(P, 0, -162, 16, skin))
    out.append(shape(P, "M -46 -170 Q 0 -186 46 -170 Q 0 -160 -46 -170 Z", "#C9A23A", 2.5))
    out.append(shape(P, "M -20 -176 Q -18 -198 0 -200 Q 18 -198 20 -176 Z", "#C9A23A", 2.5))
    if q["reach"] > 0.5:  # surge of water ahead
        out.append(f'<path d="M 60 -10 Q 90 -70 140 -50 Q 120 -30 128 -6 Z" fill="#3F7D63" opacity="0.8" stroke="{salt}" stroke-width="3"/>')
    return "".join(out)


def notary_of_the_deep(P: Paint, q: dict) -> str:
    robe, parch, seal, ink, skin = "#262B5E", "#D9CDAE", "#4E8F79", "#121428", "#B4A896"
    out = []
    # scroll pooling at the feet (wavy, not a ring)
    w = math.sin(q["wig"]) * 4
    out.append(shape(P, f"M -14 -40 Q -40 -20 -58 -10 Q -40 {f(-2 + w)} -10 -6 Q 20 {f(2 - w)} 50 -8 Q 36 -18 14 -40 Z", parch, 2.5))
    out.append(f'<path d="M -44 -10 Q -20 -14 0 -10 M 8 -12 Q 26 -14 40 -10" stroke="#8C7E60" stroke-width="2" fill="none"/>')
    # narrow column robe
    out.append(shape(P, "M -16 -172 L 16 -172 L 22 -24 L -22 -24 Z", robe))
    out.append(f'<path d="M -16 -150 L 16 -150" stroke="{ink}" stroke-width="3"/>')
    # wax seal on a chain
    out.append(f'<path d="M -12 -160 Q 0 -128 12 -160" stroke="#B08D46" stroke-width="2" fill="none"/>' + circ(P, 0, -134, 7, seal, 2))
    out.append(circ(P, 0, -180, 11, skin))
    out.append(shape(P, "M -12 -188 L 12 -188 L 10 -218 L -10 -218 Z", ink, 2))
    # left hand holds the inkwell with a small tentacle
    out.append(shape(P, "M -14 -164 L -34 -120 L -26 -116 L -8 -156 Z", robe, 2.5) + circ(P, -30, -114, 5, skin, 2))
    out.append(shape(P, "M -40 -112 L -22 -112 L -24 -98 L -38 -98 Z", "#1A1A22", 2))
    out.append(tentacle(P, [((-32, -112), (-36, -124), (-28, -130), (-24, -126))], 5, 1.5, "#3A4A7A", False))
    # right arm with a huge curved quill arcing over the head
    quill_d, _ = tapered(polyline([((32, -116), (36, -190), (-10, -236), (-60, -214))], 30), 3, 16)
    arm = (shape(P, "M 14 -164 L 34 -120 L 28 -114 L 8 -156 Z", robe, 2.5) + circ(P, 32, -116, 5, skin, 2)
           + shape(P, quill_d, "#E6E0D2", 2) + f'<path d="M 32 -116 Q 36 -190 -10 -236" stroke="#8C8574" stroke-width="2" fill="none"/>')
    out.append(rot(q["arm"] * 0.7, 32, -116, arm))
    if q["reach"] > 0.5:  # ink slash
        out.append(f'<path d="M 70 -170 Q 120 -120 150 -60" stroke="{ink}" stroke-width="10" fill="none" stroke-linecap="round" opacity="0.85"/>')
    return "".join(out)


def scrap_shepherd(P: Paint, q: dict) -> str:
    poncho, tin, wool, steam, skin, iron = "#8A4B2C", "#9EA6AD", "#3A3330", "#C9CED2", "#C09270", "#4E4A48"
    out = []
    # a small clockwork lamb at the feet (left)
    hop = -4 if q["step"] else 0
    out.append(shape(P, f"M -96 {-20 + hop} Q -100 {-44 + hop} -78 {-46 + hop} Q -60 {-48 + hop} -56 {-30 + hop} Q -58 {-16 + hop} -76 {-16 + hop} Q -94 {-14 + hop} -96 {-20 + hop} Z", tin, 2))
    out.append(circ(P, -58, -44 + hop, 8, "#7E868D", 2))
    out.append(f'<path d="M -88 {-18 + hop} l 0 14 M -66 {-18 + hop} l 0 14" stroke="{iron}" stroke-width="4"/>')
    out.append(f'<path d="M -84 {-48 + hop} l -4 -10 l 8 0" stroke="#B08D46" stroke-width="3" fill="none"/>')
    out.append(legs(P, q, (-18, 4), -50, 13, wool, "#1E1A18", 6))
    # round poncho with fleecy shoulders
    out.append(shape(P, "M -44 -128 Q -54 -60 -36 -42 L 36 -42 Q 54 -60 44 -128 Q 0 -150 -44 -128 Z", poncho))
    for x, y in ((-40, -130), (-26, -140), (26, -140), (40, -130), (-48, -116), (48, -116)):
        out.append(circ(P, x, y, 10, wool, 2))
    # hood and face
    out.append(shape(P, "M -22 -140 Q -24 -176 0 -178 Q 24 -176 22 -140 Q 0 -132 -22 -140 Z", poncho))
    out.append(circ(P, 0, -150, 11, skin, 2))
    out.append(f'<path d="M -30 -90 L 30 -90" stroke="{wool}" stroke-width="4"/>' + shape(P, "M 26 -90 L 44 -90 L 42 -64 L 28 -64 Z", "#5A3A24", 2))
    # crook held diagonally, curled at the top with a winding key
    crook = (f'<path d="M -30 -10 L 44 -196" stroke="{iron}" stroke-width="6" stroke-linecap="round"/>'
             + f'<path d="M 44 -196 Q 54 -224 74 -214 Q 88 -204 76 -192 Q 66 -186 62 -196" stroke="{iron}" stroke-width="6" fill="none" stroke-linecap="round"/>'
             + f'<path d="M 40 -186 l -12 -6 M 40 -186 l -8 10" stroke="#B08D46" stroke-width="4" stroke-linecap="round"/>'
             + circ(P, 14, -110, 7, skin, 2))
    out.append(rot(q["arm"] * 0.6, 14, -110, crook))
    if q["reach"] > 0.5:  # whistle arc
        for r in (30, 46):
            out.append(f'<path d="M {f(10 + r)} {f(-170 - r * 0.6)} A {r} {r} 0 0 1 {f(10 + r)} {f(-170 + r * 0.6)}" stroke="{tin}" stroke-width="4" fill="none" opacity="0.8"/>')
    return "".join(out)


def underwriter(P: Paint, q: dict) -> str:
    suit, pin, paper, gold, skin = "#1D2140", "#5A5E6E", "#E4DCC8", "#D8C27A", "#C4A288"
    out = []
    # long coat tails behind, thin legs
    out.append(shape(P, "M -20 -86 L 20 -86 L 34 -22 L 12 -30 L 0 -40 L -12 -30 L -34 -22 Z", suit))
    out.append(legs(P, q, (-12, 3), -84, 9, "#15182E", "#0A0B12", 7))
    # inverted triangle: padded shoulders, nipped waist
    out.append(shape(P, "M -54 -156 L 54 -156 L 18 -82 L -18 -82 Z", suit))
    for x in (-30, -14, 14, 30):
        out.append(f'<path d="M {x} -154 L {f(x * 0.4)} -86" stroke="{pin}" stroke-width="1.5" opacity="0.8"/>')
    out.append(f'<path d="M -10 -154 L 0 -128 L 10 -154" fill="{paper}" stroke="#6E6656" stroke-width="2"/>')
    out.append(circ(P, 0, -168, 13, skin))
    out.append(circ(P, 6, -170, 4, "none" if False else gold, 1.5))  # monocle
    # bowler hat
    out.append(shape(P, "M -20 -176 L 20 -176 L 20 -174 L -20 -174 Z", "#0E1020", 2) + shape(P, "M -13 -176 Q -14 -196 0 -196 Q 14 -196 13 -176 Z", "#0E1020", 2))
    # open ledger held flat at the chest
    out.append(shape(P, "M -44 -118 L 0 -112 L 44 -118 L 44 -108 L 0 -102 L -44 -108 Z", paper, 2.5))
    out.append(f'<path d="M 0 -112 L 0 -102" stroke="#6E6656" stroke-width="2"/>')
    out.append(circ(P, -40, -108, 6, skin, 2))
    # coin over the right knuckle, flipped high on attack
    cy = -122 - 70 * q["reach"]
    arm = shape(P, "M 40 -150 L 54 -150 L 50 -110 L 38 -110 Z", suit, 2.5) + circ(P, 46, -106, 6, skin, 2)
    out.append(rot(-q["arm"] * 0.4, 46, -150, arm))
    out.append(f'<ellipse cx="54" cy="{f(cy)}" rx="{f(7 * abs(math.cos(q["wig"] * 1.7)) + 2)}" ry="7" fill="{gold}" stroke="#6A5A20" stroke-width="2"/>')
    if q["reach"] > 0.5:
        for k, (dx, dy) in enumerate(((-20, -10), (22, -16), (0, -30))):
            out.append(f'<path d="M {f(54 + dx)} {f(cy + dy - 8)} l 3 6 l 6 2 l -6 2 l -3 6 l -3 -6 l -6 -2 l 6 -2 Z" fill="{gold}"/>')
    return "".join(out)


def the_half_drowned(P: Paint, q: dict) -> str:
    indigo, olive, pale, weed = "#2A2F5A", "#59622A", "#B9BFB0", "#1E2A22"
    out = []
    lash = q["reach"]
    # long tentacled right arm reaching to the ground; lashes out on attack
    tx = 76 + 60 * lash
    ph = math.sin(q["wig"]) * 6
    out.append(tentacle(P, [((34, -128), (70 + ph, -110), (60, -50), (tx, -6 - 40 * lash))], 22, 5, "#3A3F78", True))
    out.append(legs(P, q, (-24, 2), -62, 16, "#1A1C2A", "#0C0E14", 6))
    # human half: straight pea coat; drowned half: swollen bulge
    out.append(shape(P, "M -36 -146 L 4 -150 L 4 -54 L -34 -54 Z", indigo))
    out.append(shape(P, "M 0 -150 Q 46 -156 50 -116 Q 56 -70 24 -54 L 0 -54 Z", "#3A3F6E"))
    out.append(f'<path d="M -30 -120 L -6 -120 M -30 -100 L -6 -100" stroke="#14172E" stroke-width="3"/>')
    for x, y, r in ((22, -120, 9), (36, -96, 7), (16, -80, 6), (34, -136, 5)):
        out.append(circ(P, x, y, r, olive, 2))
        out.append(f'<circle cx="{x}" cy="{y}" r="{f(r * 0.4)}" fill="{pale}" opacity="0.6"/>')
    out.append(circ(P, -22, -130, 4, "#B08D46", 1.5))  # broken locket
    # head leaning to the drowned side, weed trailing
    out.append(circ(P, 6, -166, 15, pale))
    out.append(f'<path d="M 10 -180 Q 30 -170 28 -140 M 16 -182 Q 40 -176 44 -150 M 2 -182 Q -4 -172 -2 -154" stroke="{weed}" stroke-width="4" fill="none" stroke-linecap="round"/>')
    # human left arm hangs straight
    out.append(shape(P, "M -40 -142 L -28 -142 L -30 -86 L -42 -86 Z", indigo, 2.5) + circ(P, -36, -82, 7, pale, 2))
    return rot(-8 * (1 - q["down"]), 0, 0, "".join(out))


# ------------------------------------------------------------------ summons and objects

def lamp(P: Paint, q: dict) -> str:
    iron, glass, flame = "#2E3238", "#D9B98A", "#FFD27A"
    fl = 0.85 + 0.15 * math.sin(q["wig"] * 2.3)
    out = [shape(P, "M -18 -10 L 18 -10 L 12 0 L -12 0 Z", iron),
           f'<path d="M 0 -10 L 0 -128" stroke="{iron}" stroke-width="8"/>',
           f'<path d="M -20 -128 L 20 -128" stroke="{iron}" stroke-width="5"/>',
           f'<circle cx="0" cy="-150" r="{f(34 * fl)}" fill="{flame}" opacity="{f(0.25 * fl)}"/>',
           shape(P, "M -16 -128 L 16 -128 L 20 -168 L -20 -168 Z", glass, 3),
           f'<path d="M 0 {f(-136 - 20 * fl)} C 8 -150 6 -138 0 -134 C -6 -138 -8 -150 0 {f(-136 - 20 * fl)} Z" fill="{flame}"/>',
           shape(P, "M -24 -168 L 24 -168 L 0 -188 Z", iron, 2.5)]
    if q["reach"] > 0.5:
        out.append(f'<circle cx="0" cy="-150" r="56" fill="none" stroke="{flame}" stroke-width="4" opacity="0.7"/>')
    return "".join(out)


def tin_lamb(P: Paint, q: dict) -> str:
    tin, dark, brass = "#9EA6AD", "#4E4A48", "#B08D46"
    hop = -10 if q["step"] else 0
    lunge = 18 * q["reach"]
    g = [f'<path d="M -22 -24 l -2 24 M -8 -24 l 0 24 M 14 -24 l 0 24 M 26 -24 l 2 24" stroke="{dark}" stroke-width="5" stroke-linecap="round"/>',
         shape(P, "M -36 -30 Q -40 -64 -10 -66 Q 22 -70 30 -50 Q 40 -26 14 -22 L -22 -22 Q -36 -22 -36 -30 Z", tin)]
    for x, y in ((-24, -56), (-8, -62), (8, -60), (-28, -38), (20, -48)):
        g.append(f'<circle cx="{x}" cy="{y}" r="7" fill="none" stroke="#7E868D" stroke-width="2"/>')
    g.append(shape(P, "M 26 -58 Q 48 -66 52 -48 Q 50 -36 32 -38 Z", "#7E868D", 2.5))
    g.append('<circle cx="42" cy="-52" r="3" fill="#0E1420"/>')
    g.append(f'<path d="M -30 -60 l -8 -14 M -38 -74 l -6 0 l 0 -8 l 6 0 Z" stroke="{brass}" stroke-width="3" fill="{brass}"/>')
    k = math.sin(q["wig"]) * 15
    g.append(rot(k, -34, -66, f'<path d="M -34 -66 l -14 -4 M -48 -70 l 0 -8 l 6 2 l -2 8 Z" stroke="{brass}" stroke-width="3" fill="{brass}"/>'))
    return f'<g transform="translate({f(lunge)} {hop})">{"".join(g)}</g>'


def rusted_lock_gate(P: Paint, q: dict) -> str:
    rust, iron, salt = "#6A3520", "#3A3E44", "#CFD6D0"
    shake = math.sin(q["wig"] * 3) * 2 if q["step"] or q["reach"] else 0
    g = [shape(P, "M -78 -150 L -60 -150 L -60 0 L -78 0 Z", iron),
         shape(P, "M 60 -150 L 78 -150 L 78 0 L 60 0 Z", iron),
         shape(P, "M -82 -160 L -56 -160 L -56 -148 L -82 -148 Z", rust, 2),
         shape(P, "M 56 -160 L 82 -160 L 82 -148 L 56 -148 Z", rust, 2)]
    for x in range(-48, 56, 16):
        g.append(f'<path d="M {x} -136 L {x} -8" stroke="{rust}" stroke-width="7"/>')
    for y in (-130, -70, -14):
        g.append(shape(P, f"M -60 {y - 5} L 60 {y - 5} L 60 {y + 5} L -60 {y + 5} Z", rust, 2))
    g.append(shape(P, "M -10 -84 L 10 -84 L 10 -60 L -10 -60 Z", "#8A5A2A", 2))  # padlock
    g.append(f'<path d="M -6 -84 Q 0 -96 6 -84" stroke="#8A5A2A" stroke-width="4" fill="none"/>')
    g.append(f'<path d="M -60 -100 l 14 4 l 8 -6 M 30 -40 l 10 6 l 12 -4" stroke="{salt}" stroke-width="3" fill="none" opacity="0.7"/>')
    return f'<g transform="translate({f(shake)} 0)">{"".join(g)}</g>'


def cheese_wheel(P: Paint, q: dict) -> str:
    rind = "#C9A93C"
    roll = q["step"] * 10 + q["reach"] * 30
    spin = q["wig"] * 30 if q["step"] or q["reach"] else 0
    wheel = (circ(P, 0, -46, 44, rind)
             + '<circle cx="0" cy="-46" r="30" fill="none" stroke="#8A7020" stroke-width="3"/>'
             + '<path d="M -22 -56 l 12 6 M 6 -30 l 10 -4 M 10 -70 l 8 8" stroke="#8A7020" stroke-width="3"/>'
             + '<path d="M -36 -72 Q -20 -88 4 -88" stroke="#F3E29A" stroke-width="4" fill="none" opacity="0.7"/>')
    return f'<g transform="translate({f(roll)} 0)">{rot(spin, 0, -46, wheel)}</g>'


# ------------------------------------------------------------------ enemy: Dredger (Barnacle 4, Undertow is Dread)

def dredger(P: Paint, q: dict) -> str:
    shell, flesh, bile = "#3A4636", "#5A4A42", "#4F8A3A"
    w = q["wig"]
    rake = q["reach"]
    out = []
    for k, sx in enumerate((-1, -0.5, 0.5, 1)):  # jointed legs
        ph = math.sin(w + k) * 6 + q["step"] * 6 * sx
        out.append(f'<path d="M {f(sx * 30)} -50 L {f(sx * 64 + ph)} -64 L {f(sx * 76 + ph)} 0" stroke="#2A2420" stroke-width="9" fill="none" stroke-linejoin="round" stroke-linecap="round"/>')
    # hunched barnacled carapace
    out.append(shape(P, "M -70 -60 Q -76 -150 -10 -168 Q 56 -170 70 -100 Q 74 -60 50 -46 L -50 -46 Q -70 -46 -70 -60 Z", shell))
    for x, y, r in ((-40, -120, 8), (-20, -146, 7), (10, -150, 9), (34, -130, 7), (-52, -90, 6), (48, -104, 6), (-4, -118, 5)):
        out.append(circ(P, x, y, r, "#C9B9A0", 2) + f'<circle cx="{x}" cy="{y}" r="{f(r * 0.4)}" fill="#2A2420"/>')
    # small eyes on stalks and a dripping mouth
    out.append(f'<path d="M 40 -80 L 54 -96 M 50 -76 L 66 -88" stroke="{flesh}" stroke-width="4"/>'
               f'<circle cx="54" cy="-98" r="5" fill="#9DD07A"/><circle cx="66" cy="-90" r="5" fill="#9DD07A"/>')
    out.append(f'<path d="M 40 -58 Q 56 -52 68 -60" stroke="#1A1010" stroke-width="6" fill="none"/>')
    # the rake: a long jointed arm ending in a bucket claw
    arm = (f'<path d="M 30 -120 L 92 -160 L 112 -60" stroke="{flesh}" stroke-width="12" fill="none" stroke-linejoin="round" stroke-linecap="round"/>'
           + shape(P, "M 96 -66 L 128 -66 L 122 -38 L 100 -38 Z", "#4A4A44", 2.5)
           + "".join(f'<path d="M {100 + k * 7} -38 l 2 10" stroke="#C9B9A0" stroke-width="3"/>' for k in range(4)))
    out.append(rot(-50 + rake * 60 + q["arm"] * 0.1, 30, -120, arm))
    out.append(f'<circle cx="-30" cy="-60" r="5" fill="{bile}" opacity="0.8"/>')
    return '<g transform="scale(0.92)">' + "".join(out) + "</g>"


# ------------------------------------------------------------------ Night 1 enemies (docs/campaign/first-night.md 3.4, 3.5)

def brinebloat(P: Paint, q: dict) -> str:
    """Small Canal-born gas sac (half height), swelling as it breathes; bursts flat when it dies."""
    sac, ferment, bile = "#2F5A4C", "#59622A", "#9DD07A"
    swell = 1 + 0.05 * math.sin(q["wig"] * 1.5) + 0.12 * q["reach"]
    lunge = q["reach"] * 18
    out = []
    for k, sx in enumerate((-1, -0.35, 0.35, 1)):  # stubby tentacle feet
        ph = math.sin(q["wig"] + k) * 5 + q["step"] * 5 * sx
        out.append(tentacle(P, [((sx * 16, -16), (sx * 26, -8), (sx * 34 + ph, -2), (sx * 38 + ph, 0))], 10, 3, "#1E3A36", False))
    body = (circ(P, 0, -52, 40, sac)
            + "".join(circ(P, x, y, r, ferment, 2) + f'<circle cx="{x - r * 0.3:.1f}" cy="{y - r * 0.3:.1f}" r="{r * 0.35:.1f}" fill="#C9D27A" opacity="0.7"/>'
                      for x, y, r in ((-18, -70, 9), (14, -80, 7), (22, -52, 10), (-10, -40, 6), (-28, -50, 5)))
            + f'<path d="M -20 -96 Q -12 -88 -16 -80 M 8 -94 Q 14 -86 8 -78" stroke="#16343A" stroke-width="3" fill="none"/>'
            + f'<circle cx="4" cy="-58" r="7" fill="#0B1410"/><circle cx="4" cy="-58" r="4" fill="{bile}"/>'
            + f'<path d="M -6 -30 Q 4 -24 14 -30" stroke="#0B1410" stroke-width="4" fill="none"/>')
    out.append(f'<g transform="translate({f(lunge)} 0) translate(0 -52) scale({f(swell)}) translate(0 52)">{body}</g>')
    if q["reach"] > 0.5:  # a puff of gas from the spit
        out.append(f'<circle cx="{f(56 + lunge)}" cy="-54" r="14" fill="{ferment}" opacity="0.6"/><circle cx="{f(74 + lunge)}" cy="-60" r="9" fill="{ferment}" opacity="0.4"/>')
    return "".join(out)


def toll_taker(P: Paint, q: dict) -> str:
    """Corrupted citizen: hunched toll collector, brass toll-pole held forward with a lit toll-lamp, coins dripping.
    Drawn 1.2x the standard silhouette, with lifted values and a warm lantern rim so it reads on the night canal."""
    coat, skin, bile, brass, rim, lamp = "#5E5A44", "#A9B8AE", "#6FAF55", "#D8AE5A", "#F2BE5C", "#FFE08A"
    s = q["step"] * 8
    coat_d = "M -36 -76 L 30 -76 Q 46 -120 24 -150 Q -6 -166 -30 -146 Q -48 -116 -36 -76 Z"
    out = []
    out.append(f'<path d="M -8 -70 L {f(-14 + s)} 0" stroke="#2C3038" stroke-width="11" stroke-linecap="round"/>')
    out.append(f'<path d="M 12 -70 L {f(16 - s)} 0" stroke="#2C3038" stroke-width="11" stroke-linecap="round"/>')
    # warm rim light: the lamp sits ahead of it, so the front and top edges glow
    out.append(f'<path d="{coat_d}" fill="none" stroke="{rim}" stroke-width="10" stroke-linejoin="round" opacity="0.85"/>')
    out.append(f'<circle cx="26" cy="-146" r="17" fill="{rim}" opacity="0.85"/>')
    # sodden hunched coat with a heavy collar
    out.append(shape(P, coat_d, coat))
    out.append(f'<path d="M -36 -76 L -40 -58 L -26 -72 L -18 -56 L -6 -74 L 4 -56 L 16 -74 L 30 -76" fill="{coat}" stroke="#14140F" stroke-width="2"/>')
    out.append(f'<path d="M 30 -78 Q 44 -118 24 -148" fill="none" stroke="{rim}" stroke-width="4" stroke-linecap="round" opacity="0.9"/>')
    out.append(shape(P, "M -34 -148 Q 0 -164 30 -150 L 26 -134 Q 0 -146 -30 -134 Z", "#3E3C2E", 2.5))
    # canal growth on the back
    out.append(circ(P, -22, -132, 11, bile, 2) + circ(P, -32, -120, 7, bile, 2))
    # head down under a peaked cap with a bright brass badge
    out.append(circ(P, 26, -146, 13, skin))
    out.append(shape(P, "M 12 -156 L 42 -158 L 40 -170 L 14 -168 Z", "#2C3038", 2) + f'<path d="M 36 -158 L 52 -154" stroke="#2C3038" stroke-width="4"/>')
    out.append(circ(P, 26, -163, 4.5, lamp, 1.5))
    out.append(f'<circle cx="32" cy="-144" r="2.5" fill="{bile}"/>')
    # the toll-pole with a lit toll-lamp at its end, thrust down the line on attack
    glow = "".join(f'<circle cx="78" cy="-120" r="{r}" fill="{lamp}" opacity="{o}"/>' for r, o in ((19, 0.2), (15, 0.32), (11, 0.55)))
    pole = (f'<path d="M 10 -112 L 70 -120" stroke="{brass}" stroke-width="7" stroke-linecap="round"/>'
            + glow
            + shape(P, "M 70 -134 L 86 -134 L 88 -106 L 68 -106 Z", "#B8862E", 2.5)
            + f'<rect x="73" y="-129" width="10" height="17" fill="{lamp}"/>'
            + f'<path d="M 70 -134 L 78 -144 L 86 -134" fill="{brass}" stroke="#2B2010" stroke-width="2"/>'
            + circ(P, 14, -112, 7, skin, 2) + circ(P, 48, -117, 7, skin, 2))
    out.append(rot(-q["arm"] * 0.12, 14, -112, f'<g transform="translate({f(q["reach"] * 3)} 0)">{pole}</g>'))
    for k in range(3):  # bright coins dripping from the pockets
        y = -70 + ((q["puff"] * 50 + k * 17) % 50)
        out.append(f'<ellipse cx="{-14 + k * 14}" cy="{f(y)}" rx="5" ry="4" fill="{lamp}" stroke="#6A4A10" stroke-width="1.5"/>')
    # lying down it would leave the canvas, so it shrinks back towards 1x and slides along its length
    d = q["down"]
    return f'<g transform="translate({f(-16 - 50 * d)} {f(46 * d)}) scale({f(1.2 - 0.2 * d)})">{"".join(out)}</g>'


# Old Gloam's bell heart. The clapper is a separate image (tools/art/gen_gloam_heart.py) that the game
# rotates about the hinge, so the bell body never sways, bobs or leans outside `down`: the hinge stays on
# the same pixel in every frame of a phase. Coordinates are in the bell's own space (crown at 0, 0).
HEART_HINGE = (0.0, 80.0)        # where the clapper hangs
HEART_BALL = 72.0                # hinge to the centre of the clapper's ball
HEART_BALL_R = 18.0
HEART_RIM_DEG = 35.0             # the clapper strikes the rim at this angle either side of straight down
GLOAM_LIFT = {1: 0, 2: -12, 3: -60}
GLOAM_BELL_Y = -300              # bell crown above the feet, before the phase lift


def heart_hinge_canvas(phase: int) -> tuple[int, int]:
    """The hinge pixel on the 512 x 592 boss canvas for a phase."""
    fx, fy = BIG[2]
    return int(fx + HEART_HINGE[0]), int(fy + GLOAM_BELL_Y + GLOAM_LIFT[phase] + HEART_HINGE[1])


def _mirror(hx: float, hy: float, right: list[tuple[float, float]]) -> list[tuple[float, float]]:
    return [(hx + x, hy + y) for x, y in right] + [(hx - x, hy + y) for x, y in reversed(right)]


def heart_inner_bell(hx: float, hy: float) -> str:
    """Path of the heart's small bell, open at the front so the clapper shows: crown at the hinge,
    walls whose inner face meets the clapper's ball at the rim angle, lip just below the ball."""
    return (f"M {f(hx - 16)} {f(hy - 10)} C {f(hx - 40)} {f(hy - 8)} {f(hx - 52)} {f(hy + 18)} {f(hx - 58)} {f(hy + 36)} "
            f"L {f(hx - 68)} {f(hy + 64)} Q {f(hx - 72)} {f(hy + 80)} {f(hx - 82)} {f(hy + 90)} "
            f"L {f(hx + 82)} {f(hy + 90)} Q {f(hx + 72)} {f(hy + 80)} {f(hx + 68)} {f(hy + 64)} "
            f"L {f(hx + 58)} {f(hy + 36)} C {f(hx + 52)} {f(hy + 18)} {f(hx + 40)} {f(hy - 8)} {f(hx + 16)} {f(hy - 10)} Z")


def heart_window(hx: float, hy: float, phase: int) -> str:
    """The torn split in the big bell's flank around the heart, ragged edged, kept inside the bronze."""
    right = [(0, -30), (12, -26), (24, -20), (34, -8), (46, 4), (54, 20), (64, 34), (70, 52), (80, 66), (86, 84),
             (98, 98), (88, 104), (74, 110), (58, 106), (40, 114), (22, 108)]
    pts = []
    for i, (x, y) in enumerate(_mirror(hx, hy, right)):
        jag = (3 + 1.5 * phase) * (1 if i % 2 else -1)
        pts.append(f"{f(x + (jag if x >= hx else -jag))},{f(y + jag * 0.5)}")
    return " ".join(pts)


def gloam_heart(P: Paint, phase: int, hanging_clapper: bool) -> str:
    """The bell heart drawn into the body: the torn window, a sickly glow inside, the small cracked bell
    with bright wear marks where the clapper strikes, and (only for `down`) a clapper hanging still."""
    hx, hy = HEART_HINGE
    bronze_in, bile = "#6E5330", "#9DD07A"
    glow = {1: 0.35, 2: 0.5, 3: 0.75}[phase]
    out = []
    win = heart_window(hx, hy, phase)
    out.append(f'<polygon points="{win}" fill="#0B0F14" stroke="#1A140C" stroke-width="7" stroke-linejoin="round"/>')
    for r, o in ((92, 0.18), (70, 0.22), (48, 0.3)):  # the thing growing inside, lit from within
        out.append(f'<ellipse cx="{f(hx)}" cy="{f(hy + 50)}" rx="{r}" ry="{f(r * 0.8)}" fill="{bile}" opacity="{f(o * glow)}"/>')
    for k in range(5):  # veins in the cavity
        x0 = hx - 72 + k * 36
        out.append(f'<path d="M {f(x0)} {f(hy + 104)} Q {f(x0 + 10)} {f(hy + 60)} {f(hx + (x0 - hx) * 0.3)} {f(hy - 10)}" '
                   f'stroke="#2F4A26" stroke-width="5" fill="none" opacity="0.8"/>')
    inner = heart_inner_bell(hx, hy)
    # the small bell: dark mouth, a thick bronze wall and a Bone keyline so it reads at 0.6x zoom
    out.append(f'<path d="{inner}" fill="#0E1420" stroke="#0E1420" stroke-width="22" stroke-linejoin="round"/>')
    out.append(f'<path d="{inner}" fill="#151A22" stroke="{P(bronze_in)}" stroke-width="13" stroke-linejoin="round"/>')
    out.append(f'<path d="{inner}" fill="none" stroke="#E6E0D2" stroke-width="3.5" stroke-linejoin="round" opacity="0.85"/>')
    out.append(f'<path d="M {f(hx - 82)} {f(hy + 90)} L {f(hx + 82)} {f(hy + 90)}" stroke="#E6E0D2" stroke-width="7" stroke-linecap="round"/>')
    # worn bright patches where the ball strikes, on both walls at the rim angle
    a = math.radians(HEART_RIM_DEG)
    for side in (-1, 1):
        cx = hx + side * (HEART_BALL * math.sin(a) + HEART_BALL_R + 2)
        cy = hy + HEART_BALL * math.cos(a)
        out.append(f'<ellipse cx="{f(cx)}" cy="{f(cy)}" rx="6" ry="15" fill="#E8C27A" stroke="#0E1420" stroke-width="2.5"/>')
    # the hinge pin the clapper hangs from
    out.append(f'<circle cx="{f(hx)}" cy="{f(hy)}" r="9" fill="#2A2016" stroke="#0E1420" stroke-width="3"/>')
    if phase >= 2:  # the heart's crack and a verdigris crust on the window edge
        out.append(f'<path d="M {f(hx + 30)} {f(hy - 6)} L {f(hx + 44)} {f(hy + 20)} L {f(hx + 50)} {f(hy + 40)}" stroke="{bile}" stroke-width="3" fill="none"/>')
        out.append(f'<polygon points="{win}" fill="none" stroke="#5FA58E" stroke-width="5" stroke-dasharray="18 26" opacity="0.9"/>')
    if phase == 3:  # chipped lip
        out.append(f'<path d="M {f(hx + 40)} {f(hy + 93)} L {f(hx + 48)} {f(hy + 82)} L {f(hx + 56)} {f(hy + 93)} Z" fill="#151A22" stroke="#0E1420" stroke-width="2"/>')
    if hanging_clapper:
        bx, by = hx, hy + HEART_BALL
        out.append(f'<path d="M {f(hx)} {f(hy)} L {f(bx)} {f(by - 14)}" stroke="#0E1420" stroke-width="22" stroke-linecap="round"/>'
                   f'<path d="M {f(hx)} {f(hy)} L {f(bx)} {f(by - 14)}" stroke="#E6E0D2" stroke-width="14" stroke-linecap="round"/>'
                   f'<circle cx="{f(bx)}" cy="{f(by)}" r="{f(HEART_BALL_R)}" fill="{P("#E6E0D2")}" stroke="#0E1420" stroke-width="5"/>')
    return "".join(out)


def _gloam(P: Paint, q: dict, phase: int) -> str:
    """Old Gloam, the Sunken Bell: a cottage-sized barnacled bronze bell hanging from tentacles that rise
    from the basin; its clapper is a drowned bell-ringer. Through a split in its flank shows its heart, a
    smaller cracked bell whose clapper (a separate image) rings the Gloam Bell. Phase 2 cracks and grows a
    verdigris shell; phase 3 is hauled half out of the water and the ringer's eyes open.
    The bell body holds still in every animation but `down`, so the heart's hinge never moves; the
    motion lives in the tentacles, the drowned ringer, the water and the toll rings."""
    bronze, dark, verd, bile = "#8A6A3A", "#4A3A24", "#5FA58E", "#9DD07A"
    lift = GLOAM_LIFT[phase]
    out = [f'<ellipse cx="0" cy="0" rx="230" ry="44" fill="#12343B" stroke="#0A1A1E" stroke-width="5"/>',
           f'<ellipse cx="0" cy="-4" rx="190" ry="28" fill="#1E4A50"/>']
    # rising tentacles that hold it; they strain harder on attack
    n_t = 5 if phase < 3 else 7
    for k in range(n_t):
        x0 = -180 + k * (360 / (n_t - 1))
        ph = math.sin(q["wig"] + k * 1.1) * 12 + q["reach"] * 10 * (1 if x0 > 0 else -1) + q["knock"] * 0.8
        top = GLOAM_BELL_Y + lift
        out.append(tentacle(P, [((x0, 0), (x0 * 0.9 + ph, -90), (x0 * 0.5 - ph, -200 + lift / 2), (x0 * 0.15, top))], 34, 10, "#2A3A30", True))
    bell_y = GLOAM_BELL_Y + lift
    bell = []
    # the clapper: a drowned bell-ringer hanging by the rope, behind the bell's front so only his body shows below the lip
    ringer_swing = math.sin(q["wig"] * 1.3) * 6 + q["reach"] * 30
    eyes = (f'<circle cx="-5" cy="232" r="4" fill="{bile}"/><circle cx="7" cy="232" r="4" fill="{bile}"/>' if phase == 3
            else '<path d="M -9 232 L -1 232 M 3 232 L 11 232" stroke="#1A1A1A" stroke-width="2.5"/>')
    ringer = (f'<path d="M 0 0 L 0 210" stroke="#6A5A3A" stroke-width="5"/>'
              + shape(P, "M -16 236 L 18 236 L 24 300 L -22 300 Z", "#2E3A44", 3)
              + circ(P, 1, 228, 15, "#7F8F86", 3) + eyes
              + f'<path d="M -6 300 L -10 330 M 10 300 L 14 330" stroke="#1C2026" stroke-width="7" stroke-linecap="round"/>')
    bell.append(rot(ringer_swing, 0, 0, ringer))
    body = "M 0 0 C 78 0 92 70 96 140 L 132 214 L -132 214 L -96 140 C -92 70 -78 0 0 0 Z"
    bell.append(shape(P, body, bronze, 5))
    bell.append(f'<path d="M -132 214 L 132 214 L 140 228 L -140 228 Z" fill="{dark}" stroke="#1A140C" stroke-width="4"/>')
    bell.append(f'<path d="M -110 196 L 110 196" stroke="{dark}" stroke-width="5"/>')
    if phase >= 2:  # verdigris shell and the crack running down from the heart
        bell.append(f'<path d="{body}" fill="{verd}" opacity="0.55"/>')
        for x, y, r in ((-62, 36, 12), (60, 40, 11), (104, 186, 13), (-104, 184, 13), (-118, 206, 9), (88, 168, 10)):
            bell.append(circ(P, x, y, r, "#7FC0A8", 2.5) + f'<circle cx="{x}" cy="{y}" r="{r * 0.4:.1f}" fill="#2F6B5C"/>')
        crack = "M 40 196 L 52 204 L 44 214"
        bell.append(f'<path d="{crack}" stroke="#0E1420" stroke-width="7" fill="none" stroke-linejoin="round"/>'
                    f'<path d="{crack}" stroke="{bile}" stroke-width="2.5" fill="none" opacity="0.8"/>')
    else:
        for x, y, r in ((-58, 34, 9), (62, 44, 10), (-106, 190, 10), (100, 184, 9)):
            bell.append(circ(P, x, y, r, "#C9B9A0", 2) + f'<circle cx="{x}" cy="{y}" r="{r * 0.4:.1f}" fill="#2A2420"/>')
    bell.append(gloam_heart(P, phase, q["down"] > 0))
    bell.append(shape(P, "M -20 -16 L 20 -16 L 16 4 L -16 4 Z", dark, 3))
    out.append(f'<g transform="translate(0 {f(bell_y)})">{"".join(bell)}</g>')
    if q["reach"] > 0.5:  # toll rings
        for r in (150, 190):
            out.append(f'<ellipse cx="0" cy="{f(bell_y + 140)}" rx="{r}" ry="{r * 0.55:.1f}" fill="none" stroke="#E6E0D2" stroke-width="5" opacity="{f(0.7 - r / 400)}"/>')
    # water splashing around the base
    for k in range(5):
        x = -150 + k * 75 + math.sin(q["wig"] + k) * 8
        out.append(f'<path d="M {f(x - 16)} -6 Q {f(x)} -24 {f(x + 16)} -6" stroke="#CFD6D0" stroke-width="4" fill="none" opacity="0.6"/>')
    return "".join(out)


def old_gloam(P: Paint, q: dict) -> str:
    return _gloam(P, q, 1)


def old_gloam_phase2(P: Paint, q: dict) -> str:
    return _gloam(P, q, 2)


def old_gloam_phase3(P: Paint, q: dict) -> str:
    return _gloam(P, q, 3)


# Bosses use a 2x bigger canvas (512 x 592). Feet sit 84 px below the canvas
# centre, as for every sprite, so the same AnimatedSprite2D offset works.
BIG = (512, 592, (256, 380))
SINKERS = {"old_gloam", "old_gloam_phase2", "old_gloam_phase3"}


CHARACTERS = {
    "heroes/stoker": (stoker, 11),
    "heroes/kitchen_witch": (kitchen_witch, 12),
    "heroes/affineur": (affineur, 13),
    "enemies/spawnling": (spawnling, 21),
    "enemies/drowned_citizen": (drowned_citizen, 22),
    "enemies/lamprey": (lamprey, 23),
    "enemies/choir_singer": (choir_singer, 24),
    "enemies/bell_jar_abbess": (bell_jar_abbess, 25),
    "enemies/dredger": (dredger, 26),
    "heroes/bellringer": (bellringer, 14),
    "heroes/lamplighter": (lamplighter, 15),
    "heroes/lockkeeper": (lockkeeper, 16),
    "heroes/notary_of_the_deep": (notary_of_the_deep, 17),
    "heroes/scrap_shepherd": (scrap_shepherd, 18),
    "heroes/the_half_drowned": (the_half_drowned, 19),
    "heroes/underwriter": (underwriter, 20),
    "summons/lamp": (lamp, 31),
    "summons/tin_lamb": (tin_lamb, 32),
    "summons/rusted_lock_gate": (rusted_lock_gate, 33),
    "summons/cheese_wheel": (cheese_wheel, 34),
    "enemies/brinebloat": (brinebloat, 27),
    "enemies/toll_taker": (toll_taker, 28),
    "enemies/old_gloam": (old_gloam, 41),
    "enemies/old_gloam/old_gloam_phase2": (old_gloam_phase2, 42),
    "enemies/old_gloam/old_gloam_phase3": (old_gloam_phase3, 43),
}


def split_key(key: str) -> tuple[str, str]:
    """`group/id` or `group/id/frames_name` to (folder under assets/sprites, file name stem)."""
    parts = key.split("/")
    return "/".join(parts[:2]), parts[-1]


def canvas(name: str) -> tuple[int, int, tuple[int, int]]:
    return BIG if name in SINKERS else (W, H, FEET)


def frame_svg(draw, seed: int, q: dict, size: tuple = (W, H, FEET), sink: bool = False) -> str:
    w_, h_, feet = size
    P = Paint()
    body = draw(P, q)
    fl = q["flash"]
    d = q["down"]
    defs = "".join(P.defs.values())
    defs += (f'<filter id="paint" x="-30%" y="-30%" width="160%" height="160%">'
             f'<feTurbulence type="fractalNoise" baseFrequency="0.04" numOctaves="2" seed="{seed}" result="n"/>'
             f'<feDisplacementMap in="SourceGraphic" in2="n" scale="4" xChannelSelector="R" yChannelSelector="G" result="d"/>'
             f'<feTurbulence type="fractalNoise" baseFrequency="0.55" numOctaves="2" seed="{seed}" result="g"/>'
             f'<feColorMatrix in="g" type="matrix" values="0 0 0 0 0.05  0 0 0 0 0.05  0 0 0 0 0.08  0 0 0 -1.6 1.0" result="ga"/>'
             f'<feComposite in="ga" in2="d" operator="in" result="grain"/>'
             f'<feComposite in="grain" in2="d" operator="over" result="out"/>'
             f'<feColorMatrix in="out" type="matrix" values="{f(1 - fl)} 0 0 0 {f(fl)}  0 {f(1 - fl)} 0 0 {f(fl)}  0 0 {f(1 - fl)} 0 {f(fl)}  0 0 0 1 0" result="fl"/>'
             f'<feColorMatrix in="fl" type="saturate" values="{f(1 - 0.6 * d)}"/></filter>')
    fx, fy = feet
    tr = f"translate({f(fx + q['knock'])} {f(fy + q['bob'])}) rotate({f(q['lean'] + 82 * d)})"
    if d and sink:  # bosses sink into the basin instead of falling over
        tr = f"translate({f(fx)} {f(fy + 160 * d)})"
    elif d:
        tr = f"translate({f(fx - 30 * d)} {f(fy - 6 * d)}) rotate({f(82 * d)})"
    if sink and not d:  # bosses hold still so the separate clapper stays on its hinge (see HEART_HINGE)
        tr = f"translate({f(fx)} {f(fy)})"
    shadow = f'<ellipse cx="{fx}" cy="{fy}" rx="{f(46 + 20 * d)}" ry="12" fill="#05070B" opacity="0.35"/>' if not sink else ""
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{w_}" height="{h_}" viewBox="0 0 {w_} {h_}"><defs>{defs}</defs>{shadow}'
            f'<g opacity="{f(1 - 0.35 * d)}" filter="url(#paint)"><g transform="{tr}">{body}</g></g></svg>')


def selected() -> list[str]:
    """`--only a,b` limits the run to keys containing any of the given names."""
    if "--only" in sys.argv:
        names = sys.argv[sys.argv.index("--only") + 1].split(",")
        return [k for k in CHARACTERS if any(n == split_key(k)[1] for n in names)]
    return list(CHARACTERS)


def jobs() -> list[dict]:
    TMP.mkdir(parents=True, exist_ok=True)
    out = []
    for key in selected():
        draw, seed = CHARACTERS[key]
        folder, name = split_key(key)
        size = canvas(name)
        for anim, (n, _, _) in ANIMS.items():
            for i in range(n):
                svg = frame_svg(draw, seed, pose(anim, i), size, name in SINKERS)
                src = TMP / f"{name}_{anim}_{i}.svg"
                src.write_text(svg)
                out.append({"in": str(src), "out": str(ROOT / f"assets/sprites/{folder}/{name}_{anim}_{i}.png"), "w": size[0], "h": size[1]})
    return out


def sprite_frames_tres(key: str) -> str:
    folder, name = split_key(key)
    ext, anims, idx = [], [], 1
    for anim, (n, fps, loop) in ANIMS.items():
        frames = []
        for i in range(n):
            ext.append(f'[ext_resource type="Texture2D" path="res://assets/sprites/{folder}/{name}_{anim}_{i}.png" id="{idx}"]')
            frames.append(f'{{\n"duration": 1.0,\n"texture": ExtResource("{idx}")\n}}')
            idx += 1
        anims.append(f'{{\n"frames": [{", ".join(frames)}],\n"loop": {"true" if loop else "false"},\n"name": &"{anim}",\n"speed": {fps}\n}}')
    # routine tells (gen_tells.py): wind-up 0.2 s, then held 0.4 s, played once
    from gen_tells import tells_for
    for rid in tells_for(name):
        frames = []
        for i, dur in ((0, 1.0), (1, 2.0)):
            ext.append(f'[ext_resource type="Texture2D" path="res://assets/sprites/{folder}/{name}_tell_{rid}_{i}.png" id="{idx}"]')
            frames.append(f'{{\n"duration": {dur},\n"texture": ExtResource("{idx}")\n}}')
            idx += 1
        anims.append(f'{{\n"frames": [{", ".join(frames)}],\n"loop": false,\n"name": &"tell_{rid}",\n"speed": 5.0\n}}')
    return (f'[gd_resource type="SpriteFrames" load_steps={idx} format=3]\n\n' + "\n".join(ext)
            + "\n\n[resource]\nanimations = [" + ", ".join(anims) + "]\n")


if __name__ == "__main__":
    if "--tres" in sys.argv:
        for key in selected():
            folder, name = split_key(key)
            p = ROOT / f"assets/sprites/{folder}/{name}_frames.tres"
            p.write_text(sprite_frames_tres(key))
        print("SpriteFrames written")
    else:
        j = jobs()
        (TMP / "jobs.json").write_text(json.dumps(j))
        print(f"{len(j)} frame jobs written to {TMP / 'jobs.json'}")
