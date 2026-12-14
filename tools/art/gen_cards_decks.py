"""Play effects for the Kitchen Witch and Stoker decks, key cap icons, and the
card-art helpers gen_cards_classes.py shares (clock, blob, zed, aim_arrow).

Run: python3 tools/art/gen_cards_decks.py

- Card art for these decks is painted by gen_cards.py and gen_cards_classes.py.
- Play effects: res://assets/vfx/cards/<card id>.tscn (CPUParticles2D plus an
  autoplaying ring, no scripts, one-shot, at the hero's hex when the card is
  played; free after 1 s) and res://assets/sfx/cards/<card id>.wav (44.1 kHz
  16-bit mono, at most 0.6 s, fixed seed), for all 20 cards of both decks.
- Key caps: res://assets/ui/hud/keys/<key>.svg, 2x, 72 px tall. Crisp SVG, no
  filters, no <text>: a brass key cap on a dark iron skirt with the label
  outlined from Atkinson Hyperlegible Bold in Bone. AssetLookup.key_cap(key)
  finds them; KEYS below lists every key the docs/ui pages name.
"""
from __future__ import annotations

import json
import math
from pathlib import Path

import numpy as np

import gen_cards as C
import gen_sfx as S
import gen_sprites as G
from gen_moves import ring_anim
from gen_vfx import Scene, burst
from svgkit import BONE, BRASS, BRASS_DARK, BRASS_DEEP, BRASS_LIGHT, INK, IRON, IRON_LIGHT, ROOT, Outliner, f, svg_doc, write

TMP = Path("/tmp/bb_cards_decks")
AW, AH = C.AW, C.AH
KEYS_DIR = "assets/ui/hud/keys/%s.svg"

# Element and signal colours (docs/rules/elements.md, guide section 3).
MILK = "#FAF6E9"
CHEESE = "#F6E329"
CURD = "#E8D27A"
BUTTER = "#F2D36B"
STEAM = C.STEAM
WARD = "#B9C7D6"
EMBER = "#F0A050"
SLAG = "#FF7A2A"
RUST = "#9A4A24"
AIMED = "#FC6E0A"
HOSTILE = "#E5484D"


def defs_of(P: G.Paint) -> str:
    return f'<defs>{"".join(P.defs.values())}</defs>'


def clock(cx: float, cy: float, r: float, frac: float, col: str = BRASS) -> str:
    """A small brass timer: dial with a filled wedge for the time still to run."""
    a0 = -math.pi / 2
    a1 = a0 + 2 * math.pi * frac
    big = 1 if frac > 0.5 else 0
    wedge = (f'M {f(cx)} {f(cy)} L {f(cx)} {f(cy - r + 5)} '
             f'A {f(r - 5)} {f(r - 5)} 0 {big} 1 {f(cx + (r - 5) * math.cos(a1))} {f(cy + (r - 5) * math.sin(a1))} Z')
    return (f'<circle cx="{f(cx)}" cy="{f(cy)}" r="{f(r)}" fill="{col}" stroke="#2B2010" stroke-width="4"/>'
            f'<circle cx="{f(cx)}" cy="{f(cy)}" r="{f(r - 5)}" fill="#141012"/>'
            f'<path d="{wedge}" fill="{EMBER}" opacity="0.75"/>'
            f'<path d="M {f(cx)} {f(cy)} L {f(cx + (r - 8) * math.cos(a1))} {f(cy + (r - 8) * math.sin(a1))}" stroke="{BONE}" stroke-width="3" stroke-linecap="round"/>')


def blob(cx: float, cy: float, rx: float, ry: float, col: str, seed: int, op: float = 1.0, bumps: int = 9) -> str:
    """An irregular puddle or lump."""
    import random
    rnd = random.Random(seed)
    pts = []
    for i in range(bumps):
        a = 2 * math.pi * i / bumps
        k = rnd.uniform(0.8, 1.15)
        pts.append((cx + rx * k * math.cos(a), cy + ry * k * math.sin(a)))
    d = f"M {f(pts[0][0])} {f(pts[0][1])}"
    for i in range(bumps):
        p0, p1 = pts[i], pts[(i + 1) % bumps]
        mx, my = (p0[0] + p1[0]) / 2, (p0[1] + p1[1]) / 2
        d += f" Q {f(p0[0])} {f(p0[1])} {f(mx)} {f(my)}"
    return f'<path d="{d} Z" fill="{col}" opacity="{f(op)}" stroke="#2B2010" stroke-width="2.5" stroke-opacity="0.5"/>'


def die(cx: float, cy: float, s: float, rot: float, pips: int, body: str = BONE, glow: bool = False) -> str:
    spots = {1: [(0, 0)], 2: [(-1, -1), (1, 1)], 3: [(-1, -1), (0, 0), (1, 1)], 4: [(-1, -1), (1, -1), (-1, 1), (1, 1)],
             5: [(-1, -1), (1, -1), (0, 0), (-1, 1), (1, 1)], 6: [(-1, -1), (1, -1), (-1, 0), (1, 0), (-1, 1), (1, 1)]}[pips] if pips else []
    h = s / 2
    g = (f'<rect x="{f(-h)}" y="{f(-h)}" width="{f(s)}" height="{f(s)}" rx="{f(s * 0.18)}" fill="{body}" stroke="{INK}" stroke-width="4"/>'
         + "".join(f'<circle cx="{f(x * s * 0.27)}" cy="{f(y * s * 0.27)}" r="{f(s * 0.08)}" fill="{INK}"/>' for x, y in spots))
    if not pips:  # a Blank: a dashed ring, as the HUD shows a waiting Blank
        g += f'<circle cx="0" cy="0" r="{f(s * 0.28)}" fill="none" stroke="{INK}" stroke-width="3" stroke-dasharray="5 5"/>'
    halo = f'<circle cx="{f(cx)}" cy="{f(cy)}" r="{f(s * 0.95)}" fill="url(#ember)"/>' if glow else ""
    return halo + f'<g transform="translate({f(cx)} {f(cy)}) rotate({f(rot)})">{g}</g>'


def zed(x: float, y: float, s: float, op: float = 0.85) -> str:
    return (f'<path d="M {f(x)} {f(y)} L {f(x + s)} {f(y)} L {f(x)} {f(y + s)} L {f(x + s)} {f(y + s)}" fill="none" '
            f'stroke="{MILK}" stroke-width="{f(max(3, s / 6))}" stroke-linejoin="round" stroke-linecap="round" opacity="{f(op)}"/>')


def aim_arrow(x0: float, y0: float, cx: float, cy: float, x1: float, y1: float) -> str:
    """An Aimed-orange tether bent from (x0, y0) through (cx, cy) to (x1, y1), with a head."""
    a = math.atan2(y1 - cy, x1 - cx)
    hx1, hy1 = x1 - 18 * math.cos(a - 0.45), y1 - 18 * math.sin(a - 0.45)
    hx2, hy2 = x1 - 18 * math.cos(a + 0.45), y1 - 18 * math.sin(a + 0.45)
    return (f'<path d="M {f(x0)} {f(y0)} Q {f(cx)} {f(cy)} {f(x1)} {f(y1)}" fill="none" stroke="{AIMED}" stroke-width="6" '
            f'stroke-dasharray="14 8" stroke-linecap="round" opacity="0.9"/>'
            f'<path d="M {f(x1)} {f(y1)} L {f(hx1)} {f(hy1)} L {f(hx2)} {f(hy2)} Z" fill="{AIMED}"/>')


# The deck card art itself is painted by gen_cards_classes.py (and gen_cards.py for the
# cards it already had); this file keeps the shared helpers it uses.
CARDS: dict = {}


def card_art_svg(card: str, seed: int) -> str:
    """The deck card in gen_cards' scene wrapper (same defs, filters, backdrop and vignette)."""
    saved = dict(C.CARDS)
    C.CARDS[card] = CARDS[card]
    try:
        return C.card_art_svg(card, seed)
    finally:
        C.CARDS.clear()
        C.CARDS.update(saved)


def jobs() -> list[dict]:
    TMP.mkdir(parents=True, exist_ok=True)
    out = []
    for k, card in enumerate(CARDS):
        src = TMP / f"{card}.svg"
        src.write_text(card_art_svg(card, 120 + k))
        out.append({"in": str(src), "out": str(ROOT / (C.ART % card)), "w": AW, "h": AH})
    return out


# ------------------------------------------------------------------ key caps

KH = 72  # cap height at 2x (36 px at 1x)
# file name -> (label, width at 2x). Every key docs/ui names: the dice keys (Space, Q, W, E, R),
# hand slots 1 to 9, menu focus (arrows and WASD), Enter, Esc, Tab, Shift and F1.
KEYS: dict[str, tuple[str, int]] = {
    "space": ("Space", 232), "q": ("Q", 72), "w": ("W", 72), "e": ("E", 72), "r": ("R", 72),
    "a": ("A", 72), "s": ("S", 72), "d": ("D", 72),
    **{str(n): (str(n), 72) for n in range(1, 10)},
    "esc": ("Esc", 104), "tab": ("Tab", 104), "f1": ("F1", 88), "enter": ("Enter", 136), "shift": ("Shift", 136),
    "up": ("", 72), "down": ("", 72), "left": ("", 72), "right": ("", 72),
}
ARROW_TURN = {"up": 0, "right": 90, "down": 180, "left": 270}

_OUTLINER: list[Outliner] = []


def outliner() -> Outliner:
    if not _OUTLINER:
        _OUTLINER.append(Outliner(ROOT / "assets/fonts/atkinson_hyperlegible/AtkinsonHyperlegible-Bold.ttf"))
    return _OUTLINER[0]


def key_svg(name: str) -> str:
    label, w = KEYS[name]
    h = KH
    defs = (f'<linearGradient id="top" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#2E2724"/><stop offset="1" stop-color="#191412"/></linearGradient>'
            f'<linearGradient id="rim" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="{BRASS_LIGHT}"/>'
            f'<stop offset="0.5" stop-color="{BRASS}"/><stop offset="1" stop-color="{BRASS_DARK}"/></linearGradient>'
            f'<linearGradient id="skirt" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{IRON_LIGHT}"/><stop offset="1" stop-color="{IRON}"/></linearGradient>')
    b = [  # iron skirt (the key's depth), then the brass-rimmed top
        f'<rect x="3" y="9" width="{w - 6}" height="{h - 12}" rx="12" fill="url(#skirt)" stroke="{INK}" stroke-width="4"/>',
        f'<rect x="5" y="3" width="{w - 10}" height="{h - 16}" rx="11" fill="url(#rim)" stroke="{INK}" stroke-width="3"/>',
        f'<rect x="11" y="8" width="{w - 22}" height="{h - 27}" rx="8" fill="url(#top)" stroke="{BRASS_DEEP}" stroke-width="2"/>',
        f'<path d="M 17 11 L {w - 17} 11" stroke="{BRASS_LIGHT}" stroke-width="1.5" stroke-linecap="round" opacity="0.35"/>',
    ]
    cx, cy = w / 2, 8 + (h - 27) / 2
    if name in ARROW_TURN:
        d = "M 0 -13 L 12 1 L 5 1 L 5 13 L -5 13 L -5 1 L -12 1 Z"
        g = f'transform="translate({f(cx)} {f(cy)}) rotate({ARROW_TURN[name]})"'
        b.append(f'<path {g} d="{d}" fill="{BONE}" stroke="{INK}" stroke-width="1.5" stroke-linejoin="round"/>')
    else:
        cap = 24 if len(label) == 1 else 18  # cap height in px
        size = cap / 0.69
        d, adv = outliner().word(label, 0, 0, size)
        b.append(f'<g transform="translate({f(cx - adv / 2)},{f(cy + cap / 2)})"><path d="{d}" fill="{BONE}" stroke="{INK}" stroke-width="0.8"/></g>')
    return svg_doc(w, h, "".join(b), defs)


# ------------------------------------------------------------------ play effects

VFX_DIR = "assets/vfx/cards/%s.tscn"
SFX_LIMIT = 0.6  # seconds

# The 20 cards of both decks, in page order.
DECK_KITCHEN_WITCH = ["simmer", "ladle_lob", "three_course_supper", "packed_lunch", "boil_over", "second_helping",
                      "rennet", "bedtime_milk", "butter_churn", "souffle"]
DECK_STOKER = ["shovel", "blow_the_valve", "banked_coals", "hot_coal_in_the_pocket", "shovel_a_clinker", "shift_whistle",
               "tap_the_slag", "bleed_the_line", "coal_hook", "riddle_the_grate"]
WHITE = "#FFFFFF"
GREY_ASH = "#8F897C"
FERMENT = "#677327"


def fx(root: str, ring: tuple | None, layers: list[tuple]) -> str:
    """One scene: optional ring (texture, colour, length, s0, s1) and burst layers (name, texture, amount, life, vel, colours, kwargs)."""
    sc = Scene()
    for name, tex, amount, life, vel, colours, kw in layers:
        burst(sc, name, tex, amount, life, vel, colours, **kw)
    if ring:
        tex, colour, length, s0, s1 = ring
        ring_anim(sc, "play", tex, colour, length, s0, s1)
    return sc.text(root)


def play_scenes() -> dict[str, str]:
    up = {"direction": (0, -1)}
    return {
        # Kitchen Witch
        "simmer": fx("Simmer", ("hex_glow", "#F8D28A", 0.6, 0.4, 1.0), [
            ("Steam", "puff", 10, 0.9, (30, 70), [(0, MILK, 0.8), (1, STEAM, 0)], {"scale": (0.8, 1.4), "gravity": (0, -120), "spread": 30, "radius": 20, **up}),
            ("Bubbles", "dot_soft", 12, 0.6, (40, 90), [(0, CHEESE, 1), (1, FERMENT, 0)], {"scale": (0.3, 0.6), "gravity": (0, -60), "spread": 50, **up})]),
        "ladle_lob": fx("LadleLob", None, [
            ("Stew", "droplet", 14, 0.6, (220, 320), [(0, MILK, 1), (1, "#D8CDB4", 0)], {"scale": (0.5, 0.9), "gravity": (0, 600), "spread": 35, "direction": (1, -1), "align": True}),
            ("Fleck", "dot_soft", 8, 0.5, (120, 200), [(0, CHEESE, 1), (1, CHEESE, 0)], {"scale": (0.3, 0.5), "gravity": (0, 500), "spread": 45, "direction": (1, -1)})]),
        "three_course_supper": fx("ThreeCourseSupper", ("ring", "#F8D28A", 0.6, 0.2, 1.6), [
            ("Milk", "droplet", 10, 0.7, (160, 240), [(0, MILK, 1), (1, MILK, 0)], {"scale": (0.5, 0.8), "gravity": (0, 300), "align": True}),
            ("Cheese", "star4", 10, 0.7, (140, 220), [(0, CHEESE, 1), (1, CHEESE, 0)], {"scale": (0.4, 0.8), "angular": (-200, 200)}),
            ("Ferment", "puff", 6, 0.8, (40, 90), [(0, FERMENT, 0.8), (1, FERMENT, 0)], {"scale": (0.8, 1.3), "radius": 30})]),
        "packed_lunch": fx("PackedLunch", ("hex_glow", WARD, 0.5, 0.3, 0.8), [
            ("Crumbs", "dot_soft", 8, 0.5, (60, 120), [(0, "#C8B48A", 1), (1, "#C8B48A", 0)], {"scale": (0.3, 0.5), "gravity": (0, 200)}),
            ("Tie", "star4", 4, 0.5, (30, 60), [(0, BRASS_LIGHT, 1), (1, BRASS, 0)], {"scale": (0.5, 0.8), "angular": (-90, 90)})]),
        "boil_over": fx("BoilOver", ("ring", MILK, 0.5, 0.2, 1.4), [
            ("Spit", "droplet", 22, 0.7, (240, 360), [(0, MILK, 1), (1, STEAM, 0)], {"scale": (0.5, 1.0), "gravity": (0, 700), "spread": 75, "align": True, **up}),
            ("Butter", "dot_soft", 10, 0.6, (80, 150), [(0, BUTTER, 1), (1, BUTTER, 0)], {"scale": (0.5, 0.9), "gravity": (0, 300)})]),
        "second_helping": fx("SecondHelping", None, [
            ("Lift", "star4", 10, 0.6, (90, 160), [(0, WHITE, 1), (0.4, BRASS_LIGHT, 1), (1, BRASS, 0)], {"scale": (0.4, 0.9), "gravity": (0, -150), "spread": 25, **up}),
            ("Steam", "puff", 4, 0.6, (20, 50), [(0, MILK, 0.7), (1, MILK, 0)], {"scale": (0.6, 1.0), **up, "spread": 30})]),
        "rennet": fx("Rennet", ("hex_glow", CHEESE, 0.5, 0.6, 0.9), [
            ("Curds", "dot_soft", 16, 0.6, (60, 130), [(0, CHEESE, 1), (1, CURD, 0)], {"scale": (0.5, 1.0), "gravity": (0, 260), "damping": (60, 90)}),
            ("Drips", "droplet", 8, 0.5, (40, 80), [(0, CURD, 1), (1, CURD, 0)], {"scale": (0.4, 0.6), "gravity": (0, 400), "radius": 30, "direction": (0, 1), "spread": 20})]),
        "bedtime_milk": fx("BedtimeMilk", ("ring", MILK, 0.6, 0.6, 0.2), [
            ("Drowse", "puff", 6, 0.9, (20, 40), [(0, MILK, 0.8), (1, "#4A3A6B", 0)], {"scale": (0.6, 1.0), "gravity": (0, -40), **up, "spread": 40}),
            ("Stars", "star4", 6, 0.8, (30, 60), [(0, WHITE, 1), (1, MILK, 0)], {"scale": (0.3, 0.5), "radius": 24, "angular": (-40, 40)})]),
        "butter_churn": fx("ButterChurn", ("ring", BUTTER, 0.5, 0.3, 1.2), [
            ("Splat", "droplet", 16, 0.5, (160, 240), [(0, "#FFF1B0", 1), (1, BUTTER, 0)], {"scale": (0.5, 0.9), "gravity": (0, 500), "align": True}),
            ("Thump", "puff", 6, 0.5, (40, 80), [(0, "#C8B48A", 0.7), (1, GREY_ASH, 0)], {"scale": (0.7, 1.1), "radius": 20})]),
        "souffle": fx("Souffle", ("hex_glow", CHEESE, 0.6, 0.2, 1.0), [
            ("Rise", "puff", 10, 0.8, (80, 140), [(0, "#E8C068", 0.9), (1, MILK, 0)], {"scale": (0.7, 1.3), "gravity": (0, -100), "spread": 20, **up}),
            ("Crust", "dot_soft", 8, 0.6, (60, 110), [(0, "#B88A3A", 1), (1, "#B88A3A", 0)], {"scale": (0.3, 0.6), "gravity": (0, 200)})]),
        # Stoker
        "shovel": fx("Shovel", None, [
            ("Coals", "dot_soft", 12, 0.5, (240, 340), [(0, "#FFD27A", 1), (1, RUST, 0)], {"scale": (0.4, 0.7), "gravity": (0, 500), "spread": 30, "direction": (1, -0.4)}),
            ("Swing", "streak", 5, 0.25, (260, 340), [(0, BONE, 0.9), (1, BONE, 0)], {"scale": (0.7, 1.1), "align": True, "spread": 25, "direction": (1, 0), "shrink": False}),
            ("Steam", "puff", 4, 0.5, (40, 80), [(0, STEAM, 0.7), (1, STEAM, 0)], {"scale": (0.6, 1.0)})]),
        "blow_the_valve": fx("BlowTheValve", ("ring", STEAM, 0.5, 0.2, 2.0), [
            ("Vent", "puff", 24, 0.7, (200, 300), [(0, WHITE, 0.9), (1, STEAM, 0)], {"scale": (0.9, 1.6), "damping": (200, 280)}),
            ("Scald", "spark", 10, 0.4, (260, 360), [(0, WHITE, 1), (1, STEAM, 0)], {"scale": (0.4, 0.7), "align": True, "damping": (400, 500)})]),
        "banked_coals": fx("BankedCoals", ("hex_glow", EMBER, 0.6, 0.5, 1.0), [
            ("Embers", "dot_soft", 14, 0.8, (30, 80), [(0, "#FFD27A", 1), (0.5, EMBER, 1), (1, RUST, 0)], {"scale": (0.3, 0.6), "gravity": (0, -80), "radius": 30}),
            ("Rust", "star4", 6, 0.6, (40, 70), [(0, RUST, 1), (1, RUST, 0)], {"scale": (0.3, 0.6), "angular": (-90, 90)})]),
        "hot_coal_in_the_pocket": fx("HotCoalInThePocket", ("ring", EMBER, 0.4, 0.6, 0.2), [
            ("Glow", "dot_soft", 8, 0.6, (10, 30), [(0, "#FFD27A", 1), (1, EMBER, 0)], {"scale": (0.8, 1.2), "radius": 10}),
            ("Smoke", "puff", 4, 0.6, (20, 50), [(0, "#5A5A60", 0.6), (1, "#5A5A60", 0)], {"scale": (0.5, 0.9), **up, "spread": 30})]),
        "shovel_a_clinker": fx("ShovelAClinker", None, [
            ("Flare", "star4", 8, 0.4, (160, 240), [(0, WHITE, 1), (0.4, "#FFF4D8", 1), (1, EMBER, 0)], {"scale": (0.6, 1.0), "spread": 30, "direction": (1, -0.3), "damping": (200, 300)}),
            ("Sparks", "spark", 12, 0.4, (280, 380), [(0, "#FFD27A", 1), (1, SLAG, 0)], {"scale": (0.3, 0.6), "align": True, "spread": 40, "direction": (1, -0.3), "gravity": (0, 300)}),
            ("Rage", "dot_soft", 4, 0.4, (30, 60), [(0, HOSTILE, 0.8), (1, HOSTILE, 0)], {"scale": (0.6, 0.9)})]),
        "shift_whistle": fx("ShiftWhistle", ("ring", AIMED, 0.5, 1.4, 0.3), [
            ("Blast", "puff", 10, 0.6, (120, 200), [(0, WHITE, 0.9), (1, STEAM, 0)], {"scale": (0.6, 1.1), "spread": 25, **up, "damping": (150, 200)}),
            ("Shrill", "spark", 6, 0.3, (200, 280), [(0, BRASS_LIGHT, 1), (1, BRASS, 0)], {"scale": (0.3, 0.5), "align": True, "spread": 30, **up})]),
        "tap_the_slag": fx("TapTheSlag", None, [
            ("Slag", "droplet", 16, 0.6, (160, 260), [(0, "#FFD27A", 1), (0.5, SLAG, 1), (1, RUST, 0)], {"scale": (0.5, 0.9), "gravity": (0, 600), "spread": 25, "direction": (1, -0.2), "align": True}),
            ("Fume", "puff", 6, 0.6, (30, 70), [(0, "#5A5A60", 0.7), (1, "#5A5A60", 0)], {"scale": (0.7, 1.1), "gravity": (0, -80)})]),
        "bleed_the_line": fx("BleedTheLine", ("hex_glow", WARD, 0.5, 0.3, 0.9), [
            ("Bleed", "puff", 12, 0.6, (140, 220), [(0, WHITE, 0.9), (1, STEAM, 0)], {"scale": (0.6, 1.0), "spread": 20, "direction": (1, 0), "damping": (200, 260)}),
            ("Plate", "star4", 6, 0.5, (40, 80), [(0, WHITE, 1), (1, WARD, 0)], {"scale": (0.4, 0.7), "radius": 24})]),
        "coal_hook": fx("CoalHook", None, [
            ("Chain", "streak", 6, 0.3, (300, 380), [(0, "#9EA6AD", 0.9), (1, "#6D747B", 0)], {"scale": (0.7, 1.1), "align": True, "spread": 8, "direction": (1, 0), "shrink": False}),
            ("Rust", "dot_soft", 8, 0.4, (80, 140), [(0, RUST, 1), (1, RUST, 0)], {"scale": (0.3, 0.5), "gravity": (0, 300)})]),
        "riddle_the_grate": fx("RiddleTheGrate", None, [
            ("Ash", "puff", 12, 0.8, (40, 90), [(0, GREY_ASH, 0.8), (1, "#5A5A60", 0)], {"scale": (0.6, 1.1), "gravity": (0, -40), "radius": 20}),
            ("Cinders", "dot_soft", 10, 0.5, (120, 200), [(0, EMBER, 1), (1, RUST, 0)], {"scale": (0.3, 0.5), "gravity": (0, 400), **up, "spread": 60})]),
    }


def play_sounds() -> dict[str, np.ndarray]:
    """Short play sounds, at most SFX_LIMIT seconds, built from gen_sfx's oscillators."""
    t_, env, noise, lp, bell, sweep, thud, mix = S.t_, S.env, S.noise, S.lowpass, S.bell, S.sweep, S.thud, S.mixdown
    SR = S.SR

    def hiss(d: float, a: float = 0.35) -> np.ndarray:
        return lp(noise(d), a)

    def arch(d: float) -> np.ndarray:
        return np.sin(np.linspace(0, np.pi, int(SR * d)))

    def bubbles(d: float, n: int, f0: float) -> np.ndarray:
        return mix(d, [(sweep(f0 * (1 + 0.15 * k), f0 * 2.2, 0.05) * env(0.05, 0.002, 40), k * d / (n + 1), 0.5) for k in range(n)])

    out: dict[str, np.ndarray] = {}
    # Kitchen Witch: copper, ladles, wet splats, soft milk
    out["simmer"] = mix(0.55, [(bubbles(0.5, 6, 300), 0, 0.7), (hiss(0.5, 0.15) * arch(0.5), 0, 0.4), (bell(784, 0.4, 9), 0, 0.3)])
    out["ladle_lob"] = mix(0.5, [(sweep(500, 200, 0.18) * env(0.18, 0.01, 10), 0, 0.5), (hiss(0.1, 0.4) * env(0.1, 0.002, 40), 0.22, 1.0), (thud(180, 0.15, 25), 0.22, 0.5)])
    out["three_course_supper"] = mix(0.6, [(bell(523, 0.55, 6), 0, 0.5), (bell(659, 0.5, 6), 0.08, 0.45), (bell(784, 0.45, 6), 0.16, 0.45), (bubbles(0.4, 4, 260), 0.1, 0.4)])
    out["packed_lunch"] = mix(0.45, [(hiss(0.12, 0.6) * env(0.12, 0.01, 18), 0, 0.6), (bell(2200, 0.15, 30, ((1, 1), (2.4, .3))), 0.14, 0.4), (thud(220, 0.15, 30), 0.2, 0.5)])
    out["boil_over"] = mix(0.6, [(bubbles(0.35, 8, 220), 0, 0.8), (hiss(0.3, 0.5) * env(0.3, 0.005, 8), 0.25, 0.9)])
    out["second_helping"] = mix(0.5, [(sweep(400, 900, 0.25) * env(0.25, 0.01, 6), 0, 0.4), (bell(1319, 0.3, 12), 0.2, 0.5), (thud(200, 0.12, 30), 0.0, 0.4)])
    out["rennet"] = mix(0.5, [(lp(noise(0.3), 0.08) * arch(0.3), 0, 0.9), (thud(110, 0.25, 12), 0.15, 0.8)])
    out["bedtime_milk"] = mix(0.6, [(bell(659, 0.55, 5, ((1, 1), (2.0, .2))), 0, 0.5), (bell(494, 0.45, 5, ((1, 1), (2.0, .2))), 0.14, 0.45), (hiss(0.5, 0.05) * arch(0.5), 0, 0.3)])
    out["butter_churn"] = mix(0.55, [(thud(140, 0.15, 20), k * 0.16, 0.7) for k in range(3)] + [(lp(noise(0.06), 0.4) * env(0.06, 0.001, 50), k * 0.16 + 0.03, 0.5) for k in range(3)])
    out["souffle"] = mix(0.6, [(sweep(150, 520, 0.35) * env(0.35, 0.05, 3), 0, 0.5), (hiss(0.3, 0.1) * arch(0.3), 0.05, 0.4), (thud(90, 0.2, 18), 0.38, 0.9)])
    # Stoker: iron, coal, valves and steam
    out["shovel"] = mix(0.5, [(lp(noise(0.12), 0.5) * env(0.12, 0.005, 20), 0, 0.7), (thud(100, 0.2, 18), 0.1, 1.0), (bell(1200, 0.15, 30, ((1, 1), (2.7, .4))), 0.1, 0.3)])
    out["blow_the_valve"] = mix(0.6, [(thud(80, 0.2, 16), 0, 1.0), (hiss(0.55, 0.7) * env(0.55, 0.01, 4), 0.02, 0.9)])
    out["banked_coals"] = mix(0.55, [(lp(noise(0.5), 0.2) * (0.5 + 0.5 * (np.random.default_rng(7).random(int(SR * 0.5)) > 0.97)) * arch(0.5), 0, 0.8), (thud(70, 0.3, 8), 0, 0.6)])
    out["hot_coal_in_the_pocket"] = mix(0.5, [(lp(noise(0.4), 0.9) * env(0.4, 0.05, 5) * (np.random.default_rng(8).random(int(SR * 0.4)) > 0.9), 0, 0.9), (thud(160, 0.15, 25), 0, 0.5)])
    out["shovel_a_clinker"] = mix(0.55, [(lp(noise(0.1), 0.5) * env(0.1, 0.003, 25), 0, 0.7), (sweep(300, 140, 0.4) * env(0.4, 0.02, 4), 0.08, 0.4), (hiss(0.4, 0.8) * arch(0.4), 0.1, 0.4)])
    shrill = np.sin(2 * np.pi * 2093 * t_(0.35)) + 0.5 * np.sin(2 * np.pi * 2093 * 1.5 * t_(0.35))
    out["shift_whistle"] = mix(0.5, [(shrill * env(0.35, 0.02, 4), 0, 0.5), (hiss(0.35, 0.6) * env(0.35, 0.01, 5), 0, 0.5)])
    out["tap_the_slag"] = mix(0.6, [(bell(900, 0.12, 30, ((1, 1), (2.3, .5))), 0, 0.5), (lp(noise(0.45), 0.6) * arch(0.45), 0.08, 0.7), (thud(120, 0.15, 25), 0.4, 0.6)])
    out["bleed_the_line"] = mix(0.55, [(bell(700, 0.1, 40, ((1, 1), (1.8, .5))), 0, 0.4), (hiss(0.45, 0.55) * env(0.45, 0.02, 5), 0.06, 0.8), (bell(1568, 0.3, 10), 0.3, 0.3)])
    chain = mix(0.3, [(bell(2600 + 300 * (k % 2), 0.05, 60, ((1, 1), (2.2, .4))), k * 0.035, 0.5) for k in range(7)])
    out["coal_hook"] = mix(0.55, [(sweep(800, 300, 0.12) * env(0.12, 0.005, 15), 0, 0.4), (chain, 0.1, 0.8), (thud(140, 0.15, 25), 0.4, 0.7)])
    out["riddle_the_grate"] = mix(0.55, [(mix(0.4, [(bell(1100 + 200 * (k % 3), 0.06, 50, ((1, 1), (2.9, .3))), k * 0.06, 0.5) for k in range(6)]), 0, 0.7),
                                         (lp(noise(0.5), 0.15) * arch(0.5), 0, 0.5)])
    for k, v in out.items():
        assert len(v) <= int(SR * SFX_LIMIT), k
    return out


def write_play_effects() -> None:
    scenes = play_scenes()
    assert sorted(scenes) == sorted(DECK_KITCHEN_WITCH + DECK_STOKER)
    for card, text in scenes.items():
        write(VFX_DIR % card, text)
    (ROOT / "assets/sfx/cards").mkdir(parents=True, exist_ok=True)
    for card, buf in play_sounds().items():
        S.save(f"cards/{card}", buf)


if __name__ == "__main__":
    import sys
    only_fx = "--fx-only" in sys.argv[1:]
    if not only_fx:
        for name in KEYS:
            write(KEYS_DIR % name, key_svg(name))
        j = jobs()
        (TMP / "jobs.json").write_text(json.dumps(j))
    write_play_effects()
    print(f"{len(KEYS)} key caps, {len(DECK_KITCHEN_WITCH) + len(DECK_STOKER)} play effects written"
          + ("" if only_fx else f"; {len(j)} card art jobs written to {TMP / 'jobs.json'}"))
