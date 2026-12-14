"""Card art for the Underwriter, Half-Drowned and Notary cards added with their full decks.

Run: python3 tools/art/gen_cards_f.py && node tools/art/render_batch.js /tmp/bb_cards_f/jobs.json
     python3 tools/art/gen_cards_f.py --only payout,ink_cloud   (redo just those cards)
     python3 tools/art/gen_cards_f.py --sheet                   (then render again: the contact sheet)

- Card art: res://assets/ui/hud/cards/art/<card id>.png, 512 x 360, for the
  sixteen cards of docs/classes/underwriter.md, the-half-drowned.md and
  notary-of-the-deep.md that gen_cards_classes.py does not paint.
- Same look and helpers as gen_cards_classes.py (imported, not copied): the
  fight sprites in held poses, gen_cards' paint filter, rim, backdrop and
  vignette. Big shapes that read at HUD size (128 x 90 at 1x) and in
  greyscale. No text.
- Contact sheet: docs/art/mockups/card_art_f.png, every card of this batch in
  its class frame, written with --sheet.
"""
from __future__ import annotations

import base64
import json
import math
import sys
from pathlib import Path

import gen_cards as C
import gen_cards_classes as K
import gen_cards_decks as D
import gen_sprites as G
from svgkit import BONE, BRASS, BRASS_LIGHT, ROOT, f

TMP = Path("/tmp/bb_cards_f")
AW, AH = C.AW, C.AH
SHEET = "docs/art/mockups/card_art_f.png"

COIN, PARCH, INK_BLUE, INK_SHEEN = K.COIN, K.PARCH, K.INK_BLUE, K.INK_SHEEN
BRINE, BRINE_LIGHT, SICK, FERMENT, SPORE, WARD = K.BRINE, K.BRINE_LIGHT, K.SICK, K.FERMENT, K.SPORE, K.WARD
STAMP = "#B3261E"       # red stamp ink
STAMP_DARK = "#5E1410"
IRON = "#4A4E54"
HAND = "#C9CDBE"        # drowned hands, pale
BUBBLE = "#D6EEF2"


def stamp_block(x: float, y: float, s: float, rot: float = 0.0) -> str:
    """A big rubber stamp: wooden knob and handle over a red pad."""
    P = G.Paint()
    body = (G.shape(P, "M -18 -120 Q 0 -150 18 -120 L 14 -70 L -14 -70 Z", "#7A4E2E", 4)
            + G.shape(P, "M -60 -70 L 60 -70 L 60 -40 L -60 -40 Z", "#5A3A26", 4)
            + G.shape(P, "M -66 -40 L 66 -40 L 66 -24 L -66 -24 Z", STAMP, 4))
    return K.P_defs(P) + f'<g transform="translate({f(x)} {f(y)}) rotate({f(rot)}) scale({f(s)})">{body}</g>'


def stamp_mark(x: float, y: float, w: float, h: float, rot: float, op: float = 0.85) -> str:
    """The rectangle a stamp leaves: a double red border and a slash, no lettering."""
    return (f'<g transform="translate({f(x)} {f(y)}) rotate({f(rot)})" opacity="{f(op)}">'
            f'<rect x="{f(-w / 2)}" y="{f(-h / 2)}" width="{f(w)}" height="{f(h)}" rx="6" fill="none" stroke="{STAMP}" stroke-width="8"/>'
            f'<rect x="{f(-w / 2 + 10)}" y="{f(-h / 2 + 10)}" width="{f(w - 20)}" height="{f(h - 20)}" rx="4" fill="none" stroke="{STAMP}" stroke-width="3"/>'
            f'<path d="M {f(-w / 2 + 16)} {f(h / 2 - 14)} L {f(w / 2 - 16)} {f(-h / 2 + 14)}" stroke="{STAMP}" stroke-width="9" stroke-linecap="round"/></g>')


def paper(x: float, y: float, w: float, h: float, rot: float, lines: int = 3, col: str = PARCH) -> str:
    P = G.Paint()
    body = G.shape(P, f"M {f(-w / 2)} {f(-h / 2)} L {f(w / 2 - 14)} {f(-h / 2)} L {f(w / 2)} {f(-h / 2 + 14)} L {f(w / 2)} {f(h / 2)} L {f(-w / 2)} {f(h / 2)} Z", col, 4)
    rule = "".join(f'<path d="M {f(-w / 2 + 12)} {f(-h / 2 + 18 + k * 14)} L {f(w / 2 - 14)} {f(-h / 2 + 18 + k * 14)}" stroke="#8A7A50" stroke-width="4" opacity="0.6"/>'
                   for k in range(lines))
    return K.P_defs(P) + f'<g transform="translate({f(x)} {f(y)}) rotate({f(rot)})">{body}{rule}</g>'


def seal(x: float, y: float, r: float) -> str:
    P = G.Paint()
    return K.P_defs(P) + G.circ(P, x, y, r, "#9A2A20", 4) + f'<circle cx="{f(x)}" cy="{f(y)}" r="{f(r * 0.55)}" fill="none" stroke="{STAMP_DARK}" stroke-width="4"/>'


def bubbles(pts, op: float = 0.8) -> str:
    return "".join(f'<circle cx="{f(x)}" cy="{f(y)}" r="{f(r)}" fill="{BUBBLE}" fill-opacity="0.25" stroke="{BUBBLE}" stroke-width="3" opacity="{f(op)}"/>'
                   for x, y, r in pts)


def hand(x: float, y: float, s: float, rot: float) -> str:
    """A pale drowned hand reaching up, palm open."""
    P = G.Paint()
    fingers = "".join(G.shape(P, f"M {dx - 6} -40 Q {dx} {-40 - ln} {dx + 6} -40 Z", HAND, 3) for dx, ln in ((-20, 34), (-7, 46), (7, 48), (20, 38)))
    palm = G.shape(P, "M -26 -42 Q -30 0 -16 30 L 16 30 Q 30 0 26 -42 Z", HAND, 3)
    thumb = G.shape(P, "M -24 -18 Q -50 -34 -44 -48 Q -34 -40 -20 -30 Z", HAND, 3)
    return K.P_defs(P) + f'<g transform="translate({f(x)} {f(y)}) rotate({f(rot)}) scale({f(s)})">{palm}{fingers}{thumb}</g>'


def box(x: float, y: float, s: float, lid_open: float = 0.0) -> str:
    """A small iron strongbox with rivets and a padlock."""
    P = G.Paint()
    body = (G.shape(P, "M -70 -30 L 70 -30 L 70 50 L -70 50 Z", IRON, 5)
            + G.shape(P, f"M -74 -30 L 74 -30 L 70 {f(-62 - lid_open)} L -70 {f(-62 - lid_open)} Z", "#5C6168", 5)
            + "".join(f'<circle cx="{dx}" cy="{dy}" r="5" fill="{BRASS_LIGHT}"/>' for dx in (-58, 58) for dy in (-18, 38))
            + G.shape(P, "M -16 -8 L 16 -8 L 16 22 L -16 22 Z", BRASS, 4)
            + '<path d="M -10 -8 Q -10 -30 0 -30 Q 10 -30 10 -8" fill="none" stroke="#C9B07A" stroke-width="6"/>')
    return K.P_defs(P) + f'<g transform="translate({f(x)} {f(y)}) scale({f(s)})">{body}</g>'


# ------------------------------------------------------------------ Underwriter

def art_futures_contract() -> str:
    tick = "".join(f'<path d="M {f(256 + 44 * math.cos(a))} {f(118 + 44 * math.sin(a))} L {f(256 + 52 * math.cos(a))} {f(118 + 52 * math.sin(a))}" stroke="{BRASS_LIGHT}" stroke-width="4"/>'
                   for a in [i * math.pi / 6 for i in range(12)])
    return (K.halo(380, 220, 120, WARD, 0.22) + C.hero(G.kitchen_witch, {"arm": 10}, 390, 335, 1.0)
            + C.hero(G.underwriter, {"arm": 50}, 110, 345, 0.85)
            + paper(300, 160, 130, 86, -8, 3) + D.clock(256, 118, 40, 0.7) + tick
            + f'<path d="M 330 200 Q 360 230 380 250" fill="none" stroke="{COIN}" stroke-width="5" stroke-dasharray="10 8"/>'
            + K.symdie(450, 120, 74, 14, {"force": 2}, glow=True))


def art_margin_call() -> str:
    climb = "".join(f'<rect x="{f(330 + k * 26)}" y="{f(150 - k * 22)}" width="18" height="{f(40 + k * 22)}" rx="3" fill="{STAMP}" opacity="{f(0.45 + k * 0.15)}"/>'
                    for k in range(4))
    return (C.spawn(170, 325, 1.05, -8) + paper(180, 200, 120, 96, 10, 4) + K.ink_splat(220, 228, 14, 11)
            + f'<path d="M 140 168 L 230 168" stroke="{STAMP}" stroke-width="6"/>'
            + seal(130, 232, 16) + climb
            + K.symdie(345, 285, 60, -8, {"force": 2}, glow=True) + K.symdie(415, 290, 60, 10, {"ward": 2}, glow=True)
            + K.tray(380, 318, 220))


def art_write_off() -> str:
    return (C.spawn(256, 330, 1.15, 4) + K.ink_splat(256, 210, 54, 12, 0.6) + stamp_mark(256, 230, 210, 96, -8)
            + stamp_block(256, 180, 1.0, -4) + C.streaks(150, 120, 190, 150, 3, BONE, 4) + C.streaks(360, 120, 320, 150, 3, BONE, 4)
            + K.symdie(90, 110, 60, -12, {}, glow=False))


def art_call_the_coin() -> str:
    arc = f'<path d="M 150 230 Q 270 20 380 230" fill="none" stroke="{COIN}" stroke-width="6" stroke-dasharray="14 12" opacity="0.6"/>'
    return (C.hero(G.underwriter, {"arm": 70, "reach": 1.0}, 110, 345, 0.95) + arc
            + K.halo(270, 110, 70, COIN, 0.35) + K.coin(270, 110, 50, 18, COIN, "star", -20)
            + C.spawn(410, 330, 1.0, 12) + K.spark(390, 240, 40, "#FFF4D0") + K.ink_splat(400, 252, 22, 7, 0.7)
            + C.streaks(230, 140, 250, 128, 2, COIN, 4))


def art_claim_denied() -> str:
    old = f'<path d="M 140 260 L 360 230" stroke="{D.AIMED}" stroke-width="10" stroke-dasharray="18 12" opacity="0.35"/>'
    swing = (f'<path d="M 300 236 A 150 150 0 0 0 250 110" fill="none" stroke="{INK_SHEEN}" stroke-width="10"/>'
             f'<path d="M 250 110 l 26 4 l -14 22 Z" fill="{INK_SHEEN}"/>')
    return (C.spawn(110, 330, 1.0, -10) + old + D.aim_arrow(150, 280, 260, 270, 360, 250) + swing
            + C.hero(G.kitchen_witch, {"arm": 10}, 410, 335, 0.9) + K.halo(410, 240, 80, WARD, 0.3)
            + stamp_mark(330, 240, 130, 70, 14) + stamp_block(330, 200, 0.7, 10))


def art_collateral() -> str:
    drop = f'<path d="M 256 60 L 256 150" stroke="{BRASS_LIGHT}" stroke-width="5" stroke-dasharray="10 10" opacity="0.6"/>'
    return (K.halo(256, 240, 130, BRASS_LIGHT, 0.2) + box(256, 270, 1.3, 14) + drop
            + K.symdie(256, 150, 78, 18, {"motion": 1}) + K.symdie(420, 120, 64, -8, {"motion": 2}, glow=True)
            + f'<path d="M 320 150 Q 370 110 390 118" fill="none" stroke="{BRASS_LIGHT}" stroke-width="5"/>'
            + D.clock(90, 110, 34, 0.9))


def art_payout() -> str:
    coins = "".join(K.coin(x, y, 20, 8 + (k % 3) * 4, COIN, "star", (k * 37) % 60 - 30)
                    for k, (x, y) in enumerate(((180, 70), (230, 110), (290, 60), (340, 120), (260, 170), (310, 190), (200, 160), (370, 80))))
    heals = "".join(f'<path d="M {x} {y} l 0 -24 M {x - 12} {y - 12} l 24 0" stroke="#9FD89A" stroke-width="7" stroke-linecap="round"/>'
                    for x, y in ((140, 220), (390, 210)))
    return (K.halo(270, 220, 150, "#FFD27A", 0.28) + C.hero(G.stoker, {"arm": 0}, 270, 340, 1.05) + coins + heals)


# ------------------------------------------------------------------ The Half-Drowned

def art_borrowed_breath() -> str:
    ribbon = bubbles([(170 + k * 24, 220 + 16 * math.sin(k * 0.9), 6 + (9 - k) * 0.9) for k in range(10)])
    ring_b = bubbles([(110 + 64 * math.cos(a), 250 + 40 * math.sin(a), 8) for a in [i * math.pi / 5 for i in range(10)]], 0.6)
    return (C.hero(G.the_half_drowned, {"arm": 60, "reach": 0.9, "lean": 8}, 110, 335, 1.05) + ring_b + ribbon
            + C.spawn(410, 330, 1.0, 16) + C.streaks(440, 250, 500, 250, 3, BONE, 3) + K.water(345, 6, BRINE, 0.5))


def art_hold_your_breath() -> str:
    burst = "".join(f'<path d="M {f(256 + 110 * math.cos(a))} {f(250 + 60 * math.sin(a))} L {f(256 + 200 * math.cos(a))} {f(250 + 110 * math.sin(a))}" '
                    f'stroke="{BRINE_LIGHT}" stroke-width="8" stroke-linecap="round" opacity="0.6"/>' for a in [i * math.pi / 6 for i in range(12)])
    return (burst + K.halo(256, 220, 130, BRINE_LIGHT, 0.25) + C.hero(G.the_half_drowned, {"arm": -20, "lean": 0}, 256, 335, 1.1)
            + bubbles([(220, 150, 12), (300, 130, 9), (330, 170, 14), (200, 110, 8), (280, 90, 7)])
            + D.clock(430, 100, 34, 0.25) + C.spawn(70, 340, 0.8, -20) + C.spawn(450, 340, 0.8, 20))


def art_brackish_bite() -> str:
    teeth = "".join(f'<path d="M {f(330 + 64 * math.cos(a))} {f(210 + 64 * math.sin(a))} L {f(330 + 44 * math.cos(a + 0.12))} {f(210 + 44 * math.sin(a + 0.12))} '
                    f'L {f(330 + 64 * math.cos(a + 0.24))} {f(210 + 64 * math.sin(a + 0.24))} Z" fill="{BONE}"/>' for a in [i * math.pi / 9 for i in range(18)])
    mouth = f'<circle cx="330" cy="210" r="70" fill="#2A1A20" stroke="{SICK}" stroke-width="8"/>'
    return (C.hero(G.the_half_drowned, {"arm": 50, "reach": 0.7, "lean": 10}, 150, 335, 1.05) + mouth + teeth
            + C.spawn(400, 335, 0.95, 18) + K.halo(400, 260, 60, SPORE, 0.35) + K.spark(380, 250, 26))


def art_ink_cloud() -> str:
    cloud = "".join(f'<circle cx="{f(x)}" cy="{f(y)}" r="{f(r)}" fill="{INK_BLUE}" opacity="{f(op)}"/>'
                    for x, y, r, op in ((200, 170, 80, 0.75), (300, 150, 90, 0.8), (380, 190, 70, 0.7), (260, 220, 90, 0.7), (150, 230, 60, 0.6)))
    curls = "".join(f'<path d="M {x} {y} q 20 -30 44 -6 q 10 20 -10 26" fill="none" stroke="{INK_SHEEN}" stroke-width="6" opacity="0.7"/>'
                    for x, y in ((180, 150), (300, 120), (360, 200)))
    return (K.hexo(180, 320, 60, INK_SHEEN, 5, 0.7) + K.hexo(300, 320, 60, INK_SHEEN, 5, 0.7) + K.hexo(240, 290, 60, INK_SHEEN, 5, 0.7)
            + C.spawn(180, 330, 0.85, -10) + C.spawn(310, 330, 0.85, 12) + cloud + curls
            + C.hero(G.the_half_drowned, {"arm": 40, "lean": 6}, 450, 345, 0.75, True))


def art_cough_up_brine() -> str:
    spatter = "".join(f'<path d="M {x} {y} q -8 14 0 18 q 8 -4 0 -18 Z" fill="{BRINE_LIGHT}" opacity="0.85"/>'
                      for x, y in ((290, 280), (320, 300), (340, 270), (300, 320), (360, 310), (270, 310)))
    pool = f'<ellipse cx="320" cy="335" rx="90" ry="16" fill="{BRINE}" opacity="0.7"/>'
    heals = "".join(f'<path d="M {x} {y} l 0 -24 M {x - 12} {y - 12} l 24 0" stroke="#9FD89A" stroke-width="7" stroke-linecap="round"/>'
                    for x, y in ((130, 120), (210, 90)))
    return (K.halo(200, 220, 120, SICK, 0.25) + pool + C.hero(G.the_half_drowned, {"arm": 40, "lean": 22, "bob": 10}, 200, 340, 1.05)
            + spatter + heals)


def art_remember_her() -> str:
    girl = f'<g opacity="0.55">{C.hero(G.the_half_drowned, {"arm": 10}, 350, 335, 0.7)}</g>'
    return (K.halo(330, 210, 160, "#FFD9A0", 0.3) + C.hero(G.the_half_drowned, {"arm": -10, "lean": -4}, 200, 335, 1.1)
            + K.halo(350, 230, 70, "#FFE7C0", 0.5) + girl
            + f'<path d="M 110 90 Q 256 40 400 90" fill="none" stroke="#FFE7C0" stroke-width="4" opacity="0.5"/>'
            + K.spark(350, 160, 20, "#FFF4D0"))


def art_hands_from_below() -> str:
    cracks = "".join(f'<path d="M {x} 320 l -18 18 M {x} 320 l 20 14 M {x} 320 l 4 -6" stroke="#2A2420" stroke-width="5"/>' for x in (130, 256, 382))
    return (K.hexo(130, 320, 70, SPORE, 5, 0.6) + K.hexo(256, 320, 70, SPORE, 5, 0.6) + K.hexo(382, 320, 70, SPORE, 5, 0.6)
            + C.spawn(256, 300, 0.85, 6) + hand(130, 320, 1.4, -14) + hand(382, 320, 1.4, 16) + hand(300, 330, 1.1, 8)
            + cracks + K.salt(256, 250, 10, 140, 3))


# ------------------------------------------------------------------ Notary of the Deep

def art_postdated_clause() -> str:
    turn = (f'<path d="M 300 160 A 160 160 0 0 1 330 280" fill="none" stroke="{INK_SHEEN}" stroke-width="9" stroke-dasharray="16 10"/>'
            f'<path d="M 330 280 l -18 -12 l 22 -8 Z" fill="{INK_SHEEN}"/>')
    return (C.spawn(140, 330, 1.05, -6) + D.aim_arrow(180, 250, 280, 230, 380, 200) + turn
            + paper(160, 180, 110, 80, -12, 2) + seal(180, 210, 18) + D.clock(250, 100, 34, 0.6)
            + K.quill(420, 150, 0.8, -20))


def art_power_of_attorney() -> str:
    swap = (f'<path d="M 140 220 C 190 120 320 120 372 220" fill="none" stroke="{INK_SHEEN}" stroke-width="9"/>'
            f'<path d="M 372 220 l -24 -6 l 16 -18 Z" fill="{INK_SHEEN}"/>'
            f'<path d="M 372 300 C 320 340 190 340 140 300" fill="none" stroke="{INK_SHEEN}" stroke-width="9"/>'
            f'<path d="M 140 300 l 22 -10 l -2 22 Z" fill="{INK_SHEEN}"/>')
    sigs = (f'<path d="M 214 150 q 10 -14 20 0 q 10 14 20 0" fill="none" stroke="{INK_BLUE}" stroke-width="4"/>'
            f'<path d="M 262 168 q 8 -12 16 0 q 8 12 16 0" fill="none" stroke="{INK_BLUE}" stroke-width="4"/>')
    return (C.hero(G.notary_of_the_deep, {}, 110, 335, 1.0) + C.hero(G.stoker, {"arm": 0}, 402, 335, 0.95)
            + swap + paper(256, 150, 130, 90, 4, 2) + sigs + seal(300, 180, 14)
            + K.halo(110, 240, 60, WARD, 0.2) + K.halo(402, 240, 60, WARD, 0.2))


CARDS = {
    "futures_contract": (art_futures_contract, 0.03), "margin_call": (art_margin_call, 0.0), "write_off": (art_write_off, 0.04),
    "call_the_coin": (art_call_the_coin, 0.03), "claim_denied": (art_claim_denied, 0.03), "collateral": (art_collateral, 0.0),
    "payout": (art_payout, 0.03),
    "borrowed_breath": (art_borrowed_breath, 0.0), "hold_your_breath": (art_hold_your_breath, 0.0), "brackish_bite": (art_brackish_bite, 0.03),
    "ink_cloud": (art_ink_cloud, 0.0), "cough_up_brine": (art_cough_up_brine, 0.0), "remember_her": (art_remember_her, 0.0),
    "hands_from_below": (art_hands_from_below, 0.03),
    "postdated_clause": (art_postdated_clause, 0.0), "power_of_attorney": (art_power_of_attorney, 0.0),
}

CLASS_OF = {card: cls for cls, cards in (
    ("underwriter", ("futures_contract", "margin_call", "write_off", "call_the_coin", "claim_denied", "collateral", "payout")),
    ("the_half_drowned", ("borrowed_breath", "hold_your_breath", "brackish_bite", "ink_cloud", "cough_up_brine", "remember_her", "hands_from_below")),
    ("notary_of_the_deep", ("postdated_clause", "power_of_attorney")),
) for card in cards}


def card_art_svg(card: str, seed: int) -> str:
    """The card in gen_cards' scene wrapper (same defs, filters, backdrop and vignette)."""
    saved = dict(C.CARDS)
    C.CARDS[card] = CARDS[card]
    try:
        return C.card_art_svg(card, seed)
    finally:
        C.CARDS.clear()
        C.CARDS.update(saved)


def jobs(only: set[str] | None = None) -> list[dict]:
    TMP.mkdir(parents=True, exist_ok=True)
    out = []
    for k, card in enumerate(CARDS):
        if only and card not in only:
            continue
        src = TMP / f"{card}.svg"
        src.write_text(card_art_svg(card, 600 + k))
        out.append({"in": str(src), "out": str(ROOT / (C.ART % card)), "w": AW, "h": AH})
    return out


def sheet_job() -> dict:
    """Every card of the batch in its class frame, 6 columns, on the table colour, at 2x (frame pixels).
    Render the art first: the sheet embeds the PNGs."""
    cols, fw, fh, pad = 6, C.FW, C.FH, 16
    rows = math.ceil(len(CARDS) / cols)
    W, H = cols * (fw + pad) + pad, rows * (fh + pad) + pad
    ax, ay, aw, ah = C.FRAME_SLOTS["art"]
    body = [f'<rect width="{W}" height="{H}" fill="#1A1410"/>']
    for k, card in enumerate(CARDS):
        x, y = pad + (k % cols) * (fw + pad), pad + (k // cols) * (fh + pad)
        # Data URIs: an SVG drawn through <img> may not load other files.
        art = base64.b64encode((ROOT / (C.ART % card)).read_bytes()).decode()
        frame = base64.b64encode((ROOT / (C.FRAMES % CLASS_OF[card])).read_bytes()).decode()
        body.append(f'<image href="data:image/png;base64,{art}" x="{x + ax}" y="{y + ay}" width="{aw}" height="{ah}" preserveAspectRatio="xMidYMid slice"/>')
        body.append(f'<image href="data:image/svg+xml;base64,{frame}" x="{x}" y="{y}" width="{fw}" height="{fh}"/>')
    src = TMP / "sheet.svg"
    src.write_text(f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">{"".join(body)}</svg>')
    return {"in": str(src), "out": str(ROOT / SHEET), "w": W, "h": H}


if __name__ == "__main__":
    only = None
    for a in sys.argv[1:]:
        if a.startswith("--only"):
            only = set(sys.argv[sys.argv.index(a) + 1].split(",")) if a == "--only" else set(a.split("=", 1)[1].split(","))
    j = jobs(only)
    if "--sheet" in sys.argv:
        j = [sheet_job()]
    (TMP / "jobs.json").write_text(json.dumps(j))
    print(f"{len(j)} jobs written to {TMP / 'jobs.json'}")
