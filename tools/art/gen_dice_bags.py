"""Dice bags: one bag per dice group, each told apart by colour, cloth pattern and a stamped brass glyph.

Run: python3 tools/art/gen_dice_bags.py && node tools/art/render_batch.js /tmp/bb_dice_bags/jobs.json
Then: python3 tools/art/check_dice_bags.py   (renders docs/art/dice_bag_check.png, needs colorspacious)

Writes:
- assets/dice/bags/<style>/bag_icon.svg   flat HUD icon, 128 x 128 (2x), drawstring pouch with its tag
- assets/dice/bags/<style>/bag.png        painterly bag sprite, 256 x 256 (2x), same geometry (rendered by render_batch.js)
- assets/dice/bags/<style>/tag.svg        the brass tag alone, 72 x 102 (2x): glyph stamped in, empty key plate below
- assets/dice/bags/<style>/die_glyph.svg  the glyph for one corner of each die, 32 x 32 (2x), dye fill with a Bone keyline
- assets/dice/bags/<style>/edge_<cat>.svg the die's rim band in the dye, 160 x 160 (2x, the die body canvas), one per category d2 to d12
- assets/dice/wear/bag_<level>.svg        bag wear overlays (used, battered), 128 x 128, drawn over icon or sprite
- assets/dice/wear/<cat>_<level>.svg      die wear overlays (used, battered), 160 x 160, drawn over the die body
- assets/dice/keys/bag_key_<n>.svg        key number 1 to 6 for the tag plate, over bag_icon.svg or bag.png (128 x 128 geometry)
- assets/dice/keys/tag_key_<n>.svg        the same number over tag.svg (same canvas). Never drawn on dice.
- assets/dice/marks/weight_plug.svg       brass weight-plug mark for a weighted die's heavy face, 24 x 24 (2x)
- data/art/dice_bag_art.tres              the lookup table (DiceBagArt, ui/fight/dice_bag_art.gd)

SVGs use no filters and no <text> (Godot's ThorVG); patterns are explicit shapes under a clip path.
New wear has no overlay. Wear marks stay in the outer band of a shape, away from the tag, the glyph corner
and the face centre, so the pattern, glyph and numbers always show.
"""
from __future__ import annotations

import json
import math
import random
from pathlib import Path

from svgkit import BONE, BRASS, BRASS_DARK, BRASS_DEEP, BRASS_LIGHT, INK, ROOT, f, lin, rad, svg_doc, write

OUT = "assets/dice"
JOBS = Path("/tmp/bb_dice_bags")

# Bag styles in belt order. Colours: Okabe-Ito hues, darkened and desaturated towards dyed canvas and leather,
# then nudged by search so every pair stays apart under normal vision and protan, deutan and tritan simulation
# (see check_dice_bags.py and docs/art-audio-guide.md section 24).
# id: (name, cloth hex, Okabe-Ito source, pattern, glyph)
STYLES: dict[str, tuple[str, str, str, str, str]] = {
    "soot": ("Soot", "#353435", "black", "checks", "key"),
    "russet": ("Russet", "#8D4A10", "vermillion", "stripes", "rook"),
    "ochre": ("Ochre", "#B6710E", "orange", "chevrons", "crescent"),
    "mustard": ("Mustard", "#B1AA50", "yellow", "dots", "trefoil"),
    "moss": ("Moss", "#57845B", "bluish green", "waves", "fish"),
    "woad": ("Woad", "#639AB8", "sky blue", "diamonds", "bell"),
    "prussian": ("Prussian", "#0A4E79", "blue", "crosshatch", "anchor"),
    "mulberry": ("Mulberry", "#835E7B", "reddish purple", "scales", "crown"),
}
# Dice group id (data/dice_groups) -> bag style. The Satchel every hero carries is Soot. A belt never shows two
# bags of one style: DiceBagArt.belt_styles() moves a later bag to the next free style.
GROUPS: dict[str, str] = {
    "satchel_starter": "soot",
    "firebox": "russet",
    "pantry": "mustard",
    "wick": "ochre",
    "sluice": "moss",
    "carillon": "woad",
    "seal": "prussian",
    "cellar": "mulberry",
    "flock": "russet",
    "undertow": "moss",
    "ledger": "prussian",
}
# Die categories, as AssetLookup.dice_category() names them (by face count), and the die type whose silhouette each uses.
CATEGORIES: dict[str, str] = {"d2": "bent_coin_d2", "d4": "cog_d4", "d6": "brass_d6", "d8": "copper_d8", "d10": "witchbone_d10", "d12": "moon_d12"}
DICE = list(CATEGORIES)
KEYS = range(1, 7)  # bags 1 to 6 on the belt answer keys 1 to 6; later bags have no key
WEAR = ["new", "used", "battered"]
PIP_ALPHA = [1.0, 0.9, 0.8]


# ------------------------------------------------------------------ colour helpers

def rgb(h: str) -> tuple[int, int, int]:
    return int(h[1:3], 16), int(h[3:5], 16), int(h[5:7], 16)


def hexc(c) -> str:
    return "#%02X%02X%02X" % tuple(max(0, min(255, round(v))) for v in c)


def mix(a: str, b: str, t: float) -> str:
    ra, rb = rgb(a), rgb(b)
    return hexc([ra[i] + (rb[i] - ra[i]) * t for i in range(3)])


def luma(h: str) -> float:
    r, g, b = rgb(h)
    return 0.2126 * r + 0.7152 * g + 0.0722 * b


def pattern_colour(cloth: str) -> str:
    """Pattern ink: lighter on dark dyes, darker on light ones, so it shows in grayscale too."""
    return mix(cloth, BONE, 0.42) if luma(cloth) < 110 else mix(cloth, INK, 0.45)


# ------------------------------------------------------------------ glyphs (48 x 48 box)

GLYPHS: dict[str, str] = {
    "key": '<path fill-rule="evenodd" d="M4,24 a9,9 0 1,0 18,0 a9,9 0 1,0 -18,0 Z M9,24 a4,4 0 1,0 8,0 a4,4 0 1,0 -8,0 Z"/>'
           '<rect x="21" y="21.5" width="22" height="5"/><rect x="33" y="25" width="3.5" height="9"/><rect x="39.5" y="25" width="3.5" height="7"/>',
    "rook": '<path d="M12,6 h6 v4 h3 v-4 h6 v4 h3 v-4 h6 v12 h-3 v20 h3 v6 h-24 v-6 h3 v-20 h-3 Z"/>',
    "crescent": '<path d="M32,6 A18,18 0 1,0 32,42 A24,24 0 0,1 32,6 Z"/>',
    "trefoil": '<circle cx="24" cy="13" r="8"/><circle cx="14.5" cy="26" r="8"/><circle cx="33.5" cy="26" r="8"/><path d="M24,26 L18,44 H30 Z"/>',
    "fish": '<path fill-rule="evenodd" d="M5,24 a15,10 0 1,0 30,0 a15,10 0 1,0 -30,0 Z M11,22 a2.6,2.6 0 1,0 5.2,0 a2.6,2.6 0 1,0 -5.2,0 Z"/>'
            '<path d="M32,24 L45,13 L42,24 L45,35 Z"/>',
    "bell": '<path d="M24,5 c-2,0 -3.2,1.4 -3.2,3 c-7,1.6 -10.3,8 -10.3,16 v7 l-4.5,5.5 h36 l-4.5,-5.5 v-7 c0,-8 -3.3,-14.4 -10.3,-16 c0,-1.6 -1.2,-3 -3.2,-3 Z"/>'
            '<circle cx="24" cy="41" r="4"/>',
    "anchor": '<path fill-rule="evenodd" d="M19,8 a5,5 0 1,0 10,0 a5,5 0 1,0 -10,0 Z M22,8 a2,2 0 1,0 4,0 a2,2 0 1,0 -4,0 Z"/>'
              '<rect x="22" y="12" width="4" height="30"/><rect x="14" y="15" width="20" height="4"/>'
              '<path d="M8,28 Q11,43 24,43 Q37,43 40,28" fill="none" stroke-width="{SW}"/>'
              '<path d="M3,31 L8,23 L13,32 Z"/><path d="M45,31 L40,23 L35,32 Z"/>',
    "crown": '<path d="M6,37 L8,13 L17,25 L24,9 L31,25 L40,13 L42,37 Z"/><rect x="6" y="37" width="36" height="6"/>'
             '<circle cx="8" cy="12" r="3"/><circle cx="24" cy="8" r="3"/><circle cx="40" cy="12" r="3"/>',
}


def glyph(name: str, fill: str, x: float, y: float, size: float, keyline: str | None = None, kw: float = 3.0) -> str:
    """The glyph scaled into a size x size box at (x, y). With a keyline, an outline pass is drawn first."""
    s = size / 48.0
    out = []
    if keyline:
        body = GLYPHS[name].replace("{SW}", f(4 + 2 * kw))
        out.append(f'<g fill="{keyline}" stroke="{keyline}" stroke-width="{f(2 * kw)}" stroke-linejoin="round">{body}</g>'.replace('fill="none" stroke-width', f'fill="none" stroke="{keyline}" stroke-width'))
    body = GLYPHS[name].replace("{SW}", "4")
    out.append(f'<g fill="{fill}">{body}</g>'.replace('fill="none" stroke-width', f'fill="none" stroke="{fill}" stroke-width'))
    return f'<g transform="translate({f(x)},{f(y)}) scale({f(s)})">{"".join(out)}</g>'


# ------------------------------------------------------------------ cloth patterns (128 x 128 box)

def pattern(kind: str, c: str) -> str:
    o = []
    if kind == "stripes":
        for x in range(-4, 132, 18):
            o.append(f'<rect x="{x}" y="0" width="7" height="128" fill="{c}"/>')
    elif kind == "dots":
        for j, y in enumerate(range(4, 132, 14)):
            for x in range(4 + (7 if j % 2 else 0), 132, 14):
                o.append(f'<circle cx="{x}" cy="{y}" r="3.6" fill="{c}"/>')
    elif kind == "chevrons":
        for y in range(10, 140, 17):
            pts = " ".join(f"{x},{y - (8 if (x // 12) % 2 else 0)}" for x in range(-12, 144, 12))
            o.append(f'<polyline points="{pts}" fill="none" stroke="{c}" stroke-width="4" stroke-linejoin="miter"/>')
    elif kind == "crosshatch":
        for k in range(-128, 256, 13):
            o.append(f'<line x1="{k}" y1="0" x2="{k + 128}" y2="128" stroke="{c}" stroke-width="2.6"/>')
            o.append(f'<line x1="{k + 128}" y1="0" x2="{k}" y2="128" stroke="{c}" stroke-width="2.6"/>')
    elif kind == "diamonds":
        for j, y in enumerate(range(0, 140, 18)):
            for x in range(0 + (9 if j % 2 else 0), 140, 18):
                o.append(f'<polygon points="{x},{y - 7} {x + 5.5},{y} {x},{y + 7} {x - 5.5},{y}" fill="{c}"/>')
    elif kind == "waves":
        for y in range(6, 140, 15):
            d = f"M-8,{y} " + " ".join(f"q6,{-6 if i % 2 == 0 else 6} 12,0" for i in range(13))
            o.append(f'<path d="{d}" fill="none" stroke="{c}" stroke-width="3.6" stroke-linecap="round"/>')
    elif kind == "checks":
        for x in range(2, 132, 26):
            o.append(f'<rect x="{x}" y="0" width="11" height="128" fill="{c}" fill-opacity="0.55"/>')
        for y in range(2, 132, 26):
            o.append(f'<rect x="0" y="{y}" width="128" height="11" fill="{c}" fill-opacity="0.55"/>')
        for x in range(8, 132, 26):
            o.append(f'<line x1="{x}" y1="0" x2="{x}" y2="128" stroke="{c}" stroke-width="1.2"/>')
    elif kind == "scales":
        for j, y in enumerate(range(0, 140, 11)):
            for x in range(-8 + (8 if j % 2 else 0), 140, 16):
                o.append(f'<path d="M{x - 8},{y} a8,8 0 0,0 16,0" fill="none" stroke="{c}" stroke-width="2.8"/>')
    else:
        raise ValueError(kind)
    return "".join(o)


# ------------------------------------------------------------------ bag geometry (128 x 128 box)

BODY = "M45,41 C30,49 12,66 13,90 C14,113 38,121 64,121 C90,121 114,113 115,90 C116,66 98,49 83,41 Z"
RUFFLE = "M47,40 C40,31 40,19 48,19 C51,12 58,15 61,14 C64,10 70,12 73,15 C78,12 86,16 83,23 C89,27 86,35 81,40 Z"
NECK = "M42,36 C54,42 74,42 86,36 L88,44 C74,50 54,50 40,44 Z"
TAG_X, TAG_Y, TAG_W, TAG_H = 80, 63, 36, 52
CORD = f"M84,42 C96,46 100,58 99,{TAG_Y + 3}"


def tag_shape(x: float, y: float, w: float, h: float) -> str:
    """Brass luggage tag: clipped top corners, rounded bottom, hole near the top."""
    c = w * 0.28
    return (f"M{f(x + c)},{f(y)} H{f(x + w - c)} L{f(x + w)},{f(y + c)} V{f(y + h - 6)} Q{f(x + w)},{f(y + h)} {f(x + w - 6)},{f(y + h)} "
            f"H{f(x + 6)} Q{f(x)},{f(y + h)} {f(x)},{f(y + h - 6)} V{f(y + c)} Z")


def glyph_box(x: float, y: float, w: float, h: float) -> tuple[float, float, float]:
    gs = w * 0.7
    return x + (w - gs) / 2, y + h * 0.2, gs


def plate_box(x: float, y: float, w: float, h: float) -> tuple[float, float, float, float]:
    """The recessed plate at the foot of the tag that holds the key number."""
    pw, ph = w * 0.56, h * 0.26
    return x + (w - pw) / 2, y + h * 0.68, pw, ph


def stamped(d: str) -> str:
    """A path stamped into brass: light lower-right edge under a dark fill."""
    return (f'<path d="{d}" fill="{BRASS_LIGHT}" transform="translate(0.7,0.7)"/>'
            f'<path d="{d}" fill="{BRASS_DEEP}"/>')


_DIGITS: dict[int, tuple[str, float]] = {}


def numeral(n: int, cx: float, cy: float, height: float) -> str:
    """Key number n, outlined from Atkinson Hyperlegible Bold (no <text> in the SVGs), centred at (cx, cy)."""
    from svgkit import Outliner
    ol = Outliner(ROOT / "assets/fonts/atkinson_hyperlegible/AtkinsonHyperlegible-Bold.ttf")
    size = height / 0.69  # cap height of the digits is about 0.69 em
    d, adv = ol.word(str(n), 0, 0, size)
    return f'<g transform="translate({f(cx - adv / 2)},{f(cy + height / 2)})">{stamped(d)}</g>'


def key_markup(n: int, x: float, y: float, w: float, h: float) -> str:
    px, py, pw, ph = plate_box(x, y, w, h)
    return numeral(n, px + pw / 2, py + ph / 2, ph * 0.62)


def tag_markup(gname: str, x: float, y: float, w: float, h: float, uid: str) -> str:
    """Tag with a debossed glyph above an empty key plate: a light lower-right edge and a dark fill read as
    stamped into the brass. The key number (1 to 6) is a separate overlay, because it follows belt order."""
    gx, gy, gs = glyph_box(x, y, w, h)
    px, py, pw, ph = plate_box(x, y, w, h)
    return (
        f'<path d="{tag_shape(x, y, w, h)}" fill="url(#{uid}tg)" stroke="{BRASS_DEEP}" stroke-width="2" stroke-linejoin="round"/>'
        f'<path d="{tag_shape(x + 2.5, y + 2.5, w - 5, h - 5)}" fill="none" stroke="{BRASS_LIGHT}" stroke-opacity="0.55" stroke-width="1"/>'
        f'<circle cx="{f(x + w / 2)}" cy="{f(y + h * 0.14)}" r="{f(w * 0.07)}" fill="{INK}" stroke="{BRASS_DARK}" stroke-width="1"/>'
        + glyph(gname, BRASS_LIGHT, gx + 0.8, gy + 0.8, gs)
        + glyph(gname, BRASS_DEEP, gx, gy, gs)
        + f'<rect x="{f(px)}" y="{f(py)}" width="{f(pw)}" height="{f(ph)}" rx="{f(ph * 0.3)}" fill="{BRASS_DARK}" fill-opacity="0.35" '
        f'stroke="{BRASS_DEEP}" stroke-width="0.9"/>'
        f'<path d="M{f(px + 1)},{f(py + ph)} H{f(px + pw)} V{f(py + 1)}" fill="none" stroke="{BRASS_LIGHT}" stroke-opacity="0.6" stroke-width="0.8"/>'
    )


def tag_defs(uid: str) -> str:
    return lin(f"{uid}tg", [(0, BRASS_LIGHT, 1), (0.45, BRASS, 1), (1, BRASS_DARK, 1)], 0, 0, 1, 1)


def bag_svg(sid: str, painterly: bool = False) -> str:
    name, cloth, _src, pat, gname = STYLES[sid]
    pc = pattern_colour(cloth)
    dark, light = mix(cloth, INK, 0.45), mix(cloth, BONE, 0.25)
    uid = f"b{sid}"
    defs = (
        f'<clipPath id="{uid}c"><path d="{BODY}"/></clipPath>'
        f'<clipPath id="{uid}r"><path d="{RUFFLE}"/></clipPath>'
        + lin(f"{uid}sh", [(0, "#FFFFFF", 0.16), (0.45, "#FFFFFF", 0), (1, "#000000", 0.38)], 0.1, 0, 0.7, 1)
        + rad(f"{uid}ao", [(0.6, "#000000", 0), (1, "#000000", 0.35)], 0.42, 0.45, 0.62)
        + tag_defs(uid)
    )
    fx = ""
    if painterly:
        # Cloth grain and soft painted edges; raster only (rendered by Chromium), never imported as SVG.
        defs += (
            f'<filter id="{uid}grain" x="0" y="0" width="1" height="1"><feTurbulence type="fractalNoise" baseFrequency="0.9" numOctaves="2" seed="4"/>'
            f'<feColorMatrix values="0 0 0 0 0  0 0 0 0 0  0 0 0 0 0  0 0 0 0.22 0"/><feComposite in2="SourceGraphic" operator="in"/></filter>'
            f'<filter id="{uid}wob"><feTurbulence type="fractalNoise" baseFrequency="0.05" numOctaves="2" seed="9"/>'
            f'<feDisplacementMap in="SourceGraphic" scale="2.2"/></filter>'
        )
        fx = f' filter="url(#{uid}wob)"'
    body = [
        f'<g{fx}>',
        # Keyline so dark dyes still read on the dark HUD.
        f'<path d="{BODY}" fill="none" stroke="{BONE}" stroke-opacity="0.55" stroke-width="7" stroke-linejoin="round"/>',
        f'<path d="{RUFFLE}" fill="none" stroke="{BONE}" stroke-opacity="0.55" stroke-width="7" stroke-linejoin="round"/>',
        f'<path d="{BODY}" fill="{cloth}"/>',
        f'<g clip-path="url(#{uid}c)">{pattern(pat, pc)}</g>',
        f'<path d="{BODY}" fill="url(#{uid}sh)"/>',
        f'<path d="{BODY}" fill="url(#{uid}ao)"/>',
        # Seam and gathers.
        f'<path d="M64,48 C63,80 64,104 64,119" fill="none" stroke="{dark}" stroke-opacity="0.5" stroke-width="1.6" stroke-dasharray="3 3"/>',
        "".join(f'<path d="M{x},45 Q{x + (x - 64) * 0.25},{54} {x + (x - 64) * 0.5},{62}" fill="none" stroke="{dark}" stroke-opacity="0.55" stroke-width="2"/>' for x in (50, 58, 70, 78)),
        f'<path d="{RUFFLE}" fill="{cloth}"/>',
        f'<g clip-path="url(#{uid}r)">{pattern(pat, pc)}<rect x="0" y="0" width="128" height="128" fill="#000000" fill-opacity="0.22"/></g>',
        "".join(f'<path d="M{x},40 L{x + d},22" stroke="{dark}" stroke-opacity="0.6" stroke-width="1.8"/>' for x, d in ((54, -3), (62, 0), (70, 2), (77, 4))),
        f'<path d="{BODY}" fill="none" stroke="{INK}" stroke-width="3" stroke-linejoin="round"/>',
        f'<path d="{RUFFLE}" fill="none" stroke="{INK}" stroke-width="3" stroke-linejoin="round"/>',
        # Leather drawcord round the neck, with brass toggle, running to the tag.
        f'<path d="{NECK}" fill="#5A3A22" stroke="{INK}" stroke-width="2.4" stroke-linejoin="round"/>',
        f'<path d="M44,39 C56,44 72,44 84,39" fill="none" stroke="#8A6040" stroke-width="1.6"/>',
        f'<path d="{CORD}" fill="none" stroke="{INK}" stroke-width="4.5" stroke-linecap="round"/>',
        f'<path d="{CORD}" fill="none" stroke="#7A5234" stroke-width="2.4" stroke-linecap="round"/>',
        f'<rect x="80" y="37" width="9" height="11" rx="2" fill="{BRASS}" stroke="{INK}" stroke-width="2"/>',
        tag_markup(gname, TAG_X, TAG_Y, TAG_W, TAG_H, uid),
        "</g>",
    ]
    if painterly:
        body.append(f'<path d="{BODY}" fill="#000000" filter="url(#{uid}grain)"/>')
    return svg_doc(128, 128, "".join(body), defs)


TAG_BOX = (1, 1, 34, 49)  # the tag on its own canvas: 36 x 51, written at 2x (72 x 102)


def _x2(svg: str, w: int, h: int) -> str:
    return svg.replace(f'width="{w}" height="{h}" viewBox', f'width="{2 * w}" height="{2 * h}" viewBox', 1)


def tag_svg(sid: str) -> str:
    gname = STYLES[sid][4]
    uid = f"t{sid}"
    return _x2(svg_doc(36, 51, tag_markup(gname, *TAG_BOX, uid), tag_defs(uid)), 36, 51)


def tag_key_svg(n: int) -> str:
    """Key number overlay for tag.svg (same canvas)."""
    return _x2(svg_doc(36, 51, key_markup(n, *TAG_BOX)), 36, 51)


def bag_key_svg(n: int) -> str:
    """Key number overlay for bag_icon.svg and bag.png (same 128 x 128 geometry; scale it with the bag)."""
    return svg_doc(128, 128, key_markup(n, TAG_X, TAG_Y, TAG_W, TAG_H))


def die_glyph_svg(sid: str) -> str:
    _n, cloth, _s, _p, gname = STYLES[sid]
    # Dye fill, Ink outer keyline, Bone inner keyline: reads on iron, brass, copper, bone and moonstone.
    return svg_doc(GLYPH_SIZE, GLYPH_SIZE, glyph(gname, INK, 3, 3, GLYPH_SIZE - 6, keyline=INK, kw=2.6) + glyph(gname, cloth, 3, 3, GLYPH_SIZE - 6, keyline=BONE, kw=1.3))


# ------------------------------------------------------------------ die outlines (128 x 128 box)

DIE_CANVAS = 160  # matches the die bodies (assets/dice/<die id>/landed.png): 160 x 160 at 2x, die centre = canvas centre
FACE_WINDOW = 33  # radius of the enamel face window on every body; numbers and icons live inside it


def _ngon(cx: float, cy: float, r: float, n: int, start: float = -90.0) -> list[tuple[float, float]]:
    return [(cx + r * math.cos(math.radians(start + 360 * i / n)), cy + r * math.sin(math.radians(start + 360 * i / n))) for i in range(n)]


def die_outline(die: str) -> list[tuple[float, float]]:
    """Accepts a category (d6) or a die type (brass_d6). Die silhouette on the 160 x 160 die canvas, point for point the outline(die) of tools/art/gen_tabletop.py
    (the die bodies), so the edge band sits on the body's rim. The Brass d6's rounded corners are sampled."""
    die = CATEGORIES.get(die, die)
    cx = cy = DIE_CANVAS / 2
    if die == "cog_d4":
        tri = _ngon(cx, cy + 4, 74, 3)
        pts: list[tuple[float, float]] = []
        for i in range(3):
            a, b = tri[i], tri[(i + 1) % 3]
            for k in range(6):
                t0, t1 = k / 6 + 0.03, (k + 1) / 6 - 0.03
                mx, my = b[0] - a[0], b[1] - a[1]
                ln = math.hypot(mx, my)
                nx, ny = my / ln, -mx / ln
                ox, oy = cx - (a[0] + b[0]) / 2, cy + 4 - (a[1] + b[1]) / 2
                if nx * ox + ny * oy > 0:
                    nx, ny = -nx, -ny
                p0 = (a[0] + mx * t0, a[1] + my * t0)
                p1 = (a[0] + mx * t1, a[1] + my * t1)
                if 0 < k < 5 and k % 2 == 1:
                    pts += [p0, (p0[0] + nx * 7, p0[1] + ny * 7), (p1[0] + nx * 7, p1[1] + ny * 7), p1]
                else:
                    pts += [p0, p1]
        return pts
    if die == "brass_d6":
        h, rr = 58, 12
        pts = []
        for qx, qy, a0 in ((1, -1, -90), (1, 1, 0), (-1, 1, 90), (-1, -1, 180)):
            ccx, ccy = cx + qx * (h - rr), cy + qy * (h - rr)
            for k in range(7):
                a = math.radians(a0 + 90 * k / 6)
                pts.append((ccx + rr * math.cos(a), ccy + rr * math.sin(a)))
        return pts
    if die == "copper_d8":
        return _ngon(cx, cy, 72, 4)
    if die == "witchbone_d10":
        return [(cx, cy - 60), (cx + 60, cy - 18), (cx, cy + 74), (cx - 60, cy - 18)]
    if die == "moon_d12":
        return _ngon(cx, cy + 2, 70, 5)
    if die == "bent_coin_d2":
        pts = []
        for i in range(48):
            a = 2 * math.pi * i / 48
            r = 64 - (6 * max(0.0, math.cos(a - 0.7)) ** 4)
            pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
        return pts
    raise ValueError(die)


def pts_str(pts: list[tuple[float, float]]) -> str:
    return " ".join(f"{f(x)},{f(y)}" for x, y in pts)


def edge_svg(sid: str, die: str) -> str:
    cloth = STYLES[sid][1]
    p = pts_str(die_outline(die))
    o = []
    for c, w in ((INK, 13), (BONE, 9.5), (cloth, 6)):
        o.append(f'<polygon points="{p}" fill="none" stroke="{c}" stroke-width="{f(w)}" stroke-linejoin="round"/>')
    return svg_doc(DIE_CANVAS, DIE_CANVAS, "".join(o))


# ------------------------------------------------------------------ wear overlays

def outline_samples(pts: list[tuple[float, float]], n: int, r: random.Random) -> list[tuple[float, float, float, float]]:
    """n random points on a closed outline, each with its unit inward normal (towards the centroid)."""
    segs = [(pts[i], pts[(i + 1) % len(pts)]) for i in range(len(pts))]
    lens = [math.dist(a, b) for a, b in segs]
    total = sum(lens)
    cx = sum(p[0] for p in pts) / len(pts)
    cy = sum(p[1] for p in pts) / len(pts)
    out = []
    for _ in range(n):
        d = r.uniform(0, total)
        for (a, b), ln in zip(segs, lens):
            if d <= ln:
                t = d / ln
                x, y = a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t
                vx, vy = cx - x, cy - y
                m = math.hypot(vx, vy) or 1
                out.append((x, y, vx / m, vy / m))
                break
            d -= ln
    return out


def keep_clear(x: float, y: float, zones: list[tuple[float, float, float]]) -> bool:
    return all(math.hypot(x - zx, y - zy) > zr for zx, zy, zr in zones)


def scuffs(samples, zones, r: random.Random, light_alpha: float, dark_alpha: float, max_len: float) -> str:
    o = []
    for i, (x, y, nx, ny) in enumerate(samples):
        if not keep_clear(x, y, zones):
            continue
        ln = r.uniform(max_len * 0.4, max_len)
        tx, ty = -ny, nx
        ang = r.uniform(-0.6, 0.6)
        dx = tx * math.cos(ang) + nx * math.sin(ang)
        dy = ty * math.cos(ang) + ny * math.sin(ang)
        x0, y0 = x + nx * r.uniform(0, 3), y + ny * r.uniform(0, 3)
        if i % 3 == 2:
            o.append(f'<path d="M{f(x0)},{f(y0)} l{f(dx * ln)},{f(dy * ln)}" stroke="{INK}" stroke-opacity="{f(dark_alpha)}" stroke-width="2" stroke-linecap="round"/>')
        else:
            o.append(f'<path d="M{f(x0)},{f(y0)} l{f(dx * ln)},{f(dy * ln)}" stroke="{BONE}" stroke-opacity="{f(light_alpha)}" stroke-width="1.5" stroke-linecap="round"/>')
    return "".join(o)


def bag_outline_pts() -> list[tuple[float, float]]:
    """Sampled points of BODY (cubic segments) for wear placement."""
    import re
    nums = [float(v) for v in re.findall(r"-?\d+(?:\.\d+)?", BODY)]
    p0 = (nums[0], nums[1])
    pts = []
    rest = nums[2:]
    cur = p0
    for k in range(0, len(rest), 6):
        c1, c2, e = (rest[k], rest[k + 1]), (rest[k + 2], rest[k + 3]), (rest[k + 4], rest[k + 5])
        for i in range(16):
            t = i / 16
            mt = 1 - t
            pts.append((mt ** 3 * cur[0] + 3 * mt * mt * t * c1[0] + 3 * mt * t * t * c2[0] + t ** 3 * e[0],
                        mt ** 3 * cur[1] + 3 * mt * mt * t * c1[1] + 3 * mt * t * t * c2[1] + t ** 3 * e[1]))
        cur = e
    return pts


TAG_ZONE = (TAG_X + TAG_W / 2, TAG_Y + TAG_H / 2, 32)


def bag_wear_svg(level: str) -> str:
    r = random.Random(11 if level == "used" else 23)
    n = 16 if level == "used" else 34
    o = [scuffs(outline_samples(bag_outline_pts(), n, r), [TAG_ZONE], r, 0.45 if level == "used" else 0.6, 0.45, 9 if level == "used" else 13)]
    defs = f'<clipPath id="wc{level}"><path d="{BODY}"/></clipPath>' + lin(f"wg{level}", [(0.7, "#000000", 0), (1, "#2B1E12", 0.35 if level == "used" else 0.55)], 0, 0, 0, 1)
    # Grime settles in the bottom of the bag.
    o.append(f'<path d="{BODY}" fill="url(#wg{level})"/>')
    # Frayed threads on the ruffle top.
    for x, y, dx, dy in ((48, 20, -4, -5), (61, 15, -1, -6), (73, 15, 3, -6), (84, 24, 6, -3))[: 2 if level == "used" else 4]:
        o.append(f'<path d="M{x},{y} q{dx / 2},{dy} {dx},{dy}" fill="none" stroke="{BONE}" stroke-opacity="0.6" stroke-width="1.1"/>')
    if level == "battered":
        # Darned patch on the left: stitches only, so the pattern still shows through.
        o.append('<g transform="rotate(-8 34 86)"><rect x="24" y="77" width="20" height="18" fill="#000000" fill-opacity="0.12" '
                 f'stroke="{INK}" stroke-width="1.4" stroke-dasharray="3 2.4"/>'
                 + "".join(f'<path d="M{x},75 l2,4 M{x},93 l2,4" stroke="{BONE}" stroke-opacity="0.7" stroke-width="1.2"/>' for x in (27, 32, 37, 42))
                 + "</g>")
        # Frayed bottom seam: loose threads hanging below the body.
        for x, ln in ((48, 6), (56, 4), (71, 7), (79, 5)):
            o.append(f'<path d="M{x},119 q1,{ln / 2} -1,{ln}" fill="none" stroke="{BONE}" stroke-opacity="0.55" stroke-width="1.1"/>')
        # Scratches on the tag rim only (the glyph stays clean).
        for x1, y1, x2, y2 in ((TAG_X + 1, TAG_Y + 24, TAG_X + 3, TAG_Y + 30), (TAG_X + TAG_W - 2, TAG_Y + 14, TAG_X + TAG_W - 1, TAG_Y + 20)):
            o.append(f'<path d="M{x1},{y1} L{x2},{y2}" stroke="{BRASS_LIGHT}" stroke-opacity="0.8" stroke-width="1"/>')
    return svg_doc(128, 128, "".join(o), defs)


GLYPH_SIZE = 32  # largest die glyph box on the 2x die canvas (the glyph may overlap the inner half of the edge band)


def _seg_dist(px: float, py: float, a: tuple[float, float], b: tuple[float, float]) -> float:
    vx, vy = b[0] - a[0], b[1] - a[1]
    t = max(0.0, min(1.0, ((px - a[0]) * vx + (py - a[1]) * vy) / (vx * vx + vy * vy)))
    return math.hypot(px - a[0] - vx * t, py - a[1] - vy * t)


def glyph_rect(die: str) -> tuple[float, float, float]:
    """(x, y, size) of the die glyph on the 160 x 160 die canvas: the biggest box (30 down to 18) that fits between
    the face window and the rim band, as close to the upper left as the silhouette allows."""
    pts = die_outline(die)
    segs = [(pts[i], pts[(i + 1) % len(pts)]) for i in range(len(pts))]
    for size in range(GLYPH_SIZE, 17, -2):
        best, best_score = None, 1e9
        r = size * 0.46  # the glyphs are roughly round
        for gx in range(10, 151):
            for gy in range(10, 151):
                if math.hypot(gx - 80, gy - 80) < FACE_WINDOW + r + 1:
                    continue
                if not _inside(pts, gx, gy) or min(_seg_dist(gx, gy, a, b) for a, b in segs) < r * 0.75 + 2:
                    continue
                score = abs((math.atan2(gy - 80, gx - 80) - math.radians(-135) + math.pi) % (2 * math.pi) - math.pi)
                if score < best_score:
                    best, best_score = (gx, gy), score
        if best:
            return (best[0] - size / 2, best[1] - size / 2, float(size))
    raise ValueError(f"no room for the glyph on {die}")


def _inside(pts: list[tuple[float, float]], x: float, y: float) -> bool:
    n, c = len(pts), False
    j = n - 1
    for i in range(n):
        xi, yi = pts[i]
        xj, yj = pts[j]
        if (yi > y) != (yj > y) and x < (xj - xi) * (y - yi) / (yj - yi) + xi:
            c = not c
        j = i
    return c


def die_wear_svg(die: str, level: str) -> str:
    r = random.Random(DICE.index(die) * 10 + WEAR.index(level))
    pts = die_outline(die)
    n = 10 if level == "used" else 22
    gx, gy, gs = glyph_rect(die)
    zones = [(gx + gs / 2, gy + gs / 2, gs * 0.9), (80, 80, FACE_WINDOW + 4)]
    o = [scuffs(outline_samples(pts, n, r), zones, r, 0.5 if level == "used" else 0.65, 0.5, 7 if level == "used" else 10)]
    if level == "battered":
        # A chipped corner at the lower right, and grime along the band.
        best = max(pts, key=lambda p: p[0] + p[1])
        cx = sum(p[0] for p in pts) / len(pts)
        cy = sum(p[1] for p in pts) / len(pts)
        vx, vy = cx - best[0], cy - best[1]
        m = math.hypot(vx, vy)
        vx, vy = vx / m, vy / m
        tx, ty = -vy, vx
        a = (best[0] + tx * 7, best[1] + ty * 7)
        b = (best[0] + vx * 7, best[1] + vy * 7)
        c = (best[0] - tx * 7, best[1] - ty * 7)
        o.append(f'<polygon points="{pts_str([a, b, c, (best[0] - vx * 2, best[1] - vy * 2)])}" fill="{INK}" fill-opacity="0.8"/>')
        o.append(f'<polyline points="{pts_str([a, b, c])}" fill="none" stroke="{BONE}" stroke-opacity="0.6" stroke-width="1.2"/>')
        o.append(f'<polygon points="{pts_str(pts)}" fill="none" stroke="#2B1E12" stroke-opacity="0.25" stroke-width="16" stroke-linejoin="round"/>')
    return svg_doc(DIE_CANVAS, DIE_CANVAS, "".join(o))


def weight_plug_svg() -> str:
    defs = rad("wp", [(0, BRASS_LIGHT, 1), (0.6, BRASS, 1), (1, BRASS_DARK, 1)], 0.38, 0.35, 0.7)
    body = (
        f'<circle cx="12" cy="12" r="8.5" fill="url(#wp)" stroke="{INK}" stroke-width="1.6"/>'
        f'<circle cx="12" cy="12" r="4" fill="#4A4A52" stroke="{BRASS_DEEP}" stroke-width="1"/>'
        f'<circle cx="10.8" cy="10.8" r="1.2" fill="{BONE}" fill-opacity="0.7"/>'
    )
    return svg_doc(24, 24, body).replace('width="24" height="24" viewBox', 'width="24" height="24" viewBox')


# ------------------------------------------------------------------ rarity: tags, drawstrings, reveal flashes and stings

# Rarity classes (BagData.RARITIES, docs/rules/dice.md 8.5), lowest first. Rarity is drawn on the tag and the
# drawstring only, never on the cloth or the dice. The tag metal reads at a glance; the rivet count (1 to 6) reads
# in grayscale and for colour-blind players.
# id: (name, tag fill light, tag fill, tag fill dark, edge, rivet fill, glyph light, glyph fill)
RARITY: dict[str, tuple[str, str, str, str, str, str, str, str]] = {
    "hedge": ("Hedge", "#DCCBA2", "#C9B48A", "#A89268", "#7A6A48", "#B08D46", "#E8DAB8", "#4A3A22"),
    "tinkered": ("Tinkered", "#D3D7DB", "#A8ADB3", "#7E838A", "#5D6168", "#C3C7CC", "#E3E6EA", "#3E4248"),
    "hexed": ("Hexed", "#55555D", "#3A3A40", "#26262B", "#8F897C", "#6A6670", "#0E1420", "#B4AEA2"),
    "gilded": ("Gilded", "#F2D88C", "#D9B45A", "#A9812F", "#7A5A1A", "#E8CB86", "#FFF0C0", "#5E4720"),
    "aetherbound": ("Aetherbound", "#E8CB86", "#B08D46", "#5E4720", "#3A2B14", "#E8CB86", "#F4E2A8", "#3A2B14"),
    "eldritch": ("Eldritch", "#2A3036", "#15181E", "#0A0C10", "#5FA58E", "#5FA58E", "#7FA89A", "#CFE3DA"),
}
RARITIES = list(RARITY)
# Drawstring per class: (cord colour, cord shade, twist or highlight colour, toggle style)
DRAWSTRING: dict[str, tuple[str, str, str]] = {
    "hedge": ("#B89A6A", "#7E6540", "#DCC69A"),        # plain twine
    "tinkered": ("#4A3326", "#2A1C14", "#9C7A5E"),     # waxed cord, glossy
    "hexed": ("#5A5560", "#2C2A30", "#9A94A0"),        # braided cord, two tones
    "gilded": ("#D9B45A", "#7A5A1A", "#FFF0C0"),       # gold cord
    "aetherbound": ("#F2E3B0", "#A8925A", "#FFF8E2"),  # glowing thread
    "eldritch": ("#15181E", "#050608", "#4A5A58"),     # tarred cord, witch's knots
}
AETHER_GLOW, SIGIL_GLOW = "#F4E2A8", "#CFE3DA"  # warm pale gold (lamp light), cold pale grey-green: no signal colour
GLOW_CLASSES = ("aetherbound", "eldritch")
RTAG_W, RTAG_H = 36, 60  # tag canvas at 1x (written at 2x: 72 x 120); the tag fills TAG_BOX, the Eldritch bell hangs below
REVEAL_SECONDS = {"hedge": 0.6, "tinkered": 0.75, "hexed": 0.9, "gilded": 1.0, "aetherbound": 1.15, "eldritch": 1.2}


def rarity_glyph_box(x: float, y: float, w: float, h: float) -> tuple[float, float, float]:
    """A rarity tag's glyph: a little smaller and lower than on the plain brass tag, to leave the rivet row above it."""
    gs = w * 0.56
    return x + (w - gs) / 2, y + h * 0.29, gs


def rivet_points(n: int, x: float, y: float, w: float, h: float) -> list[tuple[float, float]]:
    """n rivets in a row along the top of the tag, under the hole and above the glyph, evenly spaced."""
    ry = y + h * 0.235
    if n == 1:
        return [(x + w * 0.24, ry)]
    m = w * 0.13
    return [(x + m + (w - 2 * m) * i / (n - 1), ry) for i in range(n)]


def rivet(cx: float, cy: float, r: float, fill: str) -> str:
    return (f'<circle cx="{f(cx)}" cy="{f(cy)}" r="{f(r)}" fill="{fill}" stroke="{INK}" stroke-width="{f(r * 0.5)}"/>'
            f'<circle cx="{f(cx - r * 0.3)}" cy="{f(cy - r * 0.3)}" r="{f(r * 0.35)}" fill="#FFFFFF" fill-opacity="0.6"/>')


def filigree(x: float, y: float, w: float, h: float, c: str) -> str:
    """Small scrolls along the inside of the tag's sides and foot."""
    o = []
    for k in range(4):
        sy = y + h * (0.36 + 0.13 * k)
        o.append(f'<path d="M{f(x + 2.6)},{f(sy)} q2,-2.4 0.2,-4.4 q-1.4,1.6 0.8,2.6" fill="none" stroke="{c}" stroke-width="0.8" stroke-linecap="round"/>')
        o.append(f'<path d="M{f(x + w - 2.6)},{f(sy)} q-2,-2.4 -0.2,-4.4 q1.4,1.6 -0.8,2.6" fill="none" stroke="{c}" stroke-width="0.8" stroke-linecap="round"/>')
    return "".join(o)


def drowned_bell(cx: float, top: float, s: float) -> str:
    """A tiny verdigris bell on a short ring, hung below the Eldritch tag."""
    body = (f"M{f(cx - 0.9 * s)},{f(top + 2.2 * s)} c0,-1.6 1.8,-2 1.8,-2 c0,0 1.8,0.4 1.8,2 v1.8 l0.6,0.8 h-4.8 l0.6,-0.8 Z")
    return (f'<circle cx="{f(cx)}" cy="{f(top - 0.3 * s)}" r="{f(0.55 * s)}" fill="none" stroke="#2F6B5C" stroke-width="{f(0.35 * s)}"/>'
            f'<path d="{body}" fill="#5FA58E" stroke="{INK}" stroke-width="{f(0.3 * s)}" stroke-linejoin="round"/>'
            f'<path d="M{f(cx - 0.4 * s)},{f(top + 1.6 * s)} v1.6" stroke="#B5D9CC" stroke-width="{f(0.3 * s)}" stroke-linecap="round"/>'
            f'<circle cx="{f(cx)}" cy="{f(top + 4.3 * s)}" r="{f(0.45 * s)}" fill="#2F6B5C" stroke="{INK}" stroke-width="{f(0.2 * s)}"/>')


def rarity_tag_markup(cls: str, x: float, y: float, w: float, h: float, uid: str) -> tuple[str, str]:
    """(defs, body) of a rarity class's tag at (x, y, w, h), with its rivets and empty key plate but no glyph:
    the glyph is a separate overlay (rarity_glyph_markup) because it belongs to the bag's style."""
    _n, hi, mid, lo, edge, rv_fill, _gl, _gf = RARITY[cls]
    defs = lin(f"{uid}rt", [(0, hi, 1), (0.5, mid, 1), (1, lo, 1)], 0, 0, 1, 1)
    gx, gy, gs = rarity_glyph_box(x, y, w, h)
    gcx, gcy = gx + gs / 2, gy + gs / 2
    px, py, pw, ph = plate_box(x, y, w, h)
    shape = tag_shape(x, y, w, h)
    o = []
    if cls == "hedge":
        # Waxed card: soft edge, a corner punched out at the upper right, wax sheen.
        o.append(f'<path d="{shape}" fill="url(#{uid}rt)" stroke="{edge}" stroke-width="1.6" stroke-linejoin="round"/>')
        o.append(f'<circle cx="{f(x + w - w * 0.16)}" cy="{f(y + w * 0.3)}" r="{f(w * 0.06)}" fill="{INK}" stroke="{edge}" stroke-width="0.6"/>')
        o.append(f'<path d="M{f(x + 4)},{f(y + h * 0.5)} q{f(w * 0.3)},{f(-h * 0.06)} {f(w * 0.6)},{f(h * 0.02)}" fill="none" stroke="#FFFFFF" stroke-opacity="0.35" stroke-width="1.4"/>')
    elif cls == "tinkered":
        # Stamped tin with a rolled edge: a thick light rim and a dark line inside it.
        o.append(f'<path d="{shape}" fill="url(#{uid}rt)" stroke="{edge}" stroke-width="2" stroke-linejoin="round"/>')
        o.append(f'<path d="{tag_shape(x + 1.6, y + 1.6, w - 3.2, h - 3.2)}" fill="none" stroke="{hi}" stroke-width="2.2" stroke-linejoin="round"/>')
        o.append(f'<path d="{tag_shape(x + 3.2, y + 3.2, w - 6.4, h - 6.4)}" fill="none" stroke="{lo}" stroke-width="0.8" stroke-linejoin="round"/>')
    elif cls == "hexed":
        # Blackened iron, a hex ring scratched round the glyph.
        o.append(f'<path d="{shape}" fill="url(#{uid}rt)" stroke="{INK}" stroke-width="2" stroke-linejoin="round"/>')
        o.append(f'<path d="{tag_shape(x + 2.5, y + 2.5, w - 5, h - 5)}" fill="none" stroke="{edge}" stroke-opacity="0.5" stroke-width="0.8"/>')
        hr = gs * 0.66
        pts = [(gcx + hr * math.cos(math.radians(-90 + 60 * i)), gcy + hr * math.sin(math.radians(-90 + 60 * i))) for i in range(6)]
        o.append(f'<polygon points="{pts_str(pts)}" fill="none" stroke="{edge}" stroke-width="0.9" stroke-dasharray="2.4 0.8 1.2 0.8" stroke-linejoin="round"/>')
        for k in range(3):
            o.append(f'<path d="M{f(x + 4 + k * 9)},{f(y + h * 0.62 + k)} l{f(4 + k)},{f(-1.5)}" stroke="{edge}" stroke-opacity="0.45" stroke-width="0.5"/>')
    elif cls == "gilded":
        # Gilt brass with a filigree edge.
        o.append(f'<path d="{shape}" fill="url(#{uid}rt)" stroke="{edge}" stroke-width="2" stroke-linejoin="round"/>')
        o.append(f'<path d="{tag_shape(x + 2, y + 2, w - 4, h - 4)}" fill="none" stroke="#FFF0C0" stroke-opacity="0.7" stroke-width="0.8"/>')
        o.append(filigree(x, y, w, h * 0.92, edge))
    elif cls == "aetherbound":
        # Brass frame round a glass lens; the glow behind the glyph is faint here and pulses in the glow overlay.
        defs += rad(f"{uid}ln", [(0, "#FFF8E2", 0.95), (0.55, "#E9DDB8", 0.8), (1, "#9C8A62", 0.9)], 0.42, 0.4, 0.62)
        defs += rad(f"{uid}lg", [(0, AETHER_GLOW, 0.55), (1, AETHER_GLOW, 0)], 0.5, 0.5, 0.5)
        lr = gs * 0.52
        o.append(f'<path d="{shape}" fill="url(#{uid}rt)" stroke="{edge}" stroke-width="2" stroke-linejoin="round"/>')
        o.append(f'<circle cx="{f(gcx)}" cy="{f(gcy)}" r="{f(lr + 1.6)}" fill="{lo}" stroke="{BRASS_LIGHT}" stroke-width="0.8"/>')
        o.append(f'<circle cx="{f(gcx)}" cy="{f(gcy)}" r="{f(lr)}" fill="url(#{uid}ln)" stroke="{INK}" stroke-width="0.7"/>')
        o.append(f'<circle cx="{f(gcx)}" cy="{f(gcy)}" r="{f(lr * 0.85)}" fill="url(#{uid}lg)"/>')
        o.append(f'<path d="M{f(gcx - lr * 0.6)},{f(gcy - lr * 0.35)} a{f(lr * 0.7)},{f(lr * 0.7)} 0 0,1 {f(lr * 0.55)},{f(-lr * 0.4)}" fill="none" stroke="#FFFFFF" stroke-opacity="0.8" stroke-width="0.9" stroke-linecap="round"/>')
    elif cls == "eldritch":
        # Black glass in a verdigris frame; a tiny drowned bell hangs below.
        defs += lin(f"{uid}gl", [(0, "#3A4248", 1), (0.35, mid, 1), (1, lo, 1)], 0, 0, 0.6, 1)
        o.append(drowned_bell(x + w / 2, y + h + 1.6, 1.7))
        o.append(f'<path d="{shape}" fill="{edge}" stroke="{INK}" stroke-width="2" stroke-linejoin="round"/>')
        o.append(f'<path d="{tag_shape(x + 2.4, y + 2.4, w - 4.8, h - 4.8)}" fill="url(#{uid}gl)" stroke="#2F6B5C" stroke-width="0.8"/>')
        o.append(f'<path d="M{f(x + 6)},{f(y + h * 0.3)} l{f(w * 0.22)},{f(-h * 0.08)}" stroke="#FFFFFF" stroke-opacity="0.3" stroke-width="1.2" stroke-linecap="round"/>')
        o.append(f'<circle cx="{f(gcx)}" cy="{f(gcy)}" r="{f(gs * 0.62)}" fill="none" stroke="{SIGIL_GLOW}" stroke-opacity="0.35" stroke-width="0.6"/>')
    else:
        raise ValueError(cls)
    # Hole: Hedge card is string-tied, so its hole has a brass eyelet; the others are plain punched holes.
    hx, hy, hr = x + w / 2, y + h * 0.12, w * 0.07
    eye = BRASS if cls == "hedge" else edge
    o.append(f'<circle cx="{f(hx)}" cy="{f(hy)}" r="{f(hr)}" fill="{INK}" stroke="{eye}" stroke-width="1"/>')
    n = RARITIES.index(cls) + 1
    rr = w * 0.045
    o += [rivet(rx, ry, rr, rv_fill) for rx, ry in rivet_points(n, x, y, w, h)]
    # Empty key plate, as on the brass tag, so tag_key_<n>.svg and bag_key_<n>.svg sit on it.
    # On the dark tags (iron, black glass) the plate is a pale inlay, so the brass key number still reads.
    plate = f'fill="#C9C3B6" fill-opacity="0.9" stroke="{edge}"' if cls in ("hexed", "eldritch") else f'fill="{INK}" fill-opacity="0.18" stroke="{lo}"'
    o.append(f'<rect x="{f(px)}" y="{f(py)}" width="{f(pw)}" height="{f(ph)}" rx="{f(ph * 0.3)}" {plate} stroke-width="0.9"/>')
    o.append(f'<path d="M{f(px + 1)},{f(py + ph)} H{f(px + pw)} V{f(py + 1)}" fill="none" stroke="{hi}" stroke-opacity="0.6" stroke-width="0.8"/>')
    return defs, "".join(o)


def rarity_glyph_markup(cls: str, gname: str, x: float, y: float, w: float, h: float) -> str:
    """The bag's glyph struck into a rarity tag: stamped (light lower-right edge under a dark fill) on card, tin and
    brass, scratched bright into iron, a dark silhouette on the Aetherbound lens, a lit sigil on the Eldritch glass."""
    _n, _hi, _mid, _lo, _edge, _rv, light, fill = RARITY[cls]
    gx, gy, gs = rarity_glyph_box(x, y, w, h)
    if cls == "eldritch":
        # A soft verdigris halo first, so the sigil reads as lit from within.
        return f'<g opacity="0.55">{glyph(gname, "#2F6B5C", gx, gy, gs, keyline="#2F6B5C", kw=1.4)}</g>' + glyph(gname, fill, gx, gy, gs)
    if cls == "hexed":
        return glyph(gname, light, gx + 0.6, gy + 0.6, gs) + glyph(gname, fill, gx, gy, gs)
    if cls == "aetherbound":
        return glyph(gname, fill, gx, gy, gs)
    return glyph(gname, light, gx + 0.7, gy + 0.7, gs) + glyph(gname, fill, gx, gy, gs)


def rarity_glow_markup(cls: str, x: float, y: float, w: float, h: float, uid: str) -> tuple[str, str]:
    """The pulsing layer (Aetherbound lens glow, Eldritch sigil light): drawn over the tag and under the glyph;
    the game pulses its alpha (4 s, Eldritch 6 s) and leaves it at rest with reduced motion."""
    gx, gy, gs = rarity_glyph_box(x, y, w, h)
    c = AETHER_GLOW if cls == "aetherbound" else SIGIL_GLOW
    defs = rad(f"{uid}pg", [(0, c, 0.85), (0.45, c, 0.4), (1, c, 0)], 0.5, 0.5, 0.5)
    r = gs * (0.56 if cls == "aetherbound" else 0.75)
    return defs, f'<circle cx="{f(gx + gs / 2)}" cy="{f(gy + gs / 2)}" r="{f(r)}" fill="url(#{uid}pg)"/>'


def _tag_doc(body: str, defs: str = "") -> str:
    return _x2(svg_doc(RTAG_W, RTAG_H, body, defs), RTAG_W, RTAG_H)


def rarity_tag_svg(cls: str) -> str:
    defs, body = rarity_tag_markup(cls, *TAG_BOX, f"r{cls}")
    return _tag_doc(body, defs)


def rarity_tag_glyph_svg(cls: str, gname: str) -> str:
    return _tag_doc(rarity_glyph_markup(cls, gname, *TAG_BOX))


def rarity_glow_svg(cls: str, on_bag: bool) -> str:
    if on_bag:
        defs, body = rarity_glow_markup(cls, TAG_X, TAG_Y, TAG_W, TAG_H, f"gb{cls}")
        return svg_doc(128, 128, body, defs)
    defs, body = rarity_glow_markup(cls, *TAG_BOX, f"gt{cls}")
    return _tag_doc(body, defs)


def rarity_bag_tag_svg(cls: str) -> str:
    """The class's tag on the bag's 128 x 128 canvas, covering the brass tag of bag_icon.svg and bag.png."""
    defs, body = rarity_tag_markup(cls, TAG_X, TAG_Y, TAG_W, TAG_H, f"rb{cls}")
    return svg_doc(128, 128, body, defs)


def rarity_bag_glyph_svg(cls: str, gname: str) -> str:
    return svg_doc(128, 128, rarity_glyph_markup(cls, gname, TAG_X, TAG_Y, TAG_W, TAG_H))


def _cord(d: str, cls: str, width: float) -> str:
    """A cord along path d in the class's drawstring: an Ink keyline, the cord, then its twist, braid or sheen."""
    c, shade, twist = DRAWSTRING[cls]
    o = []
    if cls == "aetherbound":
        o.append(f'<path d="{d}" fill="none" stroke="{AETHER_GLOW}" stroke-opacity="0.22" stroke-width="{f(width + 6)}" stroke-linecap="round"/>')
        o.append(f'<path d="{d}" fill="none" stroke="{AETHER_GLOW}" stroke-opacity="0.3" stroke-width="{f(width + 3)}" stroke-linecap="round"/>')
    o.append(f'<path d="{d}" fill="none" stroke="{INK}" stroke-width="{f(width + 2)}" stroke-linecap="round" stroke-linejoin="round"/>')
    o.append(f'<path d="{d}" fill="none" stroke="{c}" stroke-width="{f(width)}" stroke-linecap="round" stroke-linejoin="round"/>')
    if cls == "hedge":    # twisted twine: short diagonal dashes
        o.append(f'<path d="{d}" fill="none" stroke="{shade}" stroke-width="{f(width * 0.8)}" stroke-dasharray="0.9 1.6"/>')
    elif cls == "tinkered":  # waxed: a gloss line
        o.append(f'<path d="{d}" fill="none" stroke="{twist}" stroke-opacity="0.8" stroke-width="{f(width * 0.28)}" stroke-linecap="round"/>')
    elif cls == "hexed":   # braid: two offset dash trains
        o.append(f'<path d="{d}" fill="none" stroke="{twist}" stroke-width="{f(width * 0.7)}" stroke-dasharray="1.6 1.6"/>')
        o.append(f'<path d="{d}" fill="none" stroke="{shade}" stroke-width="{f(width * 0.35)}" stroke-dasharray="1.6 1.6" stroke-dashoffset="1.6"/>')
    elif cls == "gilded":  # gold cord: dark twist and a bright sheen
        o.append(f'<path d="{d}" fill="none" stroke="{shade}" stroke-width="{f(width * 0.7)}" stroke-dasharray="1 2"/>')
        o.append(f'<path d="{d}" fill="none" stroke="{twist}" stroke-opacity="0.8" stroke-width="{f(width * 0.25)}" stroke-linecap="round"/>')
    elif cls == "aetherbound":
        o.append(f'<path d="{d}" fill="none" stroke="#FFFFFF" stroke-opacity="0.8" stroke-width="{f(width * 0.3)}" stroke-linecap="round"/>')
    elif cls == "eldritch":  # tar sheen
        o.append(f'<path d="{d}" fill="none" stroke="{twist}" stroke-opacity="0.7" stroke-width="{f(width * 0.25)}" stroke-dasharray="4 3" stroke-linecap="round"/>')
    return "".join(o)


def _knot(cx: float, cy: float, r: float, cls: str) -> str:
    c, shade, twist = DRAWSTRING[cls]
    return (f'<circle cx="{f(cx)}" cy="{f(cy)}" r="{f(r)}" fill="{c}" stroke="{INK}" stroke-width="1.4"/>'
            f'<path d="M{f(cx - r * 0.6)},{f(cy - r * 0.2)} q{f(r * 0.6)},{f(r * 0.9)} {f(r * 1.2)},{f(0)}" fill="none" stroke="{shade}" stroke-width="1"/>'
            f'<path d="M{f(cx - r * 0.4)},{f(cy - r * 0.6)} q{f(r * 0.5)},{f(-r * 0.2)} {f(r * 0.9)},{f(r * 0.2)}" fill="none" stroke="{twist}" stroke-opacity="0.8" stroke-width="0.8"/>')


def rarity_drawstring_svg(cls: str) -> str:
    """The class's drawstring on the bag's 128 x 128 canvas: neck band, toggle or knot, and the cord to the tag.
    It covers the leather drawcord and brass toggle of bag_icon.svg and bag.png."""
    c, shade, twist = DRAWSTRING[cls]
    hole = (TAG_X + TAG_W / 2, TAG_Y + TAG_H * 0.12)
    o = []
    # Neck band: the gathered cord round the neck, drawn as two turns of cord over the band shape.
    o.append(f'<path d="{NECK}" fill="{shade}" stroke="{INK}" stroke-width="2.4" stroke-linejoin="round"/>')
    o.append(_cord("M42,38.5 C54,44.5 74,44.5 86,38.5", cls, 3.2))
    o.append(_cord("M41,42.5 C54,48.5 74,48.5 87,42.5", cls, 3.2))
    cord = f"M84,42 C96,46 {f(hole[0] + 1)},{f(hole[1] - 10)} {f(hole[0])},{f(hole[1] - 1)}"
    if cls == "hedge":
        # String-tied: the twine runs through the hole and loops back.
        o.append(_cord(cord, cls, 2.4))
        o.append(_cord(f"M{f(hole[0])},{f(hole[1])} c-4,-2 -6,-8 -4,-11", cls, 1.8))
        o.append(_knot(84.5, 42.5, 5.6, cls))
        o.append(_cord("M83,47 q-2,4 -1,8 M86,47 q2,3 2,7", cls, 1.6))  # loose ends of a tied bow
    elif cls == "tinkered":
        o.append(_cord(cord, cls, 2.6))
        o.append(f'<rect x="79.5" y="36.5" width="10" height="12" rx="1.5" fill="#A8ADB3" stroke="{INK}" stroke-width="2"/>'
                 f'<path d="M80.5,40 h8 M80.5,44 h8" stroke="#5D6168" stroke-width="1"/><path d="M81.5,38 v9" stroke="#E3E6EA" stroke-width="0.9"/>')
    elif cls == "hexed":
        o.append(_cord(cord, cls, 2.8))
        o.append(_knot(84.5, 42.5, 6, cls))
        # Knot charm: a little iron hex nut on a short cord.
        o.append(_cord("M81,46 q-3,5 -2,10", cls, 1.4))
        nut = [(79 + 4 * math.cos(math.radians(60 * i)), 60 + 4 * math.sin(math.radians(60 * i))) for i in range(6)]
        o.append(f'<polygon points="{pts_str(nut)}" fill="#3A3A40" stroke="{INK}" stroke-width="1.2"/><circle cx="79" cy="60" r="1.6" fill="{INK}" stroke="#8F897C" stroke-width="0.6"/>')
    elif cls == "gilded":
        o.append(_cord(cord, cls, 2.8))
        o.append(f'<ellipse cx="84.5" cy="42.5" rx="5.5" ry="6.5" fill="#D9B45A" stroke="{INK}" stroke-width="2"/>'
                 f'<path d="M80,42.5 h9" stroke="#7A5A1A" stroke-width="1.2"/><ellipse cx="83" cy="40" rx="1.6" ry="2" fill="#FFF0C0" fill-opacity="0.8"/>')
        # Short tassel under the toggle.
        o.append("".join(f'<path d="M{f(83 + k)},{f(48.5)} l{f(k * 0.4 - 0.6)},6" stroke="#D9B45A" stroke-width="1"/>' for k in range(4)))
    elif cls == "aetherbound":
        o.append(_cord(cord, cls, 2.2))
        o.append(f'<circle cx="84.5" cy="42.5" r="8" fill="{AETHER_GLOW}" fill-opacity="0.25"/>'
                 f'<circle cx="84.5" cy="42.5" r="5.8" fill="#B08D46" stroke="{INK}" stroke-width="1.8"/>'
                 f'<circle cx="84.5" cy="42.5" r="3.4" fill="#FFF8E2" stroke="#5E4720" stroke-width="0.8"/>'
                 f'<circle cx="83.4" cy="41.4" r="1" fill="#FFFFFF"/>')
    elif cls == "eldritch":
        o.append(_cord(cord, cls, 3))
        # Witch's knots: a big knot at the neck and small loops along the cord.
        o.append(_knot(84.5, 42.5, 6.4, cls))
        for t in (0.35, 0.7):
            px, py = bezier((84, 42), (96, 46), (hole[0] + 1, hole[1] - 10), (hole[0], hole[1] - 1), t)
            o.append(f'<circle cx="{f(px)}" cy="{f(py)}" r="2.6" fill="{c}" stroke="{INK}" stroke-width="1"/>'
                     f'<path d="M{f(px - 1.6)},{f(py)} a1.6,1.6 0 1,1 3.2,0" fill="none" stroke="{twist}" stroke-width="0.7"/>')
    return svg_doc(128, 128, "".join(o))


def bezier(p0, p1, p2, p3, t: float) -> tuple[float, float]:
    mt = 1 - t
    return tuple(mt ** 3 * p0[i] + 3 * mt * mt * t * p1[i] + 3 * mt * t * t * p2[i] + t ** 3 * p3[i] for i in range(2))


# Reveal flash: one-shot CPUParticles2D scene per class, centred on the bag, intensity rising with rarity.
def reveal_scenes() -> dict[str, str]:
    from gen_vfx import Scene, burst, col
    out = {}
    for i, cls in enumerate(RARITIES):
        _n, hi, mid, lo, edge, rv, light, _gf = RARITY[cls]
        k = i / 5.0  # 0 for Hedge to 1 for Eldritch
        tone = SIGIL_GLOW if cls == "eldritch" else (AETHER_GLOW if cls == "aetherbound" else hi)
        s = Scene()
        # Flash disc behind the bag: brighter and larger with rarity.
        flash_a, flash_s = 0.35 + 0.5 * k, 0.8 + 1.0 * k
        # The disc and the murk draw behind the bag when the scene is the bag's sibling or child; the particles draw in front.
        s.node("Flash", "Sprite2D", texture=s.tex("dot_soft"), modulate=f"Color({col(tone, 0)})", scale="Vector2(0.2, 0.2)", z_index="-1")
        tracks = [("Flash:scale", [0, 0.12, 0.5 + 0.3 * k], ["Vector2(0.2, 0.2)", f"Vector2({flash_s * 4:g}, {flash_s * 4:g})", f"Vector2({flash_s * 5:g}, {flash_s * 5:g})"]),
                  ("Flash:modulate", [0, 0.08, 0.5 + 0.3 * k], [f"Color({col(tone, 0)})", f"Color({col(tone, flash_a)})", f"Color({col(tone, 0)})"])]
        if i >= 1:  # an expanding ring from Tinkered up
            s.node("Ring", "Sprite2D", texture=s.tex("ring"), modulate=f"Color({col(tone, 0.9)})", scale="Vector2(0.2, 0.2)")
            r1 = 0.8 + 0.8 * k
            tracks += [("Ring:scale", [0, 0.35 + 0.25 * k], ["Vector2(0.2, 0.2)", f"Vector2({r1:g}, {r1:g})"]),
                       ("Ring:modulate", [0, 0.35 + 0.25 * k], [f"Color({col(tone, 0.6 + 0.3 * k)})", f"Color({col(tone, 0)})"])]
        s.anim("reveal", 0.6 + 0.6 * k, tracks)
        if cls == "hedge":
            burst(s, "Dust", "puff", 6, 0.5, (40, 80), [(0, "#C9B48A", 0.45), (1, "#C9B48A", 0)], scale=(0.4, 0.7), damping=(120, 160), radius=30)
            burst(s, "Flecks", "dot_soft", 8, 0.5, (110, 180), [(0, "#FFFFFF", 1), (0.3, "#E8DAB8", 1), (1, "#A89268", 0)], scale=(0.3, 0.5), gravity=(0, 260))
        if cls == "tinkered":
            burst(s, "Sparks", "spark", 12, 0.4, (180, 300), [(0, "#FFFFFF", 1), (0.4, hi, 1), (1, mid, 0)], scale=(0.25, 0.45), gravity=(0, 400), align=True)
            burst(s, "Glints", "star4", 6, 0.45, (30, 70), [(0, "#FFFFFF", 0.9), (1, hi, 0)], scale=(0.3, 0.5), radius=24, angular=(-160, 160))
        if cls == "hexed":
            burst(s, "Sparks", "spark", 14, 0.45, (160, 280), [(0, "#E6E0D2", 1), (0.5, edge, 1), (1, lo, 0)], scale=(0.25, 0.45), gravity=(0, 380), align=True)
            burst(s, "Smoke", "puff", 8, 0.8, (30, 70), [(0, "#26262B", 0.7), (1, "#3A3A40", 0)], scale=(0.6, 1.1), gravity=(0, -60), radius=18, damping=(40, 60))
            s.node("Hex", "Sprite2D", texture=s.tex("hex_glow"), modulate=f"Color({col(edge, 0.5)})", scale="Vector2(0.5, 0.5)")
        if cls == "gilded":
            burst(s, "Sparks", "spark", 22, 0.55, (220, 380), [(0, "#FFFFFF", 1), (0.3, "#FFF0C0", 1), (1, mid, 0)], scale=(0.3, 0.5), gravity=(0, 360), align=True)
            burst(s, "Glints", "star4", 10, 0.7, (40, 110), [(0, "#FFFFFF", 1), (1, hi, 0)], scale=(0.4, 0.8), radius=36, angular=(-180, 180))
        if cls == "aetherbound":
            burst(s, "Rays", "spark", 12, 0.5, (420, 600), [(0, "#FFFFFF", 0), (0.12, AETHER_GLOW, 0.9), (1, AETHER_GLOW, 0)], scale=(0.8, 1.3),
                  align=True, damping=(700, 900), shrink=False)
            burst(s, "Motes", "dot_soft", 26, 1.0, (40, 110), [(0, "#FFF8E2", 1), (0.6, AETHER_GLOW, 0.8), (1, AETHER_GLOW, 0)], scale=(0.25, 0.5),
                  gravity=(0, -90), radius=40, damping=(20, 40))
            burst(s, "Glints", "star4", 14, 0.8, (60, 140), [(0, "#FFFFFF", 1), (1, AETHER_GLOW, 0)], scale=(0.4, 0.9), radius=30, angular=(-200, 200))
        if cls == "eldritch":
            # Motes drawn in from a wide ring towards the bag before the burst.
            burst(s, "Implode", "dot_soft", 24, 0.35, (0, 0), [(0, SIGIL_GLOW, 0), (0.5, SIGIL_GLOW, 0.8), (1, "#5FA58E", 0)], scale=(0.3, 0.5),
                  radius=100, shrink=False)
            s.nodes[-1] += "radial_accel_min = -900.0\nradial_accel_max = -700.0\n"
            burst(s, "Bubbles", "ring", 18, 1.1, (40, 120), [(0, SIGIL_GLOW, 0.9), (1, "#5FA58E", 0)], scale=(0.05, 0.12), gravity=(0, -160),
                  radius=36, damping=(10, 30), shrink=False)
            burst(s, "Motes", "dot_soft", 30, 1.1, (60, 160), [(0, "#FFFFFF", 1), (0.4, SIGIL_GLOW, 0.9), (1, "#2F6B5C", 0)], scale=(0.25, 0.5),
                  radius=30, damping=(40, 70))
            burst(s, "Glints", "star4", 16, 0.9, (80, 170), [(0, "#FFFFFF", 1), (1, SIGIL_GLOW, 0)], scale=(0.4, 1.0), radius=26, angular=(-160, 160))
            s.node("Murk", "Sprite2D", texture=s.tex("hex_glow"), modulate=f"Color({col('#0A0C10', 0.55)})", scale="Vector2(1.2, 1.2)", z_index="-2")
        out[f"reveal_{cls}"] = s.text("BagReveal" + _n.replace(" ", ""))
    return out


# Reveal stings: 44.1 kHz 16-bit mono, at most 1.2 s, each class louder, longer and busier than the last.
SR = 44100
CHIME_SCALE = [587.33, 698.46, 783.99, 880.0, 1046.5, 1174.66]  # D minor pentatonic upward from D5, the Night music's key


def _t(d: float):
    import numpy as np
    return np.arange(int(SR * d)) / SR


def _chime(freq: float, d: float, decay: float, bright: float = 0.35):
    import numpy as np
    t = _t(d)
    out = np.zeros_like(t)
    for ratio, amp in ((1, 1.0), (2.0, 0.45), (3.01, bright * 0.6), (4.2, bright * 0.35), (5.43, bright * 0.2)):
        out += amp * np.sin(2 * np.pi * freq * ratio * t) * np.exp(-t * ratio ** 0.6 / decay)
    return out * np.clip(t / 0.002, 0, 1)


def _metal(freqs: list[float], d: float, decay: float, seed: int):
    """Inharmonic metal strike (tick, clink, ring): a few partials with slightly random phases."""
    import numpy as np
    t = _t(d)
    r = np.random.default_rng(seed)
    out = np.zeros_like(t)
    for i, fr in enumerate(freqs):
        out += np.sin(2 * np.pi * fr * t + r.uniform(0, 6.28)) * np.exp(-t / (decay / (1 + 0.4 * i))) / (1 + 0.5 * i)
    return out * np.clip(t / 0.0008, 0, 1)


def _noise_band(d: float, lo: float, hi: float, seed: int):
    import numpy as np
    n = int(SR * d)
    spec = np.fft.rfft(np.random.default_rng(seed).uniform(-1, 1, n))
    fr = np.fft.rfftfreq(n, 1 / SR)
    spec[(fr < lo) | (fr > hi)] = 0
    return np.fft.irfft(spec, n)


def _toll(freq: float, d: float, decay: float, wobble: float = 0.0):
    """Church-bell partials (hum, prime, minor third, fifth, nominal) for the deep bells."""
    import numpy as np
    t = _t(d)
    out = np.zeros_like(t)
    vib = 1 + wobble * np.sin(2 * np.pi * 3.1 * t)
    for ratio, amp, dk in ((0.5, 0.8, 1.4), (1, 1.0, 1.0), (1.19, 0.5, 0.7), (1.5, 0.35, 0.6), (2.0, 0.45, 0.5), (2.66, 0.15, 0.35)):
        ph = 2 * np.pi * np.cumsum(freq * ratio * vib) / SR
        out += amp * np.sin(ph) * np.exp(-t / (decay * dk))
    return out * np.clip(t / 0.004, 0, 1)


def reveal_sting(cls: str):
    import numpy as np
    i = RARITIES.index(cls)
    total = REVEAL_SECONDS[cls]
    buf = np.zeros(int(SR * total))

    def put(x, at: float, gain: float) -> None:
        s = int(at * SR)
        n = min(len(x), len(buf) - s)
        if n > 0:
            buf[s:s + n] += x[:n] * gain

    gap = 0.11 - 0.008 * i  # chimes come quicker as rarity rises
    if cls == "hedge":
        flick = _noise_band(0.05, 2500, 9000, 1) * np.exp(-_t(0.05) / 0.012)
        put(flick / (np.max(np.abs(flick)) + 1e-9), 0, 0.6)
        put(_chime(CHIME_SCALE[0] / 2, 0.55, 0.22, 0.2), 0.04, 0.8)
    elif cls == "tinkered":
        put(_metal([3100, 4700, 6900], 0.08, 0.02, 2), 0, 0.5)
        for k in range(2):
            put(_chime(CHIME_SCALE[k], 0.6, 0.2), 0.05 + k * gap, 0.6)
    elif cls == "hexed":
        put(_metal([1180, 1890, 2770, 3900], 0.2, 0.06, 3), 0, 0.55)
        for k, fr in enumerate((CHIME_SCALE[0], CHIME_SCALE[1], CHIME_SCALE[3])):  # a minor triad: D, F, A
            put(_chime(fr, 0.65, 0.22), 0.06 + k * gap, 0.55)
        whisper = _noise_band(0.6, 900, 3200, 4) * np.sin(np.pi * np.clip(_t(0.6) / 0.6, 0, 1)) ** 2
        whisper *= 1 + 0.5 * np.sin(2 * np.pi * 7 * _t(0.6))
        put(whisper / (np.max(np.abs(whisper)) + 1e-9), 0.25, 0.12)
    elif cls == "gilded":
        put(_metal([880, 1405, 2093, 2960, 4110], 0.5, 0.18, 5), 0, 0.5)
        for k in range(4):
            put(_chime(CHIME_SCALE[k], 0.6, 0.24, 0.45), 0.05 + k * gap, 0.55)
        for k, fr in enumerate(CHIME_SCALE[2:] + [1396.91, 1760.0]):  # short flourish: a quick run up
            put(_chime(fr, 0.35, 0.12, 0.5), 0.05 + 4 * gap + k * 0.035, 0.3)
    elif cls == "aetherbound":
        put(_chime(2349.3, 0.9, 0.45, 0.15), 0, 0.35)  # glass ring: pure, high, long
        put(_metal([2349.3 * 2.76, 2349.3 * 5.4], 0.3, 0.12, 6), 0, 0.12)
        for k in range(5):
            put(_chime(CHIME_SCALE[k], 0.7, 0.26, 0.4), 0.04 + k * gap, 0.5)
        put(_toll(146.83, 0.75, 0.5), 0.04 + 5 * gap, 0.55)  # soft bell toll on D3
    elif cls == "eldritch":
        hum_t = _t(total)
        hum = (np.sin(2 * np.pi * 55 * hum_t) + 0.5 * np.sin(2 * np.pi * 82.4 * hum_t + 1) + 0.25 * np.sin(2 * np.pi * 110.6 * hum_t))
        hum *= np.clip(hum_t / 0.35, 0, 1) * np.clip((total - hum_t) / 0.15, 0, 1) * (1 + 0.15 * np.sin(2 * np.pi * 4.3 * hum_t))
        put(hum, 0, 0.18)
        for k in range(6):  # six chimes sinking in pitch, each one bending down as it rings
            fr = CHIME_SCALE[5 - k]
            d = 0.6
            t = _t(d)
            bend = fr * (1 - 0.06 * t / d)
            ph = 2 * np.pi * np.cumsum(bend) / SR
            c = (np.sin(ph) + 0.4 * np.sin(2 * ph) + 0.2 * np.sin(3.01 * ph)) * np.exp(-t / 0.2) * np.clip(t / 0.002, 0, 1)
            put(c, k * gap, 0.5)
        under = _toll(73.42, 0.75, 0.6, wobble=0.008)  # deep underwater bell on D2, muffled
        a = 0.08
        for _ in range(3):  # three passes of a one-pole low-pass
            y = np.zeros_like(under)
            acc = 0.0
            for n_, v in enumerate(under):
                acc += a * (v - acc)
                y[n_] = acc
            under = y
        put(under / (np.max(np.abs(under)) + 1e-9), 6 * gap - 0.05, 0.9)
    peak_db = -6.0 + i  # rising loudness: Hedge peaks at -6 dB, Eldritch at -1 dB
    buf = buf / (np.max(np.abs(buf)) + 1e-9) * 10 ** (peak_db / 20)
    fade = int(0.03 * SR)
    buf[-fade:] *= np.linspace(1, 0, fade)
    return buf


def write_wav(rel: str, data) -> None:
    import wave
    import numpy as np
    p = ROOT / rel
    p.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(p), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((np.clip(data, -1, 1) * 32767).astype("<i2").tobytes())


def write_rarity() -> None:
    glyphs = sorted({s[4] for s in STYLES.values()})
    for cls in RARITIES:
        base = f"{OUT}/rarity/{cls}"
        write(f"{base}/tag.svg", rarity_tag_svg(cls))
        write(f"{base}/bag_tag.svg", rarity_bag_tag_svg(cls))
        write(f"{base}/drawstring.svg", rarity_drawstring_svg(cls))
        for g in glyphs:
            write(f"{base}/tag_glyph_{g}.svg", rarity_tag_glyph_svg(cls, g))
            write(f"{base}/bag_glyph_{g}.svg", rarity_bag_glyph_svg(cls, g))
        if cls in GLOW_CLASSES:
            write(f"{base}/tag_glow.svg", rarity_glow_svg(cls, False))
            write(f"{base}/bag_glow.svg", rarity_glow_svg(cls, True))
        write_wav(f"assets/sfx/bags/reveal_{cls}.wav", reveal_sting(cls))
    for name, text in reveal_scenes().items():
        write(f"assets/vfx/bags/{name}.tscn", text)


# ------------------------------------------------------------------ lookup table

def table_tres() -> str:
    def d(sid: str) -> str:
        name, cloth, src, pat, gname = STYLES[sid]
        return (f'&"{sid}": {{\n"name": "{name}",\n"cloth": "{cloth}",\n'
                f'"pattern_colour": "{pattern_colour(cloth)}",\n"okabe_ito": "{src}",\n"pattern": "{pat}",\n"glyph": "{gname}"\n}}')
    styles = ",\n".join(d(s) for s in STYLES)
    groups = ", ".join(f'&"{g}": &"{s}"' for g, s in GROUPS.items())
    order = ", ".join(f'&"{s}"' for s in STYLES)
    rects = {d: glyph_rect(d) for d in DICE}
    anchors = ", ".join(f'&"{d}": Rect2({r[0]}, {r[1]}, {r[2]}, {r[2]})' for d, r in rects.items())
    return (
        '[gd_resource type="Resource" script_class="DiceBagArt" format=3]\n\n'
        '[ext_resource type="Script" path="res://ui/fight/dice_bag_art.gd" id="1_bag"]\n\n'
        "[resource]\n"
        'script = ExtResource("1_bag")\n'
        f"styles = Dictionary[StringName, Dictionary]({{\n{styles}\n}})\n"
        f"groups = Dictionary[StringName, StringName]({{{groups}}})\n"
        f"style_order = Array[StringName]([{order}])\n"
        f'wear_levels = PackedStringArray({", ".join(chr(34) + w + chr(34) for w in WEAR)})\n'
        f"die_glyph_rect = Dictionary[StringName, Rect2]({{{anchors}}})\n"
        f'pip_alpha = PackedFloat32Array({", ".join(str(a) for a in PIP_ALPHA)})\n'
    )


def main() -> None:
    import sys
    write_rarity()
    if "--rarity-only" in sys.argv[1:]:
        print(f"{len(RARITIES)} rarity classes written")
        return
    JOBS.mkdir(parents=True, exist_ok=True)
    jobs = []
    for sid in STYLES:
        base = f"{OUT}/bags/{sid}"
        write(f"{base}/bag_icon.svg", bag_svg(sid))
        write(f"{base}/tag.svg", tag_svg(sid))
        write(f"{base}/die_glyph.svg", die_glyph_svg(sid))
        for die in DICE:
            write(f"{base}/edge_{die}.svg", edge_svg(sid, die))
        src = JOBS / f"bag_{sid}.svg"
        src.write_text(bag_svg(sid, painterly=True))
        jobs.append({"in": str(src), "out": str(ROOT / base / "bag.png"), "w": 256, "h": 256})
    for level in WEAR[1:]:
        write(f"{OUT}/wear/bag_{level}.svg", bag_wear_svg(level))
        for die in DICE:
            write(f"{OUT}/wear/{die}_{level}.svg", die_wear_svg(die, level))
    write(f"{OUT}/marks/weight_plug.svg", weight_plug_svg())
    for n in KEYS:
        write(f"{OUT}/keys/bag_key_{n}.svg", bag_key_svg(n))
        write(f"{OUT}/keys/tag_key_{n}.svg", tag_key_svg(n))
    write("data/art/dice_bag_art.tres", table_tres())
    (JOBS / "jobs.json").write_text(json.dumps(jobs))
    print(f"{len(STYLES)} bag styles written; render the sprites with: node tools/art/render_batch.js {JOBS / 'jobs.json'}")


if __name__ == "__main__":
    main()
