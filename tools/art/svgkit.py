"""Small helpers shared by the UI art generators in tools/art/.

Everything here writes plain SVG with gradients only (no filters, no <text>),
so Godot's ThorVG importer renders it the same as a browser does.
"""
from __future__ import annotations

import math
import random
from pathlib import Path

from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen
from fontTools.ttLib import TTFont

ROOT = Path(__file__).resolve().parents[2]

# World palette (docs/art-audio-guide.md section 4.1) plus UI tones.
INK = "#0E1420"
SLATE = "#2A3140"
TEAL = "#12343B"
BRASS = "#B08D46"
LAMP = "#D9B98A"
BONE = "#E6E0D2"
PLUM = "#4A3A6B"
BILE = "#4F8A3A"
# UI-only tones (decorative, never gameplay signals).
BRASS_DARK = "#5E4720"
BRASS_DEEP = "#3A2B14"
BRASS_LIGHT = "#E8CB86"
VERDIGRIS = "#5FA58E"
VERDIGRIS_DARK = "#2F6B5C"
VELVET = "#17131D"
VELVET_LIGHT = "#241D2B"
IRON = "#3B3A3F"
IRON_LIGHT = "#6A6670"
TEXT_DIM = "#8F897C"


def f(v: float) -> str:
    s = f"{v:.2f}".rstrip("0").rstrip(".")
    return "0" if s in ("-0", "") else s


def svg_doc(w: float, h: float, body: str, defs: str = "") -> str:
    d = f"<defs>{defs}</defs>" if defs else ""
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{f(w)}" height="{f(h)}" '
        f'viewBox="0 0 {f(w)} {f(h)}">{d}{body}</svg>\n'
    )


def lin(id_: str, stops: list[tuple[float, str, float]], x1=0, y1=0, x2=0, y2=1, units="objectBoundingBox") -> str:
    st = "".join(f'<stop offset="{f(o)}" stop-color="{c}" stop-opacity="{f(a)}"/>' for o, c, a in stops)
    return (
        f'<linearGradient id="{id_}" x1="{f(x1)}" y1="{f(y1)}" x2="{f(x2)}" y2="{f(y2)}" '
        f'gradientUnits="{units}">{st}</linearGradient>'
    )


def rad(id_: str, stops: list[tuple[float, str, float]], cx=0.5, cy=0.5, r=0.5, units="objectBoundingBox") -> str:
    st = "".join(f'<stop offset="{f(o)}" stop-color="{c}" stop-opacity="{f(a)}"/>' for o, c, a in stops)
    return (
        f'<radialGradient id="{id_}" cx="{f(cx)}" cy="{f(cy)}" r="{f(r)}" '
        f'gradientUnits="{units}">{st}</radialGradient>'
    )


def write(rel: str, text: str) -> Path:
    p = ROOT / rel
    p.parent.mkdir(parents=True, exist_ok=True)
    p.write_text(text, encoding="utf-8")
    return p


# ---------------------------------------------------------------- text outlines

class Outliner:
    def __init__(self, font_path: Path, location: dict[str, float] | None = None):
        self.font = TTFont(str(font_path))
        self.gs = self.font.getGlyphSet(location=location) if location else self.font.getGlyphSet()
        self.cmap = self.font.getBestCmap()
        self.upm = self.font["head"].unitsPerEm
        self.hmtx = self.font["hmtx"]

    def word(self, text: str, x: float, baseline: float, size: float,
             tracking: float = 0.0, kern: dict[int, float] | None = None) -> tuple[str, float]:
        """Return (path d, advance) for text set at (x, baseline)."""
        s = size / self.upm
        parts = []
        cx = x
        for i, ch in enumerate(text):
            g = self.cmap[ord(ch)]
            pen = SVGPathPen(self.gs)
            tp = TransformPen(pen, (s, 0, 0, -s, cx, baseline))
            self.gs[g].draw(tp)
            parts.append(pen.getCommands())
            cx += self.gs[g].width * s + tracking
            if kern and i in kern:
                cx += kern[i]
        return " ".join(parts), cx - x - tracking


# ---------------------------------------------------------------- shapes

def bell_path(cx: float, top: float, h: float) -> dict[str, str]:
    """Bell parts scaled so the body (crown to lip) is h tall."""
    k = h / 180.0

    def P(x: float, y: float) -> str:
        return f"{f(cx + (x - 100) * k)} {f(top + (y - 20) * k)}"

    body = (
        f"M {P(100, 34)} C {P(134, 34)} {P(144, 60)} {P(146, 94)} "
        f"C {P(148, 132)} {P(152, 160)} {P(180, 182)} "
        f"L {P(20, 182)} "
        f"C {P(48, 160)} {P(52, 132)} {P(54, 94)} "
        f"C {P(56, 60)} {P(66, 34)} {P(100, 34)} Z"
    )
    lip = (
        f"M {P(14, 180)} L {P(186, 180)} Q {P(194, 186)} {P(188, 196)} "
        f"L {P(12, 196)} Q {P(6, 186)} {P(14, 180)} Z"
    )
    crown = (
        f"M {P(84, 40)} L {P(84, 24)} Q {P(84, 8)} {P(100, 8)} Q {P(116, 8)} {P(116, 24)} "
        f"L {P(116, 40)} L {P(106, 40)} L {P(106, 26)} Q {P(106, 18)} {P(100, 18)} "
        f"Q {P(94, 18)} {P(94, 26)} L {P(94, 40)} Z"
    )
    shine = (
        f"M {P(76, 50)} C {P(66, 70)} {P(66, 110)} {P(62, 150)} "
        f"L {P(74, 150)} C {P(78, 112)} {P(80, 76)} {P(88, 50)} Z"
    )
    band = (
        f"M {P(50, 150)} L {P(150, 150)} L {P(153, 160)} L {P(47, 160)} Z"
    )
    clapper_c = (cx, top + (204 - 20) * k, 11 * k)
    return {"body": body, "lip": lip, "crown": crown, "shine": shine, "band": band,
            "clapper": f'{f(clapper_c[0])},{f(clapper_c[1])},{f(clapper_c[2])}'}


def bezier(p0, p1, p2, p3, t):
    u = 1 - t
    return (
        u * u * u * p0[0] + 3 * u * u * t * p1[0] + 3 * u * t * t * p2[0] + t * t * t * p3[0],
        u * u * u * p0[1] + 3 * u * u * t * p1[1] + 3 * u * t * t * p2[1] + t * t * t * p3[1],
    )


def polyline(segs: list[tuple], n: int = 40) -> list[tuple[float, float]]:
    pts: list[tuple[float, float]] = []
    for si, (p0, p1, p2, p3) in enumerate(segs):
        for i in range(n + 1):
            if si and i == 0:
                continue
            pts.append(bezier(p0, p1, p2, p3, i / n))
    return pts


def tapered(pts: list[tuple[float, float]], w0: float, w1: float, curl_tip: bool = True) -> tuple[str, list]:
    """Closed path for a tapering stroke along pts. Returns (d, sucker positions)."""
    n = len(pts)
    left, right, suckers = [], [], []
    for i, (x, y) in enumerate(pts):
        a = pts[max(i - 1, 0)]
        b = pts[min(i + 1, n - 1)]
        dx, dy = b[0] - a[0], b[1] - a[1]
        ln = math.hypot(dx, dy) or 1.0
        nx, ny = -dy / ln, dx / ln
        t = i / (n - 1)
        w = (w0 + (w1 - w0) * t ** 0.9) / 2
        left.append((x + nx * w, y + ny * w))
        right.append((x - nx * w, y - ny * w))
        if 4 < i < n - 6 and i % 6 == 0:
            suckers.append((x - nx * w * 0.55, y - ny * w * 0.55, max(w * 0.32, 0.8)))
    d = "M " + " L ".join(f"{f(x)} {f(y)}" for x, y in left)
    d += " L " + " L ".join(f"{f(x)} {f(y)}" for x, y in reversed(right)) + " Z"
    return d, suckers


def waves(x0: float, x1: float, y: float, amp: float, period: float, depth: float) -> str:
    """Closed wavy band: crest line at y, filled down by depth."""
    d = f"M {f(x0)} {f(y)}"
    x = x0
    up = True
    while x < x1:
        nx = min(x + period / 2, x1)
        d += f" Q {f((x + nx) / 2)} {f(y - amp if up else y + amp)} {f(nx)} {f(y)}"
        up = not up
        x = nx
    d += f" L {f(x1)} {f(y + depth)} L {f(x0)} {f(y + depth)} Z"
    return d


def rng(seed: int) -> random.Random:
    return random.Random(seed)
