"""Night 4 (the Foundry Locks) scenes: arena tiles, the backdrop, barnacle and mould accents, the story panels
and the mockup (art guide section 40, docs/campaign/nights-2-5.md section 4).

Run: python3 tools/art/gen_night4_scenes.py && node tools/art/render_batch.js /tmp/bb_night4_scenes/jobs.json
     python3 tools/art/gen_night4_scenes.py --finish   (quantises the story panels and backdrop; after rendering)
     python3 tools/art/gen_night4_scenes.py --mockup && node tools/art/render_batch.js /tmp/bb_night4_scenes/mockup.json
         (docs/art/mockups/night4_foundry_locks.png; needs the sprites, tiles and panels rendered first)
     Add `--only tiles,backdrop,props,intro,outro` to the first command to redo only those groups.

- Tiles: assets/tiles/night4/<name>.png, 256 x 296 hex canvas at 2x (pointy-top hex centred at (128, 148); draw at 0.5).
- Backdrop: assets/art/night4/backdrop.png, 1920 x 1080, foundries along a canal of locks.
- Props: barnacle_shell.png and mould_crack.png.
- Story: assets/story/night4/intro_01..04.png and outro_01..04.png, 1920 x 1080, no text.
"""
from __future__ import annotations

import base64
import json
import sys
from pathlib import Path

import gen_sprites as G
import gen_night4_sprites as N
from gen_story import (BONE, BRASS, DUSK_O, DUSK_V, DUSK_Y, H, INK, LAMP, NIGHT0, NIGHT1, STONE, STONE_D, W, Scene)
from svgkit import ROOT, f

TMP = Path("/tmp/bb_night4_scenes")
TILE_DIR = "assets/tiles/night4"
ART_DIR = "assets/art/night4"
STORY_DIR = "assets/story/night4"
MOCKUP = "docs/art/mockups/night4_foundry_locks.png"
TILES = ["foundry_floor", "steaming_canal", "slag_tile", "foundry_wall", "lock_gate"]
INTRO, OUTRO = 4, 4
HEX = "128,4 252.71,76 252.71,220 128,292 3.29,220 3.29,76"
IRON, IRON_D, IRON_L = "#3A3E46", "#1E2228", "#8A909A"
SLAG, SLAG_D, SLAG_GLOW = N.SLAG, N.SLAG_D, N.SLAG_GLOW
CLAY, CLAY_D = N.CLAY, N.CLAY_D
FOUNDRY, FOUNDRY_D = "#2A2220", "#141010"
CANAL = "#12343B"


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


def tile_foundry_floor() -> str:
    out = [f'<rect width="256" height="296" fill="{IRON_D}"/>']
    for y in range(0, 296, 36):
        out.append(f'<path d="M 0 {y} L 256 {y + 8}" stroke="{IRON}" stroke-width="18"/>')
        out.append(f'<path d="M 0 {y + 4} L 256 {y + 12}" stroke="{IRON_L}" stroke-width="2" opacity="0.35"/>')
    for x, y in ((40, 50), (120, 90), (200, 70), (70, 180), (160, 210), (90, 250)):
        out.append(f'<circle cx="{x}" cy="{y}" r="4" fill="{IRON_L}"/><circle cx="{x - 1}" cy="{y - 1}" r="1.5" fill="#C8D0D4"/>')
    out.append(f'<ellipse cx="180" cy="140" rx="28" ry="10" fill="{SLAG}" opacity="0.25"/>')
    return "".join(out)


def tile_steaming_canal() -> str:
    out = [f'<rect width="256" height="296" fill="{CANAL}"/>',
           f'<ellipse cx="110" cy="140" rx="120" ry="60" fill="#1E5560" opacity="0.45"/>']
    for k, (x, y, w) in enumerate(((20, 70, 90), (120, 96, 110), (40, 160, 130), (150, 230, 80))):
        out.append(f'<path d="M {x} {y} q {w / 2} -6 {w} 0" stroke="#7FB2BC" stroke-width="3" fill="none" opacity="0.45"/>')
    for x, y in ((70, 90), (150, 160), (90, 220)):
        out.append(f'<path d="M {x} {y} q -8 -18 0 -34 q 8 -16 0 -30" stroke="{BONE}" stroke-width="4" fill="none" opacity="0.4"/>')
    return "".join(out)


def tile_slag_tile() -> str:
    return (tile_foundry_floor()
            + f'<path d="M 40 120 Q 60 70 130 80 Q 210 70 220 140 Q 236 210 160 226 Q 80 240 50 190 Q 20 160 40 120 Z" '
            f'fill="{SLAG}" stroke="{SLAG_GLOW}" stroke-width="5"/>'
            + f'<path d="M 70 130 Q 100 100 150 110" stroke="{SLAG_GLOW}" stroke-width="6" fill="none" opacity="0.7"/>'
            + "".join(f'<circle cx="{x}" cy="{y}" r="{r}" fill="none" stroke="{SLAG_GLOW}" stroke-width="2.5" opacity="0.8"/>'
                      for x, y, r in ((110, 170, 8), (170, 150, 6), (140, 200, 5)))
            + "".join(f'<path d="M {x} 80 q -8 -16 0 -30 q 8 -14 0 -28" stroke="{BONE}" stroke-width="4" fill="none" opacity="0.45"/>'
                      for x in (90, 150, 196)))


def tile_foundry_wall() -> str:
    out = [tile_foundry_floor()]
    for cx, cy, r in ((70, 210, 48), (140, 226, 50), (200, 200, 46), (100, 130, 44), (170, 128, 46)):
        out.append(f'<ellipse cx="{cx}" cy="{cy}" rx="{r}" ry="{f(r * 0.7)}" fill="#4A3020" stroke="#1E140C" stroke-width="4"/>'
                   f'<ellipse cx="{cx}" cy="{f(cy - 8)}" rx="{f(r * 0.7)}" ry="{f(r * 0.35)}" fill="{SLAG}" opacity="0.55"/>'
                   f'<ellipse cx="{cx}" cy="{cy}" rx="{r}" ry="{f(r * 0.7)}" fill="none" stroke="{IRON}" stroke-width="6"/>')
    out.append(f'<rect x="20" y="40" width="216" height="28" fill="{IRON}" stroke="{INK}" stroke-width="3"/>')
    return "".join(out)


def tile_lock_gate() -> str:
    out = [tile_steaming_canal()]
    out.append(f'<rect x="28" y="20" width="200" height="250" fill="{IRON_D}" stroke="{INK}" stroke-width="4"/>')
    for x in (50, 90, 130, 170, 210):
        out.append(f'<rect x="{x}" y="28" width="10" height="234" fill="{IRON}"/>')
    for y in (60, 120, 180, 230):
        out.append(f'<rect x="36" y="{y}" width="184" height="10" fill="{IRON_L}" opacity="0.7"/>')
    for x, y in ((70, 90), (150, 150), (110, 200)):
        out.append(f'<circle cx="{x}" cy="{y}" r="8" fill="{N.BARNACLE}" stroke="{INK}" stroke-width="1.5"/>')
    return "".join(out)


TILE_DRAW = {"foundry_floor": tile_foundry_floor, "steaming_canal": tile_steaming_canal, "slag_tile": tile_slag_tile,
             "foundry_wall": tile_foundry_wall, "lock_gate": tile_lock_gate}


def foundry_block(S: Scene, x, base, w, h, c=FOUNDRY) -> str:
    top = base - h
    return (f'<rect x="{f(x)}" y="{f(top)}" width="{f(w)}" height="{f(h)}" fill="{c}"/>'
            f'<path d="M {f(x - 4)} {f(top)} L {f(x + w / 2)} {f(top - 28)} L {f(x + w + 4)} {f(top)} Z" fill="{c}"/>'
            + "".join(f'<rect x="{f(x + w * t - 6)}" y="{f(top + 24 + k * 42)}" width="12" height="18" fill="{LAMP}" '
                      f'opacity="{f(0.35 + 0.4 * ((k + int(t * 10)) % 2))}"/>'
                      for t in (0.3, 0.7) for k in range(int((h - 40) / 42))))


def chimney(x, base, h) -> str:
    return (f'<path d="M {x - 18} {base} L {x - 12} {base - h} L {x + 12} {base - h} L {x + 18} {base} Z" fill="{FOUNDRY_D}"/>'
            f'<rect x="{x - 16}" y="{base - h}" width="32" height="10" fill="#3A2420"/>'
            f'<ellipse cx="{x}" cy="{base - h - 4}" rx="14" ry="6" fill="{SLAG}" opacity="0.7"/>')


def backdrop(S: Scene) -> str:
    b = [S.sky([(0, "#070B14", 1), (0.45, NIGHT1, 1), (0.75, "#3A2218", 1), (1, "#5A2A18", 1)])]
    b.append(S.stars(100, 360))
    b.append(S.moon(280, 160, 50))
    b.append(S.glow(960, 640, 700, SLAG, 0.28))
    b.append(S.skyline(560, 80, 180, "#1A1418", 0.1))
    for x, h in ((160, 320), (420, 380), (1500, 360), (1760, 300)):
        b.append(chimney(x, 560, h))
        b.append(S.steam(x, 560 - h - 16, 1.7, 0.28, 6))
    b.append(foundry_block(S, 40, 640, 240, 340) + foundry_block(S, 300, 640, 180, 270))
    b.append(foundry_block(S, 1540, 640, 220, 310) + foundry_block(S, 1760, 640, 160, 250))
    # lock gates along the canal
    b.append(S.water(620, 780, "#2A4A52", NIGHT0))
    for x in (700, 960, 1220):
        b.append(f'<rect x="{x - 70}" y="560" width="140" height="90" fill="{IRON_D}" stroke="{INK}" stroke-width="4"/>'
                 + "".join(f'<rect x="{x - 60 + k * 28}" y="568" width="8" height="74" fill="{IRON}"/>' for k in range(5)))
    # giant casting pit silhouette at centre back
    b.append(f'<ellipse cx="960" cy="700" rx="280" ry="50" fill="#1A100C"/>'
             f'<path d="M 700 700 Q 960 780 1220 700 L 1180 820 Q 960 880 740 820 Z" fill="#2A1A12"/>'
             f'<ellipse cx="960" cy="700" rx="240" ry="40" fill="{SLAG}" opacity="0.55"/>')
    b.append(S.glow(960, 690, 260, SLAG_GLOW, 0.35))
    b.append(f'<path d="M 860 700 L 900 340 L 1020 340 L 1060 700" stroke="{FOUNDRY_D}" stroke-width="14" fill="none"/>'
             f'<path d="M 900 340 L 1020 340" stroke="{FOUNDRY_D}" stroke-width="12"/>')
    b.append(f'<path d="M 960 340 L 960 520" stroke="{IRON}" stroke-width="6"/>'
             f'<path d="M 944 520 Q 960 548 978 524" fill="none" stroke="{IRON_L}" stroke-width="8"/>')
    for x in (820, 960, 1100):
        b.append(S.steam(x, 640, 1.5, 0.28, 5))
    b.append(f'<rect x="0" y="780" width="{W}" height="{H - 780}" fill="{S.lin([(0, "#2A2420", 1), (1, "#0E0A08", 1)])}"/>'
             f'<path d="M 0 780 L {W} 780" stroke="{IRON}" stroke-width="8"/>')
    b.append(f'<g filter="url(#fog)"><ellipse cx="960" cy="660" rx="1100" ry="60" fill="#C8B090" opacity="0.14"/></g>')
    return S.render("".join(b), "#05070C", 0.6)


def prop_svg(kind: str, seed: int) -> str:
    P = G.Paint()
    if kind == "barnacle_shell":
        body = (G.circ(P, 64, 64, 48, N.BARNACLE, 3)
                + "".join(f'<circle cx="{x}" cy="{y}" r="{r}" fill="{N.BARNACLE_D}" stroke="{INK}" stroke-width="1.5"/>'
                          for x, y, r in ((40, 50, 10), (80, 46, 12), (64, 78, 11), (48, 80, 8), (86, 74, 9)))
                + f'<ellipse cx="64" cy="64" rx="18" ry="14" fill="{IRON_L}" opacity="0.35"/>')
        w = h = 128
    else:
        body = (G.shape(P, "M 20 90 Q 30 20 70 16 Q 120 24 118 90 Q 90 120 40 112 Z", CLAY, 3)
                + f'<path d="M 50 30 l 12 28 l -10 24 l 14 20" stroke="{INK}" stroke-width="3" fill="none"/>'
                + f'<path d="M 80 28 l -8 26 l 12 22" stroke="{SLAG}" stroke-width="3" fill="none"/>'
                + f'<path d="M 36 70 l 20 -8 l 8 18 l -22 8 Z" fill="{CLAY_D}" stroke="{INK}" stroke-width="2"/>')
        w = h = 128
    defs = "".join(P.defs.values())
    defs += (f'<filter id="paint" x="-10%" y="-10%" width="120%" height="120%">'
             f'<feTurbulence type="fractalNoise" baseFrequency="0.05" numOctaves="2" seed="{seed}" result="n"/>'
             f'<feDisplacementMap in="SourceGraphic" in2="n" scale="3" xChannelSelector="R" yChannelSelector="G" result="d"/>'
             f'<feTurbulence type="fractalNoise" baseFrequency="0.55" numOctaves="2" seed="{seed}" result="g"/>'
             f'<feColorMatrix in="g" type="matrix" values="0 0 0 0 0.05  0 0 0 0 0.05  0 0 0 0 0.08  0 0 0 -1.6 1.0" result="ga"/>'
             f'<feComposite in="ga" in2="d" operator="in" result="grain"/><feComposite in="grain" in2="d" operator="over"/></filter>')
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}"><defs>{defs}</defs>'
            f'<g filter="url(#paint)">{body}</g></svg>')


def party(S: Scene, x, y, s, flip=False, q=None) -> str:
    q = q or G.pose("idle", 1)
    d = -1 if flip else 1
    return S.char(G.stoker, x, y, s, q, flip) + S.char(G.kitchen_witch, x + d * 150 * s, y - 6, s * 0.97, G.pose("idle", 2), flip)


def foundry_floor_band(S: Scene, y) -> str:
    out = [f'<rect x="-20" y="{y}" width="{W + 40}" height="{H - y + 20}" fill="{S.lin([(0, IRON, 1), (1, IRON_D, 1)])}"/>']
    for k in range(20):
        out.append(f'<path d="M {-20 + k * 100} {y} L {-40 + k * 110} {H}" stroke="{IRON_D}" stroke-width="3" opacity="0.6"/>')
    return "".join(out)


def ring_of_sound(cx, cy, rx, ry, tilt) -> str:
    return "".join(f'<ellipse cx="{cx}" cy="{cy}" rx="{rx + k * 40}" ry="{ry + k * 10}" fill="none" stroke="{BONE}" stroke-width="{6 - k * 1.5}" '
                   f'opacity="{f(0.7 - k * 0.2)}" transform="rotate({tilt} {cx} {cy})"/>' for k in range(3))


def intro_01(S: Scene) -> str:
    """Foundries along a canal of locks, chimneys glowing orange, water steaming where slag is dumped."""
    b = [S.sky([(0, DUSK_V, 1), (0.5, DUSK_O, 1), (0.72, DUSK_Y, 1)])]
    b.append(S.glow(1300, 520, 520, SLAG, 0.45))
    for x, h in ((980, 340), (1140, 400), (1320, 360), (1500, 310), (1680, 280)):
        b.append(chimney(x, 560, h))
        b.append(S.steam(x, 560 - h - 16, 1.7, 0.3, 6))
    b.append(foundry_block(S, 860, 560, 180, 240, "#2A1A18") + foundry_block(S, 1600, 560, 200, 220, "#2A1A18"))
    b.append(S.water(590, 900, "#4A5A5A", "#1A1A26"))
    b.append(S.reflection(1300, 600, 900, SLAG, 160, 0.4))
    for x in (900, 1200, 1500):
        b.append(S.steam(x, 640, 1.8, 0.35, 6))
        b.append(f'<rect x="{x - 50}" y="560" width="100" height="50" fill="{IRON_D}"/>')
    b.append(foundry_floor_band(S, 880))
    b.append(S.lamp_post(90, 890, 280, True, 1.4))
    b.append(party(S, 280, 1040, 1.8))
    return S.render("".join(b), "#1A1020", 0.6)


def intro_02(S: Scene) -> str:
    """Foundrymen hauling a crucible barrow, eyes black, steam rising off them."""
    b = [S.sky([(0, "#0A0E18", 1), (1, "#2A1A18", 1)])]
    b.append(S.glow(960, 500, 600, SLAG, 0.35))
    b.append(f'<rect x="0" y="0" width="{W}" height="780" fill="#1A1418"/>')
    b.append(foundry_block(S, 80, 780, 280, 400) + foundry_block(S, 1560, 780, 280, 380))
    b.append(foundry_floor_band(S, 780))
    for x, s, fl in ((520, 1.6, False), (780, 1.55, True), (1180, 1.6, False)):
        b.append(S.silhouette(N.slag_hauler, x, 820, s, G.pose("move", 1), fl))
        b.append(f'<ellipse cx="{x}" cy="{820 - 160 * s}" rx="6" ry="4" fill="#05080C"/>')
    b.append(S.char(N.slag_hauler, 960, 1040, 2.4, G.pose("move", 2)))
    b.append(S.steam(960, 780, 1.6, 0.3, 5))
    return S.render("".join(b), "#06080C", 0.7)


def intro_03(S: Scene) -> str:
    """Barnacled things clinging to the lock gates, hammering plates onto a Lamprey's back."""
    b = [S.sky([(0, "#05080F", 1), (0.6, NIGHT1, 1), (1, "#22304A", 1)])]
    b.append(S.stars(80, 400))
    b.append(S.water(500, 900, "#1E3240", NIGHT0))
    b.append(f'<rect x="200" y="180" width="1520" height="520" fill="{IRON_D}" stroke="{INK}" stroke-width="8"/>')
    for x in range(240, 1680, 80):
        b.append(f'<rect x="{x}" y="200" width="16" height="480" fill="{IRON}"/>')
    b.append(S.char(N.riveter, 620, 780, 2.2, G.pose("attack", 2)))
    b.append(S.char(N.riveter, 1280, 800, 2.0, G.pose("attack", 1), True))
    b.append(S.char(G.lamprey, 960, 900, 2.0, G.pose("idle", 1)))
    b.append(f'<rect x="900" y="760" width="50" height="28" rx="3" fill="{IRON_L}" stroke="{INK}" stroke-width="2"/>')
    b.append(foundry_floor_band(S, 900))
    return S.render("".join(b), "#03060C", 0.7)


def intro_04(S: Scene) -> str:
    """The casting pit: a mould the height of a house, and from inside it, a low hum."""
    b = [S.sky([(0, "#05080F", 1), (0.6, "#1A1218", 1), (1, "#3A2218", 1)])]
    b.append(S.glow(960, 700, 700, SLAG, 0.45))
    b.append(f'<rect x="0" y="0" width="{W}" height="700" fill="#141018"/>')
    b.append(f'<ellipse cx="960" cy="860" rx="520" ry="90" fill="#1A100C"/>'
             f'<ellipse cx="960" cy="840" rx="460" ry="70" fill="{SLAG_D}"/>')
    b.append(S.char(N.unrung, 960, 980, 2.6, G.pose("idle", 1)))
    b.append(ring_of_sound(960, 520, 280, 50, 0))
    b.append(S.steam(800, 780, 1.8, 0.3, 5) + S.steam(1120, 780, 1.8, 0.3, 5))
    b.append(party(S, 280, 1060, 1.5))
    return S.render("".join(b), "#08060A", 0.7)


def outro_01(S: Scene) -> str:
    """The Unrung cooled and cracked in the quench tank, steam drifting."""
    b = [S.sky([(0, "#14101A", 1), (1, "#2A2420", 1)])]
    b.append(f'<rect width="{W}" height="{H}" fill="#1A1818"/>')
    b.append(S.glow(960, 400, 500, LAMP, 0.25))
    b.append(f'<ellipse cx="960" cy="820" rx="480" ry="100" fill="#1A3A44" stroke="{IRON}" stroke-width="10"/>'
             f'<ellipse cx="960" cy="800" rx="420" ry="70" fill="#2A5A66"/>')
    b.append(S.char(N.unrung_phase2, 960, 980, 2.5, G.pose("down", 2)))
    b.append(S.steam(860, 760, 2.0, 0.35, 6) + S.steam(1060, 760, 2.0, 0.35, 6))
    b.append(party(S, 280, 1060, 1.6, q=G.pose("idle", 0)))
    return S.render("".join(b), "#0A0808", 0.6)


def outro_02(S: Scene) -> str:
    """Across the city, the Constant's tower: its bell swinging, and for the first time, missing a beat."""
    b = [S.sky([(0, "#05080F", 1), (0.6, NIGHT1, 1), (1, "#22304A", 1)])]
    b.append(S.stars(160, 560))
    b.append(S.skyline(640, 80, 220, "#0C1220", 0.12))
    b.append(f'<path d="M 900 700 L 920 220 L 960 170 L 1000 220 L 1020 700 Z" fill="#0A0E18"/>'
             f'<rect x="938" y="280" width="44" height="40" fill="{LAMP}" opacity="0.6"/>')
    b.append(S.big_bell(960, 300, 90, "#9A7A3A"))
    b.append(ring_of_sound(960, 300, 420, 90, 0))
    b.append(f'<path d="M 700 280 L 1220 280" stroke="#8A2A2A" stroke-width="3" stroke-dasharray="12 10" opacity="0.7"/>')
    b.append(S.water(700, 900, "#22384A", NIGHT0))
    b.append(foundry_floor_band(S, 900))
    b.append(party(S, 400, 1060, 1.8))
    return S.render("".join(b), "#03060C", 0.7)


def outro_03(S: Scene) -> str:
    """On the tower's steps, a choir in grey robes, and at their head a man with a conductor's baton and a ruined throat."""
    b = [S.sky([(0, "#0A0E18", 1), (0.6, "#1E2238", 1), (1, "#3A3040", 1)])]
    b.append(f'<path d="M 860 200 L 880 80 L 1040 80 L 1060 200 Z" fill="#0A0E18"/>')
    for k in range(6):
        y = 360 + k * 90
        b.append(f'<rect x="{200 - k * 20}" y="{y}" width="{W}" height="90" fill="{STONE if k % 2 else "#4A4E58"}" stroke="{STONE_D}" stroke-width="3"/>')
    # choir silhouettes
    for x, s in ((520, 1.6), (700, 1.7), (1220, 1.7), (1400, 1.6)):
        b.append(f'<g transform="translate({x} {780}) scale({s})">'
                 f'<path d="M -28 0 Q -32 -120 -18 -176 Q 0 -190 18 -176 Q 32 -120 28 0 Z" fill="#8E9298"/>'
                 f'<path d="M -20 -174 Q 0 -224 20 -174 Z" fill="#5E6268"/></g>')
    # the Precentor: grey cassock, baton, ruined throat
    b.append(f'<g transform="translate(960 860) scale(2.2)">'
             f'<path d="M -30 -150 Q 0 -164 30 -150 L 40 -10 Q 0 0 -40 -10 Z" fill="#6A6E74" stroke="{INK}" stroke-width="3"/>'
             f'<circle cx="0" cy="-178" r="18" fill="#C9C2B6" stroke="{INK}" stroke-width="2"/>'
             f'<path d="M -8 -168 Q 0 -150 10 -166" stroke="#4A2020" stroke-width="4" fill="none"/>'
             f'<path d="M 16 -150 L 48 -210" stroke="#C9A04A" stroke-width="5" stroke-linecap="round"/>'
             f'<circle cx="50" cy="-214" r="5" fill="#8A7040"/></g>')
    return S.render("".join(b), "#06080C", 0.7)


def half_drowned_unhooded(P, q):
    """The Half-Drowned with the hood pulled back, offering a hand."""
    body = G.the_half_drowned(P, dict(q, reach=0.05))
    # hood pulled back off the pale head, hanging behind the drowned shoulder
    hood = (
        f'<path d="M -6 -176 Q 10 -236 46 -186 Q 30 -162 -2 -168 Z" fill="#2A2F5A" stroke="{INK}" stroke-width="2.8"/>'
        f'<path d="M 34 -178 Q 68 -136 48 -96 Q 36 -108 40 -150 Z" fill="#2A2F5A" stroke="{INK}" stroke-width="2.4"/>'
        f'<path d="M -16 -154 Q -38 -118 -20 -88" stroke="#1A1E3A" stroke-width="8" fill="none" stroke-linecap="round"/>'
    )
    # offered human hand toward the party (local +x after the panel flip)
    hand = (
        f'<path d="M 8 -96 L 62 -84" stroke="#2A2F5A" stroke-width="11" stroke-linecap="round"/>'
        f'<circle cx="70" cy="-82" r="10" fill="#B9BFB0" stroke="{INK}" stroke-width="2.2"/>'
    )
    return body + hood + hand


def outro_04(S: Scene) -> str:
    """The hooded figure taking off their hood: the Half-Drowned, offering the party their hand."""
    b = [S.sky([(0, "#05080F", 1), (0.7, NIGHT1, 1), (1, "#2A3248", 1)])]
    b.append(S.stars(90, 420))
    b.append(S.moon(380, 200, 70))
    b.append(foundry_block(S, 1400, 700, 240, 340, "#0E1220") + foundry_block(S, 1640, 700, 200, 280, "#0E1220"))
    b.append(S.water(700, 860, "#1E3240", NIGHT0))
    b.append(foundry_floor_band(S, 860))
    b.append(S.lamp_post(200, 870, 280, True, 1.4))
    b.append(S.char(half_drowned_unhooded, 1280, 1040, 2.3, G.pose("idle", 1), True))
    b.append(S.char(G.kitchen_witch, 620, 1040, 2.1, G.pose("idle", 1)))
    b.append(S.char(G.stoker, 360, 1060, 2.0, G.pose("idle", 3)))
    b.append(f'<g filter="url(#fog)"><ellipse cx="960" cy="820" rx="1100" ry="50" fill="#8AA0A8" opacity="0.18"/></g>')
    return S.render("".join(b), "#03060C", 0.7)


PANELS = {"intro_01": intro_01, "intro_02": intro_02, "intro_03": intro_03, "intro_04": intro_04,
          "outro_01": outro_01, "outro_02": outro_02, "outro_03": outro_03, "outro_04": outro_04}


def groups() -> set[str]:
    if "--only" in sys.argv:
        return set(sys.argv[sys.argv.index("--only") + 1].split(","))
    return {"tiles", "backdrop", "props", "intro", "outro"}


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
    if "props" in g:
        job("barnacle_shell", prop_svg("barnacle_shell", 330), f"{ART_DIR}/barnacle_shell.png", 128, 128)
        job("mould_crack", prop_svg("mould_crack", 331), f"{ART_DIR}/mould_crack.png", 128, 128)
    for k, (name, fn) in enumerate(PANELS.items()):
        if name.split("_")[0] in g:
            job(name, fn(Scene(340 + k)), f"{STORY_DIR}/{name}.png", W, H)
    return out


def finish() -> None:
    from PIL import Image
    for p in [ROOT / f"{STORY_DIR}/{n}.png" for n in PANELS] + [ROOT / f"{ART_DIR}/backdrop.png"]:
        if p.exists():
            im = Image.open(p).convert("RGB")
            im.quantize(256, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.FLOYDSTEINBERG).save(p, optimize=True)
    print("story panels and backdrop quantised")


def b64(path: Path) -> str:
    mime = "image/svg+xml" if path.suffix == ".svg" else "image/png"
    return f"data:{mime};base64," + base64.b64encode(path.read_bytes()).decode()


def mockup_svg() -> str:
    MW, MH = 1920, 1400
    z = 0.5
    hw, hh = 256 * z, 296 * z
    ox, oy = 384, 520
    layout = [
        "WWWWWWWWW",
        "FFFSFFLFF",
        "FGFGFFFGF",
        "FFFFSFFFF",
        "LLFFFFFFL",
    ]
    tiles = {"F": "foundry_floor", "W": "steaming_canal", "S": "slag_tile", "G": "foundry_wall", "L": "lock_gate"}
    out = [f'<rect width="{MW}" height="{MH}" fill="#0E1420"/>',
           f'<image href="{b64(ROOT / ART_DIR / "backdrop.png")}" x="0" y="0" width="{MW}" height="1080" opacity="0.95"/>']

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

    unit("assets/sprites/enemies/unrung/unrung_idle_0.png", 4, 0, True)
    unit("assets/sprites/enemies/slag_hauler/slag_hauler_idle_1.png", 6, 2)
    unit("assets/sprites/enemies/riveter/riveter_idle_0.png", 1, 3)
    unit("assets/sprites/enemies/kiln_toad/kiln_toad_idle_2.png", 7, 3)
    unit("assets/sprites/heroes/stoker/stoker_idle_0.png", 3, 3)
    unit("assets/sprites/heroes/kitchen_witch/kitchen_witch_idle_1.png", 2, 2)
    lab = 'font-family="Atkinson Hyperlegible, sans-serif" font-size="20" fill="#E6E0D2"'
    out.append(f'<text x="24" y="1112" {lab} font-weight="bold">Night 4: the Foundry Locks</text>')
    for k, name in enumerate(("unrung", "unrung_phase2")):
        out.append(f'<image href="{b64(ROOT / f"assets/sprites/enemies/unrung/{name}_idle_0.png")}" x="{24 + k * 200}" y="1120" width="192" height="222"/>')
    wind = [("slag_hauler", "slag_hauler_charge"), ("riveter", "riveter_hammer"), ("kiln_toad", "kiln_toad_vent"),
            ("unrung", "unrung_mould_pour"), ("unrung_phase2", "unrung_near_ring")]
    for k, (fr, iid) in enumerate(wind):
        big = fr.startswith("unrung")
        p = ROOT / f"assets/sprites/{N.folder(fr)}/windups/{fr}_{iid}_1.png"
        w_, h_ = (160, 185) if big else (112, 130)
        out.append(f'<image href="{b64(p)}" x="{440 + k * 130}" y="{1140 + (0 if big else 40)}" width="{w_}" height="{h_}"/>')
    for k, name in enumerate(list(PANELS)):
        x, y = 1180 + (k % 4) * 180, 1110 + (k // 4) * 130
        out.append(f'<image href="{b64(ROOT / STORY_DIR / (name + ".png"))}" x="{x}" y="{y}" width="170" height="96" preserveAspectRatio="none"/>')
    out.append(f'<text x="1180" y="1104" {lab}>Story: intro 1-4, outro 1-4</text>')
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
