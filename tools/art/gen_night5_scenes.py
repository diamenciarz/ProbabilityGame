"""Night 5 (the Constant) scenes: arena tiles, the backdrop, Tuning Weights, Leviathan eye and Detune
fork, the story panels and the mockup (art guide section 41, docs/campaign/nights-2-5.md section 5).

Run: python3 tools/art/gen_night5_scenes.py && node tools/art/render_batch.js /tmp/bb_night5_scenes/jobs.json
     python3 tools/art/gen_night5_scenes.py --finish   (quantises the story panels and backdrop; after rendering)
     python3 tools/art/gen_night5_scenes.py --mockup && node tools/art/render_batch.js /tmp/bb_night5_scenes/mockup.json
         (docs/art/mockups/night5_the_constant.png; needs the sprites, tiles and panels rendered first)
     Add `--only tiles,backdrop,weights,eyes,intro,outro` to the first command to redo only those groups.

- Tiles: assets/tiles/night5/<name>.png, 256 x 296 hex canvas at 2x (draw at 0.5). Painted, so PNG.
- Backdrop: assets/art/night5/backdrop.png, 1920 x 1080: Lockhaven's great Constant bell tower at midnight,
  glowing canals converging on the moat, Quiet Choir silhouettes on the stairs.
- Weights: brass_weight.png and iron_weight.png, identical silhouette, differing only in metal, hanging still.
- Eyes and fork: leviathan_eye_{closed,half,wide}.png and detune_fork_icon.png.
- Story: assets/story/night5/intro_01..04.png and outro_01..04.png, 1920 x 1080, no text.
"""
from __future__ import annotations

import base64
import json
import math
import sys
from pathlib import Path

import gen_sprites as G
import gen_night5_sprites as N
from gen_story import (BONE, BRASS, DUSK_O, DUSK_Y, H, INK, LAMP, NIGHT0, NIGHT1, STONE, STONE_D, W, Scene, keeper)
from svgkit import ROOT, f

TMP = Path("/tmp/bb_night5_scenes")
TILE_DIR = "assets/tiles/night5"
ART_DIR = "assets/art/night5"
STORY_DIR = "assets/story/night5"
MOCKUP = "docs/art/mockups/night5_the_constant.png"
TILES = ["tower_stone", "moat_canal", "bell_pillar", "tower_parapet"]
ART_PIECES = ["brass_weight", "iron_weight", "leviathan_eye_closed", "leviathan_eye_half",
              "leviathan_eye_wide", "detune_fork_icon"]
INTRO, OUTRO = 4, 4
WEIGHT_W, WEIGHT_H = 256, 384
EYE_W, EYE_H = 512, 256
FORK_S = 128
HEX = "128,4 252.71,76 252.71,220 128,292 3.29,220 3.29,76"
STONE_L = "#6A7080"
TEAL, TEAL_D = N.TEAL, N.TEAL_D
CANAL_GLOW = "#3A8A7A"
BRONZE, IRON, IRON_L = "#C9A04A", "#6A7078", "#A8B0B8"


# ------------------------------------------------------------------ tiles (hex canvas 256 x 296)

def tile_doc(body: str, seed: int) -> str:
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="256" height="296" viewBox="0 0 256 296"><defs>'
            f'<clipPath id="h"><polygon points="{HEX}"/></clipPath>'
            f'<filter id="paint" x="0" y="0" width="100%" height="100%">'
            f'<feTurbulence type="fractalNoise" baseFrequency="0.03" numOctaves="2" seed="{seed}" result="n"/>'
            f'<feDisplacementMap in="SourceGraphic" in2="n" scale="4" xChannelSelector="R" yChannelSelector="G" result="d"/>'
            f'<feTurbulence type="fractalNoise" baseFrequency="0.5" numOctaves="2" seed="{seed + 3}" result="g"/>'
            f'<feColorMatrix in="g" type="matrix" values="0 0 0 0 0.05  0 0 0 0 0.05  0 0 0 0 0.08  0 0 0 -1.5 0.9" result="ga"/>'
            f'<feComposite in="ga" in2="d" operator="in" result="grain"/><feComposite in="grain" in2="d" operator="over"/></filter>'
            f'<linearGradient id="lit" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#FFE08A" stop-opacity="0.16"/>'
            f'<stop offset="0.5" stop-color="#FFE08A" stop-opacity="0"/><stop offset="1" stop-color="#05070B" stop-opacity="0.3"/></linearGradient></defs>'
            f'<polygon points="128,1 255.31,74.5 255.31,221.5 128,295 0.69,221.5 0.69,74.5" fill="#141820"/>'
            f'<g clip-path="url(#h)"><g filter="url(#paint)">{body}</g><rect width="256" height="296" fill="url(#lit)"/></g>'
            f'<polygon points="{HEX}" fill="none" stroke="#0E1420" stroke-width="3" opacity="0.6"/></svg>')


def cobbles(seed: int, wet: float = 0.0) -> str:
    import random
    r = random.Random(seed)
    out = [f'<rect width="256" height="296" fill="#2A2E36"/>']
    for row in range(8):
        y = 8 + row * 36
        ox = 12 if row % 2 else 0
        for col in range(6):
            x = ox + col * 44
            c = ("#4A4E58", "#3E424C", "#525864", "#454A54")[(row + col) % 4]
            out.append(f'<rect x="{f(x)}" y="{f(y)}" width="40" height="32" rx="4" fill="{c}" stroke="#1A1E26" stroke-width="2"/>')
            if r.random() < 0.3:
                out.append(f'<path d="M {f(x + 8)} {f(y + 10)} l 16 4" stroke="#6A7080" stroke-width="1.5" opacity="0.4"/>')
    if wet:
        out.append(f'<rect width="256" height="296" fill="#0A1A1E" opacity="{f(wet)}"/>')
    return "".join(out)


def tile_tower_stone() -> str:
    return cobbles(11)


def tile_moat_canal() -> str:
    out = ['<rect width="256" height="296" fill="#071418"/>',
           f'<ellipse cx="128" cy="150" rx="130" ry="80" fill="{TEAL_D}" opacity="0.7"/>',
           f'<ellipse cx="110" cy="140" rx="90" ry="50" fill="{TEAL}" opacity="0.35"/>']
    for k, (x, y, w) in enumerate(((16, 70, 100), (110, 100, 120), (30, 160, 140), (140, 210, 90), (50, 250, 80))):
        out.append(f'<path d="M {x} {y} q {w / 2} {f(-8 - k * 2)} {w} 0" stroke="{CANAL_GLOW}" stroke-width="3" fill="none" opacity="0.55"/>'
                   f'<path d="M {x + 12} {y + 12} q {w / 2} -5 {w - 24} 0" stroke="#7FB2BC" stroke-width="2" fill="none" opacity="0.3"/>')
    # boiling / heaving: bubbles and a rising swell
    for x, y, r in ((70, 120, 7), (90, 132, 4), (170, 160, 8), (186, 148, 5), (100, 210, 6), (150, 90, 5)):
        out.append(f'<circle cx="{x}" cy="{y}" r="{r}" fill="{CANAL_GLOW}" opacity="0.55"/>'
                   f'<circle cx="{x - 2}" cy="{y - 2}" r="{r * 0.35}" fill="#E6E0D2" opacity="0.4"/>')
    out.append(f'<path d="M 20 180 Q 80 150 140 186 Q 200 214 250 170" stroke="#1A4A48" stroke-width="10" fill="none" opacity="0.6"/>')
    return "".join(out)


def tile_bell_pillar() -> str:
    out = [cobbles(13, 0.15)]
    out.append(f'<ellipse cx="128" cy="230" rx="70" ry="18" fill="#05070B" opacity="0.45"/>')
    out.append(f'<path d="M 78 230 L 86 70 Q 128 50 170 70 L 178 230 Z" fill="#4A4E58" stroke="#1A1E26" stroke-width="4"/>')
    out.append(f'<path d="M 90 80 L 96 220 M 128 62 L 128 220 M 160 80 L 154 220" stroke="#2A2E36" stroke-width="3" opacity="0.6"/>')
    out.append(f'<ellipse cx="128" cy="68" rx="46" ry="14" fill="#6A7080" stroke="#1A1E26" stroke-width="3"/>')
    out.append(f'<rect x="112" y="40" width="32" height="28" fill="#3A3E46" stroke="#1A1E26" stroke-width="3"/>')
    # a small hanging bell in the pillar's niche
    out.append(f'<path d="M 128 96 L 128 112" stroke="{BRASS}" stroke-width="3"/>')
    out.append(f'<path d="M 112 112 Q 128 108 144 112 L 148 140 Q 128 148 108 140 Z" fill="{BRASS}" stroke="#3A2A10" stroke-width="2"/>')
    return "".join(out)


def tile_tower_parapet() -> str:
    out = [cobbles(15, 0.1)]
    out.append(f'<path d="M 8 40 L 248 40 L 248 110 L 8 110 Z" fill="#3A3E48" stroke="#1A1E26" stroke-width="4"/>')
    for x in range(16, 250, 36):
        out.append(f'<rect x="{x}" y="18" width="22" height="36" fill="#4A4E58" stroke="#1A1E26" stroke-width="3"/>')
    out.append(f'<path d="M 8 110 L 248 110" stroke="{STONE_L}" stroke-width="4"/>')
    out.append(f'<path d="M 20 130 L 236 150" stroke="#2A2E36" stroke-width="3" opacity="0.5"/>')
    return "".join(out)


TILE_DRAW = {"tower_stone": tile_tower_stone, "moat_canal": tile_moat_canal,
             "bell_pillar": tile_bell_pillar, "tower_parapet": tile_tower_parapet}


# ------------------------------------------------------------------ backdrop, weights, eyes, fork

def tower(S: Scene, cx, base, h, w=220) -> str:
    top = base - h
    return (f'<path d="M {cx - w / 2} {base} L {cx - w / 2 + 16} {top + 80} L {cx - 30} {top + 40} L {cx} {top} '
            f'L {cx + 30} {top + 40} L {cx + w / 2 - 16} {top + 80} L {cx + w / 2} {base} Z" fill="#12161E"/>'
            f'<rect x="{cx - 28}" y="{top + 70}" width="56" height="50" fill="{LAMP}" opacity="0.55"/>'
            + S.big_bell(cx, top + 78, 70, "#8A7040")
            + "".join(f'<rect x="{cx - 18}" y="{top + 150 + k * 50}" width="36" height="28" fill="{LAMP}" opacity="0.25"/>' for k in range(4)))


def choir_silhouettes(base_y: float) -> str:
    out = []
    for i, x in enumerate((720, 780, 840, 1080, 1140, 1200)):
        y = base_y - (i % 3) * 18
        out.append(f'<g transform="translate({x} {y}) scale(0.55)">{N.hush_acolyte(G.Paint(), G.pose("idle", 0))}</g>')
    return "".join(out)


def backdrop(S: Scene) -> str:
    b = [S.sky([(0, "#05080F", 1), (0.5, NIGHT1, 1), (1, "#1A2438", 1)])]
    b.append(S.stars(140, 420))
    b.append(S.moon(280, 160, 48))
    b.append(S.skyline(520, 70, 180, "#0C1220", 0.1))
    # glowing canals converging on the tower moat
    for x0, x1 in ((80, 860), (1840, 1060), (200, 900), (1720, 1020)):
        b.append(f'<path d="M {x0} 780 Q {(x0 + x1) / 2} 700 {x1} 640" stroke="{CANAL_GLOW}" stroke-width="18" fill="none" opacity="0.45"/>')
        b.append(f'<path d="M {x0} 780 Q {(x0 + x1) / 2} 700 {x1} 640" stroke="#7FB2BC" stroke-width="4" fill="none" opacity="0.35"/>')
    b.append(tower(S, 960, 700, 520, 280))
    b.append(S.glow(960, 280, 280, LAMP, 0.28))
    # stairs up the tower with Choir silhouettes
    for k in range(8):
        y = 700 - k * 22
        b.append(f'<path d="M {760 + k * 8} {y} L {1160 - k * 8} {y}" stroke="#2A2E36" stroke-width="10"/>')
    b.append(choir_silhouettes(690))
    # the moat ring at the tower's foot, heaving
    b.append(f'<ellipse cx="960" cy="760" rx="420" ry="70" fill="#061016"/>'
             f'<ellipse cx="960" cy="756" rx="380" ry="54" fill="{TEAL_D}" opacity="0.8"/>'
             f'<ellipse cx="960" cy="750" rx="300" ry="36" fill="{TEAL}" opacity="0.35"/>')
    b.append(S.glow(960, 750, 260, CANAL_GLOW, 0.25))
    # near square, dark, so the board sits in front
    b.append(f'<rect x="0" y="820" width="{W}" height="{H - 820}" fill="{S.lin([(0, "#2A2E36", 1), (1, "#0E1014", 1)])}"/>'
             f'<path d="M 0 820 L {W} 820" stroke="#4A4E58" stroke-width="8"/>')
    b.append(S.lamp_post(220, 860, 280, True, 1.3) + S.lamp_post(1700, 860, 280, True, 1.3))
    b.append(f'<g filter="url(#fog)"><ellipse cx="960" cy="700" rx="1100" ry="50" fill="#8AA0A8" opacity="0.14"/></g>')
    return S.render("".join(b), "#03060C", 0.7)


def weight_svg(metal: str, seed: int) -> str:
    """Identical hanging weight; only the metal colour changes. No swing, no glow."""
    fill = BRONZE if metal == "brass" else IRON
    hi = "#F0D78A" if metal == "brass" else IRON_L
    shade = "#6E5020" if metal == "brass" else "#3A3E46"
    P = G.Paint()
    body = (f'<path d="M 128 8 L 128 70" stroke="#3A3E46" stroke-width="8"/>'
            f'<path d="M 118 70 L 138 70 L 142 86 L 114 86 Z" fill="#3A3E46" stroke="{INK}" stroke-width="2"/>'
            # the weight: a squat cylinder with a hanging eye, same path for both metals
            f'<path d="M 68 100 L 188 100 L 200 150 L 200 300 Q 128 340 56 300 L 56 150 Z" fill="{P(fill)}" stroke="{P.edge(fill)}" stroke-width="4"/>'
            f'<ellipse cx="128" cy="100" rx="60" ry="16" fill="{hi}" stroke="{P.edge(fill)}" stroke-width="3"/>'
            f'<ellipse cx="128" cy="100" rx="18" ry="8" fill="{shade}"/>'
            f'<path d="M 70 160 L 186 160" stroke="{shade}" stroke-width="6" opacity="0.7"/>'
            f'<path d="M 64 250 L 192 250" stroke="{shade}" stroke-width="6" opacity="0.5"/>'
            f'<path d="M 80 120 L 92 280" stroke="{hi}" stroke-width="4" opacity="0.35"/>')
    defs = "".join(P.defs.values())
    defs += (f'<filter id="paint" x="-10%" y="-10%" width="120%" height="120%">'
             f'<feTurbulence type="fractalNoise" baseFrequency="0.04" numOctaves="2" seed="{seed}" result="n"/>'
             f'<feDisplacementMap in="SourceGraphic" in2="n" scale="3" xChannelSelector="R" yChannelSelector="G" result="d"/>'
             f'<feTurbulence type="fractalNoise" baseFrequency="0.55" numOctaves="2" seed="{seed}" result="g"/>'
             f'<feColorMatrix in="g" type="matrix" values="0 0 0 0 0.05  0 0 0 0 0.05  0 0 0 0 0.08  0 0 0 -1.6 1.0" result="ga"/>'
             f'<feComposite in="ga" in2="d" operator="in" result="grain"/><feComposite in="grain" in2="d" operator="over"/></filter>')
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{WEIGHT_W}" height="{WEIGHT_H}" viewBox="0 0 {WEIGHT_W} {WEIGHT_H}">'
            f'<defs>{defs}</defs><g filter="url(#paint)">{body}</g></svg>')


def eye_svg(state: str, seed: int) -> str:
    """The Leviathan's eye under the moat: closed, half, or wide. Lids read as a meter."""
    lid = {"closed": 0.0, "half": 0.5, "wide": 1.0}[state]
    open_h = 18 + 70 * lid
    iris_r = 28 + 22 * lid
    pupil = 10 + 8 * lid
    body = (f'<ellipse cx="256" cy="128" rx="220" ry="90" fill="#061016"/>'
            f'<ellipse cx="256" cy="128" rx="200" ry="{f(open_h)}" fill="#0A2A28"/>'
            f'<ellipse cx="256" cy="128" rx="{f(iris_r + 18)}" ry="{f(iris_r)}" fill="#1A4A3A"/>'
            f'<ellipse cx="256" cy="128" rx="{f(iris_r)}" ry="{f(iris_r * 0.85)}" fill="#C9A04A"/>'
            f'<ellipse cx="256" cy="128" rx="{f(pupil)}" ry="{f(pupil * 1.1)}" fill="#05080C"/>'
            f'<ellipse cx="248" cy="118" rx="6" ry="4" fill="#E6E0D2" opacity="{f(0.3 + 0.5 * lid)}"/>')
    if lid < 0.15:  # closed: heavy lids meeting
        body += (f'<path d="M 50 128 Q 256 70 462 128 Q 256 186 50 128 Z" fill="#1A3A30" stroke="{INK}" stroke-width="4"/>'
                 f'<path d="M 70 128 Q 256 118 442 128" stroke="#0A1814" stroke-width="6" fill="none"/>')
    elif lid < 0.75:
        body += (f'<path d="M 56 128 Q 256 48 456 128" fill="#1A3A30" stroke="{INK}" stroke-width="4"/>'
                 f'<path d="M 56 128 Q 256 200 456 128" fill="#1A3A30" stroke="{INK}" stroke-width="4"/>')
    else:
        body += (f'<path d="M 50 128 Q 256 28 462 128" fill="none" stroke="#1A3A30" stroke-width="16"/>'
                 f'<path d="M 50 128 Q 256 228 462 128" fill="none" stroke="#1A3A30" stroke-width="16"/>')
    filt = (f'<filter id="paint" x="-5%" y="-5%" width="110%" height="110%">'
            f'<feTurbulence type="fractalNoise" baseFrequency="0.04" numOctaves="2" seed="{seed}" result="n"/>'
            f'<feDisplacementMap in="SourceGraphic" in2="n" scale="3" xChannelSelector="R" yChannelSelector="G"/>'
            f'</filter>')
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{EYE_W}" height="{EYE_H}" viewBox="0 0 {EYE_W} {EYE_H}">'
            f'<defs>{filt}</defs><g filter="url(#paint)">{body}</g></svg>')


def fork_icon_svg(seed: int) -> str:
    body = (f'<circle cx="64" cy="64" r="56" fill="#1A2430" stroke="{INK}" stroke-width="4"/>'
            f'<path d="M 64 96 L 64 58 M 46 58 L 46 28 M 82 58 L 82 28 M 46 58 L 82 58" '
            f'stroke="{N.VERD}" stroke-width="8" stroke-linecap="round" fill="none"/>'
            f'<rect x="54" y="90" width="20" height="12" fill="#3A3E46" stroke="{INK}" stroke-width="2"/>')
    filt = (f'<filter id="paint"><feTurbulence type="fractalNoise" baseFrequency="0.08" numOctaves="2" seed="{seed}" result="n"/>'
            f'<feDisplacementMap in="SourceGraphic" in2="n" scale="2"/></filter>')
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{FORK_S}" height="{FORK_S}" viewBox="0 0 {FORK_S} {FORK_S}">'
            f'<defs>{filt}</defs><g filter="url(#paint)">{body}</g></svg>')


# ------------------------------------------------------------------ people for the panels

def party(S: Scene, x, y, s, flip=False, q=None) -> str:
    q = q or G.pose("idle", 1)
    d = -1 if flip else 1
    return (S.char(G.stoker, x, y, s, q, flip) + S.char(G.kitchen_witch, x + d * 150 * s, y - 6, s * 0.97, G.pose("idle", 2), flip)
            + S.char(G.lamplighter, x + d * 300 * s, y, s * 0.95, G.pose("idle", 0), flip))


def square(S: Scene, y) -> str:
    return (f'<rect x="0" y="{y}" width="{W}" height="{H - y + 20}" fill="{S.lin([(0, "#3A3E48", 1), (1, "#16181E", 1)])}"/>'
            f'<path d="M 0 {y} L {W} {y}" stroke="{STONE_L}" stroke-width="5"/>')


# ------------------------------------------------------------------ intro panels

def intro_01(S: Scene) -> str:
    """The whole city from above at midnight: every canal glowing faintly, all leading to the tower."""
    b = [S.sky([(0, "#04070E", 1), (0.7, NIGHT1, 1), (1, "#142033", 1)])]
    b.append(S.stars(180, 700))
    b.append(S.moon(1600, 140, 40))
    # city as a dark disc of rooftops
    b.append(f'<ellipse cx="960" cy="620" rx="860" ry="380" fill="#0C1220"/>')
    b.append(S.skyline(520, 40, 120, "#101828", 0.08, 80, 1840, 30, 70))
    # canals like veins, all running to the tower
    for a in range(0, 360, 30):
        rad = math.radians(a)
        x1, y1 = 960 + math.cos(rad) * 780, 640 + math.sin(rad) * 340
        b.append(f'<path d="M {f(x1)} {f(y1)} Q {f(960 + math.cos(rad) * 300)} {f(640 + math.sin(rad) * 120)} 960 560" '
                 f'stroke="{CANAL_GLOW}" stroke-width="10" fill="none" opacity="0.55"/>')
    b.append(tower(S, 960, 620, 380, 160))
    b.append(S.glow(960, 300, 220, LAMP, 0.35))
    b.append(f'<ellipse cx="960" cy="640" rx="200" ry="40" fill="{TEAL_D}" opacity="0.7"/>')
    return S.render("".join(b), "#02040A", 0.75)


def intro_02(S: Scene) -> str:
    """The great Bell in its tower, its keeper slumped at the winding gear, the grey choir on the stairs."""
    b = [S.sky([(0, "#070B14", 1), (0.6, NIGHT1, 1), (1, "#243048", 1)])]
    b.append(S.stars(80, 300))
    # interior of the belfry
    b.append(f'<rect x="0" y="0" width="{W}" height="{H}" fill="#141820"/>')
    b.append(f'<path d="M 200 1080 L 280 200 L 1640 200 L 1720 1080 Z" fill="#1C222C"/>')
    b.append(S.big_bell(960, 180, 280, "#8A7040"))
    b.append(S.glow(960, 320, 260, LAMP, 0.3))
    # winding gear
    b.append(S.gear(420, 780, 90, 10, "#6A7078", 12))
    b.append(f'<g transform="translate(520 980) rotate(78) scale(2.0)">{keeper(S.P, G.pose("idle", 1), coat="#2A3A44", hat="", blanket=False, point=False)}</g>')
    # stairs with the Choir
    for k in range(7):
        b.append(f'<path d="M 1100 {980 - k * 50} L 1700 {980 - k * 50}" stroke="#2A2E36" stroke-width="16"/>')
    for i, x in enumerate((1180, 1320, 1460, 1580)):
        b.append(S.char(N.hush_acolyte, x, 960 - i * 40, 1.5, G.pose("idle", i % 4)))
    return S.render("".join(b), "#06080C", 0.7)


def intro_03(S: Scene) -> str:
    """The moat around the tower's foot heaving, one vast eye half open under the water."""
    b = [S.sky([(0, "#05080F", 1), (0.55, NIGHT1, 1), (1, "#1A2838", 1)])]
    b.append(tower(S, 960, 520, 400, 200))
    b.append(square(S, 560))
    # the moat, heaving
    b.append(f'<ellipse cx="960" cy="780" rx="820" ry="180" fill="#061016"/>'
             f'<ellipse cx="960" cy="770" rx="760" ry="150" fill="{TEAL_D}"/>'
             f'<ellipse cx="960" cy="760" rx="640" ry="110" fill="{TEAL}" opacity="0.4"/>')
    for x, y, r in ((400, 760, 18), (700, 800, 12), (1200, 790, 16), (1500, 750, 14), (960, 820, 10)):
        b.append(f'<circle cx="{x}" cy="{y}" r="{r}" fill="{CANAL_GLOW}" opacity="0.4"/>')
    # the eye, half open, under the water
    b.append(f'<ellipse cx="960" cy="800" rx="240" ry="88" fill="#0A2A28" opacity="0.92"/>'
             f'<ellipse cx="960" cy="800" rx="78" ry="58" fill="#C9A04A"/>'
             f'<ellipse cx="960" cy="800" rx="26" ry="32" fill="#05080C"/>'
             f'<ellipse cx="948" cy="786" rx="8" ry="6" fill="#E6E0D2" opacity="0.55"/>'
             f'<path d="M 720 800 Q 960 700 1200 800 L 1200 812 Q 960 748 720 812 Z" fill="#1A3A30" stroke="{INK}" stroke-width="6"/>'
             f'<path d="M 720 800 Q 960 900 1200 800 L 1200 788 Q 960 852 720 788 Z" fill="#1A3A30" stroke="{INK}" stroke-width="6"/>')
    b.append(S.glow(960, 800, 200, CANAL_GLOW, 0.3))
    return S.render("".join(b), "#03060C", 0.7)


def intro_04(S: Scene) -> str:
    """The party (from the lobby's classes) on the bridge to the tower square, lamps lit."""
    b = [S.sky([(0, "#070B14", 1), (0.6, NIGHT1, 1), (1, "#2A3248", 1)])]
    b.append(S.stars(90, 380))
    b.append(tower(S, 1500, 640, 420, 200))
    b.append(S.glow(1500, 280, 200, LAMP, 0.3))
    b.append(f'<ellipse cx="1500" cy="700" rx="280" ry="50" fill="{TEAL_D}"/>')
    # the bridge
    b.append(f'<path d="M 80 860 Q 700 780 1400 820 L 1400 900 Q 700 860 80 940 Z" fill="#3A3E48" stroke="{INK}" stroke-width="4"/>'
             f'<path d="M 80 860 Q 700 780 1400 820" stroke="{STONE_L}" stroke-width="6" fill="none"/>')
    b.append(S.water(900, 1080, "#1E3240", NIGHT0))
    b.append(S.lamp_post(300, 850, 220, True, 1.2) + S.lamp_post(900, 820, 220, True, 1.2))
    b.append(party(S, 420, 860, 1.7, q=G.pose("idle", 1)))
    return S.render("".join(b), "#03060C", 0.7)


# ------------------------------------------------------------------ outro panels

def outro_01(S: Scene) -> str:
    """Dawn over Lockhaven; the Constant swinging, the keeper winding the gear again."""
    b = [S.sky([(0, "#3A4A6A", 1), (0.45, DUSK_O, 1), (0.75, DUSK_Y, 1), (1, "#F0D8A0", 1)])]
    b.append(S.glow(960, 700, 700, DUSK_Y, 0.45))
    b.append(S.skyline(620, 60, 160, "#2A2430", 0.15))
    b.append(tower(S, 960, 700, 460, 240))
    # the bell swinging true
    b.append(f'<g transform="rotate(12 960 260)">{S.big_bell(960, 220, 120, "#C9A04A")}</g>')
    b.append(S.glow(960, 300, 180, LAMP, 0.4))
    b.append(square(S, 760))
    b.append(S.gear(420, 900, 70, 10, BRASS, 20))
    b.append(S.char(lambda P, q: keeper(P, q, coat="#2A3A44", hat="", blanket=False, point=False), 560, 1040, 1.8, G.pose("attack", 2)))
    return S.render("".join(b), "#2A2018", 0.45)


def outro_02(S: Scene) -> str:
    """Citizens coming out of their houses along the canals, the Precentor among them, wrapped in a blanket, silent."""
    b = [S.sky([(0, "#4A5A78", 1), (0.5, "#E8B36A", 1), (1, "#F2D8A8", 1)])]
    b.append(S.skyline(560, 80, 180, "#3A3040", 0.2))
    b.append(S.water(620, 760, "#6A8A7A", "#3A5A58"))
    b.append(square(S, 760))
    # houses along the canal
    for x in (80, 280, 1500, 1700):
        b.append(f'<rect x="{x}" y="480" width="160" height="280" fill="#3A3040"/>'
                 f'<rect x="{x + 30}" y="540" width="36" height="48" fill="{LAMP}" opacity="0.5"/>')
    # citizens
    b.append(S.char(G.drowned_citizen, 360, 980, 1.5, G.pose("idle", 1)))
    b.append(S.char(G.kitchen_witch, 700, 1000, 1.6, G.pose("idle", 0)))
    # the Precentor wrapped in a blanket, silent
    b.append(S.char(N.precentor, 1100, 1020, 1.15, G.pose("idle", 1)))
    b.append(f'<path d="M 1040 860 Q 1100 820 1180 870 L 1200 1040 Q 1100 1080 1020 1030 Z" fill="#C4B49A" stroke="#3A3028" stroke-width="4" opacity="0.92"/>')
    b.append(S.char(G.stoker, 1500, 1010, 1.55, G.pose("idle", 2)))
    return S.render("".join(b), "#2A2418", 0.4)


def outro_03(S: Scene) -> str:
    """The moat at sunrise, flat and calm; far below, the faint outline of an eye, closing."""
    b = [S.sky([(0, "#5A6A88", 1), (0.5, DUSK_Y, 1), (1, "#F4E0B0", 1)])]
    b.append(tower(S, 960, 480, 340, 180))
    b.append(square(S, 520))
    # flat calm moat
    b.append(f'<ellipse cx="960" cy="780" rx="860" ry="200" fill="#3A6A68"/>'
             f'<ellipse cx="960" cy="770" rx="800" ry="170" fill="#4A7A74"/>'
             f'<ellipse cx="960" cy="760" rx="700" ry="140" fill="#5A8A80" opacity="0.7"/>')
    b.append(S.reflection(960, 640, 900, LAMP, 40, 0.25))
    # faint eye, closing
    b.append(f'<ellipse cx="960" cy="820" rx="160" ry="36" fill="#2A4A40" opacity="0.45"/>'
             f'<ellipse cx="960" cy="820" rx="40" ry="18" fill="#8A7040" opacity="0.4"/>'
             f'<path d="M 800 820 Q 960 790 1120 820" stroke="#1A3028" stroke-width="8" fill="none" opacity="0.55"/>'
             f'<path d="M 800 820 Q 960 848 1120 820" stroke="#1A3028" stroke-width="8" fill="none" opacity="0.55"/>')
    return S.render("".join(b), "#2A2818", 0.4)


def outro_04(S: Scene) -> str:
    """The party on the tower walk, lamps going out one by one as the sun comes up."""
    b = [S.sky([(0, "#6A7A98", 1), (0.45, DUSK_O, 1), (1, "#F6E2B0", 1)])]
    b.append(S.glow(1600, 400, 400, DUSK_Y, 0.5))
    b.append(S.skyline(700, 50, 140, "#3A3040", 0.12))
    # the tower walk / parapet
    b.append(f'<rect x="0" y="760" width="{W}" height="320" fill="#3A3E48"/>')
    b.append(f'<path d="M 0 760 L {W} 760" stroke="{STONE_L}" stroke-width="8"/>')
    for x in range(40, 1900, 80):
        b.append(f'<rect x="{x}" y="700" width="36" height="60" fill="#4A4E58" stroke="{INK}" stroke-width="3"/>')
    # lamps going out
    b.append(S.lamp_post(240, 760, 200, True, 1.1))
    b.append(S.lamp_post(700, 760, 200, False, 1.1))
    b.append(S.lamp_post(1200, 760, 200, False, 1.1))
    b.append(S.lamp_post(1680, 760, 200, False, 1.1))
    b.append(party(S, 500, 980, 1.8, q=G.pose("idle", 1)))
    b.append(S.big_bell(960, 80, 90, "#C9A04A", 0.85))
    return S.render("".join(b), "#2A2418", 0.4)


PANELS = {"intro_01": intro_01, "intro_02": intro_02, "intro_03": intro_03, "intro_04": intro_04,
          "outro_01": outro_01, "outro_02": outro_02, "outro_03": outro_03, "outro_04": outro_04}


# ------------------------------------------------------------------ run

def groups() -> set[str]:
    if "--only" in sys.argv:
        return set(sys.argv[sys.argv.index("--only") + 1].split(","))
    return {"tiles", "backdrop", "weights", "eyes", "intro", "outro"}


def jobs() -> list[dict]:
    TMP.mkdir(parents=True, exist_ok=True)
    g = groups()
    out = []

    def job(name: str, svg: str, dst: str, w: int, h: int) -> None:
        src = TMP / f"{name}.svg"
        src.write_text(svg)
        out.append({"in": str(src), "out": str(ROOT / dst), "w": w, "h": h})

    if "tiles" in g:
        for k, name in enumerate(TILES):
            job(f"tile_{name}", tile_doc(TILE_DRAW[name](), 90 + k), f"{TILE_DIR}/{name}.png", 256, 296)
    if "backdrop" in g:
        job("backdrop", backdrop(Scene(320)), f"{ART_DIR}/backdrop.png", W, H)
    if "weights" in g:
        job("brass_weight", weight_svg("brass", 330), f"{ART_DIR}/brass_weight.png", WEIGHT_W, WEIGHT_H)
        job("iron_weight", weight_svg("iron", 330), f"{ART_DIR}/iron_weight.png", WEIGHT_W, WEIGHT_H)
    if "eyes" in g:
        for i, state in enumerate(("closed", "half", "wide")):
            job(f"eye_{state}", eye_svg(state, 340 + i), f"{ART_DIR}/leviathan_eye_{state}.png", EYE_W, EYE_H)
        job("detune_fork", fork_icon_svg(350), f"{ART_DIR}/detune_fork_icon.png", FORK_S, FORK_S)
    for k, (name, fn) in enumerate(PANELS.items()):
        if name.split("_")[0] in g:
            job(name, fn(Scene(360 + k)), f"{STORY_DIR}/{name}.png", W, H)
    return out


def finish() -> None:
    """Quantise the story panels and the backdrop to 256 colours, like the Night 1 panels."""
    from PIL import Image
    for p in [ROOT / f"{STORY_DIR}/{n}.png" for n in PANELS] + [ROOT / f"{ART_DIR}/backdrop.png"]:
        if p.exists():
            im = Image.open(p).convert("RGB")
            im.quantize(256, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.FLOYDSTEINBERG).save(p, optimize=True)
    print("story panels and backdrop quantised")


# ------------------------------------------------------------------ mockup

def b64(path: Path) -> str:
    mime = "image/svg+xml" if path.suffix == ".svg" else "image/png"
    return f"data:{mime};base64," + base64.b64encode(path.read_bytes()).decode()


def mockup_svg() -> str:
    MW, MH = 1920, 1600
    z = 0.5
    hw, hh = 256 * z, 296 * z
    ox, oy = 384, 500
    layout = [
        "KKKKKKKKK",
        "MTPPTPPWM",
        "MPPPPPPPM",
        "WPPBPPBWW",
        "MWPPPPPWM",
    ]
    tiles = {"K": "tower_parapet", "T": "tower_stone", "P": "tower_stone", "B": "bell_pillar",
             "W": "moat_canal", "M": "moat_canal"}
    out = [f'<rect width="{MW}" height="{MH}" fill="#0E1420"/>',
           f'<image href="{b64(ROOT / ART_DIR / "backdrop.png")}" x="0" y="0" width="{MW}" height="1080" opacity="0.95"/>']

    def centre(c: int, r: int) -> tuple[float, float]:
        return ox + c * hw + (hw / 2 if r % 2 else 0), oy + r * hh * 0.75

    for r, row in enumerate(layout):
        for c, t in enumerate(row):
            x, y = centre(c, r)
            name = tiles.get(t, "tower_stone")
            out.append(f'<image href="{b64(ROOT / TILE_DIR / (name + ".png"))}" x="{f(x - hw / 2)}" y="{f(y - hh / 2)}" width="{f(hw)}" height="{f(hh)}"/>')

    def unit(rel: str, c: int, r: int, big: bool = False) -> None:
        x, y = centre(c, r)
        w_, h_ = (512, 592) if big else (256, 296)
        fy = 380 if big else 232
        out.append(f'<image href="{b64(ROOT / rel)}" x="{f(x - w_ / 2 * z)}" y="{f(y - fy * z)}" width="{f(w_ * z)}" height="{f(h_ * z)}"/>')

    unit("assets/sprites/enemies/precentor/precentor_idle_0.png", 4, 0, True)
    unit("assets/sprites/enemies/hush_acolyte/hush_acolyte_idle_1.png", 2, 2)
    unit("assets/sprites/enemies/hush_acolyte/hush_acolyte_idle_2.png", 6, 2)
    unit("assets/sprites/enemies/leviathan_tendril/leviathan_tendril_idle_0.png", 1, 4)
    unit("assets/sprites/enemies/leviathan_tendril/leviathan_tendril_idle_1.png", 7, 4)
    unit("assets/sprites/heroes/stoker/stoker_idle_0.png", 3, 3)
    unit("assets/sprites/heroes/kitchen_witch/kitchen_witch_idle_1.png", 5, 3)
    # weights on opposite sides
    bw = centre(0, 2)
    iw = centre(8, 2)
    out.append(f'<image href="{b64(ROOT / ART_DIR / "brass_weight.png")}" x="{f(bw[0] - 40)}" y="{f(bw[1] - 90)}" width="80" height="120"/>')
    out.append(f'<image href="{b64(ROOT / ART_DIR / "iron_weight.png")}" x="{f(iw[0] - 40)}" y="{f(iw[1] - 90)}" width="80" height="120"/>')

    lab = 'font-family="Atkinson Hyperlegible, sans-serif" font-size="20" fill="#E6E0D2"'
    out.append(f'<text x="24" y="1112" {lab} font-weight="bold">Night 5: the Constant</text>')
    for k, name in enumerate(("precentor", "precentor_phase2", "precentor_phase3")):
        out.append(f'<image href="{b64(ROOT / f"assets/sprites/enemies/precentor/{name}_idle_0.png")}" x="{24 + k * 200}" y="1120" width="192" height="222"/>')
    wind = [("hush_acolyte", "detune"), ("hush_acolyte", "call_the_deep"),
            ("leviathan_tendril", "tendril_slam"), ("leviathan_tendril", "tendril_sweep"),
            ("precentor", "precentor_downbeat")]
    for k, (fr, iid) in enumerate(wind):
        big = fr.startswith("precentor")
        p = ROOT / f"assets/sprites/{N.folder(fr)}/windups/{fr}_{iid}_1.png"
        w_, h_ = (160, 185) if big else (112, 130)
        out.append(f'<image href="{b64(p)}" x="{640 + k * 120}" y="{1140 + (0 if big else 40)}" width="{w_}" height="{h_}"/>')
    for k, state in enumerate(("closed", "half", "wide")):
        out.append(f'<image href="{b64(ROOT / ART_DIR / f"leviathan_eye_{state}.png")}" x="{24 + k * 180}" y="1360" width="160" height="80"/>')
    out.append(f'<image href="{b64(ROOT / ART_DIR / "detune_fork_icon.png")}" x="560" y="1368" width="64" height="64"/>')
    out.append(f'<image href="{b64(ROOT / ART_DIR / "brass_weight.png")}" x="640" y="1350" width="48" height="72"/>')
    out.append(f'<image href="{b64(ROOT / ART_DIR / "iron_weight.png")}" x="700" y="1350" width="48" height="72"/>')
    for k, name in enumerate(list(PANELS)):
        x, y = 780 + (k % 4) * 280, 1350 + (k // 4) * 120
        out.append(f'<image href="{b64(ROOT / STORY_DIR / (name + ".png"))}" x="{x}" y="{y}" width="260" height="146" preserveAspectRatio="none"/>')
    out.append(f'<text x="780" y="1344" {lab}>Story: intro 1-4, outro 1-4</text>')
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{MW}" height="{MH}" viewBox="0 0 {MW} {MH}">{"".join(out)}</svg>'


def mockup_job() -> None:
    TMP.mkdir(parents=True, exist_ok=True)
    src = TMP / "mockup.svg"
    src.write_text(mockup_svg())
    (TMP / "mockup.json").write_text(json.dumps([{"in": str(src), "out": str(ROOT / MOCKUP), "w": 1920, "h": 1600}]))
    print(f"mockup job written to {TMP / 'mockup.json'}")


if __name__ == "__main__":
    if "--finish" in sys.argv:
        finish()
    elif "--mockup" in sys.argv:
        mockup_job()
    else:
        j = jobs()
        (TMP / "jobs.json").write_text(json.dumps(j))
        print(f"{len(j)} jobs written to {TMP / 'jobs.json'}")
