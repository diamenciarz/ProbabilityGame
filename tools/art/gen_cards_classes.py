"""Card art for the class cards that gen_cards.py and gen_cards_decks.py do not paint.

Run: python3 tools/art/gen_cards_classes.py && node tools/art/render_batch.js /tmp/bb_cards_classes/jobs.json
     python3 tools/art/gen_cards_classes.py --only toll,bowl   (redo just those cards)
     python3 tools/art/gen_cards_classes.py --sheet           (also write the contact sheet jobs)

- Card art: res://assets/ui/hud/cards/art/<card id>.png, 512 x 360, for every
  card in data/cards/ that had no art: the Lamplighter, Affineur, Lockkeeper,
  Bellringer, Scrap Shepherd, Underwriter, Notary of the Deep and Half-Drowned
  cards, plus Flash Powder and Second Wind. Same look as gen_cards.py: the
  fight sprites' draw functions in held poses, the same paint filter, Lamp rim,
  canal-night backdrop and vignette (the scene wrapper is gen_cards.card_art_svg
  itself, reached the same way gen_cards_decks.py reaches it).
- Each picture shows what the card does with the class's own prop or summon,
  in big shapes that read at HUD size (128 x 90 at 1x) and in greyscale. No text.
- Contact sheet: docs/art/mockups/card_art_classes.png (every card in this batch
  in its class frame), written with --sheet.
"""
from __future__ import annotations

import base64
import json
import math
import sys
from pathlib import Path

import gen_cards as C
import gen_cards_decks as D
import gen_sprites as G
import gen_symbol_faces as SF
from svgkit import BONE, BRASS, BRASS_LIGHT, INK, ROOT, f

TMP = Path("/tmp/bb_cards_classes")
AW, AH = C.AW, C.AH
SHEET = "docs/art/mockups/card_art_classes.png"

# Element and signal colours (docs/rules/elements.md, guide section 3).
GAS = "#F7C65A"        # Gaslight / Exposed
BRINE = "#3D8C8A"      # canal water
BRINE_LIGHT = "#7FC8C0"
SALT = "#E9EEF0"
INK_BLUE = "#1C2250"   # Ink / Blotted
INK_SHEEN = "#4E5BA8"
RUST = D.RUST
CHEESE = D.CHEESE
CURD = D.CURD
WARD = D.WARD
EMBER = D.EMBER
AIMED = D.AIMED
FERMENT = "#677327"
SPORE = "#B7C24A"
MILK = D.MILK
COIN = "#D8C27A"
PARCH = "#E9DDB8"
BELL = "#B98A3E"
SICK = "#59622A"


def P_defs(P: G.Paint) -> str:
    return f'<defs>{"".join(P.defs.values())}</defs>'


def summon(draw, x: float, y: float, s: float = 1.0, q: dict | None = None, flip: bool = False) -> str:
    return C.hero(draw, q or {}, x, y, s, flip)


def ring(cx: float, cy: float, rx: float, ry: float, col: str, w: float, op: float) -> str:
    return (f'<ellipse cx="{f(cx)}" cy="{f(cy)}" rx="{f(rx)}" ry="{f(ry)}" fill="none" stroke="{col}" '
            f'stroke-width="{f(w)}" opacity="{f(op)}"/>')


def halo(cx: float, cy: float, r: float, col: str, op: float = 0.35) -> str:
    """A soft disc of colour (Exposed glow, Ward shimmer) without a gradient id."""
    return "".join(f'<circle cx="{f(cx)}" cy="{f(cy)}" r="{f(r * k)}" fill="{col}" opacity="{f(op * (1.15 - k))}"/>'
                   for k in (1.0, 0.75, 0.5))


def hexo(cx: float, cy: float, r: float, col: str, w: float = 3, op: float = 0.6, fill: str = "none") -> str:
    """A flattened pointy-top hex on the cobbles."""
    pts = " L ".join(f"{f(cx + r * math.cos(math.radians(30 + 60 * i)))} {f(cy + 0.42 * r * math.sin(math.radians(30 + 60 * i)))}"
                     for i in range(6))
    return f'<path d="M {pts} Z" fill="{fill}" stroke="{col}" stroke-width="{f(w)}" opacity="{f(op)}"/>'


def flame(x: float, y: float, s: float, col: str = EMBER, core: str = "#FFE7A8") -> str:
    return (f'<g transform="translate({f(x)} {f(y)}) scale({f(s)})">'
            f'<path d="M 0 0 C -16 -6 -14 -26 -2 -44 C 0 -30 10 -30 8 -42 C 20 -26 18 -6 0 0 Z" fill="{col}"/>'
            f'<path d="M 0 -2 C -7 -6 -6 -16 0 -24 C 3 -16 8 -12 0 -2 Z" fill="{core}"/></g>')


def bell_shape(x: float, y: float, s: float, P: G.Paint, col: str = BELL, tilt: float = 0.0) -> str:
    body = (G.shape(P, "M 0 -60 C 24 -60 30 -40 30 -18 C 30 -4 36 4 44 10 L -44 10 C -36 4 -30 -4 -30 -18 C -30 -40 -24 -60 0 -60 Z", col, 4)
            + '<path d="M -40 2 L 40 2" stroke="#5E3F1A" stroke-width="4"/>'
            + G.circ(P, 0, 20, 9, "#5E3F1A", 3)
            + '<path d="M -14 -52 Q -22 -34 -22 -12" stroke="#F3D9A0" stroke-width="5" fill="none" opacity="0.6"/>')
    return f'<g transform="translate({f(x)} {f(y)}) rotate({f(tilt)}) scale({f(s)})">{body}</g>'


def coin(x: float, y: float, rx: float, ry: float, col: str = COIN, mark: str = "star", rot: float = 0) -> str:
    edge = "#6E5A22"
    m = ""
    if mark == "star":
        pts = " L ".join(f"{f((0.55 if i % 2 else 1.0) * 0.55 * rx * math.cos(math.radians(-90 + 36 * i)))} "
                         f"{f((0.55 if i % 2 else 1.0) * 0.55 * ry * math.sin(math.radians(-90 + 36 * i)))}" for i in range(10))
        m = f'<path d="M {pts} Z" fill="{edge}" opacity="0.8"/>'
    elif mark == "crack":
        m = (f'<path d="M {f(-0.2 * rx)} {f(-0.75 * ry)} L {f(0.1 * rx)} {f(-0.2 * ry)} L {f(-0.15 * rx)} {f(0.15 * ry)} L {f(0.2 * rx)} {f(0.75 * ry)}" '
             f'fill="none" stroke="#151210" stroke-width="7" stroke-linejoin="round"/>')
    return (f'<g transform="translate({f(x)} {f(y)}) rotate({f(rot)})">'
            f'<ellipse cx="0" cy="0" rx="{f(rx)}" ry="{f(ry)}" fill="{col}" stroke="{edge}" stroke-width="5"/>'
            f'<ellipse cx="0" cy="0" rx="{f(rx * 0.78)}" ry="{f(ry * 0.78)}" fill="none" stroke="{edge}" stroke-width="2.5"/>{m}</g>')


def ink_splat(x: float, y: float, r: float, seed: int, op: float = 0.9) -> str:
    rnd = __import__("random").Random(seed)
    out = D.blob(x, y, r, r * 0.8, INK_BLUE, seed, op, 11)
    for _ in range(6):
        a = rnd.uniform(0, 2 * math.pi)
        d = rnd.uniform(1.2, 1.8) * r
        out += f'<circle cx="{f(x + d * math.cos(a))}" cy="{f(y + d * 0.8 * math.sin(a))}" r="{f(rnd.uniform(3, 7))}" fill="{INK_BLUE}" opacity="{f(op)}"/>'
    return out + f'<path d="M {f(x - r * 0.5)} {f(y - r * 0.4)} q {f(r * 0.3)} {f(-r * 0.2)} {f(r * 0.6)} 0" stroke="{INK_SHEEN}" stroke-width="3" fill="none"/>'


def salt(x: float, y: float, n: int, spread: float, seed: int) -> str:
    rnd = __import__("random").Random(seed)
    return "".join(f'<rect x="{f(x + rnd.uniform(-spread, spread))}" y="{f(y + rnd.uniform(-spread, spread) * 0.6)}" width="5" height="5" '
                   f'transform="rotate(45 {f(x)} {f(y)})" fill="{SALT}" opacity="{f(rnd.uniform(0.5, 0.9))}"/>' for _ in range(n))


def water(y: float, amp: float, col: str = BRINE, op: float = 0.85, x0: float = -10, x1: float = AW + 10, phase: float = 0.0) -> str:
    d = f"M {f(x0)} {f(y)}"
    x = x0
    k = 0
    while x < x1:
        d += f" q 16 {f(-amp if k % 2 == 0 else amp)} 32 0"
        x += 32
        k += 1
    d += f" L {f(x1)} {AH + 10} L {f(x0)} {AH + 10} Z"
    crest = f'<path d="{d.split(" L ")[0]}" fill="none" stroke="{BRINE_LIGHT}" stroke-width="4" opacity="0.8"/>'
    return f'<path d="{d}" fill="{col}" opacity="{f(op)}"/>' + crest


def tentacle(segs, w0: float, w1: float, col: str = "#2E3A4A") -> str:
    P = G.Paint()
    body = G.tentacle(P, segs, w0, w1, col)
    return P_defs(P) + body


# ------------------------------------------------------------------ Lamplighter

def art_light_a_lamp() -> str:
    P = G.Paint()
    base = (hexo(330, 318, 70, GAS, 4, 0.7) + spark(330, 312, 40)
            + "".join(C.streaks(330 + 50 * math.cos(a), 312 + 18 * math.sin(a), 330 + 90 * math.cos(a), 312 + 34 * math.sin(a), 1, GAS, 5)
                      for a in (0.3, 2.8, 3.6, 5.9)))
    return (halo(330, 140, 120, GAS, 0.28) + base + summon(G.lamp, 330, 318, 1.25)
            + halo(450, 250, 60, GAS, 0.45) + C.spawn(450, 320, 0.9, 16)
            + C.hero(G.lamplighter, {"arm": -50, "reach": 0.7, "lean": 4}, 140, 335, 1.2) + P_defs(P))


def spark(x: float, y: float, r: float, col: str = "#FFE7A8") -> str:
    return C.spark(x, y, r, col)


def art_arc_the_wick() -> str:
    line = "".join(flame(150 + k * 56, 268 + (k % 2) * 4, 1.25 - 0.06 * k) for k in range(7))
    track = '<path d="M 130 268 L 510 268" stroke="#FFD27A" stroke-width="10" stroke-linecap="round" opacity="0.6"/>'
    hexes = "".join(hexo(150 + k * 70, 270, 34, GAS, 3, 0.45) for k in range(6))
    return (hexes + track + C.hero(G.lamplighter, {"arm": 80, "reach": 1.0, "lean": 8}, 90, 335, 1.15)
            + halo(330, 250, 50, GAS, 0.4) + C.spawn(330, 312, 0.8, 14) + halo(450, 250, 50, GAS, 0.4) + C.spawn(452, 312, 0.8, 10)
            + line + spark(330, 236, 26) + spark(452, 236, 22))


def art_pilot_flame() -> str:
    rings = ring(256, 300, 140, 40, GAS, 10, 0.35) + ring(256, 300, 230, 64, GAS, 8, 0.25)
    blue = flame(256, 150, 2.4, "#4C8FD8", "#D8ECFF")
    gauges = ""
    for x, y in ((70, 300), (440, 300)):
        gauges += C.puff(x - 10, y - 100, 18) + C.puff(x + 12, y - 120, 14, op=0.45)
        gauges += D.clock(x, y - 140, 20, 0.7, BRASS)
    return (rings + summon(G.lamp, 256, 318, 1.35) + halo(256, 120, 80, "#4C8FD8", 0.3) + blue
            + C.spawn(70, 320, 0.8, -12) + C.spawn(440, 320, 0.8, 12) + gauges)


# ------------------------------------------------------------------ Affineur

def art_roll_out_a_wheel() -> str:
    dust = "".join(C.puff(250 + 70 * math.cos(a), 318 + 14 * math.sin(a), 22, "#8F897C", 0.5) for a in (0.2, 2.9, 3.4, 6.0))
    return (C.hero(G.affineur, {"arm": 60, "reach": 0.8, "lean": 8}, 110, 335, 1.15)
            + dust + summon(G.cheese_wheel, 280, 326, 1.9) + C.streaks(150, 210, 210, 230, 3, CURD, 4)
            + spark(380, 250, 30) + C.spawn(440, 320, 0.85, 18))


def art_bowl() -> str:
    path = "".join(f'<ellipse cx="{f(110 + k * 34)}" cy="318" rx="14" ry="5" fill="#0A0E14" opacity="0.35"/>' for k in range(6))
    return (path + C.streaks(40, 260, 230, 262, 5, CURD, 5)
            + summon(G.cheese_wheel, 300, 330, 1.7, {"step": 1.0, "reach": 0.0, "wig": 2.0})
            + spark(385, 240, 52) + C.spawn(445, 320, 1.0, 26)
            + D.blob(400, 200, 16, 10, CURD, 3) + D.blob(470, 180, 12, 8, CURD, 4) + D.blob(360, 170, 9, 7, CURD, 5))


def art_aged_rind() -> str:
    shells = "".join(f'<path d="M {f(256 - r)} 330 A {f(r)} {f(r * 1.15)} 0 0 1 {f(256 + r)} 330" fill="none" '
                     f'stroke="{c}" stroke-width="{w}" opacity="{op}" stroke-linecap="round"/>'
                     for r, c, w, op in ((112, "#C9A93C", 22, 0.9), (142, "#A8892C", 16, 0.7), (168, "#7E6620", 12, 0.5)))
    flecks = "".join(f'<circle cx="{f(256 + 112 * math.cos(a))}" cy="{f(330 - 129 * math.sin(a))}" r="4" fill="#7E6620"/>'
                     for a in [0.3 + i * 0.4 for i in range(7)])
    return (C.hero(G.affineur, {"arm": 10}, 256, 330, 1.1) + shells + flecks + D.clock(430, 90, 30, 0.4))


# ------------------------------------------------------------------ Lockkeeper

def art_open_the_sluice() -> str:
    P = G.Paint()
    gate = (G.shape(P, "M 40 120 L 70 120 L 70 330 L 40 330 Z", "#3A3E44")
            + G.shape(P, "M 70 170 L 120 160 L 120 300 L 70 300 Z", RUST, 3)
            + C.gear(55, 108, 30, 8, BRASS))
    surge = ('<path d="M 100 330 Q 160 230 240 230 Q 330 230 420 200 Q 480 190 520 220 L 520 360 L 100 360 Z" fill="' + BRINE + '" opacity="0.85"/>'
             '<path d="M 120 300 Q 180 240 250 240 Q 330 240 420 210 Q 470 200 520 228" fill="none" stroke="' + BRINE_LIGHT + '" stroke-width="7"/>')
    curls = "".join(f'<path d="M {x} {y} q 14 -20 30 -4" stroke="{SALT}" stroke-width="5" fill="none"/>' for x, y in ((230, 236), (330, 226), (430, 200)))
    return (P_defs(P) + gate + surge + C.streaks(150, 270, 260, 262, 4, BRINE_LIGHT, 4)
            + C.spawn(330, 300, 0.8, 30) + C.spawn(450, 280, 0.75, 34) + curls + salt(330, 220, 10, 50, 1) + salt(450, 200, 8, 40, 2))


def art_high_water() -> str:
    P = G.Paint()
    step = G.shape(P, "M 40 250 L 200 250 L 200 360 L 40 360 Z", "#4A4E56", 3)
    return (P_defs(P) + step + C.hero(G.lockkeeper, {"arm": -60, "reach": 0.5}, 120, 262, 0.95)
            + halo(120, 170, 70, WARD, 0.3)
            + water(258, 10, BRINE, 0.9, 200) + water(288, 8, "#2E6E70", 0.6, 200)
            + C.spawn(360, 300, 0.85, -20) + water(300, 8, BRINE, 0.75, 200)
            + "".join(f'<path d="M {x} 300 l 0 -30" stroke="{BRINE_LIGHT}" stroke-width="4" stroke-linecap="round" opacity="0.7"/>' for x in (250, 300, 420, 470))
            + C.puff(430, 250, 10, SALT, 0.7) + C.puff(300, 245, 8, SALT, 0.7))


def art_rusted_lock_gate() -> str:
    flakes = "".join(f'<rect x="{f(330 + (k * 23) % 70)}" y="{f(140 + (k * 37) % 110)}" width="7" height="5" fill="{RUST}" '
                     f'transform="rotate({k * 33} {f(330 + (k * 23) % 70)} {f(140 + (k * 37) % 110)})"/>' for k in range(12))
    return (summon(G.rusted_lock_gate, 230, 330, 1.45) + C.streaks(470, 230, 510, 230, 3)
            + C.spawn(400, 318, 0.95, -28) + spark(340, 220, 40, "#FFB060") + flakes)


# ------------------------------------------------------------------ Bellringer

def art_toll() -> str:
    P = G.Paint()
    rings = "".join(ring(256, 130, r, r * 0.8, GAS if k % 2 else BONE, 14 - 3 * k, 0.55 - 0.12 * k) for k, r in enumerate((90, 140, 190, 240)))
    knells = "".join(bell_shape(x, y, 0.28, P, "#C9B07A") for x, y in ((70, 210), (450, 210)))
    return (rings + bell_shape(256, 150, 1.6, P, BELL, -12) + P_defs(P)
            + C.spawn(70, 330, 0.85, -22) + C.spawn(450, 330, 0.85, 22) + knells
            + spark(256, 190, 26))


def art_change_ringing() -> str:
    P = G.Paint()
    frame = '<path d="M 40 60 L 472 60" stroke="#3A2A18" stroke-width="14"/>'
    bells = "".join(bell_shape(90 + k * 110, 140, 0.8, P, BELL, (-1) ** k * 22) for k in range(4))
    ropes = "".join(f'<path d="M {90 + k * 110} 60 L {90 + k * 110} 88" stroke="#C9B07A" stroke-width="5"/>' for k in range(4))
    swirl = (f'<path d="M 140 260 A 120 60 0 1 1 372 270" fill="none" stroke="{GAS}" stroke-width="10" opacity="0.6"/>'
             f'<path d="M 372 270 l -26 -2 l 14 -22 Z" fill="{GAS}" opacity="0.8"/>')
    clocks = D.clock(170, 300, 30, 0.85) + D.clock(256, 300, 30, 0.55) + D.clock(342, 300, 30, 0.3)
    return P_defs(P) + frame + ropes + bells + swirl + clocks + C.streaks(400, 300, 470, 300, 3, GAS, 4)


def art_early_bell() -> str:
    P = G.Paint()
    face = (f'<circle cx="256" cy="120" r="78" fill="{PARCH}" stroke="{BRASS}" stroke-width="10"/>'
            + "".join(f'<path d="M {f(256 + 62 * math.cos(a))} {f(120 + 62 * math.sin(a))} L {f(256 + 72 * math.cos(a))} {f(120 + 72 * math.sin(a))}" stroke="{INK}" stroke-width="5"/>'
                      for a in [i * math.pi / 6 for i in range(12)])
            + f'<path d="M 256 120 L 256 62" stroke="{INK}" stroke-width="7" stroke-linecap="round"/>'
            + f'<path d="M 256 120 L 300 92" stroke="{INK}" stroke-width="5" stroke-linecap="round" opacity="0.35"/>'
            + f'<path d="M 256 120 L 312 120" stroke="{INK}" stroke-width="5" stroke-linecap="round" opacity="0.2"/>'
            + f'<path d="M 316 132 A 62 62 0 0 0 300 70" fill="none" stroke="{EMBER}" stroke-width="8"/>'
            + f'<path d="M 296 60 l 16 2 l -8 14 Z" fill="{EMBER}"/>')
    loud = "".join(ring(256, 290, r, r * 0.3, EMBER, 9, 0.5 - k * 0.12) for k, r in enumerate((110, 170, 230)))
    return (loud + face + bell_shape(256, 280, 0.9, P, BELL, 18) + P_defs(P)
            + summon(G.tin_lamb, 80, 330, 1.2) + halo(80, 280, 50, EMBER, 0.4)
            + summon(G.lamp, 440, 330, 0.9) + halo(440, 250, 50, EMBER, 0.4) + spark(256, 312, 22))


# ------------------------------------------------------------------ Scrap Shepherd

def art_whistle() -> str:
    lambs = "".join(summon(G.tin_lamb, x, y, 1.15, {"step": 1.0, "wig": x}) + C.streaks(x - 110, y - 40, x - 60, y - 40, 3, BONE, 3)
                    for x, y in ((250, 300), (330, 340), (220, 350)))
    return (C.hero(G.scrap_shepherd, {"arm": -40, "lean": -4}, 90, 330, 1.05)
            + "".join(f'<path d="M {120 + k * 26} {120 - k * 6} q 10 -10 20 0" stroke="{BONE}" stroke-width="4" fill="none" opacity="{0.8 - k * 0.2}"/>' for k in range(3))
            + lambs + spark(410, 270, 34) + C.spawn(460, 318, 0.85, 22))


def art_wind_a_lamb() -> str:
    P = G.Paint()
    key = (G.shape(P, "M 200 216 L 236 216 L 236 228 L 200 228 Z", BRASS, 3)
           + G.shape(P, "M 170 190 Q 150 222 170 254 Q 196 236 200 222 Q 196 208 170 190 Z", BRASS_LIGHT, 3))
    spin = (f'<path d="M 150 170 A 60 60 0 0 0 150 274" fill="none" stroke="{BONE}" stroke-width="6" opacity="0.6"/>'
            f'<path d="M 150 274 l -14 -16 l 20 -4 Z" fill="{BONE}" opacity="0.7"/>')
    return (summon(G.tin_lamb, 300, 320, 2.6) + P_defs(P) + key + spin
            + C.gear(420, 110, 30, 8, BRASS) + C.gear(470, 150, 18, 6, BRASS_LIGHT) + spark(200, 222, 20))


def art_flocking() -> str:
    lambs = ""
    for k, (x, y) in enumerate(((150, 300), (250, 290), (200, 345), (310, 340))):
        lambs += summon(G.tin_lamb, x, y, 1.2, {"reach": 0.6 if k == 3 else 0.0, "wig": k})
    link = ring(230, 310, 160, 64, WARD, 10, 0.4)
    bite = spark(410, 290, 28) + "".join(f'<rect x="{f(420 + k * 12)}" y="{f(250 - k * 9)}" width="8" height="6" fill="{RUST}"/>' for k in range(4))
    return link + halo(230, 300, 150, WARD, 0.18) + lambs + C.spawn(450, 330, 0.9, 16) + bite


# ------------------------------------------------------------------ Underwriter

def symdie(cx: float, cy: float, s: float, rot: float, face: dict[str, int], glow: bool = False) -> str:
    """A brass d6 showing a symbol face, drawn by gen_symbol_faces.face_svg (nested, so no external file)."""
    doc = SF.face_svg(face)
    doc = doc.replace('<svg xmlns="http://www.w3.org/2000/svg" width="160" height="160"',
                      f'<svg x="{f(-s / 2)}" y="{f(-s / 2)}" width="{f(s)}" height="{f(s)}"', 1)
    h = f'<circle cx="{f(cx)}" cy="{f(cy)}" r="{f(s * 0.95)}" fill="url(#ember)"/>' if glow else ""
    return h + f'<g transform="translate({f(cx)} {f(cy)}) rotate({f(rot)})">{doc}</g>'


def tray(x: float, y: float, w: float) -> str:
    P = G.Paint()
    body = G.shape(P, f"M {f(x - w / 2)} {f(y)} L {f(x + w / 2)} {f(y)} L {f(x + w / 2 - 20)} {f(y + 40)} L {f(x - w / 2 + 20)} {f(y + 40)} Z", "#5A3A26", 4)
    return P_defs(P) + body


def art_adjust_the_odds() -> str:
    flip = (f'<path d="M 190 130 A 70 70 0 0 1 330 130" fill="none" stroke="{COIN}" stroke-width="8" opacity="0.7"/>'
            f'<path d="M 330 130 l -2 -24 l 20 12 Z" fill="{COIN}"/>')
    return (tray(256, 270, 380) + symdie(150, 252, 80, -6, {"motion": 1}) + symdie(362, 252, 80, 8, {"ward": 1})
            + flip + symdie(256, 130, 110, 24, {"force": 2}, glow=True) + C.streaks(210, 200, 240, 170, 2, COIN, 4)
            + C.hero(G.underwriter, {"arm": 40}, 460, 360, 0.75))


def art_policy() -> str:
    P = G.Paint()
    shield = (G.shape(P, "M 60 70 L 190 70 L 190 120 Q 190 200 125 240 Q 60 200 60 120 Z", PARCH, 5)
              + "".join(f'<path d="M 80 {y} L 170 {y}" stroke="#8A7A50" stroke-width="5" opacity="0.6"/>' for y in (96, 116, 136))
              + G.circ(P, 125, 180, 24, "#9A2A20", 4) + f'<circle cx="125" cy="180" r="12" fill="none" stroke="#5E1410" stroke-width="4"/>')
    tether = f'<path d="M 190 150 Q 260 120 300 170" fill="none" stroke="{COIN}" stroke-width="6" stroke-dasharray="12 10"/>'
    return (halo(330, 220, 140, WARD, 0.3) + ring(330, 330, 90, 22, WARD, 8, 0.6) + C.hero(G.kitchen_witch, {"arm": 10}, 330, 335, 1.05)
            + P_defs(P) + shield + tether + spark(420, 200, 22, "#FFB060")
            + symdie(450, 110, 70, 12, {"force": 2}, glow=True) + symdie(200, 290, 56, -10, {"ward": 1}))


def art_double_or_nothing() -> str:
    arcs = (f'<path d="M 120 300 Q 256 -40 392 300" fill="none" stroke="{COIN}" stroke-width="6" stroke-dasharray="14 12" opacity="0.6"/>')
    return (arcs + halo(256, 120, 90, COIN, 0.35) + coin(256, 120, 70, 26, COIN, "star", -14)
            + coin(120, 290, 46, 46, COIN, "star") + halo(120, 290, 60, COIN, 0.3)
            + coin(392, 290, 46, 46, "#6A6058", "crack") + C.streaks(200, 160, 230, 140, 2, COIN, 4) + C.streaks(290, 90, 320, 80, 2, COIN, 4))


# ------------------------------------------------------------------ Notary of the Deep

def quill(x: float, y: float, s: float, rot: float) -> str:
    P = G.Paint()
    body = (G.shape(P, "M 0 0 C 30 -30 70 -90 120 -110 C 100 -70 60 -30 6 4 Z", "#E6E0D2", 3)
            + '<path d="M 0 0 L 100 -96" stroke="#8A8270" stroke-width="3"/>'
            + f'<path d="M 0 0 L -14 14" stroke="{INK_BLUE}" stroke-width="6" stroke-linecap="round"/>')
    return P_defs(P) + f'<g transform="translate({f(x)} {f(y)}) rotate({f(rot)}) scale({f(s)})">{body}</g>'


def art_amend_the_clause() -> str:
    old = (f'<path d="M 170 200 L 420 120" stroke="{AIMED}" stroke-width="8" stroke-dasharray="16 12" opacity="0.35"/>')
    turn = (f'<path d="M 330 150 A 170 170 0 0 1 350 262" fill="none" stroke="{INK_SHEEN}" stroke-width="9"/>'
            f'<path d="M 350 262 l -18 -12 l 22 -8 Z" fill="{INK_SHEEN}"/>')
    return (hexo(110, 330, 60, INK_SHEEN, 5, 0.7, INK_BLUE) + C.hero(G.drowned_citizen, {"reach": 0.8}, 110, 330, 0.95) + old
            + D.aim_arrow(170, 220, 290, 250, 400, 280) + turn
            + C.spawn(440, 330, 0.85, 14) + spark(420, 280, 34)
            + quill(360, 150, 0.9, -15))


def art_quill_flick() -> str:
    trail = "".join(f'<circle cx="{f(120 + k * 26)}" cy="{f(170 + 0.004 * (k * 26) ** 2)}" r="{f(4 + k * 0.4)}" fill="{INK_BLUE}" opacity="{f(0.3 + k * 0.05)}"/>' for k in range(10))
    return (C.hero(G.notary_of_the_deep, {"arm": 70, "reach": 1.0, "lean": 6}, 110, 335, 1.0)
            + trail + quill(400, 240, 0.5, 40) + ink_splat(420, 250, 32, 3) + C.spawn(430, 330, 0.95, 14))


def art_binding_contract() -> str:
    links = ""
    for k in range(9):
        x = 130 + k * 31
        y = 210 - 30 * math.sin(k / 8 * math.pi)
        links += f'<ellipse cx="{f(x)}" cy="{f(y)}" rx="16" ry="9" fill="none" stroke="{INK_SHEEN}" stroke-width="8" transform="rotate({(-1) ** k * 20} {f(x)} {f(y)})"/>'
    seal = G.Paint()
    s = G.circ(seal, 256, 182, 34, "#9A2A20", 4) + '<circle cx="256" cy="182" r="18" fill="none" stroke="#5E1410" stroke-width="5"/>'
    s = P_defs(seal) + s
    return (C.spawn(90, 320, 1.0, -8) + C.hero(G.brinebloat, {}, 430, 330, 1.2) + links + s
            + salt(90, 220, 8, 40, 5) + salt(430, 220, 8, 40, 6))


def art_countersigned() -> str:
    m1 = (hexo(140, 300, 60, AIMED, 6, 0.9, "#3A1A10") + f'<circle cx="140" cy="300" r="20" fill="{AIMED}"/>')
    m2 = (hexo(372, 300, 60, D.HOSTILE, 6, 0.9, "#3A1012") + f'<rect x="352" y="288" width="40" height="24" rx="6" fill="{D.HOSTILE}"/>')
    swap = (f'<path d="M 150 250 C 190 140 320 140 362 250" fill="none" stroke="{INK_SHEEN}" stroke-width="9"/>'
            f'<path d="M 362 250 l -24 -6 l 16 -18 Z" fill="{INK_SHEEN}"/>'
            f'<path d="M 362 340 C 320 360 190 360 150 340" fill="none" stroke="{INK_SHEEN}" stroke-width="9"/>'
            f'<path d="M 150 340 l 22 -10 l -2 22 Z" fill="{INK_SHEEN}"/>')
    return m1 + m2 + swap + quill(250, 170, 1.1, 0) + ink_splat(250, 176, 12, 9)


def art_subpoena() -> str:
    pull = (f'<path d="M 400 250 L 250 250" fill="none" stroke="{INK_SHEEN}" stroke-width="9" stroke-dasharray="26 14"/>'
            f'<path d="M 232 250 l 30 -18 l 0 36 Z" fill="{INK_SHEEN}"/>')
    return (C.hero(G.notary_of_the_deep, {}, 110, 335, 1.1) + C.spawn(410, 320, 1.0, 14) + pull
            + C.streaks(450, 240, 500, 240, 3, BONE, 3) + quill(250, 150, 1.0, 0) + ink_splat(250, 156, 12, 9))


def art_witness() -> str:
    return (halo(380, 200, 90, BRASS_LIGHT, 0.35) + C.hero(G.notary_of_the_deep, {}, 110, 335, 1.05)
            + C.hero(G.stoker, {"arm": 0}, 390, 335, 0.95) + D.clock(250, 120, 30, 0.5)
            + spark(380, 150, 40, "#FFF4D0") + quill(250, 200, 0.9, 0) + ink_splat(250, 206, 10, 9))


# ------------------------------------------------------------------ The Half-Drowned

def art_grasp_of_the_deep() -> str:
    segs = [((130, 190), (190, 120), (260, 150), (300, 200)), ((300, 200), (330, 240), (350, 260), (370, 262))]
    return (C.hero(G.the_half_drowned, {"arm": 70, "reach": 1.0}, 90, 335, 1.05)
            + tentacle(segs, 18, 6) + C.spawn(380, 320, 0.95, -20) + ink_splat(380, 260, 26, 4, 0.8)
            + C.streaks(440, 250, 500, 250, 3, BONE, 3) + spark(340, 250, 26))


def art_let_it_in() -> str:
    swirl = "".join(f'<path d="M {f(256 + r * math.cos(a))} {f(190 + r * 0.8 * math.sin(a))} A {r} {r * 0.8} 0 0 1 {f(256 + r * math.cos(a + 1.2))} {f(190 + r * 0.8 * math.sin(a + 1.2))}" '
                    f'fill="none" stroke="{BRINE_LIGHT}" stroke-width="7" opacity="0.6" stroke-linecap="round"/>'
                    for r, a in ((160, 0.2), (150, 2.3), (140, 4.4), (110, 1.0), (100, 3.4), (95, 5.4)))
    drops = "".join(f'<path d="M {f(256 + r * math.cos(a))} {f(190 + r * 0.8 * math.sin(a))} q -8 14 0 18 q 8 -4 0 -18 Z" fill="{BRINE_LIGHT}"/>'
                    for r, a in ((180, 0.9), (170, 2.6), (175, 3.9), (185, 5.6)))
    return (halo(256, 190, 150, SICK, 0.4) + swirl + drops + C.hero(G.the_half_drowned, {"arm": -30, "lean": -6}, 256, 335, 1.15)
            + water(320, 8, BRINE, 0.7))


def art_spore_bloom() -> str:
    def bloom(x: float, y: float, s: float) -> str:
        caps = "".join(f'<circle cx="{f(x + dx * s)}" cy="{f(y + dy * s)}" r="{f(r * s)}" fill="{SPORE}" stroke="{FERMENT}" stroke-width="3"/>'
                       f'<circle cx="{f(x + dx * s - 3)}" cy="{f(y + dy * s - 3)}" r="{f(r * s * 0.35)}" fill="#E8EFA0"/>'
                       for dx, dy, r in ((-18, -8, 12), (4, -20, 16), (22, -6, 11)))
        return halo(x, y - 10, 60 * s, SPORE, 0.4) + caps
    spores = "".join(f'<circle cx="{f(60 + (k * 67) % 400)}" cy="{f(60 + (k * 41) % 150)}" r="{f(3 + k % 4)}" fill="{SPORE}" opacity="0.7"/>' for k in range(18))
    return (spores + C.spawn(130, 320, 0.95, -10) + bloom(130, 230, 1.2) + C.spawn(380, 320, 0.95, 10) + bloom(380, 230, 1.2)
            + C.hero(G.drowned_citizen, {}, 256, 300, 0.7) + bloom(256, 170, 0.9)
            + ring(256, 300, 220, 50, SPORE, 6, 0.4))


# ------------------------------------------------------------------ cards outside the class decks

def art_flash_powder() -> str:
    rays = "".join(f'<path d="M 256 190 L {f(256 + 300 * math.cos(a - 0.05))} {f(190 + 300 * math.sin(a - 0.05))} L {f(256 + 300 * math.cos(a + 0.05))} {f(190 + 300 * math.sin(a + 0.05))} Z" fill="#FFF4D0" opacity="0.35"/>'
                   for a in [i * math.pi / 8 for i in range(16)])
    P = G.Paint()
    pouch = (G.shape(P, "M 236 300 Q 210 340 256 344 Q 302 340 276 300 Z", "#6A4A2A", 3)
             + '<path d="M 236 300 L 276 300" stroke="#C9B07A" stroke-width="5"/>')
    return (rays + halo(256, 190, 140, GAS, 0.5) + spark(256, 190, 80, "#FFF4D0")
            + C.spawn(80, 320, 0.85, -26) + C.spawn(432, 320, 0.85, 26) + halo(80, 260, 50, GAS, 0.4) + halo(432, 260, 50, GAS, 0.4)
            + P_defs(P) + pouch + C.puff(256, 280, 16, "#FFF4D0", 0.6))


def art_second_wind() -> str:
    gusts = "".join(f'<path d="M {f(60 + k * 20)} {f(110 + k * 50)} C 200 {f(60 + k * 50)} 300 {f(170 + k * 40)} {f(450 - k * 20)} {f(120 + k * 50)} q 30 -10 16 -34 q -16 -14 -30 4" '
                    f'fill="none" stroke="{MILK}" stroke-width="{8 - k * 2}" opacity="{0.6 - k * 0.12}" stroke-linecap="round"/>'
                    for k in range(3))
    heals = "".join(f'<path d="M {x} {y} l 0 -24 M {x - 12} {y - 12} l 24 0" stroke="#9FD89A" stroke-width="7" stroke-linecap="round"/>'
                    for x, y in ((150, 90), (380, 110), (420, 230)))
    return (halo(256, 220, 140, "#9FD89A", 0.2) + C.hero(G.stoker, {"arm": 0, "puff": 0.8, "bob": -6, "lean": -4}, 256, 335, 1.05)
            + gusts + heals + D.clock(70, 230, 26, 0.5))


CARDS = {
    "light_a_lamp": (art_light_a_lamp, 0.03), "arc_the_wick": (art_arc_the_wick, 0.04), "pilot_flame": (art_pilot_flame, 0.0),
    "roll_out_a_wheel": (art_roll_out_a_wheel, 0.03), "bowl": (art_bowl, 0.0), "aged_rind": (art_aged_rind, 0.04),
    "open_the_sluice": (art_open_the_sluice, 0.0), "high_water": (art_high_water, 0.0), "rusted_lock_gate": (art_rusted_lock_gate, 0.0),
    "toll": (art_toll, 0.03), "change_ringing": (art_change_ringing, 0.03), "early_bell": (art_early_bell, 0.04),
    "whistle": (art_whistle, 0.0), "wind_a_lamb": (art_wind_a_lamb, 0.03), "flocking": (art_flocking, 0.0),
    "adjust_the_odds": (art_adjust_the_odds, 0.03), "policy": (art_policy, 0.03), "double_or_nothing": (art_double_or_nothing, 0.04),
    "amend_the_clause": (art_amend_the_clause, 0.0), "quill_flick": (art_quill_flick, 0.0), "binding_contract": (art_binding_contract, 0.0),
    "countersigned": (art_countersigned, 0.0), "subpoena": (art_subpoena, 0.0), "witness": (art_witness, 0.0),
    "grasp_of_the_deep": (art_grasp_of_the_deep, 0.0), "let_it_in": (art_let_it_in, 0.0), "spore_bloom": (art_spore_bloom, 0.0),
    "flash_powder": (art_flash_powder, 0.05), "second_wind": (art_second_wind, 0.03),
}

# card id -> class frame for the contact sheet (no class: the Stoker frame, whose deck carries both).
CLASS_OF = {
    "light_a_lamp": "lamplighter", "arc_the_wick": "lamplighter", "pilot_flame": "lamplighter",
    "roll_out_a_wheel": "affineur", "bowl": "affineur", "aged_rind": "affineur",
    "open_the_sluice": "lockkeeper", "high_water": "lockkeeper", "rusted_lock_gate": "lockkeeper",
    "toll": "bellringer", "change_ringing": "bellringer", "early_bell": "bellringer",
    "whistle": "scrap_shepherd", "wind_a_lamb": "scrap_shepherd", "flocking": "scrap_shepherd",
    "adjust_the_odds": "underwriter", "policy": "underwriter", "double_or_nothing": "underwriter",
    "amend_the_clause": "notary_of_the_deep", "quill_flick": "notary_of_the_deep", "binding_contract": "notary_of_the_deep",
    "countersigned": "notary_of_the_deep", "subpoena": "notary_of_the_deep", "witness": "notary_of_the_deep",
    "grasp_of_the_deep": "the_half_drowned", "let_it_in": "the_half_drowned", "spore_bloom": "the_half_drowned",
    "flash_powder": "stoker", "second_wind": "stoker",
}


def card_art_svg(card: str, seed: int) -> str:
    """The card in gen_cards' scene wrapper (same defs, filters, backdrop and vignette)."""
    saved = dict(C.CARDS)
    C.CARDS[card] = CARDS[card]
    try:
        return C.card_art_svg(card, seed)
    finally:
        C.CARDS.clear()
        C.CARDS.update(saved)


def jobs(only: set[str] | None = None) -> list[dict]:
    TMP.mkdir(parents=True, exist_ok=True)
    out = []
    for k, card in enumerate(CARDS):
        if only and card not in only:
            continue
        src = TMP / f"{card}.svg"
        src.write_text(card_art_svg(card, 200 + k))
        out.append({"in": str(src), "out": str(ROOT / (C.ART % card)), "w": AW, "h": AH})
    return out


def sheet_job() -> dict:
    """Every card of the batch in its class frame, 7 columns, on a dark table colour, at 2x (frame pixels).
    Render the art first: the sheet embeds the PNGs."""
    cols, fw, fh, pad = 7, C.FW, C.FH, 16
    rows = math.ceil(len(CARDS) / cols)
    W, H = cols * (fw + pad) + pad, rows * (fh + pad) + pad
    ax, ay, aw, ah = C.FRAME_SLOTS["art"]
    body = [f'<rect width="{W}" height="{H}" fill="#1A1410"/>']
    for k, card in enumerate(CARDS):
        x, y = pad + (k % cols) * (fw + pad), pad + (k // cols) * (fh + pad)
        # Data URIs: an SVG drawn through <img> may not load other files.
        art = base64.b64encode((ROOT / (C.ART % card)).read_bytes()).decode()
        frame = base64.b64encode((ROOT / (C.FRAMES % CLASS_OF[card])).read_bytes()).decode()
        body.append(f'<image href="data:image/png;base64,{art}" x="{x + ax}" y="{y + ay}" width="{aw}" height="{ah}" preserveAspectRatio="xMidYMid slice"/>')
        body.append(f'<image href="data:image/svg+xml;base64,{frame}" x="{x}" y="{y}" width="{fw}" height="{fh}"/>')
    src = TMP / "sheet.svg"
    src.write_text(f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">{"".join(body)}</svg>')
    return {"in": str(src), "out": str(ROOT / SHEET), "w": W, "h": H}


if __name__ == "__main__":
    only = None
    for a in sys.argv[1:]:
        if a.startswith("--only"):
            only = set(sys.argv[sys.argv.index(a) + 1].split(",")) if a == "--only" else set(a.split("=", 1)[1].split(","))
    j = jobs(only)
    if "--sheet" in sys.argv:
        j = [sheet_job()]
    (TMP / "jobs.json").write_text(json.dumps(j))
    print(f"{len(j)} jobs written to {TMP / 'jobs.json'}")
