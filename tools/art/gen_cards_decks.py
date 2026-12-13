"""Card art for the Kitchen Witch and Stoker decks, and key cap icons.

Run: python3 tools/art/gen_cards_decks.py && node tools/art/render_batch.js /tmp/bb_cards_decks/jobs.json

- Card art: res://assets/ui/hud/cards/art/<card id>.png, 512 x 360, for every
  card on docs/classes/kitchen-witch.md and docs/classes/stoker.md that
  gen_cards.py does not paint. Same look as gen_cards.py: the fight sprites'
  draw functions in held poses, the same paint filter, Lamp rim, canal-night
  backdrop and vignette (the scene wrapper is gen_cards.card_art_svg itself).
  The cards sit in the existing class frames (frame_kitchen_witch.svg,
  frame_stoker.svg); nothing here draws a frame.
- Play effects: res://assets/vfx/cards/<card id>.tscn (CPUParticles2D plus an
  autoplaying ring, no scripts, one-shot, at the hero's hex when the card is
  played; free after 1 s) and res://assets/sfx/cards/<card id>.wav (44.1 kHz
  16-bit mono, at most 0.6 s, fixed seed), for all 20 cards of both decks.
- Key caps: res://assets/ui/hud/keys/<key>.svg, 2x, 72 px tall. Crisp SVG, no
  filters, no <text>: a brass key cap on a dark iron skirt with the label
  outlined from Atkinson Hyperlegible Bold in Bone. AssetLookup.key_cap(key)
  finds them; KEYS below lists every key the docs/ui pages name.
"""
from __future__ import annotations

import json
import math
from pathlib import Path

import numpy as np

import gen_cards as C
import gen_sfx as S
import gen_sprites as G
from gen_moves import ring_anim
from gen_vfx import Scene, burst
from svgkit import BONE, BRASS, BRASS_DARK, BRASS_DEEP, BRASS_LIGHT, INK, IRON, IRON_LIGHT, ROOT, Outliner, f, svg_doc, write

TMP = Path("/tmp/bb_cards_decks")
AW, AH = C.AW, C.AH
KEYS_DIR = "assets/ui/hud/keys/%s.svg"

# Element and signal colours (docs/rules/elements.md, guide section 3).
MILK = "#FAF6E9"
CHEESE = "#F6E329"
CURD = "#E8D27A"
BUTTER = "#F2D36B"
STEAM = C.STEAM
WARD = "#B9C7D6"
EMBER = "#F0A050"
SLAG = "#FF7A2A"
RUST = "#9A4A24"
AIMED = "#FC6E0A"
HOSTILE = "#E5484D"


def defs_of(P: G.Paint) -> str:
    return f'<defs>{"".join(P.defs.values())}</defs>'


def clock(cx: float, cy: float, r: float, frac: float, col: str = BRASS) -> str:
    """A small brass timer: dial with a filled wedge for the time still to run."""
    a0 = -math.pi / 2
    a1 = a0 + 2 * math.pi * frac
    big = 1 if frac > 0.5 else 0
    wedge = (f'M {f(cx)} {f(cy)} L {f(cx)} {f(cy - r + 5)} '
             f'A {f(r - 5)} {f(r - 5)} 0 {big} 1 {f(cx + (r - 5) * math.cos(a1))} {f(cy + (r - 5) * math.sin(a1))} Z')
    return (f'<circle cx="{f(cx)}" cy="{f(cy)}" r="{f(r)}" fill="{col}" stroke="#2B2010" stroke-width="4"/>'
            f'<circle cx="{f(cx)}" cy="{f(cy)}" r="{f(r - 5)}" fill="#141012"/>'
            f'<path d="{wedge}" fill="{EMBER}" opacity="0.75"/>'
            f'<path d="M {f(cx)} {f(cy)} L {f(cx + (r - 8) * math.cos(a1))} {f(cy + (r - 8) * math.sin(a1))}" stroke="{BONE}" stroke-width="3" stroke-linecap="round"/>')


def blob(cx: float, cy: float, rx: float, ry: float, col: str, seed: int, op: float = 1.0, bumps: int = 9) -> str:
    """An irregular puddle or lump."""
    import random
    rnd = random.Random(seed)
    pts = []
    for i in range(bumps):
        a = 2 * math.pi * i / bumps
        k = rnd.uniform(0.8, 1.15)
        pts.append((cx + rx * k * math.cos(a), cy + ry * k * math.sin(a)))
    d = f"M {f(pts[0][0])} {f(pts[0][1])}"
    for i in range(bumps):
        p0, p1 = pts[i], pts[(i + 1) % bumps]
        mx, my = (p0[0] + p1[0]) / 2, (p0[1] + p1[1]) / 2
        d += f" Q {f(p0[0])} {f(p0[1])} {f(mx)} {f(my)}"
    return f'<path d="{d} Z" fill="{col}" opacity="{f(op)}" stroke="#2B2010" stroke-width="2.5" stroke-opacity="0.5"/>'


def die(cx: float, cy: float, s: float, rot: float, pips: int, body: str = BONE, glow: bool = False) -> str:
    spots = {1: [(0, 0)], 2: [(-1, -1), (1, 1)], 3: [(-1, -1), (0, 0), (1, 1)], 4: [(-1, -1), (1, -1), (-1, 1), (1, 1)],
             5: [(-1, -1), (1, -1), (0, 0), (-1, 1), (1, 1)], 6: [(-1, -1), (1, -1), (-1, 0), (1, 0), (-1, 1), (1, 1)]}[pips] if pips else []
    h = s / 2
    g = (f'<rect x="{f(-h)}" y="{f(-h)}" width="{f(s)}" height="{f(s)}" rx="{f(s * 0.18)}" fill="{body}" stroke="{INK}" stroke-width="4"/>'
         + "".join(f'<circle cx="{f(x * s * 0.27)}" cy="{f(y * s * 0.27)}" r="{f(s * 0.08)}" fill="{INK}"/>' for x, y in spots))
    if not pips:  # a Blank: a dashed ring, as the HUD shows a waiting Blank
        g += f'<circle cx="0" cy="0" r="{f(s * 0.28)}" fill="none" stroke="{INK}" stroke-width="3" stroke-dasharray="5 5"/>'
    halo = f'<circle cx="{f(cx)}" cy="{f(cy)}" r="{f(s * 0.95)}" fill="url(#ember)"/>' if glow else ""
    return halo + f'<g transform="translate({f(cx)} {f(cy)}) rotate({f(rot)})">{g}</g>'


def zed(x: float, y: float, s: float, op: float = 0.85) -> str:
    return (f'<path d="M {f(x)} {f(y)} L {f(x + s)} {f(y)} L {f(x)} {f(y + s)} L {f(x + s)} {f(y + s)}" fill="none" '
            f'stroke="{MILK}" stroke-width="{f(max(3, s / 6))}" stroke-linejoin="round" stroke-linecap="round" opacity="{f(op)}"/>')


def aim_arrow(x0: float, y0: float, cx: float, cy: float, x1: float, y1: float) -> str:
    """An Aimed-orange tether bent from (x0, y0) through (cx, cy) to (x1, y1), with a head."""
    a = math.atan2(y1 - cy, x1 - cx)
    hx1, hy1 = x1 - 18 * math.cos(a - 0.45), y1 - 18 * math.sin(a - 0.45)
    hx2, hy2 = x1 - 18 * math.cos(a + 0.45), y1 - 18 * math.sin(a + 0.45)
    return (f'<path d="M {f(x0)} {f(y0)} Q {f(cx)} {f(cy)} {f(x1)} {f(y1)}" fill="none" stroke="{AIMED}" stroke-width="6" '
            f'stroke-dasharray="14 8" stroke-linecap="round" opacity="0.9"/>'
            f'<path d="M {f(x1)} {f(y1)} L {f(hx1)} {f(hy1)} L {f(hx2)} {f(hy2)} Z" fill="{AIMED}"/>')


# ------------------------------------------------------------------ Kitchen Witch

def art_packed_lunch() -> str:
    P = G.Paint()
    bundle = (G.shape(P, "M 196 230 Q 186 172 236 160 L 296 160 Q 340 172 330 230 Q 300 250 262 248 Q 220 250 196 230 Z", "#C8B48A", 4)
              + G.shape(P, "M 238 160 Q 262 120 286 160 Q 270 150 262 168 Q 252 150 238 160 Z", "#B39A3A", 3)
              + f'<path d="M 262 166 L 262 246 M 200 206 Q 262 214 326 204" stroke="#6A4A2A" stroke-width="5" fill="none"/>'
              + "".join(f'<path d="M {x} {y} l 10 0" stroke="#8A7A50" stroke-width="3"/>' for x, y in ((214, 190), (300, 196), (226, 228), (290, 230))))
    ward = '<circle cx="262" cy="200" r="120" fill="url(#ward)"/>'
    return (ward + C.hero(G.kitchen_witch, {"arm": 20, "reach": 0.0, "lean": 4}, 112, 336, 1.05)
            + C.hero(G.stoker, {"arm": -40, "lean": -4}, 430, 340, 0.82, flip=True)
            + defs_of(P) + bundle + clock(318, 128, 30, 0.75) + C.streaks(150, 204, 190, 204, 2, WARD, 3))


def art_boil_over() -> str:
    jets = ""
    for k in range(9):
        a = math.radians(-160 + k * 17.5)
        x1, y1 = 256 + 200 * math.cos(a), 210 + 150 * math.sin(a)
        jets += (f'<path d="M 256 196 Q {f(256 + 120 * math.cos(a))} {f(150 + 90 * math.sin(a))} {f(x1)} {f(y1 + 40)}" '
                 f'stroke="{MILK}" stroke-width="{f(9 - abs(k - 4))}" fill="none" stroke-linecap="round" opacity="0.7"/>')
        jets += f'<circle cx="{f(x1)}" cy="{f(y1 + 44)}" r="{f(8 - abs(k - 4) * 0.8)}" fill="{MILK}"/>'
    pools = blob(96, 318, 62, 14, BUTTER, 3, 0.85) + blob(420, 322, 66, 14, BUTTER, 4, 0.85) + blob(256, 340, 90, 12, BUTTER, 5, 0.7)
    froth = "".join(C.puff(206 + k * 25, 190 - (k % 2) * 14, 20 + (k % 3) * 4, MILK, 0.85) for k in range(5))
    return (pools + C.cauldron(256, 330, 1.15) + froth + jets
            + C.spawn(66, 304, 0.8, -18) + C.spawn(452, 306, 0.8, 18)
            + C.spark(96, 230, 20, MILK) + C.spark(420, 232, 20, MILK) + '<circle cx="256" cy="220" r="170" fill="url(#hearth)"/>')


def bowl(x: float, y: float, s: float, P: G.Paint) -> str:
    b = (G.shape(P, "M -60 -20 Q -56 30 0 34 Q 56 30 60 -20 Z", "#9A5E36", 4)
         + '<ellipse cx="0" cy="-20" rx="60" ry="13" fill="#2B1A10" stroke="#5E3A20" stroke-width="4"/>'
         + f'<ellipse cx="0" cy="-20" rx="50" ry="8" fill="{MILK}" opacity="0.85"/>')
    return f'<g transform="translate({f(x)} {f(y)}) scale({f(s)})">{b}</g>'


def art_second_helping() -> str:
    P = G.Paint()
    ladle = (f'<path d="M 120 150 Q 210 70 300 96" stroke="#55595E" stroke-width="9" fill="none" stroke-linecap="round"/>'
             + G.shape(P, "M 92 146 A 28 22 0 0 0 148 150 Z", "#55595E", 4))
    arc = (f'<path d="M 130 140 Q 260 20 380 160" stroke="{BRASS_LIGHT}" stroke-width="5" fill="none" stroke-dasharray="4 10" '
           f'stroke-linecap="round" opacity="0.7"/>')
    return (defs_of(P) + bowl(130, 300, 0.85, P) + bowl(390, 296, 1.35, P) + arc + ladle
            + die(250, 84, 44, -18, 2) + die(380, 214, 70, 12, 3, glow=True)
            + C.spark(380, 214, 46, "#FFE7A8") + die(380, 214, 70, 12, 3))


def art_rennet() -> str:
    curds = ""
    for k, x in enumerate((110, 256, 402)):
        curds += blob(x, 300, 74, 26, CHEESE, 10 + k, 0.9)
        curds += "".join(f'<circle cx="{f(x - 40 + j * 22)}" cy="{f(296 + (j % 2) * 6)}" r="{f(4 + j % 3)}" fill="#C9A93C"/>' for j in range(4))
    spawns = C.spawn(110, 300, 0.85, -6) + C.spawn(256, 302, 0.95, 4) + C.spawn(402, 300, 0.85, 8)
    caps = ""
    for k, x in enumerate((110, 256, 402)):
        caps += blob(x, 284, 58, 22, CHEESE, 20 + k, 0.95)
        caps += f'<path d="M {f(x - 30)} 286 q 6 18 0 30 M {f(x + 20)} 288 q -5 14 0 24" stroke="#C9A93C" stroke-width="5" fill="none" stroke-linecap="round"/>'
    drop = (f'<path d="M 256 40 C 236 76 230 96 256 108 C 282 96 276 76 256 40 Z" fill="{CURD}" stroke="#6A5A20" stroke-width="4"/>'
            f'<path d="M 256 120 L 256 160" stroke="{CURD}" stroke-width="5" stroke-dasharray="6 8" stroke-linecap="round"/>')
    return spawns + caps + curds + drop + C.spark(110, 250, 16, CHEESE) + C.spark(402, 250, 16, CHEESE)


def art_bedtime_milk() -> str:
    P = G.Paint()
    moon = (f'<path d="M 420 40 A 44 44 0 1 0 452 118 A 34 34 0 1 1 420 40 Z" fill="{MILK}" opacity="0.9"/>'
            f'<circle cx="420" cy="80" r="70" fill="url(#glow)"/>')
    cup = (G.shape(P, "M 106 170 L 186 170 L 178 262 Q 146 274 114 262 Z", "#D8CDB4", 4)
           + f'<ellipse cx="146" cy="172" rx="40" ry="9" fill="{MILK}" stroke="#8A7A50" stroke-width="3"/>'
           + G.shape(P, "M 184 190 Q 214 196 206 226 Q 198 244 180 240", "#D8CDB4", 4))
    steam = "".join(f'<path d="M {f(130 + k * 16)} 160 q -12 -20 0 -40 q 12 -20 0 -40" stroke="{MILK}" stroke-width="5" fill="none" opacity="{f(0.55 - k * 0.1)}" stroke-linecap="round"/>' for k in range(3))
    sleeper = C.spawn(330, 312, 1.05, -24)
    cap = G.shape(P, "M 300 214 Q 330 180 372 196 Q 400 210 420 186 L 428 200 Q 404 230 360 220 Z", "#4A3A6B", 3) + C.puff(428, 196, 10, MILK, 1.0)
    bell = clock(250, 110, 28, 0.25)
    return (moon + defs_of(P) + cup + steam + sleeper + f'<g transform="translate(0 46)">{cap}</g>' + bell
            + zed(392, 170, 26) + zed(430, 134, 18, 0.7) + zed(456, 108, 12, 0.5))


def art_butter_churn() -> str:
    P = G.Paint()
    ring = ""
    for k in range(6):
        a = math.radians(k * 60 + 30)
        x, y = 256 + 170 * math.cos(a), 284 + 46 * math.sin(a)
        ring += blob(x, y, 44, 12, BUTTER, 30 + k, 0.85)
    churn = (G.shape(P, "M 206 130 L 306 130 L 322 300 L 190 300 Z", "#8A5A30", 4)
             + "".join(f'<path d="M {196 + i * 3} {170 + i * 60} L {316 - i * 3} {170 + i * 60}" stroke="{BRASS}" stroke-width="8"/>' for i in range(3))
             + "".join(f'<path d="M {x} 132 L {x + (x - 256) * 0.1} 298" stroke="#5E3A20" stroke-width="3" opacity="0.6"/>' for x in (226, 256, 286))
             + G.shape(P, "M 200 118 L 312 118 L 306 134 L 206 134 Z", "#6A4426", 3)
             + f'<path d="M 256 118 L 256 30" stroke="#6A4A2A" stroke-width="12" stroke-linecap="round"/>'
             + G.shape(P, "M 226 30 L 286 30 L 286 44 L 226 44 Z", "#6A4A2A", 3))
    thump = "".join(f'<path d="M {f(256 + r * 1.2 * math.cos(math.radians(a)))} {f(300 + r * 0.3 * math.sin(math.radians(a)))} l {f(10 * math.cos(math.radians(a)))} {f(3 * math.sin(math.radians(a)))}" stroke="{BONE}" stroke-width="4" opacity="0.5"/>'
                    for r in (110,) for a in range(0, 360, 30))
    skid = C.spawn(470, 300, 0.7, 30) + C.streaks(400, 300, 440, 300, 2, BUTTER, 3)
    return ring + thump + defs_of(P) + churn + skid + C.puff(256, 28, 14, BUTTER, 0.6) + '<circle cx="256" cy="200" r="160" fill="url(#hearth)"/>'


def art_souffle() -> str:
    P = G.Paint()
    shadow = (f'<ellipse cx="256" cy="300" rx="170" ry="40" fill="#05070B" opacity="0.45"/>'
              f'<ellipse cx="256" cy="300" rx="170" ry="40" fill="none" stroke="{CHEESE}" stroke-width="4" stroke-dasharray="12 10" opacity="0.8"/>')
    dish = (G.shape(P, "M 186 150 L 326 150 L 318 196 L 194 196 Z", "#F0EBDD", 4)
            + "".join(f'<path d="M {196 + i * 14} 152 L {198 + i * 14} 194" stroke="#C9C0AA" stroke-width="3"/>' for i in range(9))
            + G.shape(P, "M 180 152 Q 170 90 214 74 Q 230 36 272 44 Q 320 40 330 86 Q 350 112 332 152 Z", "#E8C068", 4)
            + '<path d="M 200 100 Q 230 84 262 90 M 280 70 Q 304 72 316 92" stroke="#B88A3A" stroke-width="4" fill="none"/>'
            + '<path d="M 212 76 Q 236 56 264 60" stroke="#FFF2C0" stroke-width="5" fill="none" opacity="0.7"/>')
    rise = "".join(C.puff(256 + 60 * math.cos(k), 214 + k * 12, 10 + k, MILK, 0.35) for k in range(4))
    return (shadow + C.spawn(176, 306, 0.8, -10) + C.spawn(336, 306, 0.8, 10) + rise + defs_of(P) + dish
            + C.streaks(256, 30, 256, 10, 1, BONE, 3) + '<path d="M 256 210 L 256 254 M 240 238 L 256 256 L 272 238" stroke="#FFE7A8" stroke-width="5" fill="none" stroke-linecap="round"/>')


# ------------------------------------------------------------------ Stoker

def art_hot_coal_in_the_pocket() -> str:
    rings = "".join(f'<circle cx="250" cy="236" r="{r}" fill="none" stroke="{c}" stroke-width="{w}" opacity="{op}"/>'
                    for r, w, c, op in ((70, 14, EMBER, 0.55), (130, 10, STEAM, 0.4), (190, 6, STEAM, 0.25)))
    coal = (f'<circle cx="236" cy="236" r="60" fill="url(#ember)"/>'
            f'<path d="M 218 222 L 240 212 L 256 226 L 250 248 L 224 250 Z" fill="#FFD27A" stroke="#7A2A10" stroke-width="4"/>'
            f'<path d="M 226 232 L 244 224 L 248 240" stroke="{SLAG}" stroke-width="3" fill="none"/>')
    return (rings + C.hero(G.stoker, {"arm": 10, "lean": -2, "puff": 0.5}, 250, 336, 1.12) + coal
            + clock(356, 96, 32, 0.5) + C.spawn(70, 300, 0.75, -10) + C.spawn(446, 300, 0.75, 10)
            + "".join(f'<circle cx="{f(250 + 90 * math.cos(a))}" cy="{f(236 + 70 * math.sin(a))}" r="4" fill="{EMBER}"/>' for a in [i * 0.9 for i in range(7)]))


def art_shovel_a_clinker() -> str:
    trail = "".join(C.puff(150 + k * 34, 172 - k * 6, 8 + k * 2, STEAM, 0.18 + k * 0.05) for k in range(6))
    clinker = (f'<circle cx="370" cy="140" r="70" fill="url(#ember)"/>'
               f'<path d="M 340 120 L 372 104 L 402 120 L 404 152 L 376 170 L 344 160 Z" fill="#FFF4D8" stroke="{EMBER}" stroke-width="6" stroke-linejoin="round"/>'
               f'<path d="M 356 128 L 380 120 L 390 146 L 366 152 Z" fill="#FFFFFF"/>')
    enraged = (C.spawn(462, 306, 0.9, 12)
               + f'<path d="M 430 196 L 446 214 M 446 196 L 430 214 M 482 192 L 496 208" stroke="{HOSTILE}" stroke-width="6" stroke-linecap="round"/>'
               + f'<circle cx="462" cy="200" r="36" fill="none" stroke="{HOSTILE}" stroke-width="4" opacity="0.7"/>')
    return (C.hero(G.stoker, {"arm": -95, "reach": 1.0, "lean": 8, "puff": 0.2}, 140, 338, 1.05)
            + trail + clinker + enraged + C.streaks(250, 160, 320, 140, 3, EMBER, 3))


def art_shift_whistle() -> str:
    P = G.Paint()
    whistle = (G.shape(P, "M 196 140 L 320 140 Q 340 140 340 160 L 340 196 Q 340 214 320 214 L 196 214 Z", BRASS, 4)
               + G.shape(P, "M 170 152 L 198 152 L 198 202 L 170 202 Z", BRASS_DARK, 3)
               + G.shape(P, "M 236 120 L 264 120 L 264 142 L 236 142 Z", BRASS_DARK, 3)
               + f'<path d="M 214 160 L 316 160" stroke="{BRASS_LIGHT}" stroke-width="5" opacity="0.7"/>'
               + "".join(f'<rect x="{270 + i * 18}" y="186" width="10" height="16" rx="3" fill="#1A140C"/>' for i in range(3)))
    blast = "".join(C.puff(250 + k * 10, 108 - k * 22, 16 + k * 6, STEAM, 0.55 - k * 0.08) for k in range(5))
    arrows = (aim_arrow(70, 290, 120, 120, 214, 236) + aim_arrow(450, 290, 410, 100, 312, 236))
    return (C.spawn(70, 316, 0.8, -8) + C.spawn(450, 316, 0.8, 8) + arrows
            + C.hero(G.stoker, {"arm": 30, "lean": 0, "puff": 0.4}, 256, 350, 0.62) + blast + defs_of(P)
            + f'<g transform="translate(0 -40)">{whistle}</g>')


def art_tap_the_slag() -> str:
    P = G.Paint()
    crucible = (G.shape(P, "M 330 70 L 420 70 L 410 150 L 340 150 Z", "#3B3A3F", 4)
                + G.shape(P, "M 330 70 L 300 92 L 312 100 L 336 86 Z", "#3B3A3F", 3)
                + f'<ellipse cx="375" cy="72" rx="44" ry="10" fill="{SLAG}"/>')
    pour = f'<path d="M 266 96 Q 270 150 300 196" stroke="{SLAG}" stroke-width="14" fill="none" stroke-linecap="round"/>'
    line = ""
    for k in range(5):
        x = 300 - k * 56
        line += blob(x, 296 - k * 2, 36, 12, SLAG, 40 + k, 0.95) + blob(x, 294 - k * 2, 20, 6, "#FFD27A", 50 + k, 0.9)
    smoke = "".join(C.puff(300 - k * 56, 256 - (k % 2) * 10, 18, "#5A5A60", 0.35) for k in range(5))
    melt = blob(120, 300, 46, 10, BUTTER, 60, 0.4)
    return (melt + line + smoke + defs_of(P) + f'<g transform="translate(-40 0)">{crucible}</g>' + pour
            + C.spawn(150, 306, 0.8, -12) + C.spark(150, 260, 20, SLAG)
            + C.hero(G.stoker, {"arm": -20, "lean": -12, "bob": -26, "puff": 0.7}, 455, 300, 0.85)
            + C.streaks(400, 250, 470, 230, 2, BONE, 3))


def art_bleed_the_line() -> str:
    P = G.Paint()
    pipe = (G.shape(P, "M 0 100 L 230 100 L 230 140 L 0 140 Z", "#55595E", 4)
            + G.shape(P, "M 220 90 L 250 90 L 250 150 L 220 150 Z", "#3B3A3F", 3)
            + C.gear(150, 82, 30, 6, RUST, 0.25)
            + f'<circle cx="80" cy="76" r="26" fill="{BONE}" stroke="#2B2010" stroke-width="4"/>'
            + '<path d="M 80 76 L 64 66" stroke="#1A1A1C" stroke-width="4" stroke-linecap="round"/>'
            + f'<path d="M 58 92 A 26 26 0 0 1 102 92" stroke="{HOSTILE}" stroke-width="3" fill="none" opacity="0.6"/>')
    jet = "".join(C.puff(270 + k * 30, 120 + k * 10, 18 + k * 5, STEAM, 0.55 - k * 0.06) for k in range(6))
    shield = (G.shape(P, "M 400 150 L 470 170 L 470 230 C 470 270 436 298 400 312 C 364 298 330 270 330 230 L 330 170 Z", "#6D747B", 4)
              + G.shape(P, "M 400 176 L 444 190 L 444 230 C 444 258 422 276 400 288 Z", WARD, 3))
    return (defs_of(P) + '<circle cx="400" cy="230" r="130" fill="url(#ward)"/>' + pipe + jet
            + C.hero(G.kitchen_witch, {"arm": 10, "lean": 0}, 400, 340, 0.8) + shield
            + C.hero(G.stoker, {"arm": -60, "reach": 0.4, "lean": 4}, 120, 346, 0.95))


def art_coal_hook() -> str:
    links = "".join(f'<ellipse cx="{f(200 + k * 22)}" cy="{f(150 + 6 * math.sin(k))}" rx="12" ry="7" fill="none" stroke="#6D747B" stroke-width="5" '
                    f'transform="rotate({(k % 2) * 90} {f(200 + k * 22)} {f(150 + 6 * math.sin(k))})"/>' for k in range(9))
    hook = (f'<path d="M 400 150 L 412 150 Q 446 150 446 186 Q 446 214 418 214 Q 400 214 396 198" stroke="{RUST}" stroke-width="12" fill="none" stroke-linecap="round"/>'
            f'<path d="M 396 198 L 388 186" stroke="{RUST}" stroke-width="10" stroke-linecap="round"/>')
    drag = "".join(C.puff(470 + k * 16, 304 - k * 4, 12 - k * 2, "#8F897C", 0.45) for k in range(3))
    return (C.hero(G.stoker, {"arm": -70, "lean": -12, "puff": 0.3}, 130, 336, 1.05)
            + links + C.spawn(420, 306, 0.95, -20) + hook + drag + C.streaks(320, 250, 380, 250, 3, BONE, 3)
            + '<path d="M 330 286 L 290 286 M 306 270 L 290 286 L 306 302" stroke="#FFE7A8" stroke-width="6" fill="none" stroke-linecap="round"/>')


def art_riddle_the_grate() -> str:
    grate = (f'<rect x="126" y="200" width="260" height="110" rx="12" fill="#2B2C31" stroke="#0E0F12" stroke-width="6"/>'
             f'<rect x="146" y="216" width="220" height="78" rx="6" fill="#140A06"/>'
             + "".join(f'<ellipse cx="{f(166 + (i * 31) % 190)}" cy="{f(276 - (i * 11) % 30)}" rx="16" ry="9" fill="{["#C4501E", "#7A2A10", EMBER][i % 3]}"/>' for i in range(10))
             + "".join(f'<rect x="{146 + k * 28}" y="216" width="7" height="78" fill="#3B3A3F" stroke="#0E0F12" stroke-width="2"/>' for k in range(1, 8)))
    poker = f'<path d="M 30 120 L 200 236" stroke="#3B3A3F" stroke-width="12" stroke-linecap="round"/><path d="M 22 112 L 44 108 L 40 132" stroke="#3B3A3F" stroke-width="10" fill="none"/>'
    shake = "".join(f'<path d="M {x} 196 q 6 -10 0 -20 q -6 -10 0 -20" stroke="{BONE}" stroke-width="4" fill="none" opacity="0.5"/>' for x in (130, 382))
    ash = "".join(C.puff(180 + (k * 47) % 170, 330 - (k % 3) * 8, 12 + k % 4 * 3, "#8F897C", 0.35) for k in range(8))
    dice = (die(212, 116, 50, -20, 0, "#9A9AA0") + C.spark(300, 96, 30) + die(300, 96, 56, 15, 5, glow=True) + die(300, 96, 56, 15, 5)
            + die(388, 132, 48, 30, 4, glow=True) + die(388, 132, 48, 30, 4))
    return '<rect width="512" height="360" fill="#000" opacity="0.3"/>' + ash + grate + shake + poker + dice


# card id -> (painter, warm wash). Ids are the card names in snake case, as in data/cards.
CARDS = {
    "packed_lunch": (art_packed_lunch, 0.04), "boil_over": (art_boil_over, 0.05), "second_helping": (art_second_helping, 0.05),
    "rennet": (art_rennet, 0.03), "bedtime_milk": (art_bedtime_milk, 0.0), "butter_churn": (art_butter_churn, 0.04),
    "souffle": (art_souffle, 0.05),
    "hot_coal_in_the_pocket": (art_hot_coal_in_the_pocket, 0.06), "shovel_a_clinker": (art_shovel_a_clinker, 0.03),
    "shift_whistle": (art_shift_whistle, 0.0), "tap_the_slag": (art_tap_the_slag, 0.06), "bleed_the_line": (art_bleed_the_line, 0.0),
    "coal_hook": (art_coal_hook, 0.0), "riddle_the_grate": (art_riddle_the_grate, 0.04),
}


def card_art_svg(card: str, seed: int) -> str:
    """The deck card in gen_cards' scene wrapper (same defs, filters, backdrop and vignette)."""
    saved = dict(C.CARDS)
    C.CARDS[card] = CARDS[card]
    try:
        return C.card_art_svg(card, seed)
    finally:
        C.CARDS.clear()
        C.CARDS.update(saved)


def jobs() -> list[dict]:
    TMP.mkdir(parents=True, exist_ok=True)
    out = []
    for k, card in enumerate(CARDS):
        src = TMP / f"{card}.svg"
        src.write_text(card_art_svg(card, 120 + k))
        out.append({"in": str(src), "out": str(ROOT / (C.ART % card)), "w": AW, "h": AH})
    return out


# ------------------------------------------------------------------ key caps

KH = 72  # cap height at 2x (36 px at 1x)
# file name -> (label, width at 2x). Every key docs/ui names: the dice keys (Space, Q, W, E, R),
# hand slots 1 to 9, menu focus (arrows and WASD), Enter, Esc, Tab, Shift and F1.
KEYS: dict[str, tuple[str, int]] = {
    "space": ("Space", 232), "q": ("Q", 72), "w": ("W", 72), "e": ("E", 72), "r": ("R", 72),
    "a": ("A", 72), "s": ("S", 72), "d": ("D", 72),
    **{str(n): (str(n), 72) for n in range(1, 10)},
    "esc": ("Esc", 104), "tab": ("Tab", 104), "f1": ("F1", 88), "enter": ("Enter", 136), "shift": ("Shift", 136),
    "up": ("", 72), "down": ("", 72), "left": ("", 72), "right": ("", 72),
}
ARROW_TURN = {"up": 0, "right": 90, "down": 180, "left": 270}

_OUTLINER: list[Outliner] = []


def outliner() -> Outliner:
    if not _OUTLINER:
        _OUTLINER.append(Outliner(ROOT / "assets/fonts/atkinson_hyperlegible/AtkinsonHyperlegible-Bold.ttf"))
    return _OUTLINER[0]


def key_svg(name: str) -> str:
    label, w = KEYS[name]
    h = KH
    defs = (f'<linearGradient id="top" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#2E2724"/><stop offset="1" stop-color="#191412"/></linearGradient>'
            f'<linearGradient id="rim" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="{BRASS_LIGHT}"/>'
            f'<stop offset="0.5" stop-color="{BRASS}"/><stop offset="1" stop-color="{BRASS_DARK}"/></linearGradient>'
            f'<linearGradient id="skirt" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{IRON_LIGHT}"/><stop offset="1" stop-color="{IRON}"/></linearGradient>')
    b = [  # iron skirt (the key's depth), then the brass-rimmed top
        f'<rect x="3" y="9" width="{w - 6}" height="{h - 12}" rx="12" fill="url(#skirt)" stroke="{INK}" stroke-width="4"/>',
        f'<rect x="5" y="3" width="{w - 10}" height="{h - 16}" rx="11" fill="url(#rim)" stroke="{INK}" stroke-width="3"/>',
        f'<rect x="11" y="8" width="{w - 22}" height="{h - 27}" rx="8" fill="url(#top)" stroke="{BRASS_DEEP}" stroke-width="2"/>',
        f'<path d="M 17 11 L {w - 17} 11" stroke="{BRASS_LIGHT}" stroke-width="1.5" stroke-linecap="round" opacity="0.35"/>',
    ]
    cx, cy = w / 2, 8 + (h - 27) / 2
    if name in ARROW_TURN:
        d = "M 0 -13 L 12 1 L 5 1 L 5 13 L -5 13 L -5 1 L -12 1 Z"
        g = f'transform="translate({f(cx)} {f(cy)}) rotate({ARROW_TURN[name]})"'
        b.append(f'<path {g} d="{d}" fill="{BONE}" stroke="{INK}" stroke-width="1.5" stroke-linejoin="round"/>')
    else:
        cap = 24 if len(label) == 1 else 18  # cap height in px
        size = cap / 0.69
        d, adv = outliner().word(label, 0, 0, size)
        b.append(f'<g transform="translate({f(cx - adv / 2)},{f(cy + cap / 2)})"><path d="{d}" fill="{BONE}" stroke="{INK}" stroke-width="0.8"/></g>')
    return svg_doc(w, h, "".join(b), defs)


# ------------------------------------------------------------------ play effects

VFX_DIR = "assets/vfx/cards/%s.tscn"
SFX_LIMIT = 0.6  # seconds

# The 20 cards of both decks, in page order.
DECK_KITCHEN_WITCH = ["simmer", "ladle_lob", "three_course_supper", "packed_lunch", "boil_over", "second_helping",
                      "rennet", "bedtime_milk", "butter_churn", "souffle"]
DECK_STOKER = ["shovel", "blow_the_valve", "banked_coals", "hot_coal_in_the_pocket", "shovel_a_clinker", "shift_whistle",
               "tap_the_slag", "bleed_the_line", "coal_hook", "riddle_the_grate"]
WHITE = "#FFFFFF"
GREY_ASH = "#8F897C"
FERMENT = "#677327"


def fx(root: str, ring: tuple | None, layers: list[tuple]) -> str:
    """One scene: optional ring (texture, colour, length, s0, s1) and burst layers (name, texture, amount, life, vel, colours, kwargs)."""
    sc = Scene()
    for name, tex, amount, life, vel, colours, kw in layers:
        burst(sc, name, tex, amount, life, vel, colours, **kw)
    if ring:
        tex, colour, length, s0, s1 = ring
        ring_anim(sc, "play", tex, colour, length, s0, s1)
    return sc.text(root)


def play_scenes() -> dict[str, str]:
    up = {"direction": (0, -1)}
    return {
        # Kitchen Witch
        "simmer": fx("Simmer", ("hex_glow", "#F8D28A", 0.6, 0.4, 1.0), [
            ("Steam", "puff", 10, 0.9, (30, 70), [(0, MILK, 0.8), (1, STEAM, 0)], {"scale": (0.8, 1.4), "gravity": (0, -120), "spread": 30, "radius": 20, **up}),
            ("Bubbles", "dot_soft", 12, 0.6, (40, 90), [(0, CHEESE, 1), (1, FERMENT, 0)], {"scale": (0.3, 0.6), "gravity": (0, -60), "spread": 50, **up})]),
        "ladle_lob": fx("LadleLob", None, [
            ("Stew", "droplet", 14, 0.6, (220, 320), [(0, MILK, 1), (1, "#D8CDB4", 0)], {"scale": (0.5, 0.9), "gravity": (0, 600), "spread": 35, "direction": (1, -1), "align": True}),
            ("Fleck", "dot_soft", 8, 0.5, (120, 200), [(0, CHEESE, 1), (1, CHEESE, 0)], {"scale": (0.3, 0.5), "gravity": (0, 500), "spread": 45, "direction": (1, -1)})]),
        "three_course_supper": fx("ThreeCourseSupper", ("ring", "#F8D28A", 0.6, 0.2, 1.6), [
            ("Milk", "droplet", 10, 0.7, (160, 240), [(0, MILK, 1), (1, MILK, 0)], {"scale": (0.5, 0.8), "gravity": (0, 300), "align": True}),
            ("Cheese", "star4", 10, 0.7, (140, 220), [(0, CHEESE, 1), (1, CHEESE, 0)], {"scale": (0.4, 0.8), "angular": (-200, 200)}),
            ("Ferment", "puff", 6, 0.8, (40, 90), [(0, FERMENT, 0.8), (1, FERMENT, 0)], {"scale": (0.8, 1.3), "radius": 30})]),
        "packed_lunch": fx("PackedLunch", ("hex_glow", WARD, 0.5, 0.3, 0.8), [
            ("Crumbs", "dot_soft", 8, 0.5, (60, 120), [(0, "#C8B48A", 1), (1, "#C8B48A", 0)], {"scale": (0.3, 0.5), "gravity": (0, 200)}),
            ("Tie", "star4", 4, 0.5, (30, 60), [(0, BRASS_LIGHT, 1), (1, BRASS, 0)], {"scale": (0.5, 0.8), "angular": (-90, 90)})]),
        "boil_over": fx("BoilOver", ("ring", MILK, 0.5, 0.2, 1.4), [
            ("Spit", "droplet", 22, 0.7, (240, 360), [(0, MILK, 1), (1, STEAM, 0)], {"scale": (0.5, 1.0), "gravity": (0, 700), "spread": 75, "align": True, **up}),
            ("Butter", "dot_soft", 10, 0.6, (80, 150), [(0, BUTTER, 1), (1, BUTTER, 0)], {"scale": (0.5, 0.9), "gravity": (0, 300)})]),
        "second_helping": fx("SecondHelping", None, [
            ("Lift", "star4", 10, 0.6, (90, 160), [(0, WHITE, 1), (0.4, BRASS_LIGHT, 1), (1, BRASS, 0)], {"scale": (0.4, 0.9), "gravity": (0, -150), "spread": 25, **up}),
            ("Steam", "puff", 4, 0.6, (20, 50), [(0, MILK, 0.7), (1, MILK, 0)], {"scale": (0.6, 1.0), **up, "spread": 30})]),
        "rennet": fx("Rennet", ("hex_glow", CHEESE, 0.5, 0.6, 0.9), [
            ("Curds", "dot_soft", 16, 0.6, (60, 130), [(0, CHEESE, 1), (1, CURD, 0)], {"scale": (0.5, 1.0), "gravity": (0, 260), "damping": (60, 90)}),
            ("Drips", "droplet", 8, 0.5, (40, 80), [(0, CURD, 1), (1, CURD, 0)], {"scale": (0.4, 0.6), "gravity": (0, 400), "radius": 30, "direction": (0, 1), "spread": 20})]),
        "bedtime_milk": fx("BedtimeMilk", ("ring", MILK, 0.6, 0.6, 0.2), [
            ("Drowse", "puff", 6, 0.9, (20, 40), [(0, MILK, 0.8), (1, "#4A3A6B", 0)], {"scale": (0.6, 1.0), "gravity": (0, -40), **up, "spread": 40}),
            ("Stars", "star4", 6, 0.8, (30, 60), [(0, WHITE, 1), (1, MILK, 0)], {"scale": (0.3, 0.5), "radius": 24, "angular": (-40, 40)})]),
        "butter_churn": fx("ButterChurn", ("ring", BUTTER, 0.5, 0.3, 1.2), [
            ("Splat", "droplet", 16, 0.5, (160, 240), [(0, "#FFF1B0", 1), (1, BUTTER, 0)], {"scale": (0.5, 0.9), "gravity": (0, 500), "align": True}),
            ("Thump", "puff", 6, 0.5, (40, 80), [(0, "#C8B48A", 0.7), (1, GREY_ASH, 0)], {"scale": (0.7, 1.1), "radius": 20})]),
        "souffle": fx("Souffle", ("hex_glow", CHEESE, 0.6, 0.2, 1.0), [
            ("Rise", "puff", 10, 0.8, (80, 140), [(0, "#E8C068", 0.9), (1, MILK, 0)], {"scale": (0.7, 1.3), "gravity": (0, -100), "spread": 20, **up}),
            ("Crust", "dot_soft", 8, 0.6, (60, 110), [(0, "#B88A3A", 1), (1, "#B88A3A", 0)], {"scale": (0.3, 0.6), "gravity": (0, 200)})]),
        # Stoker
        "shovel": fx("Shovel", None, [
            ("Coals", "dot_soft", 12, 0.5, (240, 340), [(0, "#FFD27A", 1), (1, RUST, 0)], {"scale": (0.4, 0.7), "gravity": (0, 500), "spread": 30, "direction": (1, -0.4)}),
            ("Swing", "streak", 5, 0.25, (260, 340), [(0, BONE, 0.9), (1, BONE, 0)], {"scale": (0.7, 1.1), "align": True, "spread": 25, "direction": (1, 0), "shrink": False}),
            ("Steam", "puff", 4, 0.5, (40, 80), [(0, STEAM, 0.7), (1, STEAM, 0)], {"scale": (0.6, 1.0)})]),
        "blow_the_valve": fx("BlowTheValve", ("ring", STEAM, 0.5, 0.2, 2.0), [
            ("Vent", "puff", 24, 0.7, (200, 300), [(0, WHITE, 0.9), (1, STEAM, 0)], {"scale": (0.9, 1.6), "damping": (200, 280)}),
            ("Scald", "spark", 10, 0.4, (260, 360), [(0, WHITE, 1), (1, STEAM, 0)], {"scale": (0.4, 0.7), "align": True, "damping": (400, 500)})]),
        "banked_coals": fx("BankedCoals", ("hex_glow", EMBER, 0.6, 0.5, 1.0), [
            ("Embers", "dot_soft", 14, 0.8, (30, 80), [(0, "#FFD27A", 1), (0.5, EMBER, 1), (1, RUST, 0)], {"scale": (0.3, 0.6), "gravity": (0, -80), "radius": 30}),
            ("Rust", "star4", 6, 0.6, (40, 70), [(0, RUST, 1), (1, RUST, 0)], {"scale": (0.3, 0.6), "angular": (-90, 90)})]),
        "hot_coal_in_the_pocket": fx("HotCoalInThePocket", ("ring", EMBER, 0.4, 0.6, 0.2), [
            ("Glow", "dot_soft", 8, 0.6, (10, 30), [(0, "#FFD27A", 1), (1, EMBER, 0)], {"scale": (0.8, 1.2), "radius": 10}),
            ("Smoke", "puff", 4, 0.6, (20, 50), [(0, "#5A5A60", 0.6), (1, "#5A5A60", 0)], {"scale": (0.5, 0.9), **up, "spread": 30})]),
        "shovel_a_clinker": fx("ShovelAClinker", None, [
            ("Flare", "star4", 8, 0.4, (160, 240), [(0, WHITE, 1), (0.4, "#FFF4D8", 1), (1, EMBER, 0)], {"scale": (0.6, 1.0), "spread": 30, "direction": (1, -0.3), "damping": (200, 300)}),
            ("Sparks", "spark", 12, 0.4, (280, 380), [(0, "#FFD27A", 1), (1, SLAG, 0)], {"scale": (0.3, 0.6), "align": True, "spread": 40, "direction": (1, -0.3), "gravity": (0, 300)}),
            ("Rage", "dot_soft", 4, 0.4, (30, 60), [(0, HOSTILE, 0.8), (1, HOSTILE, 0)], {"scale": (0.6, 0.9)})]),
        "shift_whistle": fx("ShiftWhistle", ("ring", AIMED, 0.5, 1.4, 0.3), [
            ("Blast", "puff", 10, 0.6, (120, 200), [(0, WHITE, 0.9), (1, STEAM, 0)], {"scale": (0.6, 1.1), "spread": 25, **up, "damping": (150, 200)}),
            ("Shrill", "spark", 6, 0.3, (200, 280), [(0, BRASS_LIGHT, 1), (1, BRASS, 0)], {"scale": (0.3, 0.5), "align": True, "spread": 30, **up})]),
        "tap_the_slag": fx("TapTheSlag", None, [
            ("Slag", "droplet", 16, 0.6, (160, 260), [(0, "#FFD27A", 1), (0.5, SLAG, 1), (1, RUST, 0)], {"scale": (0.5, 0.9), "gravity": (0, 600), "spread": 25, "direction": (1, -0.2), "align": True}),
            ("Fume", "puff", 6, 0.6, (30, 70), [(0, "#5A5A60", 0.7), (1, "#5A5A60", 0)], {"scale": (0.7, 1.1), "gravity": (0, -80)})]),
        "bleed_the_line": fx("BleedTheLine", ("hex_glow", WARD, 0.5, 0.3, 0.9), [
            ("Bleed", "puff", 12, 0.6, (140, 220), [(0, WHITE, 0.9), (1, STEAM, 0)], {"scale": (0.6, 1.0), "spread": 20, "direction": (1, 0), "damping": (200, 260)}),
            ("Plate", "star4", 6, 0.5, (40, 80), [(0, WHITE, 1), (1, WARD, 0)], {"scale": (0.4, 0.7), "radius": 24})]),
        "coal_hook": fx("CoalHook", None, [
            ("Chain", "streak", 6, 0.3, (300, 380), [(0, "#9EA6AD", 0.9), (1, "#6D747B", 0)], {"scale": (0.7, 1.1), "align": True, "spread": 8, "direction": (1, 0), "shrink": False}),
            ("Rust", "dot_soft", 8, 0.4, (80, 140), [(0, RUST, 1), (1, RUST, 0)], {"scale": (0.3, 0.5), "gravity": (0, 300)})]),
        "riddle_the_grate": fx("RiddleTheGrate", None, [
            ("Ash", "puff", 12, 0.8, (40, 90), [(0, GREY_ASH, 0.8), (1, "#5A5A60", 0)], {"scale": (0.6, 1.1), "gravity": (0, -40), "radius": 20}),
            ("Cinders", "dot_soft", 10, 0.5, (120, 200), [(0, EMBER, 1), (1, RUST, 0)], {"scale": (0.3, 0.5), "gravity": (0, 400), **up, "spread": 60})]),
    }


def play_sounds() -> dict[str, np.ndarray]:
    """Short play sounds, at most SFX_LIMIT seconds, built from gen_sfx's oscillators."""
    t_, env, noise, lp, bell, sweep, thud, mix = S.t_, S.env, S.noise, S.lowpass, S.bell, S.sweep, S.thud, S.mixdown
    SR = S.SR

    def hiss(d: float, a: float = 0.35) -> np.ndarray:
        return lp(noise(d), a)

    def arch(d: float) -> np.ndarray:
        return np.sin(np.linspace(0, np.pi, int(SR * d)))

    def bubbles(d: float, n: int, f0: float) -> np.ndarray:
        return mix(d, [(sweep(f0 * (1 + 0.15 * k), f0 * 2.2, 0.05) * env(0.05, 0.002, 40), k * d / (n + 1), 0.5) for k in range(n)])

    out: dict[str, np.ndarray] = {}
    # Kitchen Witch: copper, ladles, wet splats, soft milk
    out["simmer"] = mix(0.55, [(bubbles(0.5, 6, 300), 0, 0.7), (hiss(0.5, 0.15) * arch(0.5), 0, 0.4), (bell(784, 0.4, 9), 0, 0.3)])
    out["ladle_lob"] = mix(0.5, [(sweep(500, 200, 0.18) * env(0.18, 0.01, 10), 0, 0.5), (hiss(0.1, 0.4) * env(0.1, 0.002, 40), 0.22, 1.0), (thud(180, 0.15, 25), 0.22, 0.5)])
    out["three_course_supper"] = mix(0.6, [(bell(523, 0.55, 6), 0, 0.5), (bell(659, 0.5, 6), 0.08, 0.45), (bell(784, 0.45, 6), 0.16, 0.45), (bubbles(0.4, 4, 260), 0.1, 0.4)])
    out["packed_lunch"] = mix(0.45, [(hiss(0.12, 0.6) * env(0.12, 0.01, 18), 0, 0.6), (bell(2200, 0.15, 30, ((1, 1), (2.4, .3))), 0.14, 0.4), (thud(220, 0.15, 30), 0.2, 0.5)])
    out["boil_over"] = mix(0.6, [(bubbles(0.35, 8, 220), 0, 0.8), (hiss(0.3, 0.5) * env(0.3, 0.005, 8), 0.25, 0.9)])
    out["second_helping"] = mix(0.5, [(sweep(400, 900, 0.25) * env(0.25, 0.01, 6), 0, 0.4), (bell(1319, 0.3, 12), 0.2, 0.5), (thud(200, 0.12, 30), 0.0, 0.4)])
    out["rennet"] = mix(0.5, [(lp(noise(0.3), 0.08) * arch(0.3), 0, 0.9), (thud(110, 0.25, 12), 0.15, 0.8)])
    out["bedtime_milk"] = mix(0.6, [(bell(659, 0.55, 5, ((1, 1), (2.0, .2))), 0, 0.5), (bell(494, 0.45, 5, ((1, 1), (2.0, .2))), 0.14, 0.45), (hiss(0.5, 0.05) * arch(0.5), 0, 0.3)])
    out["butter_churn"] = mix(0.55, [(thud(140, 0.15, 20), k * 0.16, 0.7) for k in range(3)] + [(lp(noise(0.06), 0.4) * env(0.06, 0.001, 50), k * 0.16 + 0.03, 0.5) for k in range(3)])
    out["souffle"] = mix(0.6, [(sweep(150, 520, 0.35) * env(0.35, 0.05, 3), 0, 0.5), (hiss(0.3, 0.1) * arch(0.3), 0.05, 0.4), (thud(90, 0.2, 18), 0.38, 0.9)])
    # Stoker: iron, coal, valves and steam
    out["shovel"] = mix(0.5, [(lp(noise(0.12), 0.5) * env(0.12, 0.005, 20), 0, 0.7), (thud(100, 0.2, 18), 0.1, 1.0), (bell(1200, 0.15, 30, ((1, 1), (2.7, .4))), 0.1, 0.3)])
    out["blow_the_valve"] = mix(0.6, [(thud(80, 0.2, 16), 0, 1.0), (hiss(0.55, 0.7) * env(0.55, 0.01, 4), 0.02, 0.9)])
    out["banked_coals"] = mix(0.55, [(lp(noise(0.5), 0.2) * (0.5 + 0.5 * (np.random.default_rng(7).random(int(SR * 0.5)) > 0.97)) * arch(0.5), 0, 0.8), (thud(70, 0.3, 8), 0, 0.6)])
    out["hot_coal_in_the_pocket"] = mix(0.5, [(lp(noise(0.4), 0.9) * env(0.4, 0.05, 5) * (np.random.default_rng(8).random(int(SR * 0.4)) > 0.9), 0, 0.9), (thud(160, 0.15, 25), 0, 0.5)])
    out["shovel_a_clinker"] = mix(0.55, [(lp(noise(0.1), 0.5) * env(0.1, 0.003, 25), 0, 0.7), (sweep(300, 140, 0.4) * env(0.4, 0.02, 4), 0.08, 0.4), (hiss(0.4, 0.8) * arch(0.4), 0.1, 0.4)])
    shrill = np.sin(2 * np.pi * 2093 * t_(0.35)) + 0.5 * np.sin(2 * np.pi * 2093 * 1.5 * t_(0.35))
    out["shift_whistle"] = mix(0.5, [(shrill * env(0.35, 0.02, 4), 0, 0.5), (hiss(0.35, 0.6) * env(0.35, 0.01, 5), 0, 0.5)])
    out["tap_the_slag"] = mix(0.6, [(bell(900, 0.12, 30, ((1, 1), (2.3, .5))), 0, 0.5), (lp(noise(0.45), 0.6) * arch(0.45), 0.08, 0.7), (thud(120, 0.15, 25), 0.4, 0.6)])
    out["bleed_the_line"] = mix(0.55, [(bell(700, 0.1, 40, ((1, 1), (1.8, .5))), 0, 0.4), (hiss(0.45, 0.55) * env(0.45, 0.02, 5), 0.06, 0.8), (bell(1568, 0.3, 10), 0.3, 0.3)])
    chain = mix(0.3, [(bell(2600 + 300 * (k % 2), 0.05, 60, ((1, 1), (2.2, .4))), k * 0.035, 0.5) for k in range(7)])
    out["coal_hook"] = mix(0.55, [(sweep(800, 300, 0.12) * env(0.12, 0.005, 15), 0, 0.4), (chain, 0.1, 0.8), (thud(140, 0.15, 25), 0.4, 0.7)])
    out["riddle_the_grate"] = mix(0.55, [(mix(0.4, [(bell(1100 + 200 * (k % 3), 0.06, 50, ((1, 1), (2.9, .3))), k * 0.06, 0.5) for k in range(6)]), 0, 0.7),
                                         (lp(noise(0.5), 0.15) * arch(0.5), 0, 0.5)])
    for k, v in out.items():
        assert len(v) <= int(SR * SFX_LIMIT), k
    return out


def write_play_effects() -> None:
    scenes = play_scenes()
    assert sorted(scenes) == sorted(DECK_KITCHEN_WITCH + DECK_STOKER)
    for card, text in scenes.items():
        write(VFX_DIR % card, text)
    (ROOT / "assets/sfx/cards").mkdir(parents=True, exist_ok=True)
    for card, buf in play_sounds().items():
        S.save(f"cards/{card}", buf)


if __name__ == "__main__":
    import sys
    only_fx = "--fx-only" in sys.argv[1:]
    if not only_fx:
        for name in KEYS:
            write(KEYS_DIR % name, key_svg(name))
        j = jobs()
        (TMP / "jobs.json").write_text(json.dumps(j))
    write_play_effects()
    print(f"{len(KEYS)} key caps, {len(DECK_KITCHEN_WITCH) + len(DECK_STOKER)} play effects written"
          + ("" if only_fx else f"; {len(j)} card art jobs written to {TMP / 'jobs.json'}"))
