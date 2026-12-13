"""Card frames for all ten classes and card art for the Night 1 classes.

Run: python3 tools/art/gen_cards.py && node tools/art/render_batch.js /tmp/bb_cards/jobs.json

- Frames: res://assets/ui/hud/cards/frame_<class id>.svg, 300 x 420 (2x of
  the 150 x 210 card). Crisp SVG, no filters, no text: the class colour on
  dark leather in a brass border, the class motif on a medallion between the
  art window and the text box, and empty slots the HUD fills with labels:
  cost (top left), name (top), cooldown (top right), art window (a hole
  through the frame: draw the card art under it), category strip and rules text. The slot rectangles are FRAME_SLOTS below and
  AssetLookup.CARD_SLOTS; a test keeps them equal.
- Card art: res://assets/ui/hud/cards/art/<card id>.png, 512 x 360 (2x of
  the 256 x 180 art window). Painted like the class poses (PR 56): the fight
  sprites' draw functions in held poses under the same paint filter and Lamp
  rim, on a canal-night backdrop with a vignette.

Night 1 classes are the two starters, Stoker and Kitchen Witch
(docs/campaign/first-night.md). Their decks and keepsakes hold 13 distinct
cards; the 5 shared ones (Jab, Lunge, Brace, Heavy Swing, Construct) are
painted as objects and actions so they fit either class.
"""
from __future__ import annotations

import json
import math
from pathlib import Path

import gen_sprites as G
from svgkit import BONE, BRASS, BRASS_DARK, BRASS_DEEP, BRASS_LIGHT, INK, ROOT, f, svg_doc, write

TMP = Path("/tmp/bb_cards")
FW, FH = 300, 420
AW, AH = 512, 360
FRAMES = "assets/ui/hud/cards/frame_%s.svg"
ART = "assets/ui/hud/cards/art/%s.png"

# Slot rectangles in frame pixels (x, y, w, h). The HUD scales them with the frame.
FRAME_SLOTS = {
    "cost": (10, 10, 52, 52),
    "name": (66, 16, 168, 40),
    "cooldown": (238, 10, 52, 52),
    "art": (22, 66, 256, 180),
    "category": (62, 256, 216, 22),
    "text": (26, 284, 248, 120),
}

# class id: (body colour, accent colour) from docs/art/class-visuals.md palettes
CLASSES = {
    "kitchen_witch": ("#4C5427", "#B39A3A"),
    "lamplighter": ("#59636E", "#C98F3A"),
    "lockkeeper": ("#3F7D63", "#6A3520"),
    "notary_of_the_deep": ("#262B5E", "#4E8F79"),
    "bellringer": ("#2C3550", "#A87A3D"),
    "stoker": ("#6D747B", "#7A3A1E"),
    "affineur": ("#3E6E5C", "#C9A93C"),
    "scrap_shepherd": ("#8A4B2C", "#9EA6AD"),
    "underwriter": ("#1D2140", "#D8C27A"),
    "the_half_drowned": ("#2A2F5A", "#59622A"),
}

# Class motifs: the signature prop as a simple engraved mark in a 40 x 40 box.
MOTIFS = {
    "kitchen_witch": "M 6 30 Q 20 24 34 30 M 12 29 Q 16 14 24 6 Q 28 4 30 8 Q 24 12 24 18 Q 24 24 28 29 M 4 36 L 30 20 M 30 20 A 4 4 0 1 1 33 25",
    "lamplighter": "M 20 38 L 20 14 M 14 14 L 26 14 L 24 8 L 16 8 Z M 20 2 C 24 6 24 8 20 9 C 16 8 16 6 20 2 Z",
    "lockkeeper": "M 8 34 L 8 10 L 30 10 M 30 10 L 30 18 M 4 34 L 12 34 M 20 22 A 6 6 0 1 0 20.01 22 Z",
    "notary_of_the_deep": "M 34 4 C 22 6 12 16 10 30 L 7 37 L 13 32 C 26 30 33 18 34 4 Z M 10 30 L 22 16",
    "bellringer": "M 20 6 C 27 6 29 12 29 19 C 29 25 31 28 35 31 L 5 31 C 9 28 11 25 11 19 C 11 12 13 6 20 6 Z M 17 35 A 3 3 0 0 0 23 35 M 4 4 L 36 4",
    "stoker": "M 8 4 L 8 30 M 2 30 L 14 30 L 16 38 L 0 38 Z M 26 6 L 34 6 L 34 26 L 26 26 Z M 24 4 L 36 4",
    "affineur": "M 20 6 A 14 14 0 1 0 20.01 6 Z M 20 12 A 8 8 0 1 0 20.01 12 Z M 14 14 L 17 17 M 24 26 L 27 24",
    "scrap_shepherd": "M 26 38 L 22 12 C 21 4 30 2 32 8 C 33 12 29 14 27 11 M 8 28 A 6 5 0 1 0 8.01 28 Z M 5 33 L 5 38 M 11 33 L 11 38",
    "underwriter": "M 4 12 Q 12 8 20 12 Q 28 8 36 12 L 36 32 Q 28 28 20 32 Q 12 28 4 32 Z M 20 12 L 20 32 M 28 16 L 29.5 19 L 33 19.5 L 30.5 22 L 31 25.5 L 28 24 L 25 25.5 L 25.5 22 L 23 19.5 L 26.5 19 Z",
    "the_half_drowned": "M 8 38 C 8 26 16 22 22 22 C 30 22 32 30 26 32 C 21 33 20 28 24 27 M 20 22 C 18 14 22 6 30 4",
}


def mix(a: str, b: str, t: float) -> str:
    return G.mix(a, b, t)


# ------------------------------------------------------------------ frames

def frame_svg(cid: str) -> str:
    col, acc = CLASSES[cid]
    W, H = FW, FH
    S = FRAME_SLOTS
    defs = (f'<linearGradient id="body" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{mix(col, "#000000", 0.12)}"/>'
            f'<stop offset="0.5" stop-color="{mix(col, "#000000", 0.35)}"/><stop offset="1" stop-color="{mix(col, "#000000", 0.6)}"/></linearGradient>'
            f'<linearGradient id="brass" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="{BRASS_LIGHT}"/>'
            f'<stop offset="0.5" stop-color="{BRASS}"/><stop offset="1" stop-color="{BRASS_DARK}"/></linearGradient>'
            f'<linearGradient id="plate" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#2A2220"/><stop offset="1" stop-color="#16110F"/></linearGradient>'
            f'<linearGradient id="text" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#1A1513"/><stop offset="1" stop-color="#110D0C"/></linearGradient>'
            f'<radialGradient id="med" cx="0.4" cy="0.35" r="0.7"><stop offset="0" stop-color="{mix(acc, "#FFFFFF", 0.25)}"/>'
            f'<stop offset="1" stop-color="{mix(acc, "#000000", 0.35)}"/></radialGradient>')
    r = 18
    outline = (f"M {r} 4 L {W - r} 4 Q {W - 4} 4 {W - 4} {r} L {W - 4} {H - r} Q {W - 4} {H - 4} {W - r} {H - 4} "
               f"L {r} {H - 4} Q 4 {H - 4} 4 {H - r} L 4 {r} Q 4 4 {r} 4 Z")
    # the art window is a hole through the frame, so the card art drawn under it shows
    ax, ay, aw, ah = S["art"]
    hole = f" M {ax} {ay} L {ax} {ay + ah} L {ax + aw} {ay + ah} L {ax + aw} {ay} Z"
    b = [f'<path d="{outline}" fill="none" stroke="{INK}" stroke-width="8" stroke-linejoin="round"/>',
         f'<path d="{outline}{hole}" fill="url(#body)" fill-rule="evenodd" stroke="url(#brass)" stroke-width="6" stroke-linejoin="round"/>',
         f'<rect x="12" y="12" width="{W - 24}" height="{H - 24}" rx="12" fill="none" stroke="{acc}" stroke-width="2" opacity="0.7"/>']
    # leather stitching along the inner edge
    b.append(f'<rect x="16" y="16" width="{W - 32}" height="{H - 32}" rx="10" fill="none" stroke="{mix(col, BONE, 0.4)}" stroke-width="1.5" stroke-dasharray="5 5" opacity="0.45"/>')
    # name plate
    x, y, w, h = S["name"]
    b.append(f'<rect x="{x - 4}" y="{y - 3}" width="{w + 8}" height="{h + 6}" rx="8" fill="{BRASS_DEEP}"/>'
             f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="6" fill="url(#plate)" stroke="url(#brass)" stroke-width="2.5"/>')
    # cost: a brass gem setting with a dark centre (the HUD writes the cost)
    x, y, w, h = S["cost"]
    cx, cy = x + w / 2, y + h / 2
    b.append(f'<circle cx="{cx}" cy="{cy}" r="{w / 2}" fill="url(#brass)" stroke="{INK}" stroke-width="3"/>'
             f'<circle cx="{cx}" cy="{cy}" r="{w / 2 - 7}" fill="{mix(acc, "#000000", 0.55)}" stroke="{BRASS_DEEP}" stroke-width="2"/>')
    # cooldown: a small clock dial with twelve ticks (the HUD writes the seconds)
    x, y, w, h = S["cooldown"]
    cx, cy = x + w / 2, y + h / 2
    ticks = "".join(
        f'<path d="M {f(cx + (w / 2 - 6) * math.cos(a))} {f(cy + (w / 2 - 6) * math.sin(a))} L {f(cx + (w / 2 - 11) * math.cos(a))} {f(cy + (w / 2 - 11) * math.sin(a))}" stroke="{BONE}" stroke-width="2" opacity="0.6"/>'
        for a in [i * math.pi / 6 for i in range(12)])
    b.append(f'<circle cx="{cx}" cy="{cy}" r="{w / 2}" fill="url(#brass)" stroke="{INK}" stroke-width="3"/>'
             f'<circle cx="{cx}" cy="{cy}" r="{w / 2 - 5}" fill="#141012"/>{ticks}')
    # art window
    x, y, w, h = S["art"]
    b.append(f'<rect x="{x - 3}" y="{y - 3}" width="{w + 6}" height="{h + 6}" rx="4" fill="none" stroke="{INK}" stroke-width="7"/>'
             f'<rect x="{x - 3}" y="{y - 3}" width="{w + 6}" height="{h + 6}" rx="4" fill="none" stroke="url(#brass)" stroke-width="3"/>')
    for px, py in ((x - 1, y - 1), (x + w + 1, y - 1), (x - 1, y + h + 1), (x + w + 1, y + h + 1)):
        b.append(f'<circle cx="{px}" cy="{py}" r="4.5" fill="{BRASS_DEEP}"/><circle cx="{px - 0.8}" cy="{py - 0.8}" r="2.2" fill="{BRASS_LIGHT}"/>')
    # category strip, in the accent colour
    x, y, w, h = S["category"]
    b.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="4" fill="{mix(acc, "#000000", 0.45)}" stroke="{BRASS_DARK}" stroke-width="2"/>')
    # text box
    x, y, w, h = S["text"]
    b.append(f'<rect x="{x - 3}" y="{y - 3}" width="{w + 6}" height="{h + 6}" rx="8" fill="{INK}"/>'
             f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="6" fill="url(#text)" stroke="{mix(acc, BRASS, 0.5)}" stroke-width="2"/>')
    # class medallion at the left end of the category strip, under the art
    mx, my = 38, S["category"][1] + S["category"][3] / 2
    d = MOTIFS[cid]
    b.append(f'<circle cx="{mx}" cy="{my}" r="22" fill="{INK}"/><circle cx="{mx}" cy="{my}" r="19" fill="url(#med)" stroke="url(#brass)" stroke-width="3"/>')
    g = f'transform="translate({f(mx - 14)} {f(my - 14)}) scale(0.7)"'
    b.append(f'<path {g} d="{d}" fill="none" stroke="{INK}" stroke-width="5" stroke-linejoin="round" stroke-linecap="round"/>'
             f'<path {g} d="{d}" fill="none" stroke="{BONE}" stroke-width="2.2" stroke-linejoin="round" stroke-linecap="round"/>')
    # small motif marks at the bottom corners
    for cx2 in (32, W - 32):
        g2 = f'transform="translate({f(cx2 - 9)} {H - 34}) scale(0.45)"'
        b.append(f'<path {g2} d="{d}" fill="none" stroke="{acc}" stroke-width="3.5" stroke-linejoin="round" stroke-linecap="round" opacity="0.8"/>')
    return svg_doc(W, H, "".join(b), defs)


# ------------------------------------------------------------------ card art

LAMP = "#D9B98A"
STEAM = "#C9CED2"


def backdrop(seed: int, warm: float = 0.0) -> str:
    """Canal-city night: ink-blue sky, rooftops, a gas lamp, wet cobbles, fog."""
    out = [f'<rect width="{AW}" height="{AH}" fill="url(#sky)"/>']
    rnd = __import__("random").Random(seed)
    x = -10
    roofs = "M -10 210"
    while x < AW + 20:
        w = rnd.uniform(50, 90)
        h = rnd.uniform(70, 140)
        roofs += f" L {f(x)} {f(210 - h)} L {f(x + w * 0.5)} {f(210 - h - rnd.uniform(10, 30))} L {f(x + w)} {f(210 - h)}"
        x += w
    roofs += f" L {AW + 20} 210 Z"
    out.append(f'<path d="{roofs}" fill="#141B28"/>')
    for _ in range(9):
        wx, wy = rnd.uniform(10, AW - 10), rnd.uniform(110, 190)
        out.append(f'<rect x="{f(wx)}" y="{f(wy)}" width="7" height="10" fill="{LAMP}" opacity="{f(rnd.uniform(0.35, 0.75))}"/>')
    lx = rnd.choice((60, AW - 60))
    out.append(f'<circle cx="{lx}" cy="120" r="60" fill="url(#glow)"/>'
               f'<rect x="{lx - 3}" y="120" width="6" height="110" fill="#1C2028"/><rect x="{lx - 10}" y="108" width="20" height="16" rx="3" fill="{LAMP}"/>')
    out.append(f'<rect x="0" y="210" width="{AW}" height="{AH - 210}" fill="url(#ground)"/>')
    for k in range(5):
        yy = 230 + k * 26
        out.append(f'<path d="M 0 {yy} L {AW} {yy}" stroke="#0A0E14" stroke-width="2" opacity="0.5"/>')
        for j in range(12):
            xx = (j * 46 + k * 23) % (AW + 46) - 23
            out.append(f'<path d="M {xx} {yy} L {xx} {yy + 26}" stroke="#0A0E14" stroke-width="2" opacity="0.4"/>')
    out.append(f'<ellipse cx="{lx}" cy="250" rx="40" ry="8" fill="{LAMP}" opacity="0.18"/>')
    if warm:
        out.append(f'<rect width="{AW}" height="{AH}" fill="#F0A050" opacity="{f(warm)}"/>')
    out.append(f'<rect x="0" y="180" width="{AW}" height="60" fill="url(#fog)"/>')
    return "".join(out)


def hero(draw, q: dict, x: float, y: float, s: float = 1.0, flip: bool = False) -> str:
    P = G.Paint()
    body = draw(P, {**G.pose("idle", 0), **q})
    defs = "".join(P.defs.values())
    sx = -s if flip else s
    return f'<defs>{defs}</defs><g transform="translate({f(x)} {f(y)}) scale({f(sx)} {f(s)})">{body}</g>'


def spark(x: float, y: float, r: float, col: str = "#FFE7A8") -> str:
    pts = []
    for i in range(16):
        rr = r if i % 2 == 0 else r * 0.4
        a = math.radians(i * 22.5)
        pts.append(f"{f(x + rr * math.cos(a))} {f(y + rr * math.sin(a))}")
    return f'<path d="M {" L ".join(pts)} Z" fill="{col}" opacity="0.9"/><circle cx="{f(x)}" cy="{f(y)}" r="{f(r * 0.3)}" fill="#FFFFFF"/>'


def puff(x: float, y: float, r: float, col: str = STEAM, op: float = 0.6) -> str:
    return f'<circle cx="{f(x)}" cy="{f(y)}" r="{f(r)}" fill="{col}" opacity="{f(op)}"/>'


def streaks(x0: float, y0: float, x1: float, y1: float, n: int, col: str = BONE, w: float = 3) -> str:
    out = []
    for k in range(n):
        o = (k - n / 2) * 10
        out.append(f'<path d="M {f(x0)} {f(y0 + o)} L {f(x1)} {f(y1 + o)}" stroke="{col}" stroke-width="{f(w)}" stroke-linecap="round" opacity="{f(0.25 + 0.1 * (k % 3))}"/>')
    return "".join(out)


def gear(cx: float, cy: float, r: float, teeth: int, col: str, hole: float = 0.35) -> str:
    pts = []
    for i in range(teeth * 4):
        a = 2 * math.pi * i / (teeth * 4)
        rr = r if (i // 2) % 2 == 0 else r * 0.82
        pts.append(f"{f(cx + rr * math.cos(a))} {f(cy + rr * math.sin(a))}")
    return (f'<path d="M {" L ".join(pts)} Z" fill="{col}" stroke="#1A140C" stroke-width="3"/>'
            f'<circle cx="{f(cx)}" cy="{f(cy)}" r="{f(r * hole)}" fill="#1A140C"/>')


def spawn(x: float, y: float, s: float = 1.0, lean: float = 0.0) -> str:
    return hero(G.spawnling, {"reach": 0.0, "wig": 1.0, "lean": lean}, x, y, s, flip=True)


# --- one painter per card. Each returns SVG drawn on the 512 x 360 canvas.

def art_shovel() -> str:
    return (spawn(400, 300, 1.1) + spark(350, 240, 34) + streaks(330, 230, 450, 220, 3, "#F0A050")
            + hero(G.stoker, {"arm": -80, "reach": 1.0, "lean": 6, "puff": 0.3}, 190, 335, 1.15)
            + puff(120, 70, 26) + puff(150, 44, 18, op=0.4))


def art_blow_the_valve() -> str:
    rings = "".join(f'<circle cx="256" cy="250" r="{r}" fill="none" stroke="{STEAM}" stroke-width="{w}" opacity="{op}"/>'
                    for r, w, op in ((90, 22, 0.55), (150, 16, 0.35), (210, 10, 0.2)))
    puffs = "".join(puff(256 + 150 * math.cos(a), 250 + 70 * math.sin(a), 28, op=0.5) for a in [i * math.pi / 5 for i in range(10)])
    return (rings + puffs + hero(G.stoker, {"arm": -30, "lean": -4, "puff": 0.6, "bob": -4}, 256, 330, 1.1)
            + spawn(70, 300, 0.8, -14) + spawn(450, 300, 0.8, 14))


def art_banked_coals() -> str:
    grate = (f'<rect x="96" y="90" width="320" height="220" rx="16" fill="#2B2C31" stroke="#0E0F12" stroke-width="6"/>'
             f'<rect x="126" y="120" width="260" height="160" rx="10" fill="#140A06"/>')
    coals = "".join(f'<ellipse cx="{f(150 + (i * 37) % 220)}" cy="{f(250 - (i * 13) % 50)}" rx="{f(20 + (i * 7) % 12)}" ry="14" '
                    f'fill="{["#F0A050", "#C4501E", "#7A2A10", "#FFD27A"][i % 4]}"/>' for i in range(16))
    bars = "".join(f'<rect x="{126 + k * 32}" y="120" width="8" height="160" fill="#3B3A3F" stroke="#0E0F12" stroke-width="2"/>' for k in range(1, 9))
    rune = (f'<g stroke="#E6E0D2" stroke-width="2.5" fill="none" opacity="0.45"><circle cx="256" cy="200" r="118"/>'
            + "".join(f'<path d="M {f(256 + 118 * math.cos(a))} {f(200 + 118 * math.sin(a))} l 6 6"/>' for a in [i * math.pi / 6 for i in range(12)]) + "</g>")
    sparks = "".join(f'<circle cx="{f(180 + (i * 53) % 160)}" cy="{f(110 - (i * 29) % 80)}" r="3" fill="#FFB060" opacity="0.8"/>' for i in range(10))
    return f'<rect width="{AW}" height="{AH}" fill="#000" opacity="0.4"/>' + rune + grate + coals + bars + sparks + '<circle cx="256" cy="220" r="160" fill="url(#ember)"/>'


def art_keen_eye() -> str:
    lens = ""
    for cx in (170, 342):
        lens += (f'<circle cx="{cx}" cy="180" r="92" fill="{BRASS}" stroke="#2B2010" stroke-width="8"/>'
                 f'<circle cx="{cx}" cy="180" r="70" fill="#1B3A44"/><circle cx="{cx}" cy="180" r="70" fill="url(#lensg)"/>')
    reticle = (f'<g stroke="#F0A050" stroke-width="3" fill="none"><circle cx="342" cy="180" r="34"/>'
               f'<path d="M 342 130 L 342 160 M 342 200 L 342 230 M 292 180 L 322 180 M 362 180 L 392 180"/></g>')
    strap = f'<rect x="0" y="160" width="{AW}" height="40" fill="#4A3A20"/>'
    return (strap + lens + reticle + spawn(342, 205, 0.28)
            + '<path d="M 120 130 Q 140 110 170 112" stroke="#FFFFFF" stroke-width="6" fill="none" opacity="0.5"/>'
            + '<path d="M 292 130 Q 312 110 342 112" stroke="#FFFFFF" stroke-width="6" fill="none" opacity="0.5"/>')


def hound(x: float, y: float, s: float) -> str:
    P = G.Paint()
    br = BRASS
    parts = [G.shape(P, "M -80 -70 Q -80 -104 -40 -104 L 40 -104 Q 70 -104 70 -76 L 70 -60 L -80 -60 Z", br),
             G.shape(P, "M 52 -120 L 100 -112 L 118 -92 L 96 -84 L 60 -86 Z", br),
             G.shape(P, "M 60 -120 L 66 -146 L 78 -118 Z", "#8E733C"),
             f'<circle cx="92" cy="-106" r="5" fill="#F0A050"/>']
    for lx in (-66, -40, 30, 54):
        parts.append(G.shape(P, f"M {lx} -64 L {lx + 12} -64 L {lx + 10} -8 L {lx - 2} -8 Z", "#8E733C"))
    parts.append(gear(-20, -84, 16, 8, BRASS_LIGHT))
    parts.append(G.shape(P, "M -86 -96 L -110 -120 L -104 -124 L -80 -102 Z", "#8E733C"))
    parts.append(f'<path d="M -20 -104 L -20 -126 M -30 -126 L -10 -126" stroke="#2B2010" stroke-width="6"/>')
    return f'<defs>{"".join(P.defs.values())}</defs><g transform="translate({f(x)} {f(y)}) scale({f(s)})">{"".join(parts)}</g>'


def art_brass_hound() -> str:
    return (hound(240, 320, 1.6) + puff(420, 140, 20) + puff(445, 120, 14, op=0.4) + spawn(480, 300, 0.7, 10)
            + streaks(40, 230, 120, 230, 3))


def art_jab() -> str:
    P = G.Paint()
    arm = (G.shape(P, "M -40 150 L 140 150 L 150 210 L -40 220 Z", "#5A3A26")
           + G.shape(P, "M 140 140 Q 200 130 212 160 L 214 200 Q 200 226 146 218 Z", "#B98463")
           + "".join(f'<circle cx="{204 + (k % 2) * 4}" cy="{f(150 + k * 16)}" r="9" fill="{BRASS}" stroke="#2B2010" stroke-width="2.5"/>' for k in range(4)))
    return (f'<defs>{"".join(P.defs.values())}</defs><g transform="translate(40 0)">{arm}</g>' + spark(290, 180, 60)
            + streaks(10, 180, 150, 180, 4) + spawn(410, 300, 0.95, 12))


def art_lunge() -> str:
    P = G.Paint()
    boot = (G.shape(P, "M 120 60 L 190 60 L 200 230 L 140 236 Z", "#3A3A40")
            + G.shape(P, "M 110 226 L 250 222 Q 272 236 262 260 L 110 262 Z", "#1A1A1C"))
    blade = f'<path d="M 230 150 L 430 128" stroke="#9EA6AD" stroke-width="10" stroke-linecap="round"/><path d="M 210 156 L 240 146" stroke="{BRASS}" stroke-width="14"/>'
    dust = "".join(puff(80 + k * 30, 270 - (k % 2) * 8, 18 - k, "#8F897C", 0.45) for k in range(5))
    return f'<defs>{"".join(P.defs.values())}</defs>' + streaks(0, 140, 110, 140, 5) + dust + boot + blade + spark(436, 128, 22)


def art_brace() -> str:
    P = G.Paint()
    shield = (G.shape(P, "M 256 40 L 380 80 L 380 170 C 380 240 320 290 256 320 C 192 290 132 240 132 170 L 132 80 Z", "#6D747B", 5)
              + "".join(f'<circle cx="{f(x)}" cy="{f(y)}" r="7" fill="{BRASS}" stroke="#2B2010" stroke-width="2"/>'
                        for x, y in ((150, 92), (362, 92), (150, 200), (362, 200), (256, 60), (256, 300)))
              + G.shape(P, "M 256 90 L 330 112 L 330 170 C 330 214 296 246 256 266 Z", "#B9C7D6", 3))
    glow = '<circle cx="256" cy="180" r="170" fill="url(#ward)"/>'
    sparks = "".join(spark(256 + 190 * math.cos(a), 180 + 130 * math.sin(a), 16) for a in (-2.6, -0.5, 0.4, 2.8))
    return f'<defs>{"".join(P.defs.values())}</defs>' + glow + shield + sparks + streaks(440, 120, 510, 100, 3, "#B9C7D6")


def art_heavy_swing() -> str:
    P = G.Paint()
    wrench = (f'<path d="M 120 300 L 300 110" stroke="#55595E" stroke-width="26" stroke-linecap="round"/>'
              + G.shape(P, "M 280 60 Q 340 50 360 100 L 330 110 Q 318 92 300 96 L 310 130 L 280 140 Q 250 100 280 60 Z", "#6D747B", 4))
    arc = '<path d="M 70 120 A 260 260 0 0 1 380 40" stroke="#E6E0D2" stroke-width="30" fill="none" opacity="0.18"/>'
    return f'<defs>{"".join(P.defs.values())}</defs>' + arc + spawn(420, 320, 1.15, 16) + spark(380, 190, 50) + wrench


def art_construct() -> str:
    P = G.Paint()
    body = (G.shape(P, "M 176 120 L 336 120 L 346 290 L 166 290 Z", "#8E733C", 4)
            + G.shape(P, "M 196 70 L 316 70 L 316 124 L 196 124 Z", "#6D747B", 4)
            + '<circle cx="256" cy="97" r="18" fill="#F0A050"/><circle cx="256" cy="97" r="8" fill="#FFF0C0"/>'
            + gear(256, 205, 44, 10, BRASS_LIGHT)
            + G.shape(P, "M 166 160 L 120 210 L 132 222 L 172 186 Z", "#6D747B") + G.shape(P, "M 346 160 L 392 210 L 380 222 L 340 186 Z", "#6D747B")
            + f'<path d="M 346 200 L 410 200 M 410 180 L 410 220 M 410 180 L 430 170 M 410 220 L 430 230" stroke="{BRASS}" stroke-width="9" stroke-linecap="round"/>')
    return f'<defs>{"".join(P.defs.values())}</defs>' + puff(200, 50, 20) + puff(180, 30, 14, op=0.4) + body + spark(110, 220, 26)


def cauldron(x: float, y: float, s: float) -> str:
    P = G.Paint()
    c = (G.shape(P, "M -80 -90 Q -96 -10 -40 6 L 40 6 Q 96 -10 80 -90 Z", "#9A5E36", 4)
         + '<ellipse cx="0" cy="-90" rx="84" ry="20" fill="#2B1A10" stroke="#5E3A20" stroke-width="5"/>'
         + '<ellipse cx="0" cy="-90" rx="72" ry="14" fill="#B8C07A"/>'
         + "".join(f'<circle cx="{f(-40 + k * 20)}" cy="{f(-92 + (k % 2) * 4)}" r="{f(6 + (k % 3) * 2)}" fill="#E6E0D2" opacity="0.8"/>' for k in range(5))
         + '<path d="M -60 6 L -70 26 M 60 6 L 70 26" stroke="#2B1A10" stroke-width="8"/>')
    return f'<defs>{"".join(P.defs.values())}</defs><g transform="translate({f(x)} {f(y)}) scale({f(s)})">{c}</g>'


def art_simmer() -> str:
    steam = "".join(puff(300 + 20 * math.sin(k), 150 - k * 26, 22 + k * 4, ["#FAF6E9", "#F6E329", "#B8C07A"][k % 3], 0.35) for k in range(5))
    return (cauldron(310, 310, 1.3) + steam + hero(G.kitchen_witch, {"arm": 25, "puff": 0.2}, 120, 330, 1.1)
            + '<circle cx="310" cy="200" r="150" fill="url(#hearth)"/>')


def art_ladle_lob() -> str:
    stew = "".join(f'<circle cx="{f(200 + k * 34)}" cy="{f(140 - 60 * math.sin(k / 6 * math.pi) )}" r="{f(10 - k * 0.6)}" fill="#D8CDB4" stroke="#8A7A50" stroke-width="2"/>' for k in range(8))
    return (hero(G.kitchen_witch, {"arm": 95, "reach": 1.0, "lean": 8}, 150, 330, 1.15) + stew
            + spawn(440, 310, 0.95, 10) + '<ellipse cx="440" cy="250" rx="46" ry="20" fill="#D8CDB4" opacity="0.7"/>' + spark(440, 250, 26, "#FAF6E9"))


def art_three_course_supper() -> str:
    bowl = cauldron(256, 300, 1.0)
    rings = "".join(f'<ellipse cx="256" cy="300" rx="{r}" ry="{r * 0.28}" fill="none" stroke="{c}" stroke-width="10" opacity="0.6"/>'
                    for r, c in ((150, "#FAF6E9"), (196, "#F6E329"), (242, "#677327")))
    icons = ""
    for k, (a, col, shape) in enumerate(((-2.4, "#FAF6E9", "M 0 -22 C 0 -22 16 -2 16 6 A 16 16 0 0 1 -16 6 C -16 -2 0 -22 0 -22 Z"),
                                         (-1.57, "#F6E329", "M -22 12 L 22 -10 L 24 12 Z"),
                                         (-0.7, "#677327", "M 0 -4 A 13 13 0 1 0 0.01 -4 Z M -12 -20 A 6 6 0 1 0 -11.99 -20 Z"))):
        x, y = 256 + 150 * math.cos(a), 220 + 120 * math.sin(a)
        icons += f'<g transform="translate({f(x)} {f(y)}) scale(1.6)"><path d="{shape}" fill="{col}" stroke="#0E1420" stroke-width="4" stroke-linejoin="round"/></g>'
        icons += streaks(x - 30, y + 10, x - 70, y + 20, 2, col, 3)
    return rings + bowl + icons + '<circle cx="256" cy="230" r="170" fill="url(#hearth)"/>'


CARDS = {
    "shovel": (art_shovel, 0.0), "blow_the_valve": (art_blow_the_valve, 0.06), "banked_coals": (art_banked_coals, 0.0),
    "keen_eye": (art_keen_eye, 0.0), "brass_hound": (art_brass_hound, 0.0), "jab": (art_jab, 0.0), "lunge": (art_lunge, 0.0),
    "brace": (art_brace, 0.0), "heavy_swing": (art_heavy_swing, 0.0), "construct": (art_construct, 0.03),
    "simmer": (art_simmer, 0.05), "ladle_lob": (art_ladle_lob, 0.0), "three_course_supper": (art_three_course_supper, 0.05),
}


def card_art_svg(card: str, seed: int) -> str:
    painter, warm = CARDS[card]
    defs = (f'<linearGradient id="sky" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#0B1020"/><stop offset="1" stop-color="#1E2E44"/></linearGradient>'
            f'<linearGradient id="ground" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#26303A"/><stop offset="1" stop-color="#12171E"/></linearGradient>'
            f'<linearGradient id="fog" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#A9B8C4" stop-opacity="0"/>'
            f'<stop offset="0.5" stop-color="#A9B8C4" stop-opacity="0.18"/><stop offset="1" stop-color="#A9B8C4" stop-opacity="0"/></linearGradient>'
            f'<radialGradient id="glow"><stop offset="0" stop-color="{LAMP}" stop-opacity="0.5"/><stop offset="1" stop-color="{LAMP}" stop-opacity="0"/></radialGradient>'
            f'<radialGradient id="ember"><stop offset="0" stop-color="#F0A050" stop-opacity="0.35"/><stop offset="1" stop-color="#F0A050" stop-opacity="0"/></radialGradient>'
            f'<radialGradient id="hearth"><stop offset="0" stop-color="#F8D28A" stop-opacity="0.22"/><stop offset="1" stop-color="#F8D28A" stop-opacity="0"/></radialGradient>'
            f'<radialGradient id="ward"><stop offset="0" stop-color="#B9C7D6" stop-opacity="0.45"/><stop offset="1" stop-color="#B9C7D6" stop-opacity="0"/></radialGradient>'
            f'<radialGradient id="lensg" cx="0.35" cy="0.3" r="0.8"><stop offset="0" stop-color="#7FD6C8" stop-opacity="0.5"/><stop offset="1" stop-color="#0E1420" stop-opacity="0.2"/></radialGradient>'
            f'<radialGradient id="vig" cx="0.5" cy="0.5" r="0.72"><stop offset="0.62" stop-color="#05070B" stop-opacity="0"/><stop offset="1" stop-color="#05070B" stop-opacity="0.75"/></radialGradient>'
            f'<filter id="paint" x="-5%" y="-5%" width="110%" height="110%">'
            f'<feTurbulence type="fractalNoise" baseFrequency="0.03" numOctaves="2" seed="{seed}" result="n"/>'
            f'<feDisplacementMap in="SourceGraphic" in2="n" scale="5" xChannelSelector="R" yChannelSelector="G" result="d"/>'
            f'<feTurbulence type="fractalNoise" baseFrequency="0.45" numOctaves="2" seed="{seed}" result="g"/>'
            f'<feColorMatrix in="g" type="matrix" values="0 0 0 0 0.05  0 0 0 0 0.05  0 0 0 0 0.08  0 0 0 -1.6 1.0" result="ga"/>'
            f'<feComposite in="ga" in2="d" operator="in" result="grain"/><feComposite in="grain" in2="d" operator="over"/></filter>'
            f'<filter id="rim" x="-10%" y="-10%" width="120%" height="120%">'
            f'<feMorphology in="SourceAlpha" operator="dilate" radius="2" result="m"/><feOffset in="m" dx="-4" dy="-4" result="o"/>'
            f'<feFlood flood-color="{LAMP}" flood-opacity="0.5"/><feComposite in2="o" operator="in" result="rimc"/>'
            f'<feGaussianBlur in="rimc" stdDeviation="2"/></filter>')
    fg = painter()
    scene = (f'<g filter="url(#paint)">{backdrop(seed, warm)}</g>'
             f'<g filter="url(#rim)">{fg}</g><g filter="url(#paint)">{fg}</g>'
             f'<rect width="{AW}" height="{AH}" fill="url(#vig)"/>')
    return svg_doc(AW, AH, scene, defs)


def jobs() -> list[dict]:
    TMP.mkdir(parents=True, exist_ok=True)
    out = []
    for k, card in enumerate(CARDS):
        src = TMP / f"{card}.svg"
        src.write_text(card_art_svg(card, 60 + k))
        out.append({"in": str(src), "out": str(ROOT / (ART % card)), "w": AW, "h": AH})
    return out


if __name__ == "__main__":
    for cid in CLASSES:
        write(FRAMES % cid, frame_svg(cid))
    j = jobs()
    (TMP / "jobs.json").write_text(json.dumps(j))
    print(f"{len(CLASSES)} frames written; {len(j)} card art jobs written to {TMP / 'jobs.json'}")
