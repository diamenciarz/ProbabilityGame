"""Art and sound for Fall Back and the fight objectives, plus the Night select and bag pool mockups.

Run: python3 tools/art/gen_objectives.py           (needs numpy and fonttools, like the other generators)
     python3 tools/art/gen_objectives.py --render  (also renders the two mockups to PNG with node tools/art/render.js)

Rules: core rules 5.8 (Fall Back) and 10.1 (fight objectives), docs/ui/menus.md (Night select on the Campaign
city map, Bag pool), docs/rules/dice.md 4.2 and 8.7 (bags per hero, the shared pool). The look is in
docs/art-audio-guide.md, section "Fall Back and fight objectives".

Writes:
  assets/vfx/fall_back/fall_back.tscn, fall_back_land.tscn     CPUParticles2D escape effects, no scripts
  assets/sfx/fall_back/fall_back.wav                           whoosh plus a boot scuff, under 0.4 s
  assets/ui/telegraphs/fall_back/fall_back_landing.svg         landing ring (white: tint with the caster's colour)
  assets/ui/telegraphs/fall_back/fall_back_blocked.svg         "stays put" ring on the caster's own hex
  assets/ui/objectives/*.svg                                   building HP, Protect, Destroy, Hold and banner art
  docs/art/mockups/night_select.html, bag_pool.html            mockups (PNG with --render)

All SVG is flat (no filters, no <text>) so Godot's ThorVG draws it as a browser does. Hex files are 256 x 296
at 2x, a pointy-top hex centred at (128, 148). The Fall Back path preview reuses the player push arrows in
assets/ui/telegraphs/paths/ (path_step_player.svg and path_arrow_player.svg), so no path art is made here.
"""
from __future__ import annotations

import math
import subprocess
import sys
import wave

import numpy as np

from gen_vfx import Scene, burst, col
from svgkit import (BONE, BRASS, BRASS_DARK, BRASS_DEEP, BRASS_LIGHT, INK, IRON, IRON_LIGHT, LAMP, ROOT, SLATE,
                    VERDIGRIS, VERDIGRIS_DARK, f, lin, rad, svg_doc, write)

SR = 44100
FALL_BACK_SECONDS = 0.38
OBJ = "assets/ui/objectives"
FB_TEL = "assets/ui/telegraphs/fall_back"
HEX_W, HEX_H = 256, 296
HCX, HCY = 128, 148
RED = "#E5484D"  # Hostile red, only for the "would fail" notch on the Hold bar
WHITE = "#FFFFFF"

# Objective ids as EncounterData.objective names them (core rules 10.1), lower case.
OBJECTIVES = ["clear", "defend", "hold", "protect_citizens", "destroy"]


# ---------------------------------------------------------------- geometry

def hex_pts(r: float, cx: float = HCX, cy: float = HCY) -> list[tuple[float, float]]:
    return [(cx + r * math.cos(math.radians(a)), cy + r * math.sin(math.radians(a))) for a in (-90, -30, 30, 90, 150, 210)]


def poly(pts: list[tuple[float, float]]) -> str:
    return " ".join(f"{f(x)},{f(y)}" for x, y in pts)


def path_d(pts: list[tuple[float, float]], close: bool = True) -> str:
    d = "M " + " L ".join(f"{f(x)} {f(y)}" for x, y in pts)
    return d + (" Z" if close else "")


def keyed(d: str, colour: str, w: float, key: float, extra: str = "") -> str:
    """A stroke over a wider Ink keyline."""
    return (f'<path d="{d}" fill="none" stroke="{INK}" stroke-width="{f(w + key)}" stroke-linecap="round" stroke-linejoin="round"{extra}/>'
            f'<path d="{d}" fill="none" stroke="{colour}" stroke-width="{f(w)}" stroke-linecap="round" stroke-linejoin="round"{extra}/>')


def hex_doc(body: str, defs: str = "") -> str:
    return svg_doc(HEX_W, HEX_H, body, defs)


# ---------------------------------------------------------------- Fall Back: telegraph art

def fall_back_landing() -> str:
    """Landing ring on the hex the caster will land on. White and Bone so modulate tints it to the caster's colour;
    an Ink keyline keeps it on any tile. Four inward ticks say "you land here"; the arrow comes from the path pieces."""
    body = f'<circle cx="{HCX}" cy="{HCY}" r="70" fill="{WHITE}" fill-opacity="0.10"/>'
    body += f'<circle cx="{HCX}" cy="{HCY}" r="70" fill="none" stroke="{INK}" stroke-width="20"/>'
    body += f'<circle cx="{HCX}" cy="{HCY}" r="70" fill="none" stroke="{WHITE}" stroke-width="10"/>'
    for a in (45, 135, 225, 315):
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        d = f"M {f(HCX + c * 96)} {f(HCY + s * 96)} L {f(HCX + c * 80)} {f(HCY + s * 80)}"
        body += keyed(d, WHITE, 9, 10)
    # a small boot print in the middle, so the ring reads as "your feet go here" in greyscale
    body += (f'<path d="M 118 132 C 110 118 120 104 130 106 C 140 108 142 124 136 138 Z M 120 150 C 124 146 136 146 138 152 '
             f'L 136 168 C 132 174 122 174 120 168 Z" fill="{INK}" fill-opacity="0.55" stroke="{WHITE}" stroke-width="4"/>')
    return hex_doc(body)


def fall_back_blocked() -> str:
    """Shown on the caster's own hex when the landing is refused (core rules 5.8: you stay where you are).
    A dashed white ring with a flat bar across it: "no move". Never red, because nothing hurts you."""
    body = f'<circle cx="{HCX}" cy="{HCY}" r="62" fill="none" stroke="{INK}" stroke-width="18"/>'
    body += f'<circle cx="{HCX}" cy="{HCY}" r="62" fill="none" stroke="{WHITE}" stroke-width="8" stroke-dasharray="22 14"/>'
    body += keyed(f"M {HCX - 40} {HCY} L {HCX + 40} {HCY}", WHITE, 12, 10)
    return hex_doc(body)


# ---------------------------------------------------------------- Fall Back: effects

def fall_back_scenes() -> dict[str, str]:
    """Both scenes face +x, the direction of the escape: rotate the node to the push direction."""
    out = {}
    dust, grit = "#8A8F9A", "#5C6170"
    s = Scene()  # at the start hex, when FALL_BACK resolves
    burst(s, "Scuff", "puff", 9, 0.4, (90, 170), [(0, dust, 0.75), (1, dust, 0)], scale=(0.5, 0.9), direction=(-1, 0), spread=38,
          damping=(260, 320), radius=8, gravity=(0, -25))
    burst(s, "Grit", "spark", 10, 0.3, (220, 340), [(0, BONE, 1), (0.5, grit, 1), (1, grit, 0)], scale=(0.25, 0.45), direction=(-1, 0),
          spread=30, gravity=(0, 500), align=True)
    burst(s, "Whoosh", "streak", 12, 0.28, (520, 760), [(0, WHITE, 0), (0.15, BONE, 0.95), (1, LAMP, 0)], scale=(0.8, 1.4),
          direction=(1, 0), spread=8, radius=26, align=True, damping=(900, 1200), shrink=False)
    s.node("Arc", "Sprite2D", texture=s.tex("ring"), modulate=f"Color({col(BONE, 0.9)})", scale="Vector2(0.35, 0.7)")
    s.anim("escape", 0.3, [("Arc:position", [0, 0.3], ["Vector2(0, 0)", "Vector2(110, 0)"]),
                           ("Arc:scale", [0, 0.3], ["Vector2(0.35, 0.7)", "Vector2(0.2, 1.0)"]),
                           ("Arc:modulate", [0, 0.3], [f"Color({col(BONE, 0.9)})", f"Color({col(LAMP, 0)})"])])
    out["fall_back"] = s.text("FallBack")

    s = Scene()  # at the landing hex, when the hero arrives
    burst(s, "Dust", "puff", 10, 0.45, (70, 130), [(0, dust, 0.7), (1, dust, 0)], scale=(0.5, 0.9), direction=(0, 0), spread=180,
          damping=(220, 280), radius=10, gravity=(0, -20))
    burst(s, "Skid", "spark", 8, 0.25, (160, 260), [(0, BONE, 0.9), (1, grit, 0)], scale=(0.25, 0.4), direction=(1, 0), spread=50,
          align=True, damping=(500, 700))
    out["fall_back_land"] = s.text("FallBackLand")
    return out


def _svf(x: np.ndarray, fc: np.ndarray, q: float) -> np.ndarray:
    """State-variable band-pass with a moving centre frequency."""
    low = band = 0.0
    out = np.zeros_like(x)
    for i, v in enumerate(x):
        g = 2.0 * math.sin(math.pi * min(fc[i], SR / 6) / SR)
        high = v - low - band / q
        band += g * high
        low += g * band
        out[i] = band
    return out


def fall_back_sound() -> np.ndarray:
    n = int(SR * FALL_BACK_SECONDS)
    t = np.arange(n) / SR
    rng = np.random.default_rng(58)
    # whoosh: noise through a band-pass that sweeps up then down, swelling to a peak at 0.12 s
    fc = 500 + 2600 * np.exp(-((t - 0.12) / 0.07) ** 2)
    whoosh = _svf(rng.uniform(-1, 1, n), fc, 1.6)
    env = np.clip(t / 0.10, 0, 1) ** 1.5 * np.exp(-np.clip(t - 0.12, 0, None) / 0.06)
    buf = whoosh * env
    buf = buf / (np.max(np.abs(buf)) + 1e-9) * 0.8
    # boot scuff at 0.17 s: a soft heel thump plus a gritty scrape of short random grains
    at = int(0.17 * SR)
    m = n - at
    ts = np.arange(m) / SR
    thump = np.sin(2 * np.pi * (95 - 40 * np.clip(ts / 0.05, 0, 1)) * ts) * np.exp(-ts / 0.025) * 0.9
    grains = (rng.random(m) < 0.06) * rng.uniform(-1, 1, m)
    grit = np.convolve(grains, np.exp(-np.arange(40) / 6.0), mode="same")
    grit = grit - np.convolve(grit, np.ones(12) / 12, mode="same")  # keep it bright and dry
    scrape_env = np.clip(ts / 0.006, 0, 1) * np.exp(-ts / 0.045)
    scrape = grit * scrape_env
    scrape = scrape / (np.max(np.abs(scrape)) + 1e-9) * 0.75
    buf[at:] += thump + scrape
    buf = buf / np.max(np.abs(buf)) * 10 ** (-3 / 20)
    fade = int(0.02 * SR)
    buf[-fade:] *= np.linspace(1, 0, fade)
    return buf


def write_wav(rel: str, data: np.ndarray) -> None:
    p = ROOT / rel
    p.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(p), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((np.clip(data, -1, 1) * 32767).astype("<i2").tobytes())


# ---------------------------------------------------------------- objectives: board art

def rivet(x: float, y: float, r: float = 7) -> str:
    return (f'<circle cx="{f(x)}" cy="{f(y)}" r="{f(r + 2)}" fill="{INK}"/><circle cx="{f(x)}" cy="{f(y)}" r="{f(r)}" fill="{BRASS}"/>'
            f'<circle cx="{f(x - r * 0.3)}" cy="{f(y - r * 0.3)}" r="{f(r * 0.4)}" fill="{BRASS_LIGHT}"/>')


def building_hex_outline() -> str:
    """A protected building hex (Defend, Hold): a solid brass band over an Ink band with a rivet at each corner.
    Solid and riveted, so it never reads as a hatched, runed, dotted or doubled telegraph."""
    pts = hex_pts(132)
    d = path_d(pts)
    body = f'<path d="{d}" fill="none" stroke="{INK}" stroke-width="20" stroke-linejoin="round"/>'
    body += f'<path d="{d}" fill="none" stroke="{BRASS}" stroke-width="9" stroke-linejoin="round"/>'
    body += f'<path d="{path_d(hex_pts(123))}" fill="none" stroke="{BRASS_LIGHT}" stroke-width="2" stroke-opacity="0.7"/>'
    for x, y in pts:
        body += rivet(x + (HCX - x) * 0.06, y + (HCY - y) * 0.06)
    return hex_doc(body)


def building_hex_fallen() -> str:
    """A building hex whose HP reached 0: rubble and cracks over the tile, a dim iron outline."""
    pts = hex_pts(132)
    body = f'<path d="{path_d(pts)}" fill="{INK}" fill-opacity="0.45" stroke="{INK}" stroke-width="18" stroke-linejoin="round"/>'
    body += f'<path d="{path_d(pts)}" fill="none" stroke="{IRON_LIGHT}" stroke-width="7" stroke-dasharray="30 16" stroke-linejoin="round"/>'
    rng = np.random.default_rng(7)
    for _ in range(16):  # rubble blocks
        x, y = HCX + rng.uniform(-80, 80), HCY + rng.uniform(-70, 90)
        w, h, a = rng.uniform(14, 30), rng.uniform(10, 20), rng.uniform(-30, 30)
        body += (f'<rect x="{f(x - w / 2)}" y="{f(y - h / 2)}" width="{f(w)}" height="{f(h)}" rx="3" fill="{SLATE}" stroke="{INK}" '
                 f'stroke-width="3" transform="rotate({f(a)} {f(x)} {f(y)})"/>'
                 f'<path d="M {f(x - w / 2 + 3)} {f(y - h / 2 + 2)} L {f(x + w / 2 - 3)} {f(y - h / 2 + 2)}" stroke="{IRON_LIGHT}" stroke-width="2" '
                 f'transform="rotate({f(a)} {f(x)} {f(y)})"/>')
    for crack in ([(70, 90), (100, 120), (92, 150), (124, 176)], [(190, 110), (164, 140), (176, 168)], [(110, 230), (138, 206), (160, 226)]):
        body += keyed(path_d([(float(a), float(b)) for a, b in crack], close=False), BONE, 4, 5)
    return hex_doc(body)


HP_BADGE_W, HP_BADGE_H = 160, 72
# Where the screen writes the HP number on the badge, in badge pixels at 2x.
HP_BADGE_TEXT = (64, 12, 84, 48)
HP_BAR_W, HP_BAR_H = 160, 24


def house(x: float, y: float, s: float, fill: str, stroke: str = INK, sw: float = 4) -> str:
    """A small house: pitched roof, chimney and a door, s px wide."""
    p = [(0, 0.45), (0.5, 0.0), (1, 0.45), (0.88, 0.45), (0.88, 1.0), (0.12, 1.0), (0.12, 0.45)]
    pts = [(x + a * s, y + b * s) for a, b in p]
    ch = f'<rect x="{f(x + 0.68 * s)}" y="{f(y + 0.06 * s)}" width="{f(0.12 * s)}" height="{f(0.26 * s)}" fill="{fill}" stroke="{stroke}" stroke-width="{f(sw)}"/>'
    door = f'<rect x="{f(x + 0.4 * s)}" y="{f(y + 0.62 * s)}" width="{f(0.2 * s)}" height="{f(0.38 * s)}" fill="{stroke}"/>'
    return ch + f'<path d="{path_d(pts)}" fill="{fill}" stroke="{stroke}" stroke-width="{f(sw)}" stroke-linejoin="round"/>' + door


def building_hp_badge() -> str:
    """Sits on each building hex: a house glyph and a dark window for the HP number (a Label)."""
    w, h = HP_BADGE_W, HP_BADGE_H
    body = (f'<rect x="3" y="3" width="{w - 6}" height="{h - 6}" rx="16" fill="url(#plate)" stroke="{INK}" stroke-width="6"/>'
            f'<rect x="7" y="7" width="{w - 14}" height="{h - 14}" rx="12" fill="none" stroke="{BRASS}" stroke-width="4"/>')
    body += house(14, 14, 42, BONE)
    tx, ty, tw, th = HP_BADGE_TEXT
    body += f'<rect x="{tx}" y="{ty}" width="{tw}" height="{th}" rx="8" fill="{INK}" stroke="{BRASS_DARK}" stroke-width="3"/>'
    defs = lin("plate", [(0, "#3A3324", 1), (1, "#1C1912", 1)])
    return svg_doc(w, h, body, defs)


def building_hp_bar(fill: bool) -> str:
    """A thin HP bar under the badge. The fill is a TextureProgressBar fill; the under shows half-way with a notch,
    which is the Hold threshold (a Hold fight is lost below half its hexes)."""
    w, h = HP_BAR_W, HP_BAR_H
    if fill:
        body = f'<rect x="5" y="5" width="{w - 10}" height="{h - 10}" rx="5" fill="url(#g)"/>'
        body += f'<rect x="5" y="5" width="{w - 10}" height="4" rx="2" fill="{WHITE}" fill-opacity="0.45"/>'
        defs = lin("g", [(0, BONE, 1), (1, LAMP, 1)], 0, 0, 0, 1)
        return svg_doc(w, h, body, defs)
    body = (f'<rect x="1" y="1" width="{w - 2}" height="{h - 2}" rx="9" fill="{INK}" stroke="{BRASS_DARK}" stroke-width="2"/>'
            f'<rect x="5" y="5" width="{w - 10}" height="{h - 10}" rx="5" fill="#241F18"/>')
    for i in range(1, 8):  # segment ticks so a low bar reads by length, not colour
        x = 5 + (w - 10) * i / 8
        body += f'<path d="M {f(x)} 7 L {f(x)} {h - 7}" stroke="#3A3324" stroke-width="2"/>'
    body += f'<path d="M {w / 2} 0 L {w / 2} {h}" stroke="{BRASS_LIGHT}" stroke-width="3"/>'
    return svg_doc(w, h, body)


def hold_zone_hex(fill: bool) -> str:
    """Hold zone (core rules 10.1). The fill is a faint brass wash with diagonal pennant stripes running the other way
    from the Aimed hatch (rising to the right, wide and soft); the outline is brass dashes with a pennant at the top
    corner. Both sit under every telegraph."""
    pts = hex_pts(132)
    if fill:
        defs = (f'<clipPath id="c"><polygon points="{poly(hex_pts(128))}"/></clipPath>'
                + rad("w", [(0, BRASS, 0.08), (1, BRASS, 0.24)]))
        body = f'<polygon points="{poly(hex_pts(128))}" fill="url(#w)"/>'
        stripes = "".join(f'<path d="M {x} 300 L {x + 300} 0" stroke="{BRASS_LIGHT}" stroke-opacity="0.16" stroke-width="18"/>'
                          for x in range(-300, 300, 56))
        body += f'<g clip-path="url(#c)">{stripes}</g>'
        return hex_doc(body, defs)
    d = path_d(pts)
    body = f'<path d="{d}" fill="none" stroke="{INK}" stroke-width="20" stroke-linejoin="round"/>'
    body += f'<path d="{d}" fill="none" stroke="{BRASS_LIGHT}" stroke-width="9" stroke-dasharray="36 14" stroke-linejoin="round"/>'
    return hex_doc(body)


PENNANT_W, PENNANT_H = 96, 128


def hold_zone_pennant() -> str:
    """Planted once on the Hold zone's middle hex: a Bone pole and a brass pennant. The pole foot is at (24, 120)."""
    body = keyed("M 24 120 L 24 10", BONE, 8, 10)
    body += (f'<path d="M 27 12 L 86 32 L 27 52 Z" fill="{BRASS_LIGHT}" stroke="{INK}" stroke-width="6" stroke-linejoin="round"/>'
             f'<path d="M 30 22 L 62 32 L 30 42" fill="none" stroke="{BRASS_DARK}" stroke-width="3"/>'
             f'<ellipse cx="24" cy="120" rx="16" ry="6" fill="{INK}" fill-opacity="0.6"/>')
    return svg_doc(PENNANT_W, PENNANT_H, body)


def citizen_protect_ring() -> str:
    """At a citizen's feet: a Bone double ellipse with a lamp glow and three small shield studs, so a citizen reads
    apart from heroes (one solid player-colour ring) and monsters (none)."""
    cx, cy = HCX, HCY + 6
    body = f'<ellipse cx="{cx}" cy="{cy}" rx="96" ry="56" fill="url(#glow)"/>'
    for rx, ry, wd in ((92, 52, 7), (76, 40, 4)):
        body += f'<ellipse cx="{cx}" cy="{cy}" rx="{rx}" ry="{ry}" fill="none" stroke="{INK}" stroke-width="{wd + 8}"/>'
        body += f'<ellipse cx="{cx}" cy="{cy}" rx="{rx}" ry="{ry}" fill="none" stroke="{BONE}" stroke-width="{wd}"/>'
    for a in (90, 210, 330):
        x, y = cx + 92 * math.cos(math.radians(a)), cy + 52 * math.sin(math.radians(a))
        body += shield(x - 13, y - 15, 26, BONE)
    defs = rad("glow", [(0, LAMP, 0.0), (0.7, LAMP, 0.10), (1, LAMP, 0.28)])
    return hex_doc(body, defs)


def shield(x: float, y: float, s: float, fill: str, sw: float = 4) -> str:
    d = (f"M {f(x)} {f(y + s * 0.12)} L {f(x + s / 2)} {f(y)} L {f(x + s)} {f(y + s * 0.12)} "
         f"C {f(x + s)} {f(y + s * 0.7)} {f(x + s * 0.7)} {f(y + s * 0.95)} {f(x + s / 2)} {f(y + s * 1.12)} "
         f"C {f(x + s * 0.3)} {f(y + s * 0.95)} {f(x)} {f(y + s * 0.7)} {f(x)} {f(y + s * 0.12)} Z")
    return f'<path d="{d}" fill="{fill}" stroke="{INK}" stroke-width="{f(sw)}" stroke-linejoin="round"/>'


def citizen_figure(x: float, y: float, s: float, fill: str) -> str:
    """A small walking person (head, body, legs), s px tall."""
    return (f'<circle cx="{f(x)}" cy="{f(y + s * 0.13)}" r="{f(s * 0.13)}" fill="{fill}"/>'
            f'<path d="M {f(x - s * 0.17)} {f(y + s * 0.3)} L {f(x + s * 0.17)} {f(y + s * 0.3)} L {f(x + s * 0.13)} {f(y + s * 0.66)} '
            f'L {f(x + s * 0.2)} {f(y + s)} L {f(x + s * 0.06)} {f(y + s)} L {f(x)} {f(y + s * 0.72)} L {f(x - s * 0.08)} {f(y + s)} '
            f'L {f(x - s * 0.22)} {f(y + s)} L {f(x - s * 0.13)} {f(y + s * 0.66)} Z" fill="{fill}"/>')


def citizen_protect_badge() -> str:
    """Over a citizen's head: a Bone shield with an Ink citizen figure, 64 x 64 at 2x."""
    body = shield(8, 4, 48, BONE, 6) + citizen_figure(32, 14, 34, INK)
    return svg_doc(64, 64, body)


def citizen_exit_hex() -> str:
    """The arena exit the citizens walk to: an open arched door in Bone with three chevrons leading in."""
    body = f'<path d="{path_d(hex_pts(132))}" fill="none" stroke="{INK}" stroke-width="16" stroke-linejoin="round"/>'
    body += f'<path d="{path_d(hex_pts(132))}" fill="none" stroke="{BONE}" stroke-width="5" stroke-dasharray="10 12" stroke-linejoin="round"/>'
    arch = f"M 96 198 L 96 120 A 32 32 0 0 1 160 120 L 160 198 Z"
    body += f'<path d="{arch}" fill="{INK}" stroke="{INK}" stroke-width="18" stroke-linejoin="round"/>'
    body += f'<path d="{arch}" fill="url(#light)" stroke="{BONE}" stroke-width="7" stroke-linejoin="round"/>'
    for i, y in enumerate((214, 232, 250)):
        body += keyed(f"M {104 + i * 4} {y + 10} L 128 {y} L {152 - i * 4} {y + 10}", BONE, 6, 8)
    defs = lin("light", [(0, LAMP, 0.9), (1, LAMP, 0.25)])
    return hex_doc(body, defs)


def destroy_target_reticle() -> str:
    """Round the Destroy target's hex: four Bone corner brackets with brass ticks and a crosshair gap in the middle,
    so the target reads as "hit this" without any telegraph colour."""
    body = ""
    for sx in (-1, 1):
        for sy in (-1, 1):
            x0, y0 = HCX + sx * 104, HCY + sy * 112
            d = f"M {f(x0 - sx * 40)} {f(y0)} L {f(x0)} {f(y0)} L {f(x0)} {f(y0 - sy * 40)}"
            body += keyed(d, BONE, 10, 12)
    for a in (0, 90, 180, 270):
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        d = f"M {f(HCX + c * 92)} {f(HCY + s * 92)} L {f(HCX + c * 64)} {f(HCY + s * 64)}"
        body += keyed(d, BRASS_LIGHT, 8, 10)
    return hex_doc(body)


TIMER = 112  # Destroy timer ring size at 2x


def destroy_timer_ring(fill: bool) -> str:
    """Countdown ring for the Destroy timer (radial TextureProgressBar, clockwise from the top). The under has a tick per
    eighth so a draining ring reads by length; the fill is brass. The plate in the middle holds the Bells left as a Label."""
    c, r = TIMER / 2, TIMER / 2 - 12
    if fill:
        body = f'<circle cx="{f(c)}" cy="{f(c)}" r="{f(r)}" fill="none" stroke="{BRASS_LIGHT}" stroke-width="12"/>'
        return svg_doc(TIMER, TIMER, body)
    body = f'<circle cx="{f(c)}" cy="{f(c)}" r="{f(r)}" fill="none" stroke="{INK}" stroke-width="22"/>'
    body += f'<circle cx="{f(c)}" cy="{f(c)}" r="{f(r)}" fill="none" stroke="#2B261C" stroke-width="12"/>'
    for i in range(8):
        a = math.radians(i * 45 - 90)
        body += (f'<path d="M {f(c + math.cos(a) * (r - 8))} {f(c + math.sin(a) * (r - 8))} L {f(c + math.cos(a) * (r + 8))} '
                 f'{f(c + math.sin(a) * (r + 8))}" stroke="{BONE}" stroke-opacity="0.55" stroke-width="3"/>')
    return svg_doc(TIMER, TIMER, body)


def bell_glyph(x: float, y: float, s: float, fill: str, sw: float = 4) -> str:
    d = (f"M {f(x + s * 0.5)} {f(y)} C {f(x + s * 0.8)} {f(y)} {f(x + s * 0.82)} {f(y + s * 0.35)} {f(x + s * 0.84)} {f(y + s * 0.6)} "
         f"L {f(x + s)} {f(y + s * 0.82)} L {f(x)} {f(y + s * 0.82)} L {f(x + s * 0.16)} {f(y + s * 0.6)} "
         f"C {f(x + s * 0.18)} {f(y + s * 0.35)} {f(x + s * 0.2)} {f(y)} {f(x + s * 0.5)} {f(y)} Z")
    return (f'<path d="{d}" fill="{fill}" stroke="{INK}" stroke-width="{f(sw)}" stroke-linejoin="round"/>'
            f'<circle cx="{f(x + s * 0.5)}" cy="{f(y + s * 0.92)}" r="{f(s * 0.1)}" fill="{fill}" stroke="{INK}" stroke-width="{f(sw * 0.75)}"/>')


def destroy_timer_plate() -> str:
    """Centre of the timer ring: a dark disc with a small bell at the top; the Bells-left number goes under it."""
    c = TIMER / 2
    body = f'<circle cx="{f(c)}" cy="{f(c)}" r="38" fill="{INK}" stroke="{BRASS_DARK}" stroke-width="3"/>'
    body += bell_glyph(c - 11, c - 32, 22, BRASS_LIGHT, 3)
    return svg_doc(TIMER, TIMER, body)


BANNER_W, BANNER_H, BANNER_MARGIN = 256, 96, 48


def objective_banner() -> str:
    """Objective banner plate (nine-patch, BANNER_MARGIN on each side): dark velvet with a brass rim and notched ends.
    The icon sits in the left margin, the objective text in the middle."""
    w, h = BANNER_W, BANNER_H
    p = [(16, 4), (w - 16, 4), (w - 4, h / 2), (w - 16, h - 4), (16, h - 4), (4, h / 2)]
    body = f'<path d="{path_d(p)}" fill="url(#v)" stroke="{INK}" stroke-width="6" stroke-linejoin="round"/>'
    p2 = [(20, 10), (w - 20, 10), (w - 10, h / 2), (w - 20, h - 10), (20, h - 10), (10, h / 2)]
    body += f'<path d="{path_d(p2)}" fill="none" stroke="{BRASS}" stroke-width="3" stroke-linejoin="round"/>'
    defs = lin("v", [(0, "#2A2231", 1), (1, "#141018", 1)])
    return svg_doc(w, h, body, defs)


ICON = 96


def icon_disc(inner: str) -> str:
    c = ICON / 2
    body = (f'<circle cx="{f(c)}" cy="{f(c)}" r="45" fill="{INK}"/>'
            f'<circle cx="{f(c)}" cy="{f(c)}" r="40" fill="url(#d)" stroke="{BRASS}" stroke-width="4"/>') + inner
    defs = rad("d", [(0, "#2E2738", 1), (1, "#16121B", 1)])
    return svg_doc(ICON, ICON, body, defs)


def objective_icons() -> dict[str, str]:
    """One 96 x 96 icon per objective, each a different silhouette in Bone and brass on a dark disc."""
    out = {}
    # Clear: a canal tentacle struck through
    tent = "M 34 74 C 30 54 52 50 48 36 C 45 26 54 20 62 24"
    inner = keyed(tent, BONE, 9, 8) + keyed("M 26 26 L 70 70", BRASS_LIGHT, 7, 8)
    out["clear"] = icon_disc(inner)
    # Defend: a house behind a shield
    out["defend"] = icon_disc(house(20, 20, 46, BONE, INK, 4) + shield(48, 42, 30, BRASS_LIGHT, 4))
    # Hold: a pennant planted on a hex
    hx = hex_pts(20, 48, 66)
    inner = f'<path d="{path_d([(x, 66 + (y - 66) * 0.55) for x, y in hx])}" fill="{BRASS}" stroke="{INK}" stroke-width="4"/>'
    inner += keyed("M 44 66 L 44 18", BONE, 5, 6)
    inner += f'<path d="M 46 19 L 74 28 L 46 38 Z" fill="{BRASS_LIGHT}" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>'
    out["hold"] = icon_disc(inner)
    # Protect citizens: a shield with a walking figure
    out["protect_citizens"] = icon_disc(shield(24, 16, 48, BONE, 5) + citizen_figure(48, 28, 36, INK))
    # Destroy: crosshair on a cracked bell, with a timer notch
    inner = bell_glyph(30, 24, 36, BONE, 4)
    inner += keyed("M 48 30 L 44 42 L 52 50 L 47 60", INK, 3, 0)
    inner += f'<circle cx="48" cy="48" r="30" fill="none" stroke="{INK}" stroke-width="9"/><circle cx="48" cy="48" r="30" fill="none" stroke="{BRASS_LIGHT}" stroke-width="4" stroke-dasharray="40 7.1"/>'
    for a in (0, 90, 180, 270):
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        inner += keyed(f"M {f(48 + c * 24)} {f(48 + s * 24)} L {f(48 + c * 36)} {f(48 + s * 36)}", BRASS_LIGHT, 4, 5)
    out["destroy"] = icon_disc(inner)
    return out


def objective_svgs() -> dict[str, str]:
    out = {
        "building_hex_outline": building_hex_outline(),
        "building_hex_fallen": building_hex_fallen(),
        "building_hp_badge": building_hp_badge(),
        "building_hp_bar_under": building_hp_bar(False),
        "building_hp_bar_fill": building_hp_bar(True),
        "hold_zone_hex_outline": hold_zone_hex(False),
        "hold_zone_hex_fill": hold_zone_hex(True),
        "hold_zone_pennant": hold_zone_pennant(),
        "citizen_protect_ring": citizen_protect_ring(),
        "citizen_protect_badge": citizen_protect_badge(),
        "citizen_exit_hex": citizen_exit_hex(),
        "destroy_target_reticle": destroy_target_reticle(),
        "destroy_timer_ring_under": destroy_timer_ring(False),
        "destroy_timer_ring_fill": destroy_timer_ring(True),
        "destroy_timer_plate": destroy_timer_plate(),
        "objective_banner": objective_banner(),
    }
    for k, v in objective_icons().items():
        out[f"objective_icon_{k}"] = v
    return out


# ---------------------------------------------------------------- mockups

def mockup_css() -> str:
    from gen_mockups import CSS
    return CSS


def mockup_page(body: str, extra_css: str = "") -> str:
    from gen_mockups import page
    return page(body, True, extra_css)


A = "../../../assets"
O = f"{A}/ui/objectives"

NIGHTS = [
    # number, name, state, map position, fights (name, objective), note
    (1, "The Tallow Reach", "cleared", (520, 600),
     [("Lamp Quay", "defend"), ("Brewer's Steps", "defend"), ("Tallow Lock", "defend"), ("Boss: the Sunken Steps", "defend")]),
    (2, "The Brewery Wharves", "open", (900, 660), []),
    (3, "The Chancery Cut", "locked", (1040, 470), []),
    (4, "The Foundry Locks", "locked", (700, 330), []),
    (5, "The Constant", "locked", (930, 210),
     [("Tower Steps", "clear"), ("Choir Loft", "protect_citizens"), ("Ringers' Gallery", "hold"), ("Keepers' Walk", "destroy"), ("Finale: the Precentor", "clear")]),
]
OBJ_NAME = {"clear": "Clear", "defend": "Defend", "hold": "Hold", "protect_citizens": "Protect citizens", "destroy": "Destroy"}


def city_map_svg() -> str:
    """Lockhaven as an inked chart: canals in deep teal, district outlines in Bone, the bell tower in the middle."""
    w, h = 1240, 780
    rng = np.random.default_rng(11)
    canal = ("M -20 600 C 200 560 330 700 520 690 C 700 680 760 560 900 560 C 1040 560 1120 640 1260 600 "
             "M 900 560 C 880 440 960 380 1040 300 C 1100 240 1160 210 1260 200 "
             "M 520 690 C 540 800 600 840 640 900 M 700 330 C 760 420 820 470 900 560")
    body = (f'<rect width="{w}" height="{h}" rx="18" fill="url(#paper)"/>'
            f'<path d="{canal}" fill="none" stroke="{INK}" stroke-width="58" stroke-linecap="round"/>'
            f'<path d="{canal}" fill="none" stroke="#12343B" stroke-width="44" stroke-linecap="round"/>'
            f'<path d="{canal}" fill="none" stroke="#2A6A72" stroke-width="2" stroke-dasharray="14 10" stroke-linecap="round" opacity="0.7"/>')
    # street blocks
    for _ in range(170):
        x, y = rng.uniform(30, w - 30), rng.uniform(30, h - 30)
        bw, bh, a = rng.uniform(18, 46), rng.uniform(14, 30), rng.choice([-12, 0, 8, 20, 33])
        body += (f'<rect x="{f(x)}" y="{f(y)}" width="{f(bw)}" height="{f(bh)}" fill="#1F2633" stroke="#3A4356" stroke-width="2" '
                 f'transform="rotate({a} {f(x)} {f(y)})"/>')
    body += f'<path d="{canal}" fill="none" stroke="#12343B" stroke-width="40" stroke-linecap="round" opacity="0.95"/>'
    # districts
    shapes = {
        1: "M 330 520 L 520 480 L 690 560 L 650 720 L 420 740 L 300 660 Z",
        2: "M 700 600 L 900 560 L 1100 610 L 1060 740 L 760 750 Z",
        3: "M 930 420 L 1080 330 L 1210 400 L 1180 560 L 990 560 Z",
        4: "M 520 260 L 700 230 L 850 330 L 800 470 L 600 450 L 500 370 Z",
        5: "M 830 120 L 1000 100 L 1070 220 L 990 320 L 850 300 L 800 210 Z",
    }
    for n, d in shapes.items():
        state = NIGHTS[n - 1][2]
        stroke = BRASS_LIGHT if state != "locked" else "#59606E"
        fill = {"cleared": "rgba(217,185,138,.10)", "open": "rgba(217,185,138,.16)", "locked": "rgba(14,20,32,.55)"}[state]
        dash = ' stroke-dasharray="12 9"' if state == "locked" else ""
        body += f'<path d="{d}" fill="{fill}" stroke="{stroke}" stroke-width="4"{dash} stroke-linejoin="round"/>'
    # fog over locked districts
    for n in (3, 4, 5):
        x, y = NIGHTS[n - 1][3]
        for i in range(6):
            body += (f'<ellipse cx="{f(x - 160 + rng.uniform(-60, 60))}" cy="{f(y + rng.uniform(-60, 60))}" rx="{f(rng.uniform(90, 150))}" '
                     f'ry="{f(rng.uniform(30, 50))}" fill="#C9CDD6" opacity="0.07"/>')
    # bell tower in the Constant
    body += f'<rect x="1072" y="170" width="30" height="64" fill="#2A3140" stroke="#59606E" stroke-width="3"/>'
    body += f'<path d="M 1066 170 L 1087 140 L 1108 170 Z" fill="#2A3140" stroke="#59606E" stroke-width="3"/>'
    body += f'<path d="M 1080 196 L 1080 186 A 7 7 0 0 1 1094 186 L 1094 196 Z" fill="#59606E"/>'
    # compass
    body += (f'<g transform="translate(110 120)"><circle r="46" fill="none" stroke="{BRASS}" stroke-width="3"/>'
             f'<path d="M 0 -58 L 10 0 L 0 58 L -10 0 Z" fill="{BRASS_LIGHT}" stroke="{INK}" stroke-width="2"/>'
             f'<path d="M -58 0 L 0 8 L 58 0 L 0 -8 Z" fill="{BRASS}" stroke="{INK}" stroke-width="2"/></g>')
    defs = (rad("paper", [(0, "#1B2230", 1), (1, "#0F141D", 1)], 0.45, 0.45, 0.75)
            )
    return (f'<svg width="{w}" height="{h}" viewBox="0 0 {w} {h}" xmlns="http://www.w3.org/2000/svg">'
            f'<defs>{defs}</defs>{body}</svg>')


def night_marker(n: int, name: str, state: str, x: float, y: float, sel: bool) -> str:
    lamp = {"cleared": "lit", "open": "glow", "locked": "dark"}[state]
    size = 92
    rim = BRASS_LIGHT if state != "locked" else "#59606E"
    face = "#3A2B14" if state != "locked" else "#1B1E26"
    glow = ""
    if lamp == "lit":
        glow = f'<div style="position:absolute;left:-40px;top:-40px;width:{size + 80}px;height:{size + 80}px;border-radius:50%;background:radial-gradient(rgba(232,203,134,.45),rgba(232,203,134,0) 65%)"></div>'
    elif lamp == "glow":
        glow = f'<div style="position:absolute;left:-22px;top:-22px;width:{size + 44}px;height:{size + 44}px;border-radius:50%;border:4px dashed #E8CB86;opacity:.85"></div>'
    roman = ["I", "II", "III", "IV", "V"][n - 1]
    inner = (f'<div style="font-family:Cinzel;font-weight:900;font-size:36px;color:{"#FFF6E2" if state != "locked" else "#59606E"}">{roman}</div>')
    if state == "locked":
        inner = (f'<svg width="40" height="48" viewBox="0 0 40 48"><path d="M 9 22 L 9 14 A 11 11 0 0 1 31 14 L 31 22" fill="none" stroke="#8F897C" stroke-width="6"/>'
                 f'<rect x="3" y="21" width="34" height="25" rx="5" fill="#8F897C" stroke="#0E1420" stroke-width="3"/><circle cx="20" cy="32" r="4" fill="#0E1420"/></svg>')
    tick = ""
    if state == "cleared":
        tick = (f'<div style="position:absolute;right:-10px;bottom:-6px;width:38px;height:38px;border-radius:50%;background:#0E1420;border:3px solid #E8CB86;'
                f'display:flex;align-items:center;justify-content:center"><svg width="22" height="22" viewBox="0 0 22 22"><path d="M 3 11 L 9 17 L 19 5" fill="none" stroke="#E8CB86" stroke-width="4" stroke-linecap="round"/></svg></div>')
    ring = "box-shadow:0 0 0 6px #0E1420, 0 0 0 10px #E8CB86, 0 0 28px 10px rgba(232,203,134,.5);" if sel else "box-shadow:0 0 0 5px #0E1420;"
    label_col = "#E6E0D2" if state != "locked" else "#8F897C"
    sub = {"cleared": "Cleared · replay", "open": "Unlocked · not yet played", "locked": f"Clear Night {n - 1} to unlock"}[state]
    return (f'<div class="abs" style="left:{x - size / 2}px;top:{y - size / 2}px;width:{size}px;height:{size}px">{glow}'
            f'<div style="position:relative;width:{size}px;height:{size}px;border-radius:50%;background:radial-gradient({face},#0F0D12);border:5px solid {rim};{ring}'
            f'display:flex;align-items:center;justify-content:center">{inner}</div>{tick}'
            f'<div style="position:absolute;left:50%;top:{size + 10}px;transform:translateX(-50%);text-align:center;white-space:nowrap">'
            f'<div style="font-family:Cinzel;font-weight:700;font-size:22px;color:{label_col};text-shadow:0 2px 0 #0E1420,0 0 6px #0E1420">{name}</div>'
            f'<div class="dimtxt" style="font-size:16px;text-shadow:0 0 6px #0E1420">{sub}</div></div></div>')


def objective_row(name: str, obj: str, note: str = "") -> str:
    n = f'<span class="dimtxt" style="margin-left:auto">{note}</span>' if note else ""
    return (f'<div class="row" style="margin:8px 0;gap:14px"><img src="{O}/objective_icon_{obj}.svg" width="48" height="48">'
            f'<div><div style="font-weight:700">{name}</div><div class="dimtxt" style="font-size:16px">{OBJ_NAME[obj]}</div></div>{n}</div>')


def night_select() -> str:
    from gen_mockups import footer, header
    mx, my = 64, 190
    markers = "".join(night_marker(n, name, st, mx + x, my + y, n == 1) for n, name, st, (x, y), _f in NIGHTS)
    fights = "".join(objective_row(nm, ob, note) for (nm, ob), note in zip(NIGHTS[0][4], ("best 0:48", "best 1:02", "best 1:11", "best 1:58")))
    legend = "".join(objective_row(OBJ_NAME[o], o) for o in OBJECTIVES)
    body = header("Lockhaven", "Campaign · save slot 1: “The Lamp-house Crew” · 2 of 5 Nights unlocked") + f"""
<div class="abs" style="left:{mx}px;top:{my}px;width:1240px;height:780px;border:4px solid #5E4720;border-radius:22px;box-shadow:0 0 0 4px #0E1420">{city_map_svg()}</div>
{markers}
<div class="abs panel" style="left:1336px;top:190px;width:520px;height:640px">
  <h2>Night I · The Tallow Reach</h2>
  <div class="dimtxt" style="font-size:18px;margin-bottom:6px">Cleared twice · best at Fathom 1 · Old Gloam rises from the Sunken Steps</div>
  <div class="sep"></div>
  <h3>Fights, in story order</h3>
  {fights}
  <div class="sep"></div>
  <div class="rules" style="font-size:19px">On clear: one bag per hero into the pool.<br>
  <span class="dimtxt">A replay never loses progress. Fathom raises the bag odds only.</span></div>
  <div class="row" style="margin-top:14px;gap:10px"><span class="badge">Omen unlocked: Quick Bells</span><span class="badge">Roads: 2 of 2 walked</span></div>
</div>
<div class="abs panel" style="left:1336px;top:848px;width:520px;height:122px;padding-top:0">
  <div class="dimtxt" style="font-size:16px;margin-bottom:4px">Objective icons</div>
  <div class="row" style="gap:10px">{''.join(f'<img src="{O}/objective_icon_{o}.svg" width="56" height="56" title="{OBJ_NAME[o]}">' for o in OBJECTIVES)}</div>
</div>
""" + footer([("Arrows", "Choose a Night"), ("Enter", "Play Night I"), ("Tab", "Save slots"), ("Esc", "Back")]) + """
<div class="abs row" style="right:64px;bottom:22px;gap:18px"><div class="btn" style="width:240px">Save slots</div><div class="btn focus" style="width:300px">Play Night I</div></div>"""
    _ = legend
    return mockup_page(body)


# ---- bag pool

RARITY = [  # id, name, metal fill, edge, rivets
    ("hedge", "Hedge", "#C9B48A", "#7A6A48", 1),
    ("tinkered", "Tinkered", "#A8ADB3", "#5D6168", 2),
    ("hexed", "Hexed", "#3A3A40", "#8F897C", 3),
    ("gilded", "Gilded", "#D9B45A", "#7A5A1A", 4),
    ("aetherbound", "Aetherbound", "#B08D46", "#E6E0D2", 5),
    ("eldritch", "Eldritch", "#15181E", "#5FA58E", 6),
]
STYLE = {"soot": "#353435", "russet": "#8D4A10", "ochre": "#B6710E", "mustard": "#B1AA50", "moss": "#57845B",
         "woad": "#639AB8", "prussian": "#0A4E79", "mulberry": "#835E7B"}


def tag(rarity: str, w: int = 30) -> str:
    _rid, _n, metal, edge, rivets = next(r for r in RARITY if r[0] == rarity)
    h = int(w * 1.4)
    glow = f'<circle cx="{w / 2}" cy="{h * 0.55}" r="{w * 0.6}" fill="#FFF6E2" opacity=".25"/>' if rarity == "aetherbound" else ""
    sig = (f'<circle cx="{w / 2}" cy="{h * 0.6}" r="{w * 0.18}" fill="none" stroke="#7FD0B4" stroke-width="2"/>' if rarity == "eldritch" else "")
    hexring = (f'<circle cx="{w / 2}" cy="{h * 0.6}" r="{w * 0.22}" fill="none" stroke="#8F897C" stroke-width="1.5" stroke-dasharray="3 2"/>' if rarity == "hexed" else "")
    rv = ""
    for i in range(rivets):
        cols, row = (3, i // 3) if rivets > 3 else (rivets, 0)
        k = i % 3 if rivets > 3 else i
        x = w / 2 + (k - (cols - 1) / 2) * (w * 0.26)
        y = h * (0.82 + row * 0.0) - (row * h * 0.16)
        rv += f'<circle cx="{f(x)}" cy="{f(y)}" r="{f(w * 0.075)}" fill="#E8CB86" stroke="#0E1420" stroke-width="1"/>'
    return (f'<svg width="{w}" height="{h}" viewBox="0 0 {w} {h}" style="flex:none">{glow}'
            f'<path d="M {w * 0.3} 2 L {w * 0.7} 2 L {w - 2} {h * 0.25} L {w - 2} {h - 2} L 2 {h - 2} L 2 {h * 0.25} Z" fill="{metal}" stroke="{edge}" stroke-width="2.5"/>'
            f'<circle cx="{w / 2}" cy="{h * 0.18}" r="{w * 0.09}" fill="#0E1420"/>{hexring}{sig}{rv}</svg>')


def sym(kind: str, s: int = 14) -> str:
    """Tiny face symbols for the 2 x 3 grids (placeholders for the symbol icons, art guide 9.1)."""
    v = f'viewBox="0 0 16 16" width="{s}" height="{s}"'
    if kind == "force":
        g = '<rect x="5" y="7" width="6" height="8" rx="1" fill="#B08D46" stroke="#0E1420"/><rect x="7" y="1" width="2" height="7" fill="#E8CB86" stroke="#0E1420" stroke-width=".6"/>'
    elif kind == "motion":
        g = '<path d="M 2 8 L 11 8 M 8 4 L 13 8 L 8 12" fill="none" stroke="#42B6CB" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round"/>'
    elif kind == "ward":
        g = '<path d="M 3 3 L 8 1 L 13 3 C 13 9 11 13 8 15 C 5 13 3 9 3 3 Z" fill="#8FA3B8" stroke="#0E1420"/>'
    elif kind == "spring":
        g = '<path d="M 4 4 C 12 4 12 7 4 7 C 12 7 12 10 4 10 C 12 10 12 13 6 13 L 14 13" fill="none" stroke="#B08D46" stroke-width="1.8"/>'
    elif kind == "blank":
        g = '<circle cx="8" cy="8" r="5" fill="none" stroke="#8F897C" stroke-width="1.4" stroke-dasharray="2 2"/>'
    else:  # rare: hook, fork, poppet, key in Bone
        g = {"hook": '<path d="M 8 1 L 8 10 M 3 7 C 3 13 13 13 13 7" fill="none" stroke="#E6E0D2" stroke-width="2"/>',
             "fork": '<path d="M 5 1 L 5 8 C 5 11 11 11 11 8 L 11 1 M 8 10 L 8 15" fill="none" stroke="#E6E0D2" stroke-width="2"/>',
             "poppet": '<circle cx="8" cy="5" r="3.5" fill="#E6E0D2"/><rect x="5" y="8" width="6" height="7" rx="2" fill="#E6E0D2"/>',
             "key": '<circle cx="5" cy="5" r="3.5" fill="none" stroke="#E6E0D2" stroke-width="2"/><path d="M 7 7 L 14 14 M 11 11 L 13 9" stroke="#E6E0D2" stroke-width="2"/>'}[kind]
    return f'<svg {v}>{g}</svg>'


def face(spec: str) -> str:
    """spec like "force2 hook" or "blank"."""
    icons = ""
    for part in spec.split():
        k = part.rstrip("0123456789")
        n = int(part[len(k):] or 1)
        icons += sym(k) * n
    bright = spec != "blank" and (any(ch.isdigit() and ch != "1" for ch in spec) or any(r in spec for r in ("hook", "fork", "poppet", "key")))
    rim = "#B08D46" if bright else "#3A3324"
    return (f'<div style="width:40px;height:28px;background:#E6E0D2;border:2px solid {rim};border-radius:5px;display:flex;align-items:center;'
            f'justify-content:center;gap:0;flex-wrap:wrap;overflow:hidden;box-shadow:inset 0 0 0 1px #0E1420">{icons}</div>')


def die_grid(faces: list[str], cloth: str) -> str:
    cells = "".join(face(x) for x in faces)
    return (f'<div style="display:grid;grid-template-columns:repeat(3,40px);gap:3px;padding:4px;border-radius:8px;background:{cloth};'
            f'background-image:repeating-linear-gradient(45deg,rgba(255,255,255,.10) 0 4px,transparent 4px 10px);border:2px solid #0E1420">{cells}</div>')


POOL = [  # name, style, rarity, cooldown, dice (each 6 faces), taken by
    ("Wet Pennies", "russet", "tinkered", "4.3 s", [["force2 poppet", "force2", "force", "motion", "ward", "blank"]], None),
    ("Gaffer's Pocket", "moss", "tinkered", "5.2 s", [["force2", "motion", "ward2", "spring", "blank", "force"],
                                                      ["motion2", "force", "ward", "spring", "force hook", "blank"]], "Mira"),
    ("Lock-Night Tally", "woad", "tinkered", "6.1 s", [["force", "force", "motion", "ward", "spring", "blank"],
                                                       ["force2", "spring2", "motion", "ward", "blank", "force"],
                                                       ["ward2", "force", "motion", "spring", "blank", "force"]], None),
    ("Brine Thimble", "mustard", "tinkered", "4.6 s", [["force3", "force", "motion", "ward", "spring", "blank"]], None),
    ("Rope & Tallow", "mulberry", "tinkered", "5.4 s", [["force", "motion2", "ward", "spring", "fork force", "blank"],
                                                       ["force2", "force", "motion", "ward", "spring", "blank"]], "Odo"),
]


def bag_card(name, style, rarity, cd, dice, taken, selected=False) -> str:
    sel = "border-image-source:url(../../../assets/ui/theme/slot_frame.svg);box-shadow:0 0 0 3px #E8CB86, 0 0 22px rgba(232,203,134,.45);" if selected else ""
    rname = next(r[1] for r in RARITY if r[0] == rarity)
    grids = "".join(die_grid(d, STYLE[style]) for d in dice)
    dim = "opacity:.42;filter:grayscale(.85);" if taken else ""
    taken_lbl = (f'<div class="abs" style="right:14px;bottom:12px"><span class="badge" style="background:#17131D">Taken by {taken}</span></div>' if taken else "")
    return (f'<div class="slot" style="position:relative;width:520px;margin:0 14px 14px 0;padding:2px 4px;{dim}{sel}">{taken_lbl}'
            f'<div class="row" style="align-items:flex-start;gap:16px">'
            f'<img src="{A}/dice/bags/{style}/bag.png" width="80" height="80" style="flex:none">'
            f'<div style="flex:1"><div class="row" style="gap:10px">{tag(rarity, 26)}<div><div style="font-weight:700;font-size:23px">{name}</div>'
            f'<div style="font-family:Cinzel;font-size:14px;letter-spacing:2px;color:#D9B98A">{rname.upper()}</div></div>'
            f'<div style="margin-left:auto;font-weight:700;color:#E8CB86">{cd}</div></div>'
            f'<div class="row" style="gap:8px;margin-top:10px;flex-wrap:wrap">{grids}</div></div></div></div>')


def loadout_row(n: int, player: str, cls: str, bags: list[tuple[str, str, str] | None], focus: bool = False) -> str:
    from gen_mockups import player_badge
    slots = ""
    for key, b in zip("QWER", bags):
        if b is None:
            inner = '<div style="width:64px;height:64px;border:3px dashed #5E4720;border-radius:12px"></div>'
            label = '<div class="dimtxt" style="font-size:14px">empty</div>'
        else:
            style, nm, rar = b
            inner = f'<img src="{A}/dice/bags/{style}/bag_icon.svg" width="64" height="64">'
            label = f'<div style="font-size:14px;max-width:96px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis">{nm}</div>'
        slots += (f'<div class="col" style="gap:4px;align-items:center;width:96px"><div style="position:relative">{inner}'
                  f'<span class="key" style="position:absolute;left:-10px;top:-10px;min-width:28px;height:28px;font-size:16px">{key}</span></div>{label}</div>')
    count = sum(1 for b in bags if b is not None)
    slow = f"+{(count - 1) * 10}% card cooldowns" if count > 1 else "no slowdown"
    edge = "border:2px solid #E8CB86;box-shadow:0 0 18px rgba(232,203,134,.35);" if focus else ""
    return (f'<div class="slot" style="margin-bottom:12px;{edge}"><div class="row" style="justify-content:space-between">'
            f'<div class="row">{player_badge(n, 48)}<div><div style="font-weight:700">{player}</div><div class="dimtxt" style="font-size:16px">{cls}</div></div></div>'
            f'<div style="text-align:right"><div style="font-weight:700">{count} / 4 bags</div><div class="dimtxt" style="font-size:16px">{slow}</div></div></div>'
            f'<div class="row" style="gap:12px;margin-top:8px">{slots}</div></div>')


def bag_pool() -> str:
    from gen_mockups import footer, header
    counts = {"hedge": 6, "tinkered": 5, "hexed": 2, "gilded": 1, "aetherbound": 0, "eldritch": 0}
    tabs = (f'<div class="tab"><span class="row" style="gap:8px"><img src="{A}/dice/bags/soot/bag_icon.svg" width="26">Starter <span class="n">∞</span></span></div>')
    for rid, nm, *_r in RARITY:
        cls = "tab sel" if rid == "tinkered" else "tab"
        n = counts[rid]
        style = "opacity:.5;" if n == 0 else ""
        tabs += f'<div class="{cls}" style="{style}"><span class="row" style="gap:8px">{tag(rid, 18)}{nm} <span class="n">{n}</span></span></div>'
    cards = "".join(bag_card(*b, selected=(i == 0)) for i, b in enumerate(POOL))
    party = (loadout_row(1, "Stan (host)", "Kitchen Witch", [("soot", "Starter bag", "starter"), ("ochre", "Old Ladle", "hexed"), None, None], True)
             + loadout_row(2, "Mira", "Stoker", [("soot", "Starter bag", "starter"), ("moss", "Gaffer's Pocket", "tinkered"), None, None])
             + loadout_row(3, "Odo", "Lockkeeper", [("mulberry", "Rope & Tallow", "tinkered"), ("prussian", "Gloam Coin", "gilded"), ("woad", "Lantern Lint", "hedge"), ("mustard", "Cellar Dust", "hedge")]))
    body = header("Bag pool", "Before Night II · the campaign's shared bags · each hero takes up to 4") + f"""
<div class="abs" style="left:64px;top:176px;width:1150px"><div class="tabs">{tabs}</div></div>
<div class="abs panel" style="left:64px;top:232px;width:1150px;height:740px">
  <div class="row" style="justify-content:space-between;margin-bottom:6px"><h3 style="margin:0">Tinkered · 5 bags</h3>
  <span class="dimtxt">Tin tag on waxed cord · two rivets · taken bags are greyed with the player's name</span></div>
  <div style="display:flex;flex-wrap:wrap">{cards}</div>
</div>
<div class="abs panel" style="left:1236px;top:176px;width:620px;height:796px">
  <h2>Loadouts</h2>
  <div class="dimtxt" style="font-size:16px;margin:-4px 0 10px">Bags 1 to 4 roll in belt order and take their faces on keys Q, W, E and R. Each bag after the first makes that hero's cards 10% slower.</div>
  {party}
  <div class="sep"></div>
  <div class="row" style="gap:12px"><img src="{A}/dice/bags/russet/bag_icon.svg" width="44"><div class="rules" style="font-size:18px"><b>Wet Pennies</b> selected<br><span class="dimtxt">Enter adds it to your belt as bag 3 (E)</span></div></div>
</div>
""" + footer([("Tab", "Rarity"), ("Arrows", "Choose a bag"), ("Enter", "Take or put back"), ("N", "Name the bag"), ("Esc", "Back")]) + """
<div class="abs row" style="right:64px;bottom:22px;gap:18px"><div class="btn" style="width:220px">Ready (2 of 3)</div></div>"""
    return mockup_page(body, ".tab { font-size: 17px; white-space: nowrap; padding: 0 2px 2px; } .tab .n { font-family: Atkinson; font-size: 16px; color: #D9B98A; }")


# ---- preview of the new board and HUD art

def _hx(q: int, r: int, ox: float, oy: float) -> tuple[float, float]:
    """Axial (q, r) to the 1x pixel centre of a pointy-top hex 128 px wide."""
    size = 74.0
    return ox + size * math.sqrt(3) * (q + r / 2), oy + size * 1.5 * r


def _img(src: str, cx: float, cy: float, w: float, h: float, extra: str = "") -> str:
    return f'<img src="{src}" style="position:absolute;left:{f(cx - w / 2)}px;top:{f(cy - h / 2)}px;width:{f(w)}px;height:{f(h)}px;{extra}">'


def _sprite(src: str, cx: float, cy: float) -> str:
    # sprites are 256 x 296 at 2x with the feet at (128, 232): drawn at 0.5 the feet sit 42 px below the centre
    return _img(src, cx, cy - 42, 128, 148)


def objective_preview() -> str:
    from gen_mockups import header
    T_ = f"{A}/tiles"
    P = f"{A}/ui/telegraphs/paths"
    FB = f"{A}/ui/telegraphs/fall_back"
    out = ""
    # board: Defend and Hold on the left, Protect and Destroy in the middle
    ox, oy = 300, 420
    walls = {(0, -1), (1, -1), (2, -1)}
    hold = {(0, 0), (1, 0), (-1, 1), (0, 1), (1, 1), (2, 0)}
    cells = [(q, r) for q in range(-3, 5) for r in range(-1, 4) if abs(q + r / 2 - 0.8) < 3.6]
    for q, r in cells:
        x, y = _hx(q, r, ox, oy)
        tile = "tile_wall" if (q, r) in walls else "tile_floor_cobble"
        out += _img(f"{T_}/{tile}.svg", x, y, 128, 148)
    for q, r in hold:
        x, y = _hx(q, r, ox, oy)
        out += _img(f"{O}/hold_zone_hex_fill.svg", x, y, 128, 148) + _img(f"{O}/hold_zone_hex_outline.svg", x, y, 128, 148)
    px, py = _hx(1, 0, ox, oy)
    out += f'<img src="{O}/hold_zone_pennant.svg" style="position:absolute;left:{f(px - 12)}px;top:{f(py - 60)}px;width:48px;height:64px">'
    for (q, r), fallen in zip(sorted(walls), (False, False, True)):
        x, y = _hx(q, r, ox, oy)
        if fallen:
            out += _img(f"{O}/building_hex_fallen.svg", x, y, 128, 148)
            continue
        out += _img(f"{O}/building_hex_outline.svg", x, y, 128, 148)
        out += _img(f"{O}/building_hp_badge.svg", x, y - 20, 80, 36)
        out += (f'<div style="position:absolute;left:{f(x - 40 + 32)}px;top:{f(y - 38 + 6)}px;width:42px;height:24px;display:flex;align-items:center;'
                f'justify-content:center;font-weight:700;font-size:20px;color:#E6E0D2">{8 if q == 0 else 5}</div>')
        out += _img(f"{O}/building_hp_bar_under.svg", x, y + 14, 80, 12)
        frac = 1.0 if q == 0 else 0.62
        out += (f'<div style="position:absolute;left:{f(x - 40)}px;top:{f(y + 8)}px;width:{f(80 * frac)}px;height:12px;overflow:hidden">'
                f'<img src="{O}/building_hp_bar_fill.svg" style="display:block;width:80px;height:12px"></div>')
    out += f'<div class="abs dimtxt" style="left:{ox - 236}px;top:{oy - 240}px">Defend and Hold: building HP, a fallen hex, the Hold zone</div>'
    # Protect: citizen with its ring and badge, an exit hex
    cx, cy = _hx(-2, 2, ox, oy)
    out += _img(f"{O}/citizen_protect_ring.svg", cx, cy, 128, 148)
    out += f'<svg style="position:absolute;left:{f(cx - 24)}px;top:{f(cy - 78)}px" width="48" height="84" viewBox="0 0 48 84">{citizen_figure(24, 4, 76, "#9C8E78")}</svg>'
    out += _img(f"{O}/citizen_protect_badge.svg", cx, cy - 104, 32, 32)
    ex, ey = _hx(-3, 3, ox, oy)
    out += _img(f"{O}/citizen_exit_hex.svg", ex, ey, 128, 148)
    # Destroy: a stand-in target with the reticle, timer ring and plate
    tx, ty = _hx(3, 2, ox, oy)
    out += _sprite(f"{A}/sprites/summons/lamp/lamp_idle_0.png", tx, ty)
    out += _img(f"{O}/destroy_target_reticle.svg", tx, ty, 128, 148)
    rx, ry = tx + 52, ty - 92
    out += _img(f"{O}/destroy_timer_ring_under.svg", rx, ry, 56, 56)
    out += (f'<div style="position:absolute;left:{f(rx - 28)}px;top:{f(ry - 28)}px;width:56px;height:56px;border-radius:50%;'
            f'-webkit-mask:conic-gradient(#000 0 62%, transparent 62% 100%)"><img src="{O}/destroy_timer_ring_fill.svg" style="display:block" width="56" height="56"></div>')
    out += _img(f"{O}/destroy_timer_plate.svg", rx, ry, 56, 56)
    out += f'<div style="position:absolute;left:{f(rx - 14)}px;top:{f(ry - 2)}px;width:28px;text-align:center;font-weight:700;font-size:16px">5</div>'

    # Fall Back strip
    fx, fy = 1040, 400
    for q in range(-1, 4):
        x, y = _hx(q, 0, fx, fy)
        out += _img(f"{T_}/tile_floor_cobble.svg", x, y, 128, 148)
    hx0, hy0 = _hx(0, 0, fx, fy)
    out += _sprite(f"{A}/sprites/enemies/spawnling/spawnling_idle_0.png", *_hx(-1, 0, fx, fy))
    for q in (0, 1):
        x, y = _hx(q, 0, fx, fy)
        out += f'<img src="{P}/path_step_player.svg" style="position:absolute;left:{f(x)}px;top:{f(y - 16)}px;width:128px;height:32px">'
    lx, ly = _hx(2, 0, fx, fy)
    out += _img(f"{FB}/fall_back_landing.svg", lx, ly, 128, 148)
    out += _img(f"{P}/path_arrow_player.svg", lx - 6, ly, 48, 48)
    out += _sprite(f"{A}/sprites/heroes/stoker/stoker_idle_0.png", hx0, hy0)
    out += f'<div class="abs dimtxt" style="left:{fx - 120}px;top:{fy - 170}px">Fall Back 2: player path, arrow and landing ring</div>'
    bx, by = _hx(1, 2, fx, fy)
    for q in range(0, 3):
        x, y = _hx(q, 2, fx, fy)
        out += _img(f"{T_}/{'tile_wall' if q == 2 else 'tile_floor_cobble'}.svg", x, y, 128, 148)
    out += _img(f"{FB}/fall_back_blocked.svg", bx, by, 128, 148)
    out += _sprite(f"{A}/sprites/heroes/stoker/stoker_idle_0.png", bx, by)
    out += f'<div class="abs dimtxt" style="left:{fx - 120}px;top:{by + 70}px">Landing refused (a wall): stays put</div>'

    # banner examples
    rows = [("defend", "Defend the Lamp-house"), ("hold", "Hold the Ringers' Gallery"), ("protect_citizens", "Protect the choir · 3 of 4"),
            ("destroy", "Destroy the Tuning Fork · 6 Bells"), ("clear", "Clear the Tower Steps")]
    banners = "".join(
        f'<div style="position:relative;height:48px;margin:0 0 14px;border-style:solid;border-width:24px;border-image:url({O}/objective_banner.svg) 48 fill stretch;'
        f'display:flex;align-items:center;padding-left:34px;font-family:Cinzel;font-weight:700;font-size:20px;color:#E8CB86;width:470px">'
        f'<img src="{O}/objective_icon_{o}.svg" style="position:absolute;left:-14px;top:-20px;width:40px;height:40px">{t}</div>' for o, t in rows)
    out += f'<div class="abs panel" style="left:1360px;top:180px;width:520px;height:470px"><h3>Objective banner</h3>{banners}</div>'
    icons = "".join(f'<div class="col" style="align-items:center;gap:4px"><img src="{O}/objective_icon_{o}.svg" width="96" height="96">'
                    f'<span class="dimtxt" style="font-size:15px">{OBJ_NAME[o]}</span></div>' for o in OBJECTIVES)
    out += f'<div class="abs panel" style="left:1040px;top:780px;width:840px;height:250px"><h3>Objective icons at 2x</h3><div class="row" style="gap:40px">{icons}</div></div>'
    body = header("Fall Back and objectives", "Board art at 1x on cobbles · white Fall Back pieces are tinted with the caster's colour in game") + out
    return mockup_page(body)


# ---------------------------------------------------------------- main

def main() -> None:
    write(f"{FB_TEL}/fall_back_landing.svg", fall_back_landing())
    write(f"{FB_TEL}/fall_back_blocked.svg", fall_back_blocked())
    for name, text in fall_back_scenes().items():
        write(f"assets/vfx/fall_back/{name}.tscn", text)
    write_wav("assets/sfx/fall_back/fall_back.wav", fall_back_sound())
    for name, text in objective_svgs().items():
        write(f"{OBJ}/{name}.svg", text)
    pages = {"night_select": night_select(), "bag_pool": bag_pool(), "objective_art": objective_preview()}
    for name, html in pages.items():
        write(f"docs/art/mockups/{name}.html", html)
    if "--render" in sys.argv[1:]:
        for name in pages:
            subprocess.run(["node", str(ROOT / "tools/art/render.js"), str(ROOT / f"docs/art/mockups/{name}.html"),
                            str(ROOT / f"docs/art/mockups/{name}.png"), "1920", "1080", "1"], check=True)
    print("Fall Back, objective and mockup files written")


if __name__ == "__main__":
    main()
