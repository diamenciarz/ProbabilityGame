"""Card art for the Kitchen Witch and Stoker deck cards that gen_cards.py does not paint.

Run: python3 tools/art/gen_cards_b.py && node tools/art/render_batch.js /tmp/bb_cards_b/jobs.json
     python3 tools/art/gen_cards_b.py --only rennet,coal_hook   (redo just those cards)
     python3 tools/art/gen_cards_b.py --sheet                   (then the contact sheet job, after the art is rendered)

- Card art: res://assets/ui/hud/cards/art/<card id>.png, 512 x 360, for the 14
  deck cards on docs/classes/kitchen-witch.md and docs/classes/stoker.md that
  gen_cards.py does not paint. Same look as gen_cards_classes.py, whose draw
  helpers it imports (halo, ring, hexo, flame, symdie, spark): the fight
  sprites' draw functions in held poses, symbol dice (no pips), the same paint
  filter, Lamp rim, canal-night backdrop and vignette (gen_cards.card_art_svg).
- Each picture shows what the card does, with the Kitchen Witch or the Stoker,
  in big shapes that read at HUD size (128 x 90 at 1x) and in greyscale. No text.
- Contact sheet: docs/art/mockups/card_art_b.png (the 14 cards in their class
  frames), written with --sheet.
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
from gen_cards_classes import AIMED, CHEESE, CURD, EMBER, MILK, PARCH, RUST, WARD, P_defs, flame, halo, hexo, ring, spark, symdie
from svgkit import BONE, BRASS, BRASS_LIGHT, ROOT, f

TMP = Path("/tmp/bb_cards_b")
AW, AH = C.AW, C.AH
SHEET = "docs/art/mockups/card_art_b.png"

BUTTER = D.BUTTER
SLAG = D.SLAG
STEAM = C.STEAM
HEAL = "#9FD89A"


# ------------------------------------------------------------------ Kitchen Witch deck


def heal_cross(x: float, y: float, s: float = 1.0, op: float = 1.0) -> str:
    return (f'<path d="M {f(x)} {f(y - 13 * s)} L {f(x)} {f(y + 13 * s)} M {f(x - 13 * s)} {f(y)} L {f(x + 13 * s)} {f(y)}" '
            f'stroke="{HEAL}" stroke-width="{f(7 * s)}" stroke-linecap="round" opacity="{f(op)}"/>')


def butter_pat(x: float, y: float, rx: float, seed: int, op: float = 0.95) -> str:
    """A buttered hex: a flat yellow puddle with a shine."""
    return (D.blob(x, y, rx, rx * 0.32, BUTTER, seed, op, 10)
            + f'<path d="M {f(x - rx * 0.5)} {f(y - rx * 0.08)} q {f(rx * 0.3)} {f(-rx * 0.12)} {f(rx * 0.6)} 0" stroke="#FFF4C0" stroke-width="3" fill="none" opacity="0.8"/>')


def curd(x: float, y: float, s: float, seed: int) -> str:
    """Curdled: a crust of cheese curd round a monster's feet."""
    return (D.blob(x, y, 44 * s, 14 * s, CURD, seed, 0.95, 12)
            + "".join(f'<circle cx="{f(x + dx * s)}" cy="{f(y + dy * s)}" r="{f(5 * s)}" fill="#C9AE4E"/>' for dx, dy in ((-24, -2), (-6, 4), (14, -3), (28, 2))))


def bundle(x: float, y: float, s: float) -> str:
    """Packed lunch: a pail wrapped in a knotted cloth."""
    P = G.Paint()
    b = (G.shape(P, "M -40 -30 L 40 -30 L 34 26 L -34 26 Z", "#8A6A3A", 4)
         + G.shape(P, "M -48 -34 Q 0 -60 48 -34 Q 30 -14 0 -18 Q -30 -14 -48 -34 Z", "#B9C7D6", 4)
         + '<path d="M -14 -50 q -18 -22 -2 -30 q 10 10 2 30 M 14 -50 q 18 -22 2 -30 q -10 10 -2 30" fill="#B9C7D6" stroke="#2B2010" stroke-width="3"/>'
         + "".join(f'<path d="M {k} -26 L {k} 22" stroke="#5E4628" stroke-width="2" opacity="0.6"/>' for k in (-20, 0, 20)))
    return P_defs(P) + f'<g transform="translate({f(x)} {f(y)}) scale({f(s)})">{b}</g>'


def art_packed_lunch() -> str:
    handoff = f'<path d="M 190 200 Q 256 120 330 190" fill="none" stroke="{BONE}" stroke-width="5" stroke-dasharray="12 10" opacity="0.55"/>'
    return (C.hero(G.kitchen_witch, {"arm": 40, "reach": 0.0, "lean": 6}, 120, 335, 1.1) + handoff
            + halo(400, 230, 110, HEAL, 0.22) + C.hero(G.stoker, {"arm": 4, "bob": -2}, 410, 335, 0.95)
            + bundle(300, 190, 1.0) + D.clock(300, 92, 28, 0.75)
            + heal_cross(470, 150, 1.0) + heal_cross(350, 120, 0.7, 0.8) + symdie(222, 118, 54, -10, {"ward": 1}))


def art_boil_over() -> str:
    jets = "".join(f'<path d="M 256 178 Q {f(256 + 120 * dx)} {f(60)} {f(256 + 200 * dx)} {f(290)}" fill="none" stroke="{MILK}" '
                   f'stroke-width="{w}" stroke-linecap="round" opacity="0.8"/>' for dx, w in ((-1, 12), (1, 12), (-0.55, 8), (0.55, 8)))
    drops = "".join(f'<circle cx="{f(256 + r * math.cos(a))}" cy="{f(120 + 0.5 * r * math.sin(a))}" r="{f(5 + k % 3 * 2)}" fill="{MILK}" opacity="0.85"/>'
                    for k, (r, a) in enumerate((140, a) for a in (3.6, 4.0, 4.7, 5.4, 5.8)))
    pats = butter_pat(70, 320, 56, 1) + butter_pat(446, 320, 56, 2) + butter_pat(180, 345, 40, 3) + butter_pat(336, 345, 40, 4)
    return (pats + C.cauldron(256, 300, 1.05) + jets + drops + C.puff(256, 150, 34, MILK, 0.5) + C.puff(230, 118, 22, MILK, 0.35)
            + C.spawn(70, 312, 0.85, -22) + C.spawn(446, 312, 0.85, 22) + spark(80, 236, 22, MILK) + spark(436, 236, 22, MILK)
            + D.clock(450, 70, 26, 0.33) + '<circle cx="256" cy="230" r="150" fill="url(#hearth)"/>')


def art_second_helping() -> str:
    P = G.Paint()
    bowl = (G.shape(P, "M 330 250 Q 330 300 390 304 Q 450 300 450 250 Z", "#9A5E36", 4)
            + '<ellipse cx="390" cy="250" rx="60" ry="12" fill="#2B1A10" stroke="#5E3A20" stroke-width="4"/>'
            + '<ellipse cx="390" cy="250" rx="50" ry="8" fill="#B8C07A"/>')
    arc = (f'<path d="M 190 150 Q 290 30 372 170" fill="none" stroke="{BRASS_LIGHT}" stroke-width="6" stroke-dasharray="12 10" opacity="0.7"/>'
           f'<path d="M 372 170 l -2 -26 l 20 14 Z" fill="{BRASS_LIGHT}"/>')
    return (C.hero(G.kitchen_witch, {"arm": 70, "reach": 0.0, "lean": 8}, 110, 335, 1.1) + arc
            + symdie(214, 110, 52, -14, {"force": 1}) + C.streaks(250, 90, 280, 70, 2, BRASS_LIGHT, 3)
            + halo(390, 190, 80, BRASS_LIGHT, 0.35) + P_defs(P) + bowl + symdie(390, 190, 92, 10, {"force": 2}, glow=True)
            + C.hero(G.stoker, {"arm": 0}, 470, 360, 0.6))


def art_rennet() -> str:
    P = G.Paint()
    bottle = (G.shape(P, "M -18 -60 L 18 -60 L 22 10 Q 22 26 0 26 Q -22 26 -22 10 Z", "#5E6E3A", 4)
              + G.shape(P, "M -8 -84 L 8 -84 L 8 -60 L -8 -60 Z", "#3A4424", 3)
              + f'<rect x="-14" y="-40" width="28" height="30" fill="{PARCH}" stroke="#2B2010" stroke-width="2"/>')
    pour = "".join(f'<circle cx="{f(300 + k * 8)}" cy="{f(110 + k * 22)}" r="{f(5 - k * 0.5)}" fill="{CURD}" opacity="0.9"/>' for k in range(6))
    tri = (hexo(256, 318, 70, CHEESE, 5, 0.75, "#F6E32922") + hexo(388, 318, 70, CHEESE, 5, 0.75, "#F6E32922")
           + hexo(322, 262, 70, CHEESE, 5, 0.75, "#F6E32922"))
    mons = (curd(256, 318, 0.9, 5) + C.spawn(256, 312, 0.8, -6) + curd(388, 318, 0.9, 6) + C.spawn(388, 312, 0.8, 8)
            + curd(322, 262, 0.8, 7) + C.spawn(322, 256, 0.7, 2))
    return (tri + mons + P_defs(P) + f'<g transform="translate(286 92) rotate(-130) scale(1.1)">{bottle}</g>' + pour
            + C.hero(G.kitchen_witch, {"arm": 80, "reach": 0.0, "lean": 6}, 90, 335, 1.05))


def mug(x: float, y: float, s: float) -> str:
    P = G.Paint()
    m = (G.shape(P, "M -34 -50 L 34 -50 L 30 30 Q 0 40 -30 30 Z", "#E3DCCB", 4)
         + '<path d="M 32 -30 q 34 0 30 26 q -4 22 -32 18" fill="none" stroke="#2B2010" stroke-width="12"/>'
         + '<path d="M 32 -30 q 34 0 30 26 q -4 22 -32 18" fill="none" stroke="#E3DCCB" stroke-width="7"/>'
         + f'<ellipse cx="0" cy="-48" rx="32" ry="8" fill="{MILK}" stroke="#2B2010" stroke-width="3"/>')
    steam = "".join(f'<path d="M {k} -62 q -10 -16 0 -30 q 10 -14 0 -28" fill="none" stroke="{MILK}" stroke-width="5" opacity="0.6" stroke-linecap="round"/>' for k in (-14, 0, 14))
    return P_defs(P) + f'<g transform="translate({f(x)} {f(y)}) scale({f(s)})">{m}{steam}</g>'


def art_bedtime_milk() -> str:
    arrow = D.aim_arrow(330, 290, 260, 250, 190, 300)
    return (halo(400, 260, 120, MILK, 0.2) + C.hero(G.kitchen_witch, {"arm": 20}, 110, 335, 1.05)
            + mug(210, 170, 1.1) + arrow + C.spawn(400, 315, 1.0, 26) + D.zed(430, 170, 26) + D.zed(462, 126, 18, 0.7)
            + D.zed(486, 96, 12, 0.5) + D.clock(330, 200, 30, 0.25) + C.streaks(250, 160, 330, 220, 2, MILK, 4))


def churn(x: float, y: float, s: float, lift: float = 0.0) -> str:
    P = G.Paint()
    c = (G.shape(P, "M -50 -150 L 50 -150 L 62 0 L -62 0 Z", "#8A6A3A", 4)
         + "".join(f'<path d="M {f(-50 - 12 * t)} {f(-150 + 150 * t)} L {f(50 + 12 * t)} {f(-150 + 150 * t)}" stroke="#55595E" stroke-width="7"/>' for t in (0.15, 0.85))
         + "".join(f'<path d="M {k} -146 L {f(k * 1.2)} -4" stroke="#5E4628" stroke-width="2.5" opacity="0.6"/>' for k in (-30, -10, 10, 30))
         + G.shape(P, "M -56 -160 L 56 -160 L 50 -146 L -50 -146 Z", "#6A4E2A", 3)
         + f'<path d="M 0 {f(-160 - lift)} L 0 {f(-240 - lift)}" stroke="#5E4628" stroke-width="10" stroke-linecap="round"/>'
         + f'<path d="M -26 {f(-240 - lift)} L 26 {f(-240 - lift)}" stroke="#5E4628" stroke-width="10" stroke-linecap="round"/>')
    return P_defs(P) + f'<g transform="translate({f(x)} {f(y)}) scale({f(s)})">{c}</g>'


def art_butter_churn() -> str:
    pats = "".join(butter_pat(256 + 170 * math.cos(a), 318 + 40 * math.sin(a), 46, k) for k, a in enumerate((0.0, 1.05, 2.1, 3.14, 4.2, 5.24)))
    thump = C.streaks(300, 160, 300, 120, 2, BONE, 4) + spark(420, 270, 28)
    return (ring(256, 318, 170, 40, BUTTER, 5, 0.35) + pats + churn(256, 318, 1.0, 18) + thump
            + C.spawn(440, 330, 0.85, 20) + C.hero(G.kitchen_witch, {"arm": 30}, 70, 345, 0.8)
            + D.clock(470, 70, 24, 0.66) + C.streaks(250, 70, 250, 40, 2, BONE, 3))


def souffle(x: float, y: float, s: float) -> str:
    P = G.Paint()
    d = (G.shape(P, "M -70 -10 L 70 -10 L 64 30 L -64 30 Z", "#E3DCCB", 4)
         + "".join(f'<path d="M {k} -8 L {k} 28" stroke="#B8AE98" stroke-width="3"/>' for k in range(-60, 61, 12))
         + G.shape(P, "M -74 -10 Q -90 -90 -30 -110 Q 0 -128 30 -110 Q 90 -90 74 -10 Z", "#E6C56A", 4)
         + '<path d="M -50 -60 Q 0 -90 50 -60" stroke="#B88E3A" stroke-width="5" fill="none" opacity="0.7"/>'
         + '<path d="M -30 -100 Q 0 -112 30 -100" stroke="#FFF4C0" stroke-width="5" fill="none" opacity="0.8"/>')
    return P_defs(P) + f'<g transform="translate({f(x)} {f(y)}) scale({f(s)})">{d}</g>'


def art_souffle() -> str:
    area = ring(300, 312, 160, 44, CHEESE, 6, 0.55) + hexo(300, 312, 70, CHEESE, 4, 0.5)
    back = C.streaks(70, 250, 20, 250, 3, BONE, 3) + f'<path d="M 92 300 L 44 300" stroke="{BONE}" stroke-width="6" opacity="0.5"/><path d="M 40 300 l 14 -10 l 0 20 Z" fill="{BONE}" opacity="0.5"/>'
    return (area + C.spawn(190, 318, 0.8, -10) + C.spawn(420, 318, 0.8, 12) + souffle(300, 190, 1.2)
            + halo(300, 120, 90, CHEESE, 0.25) + C.streaks(300, 60, 300, 30, 2, BONE, 3) + D.clock(440, 80, 28, 0.5)
            + C.hero(G.kitchen_witch, {"arm": -10, "lean": -10}, 90, 335, 1.0) + back)


# ------------------------------------------------------------------ Stoker deck

def coal(x: float, y: float, r: float) -> str:
    return (f'<circle cx="{f(x)}" cy="{f(y)}" r="{f(r * 2.2)}" fill="url(#ember)"/>'
            + D.blob(x, y, r, r * 0.85, "#FFB060", 11, 1.0, 9)
            + D.blob(x - r * 0.2, y - r * 0.2, r * 0.55, r * 0.45, "#FFF4D0", 12, 0.9, 7))


def art_hot_coal_in_the_pocket() -> str:
    rings = ring(256, 318, 150, 42, EMBER, 8, 0.55) + ring(256, 318, 200, 56, EMBER, 4, 0.3)
    flicks = "".join(flame(256 + 150 * math.cos(a), 318 + 42 * math.sin(a), 0.7) for a in (0.3, 1.2, 2.0, 2.9, 3.6, 5.8))
    return (rings + flicks + halo(256, 230, 130, EMBER, 0.25) + C.hero(G.stoker, {"arm": 10, "puff": 0.7, "bob": -2}, 256, 335, 1.05)
            + coal(236, 270, 14) + D.clock(256, 60, 28, 0.6) + C.spawn(70, 318, 0.85, -16) + C.spawn(446, 318, 0.85, 16)
            + C.puff(320, 80, 22, STEAM, 0.45) + C.puff(350, 56, 16, STEAM, 0.3))


def art_shovel_a_clinker() -> str:
    lane = "".join(hexo(200 + k * 64, 318, 34, EMBER, 3, 0.35 + 0.08 * k) for k in range(5))
    melted = "".join(D.blob(220 + k * 64, 330, 24, 7, "#C9A84A", 20 + k, 0.45, 8) for k in range(3))
    trail = "".join(C.puff(210 + k * 50, 300 - (k % 2) * 6, 14 + k * 2, STEAM, 0.5 - k * 0.07) for k in range(4))
    return (lane + melted + trail + C.hero(G.stoker, {"arm": -70, "reach": 1.0, "lean": 8, "puff": 0.4}, 110, 335, 1.1)
            + coal(400, 296, 22) + C.streaks(330, 296, 380, 296, 3, "#FFD27A", 4) + C.spawn(470, 318, 0.85, 18))


def art_shift_whistle() -> str:
    P = G.Paint()
    whistle = (G.shape(P, "M -14 -40 L 14 -40 L 14 10 L -14 10 Z", BRASS, 3) + G.shape(P, "M -20 10 L 20 10 L 20 18 L -20 18 Z", "#6E5A22", 3)
               + '<path d="M -6 -30 L 6 -30" stroke="#2B2010" stroke-width="4"/>')
    cord = '<path d="M 196 112 Q 176 150 186 196" fill="none" stroke="#C9B48A" stroke-width="5" stroke-linecap="round"/>'
    blast = "".join(C.puff(196 - 24 * k, 50 - 12 * k, 16 + 6 * k, STEAM, 0.6 - 0.1 * k) for k in range(4))
    arrows = D.aim_arrow(90, 300, 150, 200, 214, 250) + D.aim_arrow(440, 300, 380, 200, 316, 250)
    return (C.hero(G.stoker, {"arm": 20, "puff": 0.9, "lean": -2}, 266, 335, 1.05) + P_defs(P)
            + '<path d="M 196 112 L 222 128" stroke="#4A4F55" stroke-width="10"/>' + blast
            + f'<g transform="translate(196 104) scale(1.1)">{whistle}</g>' + cord + arrows
            + C.spawn(70, 318, 0.85, -18) + C.spawn(452, 318, 0.85, 18) + halo(266, 230, 100, AIMED, 0.15))


def art_tap_the_slag() -> str:
    hexes = "".join(hexo(250 + k * 80, 318, 40, SLAG, 4, 0.8, "#FF7A2A55") for k in range(3))
    flow = (f'<path d="M 190 250 Q 220 300 250 318 L 420 318" fill="none" stroke="{SLAG}" stroke-width="16" stroke-linecap="round" opacity="0.9"/>'
            f'<path d="M 200 258 Q 224 298 252 312 L 410 312" fill="none" stroke="#FFD27A" stroke-width="5" stroke-linecap="round" opacity="0.8"/>')
    P = G.Paint()
    tap = (G.shape(P, "M 160 150 L 230 150 L 230 230 L 160 230 Z", "#3A3E44", 4) + G.shape(P, "M 196 230 L 214 230 L 214 256 L 196 256 Z", RUST, 3)
           + '<circle cx="195" cy="190" r="20" fill="#140A06"/>' + '<circle cx="195" cy="190" r="12" fill="#FF7A2A"/>')
    back = C.streaks(70, 230, 30, 230, 3, BONE, 3)
    return (hexes + P_defs(P) + tap + flow + '<circle cx="330" cy="318" r="120" fill="url(#ember)"/>'
            + D.blob(330, 324, 40, 10, RUST, 31, 0.7) + C.spawn(330, 312, 0.85, 10) + spark(330, 250, 24, "#FFB060")
            + C.hero(G.stoker, {"arm": -40, "lean": -10}, 90, 335, 0.95) + back)


def art_bleed_the_line() -> str:
    P = G.Paint()
    pipe = (G.shape(P, "M 40 120 L 300 120 L 300 146 L 40 146 Z", "#55595E", 3)
            + G.shape(P, "M 284 120 L 310 120 L 310 200 L 284 200 Z", "#55595E", 3)
            + C.gear(297, 112, 22, 8, RUST) + G.circ(P, 150, 112, 18, "#E6E0D2", 3)
            + '<path d="M 150 112 L 160 100" stroke="#1A1A1C" stroke-width="3"/>')
    jet = "".join(C.puff(330 + 30 * k, 210 + 6 * k, 16 + 7 * k, STEAM, 0.6 - 0.08 * k) for k in range(5))
    shield = (G.shape(P, "M 360 200 L 410 200 L 410 236 Q 410 272 385 288 Q 360 272 360 236 Z", WARD, 5)
              + '<path d="M 373 212 L 373 258" stroke="#FFFFFF" stroke-width="5" opacity="0.6"/>')
    return (P_defs(P) + pipe + jet + halo(436, 250, 90, WARD, 0.35)
            + C.hero(G.kitchen_witch, {"arm": 0}, 450, 345, 0.85) + shield
            + C.hero(G.stoker, {"arm": -60, "puff": 0.2, "lean": 4}, 150, 335, 1.05))


def art_coal_hook() -> str:
    lane = "".join(hexo(200 + k * 70, 318, 36, RUST, 3, 0.4) for k in range(4))
    pole = (f'<path d="M 170 200 L 400 270" stroke="#3A3A40" stroke-width="9" stroke-linecap="round"/>'
            '<path d="M 400 270 q 26 10 20 34 q -6 18 -26 10" fill="none" stroke="#3A3A40" stroke-width="9" stroke-linecap="round"/>')
    back = '<path d="M 330 340 L 260 340" stroke="#E6E0D2" stroke-width="6" opacity="0.5"/><path d="M 252 340 l 14 -10 l 0 20 Z" fill="#E6E0D2" opacity="0.5"/>'
    return (lane + C.hero(G.stoker, {"arm": -110, "lean": -8}, 110, 335, 1.1) + pole + D.blob(410, 322, 36, 10, RUST, 41, 0.7)
            + C.spawn(410, 318, 0.9, -24) + C.streaks(450, 280, 500, 280, 3, BONE, 3) + back + spark(400, 290, 20, "#FFB060"))


def art_riddle_the_grate() -> str:
    P = G.Paint()
    grate = (G.shape(P, "M 140 190 L 380 190 L 380 330 L 140 330 Z", "#2B2C31", 5)
             + '<rect x="160" y="210" width="200" height="104" rx="8" fill="#140A06"/>'
             + "".join(f'<ellipse cx="{f(176 + (i * 31) % 170)}" cy="{f(290 - (i * 11) % 40)}" rx="{f(14 + (i * 5) % 8)}" ry="9" '
                       f'fill="{["#F0A050", "#C4501E", "#7A2A10", "#FFD27A"][i % 4]}"/>' for i in range(12))
             + "".join(f'<rect x="{160 + k * 25}" y="210" width="6" height="104" fill="#3B3A3F" stroke="#0E0F12" stroke-width="2"/>' for k in range(1, 8)))
    ash = "".join(f'<circle cx="{f(180 + (i * 37) % 170)}" cy="{f(340 + (i % 3) * 4)}" r="{f(3 + i % 3)}" fill="#8F897C" opacity="0.6"/>' for i in range(14))
    shake = C.streaks(130, 200, 110, 200, 3, BONE, 3) + C.streaks(390, 200, 410, 200, 3, BONE, 3)
    return (P_defs(P) + '<circle cx="260" cy="270" r="150" fill="url(#ember)"/>' + grate + ash + shake
            + symdie(200, 120, 64, -16, {}) + C.streaks(214, 160, 220, 186, 2, "#FFD27A", 3)
            + symdie(320, 96, 78, 14, {"force": 2}, glow=True) + C.streaks(312, 140, 300, 186, 2, "#FFD27A", 3)
            + C.hero(G.stoker, {"arm": -60, "reach": 0.0, "puff": 0.5}, 450, 345, 0.8) + D.clock(70, 80, 26, 0.3))


# card id -> (painter, warm wash), in page order.
CARDS = {
    "packed_lunch": (art_packed_lunch, 0.04), "boil_over": (art_boil_over, 0.05), "second_helping": (art_second_helping, 0.04),
    "rennet": (art_rennet, 0.03), "bedtime_milk": (art_bedtime_milk, 0.0), "butter_churn": (art_butter_churn, 0.04),
    "souffle": (art_souffle, 0.05),
    "hot_coal_in_the_pocket": (art_hot_coal_in_the_pocket, 0.06), "shovel_a_clinker": (art_shovel_a_clinker, 0.03),
    "shift_whistle": (art_shift_whistle, 0.0), "tap_the_slag": (art_tap_the_slag, 0.06), "bleed_the_line": (art_bleed_the_line, 0.0),
    "coal_hook": (art_coal_hook, 0.0), "riddle_the_grate": (art_riddle_the_grate, 0.04),
}

KITCHEN_WITCH = ("packed_lunch", "boil_over", "second_helping", "rennet", "bedtime_milk", "butter_churn", "souffle")
# card id -> class frame for the contact sheet.
CLASS_OF = {c: ("kitchen_witch" if c in KITCHEN_WITCH else "stoker") for c in CARDS}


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
    """The 14 cards in their class frames, 7 columns, on a dark table colour, at 2x (frame pixels).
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
