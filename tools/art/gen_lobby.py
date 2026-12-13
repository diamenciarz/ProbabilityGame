"""Lobby look: player slot plaques, class portraits, ready lamps, host mark, panels and lobby sounds
(docs/art-audio-guide.md, "Lobby").

Run: python3 tools/art/gen_lobby.py   (needs numpy and Pillow; writes SVG sources to /tmp and rasterises them
with node tools/art/render_batch.js, which needs Playwright and Chromium)

Writes, all PNG at 2x:
  assets/ui/lobby/slot_frame_{1..6}.png   brass plaque for player slot 1 to 6: player-colour band and shape mark on the
                                         left, portrait window (hole), name plate, lamp socket, host-mark corner   2000 x 208
  assets/ui/lobby/slot_frame_empty.png   the same plaque with no player: dim iron, dashed portrait ring, dashed name plate
  assets/ui/lobby/portrait_<class>.png   square head-and-shoulders crop of the class pose on a lamp-lit velvet disc  256 x 256
  assets/ui/lobby/portrait_random.png    "random / not picked": a Bone question mark with a witch's hat on the disc
  assets/ui/lobby/ready_lamp_{unlit,lit}.png   brass hand lamp, dark or glowing                      128 x 176
  assets/ui/lobby/host_mark.png          brass crown with a keyhole                                  96 x 72
  assets/ui/lobby/lobby_background.png   night canal city: sky, moon, skyline, lamps, canal          1920 x 1080
  assets/ui/lobby/lobby_panel.png        brass-framed dark panel with corner brackets (nine-patch)   256 x 256
  assets/sfx/lobby/lobby_ready.wav       brass switch click into a short bright bell, 0.26 s
  assets/sfx/lobby/lobby_start.wav       three rising handbell strikes (D5, A5, D6), 0.76 s
  docs/art/mockups/lobby_look.png        preview of a six-slot lobby built from these files          1920 x 1080

Everything comes from fixed numbers and seeds, so reruns give identical files.
"""
from __future__ import annotations

import json
import math
import subprocess
import wave
from pathlib import Path

import numpy as np

from svgkit import (BONE, BRASS, BRASS_DARK, BRASS_DEEP, BRASS_LIGHT, INK, LAMP, PLUM, SLATE, TEAL, TEXT_DIM,
                    VELVET, VELVET_LIGHT, IRON, svg_doc, lin, rad, ROOT)

SR = 44100
TMP = Path("/tmp/bb_lobby")
OUT = ROOT / "assets/ui/lobby"

# Player identity (art guide section 4.5): slot -> (colour, shape mark).
PLAYERS = {
    1: ("#FBFFCE", "dot"), 2: ("#BAE810", "cross"), 3: ("#A4E0F5", "diamond"),
    4: ("#3E8AA8", "bar"), 5: ("#CFA780", "chevron"), 6: ("#A4596F", "star"),
}
DARK_RINGS = {4, 6}  # Steel blue and Berry get a Bone keyline.

SLOT_W, SLOT_H = 2000, 208
# Rectangles in 2x slot pixels (x, y, w, h); AssetLookup.LOBBY_SLOT_RECTS holds the same numbers.
PORTRAIT_RECT = (64, 24, 160, 160)
NAME_RECT = (248, 36, 1428, 136)
LAMP_RECT = (1712, 16, 128, 176)
HOST_RECT = (1876, 18, 96, 72)

# Head-and-shoulders crops of assets/sprites/classes/<class>/pose.png (512 x 592): (x, y, side).
CROPS = {
    "affineur": (176, 180, 196), "bellringer": (150, 76, 216), "kitchen_witch": (184, 76, 220),
    "lamplighter": (176, 100, 220), "lockkeeper": (190, 104, 220), "notary_of_the_deep": (140, 16, 250),
    "scrap_shepherd": (168, 132, 220), "stoker": (158, 126, 220), "the_half_drowned": (184, 132, 220),
    "underwriter": (160, 112, 220),
}
PORTRAIT = 256

JOBS: list[dict] = []


def job(name: str, svg: str, w: int, h: int, out: Path) -> None:
    src = TMP / f"{name}.svg"
    src.write_text(svg)
    JOBS.append({"in": str(src), "out": str(out), "w": w, "h": h})


def rgb(hex_: str) -> tuple[int, int, int]:
    return tuple(int(hex_[i:i + 2], 16) for i in (1, 3, 5))  # type: ignore[return-value]


def rgba(hex_: str, a: float) -> str:
    r, g, b = rgb(hex_)
    return f"rgba({r},{g},{b},{a})"


# ---- Shape marks (the player_mark_*.svg shapes, drawn in a 32-unit box) --------------------------

def mark_path(kind: str) -> str:
    if kind == "dot":
        return '<circle cx="16" cy="16" r="9"/>'
    if kind == "cross":
        return '<path d="M 12 4 L 20 4 L 20 12 L 28 12 L 28 20 L 20 20 L 20 28 L 12 28 L 12 20 L 4 20 L 4 12 L 12 12 Z"/>'
    if kind == "diamond":
        return '<path d="M 16 3 L 29 16 L 16 29 L 3 16 Z"/>'
    if kind == "bar":
        return '<rect x="4" y="11" width="24" height="10" rx="2"/>'
    if kind == "chevron":
        return '<path d="M 3 10 L 16 22 L 29 10 L 29 18 L 16 30 L 3 18 Z"/>'
    return '<path d="M 16 4 L 19.23 12.55 L 28.36 12.98 L 21.23 18.7 L 23.64 27.52 L 16 22.5 L 8.36 27.52 L 10.77 18.7 L 3.64 12.98 L 12.77 12.55 Z"/>'


def mark(kind: str, cx: float, cy: float, size: float, fill: str, keyline: str = INK) -> str:
    s = size / 32.0
    inner = mark_path(kind)
    shape = inner[1:-2] if inner.startswith("<path") or inner.startswith("<rect") or inner.startswith("<circle") else inner
    tag = inner.split()[0][1:]
    attrs = inner[len(tag) + 2:-2]
    return (f'<g transform="translate({cx - size / 2:.2f} {cy - size / 2:.2f}) scale({s:.4f})">'
            f'<{tag} {attrs} fill="{keyline}" stroke="{keyline}" stroke-width="5" stroke-linejoin="round"/>'
            f'<{tag} {attrs} fill="{fill}"/></g>')


def rivet(cx: float, cy: float, r: float = 5.0) -> str:
    return (f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="{BRASS_DEEP}"/>'
            f'<circle cx="{cx}" cy="{cy}" r="{r - 1.6:.1f}" fill="{BRASS}"/>'
            f'<circle cx="{cx - r * 0.3:.1f}" cy="{cy - r * 0.3:.1f}" r="{r * 0.35:.1f}" fill="{BRASS_LIGHT}"/>')


# ---- Slot plaques -----------------------------------------------------------------------------

BRASS_DEFS = (
    lin("brassPlate", [(0, "#C9A65C", 1), (0.18, BRASS, 1), (0.55, "#8E7136", 1), (1, BRASS_DARK, 1)])
    + lin("brassRim", [(0, BRASS_LIGHT, 1), (0.5, BRASS, 1), (1, BRASS_DEEP, 1)])
    + lin("ironPlate", [(0, "#4A4850", 1), (0.5, IRON, 1), (1, "#26252A", 1)])
    + lin("nameInset", [(0, "#0B0F18", 1), (1, "#1A1F2C", 1)])
    + rad("lampPool", [(0, LAMP, 0.28), (0.6, LAMP, 0.08), (1, LAMP, 0)])
)


def slot_svg(player: int | None) -> str:
    w, h = SLOT_W, SLOT_H
    empty = player is None
    px, py, pw, ph = PORTRAIT_RECT
    nx, ny, nw, nh = NAME_RECT
    lx, ly, lw, lh = LAMP_RECT
    plate = "ironPlate" if empty else "brassPlate"
    rim = "#4E4C55" if empty else "brassRim"
    body = [f'<rect x="4" y="4" width="{w - 8}" height="{h - 8}" rx="22" fill="url(#{plate})" stroke="{INK}" stroke-width="6"/>',
            f'<rect x="12" y="12" width="{w - 24}" height="{h - 24}" rx="16" fill="none" stroke="url(#{rim})" stroke-width="4"/>']
    for cx, cy in ((26, 26), (w - 26, 26), (26, h - 26), (w - 26, h - 26)):
        body.append(rivet(cx, cy) if not empty else f'<circle cx="{cx}" cy="{cy}" r="4" fill="#2A2930" stroke="#55535C" stroke-width="1.5"/>')
    # name plate
    if empty:
        body.append(f'<rect x="{nx}" y="{ny}" width="{nw}" height="{nh}" rx="10" fill="{rgba(INK, 0.55)}" '
                    f'stroke="#6A6670" stroke-width="3" stroke-dasharray="12 9"/>')
    else:
        body.append(f'<rect x="{nx - 5}" y="{ny - 5}" width="{nw + 10}" height="{nh + 10}" rx="13" fill="url(#brassRim)" stroke="{INK}" stroke-width="3"/>')
        body.append(f'<rect x="{nx}" y="{ny}" width="{nw}" height="{nh}" rx="9" fill="url(#nameInset)"/>')
        body.append(f'<rect x="{nx + 3}" y="{ny + 3}" width="{nw - 6}" height="{nh - 6}" rx="7" fill="none" stroke="{rgba(BRASS_LIGHT, 0.25)}" stroke-width="2"/>')
    # lamp socket: a small brass hook rail the lamp hangs from
    body.append(f'<rect x="{lx + lw / 2 - 22}" y="{ly + 2}" width="44" height="8" rx="4" fill="{BRASS_DARK if not empty else "#3A3940"}" stroke="{INK}" stroke-width="2"/>')
    # portrait window: brass ring, then the hole
    cx, cy, r = px + pw / 2, py + ph / 2, pw / 2
    if empty:
        body.append(f'<circle cx="{cx}" cy="{cy}" r="{r + 6}" fill="#2E2D33" stroke="{INK}" stroke-width="4"/>')
        body.append(f'<circle cx="{cx}" cy="{cy}" r="{r - 4}" fill="{rgba(INK, 0.6)}"/>')
        body.append(f'<circle cx="{cx}" cy="{cy}" r="{r - 4}" fill="none" stroke="#7A7680" stroke-width="4" stroke-dasharray="14 10"/>')
        # a faint "?" placeholder drawn as strokes so it needs no font
        body.append(f'<path d="M {cx - 16} {cy - 18} C {cx - 16} {cy - 40}, {cx + 18} {cy - 40}, {cx + 18} {cy - 16} '
                    f'C {cx + 18} {cy - 2}, {cx} {cy - 2}, {cx} {cy + 14}" fill="none" stroke="#6A6670" stroke-width="9" stroke-linecap="round"/>')
        body.append(f'<circle cx="{cx}" cy="{cy + 34}" r="6" fill="#6A6670"/>')
    else:
        body.append(f'<circle cx="{cx}" cy="{cy}" r="{r + 8}" fill="url(#brassRim)" stroke="{INK}" stroke-width="4"/>')
        body.append(f'<circle cx="{cx}" cy="{cy}" r="{r + 1}" fill="none" stroke="{BRASS_DEEP}" stroke-width="3"/>')
    # player accent: colour band on the left edge with the shape mark in a round badge
    if empty:
        body.append(f'<rect x="30" y="44" width="16" height="{h - 88}" rx="8" fill="#3A3940"/>')
    else:
        colour, kind = PLAYERS[player]  # type: ignore[index]
        key = BONE if player in DARK_RINGS else INK
        body.append(f'<rect x="28" y="40" width="20" height="{h - 80}" rx="10" fill="{colour}" stroke="{key}" stroke-width="3"/>')
        body.append(f'<circle cx="38" cy="{h / 2}" r="22" fill="{VELVET}" stroke="{BRASS_LIGHT}" stroke-width="3"/>')
        body.append(mark(kind, 38, h / 2, 30, colour))
    svg = svg_doc(w, h, "".join(body), BRASS_DEFS)
    if not empty:
        # punch the portrait hole out of the plaque
        hole = f'<circle cx="{cx}" cy="{cy}" r="{r - 2}" fill="black"/>'
        svg = svg.replace("</svg>", f'<mask id="hole" maskUnits="userSpaceOnUse" x="0" y="0" width="{w}" height="{h}">'
                                    f'<rect width="{w}" height="{h}" fill="white"/>{hole}</mask></svg>')
        svg = svg.replace("<defs>", '<defs>', 1)
        # wrap drawn content in a group with the mask
        start = svg.index("</defs>") + len("</defs>")
        end = svg.rindex("</svg>")
        svg = svg[:start] + '<g mask="url(#hole)">' + svg[start:end] + "</g></svg>"
    return svg


# ---- Portraits --------------------------------------------------------------------------------

def portrait_disc(extra: str = "") -> tuple[str, str]:
    c = PORTRAIT / 2
    defs = (rad("disc", [(0, "#3A2E4A", 1), (0.65, VELVET_LIGHT, 1), (1, VELVET, 1)])
            + rad("discLamp", [(0, LAMP, 0.32), (0.7, LAMP, 0.06), (1, LAMP, 0)])
            + f'<clipPath id="clip"><circle cx="{c}" cy="{c}" r="{c - 12}"/></clipPath>')
    body = (f'<circle cx="{c}" cy="{c}" r="{c - 12}" fill="url(#disc)"/>'
            f'<circle cx="{c}" cy="{c - 30}" r="{c - 12}" fill="url(#discLamp)"/>' + extra)
    return defs, body


def portrait_ring() -> str:
    c = PORTRAIT / 2
    return (f'<circle cx="{c}" cy="{c}" r="{c - 6}" fill="none" stroke="{INK}" stroke-width="5"/>'
            f'<circle cx="{c}" cy="{c}" r="{c - 10}" fill="none" stroke="url(#brassRim)" stroke-width="8"/>'
            f'<circle cx="{c}" cy="{c}" r="{c - 15}" fill="none" stroke="{BRASS_DEEP}" stroke-width="2"/>')


def portrait_svg(cls: str) -> str:
    from PIL import Image
    import base64
    import io
    x, y, n = CROPS[cls]
    pose = Image.open(ROOT / f"assets/sprites/classes/{cls}/pose.png").convert("RGBA")
    crop = pose.crop((x, y, x + n, y + n)).resize((PORTRAIT - 24, PORTRAIT - 24), Image.LANCZOS)
    buf = io.BytesIO()
    crop.save(buf, "PNG", optimize=True)
    data = base64.b64encode(buf.getvalue()).decode()
    defs, body = portrait_disc()
    img = (f'<image clip-path="url(#clip)" x="12" y="14" width="{PORTRAIT - 24}" height="{PORTRAIT - 24}" '
           f'href="data:image/png;base64,{data}"/>')
    return svg_doc(PORTRAIT, PORTRAIT, body + img + portrait_ring(), defs + lin("brassRim", [(0, BRASS_LIGHT, 1), (0.5, BRASS, 1), (1, BRASS_DEEP, 1)]))


def random_portrait_svg() -> str:
    from svgkit import Outliner
    c = PORTRAIT / 2
    defs, body = portrait_disc()
    o = Outliner(ROOT / "assets/fonts/cinzel/Cinzel-Variable.ttf", {"wght": 800})
    _, adv = o.word("?", 0, 0, 170)
    q, _ = o.word("?", c - adv / 2 - 6, 200, 170)
    hat = (f'<g transform="translate({c + 34} 62) rotate(14)">'
           f'<path d="M -44 4 Q 0 -8 44 4 Q 0 14 -44 4 Z" fill="{PLUM}" stroke="{INK}" stroke-width="4"/>'
           f'<path d="M -22 0 C -20 -30 -8 -52 6 -60 C 4 -40 18 -22 22 0 Z" fill="{PLUM}" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>'
           f'<path d="M -21 -4 Q 0 2 21 -4 L 22 3 Q 0 9 -22 3 Z" fill="{BRASS}"/></g>')
    glyph = (f'<path d="{q}" fill="{INK}" transform="translate(5 6)"/>'
             f'<path d="{q}" fill="none" stroke="{INK}" stroke-width="12" stroke-linejoin="round"/>'
             f'<path d="{q}" fill="{BONE}"/>' + hat)
    defs += lin("brassRim", [(0, BRASS_LIGHT, 1), (0.5, BRASS, 1), (1, BRASS_DEEP, 1)])
    return svg_doc(PORTRAIT, PORTRAIT, f'<g clip-path="url(#clip)">{body}{glyph}</g>' + portrait_ring(), defs)


# ---- Ready lamp and host mark -----------------------------------------------------------------

def lamp_svg(lit: bool) -> str:
    w, h = 128, 176
    defs = (lin("brassRim", [(0, BRASS_LIGHT, 1), (0.5, BRASS, 1), (1, BRASS_DEEP, 1)])
            + lin("glass", [(0, "#FFE7A8", 1), (0.5, "#F8C45A", 1), (1, "#D98A2B", 1)])
            + lin("darkglass", [(0, "#2B3140", 1), (1, "#151A26", 1)])
            + rad("halo", [(0, "#FFD98A", 0.75), (0.5, "#F8AF3E", 0.28), (1, "#F8AF3E", 0)]))
    b = []
    if lit:
        b.append('<circle cx="64" cy="104" r="62" fill="url(#halo)"/>')
    b.append(f'<path d="M 64 6 C 50 6 46 22 56 28" fill="none" stroke="url(#brassRim)" stroke-width="6"/>')
    b.append(f'<rect x="60" y="24" width="8" height="14" fill="{BRASS_DARK}"/>')
    b.append(f'<path d="M 34 44 L 94 44 L 86 58 L 42 58 Z" fill="url(#brassRim)" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>')
    glass = "glass" if lit else "darkglass"
    b.append(f'<path d="M 40 58 L 88 58 L 94 132 L 34 132 Z" fill="url(#{glass})" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>')
    for x0, x1 in ((52, 50), (76, 78)):
        b.append(f'<line x1="{x0}" y1="58" x2="{x1}" y2="132" stroke="{BRASS}" stroke-width="4"/>')
    if lit:
        b.append('<path d="M 64 78 C 54 92 56 110 64 116 C 72 110 74 92 64 78 Z" fill="#FFF6D6"/>')
        b.append('<path d="M 64 90 C 60 98 60 108 64 112 C 68 108 68 98 64 90 Z" fill="#FFFFFF"/>')
    else:
        b.append(f'<line x1="58" y1="112" x2="70" y2="112" stroke="#4A4F5C" stroke-width="3"/>')
        b.append('<path d="M 44 64 L 50 64 L 44 124 L 40 124 Z" fill="#FFFFFF" opacity="0.08"/>')
    b.append(f'<path d="M 30 132 L 98 132 L 92 150 L 36 150 Z" fill="url(#brassRim)" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>')
    b.append(f'<rect x="52" y="150" width="24" height="12" rx="3" fill="{BRASS_DARK}" stroke="{INK}" stroke-width="3"/>')
    return svg_doc(w, h, "".join(b), defs)


def host_mark_svg() -> str:
    w, h = 96, 72
    defs = lin("brassRim", [(0, "#FFF1C2", 1), (0.45, BRASS_LIGHT, 1), (1, BRASS, 1)])
    crown = "M 8 60 L 12 20 L 32 38 L 48 10 L 64 38 L 84 20 L 88 60 Z"
    b = [f'<path d="{crown}" fill="{INK}" transform="translate(0 4)"/>',
         f'<path d="{crown}" fill="url(#brassRim)" stroke="{INK}" stroke-width="5" stroke-linejoin="round"/>',
         f'<rect x="8" y="52" width="80" height="12" rx="3" fill="{BRASS}" stroke="{INK}" stroke-width="4"/>']
    for cx, cy in ((12, 18), (48, 8), (84, 18)):
        b.append(f'<circle cx="{cx}" cy="{cy}" r="5" fill="{BRASS_LIGHT}" stroke="{INK}" stroke-width="3"/>')
    # keyhole in the crown band: host = the one who holds the key
    b.append(f'<circle cx="48" cy="40" r="6" fill="{INK}"/><path d="M 45 42 L 51 42 L 53 52 L 43 52 Z" fill="{INK}"/>')
    return svg_doc(w, h, "".join(b), defs)


# ---- Background and panel ---------------------------------------------------------------------

def background_svg() -> str:
    w, h = 1920, 1080
    rng = np.random.default_rng(7)
    defs = (lin("sky", [(0, "#070A12", 1), (0.55, INK, 1), (1, "#1B2233", 1)])
            + rad("moonGlow", [(0, "#D9E4F2", 0.35), (0.4, "#9FB3CC", 0.10), (1, "#9FB3CC", 0)])
            + lin("canal", [(0, "#0E2A31", 1), (1, "#071A1F", 1)])
            + lin("fog", [(0, "#8FA0B8", 0), (0.5, "#8FA0B8", 0.13), (1, "#8FA0B8", 0)])
            + rad("lampGlow", [(0, "#F8C874", 0.55), (0.35, "#E0A24A", 0.18), (1, "#E0A24A", 0)])
            + rad("vign", [(0, INK, 0), (0.65, INK, 0.15), (1, INK, 0.75)], r=0.75))
    b = [f'<rect width="{w}" height="{h}" fill="url(#sky)"/>']
    for _ in range(140):
        x, y = rng.uniform(0, w), rng.uniform(0, 520)
        b.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{rng.uniform(0.8, 2.0):.1f}" fill="#DDE6F2" opacity="{rng.uniform(0.2, 0.7):.2f}"/>')
    b.append('<circle cx="1500" cy="190" r="260" fill="url(#moonGlow)"/>')
    b.append('<circle cx="1500" cy="190" r="74" fill="#D8D2BE" opacity="0.85"/>')
    b.append('<circle cx="1526" cy="172" r="66" fill="#070A12" opacity="0.35"/>')
    # far skyline
    x = -20.0
    far = []
    while x < w:
        bw = float(rng.uniform(60, 150))
        bh = float(rng.uniform(120, 300))
        far.append(f'<rect x="{x:.1f}" y="{760 - bh:.1f}" width="{bw:.1f}" height="{bh + 40:.1f}"/>')
        if rng.uniform() < 0.35:
            far.append(f'<path d="M {x:.1f} {760 - bh:.1f} L {x + bw / 2:.1f} {720 - bh:.1f} L {x + bw:.1f} {760 - bh:.1f} Z"/>')
        x += bw + float(rng.uniform(2, 10))
    b.append(f'<g fill="#141A28">{"".join(far)}</g>')
    # near skyline with lit windows, chimneys and a bell tower
    x = -30.0
    near: list[str] = []
    windows: list[str] = []
    while x < w:
        bw = float(rng.uniform(110, 230))
        bh = float(rng.uniform(200, 420))
        top = 830 - bh
        near.append(f'<rect x="{x:.1f}" y="{top:.1f}" width="{bw:.1f}" height="{bh + 40:.1f}"/>')
        roof = rng.uniform()
        if roof < 0.5:
            near.append(f'<path d="M {x - 6:.1f} {top:.1f} L {x + bw / 2:.1f} {top - bw * 0.28:.1f} L {x + bw + 6:.1f} {top:.1f} Z"/>')
        else:
            near.append(f'<rect x="{x + bw * 0.2:.1f}" y="{top - 50:.1f}" width="22" height="52"/>')
        cols = int(bw // 44)
        rows = int(bh // 60)
        for c in range(cols):
            for r in range(rows):
                if rng.uniform() < 0.28:
                    wx = x + 16 + c * 44
                    wy = top + 26 + r * 60
                    windows.append(f'<rect x="{wx:.1f}" y="{wy:.1f}" width="16" height="24" rx="3" fill="#E9B35E" opacity="{rng.uniform(0.45, 0.9):.2f}"/>')
        x += bw + float(rng.uniform(4, 14))
    b.append(f'<g fill="#0B0F19">{"".join(near)}</g>')
    b += windows
    # bell tower
    b.append('<g fill="#0B0F19"><rect x="330" y="300" width="120" height="560"/><path d="M 318 300 L 390 200 L 462 300 Z"/>'
             '<rect x="386" y="170" width="8" height="34"/></g>')
    b.append('<path d="M 356 372 C 356 330 424 330 424 372 L 430 384 L 350 384 Z" fill="#6E5A2E"/>')
    b.append('<path d="M 352 318 L 428 318 L 428 400 L 352 400 Z" fill="#070A12" opacity="0.55"/>')
    b.append('<path d="M 356 372 C 356 330 424 330 424 372 L 430 384 L 350 384 Z" fill="#8A7038"/>')
    b.append(f'<rect x="0" y="600" width="{w}" height="200" fill="url(#fog)"/>')
    # quay and canal
    b.append(f'<rect x="0" y="838" width="{w}" height="34" fill="#1A1E29"/>')
    b.append(f'<rect x="0" y="838" width="{w}" height="4" fill="#2C3242"/>')
    b.append(f'<rect x="0" y="872" width="{w}" height="{h - 872}" fill="url(#canal)"/>')
    for i in range(9):
        lx = 90 + i * 225
        b.append(f'<rect x="{lx - 3}" y="716" width="6" height="124" fill="#0A0C12"/>')
        b.append(f'<circle cx="{lx}" cy="712" r="70" fill="url(#lampGlow)"/>')
        b.append(f'<path d="M {lx - 11} 694 L {lx + 11} 694 L {lx + 8} 724 L {lx - 8} 724 Z" fill="#FFD98A"/>')
        b.append(f'<rect x="{lx - 14}" y="690" width="28" height="5" fill="#0A0C12"/>')
        b.append(f'<rect x="{lx - 9}" y="876" width="18" height="{150 - i % 3 * 20}" fill="#E0A24A" opacity="0.10"/>')
    for k in range(26):
        y = 890 + k * 7
        b.append(f'<path d="M 0 {y} Q 240 {y - 4} 480 {y} T 960 {y} T 1440 {y} T 1920 {y}" fill="none" stroke="#7FB7B0" stroke-width="1.5" opacity="{0.10 - k * 0.003:.3f}"/>')
    b.append(f'<rect width="{w}" height="{h}" fill="url(#vign)"/>')
    return svg_doc(w, h, "".join(b), defs)


def panel_svg() -> str:
    w = h = 256
    defs = (lin("brassRim", [(0, BRASS_LIGHT, 1), (0.5, BRASS, 1), (1, BRASS_DARK, 1)])
            + lin("panelFill", [(0, "#1C1722", 0.94), (1, "#120F17", 0.94)]))
    b = [f'<rect x="6" y="6" width="{w - 12}" height="{h - 12}" rx="18" fill="url(#panelFill)" stroke="{INK}" stroke-width="6"/>',
         f'<rect x="12" y="12" width="{w - 24}" height="{h - 24}" rx="14" fill="none" stroke="url(#brassRim)" stroke-width="5"/>',
         f'<rect x="22" y="22" width="{w - 44}" height="{h - 44}" rx="8" fill="none" stroke="{rgba(BRASS, 0.35)}" stroke-width="2"/>']
    # corner brackets: a brass elbow with a rivet
    for sx, sy in ((1, 1), (-1, 1), (1, -1), (-1, -1)):
        ox, oy = (0 if sx > 0 else w), (0 if sy > 0 else h)
        b.append(f'<g transform="translate({ox} {oy}) scale({sx} {sy})">'
                 f'<path d="M 4 44 L 4 14 Q 4 4 14 4 L 44 4 L 44 14 L 20 14 Q 14 14 14 20 L 14 44 Z" fill="url(#brassRim)" stroke="{INK}" stroke-width="3" stroke-linejoin="round"/>'
                 + rivet(22, 22, 5) + '</g>')
    return svg_doc(w, h, "".join(b), defs)


# ---- Sounds -----------------------------------------------------------------------------------

def handbell(freq: float, dur: float, decay: float) -> np.ndarray:
    """A small brass handbell: hum, prime, tierce and upper partials, with a short strike."""
    t = np.arange(int(SR * dur)) / SR
    parts = [(0.5, 0.35), (1.0, 1.0), (1.2, 0.55), (1.5, 0.3), (2.0, 0.45), (2.5, 0.2), (3.0, 0.15)]
    sig = sum(a * np.sin(2 * np.pi * freq * r * t + r) * np.exp(-t * decay * (0.6 + 0.35 * r)) for r, a in parts)
    return sig * np.minimum(t / 0.002, 1.0)


def finish(buf: np.ndarray, peak_db: float = -3.0, fade: float = 0.02) -> np.ndarray:
    buf = buf / np.max(np.abs(buf)) * 10 ** (peak_db / 20)
    n = int(fade * SR)
    buf[-n:] *= np.linspace(1, 0, n)
    return buf


def ready_sound() -> np.ndarray:
    """A brass switch click, then one short bright bell (A6): a lamp being lit."""
    dur = 0.26
    buf = np.zeros(int(SR * dur))
    rng = np.random.default_rng(21)
    n = int(SR * 0.018)
    t = np.arange(n) / SR
    click = rng.uniform(-1, 1, n) * np.exp(-t * 380)
    click += 0.8 * np.sin(2 * np.pi * 2600 * t) * np.exp(-t * 300)
    buf[:n] += click * 0.9
    bell = handbell(1760.0, dur - 0.035, 16.0)
    i = int(0.035 * SR)
    buf[i:i + len(bell)] += bell * 0.8
    return finish(buf)


def start_sound() -> np.ndarray:
    """Three rising handbell strikes, D5, A5, D6: the night begins."""
    dur = 0.76
    buf = np.zeros(int(SR * dur))
    for freq, at, gain in ((587.33, 0.0, 0.75), (880.0, 0.14, 0.85), (1174.66, 0.28, 1.0)):
        sig = handbell(freq, dur - at, 5.5)
        i = int(at * SR)
        buf[i:i + len(sig)] += sig * gain
    return finish(buf, fade=0.05)


def write_wav(path: Path, buf: np.ndarray) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(path), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(SR)
        f.writeframes((buf * 32767).astype("<i2").tobytes())


# ---- Preview mockup ---------------------------------------------------------------------------

def compose_preview() -> None:
    from PIL import Image, ImageDraw, ImageFont
    bg = Image.open(OUT / "lobby_background.png").convert("RGBA")
    panel = Image.open(OUT / "lobby_panel.png").convert("RGBA")

    def nine(dst: Image.Image, x: int, y: int, w: int, h: int, m: int = 64) -> None:
        p = panel
        pw, ph = p.size
        xs = [0, m, pw - m, pw]
        ys = [0, m, ph - m, ph]
        dx = [x, x + m, x + w - m, x + w]
        dy = [y, y + m, y + h - m, y + h]
        for i in range(3):
            for j in range(3):
                piece = p.crop((xs[i], ys[j], xs[i + 1], ys[j + 1]))
                tw, th = dx[i + 1] - dx[i], dy[j + 1] - dy[j]
                if tw > 0 and th > 0:
                    dst.alpha_composite(piece.resize((tw, th)), (dx[i], dy[j]))

    cin = str(ROOT / "assets/fonts/cinzel/Cinzel-Variable.ttf")
    atk = str(ROOT / "assets/fonts/atkinson_hyperlegible/AtkinsonHyperlegible-Bold.ttf")
    atk_r = str(ROOT / "assets/fonts/atkinson_hyperlegible/AtkinsonHyperlegible-Regular.ttf")

    def font(path: str, size: int, weight: int | None = None) -> ImageFont.FreeTypeFont:
        fnt = ImageFont.truetype(path, size)
        if weight is not None:
            fnt.set_variation_by_axes([weight])
        return fnt

    d = ImageDraw.Draw(bg)
    d.text((64, 40), "LOBBY", font=font(cin, 56, 700), fill=BRASS_LIGHT)
    d.text((66, 112), "Campaign, Night 1  ·  hosted at 192.168.1.24:24600", font=font(atk_r, 22), fill=TEXT_DIM)
    logo = ROOT / "assets/ui/logo/bell_and_brine_logo.png"
    if not logo.exists():
        logo = ROOT / "assets/ui/logo/bell_and_brine_logo@2x.png"
    if logo.exists():
        lg = Image.open(logo).convert("RGBA")
        lg = lg.resize((300, int(300 * lg.height / lg.width)))
        bg.alpha_composite(lg, (1560, 30))

    nine(bg, 48, 160, 1120, 800)
    nine(bg, 1192, 160, 680, 390)
    nine(bg, 1192, 570, 330, 390)
    nine(bg, 1542, 570, 330, 390)
    d = ImageDraw.Draw(bg)
    d.text((96, 186), "PARTY · 4 OF 6", font=font(cin, 30, 700), fill=BRASS_LIGHT)
    d.text((1240, 186), "DIFFICULTY", font=font(cin, 30, 700), fill=BRASS_LIGHT)
    d.text((1240, 236), "Fathom 2   ·   Steady Clock off", font=font(atk_r, 24), fill=BONE)
    d.text((1240, 276), "Scaling for 4 players: threat ×1.49", font=font(atk_r, 24), fill=BONE)
    d.text((1232, 596), "SCALING", font=font(cin, 26, 700), fill=BRASS_LIGHT)
    d.text((1582, 596), "CHAT", font=font(cin, 26, 700), fill=BRASS_LIGHT)

    rows = [(1, "Stan (host)", "kitchen_witch", "Kitchen Witch", True, True),
            (2, "Mira", "lamplighter", "Lamplighter", True, False),
            (3, "Odo", None, "choosing class", False, False),
            (4, "Wren", "notary_of_the_deep", "Notary of the Deep", True, False),
            (None, None, None, None, False, False),
            (None, None, None, None, False, False)]
    y = 240
    for slot, name, cls, cls_name, ready, host in rows:
        frame = Image.open(OUT / ("slot_frame_empty.png" if slot is None else f"slot_frame_{slot}.png")).convert("RGBA")
        frame = frame.resize((SLOT_W // 2, SLOT_H // 2), Image.LANCZOS)
        x = 76
        bg.alpha_composite(frame, (x, y))
        dd = ImageDraw.Draw(bg)
        if slot is None:
            dd.text((x + NAME_RECT[0] // 2 + 20, y + 52), "Waiting for a player…", font=font(atk_r, 26), fill="#8A8690", anchor="lm")
        else:
            px, py, pw, ph = PORTRAIT_RECT
            port = Image.open(OUT / (f"portrait_{cls}.png" if cls else "portrait_random.png")).convert("RGBA")
            port = port.resize((pw // 2, ph // 2), Image.LANCZOS)
            bg.alpha_composite(port, (x + px // 2, y + py // 2))
            dd = ImageDraw.Draw(bg)
            nx = x + NAME_RECT[0] // 2 + 20
            dd.text((nx, y + 28), name, font=font(atk, 30), fill=BONE)
            dd.text((nx, y + 64), cls_name, font=font(atk_r, 22), fill=LAMP if cls else TEXT_DIM)
            dd.text((x + LAMP_RECT[0] // 2 - 16, y + 52), "Ready" if ready else "Not ready", font=font(atk, 24),
                    fill=BRASS_LIGHT if ready else TEXT_DIM, anchor="rm")
            if host:
                hm = Image.open(OUT / "host_mark.png").convert("RGBA").resize((HOST_RECT[2] // 2, HOST_RECT[3] // 2), Image.LANCZOS)
                bg.alpha_composite(hm, (x + HOST_RECT[0] // 2, y + HOST_RECT[1] // 2))
            lamp = Image.open(OUT / f"ready_lamp_{'lit' if ready else 'unlit'}.png").convert("RGBA")
            lamp = lamp.resize((LAMP_RECT[2] // 2, LAMP_RECT[3] // 2), Image.LANCZOS)
            bg.alpha_composite(lamp, (x + LAMP_RECT[0] // 2, y + LAMP_RECT[1] // 2))
            dd = ImageDraw.Draw(bg)
            
        y += 116
    d = ImageDraw.Draw(bg)
    d.rounded_rectangle((1330, 990, 1530, 1050), radius=8, outline=BRASS, width=3, fill="#2A2130")
    d.text((1430, 1020), "Ready", font=font(atk, 28), fill=BONE, anchor="mm")
    d.rounded_rectangle((1560, 990, 1840, 1050), radius=8, outline=BRASS_LIGHT, width=3, fill="#3A2E1C")
    d.text((1700, 1020), "Start (3 of 4 ready)", font=font(atk, 28), fill=BRASS_LIGHT, anchor="mm")
    out = ROOT / "docs/art/mockups/lobby_look.png"
    bg.convert("RGB").save(out, optimize=True)


def main() -> None:
    TMP.mkdir(parents=True, exist_ok=True)
    OUT.mkdir(parents=True, exist_ok=True)
    for p in range(1, 7):
        job(f"slot_{p}", slot_svg(p), SLOT_W, SLOT_H, OUT / f"slot_frame_{p}.png")
    job("slot_empty", slot_svg(None), SLOT_W, SLOT_H, OUT / "slot_frame_empty.png")
    for cls in CROPS:
        job(f"portrait_{cls}", portrait_svg(cls), PORTRAIT, PORTRAIT, OUT / f"portrait_{cls}.png")
    job("portrait_random", random_portrait_svg(), PORTRAIT, PORTRAIT, OUT / "portrait_random.png")
    for lit in (False, True):
        job(f"lamp_{lit}", lamp_svg(lit), 128, 176, OUT / f"ready_lamp_{'lit' if lit else 'unlit'}.png")
    job("host_mark", host_mark_svg(), 96, 72, OUT / "host_mark.png")
    job("background", background_svg(), 1920, 1080, OUT / "lobby_background.png")
    job("panel", panel_svg(), 256, 256, OUT / "lobby_panel.png")
    jobs = TMP / "jobs.json"
    jobs.write_text(json.dumps(JOBS))
    subprocess.run(["node", str(ROOT / "tools/art/render_batch.js"), str(jobs)], check=True, cwd=ROOT)
    write_wav(ROOT / "assets/sfx/lobby/lobby_ready.wav", ready_sound())
    write_wav(ROOT / "assets/sfx/lobby/lobby_start.wav", start_sound())
    compose_preview()
    print("lobby assets written")


if __name__ == "__main__":
    main()

