"""Card element badges: one small badge per element, for the card frame corner.

Run: python3 tools/art/gen_element_badges.py            (badges and the mockup HTML)
     python3 tools/art/gen_element_badges.py --render   (also renders the mockup PNG with node tools/art/render.js)

- Badges: res://assets/ui/hud/cards/elements/<element id>.svg, 96 x 96, one per
  ElementData id in data/elements/. Draw it into AssetLookup.CARD_ELEMENT_RECTS
  (48 x 48 in 2x frame pixels, so 24 px on a 150 x 210 card). A brass-rimmed
  coin filled with the element's signature colour (art guide 4.3) with the
  element icon cut in Ink, or in Bone for the three dark elements (Ink, Rust,
  Ferment), so the icon reads by shape in greyscale. Crisp SVG: no filters, no
  <text>.
- A card's elements come from its effects (CardData.effects[].element), in
  order, without repeats: AssetLookup.card_elements(card).
- Mockup: docs/art/mockups/element_badges.html (+ .png with --render).
"""
from __future__ import annotations

import re
import subprocess
import sys

from gen_hud import ELEMENT_COLOURS, ELEMENT_ICONS
from svgkit import BONE, BRASS, BRASS_DARK, BRASS_LIGHT, INK, ROOT, f, svg_doc, write

BADGE_DIR = "assets/ui/hud/cards/elements"
SIZE = 96  # badge canvas; drawn into a 48 x 48 rect of the 300 x 420 frame
DARK = ("ink", "rust", "ferment")
# Where badges sit, in 2x frame pixels (AssetLookup.CARD_ELEMENT_RECTS): the first on the
# right end of the category strip, mirroring the class medallion on its left; a second
# element sits beside it, over the art window's lower edge.
RECTS = [(236, 228, 48, 48), (192, 228, 48, 48)]


def element_ids() -> list[str]:
    """Every ElementData id in data/elements/, sorted."""
    ids = []
    for p in sorted((ROOT / "data/elements").glob("*.tres")):
        m = re.search(r'^id = &"([a-z_]+)"', p.read_text(), re.M)
        if m:
            ids.append(m.group(1))
    return ids


def card_elements() -> dict[str, list[str]]:
    """card id -> its elements in effect order, without repeats (cards with none left out)."""
    out: dict[str, list[str]] = {}
    for p in sorted((ROOT / "data/cards").glob("*.tres")):
        text = p.read_text()
        subs = {m.group(1): m.group(2) for m in re.finditer(r'\[sub_resource [^\]]*id="([^"]+)"\]\n(.*?)(?=\n\[|\Z)', text, re.S)}
        m = re.search(r'^effects = .*$', text, re.M)
        order = re.findall(r'SubResource\("([^"]+)"\)', m.group(0)) if m else []
        els: list[str] = []
        for sid in order:
            e = re.search(r'^element = &"([a-z_]+)"', subs.get(sid, ""), re.M)
            if e and e.group(1) not in els:
                els.append(e.group(1))
        if els:
            out[p.stem] = els
    return out


def badge_svg(el: str) -> str:
    col = ELEMENT_COLOURS[el]
    mark = BONE if el in DARK else INK
    c = SIZE / 2
    shape = ELEMENT_ICONS[el].replace("/>", "")
    s = 1.72  # 32-unit icon -> 55 px
    off = c - 16 * s
    defs = (f'<radialGradient id="sheen" cx="0.38" cy="0.32" r="0.75"><stop offset="0" stop-color="#FFFFFF" stop-opacity="0.28"/>'
            f'<stop offset="0.6" stop-color="#FFFFFF" stop-opacity="0"/><stop offset="1" stop-color="#000000" stop-opacity="0.22"/></radialGradient>'
            f'<linearGradient id="rim" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{BRASS_LIGHT}"/>'
            f'<stop offset="0.55" stop-color="{BRASS}"/><stop offset="1" stop-color="{BRASS_DARK}"/></linearGradient>')
    b = [f'<circle cx="{c}" cy="{c + 2.5}" r="45" fill="{INK}" opacity="0.55"/>',
         f'<circle cx="{c}" cy="{c}" r="44" fill="url(#rim)" stroke="{INK}" stroke-width="3"/>',
         f'<circle cx="{c}" cy="{c}" r="36" fill="{col}" stroke="{INK}" stroke-width="2.5"/>',
         f'<circle cx="{c}" cy="{c}" r="36" fill="url(#sheen)"/>']
    # Dark elements get a Bone keyline inside the rim (guide 4.3).
    if el in DARK:
        b.append(f'<circle cx="{c}" cy="{c}" r="32.5" fill="none" stroke="{BONE}" stroke-width="2" opacity="0.8"/>')
    b.append(f'<g transform="translate({f(off)},{f(off)}) scale({f(s)})">'
             f'{shape} fill="{mark}" stroke="{mark}" stroke-width="1.6" stroke-linejoin="round" stroke-linecap="round" fill-rule="evenodd"/></g>')
    return svg_doc(SIZE, SIZE, "".join(b), defs)


# ---------------------------------------------------------------- mockup

A = "../../../assets"
SAMPLE = [("shovel", "stoker", "Shovel"), ("blow_the_valve", "stoker", "Blow the Valve"), ("ladle_lob", "kitchen_witch", "Ladle Lob"),
          ("three_course_supper", "kitchen_witch", "Three-Course Supper"), ("arc_the_wick", "lamplighter", "Arc the Wick"),
          ("quill_flick", "notary_of_the_deep", "Quill Flick"), ("open_the_sluice", "lockkeeper", "Open the Sluice"), ("spore_bloom", "the_half_drowned", "Spore Bloom")]


def card_html(x: float, y: float, card: str, cls: str, name: str, els: list[str], scale: float, grey: bool) -> str:
    w, h = 300 * scale, 420 * scale
    art = ROOT / f"assets/ui/hud/cards/art/{card}.png"
    g = " grey" if grey else ""
    out = f'<div class="abs{g}" style="left:{f(x)}px;top:{f(y)}px;width:{f(w)}px;height:{f(h)}px">'
    if art.exists():
        out += f'<img class="abs" src="{A}/ui/hud/cards/art/{card}.png" style="left:{f(22 * scale)}px;top:{f(66 * scale)}px;width:{f(256 * scale)}px;height:{f(180 * scale)}px">'
    else:
        out += f'<div class="abs" style="left:{f(22 * scale)}px;top:{f(66 * scale)}px;width:{f(256 * scale)}px;height:{f(180 * scale)}px;background:#1B2333"></div>'
    out += f'<img class="abs" src="{A}/ui/hud/cards/frame_{cls}.svg" style="left:0;top:0;width:{f(w)}px;height:{f(h)}px">'
    out += f'<div class="abs cname" style="left:{f(66 * scale)}px;top:{f(16 * scale)}px;width:{f(168 * scale)}px;height:{f(40 * scale)}px;font-size:{f(28 * scale)}px">{name}</div>'
    for k, el in enumerate(els[:len(RECTS)]):
        rx, ry, rw, rh = RECTS[k]
        out += f'<img class="abs" src="{A}/ui/hud/cards/elements/{el}.svg" style="left:{f(rx * scale)}px;top:{f(ry * scale)}px;width:{f(rw * scale)}px;height:{f(rh * scale)}px">'
    return out + "</div>"


def mockup_html() -> str:
    ids = element_ids()
    els = card_elements()
    body = '<div class="abs h1" style="left:40px;top:24px">Card element badges</div>'
    body += ('<div class="abs note" style="left:40px;top:72px;width:1800px">One badge per element in <code>data/elements/</code>. '
             'Top: each badge at 2×, 1× (48 px) and card size (24 px), then in greyscale. Bottom: on cards at screen size (150 × 210) and at 2×; '
             'a card\'s elements come from its effects, the first on the right end of the category strip.</div>')
    x0, y0 = 40, 130
    for i, el in enumerate(ids):
        x = x0 + i * 228
        body += f'<div class="abs label" style="left:{x}px;top:{y0}px">{el.capitalize()}</div>'
        for k, (px, grey) in enumerate(((96, False), (48, False), (24, False), (96, True), (48, True), (24, True))):
            gx = x + (0, 104, 160, 0, 104, 160)[k]
            gy = y0 + 30 + (0 if k < 3 else 112) + (96 - px) // 2
            g = " grey" if grey else ""
            body += f'<img class="abs{g}" src="{A}/ui/hud/cards/elements/{el}.svg" style="left:{gx}px;top:{gy}px;width:{px}px;height:{px}px">'
    body += f'<div class="abs label" style="left:{x0}px;top:{y0 + 260}px">Cards at screen size (150 × 210), colour and greyscale</div>'
    shown = [s for s in SAMPLE if s[0] in els and (ROOT / f"assets/ui/hud/cards/frame_{s[1]}.svg").exists()]
    for i, (card, cls, name) in enumerate(shown):
        x = x0 + i * 230
        body += card_html(x, y0 + 292, card, cls, name, els[card], 0.5, False)
    for i, (card, cls, name) in enumerate(shown):
        body += card_html(x0 + i * 230, y0 + 520, card, cls, name, els[card], 0.5, True)
    body += f'<div class="abs label" style="left:{x0}px;top:{y0 + 748}px">At 2× (frame pixels): one element, two elements</div>'
    big = [s for s in shown if s[0] in ("shovel", "ladle_lob")]
    for i, (card, cls, name) in enumerate(big):
        crop = (f'<div class="abs crop" style="left:{x0 + i * 260}px;top:{y0 + 780}px;width:240px;height:150px">'
                f'{card_html(-60, -170, card, cls, name, els[card], 1.0, False)}</div>')
        body += crop
    return f"""<!DOCTYPE html><html><head><meta charset='utf-8'><style>
@font-face {{ font-family: Cinzel; src: url({A}/fonts/cinzel/Cinzel-Variable.ttf); font-weight: 400 900; }}
@font-face {{ font-family: Atkinson; src: url({A}/fonts/atkinson_hyperlegible/AtkinsonHyperlegible-Regular.ttf); font-weight: 400; }}
@font-face {{ font-family: Atkinson; src: url({A}/fonts/atkinson_hyperlegible/AtkinsonHyperlegible-Bold.ttf); font-weight: 700; }}
body {{ margin: 0; width: 1920px; height: 1080px; overflow: hidden; position: relative; background: #1A2130; font-family: Atkinson; color: {BONE}; }}
.abs {{ position: absolute; }}
.h1 {{ font-family: Cinzel; font-weight: 700; font-size: 34px; color: {BRASS_LIGHT}; }}
.note {{ font-size: 19px; color: #C8C0B0; }}
.label {{ font-size: 18px; color: #B8B0A0; white-space: nowrap; }}
.grey {{ filter: grayscale(1); }}
.crop {{ overflow: hidden; border: 2px solid {BRASS_DARK}; border-radius: 8px; }}
.cname {{ display: flex; align-items: center; justify-content: center; font-weight: 700; text-align: center; line-height: 1.05; }}
code {{ color: {BRASS_LIGHT}; }}
</style></head><body>{body}</body></html>
"""


def main() -> None:
    ids = element_ids()
    for el in ids:
        write(f"{BADGE_DIR}/{el}.svg", badge_svg(el))
    write("docs/art/mockups/element_badges.html", mockup_html())
    if "--render" in sys.argv[1:]:
        subprocess.run(["node", str(ROOT / "tools/art/render.js"), str(ROOT / "docs/art/mockups/element_badges.html"),
                        str(ROOT / "docs/art/mockups/element_badges.png"), "1920", "1080", "1"], check=True)
    print(f"{len(ids)} element badges and the mockup written")


if __name__ == "__main__":
    main()
