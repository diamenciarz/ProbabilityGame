"""Colour-blind and grayscale check for the dice bag groups (docs/art-audio-guide.md section 24).

Run after gen_dice_bags.py and render_batch.js:  python3 tools/art/check_dice_bags.py
Needs: colorspacious, numpy, pillow, and node with playwright (to rasterise the SVGs).

1. Prints the colour distances: CAM02-UCS delta E between every pair of bag colours under normal vision and
   simulated protanopia, deuteranopia and tritanopia (colorspacious, severity 100), the lightness gaps that keep
   them apart in grayscale, and the distance from each bag colour to the signal colours (guide 4.2, 4.3, 4.5).
2. Renders docs/art/dice_bag_check.png: every group's bag sprite and tag (with key numbers 1 to 6 in belt order; the
   7th and 8th bags have no key) and a d6 rim band with its corner glyph,
   shown as normal, grayscale, deuteranopia, protanopia and tritanopia columns.
"""
from __future__ import annotations

import itertools
import json
import subprocess
import sys
import tempfile
from pathlib import Path

import numpy as np
from colorspacious import cspace_convert
from PIL import Image, ImageDraw, ImageFont

sys.path.insert(0, str(Path(__file__).resolve().parent))
from gen_dice_bags import GROUPS, STYLES  # noqa: E402
from svgkit import ROOT  # noqa: E402

OUT = ROOT / "docs/art/dice_bag_check.png"
FONT = ROOT / "assets/fonts/atkinson_hyperlegible/AtkinsonHyperlegible-Bold.ttf"
SIMS: dict[str, dict | None] = {
    "Normal": None,
    "Grayscale": None,
    "Deuteranopia": {"name": "sRGB1+CVD", "cvd_type": "deuteranomaly", "severity": 100},
    "Protanopia": {"name": "sRGB1+CVD", "cvd_type": "protanomaly", "severity": 100},
    "Tritanopia": {"name": "sRGB1+CVD", "cvd_type": "tritanomaly", "severity": 100},
}
# Signal colours the bags must not be confused with: elements (4.3), telegraphs (4.2), player rings (4.5).
SIGNALS = {
    "Brine": "#5BE99B", "Cheese": "#F6E329", "Milk": "#FAF6E9", "Steam": "#BEC6CB", "Ink": "#28309A", "Rust": "#7E3315",
    "Gaslight": "#F8AF3E", "Ferment": "#677327", "Hostile red": "#E5484D", "Aimed orange": "#FC6E0A",
    "Marked violet": "#A861F2", "Signal teal": "#42B6CB", "Ring Ivory": "#FBFFCE", "Ring Lime": "#BAE810",
    "Ring Sky": "#A4E0F5", "Ring Steel blue": "#3E8AA8", "Ring Tan": "#CFA780", "Ring Berry": "#A4596F",
}


def rgb1(h: str) -> np.ndarray:
    return np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)]) / 255.0


def simulate(img: np.ndarray, name: str) -> np.ndarray:
    """img: H x W x 3 in 0..1."""
    if name == "Grayscale":
        j = cspace_convert(img, "sRGB1", "JCh")[..., 0]
        grey = cspace_convert(np.stack([j, np.zeros_like(j), np.zeros_like(j)], -1), "JCh", "sRGB1")
        return np.clip(grey, 0, 1)
    sim = SIMS[name]
    return img if sim is None else np.clip(cspace_convert(img, sim, "sRGB1"), 0, 1)


def ucs(cols: np.ndarray, name: str) -> np.ndarray:
    return cspace_convert(simulate(cols[None], name)[0] if name != "Normal" else cols, "sRGB1", "CAM02-UCS")


def distances() -> list[str]:
    ids = list(STYLES)
    cloth = np.array([rgb1(STYLES[s][1]) for s in ids])
    sig = np.array([rgb1(h) for h in SIGNALS.values()])
    lines = []
    for label, cols in (("Bag colours", cloth),):
        for name in ("Normal", "Deuteranopia", "Protanopia", "Tritanopia"):
            u = ucs(cols, name)
            pairs = [(float(np.linalg.norm(u[i] - u[j])), ids[i], ids[j]) for i, j in itertools.combinations(range(len(ids)), 2)]
            d, a, b = min(pairs)
            lines.append(f"{label}, {name}: smallest delta E {d:.1f} ({a} and {b})")
    j = cspace_convert(cloth, "sRGB1", "CAM02-UCS")[:, 0]
    order = np.argsort(j)
    gaps = [(float(j[order[k + 1]] - j[order[k]]), ids[order[k]], ids[order[k + 1]]) for k in range(len(ids) - 1)]
    g, a, b = min(gaps)
    lines.append("Bag colour lightness J' (dark to light): " + ", ".join(f"{ids[i]} {j[i]:.0f}" for i in order))
    lines.append(f"Grayscale: smallest lightness gap {g:.1f} ({a} and {b})")
    worst = []
    for name in ("Normal", "Deuteranopia", "Protanopia", "Tritanopia"):
        u, us = ucs(cloth, name), ucs(sig, name)
        d = np.linalg.norm(u[:, None] - us[None], axis=2)
        i, k = np.unravel_index(np.argmin(d), d.shape)
        worst.append(f"{name} {d[i, k]:.1f} ({ids[i]} and {list(SIGNALS)[k]})")
    lines.append("Bag colour to nearest signal colour: " + "; ".join(worst))
    return lines


def render_groups(tmp: Path) -> Image.Image:
    """One 2x row per group, rasterised in Chromium: bag sprite, tag, Brass d6 edge with its glyph."""
    tres = (ROOT / "data/art/dice_bag_art.tres").read_text()
    import re
    m = re.search(r'&"d6": Rect2\(([\d.]+), ([\d.]+), ([\d.]+)', tres)
    gx, gy, gs = (float(v) for v in m.groups())
    rows = []
    k = ROOT / "assets/dice/keys"
    for i, sid in enumerate(STYLES):
        b = ROOT / f"assets/dice/bags/{sid}"
        # Belt slots 1 to 6 carry their key number; later bags have no key.
        key = i + 1 if i < 6 else 0
        bag_key = f"<img src='file://{k}/bag_key_{key}.svg' width=192 style='position:absolute;left:0;top:0'>" if key else ""
        tag_key = f"<img src='file://{k}/tag_key_{key}.svg' width=72 style='position:absolute;left:0;top:0'>" if key else ""
        rows.append(
            "<div style='display:flex;align-items:center;gap:10px;height:200px'>"
            f"<div style='position:relative;width:192px;height:192px'><img src='file://{b}/bag.png' width=192 style='position:absolute;left:0;top:0'>{bag_key}</div>"
            f"<div style='position:relative;width:72px;height:102px'><img src='file://{b}/tag.svg' width=72 style='position:absolute;left:0;top:0'>{tag_key}</div>"
            "<div style='position:relative;width:160px;height:160px'>"
            "<div style='position:absolute;left:22px;top:22px;width:116px;height:116px;border-radius:12px;background:#9C7E44'></div>"
            "<div style='position:absolute;left:47px;top:47px;width:66px;height:66px;border-radius:50%;background:#17131D'></div>"
            f"<img src='file://{b}/edge_d6.svg' width=160 style='position:absolute;left:0;top:0'>"
            f"<img src='file://{b}/die_glyph.svg' width={gs} style='position:absolute;left:{gx}px;top:{gy}px'>"
            "</div></div>")
    html = tmp / "sheet.html"
    html.write_text("<html><body style='margin:0;background:#2A3140;padding:0 12px'>" + "".join(rows) + "</body></html>")
    png = tmp / "sheet.png"
    js = tmp / "shot.js"
    js.write_text(
        "const { chromium } = require('playwright');(async()=>{const b=await chromium.launch({args:['--allow-file-access-from-files']});"
        f"const p=await b.newPage({{viewport:{{width:480,height:{200 * len(STYLES)}}}}});await p.goto('file://{html}');"
        f"await p.waitForTimeout(300);await p.screenshot({{path:'{png}'}});await b.close();}})();")
    subprocess.run(["node", str(js)], check=True, cwd=ROOT)
    return Image.open(png).convert("RGB")


def main() -> None:
    lines = distances()
    print("\n".join(lines))
    with tempfile.TemporaryDirectory() as t:
        base = render_groups(Path(t))
    arr = np.asarray(base).astype(float) / 255.0
    col_w, head, label_w = base.width, 56, 200
    n = len(SIMS)
    sheet = Image.new("RGB", (label_w + col_w * n, head + base.height + 30 + 26 * len(lines)), (14, 20, 32))
    d = ImageDraw.Draw(sheet)
    ft = ImageFont.truetype(str(FONT), 26)
    fs = ImageFont.truetype(str(FONT), 19)
    for k, name in enumerate(SIMS):
        img = Image.fromarray((simulate(arr, name) * 255).round().astype(np.uint8))
        sheet.paste(img, (label_w + k * col_w, head))
        d.text((label_w + k * col_w + 14, 14), name, font=ft, fill=(230, 224, 210))
    groups_of = {s: [g for g, v in GROUPS.items() if v == s] for s in STYLES}
    for i, (sid, (name, cloth, _src, pat, gname)) in enumerate(STYLES.items()):
        y = head + i * 200 + 60
        d.text((14, y), name, font=ft, fill=(230, 224, 210))
        d.text((14, y + 34), f"{pat}, {gname}", font=fs, fill=(176, 170, 155))
        d.text((14, y + 58), cloth, font=fs, fill=(176, 170, 155))
        d.text((14, y + 82), ", ".join(groups_of[sid]), font=fs, fill=(143, 137, 124))
    y = head + base.height + 14
    for line in lines:
        d.text((14, y), line, font=fs, fill=(230, 224, 210))
        y += 26
    OUT.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(OUT, optimize=True)
    print(f"check sheet written: {OUT.relative_to(ROOT)} ({sheet.width} x {sheet.height})")


if __name__ == "__main__":
    main()
