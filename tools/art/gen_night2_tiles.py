"""Night 2, the Brewery Wharves: a placeholder tileset in the hex tile format.

Run: python3 tools/art/gen_night2_tiles.py && node tools/art/render_batch.js /tmp/bb_night2/jobs.json \
     && python3 tools/art/gen_night2_tiles.py --pack
     then: godot --headless --import && godot --headless -s tools/art/build_night2_tileset.gd   (writes the TileSet .tres)
     mockup: xvfb-run -a godot --rendering-driver opengl3 -s tools/art/render_night2_map.gd \
             && python3 tools/art/gen_night2_tiles.py --mockup \
             && node tools/art/render.js tools/art/mockups/brewery_wharves.html docs/art/mockups/brewery_wharves.png 1920 1080 1

Every hex tile is a PNG at 2x (256 x 296, a pointy-top hex centred at (128, 148)), like the Night 1 tiles.
Obstacles and lamps stand on their hex with the base near the hex centre. Big props (crane, warehouse) and
light glows are 512 x 592 with the base at (256, 380), 84 px below the centre, like the boss canvas.
The Night 2 design is not written yet (only "Brewery Wharves" in first-night.md 3.7), so the set is generic
enough for any wharf map: the cell kinds match core rules section 1 (street, canal, wellspring, wall, hazard).
"""
from __future__ import annotations

import json
import math
import random
import sys
from pathlib import Path

from gen_board import R, hex_pts, hexpath
from svgkit import BONE, INK, LAMP, f

ROOT = Path(__file__).resolve().parents[2]
SRC = Path("/tmp/bb_night2")
OUT = "assets/tiles/night2"
W, H = 256, 296
BW, BH = 512, 592
BRASS, COPPER, AMBER, FOAM = "#B08D46", "#B5653A", "#C98A2E", "#F1E9D2"
TEAL_TOP, TEAL_BOT = "#163C44", "#0D262C"   # same canal water as Night 1, so the canal reads the same
VERTS = [(128 + R * math.cos(math.radians(60 * i - 90)), 148 + R * math.sin(math.radians(60 * i - 90))) for i in range(6)]
# Hex edge i runs from vertex i to vertex i + 1 (vertex 0 is the top point).
EDGES = {"ne": 0, "e": 1, "se": 2, "sw": 3, "w": 4, "nw": 5}


def paint_filter(seed: int, grain: float = 0.55) -> str:
    return (f'<filter id="paint" x="-10%" y="-10%" width="120%" height="120%">'
            f'<feTurbulence type="fractalNoise" baseFrequency="0.035" numOctaves="2" seed="{seed}" result="n"/>'
            f'<feDisplacementMap in="SourceGraphic" in2="n" scale="5" xChannelSelector="R" yChannelSelector="G" result="d"/>'
            f'<feTurbulence type="fractalNoise" baseFrequency="{grain}" numOctaves="2" seed="{seed}" result="g"/>'
            f'<feColorMatrix in="g" type="matrix" values="0 0 0 0 0.05  0 0 0 0 0.04  0 0 0 0 0.06  0 0 0 -1.7 1.0" result="ga"/>'
            f'<feComposite in="ga" in2="d" operator="in" result="grain"/>'
            f'<feComposite in="grain" in2="d" operator="over"/></filter>')


def svg(w: int, h: int, body: str, defs: str = "", seed: int = 1, paint: bool = True) -> str:
    flt = paint_filter(seed) if paint else ""
    g = f'<g filter="url(#paint)">{body}</g>' if paint else body
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}"><defs>{flt}{defs}</defs>{g}</svg>'


def clip(cid: str = "h", inset: float = 3) -> str:
    return f'<clipPath id="{cid}"><polygon points="{hex_pts(128, 148, R - inset)}"/></clipPath>'


def rim() -> str:
    return f'<polygon points="{hex_pts(128, 148, R - 2)}" fill="none" stroke="#120E0C" stroke-width="4"/>'


# ------------------------------------------------------------------ ground

def planks(seed: int, wet: bool = False, angle: float = 0.0) -> str:
    g = random.Random(seed)
    body = [f'<polygon points="{hex_pts(128, 148, R - 1)}" fill="#2A2019"/>']
    rows = []
    y = -60
    while y < 360:
        h = g.uniform(30, 36)
        x = -80 + g.uniform(0, 60)
        while x < 340:
            w = g.uniform(110, 190)
            c = g.choice(["#4A3828", "#523F2C", "#45352A", "#574330", "#3F3024"])
            rows.append(f'<rect x="{f(x + 2)}" y="{f(y + 2)}" width="{f(w - 4)}" height="{f(h - 4)}" rx="3" fill="{c}"/>')
            for _ in range(3):  # wood grain
                gy = y + g.uniform(6, h - 6)
                rows.append(f'<path d="M {f(x + 8)} {f(gy)} q {f(w / 3)} {f(g.uniform(-3, 3))} {f(w - 16)} 0" stroke="#2E2219" stroke-width="1.6" fill="none" opacity="0.6"/>')
            for nx in (x + 10, x + w - 12):  # nail heads at the plank ends
                rows.append(f'<circle cx="{f(nx)}" cy="{f(y + h / 2)}" r="3" fill="#8C8A84" opacity="0.8"/>')
            x += w
        y += h
    inner = f'<g transform="rotate({f(angle)} 128 148)">{"".join(rows)}</g>'
    if wet:
        for _ in range(4):
            cx, cy = g.uniform(50, 210), g.uniform(60, 240)
            inner += (f'<ellipse cx="{f(cx)}" cy="{f(cy)}" rx="{f(g.uniform(24, 44))}" ry="{f(g.uniform(10, 18))}" fill="#15262A" opacity="0.6"/>'
                      f'<path d="M {f(cx - 18)} {f(cy - 4)} q 10 -4 22 0" stroke="{BONE}" stroke-width="2" fill="none" opacity="0.25"/>')
    body.append(f'<g clip-path="url(#h)">{inner}</g>')
    body.append(rim())
    return svg(W, H, "".join(body), clip(), seed)


def cobbles(seed: int, drain: bool = False) -> str:
    g = random.Random(seed)
    body = [f'<polygon points="{hex_pts(128, 148, R - 1)}" fill="#241C1A"/>']
    stones = []
    for row in range(-1, 14):
        y = row * 24
        x = -24 + (0 if row % 2 else 16)
        while x < 280:
            w = g.uniform(28, 40)
            c = g.choice(["#3E302B", "#44352E", "#3A2D2A", "#4A3A31", "#382C2C"])
            stones.append(f'<rect x="{f(x + 2)}" y="{f(y + 2)}" width="{f(w - 4)}" height="20" rx="9" fill="{c}"/>')
            if g.random() < 0.25:
                stones.append(f'<rect x="{f(x + 6)}" y="{f(y + 4)}" width="{f(w * 0.45)}" height="3" rx="1.5" fill="{LAMP}" opacity="0.12"/>')
            x += w
    for _ in range(5):  # spilt barley and hop leaves
        x, y = g.uniform(30, 226), g.uniform(40, 256)
        stones.append(f'<ellipse cx="{f(x)}" cy="{f(y)}" rx="4" ry="2.2" fill="#C9A85A" opacity="0.7" transform="rotate({f(g.uniform(0, 180))} {f(x)} {f(y)})"/>')
    if drain:
        stones.append('<rect x="92" y="122" width="72" height="52" rx="6" fill="#151110" stroke="#5C5A55" stroke-width="5"/>')
        stones += [f'<path d="M {x} 126 L {x} 170" stroke="#5C5A55" stroke-width="4"/>' for x in (106, 120, 134, 148)]
    body.append(f'<g clip-path="url(#h)">{"".join(stones)}</g>')
    body.append(rim())
    return svg(W, H, "".join(body), clip(), seed)


def canal(seed: int, wellspring: bool = False) -> str:
    g = random.Random(seed)
    defs = (f'<linearGradient id="w" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{TEAL_TOP}"/>'
            f'<stop offset="1" stop-color="{TEAL_BOT}"/></linearGradient>' + clip())
    body = [f'<polygon points="{hex_pts(128, 148, R - 1)}" fill="url(#w)"/>']
    rip = []
    for _ in range(16):
        x, y, w = g.uniform(0, 230), g.uniform(10, 290), g.uniform(30, 80)
        rip.append(f'<path d="M {f(x)} {f(y)} q {f(w / 4)} -5 {f(w / 2)} 0 t {f(w / 2)} 0" fill="none" stroke="{BONE}" stroke-width="2.5" opacity="{f(g.uniform(0.06, 0.16))}"/>')
    for _ in range(3):  # amber brewery scum drifting on the water
        x, y = g.uniform(40, 200), g.uniform(50, 250)
        rip.append(f'<path d="M {f(x)} {f(y)} q 20 -12 40 0 q 14 10 30 2" stroke="{AMBER}" stroke-width="5" fill="none" opacity="0.28" stroke-linecap="round"/>')
    for _ in range(10):
        x, y = g.uniform(20, 236), g.uniform(20, 276)
        rip.append(f'<circle cx="{f(x)}" cy="{f(y)}" r="{f(g.uniform(1.5, 3.5))}" fill="{FOAM}" opacity="0.35"/>')
    if wellspring:  # a ring of bubbles, like the Night 1 Wellspring
        for k in range(14):
            a = math.radians(k * 360 / 14)
            rr = 46 + g.uniform(-5, 5)
            rip.append(f'<circle cx="{f(128 + rr * math.cos(a))}" cy="{f(148 + rr * math.sin(a))}" r="{f(g.uniform(4, 8))}" fill="none" stroke="#9DD07A" stroke-width="3" opacity="0.8"/>')
        rip.append('<circle cx="128" cy="148" r="22" fill="#0A1A1E" opacity="0.7"/>')
    body.append(f'<g clip-path="url(#h)">{"".join(rip)}</g>')
    body.append(f'<polygon points="{hex_pts(128, 148, R - 4)}" fill="none" stroke="#0A1A1E" stroke-width="8"/>')
    return svg(W, H, "".join(body), defs, seed)


def quay_edge(edge: int) -> str:
    """Overlay for a street or wharf hex next to the canal: a timber quay beam along one edge, with iron bands."""
    (x0, y0), (x1, y1) = VERTS[edge], VERTS[(edge + 1) % 6]
    nx, ny = 128 - (x0 + x1) / 2, 148 - (y0 + y1) / 2
    ln = math.hypot(nx, ny)
    nx, ny = nx / ln, ny / ln
    d = 22
    pts = [(x0, y0), (x1, y1), (x1 + nx * d, y1 + ny * d), (x0 + nx * d, y0 + ny * d)]
    poly = " ".join(f"{f(x)},{f(y)}" for x, y in pts)
    body = [f'<polygon points="{poly}" fill="#5A4430" stroke="#1A120C" stroke-width="4" stroke-linejoin="round"/>',
            f'<line x1="{f(x0 + nx * 6)}" y1="{f(y0 + ny * 6)}" x2="{f(x1 + nx * 6)}" y2="{f(y1 + ny * 6)}" stroke="#7A5E40" stroke-width="3"/>']
    for t in (0.2, 0.5, 0.8):
        bx, by = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
        body.append(f'<line x1="{f(bx)}" y1="{f(by)}" x2="{f(bx + nx * d)}" y2="{f(by + ny * d)}" stroke="#3A3836" stroke-width="5"/>')
    mx, my = (x0 + x1) / 2 + nx * 34, (y0 + y1) / 2 + ny * 34  # a mooring ring on the beam
    body.append(f'<circle cx="{f(mx)}" cy="{f(my)}" r="8" fill="none" stroke="#6A6863" stroke-width="4"/>')
    return svg(W, H, f'<g clip-path="url(#h)">{"".join(body)}</g>', clip(inset=0), 40 + edge)


def hazard(kind: str) -> str:
    """Hazard overlays. Shape cue: Bone chevrons around the rim, as on the Night 1 bile hazard."""
    g = random.Random(51 if kind == "beer" else 52)
    blob = []
    for i in range(14):
        a = math.radians(i * 360 / 14)
        rr = g.uniform(68, 94)
        blob.append(f"{f(128 + rr * math.cos(a))},{f(148 + rr * math.sin(a) * 1.05)}")
    pts = " ".join(blob)
    if kind == "beer":
        body = [f'<polygon points="{pts}" fill="{AMBER}" opacity="0.8" stroke="#E0A848" stroke-width="5" stroke-linejoin="round"/>',
                f'<polygon points="{pts}" fill="none" stroke="{FOAM}" stroke-width="9" stroke-dasharray="14 10" stroke-linejoin="round" opacity="0.85"/>']
        body += [f'<ellipse cx="{x}" cy="{y}" rx="{rx}" ry="{rx * 0.4:.1f}" fill="{BONE}" opacity="0.3"/>' for x, y, rx in ((110, 130, 20), (150, 170, 14))]
    else:
        body = [f'<polygon points="{pts}" fill="{FOAM}" opacity="0.85" stroke="#CFC6AE" stroke-width="4" stroke-linejoin="round"/>']
        for _ in range(16):
            x, y = g.uniform(70, 186), g.uniform(86, 210)
            body.append(f'<circle cx="{f(x)}" cy="{f(y)}" r="{f(g.uniform(7, 16))}" fill="#FFFFFF" stroke="#CFC6AE" stroke-width="2" opacity="0.9"/>')
    for i in range(6):
        a = 60 * i - 60
        x = 128 + (R - 24) * math.cos(math.radians(a - 30))
        y = 148 + (R - 24) * math.sin(math.radians(a - 30))
        body.append(f'<path d="M -12 -6 L 0 6 L 12 -6" transform="translate({f(x)} {f(y)}) rotate({f(a + 60)})" '
                    f'fill="none" stroke="{INK}" stroke-width="10" stroke-linecap="round" stroke-linejoin="round"/>'
                    f'<path d="M -12 -6 L 0 6 L 12 -6" transform="translate({f(x)} {f(y)}) rotate({f(a + 60)})" '
                    f'fill="none" stroke="{BONE}" stroke-width="5" stroke-linecap="round" stroke-linejoin="round"/>')
    return svg(W, H, "".join(body), "", 50)


# ------------------------------------------------------------------ obstacles and lamps (one hex)

def shadow(cx: float = 128, cy: float = 190, rx: float = 92, ry: float = 30) -> str:
    return f'<ellipse cx="{f(cx)}" cy="{f(cy)}" rx="{f(rx)}" ry="{f(ry)}" fill="#000000" opacity="0.35"/>'


def vat() -> str:
    """A copper fermenting vat with brass bands and a lid valve; fills its hex."""
    b = [shadow(rx=100, ry=34)]
    b.append(f'<path d="M 44 70 L 44 186 Q 128 222 212 186 L 212 70 Z" fill="{COPPER}" stroke="#2A1408" stroke-width="5"/>')
    b.append('<path d="M 60 80 L 60 186 Q 80 196 96 200 L 96 90 Z" fill="#D88A55" opacity="0.4"/>')
    for y in (98, 140, 178):
        b.append(f'<path d="M 44 {y} Q 128 {y + 32} 212 {y}" stroke="{BRASS}" stroke-width="9" fill="none"/>'
                 f'<path d="M 44 {y} Q 128 {y + 32} 212 {y}" stroke="#2A1408" stroke-width="2" fill="none" opacity="0.6"/>')
    b.append(f'<ellipse cx="128" cy="70" rx="84" ry="28" fill="#8A4A2A" stroke="#2A1408" stroke-width="5"/>')
    b.append(f'<ellipse cx="128" cy="66" rx="60" ry="18" fill="#6A3820"/>')
    b.append(f'<path d="M 128 66 L 128 34 L 152 34" stroke="{BRASS}" stroke-width="7" fill="none" stroke-linecap="round"/>'
             f'<circle cx="152" cy="34" r="10" fill="{BRASS}" stroke="#2A1408" stroke-width="3"/>')
    b.append(f'<path d="M 188 150 L 222 150 L 222 166" stroke="{BRASS}" stroke-width="7" fill="none"/>'
             f'<circle cx="222" cy="172" r="6" fill="{AMBER}"/>')
    b.append(f'<path d="M 72 52 Q 128 40 184 52" stroke="{LAMP}" stroke-width="3" fill="none" opacity="0.5"/>')
    return svg(W, H, "".join(b), "", 61)


def barrel(cx: float, cy: float, s: float = 1.0) -> str:
    w, h = 46 * s, 62 * s
    return (f'<path d="M {f(cx - w)} {f(cy - h)} Q {f(cx - w - 10 * s)} {f(cy)} {f(cx - w)} {f(cy + h)} L {f(cx + w)} {f(cy + h)} '
            f'Q {f(cx + w + 10 * s)} {f(cy)} {f(cx + w)} {f(cy - h)} Z" fill="#6A4A2C" stroke="#20140A" stroke-width="4"/>'
            + "".join(f'<path d="M {f(cx - w - 6 * s)} {f(cy + k * h * 0.6)} L {f(cx + w + 6 * s)} {f(cy + k * h * 0.6)}" stroke="#3A3836" stroke-width="{f(7 * s)}"/>' for k in (-1, 1))
            + f'<path d="M {f(cx - w * 0.5)} {f(cy - h + 6)} L {f(cx - w * 0.5)} {f(cy + h - 6)}" stroke="#8A6440" stroke-width="3" opacity="0.6"/>')


def barrels() -> str:
    b = [shadow(rx=100, ry=30)]
    b.append(barrel(80, 160, 0.8) + barrel(176, 160, 0.8) + barrel(128, 88, 0.8))
    b.append(f'<ellipse cx="128" cy="40" rx="30" ry="9" fill="#4A3320" stroke="#20140A" stroke-width="3"/>')
    b.append(f'<path d="M 60 196 q 6 10 18 8" stroke="{AMBER}" stroke-width="5" fill="none" opacity="0.8" stroke-linecap="round"/>')
    return svg(W, H, "".join(b), "", 62)


def mooring_post() -> str:
    b = [shadow(rx=56, ry=20, cy=196)]
    b.append('<path d="M 100 196 L 100 110 Q 100 86 128 86 Q 156 86 156 110 L 156 196 Z" fill="#2E3036" stroke="#0E0F12" stroke-width="5"/>')
    b.append('<ellipse cx="128" cy="92" rx="38" ry="12" fill="#45474E" stroke="#0E0F12" stroke-width="4"/>')
    b.append(f'<path d="M 106 120 L 106 186" stroke="{LAMP}" stroke-width="3" opacity="0.35"/>')
    for k in range(3):  # coiled rope
        b.append(f'<ellipse cx="128" cy="{168 - k * 10}" rx="{40 - k * 2}" ry="12" fill="none" stroke="#B09A6A" stroke-width="7"/>')
    b.append('<path d="M 166 170 Q 200 186 214 214" stroke="#B09A6A" stroke-width="7" fill="none" stroke-linecap="round"/>')
    return svg(W, H, "".join(b), "", 63)


def gas_lamp() -> str:
    b = [shadow(rx=40, ry=14, cy=200)]
    b.append(f'<path d="M 112 200 L 144 200 L 136 186 L 120 186 Z" fill="#2E3036" stroke="#0E0F12" stroke-width="3"/>')
    b.append(f'<rect x="123" y="68" width="10" height="120" fill="#2E3036" stroke="#0E0F12" stroke-width="3"/>')
    b.append(''.join(f'<circle cx="128" cy="58" r="{r}" fill="#FFD27A" opacity="{o}"/>' for r, o in ((42, 0.12), (30, 0.2), (20, 0.35))))
    b.append(f'<path d="M 108 42 L 148 42 L 142 74 L 114 74 Z" fill="#FFE08A" stroke="#2B2010" stroke-width="4"/>')
    b.append(f'<path d="M 104 42 L 128 28 L 152 42 Z" fill="{BRASS}" stroke="#2B2010" stroke-width="3"/>')
    b.append(f'<path d="M 128 42 L 128 74" stroke="#2B2010" stroke-width="3"/>')
    return svg(W, H, "".join(b), "", 64)


def brazier() -> str:
    b = [shadow(rx=60, ry=18, cy=200)]
    b.append('<path d="M 96 200 L 112 150 M 160 200 L 144 150 M 128 204 L 128 156" stroke="#2E3036" stroke-width="7" stroke-linecap="round"/>')
    b.append('<path d="M 76 120 L 180 120 L 164 160 L 92 160 Z" fill="#3A3836" stroke="#0E0F12" stroke-width="5"/>')
    b.append(''.join(f'<path d="M {x} 120 L {x + 4} 160" stroke="#0E0F12" stroke-width="3"/>' for x in (98, 118, 138, 158)))
    b.append(''.join(f'<circle cx="128" cy="104" r="{r}" fill="#FF9A3C" opacity="{o}"/>' for r, o in ((60, 0.10), (44, 0.18), (30, 0.3))))
    b.append('<path d="M 88 122 Q 92 80 110 96 Q 112 56 130 84 Q 142 46 152 92 Q 166 76 168 122 Z" fill="#FF8A2A"/>'
             '<path d="M 104 122 Q 112 94 122 104 Q 130 76 140 106 Q 150 96 152 122 Z" fill="#FFD27A"/>')
    return svg(W, H, "".join(b), "", 65)


# ------------------------------------------------------------------ big props and light (512 x 592, base at (256, 380))

def crane() -> str:
    b = [f'<ellipse cx="256" cy="380" rx="120" ry="34" fill="#000000" opacity="0.35"/>']
    b.append('<path d="M 200 380 L 230 120 L 282 120 L 312 380 Z" fill="#4A3828" stroke="#1A120C" stroke-width="6"/>')
    b.append(''.join(f'<path d="M {206 + k * 6} {380 - k * 64} L {306 - k * 6} {316 - k * 64} M {306 - k * 6} {380 - k * 64} L {206 + k * 6} {316 - k * 64}" stroke="#2A2019" stroke-width="5"/>' for k in range(4)))
    b.append('<path d="M 236 128 L 470 60 L 478 80 L 260 150 Z" fill="#5A4430" stroke="#1A120C" stroke-width="5"/>')  # jib
    b.append('<path d="M 256 124 L 300 40 L 470 66" stroke="#2A2019" stroke-width="4" fill="none"/>')
    b.append(f'<circle cx="256" cy="200" r="30" fill="{BRASS}" stroke="#2B2010" stroke-width="5"/><circle cx="256" cy="200" r="10" fill="#2B2010"/>')
    b.append('<path d="M 466 76 L 466 290" stroke="#6A6863" stroke-width="3"/>')
    b.append('<path d="M 446 290 L 486 290 L 480 330 L 452 330 Z" fill="#6A4A2C" stroke="#20140A" stroke-width="4"/>')  # a hanging crate of malt
    b.append(f'<path d="M 446 300 L 486 300" stroke="#3A3836" stroke-width="4"/>')
    b.append(f'<path d="M 236 128 L 470 60" stroke="{LAMP}" stroke-width="3" opacity="0.35"/>')
    return svg(BW, BH, "".join(b), "", 71)


def warehouse() -> str:
    b = [f'<ellipse cx="256" cy="384" rx="240" ry="30" fill="#000000" opacity="0.35"/>']
    b.append('<path d="M 30 380 L 30 150 L 256 40 L 482 150 L 482 380 Z" fill="#4A2E26" stroke="#1A0E0A" stroke-width="6"/>')
    for row in range(10):  # brick courses
        y = 160 + row * 22
        b.append(f'<path d="M 34 {y} L 478 {y}" stroke="#3A221C" stroke-width="3"/>')
    b.append('<path d="M 196 380 L 196 250 Q 256 200 316 250 L 316 380 Z" fill="#20140E" stroke="#1A0E0A" stroke-width="5"/>')
    b.append(''.join(f'<path d="M {x} 250 L {x} 380" stroke="#4A3828" stroke-width="5"/>' for x in (226, 256, 286)))
    for x in (80, 400):
        b.append(f'<path d="M {x - 34} 300 L {x - 34} 230 Q {x} 200 {x + 34} 230 L {x + 34} 300 Z" fill="#FFD27A" opacity="0.85" stroke="#1A0E0A" stroke-width="5"/>'
                 f'<path d="M {x} 210 L {x} 300 M {x - 34} 256 L {x + 34} 256" stroke="#3A221C" stroke-width="5"/>')
    b.append('<path d="M 256 70 L 256 150 L 196 150" stroke="#2A2019" stroke-width="8" fill="none"/>')  # hoist beam
    b.append(f'<path d="M 214 150 L 214 196" stroke="#6A6863" stroke-width="3"/><circle cx="214" cy="200" r="6" fill="none" stroke="#6A6863" stroke-width="3"/>')
    b.append(f'<circle cx="256" cy="110" r="26" fill="{BRASS}" stroke="#2B2010" stroke-width="5"/>'  # a hop-cone sign, no text
             f'<path d="M 256 92 Q 270 104 256 128 Q 242 104 256 92 Z" fill="#6FAF55" stroke="#1A0E0A" stroke-width="2"/>')
    b.append(f'<path d="M 30 150 L 256 40 L 482 150" stroke="{LAMP}" stroke-width="3" fill="none" opacity="0.3"/>')
    return svg(BW, BH, "".join(b), "", 72)


def glow(colour: str, strength: float) -> str:
    """Light pool for a lamp or brazier: draw with additive blending under the units."""
    defs = (f'<radialGradient id="g" cx="0.5" cy="0.5" r="0.5"><stop offset="0" stop-color="{colour}" stop-opacity="{strength}"/>'
            f'<stop offset="0.5" stop-color="{colour}" stop-opacity="{strength * 0.35}"/><stop offset="1" stop-color="{colour}" stop-opacity="0"/></radialGradient>')
    return svg(BW, BH, '<ellipse cx="256" cy="380" rx="250" ry="190" fill="url(#g)"/>', defs, 73, paint=False)


# ------------------------------------------------------------------ catalogue

# name: (builder, kind, cell) -- kind picks the TileSet source and canvas; cell is the rules cell it stands for.
TILES = {
    "wharf_planks_a": (lambda: planks(11), "ground", "street"),
    "wharf_planks_b": (lambda: planks(12, angle=-30), "ground", "street"),
    "wharf_planks_wet": (lambda: planks(13, wet=True), "ground", "street"),
    "brewery_cobbles_a": (lambda: cobbles(21), "ground", "street"),
    "brewery_cobbles_b": (lambda: cobbles(22), "ground", "street"),
    "brewery_cobbles_drain": (lambda: cobbles(23, drain=True), "ground", "street"),
    "canal_water": (lambda: canal(31), "ground", "canal"),
    "canal_wellspring": (lambda: canal(32, wellspring=True), "ground", "wellspring"),
    "vat": (vat, "obstacle", "wall"),
    "barrels": (barrels, "obstacle", "wall"),
    "mooring_post": (mooring_post, "obstacle", "wall"),
    "gas_lamp": (gas_lamp, "obstacle", "wall"),
    "brazier": (brazier, "obstacle", "wall"),
    "overlay_beer_spill": (lambda: hazard("beer"), "overlay", "hazard"),
    "overlay_foam": (lambda: hazard("foam"), "overlay", "hazard"),
    **{f"quay_edge_{k}": ((lambda e=e: quay_edge(e)), "overlay", "edge") for k, e in EDGES.items()},
    "prop_crane": (crane, "prop", "prop"),
    "prop_warehouse": (warehouse, "prop", "prop"),
    "light_gas_lamp": (lambda: glow("#FFD27A", 0.55), "prop", "light"),
    "light_brazier": (lambda: glow("#FF9A3C", 0.65), "prop", "light"),
}
SIZE = {"ground": (W, H), "obstacle": (W, H), "overlay": (W, H), "prop": (BW, BH)}
ATLAS_COLUMNS = {"ground": 4, "obstacle": 5, "overlay": 4, "prop": 2}


def write_svgs() -> None:
    SRC.mkdir(parents=True, exist_ok=True)
    jobs = []
    for name, (build, kind, _cell) in TILES.items():
        p = SRC / f"{name}.svg"
        p.write_text(build())
        w, h = SIZE[kind]
        jobs.append({"in": str(p), "out": str(ROOT / OUT / f"{name}.png"), "w": w, "h": h})
    (SRC / "jobs.json").write_text(json.dumps(jobs))
    print(f"{len(jobs)} SVGs written; render with: node tools/art/render_batch.js {SRC}/jobs.json")


def pack() -> None:
    """Packs each kind into one atlas PNG and writes the catalogue the TileSet builder reads."""
    from PIL import Image
    catalogue = {"tile_size": [W, H], "sources": []}
    for sid, kind in enumerate(("ground", "obstacle", "overlay", "prop")):
        names = [n for n, (_b, k, _c) in TILES.items() if k == kind]
        w, h = SIZE[kind]
        cols = ATLAS_COLUMNS[kind]
        rows = math.ceil(len(names) / cols)
        sheet = Image.new("RGBA", (cols * w, rows * h), (0, 0, 0, 0))
        tiles = []
        for i, n in enumerate(names):
            sheet.alpha_composite(Image.open(ROOT / OUT / f"{n}.png").convert("RGBA"), ((i % cols) * w, (i // cols) * h))
            tiles.append({"name": n, "coords": [i % cols, i // cols], "cell": TILES[n][2]})
        sheet.save(ROOT / OUT / f"brewery_wharves_{kind}_atlas.png")
        catalogue["sources"].append({"id": sid, "kind": kind, "texture": f"res://{OUT}/brewery_wharves_{kind}_atlas.png",
                                     "region": [w, h], "tiles": tiles})
    (ROOT / OUT / "brewery_wharves_tiles.json").write_text(json.dumps(catalogue, indent=1) + "\n")
    print("atlases and catalogue written")


def mockup() -> None:
    """The mockup page: the Godot-rendered sample map (/tmp/night2_map.png) and every tile with its cell."""
    cat = json.loads((ROOT / OUT / "brewery_wharves_tiles.json").read_text())
    a = "../../../assets"
    cells = []
    for src in cat["sources"]:
        for t in src["tiles"]:
            w, h = (88, 102) if src["kind"] == "prop" else (64, 74)
            cells.append(f'<div class="c"><img src="{a}/tiles/night2/{t["name"]}.png" style="width:{w}px;height:{h}px;object-fit:contain">'
                         f'<div class="n">{t["name"].replace("_", " ")}</div><div class="k">{t["cell"]}</div></div>')
    css = (f"@font-face {{ font-family: Atkinson; src: url({a}/fonts/atkinson_hyperlegible/AtkinsonHyperlegible-Bold.ttf); font-weight: 700; }}"
           f"@font-face {{ font-family: Cinzel; src: url({a}/fonts/cinzel/Cinzel-Variable.ttf); font-weight: 400 900; }}"
           "body { margin:0; width:1920px; height:1080px; overflow:hidden; position:relative; background:#0E1420; font-family:Atkinson; color:#E6E0D2 }"
           "h1 { position:absolute; left:40px; top:6px; margin:0; font:700 40px Cinzel; color:#E8CB86; text-shadow:0 2px 0 #000 }"
           ".sub { position:absolute; left:42px; top:58px; font:700 16px Atkinson; color:#9A9486 }"
           ".map { position:absolute; left:0; top:80px; width:1440px; height:1000px; background:url(file:///tmp/night2_map.png) no-repeat; "
           "background-size:1920px 1080px; background-position:-40px -20px }"
           ".grid { position:absolute; left:1450px; top:80px; width:450px; display:flex; flex-wrap:wrap; gap:4px 6px }"
           ".c { width:106px; text-align:center } .n { font-size:11px; line-height:12px } .k { font-size:10px; color:#E8CB86 }")
    html = (f"<!DOCTYPE html><html><head><meta charset='utf-8'><style>{css}</style></head><body><h1>Night 2: the Brewery Wharves tileset</h1>"
            "<div class='sub'>A sample wharf rendered in Godot with brewery_wharves_tileset.tres (TileMapLayers at 0.5 scale, additive light pools, "
            "night tint). Right: every tile, with the rules cell it stands for.</div>"
            f"<div class='map'></div><div class='grid'>{''.join(cells)}</div></body></html>")
    (ROOT / "tools/art/mockups/brewery_wharves.html").write_text(html)
    print("mockup page written")


if __name__ == "__main__":
    if "--mockup" in sys.argv:
        mockup()
    elif "--pack" in sys.argv:
        pack()
    else:
        write_svgs()
