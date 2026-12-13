"""Preview of the Night 1 enemies, Old Gloam's phases and telegraphs, and the game-feel layer
(docs/art/mockups/first_night.png).

Run: python3 tools/art/gen_night1_preview.py && node tools/art/render.js tools/art/mockups/first_night.html docs/art/mockups/first_night.png 1920 1080
Drawn at 1x: hexes 128 px wide (111 px row step), sprites at half their 2x size with the feet on the hex centre.
"""
from __future__ import annotations

from gen_classes_preview import floor, hexc, section, spr, txt
from gen_slice_preview import A, img
from gen_gloam_heart import CLAPPER_PIVOT, CLAPPER_SIZE
from gen_sprites import heart_hinge_canvas
from svgkit import write

T = f"{A}/ui/telegraphs"
G = f"{T}/old_gloam"
BONE, BRASS, LAMP, HOSTILE, WHITE = "#E6E0D2", "#B08D46", "#E8CB86", "#E5484D", "#FAF6E9"


def boss(x: float, y: float, name: str, frame: str = "idle_0", scale: float = 1.0, clapper_deg: float = 0.0) -> str:
    """Old Gloam at 1x with the bell heart's clapper on its hinge, turned clapper_deg (clockwise, like Godot)."""
    w, h = 256 * scale, 296 * scale
    top = y - 190 * scale
    out = img(f"{A}/sprites/enemies/old_gloam/{name}_{frame}.png", x - w / 2, top, w, h)
    phase = {"old_gloam": 1, "old_gloam_phase2": 2, "old_gloam_phase3": 3}[name]
    hx, hy = heart_hinge_canvas(phase)
    px, py = CLAPPER_PIVOT
    cw, ch = CLAPPER_SIZE
    k = scale / 2
    left, ctop = x - w / 2 + (hx - px) * k, top + (hy - py) * k
    out += img(f"{A}/sprites/enemies/old_gloam/clapper.png", left, ctop, cw * k, ch * k,
               f"transform-origin:{px * k:.1f}px {py * k:.1f}px;transform:rotate({clapper_deg:g}deg)")
    return out


def hx(cx: float, cy: float, q: int, r: int) -> tuple[float, float]:
    return cx + 128 * q + 64 * r, cy + 111 * r


def number(x: float, y: float, s: str, size: int, colour: str, label: str) -> str:
    return (f'<div style="position:absolute;left:{x - 60:.0f}px;top:{y:.0f}px;width:120px;text-align:center;font:700 {size}px Atkinson;'
            f'color:{colour};-webkit-text-stroke:{max(2, size // 9)}px #0E1420;paint-order:stroke fill">{s}</div>'
            + txt(x - 70, y + 44, label, 12, "#9A9486", 140))


def pop(x: float, y: float, s: str, size: int, colour: str = BRASS, plate: str = "") -> str:
    return (f'<div style="position:absolute;left:{x - 150:.0f}px;top:{y:.0f}px;width:300px;white-space:nowrap;text-align:center;font:900 {size}px Cinzel;'
            f'color:{colour};-webkit-text-stroke:{max(3, size // 8)}px #0E1420;paint-order:stroke fill;letter-spacing:1px">{s}</div>')


def page() -> str:
    b = []
    # ---- row 1: the two new monsters and Old Gloam's three phases
    b.append(section(40, 70, "Night 1 monsters"))
    for i, (path, name, frames) in enumerate((("enemies/brinebloat", "Brinebloat (6 HP, Proving 2)", ("idle_0", "attack_2", "down_2")),
                                              ("enemies/toll_taker", "Toll-Taker (8 HP, line of 4)", ("idle_0", "attack_2", "move_1")))):
        x0 = 90 + i * 420
        for k, fr in enumerate(frames):
            x = x0 + k * 128
            b.append(floor(x, 300) + spr(x, 300, path, fr))
        b.append(txt(x0 - 60, 350, name, 15, w=380))
        b.append(txt(x0 - 60, 372, "idle, attack, " + frames[2].split("_")[0], 13, "#9A9486", 380))
    b.append(section(900, 70, "Old Gloam, the Sunken Bell (90 HP, one hex)"))
    for k, (name, label) in enumerate((("old_gloam", "1 Muffled"), ("old_gloam_phase2", "2 Cracked (65%)"), ("old_gloam_phase3", "3 Last Peal (30%)"))):
        x = 1010 + k * 300
        for q, r in ((0, 0), (-1, 0), (1, 0), (0, -1), (1, -1)):
            px, py = hx(x, 310, q, r)
            b.append(floor(px, py, canal=(q, r) == (0, 0)))
        b.append(hexc(x, 310, "boss_footprint", "ui/telegraphs/old_gloam"))
        b.append(boss(x, 310, name, "idle_0", clapper_deg=(-20, 0, 28)[k]))
        b.append(img(f"{A}/ui/hud/boss_phase_icon_{k + 1}.svg", x - 120, 112, 40, 40))
        b.append(txt(x - 140, 372, label, 15, w=280))
    # boss bar with phase notches
    b.append('<div style="position:absolute;left:1010px;top:410px;width:840px;height:18px;background:#1A1620;border:2px solid #0E1420;border-radius:4px"></div>')
    b.append('<div style="position:absolute;left:1012px;top:412px;width:560px;height:14px;background:#B0302F;border-radius:3px"></div>')
    for frac, icon in ((0.65, 2), (0.30, 3)):
        nx = 1010 + 840 * frac
        b.append(img(f"{A}/ui/hud/boss_hp_notch.svg", nx - 8, 396, 16, 48) + img(f"{A}/ui/hud/boss_phase_icon_{icon}.svg", nx - 16, 444, 32, 32))

    # ---- row 2: Old Gloam's telegraphs and the checklist extras
    b.append(section(40, 470, "Old Gloam's attacks"))
    cx, cy = 210, 700   # Toll Ring
    for q, r in ((0, 0), (1, 0), (1, -1), (0, -1), (-1, 0), (-1, 1), (0, 1)):
        px, py = hx(cx, cy, q, r)
        b.append(floor(px, py))
    b.append(img(f"{G}/toll_ring_fill.svg", cx - 196, cy - 189, 392, 378) + img(f"{G}/toll_ring_outline.svg", cx - 196, cy - 189, 392, 378))
    b.append(spr(cx, cy, "heroes/stoker", "idle_0", 0.9))
    b.append(txt(cx - 150, cy + 168, "Toll Ring: marked ring of 6, safe centre", 14, w=300))
    sx, sy = 560, 700   # Clapper Swing: line of 3, push 2
    for k in range(4):
        b.append(floor(sx + k * 128, sy, canal=k == 0))
    b.append(img(f"{G}/clapper_swing_fill.svg", sx - 68, sy - 78, 520, 156) + img(f"{G}/clapper_swing_outline.svg", sx - 68, sy - 78, 520, 156))
    b.append(boss(sx, sy, "old_gloam", "attack_1", 0.8))
    b.append(img(f"{T}/order_badge.svg", sx + 108, sy - 150, 40, 40) + img(f"{T}/warning_ring_fill.svg", sx + 108, sy - 150, 40, 40)
             + txt(sx + 98, sy - 142, "1", 18, w=60))
    b.append(txt(sx - 20, sy + 168, "Clapper Swing: line of 3, push 2", 14, w=420))
    ux = 1180   # Undertoll: Dread flower + Snap ring
    for q, r in ((0, 0), (1, 0), (1, -1), (0, -1), (-1, 0), (-1, 1), (0, 1)):
        px, py = hx(ux, cy, q, r)
        b.append(floor(px, py))
    b.append(img(f"{T}/dread/dread_marked_flower7_outline.svg", ux - 196, cy - 189, 392, 378))
    b.append(img(f"{T}/dread/dread_badge.svg", ux - 20, cy - 20, 40, 40) + img(f"{T}/warning_ring_slow_outer.svg", ux - 25, cy - 25, 50, 50))
    b.append(txt(ux - 150, cy + 168, "Undertoll: Slow Dread flower (outer ring)", 14, w=300))
    b.append(section(1380, 470, "Readability extras"))
    for k, (src, label, w) in enumerate(((f"{T}/warning_ring_snap.svg", "Snap ring", 48), (f"{T}/warning_ring_slow_outer.svg", "Slow outer ring", 48),
                                         (f"{T}/order_link.svg", "Chained order", 32), (f"{T}/turnabout_hint.svg", "Will hit a monster", 48),
                                         (f"{A}/ui/icons/offscreen_arrow.svg", "Off-screen intent", 48))):
        x, y = 1420 + (k % 3) * 160, 540 + (k // 3) * 120
        b.append(img(src, x + 40 - w / 2, y, w, w) + txt(x - 30, y + 60, label, 13, w=140))
    b.append(floor(1780, 745) + hexc(1780, 745, "ally_danger_hex_fill", "ui/telegraphs") + hexc(1780, 745, "ally_danger_hex_outline", "ui/telegraphs")
             + spr(1780, 745, "heroes/kitchen_witch", "idle_0", 0.9) + txt(1680, 815, "Ally in your area", 13, w=200))

    # ---- row 3: game feel
    b.append(section(40, 900, "Damage numbers"))
    for k, (s, size, colour, label) in enumerate((("3", 28, BONE, "plain"), ("4", 28, "#7FC8E6", "element"), ("7", 36, BRASS, "boosted"),
                                                  ("+3", 26, WHITE, "heal"), ("2", 22, "#8F897C", "absorbed"), ("5", 34, HOSTILE, "hurt you"),
                                                  ("2", 24, HOSTILE, "hurt ally"))):
        b.append(number(80 + k * 95, 960 - size / 2 + 14, s, size, colour, label))
    b.append(section(740, 900, "Pops"))
    for s, size, colour, x, y in (("×2", 40, BRASS, 790, 950), ("×3", 52, LAMP, 900, 950), ("COMBO", 48, BRASS, 1080, 950),
                                  ("DUET", 30, BRASS, 790, 1015), ("JACKPOT", 56, LAMP, 990, 1015), ("TIDE TURNED", 44, BONE, 1300, 1015)):
        b.append(pop(x, y - size / 2, s, size, colour))
    b.append(pop(1570, 920, "½", 48, BRASS) + txt(1490, 985, "Answer stamp", 13, w=160))
    b.append(section(1660, 900, "Shake tiers"))
    for k, (amp, ms) in enumerate(((2, 80), (5, 150), (8, 250))):
        b.append(txt(1660, 945 + k * 30, f"Tier {k + 1}: {amp} px, {ms} ms", 15, w=240, align="left"))

    css = (f"@font-face {{ font-family: Atkinson; src: url({A}/fonts/atkinson_hyperlegible/AtkinsonHyperlegible-Bold.ttf); font-weight: 700; }}"
           f"@font-face {{ font-family: Cinzel; src: url({A}/fonts/cinzel/Cinzel-Variable.ttf); font-weight: 400 900; }}"
           "body { margin:0; width:1920px; height:1080px; overflow:hidden; position:relative; background:#0E1420; }")
    head = '<div style="position:absolute;left:40px;top:12px;font:700 40px Cinzel;color:#E8CB86;text-shadow:0 2px 0 #000">The First Night: monsters, boss and game feel</div>'
    return f"<!DOCTYPE html><html><head><meta charset='utf-8'><style>{css}</style></head><body>{''.join(b)}{head}</body></html>"


if __name__ == "__main__":
    write("tools/art/mockups/first_night.html", page())
    print("first night preview page written")
