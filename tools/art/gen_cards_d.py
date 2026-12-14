"""Card art for the Lamplighter and Lockkeeper deck cards that the other generators do not paint.

Run: python3 tools/art/gen_cards_d.py && node tools/art/render_batch.js /tmp/bb_cards_d/jobs.json
     python3 tools/art/gen_cards_d.py --only long_wick,tow_rope   (redo just those cards)
     python3 tools/art/gen_cards_d.py --sheet                     (then the contact sheet job, after the art is rendered)

- Card art: res://assets/ui/hud/cards/art/<card id>.png, 512 x 360, for the 14
  deck cards on docs/classes/lamplighter.md and docs/classes/lockkeeper.md that
  gen_cards_classes.py does not paint. Same look as gen_cards_classes.py, whose
  draw helpers it imports (halo, ring, hexo, flame, spark, water, salt, symdie):
  the fight sprites' draw functions in held poses, symbol dice (no pips), the
  same paint filter, Lamp rim, canal-night backdrop and vignette
  (gen_cards.card_art_svg).
- Each picture shows what the card does, with the Lamplighter or the Lockkeeper
  and her lamps, gates and canal, in big shapes that read at HUD size
  (128 x 90 at 1x) and in greyscale. No text.
- Contact sheet: docs/art/mockups/card_art_d.png (the 14 cards in their class
  frames), written with --sheet.
"""
from __future__ import annotations

import base64
import json
import math
import sys
from pathlib import Path

import gen_cards as C
import gen_cards_decks as D
import gen_sprites as G
from gen_cards_classes import (BRINE, BRINE_LIGHT, EMBER, GAS, RUST, SALT, WARD, P_defs, flame, halo, hexo, ring, salt,
                               spark, summon, symdie, water)
from svgkit import BONE, BRASS, ROOT, f

TMP = Path("/tmp/bb_cards_d")
AW, AH = C.AW, C.AH
SHEET = "docs/art/mockups/card_art_d.png"

STEAM = C.STEAM
CHAIN = "#3A3A40"
WOOD = "#6E4A2A"
GLASS = "#CFE6EE"


def lamp(x: float, y: float, s: float = 1.0) -> str:
    return summon(G.lamp, x, y, s)


def fuse_line(x0: float, y0: float, x1: float, y1: float, burnt: float) -> str:
    """A wick cord on the cobbles, burnt from the start up to `burnt` (0..1), with a spark at the burn point."""
    bx, by = x0 + (x1 - x0) * burnt, y0 + (y1 - y0) * burnt
    return (f'<path d="M {f(x0)} {f(y0)} L {f(x1)} {f(y1)}" stroke="#D8C28A" stroke-width="5" stroke-dasharray="10 6" stroke-linecap="round"/>'
            f'<path d="M {f(x0)} {f(y0)} L {f(bx)} {f(by)}" stroke="#2A1A10" stroke-width="6" stroke-linecap="round" opacity="0.85"/>'
            + spark(bx, by, 18, "#FFD27A"))


def chain(x0: float, y0: float, x1: float, y1: float, n: int) -> str:
    out = []
    for k in range(n):
        t = (k + 0.5) / n
        x, y = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
        a = math.degrees(math.atan2(y1 - y0, x1 - x0))
        rx = 0.5 * math.hypot(x1 - x0, y1 - y0) / n + 3
        out.append(f'<ellipse cx="{f(x)}" cy="{f(y)}" rx="{f(rx)}" ry="{f(rx * 0.45 if k % 2 else rx * 0.2)}" fill="none" '
                   f'stroke="{CHAIN}" stroke-width="5" transform="rotate({f(a)} {f(x)} {f(y)})"/>')
    return "".join(out)


def rope(pts: list[tuple[float, float]]) -> str:
    d = "M " + " L ".join(f"{f(x)} {f(y)}" for x, y in pts)
    return (f'<path d="{d}" fill="none" stroke="#B89A5E" stroke-width="7" stroke-linecap="round" stroke-linejoin="round"/>'
            f'<path d="{d}" fill="none" stroke="#6E5A30" stroke-width="2" stroke-dasharray="6 6" stroke-linecap="round"/>')


def log(x: float, y: float, s: float, rot: float = 0.0) -> str:
    P = G.Paint()
    body = (G.shape(P, "M -70 -16 L 64 -16 Q 78 0 64 16 L -70 16 Q -80 0 -70 -16 Z", WOOD, 4)
            + G.shape(P, "M 58 -15 Q 74 0 58 15 Q 46 0 58 -15 Z", "#C49A62", 3)
            + '<path d="M -50 -6 L 30 -6 M -36 6 L 44 6" stroke="#4A301A" stroke-width="3" opacity="0.7"/>')
    return P_defs(P) + f'<g transform="translate({f(x)} {f(y)}) rotate({f(rot)}) scale({f(s)})">{body}</g>'


def gate_post(x: float, y: float, s: float = 1.0) -> str:
    P = G.Paint()
    body = (G.shape(P, "M -16 -150 L 16 -150 L 16 0 L -16 0 Z", "#3A3E44", 4)
            + G.shape(P, "M -24 -162 L 24 -162 L 24 -146 L -24 -146 Z", RUST, 3)
            + C.gear(0, -122, 22, 8, BRASS))
    return P_defs(P) + f'<g transform="translate({f(x)} {f(y)}) scale({f(s)})">{body}</g>'


def ward_shell(cx: float, cy: float, rx: float, ry: float, op: float = 0.55) -> str:
    return (f'<ellipse cx="{f(cx)}" cy="{f(cy)}" rx="{f(rx)}" ry="{f(ry)}" fill="{WARD}" opacity="{f(op * 0.35)}" stroke="{WARD}" stroke-width="6"/>'
            f'<path d="M {f(cx - rx * 0.6)} {f(cy - ry * 0.55)} Q {f(cx - rx * 0.2)} {f(cy - ry * 0.95)} {f(cx + rx * 0.3)} {f(cy - ry * 0.8)}" '
            f'stroke="#FFFFFF" stroke-width="5" fill="none" opacity="{f(op)}"/>')


def arrow(x0: float, y0: float, x1: float, y1: float, col: str = BONE, w: float = 6, op: float = 0.8) -> str:
    a = math.atan2(y1 - y0, x1 - x0)
    hx1, hy1 = x1 - 18 * math.cos(a - 0.5), y1 - 18 * math.sin(a - 0.5)
    hx2, hy2 = x1 - 18 * math.cos(a + 0.5), y1 - 18 * math.sin(a + 0.5)
    return (f'<path d="M {f(x0)} {f(y0)} L {f(x1)} {f(y1)}" stroke="{col}" stroke-width="{f(w)}" stroke-linecap="round" opacity="{f(op)}"/>'
            f'<path d="M {f(hx1)} {f(hy1)} L {f(x1)} {f(y1)} L {f(hx2)} {f(hy2)} Z" fill="{col}" opacity="{f(op)}"/>')


# ------------------------------------------------------------------ Lamplighter deck


def art_long_wick() -> str:
    flare = ring(380, 312, 110, 34, GAS, 10, 0.5) + ring(380, 312, 70, 22, EMBER, 8, 0.6)
    return (hexo(380, 316, 80, GAS, 3, 0.45) + flare + halo(380, 200, 110, GAS, 0.25) + lamp(380, 318, 1.15)
            + fuse_line(140, 320, 330, 322, 0.45) + D.clock(250, 80, 28, 0.45)
            + C.hero(G.lamplighter, {"arm": -30, "reach": 0.4, "lean": -2}, 100, 335, 1.05)
            + C.spawn(470, 322, 0.8, 18) + symdie(250, 180, 52, -12, {"force": 2}))


def art_gas_main() -> str:
    pool = "".join(D.blob(170 + k * 60, 312, 40, 11, "#B9C46A", 70 + k, 0.55, 10) for k in range(4))
    shimmer = "".join(f'<path d="M {170 + k * 60} 300 q 8 -24 0 -44" stroke="#DDE59A" stroke-width="4" fill="none" opacity="0.5"/>' for k in range(4))
    return (lamp(90, 320, 1.05) + lamp(430, 320, 1.05) + pool + shimmer
            + C.spawn(300, 318, 0.85, 10) + spark(300, 240, 26, "#FFD27A") + flame(300, 300, 1.6)
            + halo(300, 260, 70, EMBER, 0.3) + symdie(470, 110, 56, 12, {"force": 1}, glow=True))


def art_will_o_the_wick() -> str:
    lane = "".join(hexo(200 + k * 66, 318, 32, GAS, 3, 0.35) for k in range(5))
    trail = "".join(f'<circle cx="{f(180 + k * 34)}" cy="{f(270 + 6 * math.sin(k))}" r="{f(3 + k * 0.6)}" fill="{GAS}" opacity="{f(0.2 + k * 0.08)}"/>'
                    for k in range(7))
    ember = halo(420, 270, 36, GAS, 0.6) + flame(420, 288, 1.1, GAS, "#FFF4C0")
    return (lane + lamp(140, 320, 1.15) + trail + ember + C.spawn(480, 322, 0.75, 22)
            + C.hero(G.lamplighter, {"arm": 30, "reach": 0.2}, 60, 335, 0.9) + D.clock(300, 80, 26, 0.3))


def art_carry_the_flame() -> str:
    arc = '<path d="M 170 230 Q 300 80 420 260" fill="none" stroke="#FFD27A" stroke-width="5" stroke-dasharray="14 10" opacity="0.7"/>'
    old = hexo(170, 318, 46, GAS, 3, 0.35) + C.puff(170, 300, 18, STEAM, 0.4)
    new = hexo(420, 318, 56, GAS, 4, 0.7) + ring(420, 318, 90, 28, GAS, 6, 0.4)
    return (old + new + arc + C.hero(G.lamplighter, {"arm": -120, "reach": 1.0, "lean": 6}, 250, 335, 1.05)
            + lamp(300, 170, 0.95) + halo(300, 120, 60, GAS, 0.3) + C.spawn(480, 322, 0.75, 20))


def art_mantle_glare() -> str:
    rays = "".join(C.streaks(256 + 40 * math.cos(a), 220 + 30 * math.sin(a), 256 + 220 * math.cos(a), 220 + 130 * math.sin(a), 1, GAS, 8)
                   for a in [i * math.pi / 6 for i in range(12)])
    return (rays + halo(256, 220, 160, GAS, 0.35) + hexo(256, 318, 110, GAS, 5, 0.6) + lamp(256, 320, 1.4)
            + halo(256, 160, 50, "#FFFFFF", 0.4)
            + C.spawn(90, 322, 0.85, -14) + halo(90, 280, 40, GAS, 0.5)
            + C.spawn(430, 322, 0.85, 14) + halo(430, 280, 40, GAS, 0.5))


def art_gas_curfew() -> str:
    line = '<path d="M 90 300 L 430 300" stroke="#FFB060" stroke-width="12" stroke-linecap="round" opacity="0.55"/>'
    burn = "".join(flame(160 + k * 55, 304, 0.75) for k in range(6))
    steam = "".join(C.puff(200 + k * 70, 230 - (k % 2) * 16, 20, STEAM, 0.45) for k in range(4))
    return (lamp(80, 320, 1.0) + lamp(440, 320, 1.0) + line + C.spawn(250, 318, 0.85, 4) + burn + steam
            + G_bell(260, 92) + C.streaks(210, 104, 180, 104, 2, BONE, 3) + C.streaks(310, 104, 340, 104, 2, BONE, 3))


def G_bell(x: float, y: float) -> str:
    from gen_cards_classes import bell_shape
    P = G.Paint()
    return P_defs(P) + bell_shape(x, y, 0.75, P)


def art_glass_chimney() -> str:
    P = G.Paint()
    glass = (G.shape(P, "M -70 -210 Q -96 -120 -80 -10 L 80 -10 Q 96 -120 70 -210 Z", GLASS, 4)
             + '<path d="M -50 -190 Q -70 -120 -58 -30" stroke="#FFFFFF" stroke-width="8" fill="none" opacity="0.6"/>')
    chimney = f'<g transform="translate(230 340)" opacity="0.55">{glass}</g>'
    return (lamp(410, 320, 1.15) + halo(410, 220, 90, GAS, 0.3) + halo(300, 230, 140, WARD, 0.25)
            + C.hero(G.lamplighter, {"arm": 20}, 230, 335, 1.05) + P_defs(P) + chimney
            + C.spawn(70, 322, 0.75, -18) + C.streaks(110, 240, 150, 240, 3, BONE, 3) + symdie(470, 100, 52, 10, {"ward": 1}))


# ------------------------------------------------------------------ Lockkeeper deck


def art_floodgate_hook() -> str:
    pull = arrow(430, 250, 300, 250, BONE, 6, 0.6)
    hook = ('<path d="M 410 262 q 26 10 20 34 q -6 18 -26 10" fill="none" stroke="#3A3A40" stroke-width="9" stroke-linecap="round"/>')
    return (gate_post(80, 330, 1.2) + chain(96, 180, 410, 262, 11) + hook + C.spawn(440, 320, 0.9, -20) + pull
            + C.hero(G.lockkeeper, {"arm": -70, "reach": 0.6}, 200, 335, 0.95) + D.clock(300, 80, 28, 0.6))


def art_sluice_timer() -> str:
    surge = ('<path d="M 60 330 Q 160 250 280 250 Q 400 250 520 230 L 520 360 L 60 360 Z" fill="' + BRINE + '" opacity="0.7"/>'
             '<path d="M 70 312 Q 170 256 280 258 Q 400 258 520 238" fill="none" stroke="' + BRINE_LIGHT + '" stroke-width="6" stroke-dasharray="18 12"/>')
    return (surge + gate_post(60, 330, 1.1) + D.clock(256, 110, 54, 0.75, BRASS)
            + C.spawn(360, 300, 0.8, 24) + C.spawn(460, 290, 0.75, 28) + salt(360, 230, 8, 40, 3))


def art_drift_log() -> str:
    return (water(250, 8, BRINE, 0.85) + log(220, 262, 1.2, -2) + C.streaks(60, 262, 120, 262, 3, BRINE_LIGHT, 4)
            + spark(330, 240, 34, "#FFFFFF") + C.spawn(380, 268, 0.85, -26)
            + salt(330, 230, 10, 40, 5) + C.hero(G.lockkeeper, {"arm": 40, "reach": 0.8}, 80, 230, 0.7))


def art_quant_pole() -> str:
    pole = '<path d="M 150 200 L 400 270" stroke="#7A5530" stroke-width="10" stroke-linecap="round"/>'
    cap = f'<circle cx="400" cy="270" r="10" fill="{RUST}" stroke="#2B1A10" stroke-width="3"/>'
    return (hexo(420, 318, 34, RUST, 3, 0.45) + hexo(480, 318, 34, RUST, 3, 0.35)
            + C.hero(G.lockkeeper, {"arm": -100, "lean": -6, "reach": 1.0}, 120, 335, 1.1) + pole + cap
            + C.spawn(430, 320, 0.85, 26) + arrow(440, 220, 510, 220, BONE, 6, 0.6) + spark(400, 270, 22, "#FFB060"))


def art_tow_rope() -> str:
    return (water(300, 7, BRINE, 0.8, 300) + C.hero(G.lockkeeper, {"arm": -40, "lean": -10, "reach": 0.4}, 120, 335, 1.05)
            + rope([(160, 230), (260, 250), (400, 268)])
            + C.hero(G.kitchen_witch, {"arm": 60, "reach": 0.3}, 420, 320, 0.8) + halo(420, 250, 70, WARD, 0.25)
            + arrow(360, 200, 250, 200, BONE, 6, 0.6))


def art_bow_wave() -> str:
    wave = ('<path d="M 40 360 Q 120 170 256 160 Q 392 170 472 360 Z" fill="' + BRINE + '" opacity="0.8"/>'
            '<path d="M 70 300 Q 140 190 256 180 Q 372 190 442 300" fill="none" stroke="' + BRINE_LIGHT + '" stroke-width="8"/>')
    curls = "".join(f'<path d="M {x} {y} q 14 -20 30 -4" stroke="{SALT}" stroke-width="5" fill="none"/>' for x, y in ((110, 250), (370, 240), (200, 190), (300, 186)))
    return (water(310, 8, BRINE, 0.9) + wave + curls + C.hero(G.lockkeeper, {"arm": -100, "reach": 1.0}, 256, 310, 0.9)
            + C.spawn(60, 322, 0.8, -30) + C.spawn(452, 322, 0.8, 30)
            + arrow(120, 330, 30, 330, BONE, 6, 0.7) + arrow(392, 330, 482, 330, BONE, 6, 0.7) + salt(256, 200, 14, 90, 7))


def art_oilskins() -> str:
    P = G.Paint()
    coat = G.shape(P, "M -60 -40 Q -70 40 -54 110 L 54 110 Q 70 40 60 -40 Q 0 -70 -60 -40 Z", "#C9A43A", 4)
    sheen = '<path d="M -40 -20 Q -48 40 -36 96" stroke="#F3E08A" stroke-width="7" fill="none" opacity="0.6"/>'
    drops = "".join(f'<path d="M {x} {y} q -6 10 0 14 q 6 -4 0 -14 Z" fill="{BRINE_LIGHT}" opacity="0.85"/>'
                    for x, y in ((330, 120), (360, 170), (300, 200), (390, 230), (420, 140)))
    return (water(290, 8, BRINE, 0.85) + halo(256, 220, 130, WARD, 0.3) + ward_shell(256, 230, 120, 120, 0.6)
            + C.hero(G.lockkeeper, {"arm": 0}, 256, 330, 1.0) + P_defs(P)
            + f'<g transform="translate(256 190) scale(0.9)" opacity="0.7">{coat}{sheen}</g>' + drops
            + C.spawn(460, 320, 0.7, -10) + arrow(410, 240, 360, 240, "#E5484D", 5, 0.5))


# card id -> (painter, warm wash), in page order.
CARDS = {
    "long_wick": (art_long_wick, 0.05), "gas_main": (art_gas_main, 0.04), "will_o_the_wick": (art_will_o_the_wick, 0.03),
    "carry_the_flame": (art_carry_the_flame, 0.04), "mantle_glare": (art_mantle_glare, 0.06), "gas_curfew": (art_gas_curfew, 0.03),
    "glass_chimney": (art_glass_chimney, 0.02),
    "floodgate_hook": (art_floodgate_hook, 0.0), "sluice_timer": (art_sluice_timer, 0.0), "drift_log": (art_drift_log, 0.0),
    "quant_pole": (art_quant_pole, 0.02), "tow_rope": (art_tow_rope, 0.0), "bow_wave": (art_bow_wave, 0.0),
    "oilskins": (art_oilskins, 0.02),
}

LAMPLIGHTER = ("long_wick", "gas_main", "will_o_the_wick", "carry_the_flame", "mantle_glare", "gas_curfew", "glass_chimney")
# card id -> class frame for the contact sheet.
CLASS_OF = {c: ("lamplighter" if c in LAMPLIGHTER else "lockkeeper") for c in CARDS}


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
        src.write_text(card_art_svg(card, 300 + k))
        out.append({"in": str(src), "out": str(ROOT / (C.ART % card)), "w": AW, "h": AH})
    return out


def sheet_job() -> dict:
    """The 14 cards in their class frames, 7 columns, on a dark table colour, at 2x (frame pixels).
    Render the art first: the sheet embeds the PNGs."""
    cols, fw, fh, pad = 7, C.FW, C.FH, 16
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
