"""Painted Road at Dusk art: the finished pass over the intro cards, the party strip, spectating, the emotes and the
enemy heckle bubble (docs/art-audio-guide.md section 27; flow in docs/campaign/onboarding.md 4.2 and 4.3).

Run: python3 tools/art/gen_road_dusk_paint.py   (needs numpy and Pillow, and node tools/art/render_batch.js with
Playwright and Chromium; BB_RENDERER=/path/to/other.js swaps the renderer as in gen_class_trials.py.)
     --only cards,strip,chips,pips,spectator,emotes,bubble,preview   redoes some groups only.

Writes the same files, sizes and margins as tools/art/gen_class_trials.py (which still owns the emote sounds), and adds
assets/ui/trials/heckle_bubble.png (256 x 128 nine-patch). Run this after gen_class_trials.py. Every piece is SVG drawn
with lighting, brushed-metal, paper and velvet filters, then a seeded grain pass in numpy:
  - pieces drawn at a fixed size get 2D grain;
  - nine-patches get grain that varies only across their stretch (rows for the strip, distance from the edge for the
    spectator frame), and the bubble's stretchable middle stays flat, so stretching never smears texture.
Texts on the cards come from docs/campaign/road-at-dusk/*.md through gen_class_trials.read_script. Reruns give the same files.
"""
from __future__ import annotations

import base64
import io
import json
import math
import os
import subprocess
import sys
from pathlib import Path

import numpy as np
from PIL import Image

import gen_class_trials as CT
import gen_lobby as LB
from svgkit import (BONE, BRASS, BRASS_DARK, BRASS_DEEP, BRASS_LIGHT, INK, IRON, IRON_LIGHT, LAMP, VELVET, VELVET_LIGHT,
                    VERDIGRIS, VERDIGRIS_DARK, lin, rad, svg_doc, ROOT)

TMP = Path("/tmp/bb_road_paint")
OUT = CT.OUT
JOBS: list[dict] = []
FINISH: list[tuple[Path, float, str, int]] = []  # path, amount, mode ("2d", "rows", "band", or "save" to only recompress), seed

PLUM_ENAMEL = "#5A3E72"
PLUM_DEEP = "#2A1C38"
CANAL = "#2F5A46"
CANAL_DEEP = "#14281F"
WAX = "#8E2A24"

# Heckle bubble (AssetLookup.HECKLE_BUBBLE_*): 256 x 128 at 2x, nine-patch margins left, top, right, bottom.
BUBBLE_W, BUBBLE_H = 256, 128
BUBBLE_MARGIN = (88, 40, 40, 62)
BUBBLE_BODY = (10, 10, 246, 92)  # x0, y0, x1, y1 of the speech body
BUBBLE_R = 24
BUBBLE_TIP = (50, 122)  # the pointer's tip: put it just above the enemy's head
BUBBLE_POINTER = ((36, 90), (72, 90))  # where the pointer leaves the body
BUBBLE_CONTENT = (28, 22, 28, 44)  # text padding inside the stretched bubble: left, top, right, bottom


def job(name: str, svg: str, w: int, h: int, out: Path, grain: float = 0.0, mode: str = "2d") -> None:
    src = TMP / f"{name}.svg"
    src.write_text(svg)
    JOBS.append({"in": str(src), "out": str(out), "w": w, "h": h})
    if (grain > 0 and mode != "none") or mode == "save":
        FINISH.append((out, grain, mode, sum(map(ord, name))))


# ---- Filters ----------------------------------------------------------------------------------

def metal_filter(fid: str, blur: float, scale: float, seed: int, spec: str = "#FFF0C4", patina: float = 0.0,
                 brushed: bool = True, elevation: int = 46) -> str:
    """Bevel lighting from the alpha edge, brushed streaks along x and, optionally, verdigris blotches."""
    f = [f'<filter id="{fid}" x="-8%" y="-8%" width="116%" height="116%" color-interpolation-filters="sRGB">',
         f'<feGaussianBlur in="SourceAlpha" stdDeviation="{blur}" result="h"/>',
         f'<feDiffuseLighting in="h" surfaceScale="{scale}" diffuseConstant="1.32" lighting-color="#FFFFFF" result="dif">'
         f'<feDistantLight azimuth="225" elevation="{elevation}"/></feDiffuseLighting>',
         f'<feSpecularLighting in="h" surfaceScale="{scale}" specularConstant="0.85" specularExponent="20" lighting-color="{spec}" result="spe">'
         f'<feDistantLight azimuth="225" elevation="{elevation}"/></feSpecularLighting>',
         '<feComposite in="spe" in2="SourceAlpha" operator="in" result="speM"/>',
         '<feComposite in="SourceGraphic" in2="dif" operator="arithmetic" k1="1" result="lit"/>']
    layers = ["lit"]
    if brushed:
        f += [f'<feTurbulence type="fractalNoise" baseFrequency="0.004 0.42" numOctaves="2" seed="{seed}" result="br"/>',
              '<feColorMatrix in="br" type="matrix" values="0 0 0 0 1  0 0 0 0 0.95  0 0 0 0 0.85  1.1 0 0 0 -0.42" result="brA"/>',
              '<feComposite in="brA" in2="SourceAlpha" operator="in" result="brM"/>',
              f'<feTurbulence type="fractalNoise" baseFrequency="0.005 0.5" numOctaves="2" seed="{seed + 11}" result="bd"/>',
              '<feColorMatrix in="bd" type="matrix" values="0 0 0 0 0.1  0 0 0 0 0.07  0 0 0 0 0.02  1.2 0 0 0 -0.5" result="bdA"/>',
              '<feComposite in="bdA" in2="SourceAlpha" operator="in" result="bdM"/>']
        layers += ["bdM", "brM"]
    if patina > 0:
        f += [f'<feTurbulence type="fractalNoise" baseFrequency="0.022" numOctaves="4" seed="{seed + 3}" result="pt"/>',
              f'<feColorMatrix in="pt" type="matrix" values="0 0 0 0 0.29  0 0 0 0 0.53  0 0 0 0 0.45  {3.4 * patina:.2f} 0 0 0 {-1.85 * patina:.2f}" result="ptA"/>',
              '<feComposite in="ptA" in2="SourceAlpha" operator="in" result="ptM"/>']
        layers.append("ptM")
    f.append("<feMerge>" + "".join(f'<feMergeNode in="{x}"/>' for x in layers) + "</feMerge>")
    f.append('<feComposite in2="speM" operator="arithmetic" k2="1" k3="1" result="fin"/>')
    f.append('<feComposite in="fin" in2="SourceAlpha" operator="in"/>')
    f.append("</filter>")
    return "".join(f)


def paper_filter(fid: str, seed: int) -> str:
    """Aged parchment: broad mottling, long fibres, foxing spots and a fine tooth, all inside the shape."""
    return (f'<filter id="{fid}" x="0" y="0" width="100%" height="100%" color-interpolation-filters="sRGB">'
            f'<feTurbulence type="fractalNoise" baseFrequency="0.0032" numOctaves="4" seed="{seed}" result="m"/>'
            '<feColorMatrix in="m" type="matrix" values="0 0 0 0 0.42  0 0 0 0 0.29  0 0 0 0 0.12  1.6 0 0 0 -0.62" result="mA"/>'
            f'<feTurbulence type="fractalNoise" baseFrequency="0.9 0.035" numOctaves="2" seed="{seed + 1}" result="fb"/>'
            '<feColorMatrix in="fb" type="matrix" values="0 0 0 0 0.36  0 0 0 0 0.26  0 0 0 0 0.12  1.0 0 0 0 -0.44" result="fbA"/>'
            f'<feTurbulence type="turbulence" baseFrequency="0.018" numOctaves="2" seed="{seed + 2}" result="fx"/>'
            '<feColorMatrix in="fx" type="matrix" values="0 0 0 0 0.45  0 0 0 0 0.27  0 0 0 0 0.09  7 0 0 0 -4.6" result="fxA"/>'
            f'<feTurbulence type="fractalNoise" baseFrequency="0.55" numOctaves="1" seed="{seed + 4}" result="tt"/>'
            '<feColorMatrix in="tt" type="matrix" values="0 0 0 0 1  0 0 0 0 0.97  0 0 0 0 0.9  0.6 0 0 0 -0.26" result="ttA"/>'
            '<feMerge result="all"><feMergeNode in="SourceGraphic"/><feMergeNode in="mA"/><feMergeNode in="fbA"/>'
            '<feMergeNode in="fxA"/><feMergeNode in="ttA"/></feMerge>'
            '<feComposite in="all" in2="SourceAlpha" operator="in"/></filter>')


def velvet_filter(fid: str, seed: int, fx: float = 0.016, fy: float = 0.0014) -> str:
    """Hanging velvet: long vertical folds lit from above, with a soft pile sheen."""
    return (f'<filter id="{fid}" x="0" y="0" width="100%" height="100%" color-interpolation-filters="sRGB">'
            f'<feTurbulence type="fractalNoise" baseFrequency="{fx} {fy}" numOctaves="3" seed="{seed}" result="n"/>'
            '<feDiffuseLighting in="n" surfaceScale="22" diffuseConstant="1.18" lighting-color="#FFFFFF" result="d">'
            '<feDistantLight azimuth="200" elevation="58"/></feDiffuseLighting>'
            '<feComposite in="SourceGraphic" in2="d" operator="arithmetic" k1="1.08" result="m"/>'
            '<feComposite in="m" in2="SourceAlpha" operator="in"/></filter>')


def ink_filter(fid: str, seed: int, amount: float = 1.6) -> str:
    """Letterpress ink: a slightly ragged edge and a faint bleed."""
    return (f'<filter id="{fid}" x="-2%" y="-10%" width="104%" height="120%" color-interpolation-filters="sRGB">'
            f'<feTurbulence type="fractalNoise" baseFrequency="0.09" numOctaves="2" seed="{seed}" result="n"/>'
            f'<feDisplacementMap in="SourceGraphic" in2="n" scale="{amount}" xChannelSelector="R" yChannelSelector="G" result="d"/>'
            '<feGaussianBlur in="d" stdDeviation="0.9" result="b"/>'
            '<feColorMatrix in="b" type="matrix" values="1 0 0 0 0  0 1 0 0 0  0 0 1 0 0  0 0 0 0.35 0" result="bleed"/>'
            '<feMerge><feMergeNode in="bleed"/><feMergeNode in="d"/></feMerge></filter>')


def hammered_filter(fid: str, seed: int, freq: float = 0.09, scale: float = 2.4) -> str:
    """Hammered enamel and iron: small dents lit from the top left."""
    return (f'<filter id="{fid}" x="0" y="0" width="100%" height="100%" color-interpolation-filters="sRGB">'
            f'<feTurbulence type="fractalNoise" baseFrequency="{freq}" numOctaves="2" seed="{seed}" result="n"/>'
            f'<feDiffuseLighting in="n" surfaceScale="{scale}" diffuseConstant="1.22" lighting-color="#FFFFFF" result="d">'
            '<feDistantLight azimuth="225" elevation="60"/></feDiffuseLighting>'
            '<feComposite in="SourceGraphic" in2="d" operator="arithmetic" k1="1" result="m"/>'
            '<feComposite in="m" in2="SourceAlpha" operator="in"/></filter>')


def glow_filter(fid: str, sd: float) -> str:
    return f'<filter id="{fid}" x="-60%" y="-60%" width="220%" height="220%"><feGaussianBlur stdDeviation="{sd}"/></filter>'


def shadow_filter(fid: str, dx: float, dy: float, sd: float, op: float) -> str:
    return (f'<filter id="{fid}" x="-20%" y="-20%" width="140%" height="140%">'
            f'<feDropShadow dx="{dx}" dy="{dy}" stdDeviation="{sd}" flood-color="{INK}" flood-opacity="{op}"/></filter>')


def brass_grads() -> str:
    return (LB.BRASS_DEFS
            + lin("brassGold", [(0, "#FFF1C2", 1), (0.42, BRASS_LIGHT, 1), (1, BRASS, 1)])
            + lin("brassWarm", [(0, "#D8B66A", 1), (0.3, BRASS, 1), (0.7, "#8A6B30", 1), (1, BRASS_DARK, 1)])
            + lin("ironRim2", [(0, "#9A96A0", 1), (0.45, IRON_LIGHT, 1), (1, "#2C2B31", 1)])
            + lin("verdiGlass", [(0, "#A7DCC8", 1), (0.35, VERDIGRIS, 1), (1, VERDIGRIS_DARK, 1)]))


def rivet(cx: float, cy: float, r: float, fid: str = "rivetF") -> str:
    """A domed rivet: lit by the metal filter of the piece."""
    return (f'<circle cx="{cx:.1f}" cy="{cy:.1f}" r="{r + 1.6:.1f}" fill="{INK}" opacity="0.85"/>'
            f'<circle cx="{cx:.1f}" cy="{cy:.1f}" r="{r:.1f}" fill="url(#brassWarm)" filter="url(#{fid})"/>'
            f'<circle cx="{cx - r * 0.32:.1f}" cy="{cy - r * 0.34:.1f}" r="{max(r * 0.28, 0.8):.1f}" fill="#FFF6D6" opacity="0.85"/>')


def curl(x: float, y: float, sx: int, sy: int, s: float, stroke: str, w: float) -> str:
    """A filigree corner: two scrolls and a leaf, mirrored by sx, sy."""
    d = (f"M 0 {60 * s} C 0 {20 * s} {10 * s} 0 {48 * s} 0 "
         f"M {12 * s} {48 * s} C {14 * s} {22 * s} {30 * s} {14 * s} {44 * s} {20 * s} C {54 * s} {26 * s} {48 * s} {40 * s} {38 * s} {36 * s} "
         f"M {48 * s} {12 * s} C {74 * s} {10 * s} {88 * s} {20 * s} {96 * s} {8 * s} "
         f"M {12 * s} {48 * s} C {10 * s} {74 * s} {20 * s} {88 * s} {8 * s} {96 * s}")
    return (f'<g transform="translate({x} {y}) scale({sx} {sy})">'
            f'<path d="{d}" fill="none" stroke="{INK}" stroke-width="{w + 4}" stroke-linecap="round" opacity="0.8"/>'
            f'<path d="{d}" fill="none" stroke="{stroke}" stroke-width="{w}" stroke-linecap="round"/>'
            f'<circle cx="{40 * s}" cy="{28 * s}" r="{5 * s}" fill="{stroke}" stroke="{INK}" stroke-width="2"/></g>')


# ---- Intro cards ------------------------------------------------------------------------------

ARCH = "M 118 952 L 118 430 A 282 282 0 0 1 682 430 L 682 952 Z"
ARCH_OUT = "M 108 962 L 108 430 A 292 292 0 0 1 692 430 L 692 962 Z"


def lantern(cx: float, top: float) -> str:
    """A hanging brass lantern with lit glass, on a short chain from the arch's keystone."""
    b = [f'<circle cx="{cx}" cy="{top + 150}" r="190" fill="url(#lanternHalo)" filter="url(#glowBig)"/>']
    for i in range(4):  # chain links
        y = top + 4 + i * 13
        b.append(f'<ellipse cx="{cx}" cy="{y}" rx="{4 if i % 2 else 6}" ry="7" fill="none" stroke="{INK}" stroke-width="5"/>'
                 f'<ellipse cx="{cx}" cy="{y}" rx="{4 if i % 2 else 6}" ry="7" fill="none" stroke="{BRASS}" stroke-width="2.4"/>')
    y0 = top + 54
    b.append(f'<path d="M {cx - 26} {y0 + 16} L {cx} {y0} L {cx + 26} {y0 + 16} Z" fill="url(#brassWarm)" stroke="{INK}" stroke-width="4" '
             f'stroke-linejoin="round" filter="url(#metalSmall)"/>')
    b.append(f'<rect x="{cx - 24}" y="{y0 + 16}" width="48" height="62" rx="6" fill="url(#lanternGlass)" stroke="{INK}" stroke-width="4"/>')
    b.append(f'<ellipse cx="{cx}" cy="{y0 + 50}" rx="9" ry="15" fill="#FFF3C8" opacity="0.95" filter="url(#glowSmall)"/>')
    b.append(f'<ellipse cx="{cx}" cy="{y0 + 52}" rx="4" ry="8" fill="#FFFFFF"/>')
    for dx in (-12, 0, 12):
        b.append(f'<path d="M {cx + dx} {y0 + 18} L {cx + dx} {y0 + 76}" stroke="{BRASS_DEEP}" stroke-width="3"/>')
    b.append(f'<rect x="{cx - 30}" y="{y0 + 74}" width="60" height="12" rx="4" fill="url(#brassWarm)" stroke="{INK}" stroke-width="4" filter="url(#metalSmall)"/>')
    b.append(f'<path d="M {cx - 8} {y0 + 86} L {cx} {y0 + 96} L {cx + 8} {y0 + 86} Z" fill="{BRASS_DARK}" stroke="{INK}" stroke-width="3"/>')
    return "".join(b)


def wax_seal(cx: float, cy: float, r: float, seed: int) -> str:
    rng = np.random.default_rng(seed)
    pts = []
    for i in range(28):
        a = 2 * math.pi * i / 28
        rr = r * (1 + 0.08 * float(rng.uniform(-1, 1)) + (0.1 if i % 4 == 0 else 0))
        pts.append(f"{cx + rr * math.cos(a):.1f},{cy + rr * math.sin(a):.1f}")
    from svgkit import bell_path
    p = bell_path(cx, cy - r * 0.48, r * 0.95)
    return (f'<polygon points="{" ".join(pts)}" fill="{WAX}" stroke="#4A1210" stroke-width="3" stroke-linejoin="round" filter="url(#waxF)"/>'
            f'<circle cx="{cx}" cy="{cy}" r="{r * 0.72:.1f}" fill="none" stroke="#5C1814" stroke-width="4" opacity="0.8"/>'
            f'<g opacity="0.75"><path d="{p["body"]}" fill="#5C1814"/><path d="{p["lip"]}" fill="#5C1814"/></g>'
            f'<path d="M {cx - r * 0.5:.1f} {cy - r * 0.62:.1f} Q {cx - r * 0.1:.1f} {cy - r * 0.9:.1f} {cx + r * 0.4:.1f} {cy - r * 0.66:.1f}" '
            f'fill="none" stroke="#D86A5A" stroke-width="4" stroke-linecap="round" opacity="0.6"/>')


def card_svg(cls: str, info: dict) -> str:
    seed = sum(map(ord, cls))
    w, h = CT.CARD_W, CT.CARD_H
    pose = Image.open(ROOT / f"assets/sprites/classes/{cls}/pose.png").convert("RGBA")
    buf = io.BytesIO()
    pose.save(buf, "PNG")
    pose_b64 = base64.b64encode(buf.getvalue()).decode()
    defs = (brass_grads()
            + metal_filter("frameF", 5, 6, seed % 97, patina=0.75)
            + metal_filter("archF", 4, 5, seed % 89 + 5, patina=0.45)
            + metal_filter("metalSmall", 1.6, 3, 21, brushed=False)
            + metal_filter("rivetF", 1.4, 3, 2, brushed=False, elevation=40)
            + paper_filter("paperF", seed % 50)
            + velvet_filter("velvetF", seed % 31)
            + ink_filter("inkF", seed % 13)
            + hammered_filter("waxF", 7, 0.05, 3.2)
            + glow_filter("glowBig", 26) + glow_filter("glowSmall", 5)
            + shadow_filter("dropF", 0, 8, 10, 0.55) + shadow_filter("textShadow", 2, 2, 0.6, 0.25)
            + lin("parch", [(0, "#EBDDB5", 1), (0.5, "#DCC99B", 1), (1, "#CDB582", 1)])
            + rad("burn", [(0, "#5A3A14", 0), (0.6, "#5A3A14", 0.06), (0.86, "#3E260C", 0.32), (1, "#2A1606", 0.7)], r=0.74)
            + rad("arch", [(0, "#4A3456", 1), (0.55, "#2E2236", 1), (1, "#140F19", 1)], cy=0.3, r=0.8)
            + rad("archLamp", [(0, "#F7D489", 0.46), (0.45, LAMP, 0.16), (1, LAMP, 0)], cy=0.2, r=0.62)
            + rad("lanternHalo", [(0, "#FFE2A0", 0.55), (1, "#FFE2A0", 0)])
            + lin("lanternGlass", [(0, "#FFE9B0", 1), (0.5, "#F2BF62", 1), (1, "#B9772E", 1)])
            + rad("floorShade", [(0, INK, 0.7), (1, INK, 0)])
            + lin("rowWash", [(0, "#6B4B1E", 0.0), (0.08, "#6B4B1E", 0.07), (0.92, "#6B4B1E", 0.07), (1, "#6B4B1E", 0)], 0, 0, 1, 0)
            + f'<clipPath id="archClip"><path d="{ARCH}"/></clipPath>')
    b: list[str] = []
    # weathered brass frame: bevel, brushed grain, verdigris in the recesses
    b.append(f'<rect x="14" y="14" width="{w - 28}" height="{h - 28}" rx="40" fill="{INK}"/>')
    b.append(f'<rect x="20" y="20" width="{w - 40}" height="{h - 40}" rx="36" fill="url(#brassWarm)" filter="url(#frameF)"/>')
    b.append(f'<rect x="40" y="40" width="{w - 80}" height="{h - 80}" rx="26" fill="none" stroke="{INK}" stroke-width="5" opacity="0.8"/>')
    b.append(f'<rect x="46" y="46" width="{w - 92}" height="{h - 92}" rx="22" fill="none" stroke="url(#brassGold)" stroke-width="3" opacity="0.7"/>')
    b.append(f'<rect x="52" y="52" width="{w - 104}" height="{h - 104}" rx="18" fill="{INK}"/>')
    # parchment sheet
    b.append(f'<rect x="58" y="58" width="{w - 116}" height="{h - 116}" rx="14" fill="url(#parch)" filter="url(#paperF)"/>')
    b.append(f'<rect x="58" y="58" width="{w - 116}" height="{h - 116}" rx="14" fill="url(#burn)"/>')
    b.append(f'<rect x="76" y="76" width="{w - 152}" height="{h - 152}" rx="8" fill="none" stroke="{BRASS_DARK}" stroke-width="3" opacity="0.6"/>')
    b.append(f'<rect x="84" y="84" width="{w - 168}" height="{h - 168}" rx="5" fill="none" stroke="{BRASS_DARK}" stroke-width="1.5" opacity="0.45"/>')
    for x, y, sx, sy in ((96, 96, 1, 1), (w - 96, 96, -1, 1), (96, h - 96, 1, -1), (w - 96, h - 96, -1, -1)):
        if x < w / 2 or y > h / 2:
            continue  # the arch covers the left corners and the wax seal sits bottom right
        b.append(curl(x, y, sx, sy, 0.8, BRASS_DARK, 3))
    for cx, cy in ((46, 46), (w - 46, 46), (46, h - 46), (w - 46, h - 46), (w // 2, 30), (w // 2, h - 30),
                   (w // 4, 30), (3 * w // 4, 30), (w // 4, h - 30), (3 * w // 4, h - 30), (30, h // 2), (w - 30, h // 2)):
        b.append(rivet(cx, cy, 9))
    # the arch: hanging velvet lit by a lantern, a stone sill, the class pose
    b.append(f'<path d="{ARCH_OUT}" fill="{INK}" filter="url(#dropF)"/>')
    b.append(f'<path d="{ARCH}" fill="url(#arch)" filter="url(#velvetF)"/>')
    b.append(f'<g clip-path="url(#archClip)">'
             f'<path d="{ARCH}" fill="url(#archLamp)"/>'
             + lantern(400, 150)
             + f'<rect x="118" y="880" width="564" height="80" fill="#3B3440"/>'
             + "".join(f'<path d="M {118 + i * 94} 880 L {118 + i * 94 + (12 if i % 2 else -8)} 960" stroke="{INK}" stroke-width="3" opacity="0.6"/>' for i in range(1, 6))
             + f'<rect x="118" y="874" width="564" height="10" fill="#57505C"/>'
             + f'<ellipse cx="400" cy="900" rx="250" ry="34" fill="url(#floorShade)"/>'
             + f'<image x="93" y="343" width="614" height="710" href="data:image/png;base64,{pose_b64}"/></g>')
    b.append(f'<path d="{ARCH}" fill="none" stroke="url(#brassWarm)" stroke-width="18" filter="url(#archF)"/>')
    b.append(f'<path d="{ARCH_OUT}" fill="none" stroke="{INK}" stroke-width="5"/>')
    b.append(f'<path d="M 128 946 L 128 430 A 272 272 0 0 1 672 430 L 672 946" fill="none" stroke="{INK}" stroke-width="3" opacity="0.7"/>')
    for i in range(9):  # rivets round the arch
        a = math.pi + math.pi * i / 8
        b.append(rivet(400 + 282 * math.cos(a), 430 + 282 * math.sin(a), 5.5))
    for y in (520, 640, 760, 880):
        b.append(rivet(118, y, 5.5) + rivet(682, y, 5.5))
    b.append(f'<path d="M 372 136 L 428 136 L 418 178 L 382 178 Z" fill="url(#brassWarm)" stroke="{INK}" stroke-width="5" stroke-linejoin="round" filter="url(#archF)"/>')
    b.append(f'<rect x="96" y="936" width="608" height="50" rx="10" fill="url(#brassWarm)" stroke="{INK}" stroke-width="5" filter="url(#frameF)"/>')
    b.append(rivet(118, 961, 7) + rivet(682, 961, 7))
    b.append(f'<path d="M 190 961 L 610 961" stroke="{BRASS_DEEP}" stroke-width="3" opacity="0.7"/>')
    # right column: the same layout as the placeholder card, printed in ink
    x0, xr = 800, 1800
    t: list[str] = []
    t.append(CT.text_path(CT.CINZEL_B, "THE ROAD AT DUSK", x0, 150, 38, BRASS_DARK, tracking=10))
    name = info["name"].upper()
    size = 100.0
    while CT.width(CT.CINZEL, name, size, 3) > xr - x0 and size > 40:
        size -= 2
    ny = 150 + 16 + size * 0.86
    t.append(f'<g transform="translate(3 3)" opacity="0.35">{CT.text_path(CT.CINZEL, name, x0, ny, size, BRASS, tracking=3)}</g>')
    t.append(CT.text_path(CT.CINZEL, name, x0, ny, size, "#24180B", tracking=3))
    ly = ny + 30
    tag = f'"{info["tagline"]}"'
    lines = CT.wrap(CT.ATK, tag, 40, xr - x0)
    assert len(lines) <= 3, (cls, lines)
    for i, ln in enumerate(lines):
        t.append(CT.text_path(CT.ATK, ln, x0, ly + 70 + i * 52, 40, "#46351E"))
    hy = 560
    t.append(CT.text_path(CT.CINZEL_B, "ACROSS TOWN", x0, hy, 30, BRASS_DARK, tracking=6))
    t.append(CT.text_path(CT.ATK, "About 5 minutes  -  you walk it alone, on your own machine", x0, 985, 28, "#46351E"))
    rows: list[str] = []
    for i, (num, title, kind) in enumerate(info["beats"]):
        y = hy + 66 + i * 58
        if i % 2 == 0:
            rows.append(f'<rect x="{x0 - 10}" y="{y - 40}" width="{xr - x0 + 20}" height="54" fill="url(#rowWash)"/>')
        cx, cy = x0 + 26, y - 10
        if num == 5:
            rows.append(f'<g filter="url(#metalSmall)">{LB.mark("star", cx, cy, 54, BRASS_LIGHT)}</g>')
        else:
            rows.append(f'<circle cx="{cx}" cy="{cy}" r="24" fill="{INK}"/>'
                        f'<circle cx="{cx}" cy="{cy}" r="21" fill="url(#brassWarm)" filter="url(#metalSmall)"/>')
            t.append(CT.text_path(CT.CINZEL, str(num), cx, cy + 10, 28, INK, anchor="middle"))
        t.append(CT.text_path(CT.ATK_B, CT.KIND_LABEL[kind.lower()].upper(), x0 + 76, y, 24, BRASS_DARK, tracking=2))
        t.append(CT.text_path(CT.ATK, title, x0 + 360, y, 36, "#24180B"))
    b += rows
    # rules: a brass line with a lozenge under the name, a hairline under the heading
    b.append(f'<path d="M {x0} {ly} L {xr} {ly}" stroke="{INK}" stroke-width="7" opacity="0.8"/>'
             f'<path d="M {x0} {ly} L {xr} {ly}" stroke="url(#brassGold)" stroke-width="3.5"/>')
    b.append(f'<path d="M {x0 + 500 - 16} {ly} L {x0 + 500} {ly - 16} L {x0 + 500 + 16} {ly} L {x0 + 500} {ly + 16} Z" fill="url(#brassWarm)" '
             f'stroke="{INK}" stroke-width="3" filter="url(#metalSmall)"/>')
    b.append(f'<path d="M {x0} {hy + 16} L {xr} {hy + 16}" stroke="{BRASS_DARK}" stroke-width="2" opacity="0.55"/>')
    b.append(f'<g filter="url(#inkF)">{"".join(t)}</g>')
    b.append(wax_seal(1760, 958, 50, seed))
    return svg_doc(w, h, "".join(b), defs)


# ---- Strip, chips, badges, pips, flourish, eye ------------------------------------------------

def strip_svg() -> str:
    """Only rows vary in the middle, so the nine-patch stretches cleanly sideways; the ends carry brass caps."""
    w, h = 256, 112
    defs = (brass_grads() + metal_filter("rivetF", 1.2, 3, 4, brushed=False)
            + lin("stripV", [(0, "#241C2C", 1), (0.35, "#1A1420", 1), (0.8, "#120E17", 1), (1, "#0B0910", 1)])
            + lin("stripBrass", [(0, "#F5DFA0", 1), (0.25, BRASS_LIGHT, 1), (0.55, BRASS, 1), (0.85, "#7A5E28", 1), (1, BRASS_DEEP, 1)]))
    b = [f'<rect x="0" y="0" width="{w}" height="{h}" fill="url(#stripV)"/>']
    for y, op in ((14, 0.05), (30, 0.04), (47, 0.06), (63, 0.035), (79, 0.05)):  # pile lines along the bar
        b.append(f'<rect x="0" y="{y}" width="{w}" height="2" fill="#FFFFFF" opacity="{op}"/>')
    b.append(f'<rect x="0" y="0" width="{w}" height="5" fill="{INK}"/>')
    b.append(f'<rect x="0" y="5" width="{w}" height="2" fill="{BRASS_LIGHT}" opacity="0.22"/>')
    b.append(f'<rect x="0" y="{h - 20}" width="{w}" height="4" fill="{INK}"/>')
    b.append(f'<rect x="0" y="{h - 16}" width="{w}" height="13" fill="url(#stripBrass)"/>')
    for y, op in ((h - 14, 0.35), (h - 11, 0.18), (h - 8, 0.25)):  # brushed lines
        b.append(f'<rect x="0" y="{y}" width="{w}" height="1" fill="#FFF4D0" opacity="{op}"/>')
    b.append(f'<rect x="0" y="{h - 3}" width="{w}" height="3" fill="{INK}"/>')
    for cx in (22, w - 22):  # brass end brackets live in the margins only
        sx = 1 if cx < w / 2 else -1
        x_out, x_in = cx - sx * 22, cx + sx * 16
        b.append(f'<path d="M {x_out} 7 L {x_in} 7 L {x_in} 20 L {x_in - sx * 8} 28 L {x_in - sx * 8} {h - 30} L {x_in} {h - 22} L {x_out} {h - 22} Z" '
                 f'fill="url(#brassWarm)" stroke="{INK}" stroke-width="3" stroke-linejoin="round" filter="url(#rivetF)"/>')
        b.append(rivet(cx - sx * 4, 22, 4) + rivet(cx - sx * 4, h - 36, 4) + rivet(cx, h - 9.5, 5))
    return svg_doc(w, h, "".join(b), defs)


def chip_svg(slot: int) -> str:
    w, h = CT.CHIP_W, CT.CHIP_H
    colour, kind = LB.PLAYERS[slot]
    key = BONE if slot in LB.DARK_RINGS else INK
    ix, iy, ir = CT.ICON_HOLE
    nx, ny, nw, nh = CT.CHIP_NAME
    px, py, pw, ph = CT.CHIP_PIPS
    defs = (brass_grads() + metal_filter("rimF", 2.2, 4, 30 + slot, patina=0.3) + metal_filter("rivetF", 1.2, 3, 4, brushed=False)
            + metal_filter("enamelF", 3, 3, 9, spec="#FFFFFF", brushed=False, elevation=55)
            + velvet_filter("velvetF", 40 + slot, 0.006, 0.02)
            + lin("chipPlate", [(0, "#30263A", 1), (1, "#16111C", 1)])
            + lin("plateWell", [(0, INK, 0.75), (0.3, INK, 0.45), (1, INK, 0.35)]))
    b = [f'<rect x="4" y="4" width="{w - 8}" height="{h - 8}" rx="20" fill="{INK}"/>',
         f'<rect x="6" y="6" width="{w - 12}" height="{h - 12}" rx="19" fill="url(#brassWarm)" filter="url(#rimF)"/>',
         f'<rect x="14" y="14" width="{w - 28}" height="{h - 28}" rx="13" fill="url(#chipPlate)" filter="url(#velvetF)"/>',
         f'<rect x="14" y="14" width="{w - 28}" height="{h - 28}" rx="13" fill="none" stroke="{INK}" stroke-width="3"/>',
         f'<rect x="{nx}" y="{ny}" width="{nw}" height="{nh}" rx="9" fill="url(#plateWell)"/>',
         f'<path d="M {nx + 6} {ny + nh - 1} L {nx + nw - 6} {ny + nh - 1}" stroke="{BRASS_LIGHT}" stroke-width="1.5" opacity="0.35"/>',
         f'<rect x="{px - 6}" y="{py - 4}" width="{pw + 12}" height="{ph + 8}" rx="{(ph + 8) / 2}" fill="url(#plateWell)" '
         f'stroke="{BRASS_LIGHT}" stroke-opacity="0.3" stroke-width="2"/>',
         f'<rect x="19" y="24" width="24" height="{h - 48}" rx="12" fill="{INK}"/>',
         f'<rect x="21" y="26" width="20" height="{h - 52}" rx="10" fill="{colour}" filter="url(#enamelF)"/>',
         f'<rect x="21" y="26" width="20" height="{h - 52}" rx="10" fill="none" stroke="{key}" stroke-width="2.5"/>',
         f'<path d="M 26 32 L 26 {h - 40}" stroke="#FFFFFF" stroke-width="3" stroke-linecap="round" opacity="0.35"/>']
    b.append(f'<circle cx="{ix}" cy="{iy}" r="{ir + 10}" fill="{INK}"/>')
    b.append(f'<circle cx="{ix}" cy="{iy}" r="{ir + 8}" fill="url(#brassWarm)" filter="url(#rimF)"/>')
    b.append(f'<circle cx="{ix}" cy="{iy}" r="{ir + 1.5}" fill="none" stroke="{BRASS_DEEP}" stroke-width="3"/>')
    for a in (45, 135, 225, 315):
        r = ir + 4.5
        b.append(rivet(ix + r * math.cos(math.radians(a)), iy + r * math.sin(math.radians(a)), 2.2))
    for cx, cy in ((w - 26, 26), (w - 26, h - 26)):
        b.append(rivet(cx, cy, 4))
    svg = svg_doc(w, h, "".join(b), defs)
    svg = CT.punch_hole(svg, w, h, ix, iy, ir)
    cx = 31
    extra = (f'<circle cx="{cx}" cy="{h - 24}" r="18" fill="{INK}"/>'
             f'<circle cx="{cx}" cy="{h - 24}" r="16" fill="{VELVET}" stroke="url(#brassGold)" stroke-width="3"/>'
             + LB.mark(kind, cx, h - 24, 22, colour))
    return svg.replace("</svg>", extra + "</svg>")


def badge_svg(slot: int) -> str:
    colour, kind = LB.PLAYERS[slot]
    defs = (brass_grads() + metal_filter("enamelF", 2.2, 3, 12, spec="#FFFFFF", brushed=False, elevation=52)
            + metal_filter("rivetF", 1, 2.5, 4, brushed=False))
    b = [f'<circle cx="48" cy="48" r="46" fill="none" stroke="{INK}" stroke-width="5"/>',
         f'<circle cx="48" cy="48" r="43.5" fill="none" stroke="url(#brassWarm)" stroke-width="3" filter="url(#enamelF)"/>',
         f'<circle cx="48" cy="48" r="38" fill="none" stroke="{colour}" stroke-width="10" filter="url(#enamelF)"/>',
         f'<path d="M 18 36 A 32 32 0 0 1 40 14" fill="none" stroke="#FFFFFF" stroke-width="3" stroke-linecap="round" opacity="0.45"/>']
    if slot in LB.DARK_RINGS:
        b.append(f'<circle cx="48" cy="48" r="32.5" fill="none" stroke="{BONE}" stroke-width="2"/>')
    b.append(f'<circle cx="48" cy="48" r="31.5" fill="none" stroke="{INK}" stroke-width="3"/>')
    b.append(f'<circle cx="76" cy="76" r="18" fill="{INK}"/>'
             f'<circle cx="76" cy="76" r="16" fill="{VELVET}" stroke="url(#brassGold)" stroke-width="3"/>')
    b.append(LB.mark(kind, 76, 76, 22, colour))
    return svg_doc(96, 96, "".join(b), defs)


def pip_svg(state: str) -> str:
    defs = (brass_grads() + rad("halo", [(0, LAMP, 0.75), (0.6, LAMP, 0.24), (1, LAMP, 0)])
            + rad("core", [(0, "#FFF8E0", 1), (0.5, "#F6D58E", 1), (1, "#C99A4C", 1)], cx=0.42, cy=0.4)
            + rad("dome", [(0, "#FFF4CC", 1), (0.45, BRASS_LIGHT, 1), (1, "#9B7A38", 1)], cx=0.38, cy=0.35, r=0.65)
            + rad("ironDome", [(0, "#2B2830", 1), (1, "#110F14", 1)], cx=0.4, cy=0.35))
    b: list[str] = []
    if state == "current":
        b.append('<circle cx="16" cy="16" r="16" fill="url(#halo)"/>')
    b.append(f'<circle cx="16" cy="16" r="13.5" fill="{INK}"/>')
    if state == "done":
        b.append('<circle cx="16" cy="16" r="11.5" fill="url(#dome)"/>')
        b.append(f'<path d="M 9.5 16.5 L 14 21 L 22.5 11" fill="none" stroke="{INK}" stroke-width="3.8" stroke-linecap="round" stroke-linejoin="round"/>')
        b.append('<path d="M 7.5 12 A 9 9 0 0 1 12 7.5" fill="none" stroke="#FFFFFF" stroke-width="1.6" stroke-linecap="round" opacity="0.8"/>')
    elif state == "current":
        b.append(f'<circle cx="16" cy="16" r="11" fill="#2A2130" stroke="{BONE}" stroke-width="3"/>')
        b.append('<circle cx="16" cy="16" r="6" fill="url(#core)"/><circle cx="14.4" cy="14.2" r="1.9" fill="#FFFFFF"/>')
    else:
        b.append('<circle cx="16" cy="16" r="11" fill="url(#ironDome)"/>')
        b.append(f'<circle cx="16" cy="16" r="11" fill="none" stroke="{IRON_LIGHT}" stroke-width="3"/>')
        b.append('<path d="M 7.8 12.5 A 9 9 0 0 1 12.5 7.8" fill="none" stroke="#A9A4B0" stroke-width="1.4" stroke-linecap="round" opacity="0.7"/>')
    return svg_doc(32, 32, "".join(b), defs)


def flourish_svg() -> str:
    w, h = 256, 128
    defs = (brass_grads() + metal_filter("leafF", 1.4, 3, 5, brushed=False, elevation=42)
            + rad("spark", [(0, "#FFF6D6", 0.85), (1, "#FFF6D6", 0)]) + glow_filter("soft", 6))
    b = ['<ellipse cx="128" cy="64" rx="118" ry="50" fill="url(#spark)" opacity="0.32" filter="url(#soft)"/>']
    leaves = []
    for sx in (1, -1):
        stem = []
        for i in range(9):
            t = i / 8
            x = (1 - t) ** 2 * 118 + 2 * (1 - t) * t * 40 + t * t * 36
            y = (1 - t) ** 2 * 114 + 2 * (1 - t) * t * 100 + t * t * 30
            stem.append((128 + sx * (x - 128), y))
            dx = 2 * (1 - t) * (40 - 118) + 2 * t * (36 - 40)
            dy = 2 * (1 - t) * (100 - 114) + 2 * t * (30 - 100)
            ang = math.degrees(math.atan2(dy, dx))
            for off in (-1, 1):
                a = ang + off * 36
                ln = 22 - 6 * t
                leaves.append(f'<g transform="translate({128 + sx * (x - 128):.1f} {y:.1f}) scale({sx} 1) rotate({a:.1f})">'
                              f'<path d="M 0 0 Q {ln * 0.4:.1f} -8 {ln:.1f} 0 Q {ln * 0.4:.1f} 8 0 0 Z" fill="url(#brassGold)" stroke="{INK}" stroke-width="3" '
                              f'stroke-linejoin="round" filter="url(#leafF)"/>'
                              f'<path d="M 2 0 L {ln - 4:.1f} 0" stroke="{BRASS_DARK}" stroke-width="1.2"/></g>')
        d = "M " + " L ".join(f"{px:.1f} {py:.1f}" for px, py in stem)
        b.append(f'<path d="{d}" fill="none" stroke="{INK}" stroke-width="6" stroke-linecap="round"/>'
                 f'<path d="{d}" fill="none" stroke="{BRASS_DARK}" stroke-width="3" stroke-linecap="round"/>')
    b += leaves
    b.append(f'<path d="M 128 8 L 134.5 24 L 152 25 L 138.5 36 L 143 53 L 128 43.5 L 113 53 L 117.5 36 L 104 25 L 121.5 24 Z" '
             f'transform="translate(0 6)" fill="url(#brassGold)" stroke="{INK}" stroke-width="4" stroke-linejoin="round" filter="url(#leafF)"/>')
    b.append(f'<path d="M 112 112 L 128 104 L 144 112 L 136 122 L 128 118 L 120 122 Z" fill="url(#brassWarm)" stroke="{INK}" stroke-width="3" '
             f'stroke-linejoin="round" filter="url(#leafF)"/>')
    for cx, cy, s in ((96, 20, 7), (164, 26, 5), (184, 12, 4)):  # glints
        b.append(f'<path d="M {cx} {cy - s} L {cx + s * 0.25} {cy - s * 0.25} L {cx + s} {cy} L {cx + s * 0.25} {cy + s * 0.25} L {cx} {cy + s} '
                 f'L {cx - s * 0.25} {cy + s * 0.25} L {cx - s} {cy} L {cx - s * 0.25} {cy - s * 0.25} Z" fill="#FFF6D6"/>')
    return svg_doc(w, h, "".join(b), defs)


def eye_svg() -> str:
    defs = (rad("iris", [(0, "#FFE6A3", 1), (0.5, BRASS_LIGHT, 1), (1, BRASS_DARK, 1)], cx=0.45, cy=0.4)
            + lin("white", [(0, "#F4EFE4", 1), (1, "#C9C1B0", 1)]))
    b = [f'<path d="M 3 16 Q 24 -2 45 16 Q 24 34 3 16 Z" fill="url(#white)" stroke="{INK}" stroke-width="3.5" stroke-linejoin="round"/>',
         '<circle cx="24" cy="16" r="9" fill="url(#iris)"/>',
         f'<circle cx="24" cy="16" r="9" fill="none" stroke="{INK}" stroke-width="2"/>',
         *(f'<path d="M {24 + 4.5 * math.cos(a):.1f} {16 + 4.5 * math.sin(a):.1f} L {24 + 8 * math.cos(a):.1f} {16 + 8 * math.sin(a):.1f}" '
           f'stroke="{BRASS_DARK}" stroke-width="1" opacity="0.7"/>' for a in np.linspace(0, 2 * math.pi, 12, endpoint=False)),
         f'<circle cx="24" cy="16" r="4.2" fill="{INK}"/>',
         '<circle cx="21.3" cy="12.8" r="2" fill="#FFFFFF"/>',
         f'<path d="M 6 13 Q 24 -1 42 13" fill="none" stroke="{BRASS}" stroke-width="2" opacity="0.8"/>']
    return svg_doc(48, 32, "".join(b), defs)


# ---- Spectator frame and banner ---------------------------------------------------------------

def spectator_frame_svg() -> str:
    """Every band changes only across its width (the edges stretch along their length); detail sits in the corners."""
    w = h = 256
    defs = (brass_grads() + metal_filter("rivetF", 1.4, 3, 8, brushed=False)
            + lin("vL", [(0, INK, 0.42), (1, INK, 0)], 0, 0, 1, 0) + lin("vR", [(0, INK, 0), (1, INK, 0.42)], 0, 0, 1, 0)
            + lin("vT", [(0, INK, 0.42), (1, INK, 0)], 0, 0, 0, 1) + lin("vB", [(0, INK, 0), (1, INK, 0.42)], 0, 0, 0, 1))
    glass = [(0, "#0E1420", 1), (0.14, "#2F6B5C", 1), (0.32, "#A7DCC8", 1), (0.5, "#5FA58E", 1), (0.78, "#2F6B5C", 1), (1, "#0E1420", 1)]
    defs += (f'<linearGradient id="gT" gradientUnits="userSpaceOnUse" x1="0" y1="0" x2="0" y2="22">{_stops(glass)}</linearGradient>'
             f'<linearGradient id="gB" gradientUnits="userSpaceOnUse" x1="0" y1="{h}" x2="0" y2="{h - 22}">{_stops(glass)}</linearGradient>'
             f'<linearGradient id="gL" gradientUnits="userSpaceOnUse" x1="0" y1="0" x2="22" y2="0">{_stops(glass)}</linearGradient>'
             f'<linearGradient id="gR" gradientUnits="userSpaceOnUse" x1="{w}" y1="0" x2="{w - 22}" y2="0">{_stops(glass)}</linearGradient>')
    b = [f'<rect x="20" y="0" width="{w - 40}" height="82" fill="url(#vT)"/>',
         f'<rect x="20" y="{h - 82}" width="{w - 40}" height="82" fill="url(#vB)"/>',
         f'<rect x="0" y="20" width="82" height="{h - 40}" fill="url(#vL)"/>',
         f'<rect x="{w - 82}" y="20" width="82" height="{h - 40}" fill="url(#vR)"/>']
    # the watching-glass band, shaded across its width on each side, mitred at the corners
    b.append(f'<polygon points="0,0 {w},0 {w - 22},22 22,22" fill="url(#gT)"/>')
    b.append(f'<polygon points="0,{h} {w},{h} {w - 22},{h - 22} 22,{h - 22}" fill="url(#gB)"/>')
    b.append(f'<polygon points="0,0 22,22 22,{h - 22} 0,{h}" fill="url(#gL)"/>')
    b.append(f'<polygon points="{w},0 {w - 22},22 {w - 22},{h - 22} {w},{h}" fill="url(#gR)"/>')
    b.append(f'<rect x="1.5" y="1.5" width="{w - 3}" height="{h - 3}" fill="none" stroke="{INK}" stroke-width="3"/>')
    b.append(f'<rect x="22" y="22" width="{w - 44}" height="{h - 44}" fill="none" stroke="{INK}" stroke-width="3"/>')
    b.append(f'<rect x="25.5" y="25.5" width="{w - 51}" height="{h - 51}" fill="none" stroke="{BRASS_LIGHT}" stroke-width="2" opacity="0.75"/>')
    for sx, sy in ((1, 1), (-1, 1), (1, -1), (-1, -1)):
        ox, oy = (0 if sx > 0 else w), (0 if sy > 0 else h)

        def pt(x: float, y: float) -> str:  # mirror into this corner without a flipping transform (filters dislike those)
            return f"{ox + sx * x:.1f} {oy + sy * y:.1f}"

        plate = f"M {pt(0, 0)} L {pt(52, 0)} L {pt(44, 10)} L {pt(10, 10)} L {pt(10, 44)} L {pt(0, 52)} Z"
        bracket = f"M {pt(32, 84)} L {pt(32, 42)} Q {pt(32, 32)} {pt(42, 32)} L {pt(84, 32)}"
        b.append(f'<path d="{plate}" fill="url(#brassWarm)" stroke="{INK}" stroke-width="3" filter="url(#rivetF)"/>'
                 f'<path d="{bracket}" fill="none" stroke="{INK}" stroke-width="12" stroke-linecap="round" stroke-linejoin="round"/>'
                 f'<path d="{bracket}" fill="none" stroke="{BONE}" stroke-width="6" stroke-linecap="round" stroke-linejoin="round"/>'
                 + rivet(ox + sx * 14, oy + sy * 14, 7))
    return svg_doc(w, h, "".join(b), defs)


def _stops(stops: list[tuple[float, str, float]]) -> str:
    return "".join(f'<stop offset="{o}" stop-color="{c}" stop-opacity="{a}"/>' for o, c, a in stops)


def spectator_banner_svg() -> str:
    w, h = 560, 96
    defs = (brass_grads() + metal_filter("rimF", 2, 4, 14, patina=0.5) + metal_filter("rivetF", 1.2, 3, 4, brushed=False)
            + hammered_filter("glassF", 23, 0.02, 1.6)
            + lin("bannerPlate", [(0, "#26383A", 1), (0.5, "#16262A", 1), (1, "#0D171A", 1)])
            + rad("socket", [(0, "#3A2E4A", 1), (1, VELVET, 1)], cy=0.4)
            + lin("textWell", [(0, INK, 0.7), (0.3, INK, 0.5), (1, INK, 0.4)]))
    tx, ty, tw, th = 112, 18, w - 136, h - 36
    b = [f'<rect x="2" y="2" width="{w - 4}" height="{h - 4}" rx="22" fill="{INK}"/>',
         f'<rect x="5" y="5" width="{w - 10}" height="{h - 10}" rx="20" fill="url(#verdiGlass)" filter="url(#rimF)"/>',
         f'<rect x="12" y="12" width="{w - 24}" height="{h - 24}" rx="14" fill="url(#bannerPlate)" filter="url(#glassF)"/>',
         f'<rect x="12" y="12" width="{w - 24}" height="{h - 24}" rx="14" fill="none" stroke="{INK}" stroke-width="3"/>',
         f'<path d="M 26 16 L {w - 26} 16" stroke="#A7DCC8" stroke-width="2" opacity="0.35"/>',
         f'<rect x="{tx}" y="{ty}" width="{tw}" height="{th}" rx="10" fill="url(#textWell)"/>',
         f'<circle cx="58" cy="{h / 2}" r="36" fill="{INK}"/>',
         f'<circle cx="58" cy="{h / 2}" r="33" fill="url(#brassWarm)" filter="url(#rimF)"/>',
         f'<circle cx="58" cy="{h / 2}" r="25" fill="url(#socket)" stroke="{INK}" stroke-width="3"/>']
    for cx, cy in ((26, 22), (w - 22, 22), (26, h - 22), (w - 22, h - 22)):
        b.append(rivet(cx, cy, 4.5))
    eye = (f'<g transform="translate({58 - 24 * 0.85:.1f} {h / 2 - 16 * 0.85:.1f}) scale(0.85)">'
           f'<path d="M 3 16 Q 24 -2 45 16 Q 24 34 3 16 Z" fill="{BONE}" stroke="{INK}" stroke-width="3.5" stroke-linejoin="round"/>'
           f'<circle cx="24" cy="16" r="9" fill="{BRASS}"/><circle cx="24" cy="16" r="4.2" fill="{INK}"/><circle cx="21.5" cy="13" r="1.8" fill="#FFFFFF"/></g>')
    b.append(eye)
    return svg_doc(w, h, "".join(b), defs)


# ---- Emotes -----------------------------------------------------------------------------------

def emote_svg(eid: str, kind: str) -> str:
    seed = sum(map(ord, eid))
    defs = (brass_grads()
            + metal_filter("bezelF", 2.2, 4, seed % 40, patina=0.0) + metal_filter("ironF", 2.0, 4, seed % 40 + 3, spec="#E8ECF0", patina=0.35)
            + metal_filter("rivetF", 1, 2.5, 4, brushed=False)
            + hammered_filter("enamelF", seed % 50, 0.06, 1.8)
            + shadow_filter("glyphShadow", 1.5, 3, 1.6, 0.55)
            + rad("cheerDisc", [(0, "#7A5896", 1), (0.55, PLUM_ENAMEL, 1), (1, PLUM_DEEP, 1)], cx=0.42, cy=0.36, r=0.62)
            + rad("heckleDisc", [(0, "#4E8A6C", 1), (0.55, CANAL, 1), (1, CANAL_DEEP, 1)], cx=0.42, cy=0.36, r=0.62)
            + rad("gloss", [(0, "#FFFFFF", 0.38), (1, "#FFFFFF", 0)], cx=0.35, cy=0.25, r=0.5))
    b = []
    if kind == "cheer":
        b.append(f'<circle cx="64" cy="64" r="54" fill="{INK}"/>')
        b.append('<circle cx="64" cy="64" r="52" fill="url(#brassWarm)" filter="url(#bezelF)"/>')
        b.append('<circle cx="64" cy="64" r="44" fill="url(#cheerDisc)" filter="url(#enamelF)"/>')
        for i in range(36):  # guilloche sunburst engraved in the enamel
            a = math.radians(i * 10)
            b.append(f'<path d="M {64 + 18 * math.cos(a):.1f} {64 + 18 * math.sin(a):.1f} L {64 + 42 * math.cos(a):.1f} {64 + 42 * math.sin(a):.1f}" '
                     f'stroke="#B89BD0" stroke-width="1" opacity="0.18"/>')
        for i in range(24):  # beaded rim inside the bezel
            a = math.radians(i * 15)
            b.append(f'<circle cx="{64 + 48 * math.cos(a):.1f}" cy="{64 + 48 * math.sin(a):.1f}" r="1.9" fill="#FFF1C2" opacity="0.85"/>')
        b.append(f'<circle cx="64" cy="64" r="44" fill="none" stroke="{INK}" stroke-width="2.5"/>')
    else:
        pts = []
        for i in range(24):  # spiked iron: the same notched edge as the placeholder, so heckles still read by shape
            a = math.radians(i * 15 - 90)
            r = 54 if i % 2 == 0 else 46
            pts.append(f"{64 + r * math.cos(a):.1f},{64 + r * math.sin(a):.1f}")
        b.append(f'<polygon points="{" ".join(pts)}" fill="{INK}" stroke="{INK}" stroke-width="5" stroke-linejoin="round"/>')
        b.append(f'<polygon points="{" ".join(pts)}" fill="url(#ironRim2)" filter="url(#ironF)"/>')
        b.append('<circle cx="64" cy="64" r="41" fill="url(#heckleDisc)" filter="url(#enamelF)"/>')
        b.append(f'<circle cx="64" cy="64" r="41" fill="none" stroke="{INK}" stroke-width="3"/>')
        for a in (45, 135, 225, 315):
            b.append(rivet(64 + 45.5 * math.cos(math.radians(a)), 64 + 45.5 * math.sin(math.radians(a)), 2.6))
    b.append('<ellipse cx="54" cy="44" rx="34" ry="22" fill="url(#gloss)"/>')
    b.append(f'<g filter="url(#glyphShadow)"><g transform="translate(64 64) scale(0.8) translate(-64 -62)">{CT.GLYPHS[eid]()}</g></g>')
    return svg_doc(128, 128, "".join(b), defs)


def emote_ring_svg() -> str:
    b = [f'<circle cx="64" cy="64" r="60" fill="none" stroke="{INK}" stroke-width="10"/>',
         '<circle cx="64" cy="64" r="60" fill="none" stroke="#FFFFFF" stroke-width="6"/>',
         '<circle cx="64" cy="64" r="58.2" fill="none" stroke="#ECECEC" stroke-width="1.2"/>']
    return svg_doc(128, 128, "".join(b))


# ---- Heckle bubble ----------------------------------------------------------------------------

def bubble_svg() -> str:
    """Bone speech body, iron rim with a canal-green line, spikes only in the corner patches and on the pointer, so the
    edges and the middle stretch cleanly. The middle is a flat fill for dark ink text."""
    w, h = BUBBLE_W, BUBBLE_H
    x0, y0, x1, y1 = BUBBLE_BODY
    r = BUBBLE_R
    (pa, py), (pb, _) = BUBBLE_POINTER
    tx, ty = BUBBLE_TIP
    body = (f"M {x0 + r} {y0} L {x1 - r} {y0} Q {x1} {y0} {x1} {y0 + r} L {x1} {y1 - r} Q {x1} {y1} {x1 - r} {y1} "
            f"L {pb} {y1} L {tx} {ty} L {pa} {y1} L {x0 + r} {y1} Q {x0} {y1} {x0} {y1 - r} L {x0} {y0 + r} Q {x0} {y0} {x0 + r} {y0} Z")
    defs = (brass_grads() + metal_filter("spikeF", 1, 2.5, 6, spec="#E8ECF0", brushed=False)
            + f'<linearGradient id="bone" gradientUnits="userSpaceOnUse" x1="0" y1="{y0}" x2="0" y2="{y1}">'
              f'<stop offset="0" stop-color="#F1EADB"/><stop offset="0.6" stop-color="#E6DDC8"/><stop offset="1" stop-color="#D6CBB2"/></linearGradient>')
    b = []
    spikes = []
    for cx, cy, a0 in ((x0, y0, 225), (x1, y0, 315), (x1, y1, 45), (x0, y1, 135)):
        for da in (-28, 0, 28):
            a = math.radians(a0 + da)
            # spikes radiate from the rounded corner's arc
            ccx = cx + (r if cx == x0 else -r) * 0.7
            ccy = cy + (r if cy == y0 else -r) * 0.7
            base = 0.72 * r
            px1, py1 = ccx + base * math.cos(a), ccy + base * math.sin(a)
            ln = 9 if da == 0 else 6.5
            tipx, tipy = px1 + ln * math.cos(a), py1 + ln * math.sin(a)
            n = (-math.sin(a), math.cos(a))
            wd = 4.5
            spikes.append(f"M {px1 + n[0] * wd:.1f} {py1 + n[1] * wd:.1f} L {tipx:.1f} {tipy:.1f} L {px1 - n[0] * wd:.1f} {py1 - n[1] * wd:.1f} Z")
    sp = " ".join(spikes)
    b.append(f'<path d="{sp}" fill="{INK}" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>')
    b.append(f'<path d="{sp}" fill="url(#ironRim2)" filter="url(#spikeF)"/>')
    b.append(f'<path d="{body}" fill="{INK}" stroke="{INK}" stroke-width="12" stroke-linejoin="round"/>')
    b.append(f'<path d="{body}" fill="none" stroke="{IRON_LIGHT}" stroke-width="7" stroke-linejoin="round"/>')
    b.append(f'<path d="{body}" fill="none" stroke="#8E8A94" stroke-width="2" stroke-linejoin="round" transform="translate(-0.6 -0.8)"/>')
    b.append(f'<path d="{body}" fill="url(#bone)" stroke="{CANAL}" stroke-width="3" stroke-linejoin="round"/>')
    b.append(f'<path d="{body}" fill="none" stroke="{INK}" stroke-width="1" stroke-linejoin="round" opacity="0.6"/>')
    for cx, cy in ((x0 + 9, y0 + 9), (x1 - 9, y0 + 9), (x1 - 9, y1 - 9), (x0 + 9, y1 - 9)):
        b.append(rivet(cx, cy, 2.6, "spikeF"))
    return svg_doc(w, h, "".join(b), defs)


# ---- Grain and preview ------------------------------------------------------------------------

def fbm(rng: np.random.Generator, shape: tuple[int, ...], scales: tuple[int, ...] = (48, 12, 3)) -> np.ndarray:
    out = np.zeros(shape, np.float32)
    weight = 0.0
    for i, s in enumerate(scales):
        small = [max(2, n // s) for n in shape]
        r = rng.standard_normal(small).astype(np.float32)
        img = Image.fromarray(r)
        img = img.resize((shape[1], shape[0]) if len(shape) == 2 else (shape[0], 1), Image.BICUBIC)
        a = np.asarray(img, np.float32)
        if len(shape) == 1:
            a = a.reshape(-1)
        w = 1.0 / (i + 1)
        out += a * w
        weight += w
    return out / (weight * max(float(np.abs(out).max()) / weight, 1e-6))


def finish(path: Path, amount: float, mode: str, seed: int) -> None:
    if mode == "save":  # no grain: only recompress the renderer's PNG
        Image.open(path).save(path, compress_level=9)
        return
    img = np.asarray(Image.open(path).convert("RGBA")).astype(np.float32)
    h, w = img.shape[:2]
    rng = np.random.default_rng(seed)
    if mode == "rows":
        n = fbm(rng, (h,), (12, 3))[:, None] * np.ones((1, w), np.float32)
    elif mode == "band":
        yy, xx = np.mgrid[0:h, 0:w]
        dist = np.minimum(np.minimum(xx, w - 1 - xx), np.minimum(yy, h - 1 - yy))
        prof = fbm(rng, (max(h, w),), (8, 2))
        n = prof[dist]
    else:
        n = fbm(rng, (h, w))
        n += 0.5 * rng.standard_normal((h, w)).astype(np.float32) * 0.5
    k = 1.0 + amount * n[..., None]
    rgb = np.clip(img[..., :3] * k, 0, 255)
    out = np.concatenate([rgb, img[..., 3:]], axis=2).astype(np.uint8)
    img = Image.fromarray(out, "RGBA")
    img.save(path)


def nine(dst: Image.Image, src: Image.Image, x: int, y: int, w: int, h: int, m: tuple[int, int, int, int], k: float = 0.5) -> None:
    """Nine-patch src (2x) onto dst at screen size w x h; m = left, top, right, bottom margins in src pixels."""
    sw, sh = src.size
    ml, mt, mr, mb = m
    xs = [0, ml, sw - mr, sw]
    ys = [0, mt, sh - mb, sh]
    dx = [x, x + int(ml * k), x + w - int(mr * k), x + w]
    dy = [y, y + int(mt * k), y + h - int(mb * k), y + h]
    for i in range(3):
        for j in range(3):
            tw, th = dx[i + 1] - dx[i], dy[j + 1] - dy[j]
            if tw > 0 and th > 0:
                dst.alpha_composite(src.crop((xs[i], ys[j], xs[i + 1], ys[j + 1])).resize((tw, th), Image.LANCZOS), (dx[i], dy[j]))


def compose_preview() -> None:
    """The placeholder preview layout (gen_class_trials.compose_preview) with the painted files, plus the heckle bubble."""
    from PIL import ImageDraw, ImageFont
    CT.compose_preview()
    path = ROOT / "docs/art/mockups/class_trials.png"
    bg = Image.open(path).convert("RGBA")
    cin = str(ROOT / "assets/fonts/cinzel/Cinzel-Variable.ttf")
    atk = str(ROOT / "assets/fonts/atkinson_hyperlegible/AtkinsonHyperlegible-Bold.ttf")
    atk_r = str(ROOT / "assets/fonts/atkinson_hyperlegible/AtkinsonHyperlegible-Regular.ttf")
    title = ImageFont.truetype(cin, 22)
    title.set_variation_by_axes([700])
    d = ImageDraw.Draw(bg)
    d.text((1240, 650), "ENEMY HECKLE BUBBLE  (nine-patch)", font=title, fill=BRASS_LIGHT)
    # a canal street patch with a Spawnling and a Drowned Citizen, each voiced by a watcher
    street = Image.open(ROOT / "assets/ui/lobby/lobby_background.png").convert("RGBA").crop((900, 640, 1540, 1000))
    bg.alpha_composite(street, (1240, 690))
    bubble = Image.open(OUT / "heckle_bubble.png").convert("RGBA")
    ink = (14, 20, 32, 255)
    for sprite, sx, sy, text, ring in (("spawnling", 1240, 850, "Mind the butter, love!", (186, 232, 16)),
                                       ("drowned_citizen", 1500, 760, "Wrong way, Witch. Wrong way.", (164, 224, 245))):
        frames = sorted((ROOT / f"assets/sprites/enemies/{sprite}").glob("*idle*_0*.png")) or sorted((ROOT / f"assets/sprites/enemies/{sprite}").glob("*.png"))
        spr = Image.open(frames[0]).convert("RGBA")
        spr = spr.resize((spr.width // 2, spr.height // 2), Image.LANCZOS)
        bg.alpha_composite(spr, (sx, sy))
        fnt = ImageFont.truetype(atk, 17)
        tw = int(d.textlength(text, font=fnt))
        bw = max(BUBBLE_W // 2, tw + (BUBBLE_CONTENT[0] + BUBBLE_CONTENT[2]) // 2)
        bh = BUBBLE_H // 2
        box = spr.getbbox() or (0, 0, spr.width, spr.height)
        head_x, head_y = sx + (box[0] + box[2]) // 2, sy + box[1]
        bx = head_x - BUBBLE_TIP[0] // 2
        by = head_y - 4 - BUBBLE_TIP[1] // 2
        nine(bg, bubble, bx, by, bw, bh, BUBBLE_MARGIN)
        d = ImageDraw.Draw(bg)
        d.text((bx + BUBBLE_CONTENT[0] // 2, by + BUBBLE_CONTENT[1] // 2 - 2), text, font=fnt, fill=ink)
        d.rounded_rectangle((bx + bw - 26, by + 4, bx + bw - 12, by + 12), 3, fill=ring + (255,), outline=ink, width=1)
    d.text((1240, 1056), "Dark ink on bone; the pointer's tip sits over the enemy. Flip it to hang below.", font=ImageFont.truetype(atk_r, 15), fill=BONE)
    bg.convert("RGB").save(path)


# ---- Main -------------------------------------------------------------------------------------

GROUPS = ("cards", "strip", "chips", "pips", "spectator", "emotes", "bubble", "preview")


def main() -> None:
    only = set(GROUPS)
    if "--only" in sys.argv:
        only = set(sys.argv[sys.argv.index("--only") + 1].split(","))
    TMP.mkdir(parents=True, exist_ok=True)
    OUT.mkdir(parents=True, exist_ok=True)
    if "cards" in only:
        for cls, slug in CT.CLASS_FILES.items():
            job(f"card_{cls}", card_svg(cls, CT.read_script(slug)), CT.CARD_W, CT.CARD_H, OUT / f"intro_card_{cls}.png", 0.0, "save")
    if "strip" in only:
        job("strip", strip_svg(), 256, 112, OUT / "strip_frame.png", 0.05, "rows")
    if "chips" in only:
        for p in range(1, 7):
            job(f"chip_{p}", chip_svg(p), CT.CHIP_W, CT.CHIP_H, OUT / f"chip_frame_{p}.png", 0.035)
            job(f"badge_{p}", badge_svg(p), 96, 96, OUT / f"chip_badge_{p}.png", 0.02)
        job("flourish", flourish_svg(), 256, 128, OUT / "finished_flourish.png", 0.03)
        job("eye", eye_svg(), 48, 32, OUT / "watch_eye.png")
    if "pips" in only:
        for st in ("done", "current", "upcoming"):
            job(f"pip_{st}", pip_svg(st), 32, 32, OUT / f"pip_{st}.png")
    if "spectator" in only:
        job("spectator_frame", spectator_frame_svg(), 256, 256, OUT / "spectator_frame.png", 0.06, "band")
        job("spectator_banner", spectator_banner_svg(), 560, 96, OUT / "spectator_banner.png", 0.03)
    if "emotes" in only:
        job("emote_ring", emote_ring_svg(), 128, 128, OUT / "emote_ring.png")
        for eid, _label, kind in CT.EMOTES:
            job(f"emote_{eid}", emote_svg(eid, kind), 128, 128, OUT / f"emote_{eid}.png", 0.03)
    if "bubble" in only:
        job("heckle_bubble", bubble_svg(), BUBBLE_W, BUBBLE_H, OUT / "heckle_bubble.png")
    if JOBS:
        jobs = TMP / "jobs.json"
        jobs.write_text(json.dumps(JOBS))
        renderer = os.environ.get("BB_RENDERER", str(ROOT / "tools/art/render_batch.js"))
        subprocess.run(["node", renderer, str(jobs)], check=True, cwd=ROOT)
        for path, amount, mode, seed in FINISH:
            finish(path, amount, mode, seed)
    if "preview" in only:
        compose_preview()
    print("painted road at dusk art written")


if __name__ == "__main__":
    main()
