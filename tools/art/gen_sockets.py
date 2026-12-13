"""Card sockets: drawn socket slots, the fill effect and sounds, and a mockup.

Run: python3 tools/art/gen_sockets.py            (art, effect, sounds, mockup HTML)
     python3 tools/art/gen_sockets.py --render   (also renders the mockup PNG with node tools/art/render.js)

- Sockets: res://assets/ui/hud/sockets/<type>_<state>.svg, 112 x 112 at 2x
  (draw at AssetLookup.SOCKET_ART_SCALE, 0.5, so 56 px). Types are the socket
  kinds in docs/rules/core-rules.md section 5.5: force [F], motion [M], ward
  [W], spring [S], any [Any] and the rare slot. States: empty, valid (a face
  that fits is hovered or lit), invalid (the hovered face fits nothing here)
  and filled (a Bone plate; the face icon, 80 x 80 at 2x, goes on top at
  SOCKET_FACE_RECT). Crisp SVG: gradients only, no filters, no <text>.
- Rail: res://assets/ui/hud/sockets/rail.svg, 200 x 72 at 1x, a 9-slice the
  sockets sit on above the selected card. needs.svg, 36 x 36 at 2x, marks a
  socket the card needs.
- Fill effect: res://assets/vfx/sockets/socket_fill.tscn (CPUParticles2D plus a
  ring pop, no scripts, one-shot, about 0.4 s, sized for the 56 px HUD socket).
- Sounds: res://assets/sfx/sockets/socket_fill.wav (a brass latch click) and
  socket_reject.wav (two dull knocks), 44.1 kHz 16-bit mono, at most 0.3 s,
  fixed seed.
- Mockup: docs/art/mockups/card_sockets.html (+ .png with --render).
"""
from __future__ import annotations

import math
import subprocess
import sys
import wave

import numpy as np

import gen_sfx as S
from gen_moves import ring_anim
from gen_vfx import Scene, burst
from svgkit import (BONE, BRASS, BRASS_DARK, BRASS_DEEP, BRASS_LIGHT, INK, IRON, IRON_LIGHT, LAMP, PLUM, ROOT, VELVET,
                    VELVET_LIGHT, f, svg_doc, write)

SOCKET_DIR = "assets/ui/hud/sockets"
TYPES = ["force", "motion", "ward", "spring", "any", "rare"]
STATES = ["empty", "valid", "invalid", "filled"]
SIZE = 112  # socket canvas at 2x
C = SIZE / 2
PLATE = (16, 16, 80, 80)  # filled plate: where the 80 x 80 face icon goes (AssetLookup.SOCKET_FACE_RECT)
RAIL_W, RAIL_H, RAIL_MARGIN = 200, 72, 28  # rail at 1x; 9-slice margins left and right
NEEDS = 36
SFX_LIMIT = 0.3

# Symbol colours (art guide 9 and 21): Force and Spring brass, Motion teal, Ward steel, rares Bone.
MOTION_TEAL = "#7FD6C8"
WARD_STEEL = "#B9C7D6"
SYMBOL_COLOUR = {"force": BRASS_LIGHT, "motion": MOTION_TEAL, "ward": WARD_STEEL, "spring": BRASS_LIGHT, "any": LAMP, "rare": BONE}


def mix(a: str, b: str, t: float) -> str:
    pa = [int(a[i:i + 2], 16) for i in (1, 3, 5)]
    pb = [int(b[i:i + 2], 16) for i in (1, 3, 5)]
    return "#" + "".join(f"{round(x + (y - x) * t):02X}" for x, y in zip(pa, pb))


# ---------------------------------------------------------------- symbol icons (80 x 80 box)

def _piston(col: str) -> list[tuple[str, str]]:
    return [("rect", f'x="35" y="12" width="10" height="28" rx="2" fill="{mix(col, "#FFFFFF", 0.25)}"'),
            ("rect", f'x="28" y="8" width="24" height="9" rx="3" fill="{col}"'),
            ("rect", f'x="22" y="38" width="36" height="32" rx="5" fill="{col}"'),
            ("line", f'x1="24" y1="49" x2="56" y2="49" stroke="{mix(col, INK, 0.45)}" stroke-width="3"'),
            ("line", f'x1="24" y1="59" x2="56" y2="59" stroke="{mix(col, INK, 0.45)}" stroke-width="3"')]


def _spiral() -> str:
    pts = []
    for k in range(0, 3 * 36 + 1):
        a = k / 36 * 2 * math.pi
        r = 3 + 7.2 * a / (2 * math.pi)
        pts.append((38 + r * math.cos(a), 40 + r * math.sin(a)))
    pts.append((70, pts[-1][1]))
    return "M " + " L ".join(f"{f(x)} {f(y)}" for x, y in pts)


def icon(kind: str, cx: float, cy: float, s: float, col: str | None = None, keyline: bool = True, op: float = 1.0) -> str:
    """A symbol icon, centred at (cx, cy), at s times its 80 px box. Ink keyline under a flat fill."""
    col = col or SYMBOL_COLOUR[kind]
    k = INK if keyline else "none"
    body = ""
    if kind == "force":
        parts = _piston(col)
        if keyline:
            body += "".join(f'<{t} {a.split(" fill=")[0] if t == "rect" else a} fill="{INK}" stroke="{INK}" stroke-width="6" stroke-linejoin="round"/>'
                            for t, a in parts if t == "rect")
        body += "".join(f"<{t} {a}/>" for t, a in parts)
    elif kind == "motion":
        d = "M 12 34 L 44 34 L 44 22 L 68 40 L 44 58 L 44 46 L 12 46 Z"
        body = f'<path d="{d}" fill="{k}" stroke="{k}" stroke-width="6" stroke-linejoin="round"/><path d="{d}" fill="{col}"/>'
    elif kind == "ward":
        d = "M 40 10 L 64 18 L 64 38 C 64 54 52 64 40 70 C 28 64 16 54 16 38 L 16 18 Z"
        body = (f'<path d="{d}" fill="{k}" stroke="{k}" stroke-width="6" stroke-linejoin="round"/><path d="{d}" fill="{col}"/>'
                f'<path d="M 40 20 L 54 25 L 54 38 C 54 48 47 55 40 59 Z" fill="#FFFFFF" opacity="0.4"/>')
    elif kind == "spring":
        d = _spiral()
        body = (f'<path d="{d}" fill="none" stroke="{k}" stroke-width="10" stroke-linecap="round" stroke-linejoin="round"/>'
                f'<path d="{d}" fill="none" stroke="{col}" stroke-width="5" stroke-linecap="round" stroke-linejoin="round"/>')
    elif kind == "any":
        # A compass rose: one arm per common symbol colour, so [Any] reads as "every face".
        arms = [(0, BRASS_LIGHT), (90, MOTION_TEAL), (180, WARD_STEEL), (270, mix(BRASS_LIGHT, BONE, 0.5))]
        arm = "M 40 8 L 47 33 L 40 40 L 33 33 Z"
        for rot, _ in arms:
            body += f'<path d="{arm}" transform="rotate({rot} 40 40)" fill="{k}" stroke="{k}" stroke-width="6" stroke-linejoin="round"/>'
        for rot, c in arms:
            c = c if col == LAMP else col
            body += f'<path d="{arm}" transform="rotate({rot} 40 40)" fill="{c}"/>'
        body += f'<circle cx="40" cy="40" r="7" fill="{INK if keyline else col}"/><circle cx="40" cy="40" r="3.5" fill="{col if keyline else INK}"/>'
    elif kind == "rare":
        # A cut gem: any rare symbol (Hook, Fork, Poppet, Key) fits the rare slot.
        d = "M 24 18 L 56 18 L 70 34 L 40 70 L 10 34 Z"
        body = (f'<path d="{d}" fill="{k}" stroke="{k}" stroke-width="6" stroke-linejoin="round"/><path d="{d}" fill="{col}"/>'
                f'<path d="M 10 34 L 70 34 M 24 18 L 32 34 L 40 70 L 48 34 L 56 18 M 32 34 L 40 18 L 48 34" fill="none" '
                f'stroke="{mix(col, INK, 0.5)}" stroke-width="2.5" stroke-linejoin="round"/>'
                f'<path d="M 24 18 L 40 18 L 32 34 L 10 34 Z" fill="#FFFFFF" opacity="0.35"/>')
    else:
        raise ValueError(kind)
    o = f' opacity="{f(op)}"' if op < 1 else ""
    return f'<g transform="translate({f(cx - 40 * s)},{f(cy - 40 * s)}) scale({f(s)})"{o}>{body}</g>'


# ---------------------------------------------------------------- sockets

def _scallop(r_in: float, r_out: float, n: int) -> str:
    """A claw setting for the rare slot: n rounded prongs around the rim."""
    pts = []
    for k in range(n * 8):
        a = k / (n * 8) * 2 * math.pi - math.pi / 2
        bump = 0.5 + 0.5 * math.cos(a * n)
        r = r_in + (r_out - r_in) * bump ** 2
        pts.append((C + r * math.cos(a), C + r * math.sin(a)))
    return "M " + " L ".join(f"{f(x)} {f(y)}" for x, y in pts) + " Z"


def socket_svg(kind: str, state: str) -> str:
    valid, invalid, filled = state == "valid", state == "invalid", state == "filled"
    sym = SYMBOL_COLOUR[kind]
    if invalid:
        rim = [(0, IRON_LIGHT), (0.5, mix(IRON_LIGHT, IRON, 0.5)), (1, IRON)]
        bezel = mix(sym, IRON, 0.75)
        well = [(0, "#15161C"), (1, "#07080C")]
    elif valid:
        rim = [(0, "#FFF0C4"), (0.45, BRASS_LIGHT), (1, BRASS)]
        bezel = mix(sym, "#FFFFFF", 0.25)
        well = [(0, mix(VELVET_LIGHT, LAMP, 0.25)), (1, VELVET)]
    else:
        rim = [(0, BRASS_LIGHT), (0.5, BRASS), (1, BRASS_DARK)]
        bezel = sym
        well = [(0, VELVET_LIGHT), (1, "#0A0C12")]
    defs = ('<linearGradient id="rim" x1="0" y1="0" x2="1" y2="1">'
            + "".join(f'<stop offset="{f(o)}" stop-color="{c}"/>' for o, c in rim) + "</linearGradient>"
            + '<radialGradient id="well" cx="0.5" cy="0.32" r="0.7">'
            + "".join(f'<stop offset="{f(o)}" stop-color="{c}"/>' for o, c in well) + "</radialGradient>"
            + f'<linearGradient id="plate" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#F4EFE2"/>'
            f'<stop offset="1" stop-color="{mix(BONE, BRASS, 0.25)}"/></linearGradient>')
    b: list[str] = []
    # Halo for a valid target: a dashed Lamp ring outside the rim (the dashes carry it in greyscale).
    if valid:
        b.append(f'<circle cx="{C}" cy="{C}" r="54" fill="none" stroke="{LAMP}" stroke-width="2" opacity="0.35"/>')
        b.append(f'<circle cx="{C}" cy="{C}" r="52.5" fill="none" stroke="#FFF0C4" stroke-width="3.5" stroke-dasharray="7 5" stroke-linecap="round"/>')
    # Drop shadow on the card.
    b.append(f'<circle cx="{C}" cy="{C + 3}" r="48" fill="{INK}" opacity="0.55"/>')
    # Rim: round for the common sockets and [Any], a claw setting for the rare slot.
    if kind == "rare":
        b.append(f'<path d="{_scallop(42, 49, 8)}" fill="url(#rim)" stroke="{INK}" stroke-width="3" stroke-linejoin="round"/>')
    else:
        b.append(f'<circle cx="{C}" cy="{C}" r="47" fill="url(#rim)" stroke="{INK}" stroke-width="3"/>')
    # Rivets on the round rims; small set stones on the claws.
    for k in range(4):
        a = math.radians(45 + 90 * k)
        x, y = C + 43 * math.cos(a), C + 43 * math.sin(a)
        if kind == "rare":
            x, y = C + 45 * math.cos(a - math.radians(45)), C + 45 * math.sin(a - math.radians(45))
            b.append(f'<circle cx="{f(x)}" cy="{f(y)}" r="3.2" fill="{INK}"/><circle cx="{f(x)}" cy="{f(y)}" r="2" fill="{BONE if not invalid else IRON_LIGHT}"/>')
        else:
            b.append(f'<circle cx="{f(x)}" cy="{f(y)}" r="2.6" fill="{BRASS_DEEP}"/><circle cx="{f(x - 0.6)}" cy="{f(y - 0.6)}" r="1.3" fill="{BRASS_LIGHT}"/>')
    # Bezel: the symbol's colour as a ring, so each socket kind reads at a glance. [Any] is quartered.
    if kind == "any":
        cols = [BRASS_LIGHT, MOTION_TEAL, WARD_STEEL, mix(BRASS_LIGHT, BONE, 0.5)]
        for q, c in enumerate(cols):
            c = mix(c, IRON, 0.75) if invalid else (mix(c, "#FFFFFF", 0.25) if valid else c)
            a0, a1 = math.radians(-135 + 90 * q + 4), math.radians(-45 + 90 * q - 4)
            x0, y0, x1, y1 = C + 40 * math.cos(a0), C + 40 * math.sin(a0), C + 40 * math.cos(a1), C + 40 * math.sin(a1)
            b.append(f'<path d="M {f(x0)} {f(y0)} A 40 40 0 0 1 {f(x1)} {f(y1)}" fill="none" stroke="{c}" stroke-width="5"/>')
        b.append(f'<circle cx="{C}" cy="{C}" r="42.5" fill="none" stroke="{INK}" stroke-width="1.2"/>')
    else:
        b.append(f'<circle cx="{C}" cy="{C}" r="40" fill="none" stroke="{INK}" stroke-width="7.5"/>')
        b.append(f'<circle cx="{C}" cy="{C}" r="40" fill="none" stroke="{bezel}" stroke-width="4.5"/>')
    # Well.
    b.append(f'<circle cx="{C}" cy="{C}" r="36" fill="url(#well)" stroke="{INK}" stroke-width="2"/>')
    if filled:
        # The face plate, clamped by four brass claws at its corners. The face icon goes on top of it.
        x, y, w, h = PLATE
        b.append(f'<rect x="{x}" y="{y + 2}" width="{w}" height="{h}" rx="16" fill="{INK}" opacity="0.6"/>')
        b.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="16" fill="url(#plate)" stroke="{INK}" stroke-width="3"/>')
        b.append(f'<rect x="{x + 5}" y="{y + 5}" width="{w - 10}" height="{h - 10}" rx="12" fill="none" stroke="{bezel}" stroke-width="2.5" opacity="0.8"/>')
        for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
            cx, cy = C + sx * 36, C + sy * 36
            b.append(f'<path d="M {f(cx - sx * 2)} {f(cy - sy * 11)} Q {f(cx + sx * 4)} {f(cy + sy * 4)} {f(cx - sx * 11)} {f(cy - sy * 2)} '
                     f'L {f(cx - sx * 6)} {f(cy - sy * 6)} Z" fill="{BRASS_LIGHT}" stroke="{INK}" stroke-width="2" stroke-linejoin="round"/>')
    else:
        b.append(f'<path d="M {C - 30} {C - 12} A 32 32 0 0 1 {C + 30} {C - 12}" fill="none" stroke="#000000" stroke-width="5" opacity="0.35" stroke-linecap="round"/>')
        if invalid:
            b.append(icon(kind, C, C, 0.62, mix(sym, IRON_LIGHT, 0.7), keyline=False, op=0.35))
            # A bar across the well says "this face does not go here" without a signal colour.
            b.append(f'<path d="M {C - 23} {C + 23} L {C + 23} {C - 23}" stroke="{INK}" stroke-width="10" stroke-linecap="round"/>')
            b.append(f'<path d="M {C - 23} {C + 23} L {C + 23} {C - 23}" stroke="{IRON_LIGHT}" stroke-width="5" stroke-linecap="round"/>')
        elif valid:
            b.append(icon(kind, C, C, 0.66, None, keyline=True))
        else:
            # Engraved: a dark cut, a light lip below it, and the symbol's colour dimmed.
            b.append(icon(kind, C, C - 1.2, 0.62, "#000000", keyline=False, op=0.55))
            b.append(icon(kind, C, C + 1.2, 0.62, mix(sym, "#FFFFFF", 0.3), keyline=False, op=0.18))
            b.append(icon(kind, C, C, 0.62, mix(sym, VELVET, 0.45), keyline=False, op=0.9))
    # Glint on the rim.
    if not invalid:
        b.append(f'<path d="M {C - 36} {C - 26} A 44 44 0 0 1 {C - 8} {C - 44}" fill="none" stroke="#FFFFFF" stroke-width="2.5" opacity="0.45" stroke-linecap="round"/>')
    return svg_doc(SIZE, SIZE, "".join(b), defs)


def rail_svg() -> str:
    """The bar the sockets sit on above the selected card, 1x 9-slice (margins RAIL_MARGIN left and right)."""
    w, h, m = RAIL_W, RAIL_H, RAIL_MARGIN
    defs = (f'<linearGradient id="bar" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{IRON_LIGHT}"/>'
            f'<stop offset="0.5" stop-color="{IRON}"/><stop offset="1" stop-color="#1E1D22"/></linearGradient>'
            f'<linearGradient id="trim" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{BRASS_LIGHT}"/>'
            f'<stop offset="1" stop-color="{BRASS_DARK}"/></linearGradient>')
    b = [f'<rect x="2" y="12" width="{w - 4}" height="{h - 22}" rx="10" fill="{INK}" opacity="0.6"/>',
         f'<rect x="2" y="8" width="{w - 4}" height="{h - 20}" rx="10" fill="url(#bar)" stroke="{INK}" stroke-width="2"/>',
         f'<rect x="6" y="10" width="{w - 12}" height="4" rx="2" fill="url(#trim)"/>',
         f'<rect x="6" y="{h - 18}" width="{w - 12}" height="4" rx="2" fill="url(#trim)"/>',
         # leather strip along the middle (stretches)
         f'<rect x="{m}" y="20" width="{w - 2 * m}" height="{h - 42}" fill="#2A1E16" opacity="0.65"/>']
    # End caps with a hinge that hangs down to the card's top edge; they stay in the margins.
    for x0, sgn in ((0, 1), (w, -1)):
        cx = x0 + sgn * 14
        b.append(f'<rect x="{f(cx - 10)}" y="6" width="20" height="{h - 16}" rx="5" fill="url(#trim)" stroke="{INK}" stroke-width="2"/>')
        b.append(f'<circle cx="{f(cx)}" cy="16" r="2.4" fill="{BRASS_DEEP}"/><circle cx="{f(cx)}" cy="{h - 22}" r="2.4" fill="{BRASS_DEEP}"/>')
        b.append(f'<rect x="{f(cx - 5)}" y="{h - 12}" width="10" height="12" rx="2" fill="{BRASS_DARK}" stroke="{INK}" stroke-width="1.5"/>')
    return svg_doc(w, h, "".join(b), defs)


def needs_svg() -> str:
    """A small wax-and-brass seal with a drawn mark, for a socket the card needs (core rules 5.5)."""
    n = NEEDS / 2
    b = [f'<circle cx="{n}" cy="{n + 1.5}" r="16" fill="{INK}" opacity="0.6"/>',
         f'<circle cx="{n}" cy="{n}" r="15.5" fill="{BRASS}" stroke="{INK}" stroke-width="2.5"/>',
         f'<circle cx="{n}" cy="{n}" r="11.5" fill="{mix(PLUM, "#000000", 0.2)}" stroke="{BRASS_DARK}" stroke-width="1.5"/>',
         f'<rect x="{n - 2.6}" y="{n - 8}" width="5.2" height="10" rx="2.6" fill="{BONE}"/>',
         f'<circle cx="{n}" cy="{n + 6}" r="2.8" fill="{BONE}"/>']
    return svg_doc(NEEDS, NEEDS, "".join(b))


# ---------------------------------------------------------------- effect and sounds

def fill_scene() -> str:
    sc = Scene()
    burst(sc, "Flash", "dot_soft", 1, 0.14, (0, 0), [(0, "#FFF4D8", 0.9), (1, LAMP, 0)], scale=(2.2, 2.2), shrink=False)
    burst(sc, "Sparks", "star4", 8, 0.35, (70, 130), [(0, "#FFFFFF", 1), (0.4, BRASS_LIGHT, 1), (1, BRASS, 0)],
          scale=(0.35, 0.6), damping=(220, 300), angular=(-240, 240))
    burst(sc, "Grit", "dot_soft", 6, 0.3, (40, 80), [(0, BRASS_LIGHT, 1), (1, BRASS_DARK, 0)], scale=(0.15, 0.3), gravity=(0, 160), radius=18)
    ring_anim(sc, "fill", "ring", BRASS_LIGHT, 0.3, 0.3, 0.6)
    return sc.text("SocketFill")


def fill_sounds() -> dict[str, np.ndarray]:
    rng = np.random.default_rng(1313)
    SR = S.SR

    def noise(d: float) -> np.ndarray:
        return rng.uniform(-1, 1, int(SR * d))

    # Fill: a brass latch. A tight click, a small ringing ping and a soft seat.
    click = np.diff(noise(0.012), prepend=0) * S.env(0.012, 0.0005, 400)
    fill = S.mixdown(0.24, [(click, 0, 0.9), (S.bell(2350, 0.18, 34, ((1, 1), (2.6, .45), (4.1, .2))), 0.004, 0.45),
                            (S.thud(260, 0.1, 45), 0.006, 0.55), (np.diff(noise(0.006), prepend=0) * S.env(0.006, 0.0003, 700), 0.05, 0.35)])
    # Reject: two dull wooden knocks, the second lower, and a short damped rattle.
    reject = S.mixdown(0.26, [(S.thud(170, 0.1, 40), 0, 0.9), (S.lowpass(noise(0.03), 0.25) * S.env(0.03, 0.001, 120), 0, 0.5),
                              (S.thud(120, 0.12, 36), 0.095, 1.0), (S.lowpass(noise(0.03), 0.2) * S.env(0.03, 0.001, 120), 0.095, 0.5)])
    out = {"socket_fill": fill, "socket_reject": reject}
    for k, v in out.items():
        assert len(v) <= int(SR * SFX_LIMIT), k
    return out


def save(name: str, buf: np.ndarray, peak_db: float) -> None:
    buf = buf / (np.max(np.abs(buf)) or 1) * 10 ** (peak_db / 20)
    fade = min(int(0.01 * S.SR), len(buf) // 4)
    buf[-fade:] *= np.linspace(1, 0, fade)
    path = ROOT / "assets/sfx/sockets" / f"{name}.wav"
    path.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(path), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(S.SR)
        w.writeframes((buf * 32767).astype("<i2").tobytes())


# ---------------------------------------------------------------- mockup

A = "../../../assets"
CARD_SLOTS = {"cost": (10, 10, 52, 52), "name": (66, 16, 168, 40), "cooldown": (238, 10, 52, 52), "art": (22, 66, 256, 180),
              "category": (62, 256, 216, 22), "text": (26, 284, 248, 120)}
CS = 0.6  # card scale in the mockup: 180 x 252
SOCK = 56  # socket at 1x


def face_svg(symbols: list[tuple[str, int]], px: int, edge: str, dim: bool = False) -> str:
    """A Tray face for the mockup: a Bone window with each symbol repeated for its count, edged in its group's colour."""
    icons = [k for k, n in symbols for _ in range(n)]
    n = len(icons)
    s = {1: 0.62, 2: 0.42, 3: 0.32}[n]
    xs = {1: [40], 2: [27, 53], 3: [18, 40, 62]}[n]
    body = (f'<rect x="3" y="3" width="74" height="74" rx="14" fill="{edge}" stroke="{INK}" stroke-width="3"/>'
            f'<rect x="10" y="10" width="60" height="60" rx="10" fill="#F1ECDF" stroke="{INK}" stroke-width="2"/>')
    if any(k in ("hook", "fork", "poppet", "key") for k in icons) or max(c for _, c in symbols) >= 2:
        body += f'<rect x="13" y="13" width="54" height="54" rx="8" fill="none" stroke="{BRASS}" stroke-width="2"/>'
    for k, x in zip(icons, xs):
        body += hook_icon(x, 40, s) if k == "hook" else icon(k, x, 40, s)
    o = ' opacity="0.38"' if dim else ""
    return f'<svg width="{px}" height="{px}" viewBox="0 0 80 80"{o}>{body}</svg>'


def hook_icon(cx: float, cy: float, s: float) -> str:
    """The Hook symbol (iron grapnel with three tines), drawn only for the mockup's faces."""
    d = "M 40 10 L 40 54 M 40 54 C 26 54 18 46 18 36 M 40 54 C 54 54 62 46 62 36 M 40 54 L 40 66"
    head = "M 32 12 L 48 12"
    body = (f'<path d="{d} {head}" fill="none" stroke="{INK}" stroke-width="11" stroke-linecap="round"/>'
            f'<path d="{d} {head}" fill="none" stroke="#9EA6AD" stroke-width="6" stroke-linecap="round"/>'
            f'<path d="M 14 30 L 18 36 L 24 32 M 66 30 L 62 36 L 56 32" fill="none" stroke="{INK}" stroke-width="3" stroke-linejoin="round"/>')
    return f'<g transform="translate({f(cx - 40 * s)},{f(cy - 40 * s)}) scale({f(s)})">{body}</g>'


def die_svg(colour: str, symbols: list[tuple[str, int]] | None, px: int) -> str:
    """A flat d6 body for the trays: rounded square in the group's colour with the face window."""
    inner = ""
    if symbols:
        inner = face_svg(symbols, 52, "#F1ECDF").replace("<svg ", '<svg x="14" y="14" ', 1)
    else:  # a waiting Blank
        inner = f'<circle cx="40" cy="40" r="17" fill="none" stroke="{BONE}" stroke-width="3" stroke-dasharray="5 4" opacity="0.7"/>'
    return (f'<svg width="{px}" height="{px}" viewBox="0 0 80 80"><rect x="3" y="5" width="74" height="74" rx="16" fill="{INK}" opacity="0.6"/>'
            f'<rect x="3" y="2" width="74" height="74" rx="16" fill="{colour}" stroke="{INK}" stroke-width="3"/>'
            f'<rect x="10" y="9" width="60" height="60" rx="12" fill="{mix(colour, INK, 0.35)}"/>{inner}</svg>')


def card_html(x: int, y: int, cls: str, card: str, name: str, cat: str, cd: str, lines: list[str], selected: bool) -> str:
    w, h = 300 * CS, 420 * CS
    ax, ay, aw, ah = (v * CS for v in CARD_SLOTS["art"])
    nx, ny, nw, nh = (v * CS for v in CARD_SLOTS["name"])
    tx, ty, tw, th = (v * CS for v in CARD_SLOTS["text"])
    gx, gy, gw, gh = (v * CS for v in CARD_SLOTS["category"])
    kx, ky, kw, kh = (v * CS for v in CARD_SLOTS["cooldown"])
    lift = "box-shadow: 0 0 0 3px #E8CB86, 0 0 26px 6px rgba(232,203,134,.45);" if selected else ""
    return (f'<div class="abs card" style="left:{x}px;top:{y}px;width:{f(w)}px;height:{f(h)}px;{lift}">'
            f'<img class="abs" src="{A}/ui/hud/cards/art/{card}.png" style="left:{f(ax)}px;top:{f(ay)}px;width:{f(aw)}px;height:{f(ah)}px">'
            f'<img class="abs" src="{A}/ui/hud/cards/frame_{cls}.svg" style="left:0;top:0;width:{f(w)}px;height:{f(h)}px">'
            f'<div class="abs cname" style="left:{f(nx)}px;top:{f(ny)}px;width:{f(nw)}px;height:{f(nh)}px">{name}</div>'
            f'<div class="abs ccd" style="left:{f(kx)}px;top:{f(ky)}px;width:{f(kw)}px;height:{f(kh)}px">{cd}</div>'
            f'<div class="abs ccat" style="left:{f(gx)}px;top:{f(gy)}px;width:{f(gw)}px;height:{f(gh)}px">{cat}</div>'
            f'<div class="abs ctext" style="left:{f(tx)}px;top:{f(ty)}px;width:{f(tw)}px;height:{f(th)}px">{"<br>".join(lines)}</div></div>')


def sockets_html(cx: float, bottom: float, sockets: list[tuple[str, str, bool, list | None]]) -> str:
    """The rail and its sockets centred on cx, its lower edge at bottom. Each socket: (type, state, needs, face symbols)."""
    gap, pad = 6, RAIL_MARGIN
    w = len(sockets) * SOCK + (len(sockets) - 1) * gap + 2 * pad + 8
    x0, y0 = cx - w / 2, bottom - RAIL_H
    out = (f'<div class="abs rail" style="left:{f(x0)}px;top:{f(y0)}px;width:{f(w)}px;height:{RAIL_H}px;'
           f'border-image:url({A}/ui/hud/sockets/rail.svg) 0 {RAIL_MARGIN} fill stretch;border-width:0 {RAIL_MARGIN}px"></div>')
    x = x0 + pad + 4
    for i, (kind, state, needs, face) in enumerate(sockets):
        if kind == "rare" and i:
            out += f'<div class="abs" style="left:{f(x - gap / 2 - 1.5)}px;top:{f(y0 + 16)}px;width:3px;height:34px;background:#3A2B14;border-radius:2px"></div>'
        sy = y0 + (RAIL_H - 10 - SOCK) / 2 + 1
        out += f'<img class="abs" src="{A}/ui/hud/sockets/{kind}_{state}.svg" style="left:{f(x)}px;top:{f(sy)}px;width:{SOCK}px;height:{SOCK}px">'
        if face:
            fx_, fy_ = x + PLATE[0] / 2, sy + PLATE[1] / 2
            out += f'<div class="abs" style="left:{f(fx_)}px;top:{f(fy_)}px">{face_svg(face, PLATE[2] // 2, "#F1ECDF")}</div>'
        if needs:
            out += f'<img class="abs" src="{A}/ui/hud/sockets/needs.svg" style="left:{f(x + SOCK - 15)}px;top:{f(sy - 5)}px;width:18px;height:18px">'
        x += SOCK + gap
    return out


def tray_html(x: int, y: int, label: str, sub: str, key: str, colour: str, dice: list, lit: bool) -> str:
    glow = "box-shadow:0 0 0 2px #E8CB86,0 0 16px 2px rgba(232,203,134,.35);" if lit else "opacity:.8;"
    ds = "".join(f'<div style="display:inline-block;margin:0 3px">{die_svg(colour, d, 46)}</div>' for d in dice)
    return (f'<div class="abs tray" style="left:{x}px;top:{y}px;{glow}"><div class="tname">{label}<span>{sub}</span></div>'
            f'<div style="margin-top:4px">{ds}</div>'
            f'<img class="abs" src="{A}/ui/hud/keys/{key}.svg" style="left:296px;top:22px;height:40px"></div>')


def tray_faces_html(x: int, y: int, faces: list[tuple[list, str, str | None, bool]]) -> str:
    """Tray faces: (symbols, group colour, key that adds it, lit). A lit face carries its group's key cap."""
    out = f'<div class="abs label" style="left:{x}px;top:{y - 26}px">Tray</div>'
    caps = ""
    for i, (sym, col, key, lit) in enumerate(faces):
        fx_ = x + (i % 3) * 84
        fy_ = y + (i // 3) * 78
        ring = f'<div class="abs" style="left:{fx_ - 4}px;top:{fy_ - 4}px;width:64px;height:64px;border-radius:16px;box-shadow:0 0 0 2px #E8CB86,0 0 14px 3px rgba(232,203,134,.45)"></div>' if lit else ""
        out += ring + f'<div class="abs" style="left:{fx_}px;top:{fy_}px">{face_svg(sym, 56, col, dim=not lit)}</div>'
        if key and lit:
            caps += f'<img class="abs" src="{A}/ui/hud/keys/{key}.svg" style="left:{fx_ + 34}px;top:{fy_ + 40}px;height:24px">'
    return out + caps


def hand_back(x: int, y: int, cls: str, card: str, name: str, key: str) -> str:
    return (card_html(x, y, cls, card, name, "", "", [], False).replace('class="abs card"', 'class="abs card rest"')
            + f'<img class="abs" src="{A}/ui/hud/keys/{key}.svg" style="left:{x + 76}px;top:{y + 238}px;height:28px">')


# The face shown in each filled socket on the state sheet.
SHEET_FACES = {"force": [("force", 2)], "motion": [("motion", 1)], "ward": [("ward", 1)], "spring": [("spring", 1)],
               "any": [("ward", 2)], "rare": [("force", 1), ("hook", 1)]}


def mockup_html() -> str:
    PANTRY, FIREBOX = "#6E7A3A", "#5A3A2A"
    BAG_MOSS, BAG_OCHRE, BAG_PRUSSIAN = "#56704A", "#A07A3A", "#2F4A6A"
    sheet = ""
    # State sheet: every socket type in every state, at 1x.
    sx0, sy0 = 520, 66
    sheet += f'<div class="abs h2" style="left:{sx0 - 190}px;top:{sy0 - 54}px">Card sockets, all types and states (1×)</div>'
    for j, st in enumerate(STATES):
        sheet += f'<div class="abs label" style="left:{sx0 - 190}px;top:{sy0 + j * 62 + 16}px">{st.capitalize()}{" / hover" if st == "valid" else ""}</div>'
    for i, kind in enumerate(TYPES):
        nm = {"force": "[F] Force", "motion": "[M] Motion", "ward": "[W] Ward", "spring": "[S] Spring", "any": "[Any]", "rare": "Rare slot"}[kind]
        sheet += f'<div class="abs label c" style="left:{sx0 + i * 96 - 20}px;top:{sy0 - 26}px;width:96px">{nm}</div>'
        demo = SHEET_FACES[kind]
        for j, st in enumerate(STATES):
            x, y = sx0 + i * 96, sy0 + j * 62
            sheet += f'<img class="abs" src="{A}/ui/hud/sockets/{kind}_{st}.svg" style="left:{x}px;top:{y}px;width:{SOCK}px;height:{SOCK}px">'
            if st == "filled":
                sheet += f'<div class="abs" style="left:{x + 8}px;top:{y + 8}px">{face_svg(demo, 40, "#F1ECDF")}</div>'
    # Greyscale copy of the empty and valid rows.
    gx0 = 1180
    sheet += f'<div class="abs label" style="left:{gx0}px;top:{sy0 - 26}px">Greyscale check</div>'
    for i, kind in enumerate(TYPES):
        demo = SHEET_FACES[kind]
        for j, st in enumerate(STATES):
            gx, gy = gx0 + i * 62, sy0 + j * 62
            sheet += f'<img class="abs grey" src="{A}/ui/hud/sockets/{kind}_{st}.svg" style="left:{gx}px;top:{gy}px;width:{SOCK}px;height:{SOCK}px">'
            if st == "filled":
                sheet += f'<div class="abs grey" style="left:{gx + 8}px;top:{gy + 8}px">{face_svg(demo, 40, "#F1ECDF")}</div>'
    sheet += (f'<div class="abs legend" style="left:{gx0 + 390}px;top:{sy0 - 4}px;width:340px">'
              f'<img src="{A}/ui/hud/sockets/rail.svg" style="width:200px;height:72px;display:block;margin-bottom:6px">'
              f'Rail: the sockets sit on it above the selected card, rare slot last.<br>'
              f'<img src="{A}/ui/hud/sockets/needs.svg" style="width:24px;height:24px;vertical-align:middle"> Needs: the card cannot fire until this socket is filled.<br>'
              f'Valid: dashed Lamp halo. Invalid: iron rim and a bar. Filled: a Bone plate held by four claws, face icon on top.</div>')

    def table(y: int, who: str, cls: str, group: tuple, bags: list, faces: list, hand: list, sel: tuple, socks: list, hint: str) -> str:
        out = f'<div class="abs table" style="top:{y}px"></div>'
        gname, gcol, gdice = group
        out += tray_html(40, y + 58, gname, "class dice", "space", gcol, gdice, True)
        for k, (bname, bcol, bdice, lit) in enumerate(bags):
            out += tray_html(40, y + 162 + k * 98, bname, f"bag {k + 1}", "qwer"[k], bcol, bdice, lit)
        out += tray_faces_html(480, y + 120, faces)
        hx = 740
        for k, (c, n, key) in enumerate(hand):
            out += hand_back(hx + k * 200, y + 100, cls, c, n, key)
        sx = hx + len(hand) * 200 + 20
        card, name, cat, cd, lines, key = sel
        out += card_html(sx, y + 80, cls, card, name, cat, cd, lines, True)
        out += f'<img class="abs" src="{A}/ui/hud/keys/{key}.svg" style="left:{sx + 76}px;top:{y + 318}px;height:28px">'
        out += sockets_html(sx + 90, y + 84, socks)
        out += f'<div class="abs h2 sh" style="left:{sx + 230}px;top:{y + 62}px">{who}</div>'
        out += f'<div class="abs hint" style="left:{sx + 230}px;top:{y + 110}px;width:360px">{hint}</div>'
        return out

    kw = table(330, "Kitchen Witch, Supper selected", "kitchen_witch",
               ("Pantry", PANTRY, [[("force", 2)], [("motion", 1)], [("ward", 1)]]),
               [("Nan's Lucky Socks", BAG_MOSS, [[("spring", 1)], None], False), ("Larder Key", BAG_OCHRE, [[("motion", 2)]], True)],
               [([("motion", 1)], PANTRY, "space", True), ([("ward", 1)], PANTRY, "space", True), ([("motion", 2)], BAG_OCHRE, "w", True),
                ([("spring", 1)], BAG_MOSS, None, True), ([("force", 1)], BAG_MOSS, None, False)],
               [("ladle_lob", "Ladle Lob", "1"), ("simmer", "Simmer", "2")],
               ("three_course_supper", "Three-Course Supper", "CALLS", "14s", ["Heal allies 4 within 2.", "Monsters within 2: 4 dmg,", "Curdled and Lulled.", "[S]: locks 2 s less."], "3"),
               [("force", "filled", True, [("force", 2)]), ("motion", "valid", True, None), ("ward", "empty", True, None),
                ("spring", "invalid", False, None), ("rare", "empty", False, None)],
               "Space put <b>Force ×2</b> in [F]. Hovering a Motion face: [M] lights, [S] shows it cannot take it. "
               "[M] and [W] still need a face, so Fire stays grey.")
    st = table(705, "Stoker, Shovel selected", "stoker",
               ("Firebox", FIREBOX, [[("force", 2)], None, [("force", 1)]]),
               [("Brass Monkey", BAG_PRUSSIAN, [[("force", 1), ("hook", 1)]], True)],
               [([("force", 2)], FIREBOX, "space", True), ([("force", 1), ("hook", 1)], BAG_PRUSSIAN, "q", True),
                ([("ward", 1)], BAG_PRUSSIAN, None, False), ([("spring", 1)], FIREBOX, None, False)],
               [("blow_the_valve", "Blow the Valve", "1"), ("banked_coals", "Banked Coals", "2")],
               ("shovel", "Shovel", "ARTS", "5s", ["Steam. 2 dmg, push 1.", "[F]: +2 dmg per Force.", "[M]: free Steam Dash,", "+1 push per Motion."], "3"),
               [("force", "valid", False, None), ("motion", "invalid", False, None), ("rare", "valid", False, None)],
               "Hovering the bag's <b>Force + Hook</b> face: it fits [F] (both symbols count) or the rare slot (Hook only). "
               "Q adds it to [F], the first free socket that reads it. [M] cannot take it.")
    return f"""<!DOCTYPE html><html><head><meta charset='utf-8'><style>
@font-face {{ font-family: Cinzel; src: url({A}/fonts/cinzel/Cinzel-Variable.ttf); font-weight: 400 900; }}
@font-face {{ font-family: Atkinson; src: url({A}/fonts/atkinson_hyperlegible/AtkinsonHyperlegible-Regular.ttf); font-weight: 400; }}
@font-face {{ font-family: Atkinson; src: url({A}/fonts/atkinson_hyperlegible/AtkinsonHyperlegible-Bold.ttf); font-weight: 700; }}
* {{ box-sizing: border-box; }}
body {{ margin: 0; width: 1920px; height: 1080px; overflow: hidden; position: relative; background: {INK}; font-family: Atkinson; font-size: 20px; color: {BONE}; }}
.abs {{ position: absolute; }}
.h2 {{ font-family: Cinzel; font-weight: 700; font-size: 26px; color: {BRASS_LIGHT}; white-space: nowrap; }}
.label {{ font-size: 18px; color: #B8B0A0; white-space: nowrap; }}
.label.c {{ text-align: center; }}
.grey {{ filter: grayscale(1); }}
.sh {{ text-shadow: 0 2px 4px #000, 0 0 10px #000; }}
.legend {{ font-size: 17px; line-height: 1.45; color: #C8C0B0; }}
.table {{ left: 0; width: 1920px; height: 375px; background: url({A}/ui/hud/table_surface.svg) center / 1920px 375px; border-top: 3px solid {BRASS_DARK}; }}
.tray {{ width: 286px; padding: 6px 10px 8px; border-radius: 12px; background: rgba(14,20,32,.82); border: 2px solid {BRASS_DARK}; }}
.tname {{ font-family: Cinzel; font-weight: 700; font-size: 19px; color: {BRASS_LIGHT}; }}
.tname span {{ font-family: Atkinson; font-weight: 400; font-size: 15px; color: #A8A090; margin-left: 10px; }}
.card {{ border-radius: 8px; }}
.card.rest {{ filter: brightness(.82); }}
.cname {{ display: flex; align-items: center; justify-content: center; font-weight: 700; font-size: 14px; text-align: center; line-height: 1.05; }}
.ccd {{ display: flex; align-items: center; justify-content: center; font-weight: 700; font-size: 12px; }}
.ccat {{ display: flex; align-items: center; justify-content: center; font-size: 11px; letter-spacing: 2px; }}
.ctext {{ font-size: 12px; line-height: 1.3; padding: 4px 6px; color: {BONE}; }}
.hint {{ font-size: 18px; line-height: 1.4; color: #D8D0C0; background: rgba(14,20,32,.85); border: 2px solid {BRASS_DARK}; border-radius: 10px; padding: 10px 14px; }}
.rail {{ border-style: solid; }}
</style></head><body>
{sheet}{kw}{st}
</body></html>
"""


def main() -> None:
    for kind in TYPES:
        for st in STATES:
            write(f"{SOCKET_DIR}/{kind}_{st}.svg", socket_svg(kind, st))
    write(f"{SOCKET_DIR}/rail.svg", rail_svg())
    write(f"{SOCKET_DIR}/needs.svg", needs_svg())
    write("assets/vfx/sockets/socket_fill.tscn", fill_scene())
    for name, buf in fill_sounds().items():
        save(name, buf, -3.0)
    write("docs/art/mockups/card_sockets.html", mockup_html())
    if "--render" in sys.argv[1:]:
        subprocess.run(["node", str(ROOT / "tools/art/render.js"), str(ROOT / "docs/art/mockups/card_sockets.html"),
                        str(ROOT / "docs/art/mockups/card_sockets.png"), "1920", "1080", "1"], check=True)
    print(f"{len(TYPES) * len(STATES)} sockets, rail, needs badge, fill effect, 2 sounds and the mockup written")


if __name__ == "__main__":
    main()
