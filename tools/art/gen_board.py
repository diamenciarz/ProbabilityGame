"""Hex tiles, highlights, telegraph overlays and movement trail overlays (SVG, Godot-safe).

Run: python3 tools/art/gen_board.py
Every per-hex file is 256 x 296 (2x), a pointy-top hex centred at (128, 148)
with circumradius 148, so it matches a 128 px wide hex at 1x. Shape files
(line, cone, flower) use the same hex size, with the origin hex's centre
given in docs/art/asset-manifest.md. No filters or text, so ThorVG renders
them as a browser does.
"""
from __future__ import annotations

import math

from svgkit import BONE, INK, LAMP, f, rng, write

R = 148.0
HW = 256.0  # hex width at 2x
VS = 222.0  # vertical spacing (3/4 of 296)
AIMED, MARKED, SUMMON, HOSTILE = "#FC6E0A", "#A861F2", "#42B6CB", "#E5484D"
TILES = "assets/tiles"
TEL = "assets/ui/telegraphs"


def hex_pts(cx: float, cy: float, r: float = R) -> str:
    return " ".join(f"{f(cx + r * math.cos(math.radians(60 * i - 90)))},{f(cy + r * math.sin(math.radians(60 * i - 90)))}" for i in range(6))


def hexpath(cx: float, cy: float, r: float = R) -> str:
    return "M " + " L ".join(hex_pts(cx, cy, r).split(" ")) + " Z"


def doc(w: float, h: float, body: str, defs: str = "") -> str:
    d = f"<defs>{defs}</defs>" if defs else ""
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{f(w)}" height="{f(h)}" viewBox="0 0 {f(w)} {f(h)}">{d}{body}</svg>\n'


def axial(q: int, r: int, ox: float, oy: float) -> tuple[float, float]:
    """Axial (q, r) to pixel centre at 2x, pointy-top."""
    return ox + HW * (q + r / 2), oy + VS * r


# ------------------------------------------------------------------ tiles

def tile_floor() -> str:
    g = rng(31)
    body = [f'<polygon points="{hex_pts(128, 148, R - 1)}" fill="#262D3A"/>']
    clip = f'<clipPath id="h"><polygon points="{hex_pts(128, 148, R - 4)}"/></clipPath>'
    stones = []
    for row in range(-1, 13):
        y = row * 26
        off = 0 if row % 2 else 18
        x = -20 + off
        while x < 270:
            w = g.uniform(30, 44)
            c = g.choice(["#2A3140", "#2D3443", "#283040", "#30384A"])
            stones.append(f'<rect x="{f(x + 2)}" y="{f(y + 2)}" width="{f(w - 4)}" height="22" rx="8" fill="{c}"/>')
            if g.random() < 0.3:
                stones.append(f'<rect x="{f(x + 6)}" y="{f(y + 4)}" width="{f(w * 0.5)}" height="3" rx="1.5" fill="{BONE}" opacity="0.05"/>')
            x += w
    body.append(f'<g clip-path="url(#h)">{"".join(stones)}</g>')
    body.append(f'<polygon points="{hex_pts(128, 148, R - 2)}" fill="none" stroke="#171C26" stroke-width="4"/>')
    return doc(256, 296, "".join(body), clip)


def tile_water() -> str:
    g = rng(32)
    defs = (f'<linearGradient id="w" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#163C44"/>'
            f'<stop offset="1" stop-color="#0D262C"/></linearGradient><clipPath id="h"><polygon points="{hex_pts(128, 148, R - 4)}"/></clipPath>')
    body = [f'<polygon points="{hex_pts(128, 148, R - 1)}" fill="url(#w)"/>']
    rip = []
    for _ in range(18):
        x, y, w = g.uniform(0, 230), g.uniform(10, 290), g.uniform(30, 80)
        rip.append(f'<path d="M {f(x)} {f(y)} q {f(w / 4)} -5 {f(w / 2)} 0 t {f(w / 2)} 0" fill="none" stroke="{BONE}" stroke-width="2.5" opacity="{f(g.uniform(0.06, 0.16))}"/>')
    body.append(f'<g clip-path="url(#h)">{"".join(rip)}</g>')
    # stone lip so canal hexes read as lower than the street
    body.append(f'<polygon points="{hex_pts(128, 148, R - 4)}" fill="none" stroke="#0A1A1E" stroke-width="8"/>')
    return doc(256, 296, "".join(body), defs)


def tile_wall() -> str:
    """Obstacle: a raised brick block, lighter top face, dark sides drop 28 px."""
    top = 120
    body = [f'<polygon points="{hex_pts(128, 148, R - 1)}" fill="#141821"/>',
            f'<polygon points="{hex_pts(128, top, R - 10)}" fill="#3B4252"/>']
    clip = f'<clipPath id="t"><polygon points="{hex_pts(128, top, R - 14)}"/></clipPath>'
    bricks = []
    for row in range(0, 12):
        y = row * 24 - 10
        off = 0 if row % 2 else 26
        for k in range(-1, 6):
            x = k * 52 + off
            bricks.append(f'<rect x="{f(x + 2)}" y="{f(y + 2)}" width="48" height="20" rx="2" fill="#454D5F"/>')
    body.append(f'<g clip-path="url(#t)">{"".join(bricks)}</g>')
    body.append(f'<polygon points="{hex_pts(128, top, R - 10)}" fill="none" stroke="{LAMP}" stroke-width="3" opacity="0.25"/>')
    # brass cap rivets mark it as solid
    for a in range(6):
        x = 128 + (R - 30) * math.cos(math.radians(60 * a - 90))
        y = top + (R - 30) * math.sin(math.radians(60 * a - 90))
        body.append(f'<circle cx="{f(x)}" cy="{f(y)}" r="6" fill="#B08D46" stroke="{INK}" stroke-width="2"/>')
    return doc(256, 296, "".join(body), clip)


def tile_hazard() -> str:
    """Bile ooze on cobbles. Shape cue: Bone hazard chevrons around the rim, not just colour."""
    g = rng(33)
    body = [tile_floor().split(">", 1)[1].rsplit("</svg>", 1)[0]]
    blob = []
    for i in range(12):
        a = math.radians(i * 30)
        rr = g.uniform(70, 96)
        blob.append(f"{f(128 + rr * math.cos(a))},{f(148 + rr * math.sin(a) * 1.05)}")
    body.append(f'<polygon points="{" ".join(blob)}" fill="#3E6E2E" opacity="0.85" stroke="#4F8A3A" stroke-width="6" stroke-linejoin="round"/>')
    for x, y, r in ((110, 130, 10), (150, 170, 7), (140, 120, 5), (100, 175, 6)):
        body.append(f'<circle cx="{x}" cy="{y}" r="{r}" fill="none" stroke="#B6E38F" stroke-width="3" opacity="0.8"/>')
    for i in range(6):
        a = 60 * i - 60
        x = 128 + (R - 26) * math.cos(math.radians(a - 30))
        y = 148 + (R - 26) * math.sin(math.radians(a - 30))
        body.append(f'<path d="M -12 -6 L 0 6 L 12 -6" transform="translate({f(x)} {f(y)}) rotate({f(a + 60)})" '
                    f'fill="none" stroke="{BONE}" stroke-width="5" stroke-linecap="round" stroke-linejoin="round"/>')
    return doc(256, 296, "".join(body))


def highlight(kind: str) -> str:
    if kind == "hover":
        return doc(256, 296, f'<polygon points="{hex_pts(128, 148, R - 6)}" fill="{BONE}" fill-opacity="0.08" stroke="{BONE}" stroke-width="4"/>')
    if kind == "selected":
        return doc(256, 296, f'<polygon points="{hex_pts(128, 148, R - 5)}" fill="none" stroke="{INK}" stroke-width="12"/>'
                             f'<polygon points="{hex_pts(128, 148, R - 5)}" fill="none" stroke="{LAMP}" stroke-width="7"/>'
                             f'<polygon points="{hex_pts(128, 148, R - 18)}" fill="none" stroke="{LAMP}" stroke-width="2.5"/>')
    if kind == "reachable":
        dots = "".join(f'<circle cx="{f(x)}" cy="{f(y)}" r="5" fill="{BONE}"/>'
                       for x, y in _edge_points(128, 148, R - 12, 5))
        return doc(256, 296, f'<polygon points="{hex_pts(128, 148, R - 12)}" fill="{BONE}" fill-opacity="0.12"/>{dots}')
    raise ValueError(kind)


def _edge_points(cx, cy, r, per_edge):
    pts = [(cx + r * math.cos(math.radians(60 * i - 90)), cy + r * math.sin(math.radians(60 * i - 90))) for i in range(6)]
    out = []
    for i in range(6):
        a, b = pts[i], pts[(i + 1) % 6]
        for k in range(per_edge):
            t = k / per_edge
            out.append((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t))
    return out


# ------------------------------------------------------------------ telegraphs

def hatch(cx: float, cy: float, colour: str, op: float, cid: str) -> str:
    lines = "".join(f'<line x1="{f(cx - 200 + k)}" y1="{f(cy + 180)}" x2="{f(cx - 20 + k)}" y2="{f(cy - 180)}" stroke="{colour}" stroke-width="7" opacity="{f(op)}"/>'
                    for k in range(-40, 420, 26))
    return f'<g clip-path="url(#{cid})">{lines}</g>'


def rune(cx: float, cy: float, s: float = 1.0) -> str:
    d = (f"M {f(cx)} {f(cy - 52 * s)} L {f(cx + 32 * s)} {f(cy)} L {f(cx)} {f(cy + 52 * s)} L {f(cx - 32 * s)} {f(cy)} Z "
         f"M {f(cx - 32 * s)} {f(cy)} L {f(cx + 32 * s)} {f(cy)} M {f(cx)} {f(cy - 52 * s)} L {f(cx)} {f(cy - 20 * s)}")
    return (f'<path d="{d}" fill="none" stroke="{INK}" stroke-width="12" stroke-linejoin="round"/>'
            f'<path d="{d}" fill="none" stroke="{BONE}" stroke-width="6" stroke-linejoin="round"/>')


def tel_outline(anchor: str, cx: float, cy: float) -> str:
    if anchor == "aimed":
        return (f'<polygon points="{hex_pts(cx, cy, R - 6)}" fill="none" stroke="{INK}" stroke-width="12"/>'
                f'<polygon points="{hex_pts(cx, cy, R - 6)}" fill="none" stroke="{AIMED}" stroke-width="7"/>')
    if anchor == "marked":
        return (f'<polygon points="{hex_pts(cx, cy, R - 6)}" fill="none" stroke="{INK}" stroke-width="12"/>'
                f'<polygon points="{hex_pts(cx, cy, R - 6)}" fill="none" stroke="{MARKED}" stroke-width="7"/>'
                + rune(cx, cy, 0.7))
    if anchor == "summon":
        dots = "".join(f'<circle cx="{f(x)}" cy="{f(y)}" r="7" fill="{SUMMON}" stroke="{INK}" stroke-width="2.5"/>'
                       for x, y in _edge_points(cx, cy, R - 8, 6))
        return dots
    if anchor == "ally_danger":
        # Ink-backed 7 px double outline: stays 2 px on screen at 0.6x zoom (first-night.md 1.8, check 11)
        return "".join(f'<polygon points="{hex_pts(cx, cy, R - inset)}" fill="none" stroke="{INK}" stroke-width="12"/>'
                       f'<polygon points="{hex_pts(cx, cy, R - inset)}" fill="none" stroke="{HOSTILE}" stroke-width="7"/>'
                       for inset in (6, 24))
    raise ValueError(anchor)


def tel_fill(anchor: str, cx: float, cy: float, cid: str) -> tuple[str, str]:
    clip = f'<clipPath id="{cid}"><polygon points="{hex_pts(cx, cy, R - 10)}"/></clipPath>'
    col = {"aimed": AIMED, "marked": MARKED, "summon": SUMMON, "ally_danger": HOSTILE}[anchor]
    body = f'<polygon points="{hex_pts(cx, cy, R - 10)}" fill="{col}" fill-opacity="0.35"/>'
    if anchor == "aimed":
        body += hatch(cx, cy, col, 0.75, cid)
    return body, clip


SHAPES = {
    # name: list of axial offsets (origin hex = the monster or anchor point)
    "single": [(0, 0)],
    "line3": [(1, 0), (2, 0), (3, 0)],
    "cone": [(1, 0), (2, -1), (2, 0), (1, 1)],
    "flower7": [(0, 0), (1, 0), (1, -1), (0, -1), (-1, 0), (-1, 1), (0, 1)],
}


def shape_canvas(cells):
    xs, ys = zip(*[axial(q, r, 0, 0) for q, r in cells + [(0, 0)]])
    pad = 8
    ox, oy = -min(xs) + HW / 2 + pad, -min(ys) + R + pad
    w = max(xs) - min(xs) + HW + 2 * pad
    h = max(ys) - min(ys) + 2 * R + 2 * pad
    return ox, oy, w, h


def telegraph_files() -> dict[str, str]:
    out = {}
    for anchor in ("aimed", "marked", "summon", "ally_danger"):
        out[f"{TEL}/{anchor}_hex_outline.svg"] = doc(256, 296, tel_outline(anchor, 128, 148))
        body, clip = tel_fill(anchor, 128, 148, "c")
        out[f"{TEL}/{anchor}_hex_fill.svg"] = doc(256, 296, body, clip)
    for name, cells in SHAPES.items():
        ox, oy, w, h = shape_canvas(cells)
        for anchor in ("aimed", "marked"):
            outline, fill, clips = [], [], []
            for i, (q, r) in enumerate(cells):
                cx, cy = axial(q, r, ox, oy)
                b, c = tel_fill(anchor, cx, cy, f"c{i}")
                fill.append(b)
                clips.append(c)
                outline.append(tel_outline(anchor, cx, cy))
            tether = ""
            if anchor == "aimed" and name != "single":
                ex, ey = axial(*cells[-1], ox, oy)
                tether = (f'<line x1="{f(ox)}" y1="{f(oy)}" x2="{f(ex)}" y2="{f(ey)}" stroke="{INK}" stroke-width="12" stroke-linecap="round"/>'
                          f'<line x1="{f(ox)}" y1="{f(oy)}" x2="{f(ex)}" y2="{f(ey)}" stroke="{AIMED}" stroke-width="6" stroke-linecap="round"/>')
            out[f"{TEL}/{anchor}_{name}_outline.svg"] = doc(w, h, tether + "".join(outline))
            out[f"{TEL}/{anchor}_{name}_fill.svg"] = doc(w, h, "".join(fill), "".join(clips))
    # impact flash: jagged burst inside one hex
    pts = []
    for i in range(24):
        a = math.radians(i * 15 - 90)
        rr = R - 8 if i % 2 == 0 else R * 0.55
        pts.append(f"{f(128 + rr * math.cos(a))},{f(148 + rr * math.sin(a))}")
    out[f"{TEL}/impact_flash.svg"] = doc(256, 296,
        f'<polygon points="{hex_pts(128, 148, R - 4)}" fill="{BONE}" fill-opacity="0.35"/>'
        f'<polygon points="{" ".join(pts)}" fill="#FFFFFF" stroke="{BONE}" stroke-width="4" stroke-linejoin="round"/>'
        f'<polygon points="{hex_pts(128, 148, R * 0.3)}" fill="{LAMP}"/>')
    # order badge backplate and warning ring for the intent's countdown
    out[f"{TEL}/order_badge.svg"] = doc(64, 64, f'<circle cx="32" cy="32" r="29" fill="{INK}"/><circle cx="32" cy="32" r="25" fill="#1A1620" stroke="{BONE}" stroke-width="4"/>')
    out[f"{TEL}/warning_ring_under.svg"] = doc(64, 64, f'<circle cx="32" cy="32" r="24" fill="none" stroke="{INK}" stroke-width="12"/><circle cx="32" cy="32" r="24" fill="none" stroke="#3B3A3F" stroke-width="7"/>')
    out[f"{TEL}/warning_ring_fill.svg"] = doc(64, 64, f'<circle cx="32" cy="32" r="24" fill="none" stroke="{BONE}" stroke-width="7"/>')
    out[f"{TEL}/push_arrow.svg"] = doc(96, 64, f'<path d="M 6 22 L 56 22 L 56 6 L 90 32 L 56 58 L 56 42 L 6 42 Z" fill="{BONE}" stroke="{INK}" stroke-width="5" stroke-linejoin="round"/>')
    return out


# ------------------------------------------------------------------ movement trails (Kitchen Witch butter)

def butter_trail() -> str:
    """Butter trail tile overlay: a glossy smear across the hex with shine streaks and dotted rim."""
    g = rng(41)
    blob = []
    for i in range(14):
        a = math.radians(i * 360 / 14)
        rr = g.uniform(92, 118)
        blob.append(f"{f(128 + rr * math.cos(a))},{f(148 + rr * math.sin(a) * 1.1)}")
    body = [f'<polygon points="{" ".join(blob)}" fill="#F3D774" fill-opacity="0.55" stroke="#FFF1B0" stroke-width="4" stroke-linejoin="round" stroke-dasharray="14 10"/>']
    for x, y, w in ((70, 120, 70), (110, 165, 90), (90, 200, 50), (150, 100, 40)):
        body.append(f'<path d="M {x} {y} l {w} -14" stroke="#FFFBE8" stroke-width="6" stroke-linecap="round" opacity="0.8"/>')
    return doc(256, 296, "".join(body))


def butter_trail_melting() -> str:
    """The same trail half melted: thinner, broken into droplets."""
    g = rng(42)
    body = []
    for _ in range(9):
        x, y, r = g.uniform(60, 196), g.uniform(80, 220), g.uniform(10, 24)
        body.append(f'<ellipse cx="{f(x)}" cy="{f(y)}" rx="{f(r)}" ry="{f(r * 0.7)}" fill="#F3D774" fill-opacity="0.45" stroke="#FFF1B0" stroke-width="3"/>')
    return doc(256, 296, "".join(body))


if __name__ == "__main__":
    files = {
        f"{TILES}/tile_floor_cobble.svg": tile_floor(),
        f"{TILES}/tile_water_canal.svg": tile_water(),
        f"{TILES}/tile_wall.svg": tile_wall(),
        f"{TILES}/tile_hazard_bile.svg": tile_hazard(),
        f"{TILES}/highlight_hover.svg": highlight("hover"),
        f"{TILES}/highlight_selected.svg": highlight("selected"),
        f"{TILES}/highlight_reachable.svg": highlight("reachable"),
        f"{TILES}/overlay_butter_trail.svg": butter_trail(),
        f"{TILES}/overlay_butter_trail_melting.svg": butter_trail_melting(),
    }
    files.update(telegraph_files())
    for p, t in files.items():
        write(p, t)
    print(f"{len(files)} board files written")
