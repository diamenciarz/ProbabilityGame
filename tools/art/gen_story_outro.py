"""Night 1 outro panel 4: the Scrap Shepherd on Lamp Quay at dawn (first-night.md 3.7, row 4).

Run: python3 tools/art/gen_story_outro.py && node tools/art/render_batch.js /tmp/bb_story_outro/jobs.json
     python3 tools/art/gen_story_outro.py --finish   (quantises the PNG; run after rendering)
     python3 tools/art/gen_story_outro.py --sheet    (docs/art/mockups/night1_outro.png, after --finish)

Writes assets/story/night1/panel_10.png, 1920 x 1080, with gen_story.py's Scene (palette, paint filter,
vignette) and no text. The Scrap Shepherd is her fight sprite with a patched apron over it; her lambs
are the tin_lamb summon sprite. The outro sequence (night1_outro) is panel_07 to panel_10; the sheet
shows all four with their narration and times, read from data/campaign/night1_outro.tres.
"""
from __future__ import annotations

import json
import math
import re
import sys
from pathlib import Path

import gen_sprites as G
from gen_story import (BONE, BRASS, CANAL2, H, INK, LAMP, NIGHT0, STONE, STONE_D, STONE_L, W, WOOD, WOOD_D, Scene)
from svgkit import ROOT, f

TMP = Path("/tmp/bb_story_outro")
OUT = "assets/story/night1/panel_10.png"
SHEET = "docs/art/mockups/night1_outro.png"
DATA = "data/campaign/night1_outro.tres"
DAWN_TOP, DAWN_MID, DAWN_LOW = "#3A4258", "#8A8C9A", "#C9B8AE"   # dawn-grey with a little warmth low down
RUST, TIN, TIN_D = "#8A4B2C", "#9EA6AD", "#6E767D"


def apron(P: G.Paint, q: dict) -> str:
    """A patched apron over the Shepherd's poncho, in sprite units (feet at 0, 0)."""
    out = [G.shape(P, "M -28 -112 Q 0 -118 28 -112 L 34 -40 Q 0 -32 -34 -40 Z", "#6A5A46", 2.5)]
    for x, y, w, h, c in ((-24, -96, 16, 14, "#8A6A4A"), (6, -74, 18, 16, "#4E5A62"), (-14, -58, 14, 12, "#9A7A3A")):
        out.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="{c}" stroke="#2A2018" stroke-width="1.5"/>'
                   f'<path d="M {x + 2} {y + 2} l {w - 4} 0 M {x + 2} {y + h - 2} l {w - 4} 0" stroke="#E6E0D2" stroke-width="1" '
                   f'stroke-dasharray="2 2" opacity="0.7"/>')
    out.append(f'<path d="M -26 -112 Q -40 -126 -22 -138 M 26 -112 Q 40 -126 22 -138" stroke="#6A5A46" stroke-width="4" fill="none"/>')
    return "".join(out)


def shepherd(P: G.Paint, q: dict) -> str:
    return G.scrap_shepherd(P, q) + apron(P, q)


def scrap_gate(S: Scene, x0: float, x1: float, base: float, h: float) -> str:
    """A yard gate cobbled from scrap: planks, a bedstead, a cartwheel, a kettle, pipe and a cog."""
    out = []
    for i, x in enumerate(range(int(x0), int(x1), 46)):  # uneven planks
        top = base - h + S.r.uniform(-24, 18)
        c = (WOOD, WOOD_D, "#4A3A28", "#5E4A34")[i % 4]
        out.append(f'<path d="M {x} {base} L {x + 3} {f(top)} L {x + 40} {f(top + S.r.uniform(-10, 10))} L {x + 42} {base} Z" fill="{S.P(c)}" '
                   f'stroke="{WOOD_D}" stroke-width="3"/>')
    out.append(f'<path d="M {x0} {base - h * 0.3} L {x1} {base - h * 0.36} M {x0} {base - h * 0.78} L {x1} {base - h * 0.72}" stroke="{WOOD_D}" stroke-width="14"/>')
    # an iron bedstead head laid across, a cartwheel, a cog, a kettle hung on a nail, lengths of pipe
    bx = x0 + (x1 - x0) * 0.08
    out.append(f'<path d="M {f(bx)} {f(base - h * 0.15)} L {f(bx)} {f(base - h * 0.95)} M {f(bx + 220)} {f(base - h * 0.15)} L {f(bx + 220)} {f(base - h * 0.95)} '
               f'M {f(bx)} {f(base - h * 0.9)} Q {f(bx + 110)} {f(base - h * 1.1)} {f(bx + 220)} {f(base - h * 0.9)}" stroke="#2E3036" stroke-width="9" fill="none"/>')
    for k in range(1, 6):
        out.append(f'<path d="M {f(bx + k * 37)} {f(base - h * 0.3)} L {f(bx + k * 37)} {f(base - h * 0.95)}" stroke="#2E3036" stroke-width="5"/>')
    wx, wy, wr = x1 - 150, base - h * 0.5, 74
    out.append(f'<circle cx="{f(wx)}" cy="{f(wy)}" r="{wr}" fill="none" stroke="{S.P(WOOD)}" stroke-width="14"/>'
               + "".join(f'<path d="M {f(wx)} {f(wy)} L {f(wx + wr * math.cos(a))} {f(wy + wr * math.sin(a))}" stroke="{WOOD_D}" stroke-width="7"/>'
                         for a in [k * math.pi / 4 for k in range(8)])
               + f'<circle cx="{f(wx)}" cy="{f(wy)}" r="14" fill="{WOOD_D}"/>')
    out.append(S.gear(x0 + (x1 - x0) * 0.55, base - h * 0.84, 40, 9, BRASS, 10))
    kx, ky = x0 + (x1 - x0) * 0.42, base - h * 0.55
    out.append(G.shape(S.P, f"M {f(kx - 26)} {f(ky + 30)} Q {f(kx - 30)} {f(ky - 6)} {f(kx)} {f(ky - 8)} Q {f(kx + 30)} {f(ky - 6)} {f(kx + 26)} {f(ky + 30)} Z", "#6A6E74", 3)
               + f'<path d="M {f(kx + 24)} {f(ky + 6)} l 26 -14" stroke="#6A6E74" stroke-width="8" stroke-linecap="round"/>'
               + f'<path d="M {f(kx - 16)} {f(ky - 8)} Q {f(kx)} {f(ky - 34)} {f(kx + 16)} {f(ky - 8)}" stroke="#2E3036" stroke-width="4" fill="none"/>')
    out.append(f'<path d="M {f(x0 - 10)} {f(base - h * 0.6)} L {f(x0 + 160)} {f(base - h * 0.64)}" stroke="#5A5E64" stroke-width="16" stroke-linecap="round"/>')
    return "".join(out)


def bleat(x: float, y: float, s: float, flip: bool) -> str:
    """Two small sound arcs from a lamb's mouth (no letters)."""
    d = -1 if flip else 1
    return "".join(f'<path d="M {f(x + d * r * s)} {f(y - r * 0.6 * s)} A {f(r * s)} {f(r * s)} 0 0 {1 if d > 0 else 0} {f(x + d * r * s)} {f(y + r * 0.6 * s)}" '
                   f'stroke="{BONE}" stroke-width="3" fill="none" opacity="{f(0.75 - r / 60)}"/>' for r in (12, 22))


def panel_10(S: Scene) -> str:
    """On Lamp Quay at dawn, a woman in a patched apron behind a gate of scrap, her clockwork lambs bleating round the party's feet."""
    b = [S.sky([(0, DAWN_TOP, 1), (0.55, DAWN_MID, 1), (0.8, DAWN_LOW, 1)])]
    b.append(S.glow(1500, 560, 520, "#E8C9A8", 0.35))
    b.append(S.skyline(560, 80, 200, "#5A5E70", 0.0, wmin=50, wmax=100))
    b.append(S.skyline(600, 120, 260, "#3E4456", 0.04, wmin=60, wmax=120))
    for x in (300, 820, 1380):
        b.append(S.steam(x, 420 + S.r.uniform(-30, 30), 1.4, 0.25))
    b.append(S.water(600, 760, "#5A7A82", "#2E3E48"))
    b.append(S.ripples_band(610, 750, 40, BONE, 0.2))
    b.append(S.reflection(1500, 610, 750, "#E8C9A8", 120, 0.35))
    # the quay: stone edge and setts, a gas lamp still burning, going pale in the dawn
    quay = 760
    b.append(f'<rect x="0" y="{quay}" width="{W}" height="{H - quay}" fill="{S.lin([(0, STONE_L, 1), (0.2, STONE, 1), (1, STONE_D, 1)])}"/>'
             f'<rect x="0" y="{quay - 6}" width="{W}" height="14" fill="#7A7F8A"/>')
    for y in range(quay + 30, H, 38):
        off = 0 if (y // 38) % 2 else 30
        for x in range(-off, W, 60):
            b.append(f'<path d="M {x} {y} l 56 0" stroke="{STONE_D}" stroke-width="2" opacity="0.5"/>')
    b.append(S.lamp_post(180, quay, 300, True, 1.5))
    # the scrap gate across the yard mouth on the left, and the Shepherd behind it
    S.defs.append('<clipPath id="behind_gate"><rect x="0" y="0" width="1920" height="700"/></clipPath>')
    b.append(f'<g clip-path="url(#behind_gate)">{S.char(shepherd, 640, 870, 2.4, G.pose("idle", 1))}</g>')
    b.append(scrap_gate(S, 300, 1000, 900, 260))
    b.append(f'<path d="M 280 900 L 280 560 M 1020 900 L 1020 560" stroke="{WOOD_D}" stroke-width="26"/>')
    # the party on the quay, right, and lambs round their feet
    b.append(S.char(G.stoker, 1320, 960, 1.7, G.pose("idle", 0), True))
    b.append(S.char(G.kitchen_witch, 1580, 950, 1.65, G.pose("idle", 2), True))
    for x, y, s, fl in ((1150, 990, 1.5, False), (1450, 1010, 1.6, True), (1720, 985, 1.45, True), (1240, 1050, 1.7, False), (1010, 1030, 1.4, False)):
        b.append(S.char(G.tin_lamb, x, y, s, G.pose("idle", int(x) % 4), fl))
        mouth_x = x + (-52 if fl else 52) * s
        b.append(bleat(mouth_x, y - 52 * s, s, fl))
    b.append(f'<g filter="url(#fog)"><ellipse cx="900" cy="700" rx="1100" ry="60" fill="#D8D6DA" opacity="0.22"/></g>')
    return S.render("".join(b), "#2A2E3A", 0.55)


def jobs() -> list[dict]:
    TMP.mkdir(parents=True, exist_ok=True)
    src = TMP / "panel_10.svg"
    src.write_text(panel_10(Scene(110)))
    return [{"in": str(src), "out": str(ROOT / OUT), "w": W, "h": H}]


def finish() -> None:
    from PIL import Image
    p = ROOT / OUT
    im = Image.open(p).convert("RGB")
    im.quantize(256, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.FLOYDSTEINBERG).save(p, optimize=True)
    print("panel_10 quantised")


def outro_data() -> list[dict]:
    text = (ROOT / DATA).read_text()
    out = []
    for block in re.split(r"\n\[sub_resource", text)[1:]:
        cap = re.search(r'^caption = "(.*)"$', block, re.M)
        sec = re.search(r'^seconds = (.+)$', block, re.M)
        out.append({"caption": cap.group(1).replace('\\"', '"') if cap else "", "seconds": float(sec.group(1)) if sec else 0.0})
    return out


def sheet() -> None:
    """docs/art/mockups/night1_outro.png: the four outro panels in order with narration and times."""
    from PIL import Image, ImageDraw, ImageFont
    panels = outro_data()
    fonts = ROOT / "assets/fonts/atkinson_hyperlegible"
    bold = ImageFont.truetype(str(fonts / "AtkinsonHyperlegible-Bold.ttf"), 24)
    reg = ImageFont.truetype(str(fonts / "AtkinsonHyperlegible-Regular.ttf"), 22)
    cw, ch, pad, text_h = 944, 531, 24, 110
    rows = (len(panels) + 1) // 2
    total = sum(p["seconds"] for p in panels)
    im = Image.new("RGB", (2 * cw + 3 * pad, 70 + rows * (ch + text_h + pad)), INK)
    d = ImageDraw.Draw(im)
    d.text((pad, 20), f"Night 1 outro: {len(panels)} panels, {total:.0f} s", fill=LAMP, font=bold)
    t = 0.0
    for i, p in enumerate(panels):
        x = pad + (i % 2) * (cw + pad)
        y = 70 + (i // 2) * (ch + text_h + pad)
        png = ROOT / f"assets/story/night1/panel_{7 + i:02d}.png"
        if png.exists():
            im.paste(Image.open(png).convert("RGB").resize((cw, ch), Image.LANCZOS), (x, y))
        d.text((x, y + ch + 8), f"{i + 1}. panel_{7 + i:02d}   {t:.0f} to {t + p['seconds']:.0f} s", fill=LAMP, font=reg)
        line, ly = "", y + ch + 40
        for w_ in p["caption"].split():
            if d.textlength(line + " " + w_, font=reg) > cw and line:
                d.text((x, ly), line, fill=BONE, font=reg)
                line, ly = w_, ly + 30
            else:
                line = (line + " " + w_).strip()
        d.text((x, ly), line, fill=BONE, font=reg)
        t += p["seconds"]
    out = ROOT / SHEET
    out.parent.mkdir(parents=True, exist_ok=True)
    im.save(out)
    print(f"sheet written to {SHEET}")


if __name__ == "__main__":
    if "--finish" in sys.argv:
        finish()
        sys.exit(0)
    if "--sheet" in sys.argv:
        sheet()
        sys.exit(0)
    j = jobs()
    (TMP / "jobs.json").write_text(json.dumps(j))
    print(f"{len(j)} panel job written to {TMP / 'jobs.json'}")
