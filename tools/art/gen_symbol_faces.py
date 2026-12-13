"""Symbol dice faces: one glyph per symbol, composed into every d6 face the game can roll.

Run: python3 tools/art/gen_symbol_faces.py            (face SVGs and PNGs, contact sheet HTML)
     python3 tools/art/gen_symbol_faces.py --render   (also renders the contact sheet PNG with node tools/art/render.js)

- Glyphs: one per SymbolData id in data/symbols/, drawn in an 80 x 80 box.
  Steampunk metal for the common symbols, witchcraft trinkets for the rare
  ones. Each has a thick Ink keyline, one bold silhouette unlike any other and
  its own colour accent. Crisp SVG: gradients only, no filters, no <text>.
- Faces: res://assets/ui/hud/dice/d6/<face file>.svg and .png, 160 x 160 like
  the other landed d6 faces: the d6 body of gen_tabletop.py with a Bone window
  on top, and the face's glyphs in the window, each repeated for its count
  (pip style, up to 4 glyphs). A bright face (a rare symbol, or a count of 2
  or more) gets a brass rim inside the window. The file name is
  AssetLookup.symbol_face_file(face): symbols in rules order, each as
  <id>_<count>, joined by "+" ("force_1+hook_1"); an empty face is "blank".
- Which faces: every face in data/dice/*.tres and data/bags/*.tres, plus every
  face the bag generator can build (core/campaign/bag_generator.gd with
  data/rules/bag_gen.tres): up to face_count_max (3) common symbols, plus at
  most one rare symbol at a count of 1.
- PNGs are rendered from the SVGs with node tools/art/render_batch.js (Playwright Chromium).
- Contact sheet: docs/art/mockups/symbol_faces.html (+ .png with --render).
"""
from __future__ import annotations

import json
import re
import subprocess
import sys
import tempfile
from pathlib import Path

import gen_tabletop
from svgkit import BONE, BRASS, BRASS_DARK, BRASS_LIGHT, INK, PLUM, ROOT, SLATE, VELVET, f, lin, rad, svg_doc, write

OUT_DIR = "assets/ui/hud/dice/d6"
GLYPH = 80  # glyph box
DIE = 160   # landed d6 face canvas, as the other files in assets/ui/hud/dice/d6/
WINDOW = (27, 27, 106, 106)  # Bone window over the d6 body (x, y, w, h)
WINDOW_FILL = "#F1ECDF"
COMMONS = ["force", "motion", "ward", "spring"]
RARES = ["hook", "fork", "poppet", "key"]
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
    "blank": "#8F897C",    # dim warm grey on the Bone window, never a full icon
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
    """A dashed grey ring around a small brass rivet: an empty face drawn on purpose, not missing art."""
    c = ACCENT["blank"]
    body = (f'<circle cx="40" cy="40" r="25" fill="none" stroke="{c}" stroke-width="5" stroke-dasharray="10 7" stroke-linecap="round"/>'
            f'<circle cx="40" cy="40" r="6" fill="{c}"/><circle cx="40" cy="40" r="3" fill="{BRASS_LIGHT}"/>')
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


# ---------------------------------------------------------------- faces

def face_file(face: dict[str, int]) -> str:
    """The d6 face file name, as AssetLookup.symbol_face_file: `force_1+hook_1`, `blank`."""
    if not face or "blank" in face:
        return "blank"
    order = COMMONS + RARES
    return "+".join(f"{k}_{face[k]}" for k in sorted(face, key=order.index))


def _tres_faces(path: Path) -> list[dict[str, int]]:
    out = []
    for m in re.finditer(r"(?:symbol_)?faces = Array\[Dictionary\]\(\[(.*?)\]\)", path.read_text()):
        for body in re.findall(r"\{([^}]*)\}", m.group(1)):
            out.append({k: int(v) for k, v in re.findall(r'"([a-z_]+)": (\d+)', body)})
    return out


def _int_setting(name: str, default: int) -> int:
    p = ROOT / "data/rules/bag_gen.tres"
    m = re.search(rf"^{name} = (\d+)", p.read_text(), re.M) if p.exists() else None
    return int(m.group(1)) if m else default


def generator_faces() -> list[dict[str, int]]:
    """Every face the bag generator can build: 1 to face_count_max common
    symbols in any mix, with or without one rare symbol at a count of 1."""
    cap = _int_setting("face_count_max", 3)
    commons: list[dict[str, int]] = []

    def grow(face: dict[str, int], start: int, left: int) -> None:
        if face:
            commons.append(dict(face))
        if left == 0:
            return
        for i in range(start, len(COMMONS)):
            k = COMMONS[i]
            face[k] = face.get(k, 0) + 1
            grow(face, i, left - 1)
            face[k] -= 1
            if face[k] == 0:
                del face[k]

    grow({}, 0, cap)
    out = list(commons)
    for c in commons:
        for r in RARES:
            out.append({**c, r: 1})
    return out


def all_faces() -> dict[str, dict[str, int]]:
    """File name -> face, for the blank, every data die and bag face and every generator face."""
    faces: dict[str, dict[str, int]] = {"blank": {}}
    for p in sorted((ROOT / "data/dice").glob("*.tres")) + sorted((ROOT / "data/bags").glob("*.tres")) + [ROOT / "data/rules/bag_gen.tres"]:
        if p.exists():
            for fc in _tres_faces(p):
                faces.setdefault(face_file(fc), {} if "blank" in fc else fc)
    for fc in generator_faces():
        faces.setdefault(face_file(fc), fc)
    return faces


# Glyph centres and scale in the 160 px canvas, by the number of glyphs.
SLOTS = {1: (0.9, [(80, 80)]), 2: (0.56, [(57, 80), (103, 80)]),
         3: (0.5, [(57, 58), (103, 58), (80, 102)]), 4: (0.5, [(57, 57), (103, 57), (57, 103), (103, 103)])}


def glyphs_svg(face: dict[str, int], defs_out: dict[str, str]) -> str:
    order = COMMONS + RARES
    seq = [k for k in sorted(face, key=order.index) for _ in range(face[k])] if face else ["blank"]
    if len(seq) > 4:
        raise ValueError(f"{face_file(face)}: {len(seq)} glyphs do not fit the window")
    scale, spots = SLOTS[len(seq)]
    out = ""
    for k, (cx, cy) in zip(seq, spots):
        defs, body = ICONS[k]()
        if defs:
            defs_out[k] = defs
        out += f'<g transform="translate({f(cx - 40 * scale)} {f(cy - 40 * scale)}) scale({f(scale)})">{body}</g>'
    return out


def is_bright(face: dict[str, int]) -> bool:
    return any(k in RARES or n >= 2 for k, n in face.items())


def face_svg(face: dict[str, int]) -> str:
    body, die_defs = gen_tabletop.die_svg("brass_d6", "flat", 0)
    x, y, w, h = WINDOW
    win = (f'<rect x="{x - 3}" y="{y - 3}" width="{w + 6}" height="{h + 6}" rx="17" fill="{BRASS_DARK}"/>'
           f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="14" fill="{WINDOW_FILL}" stroke="{INK}" stroke-width="2.5"/>')
    if is_bright(face):
        win += f'<rect x="{x + 4}" y="{y + 4}" width="{w - 8}" height="{h - 8}" rx="11" fill="none" stroke="{BRASS}" stroke-width="2.5"/>'
    gdefs: dict[str, str] = {}
    g = glyphs_svg(face, gdefs)
    return svg_doc(DIE, DIE, body + win + g, die_defs + "".join(gdefs.values()))


def glyph_svg(symbol_id: str) -> str:
    defs, body = ICONS[symbol_id]()
    return svg_doc(GLYPH, GLYPH, body, defs)


# ---------------------------------------------------------------- contact sheet

def sheet_html(ids: list[str], faces: dict[str, dict[str, int]]) -> str:
    A = "../../../assets/ui/hud/dice/d6"
    rows = ""
    for sid in ids:
        name = re.search(r'display_name = "([^"]+)"', (ROOT / f"data/symbols/{sid}.tres").read_text()).group(1)
        g = glyph_svg(sid).replace("<svg ", '<svg class="gl" ', 1)
        one = "blank" if sid == "blank" else f"{sid}_1" if sid in COMMONS else f"force_1+{sid}_1"
        sil = glyph_svg(sid).replace("<svg ", '<svg class="sil" width="40" height="40" ', 1).replace('width="80" height="80" ', "", 1)
        rows += (f'<div class="row"><div class="name">{name}<span>{sid}</span><em>{SHOWS[sid]}</em><i>face shown: {one}</i></div>'
                 f'<div class="cell">{g}</div>'
                 f'<div class="cell"><img src="{A}/{one}.svg" width="120" height="120"></div>'
                 f'<div class="cell light"><img src="{A}/{one}.svg" width="40" height="40"></div>'
                 f'<div class="cell dark"><img src="{A}/{one}.svg" width="28" height="28"></div>'
                 f'<div class="cell light">{sil}</div>'
                 f'<div class="cell light"><img class="grey" src="{A}/{one}.svg" width="40" height="40"></div></div>')
    sample = ["force_2", "force_3", "motion_2", "ward_3", "spring_2", "force_1+motion_1", "force_2+ward_1",
              "motion_1+ward_1+spring_1", "force_1+hook_1", "force_1+fork_1", "ward_1+poppet_1", "force_1+key_1",
              "force_2+hook_1", "force_1+motion_1+fork_1", "force_3+poppet_1", "force_1+ward_1+spring_1+key_1"]
    sample = [s for s in sample if s in faces]
    combos = "".join(f'<div class="combo"><img src="{A}/{s}.svg" width="120" height="120"><div>{s}</div></div>' for s in sample)
    grid_die = ["force_1", "force_2", "motion_1", "ward_1", "force_1+fork_1", "blank"]
    grid = "".join(f'<img src="{A}/{s}.svg" width="36" height="36">' for s in grid_die)
    return f"""<!DOCTYPE html><html><head><meta charset="utf-8"><style>
@font-face {{ font-family: Cinzel; src: url(../../../assets/fonts/cinzel/Cinzel-Variable.ttf); }}
@font-face {{ font-family: Atkinson; src: url(../../../assets/fonts/atkinson_hyperlegible/AtkinsonHyperlegible-Regular.ttf); }}
body {{ margin: 0; width: 1400px; background: {INK}; color: {BONE}; font-family: Atkinson, sans-serif; }}
h1 {{ font-family: Cinzel; color: {BRASS_LIGHT}; font-size: 34px; margin: 0; padding: 24px 32px 4px; }}
h2 {{ font-family: Cinzel; color: {BRASS_LIGHT}; font-size: 24px; margin: 18px 32px 8px; }}
.sub {{ padding: 0 32px 14px; color: #B8B0A0; font-size: 17px; }}
.head, .row {{ display: grid; grid-template-columns: 330px 130px 150px 100px 100px 100px 100px; align-items: center; margin: 0 32px; }}
.head div {{ font-size: 14px; color: #A8A090; text-align: center; padding-bottom: 6px; }}
.row {{ border-top: 1px solid {SLATE}; padding: 2px 0; }}
.name {{ font-family: Cinzel; font-size: 24px; color: {BRASS_LIGHT}; }}
.name span {{ font-family: Atkinson; font-size: 15px; color: #A8A090; margin-left: 10px; }}
.name em {{ display: block; font-family: Atkinson; font-style: normal; font-size: 15px; color: #C8C0B0; margin-top: 2px; }}
.cell {{ display: flex; align-items: center; justify-content: center; height: 128px; }}
.gl {{ width: 96px; height: 96px; background: {WINDOW_FILL}; border-radius: 14px; }}
.cell.dark {{ background: {SLATE}; height: 64px; margin: 0 10px; border-radius: 8px; }}
.cell.light {{ background: {WINDOW_FILL}; height: 64px; margin: 0 10px; border-radius: 8px; }}
.sil {{ filter: brightness(0); }}
.name i {{ display: block; font-family: Atkinson; font-style: normal; font-size: 13px; color: #8F897C; }}
.grey {{ filter: grayscale(1); }}
.combos {{ display: grid; grid-template-columns: repeat(8, 1fr); gap: 8px 4px; margin: 0 32px; }}
.combo {{ text-align: center; font-size: 13px; color: #B8B0A0; }}
.strip {{ display: flex; gap: 24px; margin: 18px 32px 28px; padding: 14px 16px; background: {VELVET}; border: 2px solid {BRASS_DARK}; border-radius: 12px; align-items: center; }}
.strip b {{ font-weight: 400; color: #A8A090; }}
.g23 {{ display: grid; grid-template-columns: repeat(3, 36px); gap: 3px; }}
</style></head><body>
<h1>Symbol faces</h1>
<div class="sub">assets/ui/hud/dice/d6/&lt;face file&gt;.svg and .png, 160 × 160. One glyph per symbol; a face repeats each glyph for its count. {len(faces)} faces cover every data die and every face the bag generator can build.</div>
<div class="head"><div></div><div>glyph</div><div>face, 120 px</div><div>40 px</div><div>28 px</div><div>glyph silhouette</div><div>greyscale</div></div>
{rows}
<h2>Counts and mixes</h2>
<div class="combos">{combos}</div>
<div class="strip"><b>Bag grid cell (36 px), a Fork die:</b><div class="g23">{grid}</div></div>
</body></html>
"""


def render_pngs(names: list[str]) -> None:
    jobs = [{"in": str(ROOT / OUT_DIR / f"{n}.svg"), "out": str(ROOT / OUT_DIR / f"{n}.png"), "w": DIE, "h": DIE} for n in names]
    with tempfile.NamedTemporaryFile("w", suffix=".json", delete=False) as fh:
        json.dump(jobs, fh)
    subprocess.run(["node", str(ROOT / "tools/art/render_batch.js"), fh.name], check=True)
    Path(fh.name).unlink()


def main() -> None:
    ids = symbol_ids()
    missing = [i for i in ids if i not in ICONS]
    if missing:
        raise SystemExit(f"no glyph drawn for symbol ids {missing}: add one to ICONS")
    faces = all_faces()
    for name, face in faces.items():
        write(f"{OUT_DIR}/{name}.svg", face_svg(face))
    render_pngs(list(faces))
    write("docs/art/mockups/symbol_faces.html", sheet_html(ids, faces))
    if "--render" in sys.argv[1:]:
        h = 150 + 132 * len(ids) + 520
        subprocess.run(["node", str(ROOT / "tools/art/render.js"), str(ROOT / "docs/art/mockups/symbol_faces.html"),
                        str(ROOT / "docs/art/mockups/symbol_faces.png"), "1400", str(h), "1", INK], check=True)
    print(f"{len(ids)} glyphs, {len(faces)} d6 faces (SVG + PNG) and the contact sheet written")


if __name__ == "__main__":
    main()
