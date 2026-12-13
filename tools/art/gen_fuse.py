"""Hero Fuse telegraph (core rules 5.9, art guide section 21) and the routine UI pieces (art guide section 20).

Run: python3 tools/art/gen_fuse.py            (SVGs, theme, hiss sound)
     python3 tools/art/gen_fuse.py --mockup   (docs/art/mockups/fuse_telegraph.png; needs node + Playwright)

The Fuse files are drawn in white over an Ink keyline. The board tints them with
the caster's player colour (CanvasItem.modulate = FuseTelegraph colour
player_<slot>), so the white parts take the colour and the Ink stays dark. They
are told apart from monster telegraphs by pattern as well as colour: a braided
cord outline (long dash, short dash) instead of a solid band, and a fill of
small sparks instead of a hatch. No new signal colour is used.
"""
from __future__ import annotations

import json
import math
import subprocess
import sys
from pathlib import Path

import numpy as np

import gen_sfx as S
from svgkit import ROOT, f, svg_doc, write

INK, BONE, LAMP, IRON, BRASS = "#0E1420", "#E6E0D2", "#FFE08A", "#3B3A3F", "#B08D46"
HOSTILE = "#E5484D"
WHITE = "#FFFFFF"
FUSE = "assets/ui/telegraphs/fuse"
TEL = "assets/ui/telegraphs"
HUD = "assets/ui/hud"
ICONS = "assets/ui/icons"
THEME = "assets/ui/theme/fuse_telegraph_theme.tres"
THEME_TYPE = "FuseTelegraph"
# Player ring colours (art guide 4.5): the Fuse takes the caster's slot colour.
PLAYERS = ["#FBFFCE", "#BAE810", "#A4E0F5", "#3E8AA8", "#CFA780", "#A4596F"]
PLAYER_MARKS = ["dot", "cross", "diamond", "bar", "chevron", "star"]
AIMED, MARKED = "#FC6E0A", "#A861F2"

HEX = "128,6 250.98,77 250.98,219 128,290 5.02,219 5.02,77"
CORD_DASH = "26 8 6 8"  # braided cord: long, short


def ring_path(cx, cy, r_out, r_in) -> str:
    return (f"M {f(cx - r_out)} {f(cy)} A {f(r_out)} {f(r_out)} 0 1 0 {f(cx + r_out)} {f(cy)} "
            f"A {f(r_out)} {f(r_out)} 0 1 0 {f(cx - r_out)} {f(cy)} Z "
            f"M {f(cx - r_in)} {f(cy)} A {f(r_in)} {f(r_in)} 0 1 1 {f(cx + r_in)} {f(cy)} "
            f"A {f(r_in)} {f(r_in)} 0 1 1 {f(cx - r_in)} {f(cy)} Z")


# ------------------------------------------------------------------ Fuse telegraph

def fuse_files() -> dict[str, str]:
    o = {}
    # per-hex outline: Ink band, then the white braided cord (tinted by the player colour)
    o[f"{FUSE}/fuse_hex_outline.svg"] = svg_doc(256, 296,
        f'<polygon points="{HEX}" fill="none" stroke="{INK}" stroke-width="14"/>'
        f'<polygon points="{HEX}" fill="none" stroke="{WHITE}" stroke-width="8" stroke-dasharray="{CORD_DASH}"/>')
    # per-hex fill: a scatter of small four-point sparks, about 35% cover, inside the hex
    sparks = []
    for j in range(7):
        for i in range(6):
            x = 30 + i * 40 + (20 if j % 2 else 0)
            y = 40 + j * 36
            if 128 - abs(x - 128) * 0.58 > abs(y - 148) - 100 and 18 < x < 238:
                sparks.append(f'<path d="M {x} {y - 7} L {x + 2} {y - 2} L {x + 7} {y} L {x + 2} {y + 2} L {x} {y + 7} L {x - 2} {y + 2} L {x - 7} {y} L {x - 2} {y - 2} Z" fill="{WHITE}"/>')
    o[f"{FUSE}/fuse_hex_fill.svg"] = svg_doc(256, 296,
        f'<polygon points="{HEX}" fill="{WHITE}" opacity="0.16"/>' + f'<g opacity="0.7">{"".join(sparks)}</g>')
    # countdown: the Bell bar style ring (track and draining fill, no numbers) around a badge
    S_, c = 112, 56
    o[f"{FUSE}/fuse_ring_under.svg"] = svg_doc(S_, S_,
        f'<circle cx="{c}" cy="{c}" r="{c - 1}" fill="{INK}"/><path d="{ring_path(c, c, c - 6, c - 20)}" fill="#08070B" fill-rule="evenodd"/>')
    braid = "".join(f'<path d="M {f(c + (c - 13) * math.cos(a))} {f(c + (c - 13) * math.sin(a))} l {f(4 * math.cos(a + 1.2))} {f(4 * math.sin(a + 1.2))}" '
                    f'stroke="{INK}" stroke-width="2" opacity="0.55"/>' for a in [k * math.pi / 12 for k in range(24)])
    o[f"{FUSE}/fuse_ring_fill.svg"] = svg_doc(S_, S_, f'<path d="{ring_path(c, c, c - 7, c - 19)}" fill="{WHITE}" fill-rule="evenodd"/>' + braid)
    # the burning end of the cord: rides the fill's leading edge (rotate it to the remaining fraction)
    o[f"{FUSE}/fuse_spark.svg"] = svg_doc(40, 40,
        f'<circle cx="20" cy="20" r="16" fill="{LAMP}" opacity="0.35"/>'
        f'<path d="M 20 4 L 23 16 L 36 20 L 23 24 L 20 36 L 17 24 L 4 20 L 17 16 Z" fill="{LAMP}" stroke="{INK}" stroke-width="2"/>'
        f'<circle cx="20" cy="20" r="4" fill="{WHITE}"/>')
    # badge in the ring's middle: the player's shape mark sits on it (icons/player_mark_<mark>)
    o[f"{FUSE}/fuse_badge.svg"] = svg_doc(72, 72,
        f'<circle cx="36" cy="36" r="34" fill="{INK}"/><circle cx="36" cy="36" r="29" fill="#1A1620" stroke="{WHITE}" stroke-width="4"/>')
    # open sockets: notches on the ring's rim, empty or lit; a guttering spark for an empty charge socket
    o[f"{FUSE}/fuse_socket_empty.svg"] = svg_doc(24, 24, f'<rect x="3" y="3" width="18" height="18" rx="4" fill="{INK}" stroke="{WHITE}" stroke-width="3"/>')
    o[f"{FUSE}/fuse_socket_filled.svg"] = svg_doc(24, 24,
        f'<rect x="3" y="3" width="18" height="18" rx="4" fill="{WHITE}" stroke="{INK}" stroke-width="3"/><circle cx="12" cy="12" r="4" fill="{LAMP}"/>')
    o[f"{FUSE}/fuse_gutter_spark.svg"] = svg_doc(40, 40,
        f'<path d="M 20 34 Q 12 24 18 16 Q 20 22 24 20 Q 26 12 22 6 Q 32 14 28 26 Q 26 32 20 34 Z" fill="{LAMP}" stroke="{INK}" stroke-width="2.5" opacity="0.9"/>'
        f'<path d="M 10 10 l 4 4 M 32 8 l -3 4 M 6 24 l 5 0" stroke="{BONE}" stroke-width="2.5" stroke-linecap="round"/>')
    # Clung: a short cord from the badge to the unit it rides; Carried: the ring under the caster's feet
    o[f"{FUSE}/fuse_cord.svg"] = svg_doc(128, 32,
        f'<path d="M 4 16 C 36 0 60 32 92 16 S 120 12 124 16" stroke="{INK}" stroke-width="11" fill="none" stroke-linecap="round"/>'
        f'<path d="M 4 16 C 36 0 60 32 92 16 S 120 12 124 16" stroke="{WHITE}" stroke-width="5" fill="none" stroke-linecap="round" stroke-dasharray="{CORD_DASH}"/>')
    o[f"{FUSE}/fuse_carried_ring.svg"] = svg_doc(256, 112,
        f'<ellipse cx="128" cy="56" rx="112" ry="40" fill="none" stroke="{INK}" stroke-width="12"/>'
        f'<ellipse cx="128" cy="56" rx="112" ry="40" fill="none" stroke="{WHITE}" stroke-width="6" stroke-dasharray="{CORD_DASH}"/>')
    return o


FUSE_ICONS = {
    "hex_outline": "fuse_hex_outline", "hex_fill": "fuse_hex_fill", "ring_under": "fuse_ring_under", "ring_fill": "fuse_ring_fill",
    "spark": "fuse_spark", "badge": "fuse_badge", "socket_empty": "fuse_socket_empty", "socket_filled": "fuse_socket_filled",
    "gutter_spark": "fuse_gutter_spark", "cord": "fuse_cord", "carried_ring": "fuse_carried_ring",
}


def _gc(hex_: str, a: float = 1.0) -> str:
    r, g, b = (int(hex_[i:i + 2], 16) / 255 for i in (1, 3, 5))
    return f"Color({r:.6g}, {g:.6g}, {b:.6g}, {a:g})"


def fuse_theme() -> str:
    """Theme type FuseTelegraph: tint colours per player slot plus the shared colours, and every Fuse texture."""
    colours = {f"player_{i + 1}": c for i, c in enumerate(PLAYERS)}
    colours.update({"outline": INK, "spark": LAMP, "ally_hit": HOSTILE})
    icons = {k: f"res://{FUSE}/{v}.svg" for k, v in FUSE_ICONS.items()}
    icons.update({f"mark_{i + 1}": f"res://{ICONS}/player_mark_{m}.svg" for i, m in enumerate(PLAYER_MARKS)})
    ext = "".join(f'[ext_resource type="Texture2D" path="{p}" id="{i + 1}"]\n' for i, p in enumerate(icons.values()))
    lines = [f"{THEME_TYPE}/colors/{k} = {_gc(c)}" for k, c in sorted(colours.items())]
    lines += [f"{THEME_TYPE}/constants/final_pulse_ms = 1000", f"{THEME_TYPE}/constants/socket_close_ms = 1000"]
    lines += [f'{THEME_TYPE}/icons/{k} = ExtResource("{i + 1}")' for i, k in enumerate(icons)]
    return f'[gd_resource type="Theme" load_steps={len(icons) + 1} format=3]\n\n{ext}\n[resource]\n' + "\n".join(lines) + "\n"


def fuse_sfx() -> None:
    """The final-second hiss: noise rising in pitch and level over 1.0 s, cut dead at the end so the effect's own sound takes over."""
    d = 1.0
    n = S.noise(d)
    hiss = S.lowpass(n, 0.15) * np.linspace(0.2, 0.6, len(n)) + (n - S.lowpass(n, 0.5)) * np.linspace(0.1, 1.0, len(n))
    crackle = np.zeros(len(n))
    rng = np.random.default_rng(7)
    for at in sorted(rng.uniform(0.1, 0.95, 18)):
        i = int(at * S.SR)
        k = min(220, len(n) - i)
        crackle[i:i + k] += rng.uniform(-1, 1, k) * np.exp(-np.arange(k) / 40) * (0.3 + at)
    (ROOT / "assets/sfx/fuse").mkdir(parents=True, exist_ok=True)
    S.save("fuse/fuse_hiss", hiss * np.minimum(S.t_(d) / 0.05, 1) + crackle * 0.6, -4.0)


# ------------------------------------------------------------------ routine UI (art guide section 20)

def routine_ui_files() -> dict[str, str]:
    o = {}
    pip = lambda fill: svg_doc(24, 24, f'<circle cx="12" cy="12" r="9" fill="{fill}" stroke="{INK}" stroke-width="3"/>' + ("" if fill != INK else f'<circle cx="12" cy="12" r="6" fill="none" stroke="{BONE}" stroke-width="2.5"/>'))
    o[f"{TEL}/routine_pip_empty.svg"] = pip(INK)
    o[f"{TEL}/routine_pip_filled.svg"] = pip(BONE)
    o[f"{TEL}/routine_pip_lulled.svg"] = svg_doc(24, 24,
        f'<path d="M 12 2 C 16 9 20 12 20 16 A 8 8 0 0 1 4 16 C 4 12 8 9 12 2 Z" fill="#F4F1E6" stroke="{INK}" stroke-width="3" stroke-linejoin="round"/>'
        f'<path d="M 8 16 Q 8 12 11 10" stroke="#B9C2C0" stroke-width="2" fill="none"/>')
    # quiet steps: a lone badge over the monster
    spiral = " ".join(f"{f(32 + (2 + t * 1.6) * math.cos(t))},{f(32 + (2 + t * 1.6) * math.sin(t))}" for t in [k * 0.25 for k in range(0, 61)])
    o[f"{TEL}/quiet_windup_badge.svg"] = svg_doc(64, 64,
        f'<circle cx="32" cy="32" r="29" fill="{INK}"/><circle cx="32" cy="32" r="25" fill="#1A1620" stroke="{BONE}" stroke-width="4"/>'
        f'<polyline points="{spiral}" fill="none" stroke="{BONE}" stroke-width="3.5" stroke-linecap="round"/>')
    o[f"{TEL}/quiet_winded_badge.svg"] = svg_doc(64, 64,
        f'<circle cx="32" cy="32" r="29" fill="{INK}"/><circle cx="32" cy="32" r="25" fill="#1A1620" stroke="{BONE}" stroke-width="4"/>'
        f'<path d="M 14 34 Q 20 24 28 30 T 40 28" stroke="{BONE}" stroke-width="4" fill="none" stroke-linecap="round"/>'
        f'<path d="M 44 26 q 6 -2 6 4" stroke="{BONE}" stroke-width="4" fill="none" stroke-linecap="round"/>'
        f'<path d="M 22 42 l 6 0 M 34 42 l 4 0" stroke="{BONE}" stroke-width="3.5" stroke-linecap="round"/>')
    # Exposed: an open, cracked shell (the icon beside a Winded badge)
    o[f"{ICONS}/status_exposed.svg"] = svg_doc(48, 48,
        f'<circle cx="24" cy="24" r="22" fill="{INK}"/>'
        f'<path d="M 10 30 A 14 14 0 0 1 38 30 Z" fill="none" stroke="{BONE}" stroke-width="4" stroke-linejoin="round"/>'
        f'<path d="M 24 16 L 21 23 L 26 26 L 23 31" stroke="{BONE}" stroke-width="3.5" fill="none" stroke-linejoin="round"/>'
        f'<path d="M 8 36 L 40 36" stroke="{BONE}" stroke-width="3.5" stroke-linecap="round"/>')
    # leap arc: one hex step long (256 px at 2x) from its left end (0, 112); scale x by the hexes leapt
    o[f"{TEL}/paths/leap_arc_enemy.svg"] = svg_doc(256, 128,
        f'<path d="M 8 112 Q 128 -28 248 112" stroke="{INK}" stroke-width="16" fill="none" stroke-linecap="round"/>'
        f'<path d="M 8 112 Q 128 -28 248 112" stroke="{AIMED}" stroke-width="9" fill="none" stroke-linecap="round" stroke-dasharray="0.1 18"/>')
    # boss routine plate under the boss bar (the name is a Label on it); 9-slice margins 24 x 12
    o[f"{HUD}/boss_routine_plate.svg"] = svg_doc(320, 48,
        f'<rect x="0" y="0" width="320" height="48" rx="12" fill="{INK}"/><rect x="3" y="3" width="314" height="42" rx="10" fill="#3A2B14"/>'
        f'<rect x="3" y="3" width="314" height="42" rx="10" fill="none" stroke="{BRASS}" stroke-width="2.5"/>'
        f'<circle cx="16" cy="24" r="4" fill="{BRASS}"/><circle cx="304" cy="24" r="4" fill="{BRASS}"/>')
    return o


# ------------------------------------------------------------------ mockup

def mockup() -> None:
    """Fuse hexes in each player colour beside Aimed, Marked and ally-danger hexes, in colour and greyscale."""
    tmp = Path("/tmp/bb_fuse")
    tmp.mkdir(parents=True, exist_ok=True)
    W, H = 1920, 900
    def tile(path: str, x: float, y: float, tint: str | None) -> str:
        s = (ROOT / path).read_text()
        body = s[s.index(">") + 1:s.rindex("</svg>")]
        if tint:
            body = body.replace(WHITE, tint)
        return f'<g transform="translate({f(x)} {f(y)}) scale(0.5)">{body}</g>'
    def scene(grey: bool) -> str:
        b = [f'<rect width="{W}" height="{H}" fill="#2B3138"/>']
        for row in range(4):
            for col in range(15):
                b.append(tile("assets/tiles/tile_floor_cobble.svg", 40 + col * 128 + (64 if row % 2 else 0), 60 + row * 111, None) if (ROOT / "assets/tiles/tile_floor_cobble.svg").exists() else "")
        for i, c in enumerate(PLAYERS):
            x, y = 40 + i * 128 * 2, 60
            b.append(tile(f"{FUSE}/fuse_hex_fill.svg", x, y, c) + tile(f"{FUSE}/fuse_hex_outline.svg", x, y, c))
            b.append(tile(f"{FUSE}/fuse_ring_under.svg", x + 8, y + 170, None) + tile(f"{FUSE}/fuse_ring_fill.svg", x + 8, y + 170, c)
                     + tile(f"{FUSE}/fuse_badge.svg", x + 18, y + 180, c) + tile(f"{ICONS}/player_mark_{PLAYER_MARKS[i]}.svg", x + 24, y + 186, None))
        for i, (fill, outline) in enumerate((("aimed_hex_fill", "aimed_hex_outline"), ("marked_hex_fill", "marked_hex_outline"), ("ally_danger_hex_fill", "ally_danger_hex_outline"))):
            x, y = 40 + i * 256 + 128, 560
            b.append(tile(f"{TEL}/{fill}.svg", x, y, None) + tile(f"{TEL}/{outline}.svg", x, y, None))
            fx = x + 128
            b.append(tile(f"{FUSE}/fuse_hex_fill.svg", fx, y, PLAYERS[i]) + tile(f"{FUSE}/fuse_hex_outline.svg", fx, y, PLAYERS[i]))
        filt = '<filter id="g"><feColorMatrix type="saturate" values="0"/></filter>' if grey else ""
        g0, g1 = ('<g filter="url(#g)">', "</g>") if grey else ("", "")
        return f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}"><defs>{filt}</defs>{g0}{"".join(b)}{g1}</svg>'
    jobs = []
    for grey in (False, True):
        p = tmp / f"fuse_{'grey' if grey else 'colour'}.svg"
        p.write_text(scene(grey))
        jobs.append({"in": str(p), "out": str(tmp / f"{p.stem}.png"), "w": W, "h": H})
    (tmp / "jobs.json").write_text(json.dumps(jobs))
    subprocess.run(["node", str(ROOT / "tools/art/render_batch.js"), str(tmp / "jobs.json")], check=True)
    from PIL import Image
    a, b = Image.open(tmp / "fuse_colour.png").convert("RGB"), Image.open(tmp / "fuse_grey.png").convert("RGB")
    out = Image.new("RGB", (W, H * 2))
    out.paste(a, (0, 0))
    out.paste(b, (0, H))
    out = out.resize((W // 2, H))
    out.quantize(256, dither=Image.Dither.FLOYDSTEINBERG).save(ROOT / "docs/art/mockups/fuse_telegraph.png", optimize=True)
    print("mockup written")


if __name__ == "__main__":
    if "--mockup" in sys.argv:
        mockup()
        sys.exit(0)
    files = fuse_files()
    files.update(routine_ui_files())
    files[THEME] = fuse_theme()
    for p, t in files.items():
        write(p, t)
    fuse_sfx()
    print(f"{len(files)} files written, fuse hiss written")
