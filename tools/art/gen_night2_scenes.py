"""Night 2 (the Brewery Wharves) scenes: arena tiles, the backdrop, the Quiet Choir watchers, the story panels
and the mockup (art guide section 38, docs/campaign/nights-2-5.md section 2).

Run: python3 tools/art/gen_night2_scenes.py && node tools/art/render_batch.js /tmp/bb_night2_scenes/jobs.json
     python3 tools/art/gen_night2_scenes.py --finish   (quantises the story panels and backdrop; after rendering)
     python3 tools/art/gen_night2_scenes.py --mockup && node tools/art/render_batch.js /tmp/bb_night2_scenes/mockup.json
         (docs/art/mockups/night2_brewery_wharves.png; needs the sprites, tiles and panels rendered first)
     Add `--only tiles,backdrop,choir,intro,outro` to the first command to redo only those groups.

- Tiles: assets/tiles/night2/<name>.png, 256 x 296 hex canvas at 2x like assets/tiles/*.svg (pointy-top
  hex centred at (128, 148); draw at 0.5). Painted, so PNG.
- Backdrop: assets/art/night2/backdrop.png, 1920 x 1080, behind the board: night sky, malt-house roofs and
  chimneys, cranes, the Great Vat's gantry with the shift bell, and the empty roof ridge where the Quiet Choir
  stand (QUIET_CHOIR_FEET).
- Quiet Choir: assets/art/night2/quiet_choir_watching.png and quiet_choir_turned.png, 480 x 320, three grey
  robed figures with their feet on the bottom edge at QUIET_CHOIR_ANCHOR; drawn over the backdrop with that
  point on QUIET_CHOIR_FEET at QUIET_CHOIR_SCALE (2x art, drawn at 0.5). The turned one replaces the watching one after each room clear.
- Story: assets/story/night2/intro_01..04.png and outro_01..05.png, 1920 x 1080, gen_story.py's Scene
  (palette, paint filter, vignette), no text. Monsters and heroes reuse the sprite draw functions.
"""
from __future__ import annotations

import base64
import json
import math
import sys
from pathlib import Path

import gen_sprites as G
import gen_night2_sprites as N
from gen_story import (BONE, BRASS, DUSK_O, DUSK_V, DUSK_Y, H, INK, LAMP, NIGHT0, NIGHT1, STONE, STONE_D, W, WOOD, WOOD_D, Scene, keeper)
from svgkit import ROOT, f

TMP = Path("/tmp/bb_night2_scenes")
TILE_DIR = "assets/tiles/night2"
ART_DIR = "assets/art/night2"
STORY_DIR = "assets/story/night2"
MOCKUP = "docs/art/mockups/night2_brewery_wharves.png"
TILES = ["wharf_planks", "wort_canal", "barrel_wall", "vat_edge", "wort_spill"]
INTRO, OUTRO = 4, 5
CHOIR_W, CHOIR_H = 480, 320
QUIET_CHOIR_ANCHOR = (240, 320)       # the middle figure's feet in the choir PNGs
QUIET_CHOIR_FEET = (1500, 352)        # where that point sits on the backdrop
QUIET_CHOIR_SCALE = 0.5               # 2x art like the sprites: drawn at half size on the 1x backdrop
HEX = "128,4 252.71,76 252.71,220 128,292 3.29,220 3.29,76"
PLANK, PLANK_D, PLANK_L = "#6A5236", "#3A2A1A", "#8E7050"
WORT, WORT_D, FROTH = N.WORT, N.WORT_D, N.FROTH
MALT, MALT_D = "#2A2230", "#17121C"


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
            f'<polygon points="128,1 255.31,74.5 255.31,221.5 128,295 0.69,221.5 0.69,74.5" fill="#1A1410"/>'
            f'<g clip-path="url(#h)"><g filter="url(#paint)">{body}</g><rect width="256" height="296" fill="url(#lit)"/></g>'
            f'<polygon points="{HEX}" fill="none" stroke="#0E1420" stroke-width="3" opacity="0.6"/></svg>')


def planks(seed: int, wet: float = 0.0) -> str:
    import random
    r = random.Random(seed)
    out = [f'<rect width="256" height="296" fill="{PLANK_D}"/>']
    x = -20
    k = 0
    while x < 280:
        w = r.uniform(34, 44)
        c = (PLANK, "#5E4830", "#745A3C", PLANK)[k % 4]
        out.append(f'<path d="M {f(x)} -20 L {f(x + w - 3)} -20 L {f(x + w - 3 + 30)} 320 L {f(x + 30)} 320 Z" fill="{c}"/>')
        out.append(f'<path d="M {f(x + 4)} -20 L {f(x + 34)} 320" stroke="{PLANK_L}" stroke-width="2" opacity="0.35"/>')
        for _ in range(3):  # grain
            gx = x + r.uniform(8, w - 8)
            out.append(f'<path d="M {f(gx)} -20 Q {f(gx + 18)} 150 {f(gx + 30)} 320" stroke="{PLANK_D}" stroke-width="1.2" fill="none" opacity="0.45"/>')
        for y in (40, 250):  # nail heads at the joists
            nx = x + w / 2 + 30 * y / 340
            out.append(f'<circle cx="{f(nx)}" cy="{y}" r="3" fill="#2A2A2E"/><circle cx="{f(nx - 1)}" cy="{y - 1}" r="1.2" fill="#8A909A"/>')
        x += w
        k += 1
    if r.random() < 0.7:  # a plank end across the run
        y = r.uniform(90, 200)
        out.append(f'<path d="M 0 {f(y)} L 256 {f(y + 20)}" stroke="{PLANK_D}" stroke-width="4"/>')
    if wet:
        out.append(f'<rect width="256" height="296" fill="#0A1A1E" opacity="{f(wet)}"/>')
    return "".join(out)


def tile_wharf_planks() -> str:
    return planks(3)


def tile_wort_canal() -> str:
    out = ['<rect width="256" height="296" fill="#0E2226"/>',
           f'<ellipse cx="110" cy="130" rx="120" ry="60" fill="{WORT}" opacity="0.32"/>',
           f'<ellipse cx="170" cy="200" rx="90" ry="40" fill="{WORT}" opacity="0.22"/>']
    for k, (x, y, w) in enumerate(((20, 70, 90), (120, 96, 110), (40, 160, 130), (150, 230, 80), (60, 250, 70))):
        out.append(f'<path d="M {x} {y} q {w / 2} -6 {w} 0" stroke="#D9B06A" stroke-width="3" fill="none" opacity="0.55"/>'
                   f'<path d="M {x + 10} {y + 10} q {w / 2} -4 {w - 20} 0" stroke="#7FB2BC" stroke-width="2" fill="none" opacity="0.35"/>')
    for x, y, r in ((70, 120, 6), (80, 128, 4), (180, 170, 7), (190, 160, 4), (100, 220, 5)):  # froth flecks
        out.append(f'<circle cx="{x}" cy="{y}" r="{r}" fill="{FROTH}" opacity="0.75"/>')
    return "".join(out)


def tile_barrel_wall() -> str:
    out = [planks(5, 0.25)]
    # three barrels standing and two laid on top: ends facing us, iron hoops, a chalk tally
    for cx, cy, r in ((62, 214, 52), (128, 232, 54), (194, 214, 52), (95, 128, 50), (162, 128, 50)):
        out.append(f'<circle cx="{cx}" cy="{cy + 10}" r="{r}" fill="#05070B" opacity="0.5"/>'
                   f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="#8A6640" stroke="#1E140C" stroke-width="4"/>'
                   f'<circle cx="{cx}" cy="{cy}" r="{r - 6}" fill="none" stroke="#3A3E46" stroke-width="8"/>'
                   f'<circle cx="{cx}" cy="{cy}" r="{r - 7}" fill="none" stroke="#8A909A" stroke-width="2" opacity="0.6"/>'
                   + "".join(f'<path d="M {cx - r + 14} {cy + d} L {cx + r - 14} {cy + d}" stroke="#5A3E26" stroke-width="2" opacity="0.7"/>' for d in (-18, 0, 18))
                   + f'<circle cx="{cx + 10}" cy="{cy - 10}" r="5" fill="#3A2414"/>')
    out.append('<path d="M 150 110 l 0 20 M 158 110 l 0 20 M 166 110 l 0 20 M 146 124 l 26 -10" stroke="#E6E0D2" stroke-width="3" opacity="0.75"/>')
    return "".join(out)


def tile_vat_edge() -> str:
    # the Great Vat's oak rim curving across the hex, wort and froth beyond (north), planks this side
    return (planks(7)
            + f'<path d="M -20 150 Q 128 60 276 150 L 276 -20 L -20 -20 Z" fill="{WORT_D}"/>'
            + f'<path d="M -20 136 Q 128 46 276 136 L 276 -20 L -20 -20 Z" fill="{WORT}" opacity="0.7"/>'
            + "".join(f'<circle cx="{x}" cy="{y}" r="{r}" fill="{FROTH}" stroke="#A88C5A" stroke-width="1.5"/>'
                      for x, y, r in ((40, 70, 12), (60, 84, 9), (110, 40, 14), (150, 52, 10), (200, 76, 13), (226, 96, 8), (90, 70, 8)))
            + f'<path d="M -20 160 Q 128 70 276 160" stroke="#7A5230" stroke-width="30" fill="none"/>'
            + f'<path d="M -20 152 Q 128 62 276 152" stroke="#A87C50" stroke-width="6" fill="none"/>'
            + f'<path d="M -20 174 Q 128 84 276 174" stroke="#3A3E46" stroke-width="10" fill="none"/>'
            + "".join(f'<circle cx="{x}" cy="{f(174 - 90 * (1 - ((x - 128) / 148) ** 2))}" r="3" fill="#8A909A"/>' for x in (30, 80, 128, 176, 226)))


def tile_wort_spill() -> str:
    # spilt hot wort on the planks: a sticky amber hazard with a steaming edge
    return (planks(9)
            + f'<path d="M 40 120 Q 60 70 130 80 Q 210 70 220 140 Q 236 210 160 226 Q 80 240 50 190 Q 20 160 40 120 Z" fill="{WORT}" stroke="#E8B866" stroke-width="5"/>'
            + f'<path d="M 70 130 Q 100 100 150 110" stroke="#F2C97A" stroke-width="6" fill="none" opacity="0.7"/>'
            + "".join(f'<circle cx="{x}" cy="{y}" r="{r}" fill="none" stroke="#F2C97A" stroke-width="2.5" opacity="0.8"/>' for x, y, r in ((110, 170, 8), (170, 150, 6), (140, 200, 5)))
            + "".join(f'<path d="M {x} 80 q -8 -16 0 -30 q 8 -14 0 -28" stroke="#E6E0D2" stroke-width="4" fill="none" opacity="0.5"/>' for x in (90, 150, 196)))


TILE_DRAW = {"wharf_planks": tile_wharf_planks, "wort_canal": tile_wort_canal, "barrel_wall": tile_barrel_wall,
             "vat_edge": tile_vat_edge, "wort_spill": tile_wort_spill}


# ------------------------------------------------------------------ backdrop and the Quiet Choir

def malt_house(S: Scene, x, base, w, h, c=MALT) -> str:
    """A malt house: a tall block with a pyramid kiln roof and a cowl on top."""
    top = base - h
    return (f'<rect x="{f(x)}" y="{f(top)}" width="{f(w)}" height="{f(h)}" fill="{c}"/>'
            f'<path d="M {f(x - 6)} {f(top)} L {f(x + w / 2)} {f(top - w * 0.55)} L {f(x + w + 6)} {f(top)} Z" fill="{c}"/>'
            f'<path d="M {f(x + w / 2 - 10)} {f(top - w * 0.55)} l 0 -26 q 10 -10 20 0 l 0 26 Z" fill="{c}"/>'
            + "".join(f'<rect x="{f(x + w * t - 6)}" y="{f(top + 30 + k * 46)}" width="12" height="20" fill="{LAMP}" opacity="{f(0.35 + 0.4 * ((k + int(t * 10)) % 2))}"/>'
                      for t in (0.3, 0.7) for k in range(int((h - 40) / 46))))


def crane(x, base, h, c=MALT_D) -> str:
    return (f'<path d="M {x - 10} {base} L {x - 6} {base - h} L {x + 6} {base - h} L {x + 10} {base} Z" fill="{c}"/>'
            f'<path d="M {x} {base - h + 6} L {x + 200} {base - h + 50} L {x + 200} {base - h + 60} L {x} {base - h + 26} Z" fill="{c}"/>'
            f'<path d="M {x + 180} {base - h + 58} L {x + 180} {base - h + 150}" stroke="{c}" stroke-width="3"/>'
            f'<rect x="{x + 164}" y="{base - h + 150}" width="32" height="26" fill="{c}"/>')


def backdrop(S: Scene) -> str:
    b = [S.sky([(0, "#070B14", 1), (0.45, NIGHT1, 1), (0.75, "#3A2A3A", 1), (1, "#5A3A2E", 1)])]
    b.append(S.stars(110, 380))
    b.append(S.moon(300, 170, 54))
    b.append(S.glow(960, 620, 640, DUSK_O, 0.3))
    # far skyline and brewery chimneys with their steam
    b.append(S.skyline(560, 80, 190, "#1A1A2A", 0.12))
    for x, h in ((180, 300), (560, 360), (1360, 330), (1780, 290)):
        b.append(f'<path d="M {x - 20} 560 L {x - 13} {560 - h} L {x + 13} {560 - h} L {x + 20} 560 Z" fill="{MALT_D}"/>'
                 f'<rect x="{x - 17}" y="{560 - h}" width="34" height="10" fill="#3A2420"/>')
        b.append(S.steam(x, 560 - h - 20, 1.6, 0.22, 6))
    # malt houses left and right, the Choir's roof the high one on the right
    b.append(malt_house(S, 40, 640, 220, 330) + malt_house(S, 300, 640, 160, 260))
    b.append(malt_house(S, 1560, 640, 200, 300) + malt_house(S, 1760, 640, 180, 250))
    cx, cy = QUIET_CHOIR_FEET
    b.append(f'<path d="M {cx - 300} 640 L {cx - 300} {cy + 40} L {cx - 220} {cy} L {cx + 180} {cy} L {cx + 240} {cy + 40} L {cx + 240} 640 Z" fill="{MALT}"/>'
             f'<path d="M {cx - 220} {cy} L {cx + 180} {cy}" stroke="#4A4458" stroke-width="5"/>')
    b.append(crane(520, 650, 340) + crane(1200, 650, 300))
    # the Great Vat at the centre back: its gantry and the shift bell hanging over it, steam rising off the wort
    b.append(f'<ellipse cx="960" cy="610" rx="330" ry="56" fill="#2A1A10"/>'
             f'<path d="M 630 610 Q 960 690 1290 610 L 1270 760 Q 960 820 650 760 Z" fill="{S.lin([(0, "#5A3A20", 1), (1, "#24160C", 1)])}"/>'
             + "".join(f'<path d="M 640 {y} Q 960 {y + 74} 1280 {y}" stroke="#2A2E36" stroke-width="12" fill="none"/>' for y in (640, 700, 748))
             + f'<ellipse cx="960" cy="612" rx="300" ry="44" fill="{WORT}" opacity="0.8"/>')
    b.append(S.glow(960, 610, 300, "#E8A84A", 0.25))
    b.append(f'<path d="M 720 610 L 760 300 L 1160 300 L 1200 610" stroke="{MALT_D}" stroke-width="16" fill="none"/>'
             f'<path d="M 740 300 L 1180 300 M 760 360 L 1160 360" stroke="{MALT_D}" stroke-width="12"/>')
    b.append(S.big_bell(960, 330, 120, "#9A7A3A"))
    b.append(f'<path d="M 960 450 Q 950 520 975 600" stroke="#8A7A5A" stroke-width="5" fill="none"/>')  # the bell rope down into the wort
    for x in (820, 960, 1100):
        b.append(S.steam(x, 560, 1.4, 0.25, 5))
    # the near wharf edge, dark, so the board sits in front of it
    b.append(f'<rect x="0" y="760" width="{W}" height="{H - 760}" fill="{S.lin([(0, "#2A2018", 1), (1, "#0E0A08", 1)])}"/>'
             f'<path d="M 0 760 L {W} 760" stroke="#6A5236" stroke-width="8"/>')
    for x in range(30, W, 140):
        b.append(f'<rect x="{x}" y="760" width="22" height="320" fill="#1A120C"/>')
    b.append(f'<g filter="url(#fog)"><ellipse cx="960" cy="640" rx="1100" ry="60" fill="#B8A888" opacity="0.14"/></g>')
    return S.render("".join(b), "#05070C", 0.6)


def choir_svg(turned: bool, seed: int) -> str:
    P = G.Paint()
    ax, ay = QUIET_CHOIR_ANCHOR
    figs = []
    for dx, s in ((-130, 1.18), (0, 1.3), (130, 1.18)):
        figs.append(f'<g transform="translate({f(ax + dx)} {f(ay - 6)}) scale({f(s)})">{N.quiet_choir(P, G.pose("idle", 0), turned)}</g>')
    defs = "".join(P.defs.values())
    defs += (f'<filter id="paint" x="-10%" y="-10%" width="120%" height="120%">'
             f'<feTurbulence type="fractalNoise" baseFrequency="0.04" numOctaves="2" seed="{seed}" result="n"/>'
             f'<feDisplacementMap in="SourceGraphic" in2="n" scale="3" xChannelSelector="R" yChannelSelector="G" result="d"/>'
             f'<feTurbulence type="fractalNoise" baseFrequency="0.55" numOctaves="2" seed="{seed}" result="g"/>'
             f'<feColorMatrix in="g" type="matrix" values="0 0 0 0 0.05  0 0 0 0 0.05  0 0 0 0 0.08  0 0 0 -1.6 1.0" result="ga"/>'
             f'<feComposite in="ga" in2="d" operator="in" result="grain"/><feComposite in="grain" in2="d" operator="over"/></filter>'
             # a thin cold moon rim so the grey robes stand off the roofs
             f'<filter id="rim" x="-10%" y="-10%" width="120%" height="120%"><feMorphology in="SourceAlpha" operator="dilate" radius="3" result="m"/>'
             f'<feFlood flood-color="#C8D6DE" flood-opacity="0.55"/><feComposite in2="m" operator="in"/></filter>')
    body = "".join(figs)
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{CHOIR_W}" height="{CHOIR_H}" viewBox="0 0 {CHOIR_W} {CHOIR_H}"><defs>{defs}</defs>'
            f'<g filter="url(#rim)">{body}</g><g filter="url(#paint)">{body}</g></svg>')


# ------------------------------------------------------------------ people for the panels (sprite units, feet at 0, 0)

def drowned_ringer(P, q):
    return keeper(P, q, coat="#2A3A44", hat="", blanket=True, point=True)


def half_drowned_sling(P, q):
    """The hooded Half-Drowned with the tentacle arm in a sling, holding out a ledger page."""
    body = G.the_half_drowned(P, dict(q, reach=0.0))
    sling = (f'<path d="M -26 -150 Q 6 -96 40 -120 L 34 -134 Q 6 -114 -14 -156 Z" fill="#D8CDB4" stroke="#2A2620" stroke-width="2.5"/>'
             f'<path d="M -20 -152 L 30 -186" stroke="#D8CDB4" stroke-width="6"/>')
    page = (f'<g transform="rotate(-12 70 -130)"><rect x="52" y="-156" width="40" height="52" fill="#E4DCC8" stroke="#2A2620" stroke-width="2"/>'
            + "".join(f'<path d="M 58 {-146 + k * 9} l 28 0" stroke="#6A5A46" stroke-width="2"/>' for k in range(5)) + "</g>")
    return body + sling + page


def underwriter_waxed(P, q):
    """The brewery's underwriter: thin, in a long waxed coat, policies under one arm, his ledger snapped shut."""
    coat = "#4A4A2E"
    out = [G.shape(P, "M -30 -150 Q 0 -160 30 -150 L 44 -20 Q 0 -10 -44 -20 Z", coat, 3)]
    out.append(f'<path d="M -20 -140 L -30 -30 M 16 -140 L 28 -30" stroke="#8A8A5A" stroke-width="3" opacity="0.6"/>')  # wax sheen
    out.append(G.underwriter(P, q))
    for k in range(4):  # a sheaf of policies under the left arm
        out.append(f'<rect x="{-56 + k * 2}" y="{-128 + k * 4}" width="40" height="28" fill="#E4DCC8" stroke="#2A2620" stroke-width="1.5" transform="rotate(-10 -36 -114)"/>')
    out.append(f'<rect x="20" y="-140" width="34" height="42" rx="3" fill="#5A2A20" stroke="#1A0E0A" stroke-width="2.5"/>'
               f'<path d="M 24 -120 l -18 -10 M 24 -114 l -16 -4" stroke="#E6E0D2" stroke-width="3" stroke-linecap="round"/>')  # snap lines
    return "".join(out)


def party(S: Scene, x, y, s, flip=False, q=None) -> str:
    q = q or G.pose("idle", 1)
    d = -1 if flip else 1
    return S.char(G.stoker, x, y, s, q, flip) + S.char(G.kitchen_witch, x + d * 150 * s, y - 6, s * 0.97, G.pose("idle", 2), flip)


def wharf(S: Scene, y, x0=-20, x1=W + 20) -> str:
    out = [f'<rect x="{x0}" y="{y}" width="{x1 - x0}" height="{H - y + 20}" fill="{S.lin([(0, PLANK, 1), (1, "#1E1610", 1)])}"/>']
    for k in range(int((x1 - x0) / 70) + 1):
        x = x0 + k * 70
        out.append(f'<path d="M {x} {y} L {f(x + (x - 960) * 0.4)} {H}" stroke="{PLANK_D}" stroke-width="3" opacity="0.7"/>')
    out.append(f'<path d="M {x0} {y} L {x1} {y}" stroke="{PLANK_L}" stroke-width="5"/>')
    return "".join(out)


def barrels(S: Scene, x, base, n, r=46, rows=2) -> str:
    out = []
    for row in range(rows):
        for k in range(n - row):
            cx = x + k * r * 2 + row * r
            cy = base - r - row * r * 1.8
            out.append(f'<ellipse cx="{f(cx)}" cy="{f(cy)}" rx="{r}" ry="{f(r * 1.05)}" fill="{S.P("#7A5230")}" stroke="#1E140C" stroke-width="4"/>'
                       f'<ellipse cx="{f(cx)}" cy="{f(cy)}" rx="{r - 8}" ry="{f(r - 6)}" fill="none" stroke="#3A3E46" stroke-width="7"/>'
                       f'<circle cx="{f(cx + 8)}" cy="{f(cy - 8)}" r="5" fill="#3A2414"/>')
    return "".join(out)


def ring_of_sound(cx, cy, rx, ry, tilt) -> str:
    return "".join(f'<ellipse cx="{cx}" cy="{cy}" rx="{rx + k * 40}" ry="{ry + k * 10}" fill="none" stroke="{BONE}" stroke-width="{6 - k * 1.5}" '
                   f'opacity="{f(0.7 - k * 0.2)}" transform="rotate({tilt} {cx} {cy})"/>' for k in range(3))


# ------------------------------------------------------------------ intro panels

def intro_01(S: Scene) -> str:
    """Upriver at dusk: brewery chimneys, barges stacked with barrels, a timber wharf with cranes; the drowned bell-ringer in a blanket points the way."""
    b = [S.sky([(0, DUSK_V, 1), (0.5, DUSK_O, 1), (0.72, DUSK_Y, 1)])]
    b.append(S.glow(1300, 520, 520, DUSK_Y, 0.5))
    for x, h in ((1080, 340), (1220, 400), (1380, 360), (1540, 310)):
        b.append(f'<path d="M {x - 22} 560 L {x - 14} {560 - h} L {x + 14} {560 - h} L {x + 22} 560 Z" fill="#2A1A20"/>')
        b.append(S.steam(x, 560 - h - 20, 1.7, 0.3, 6))
    b.append(malt_house(S, 1600, 560, 180, 240, "#2A1A20") + malt_house(S, 860, 560, 160, 200, "#2A1A20"))
    b.append(S.skyline(570, 60, 150, "#3A2A30", 0.15, x1=860))
    b.append(crane(1000, 590, 300, "#2A1A20") + crane(1440, 590, 260, "#2A1A20"))
    b.append(f'<rect x="760" y="560" width="1200" height="34" fill="#3A2A20"/>'
             + "".join(f'<rect x="{x}" y="560" width="14" height="70" fill="#2A1A14"/>' for x in range(780, 1940, 90)))
    b.append(S.water(590, 1080, "#6A5A5A", "#1A1A26"))
    b.append(S.reflection(1300, 600, 900, DUSK_Y, 160, 0.45))
    b.append(S.ripples_band(600, 1060, 50, BONE, 0.16))
    for bx, by in ((760, 700), (1260, 660)):  # barges stacked with barrels
        b.append(f'<path d="M {bx - 200} {by} L {bx + 200} {by} L {bx + 170} {by + 50} L {bx - 170} {by + 50} Z" fill="#2E2218" stroke="#120C08" stroke-width="4"/>')
        b.append(f'<g transform="translate({bx - 150} {by + 4}) scale(0.55)">{barrels(S, 0, 0, 6, 46, 3)}</g>')
    b.append(f'<path d="M -20 840 L 640 840 L 700 1080 L -20 1080 Z" fill="{S.lin([(0, STONE, 1), (1, STONE_D, 1)])}"/>')
    b.append(S.lamp_post(90, 850, 300, True, 1.5))
    b.append(S.char(drowned_ringer, 420, 1000, 2.2))
    b.append(S.char(G.stoker, 160, 1070, 1.9, G.pose("idle", 0)))
    return S.render("".join(b), "#1A1020", 0.6)


def intro_02(S: Scene) -> str:
    """The brewery's shift bell on its gantry above the Great Vat, the bell-rope hanging down into the wort and pulling itself taut."""
    b = [S.sky([(0, "#0A0E18", 1), (0.6, "#2A1E28", 1), (1, "#4A2E20", 1)])]
    b.append(S.glow(960, 840, 700, "#E8A84A", 0.4))
    # brewhouse walls and windows behind
    b.append(f'<rect x="0" y="0" width="{W}" height="700" fill="#1E1620" opacity="0.6"/>')
    for x in (200, 520, 1400, 1720):
        b.append(f'<path d="M {x - 80} 560 L {x - 80} 220 Q {x} 140 {x + 80} 220 L {x + 80} 560 Z" fill="#3A2A26" opacity="0.8"/>'
                 f'<path d="M {x} 160 L {x} 560 M {x - 80} 360 L {x + 80} 360" stroke="#1E1620" stroke-width="8"/>')
    # the gantry and the bell
    b.append(f'<path d="M 560 1080 L 660 180 L 1260 180 L 1360 1080" stroke="#1A1218" stroke-width="30" fill="none"/>'
             f'<path d="M 620 180 L 1300 180" stroke="#1A1218" stroke-width="40"/>'
             + "".join(f'<path d="M {x} 196 L {x + 50} 260" stroke="#1A1218" stroke-width="10"/>' for x in range(680, 1240, 80)))
    b.append(S.big_bell(960, 220, 260, "#A88038"))
    # the rope, taut and angled, running down into the wort; the wort stirring round it
    b.append(f'<path d="M 960 470 L 1010 860" stroke="#9A8A62" stroke-width="10"/>'
             f'<path d="M 960 470 L 1010 860" stroke="#5A4A32" stroke-width="10" stroke-dasharray="6 10"/>')
    b.append(f'<ellipse cx="960" cy="900" rx="760" ry="130" fill="#3A220E"/>'
             f'<ellipse cx="960" cy="890" rx="720" ry="110" fill="{S.rad([(0, "#C88A3A", 1), (0.6, WORT, 1), (1, WORT_D, 1)])}"/>')
    for k in range(4):
        b.append(f'<ellipse cx="1010" cy="866" rx="{40 + k * 60}" ry="{10 + k * 12}" fill="none" stroke="{FROTH}" stroke-width="{5 - k}" opacity="{f(0.8 - k * 0.18)}"/>')
    b.append("".join(f'<circle cx="{x}" cy="{y}" r="{r}" fill="{FROTH}" opacity="0.85"/>' for x, y, r in ((500, 880, 14), (540, 900, 9), (1400, 870, 16), (1360, 900, 10), (760, 930, 12), (1200, 940, 11))))
    b.append(f'<path d="M 200 1080 Q 960 920 1720 1080 Z" fill="#5A3A20"/><path d="M 200 1060 Q 960 900 1720 1060" stroke="#2A2E36" stroke-width="18" fill="none"/>')
    for x in (700, 1220):
        b.append(S.steam(x, 820, 2.0, 0.3, 6))
    return S.render("".join(b), "#120A08", 0.7)


def intro_03(S: Scene) -> str:
    """A drayman at a loading bay rolling a barrel at nobody, black water at his collar; behind him the night shift, still working, eyes dark."""
    b = [S.sky([(0, "#0A0E18", 1), (1, "#1E1A24", 1)])]
    # the loading bay: a deep timber doorway lit from inside
    b.append(f'<rect x="0" y="0" width="{W}" height="900" fill="#1A1418"/>')
    b.append(f'<rect x="300" y="120" width="1320" height="720" fill="#2E2218"/>')
    b.append(S.glow(960, 360, 700, LAMP, 0.35))
    b.append(f'<path d="M 300 120 L 1620 120" stroke="#3A2A1A" stroke-width="40"/><path d="M 300 120 L 300 840 M 1620 120 L 1620 840" stroke="#3A2A1A" stroke-width="40"/>')
    b.append(f'<rect x="900" y="150" width="12" height="160" fill="#2A2420"/><rect x="884" y="300" width="44" height="40" fill="{LAMP}" opacity="0.9"/>')
    b.append(barrels(S, 340, 840, 4, 52, 3) + barrels(S, 1210, 840, 4, 52, 3))
    # the night shift behind, silhouettes still at work
    for x, s, fl in ((560, 1.5, False), (780, 1.45, True), (1220, 1.5, False), (1400, 1.4, True)):
        b.append(S.silhouette(N.drayman, x, 760, s, G.pose("attack", 1 + int(x) % 2), fl))
        b.append(f'<ellipse cx="{x - 8 if not fl else x + 8}" cy="{760 - 160 * s}" rx="6" ry="4" fill="#05080C"/>')
    # the floor and the drayman in front, rolling a barrel at nobody
    b.append(wharf(S, 840))
    b.append(S.char(N.drayman, 820, 1040, 2.4, G.pose("attack", 3)))
    b.append(f'<g transform="translate(1220 960) rotate(18)"><ellipse cx="0" cy="0" rx="90" ry="70" fill="{S.P("#7A5230")}" stroke="#1E140C" stroke-width="5"/>'
             + "".join(f'<path d="M {x} -66 Q {x + 6} 0 {x} 66" stroke="#3A3E46" stroke-width="10" fill="none"/>' for x in (-50, 50)) + "</g>")
    b.append("".join(f'<path d="M {x} 1000 l 40 0" stroke="{BONE}" stroke-width="5" stroke-linecap="round" opacity="0.6"/>' for x in (1060, 1040, 1080)))
    return S.render("".join(b), "#06080C", 0.75)


def intro_04(S: Scene) -> str:
    """On a malt-house roof, three figures in grey robes stand perfectly still, mouths stitched into smiles, heads tilted towards the vat."""
    b = [S.sky([(0, "#05080F", 1), (0.6, NIGHT1, 1), (1, "#2A2E44", 1)])]
    b.append(S.stars(140, 600))
    b.append(S.moon(1500, 220, 90))
    # the vat's glow far below and left
    b.append(S.glow(260, 1000, 600, "#E8A84A", 0.4))
    b.append(S.skyline(1000, 100, 260, "#0C1018", 0.1, x1=700))
    for x in (120, 420):
        b.append(S.steam(x, 760, 2.0, 0.25, 6))
    # the roof: a slate ridge across the panel, the kiln cowl behind
    b.append(f'<path d="M 560 1080 L 560 760 L 1920 700 L 1920 1080 Z" fill="#141220"/>'
             f'<path d="M 560 760 L 1920 700" stroke="#4A4458" stroke-width="8"/>')
    b.append(f'<path d="M 1640 706 L 1640 420 Q 1700 380 1760 420 L 1760 702 Z" fill="#141220"/>')
    for k, x in enumerate((900, 1140, 1380)):
        y = 760 - (x - 560) * 60 / 1360
        b.append(S.char(N.quiet_choir, x, y + 4, 2.4 + 0.1 * (k == 1), G.pose("idle", 0)))
    return S.render("".join(b), "#03050A", 0.75)


# ------------------------------------------------------------------ outro panels

def outro_01(S: Scene) -> str:
    """The vat drained; the party hauls the dented shift bell out of the dregs, the tuning fork still clamped to its lip."""
    b = [S.sky([(0, "#14101A", 1), (1, "#3A2A20", 1)])]
    b.append(f'<path d="M 0 0 L {W} 0 L {W} 1080 L 0 1080 Z" fill="#2A1C14"/>')
    # inside the drained vat: curved staves and hoops, dregs in the bottom
    for x in range(-40, W + 40, 90):
        b.append(f'<path d="M {x} 0 Q {f(x + (x - 960) * 0.1)} 540 {x} 1080" stroke="#1A100A" stroke-width="5" fill="none"/>')
    for y in (160, 420):
        b.append(f'<path d="M 0 {y} Q 960 {y + 80} {W} {y}" stroke="#2A2E36" stroke-width="22" fill="none"/>')
    b.append(S.glow(960, 200, 600, LAMP, 0.35))
    b.append(f'<ellipse cx="960" cy="980" rx="1100" ry="200" fill="{WORT_D}"/><ellipse cx="960" cy="960" rx="1000" ry="150" fill="#5A3A1A" opacity="0.8"/>')
    b.append("".join(f'<circle cx="{x}" cy="{y}" r="{r}" fill="#C8B080" opacity="0.6"/>' for x, y, r in ((300, 960, 12), (1600, 940, 14), (700, 1010, 9), (1300, 1000, 10))))
    # the bell, dented, being hauled up on ropes, fork on its lip
    P = S.P
    b.append(f'<path d="M 800 0 L 880 560 M 1120 0 L 1040 560" stroke="#9A8A62" stroke-width="10"/>')
    b.append(f'<g transform="translate(960 520) scale(2.6)">{N.shift_bell(P, 0, 0, 160, 1, 0.0)}</g>')
    b.append(party(S, 420, 1040, 1.6, q=G.pose("attack", 3)))
    b.append(S.char(G.stoker, 1560, 1040, 1.6, G.pose("attack", 3), True))
    b.append(f'<path d="M 520 760 L 840 400 M 1500 760 L 1100 400" stroke="#9A8A62" stroke-width="8"/>')
    return S.render("".join(b), "#0A0604", 0.6)


def outro_02(S: Scene) -> str:
    """The party on the wharf at night, heads turned to the distant tower; a single ring of sound drawn across the sky, slightly askew."""
    b = [S.sky([(0, "#05080F", 1), (0.6, NIGHT1, 1), (1, "#22304A", 1)])]
    b.append(S.stars(160, 560))
    b.append(S.skyline(640, 80, 220, "#0C1220", 0.12))
    # the Constant's tower in the far distance, and its ring across the sky, half a beat late
    b.append(f'<path d="M 1390 640 L 1400 260 L 1440 220 L 1480 260 L 1490 640 Z" fill="#0A0E18"/><rect x="1418" y="300" width="44" height="40" fill="{LAMP}" opacity="0.6"/>')
    b.append(ring_of_sound(1440, 300, 420, 90, -7))
    b.append(S.water(640, 860, "#22384A", NIGHT0))
    b.append(S.reflection(1440, 660, 840, BONE, 90, 0.3))
    b.append(wharf(S, 860))
    b.append(barrels(S, 60, 880, 3, 50, 2))
    b.append(S.lamp_post(1780, 870, 300, True, 1.4))
    b.append(S.char(G.stoker, 760, 1040, 2.0, G.pose("idle", 0)))
    b.append(S.char(G.kitchen_witch, 1040, 1030, 1.95, G.pose("idle", 2)))
    return S.render("".join(b), "#03060C", 0.7)


def outro_03(S: Scene) -> str:
    """Inside the fork's case, a sheet of wet manuscript: a musical score with five staves, each named for a bell, signed with a P."""
    b = [f'<rect width="{W}" height="{H}" fill="#2A1A14"/>']
    b.append(S.glow(960, 500, 800, LAMP, 0.35))
    # the open case: velvet lining, the fork's empty shape pressed into it
    b.append(f'<rect x="160" y="120" width="1600" height="860" rx="30" fill="#3A2416" stroke="#120A06" stroke-width="10"/>'
             f'<rect x="200" y="160" width="1520" height="780" rx="20" fill="#4A1E2A"/>'
             f'<path d="M 1580 220 L 1580 620 M 1540 220 L 1540 480 M 1620 220 L 1620 480 M 1540 480 L 1620 480" stroke="#2A0E16" stroke-width="30" stroke-linecap="round" fill="none"/>')
    # the score: wet, curling paper; five staves with bell shapes for clefs and note heads; a P at the foot
    b.append(f'<g transform="rotate(-4 860 560)"><path d="M 300 220 L 1420 200 Q 1440 560 1410 900 L 320 920 Q 290 560 300 220 Z" fill="#DCD2B8" stroke="#6A5A46" stroke-width="4"/>'
             f'<path d="M 300 220 L 1420 200 Q 1440 560 1410 900 L 320 920 Q 290 560 300 220 Z" fill="#7A8A8A" opacity="0.12"/>')
    for k in range(5):
        y0 = 300 + k * 120
        b.append("".join(f'<path d="M 400 {y0 + j * 12} L 1360 {y0 + j * 12 - 6}" stroke="#3A3028" stroke-width="2"/>' for j in range(5)))
        b.append(f'<g transform="translate(350 {y0 + 24}) scale(0.25)">{S.big_bell(0, -80, 160, "#5A4A3A")}</g>')
        import random
        r = random.Random(30 + k)
        for n in range(14):
            nx = 480 + n * 62
            ny = y0 + r.choice([0, 6, 12, 18, 24, 30, 36]) - n * 0.4
            b.append(f'<ellipse cx="{nx}" cy="{f(ny)}" rx="9" ry="6" fill="#2A2420" transform="rotate(-20 {nx} {f(ny)})"/>'
                     f'<path d="M {nx + 8} {f(ny)} l 0 -34" stroke="#2A2420" stroke-width="2.5"/>')
        if k == 4:  # the fifth stave, the Constant's, written late: every note pushed off the beat
            b.append(f'<path d="M 400 {y0 - 20} L 1360 {y0 - 26}" stroke="#8A2A2A" stroke-width="3" stroke-dasharray="10 8"/>')
    b.append(f'<path d="M 1220 860 l 0 -60 q 40 -6 40 16 q 0 22 -40 22" stroke="#2A2420" stroke-width="6" fill="none"/>')  # the P
    for x, y in ((500, 920), (900, 940), (1300, 930)):  # drips
        b.append(f'<path d="M {x} {y} q 4 30 0 50" stroke="#7FB2BC" stroke-width="6" stroke-linecap="round" opacity="0.6"/>')
    b.append("</g>")
    return S.render("".join(b), "#0A0604", 0.6)


def outro_04(S: Scene) -> str:
    """The hooded figure from Night 1 on the wharf, their tentacle arm in a sling, handing the party a ledger page."""
    b = [S.sky([(0, "#05080F", 1), (0.7, NIGHT1, 1), (1, "#2A3248", 1)])]
    b.append(S.stars(90, 420))
    b.append(S.moon(380, 200, 70))
    b.append(malt_house(S, 1300, 700, 240, 360, "#0E1220") + malt_house(S, 1600, 700, 220, 300, "#0E1220"))
    b.append(crane(300, 720, 320, "#0E1220"))
    b.append(S.water(700, 820, "#1E3240", NIGHT0))
    b.append(wharf(S, 820))
    b.append(S.lamp_post(980, 840, 300, True, 1.5))
    b.append(S.char(half_drowned_sling, 1340, 1040, 2.3, G.pose("idle", 1), True))
    b.append(S.char(G.kitchen_witch, 600, 1040, 2.1, G.pose("idle", 1)))
    b.append(S.char(G.stoker, 330, 1060, 2.0, G.pose("idle", 3)))
    b.append(f'<g filter="url(#fog)"><ellipse cx="960" cy="800" rx="1100" ry="50" fill="#8AA0A8" opacity="0.18"/></g>')
    return S.render("".join(b), "#03060C", 0.7)


def outro_05(S: Scene) -> str:
    """A thin man in a waxed coat on the wharf steps, a policy for every cask under his arm, snapping his ledger shut."""
    b = [S.sky([(0, "#0A0E18", 1), (0.6, "#1E2238", 1), (1, "#3A3040", 1)])]
    b.append(S.glow(1200, 400, 500, LAMP, 0.25))
    b.append(f'<rect x="0" y="0" width="{W}" height="760" fill="#1A1620"/>')  # the brewery office wall behind
    b.append(f'<rect x="1080" y="140" width="260" height="380" fill="#2E2418"/><rect x="1100" y="160" width="220" height="340" fill="{LAMP}" opacity="0.55"/>'
             f'<path d="M 1210 160 L 1210 500 M 1100 330 L 1320 330" stroke="#2E2418" stroke-width="12"/>')
    b.append(barrels(S, 120, 760, 4, 54, 3))
    # the wharf steps, stone, going down to the left
    for k in range(5):
        y = 760 + k * 64
        b.append(f'<rect x="{-20 + k * 40}" y="{y}" width="{W}" height="64" fill="{STONE if k % 2 else "#4A4E58"}" stroke="{STONE_D}" stroke-width="4"/>')
    b.append(S.char(underwriter_waxed, 1200, 900, 2.5, G.pose("idle", 1)))
    b.append(party(S, 380, 1070, 1.8, q=G.pose("idle", 0)))
    return S.render("".join(b), "#06080C", 0.65)


PANELS = {"intro_01": intro_01, "intro_02": intro_02, "intro_03": intro_03, "intro_04": intro_04,
          "outro_01": outro_01, "outro_02": outro_02, "outro_03": outro_03, "outro_04": outro_04, "outro_05": outro_05}


# ------------------------------------------------------------------ run

def groups() -> set[str]:
    if "--only" in sys.argv:
        return set(sys.argv[sys.argv.index("--only") + 1].split(","))
    return {"tiles", "backdrop", "choir", "intro", "outro"}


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
            job(f"tile_{name}", tile_doc(TILE_DRAW[name](), 80 + k), f"{TILE_DIR}/{name}.png", 256, 296)
    if "backdrop" in g:
        job("backdrop", backdrop(Scene(220)), f"{ART_DIR}/backdrop.png", W, H)
    if "choir" in g:
        job("choir_watching", choir_svg(False, 230), f"{ART_DIR}/quiet_choir_watching.png", CHOIR_W, CHOIR_H)
        job("choir_turned", choir_svg(True, 230), f"{ART_DIR}/quiet_choir_turned.png", CHOIR_W, CHOIR_H)
    for k, (name, fn) in enumerate(PANELS.items()):
        if name.split("_")[0] in g:
            job(name, fn(Scene(240 + k)), f"{STORY_DIR}/{name}.png", W, H)
    return out


def finish() -> None:
    """Quantise the story panels and the backdrop to 256 colours, like the Night 1 panels."""
    from PIL import Image
    for p in [ROOT / f"{STORY_DIR}/{n}.png" for n in PANELS] + [ROOT / f"{ART_DIR}/backdrop.png"]:
        if p.exists():
            im = Image.open(p).convert("RGB")
            im.quantize(256, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.FLOYDSTEINBERG).save(p, optimize=True)
    print("story panels and backdrop quantised")


# ------------------------------------------------------------------ mockup: the arena at fight zoom, every unit, the kegs and the story strip

def b64(path: Path) -> str:
    mime = "image/svg+xml" if path.suffix == ".svg" else "image/png"
    return f"data:{mime};base64," + base64.b64encode(path.read_bytes()).decode()


def mockup_svg() -> str:
    MW, MH = 1920, 1400
    z = 0.5                       # 2x art drawn at 1x: a hex is 128 px wide
    hw, hh = 256 * z, 296 * z
    ox, oy = 384, 520             # the board's top-left hex centre
    layout = [
        "VVVVVVVVV",
        "PPPBPPWPP",
        "PSPPPPPBP",
        "PPPPCPPPP",
        "WWPPPPPPW",
    ]
    tiles = {"V": "vat_edge", "P": "wharf_planks", "B": "barrel_wall", "W": "wort_canal", "S": "wort_spill", "C": "wharf_planks"}
    out = [f'<rect width="{MW}" height="{MH}" fill="#0E1420"/>',
           f'<image href="{b64(ROOT / ART_DIR / "backdrop.png")}" x="0" y="0" width="{MW}" height="1080" opacity="0.95"/>',
           f'<image href="{b64(ROOT / ART_DIR / "quiet_choir_watching.png")}" x="{QUIET_CHOIR_FEET[0] - QUIET_CHOIR_ANCHOR[0] * QUIET_CHOIR_SCALE}" '
           f'y="{QUIET_CHOIR_FEET[1] - QUIET_CHOIR_ANCHOR[1] * QUIET_CHOIR_SCALE}" width="{CHOIR_W * QUIET_CHOIR_SCALE}" height="{CHOIR_H * QUIET_CHOIR_SCALE}"/>']

    def centre(c: int, r: int) -> tuple[float, float]:
        return ox + c * hw + (hw / 2 if r % 2 else 0), oy + r * hh * 0.75

    for r, row in enumerate(layout):
        for c, t in enumerate(row):
            x, y = centre(c, r)
            out.append(f'<image href="{b64(ROOT / TILE_DIR / (tiles[t] + ".png"))}" x="{f(x - hw / 2)}" y="{f(y - hh / 2)}" width="{f(hw)}" height="{f(hh)}"/>')

    def unit(rel: str, c: int, r: int, big: bool = False) -> None:
        x, y = centre(c, r)
        w_, h_ = (512, 592) if big else (256, 296)
        fy = 380 if big else 232
        out.append(f'<image href="{b64(ROOT / rel)}" x="{f(x - w_ / 2 * z)}" y="{f(y - fy * z)}" width="{f(w_ * z)}" height="{f(h_ * z)}"/>')

    # monster keg path down the lane, the reversed keg heading home
    for c in range(1, 4):
        x, y = centre(c + 4, 1)
        out.append(f'<image href="{b64(ROOT / "assets/ui/projectiles/path_monster_straight.svg")}" x="{f(x - hw / 2)}" y="{f(y - hh / 2)}" width="{f(hw)}" height="{f(hh)}" opacity="0.85"/>')
    unit("assets/sprites/enemies/vat_mother/vat_mother_idle_0.png", 4, 0, True)
    k1 = centre(5, 1)
    out.append(f'<image href="{b64(ROOT / "assets/sprites/projectiles/rolling_keg/rolling_keg_idle_0.png")}" x="{f(k1[0] - 48)}" y="{f(k1[1] - 48)}" width="96" height="96"/>')
    k2 = centre(3, 2)
    out.append(f'<g transform="rotate(-120 {f(k2[0])} {f(k2[1])})"><image href="{b64(ROOT / "assets/sprites/projectiles/rolling_keg_reversed/rolling_keg_reversed_idle_0.png")}" '
               f'x="{f(k2[0] - 48)}" y="{f(k2[1] - 48)}" width="96" height="96"/></g>')
    unit("assets/sprites/enemies/drayman/drayman_idle_1.png", 6, 2)
    unit("assets/sprites/enemies/hop_bine/hop_bine_idle_0.png", 0, 4)
    unit("assets/sprites/enemies/head_of_froth/head_of_froth_idle_2.png", 6, 3)
    unit("assets/sprites/enemies/head_of_froth_split/head_of_froth_split_idle_0.png", 7, 4)
    unit("assets/sprites/enemies/head_of_froth_split/head_of_froth_split_idle_2.png", 8, 3)
    unit("assets/sprites/heroes/stoker/stoker_idle_0.png", 3, 3)
    unit("assets/sprites/heroes/kitchen_witch/kitchen_witch_idle_1.png", 2, 2)
    # the boss phases and the wind-ups along the right
    lab = 'font-family="Atkinson Hyperlegible, sans-serif" font-size="20" fill="#E6E0D2"'
    out.append(f'<text x="24" y="1112" {lab} font-weight="bold">Night 2: the Brewery Wharves</text>')
    for k, name in enumerate(("vat_mother", "vat_mother_phase2", "vat_mother_phase3")):
        out.append(f'<image href="{b64(ROOT / f"assets/sprites/enemies/vat_mother/{name}_idle_0.png")}" x="{24 + k * 200}" y="1120" width="192" height="222"/>')
    wind = [("drayman", "drayman_cask_lob"), ("hop_bine", "hop_bine_pull"), ("head_of_froth", "froth_swell"), ("vat_mother", "vat_keg_roll")]
    for k, (fr, iid) in enumerate(wind):
        big = fr.startswith("vat")
        p = ROOT / f"assets/sprites/{N.folder(fr)}/windups/{fr}_{iid}_1.png"
        w_, h_ = (192, 222) if big else (128, 148)
        out.append(f'<image href="{b64(p)}" x="{560 + k * 140}" y="{1120 + (0 if big else 60)}" width="{w_}" height="{h_}"/>')
    for k, name in enumerate(list(PANELS)):
        x, y = 1270 + (k % 3) * 214, 1100 + (k // 3) * 100
        out.append(f'<image href="{b64(ROOT / STORY_DIR / (name + ".png"))}" x="{x}" y="{y}" width="200" height="112" preserveAspectRatio="none"/>')
    out.append(f'<text x="1270" y="1096" {lab}>Story: intro 1-4, outro 1-5</text>')
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{MW}" height="{MH}" viewBox="0 0 {MW} {MH}">{"".join(out)}</svg>'


def mockup_job() -> None:
    TMP.mkdir(parents=True, exist_ok=True)
    src = TMP / "mockup.svg"
    src.write_text(mockup_svg())
    (TMP / "mockup.json").write_text(json.dumps([{"in": str(src), "out": str(ROOT / MOCKUP), "w": 1920, "h": 1400}]))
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
