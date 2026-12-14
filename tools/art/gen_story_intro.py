"""Night 1 story intro: the three panels the intro adds to gen_story.py's five.

Run: python3 tools/art/gen_story_intro.py && node tools/art/render_batch.js /tmp/bb_story_intro/jobs.json
     python3 tools/art/gen_story_intro.py --finish   (quantises the PNGs; run after rendering)
     python3 tools/art/gen_story_intro.py --sheet     (contact sheet of the whole intro, after --finish)

The intro (data/campaign/night1_intro.tres) is eight panels, about 60 s:
panel_01, panel_02, intro_leviathan, panel_03, panel_04, intro_choir, intro_precentor, panel_05.
This script paints the three new ones as assets/story/night1/intro_<name>.png, 1920 x 1080, with
gen_story.py's Scene (same palette, paint filter, vignette and sprite-matched figures) and no text.
The sheet is docs/art/mockups/night1_intro.png: every panel in order with its narration, time and
camera move under it, read from the intro data.
"""
from __future__ import annotations

import json
import math
import re
import sys
from pathlib import Path

import gen_sprites as G
import gen_story as S0
from gen_story import (BONE, BRASS, BRONZE, CANAL, CANAL2, H, INK, LAMP, LAMP_SOFT, NIGHT0, NIGHT1, NIGHT2,
                       STONE, STONE_D, STONE_L, W, WOOD_D, Scene)
from svgkit import ROOT, f

TMP = Path("/tmp/bb_story_intro")
OUT = "assets/story/night1/intro_%s.png"
SHEET = "docs/art/mockups/night1_intro.png"
DATA = "data/campaign/night1_intro.tres"
WRONG = "#7FD1C0"      # the Choir's wrong-tuned ring: the same sickly teal as the Tallow Reach's wrong Bell
CHOIR_GREY = "#8A8796"


# ------------------------------------------------------------------ pieces

def tower(x: float, base: float, w: float, h: float, c: str) -> str:
    """The Constant's tower: a tall square tower with a belfry arch and a pointed cap."""
    top = base - h
    return (f'<path d="M {f(x - w / 2)} {f(base)} L {f(x - w / 2)} {f(top)} L {f(x + w / 2)} {f(top)} L {f(x + w / 2)} {f(base)} Z" fill="{c}"/>'
            f'<path d="M {f(x - w * 0.62)} {f(top)} L {f(x)} {f(top - w * 1.3)} L {f(x + w * 0.62)} {f(top)} Z" fill="{c}"/>'
            f'<path d="M {f(x - w * 0.28)} {f(top + w * 0.9)} L {f(x - w * 0.28)} {f(top + w * 0.35)} Q {f(x)} {f(top + w * 0.1)} {f(x + w * 0.28)} {f(top + w * 0.35)} '
            f'L {f(x + w * 0.28)} {f(top + w * 0.9)} Z" fill="{LAMP}" opacity="0.75"/>'
            f'<path d="M {f(x - w / 2)} {f(base)} L {f(x - w / 2)} {f(top)} L {f(x)} {f(top - w * 1.3)}" fill="none" stroke="{LAMP_SOFT}" stroke-width="{f(max(2, w * 0.03))}" opacity="0.3"/>'
            f'<path d="M {f(x - w * 0.14)} {f(top + w * 0.78)} Q {f(x - w * 0.14)} {f(top + w * 0.45)} {f(x)} {f(top + w * 0.42)} Q {f(x + w * 0.14)} {f(top + w * 0.45)} '
            f'{f(x + w * 0.14)} {f(top + w * 0.78)} Z" fill="{BRONZE}"/>')


def toll_rings(S: Scene, cx: float, cy: float, r0: float, n: int, c: str = BRONZE, op: float = 0.5, wobble: float = 0.0,
               ry_k: float = 1.0, dash: str = "") -> str:
    """Rings of sound. The Constant's are clean circles; the Choir's wobble and break (wobble > 0, dashed)."""
    out = []
    dash_attr = f' stroke-dasharray="{dash}"' if dash else ""
    for k in range(n):
        r = r0 * (1 + k * 0.55)
        if wobble:
            pts = []
            for i in range(73):
                a = i * 2 * math.pi / 72
                rr = r * (1 + wobble * math.sin(a * 5 + k * 1.7) + wobble * 0.5 * math.sin(a * 11 + k))
                pts.append(f"{f(cx + rr * math.cos(a))},{f(cy + rr * ry_k * math.sin(a))}")
            out.append(f'<polyline points="{" ".join(pts)}" fill="none" stroke="{c}" stroke-width="{f(5 - k * 0.8)}" '
                       f'opacity="{f(op * (1 - k / (n + 1)))}"{dash_attr}/>')
        else:
            out.append(f'<ellipse cx="{f(cx)}" cy="{f(cy)}" rx="{f(r)}" ry="{f(r * ry_k)}" fill="none" stroke="{c}" '
                       f'stroke-width="{f(6 - k)}" opacity="{f(op * (1 - k / (n + 1)))}"/>')
    return "".join(out)


def precentor(P: G.Paint, q: dict) -> str:
    """The hooded Precentor, seen from behind and below: a tall grey-robed figure, baton raised. No face shows."""
    robe, hood, trim = "#3A3646", "#2C2838", "#8A8796"
    out = [G.shape(P, "M -30 -190 Q 0 -206 30 -190 L 62 -4 Q 0 10 -62 -4 Z", robe)]
    out.append(f'<path d="M -46 -60 Q 0 -50 46 -60 M -52 -24 Q 0 -14 52 -24" stroke="{trim}" stroke-width="3" fill="none" opacity="0.6"/>')
    # left arm down holding the robe; right arm raised high with the baton
    out.append(G.shape(P, "M -26 -176 L -46 -100 L -34 -96 L -16 -160 Z", robe, 2.5))
    out.append(G.shape(P, "M 22 -180 L 70 -250 L 82 -240 L 34 -166 Z", robe, 2.5))
    out.append(G.circ(P, 78, -250, 8, "#8C9A90", 2))
    out.append(f'<path d="M 80 -254 L 128 -322" stroke="{BONE}" stroke-width="4" stroke-linecap="round"/>')
    # hood, peaked, seen from behind
    out.append(G.shape(P, "M -32 -186 Q -36 -236 0 -262 Q 36 -236 32 -186 Q 0 -176 -32 -186 Z", hood))
    out.append(f'<path d="M -4 -258 Q 2 -228 0 -188" stroke="#1A1824" stroke-width="3" fill="none"/>')
    return "".join(out)


# ------------------------------------------------------------------ panels

def intro_leviathan(S: Scene) -> str:
    """A cutaway of Lockhaven: the Constant's tower above, its toll rings sinking into the ground; the canals
    run down as glowing veins into the Leviathan of the Locks, asleep under the city, one vast eye closed."""
    b = [S.sky([(0, "#070C16", 1), (0.3, NIGHT1, 1), (0.42, NIGHT2, 1)])]
    b.append(S.stars(90, 250, 0.6))
    b.append(S.moon(300, 130, 40))
    ground = 430
    b.append(S.skyline(ground, 60, 170, "#101A2C", 0.16, wmin=40, wmax=90))
    b.append(tower(960, ground, 120, 330, "#070B12"))
    b.append(S.glow(960, 150, 220, BRONZE, 0.35))
    # the earth under the city: layered stone and silt, darker with depth
    b.append(f'<rect x="0" y="{ground}" width="{W}" height="{H - ground}" fill="{S.lin([(0, "#1C2330", 1), (0.35, "#0E141C", 1), (1, "#03060A", 1)])}"/>')
    for y in range(ground + 40, H, 46):
        pts = " ".join(f"{x},{f(y + 10 * math.sin(x / 170 + y))}" for x in range(-20, W + 40, 60))
        b.append(f'<polyline points="{pts}" fill="none" stroke="#2A3240" stroke-width="3" opacity="{f(0.5 - (y - ground) / 1400)}"/>')
    # the canals: a band at street level, then veins branching down into the deep
    b.append(f'<rect x="0" y="{ground}" width="{W}" height="26" fill="{CANAL2}"/>')
    veins = [(220, ground + 26, 300, 760), (620, ground + 26, 640, 750), (960, ground + 26, 1000, 840), (1320, ground + 26, 1300, 830),
             (1700, ground + 26, 1640, 880)]
    for x0, y0, x1, y1 in veins:
        sw = S.r.choice((-1, 1)) * S.r.uniform(120, 200)
        d = f"M {x0} {y0} C {f(x0 + sw)} {f(y0 + 120)} {f(x1 - sw)} {f(y1 - 180)} {x1} {y1}"
        b.append(f'<path d="{d}" stroke="{CANAL}" stroke-width="30" fill="none" stroke-linecap="round" opacity="0.9"/>'
                 f'<path d="{d}" stroke="#3F9C8A" stroke-width="10" fill="none" stroke-linecap="round" opacity="0.8"/>'
                 f'<path d="{d}" stroke="#A8E6D8" stroke-width="3" fill="none" stroke-linecap="round" opacity="0.5"/>')
        for k in range(3):  # small branches
            t = 0.3 + k * 0.2
            bx, by = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
            sx = S.r.choice((-1, 1))
            b.append(f'<path d="M {f(bx)} {f(by)} q {f(sx * 40)} 30 {f(sx * 90)} 40" stroke="#3F9C8A" stroke-width="5" fill="none" opacity="0.5"/>')
    # the Leviathan: a vast head on the left, the body coiling away to the right under the whole city
    coil = "M 700 1080 C 760 900 1000 820 1260 830 C 1560 840 1760 900 1820 1000 C 1860 1060 1940 1080 1960 1080 Z"
    b.append(f'<path d="{coil}" fill="{S.lin([(0, "#1A3236", 1), (1, "#040A0C", 1)])}"/>')
    for i in range(9):  # dorsal spines along the coil
        x = 820 + i * 110
        y = 880 - 50 * math.sin(i / 8 * math.pi) + (i * 6)
        tip = y - 46 - (i % 3) * 14
        b.append(f'<path d="M {f(x - 30)} {f(y + 30)} Q {f(x - 8)} {f(y)} {f(x + 18)} {f(tip)} Q {f(x + 14)} {f(y + 4)} {f(x + 34)} {f(y + 30)} Z" '
                 f'fill="#0B1A1E" stroke="#2E5A5C" stroke-width="3"/>')
    head = ("M -60 1080 L -60 860 C 40 760 260 700 480 720 C 640 735 760 790 840 860 C 880 900 880 960 840 1000 "
            "C 760 1060 600 1080 520 1080 Z")
    b.append(f'<path d="{head}" fill="{S.lin([(0, "#24464A", 1), (0.6, "#102428", 1), (1, "#040A0C", 1)], 0, 0, 1, 1)}"/>')
    b.append(f'<path d="M -60 860 C 40 760 260 700 480 720 C 640 735 760 790 840 860" fill="none" stroke="#5FA8A0" stroke-width="5" opacity="0.6"/>')
    # brow ridge, the long closed mouth, whisker barbels
    b.append(f'<path d="M 300 760 Q 460 712 640 770" stroke="#0A1A1C" stroke-width="16" fill="none" stroke-linecap="round"/>')
    b.append(f'<path d="M 860 960 C 700 990 420 1000 120 980" stroke="#071214" stroke-width="7" fill="none"/>')
    for k, (x0, y0) in enumerate(((820, 975), (760, 990))):
        b.append(G.tentacle(S.P, [((x0, y0), (x0 + 60, y0 + 40), (x0 + 30, y0 + 90), (x0 + 90 + k * 30, y0 + 110))], 12, 3, "#1E3A3E", False))
    for i in range(40):  # scales on the head
        x = 40 + (i % 10) * 70 + S.r.uniform(-10, 10)
        y = 860 + (i // 10) * 50 + S.r.uniform(-8, 8)
        b.append(f'<path d="M {f(x - 16)} {f(y)} q 16 20 32 0" stroke="#2E5A5C" stroke-width="3" fill="none" opacity="0.55"/>')
    for k in range(4):  # gill slits behind the head
        x = 690 + k * 28
        b.append(f'<path d="M {x} 880 q -20 50 0 100" stroke="#081416" stroke-width="7" fill="none" opacity="0.85"/>')
    # the closed eye: a long lid crease, a faint glow leaking from under it
    b.append(S.glow(470, 820, 220, "#3F9C8A", 0.45))
    b.append(f'<path d="M 340 820 Q 470 752 600 820 Q 470 862 340 820 Z" fill="#0A1A1C" stroke="#5FA8A0" stroke-width="5"/>'
             f'<path d="M 352 824 Q 470 852 588 824" stroke="#A8E6D8" stroke-width="3" fill="none" opacity="0.8"/>')
    for x in range(370, 580, 30):  # lid ridges
        b.append(f'<path d="M {x} {f(830 + 12 * math.sin((x - 340) / 82))} l -6 18" stroke="#0A1A1C" stroke-width="5"/>')
    # the veins end in the sleeper: soft glows where they touch it
    for x0, y0, x1, y1 in veins:
        b.append(S.glow(x1, y1, 70, "#3F9C8A", 0.4))
    # the toll: clean bronze rings from the tower, sinking down through the ground and settling over the sleeper
    b.append(toll_rings(S, 960, 150, 90, 3, BRONZE, 0.55))
    for k, y in enumerate((540, 640, 730)):
        b.append(f'<ellipse cx="960" cy="{y}" rx="{620 + k * 160}" ry="{30 + k * 8}" fill="none" stroke="{BRONZE}" stroke-width="{5 - k}" '
                 f'opacity="{f(0.5 - k * 0.1)}"/>')
    b.append(f'<g filter="url(#fog)"><ellipse cx="960" cy="{ground + 10}" rx="1100" ry="40" fill="#8AA0A8" opacity="0.18"/></g>')
    return S.render("".join(b), "#020508", 0.75)


def intro_choir(S: Scene) -> str:
    """A small parish belfry on a rooftop at night. Grey Choir singers haul its bell off true; its ring wobbles in
    sickly teal, while far off the Constant's tower sends out clean bronze rings."""
    b = [S.sky([(0, "#06090F", 1), (0.55, NIGHT1, 1), (1, NIGHT2, 1)])]
    b.append(S.stars(120, 520))
    b.append(S.moon(1640, 170, 54))
    # far city and the Constant, steady
    b.append(S.skyline(640, 80, 200, "#101A2C", 0.12, wmin=40, wmax=90))
    b.append(tower(1520, 640, 70, 260, "#070B12"))
    b.append(toll_rings(S, 1520, 340, 40, 3, BRONZE, 0.55))
    b.append(S.water(640, 760, CANAL2, NIGHT0))
    b.append(S.ripples_band(650, 750, 20))
    # near rooftops
    b.append(f'<path d="M -20 1080 L -20 760 L 300 700 L 620 760 L 620 1080 Z" fill="#0A0F18"/>'
             f'<path d="M 1100 1080 L 1100 800 L 1500 730 L 1940 800 L 1940 1080 Z" fill="#0A0F18"/>')
    # the belfry: four posts, a little pointed roof, on a flat roof deck
    deck = 860
    b.append(f'<rect x="360" y="{deck}" width="900" height="{H - deck}" fill="{S.lin([(0, STONE_D, 1), (1, "#0A0C10", 1)])}"/>'
             f'<rect x="360" y="{deck - 8}" width="900" height="12" fill="{STONE_L}"/>')
    b.append(f'<path d="M 560 {deck} L 560 380 M 1060 {deck} L 1060 380" stroke="{WOOD_D}" stroke-width="34"/>'
             f'<path d="M 520 380 L 810 220 L 1100 380 Z" fill="#1A1410" stroke="{WOOD_D}" stroke-width="10"/>'
             f'<rect x="540" y="372" width="540" height="26" fill="{WOOD_D}"/>')
    # the bell swung hard over on its yoke, ringing wrong
    b.append(S.glow(820, 560, 260, WRONG, 0.35))
    b.append(f'<g transform="rotate(-28 810 400)">{S.big_bell(810, 400, 300)}</g>')
    b.append(toll_rings(S, 860, 560, 150, 4, WRONG, 0.6, wobble=0.07, dash="26 14"))
    # ropes down to the singers
    b.append(f'<path d="M 700 560 Q 640 700 600 800 M 760 600 Q 820 720 900 790" stroke="#8A7A5A" stroke-width="6" fill="none"/>')
    # the Choir: singers from the fight sprites, hauling and singing
    for x, s, fl, frame in ((560, 1.5, False, 3), (920, 1.55, True, 2), (1180, 1.25, True, 1), (420, 1.2, False, 0)):
        q = G.pose("attack", frame) if frame >= 2 else G.pose("idle", frame)
        b.append(S.char(G.choir_singer, x, deck + 6, s, q, fl))
    # a tuning fork lying on the deck, glinting
    b.append(f'<path d="M 1010 {deck + 70} l 80 -18 M 1010 {deck + 84} l 80 -18 M 1090 {deck + 52} l 40 -8" stroke="{BRASS}" stroke-width="6" stroke-linecap="round"/>')
    b.append(S.lamp_post(1300, deck, 200, True, 1.2))
    return S.render("".join(b), "#03060C", 0.75)


def intro_precentor(S: Scene) -> str:
    """Glimpsed, not named: on a cathedral ledge against a huge moon, a hooded figure raises a conductor's baton
    over a street full of upturned Choir faces. The figure is seen from behind; no face shows."""
    b = [S.sky([(0, "#05070D", 1), (0.6, "#121C2E", 1), (1, "#1C2638", 1)])]
    b.append(S.stars(100, 380, 0.5))
    b.append(S.moon(1180, 330, 250))
    # cathedral pinnacles either side
    for x, h in ((260, 760), (420, 620), (1660, 700), (1820, 820)):
        b.append(f'<path d="M {x - 40} 1080 L {x - 40} {1080 - h} L {x} {1080 - h - 120} L {x + 40} {1080 - h} L {x + 40} 1080 Z" fill="#06090F"/>')
    # the ledge the figure stands on
    ledge = 700
    b.append(f'<path d="M 760 {ledge} L 1560 {ledge} L 1600 {ledge + 40} L 720 {ledge + 40} Z" fill="#0B0E16" stroke="#2A3448" stroke-width="5"/>'
             f'<rect x="760" y="{ledge + 40}" width="800" height="{H - ledge}" fill="#070A10"/>')
    for x in range(800, 1540, 70):
        b.append(f'<path d="M {x} {ledge + 40} q 10 26 0 52 l 30 0 q -10 -26 0 -52 Z" fill="#11151E"/>')
    # the Precentor, silhouetted with a thin rim against the moon, baton up
    b.append(S.silhouette(precentor, 1180, ledge, 1.6, G.pose("idle", 0)))
    # the baton's arc of wrong sound
    b.append(toll_rings(S, 1390, 200, 60, 3, WRONG, 0.5, wobble=0.09, dash="18 12"))
    # below: the street, upturned eyeless Choir heads in rows, a canal glint
    b.append(f'<rect x="0" y="880" width="{W}" height="200" fill="#04070C"/>')
    b.append(f'<path d="M 0 1040 L {W} 1040" stroke="{CANAL2}" stroke-width="10" opacity="0.6"/>')
    for row, (y, s, n) in enumerate(((930, 0.6, 14), (990, 0.75, 11), (1060, 0.95, 8))):
        for i in range(n):
            x = 80 + i * (1760 / max(1, n - 1)) + S.r.uniform(-20, 20)
            if 700 < x < 1640 and row == 0:
                continue
            b.append(S.char(G.choir_singer, x, y + 120 * s, s, G.pose("attack", 3), i % 2 == 0, ' opacity="0.85"'))
    b.append(f'<g filter="url(#fog)"><ellipse cx="960" cy="900" rx="1200" ry="60" fill="#8AA0A8" opacity="0.16"/></g>')
    return S.render("".join(b), "#020408", 0.8)


PANELS = {"leviathan": intro_leviathan, "choir": intro_choir, "precentor": intro_precentor}
# Intro order, as data/campaign/night1_intro.tres lists it (the test checks the two agree).
ORDER = ["panel_01", "panel_02", "intro_leviathan", "panel_03", "panel_04", "intro_choir", "intro_precentor", "panel_05"]


def jobs() -> list[dict]:
    TMP.mkdir(parents=True, exist_ok=True)
    only = sys.argv[sys.argv.index("--only") + 1].split(",") if "--only" in sys.argv else None
    out = []
    for i, (name, fn) in enumerate(PANELS.items()):
        if only and name not in only:
            continue
        src = TMP / f"intro_{name}.svg"
        src.write_text(fn(Scene(300 + i)))
        out.append({"in": str(src), "out": str(ROOT / (OUT % name)), "w": W, "h": H})
    return out


def finish() -> None:
    from PIL import Image
    for name in PANELS:
        p = ROOT / (OUT % name)
        im = Image.open(p).convert("RGB")
        im.quantize(256, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.FLOYDSTEINBERG).save(p, optimize=True)
    print("intro panels quantised")


def intro_data() -> list[dict]:
    """The panels of the intro data, in order: art, caption, seconds and camera move."""
    text = (ROOT / DATA).read_text()
    out = []
    for block in re.split(r"\n\[sub_resource", text)[1:]:
        def val(key: str, default: str = "") -> str:
            m = re.search(rf'^{key} = (.+)$', block, re.M)
            return m.group(1).strip() if m else default
        out.append({"art": val("art").strip('"'), "caption": val("caption").strip('"'), "seconds": float(val("seconds", "0")),
                    "zoom": (float(val("zoom_from", "1")), float(val("zoom_to", "1"))), "focus": (val("focus_from"), val("focus_to"))})
    return out


def sheet() -> None:
    """docs/art/mockups/night1_intro.png: the panels in order, 2 across, with narration, timing and camera move."""
    from PIL import Image, ImageDraw, ImageFont
    panels = intro_data()
    fonts = ROOT / "assets/fonts/atkinson_hyperlegible"
    bold = ImageFont.truetype(str(fonts / "AtkinsonHyperlegible-Bold.ttf"), 24)
    reg = ImageFont.truetype(str(fonts / "AtkinsonHyperlegible-Regular.ttf"), 22)
    cw, ch, pad, text_h = 944, 531, 24, 110
    rows = (len(panels) + 1) // 2
    total = sum(p["seconds"] for p in panels)
    im = Image.new("RGB", (2 * cw + 3 * pad, 70 + rows * (ch + text_h + pad)), INK)
    d = ImageDraw.Draw(im)
    d.text((pad, 20), f"Night 1 story intro: {len(panels)} panels, {total:.0f} s", fill=LAMP, font=bold)
    t = 0.0
    for i, p in enumerate(panels):
        x = pad + (i % 2) * (cw + pad)
        y = 70 + (i // 2) * (ch + text_h + pad)
        png = ROOT / f"assets/story/{p['art']}.png"
        if png.exists():
            pic = Image.open(png).convert("RGBA")
            if p["art"].endswith("panel_05"):  # the bridge, with a starter party stood on it as the story screen does
                for slot, cid in ((1, "stoker"), (2, "kitchen_witch")):
                    pose = Image.open(ROOT / f"assets/sprites/classes/{cid}/pose.png").convert("RGBA")
                    k = S0.BRIDGE_POSE_SCALE
                    pose = pose.resize((round(512 * k), round(592 * k)), Image.LANCZOS)
                    fx, fy = S0.BRIDGE_SLOTS[slot]
                    pic.alpha_composite(pose, (round(fx - 256 * k), round(fy - 464 * k)))
            im.paste(pic.convert("RGB").resize((cw, ch), Image.LANCZOS), (x, y))
        focus = [v.replace("Vector2", "") for v in p["focus"]]
        move = f"zoom {p['zoom'][0]:g} to {p['zoom'][1]:g}, centre {focus[0]} to {focus[1]}"
        d.text((x, y + ch + 8), f"{i + 1}. {p['art']}   {t:.0f} to {t + p['seconds']:.0f} s   {move}", fill=LAMP, font=reg)
        words, line, ly = p["caption"].split(), "", y + ch + 40
        for w_ in words:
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
    print(f"{len(j)} panel jobs written to {TMP / 'jobs.json'}")
