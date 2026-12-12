"""Placeholder hero and enemy sprites for the playable slice.

Run: python3 tools/art/gen_sprites.py && node tools/art/render_batch.js /tmp/bb_sprites/jobs.json
     python3 tools/art/gen_sprites.py --tres   (writes the SpriteFrames .tres files)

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


CHARACTERS = {
    "heroes/stoker": (stoker, 11),
    "heroes/kitchen_witch": (kitchen_witch, 12),
    "heroes/affineur": (affineur, 13),
    "enemies/spawnling": (spawnling, 21),
    "enemies/drowned_citizen": (drowned_citizen, 22),
    "enemies/lamprey": (lamprey, 23),
    "enemies/choir_singer": (choir_singer, 24),
    "enemies/bell_jar_abbess": (bell_jar_abbess, 25),
}


def frame_svg(draw, seed: int, q: dict) -> str:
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
    fx, fy = FEET
    tr = f"translate({f(fx + q['knock'])} {f(fy + q['bob'])}) rotate({f(q['lean'] + 82 * d)})"
    if d:
        tr = f"translate({f(fx - 30 * d)} {f(fy - 6 * d)}) rotate({f(82 * d)})"
    shadow = f'<ellipse cx="{fx}" cy="{fy}" rx="{f(46 + 20 * d)}" ry="12" fill="#05070B" opacity="0.35"/>'
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}"><defs>{defs}</defs>{shadow}'
            f'<g opacity="{f(1 - 0.35 * d)}" filter="url(#paint)"><g transform="{tr}">{body}</g></g></svg>')


def jobs() -> list[dict]:
    TMP.mkdir(parents=True, exist_ok=True)
    out = []
    for key, (draw, seed) in CHARACTERS.items():
        name = key.split("/")[1]
        for anim, (n, _, _) in ANIMS.items():
            for i in range(n):
                svg = frame_svg(draw, seed, pose(anim, i))
                src = TMP / f"{name}_{anim}_{i}.svg"
                src.write_text(svg)
                out.append({"in": str(src), "out": str(ROOT / f"assets/sprites/{key}/{name}_{anim}_{i}.png"), "w": W, "h": H})
    return out


def sprite_frames_tres(key: str) -> str:
    name = key.split("/")[1]
    ext, anims, idx = [], [], 1
    for anim, (n, fps, loop) in ANIMS.items():
        frames = []
        for i in range(n):
            ext.append(f'[ext_resource type="Texture2D" path="res://assets/sprites/{key}/{name}_{anim}_{i}.png" id="{idx}"]')
            frames.append(f'{{\n"duration": 1.0,\n"texture": ExtResource("{idx}")\n}}')
            idx += 1
        anims.append(f'{{\n"frames": [{", ".join(frames)}],\n"loop": {"true" if loop else "false"},\n"name": &"{anim}",\n"speed": {fps}\n}}')
    return (f'[gd_resource type="SpriteFrames" load_steps={idx} format=3]\n\n' + "\n".join(ext)
            + "\n\n[resource]\nanimations = [" + ", ".join(anims) + "]\n")


if __name__ == "__main__":
    if "--tres" in sys.argv:
        for key in CHARACTERS:
            name = key.split("/")[1]
            p = ROOT / f"assets/sprites/{key}/{name}_frames.tres"
            p.write_text(sprite_frames_tres(key))
        print("SpriteFrames written")
    else:
        j = jobs()
        (TMP / "jobs.json").write_text(json.dumps(j))
        print(f"{len(j)} frame jobs written to {TMP / 'jobs.json'}")
