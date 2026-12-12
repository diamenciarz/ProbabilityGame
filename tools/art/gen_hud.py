"""Generates in-fight HUD textures and shared icons.

Run: python3 tools/art/gen_hud.py
Writes assets/ui/hud/*.svg and assets/ui/icons/*.svg.

Hand slot states (core rules 5.2): ready (card shown), locked (empty recess with a
cooldown sweep), drawing (pop burst as the slot unlocks and draws), answer-locked
(the sweep starts at the half mark). Only enemies follow the Bell, so the Bell
dial carries the enemy tentacle mark and sits apart from the player's own clocks.
"""
from __future__ import annotations

import math

from svgkit import (BONE, BRASS, BRASS_DARK, BRASS_DEEP, BRASS_LIGHT, INK, IRON, IRON_LIGHT, LAMP, PLUM,
                    VERDIGRIS, VERDIGRIS_DARK, f, lin, polyline, rad, svg_doc, tapered, write)

HUD = "assets/ui/hud"
ICONS = "assets/ui/icons"
CARD_W, CARD_H = 150, 210


def rect(x, y, w, h, fill, rx=0, op=1.0, extra="") -> str:
    return (f'<rect x="{f(x)}" y="{f(y)}" width="{f(w)}" height="{f(h)}" fill="{fill}"'
            + (f' rx="{f(rx)}"' if rx else "") + (f' opacity="{f(op)}"' if op < 1 else "") + extra + "/>")


def rivet(x, y, r=2.5) -> str:
    return (f'<circle cx="{f(x)}" cy="{f(y)}" r="{f(r + 1)}" fill="{INK}"/><circle cx="{f(x)}" cy="{f(y)}" r="{f(r)}" fill="{BRASS}"/>'
            f'<circle cx="{f(x - r * .3)}" cy="{f(y - r * .3)}" r="{f(r * .4)}" fill="{BRASS_LIGHT}"/>')


def ring_path(cx, cy, r_out, r_in) -> str:
    """Annulus as one path with even-odd fill."""
    return (f"M {f(cx - r_out)} {f(cy)} A {f(r_out)} {f(r_out)} 0 1 0 {f(cx + r_out)} {f(cy)} "
            f"A {f(r_out)} {f(r_out)} 0 1 0 {f(cx - r_out)} {f(cy)} Z "
            f"M {f(cx - r_in)} {f(cy)} A {f(r_in)} {f(r_in)} 0 1 1 {f(cx + r_in)} {f(cy)} "
            f"A {f(r_in)} {f(r_in)} 0 1 1 {f(cx - r_in)} {f(cy)} Z")


# ------------------------------------------------------------------ hand slots

def slot_frame(keepsake: bool = False) -> str:
    """Frame around one hand slot (card area 150 x 210 inset by 7 px)."""
    W, H = CARD_W + 14, CARD_H + 14
    b = [rect(0, 0, W, H, INK, 9), rect(2, 2, W - 4, H - 4, BRASS_DARK, 8), rect(4, 4, W - 8, H - 8, BRASS, 7),
         rect(6, 6, W - 12, H - 12, INK, 5)]
    b += [rivet(x, y) for x, y in ((8, 8), (W - 8, 8), (8, H - 8), (W - 8, H - 8))]
    if keepsake:
        # wax seal on the top edge: a keepsake slot never draws from the deck
        b.append(f'<circle cx="{W / 2}" cy="6" r="15" fill="{INK}"/>')
        b.append(f'<path d="M {W / 2 - 13} 6 L {W / 2 - 9} -4 L {W / 2} -8 L {W / 2 + 9} -4 L {W / 2 + 13} 6 '
                 f'L {W / 2 + 9} 15 L {W / 2} 19 L {W / 2 - 9} 15 Z" fill="{PLUM}"/>')
        b.append(f'<circle cx="{W / 2}" cy="6" r="7" fill="none" stroke="{BONE}" stroke-width="2"/>')
        b.append(f'<path d="M {W / 2} 1 L {W / 2 + 3} 6 L {W / 2} 11 L {W / 2 - 3} 6 Z" fill="{BONE}"/>')
        return svg_doc(W, H + 10, f'<g transform="translate(0 10)">{"".join(b)}</g>')
    return svg_doc(W, H, "".join(b))


def slot_empty() -> str:
    """A locked slot holds nothing: dark recess, dashed outline, no card."""
    W, H = CARD_W, CARD_H
    b = [rect(0, 0, W, H, "#08070B", 5), rect(0, 0, W, 10, "#000", 5, 0.8)]
    # dashed inset outline in Bone: the "empty" cue is shape, not colour
    dash = 10
    x = 10
    while x < W - 10:
        b.append(rect(x, 10, min(dash, W - 10 - x), 2, BONE, op=0.28))
        b.append(rect(x, H - 12, min(dash, W - 10 - x), 2, BONE, op=0.28))
        x += dash * 2
    y = 10
    while y < H - 10:
        b.append(rect(10, y, 2, min(dash, H - 10 - y), BONE, op=0.28))
        b.append(rect(W - 12, y, 2, min(dash, H - 10 - y), BONE, op=0.28))
        y += dash * 2
    return svg_doc(W, H, "".join(b))


def cooldown_shade() -> str:
    """Card-sized shade for a radial TextureProgressBar: covers the part still cooling."""
    return svg_doc(CARD_W, CARD_H, rect(0, 0, CARD_W, CARD_H, INK, 5, 0.78))


def cooldown_ring(part: str, size: int = 112, thick: float = 12) -> str:
    c = size / 2
    r_out, r_in = c - 2, c - 2 - thick
    if part == "under":
        body = (f'<path d="{ring_path(c, c, r_out + 2, r_in - 2)}" fill="{INK}" fill-rule="evenodd" opacity="0.9"/>'
                f'<path d="{ring_path(c, c, r_out, r_in)}" fill="{IRON}" fill-rule="evenodd"/>')
        # 8 notches: one per 0.5 s on a 4 s card, a reading aid that is not colour
        for i in range(8):
            a = i * 45
            body += rect(c - 1.5, 2, 3, thick + 2, INK, extra=f' transform="rotate({a} {f(c)} {f(c)})"')
        return svg_doc(size, size, body)
    if part == "fill":
        return svg_doc(size, size, f'<path d="{ring_path(c, c, r_out, r_in)}" fill="{BRASS_LIGHT}" fill-rule="evenodd"/>'
                                   f'<path d="{ring_path(c, c, r_out - 3, r_in + 3)}" fill="{LAMP}" fill-rule="evenodd"/>')
    raise ValueError(part)


def sweep_hand(size: int = 112) -> str:
    """Bright leading edge of the sweep; the HUD rotates it with the progress."""
    c = size / 2
    return svg_doc(size, size, rect(c - 2.5, 0, 5, c, INK, 2) + rect(c - 1.2, 1, 2.4, c - 2, BONE, 1))


def answer_mark(size: int = 112) -> str:
    """Half-cooldown notch shown on the ring when the play was an Answer."""
    c = size / 2
    b = (f'<path d="M {f(c - 9)} {size - 1} L {f(c + 9)} {size - 1} L {f(c)} {size - 17} Z" fill="{INK}"/>'
         f'<path d="M {f(c - 6)} {size - 3} L {f(c + 6)} {size - 3} L {f(c)} {size - 13} Z" fill="{BONE}"/>')
    return svg_doc(size, size, b)


def slot_ready_outline() -> str:
    W, H = CARD_W + 14, CARD_H + 14
    b = [rect(1, 1, W - 2, H - 2, "none", 9, extra=f' stroke="{INK}" stroke-width="6"'),
         rect(2, 2, W - 4, H - 4, "none", 8, extra=f' stroke="{LAMP}" stroke-width="3"')]
    for x, y in ((6, 6), (W - 6, 6), (6, H - 6), (W - 6, H - 6)):
        b.append(f'<path d="M {x} {y - 9} L {x + 2.5} {y - 2.5} L {x + 9} {y} L {x + 2.5} {y + 2.5} L {x} {y + 9} '
                 f'L {x - 2.5} {y + 2.5} L {x - 9} {y} L {x - 2.5} {y - 2.5} Z" fill="{BONE}"/>')
    return svg_doc(W, H, "".join(b))


def draw_pop_burst() -> str:
    """Burst behind a slot as it unlocks and draws (scale 0.6 to 1.1, fade over 0.3 s)."""
    S = 320
    c = S / 2
    defs = rad("pop", [(0, LAMP, 0.85), (0.35, LAMP, 0.35), (1, LAMP, 0)])
    b = [f'<circle cx="{c}" cy="{c}" r="{c}" fill="url(#pop)"/>']
    for i in range(16):
        a = math.radians(i * 22.5)
        long = i % 2 == 0
        r0, r1, w = 70, (155 if long else 120), (10 if long else 6)
        x0, y0 = c + math.cos(a) * r0, c + math.sin(a) * r0
        x1, y1 = c + math.cos(a) * r1, c + math.sin(a) * r1
        nx, ny = -math.sin(a) * w / 2, math.cos(a) * w / 2
        b.append(f'<path d="M {f(x0 + nx)} {f(y0 + ny)} L {f(x1)} {f(y1)} L {f(x0 - nx)} {f(y0 - ny)} Z" '
                 f'fill="{BONE if long else LAMP}" opacity="0.9"/>')
    return svg_doc(S, S, "".join(b), defs)


# ------------------------------------------------------------------ card frames

def card_frame(category: str) -> str:
    """Placeholder card frames: Arts pointed, Rites rounded with a clock, Calls riveted."""
    W, H = CARD_W, CARD_H
    defs = lin("leather", [(0, "#3A2A22", 1), (1, "#1E1512", 1)])
    if category == "arts":
        outline = f"M 6 30 L {W / 2} 4 L {W - 6} 30 L {W - 6} {H - 6} L 6 {H - 6} Z"
    elif category == "rites":
        outline = f"M 6 34 Q 6 6 34 6 L {W - 34} 6 Q {W - 6} 6 {W - 6} 34 L {W - 6} {H - 34} Q {W - 6} {H - 6} {W - 34} {H - 6} L 34 {H - 6} Q 6 {H - 6} 6 {H - 34} Z"
    else:
        outline = f"M 6 6 L {W - 6} 6 L {W - 6} {H - 6} L 6 {H - 6} Z"
    b = [f'<path d="{outline}" fill="{INK}" stroke="{INK}" stroke-width="8" stroke-linejoin="round"/>',
         f'<path d="{outline}" fill="url(#leather)" stroke="{BRASS}" stroke-width="3" stroke-linejoin="round"/>',
         rect(16, 38, W - 32, 92, "#0C0A0E", 3),  # art window
         rect(16, 38, W - 32, 92, "none", 3, extra=f' stroke="{BRASS_DARK}" stroke-width="2"'),
         rect(10, 136, W - 20, 22, BRASS_DEEP, 2),  # banner (element colour in engine)
         rect(16, 164, W - 32, 36, "#100D10", 2)]  # rules text / sockets strip
    if category == "rites":
        b.append(f'<circle cx="{W - 22}" cy="30" r="11" fill="{INK}" stroke="{BRASS}" stroke-width="2"/>'
                 f'<path d="M {W - 22} 22 L {W - 22} 30 L {W - 16} 33" stroke="{BONE}" stroke-width="2" fill="none"/>')
    if category == "calls":
        b += [rivet(x, y, 3) for x, y in ((12, 12), (W - 12, 12), (12, H - 12), (W - 12, H - 12), (W / 2, 12), (W / 2, H - 12))]
    return svg_doc(W, H, "".join(b), defs)


# ------------------------------------------------------------------ deck, dice, tray

def deck_counter() -> str:
    S = 64
    b = []
    for i, (dx, dy) in enumerate(((10, 14), (7, 10), (4, 6))):
        b.append(rect(dx, dy, 36, 46, INK, 4))
        b.append(rect(dx + 2, dy + 2, 32, 42, "#2B201B" if i < 2 else "#3A2A22", 3))
        b.append(rect(dx + 2, dy + 2, 32, 42, "none", 3, extra=f' stroke="{BRASS}" stroke-width="1.5"'))
    b.append(f'<path d="M 22 18 L 28 27 L 22 36 L 16 27 Z" fill="{BRASS}"/>')
    return svg_doc(S, S, "".join(b))


def discard_counter() -> str:
    S = 64
    b = []
    for a, dx in ((-14, 8), (8, 14), (-3, 11)):
        b.append(f'<g transform="rotate({a} 32 36)">{rect(dx, 12, 34, 44, INK, 4)}{rect(dx + 2, 14, 30, 40, "#1A1416", 3)}'
                 f'{rect(dx + 2, 14, 30, 40, "none", 3, extra=f" stroke=\"{IRON_LIGHT}\" stroke-width=\"1.5\"")}</g>')
    return svg_doc(S, S, "".join(b))


def counter_plate() -> str:
    W, H = 56, 30
    return svg_doc(W, H, rect(0, 0, W, H, INK, 8) + rect(2, 2, W - 4, H - 4, BRASS_DEEP, 6) +
                   rect(2, 2, W - 4, H - 4, "none", 6, extra=f' stroke="{BRASS}" stroke-width="1.5"'))


def dice_group_frame() -> str:
    W, H = 212, 104
    b = [rect(0, 0, W, H, INK, 12), rect(2, 2, W - 4, H - 4, "#1A1620", 10),
         rect(2, 2, W - 4, H - 4, "none", 10, extra=f' stroke="{BRASS}" stroke-width="3"'),
         rect(8, H - 20, W - 16, 12, "#08070B", 6)]  # timer groove (fill drawn in engine)
    b += [rivet(x, y, 2.5) for x, y in ((10, 10), (W - 10, 10))]
    return svg_doc(W, H, "".join(b))


def dice_timer_fill() -> str:
    W, H = 196, 12
    return svg_doc(W, H, rect(0, 0, W, H, BRASS, 6) + rect(2, 2, W - 4, 3, BRASS_LIGHT, 2, 0.8))


def tray_face_frame() -> str:
    S = 72
    c = S / 2
    b = [f'<circle cx="{c}" cy="{c}" r="{c - 1}" fill="{INK}"/>', f'<path d="{ring_path(c, c, c - 3, c - 9)}" fill="{IRON}" fill-rule="evenodd"/>',
         rect(14, 14, 44, 44, "#211C24", 8), rect(14, 14, 44, 44, "none", 8, extra=f' stroke="{BRASS_DARK}" stroke-width="2"')]
    return svg_doc(S, S, "".join(b))


def tray_drain_ring() -> str:
    S = 72
    c = S / 2
    return svg_doc(S, S, f'<path d="{ring_path(c, c, c - 3, c - 9)}" fill="{BONE}" fill-rule="evenodd"/>')


# ------------------------------------------------------------------ the Bell

def tentacle_glyph(x, y, s, colour) -> str:
    segs = [((x, y + 30 * s), (x + 4 * s, y + 10 * s), (x + 22 * s, y + 4 * s), (x + 20 * s, y - 14 * s)),
            ((x + 20 * s, y - 14 * s), (x + 18 * s, y - 26 * s), (x + 4 * s, y - 24 * s), (x + 8 * s, y - 16 * s))]
    d, _ = tapered(polyline(segs, 24), 12 * s, 2 * s)
    return f'<path d="{d}" fill="{colour}"/>'


def bell_dial(part: str) -> str:
    S = 176
    c = S / 2
    if part == "frame":
        defs = lin("face", [(0, "#221B26", 1), (1, "#0F0C12", 1)])
        b = [f'<circle cx="{c}" cy="{c}" r="{c - 1}" fill="{INK}"/>',
             f'<circle cx="{c}" cy="{c}" r="{c - 4}" fill="{BRASS}"/>',
             f'<circle cx="{c}" cy="{c}" r="{c - 8}" fill="{BRASS_DARK}"/>',
             f'<circle cx="{c}" cy="{c}" r="{c - 26}" fill="url(#face)"/>',
             f'<path d="{ring_path(c, c, c - 9, c - 25)}" fill="#08070B" fill-rule="evenodd"/>']
        # 8 half-second ticks; the half-Bell (2 s, Snap intents) tick is a jagged tooth at the bottom
        for i in range(8):
            a = i * 45
            if i == 4:
                continue
            w = 5 if i == 0 else 3
            b.append(rect(c - w / 2, 10, w, 14, BONE if i == 0 else IRON_LIGHT, extra=f' transform="rotate({a} {c} {c})"'))
        b.append(f'<path d="M {c - 9} {S - 10} L {c - 4} {S - 24} L {c} {S - 14} L {c + 4} {S - 24} L {c + 9} {S - 10} Z" fill="{BONE}"/>')
        # bell icon in the centre
        bx, by = c, c - 30
        b.append(f'<path d="M {bx} {by} C {bx + 20} {by} {bx + 22} {by + 22} {bx + 24} {by + 38} L {bx + 32} {by + 50} '
                 f'L {bx - 32} {by + 50} L {bx - 24} {by + 38} C {bx - 22} {by + 22} {bx - 20} {by} {bx} {by} Z" fill="{BRASS_LIGHT}" stroke="{INK}" stroke-width="3"/>')
        b.append(f'<circle cx="{bx}" cy="{by + 56}" r="6" fill="{BRASS_LIGHT}" stroke="{INK}" stroke-width="2.5"/>')
        return svg_doc(S, S, "".join(b), defs)
    if part == "fill":
        return svg_doc(S, S, f'<path d="{ring_path(c, c, c - 10, c - 24)}" fill="{BRASS_LIGHT}" fill-rule="evenodd"/>'
                             f'<path d="{ring_path(c, c, c - 13, c - 21)}" fill="{LAMP}" fill-rule="evenodd"/>')
    if part == "badge":
        # "enemy clock" tag that hangs under the dial: a tentacle on a dark plate
        W, H = 64, 64
        b = [f'<path d="M 4 4 L 60 4 L 60 44 L 32 60 L 4 44 Z" fill="{INK}"/>',
             f'<path d="M 7 7 L 57 7 L 57 42 L 32 56 L 7 42 Z" fill="{VERDIGRIS_DARK}" stroke="{BONE}" stroke-width="2"/>',
             tentacle_glyph(22, 26, 1.0, BONE)]
        return svg_doc(W, H, "".join(b))
    raise ValueError(part)


# ------------------------------------------------------------------ pause

def pause_plaque() -> str:
    W, H = 760, 220
    defs = lin("plq", [(0, "#2A2130", 1), (1, "#120E16", 1)])
    b = [f'<path d="M 120 0 L 80 60 M 640 0 L 680 60" stroke="{IRON_LIGHT}" stroke-width="6" stroke-dasharray="10 6"/>',
         rect(20, 56, W - 40, H - 66, INK, 14), rect(26, 62, W - 52, H - 78, BRASS, 10),
         rect(34, 70, W - 68, H - 94, "url(#plq)", 6),
         rect(42, 78, W - 84, H - 110, "none", 4, extra=f' stroke="{BRASS_DARK}" stroke-width="2"')]
    b += [rivet(x, y, 4) for x, y in ((40, 76), (W - 40, 76), (40, H - 26), (W - 40, H - 26))]
    return svg_doc(W, H, "".join(b), defs)


def pause_icon() -> str:
    S = 64
    return svg_doc(S, S, rect(12, 8, 16, 48, INK, 3) + rect(36, 8, 16, 48, INK, 3) + rect(15, 11, 10, 42, BONE, 2) + rect(39, 11, 10, 42, BONE, 2))


def resume_ring(part: str) -> str:
    S = 160
    c = S / 2
    if part == "under":
        return svg_doc(S, S, f'<circle cx="{c}" cy="{c}" r="{c - 1}" fill="{INK}" opacity="0.85"/>'
                             f'<path d="{ring_path(c, c, c - 6, c - 20)}" fill="{IRON}" fill-rule="evenodd"/>')
    return svg_doc(S, S, f'<path d="{ring_path(c, c, c - 6, c - 20)}" fill="{BONE}" fill-rule="evenodd"/>')


# ------------------------------------------------------------------ Volley

def volley_badge(tier: int) -> str:
    """Backplate for the Volley counter that pops on the shared target.

    Tier 2 (x1.25): a round brass plate. Tier 3+ (x1.75): a larger toothed
    plate with a Lamp glow and Bone rays, so escalation reads by size and
    outline, not colour. The number (x2, x3, x4...) is a Label on top.
    """
    S = 128 if tier == 2 else 176
    c = S / 2
    if tier == 2:
        b = [f'<circle cx="{c}" cy="{c}" r="{c - 18}" fill="{INK}"/>',
             f'<circle cx="{c}" cy="{c}" r="{c - 22}" fill="{BRASS}"/>',
             f'<circle cx="{c}" cy="{c}" r="{c - 30}" fill="{BRASS_DEEP}"/>',
             f'<path d="{ring_path(c, c, c - 22, c - 26)}" fill="{BRASS_LIGHT}" fill-rule="evenodd" opacity="0.8"/>']
        return svg_doc(S, S, "".join(b))
    defs = rad("vglow", [(0, LAMP, 0.7), (0.55, LAMP, 0.25), (1, LAMP, 0)])
    teeth = 12
    pts = []
    for i in range(teeth * 2):
        a = math.radians(i * 180 / teeth - 90)
        rr = (c - 20) if i % 2 == 0 else (c - 34)
        pts.append(f"{f(c + math.cos(a) * rr)} {f(c + math.sin(a) * rr)}")
    gear = "M " + " L ".join(pts) + " Z"
    b = [f'<circle cx="{c}" cy="{c}" r="{c}" fill="url(#vglow)"/>']
    for i in range(8):
        a = math.radians(i * 45 + 22.5)
        x0, y0 = c + math.cos(a) * (c - 30), c + math.sin(a) * (c - 30)
        x1, y1 = c + math.cos(a) * (c - 2), c + math.sin(a) * (c - 2)
        nx, ny = -math.sin(a) * 5, math.cos(a) * 5
        b.append(f'<path d="M {f(x0 + nx)} {f(y0 + ny)} L {f(x1)} {f(y1)} L {f(x0 - nx)} {f(y0 - ny)} Z" fill="{BONE}"/>')
    b += [f'<path d="{gear}" fill="{INK}" stroke="{INK}" stroke-width="8" stroke-linejoin="round"/>',
          f'<path d="{gear}" fill="{BRASS_LIGHT}"/>',
          f'<circle cx="{c}" cy="{c}" r="{c - 44}" fill="{BRASS_DEEP}"/>',
          f'<path d="{ring_path(c, c, c - 42, c - 46)}" fill="{LAMP}" fill-rule="evenodd"/>']
    return svg_doc(S, S, "".join(b), defs)


def volley_window_ring(part: str) -> str:
    """1.5 s Volley window: drains anticlockwise around the counter; dashed track."""
    S = 168
    c = S / 2
    if part == "under":
        b = [f'<path d="{ring_path(c, c, c - 2, c - 12)}" fill="{INK}" fill-rule="evenodd" opacity="0.85"/>']
        # 3 ticks: one per 0.5 s of the window
        for i in range(3):
            b.append(rect(c - 2, 1, 4, 12, BONE, extra=f' transform="rotate({i * 120} {c} {c})"'))
        return svg_doc(S, S, "".join(b))
    return svg_doc(S, S, f'<path d="{ring_path(c, c, c - 4, c - 10)}" fill="{BONE}" fill-rule="evenodd"/>')


# ------------------------------------------------------------------ icons

def player_mark(kind: str) -> str:
    """White player shape marks (art guide 4.5), tinted with the player colour in engine."""
    S = 32
    c = 16
    shapes = {
        "dot": f'<circle cx="{c}" cy="{c}" r="9" fill="#FFFFFF"/>',
        "cross": f'<path d="M 12 4 L 20 4 L 20 12 L 28 12 L 28 20 L 20 20 L 20 28 L 12 28 L 12 20 L 4 20 L 4 12 L 12 12 Z" fill="#FFFFFF"/>',
        "diamond": f'<path d="M 16 3 L 29 16 L 16 29 L 3 16 Z" fill="#FFFFFF"/>',
        "bar": rect(4, 11, 24, 10, "#FFFFFF", 2),
        "chevron": f'<path d="M 3 10 L 16 22 L 29 10 L 29 18 L 16 30 L 3 18 Z" fill="#FFFFFF"/>',
        "star": "<path d='" + "M " + " L ".join(
            f"{f(c + math.cos(math.radians(-90 + i * 36)) * (13 if i % 2 == 0 else 5.5))} "
            f"{f(c + 1 + math.sin(math.radians(-90 + i * 36)) * (13 if i % 2 == 0 else 5.5))}" for i in range(10)) + " Z' fill='#FFFFFF'/>",
    }
    # dark keyline under every mark so light and dark ring colours both read
    inner = shapes[kind]
    keyline = inner.replace('fill="#FFFFFF"', f'fill="{INK}" stroke="{INK}" stroke-width="4" stroke-linejoin="round"').replace(
        "fill='#FFFFFF'", f"fill='{INK}' stroke='{INK}' stroke-width='4' stroke-linejoin='round'")
    return svg_doc(S, S, keyline + inner)


def player_ring(keyline: bool) -> str:
    S = 128
    c = S / 2
    out = f'<path d="{ring_path(c, c, c - 6, c - 16)}" fill="#FFFFFF" fill-rule="evenodd"/>'
    if keyline:
        return svg_doc(S, S, f'<path d="{ring_path(c, c, c - 3, c - 19)}" fill="{BONE}" fill-rule="evenodd"/>')
    return svg_doc(S, S, out)


ELEMENT_ICONS = {
    # salt crystal, wedge, droplet, piston, quill, flaking gear, flame in a mantle, rising bubble
    "brine": '<path d="M 16 3 L 27 10 L 27 22 L 16 29 L 5 22 L 5 10 Z M 16 3 L 16 16 L 27 10 M 16 16 L 5 10 M 16 16 L 16 29"/>',
    "cheese": '<path d="M 3 22 L 27 9 L 29 22 Z M 3 22 L 3 27 L 29 27 L 29 22"/>',
    "milk": '<path d="M 16 3 C 16 3 26 15 26 20 A 10 10 0 0 1 6 20 C 6 15 16 3 16 3 Z"/>',
    "steam": '<path d="M 10 3 L 22 3 L 22 15 L 10 15 Z M 14 15 L 18 15 L 18 26 L 14 26 Z M 6 26 L 26 26 L 26 30 L 6 30 Z"/>',
    "ink": '<path d="M 27 3 C 17 5 9 13 7 25 L 5 30 L 10 26 C 21 24 27 15 27 3 Z M 7 25 L 15 15"/>',
    "rust": '<path d="M 13 3 L 19 3 L 20 7 L 24 9 L 28 7 L 29 13 L 26 16 L 29 20 L 25 25 L 21 23 L 18 28 L 12 28 L 12 24 L 7 22 L 4 25 L 3 18 L 6 15 L 3 11 L 7 6 L 11 8 Z M 16 12 A 4 4 0 1 0 16.01 12 Z"/>',
    "gaslight": '<path d="M 10 28 L 22 28 L 22 24 L 10 24 Z M 16 4 C 22 11 23 16 21 20 L 11 20 C 9 16 10 11 16 4 Z"/>',
    "ferment": '<path d="M 16 14 A 9 9 0 1 0 16.01 14 Z M 9 4 A 4 4 0 1 0 9.01 4 Z M 23 7 A 3 3 0 1 0 23.01 7 Z"/>',
}
ELEMENT_COLOURS = {"brine": "#5BE99B", "cheese": "#F6E329", "milk": "#FAF6E9", "steam": "#BEC6CB",
                   "ink": "#28309A", "rust": "#7E3315", "gaslight": "#F8AF3E", "ferment": "#677327"}


def element_icon(name: str) -> str:
    """Element icon in its signature colour; dark elements get the Bone keyline (guide 4.3)."""
    d = ELEMENT_ICONS[name]
    col = ELEMENT_COLOURS[name]
    dark = name in ("ink", "rust", "ferment")
    key = BONE if dark else INK
    shape = d.replace("/>", "")
    body = (f'{shape} fill="{key}" stroke="{key}" stroke-width="4" stroke-linejoin="round" fill-rule="evenodd"/>'
            f'{shape} fill="{col}" stroke="{col}" stroke-width="0.5" stroke-linejoin="round" fill-rule="evenodd"/>')
    return svg_doc(32, 32, body)


def lock_icon() -> str:
    """Codex locked-entry badge."""
    return svg_doc(32, 32, f'<path d="M 10 14 L 10 10 A 6 6 0 0 1 22 10 L 22 14" fill="none" stroke="{INK}" stroke-width="6"/>'
                           f'<path d="M 10 14 L 10 10 A 6 6 0 0 1 22 10 L 22 14" fill="none" stroke="{BRASS}" stroke-width="3"/>'
                           + rect(6, 13, 20, 16, INK, 3) + rect(8, 15, 16, 12, BRASS, 2) + rect(15, 18, 2, 6, INK))


if __name__ == "__main__":
    files = {
        f"{HUD}/hand_slot_frame.svg": slot_frame(),
        f"{HUD}/hand_slot_frame_keepsake.svg": slot_frame(True),
        f"{HUD}/hand_slot_empty.svg": slot_empty(),
        f"{HUD}/hand_slot_ready_outline.svg": slot_ready_outline(),
        f"{HUD}/cooldown_shade.svg": cooldown_shade(),
        f"{HUD}/cooldown_ring_under.svg": cooldown_ring("under"),
        f"{HUD}/cooldown_ring_fill.svg": cooldown_ring("fill"),
        f"{HUD}/cooldown_sweep_hand.svg": sweep_hand(),
        f"{HUD}/cooldown_answer_mark.svg": answer_mark(),
        f"{HUD}/draw_pop_burst.svg": draw_pop_burst(),
        f"{HUD}/card_frame_arts.svg": card_frame("arts"),
        f"{HUD}/card_frame_rites.svg": card_frame("rites"),
        f"{HUD}/card_frame_calls.svg": card_frame("calls"),
        f"{HUD}/deck_counter.svg": deck_counter(),
        f"{HUD}/discard_counter.svg": discard_counter(),
        f"{HUD}/counter_plate.svg": counter_plate(),
        f"{HUD}/dice_group_frame.svg": dice_group_frame(),
        f"{HUD}/dice_group_timer_fill.svg": dice_timer_fill(),
        f"{HUD}/tray_face_frame.svg": tray_face_frame(),
        f"{HUD}/tray_face_drain_ring.svg": tray_drain_ring(),
        f"{HUD}/bell_dial_frame.svg": bell_dial("frame"),
        f"{HUD}/bell_dial_fill.svg": bell_dial("fill"),
        f"{HUD}/bell_dial_enemy_badge.svg": bell_dial("badge"),
        f"{HUD}/pause_plaque.svg": pause_plaque(),
        f"{HUD}/pause_icon.svg": pause_icon(),
        f"{HUD}/resume_ring_under.svg": resume_ring("under"),
        f"{HUD}/resume_ring_fill.svg": resume_ring("fill"),
        f"{HUD}/volley_badge_x2.svg": volley_badge(2),
        f"{HUD}/volley_badge_x3.svg": volley_badge(3),
        f"{HUD}/volley_window_ring_under.svg": volley_window_ring("under"),
        f"{HUD}/volley_window_ring_fill.svg": volley_window_ring("fill"),
        f"{ICONS}/player_ring.svg": player_ring(False),
        f"{ICONS}/player_ring_keyline.svg": player_ring(True),
        f"{ICONS}/codex_lock.svg": lock_icon(),
    }
    for kind in ("dot", "cross", "diamond", "bar", "chevron", "star"):
        files[f"{ICONS}/player_mark_{kind}.svg"] = player_mark(kind)
    for name in ELEMENT_ICONS:
        files[f"{ICONS}/element_{name}.svg"] = element_icon(name)
    for path, text in files.items():
        write(path, text)
    print(f"{len(files)} HUD and icon files written")
