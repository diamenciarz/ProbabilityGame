"""Road at Dusk art: intro cards, party progress strip, spectator frame, emotes and emote sounds
(docs/art-audio-guide.md, "The Road at Dusk"; scripts in docs/campaign/road-at-dusk/, flow in docs/campaign/onboarding.md).

Run: python3 tools/art/gen_class_trials.py   (needs numpy and Pillow; writes SVG sources to /tmp and rasterises
them with node tools/art/render_batch.js, which needs Playwright and Chromium. Set BB_RENDERER=/path/to/other.js to
use another script that takes the same jobs file, for example one that launches the system Chrome.)

Writes, all PNG at 2x unless noted:
  assets/ui/trials/intro_card_<class>.png     brass and parchment card per class: portrait, name, tagline, five beats   1920 x 1080
  assets/ui/trials/pip_{done,current,upcoming}.png   one beat pip each                                              32 x 32
  assets/ui/trials/strip_frame.png            the strip's backdrop bar, nine-patch                                    256 x 112
  assets/ui/trials/chip_frame_{1..6}.png      one player's chip: colour band, shape mark, icon window, plates          624 x 112
  assets/ui/trials/chip_badge_{1..6}.png      the collapsed chip: ring in the player colour with the shape mark          96 x 96
  assets/ui/trials/finished_flourish.png      brass laurel and star for a chip whose road is done                    256 x 128
  assets/ui/trials/watch_eye.png              the eye on a walker's chip (with the watcher count beside it)            48 x 32
  assets/ui/trials/spectator_frame.png        watching border, nine-patch                                             256 x 256
  assets/ui/trials/spectator_banner.png       "Watching <name>" plate with an eye                                     560 x 96
  assets/ui/trials/emote_ring.png             white ring to tint with the watcher's ring colour                        128 x 128
  assets/ui/trials/emote_<id>.png             eight emotes (four cheers, four heckles)                                128 x 128
  assets/sfx/emote/emote_<id>.wav             eight short sounds, each under 0.3 s
  docs/art/mockups/class_trials.png           preview of all of it                                                   1920 x 1080

Texts on the cards come from docs/campaign/road-at-dusk/*.md (class name, tagline, the five Across Town beats), so a changed script
gives a changed card on the next run. Everything else comes from fixed numbers and seeds, so reruns give identical files.
"""
from __future__ import annotations

import base64
import io
import json
import math
import os
import re
import subprocess
import wave
from pathlib import Path

import numpy as np

import gen_lobby as LB
from svgkit import (BONE, BRASS, BRASS_DARK, BRASS_DEEP, BRASS_LIGHT, INK, IRON, IRON_LIGHT, LAMP, PLUM, TEXT_DIM, VELVET,
                    VELVET_LIGHT, BILE, Outliner, lin, rad, svg_doc, ROOT)

SR = 44100
TMP = Path("/tmp/bb_trials")
OUT = ROOT / "assets/ui/trials"
SFX_OUT = ROOT / "assets/sfx/emote"
TRIAL_DOCS = ROOT / "docs/campaign/road-at-dusk"

CLASS_FILES = {
    "kitchen_witch": "kitchen-witch", "lamplighter": "lamplighter", "lockkeeper": "lockkeeper",
    "notary_of_the_deep": "notary-of-the-deep", "bellringer": "bellringer", "stoker": "stoker", "affineur": "affineur",
    "scrap_shepherd": "scrap-shepherd", "underwriter": "underwriter", "the_half_drowned": "the-half-drowned",
}
# Beat kinds as the scripts name them (README, section 2), in the label this card prints.
KIND_LABEL = {"dice group and move": "Dice and Move", "dice group": "Dice group", "signature card": "Signature card", "trait": "Trait", "combo": "Combo",
              "answer": "Answer", "final fight": "Final fight"}

CARD_W, CARD_H = 1920, 1080
CHIP_W, CHIP_H = 624, 112
# Rectangles in 2x chip pixels (x, y, w, h); AssetLookup.TRIAL_CHIP_RECTS holds the same numbers.
CHIP_ICON = (94, 22, 68, 68)
CHIP_NAME = (176, 10, 364, 44)
CHIP_PIPS = (180, 64, 222, 32)
CHIP_STATE = (414, 62, 196, 38)
CHIP_EYE = (556, 12, 48, 32)
ICON_HOLE = (128, 56, 34)  # cx, cy, r of the class-icon window

EMOTES = [  # id, label (as onboarding 2.2 names it), kind
    ("bravo", "Bravo", "cheer"),
    ("lovely_answer", "Lovely Answer", "cheer"),
    ("bells_on_your_side", "Bell's on your side", "cheer"),
    ("clap", "Clap", "cheer"),
    ("butterfingers", "Butterfingers", "heckle"),
    ("yawn", "Yawn", "heckle"),
    ("rotten_tomato", "Rotten Tomato", "heckle"),
    ("wrong_way", "Wrong Way", "heckle"),
]
POP_SECONDS = 0.4

JOBS: list[dict] = []
CINZEL = Outliner(ROOT / "assets/fonts/cinzel/Cinzel-Variable.ttf", {"wght": 800})
CINZEL_B = Outliner(ROOT / "assets/fonts/cinzel/Cinzel-Variable.ttf", {"wght": 700})
ATK = Outliner(ROOT / "assets/fonts/atkinson_hyperlegible/AtkinsonHyperlegible-Regular.ttf")
ATK_B = Outliner(ROOT / "assets/fonts/atkinson_hyperlegible/AtkinsonHyperlegible-Bold.ttf")


def job(name: str, svg: str, w: int, h: int, out: Path) -> None:
    src = TMP / f"{name}.svg"
    src.write_text(svg)
    JOBS.append({"in": str(src), "out": str(out), "w": w, "h": h})


def rgba(hex_: str, a: float) -> str:
    return LB.rgba(hex_, a)


def clean(o: Outliner, text: str) -> str:
    """Swap characters the font lacks for plain ones."""
    swap = {"“": '"', "”": '"', "’": "'", "·": "-", "–": "-", "—": "-"}
    return "".join(ch if ord(ch) in o.cmap else swap.get(ch, " ") for ch in text)


def width(o: Outliner, text: str, size: float, tracking: float = 0.0) -> float:
    return o.word(clean(o, text), 0, 0, size, tracking)[1]


def text_path(o: Outliner, text: str, x: float, y: float, size: float, fill: str, tracking: float = 0.0,
              anchor: str = "start") -> str:
    text = clean(o, text)
    w = width(o, text, size, tracking)
    x0 = x - (w / 2 if anchor == "middle" else w if anchor == "end" else 0)
    d, _ = o.word(text, x0, y, size, tracking)
    return f'<path d="{d}" fill="{fill}"/>'


def wrap(o: Outliner, text: str, size: float, max_w: float) -> list[str]:
    lines: list[str] = []
    cur = ""
    for word in text.split():
        trial = f"{cur} {word}".strip()
        if width(o, trial, size) <= max_w or not cur:
            cur = trial
        else:
            lines.append(cur)
            cur = word
    if cur:
        lines.append(cur)
    return lines


def brass_defs() -> str:
    return (LB.BRASS_DEFS + lin("brassGold", [(0, "#FFF1C2", 1), (0.45, BRASS_LIGHT, 1), (1, BRASS, 1)])
            + lin("velvetGrad", [(0, "#241D2B", 1), (1, VELVET, 1)]))


def punch_hole(svg: str, w: int, h: int, cx: float, cy: float, r: float) -> str:
    """Make a transparent round window in the drawn content (the same trick as the lobby plaques)."""
    hole = f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="black"/>'
    svg = svg.replace("</svg>", f'<mask id="hole" maskUnits="userSpaceOnUse" x="0" y="0" width="{w}" height="{h}">'
                                f'<rect width="{w}" height="{h}" fill="white"/>{hole}</mask></svg>')
    start = svg.index("</defs>") + len("</defs>")
    end = svg.rindex("</svg>")
    return svg[:start] + '<g mask="url(#hole)">' + svg[start:end] + "</g></svg>"


# ---- Intro cards ------------------------------------------------------------------------------

def read_script(slug: str) -> dict:
    text = (TRIAL_DOCS / f"{slug}.md").read_text()
    name = re.search(r"^# (.+?): the road at dusk$", text, re.M).group(1)  # type: ignore[union-attr]
    tag = re.search(r'^\*"(.+)"\*$', text, re.M).group(1)  # type: ignore[union-attr]
    beats = []
    for m in re.finditer(r"^\| (\d) \| (.+?) \| (.+?) \| (\d+) \| (\d+) s \|$", text, re.M):
        beats.append((int(m.group(1)), m.group(2), m.group(3)))
    assert [b[0] for b in beats] == [1, 2, 3, 4, 5], f"{slug}: expected five beats, got {beats}"
    return {"name": name, "tagline": tag, "beats": beats}


def parchment(rng: np.random.Generator, x: int, y: int, w: int, h: int) -> str:
    b = [f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="14" fill="url(#parch)"/>']
    for _ in range(3):
        cx, cy, r = float(rng.uniform(x, x + w)), float(rng.uniform(y, y + h)), float(rng.uniform(160, 340))
        b.append(f'<circle cx="{cx:.0f}" cy="{cy:.0f}" r="{r:.0f}" fill="url(#stain)"/>')
    for _ in range(260):
        px, py = float(rng.uniform(x, x + w)), float(rng.uniform(y, y + h))
        ln, ang = float(rng.uniform(14, 60)), float(rng.uniform(0, math.pi))
        qx, qy = px + math.cos(ang) * ln, py + math.sin(ang) * ln
        mx, my = (px + qx) / 2 + float(rng.uniform(-8, 8)), (py + qy) / 2 + float(rng.uniform(-8, 8))
        b.append(f'<path d="M {px:.0f} {py:.0f} Q {mx:.0f} {my:.0f} {qx:.0f} {qy:.0f}" fill="none" stroke="#8A6B36" '
                 f'stroke-width="1.4" opacity="{float(rng.uniform(0.05, 0.16)):.2f}"/>')
    for _ in range(220):
        px, py = float(rng.uniform(x, x + w)), float(rng.uniform(y, y + h))
        b.append(f'<circle cx="{px:.0f}" cy="{py:.0f}" r="{float(rng.uniform(0.8, 2.6)):.1f}" fill="#6B5128" opacity="{float(rng.uniform(0.06, 0.2)):.2f}"/>')
    b.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="14" fill="url(#burn)"/>')
    return "".join(b)


def intro_card_svg(cls: str, info: dict) -> str:
    rng = np.random.default_rng(sum(map(ord, cls)))
    w, h = CARD_W, CARD_H
    from PIL import Image
    pose = Image.open(ROOT / f"assets/sprites/classes/{cls}/pose.png").convert("RGBA")
    buf = io.BytesIO()
    pose.save(buf, "PNG", optimize=True)
    pose_b64 = base64.b64encode(buf.getvalue()).decode()
    defs = (brass_defs()
            + lin("parch", [(0, "#E6D6AE", 1), (0.5, "#D9C697", 1), (1, "#C9B27F", 1)])
            + rad("stain", [(0, "#9A7A3C", 0.20), (1, "#9A7A3C", 0)])
            + rad("burn", [(0, "#5A3A14", 0), (0.62, "#5A3A14", 0.05), (1, "#3E260C", 0.55)], r=0.72)
            + rad("arch", [(0, "#3A2E4A", 1), (0.7, VELVET_LIGHT, 1), (1, VELVET, 1)], cy=0.38, r=0.75)
            + rad("archLamp", [(0, LAMP, 0.38), (0.7, LAMP, 0.06), (1, LAMP, 0)], cy=0.35)
            + '<clipPath id="archClip"><path d="M 118 952 L 118 430 A 282 282 0 0 1 682 430 L 682 952 Z"/></clipPath>')
    b: list[str] = []
    # brass outer frame, parchment sheet
    b.append(f'<rect x="20" y="20" width="{w - 40}" height="{h - 40}" rx="36" fill="url(#brassPlate)" stroke="{INK}" stroke-width="8"/>')
    b.append(f'<rect x="38" y="38" width="{w - 76}" height="{h - 76}" rx="26" fill="none" stroke="url(#brassRim)" stroke-width="6"/>')
    b.append(f'<rect x="52" y="52" width="{w - 104}" height="{h - 104}" rx="18" fill="{INK}"/>')
    b.append(parchment(rng, 58, 58, w - 116, h - 116))
    b.append(f'<rect x="76" y="76" width="{w - 152}" height="{h - 152}" rx="8" fill="none" stroke="{rgba(BRASS_DARK, 0.55)}" stroke-width="3"/>')
    for cx, cy in ((46, 46), (w - 46, 46), (46, h - 46), (w - 46, h - 46), (w // 2, 40), (w // 2, h - 40)):
        b.append(LB.rivet(cx, cy, 8))
    # portrait arch
    b.append(f'<path d="M 108 962 L 108 430 A 292 292 0 0 1 692 430 L 692 962 Z" fill="{INK}"/>')
    b.append('<path d="M 118 952 L 118 430 A 282 282 0 0 1 682 430 L 682 952 Z" fill="url(#arch)"/>')
    b.append('<path d="M 118 952 L 118 430 A 282 282 0 0 1 682 430 L 682 952 Z" fill="url(#archLamp)"/>')
    b.append('<g clip-path="url(#archClip)">'
             f'<ellipse cx="400" cy="906" rx="230" ry="26" fill="{rgba(INK, 0.55)}"/>'
             f'<image x="93" y="343" width="614" height="710" href="data:image/png;base64,{pose_b64}"/></g>')
    b.append(f'<path d="M 118 952 L 118 430 A 282 282 0 0 1 682 430 L 682 952 Z" fill="none" stroke="url(#brassRim)" stroke-width="14"/>')
    b.append(f'<path d="M 108 962 L 108 430 A 292 292 0 0 1 692 430 L 692 962 Z" fill="none" stroke="{INK}" stroke-width="5"/>')
    b.append(f'<rect x="96" y="940" width="608" height="44" rx="8" fill="url(#brassPlate)" stroke="{INK}" stroke-width="5"/>')
    # sealed top: small bell over the arch
    # right column
    x0, xr = 800, 1800
    b.append(text_path(CINZEL_B, "THE ROAD AT DUSK", x0, 150, 38, BRASS_DARK, tracking=10))
    name = info["name"].upper()
    size = 100.0
    while width(CINZEL, name, size, 3) > xr - x0 and size > 40:
        size -= 2
    b.append(text_path(CINZEL, name, x0, 150 + 16 + size * 0.86, size, "#2A1D0E", tracking=3))
    ny = 150 + 16 + size * 0.86
    ly = ny + 30
    b.append(f'<path d="M {x0} {ly} L {xr} {ly}" stroke="{BRASS_DARK}" stroke-width="4"/>')
    b.append(f'<path d="M {x0 + 500 - 14} {ly} L {x0 + 500} {ly - 14} L {x0 + 500 + 14} {ly} L {x0 + 500} {ly + 14} Z" fill="{BRASS}" stroke="{INK}" stroke-width="3"/>')
    # tagline
    tag = f'"{info["tagline"]}"'
    tsize = 40
    lines = wrap(ATK, tag, tsize, xr - x0)
    assert len(lines) <= 3, (cls, lines)
    ty = ly + 70
    for i, ln in enumerate(lines):
        b.append(text_path(ATK, ln, x0, ty + i * 52, tsize, "#4B3A22"))
    # the five beats
    hy = 560
    b.append(text_path(CINZEL_B, "ACROSS TOWN", x0, hy, 30, BRASS_DARK, tracking=6))
    b.append(f'<path d="M {x0} {hy + 16} L {xr} {hy + 16}" stroke="{rgba(BRASS_DARK, 0.5)}" stroke-width="2"/>')
    for i, (num, title, kind) in enumerate(info["beats"]):
        y = hy + 66 + i * 58
        final = num == 5
        cx, cy = x0 + 26, y - 10
        if final:
            star = LB.mark("star", cx, cy, 52, BRASS_LIGHT)
            b.append(star)
        else:
            b.append(f'<circle cx="{cx}" cy="{cy}" r="22" fill="url(#brassRim)" stroke="{INK}" stroke-width="4"/>')
            b.append(text_path(CINZEL, str(num), cx, cy + 10, 28, INK, anchor="middle"))
        b.append(text_path(ATK_B, KIND_LABEL[kind.lower()].upper(), x0 + 76, y, 24, BRASS_DARK, tracking=2))
        b.append(text_path(ATK, title, x0 + 360, y, 36, "#2A1D0E"))
    b.append(text_path(ATK, "About 4 minutes  -  you walk it alone, on your own machine", x0, 985, 28, "#4B3A22"))
    return svg_doc(w, h, "".join(b), defs)


# ---- Strip, chips, pips -----------------------------------------------------------------------

def pip_svg(state: str) -> str:
    defs = (rad("halo", [(0, LAMP, 0.7), (0.6, LAMP, 0.22), (1, LAMP, 0)])
            + lin("pipBrass", [(0, "#FFF1C2", 1), (0.5, BRASS_LIGHT, 1), (1, BRASS, 1)]))
    b: list[str] = []
    if state == "current":
        b.append('<circle cx="16" cy="16" r="16" fill="url(#halo)"/>')
    b.append(f'<circle cx="16" cy="16" r="13" fill="{INK}"/>')
    if state == "done":
        b.append('<circle cx="16" cy="16" r="11" fill="url(#pipBrass)"/>')
        b.append(f'<path d="M 9.5 16.5 L 14 21 L 22.5 11" fill="none" stroke="{INK}" stroke-width="3.6" stroke-linecap="round" stroke-linejoin="round"/>')
    elif state == "current":
        b.append(f'<circle cx="16" cy="16" r="11" fill="#2A2130" stroke="{BONE}" stroke-width="3"/>')
        b.append(f'<circle cx="16" cy="16" r="5.5" fill="{LAMP}"/><circle cx="14.4" cy="14.4" r="1.8" fill="#FFF6D6"/>')
    else:
        b.append(f'<circle cx="16" cy="16" r="11" fill="#17151B" stroke="{IRON_LIGHT}" stroke-width="3"/>')
    return svg_doc(32, 32, "".join(b), defs)


def strip_frame_svg() -> str:
    w, h = 256, 112
    b = [f'<rect x="0" y="0" width="{w}" height="{h}" fill="url(#strip)"/>',
         f'<rect x="0" y="0" width="{w}" height="4" fill="{INK}"/>',
         f'<rect x="0" y="{h - 14}" width="{w}" height="14" fill="url(#brassRim)"/>',
         f'<rect x="0" y="{h - 14}" width="{w}" height="3" fill="{INK}"/>',
         f'<rect x="0" y="{h - 3}" width="{w}" height="3" fill="{INK}"/>',
         f'<rect x="0" y="{h - 17}" width="{w}" height="2" fill="{rgba(BRASS_LIGHT, 0.35)}"/>']
    for cx in (20, w - 20):
        b.append(LB.rivet(cx, h - 7, 4.5))
    defs = brass_defs() + lin("strip", [(0, "#1B1622", 0.97), (1, "#0D0A12", 0.97)])
    return svg_doc(w, h, "".join(b), defs)


def chip_svg(slot: int) -> str:
    w, h = CHIP_W, CHIP_H
    colour, kind = LB.PLAYERS[slot]
    key = BONE if slot in LB.DARK_RINGS else INK
    ix, iy, ir = ICON_HOLE
    nx, ny, nw, nh = CHIP_NAME
    px, py, pw, ph = CHIP_PIPS
    b = [f'<rect x="4" y="4" width="{w - 8}" height="{h - 8}" rx="20" fill="url(#chipPlate)" stroke="{INK}" stroke-width="6"/>',
         f'<rect x="11" y="11" width="{w - 22}" height="{h - 22}" rx="14" fill="none" stroke="url(#brassRim)" stroke-width="4"/>',
         f'<rect x="{nx}" y="{ny}" width="{nw}" height="{nh}" rx="9" fill="{rgba(INK, 0.45)}"/>',
         f'<rect x="{px - 6}" y="{py - 4}" width="{pw + 12}" height="{ph + 8}" rx="{(ph + 8) / 2}" fill="{rgba(INK, 0.55)}" stroke="{rgba(BRASS_LIGHT, 0.25)}" stroke-width="2"/>',
         f'<rect x="20" y="26" width="22" height="{h - 52}" rx="11" fill="{colour}" stroke="{key}" stroke-width="3"/>']
    b.append(f'<circle cx="{ix}" cy="{iy}" r="{ir + 8}" fill="url(#brassRim)" stroke="{INK}" stroke-width="4"/>')
    b.append(f'<circle cx="{ix}" cy="{iy}" r="{ir + 1}" fill="none" stroke="{BRASS_DEEP}" stroke-width="3"/>')
    svg = svg_doc(w, h, "".join(b), brass_defs() + lin("chipPlate", [(0, "#2A2230", 1), (1, "#17121C", 1)]))
    svg = punch_hole(svg, w, h, ix, iy, ir)
    return svg


def chip_svg_full(slot: int) -> str:
    """Chip plate with the colour band and the player's shape mark."""
    colour, kind = LB.PLAYERS[slot]
    base = chip_svg(slot)
    # the shape mark sits in a round badge at the foot of the colour band, drawn after the icon window is punched
    cx = 31
    extra = (f'<circle cx="{cx}" cy="{CHIP_H - 24}" r="17" fill="{VELVET}" stroke="{BRASS_LIGHT}" stroke-width="3"/>'
             + LB.mark(kind, cx, CHIP_H - 24, 22, colour))
    return base.replace("</svg>", extra + "</svg>")


def badge_svg(slot: int) -> str:
    colour, kind = LB.PLAYERS[slot]
    key = BONE if slot in LB.DARK_RINGS else INK
    b = [f'<circle cx="48" cy="48" r="45" fill="none" stroke="{INK}" stroke-width="7"/>',
         f'<circle cx="48" cy="48" r="39" fill="none" stroke="{colour}" stroke-width="10"/>']
    if slot in LB.DARK_RINGS:
        b.append(f'<circle cx="48" cy="48" r="33.5" fill="none" stroke="{BONE}" stroke-width="2"/>')
        b.append(f'<circle cx="48" cy="48" r="44" fill="none" stroke="{BONE}" stroke-width="2"/>')
    b.append(f'<circle cx="48" cy="48" r="33" fill="none" stroke="{INK}" stroke-width="3"/>')
    b.append(f'<circle cx="76" cy="76" r="17" fill="{VELVET}" stroke="{BRASS_LIGHT}" stroke-width="3"/>')
    b.append(LB.mark(kind, 76, 76, 22, colour))
    return svg_doc(96, 96, "".join(b), brass_defs())


def flourish_svg() -> str:
    w, h = 256, 128
    defs = brass_defs() + rad("spark", [(0, "#FFF6D6", 0.9), (1, "#FFF6D6", 0)])
    b = ['<ellipse cx="128" cy="64" rx="120" ry="50" fill="url(#spark)" opacity="0.35"/>']
    leaves = []
    for sx in (1, -1):
        for i in range(8):
            t = i / 7
            # quadratic curve from the bottom centre up and out
            x = (1 - t) ** 2 * 118 + 2 * (1 - t) * t * 40 + t * t * 34
            y = (1 - t) ** 2 * 114 + 2 * (1 - t) * t * 100 + t * t * 34
            dx = 2 * (1 - t) * (40 - 118) + 2 * t * (34 - 40)
            dy = 2 * (1 - t) * (100 - 114) + 2 * t * (34 - 100)
            ang = math.degrees(math.atan2(dy, dx))
            for off in (-1, 1):
                a = ang + off * 38
                leaves.append(f'<g transform="translate({128 + sx * (x - 128) :.1f} {y:.1f}) scale({sx} 1) rotate({a:.1f})">'
                              f'<path d="M 0 0 Q 8 -7 20 0 Q 8 7 0 0 Z" fill="url(#brassGold)" stroke="{INK}" stroke-width="3" stroke-linejoin="round"/></g>')
    b += leaves
    b.append(f'<path d="M 128 8 L 134.5 24 L 152 25 L 138.5 36 L 143 53 L 128 43.5 L 113 53 L 117.5 36 L 104 25 L 121.5 24 Z" '
             f'transform="translate(0 6)" fill="url(#brassGold)" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>')
    b.append(f'<path d="M 112 112 L 128 104 L 144 112 L 136 122 L 128 118 L 120 122 Z" fill="{BRASS}" stroke="{INK}" stroke-width="3" stroke-linejoin="round"/>')
    return svg_doc(w, h, "".join(b), defs)


def eye_svg() -> str:
    defs = rad("iris", [(0, BRASS_LIGHT, 1), (1, BRASS_DARK, 1)])
    b = [f'<path d="M 3 16 Q 24 -2 45 16 Q 24 34 3 16 Z" fill="{BONE}" stroke="{INK}" stroke-width="3.5" stroke-linejoin="round"/>',
         '<circle cx="24" cy="16" r="9" fill="url(#iris)"/>',
         f'<circle cx="24" cy="16" r="9" fill="none" stroke="{INK}" stroke-width="2"/>',
         f'<circle cx="24" cy="16" r="4.2" fill="{INK}"/>',
         '<circle cx="21.5" cy="13" r="1.8" fill="#FFFFFF"/>']
    return svg_doc(48, 32, "".join(b), defs)


# ---- Spectator frame and banner ---------------------------------------------------------------

VERDI = "#5FA58E"
VERDI_DARK = "#2F6B5C"


def spectator_frame_svg() -> str:
    w = h = 256
    defs = (brass_defs()
            + lin("vL", [(0, INK, 0.42), (1, INK, 0)], 0, 0, 1, 0) + lin("vR", [(0, INK, 0), (1, INK, 0.42)], 0, 0, 1, 0)
            + lin("vT", [(0, INK, 0.42), (1, INK, 0)], 0, 0, 0, 1) + lin("vB", [(0, INK, 0), (1, INK, 0.42)], 0, 0, 0, 1)
            + lin("watch", [(0, "#8FD0BA", 1), (0.5, VERDI, 1), (1, VERDI_DARK, 1)]))
    b = [f'<rect x="20" y="0" width="{w - 40}" height="82" fill="url(#vT)"/>',
         f'<rect x="20" y="{h - 82}" width="{w - 40}" height="82" fill="url(#vB)"/>',
         f'<rect x="0" y="20" width="82" height="{h - 40}" fill="url(#vL)"/>',
         f'<rect x="{w - 82}" y="20" width="82" height="{h - 40}" fill="url(#vR)"/>']
    # border: Ink outline, verdigris "watching glass" band, brass hairline inside
    b.append(f'<rect x="6" y="6" width="{w - 12}" height="{h - 12}" rx="10" fill="none" stroke="{INK}" stroke-width="12"/>')
    b.append(f'<rect x="6" y="6" width="{w - 12}" height="{h - 12}" rx="10" fill="none" stroke="url(#watch)" stroke-width="6"/>')
    b.append(f'<rect x="15" y="15" width="{w - 30}" height="{h - 30}" rx="5" fill="none" stroke="{INK}" stroke-width="3"/>')
    b.append(f'<rect x="19" y="19" width="{w - 38}" height="{h - 38}" rx="3" fill="none" stroke="{rgba(BRASS_LIGHT, 0.7)}" stroke-width="2"/>')
    # corner brackets in Bone with a brass rivet: it looks like a viewfinder, so it reads as "watching"
    for sx, sy in ((1, 1), (-1, 1), (1, -1), (-1, -1)):
        ox, oy = (0 if sx > 0 else w), (0 if sy > 0 else h)
        b.append(f'<g transform="translate({ox} {oy}) scale({sx} {sy})">'
                 f'<path d="M 26 78 L 26 36 Q 26 26 36 26 L 78 26" fill="none" stroke="{INK}" stroke-width="12" stroke-linecap="round" stroke-linejoin="round"/>'
                 f'<path d="M 26 78 L 26 36 Q 26 26 36 26 L 78 26" fill="none" stroke="{BONE}" stroke-width="6" stroke-linecap="round" stroke-linejoin="round"/>'
                 + LB.rivet(26, 26, 7) + '</g>')
    return svg_doc(w, h, "".join(b), defs)


def spectator_banner_svg() -> str:
    w, h = 560, 96
    defs = brass_defs() + lin("bannerPlate", [(0, "#1F2B2D", 1), (1, "#0F1A1D", 1)])
    b = [f'<rect x="4" y="4" width="{w - 8}" height="{h - 8}" rx="20" fill="url(#bannerPlate)" stroke="{INK}" stroke-width="6"/>',
         f'<rect x="11" y="11" width="{w - 22}" height="{h - 22}" rx="14" fill="none" stroke="url(#watch)" stroke-width="4"/>',
         f'<rect x="112" y="22" width="{w - 140}" height="{h - 44}" rx="9" fill="{rgba(INK, 0.5)}"/>',
         f'<circle cx="58" cy="{h / 2}" r="32" fill="{VELVET}" stroke="url(#brassRim)" stroke-width="6"/>',
         f'<circle cx="58" cy="{h / 2}" r="32" fill="none" stroke="{INK}" stroke-width="2"/>']
    for cx, cy in ((24, 24), (w - 24, 24), (24, h - 24), (w - 24, h - 24)):
        b.append(LB.rivet(cx, cy, 4.5))
    eye = (f'<g transform="translate({58 - 24 * 0.8:.1f} {h / 2 - 16 * 0.8:.1f}) scale(0.8)">'
           f'<path d="M 3 16 Q 24 -2 45 16 Q 24 34 3 16 Z" fill="{BONE}" stroke="{INK}" stroke-width="3.5" stroke-linejoin="round"/>'
           f'<circle cx="24" cy="16" r="9" fill="{BRASS}"/><circle cx="24" cy="16" r="4.2" fill="{INK}"/><circle cx="21.5" cy="13" r="1.8" fill="#FFFFFF"/></g>')
    b.append(eye)
    defs += lin("watch", [(0, "#8FD0BA", 1), (0.5, VERDI, 1), (1, VERDI_DARK, 1)])
    return svg_doc(w, h, "".join(b), defs)


# ---- Emotes -----------------------------------------------------------------------------------

def outlined(d: str, fill: str, sw: float = 4, extra: str = "") -> str:
    return (f'<path d="{d}" fill="{INK}" stroke="{INK}" stroke-width="{sw * 2}" stroke-linejoin="round" stroke-linecap="round" {extra}/>'
            f'<path d="{d}" fill="{fill}" {extra}/>')


def glyph_bravo() -> str:
    b = []
    # ribbon tails, then a rosette of ten petals, a lamp centre and a star
    b.append(outlined("M 52 70 L 40 106 L 52 100 L 58 110 L 66 76 Z", "#B6483C"))
    b.append(outlined("M 76 70 L 88 106 L 76 100 L 70 110 L 62 76 Z", "#8E3A32"))
    for i in range(10):
        a = math.radians(i * 36)
        cx, cy = 64 + 25 * math.cos(a), 56 + 25 * math.sin(a)
        b.append(f'<circle cx="{cx:.1f}" cy="{cy:.1f}" r="11" fill="{INK}"/>')
    for i in range(10):
        a = math.radians(i * 36)
        cx, cy = 64 + 25 * math.cos(a), 56 + 25 * math.sin(a)
        b.append(f'<circle cx="{cx:.1f}" cy="{cy:.1f}" r="8.5" fill="{BRASS_LIGHT if i % 2 == 0 else BRASS}"/>')
    b.append(f'<circle cx="64" cy="56" r="19" fill="{INK}"/><circle cx="64" cy="56" r="16" fill="{LAMP}"/>')
    b.append(f'<path d="M 64 44 L 67.5 52.5 L 76.5 53 L 69.5 58.8 L 72 67.5 L 64 62.6 L 56 67.5 L 58.5 58.8 L 51.5 53 L 60.5 52.5 Z" fill="{INK}"/>')
    return "".join(b)


def glyph_lovely_answer() -> str:
    b = [f'<g transform="rotate(-8 60 66)">',
         outlined("M 36 30 L 82 30 Q 86 30 86 34 L 86 98 Q 86 102 82 102 L 36 102 Q 32 102 32 98 L 32 34 Q 32 30 36 30 Z", BONE),
         f'<rect x="38" y="36" width="42" height="60" rx="3" fill="none" stroke="{BRASS}" stroke-width="3"/>',
         '</g>']
    # brass tick on the card
    b.append(f'<path d="M 42 70 L 56 84 L 82 48" fill="none" stroke="{INK}" stroke-width="16" stroke-linecap="round" stroke-linejoin="round"/>')
    b.append(f'<path d="M 42 70 L 56 84 L 82 48" fill="none" stroke="{BRASS}" stroke-width="9" stroke-linecap="round" stroke-linejoin="round"/>')
    # spark
    b.append(outlined("M 92 18 L 96 29 L 107 33 L 96 37 L 92 48 L 88 37 L 77 33 L 88 29 Z", LAMP, 3))
    return "".join(b)


def glyph_bell() -> str:
    from svgkit import bell_path
    p = bell_path(64, 26, 70)
    cx, cy, cr = (float(v) for v in p["clapper"].split(","))
    b = []
    for sx in (1, -1):  # ringing arcs
        for r, op in ((38, 1.0), (50, 0.7)):
            x = 64 + sx * r
            b.append(f'<path d="M {x} 54 Q {x + sx * 8} 66 {x} 78" fill="none" stroke="{INK}" stroke-width="10" stroke-linecap="round"/>')
            b.append(f'<path d="M {x} 54 Q {x + sx * 8} 66 {x} 78" fill="none" stroke="{LAMP}" stroke-width="5" stroke-linecap="round" opacity="{op}"/>')
    b.append(outlined(p["crown"], BRASS_DARK, 3))
    b.append(outlined(p["body"], BRASS_LIGHT))
    b.append(outlined(p["lip"], BRASS, 3))
    b.append(f'<path d="{p["shine"]}" fill="#FFF6D6" opacity="0.7"/>')
    b.append(f'<circle cx="{cx}" cy="{cy}" r="{cr + 3}" fill="{INK}"/><circle cx="{cx}" cy="{cy}" r="{cr}" fill="{BRASS}"/>')
    return "".join(b)


def glyph_clap() -> str:
    def hand(sign: int) -> str:
        # a mitten: palm, three finger notches, a thumb
        return (f'<g transform="translate(64 80) scale({sign} 1) rotate(-28) translate(-8 -48)">'
                + outlined("M 0 10 Q 0 0 10 0 L 20 0 Q 30 0 30 10 L 30 42 Q 30 56 16 56 Q 0 56 0 42 Z", BONE)
                + outlined("M 0 34 Q -12 32 -12 22 Q -12 14 -4 16 L 2 22 Z", BONE, 3)
                + f'<path d="M 10 4 L 10 26 M 20 4 L 20 26" stroke="{IRON_LIGHT}" stroke-width="2.5" stroke-linecap="round"/></g>')
    b = [hand(1), hand(-1)]
    for x1, y1, x2, y2 in ((64, 36, 64, 20), (46, 42, 36, 30), (82, 42, 92, 30)):
        b.append(f'<path d="M {x1} {y1} L {x2} {y2}" stroke="{INK}" stroke-width="10" stroke-linecap="round"/>')
        b.append(f'<path d="M {x1} {y1} L {x2} {y2}" stroke="{LAMP}" stroke-width="5" stroke-linecap="round"/>')
    return "".join(b)


def glyph_butterfingers() -> str:
    b = []
    for x in (36, 56, 76):  # falling motion lines
        b.append(f'<path d="M {x} 16 L {x} 32" stroke="{BONE}" stroke-width="5" stroke-linecap="round" opacity="0.8"/>')
    b.append('<g transform="rotate(-24 64 62)">')
    b.append(outlined("M 28 48 L 100 48 L 108 40 L 108 74 L 100 82 L 28 82 Z", "#D9B24A"))
    b.append(outlined("M 28 48 L 36 40 L 108 40 L 100 48 Z", "#F2D675", 3))
    b.append(f'<rect x="64" y="48" width="36" height="34" fill="{BONE}" stroke="{INK}" stroke-width="3"/>')
    b.append(f'<path d="M 70 56 L 94 56 M 70 64 L 94 64 M 70 72 L 94 72" stroke="{IRON_LIGHT}" stroke-width="2.5"/>')
    b.append('</g>')
    for cx, cy, r in ((40, 98, 6), (58, 108, 5), (86, 100, 7)):
        b.append(f'<path d="M {cx} {cy - r * 1.6} Q {cx + r} {cy} {cx} {cy + r * 0.6} Q {cx - r} {cy} {cx} {cy - r * 1.6} Z" fill="#F2D675" stroke="{INK}" stroke-width="2.5"/>')
    return "".join(b)


def glyph_yawn() -> str:
    b = [outlined("M 64 30 C 94 30 98 62 94 80 C 90 100 78 108 64 108 C 50 108 38 100 34 80 C 30 62 34 30 64 30 Z", "#3A1520", 4),
         f'<path d="M 44 88 C 48 78 80 78 84 88 C 82 100 74 104 64 104 C 54 104 46 100 44 88 Z" fill="#A4596F"/>',
         f'<path d="M 64 84 L 64 100" stroke="#7C3F52" stroke-width="3"/>',
         f'<path d="M 40 44 Q 64 34 88 44" fill="none" stroke="{BONE}" stroke-width="5" stroke-linecap="round"/>']
    # z z
    for x, y, s in ((96, 24, 12), (108, 10, 8)):
        z = f"M {x} {y} L {x + s} {y} L {x} {y + s} L {x + s} {y + s}"
        b.append(f'<path d="{z}" fill="none" stroke="{INK}" stroke-width="9" stroke-linecap="round" stroke-linejoin="round"/>')
        b.append(f'<path d="{z}" fill="none" stroke="{BONE}" stroke-width="4" stroke-linecap="round" stroke-linejoin="round"/>')
    return "".join(b)


def glyph_tomato() -> str:
    b = [outlined("M 64 38 C 92 34 106 56 100 78 C 94 100 72 108 56 104 C 34 100 22 82 28 62 C 32 46 46 40 64 38 Z", "#B5382E"),
         f'<path d="M 40 52 Q 46 46 54 46" fill="none" stroke="#E87A6A" stroke-width="5" stroke-linecap="round"/>',
         outlined("M 64 38 L 54 28 L 62 32 L 64 20 L 70 32 L 80 26 L 72 38 Z", BILE, 3)]
    # rot patches and a splat flying out
    for cx, cy, r in ((78, 70, 7), (50, 82, 5)):
        b.append(f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="#4F5A2A"/>')
    b.append(outlined("M 100 40 L 108 30 L 108 42 L 120 40 L 112 50 L 120 58 L 108 56 L 104 66 L 98 54 L 88 52 Z", "#B5382E", 3))
    for cx, cy, r in ((116, 76, 4), (104, 88, 3.5), (92, 18, 3)):
        b.append(f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="#B5382E" stroke="{INK}" stroke-width="2"/>')
    return "".join(b)


def glyph_wrong_way() -> str:
    d = "M 84 104 L 84 50 Q 84 30 64 30 Q 44 30 44 50 L 44 74"
    b = [f'<path d="{d}" fill="none" stroke="{INK}" stroke-width="24" stroke-linecap="round" stroke-linejoin="round"/>',
         f'<path d="{d}" fill="none" stroke="{BONE}" stroke-width="13" stroke-linecap="round" stroke-linejoin="round"/>',
         outlined("M 26 72 L 62 72 L 44 98 Z", BONE, 3)]
    b.append(f'<path d="M 94 26 L 112 44 M 112 26 L 94 44" stroke="{INK}" stroke-width="12" stroke-linecap="round"/>')
    b.append(f'<path d="M 94 26 L 112 44 M 112 26 L 94 44" stroke="#C8503E" stroke-width="6" stroke-linecap="round"/>')
    return "".join(b)


GLYPHS = {"bravo": glyph_bravo, "lovely_answer": glyph_lovely_answer, "bells_on_your_side": glyph_bell, "clap": glyph_clap,
          "butterfingers": glyph_butterfingers, "yawn": glyph_yawn, "rotten_tomato": glyph_tomato, "wrong_way": glyph_wrong_way}


def emote_svg(eid: str, kind: str) -> str:
    defs = (brass_defs() + rad("cheerDisc", [(0, "#4A3A5E", 1), (1, "#241D2B", 1)], cy=0.4)
            + rad("heckleDisc", [(0, "#33442E", 1), (1, "#161F16", 1)], cy=0.4)
            + lin("ironRim", [(0, "#8A8690", 1), (0.5, IRON_LIGHT, 1), (1, "#3B3A3F", 1)]))
    b = []
    if kind == "cheer":
        b.append(f'<circle cx="64" cy="64" r="53" fill="{INK}"/>')
        b.append('<circle cx="64" cy="64" r="50" fill="url(#cheerDisc)"/>')
        b.append('<circle cx="64" cy="64" r="50" fill="none" stroke="url(#brassGold)" stroke-width="5"/>')
    else:
        pts = []
        for i in range(24):  # a notched, spiky edge: heckles read apart from cheers by shape too
            a = math.radians(i * 15 - 90)
            r = 54 if i % 2 == 0 else 46
            pts.append(f"{64 + r * math.cos(a):.1f},{64 + r * math.sin(a):.1f}")
        b.append(f'<polygon points="{" ".join(pts)}" fill="{INK}" stroke="{INK}" stroke-width="5" stroke-linejoin="round"/>')
        b.append(f'<polygon points="{" ".join(pts)}" fill="url(#heckleDisc)" stroke="url(#ironRim)" stroke-width="3" stroke-linejoin="round"/>')
    b.append(f'<g transform="translate(64 64) scale(0.82) translate(-64 -62)">{GLYPHS[eid]()}</g>')
    return svg_doc(128, 128, "".join(b), defs)


def emote_ring_svg() -> str:
    b = [f'<circle cx="64" cy="64" r="60" fill="none" stroke="{INK}" stroke-width="10"/>',
         '<circle cx="64" cy="64" r="60" fill="none" stroke="#FFFFFF" stroke-width="6"/>']
    return svg_doc(128, 128, "".join(b))


# ---- Sounds -----------------------------------------------------------------------------------

def fin(buf: np.ndarray, peak_db: float = -3.0, fade: float = 0.012) -> np.ndarray:
    buf = buf / np.max(np.abs(buf)) * 10 ** (peak_db / 20)
    n = int(fade * SR)
    buf[-n:] *= np.linspace(1, 0, n)
    return buf


def put(buf: np.ndarray, sig: np.ndarray, at: float, gain: float = 1.0) -> None:
    i = int(at * SR)
    n = min(len(sig), len(buf) - i)
    buf[i:i + n] += sig[:n] * gain


def band_noise(rng: np.random.Generator, n: int, lo: float, hi: float) -> np.ndarray:
    x = rng.standard_normal(n)
    spec = np.fft.rfft(x)
    f = np.fft.rfftfreq(n, 1 / SR)
    spec[(f < lo) | (f > hi)] = 0
    y = np.fft.irfft(spec, n)
    return y / np.max(np.abs(y))


def horn(freq: float, dur: float) -> np.ndarray:
    t = np.arange(int(SR * dur)) / SR
    sig = sum(np.sin(2 * np.pi * freq * k * t + 0.3 * k) / k ** 1.1 for k in range(1, 9))
    return sig * np.minimum(t / 0.012, 1) * np.exp(-t * 7)


def sound_bravo() -> np.ndarray:
    buf = np.zeros(int(SR * 0.28))
    put(buf, horn(392.0, 0.12), 0.0, 0.8)   # G4, then C5: a tiny brass fanfare
    put(buf, horn(523.25, 0.2), 0.085, 1.0)
    return fin(buf)


def sound_lovely_answer() -> np.ndarray:
    buf = np.zeros(int(SR * 0.28))
    for i, f in enumerate((1318.5, 1661.2, 1975.5)):  # E6, G#6, B6 plucks
        t = np.arange(int(SR * 0.16)) / SR
        sig = (np.sin(2 * np.pi * f * t) + 0.35 * np.sin(2 * np.pi * f * 2.01 * t)) * np.exp(-t * 26) * np.minimum(t / 0.002, 1)
        put(buf, sig, i * 0.065, 0.8 + 0.1 * i)
    return fin(buf)


def sound_bells() -> np.ndarray:
    def tube(freq: float, dur: float) -> np.ndarray:
        t = np.arange(int(SR * dur)) / SR
        parts = [(1.0, 1.0), (2.76, 0.5), (5.4, 0.25), (8.9, 0.12)]
        return sum(a * np.sin(2 * np.pi * freq * r * t) * np.exp(-t * (9 + 5 * r)) for r, a in parts) * np.minimum(t / 0.002, 1)
    buf = np.zeros(int(SR * 0.29))
    put(buf, tube(440.0, 0.29), 0.0, 0.9)    # ding (A4) ... dong (E4)
    put(buf, tube(329.6, 0.19), 0.1, 1.0)
    return fin(buf)


def sound_clap() -> np.ndarray:
    rng = np.random.default_rng(11)
    buf = np.zeros(int(SR * 0.24))
    for at, g in ((0.0, 1.0), (0.07, 0.8), (0.135, 0.55)):
        n = int(SR * 0.07)
        t = np.arange(n) / SR
        put(buf, band_noise(rng, n, 900, 5200) * np.exp(-t * 85) * np.minimum(t / 0.0008, 1), at, g)
    return fin(buf)


def sound_butterfingers() -> np.ndarray:
    n = int(SR * 0.29)
    t = np.arange(n) / SR
    glide = np.minimum(t / 0.2, 1.0)
    f = 1100 * (240 / 1100) ** glide
    phase = 2 * np.pi * np.cumsum(f) / SR + 0.6 * np.sin(2 * np.pi * 22 * t)
    sig = np.sin(phase) * np.where(t < 0.2, 1.0, 0.0) * np.minimum(t / 0.01, 1) * np.exp(-t * 4)
    buf = sig * 0.8
    tt = np.arange(int(SR * 0.08)) / SR
    put(buf, np.sin(2 * np.pi * 90 * tt) * np.exp(-tt * 45), 0.2, 1.1)  # the dull drop
    return fin(buf)


def sound_yawn() -> np.ndarray:
    dur = 0.29
    n = int(SR * dur)
    t = np.arange(n) / SR
    f0 = 250 * (140 / 250) ** (t / dur)
    phase = 2 * np.pi * np.cumsum(f0) / SR
    sig = np.zeros(n)
    for k in range(1, 30):
        fk = f0 * k
        w = np.exp(-((fk - 720) / 160) ** 2) + 0.6 * np.exp(-((fk - 1150) / 220) ** 2) + 0.12 * np.exp(-((fk - 2400) / 500) ** 2)
        sig += w * np.sin(k * phase) / k ** 0.3
    env = np.sin(np.pi * np.clip(t / dur, 0, 1)) ** 1.4
    return fin(sig * env)


def sound_tomato() -> np.ndarray:
    rng = np.random.default_rng(5)
    n = int(SR * 0.24)
    t = np.arange(n) / SR
    wet = band_noise(rng, n, 150, 1100) * np.exp(-t * 24)
    thud = np.sin(2 * np.pi * np.cumsum(220 * (60 / 220) ** np.minimum(t / 0.12, 1)) / SR) * np.exp(-t * 20)
    buf = wet * 0.8 + thud
    m = int(SR * 0.05)
    tt = np.arange(m) / SR
    put(buf, band_noise(rng, m, 300, 1800) * np.exp(-tt * 70), 0.12, 0.6)  # the drip
    return fin(buf)


def sound_wrong_way() -> np.ndarray:
    def buzz(freq: float, dur: float) -> np.ndarray:
        t = np.arange(int(SR * dur)) / SR
        sig = sum(np.sin(2 * np.pi * freq * k * t) / k for k in range(1, 16, 2))
        return sig * np.minimum(t / 0.004, 1) * np.where(t > dur - 0.012, np.linspace(1, 0, len(t)) * 0 + 0.5, 1.0)
    buf = np.zeros(int(SR * 0.27))
    put(buf, buzz(233.1, 0.11), 0.0, 0.9)    # bu-
    put(buf, buzz(164.8, 0.14), 0.125, 1.0)  # -bzzt, a falling pair
    return fin(buf)


SOUNDS = {"bravo": sound_bravo, "lovely_answer": sound_lovely_answer, "bells_on_your_side": sound_bells, "clap": sound_clap,
          "butterfingers": sound_butterfingers, "yawn": sound_yawn, "rotten_tomato": sound_tomato, "wrong_way": sound_wrong_way}


# ---- Preview ----------------------------------------------------------------------------------

def compose_preview() -> None:
    from PIL import Image, ImageDraw, ImageFont
    bg = Image.open(ROOT / "assets/ui/lobby/lobby_background.png").convert("RGBA")
    dark = Image.new("RGBA", bg.size, (14, 20, 32, 170))
    bg.alpha_composite(dark)
    cin = str(ROOT / "assets/fonts/cinzel/Cinzel-Variable.ttf")
    atk = str(ROOT / "assets/fonts/atkinson_hyperlegible/AtkinsonHyperlegible-Bold.ttf")
    atk_r = str(ROOT / "assets/fonts/atkinson_hyperlegible/AtkinsonHyperlegible-Regular.ttf")

    def font(path: str, size: int, weight: int | None = None) -> ImageFont.FreeTypeFont:
        fnt = ImageFont.truetype(path, size)
        if weight is not None:
            fnt.set_variation_by_axes([weight])
        return fnt

    def half(img: Image.Image, k: float = 0.5) -> Image.Image:
        return img.resize((max(1, int(img.width * k)), max(1, int(img.height * k))), Image.LANCZOS)

    def nine(dst: Image.Image, src: Image.Image, x: int, y: int, w: int, h: int, mx: int, my: int, k: float = 0.5) -> None:
        """Nine-patch src (2x) onto dst at screen size w x h, margins mx, my in src pixels, drawn at scale k."""
        sw, sh = src.size
        xs = [0, mx, sw - mx, sw]
        ys = [0, my, sh - my, sh]
        dx = [x, x + int(mx * k), x + w - int(mx * k), x + w]
        dy = [y, y + int(my * k), y + h - int(my * k), y + h]
        for i in range(3):
            for j in range(3):
                tw, th = dx[i + 1] - dx[i], dy[j + 1] - dy[j]
                if tw > 0 and th > 0:
                    dst.alpha_composite(src.crop((xs[i], ys[j], xs[i + 1], ys[j + 1])).resize((tw, th), Image.LANCZOS), (dx[i], dy[j]))

    d = ImageDraw.Draw(bg)
    # party progress strip: four players, one of each state
    strip = Image.open(OUT / "strip_frame.png").convert("RGBA")
    nine(bg, strip, 0, 0, 1920, 56, 64, 112)
    pips = {s: half(Image.open(OUT / f"pip_{s}.png").convert("RGBA")) for s in ("done", "current", "upcoming")}
    chips = [(1, "Stan", "kitchen_witch", 3, "Walking"), (2, "Mira", "lamplighter", 5, "Arrived"),
             (3, "Odo", "stoker", 1, "Paused"), (4, "Wren", "notary_of_the_deep", 5, "Watching Odo")]
    for n, (slot, name, cls, cur, state) in enumerate(chips):
        x = 12 + n * 320
        chip = half(Image.open(OUT / f"chip_frame_{slot}.png").convert("RGBA"))
        icon = Image.open(ROOT / f"assets/ui/lobby/portrait_{cls}.png").convert("RGBA").resize((34, 34), Image.LANCZOS)
        bg.alpha_composite(icon, (x + CHIP_ICON[0] // 2, 0 + CHIP_ICON[1] // 2 - 1))
        bg.alpha_composite(chip, (x, 0))
        d = ImageDraw.Draw(bg)
        d.text((x + CHIP_NAME[0] // 2 + 2, 7), name, font=font(atk, 17), fill=BONE)
        for i in range(5):
            st = "done" if i + 1 < cur or state == "Arrived" else "current" if i + 1 == cur else "upcoming"
            bg.alpha_composite(pips[st], (x + CHIP_PIPS[0] // 2 + i * 19, 32))
        d.text((x + CHIP_STATE[0] // 2 + 4, 33), state, font=font(atk_r, 14), fill=BRASS_LIGHT)
        if state == "Walking":
            bg.alpha_composite(half(Image.open(OUT / "watch_eye.png").convert("RGBA")), (x + CHIP_EYE[0] // 2, CHIP_EYE[1] // 2))
            d.text((x + CHIP_EYE[0] // 2 + 26, 8), "2", font=font(atk, 13), fill=BONE)
    d.text((12, 66), "PARTY PROGRESS STRIP", font=font(cin, 22, 700), fill=BRASS_LIGHT)
    bg.alpha_composite(half(Image.open(OUT / "chip_badge_2.png").convert("RGBA"), 0.5), (330, 64))
    d.text((384, 70), "collapsed chip while an intent is near", font=font(atk_r, 16), fill=TEXT_DIM)
    bg.alpha_composite(half(Image.open(OUT / "finished_flourish.png").convert("RGBA"), 0.5), (700, 54))
    d.text((836, 78), "finished flourish: pops over a chip when its road is done", font=font(atk_r, 16), fill=TEXT_DIM)

    # spectator view
    vx, vy, vw, vh = 40, 130, 1000, 560
    arena = Image.open(ROOT / "assets/ui/lobby/lobby_background.png").convert("RGBA").crop((300, 300, 300 + vw, 300 + vh))
    bg.alpha_composite(arena, (vx, vy))
    sf = Image.open(OUT / "spectator_frame.png").convert("RGBA")
    nine(bg, sf, vx, vy, vw, vh, 96, 96)
    ban = half(Image.open(OUT / "spectator_banner.png").convert("RGBA"))
    bg.alpha_composite(ban, (vx + vw // 2 - 140, vy + 18))
    d = ImageDraw.Draw(bg)
    d.text((vx + vw // 2 - 140 + 56, vy + 18 + 24), "Watching Odo", font=font(atk, 24), fill=BONE)
    d.text((vx, vy + vh + 8), "SPECTATOR FRAME  (border only: the centre stays clear)", font=font(cin, 22, 700), fill=BRASS_LIGHT)
    tint = ["#FBFFCE", "#BAE810", "#A4E0F5"]
    ring = half(Image.open(OUT / "emote_ring.png").convert("RGBA"), 0.5)
    for i, eid in enumerate(("clap", "wrong_way", "bravo")):
        ic = half(Image.open(OUT / f"emote_{eid}.png").convert("RGBA"), 0.5)
        ex, ey = vx + vw - 90, vy + 40 + i * 72
        bg.alpha_composite(ic, (ex, ey))
        bg.alpha_composite(tint_ring(ring, tint[i]), (ex, ey))

    # intro card
    card = half(Image.open(OUT / "intro_card_kitchen_witch.png").convert("RGBA"), 0.5).resize((800, 450), Image.LANCZOS)
    bg.alpha_composite(card, (1080, 130))
    d = ImageDraw.Draw(bg)
    d.text((1080, 590), "ROAD INTRO CARD  (10 classes)", font=font(cin, 22, 700), fill=BRASS_LIGHT)

    # emotes
    d.text((40, 752), "EMOTES  (cheers: round, warm  ·  heckles: spiked, green)", font=font(cin, 22, 700), fill=BRASS_LIGHT)
    for i, (eid, label, kind) in enumerate(EMOTES):
        ic = Image.open(OUT / f"emote_{eid}.png").convert("RGBA")
        ic = ic.resize((96, 96), Image.LANCZOS)
        x = 40 + i * 150
        bg.alpha_composite(ic, (x + 10, 786))
        d.text((x + 58, 894), label, font=font(atk_r, 16), fill=BONE, anchor="mm")
    # pop frames
    d.text((40, 928), "POP  0.4 s: scale 0.4 > 1.25 > 0.94 > 1.0", font=font(cin, 20, 700), fill=BRASS_LIGHT)
    base = Image.open(OUT / "emote_clap.png").convert("RGBA")
    for i, tt in enumerate((0.0, 0.08, 0.16, 0.24, 0.32, 0.4)):
        s = pop_scale(tt)
        sz = max(8, int(64 * s))
        fr = base.resize((sz, sz), Image.LANCZOS)
        cx = 80 + i * 110
        bg.alpha_composite(fr, (cx - sz // 2, 1004 - sz // 2))
        d.text((cx, 1050), f"{tt:.2f}s", font=font(atk_r, 14), fill=TEXT_DIM, anchor="mm")
    bg.convert("RGB").save(ROOT / "docs/art/mockups/class_trials.png", optimize=True)


def tint_ring(ring, hex_: str):
    from PIL import Image
    r, g, b = (int(hex_[i:i + 2], 16) for i in (1, 3, 5))
    px = ring.copy()
    data = px.load()
    for y in range(px.height):
        for x in range(px.width):
            pr, pg, pb, pa = data[x, y]
            data[x, y] = (pr * r // 255, pg * g // 255, pb * b // 255, pa)
    return px


def pop_scale(t: float) -> float:
    """The emote pop (AssetLookup.emote_pop_scale): 0.4 > 1.25 at 0.16 s > 0.94 at 0.28 s > 1.0 at 0.4 s."""
    keys = [(0.0, 0.4), (0.16, 1.25), (0.28, 0.94), (0.4, 1.0)]
    if t >= POP_SECONDS:
        return 1.0
    for (t0, s0), (t1, s1) in zip(keys, keys[1:]):
        if t <= t1:
            u = (t - t0) / (t1 - t0)
            u = u * u * (3 - 2 * u)
            return s0 + (s1 - s0) * u
    return 1.0


def write_wav(path: Path, buf: np.ndarray) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(path), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(SR)
        f.writeframes((buf * 32767).astype("<i2").tobytes())


def main() -> None:
    TMP.mkdir(parents=True, exist_ok=True)
    OUT.mkdir(parents=True, exist_ok=True)
    scripts = {cls: read_script(slug) for cls, slug in CLASS_FILES.items()}
    for cls, info in scripts.items():
        job(f"card_{cls}", intro_card_svg(cls, info), CARD_W, CARD_H, OUT / f"intro_card_{cls}.png")
    for st in ("done", "current", "upcoming"):
        job(f"pip_{st}", pip_svg(st), 32, 32, OUT / f"pip_{st}.png")
    job("strip", strip_frame_svg(), 256, 112, OUT / "strip_frame.png")
    for p in range(1, 7):
        job(f"chip_{p}", chip_svg_full(p), CHIP_W, CHIP_H, OUT / f"chip_frame_{p}.png")
        job(f"badge_{p}", badge_svg(p), 96, 96, OUT / f"chip_badge_{p}.png")
    job("flourish", flourish_svg(), 256, 128, OUT / "finished_flourish.png")
    job("eye", eye_svg(), 48, 32, OUT / "watch_eye.png")
    job("spectator_frame", spectator_frame_svg(), 256, 256, OUT / "spectator_frame.png")
    job("spectator_banner", spectator_banner_svg(), 560, 96, OUT / "spectator_banner.png")
    job("emote_ring", emote_ring_svg(), 128, 128, OUT / "emote_ring.png")
    for eid, _label, kind in EMOTES:
        job(f"emote_{eid}", emote_svg(eid, kind), 128, 128, OUT / f"emote_{eid}.png")
    jobs = TMP / "jobs.json"
    jobs.write_text(json.dumps(JOBS))
    renderer = os.environ.get("BB_RENDERER", str(ROOT / "tools/art/render_batch.js"))
    subprocess.run(["node", renderer, str(jobs)], check=True, cwd=ROOT)
    for eid, buf in ((e, SOUNDS[e]()) for e, _l, _k in EMOTES):
        write_wav(SFX_OUT / f"emote_{eid}.wav", buf)
    compose_preview()
    print("road at dusk assets written")


if __name__ == "__main__":
    main()
