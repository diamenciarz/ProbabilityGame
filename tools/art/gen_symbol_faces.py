"""Symbol face icons for the d6 symbol dice: one icon per symbol in data/symbols/.

Run: python3 tools/art/gen_symbol_faces.py            (SVGs, PNGs and the contact sheet HTML)
     python3 tools/art/gen_symbol_faces.py --render   (also renders the contact sheet PNG with node tools/art/render.js)

- Faces: res://assets/dice/symbols/<symbol id>.svg and .png, 80 x 80 at 2x, the
  size of the face icons in assets/ui/hud/dice/faces/ (draw at
  AssetLookup.DIE_ART_SCALE, 0.5, so 40 px). One icon per symbol, centred,
  on a transparent canvas, so it sits on a die window, a Tray slot or a
  filled socket plate. The ids are the SymbolData ids in data/symbols/.
- Look: steampunk metal (brass, copper, steel, iron) for the common symbols,
  witchcraft trinkets (doll, skull key, tuning fork, grapnel) for the rare ones.
  Every icon has a thick Ink keyline and one bold silhouette that differs from
  every other icon, plus its own colour accent. Crisp SVG: gradients only, no
  filters, no <text> (Godot's ThorVG).
- PNGs are rendered from the SVGs with node tools/art/render_batch.js (Playwright Chromium).
- Contact sheet: docs/art/mockups/symbol_faces.html (+ .png with --render): every
  face at 2x, on a die window, at HUD sizes, as a flat silhouette and in greyscale.
"""
from __future__ import annotations

import json
import re
import subprocess
import sys
import tempfile
from pathlib import Path

from svgkit import BONE, BRASS, BRASS_DARK, BRASS_LIGHT, INK, PLUM, ROOT, SLATE, VELVET, f, lin, rad, svg_doc, write

OUT_DIR = "assets/dice/symbols"
SIZE = 80  # face icon canvas at 2x, as assets/ui/hud/dice/faces/
KEY = 6.0  # Ink keyline width added around every shape

# Colour accents, one per symbol. Commons keep the socket colours of gen_sockets
# (Force brass, Motion teal, Ward steel) except Spring, which turns copper so no
# two symbols share an accent. None of these is a signal colour at full strength.
ACCENT = {
    "force": BRASS_LIGHT,
    "motion": "#7FD6C8",   # teal
    "ward": "#B9C7D6",     # steel
    "spring": "#D98C5F",   # copper
    "hook": "#8E979F",     # iron, with a hemp rope
    "fork": "#6FC2A4",     # verdigris sound arcs on a pale steel fork
    "poppet": "#9C82C8",   # dusk plum cloth, Bone stitches
    "key": BONE,           # bone skull bow on an old silver shank
    "blank": BONE,         # faint Bone, never a full icon
}
ROPE = "#C79B63"


RULES_ORDER = ["force", "motion", "ward", "spring", "hook", "fork", "poppet", "key", "blank"]


def symbol_ids() -> list[str]:
    """The symbol ids, read from the SymbolData files in data/symbols/, in rules order."""
    ids = []
    for p in sorted((ROOT / "data/symbols").glob("*.tres")):
        m = re.search(r'^id = &"([a-z_]+)"', p.read_text(), re.M)
        if m:
            ids.append(m.group(1))
    return sorted(ids, key=lambda i: (RULES_ORDER.index(i) if i in RULES_ORDER else len(RULES_ORDER), i))


def mix(a: str, b: str, t: float) -> str:
    pa = [int(a[i:i + 2], 16) for i in (1, 3, 5)]
    pb = [int(b[i:i + 2], 16) for i in (1, 3, 5)]
    return "#" + "".join(f"{round(x + (y - x) * t):02X}" for x, y in zip(pa, pb))


# ---------------------------------------------------------------- shapes
# A shape is (tag, geometry attributes, fill, stroke, stroke width). The keyline
# pass draws every shape in Ink, grown by KEY; the fill pass draws it in colour.

def shp(tag: str, geom: str, fill: str = "none", stroke: str = "none", sw: float = 0.0, extra: str = "") -> tuple:
    return (tag, geom, fill, stroke, sw, extra)


def keyline(shapes: list[tuple]) -> str:
    out = ""
    for tag, geom, fill, stroke, sw, _ in shapes:
        kf = INK if fill != "none" else "none"
        out += (f'<{tag} {geom} fill="{kf}" stroke="{INK}" stroke-width="{f(sw + KEY)}" '
                f'stroke-linejoin="round" stroke-linecap="round"/>')
    return out


def paint(shapes: list[tuple]) -> str:
    out = ""
    for tag, geom, fill, stroke, sw, extra in shapes:
        s = f' stroke="{stroke}" stroke-width="{f(sw)}" stroke-linejoin="round" stroke-linecap="round"' if stroke != "none" else ""
        out += f'<{tag} {geom} fill="{fill}"{s}{extra}/>'
    return out


def metal(id_: str, col: str, dark: float = 0.45) -> str:
    """A metal gradient lit from the upper left (guide section 5)."""
    return lin(id_, [(0, mix(col, "#FFFFFF", 0.35), 1), (0.5, col, 1), (1, mix(col, INK, dark), 1)], 0, 0, 1, 1)


# ---------------------------------------------------------------- icons (80 x 80)

def icon_force() -> tuple[str, str]:
    """Brass piston, rod up: a ribbed cylinder, a rod and a cap, with a puff of steam."""
    c = ACCENT["force"]
    defs = metal("fo_body", BRASS) + metal("fo_rod", "#D8DDE2", 0.5)
    shapes = [
        shp("rect", 'x="35" y="12" width="10" height="26" rx="2"', "url(#fo_rod)"),
        shp("rect", 'x="26" y="7" width="28" height="10" rx="3"', "url(#fo_body)"),
        shp("rect", 'x="19" y="36" width="42" height="36" rx="6"', "url(#fo_body)"),
    ]
    detail = (f'<rect x="19" y="36" width="42" height="8" rx="4" fill="{c}"/>'
              f'<line x1="22" y1="52" x2="58" y2="52" stroke="{BRASS_DARK}" stroke-width="3"/>'
              f'<line x1="22" y1="62" x2="58" y2="62" stroke="{BRASS_DARK}" stroke-width="3"/>'
              + "".join(f'<circle cx="{x}" cy="68" r="1.8" fill="{BRASS_LIGHT}"/>' for x in (25, 55))
              + f'<rect x="29" y="9" width="10" height="3" rx="1.5" fill="#FFFFFF" opacity="0.5"/>')
    return defs, keyline(shapes) + paint(shapes) + detail


def icon_motion() -> tuple[str, str]:
    """Teal arrow pointing right, with two speed lines trailing behind it."""
    c = ACCENT["motion"]
    d = "M 24 31 L 46 31 L 46 18 L 72 40 L 46 62 L 46 49 L 24 49 Z"
    defs = lin("mo_body", [(0, mix(c, "#FFFFFF", 0.35), 1), (1, mix(c, INK, 0.25), 1)], 0, 0, 0, 1)
    shapes = [
        shp("path", f'd="{d}"', "url(#mo_body)"),
        shp("line", 'x1="7" y1="31" x2="15" y2="31"', "none", c, 5),
        shp("line", 'x1="4" y1="49" x2="15" y2="49"', "none", c, 5),
    ]
    detail = f'<path d="M 46 22 L 67 40 L 62 40 L 46 26 Z" fill="#FFFFFF" opacity="0.45"/>'
    return defs, keyline(shapes) + paint(shapes) + detail


def icon_ward() -> tuple[str, str]:
    """Steel heater shield with a brass boss and a witch's ward rune scratched in."""
    c = ACCENT["ward"]
    d = "M 40 7 L 66 16 L 66 38 C 66 55 53 66 40 73 C 27 66 14 55 14 38 L 14 16 Z"
    defs = metal("wa_body", c, 0.5) + rad("wa_boss", [(0, BRASS_LIGHT, 1), (1, BRASS_DARK, 1)], 0.4, 0.35, 0.6)
    shapes = [shp("path", f'd="{d}"', "url(#wa_body)")]
    detail = (f'<path d="M 40 13 L 60 20 L 60 38 C 60 51 50 60 40 66" fill="none" stroke="#FFFFFF" stroke-width="2.5" opacity="0.55"/>'
              f'<path d="M 40 22 L 40 60 M 30 31 L 40 41 L 50 31" fill="none" stroke="{mix(c, INK, 0.55)}" stroke-width="2.5" stroke-linecap="round"/>'
              f'<circle cx="40" cy="41" r="6.5" fill="url(#wa_boss)" stroke="{INK}" stroke-width="2"/>')
    return defs, keyline(shapes) + paint(shapes) + detail


def _spiral(cx: float, cy: float, turns: float, r0: float, step: float, tail_to: float) -> str:
    import math
    pts = []
    n = int(turns * 40)
    for k in range(n + 1):
        a = k / 40 * 2 * math.pi
        r = r0 + step * a / (2 * math.pi)
        pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    pts.append((tail_to, pts[-1][1]))
    return "M " + " L ".join(f"{f(x)} {f(y)}" for x, y in pts)


def icon_spring() -> tuple[str, str]:
    """Coiled copper clock spring, three turns, tail out to the right, on a brass arbor."""
    c = ACCENT["spring"]
    d = _spiral(38, 35, 2.25, 4, 12, 72)
    shapes = [shp("path", f'd="{d}"', "none", c, 6),
              shp("circle", 'cx="38" cy="35" r="4.5"', BRASS_LIGHT)]
    detail = (f'<path d="{d}" fill="none" stroke="#FFFFFF" stroke-width="1.6" opacity="0.4" transform="translate(-0.8,-0.8)"/>'
              f'<circle cx="38" cy="35" r="1.6" fill="{BRASS_DARK}"/>')
    # The tail's end hooks down, like a mainspring's outer eye.
    tail_y = float(d.rsplit(" ", 1)[1])
    eye = shp("path", f'd="M 72 {f(tail_y)} L 72 {f(tail_y - 7)}"', "none", c, 6)
    return "", keyline(shapes + [eye]) + paint(shapes + [eye]) + detail


def icon_hook() -> tuple[str, str]:
    """Iron grapnel with three tines curling up, a ring on top and a hemp rope tail."""
    c = ACCENT["hook"]
    tines = "M 40 58 C 26 60 16 52 15 38 M 40 58 C 54 60 64 52 65 38 M 40 30 L 40 70"
    shapes = [
        shp("path", 'd="M 46 6 C 60 6 66 14 58 20"', "none", ROPE, 4),
        shp("circle", 'cx="40" cy="14" r="7"', "none", c, 5),
        shp("path", f'd="M 40 21 L 40 60 {tines}"', "none", c, 7),
        shp("path", 'd="M 15 38 L 10 44 M 15 38 L 21 43 M 65 38 L 70 44 M 65 38 L 59 43"', "none", c, 5),
    ]
    detail = (f'<path d="M 38 22 L 38 56" stroke="#FFFFFF" stroke-width="2" opacity="0.45"/>'
              f'<path d="M 50 8 C 58 9 61 13 57 17" fill="none" stroke="{mix(ROPE, INK, 0.4)}" stroke-width="1.5" stroke-dasharray="2 2"/>'
              f'<circle cx="40" cy="58" r="4" fill="{mix(c, INK, 0.3)}"/>')
    return "", keyline(shapes) + paint(shapes) + detail


def icon_fork() -> tuple[str, str]:
    """Tuning fork, prongs up, with two verdigris sound arcs on each side."""
    c = ACCENT["fork"]
    steel = "#D5DCE2"
    shapes = [
        shp("path", 'd="M 31 10 L 31 40 C 31 50 49 50 49 40 L 49 10"', "none", steel, 7),
        shp("path", 'd="M 40 48 L 40 72"', "none", steel, 7),
        shp("circle", 'cx="40" cy="72" r="3"', steel),
        shp("path", 'd="M 21 18 C 16 24 16 32 21 38 M 59 18 C 64 24 64 32 59 38"', "none", c, 4),
        shp("path", 'd="M 12 13 C 4 22 4 34 12 43 M 68 13 C 76 22 76 34 68 43"', "none", c, 4),
    ]
    detail = '<path d="M 29.5 12 L 29.5 40" stroke="#FFFFFF" stroke-width="1.8" opacity="0.6"/>'
    return "", keyline(shapes) + paint(shapes) + detail


def icon_poppet() -> tuple[str, str]:
    """Stitched witch's doll: arms out, cross-stitched eyes, a seam and a brass pin."""
    c = ACCENT["poppet"]
    body = ("M 40 8 C 50 8 55 15 55 22 C 55 27 52 31 48 33 L 66 33 C 71 33 71 43 66 43 L 52 43 L 54 56 "
            "L 60 70 C 61 74 55 76 53 72 L 40 58 L 27 72 C 25 76 19 74 20 70 L 26 56 L 28 43 L 14 43 "
            "C 9 43 9 33 14 33 L 32 33 C 28 31 25 27 25 22 C 25 15 30 8 40 8 Z")
    defs = lin("po_body", [(0, mix(c, "#FFFFFF", 0.3), 1), (1, mix(c, INK, 0.35), 1)], 0, 0, 1, 1)
    shapes = [shp("path", f'd="{body}"', "url(#po_body)"),
              shp("line", 'x1="58" y1="44" x2="72" y2="58"', "none", BRASS_LIGHT, 3),
              shp("circle", 'cx="72" cy="58" r="3.5"', BRASS)]
    st = INK
    eyes = "".join(f'<path d="M {x - 3} 18 L {x + 3} 24 M {x + 3} 18 L {x - 3} 24" stroke="{st}" stroke-width="2.4" stroke-linecap="round"/>'
                   for x in (35, 45))
    seam = "".join(f'<line x1="37" y1="{y}" x2="43" y2="{y}" stroke="{BONE}" stroke-width="2" stroke-linecap="round"/>'
                   for y in (37, 43, 49))
    detail = (eyes + f'<line x1="40" y1="34" x2="40" y2="53" stroke="{BONE}" stroke-width="1.5" opacity="0.8"/>' + seam
              + f'<path d="M 34 28 C 37 30 43 30 46 28" fill="none" stroke="{BONE}" stroke-width="1.8" stroke-dasharray="2 2"/>')
    return defs, keyline(shapes) + paint(shapes) + detail


def icon_key() -> tuple[str, str]:
    """Long skeleton key lying on the diagonal: a bone skull bow top left, an old silver shank, a toothed bit."""
    silver = "#C9CCC6"
    defs = metal("ke_shank", silver, 0.5) + rad("ke_skull", [(0, "#FFFFFF", 1), (0.6, BONE, 1), (1, mix(BONE, INK, 0.3), 1)], 0.4, 0.35, 0.7)
    skull = ("M 40 -2 C 50 -2 55 5 55 13 C 55 18 52 21 50 22 L 50 27 L 30 27 L 30 22 "
             "C 28 21 25 18 25 13 C 25 5 30 -2 40 -2 Z")
    shapes = [
        shp("rect", 'x="36.5" y="24" width="7" height="58" rx="2"', "url(#ke_shank)"),
        shp("path", 'd="M 43 66 L 55 66 L 55 71 L 50 71 L 50 75 L 55 75 L 55 82 L 43 82 Z"', "url(#ke_shank)"),
        shp("path", f'd="{skull}"', "url(#ke_skull)"),
        shp("rect", 'x="33" y="32" width="14" height="4" rx="2"', BRASS),
    ]
    detail = (f'<ellipse cx="35" cy="12" rx="4.2" ry="4.6" fill="{VELVET}"/><ellipse cx="45" cy="12" rx="4.2" ry="4.6" fill="{VELVET}"/>'
              f'<path d="M 40 16 L 38 20 L 42 20 Z" fill="{VELVET}"/>'
              + "".join(f'<line x1="{x}" y1="23" x2="{x}" y2="27" stroke="{INK}" stroke-width="1.4"/>' for x in (35, 38.5, 41.5, 45))
              + '<line x1="38.3" y1="38" x2="38.3" y2="80" stroke="#FFFFFF" stroke-width="1.5" opacity="0.5"/>')
    body = keyline(shapes) + paint(shapes) + detail
    # The key is drawn upright about (40, 40), then turned 45 degrees so it reads as a key, not a bottle.
    return defs, f'<g transform="rotate(45 40 40)">{body}</g>'


def icon_blank() -> tuple[str, str]:
    """A dashed Bone ring around a small rivet: an empty face that was drawn on purpose."""
    c = ACCENT["blank"]
    dash = 'stroke-dasharray="9.6 6.5" stroke-linecap="round"'
    body = (f'<circle cx="40" cy="40" r="24" fill="none" stroke="{INK}" stroke-width="9" {dash} opacity="0.8"/>'
            f'<circle cx="40" cy="40" r="24" fill="none" stroke="{c}" stroke-width="4.5" {dash} opacity="0.9"/>'
            f'<circle cx="40" cy="40" r="6" fill="{INK}" opacity="0.8"/><circle cx="40" cy="40" r="3.5" fill="{c}" opacity="0.9"/>')
    return "", body


ICONS = {"force": icon_force, "motion": icon_motion, "ward": icon_ward, "spring": icon_spring, "hook": icon_hook,
         "fork": icon_fork, "poppet": icon_poppet, "key": icon_key, "blank": icon_blank}

# What each icon shows, for the contact sheet (the guide's section says the same).
SHOWS = {
    "force": "Brass piston, rod up",
    "motion": "Teal arrow with speed lines",
    "ward": "Steel shield, brass boss, ward rune",
    "spring": "Copper clock spring, tail right",
    "hook": "Iron grapnel, three tines, rope",
    "fork": "Tuning fork with verdigris sound arcs",
    "poppet": "Plum stitched doll with a brass pin",
    "key": "Long key with a bone skull bow",
    "blank": "Faint dashed ring around a rivet",
}


def face_svg(symbol_id: str) -> str:
    defs, body = ICONS[symbol_id]()
    return svg_doc(SIZE, SIZE, body, defs)


# ---------------------------------------------------------------- contact sheet

def sheet_html(ids: list[str]) -> str:
    A = "../../../assets/dice/symbols"
    win = "#F1ECDF"
    rows = ""
    for sid in ids:
        name = re.search(r'display_name = "([^"]+)"', (ROOT / f"data/symbols/{sid}.tres").read_text()).group(1)
        img = f"{A}/{sid}.svg"
        rows += (f'<div class="row"><div class="name">{name}<span>{sid}</span><em>{SHOWS[sid]}</em></div>'
                 f'<div class="cell"><img src="{img}" width="160" height="160"></div>'
                 f'<div class="cell"><div class="die" style="width:96px;height:96px"><div class="win" style="width:72px;height:72px">'
                 f'<img src="{img}" width="64" height="64"></div></div></div>'
                 f'<div class="cell dark"><img src="{img}" width="40" height="40"></div>'
                 f'<div class="cell light"><img src="{img}" width="40" height="40"></div>'
                 f'<div class="cell dark"><img src="{img}" width="24" height="24"></div>'
                 f'<div class="cell light"><img class="sil" src="{img}" width="24" height="24"></div>'
                 f'<div class="cell light"><img class="grey" src="{img}" width="40" height="40"></div></div>')
    strip = "".join(f'<div class="die" style="width:44px;height:44px"><div class="win" style="width:34px;height:34px">'
                    f'<img src="{A}/{sid}.svg" width="28" height="28"></div></div>' for sid in ids)
    return f"""<!DOCTYPE html><html><head><meta charset="utf-8"><style>
@font-face {{ font-family: Cinzel; src: url(../../../assets/fonts/cinzel/Cinzel-Variable.ttf); }}
@font-face {{ font-family: Atkinson; src: url(../../../assets/fonts/atkinson_hyperlegible/AtkinsonHyperlegible-Regular.ttf); }}
body {{ margin: 0; width: 1400px; background: {INK}; color: {BONE}; font-family: Atkinson, sans-serif; }}
h1 {{ font-family: Cinzel; color: {BRASS_LIGHT}; font-size: 34px; margin: 0; padding: 24px 32px 4px; }}
.sub {{ padding: 0 32px 14px; color: #B8B0A0; font-size: 17px; }}
.head, .row {{ display: grid; grid-template-columns: 300px 180px 130px 90px 90px 90px 90px 110px; align-items: center; margin: 0 32px; }}
.head div {{ font-size: 14px; color: #A8A090; text-align: center; padding-bottom: 6px; }}
.row {{ border-top: 1px solid {SLATE}; padding: 6px 0; }}
.name {{ font-family: Cinzel; font-size: 24px; color: {BRASS_LIGHT}; }}
.name span {{ font-family: Atkinson; font-size: 15px; color: #A8A090; margin-left: 10px; }}
.name em {{ display: block; font-family: Atkinson; font-style: normal; font-size: 15px; color: #C8C0B0; margin-top: 2px; }}
.cell {{ display: flex; align-items: center; justify-content: center; height: 170px; }}
.cell.dark {{ background: {SLATE}; height: 72px; margin: 0 8px; border-radius: 8px; }}
.cell.light {{ background: {win}; height: 72px; margin: 0 8px; border-radius: 8px; }}
.die {{ display: flex; align-items: center; justify-content: center; border-radius: 22%; background: linear-gradient(135deg, #F0D696, {BRASS} 45%, {BRASS_DARK}); border: 3px solid {INK}; }}
.win {{ display: flex; align-items: center; justify-content: center; border-radius: 18%; background: {win}; border: 2px solid {INK}; }}
.sil {{ filter: brightness(0); }}
.grey {{ filter: grayscale(1); }}
.strip {{ display: flex; gap: 14px; margin: 18px 32px 28px; padding: 16px; background: {VELVET}; border: 2px solid {BRASS_DARK}; border-radius: 12px; align-items: center; }}
.strip b {{ font-weight: 400; color: #A8A090; margin-right: 10px; }}
.wiz {{ color: {PLUM}; }}
</style></head><body>
<h1>Symbol faces</h1>
<div class="sub">assets/dice/symbols/&lt;id&gt;.svg and .png, 80 × 80 at 2× (draw at 0.5). Columns: 2×, on a d6 window, 40 px on slate, 40 px on Bone, 24 px, 24 px silhouette, greyscale.</div>
<div class="head"><div></div><div>2× (80 px art)</div><div>on a die</div><div>40 px</div><div>40 px</div><div>24 px</div><div>silhouette</div><div>greyscale</div></div>
{rows}
<div class="strip"><b>Tray size, 28 px:</b>{strip}</div>
</body></html>
"""


def render_pngs(ids: list[str]) -> None:
    jobs = [{"in": str(ROOT / OUT_DIR / f"{sid}.svg"), "out": str(ROOT / OUT_DIR / f"{sid}.png"), "w": SIZE, "h": SIZE} for sid in ids]
    with tempfile.NamedTemporaryFile("w", suffix=".json", delete=False) as fh:
        json.dump(jobs, fh)
    subprocess.run(["node", str(ROOT / "tools/art/render_batch.js"), fh.name], check=True)
    Path(fh.name).unlink()


def main() -> None:
    ids = symbol_ids()
    missing = [i for i in ids if i not in ICONS]
    if missing:
        raise SystemExit(f"no icon drawn for symbol ids {missing}: add one to ICONS")
    for sid in ids:
        write(f"{OUT_DIR}/{sid}.svg", face_svg(sid))
    render_pngs(ids)
    write("docs/art/mockups/symbol_faces.html", sheet_html(ids))
    if "--render" in sys.argv[1:]:
        h = 150 + 183 * len(ids) + 110
        subprocess.run(["node", str(ROOT / "tools/art/render.js"), str(ROOT / "docs/art/mockups/symbol_faces.html"),
                        str(ROOT / "docs/art/mockups/symbol_faces.png"), "1400", str(h), "1", INK], check=True)
    print(f"{len(ids)} symbol faces (SVG + PNG) and the contact sheet written")


if __name__ == "__main__":
    main()
