"""Card art for the Bellringer, Affineur and Scrap Shepherd deck cards added with their ten-card decks.

Run: python3 tools/art/gen_cards_e.py && node tools/art/render_batch.js /tmp/bb_cards_e/jobs.json
     python3 tools/art/gen_cards_e.py --only plain_hunt,grater   (redo just those cards)
     python3 tools/art/gen_cards_e.py --sheet                    (contact sheet jobs; render the art first)

- Card art: res://assets/ui/hud/cards/art/<card id>.png, 512 x 360, the same look as
  gen_cards_classes.py, whose draw helpers and scene wrapper this reuses unchanged.
- Each picture shows what the card does with the class's own prop or summon, in big
  shapes that read at HUD size (128 x 90 at 1x) and in greyscale. No text.
- Contact sheet: docs/art/mockups/card_art_deck_e.png (these cards in their class frames).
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

TMP = Path("/tmp/bb_cards_e")
AW, AH = C.AW, C.AH
SHEET = "docs/art/mockups/card_art_deck_e.png"

GAS, BELL, MILK, RUST, CHEESE, CURD, WARD, EMBER = K.GAS, K.BELL, K.MILK, K.RUST, K.CHEESE, K.CURD, K.WARD, K.EMBER
BRINE, BRINE_LIGHT, SALT, PARCH = K.BRINE, K.BRINE_LIGHT, K.SALT, K.PARCH
STEAM = "#E6E9EC"
halo, ring, spark, summon, hexo = K.halo, K.ring, K.spark, K.summon, K.hexo


def note(x: float, y: float, s: float, col: str = BELL) -> str:
    """A falling bronze note: a small bell with a motion trail."""
    P = G.Paint()
    trail = f'<path d="M {f(x)} {f(y - 70 * s)} L {f(x)} {f(y - 20 * s)}" stroke="{col}" stroke-width="{f(6 * s)}" opacity="0.4" stroke-linecap="round"/>'
    return trail + K.bell_shape(x, y, 0.45 * s, P, col) + K.P_defs(P)


# ------------------------------------------------------------------ Bellringer

def art_wake_up_chime() -> str:
    P = G.Paint()
    alarm = (K.bell_shape(330, 140, 0.7, P, BRASS_LIGHT, -18) + K.bell_shape(394, 140, 0.7, P, BRASS_LIGHT, 18)
             + f'<path d="M 362 96 L 362 70" stroke="{BRASS}" stroke-width="8"/>')
    ticks = "".join(f'<path d="M {f(362 + 80 * math.cos(a))} {f(150 + 60 * math.sin(a))} l {f(14 * math.cos(a))} {f(10 * math.sin(a))}" '
                    f'stroke="{GAS}" stroke-width="6" stroke-linecap="round"/>' for a in (3.4, 4.0, 4.7, 5.4, 6.0))
    return (halo(362, 140, 90, GAS, 0.3) + C.hero(G.stoker, {"arm": 20, "lean": -4}, 230, 335, 1.1) + alarm + ticks + K.P_defs(P)
            + D.clock(110, 110, 34, 0.75, BRASS) + spark(362, 150, 22))


def art_cracked_bell() -> str:
    P = G.Paint()
    crack = f'<path d="M 268 120 L 256 160 L 272 190 L 258 230" fill="none" stroke="{EMBER}" stroke-width="7"/>'
    peal = "".join(ring(256, 250, r, r * 0.45, MILK, 10 - 2 * k, 0.55 - 0.12 * k) for k, r in enumerate((120, 180, 240)))
    return (peal + C.hero(G.bellringer, {"arm": -80, "reach": 1.0, "lean": 4}, 256, 345, 1.05) + K.bell_shape(256, 170, 1.0, P, BELL, 10)
            + crack + K.P_defs(P) + C.spawn(70, 330, 0.8, -18) + C.spawn(442, 330, 0.8, 18) + halo(256, 180, 60, EMBER, 0.35))


def art_clapper_swing() -> str:
    P = G.Paint()
    strap = '<path d="M 150 140 Q 230 110 300 170" fill="none" stroke="#6A4A2A" stroke-width="10" stroke-linecap="round"/>'
    clapper = G.shape(P, "M 290 160 Q 340 150 360 200 Q 350 240 312 236 Q 284 214 290 160 Z", "#3C3F46", 4)
    swish = "".join(f'<path d="M {f(120 + k * 18)} {f(240 - k * 30)} A 170 170 0 0 1 {f(320 + k * 10)} {f(110 + k * 6)}" fill="none" stroke="{BONE}" stroke-width="5" opacity="{0.5 - 0.15 * k}"/>' for k in range(3))
    return (swish + C.hero(G.bellringer, {"arm": 70, "reach": 1.0, "lean": 10}, 120, 335, 1.05) + strap + clapper + K.P_defs(P)
            + halo(410, 240, 70, GAS, 0.45) + C.spawn(420, 325, 0.95, 30) + spark(370, 220, 34) + C.streaks(440, 250, 500, 250, 3, BONE, 4))


def art_plain_hunt() -> str:
    out = ""
    for k, (x, s) in enumerate(((110, 0.7), (256, 0.85), (402, 1.05))):
        out += C.spawn(x, 330, s, (-1) ** k * 10) + note(x, 210 - 10 * k, 0.8 + 0.4 * k)
    return halo(402, 240, 70, GAS, 0.45) + out + "".join(hexo(x, 334, 50, BELL, 3, 0.5) for x in (110, 256, 402))


def art_passing_bell() -> str:
    P = G.Paint()
    shadow = f'<path d="M 190 80 Q 256 20 322 80 L 350 190 L 162 190 Z" fill="#0C0E14" opacity="0.75"/>'
    knells = "".join(K.bell_shape(x, 260, 0.26, P, "#C9B07A") for x in (226, 286))
    return (halo(256, 140, 140, "#2A2E3A", 0.5) + shadow + C.spawn(256, 330, 1.15, 4) + knells + K.P_defs(P)
            + "".join(ring(256, 190, r, r * 0.3, BONE, 4, 0.3 - 0.08 * k) for k, r in enumerate((120, 170, 220))))


def art_count_the_changes() -> str:
    nums = ""
    for k, (x, frac) in enumerate(((110, 0.8), (256, 0.5), (402, 0.25))):
        nums += D.clock(x, 120, 34, frac, BRASS) + f'<path d="M {x - 18} 182 L {x + 18} 182" stroke="{GAS}" stroke-width="6" stroke-linecap="round"/>'
    heroes = (C.hero(G.bellringer, {"arm": -60, "lean": -2}, 256, 340, 1.0) + C.hero(G.stoker, {}, 110, 340, 0.85)
              + C.hero(G.kitchen_witch, {}, 402, 340, 0.85))
    return halo(256, 260, 220, GAS, 0.15) + heroes + nums + ring(256, 330, 220, 40, GAS, 6, 0.4)


def art_alarm_peal() -> str:
    P = G.Paint()
    tele = "".join(hexo(x, 330, 54, "#D8473A", 5, 0.75, "#D8473A33") for x in (150, 362))
    flashes = "".join(K.bell_shape(x, 160, 0.5, P, "#E0574A") + halo(x, 230, 70, WARD, 0.45) for x in (150, 362))
    return (tele + C.hero(G.stoker, {"lean": -6}, 150, 340, 0.95) + C.hero(G.affineur, {"lean": 6}, 362, 340, 0.95)
            + flashes + K.P_defs(P) + "".join(C.streaks(230 + k * 12, 60, 290 - k * 12, 60, 1, "#E0574A", 5) for k in range(3)))


# ------------------------------------------------------------------ Affineur

def art_rind_wrap() -> str:
    wraps = "".join(f'<path d="M {f(196 - k * 4)} {f(170 + k * 34)} Q 256 {f(150 + k * 34)} {f(316 + k * 4)} {f(180 + k * 34)}" fill="none" stroke="{PARCH}" stroke-width="16" opacity="0.85" stroke-linecap="round"/>' for k in range(4))
    wax = '<circle cx="300" cy="214" r="18" fill="#B23A2E"/><circle cx="296" cy="210" r="7" fill="#E07060"/>'
    return (halo(256, 220, 150, CHEESE, 0.25) + C.hero(G.stoker, {"arm": 0}, 256, 335, 1.1) + wraps + wax
            + C.hero(G.affineur, {"arm": 40, "reach": 0.8}, 90, 335, 0.95))


def art_washed_rind_parcel() -> str:
    P = G.Paint()
    parcel = (G.shape(P, "M 216 150 L 300 140 L 310 214 L 222 222 Z", "#D9822B", 4)
              + '<path d="M 262 144 L 266 218 M 218 184 L 306 176" stroke="#E9DDB8" stroke-width="5"/>')
    stink = "".join(f'<path d="M {x} {y} q -14 -20 0 -40 q 14 -20 0 -40" fill="none" stroke="#9AA84A" stroke-width="6" opacity="0.7"/>' for x, y in ((220, 130), (262, 120), (304, 128)))
    return (C.spawn(260, 330, 1.25, 6) + K.P_defs(P) + parcel + stink + D.clock(400, 90, 30, 0.6)
            + "".join(D.blob(x, 300, 14, 9, CURD, s) for x, s in ((120, 1), (400, 2))))


def art_cheese_iron() -> str:
    P = G.Paint()
    iron = (G.shape(P, "M 140 214 L 380 200 L 382 212 L 142 228 Z", "#B8C0C8", 3)
            + G.shape(P, "M 128 190 L 140 190 L 140 252 L 128 252 Z", "#6A4A2A", 3)
            + G.shape(P, "M 370 198 L 400 196 L 402 214 L 372 216 Z", CHEESE, 2))
    return (C.hero(G.affineur, {"arm": 90, "reach": 1.0, "lean": 12}, 90, 335, 1.05) + K.P_defs(P) + iron
            + C.spawn(440, 325, 1.0, 22) + K.salt(430, 240, 12, 40, 3) + spark(410, 210, 26))


def art_turn_the_wheels() -> str:
    arrows = "".join(f'<path d="M {x - 70} {y - 80} A 60 40 0 0 1 {x + 50} {y - 86}" fill="none" stroke="{BONE}" stroke-width="7" opacity="0.6"/>'
                     f'<path d="M {x + 50} {y - 86} l -16 -12 l 2 22 Z" fill="{BONE}" opacity="0.7"/>' for x, y in ((150, 320), (350, 320)))
    return (arrows + summon(G.cheese_wheel, 150, 326, 1.5, {"step": 1.0, "wig": 1.0}) + summon(G.cheese_wheel, 350, 326, 1.5, {"step": 1.0, "wig": 2.0})
            + C.streaks(40, 300, 90, 300, 3, CURD, 4) + C.streaks(240, 300, 290, 300, 3, CURD, 4) + C.spawn(470, 325, 0.8, 26))


def art_brine_wash() -> str:
    P = G.Paint()
    bucket = (G.shape(P, "M 120 90 L 200 70 L 212 140 L 140 160 Z", "#7A5A3A", 4)
              + '<path d="M 120 90 Q 160 40 200 70" fill="none" stroke="#3C3F46" stroke-width="5"/>')
    splash = (f'<path d="M 200 110 Q 280 110 300 200 Q 310 250 280 300" fill="none" stroke="{BRINE_LIGHT}" stroke-width="22" opacity="0.7" stroke-linecap="round"/>'
              + "".join(f'<circle cx="{x}" cy="{y}" r="7" fill="{BRINE_LIGHT}"/>' for x, y in ((320, 170), (340, 230), (250, 240))))
    return (summon(G.cheese_wheel, 290, 330, 1.5) + K.P_defs(P) + bucket + splash + K.salt(300, 290, 14, 60, 5)
            + C.spawn(450, 325, 0.85, 20) + K.salt(450, 250, 8, 30, 6))


def art_pungent_rind() -> str:
    haze = "".join(f'<path d="M {f(256 + r * math.cos(a))} {f(220 + r * 0.6 * math.sin(a))} q 20 -30 40 0 q 20 30 40 0" fill="none" stroke="#B5B04A" stroke-width="8" opacity="0.55"/>'
                   for r, a in ((120, 0.3), (130, 2.6), (110, 4.0), (150, 5.3)))
    return (halo(256, 220, 170, "#9AA84A", 0.35) + haze + C.hero(G.affineur, {"arm": 0, "lean": 0}, 256, 335, 1.1)
            + C.spawn(70, 330, 0.85, 20) + C.spawn(442, 330, 0.85, -20)
            + "".join(C.streaks(x0, 220, x1, 230, 2, BONE, 3) for x0, x1 in ((110, 170), (402, 342))))


def art_grater() -> str:
    P = G.Paint()
    grater = (G.shape(P, "M 200 70 L 300 70 L 320 250 L 180 250 Z", "#A8B0B8", 4)
              + "".join(f'<path d="M {f(212 + c * 22)} {f(100 + r * 34)} l 10 0" stroke="#3C3F46" stroke-width="5" stroke-linecap="round"/>' for r in range(4) for c in range(4)))
    shards = "".join(f'<path d="M {f(256 + d * math.cos(a))} {f(270 + 0.6 * d * math.sin(a))} l 10 -6 l 4 10 Z" fill="{CHEESE}"/>'
                     for d in (90, 140, 190) for a in (0.2, 2.9, 3.5, 6.0, 1.0, 2.2))
    return (summon(G.cheese_wheel, 256, 330, 1.6) + K.P_defs(P) + grater + shards + C.spawn(70, 330, 0.85, -26) + C.spawn(442, 330, 0.85, 26))


# ------------------------------------------------------------------ Scrap Shepherd

def art_lamb_in_a_crate() -> str:
    P = G.Paint()
    crate = (G.shape(P, "M 170 170 L 340 170 L 340 320 L 170 320 Z", "#9A7448", 4)
             + "".join(f'<path d="M 170 {y} L 340 {y}" stroke="#5A4028" stroke-width="6"/>' for y in (210, 250, 290))
             + G.shape(P, "M 170 170 L 210 100 L 380 110 L 340 170 Z", "#B48A58", 4))
    return (K.P_defs(P) + crate + summon(G.tin_lamb, 280, 160, 1.0, {"wig": 2.0}) + spark(300, 110, 30)
            + D.clock(420, 100, 30, 0.33) + C.spawn(450, 330, 0.8, 20))


def art_overwound() -> str:
    P = G.Paint()
    key = (G.shape(P, "M 200 216 L 236 216 L 236 228 L 200 228 Z", BRASS, 3)
           + G.shape(P, "M 170 190 Q 150 222 170 254 Q 196 236 200 222 Q 196 208 170 190 Z", BRASS_LIGHT, 3))
    spins = "".join(ring(185, 222, r, r, EMBER, 5, 0.6 - 0.15 * k) for k, r in enumerate((44, 60, 76)))
    springs = "".join(f'<path d="M {f(300 + 120 * math.cos(a))} {f(250 + 80 * math.sin(a))} q 8 -8 0 -16 q -8 -8 0 -16" fill="none" stroke="#B8C0C8" stroke-width="4"/>' for a in (0.0, 1.0, 2.4, 3.6, 5.0))
    return (halo(300, 260, 130, EMBER, 0.35) + summon(G.tin_lamb, 300, 320, 2.2) + K.P_defs(P) + key + spins + springs
            + '<circle cx="336" cy="236" r="8" fill="#FF4030"/>')


def art_shear() -> str:
    P = G.Paint()
    shears = (G.shape(P, "M 200 120 L 330 200 L 320 214 Z", "#8A6A50", 3) + G.shape(P, "M 200 260 L 330 200 L 318 188 Z", "#8A6A50", 3)
              + '<circle cx="190" cy="120" r="16" fill="none" stroke="#5A4028" stroke-width="8"/><circle cx="190" cy="262" r="16" fill="none" stroke="#5A4028" stroke-width="8"/>')
    lambs = summon(G.tin_lamb, 300, 340, 1.0, {"reach": 0.8}) + summon(G.tin_lamb, 470, 330, 1.0, {"reach": 0.8}, flip=True)
    return (C.spawn(390, 325, 1.1, 4) + lambs + K.P_defs(P) + shears + spark(340, 200, 30)
            + "".join(f'<rect x="{f(380 + k * 14)}" y="{f(240 - k * 10)}" width="8" height="6" fill="{RUST}"/>' for k in range(4)))


def art_bellwether() -> str:
    P = G.Paint()
    lead = summon(G.tin_lamb, 300, 320, 1.6) + K.bell_shape(330, 250, 0.35, P, BRASS) + C.puff(370, 236, 16, STEAM, 0.7)
    flock = "".join(summon(G.tin_lamb, x, y, 0.95, {"step": 1.0, "wig": x}) for x, y in ((120, 330), (170, 300), (90, 290)))
    trail = "".join(f'<path d="M {x} {y} L {x + 50} {y}" stroke="{BONE}" stroke-width="4" opacity="0.5" stroke-dasharray="8 8"/>' for x, y in ((140, 280), (190, 260)))
    return (flock + trail + lead + K.P_defs(P) + C.spawn(450, 325, 0.9, 20) + C.puff(430, 250, 22, STEAM, 0.5))


def art_spare_parts() -> str:
    P = G.Paint()
    spanner = G.shape(P, "M 220 80 L 300 150 L 290 160 L 210 90 Z", "#B8C0C8", 3)
    bolts = "".join(f'<circle cx="{x}" cy="{y}" r="9" fill="#8A929A" stroke="#3C3F46" stroke-width="3"/>' for x, y in ((160, 130), (360, 110), (400, 170)))
    oil = '<path d="M 320 150 q -10 20 0 26 q 10 -6 0 -26 Z" fill="#2A2418"/>'
    return (summon(G.tin_lamb, 170, 330, 1.2) + summon(G.tin_lamb, 360, 330, 1.2, flip=True) + K.P_defs(P) + spanner + bolts + oil
            + halo(170, 270, 60, "#9FD89A", 0.35) + halo(360, 270, 60, "#9FD89A", 0.35) + D.clock(256, 230, 26, 0.85))


def art_fold_the_flock() -> str:
    lambs = "".join(summon(G.tin_lamb, 256 + 120 * math.cos(a), 330 + 26 * math.sin(a), 0.95, {"step": 1.0, "wig": a}, flip=math.cos(a) > 0)
                    for a in (0.0, 1.0, 2.1, 3.14))
    paths = "".join(f'<path d="M {f(256 + 230 * math.cos(a))} {f(330 + 40 * math.sin(a))} L {f(256 + 140 * math.cos(a))} {f(330 + 28 * math.sin(a))}" stroke="{BONE}" stroke-width="5" opacity="0.5" stroke-dasharray="10 8"/>'
                    for a in (0.0, 3.14))
    return paths + C.hero(G.scrap_shepherd, {"arm": -20, "lean": 0}, 256, 320, 1.0) + lambs + ring(256, 330, 150, 34, WARD, 6, 0.4)


def art_steam_bleat() -> str:
    jets = "".join(f'<path d="M {x} 250 q -20 -60 0 -120 q 20 -50 0 -100" fill="none" stroke="{STEAM}" stroke-width="14" opacity="0.6" stroke-linecap="round"/>'
                   for x in (130, 256, 382))
    return (jets + "".join(C.puff(x, 120, 30, STEAM, 0.5) for x in (130, 256, 382))
            + summon(G.tin_lamb, 130, 330, 1.15) + summon(G.tin_lamb, 382, 330, 1.15, flip=True) + C.spawn(256, 330, 1.0, 0)
            + spark(256, 260, 24))


CARDS = {
    "wake_up_chime": (art_wake_up_chime, 0.03), "cracked_bell": (art_cracked_bell, 0.04), "clapper_swing": (art_clapper_swing, 0.03),
    "plain_hunt": (art_plain_hunt, 0.0), "passing_bell": (art_passing_bell, 0.0), "count_the_changes": (art_count_the_changes, 0.03),
    "alarm_peal": (art_alarm_peal, 0.0),
    "rind_wrap": (art_rind_wrap, 0.03), "washed_rind_parcel": (art_washed_rind_parcel, 0.0), "cheese_iron": (art_cheese_iron, 0.03),
    "turn_the_wheels": (art_turn_the_wheels, 0.0), "brine_wash": (art_brine_wash, 0.0), "pungent_rind": (art_pungent_rind, 0.03),
    "grater": (art_grater, 0.0),
    "lamb_in_a_crate": (art_lamb_in_a_crate, 0.0), "overwound": (art_overwound, 0.04), "shear": (art_shear, 0.0),
    "bellwether": (art_bellwether, 0.0), "spare_parts": (art_spare_parts, 0.03), "fold_the_flock": (art_fold_the_flock, 0.0),
    "steam_bleat": (art_steam_bleat, 0.0),
}

CLASS_OF = {c: "bellringer" for c in list(CARDS)[:7]} | {c: "affineur" for c in list(CARDS)[7:14]} | {c: "scrap_shepherd" for c in list(CARDS)[14:]}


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
        src.write_text(card_art_svg(card, 400 + k))
        out.append({"in": str(src), "out": str(ROOT / (C.ART % card)), "w": AW, "h": AH})
    return out


def sheet_job() -> dict:
    """These cards in their class frames, 7 columns, one class per row, at 2x (frame pixels)."""
    cols, fw, fh, pad = 7, C.FW, C.FH, 16
    rows = math.ceil(len(CARDS) / cols)
    W, H = cols * (fw + pad) + pad, rows * (fh + pad) + pad
    ax, ay, aw, ah = C.FRAME_SLOTS["art"]
    body = [f'<rect width="{W}" height="{H}" fill="#1A1410"/>']
    for k, card in enumerate(CARDS):
        x, y = pad + (k % cols) * (fw + pad), pad + (k // cols) * (fh + pad)
        art = base64.b64encode((ROOT / (C.ART % card)).read_bytes()).decode()
        frame = base64.b64encode((ROOT / (C.FRAMES % CLASS_OF[card])).read_bytes()).decode()
        body.append(f'<image href="data:image/png;base64,{art}" x="{x + ax}" y="{y + ay}" width="{aw}" height="{ah}" preserveAspectRatio="xMidYMid slice"/>')
        body.append(f'<image href="data:image/svg+xml;base64,{frame}" x="{x}" y="{y}" width="{fw}" height="{fh}"/>')
    src = TMP / "sheet.svg"
    src.write_text(f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">{"".join(body)}</svg>')
    return {"in": str(src), "out": str(ROOT / SHEET), "w": W, "h": H}


if __name__ == "__main__":
    only = None
    if "--only" in sys.argv:
        only = set(sys.argv[sys.argv.index("--only") + 1].split(","))
    j = jobs(only)
    if "--sheet" in sys.argv:
        j = [sheet_job()]
    (TMP / "jobs.json").write_text(json.dumps(j))
    print(f"{len(j)} jobs written to {TMP / 'jobs.json'}")
