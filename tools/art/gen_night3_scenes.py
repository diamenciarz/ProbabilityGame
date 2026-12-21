"""Night 3 (the Chancery Cut) scenes: arena tiles, the backdrop, Indemnity padlock and red-tape tether,
the story panels and the mockup (art guide section 39, docs/campaign/nights-2-5.md section 3).

Run: python3 tools/art/gen_night3_scenes.py && node tools/art/render_batch.js /tmp/bb_night3_scenes/jobs.json
     python3 tools/art/gen_night3_scenes.py --finish   (quantises the story panels and backdrop; after rendering)
     python3 tools/art/gen_night3_scenes.py --mockup && node tools/art/render_batch.js /tmp/bb_night3_scenes/mockup.json
         (docs/art/mockups/night3_chancery_cut.png; needs the sprites, tiles and panels rendered first)
     Add `--only tiles,backdrop,props,intro,outro` to the first command to redo only those groups.

- Tiles: assets/tiles/night3/<name>.png, 256 x 296 hex canvas at 2x (pointy-top hex centred at (128, 148); draw at 0.5).
- Backdrop: assets/art/night3/backdrop.png, 1920 x 1080.
- Props: indemnity_padlock.png (256 x 256) and red_tape_tether.png (512 x 64), 2x art.
- Story: assets/story/night3/intro_01..04.png and outro_01..04.png, 1920 x 1080, no text.
"""
from __future__ import annotations

import base64
import json
import sys
from pathlib import Path

import gen_sprites as G
import gen_night3_sprites as N
from gen_story import (BONE, BRASS, H, INK, LAMP, NIGHT0, NIGHT1, STONE, STONE_D, W, Scene)
from svgkit import ROOT, f

TMP = Path("/tmp/bb_night3_scenes")
TILE_DIR = "assets/tiles/night3"
ART_DIR = "assets/art/night3"
STORY_DIR = "assets/story/night3"
MOCKUP = "docs/art/mockups/night3_chancery_cut.png"
TILES = ["exchange_floor", "chancery_canal", "ledger_wall", "counting_house"]
PROPS = ["indemnity_padlock", "red_tape_tether"]
INTRO, OUTRO = 4, 4
HEX = "128,4 252.71,76 252.71,220 128,292 3.29,220 3.29,76"
MARBLE, MARBLE_D, MARBLE_L = "#6A6E78", "#3A3E48", "#9AA0AA"
SLATE = "#2A3140"
CANAL = "#05080C"
LEDGER, LEDGER_D = N.LEDGER, N.LEDGER_D
TAPE = N.TAPE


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


def tile_exchange_floor() -> str:
    out = [f'<rect width="256" height="296" fill="{SLATE}"/>']
    for i, y in enumerate(range(20, 280, 36)):
        c = MARBLE if i % 2 == 0 else MARBLE_D
        out.append(f'<rect x="8" y="{y}" width="240" height="32" fill="{c}"/>')
        out.append(f'<path d="M 12 {y + 8} L 240 {y + 10}" stroke="{MARBLE_L}" stroke-width="1.5" opacity="0.35"/>')
    for x, y in ((70, 90), (160, 150), (110, 210)):
        out.append(f'<ellipse cx="{x}" cy="{y}" rx="18" ry="6" fill="#1A2030" opacity="0.35"/>')
    return "".join(out)


def tile_chancery_canal() -> str:
    out = [f'<rect width="256" height="296" fill="{CANAL}"/>',
           f'<rect x="0" y="0" width="256" height="296" fill="#0A1018" opacity="0.6"/>']
    for k, (x, y, w) in enumerate(((20, 70, 90), (120, 110, 100), (40, 170, 120), (140, 220, 80))):
        out.append(f'<path d="M {x} {y} q {w / 2} -4 {w} 0" stroke="#1A3040" stroke-width="3" fill="none" opacity="0.7"/>')
    out.append(f'<path d="M 0 40 L 256 40 M 0 250 L 256 250" stroke="#2A3140" stroke-width="10"/>')
    return "".join(out)


def tile_ledger_wall() -> str:
    out = [tile_exchange_floor()]
    for row, y in enumerate((70, 130, 190)):
        for k, x in enumerate((40, 100, 160)):
            c = ("#5A4A38", "#4A3A2C", "#6A5844")[(row + k) % 3]
            out.append(f'<rect x="{x}" y="{y}" width="52" height="48" rx="3" fill="{c}" stroke="#1A1410" stroke-width="2"/>'
                       f'<path d="M {x + 8} {y + 12} l 36 0 M {x + 8} {y + 22} l 30 0 M {x + 8} {y + 32} l 34 0" stroke="#C8B898" stroke-width="1.5" opacity="0.6"/>')
    out.append(f'<path d="M 20 50 L 236 50" stroke="{BRASS}" stroke-width="8"/>'
               f'<path d="M 20 46 L 236 46" stroke="#E8CB86" stroke-width="2" opacity="0.6"/>')
    for x in (40, 128, 216):
        out.append(f'<circle cx="{x}" cy="50" r="5" fill="{BRASS}" stroke="#3A2B14" stroke-width="1.5"/>')
    return "".join(out)


def tile_counting_house() -> str:
    out = [tile_exchange_floor()]
    out.append(f'<rect x="48" y="70" width="160" height="170" fill="#3A342C" stroke="#1A1410" stroke-width="4"/>'
               f'<path d="M 40 70 L 128 28 L 216 70 Z" fill="#2A2420" stroke="#1A1410" stroke-width="3"/>'
               f'<rect x="108" y="150" width="40" height="90" fill="#1A1410"/>'
               f'<rect x="64" y="96" width="28" height="36" fill="{LAMP}" opacity="0.7"/>'
               f'<rect x="164" y="96" width="28" height="36" fill="{LAMP}" opacity="0.55"/>'
               f'<rect x="118" y="40" width="20" height="16" fill="{BRASS}"/>')
    return "".join(out)


TILE_DRAW = {"exchange_floor": tile_exchange_floor, "chancery_canal": tile_chancery_canal,
             "ledger_wall": tile_ledger_wall, "counting_house": tile_counting_house}


def padlock_svg(seed: int) -> str:
    P = G.Paint()
    body = (G.shape(P, "M 78 120 L 178 120 L 186 210 L 70 210 Z", BRASS, 4)
            + f'<path d="M 96 120 L 96 88 Q 128 52 160 88 L 160 120" fill="none" stroke="{P(BRASS)}" stroke-width="16"/>'
            + f'<circle cx="128" cy="164" r="14" fill="#1A1410"/><rect x="122" y="164" width="12" height="22" fill="#1A1410"/>'
            + f'<path d="M 88 140 L 168 140" stroke="#E8CB86" stroke-width="3" opacity="0.5"/>')
    defs = "".join(P.defs.values())
    defs += (f'<filter id="paint" x="-10%" y="-10%" width="120%" height="120%">'
             f'<feTurbulence type="fractalNoise" baseFrequency="0.04" numOctaves="2" seed="{seed}" result="n"/>'
             f'<feDisplacementMap in="SourceGraphic" in2="n" scale="3" xChannelSelector="R" yChannelSelector="G" result="d"/>'
             f'<feTurbulence type="fractalNoise" baseFrequency="0.55" numOctaves="2" seed="{seed}" result="g"/>'
             f'<feColorMatrix in="g" type="matrix" values="0 0 0 0 0.05  0 0 0 0 0.05  0 0 0 0 0.08  0 0 0 -1.6 1.0" result="ga"/>'
             f'<feComposite in="ga" in2="d" operator="in" result="grain"/><feComposite in="grain" in2="d" operator="over"/></filter>')
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="256" height="256" viewBox="0 0 256 256"><defs>{defs}</defs>'
            f'<g filter="url(#paint)">{body}</g></svg>')


def tape_svg(seed: int) -> str:
    body = (f'<rect x="0" y="18" width="512" height="28" fill="{TAPE}"/>'
            f'<path d="M 0 22 Q 64 14 128 22 T 256 22 T 384 22 T 512 22" stroke="#E07070" stroke-width="3" fill="none" opacity="0.7"/>'
            f'<path d="M 0 40 Q 64 48 128 40 T 256 40 T 384 40 T 512 40" stroke="#7A1E1E" stroke-width="3" fill="none" opacity="0.7"/>'
            + "".join(f'<path d="M {x} 18 L {x + 8} 46" stroke="#8A2020" stroke-width="1.5" opacity="0.45"/>' for x in range(0, 512, 24)))
    defs = (f'<filter id="paint" x="0" y="0" width="100%" height="100%">'
            f'<feTurbulence type="fractalNoise" baseFrequency="0.05" numOctaves="2" seed="{seed}" result="n"/>'
            f'<feDisplacementMap in="SourceGraphic" in2="n" scale="2" xChannelSelector="R" yChannelSelector="G"/></filter>')
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="512" height="64" viewBox="0 0 512 64"><defs>{defs}</defs>'
            f'<g filter="url(#paint)">{body}</g></svg>')


def counting_house_facade(S: Scene, x, base, w, h, lean=0.0) -> str:
    top = base - h
    return (f'<g transform="rotate({f(lean)} {f(x + w / 2)} {f(base)})">'
            f'<rect x="{f(x)}" y="{f(top)}" width="{f(w)}" height="{f(h)}" fill="#1A1820"/>'
            f'<path d="M {f(x - 6)} {f(top)} L {f(x + w / 2)} {f(top - 28)} L {f(x + w + 6)} {f(top)} Z" fill="#14121A"/>'
            + "".join(f'<rect x="{f(x + 16 + (k % 3) * (w / 3.4))}" y="{f(top + 24 + (k // 3) * 42)}" width="18" height="26" fill="{LAMP}" opacity="{f(0.45 + 0.3 * (k % 2))}"/>'
                      for k in range(9))
            + "</g>")


def backdrop(S: Scene) -> str:
    b = [S.sky([(0, "#070B14", 1), (0.5, NIGHT1, 1), (1, "#1A2030", 1)])]
    b.append(S.stars(90, 340))
    b.append(S.moon(280, 150, 48))
    b.append(S.skyline(520, 70, 160, "#12141C", 0.08))
    # counting-houses leaning over the straight black canal
    b.append(counting_house_facade(S, 40, 700, 220, 340, -4))
    b.append(counting_house_facade(S, 250, 700, 180, 280, -2))
    b.append(counting_house_facade(S, 1480, 700, 200, 320, 3))
    b.append(counting_house_facade(S, 1700, 700, 190, 270, 5))
    # the Exchange at centre: clock and brass Closing Bell silhouette
    b.append(f'<rect x="700" y="280" width="520" height="420" fill="#16141C"/>'
             f'<path d="M 680 280 L 960 160 L 1240 280 Z" fill="#100E16"/>'
             f'<circle cx="960" cy="340" r="54" fill="#2A2830" stroke="{BRASS}" stroke-width="6"/>'
             f'<path d="M 960 340 L 960 310 M 960 340 L 984 352" stroke="{BONE}" stroke-width="4"/>')
    b.append(S.big_bell(960, 400, 90, "#9A7A3A"))
    b.append(S.glow(960, 430, 180, LAMP, 0.25))
    # the straight black canal
    b.append(f'<rect x="0" y="700" width="{W}" height="160" fill="{CANAL}"/>'
             f'<path d="M 0 700 L {W} 700" stroke="#2A3140" stroke-width="10"/>')
    b.append(S.reflection(960, 710, 820, LAMP, 40, 0.35))
    b.append(f'<rect x="0" y="860" width="{W}" height="{H - 860}" fill="{S.lin([(0, "#1A1C22", 1), (1, "#0A0C10", 1)])}"/>')
    b.append(f'<g filter="url(#fog)"><ellipse cx="960" cy="700" rx="1100" ry="50" fill="#8AA0A8" opacity="0.12"/></g>')
    return S.render("".join(b), "#05070C", 0.65)


def party(S: Scene, x, y, s, flip=False, q=None) -> str:
    q = q or G.pose("idle", 1)
    d = -1 if flip else 1
    return S.char(G.stoker, x, y, s, q, flip) + S.char(G.kitchen_witch, x + d * 150 * s, y - 6, s * 0.97, G.pose("idle", 2), flip)


def canal_street(S: Scene, y) -> str:
    return (f'<rect x="0" y="{y}" width="{W}" height="{H - y}" fill="#1A1C22"/>'
            f'<rect x="0" y="{y + 80}" width="{W}" height="90" fill="{CANAL}"/>'
            f'<path d="M 0 {y} L {W} {y}" stroke="#3A3E48" stroke-width="6"/>')


def intro_01(S: Scene) -> str:
    """Counting-houses leaning over a straight, black canal; clerks' windows lit late."""
    b = [S.sky([(0, "#070B14", 1), (0.6, NIGHT1, 1), (1, "#1A2230", 1)])]
    b.append(S.stars(80, 300))
    b.append(counting_house_facade(S, 80, 780, 280, 420, -6))
    b.append(counting_house_facade(S, 400, 780, 240, 360, -3))
    b.append(counting_house_facade(S, 1280, 780, 250, 400, 4))
    b.append(counting_house_facade(S, 1560, 780, 260, 340, 6))
    b.append(canal_street(S, 780))
    b.append(S.lamp_post(960, 800, 260, True, 1.3))
    return S.render("".join(b), "#03060C", 0.7)


def intro_02(S: Scene) -> str:
    """Inside the Exchange: a trading floor, a brass bell over the clock, ledgers stacked to the ceiling."""
    b = [f'<rect width="{W}" height="{H}" fill="#1A1814"/>']
    b.append(S.glow(960, 280, 500, LAMP, 0.3))
    b.append(f'<rect x="0" y="780" width="{W}" height="300" fill="#2A2C32"/>')
    for x in range(40, 1900, 90):
        for y in range(80, 520, 70):
            b.append(f'<rect x="{x}" y="{y}" width="70" height="58" fill="#4A3A2C" stroke="#1A1410" stroke-width="2"/>')
    b.append(f'<circle cx="960" cy="220" r="70" fill="#2A2830" stroke="{BRASS}" stroke-width="8"/>'
             f'<path d="M 960 220 L 960 180 M 960 220 L 990 236" stroke="{BONE}" stroke-width="5"/>')
    b.append(S.big_bell(960, 300, 110, "#B08D46"))
    b.append(party(S, 420, 1040, 1.7))
    return S.render("".join(b), "#0A0806", 0.6)


def intro_03(S: Scene) -> str:
    """Two clerks walking in step, a ribbon of red tape stretched between them, through a crowd."""
    b = [S.sky([(0, "#0A0E18", 1), (0.7, "#1A2030", 1), (1, "#2A2830", 1)])]
    b.append(counting_house_facade(S, 60, 760, 300, 380, -3))
    b.append(counting_house_facade(S, 1560, 760, 280, 340, 3))
    b.append(canal_street(S, 760))
    q = G.pose("move", 1)
    b.append(S.char(N.witness_clerk, 700, 980, 2.2, q))
    b.append(S.char(N.witness_clerk, 1220, 980, 2.2, q, True))
    b.append(f'<path d="M 760 860 L 1160 860" stroke="{TAPE}" stroke-width="10"/>')
    b.append(S.char(G.stoker, 400, 1040, 1.6, G.pose("idle", 0)))
    b.append(S.char(G.kitchen_witch, 1500, 1040, 1.55, G.pose("idle", 2), True))
    return S.render("".join(b), "#04060C", 0.65)


def intro_04(S: Scene) -> str:
    """A bailiff carrying off a lamp-post, a house's front door under his other arm."""
    b = [S.sky([(0, "#080C14", 1), (0.65, NIGHT1, 1), (1, "#22202A", 1)])]
    b.append(counting_house_facade(S, 200, 800, 360, 420, -2))
    b.append(canal_street(S, 800))
    b.append(S.char(N.repossessor, 1100, 1020, 2.4, G.pose("move", 1)))
    b.append(f'<rect x="1280" y="860" width="90" height="140" fill="#3A2A1C" stroke="#1A1410" stroke-width="4"/>'
             f'<circle cx="1354" cy="930" r="6" fill="{BRASS}"/>')
    b.append(party(S, 360, 1060, 1.6, q=G.pose("idle", 1)))
    return S.render("".join(b), "#04060C", 0.7)


def outro_01(S: Scene) -> str:
    """The Exchange floor, quiet, ledgers everywhere; the Closing Bell lies cracked among them."""
    b = [f'<rect width="{W}" height="{H}" fill="#141210"/>']
    b.append(S.glow(960, 400, 600, LAMP, 0.2))
    b.append(f'<rect x="0" y="760" width="{W}" height="320" fill="#2A2C32"/>')
    for x, y in ((200, 820), (480, 860), (900, 800), (1300, 850), (1600, 830)):
        b.append(f'<rect x="{x}" y="{y}" width="120" height="40" fill="#4A3A2C" stroke="#1A1410" stroke-width="2" transform="rotate(-8 {x} {y})"/>')
    b.append(f'<g transform="translate(960 780) rotate(18)">{S.big_bell(0, 0, 140, "#8A7040")}</g>')
    b.append(f'<path d="M 940 820 l 20 40 l -16 30" stroke="#4F8A3A" stroke-width="5" fill="none"/>')
    b.append(party(S, 380, 1040, 1.6))
    return S.render("".join(b), "#080604", 0.65)


def outro_02(S: Scene) -> str:
    """The party reading a ledger by lamplight: one line circled in red ink."""
    b = [f'<rect width="{W}" height="{H}" fill="#1A1410"/>']
    b.append(S.glow(960, 500, 500, LAMP, 0.4))
    b.append(f'<rect x="560" y="280" width="800" height="560" rx="8" fill="#DCD2B8" stroke="#6A5A46" stroke-width="6"/>')
    for k in range(12):
        b.append(f'<path d="M 620 {340 + k * 38} L 1300 {340 + k * 38}" stroke="#3A3028" stroke-width="2"/>')
    b.append(f'<ellipse cx="980" cy="568" rx="220" ry="28" fill="none" stroke="#C43A3A" stroke-width="6"/>')
    b.append(party(S, 280, 1040, 1.7, q=G.pose("idle", 1)))
    b.append(S.lamp_post(1500, 900, 280, True, 1.2))
    return S.render("".join(b), "#0A0806", 0.6)


def outro_03(S: Scene) -> str:
    """The Foundry Locks at night: furnaces lit, and in the casting pit, something glowing and bell-shaped."""
    b = [S.sky([(0, "#0A0608", 1), (0.5, "#2A1410", 1), (1, "#4A2010", 1)])]
    b.append(S.stars(40, 240, 0.4))
    for x, h in ((180, 280), (520, 340), (1400, 300), (1720, 260)):
        b.append(f'<rect x="{x}" y="{700 - h}" width="160" height="{h}" fill="#1A1010"/>'
                 f'<rect x="{x + 40}" y="{700 - h + 40}" width="40" height="50" fill="#E07030" opacity="0.8"/>')
    b.append(S.glow(960, 720, 280, "#E07030", 0.45))
    b.append(f'<ellipse cx="960" cy="820" rx="220" ry="50" fill="#2A1410"/>')
    b.append(S.big_bell(960, 620, 160, "#C9A04A"))
    b.append(S.glow(960, 700, 160, "#F2C26B", 0.5))
    b.append(f'<rect x="0" y="860" width="{W}" height="220" fill="#1A1010"/>')
    b.append(party(S, 360, 1040, 1.5))
    return S.render("".join(b), "#080404", 0.7)


def outro_04(S: Scene) -> str:
    """A young notary in ink-stained cuffs stepping out of the Exchange's shadow, her quill already moving."""
    b = [S.sky([(0, "#070B14", 1), (0.7, NIGHT1, 1), (1, "#1A2030", 1)])]
    b.append(counting_house_facade(S, 1100, 820, 520, 520, 0))
    b.append(f'<rect x="1180" y="520" width="200" height="300" fill="#05070C"/>')
    b.append(canal_street(S, 820))
    b.append(S.char(G.notary_of_the_deep, 1280, 1040, 2.3, G.pose("idle", 1)))
    b.append(party(S, 360, 1060, 1.6, q=G.pose("idle", 0)))
    b.append(S.lamp_post(900, 840, 260, True, 1.2))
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
        job("padlock", padlock_svg(330), f"{ART_DIR}/indemnity_padlock.png", 256, 256)
        job("tape", tape_svg(331), f"{ART_DIR}/red_tape_tether.png", 512, 64)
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
        "LLLLLLLLL",
        "FFF C FFF",
        "FFFHFFFFF",
        "FFFFFFFFF",
        "CCFFFFFCC",
    ]
    # spaces in layout? I used spaces. Fix: use letters only.
    layout = [
        "LLLLLLLLL",
        "FFFHCFFFF",
        "FFFFFFFFF",
        "FFFFFFFFF",
        "CCFFFFFCC",
    ]
    tiles = {"L": "ledger_wall", "F": "exchange_floor", "C": "chancery_canal", "H": "counting_house"}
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

    unit("assets/sprites/enemies/auditor/auditor_idle_0.png", 4, 0, True)
    # Indemnity padlock over the boss
    px, py = centre(4, 0)
    out.append(f'<image href="{b64(ROOT / ART_DIR / "indemnity_padlock.png")}" x="{f(px + 40)}" y="{f(py - 160)}" width="64" height="64"/>')
    # Witness pair with red tape
    unit("assets/sprites/enemies/witness_clerk/witness_clerk_idle_1.png", 1, 2)
    unit("assets/sprites/enemies/witness_clerk/witness_clerk_idle_1.png", 3, 2)
    t1, t2 = centre(1, 2), centre(3, 2)
    out.append(f'<image href="{b64(ROOT / ART_DIR / "red_tape_tether.png")}" x="{f(t1[0])}" y="{f(t1[1] - 70)}" width="{f(t2[0] - t1[0])}" height="24"/>')
    unit("assets/sprites/enemies/repossessor/repossessor_idle_0.png", 7, 2)
    unit("assets/sprites/enemies/galley_press/galley_press_idle_0.png", 6, 3)
    unit("assets/sprites/heroes/stoker/stoker_idle_0.png", 3, 3)
    unit("assets/sprites/heroes/kitchen_witch/kitchen_witch_idle_1.png", 2, 3)
    lab = 'font-family="Atkinson Hyperlegible, sans-serif" font-size="20" fill="#E6E0D2"'
    out.append(f'<text x="24" y="1112" {lab} font-weight="bold">Night 3: the Chancery Cut</text>')
    for k, name in enumerate(("auditor", "auditor_phase2")):
        out.append(f'<image href="{b64(ROOT / f"assets/sprites/enemies/auditor/{name}_idle_0.png")}" x="{24 + k * 200}" y="1120" width="192" height="222"/>')
    wind = [("witness_clerk", "witness_tape_line"), ("repossessor", "repossessor_foreclose"),
            ("galley_press", "galley_press_type_line"), ("auditor", "auditor_cosign")]
    for k, (fr, iid) in enumerate(wind):
        big = fr.startswith("auditor")
        p = ROOT / f"assets/sprites/{N.folder(fr)}/windups/{fr}_{iid}_1.png"
        w_, h_ = (192, 222) if big else (128, 148)
        out.append(f'<image href="{b64(p)}" x="{460 + k * 150}" y="{1120 + (0 if big else 60)}" width="{w_}" height="{h_}"/>')
    for k, name in enumerate(list(PANELS)):
        x, y = 1100 + (k % 4) * 200, 1100 + (k // 4) * 140
        out.append(f'<image href="{b64(ROOT / STORY_DIR / (name + ".png"))}" x="{x}" y="{y}" width="190" height="107" preserveAspectRatio="none"/>')
    out.append(f'<text x="1100" y="1096" {lab}>Story: intro 1-4, outro 1-4</text>')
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
