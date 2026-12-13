"""Tabletop HUD art: the table surface, dice-group spots, dice and die faces.

Run: python3 tools/art/gen_tabletop.py && node tools/art/render_batch.js /tmp/bb_tabletop/jobs.json
     python3 tools/art/gen_tabletop.py --finish   (makes the table strip seamless; run after rendering)
     python3 tools/art/gen_tabletop.py --tres   (writes the dice SpriteFrames .tres files)

The HUD is a flat workbench seen from above (docs/art-audio-guide.md section 21).

Paths match the tabletop HUD code (PR 70, ui/fight/table_top.gd and die_view.gd):

- Table: res://assets/ui/hud/table_surface.svg, 1920 x 320 at 1x. Painted
  (SVG with paint filters, rasterised, made seamless left to right) and then
  wrapped as an embedded image in an SVG, which Godot's importer reads.
- Dice trays: res://assets/ui/hud/dice_tray_<group id>.svg, 240 x 240 at
  1x: a brass-rimmed baize well with a chalk circle and the group's sigil on a
  tag. dice_tray.svg is the plain fallback.
- Landed faces: res://assets/ui/hud/dice/<category>/<token>.svg, 160 x 160:
  the die body (flat vector, no filters) with the face in its window. The
  category is d2, d4, d6, d8, d10 or d12 (the die's face count); the token is
  the sim's face label: 1-9, essence, essence_<element>, motion, ward, star,
  crack, blank.
- Tumble: res://assets/ui/hud/dice/<category>/tumble_0..3.png, landed.png
  (no face) and frames.tres, 160 x 160 at 2x, painted. The die's centre is
  the canvas centre in every frame.
- Face icons: res://assets/ui/hud/dice/faces/<token>.svg, 80 x 80 at 2x,
  face only, for the Tray and for drawing on landed.png.
"""
from __future__ import annotations

import json
import math
import random
import sys
from pathlib import Path

from gen_hud import ELEMENT_COLOURS, ELEMENT_ICONS
from svgkit import BONE, BRASS, BRASS_DARK, BRASS_DEEP, BRASS_LIGHT, INK, ROOT, f, svg_doc, write

TMP = Path("/tmp/bb_tabletop")
TABLE_W, TABLE_H = 1920, 320
TABLE_BLEND = 128  # rendered past the right edge, then cross-faded into the left edge (finish_table)
DIE = 160          # die canvas at 2x
FACE = 80          # face icon canvas at 2x
WINDOW_R = 33      # radius of the enamel window on every landed die (2x)
SPOT = 240         # dice spot at 1x

ENAMEL = "#17131D"
STAR_GOLD = "#F2C14E"
WARD_STEEL = "#B9C7D6"
MOTION_TEAL = "#7FD6C8"

# Die id -> (material id, body colours: light, mid, dark, edge). Materials are
# the guide's section 9 table; the material id also names the dice sounds.
DICE = {
    "cog_d4": ("iron", ("#7A7780", "#3B3A3F", "#1F1E23", "#0B0B0E")),
    "brass_d6": ("brass", ("#F0D696", BRASS, BRASS_DARK, BRASS_DEEP)),
    "copper_d8": ("copper", ("#E0A070", "#B0643A", "#6E3A1E", "#2E1A0E")),
    "witchbone_d10": ("bone", ("#F3ECDC", "#D6CAB0", "#9A8B70", "#3E3628")),
    "moon_d12": ("moonstone", ("#F4F7FB", "#C9D3E0", "#8496B5", "#2E3648")),
    "bent_coin_d2": ("coin", ("#E2D7B6", "#A89770", "#5C5038", "#221D12")),
}
TUMBLE_FRAMES = 4
TUMBLE_FPS = 8.0   # 4 frames at 8 fps = 0.5 s, then the landed frame

# Die id -> category folder (the die's face count), as AssetLookup.dice_category.
CATEGORY = {"bent_coin_d2": "d2", "cog_d4": "d4", "brass_d6": "d6", "copper_d8": "d8", "witchbone_d10": "d10",
            "moon_d12": "d12"}
HUD = "assets/ui/hud"
DICE_DIR = "assets/ui/hud/dice"

GROUPS = ["firebox", "pantry", "cellar", "carillon", "wick", "ledger", "seal", "sluice", "flock", "undertow",
          "satchel_starter"]


# ------------------------------------------------------------------ helpers

def mix(a: str, b: str, t: float) -> str:
    ca = [int(a.lstrip("#")[i:i + 2], 16) for i in (0, 2, 4)]
    cb = [int(b.lstrip("#")[i:i + 2], 16) for i in (0, 2, 4)]
    return "#" + "".join(f"{round(x + (y - x) * t):02X}" for x, y in zip(ca, cb))


def poly(pts) -> str:
    return "M " + " L ".join(f"{f(x)} {f(y)}" for x, y in pts) + " Z"


def ngon(cx: float, cy: float, r: float, n: int, start: float = -90.0) -> list[tuple[float, float]]:
    return [(cx + r * math.cos(math.radians(start + 360 * i / n)), cy + r * math.sin(math.radians(start + 360 * i / n)))
            for i in range(n)]


def paint_filter(fid: str, seed: int, disp: float = 3.0, grain: float = 0.5) -> str:
    return (f'<filter id="{fid}" x="-10%" y="-10%" width="120%" height="120%">'
            f'<feTurbulence type="fractalNoise" baseFrequency="0.04" numOctaves="2" seed="{seed}" result="n"/>'
            f'<feDisplacementMap in="SourceGraphic" in2="n" scale="{f(disp)}" xChannelSelector="R" yChannelSelector="G" result="d"/>'
            f'<feTurbulence type="fractalNoise" baseFrequency="{f(grain)}" numOctaves="2" seed="{seed}" result="g"/>'
            f'<feColorMatrix in="g" type="matrix" values="0 0 0 0 0.05  0 0 0 0 0.05  0 0 0 0 0.08  0 0 0 -1.6 1.0" result="ga"/>'
            f'<feComposite in="ga" in2="d" operator="in" result="grain"/>'
            f'<feComposite in="grain" in2="d" operator="over"/></filter>')


# ------------------------------------------------------------------ table

def table_svg() -> str:
    """Worn walnut planks running left to right, brass rail along the top,
    brass straps every 480 px, faint chalk runes and wax. Every feature repeats
    on a 480 px period or sits inside one, so the 1920 px strip is seamless."""
    W, H = TABLE_W + TABLE_BLEND, TABLE_H
    defs = (
        # wood grain: stretched noise, stitched so the left and right edges meet
        f'<filter id="grain" x="0" y="0" width="100%" height="100%" filterUnits="userSpaceOnUse">'
        f'<feTurbulence type="fractalNoise" baseFrequency="0.0026 0.09" numOctaves="4" seed="11" stitchTiles="stitch" result="t"/>'
        f'<feColorMatrix in="t" type="matrix" values="0 0 0 0 0.16  0 0 0 0 0.10  0 0 0 0 0.06  0 0 0 1.25 -0.5"/></filter>'
        f'<filter id="blot" x="0" y="0" width="100%" height="100%" filterUnits="userSpaceOnUse">'
        f'<feTurbulence type="fractalNoise" baseFrequency="0.008" numOctaves="3" seed="5" stitchTiles="stitch" result="t"/>'
        f'<feColorMatrix in="t" type="matrix" values="0 0 0 0 0.02  0 0 0 0 0.03  0 0 0 0 0.04  0 0 0 1.4 -0.6"/></filter>'
        f'<filter id="chalk" x="-5%" y="-5%" width="110%" height="110%">'
        f'<feTurbulence type="fractalNoise" baseFrequency="0.9" numOctaves="1" seed="3" result="c"/>'
        f'<feComposite in="SourceGraphic" in2="c" operator="in"/></filter>'
        f'<linearGradient id="wood" x1="0" y1="0" x2="0" y2="1">'
        f'<stop offset="0" stop-color="#3A2A1E"/><stop offset="0.5" stop-color="#33251A"/><stop offset="1" stop-color="#251A13"/></linearGradient>'
        f'<linearGradient id="rail" x1="0" y1="0" x2="0" y2="1">'
        f'<stop offset="0" stop-color="{BRASS_LIGHT}"/><stop offset="0.35" stop-color="{BRASS}"/>'
        f'<stop offset="0.8" stop-color="{BRASS_DARK}"/><stop offset="1" stop-color="{BRASS_DEEP}"/></linearGradient>'
        f'<linearGradient id="strap" x1="0" y1="0" x2="1" y2="0">'
        f'<stop offset="0" stop-color="{BRASS_DARK}"/><stop offset="0.4" stop-color="#8E733C"/><stop offset="1" stop-color="{BRASS_DEEP}"/></linearGradient>'
        f'<radialGradient id="vig" cx="0.5" cy="0.55" r="0.75"><stop offset="0.6" stop-color="#000" stop-opacity="0"/>'
        f'<stop offset="1" stop-color="#000" stop-opacity="0.35"/></radialGradient>'
        f'<linearGradient id="shade" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#000" stop-opacity="0.45"/>'
        f'<stop offset="0.12" stop-color="#000" stop-opacity="0"/><stop offset="0.85" stop-color="#000" stop-opacity="0"/>'
        f'<stop offset="1" stop-color="#000" stop-opacity="0.35"/></linearGradient>'
        + paint_filter("paint", 21, 2.0, 0.6)
    )
    body = [f'<rect width="{W}" height="{H}" fill="url(#wood)"/>',
            f'<rect width="{W}" height="{H}" filter="url(#grain)"/>',
            f'<rect width="{W}" height="{H}" filter="url(#blot)"/>']
    # plank seams: four planks, each seam a dark groove with a faint lit lip
    top = 26
    ph = (H - top) / 4
    for k in range(1, 4):
        y = top + ph * k + (k - 2) * 3
        body.append(f'<rect x="0" y="{f(y - 1.5)}" width="{W}" height="3" fill="#120C08" opacity="0.8"/>')
        body.append(f'<rect x="0" y="{f(y + 1.5)}" width="{W}" height="1" fill="#6A4E36" opacity="0.35"/>')
    # per 480 px period: plank butt joints, pegs, a brass strap, knots, chalk, wax
    deco = []
    for p in range(W // 480 + 1):
        x0 = p * 480
        r = random.Random(7 + p % 4)  # the period after the last repeats the first, for the seam blend
        for k in range(4):
            y0 = top + ph * k
            bx = x0 + 120 + ((k * 157) % 360)
            deco.append(f'<rect x="{f(bx)}" y="{f(y0 + 2)}" width="2.5" height="{f(ph - 4)}" fill="#120C08" opacity="0.7"/>')
            for dy in (0.3, 0.7):
                deco.append(f'<circle cx="{f(bx + 9)}" cy="{f(y0 + ph * dy)}" r="3" fill="#1A120C"/>'
                            f'<circle cx="{f(bx + 8.4)}" cy="{f(y0 + ph * dy - 0.6)}" r="1.6" fill="#5A422E" opacity="0.7"/>')
        # brass strap with rivets across the planks
        sx = x0 + 466
        deco.append(f'<rect x="{sx}" y="{top}" width="14" height="{H - top}" fill="url(#strap)" opacity="0.85"/>')
        for ry in range(top + 16, H, 44):
            deco.append(f'<circle cx="{sx + 7}" cy="{ry}" r="3.2" fill="{BRASS_DEEP}"/><circle cx="{sx + 6.2}" cy="{ry - 0.8}" r="1.6" fill="{BRASS_LIGHT}" opacity="0.7"/>')
        # knots
        for _ in range(2):
            kx, ky = x0 + r.uniform(40, 420), r.uniform(top + 30, H - 30)
            deco.append(f'<ellipse cx="{f(kx)}" cy="{f(ky)}" rx="{f(r.uniform(14, 24))}" ry="{f(r.uniform(5, 8))}" fill="none" stroke="#1A110B" stroke-width="2" opacity="0.6"/>'
                        f'<ellipse cx="{f(kx)}" cy="{f(ky)}" rx="5" ry="2.5" fill="#1A110B" opacity="0.7"/>')
        # a cup ring and a wax drip
        cx, cy = x0 + r.uniform(60, 400), r.uniform(top + 60, H - 50)
        deco.append(f'<circle cx="{f(cx)}" cy="{f(cy)}" r="{f(r.uniform(26, 34))}" fill="none" stroke="#120C08" stroke-width="3" opacity="0.28"/>')
        wx, wy = x0 + r.uniform(60, 400), r.uniform(top + 30, H - 40)
        deco.append(f'<ellipse cx="{f(wx)}" cy="{f(wy)}" rx="9" ry="6" fill="#6B2A24" opacity="0.55"/>'
                    f'<ellipse cx="{f(wx + 7)}" cy="{f(wy + 5)}" rx="4" ry="3" fill="#6B2A24" opacity="0.5"/>')
        # faint chalk sigil: a ring with tick runes, half rubbed out
        gx, gy = x0 + 240 + r.uniform(-120, 120), r.uniform(top + 90, H - 90)
        ticks = "".join(
            f'<path d="M {f(gx + 44 * math.cos(a))} {f(gy + 44 * math.sin(a))} L {f(gx + 54 * math.cos(a + 0.08))} {f(gy + 54 * math.sin(a + 0.08))}"/>'
            for a in [i * math.pi / 5 for i in range(10)])
        deco.append(f'<g filter="url(#chalk)" stroke="#D8D2C2" fill="none" stroke-width="2.5" opacity="0.16">'
                    f'<circle cx="{f(gx)}" cy="{f(gy)}" r="40"/><circle cx="{f(gx)}" cy="{f(gy)}" r="58"/>{ticks}</g>')
    body.append(f'<g filter="url(#paint)">{"".join(deco)}</g>')
    body.append(f'<rect width="{W}" height="{H}" fill="url(#shade)"/>')
    # brass rail along the top edge (where the board ends) with rivets every 60 px
    body.append(f'<rect x="0" y="0" width="{W}" height="{top}" fill="url(#rail)"/>')
    body.append(f'<rect x="0" y="{top}" width="{W}" height="3" fill="#000" opacity="0.55"/>')
    for x in range(30, W, 60):
        body.append(f'<circle cx="{x}" cy="{top / 2}" r="4.5" fill="{BRASS_DEEP}"/><circle cx="{x - 1}" cy="{top / 2 - 1}" r="2.2" fill="{BRASS_LIGHT}"/>')
    return svg_doc(W, H, "".join(body), defs)


# ------------------------------------------------------------------ dice spots

SIGILS = {
    # one simple engraved mark per dice group, drawn in a 40 x 40 box
    "firebox": "M 8 36 L 32 36 M 10 30 L 30 30 M 20 4 C 28 14 30 20 26 26 C 24 20 22 18 20 16 C 18 20 14 22 14 26 C 10 20 12 14 20 4 Z",
    "pantry": "M 12 8 L 28 8 L 28 12 L 30 14 L 30 34 L 10 34 L 10 14 L 12 12 Z M 10 20 L 30 20",
    "cellar": "M 4 26 A 16 8 0 0 0 36 26 L 36 18 A 16 8 0 0 0 4 18 Z M 4 18 A 16 8 0 0 0 36 18 M 20 18 L 30 14",
    "carillon": "M 20 4 C 28 4 30 12 30 20 C 30 26 32 29 36 32 L 4 32 C 8 29 10 26 10 20 C 10 12 12 4 20 4 Z M 17 36 A 3 3 0 0 0 23 36",
    "wick": "M 14 16 L 26 16 L 26 36 L 14 36 Z M 20 16 L 20 12 M 20 2 C 25 7 24 11 20 12 C 16 11 15 7 20 2 Z",
    "ledger": "M 4 10 Q 12 6 20 10 Q 28 6 36 10 L 36 32 Q 28 28 20 32 Q 12 28 4 32 Z M 20 10 L 20 32",
    "seal": "M 20 6 A 12 12 0 1 0 20.01 6 Z M 14 28 L 10 38 L 15 35 L 18 38 L 20 30 M 26 28 L 30 38 L 25 35 L 22 38 L 20 30 M 20 12 L 22 17 L 27 18 L 23 21 L 24 26 L 20 23 L 16 26 L 17 21 L 13 18 L 18 17 Z",
    "sluice": "M 8 4 L 8 30 M 32 4 L 32 30 M 8 8 L 32 8 L 32 20 L 8 20 Z M 4 28 Q 10 24 16 28 Q 22 32 28 28 Q 34 24 38 28 M 4 35 Q 10 31 16 35 Q 22 39 28 35 Q 34 31 38 35",
    "flock": "M 30 4 C 34 4 36 8 34 12 C 32 14 28 14 28 10 M 28 10 L 26 36 M 10 18 A 7 6 0 1 0 10.01 18 Z M 6 24 L 6 32 M 14 24 L 14 32",
    "undertow": "M 20 20 m -2 0 a 2 2 0 1 1 4 0 a 6 6 0 1 1 -10 0 a 10 10 0 1 1 18 0 a 14 14 0 1 1 -26 0",
    "satchel_starter": "M 6 16 L 34 16 L 32 36 L 8 36 Z M 6 16 Q 20 26 34 16 M 14 16 Q 14 6 20 6 Q 26 6 26 16 M 20 22 L 20 27",
}


def spot_svg(group: str | None) -> str:
    """A round baize well in a brass ring, a chalk circle inside, and a brass
    tag at the bottom that carries the group's sigil (empty on the fallback)."""
    S, c = SPOT, SPOT / 2
    defs = (f'<radialGradient id="baize" cx="0.45" cy="0.4" r="0.6"><stop offset="0" stop-color="#22372F"/>'
            f'<stop offset="0.8" stop-color="#16251F"/><stop offset="1" stop-color="#0D1612"/></radialGradient>'
            f'<linearGradient id="ring" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="{BRASS_LIGHT}"/>'
            f'<stop offset="0.45" stop-color="{BRASS}"/><stop offset="1" stop-color="{BRASS_DEEP}"/></linearGradient>'
            f'<linearGradient id="tag" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{BRASS_LIGHT}"/>'
            f'<stop offset="0.5" stop-color="{BRASS}"/><stop offset="1" stop-color="{BRASS_DARK}"/></linearGradient>'
            f'<radialGradient id="drop" cx="0.5" cy="0.5" r="0.5"><stop offset="0.8" stop-color="#000" stop-opacity="0.5"/>'
            f'<stop offset="1" stop-color="#000" stop-opacity="0"/></radialGradient>'
            f'<radialGradient id="inner" cx="0.5" cy="0.5" r="0.5"><stop offset="0.82" stop-color="#000" stop-opacity="0"/>'
            f'<stop offset="1" stop-color="#000" stop-opacity="0.55"/></radialGradient>')
    R = 104
    body = [f'<circle cx="{c}" cy="{c + 3}" r="{R + 12}" fill="url(#drop)"/>',
            f'<circle cx="{c}" cy="{c}" r="{R + 6}" fill="url(#ring)"/>',
            f'<circle cx="{c}" cy="{c}" r="{R + 6}" fill="none" stroke="{BRASS_DEEP}" stroke-width="1.5"/>',
            f'<circle cx="{c}" cy="{c}" r="{R}" fill="url(#baize)" stroke="{BRASS_DEEP}" stroke-width="2"/>',
            f'<circle cx="{c}" cy="{c}" r="{R}" fill="url(#inner)"/>']
    # rivets on the ring
    for a in range(0, 360, 30):
        x, y = c + (R + 3) * math.cos(math.radians(a + 15)), c + (R + 3) * math.sin(math.radians(a + 15))
        body.append(f'<circle cx="{f(x)}" cy="{f(y)}" r="1.8" fill="{BRASS_DEEP}"/>')
    # chalk circle with rune ticks: the witchcraft touch, faint so dice read on top
    ch = []
    ch.append(f'<circle cx="{c}" cy="{c}" r="84" fill="none" stroke="#D8D2C2" stroke-width="1.6" stroke-dasharray="22 4 3 4"/>')
    ch.append(f'<circle cx="{c}" cy="{c}" r="76" fill="none" stroke="#D8D2C2" stroke-width="1"/>')
    for i in range(8):
        a = math.radians(i * 45 + 22.5)
        x, y = c + 80 * math.cos(a), c + 80 * math.sin(a)
        ch.append(f'<path d="M {f(x - 3)} {f(y - 3)} L {f(x + 3)} {f(y + 3)} M {f(x + 3)} {f(y - 3)} L {f(x - 3)} {f(y + 3)}" stroke="#D8D2C2" stroke-width="1.2"/>')
    body.append(f'<g opacity="0.22">{"".join(ch)}</g>')
    # tag at the bottom of the ring
    tw, th = 52, 40
    tx, ty = c - tw / 2, S - th - 2
    body.append(f'<path d="M {f(tx)} {f(ty + 6)} Q {f(tx)} {f(ty)} {f(tx + 6)} {f(ty)} L {f(tx + tw - 6)} {f(ty)} Q {f(tx + tw)} {f(ty)} {f(tx + tw)} {f(ty + 6)} '
                f'L {f(tx + tw)} {f(ty + th - 10)} L {f(c)} {f(ty + th)} L {f(tx)} {f(ty + th - 10)} Z" fill="url(#tag)" stroke="{BRASS_DEEP}" stroke-width="2"/>')
    if group:
        d = SIGILS[group]
        g = f'transform="translate({f(c - 13)} {f(ty + 4)}) scale(0.65)"'
        body.append(f'<path {g} d="{d}" fill="none" stroke="{BRASS_DEEP}" stroke-width="4" stroke-linejoin="round" stroke-linecap="round"/>')
        body.append(f'<path {g} d="{d}" fill="none" stroke="{BRASS_LIGHT}" stroke-width="1.2" stroke-linejoin="round" stroke-linecap="round" opacity="0.5"/>')
    else:
        body.append(f'<circle cx="{c}" cy="{f(ty + 16)}" r="5" fill="{BRASS_DEEP}"/>')
    return svg_doc(S, S, "".join(body), defs)


# ------------------------------------------------------------------ dice bodies

def outline(die: str, cx: float = DIE / 2, cy: float = DIE / 2) -> str:
    """The die's silhouette (guide section 9): triangle with cog teeth, square,
    diamond, kite, pentagon, bent coin. All hold a circle of WINDOW_R + 6."""
    if die == "cog_d4":
        tri = ngon(cx, cy + 4, 74, 3)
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
        return poly(pts)
    if die == "brass_d6":
        h, rr = 58, 12
        return (f"M {f(cx - h + rr)} {f(cy - h)} L {f(cx + h - rr)} {f(cy - h)} Q {f(cx + h)} {f(cy - h)} {f(cx + h)} {f(cy - h + rr)} "
                f"L {f(cx + h)} {f(cy + h - rr)} Q {f(cx + h)} {f(cy + h)} {f(cx + h - rr)} {f(cy + h)} L {f(cx - h + rr)} {f(cy + h)} "
                f"Q {f(cx - h)} {f(cy + h)} {f(cx - h)} {f(cy + h - rr)} L {f(cx - h)} {f(cy - h + rr)} Q {f(cx - h)} {f(cy - h)} {f(cx - h + rr)} {f(cy - h)} Z")
    if die == "copper_d8":
        return poly(ngon(cx, cy, 72, 4))
    if die == "witchbone_d10":
        return poly([(cx, cy - 60), (cx + 60, cy - 18), (cx, cy + 74), (cx - 60, cy - 18)])
    if die == "moon_d12":
        return poly(ngon(cx, cy + 2, 70, 5))
    if die == "bent_coin_d2":
        pts = []
        for i in range(48):
            a = 2 * math.pi * i / 48
            rr = 64 - (6 * max(0.0, math.cos(a - 0.7)) ** 4)  # the bent, flattened edge on the lower right
            pts.append((cx + rr * math.cos(a), cy + rr * math.sin(a)))
        return poly(pts)
    raise KeyError(die)


def facets(die: str, cx: float, cy: float, col) -> str:
    """Bevels and material detail drawn inside the silhouette."""
    light, mid, dark, edge = col
    out = []
    if die == "cog_d4":
        out.append(f'<path d="{poly(ngon(cx, cy + 4, 56, 3))}" fill="none" stroke="{light}" stroke-width="2" opacity="0.35"/>')
        for x, y in ngon(cx, cy + 4, 50, 3):
            out.append(f'<circle cx="{f(x)}" cy="{f(y)}" r="4" fill="{edge}"/><circle cx="{f(x - 1)}" cy="{f(y - 1)}" r="2" fill="{light}" opacity="0.6"/>')
        out.append(f'<path d="M {f(cx + 30)} {f(cy + 34)} q 8 -2 14 4" stroke="#7E3315" stroke-width="4" fill="none" opacity="0.6"/>')
    elif die == "brass_d6":
        out.append(f'<rect x="{f(cx - 46)}" y="{f(cy - 46)}" width="92" height="92" rx="8" fill="none" stroke="{light}" stroke-width="2" opacity="0.5"/>')
        for dx, dy in ((-48, -48), (48, -48), (-48, 48), (48, 48)):
            out.append(f'<circle cx="{f(cx + dx * 0.88)}" cy="{f(cy + dy * 0.88)}" r="3.5" fill="{edge}"/>')
        out.append(f'<path d="M {f(cx - 50)} {f(cy - 30)} L {f(cx - 30)} {f(cy - 50)}" stroke="#FFF6D8" stroke-width="4" opacity="0.5"/>')
    elif die == "copper_d8":
        out.append(f'<path d="{poly(ngon(cx, cy, 56, 4))}" fill="none" stroke="{light}" stroke-width="2" opacity="0.4"/>')
        for (x, y, r) in ((cx + 30, cy + 22, 12), (cx - 38, cy + 6, 8), (cx + 6, cy - 46, 7), (cx - 10, cy + 46, 9)):
            out.append(f'<circle cx="{f(x)}" cy="{f(y)}" r="{r}" fill="#5FA58E" opacity="0.75"/>')
    elif die == "witchbone_d10":
        out.append(f'<path d="{poly([(cx, cy - 46), (cx + 46, cy - 15), (cx, cy + 58), (cx - 46, cy - 15)])}" fill="none" stroke="{light}" stroke-width="2" opacity="0.6"/>')
        for k, (x, y) in enumerate(((cx - 40, cy - 22), (cx + 38, cy - 20), (cx - 6, cy + 50), (cx + 14, cy - 52))):
            out.append(f'<path d="M {f(x)} {f(y)} l 4 6 l 4 -6 M {f(x + 2)} {f(y + 9)} l 4 0" stroke="{dark}" stroke-width="1.6" fill="none" opacity="0.85"/>')
    elif die == "moon_d12":
        out.append(f'<path d="{poly(ngon(cx, cy + 2, 70, 5))}" fill="none" stroke="#EEF2F8" stroke-width="5"/>')
        out.append(f'<path d="{poly(ngon(cx, cy + 2, 52, 5, -54))}" fill="none" stroke="{light}" stroke-width="2" opacity="0.5"/>')
        out.append(f'<ellipse cx="{f(cx - 22)}" cy="{f(cy - 28)}" rx="18" ry="7" fill="#FFFFFF" opacity="0.45" transform="rotate(-30 {f(cx - 22)} {f(cy - 28)})"/>')
    elif die == "bent_coin_d2":
        out.append(f'<circle cx="{f(cx)}" cy="{f(cy)}" r="54" fill="none" stroke="{dark}" stroke-width="2" stroke-dasharray="3 3"/>')
        out.append(f'<path d="M {f(cx + 30)} {f(cy + 44)} Q {f(cx + 42)} {f(cy + 30)} {f(cx + 48)} {f(cy + 18)}" stroke="{light}" stroke-width="3" fill="none" opacity="0.7"/>')
        out.append(f'<circle cx="{f(cx - 34)}" cy="{f(cy - 30)}" r="5" fill="{dark}" opacity="0.5"/>')
    return "".join(out)


def die_svg(die: str, frame: "int | str | None", seed: int):
    """frame None: landed, flat, window clear. frame 0..3: tumbling, the body
    turned and foreshortened, with a smear behind and a blurred window."""
    mat, col = DICE[die]
    light, mid, dark, edge = col
    c = DIE / 2
    defs = (f'<linearGradient id="body" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="{light}"/>'
            f'<stop offset="0.45" stop-color="{mid}"/><stop offset="1" stop-color="{dark}"/></linearGradient>'
            f'<radialGradient id="win" cx="0.45" cy="0.4" r="0.6"><stop offset="0" stop-color="#2A2232"/>'
            f'<stop offset="1" stop-color="{ENAMEL}"/></radialGradient>'
            f'<filter id="blur"><feGaussianBlur stdDeviation="2.4"/></filter>'
            + paint_filter("paint", seed, 2.5, 0.55))
    sil = outline(die)
    window = (f'<circle cx="{c}" cy="{c}" r="{WINDOW_R + 3}" fill="{edge}" opacity="0.9"/>'
              f'<circle cx="{c}" cy="{c}" r="{WINDOW_R}" fill="url(#win)"/>'
              f'<path d="M {f(c - WINDOW_R + 6)} {f(c + 10)} A {WINDOW_R - 4} {WINDOW_R - 4} 0 0 0 {f(c + 10)} {f(c + WINDOW_R - 6)}" '
              f'stroke="#FFFFFF" stroke-width="1.5" fill="none" opacity="0.15"/>')
    body = (f'<path d="{sil}" fill="url(#body)" stroke="{edge}" stroke-width="3.5" stroke-linejoin="round"/>'
            + facets(die, c, c, col) + window)
    if frame is None:
        shadow = f'<ellipse cx="{c + 5}" cy="{c + 8}" rx="66" ry="62" fill="#000" opacity="0.38" filter="url(#blur)"/>'
        return svg_doc(DIE, DIE, shadow + f'<g filter="url(#paint)">{body}</g>', defs)
    if frame == "flat":
        # Vector only (no filters) for the landed-face SVGs: same body, soft
        # gradient shadow instead of a blur.
        flat_defs = defs[:defs.index("<filter")] + (
            '<radialGradient id="sh" cx="0.5" cy="0.5" r="0.5"><stop offset="0.7" stop-color="#000" stop-opacity="0.38"/>'
            '<stop offset="1" stop-color="#000" stop-opacity="0"/></radialGradient>')
        shadow = f'<ellipse cx="{c + 5}" cy="{c + 8}" rx="74" ry="70" fill="url(#sh)"/>'
        return shadow + body, flat_defs
    # tumble: frame k turns the die a quarter of a quarter turn, squashes it as
    # if tipping over an edge, and lifts it (smaller shadow farther off).
    ang = [28, 71, 118, 152][frame]
    sq = [0.62, 0.86, 0.58, 0.9][frame]
    lift = [10, 7, 5, 2][frame]
    blur_face = (f'<g filter="url(#blur)" opacity="0.75">'
                 f'<circle cx="{c - 10}" cy="{c - 6}" r="6" fill="{BONE}"/><circle cx="{c + 12}" cy="{c + 8}" r="5" fill="{BONE}"/>'
                 f'<rect x="{c - 4}" y="{c - 18}" width="8" height="22" rx="4" fill="{BONE}" opacity="0.6"/></g>')
    smear = (f'<g opacity="0.25" filter="url(#blur)"><path d="{sil}" fill="{mid}" '
             f'transform="translate({-14 - lift} {-6}) rotate({ang - 25} {c} {c})"/></g>')
    shadow = f'<ellipse cx="{c + 6 + lift}" cy="{c + 12 + lift}" rx="{f(58 - lift * 2)}" ry="{f(50 - lift * 2)}" fill="#000" opacity="{f(0.32 - lift * 0.012)}" filter="url(#blur)"/>'
    tr = f'transform="translate(0 {-lift}) rotate({ang} {c} {c}) translate({c} {c}) scale(1 {sq}) translate({-c} {-c})"'
    return svg_doc(DIE, DIE, shadow + smear + f'<g {tr}><g filter="url(#paint)">{body}</g>{blur_face}</g>', defs)


# ------------------------------------------------------------------ faces

def keyed(d: str, fill: str, key: str = INK, w: float = 5.0, rule: str = "nonzero") -> str:
    """A shape with a dark keyline under it, so it reads on any body or Tray."""
    return (f'<path d="{d}" fill="{key}" stroke="{key}" stroke-width="{f(w)}" stroke-linejoin="round" fill-rule="{rule}"/>'
            f'<path d="{d}" fill="{fill}" fill-rule="{rule}"/>')


def dot(x: float, y: float, r: float) -> str:
    return f"M {f(x - r)} {f(y)} A {f(r)} {f(r)} 0 1 0 {f(x + r)} {f(y)} A {f(r)} {f(r)} 0 1 0 {f(x - r)} {f(y)} Z"


PIP_LAYOUT = {
    1: [(0, 0)], 2: [(-1, -1), (1, 1)], 3: [(-1, -1), (0, 0), (1, 1)], 4: [(-1, -1), (1, -1), (-1, 1), (1, 1)],
    5: [(-1, -1), (1, -1), (0, 0), (-1, 1), (1, 1)], 6: [(-1, -1), (1, -1), (-1, 0), (1, 0), (-1, 1), (1, 1)],
    7: [(-1, -1), (1, -1), (-1, 0), (0, 0), (1, 0), (-1, 1), (1, 1)],
    8: [(-1, -1), (0, -1), (1, -1), (-1, 0), (1, 0), (-1, 1), (0, 1), (1, 1)],
    9: [(x, y) for y in (-1, 0, 1) for x in (-1, 0, 1)],
}


def face_pips(n: int) -> str:
    c, s = FACE / 2, 15.5
    r = 9.5 if n == 1 else 7.0 if n <= 6 else 5.8
    d = " ".join(dot(c + x * s, c + y * s, r) for x, y in PIP_LAYOUT[n])
    return keyed(d, BONE, w=4.5)


def face_essence(element: str | None) -> str:
    """The element's icon (gen_hud.py) at 2x in its signature colour; the
    fallback for an unattuned die is a Bone droplet in a ring."""
    if element is None:
        c = FACE / 2
        d = "M 40 14 C 40 14 56 34 56 44 A 16 16 0 0 1 24 44 C 24 34 40 14 40 14 Z"
        return keyed(d, BONE, w=5) + f'<circle cx="{c}" cy="{c}" r="31" fill="none" stroke="{BONE}" stroke-width="2.5" opacity="0.7"/>'
    shape = ELEMENT_ICONS[element].replace("/>", "")
    col = ELEMENT_COLOURS[element]
    dark = element in ("ink", "rust", "ferment")
    key = BONE if dark else INK
    g = 'transform="translate(8 8) scale(2)"'
    # a soft halo of the signature colour so dark elements still pop on the enamel
    halo = f'<circle cx="{FACE / 2}" cy="{FACE / 2}" r="31" fill="{col}" opacity="0.16"/>'
    return (halo + f'<g {g}>{shape} fill="{key}" stroke="{key}" stroke-width="3" stroke-linejoin="round" fill-rule="evenodd"/>'
            f'{shape} fill="{col}" stroke="{col}" stroke-width="0.4" stroke-linejoin="round" fill-rule="evenodd"/></g>')


def face_motion() -> str:
    d = "M 12 34 L 44 34 L 44 22 L 68 40 L 44 58 L 44 46 L 12 46 Z"
    return keyed(d, MOTION_TEAL, w=5)


def face_ward() -> str:
    d = "M 40 10 L 64 18 L 64 38 C 64 54 52 64 40 70 C 28 64 16 54 16 38 L 16 18 Z"
    inner = "M 40 20 L 54 25 L 54 38 C 54 48 47 55 40 59 Z"
    return keyed(d, WARD_STEEL, w=5) + f'<path d="{inner}" fill="#FFFFFF" opacity="0.45"/>'


def face_star() -> str:
    pts = []
    for i in range(10):
        r = 30 if i % 2 == 0 else 12.5
        a = math.radians(-90 + 36 * i)
        pts.append((40 + r * math.cos(a), 41 + r * math.sin(a)))
    return keyed(poly(pts), STAR_GOLD, w=5) + f'<path d="{poly([(40, 18), (44, 34), (40, 41), (36, 34)])}" fill="#FFF6D0" opacity="0.6"/>'


def face_crack() -> str:
    """Crack (timing.md section 6): counts as Pips 1, so one pip, split by a
    jagged crack line that marks it as a Crack for cards that want one."""
    crack = "M 14 22 L 28 30 L 24 40 L 40 46 L 36 56 L 54 62 L 66 58"
    return (keyed(dot(52, 28, 8.5), BONE, w=4.5)
            + f'<path d="{crack}" fill="none" stroke="{INK}" stroke-width="9" stroke-linejoin="miter" stroke-linecap="round"/>'
            + f'<path d="{crack}" fill="none" stroke="#E2725B" stroke-width="4" stroke-linejoin="miter" stroke-linecap="round"/>')


def face_blank() -> str:
    """Blank: an empty window with a faint ring. Only the Brass d6 has one,
    and timing.md section 6 turns it into Motion."""
    return f'<circle cx="40" cy="40" r="22" fill="none" stroke="{BONE}" stroke-width="2" stroke-dasharray="4 5" opacity="0.4"/>'


def face_bodies() -> dict[str, str]:
    """Face token -> SVG body in the 80 x 80 face box. Tokens are the sim's
    face labels (Pips are their number)."""
    out = {str(n): face_pips(n) for n in PIP_LAYOUT}
    out["essence"] = face_essence(None)
    for el in ELEMENT_ICONS:
        out[f"essence_{el}"] = face_essence(el)
    out.update({"motion": face_motion(), "ward": face_ward(), "star": face_star(), "crack": face_crack(), "blank": face_blank()})
    return out


def landed_face_svg(die: str, face_body: str) -> str:
    body, defs = die_svg(die, "flat", 0)
    o = (DIE - FACE) / 2
    return svg_doc(DIE, DIE, body + f'<g transform="translate({f(o)} {f(o)})">{face_body}</g>', defs)


# ------------------------------------------------------------------ output

def finish_table() -> None:
    """Make the strip seamless (the rendered extra columns past 1920 continue
    the right edge, so fading them into the first columns joins x = 1919 to
    x = 0), then wrap it as a JPEG inside table_surface.svg."""
    import base64
    import io

    import numpy as np
    from PIL import Image
    img = np.asarray(Image.open(TMP / "table_surface.png").convert("RGB")).astype(np.float32)
    out = img[:, :TABLE_W].copy()
    t = (np.arange(TABLE_BLEND, dtype=np.float32) / TABLE_BLEND)[None, :, None]
    out[:, :TABLE_BLEND] = img[:, TABLE_W:TABLE_W + TABLE_BLEND] * (1 - t) + img[:, :TABLE_BLEND] * t
    buf = io.BytesIO()
    Image.fromarray(out.round().astype(np.uint8)).save(buf, "JPEG", quality=88, optimize=True)
    data = base64.b64encode(buf.getvalue()).decode()
    write(f"{HUD}/table_surface.svg",
          f'<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="{TABLE_W}" height="{TABLE_H}" '
          f'viewBox="0 0 {TABLE_W} {TABLE_H}"><image width="{TABLE_W}" height="{TABLE_H}" xlink:href="data:image/jpeg;base64,{data}"/></svg>\n')


def dice_frames_tres(die: str) -> str:
    cat = CATEGORY[die]
    ext, frames, idx = [], [], 1
    for i in range(TUMBLE_FRAMES):
        ext.append(f'[ext_resource type="Texture2D" path="res://{DICE_DIR}/{cat}/tumble_{i}.png" id="{idx}"]')
        frames.append(f'{{\n"duration": 1.0,\n"texture": ExtResource("{idx}")\n}}')
        idx += 1
    ext.append(f'[ext_resource type="Texture2D" path="res://{DICE_DIR}/{cat}/landed.png" id="{idx}"]')
    landed = f'{{\n"duration": 1.0,\n"texture": ExtResource("{idx}")\n}}'
    anims = [f'{{\n"frames": [{", ".join(frames)}],\n"loop": false,\n"name": &"tumble",\n"speed": {TUMBLE_FPS}\n}}',
             f'{{\n"frames": [{landed}],\n"loop": false,\n"name": &"landed",\n"speed": 1.0\n}}']
    return (f'[gd_resource type="SpriteFrames" load_steps={idx + 1} format=3]\n\n' + "\n".join(ext)
            + "\n\n[resource]\nanimations = [" + ", ".join(anims) + "]\n")


def jobs() -> list[dict]:
    TMP.mkdir(parents=True, exist_ok=True)
    out = []
    src = TMP / "table_surface.svg"
    src.write_text(table_svg())
    out.append({"in": str(src), "out": str(TMP / "table_surface.png"), "w": TABLE_W + TABLE_BLEND, "h": TABLE_H})
    for k, die in enumerate(DICE):
        for frame in (None, *range(TUMBLE_FRAMES)):
            name = "landed" if frame is None else f"tumble_{frame}"
            src = TMP / f"{die}_{name}.svg"
            src.write_text(die_svg(die, frame, 40 + k))
            out.append({"in": str(src), "out": str(ROOT / f"{DICE_DIR}/{CATEGORY[die]}/{name}.png"), "w": DIE, "h": DIE})
    return out


def write_svgs() -> int:
    n = 0
    write(f"{HUD}/dice_tray.svg", spot_svg(None))
    n += 1
    for g in GROUPS:
        write(f"{HUD}/dice_tray_{g}.svg", spot_svg(g))
        n += 1
    bodies = face_bodies()
    for k, body in bodies.items():
        write(f"{DICE_DIR}/faces/{k}.svg", svg_doc(FACE, FACE, body))
        n += 1
        for die in DICE:
            write(f"{DICE_DIR}/{CATEGORY[die]}/{k}.svg", landed_face_svg(die, body))
            n += 1
    return n


if __name__ == "__main__":
    if "--finish" in sys.argv:
        finish_table()
        print("table strip made seamless")
    elif "--tres" in sys.argv:
        for die in DICE:
            (ROOT / f"{DICE_DIR}/{CATEGORY[die]}/frames.tres").write_text(dice_frames_tres(die))
        print("dice SpriteFrames written")
    else:
        n = write_svgs()
        j = jobs()
        (TMP / "jobs.json").write_text(json.dumps(j))
        print(f"{n} SVG files written; {len(j)} raster jobs written to {TMP / 'jobs.json'}")
