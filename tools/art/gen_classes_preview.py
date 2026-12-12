"""Preview of class sprites, Move previews, Dread vs normal telegraphs, guards and drawbacks
(docs/art/mockups/classes_moves_dread.png).

Run: python3 tools/art/gen_classes_preview.py && node tools/art/render.js tools/art/mockups/classes_moves_dread.html docs/art/mockups/classes_moves_dread.png 1920 1080
Drawn at 1x: hexes 128 px wide, sprites at half their 2x size with the feet on the hex centre.
"""
from __future__ import annotations

from gen_slice_preview import A, img
from svgkit import write

HEROES = [("stoker", "Stoker"), ("kitchen_witch", "Kitchen Witch"), ("affineur", "Affineur"), ("lamplighter", "Lamplighter"),
          ("lockkeeper", "Lockkeeper"), ("notary_of_the_deep", "Notary of the Deep"), ("bellringer", "Bellringer"),
          ("scrap_shepherd", "Scrap Shepherd"), ("underwriter", "Underwriter"), ("the_half_drowned", "The Half-Drowned")]


def txt(x, y, s, size=15, colour="#E6E0D2", w=200, align="center", font="Atkinson") -> str:
    return (f'<div style="position:absolute;left:{x:.0f}px;top:{y:.0f}px;width:{w}px;text-align:{align};font:700 {size}px {font};'
            f'color:{colour};text-shadow:0 0 3px #000,0 1px 0 #000">{s}</div>')


def hexc(x, y, name, folder="tiles", w=128, h=148) -> str:
    return img(f"{A}/{folder}/{name}.svg", x - w / 2, y - h / 2, w, h)


def floor(x, y, canal=False) -> str:
    return hexc(x, y, "tile_water_canal" if canal else "tile_floor_cobble")


def spr(x, y, path, frame="idle_0", scale=1.0) -> str:
    name = path.split("/")[-1]
    w, h = 128 * scale, 148 * scale
    return img(f"{A}/sprites/{path}/{name}_{frame}.png", x - w / 2, y - 116 * scale, w, h)


def section(x, y, title) -> str:
    return txt(x, y, title, 24, "#E8CB86", 900, "left", "Cinzel")


def page() -> str:
    b = []
    # ---- row 1: the ten heroes, idle and attack
    b.append(section(40, 70, "Heroes"))
    for i, (cid, name) in enumerate(HEROES):
        x = 110 + i * 182
        b.append(floor(x, 250))
        b.append(spr(x - 30, 250, f"heroes/{cid}", "idle_0", 0.9) + spr(x + 34, 250, f"heroes/{cid}", "attack_2", 0.9))
        b.append(txt(x - 100, 296, name))
    # ---- row 2: summons + Dredger, and move previews
    b.append(section(40, 340, "Move summons and the Dredger"))
    for i, (path, name, fr) in enumerate((("summons/lamp", "Lamp", "idle_1"), ("summons/tin_lamb", "Tin Lamb", "move_1"),
                                          ("summons/rusted_lock_gate", "Rusted Lock Gate", "idle_0"), ("summons/cheese_wheel", "Cheese Wheel", "idle_0"),
                                          ("enemies/dredger", "Dredger (Barnacle 4)", "attack_2"))):
        x = 100 + i * 140
        b.append(floor(x, 500) + spr(x, 500, path, fr) + txt(x - 100, 540, name, 14))

    b.append(section(800, 340, "Move reach previews"))
    LBL = 78
    T = f"{A}/ui/telegraphs/moves"
    # Steam Dash: line of 3 with a scald hex, ends on move_path_end
    y = 480
    xs = [840 + k * 128 for k in range(4)]
    for k, x in enumerate(xs):
        b.append(floor(x, y))
    b.append(spr(xs[0], y, "heroes/stoker", "move_0", 0.9))
    b.append(img(f"{T}/move_path_hex.svg", xs[1] - 64, y - 74, 128, 148) + img(f"{T}/move_hit_hex.svg", xs[2] - 64, y - 74, 128, 148)
             + spr(xs[2], y, "enemies/spawnling", "idle_0", 0.9) + img(f"{T}/move_path_end.svg", xs[3] - 64, y - 74, 128, 148))
    b.append(txt(xs[1] - 60, y + LBL, "Steam Dash: path, scald, end", 14, w=500, align="left"))
    # Wick Jump: lamp anchor and jump target
    x0 = 1420
    for k in range(3):
        b.append(floor(x0 + k * 128, y))
    b.append(spr(x0, y, "heroes/lamplighter", "idle_0", 0.9) + img(f"{T}/move_lamp_anchor.svg", x0 + 256 - 64, y - 74, 128, 148)
             + spr(x0 + 256, y, "summons/lamp", "idle_0", 0.9) + img(f"{T}/move_jump_target.svg", x0 + 128 - 64, y - 74, 128, 148))
    b.append(txt(x0 - 60, y + LBL, "Wick Jump: target beside a lamp", 14, w=400, align="left"))
    # Substitution swap link, Hedged Leap scatter, Bellringer beat reach
    y = 665
    b.append(floor(840, y) + floor(1096, y) + floor(968, y))
    b.append(f'<div style="position:absolute;left:840px;top:{y - 6}px;width:256px;height:12px;background:url({T}/move_swap_link.svg) repeat-x;background-size:32px 12px"></div>')
    b.append(img(f"{T}/move_swap_end.svg", 840 - 64, y - 74, 128, 148) + img(f"{T}/move_swap_end.svg", 1096 - 64, y - 74, 128, 148))
    b.append(spr(840, y, "heroes/notary_of_the_deep", "idle_0", 0.9) + spr(1096, y, "enemies/drowned_citizen", "idle_0", 0.9))
    b.append(txt(780, y + LBL, "Substitution: swap link", 14, w=400, align="left"))
    x0 = 1260
    b.append(floor(x0, y) + img(f"{T}/move_jump_target.svg", x0 - 64, y - 74, 128, 148))
    b.append(floor(x0 + 128, y) + img(f"{T}/move_leap_scatter.svg", x0 + 128 - 64, y - 74, 128, 148))
    b.append(txt(x0 - 60, y + LBL, "Hedged Leap: target, coin slip", 14, w=300, align="left"))
    x0 = 1580
    b.append(floor(x0, y) + img(f"{T}/move_reach_hex.svg", x0 - 64, y - 74, 128, 148))
    b.append(floor(x0 + 128, y) + img(f"{T}/move_reach_hex_beat.svg", x0 + 128 - 64, y - 74, 128, 148))
    b.append(txt(x0 - 60, y + LBL, "Reach, and on the beat", 14, w=300, align="left"))

    # ---- row 3: Dread vs normal, guards, drawbacks
    b.append(section(40, 772, "Normal vs Dread intent"))
    TL = f"{A}/ui/telegraphs"
    y = 905
    for k, (fill, outline, label) in enumerate((("marked_hex_fill", "marked_hex_outline", "Normal marked"),
                                                ("marked_hex_fill", "marked_hex_outline", "Dread marked"),
                                                ("aimed_hex_fill", "aimed_hex_outline", "Normal aimed"),
                                                ("aimed_hex_fill", "aimed_hex_outline", "Dread aimed"))):
        x = 110 + k * 150
        b.append(floor(x, y) + hexc(x, y, fill, "ui/telegraphs") + hexc(x, y, outline, "ui/telegraphs"))
        if "Dread" in label:
            b.append(hexc(x, y, "dread_hex_fill", "ui/telegraphs/dread") + hexc(x, y, "dread_hex_outline", "ui/telegraphs/dread"))
            b.append(img(f"{TL}/dread/dread_badge.svg", x - 20, y - 98, 40, 40))
        else:
            b.append(img(f"{TL}/order_badge.svg", x - 20, y - 98, 40, 40))
        b.append(txt(x - 30, y - 90, "1" if "Normal" in label else "2", 18, w=60))
        b.append(txt(x - 100, y + 82, label, 14))
    b.append(img(f"{A}/ui/icons/status_staggered.svg", 40, 1032, 36, 36) + txt(80, 1040, "Staggered", 14, w=120, align="left"))
    b.append(img(f"{A}/ui/icons/status_braced.svg", 200, 1032, 36, 36) + txt(240, 1040, "Braced", 14, w=120, align="left"))
    b.append(img(f"{TL}/dread/dread_marked_flower7_outline.svg", 650, 815, 172, 154))
    b.append(txt(616, 975, "Dread flower (Undertow)", 14, w=240))

    b.append(section(900, 772, "Guards"))
    G = f"{A}/vfx/guards"
    for k, (aura, icon, enemy, label) in enumerate((("riposte_aura", "guard_riposte", "enemies/drowned_citizen", "Riposte"),
                                                    ("barnacle_aura", "guard_barnacle", "enemies/lamprey", "Barnacle 3"))):
        x = 960 + k * 170
        b.append(floor(x, y) + img(f"{G}/{aura}.svg", x - 64, y - 74, 128, 148) + spr(x, y, enemy, "idle_0"))
        b.append(img(f"{A}/ui/icons/{icon}.svg", x + 26, y - 110, 40, 40))
        if k == 1:
            b.append(txt(x + 16, y - 102, "3", 18, w=60))
        b.append(txt(x - 100, y + 82, label, 14))
    b.append(img(f"{A}/ui/icons/guard_reflect.svg", 1200, 960, 36, 36) + txt(1240, 968, "1 back to you", 15, "#E5484D", 120, "left"))

    b.append(section(1360, 772, "Drawbacks while aiming"))
    H = f"{A}/ui/hud"
    for k, (name, label) in enumerate((("drawback_self_hex", "Hurts you"), ("drawback_ally_hex", "Hits an ally"), ("drawback_kick_landing", "Kick lands here"))):
        x = 1430 + k * 136
        b.append(floor(x, y) + img(f"{H}/{name}.svg", x - 64, y - 74, 128, 148) + txt(x - 100, y + 82, label, 14))
    for k, kw in enumerate(("enrage", "jam", "kick", "spoil", "recoil", "exhaust", "corruption")):
        b.append(img(f"{H}/drawback_icon_{kw}.svg", 1380 + k * 56, 1030, 40, 40))
    b.append(img(f"{H}/drawback_badge.svg", 1780, 1032, 36, 36))
    b.append(img(f"{H}/hand_slot_frame.svg", 1820, 820, 82, 112) + img(f"{H}/drawback_jam_slot.svg", 1820, 820, 82, 112))
    b.append(img(f"{H}/drawback_spoil_face.svg", 1836, 950, 48, 48))

    css = (f"@font-face {{ font-family: Atkinson; src: url({A}/fonts/atkinson_hyperlegible/AtkinsonHyperlegible-Bold.ttf); font-weight: 700; }}"
           f"@font-face {{ font-family: Cinzel; src: url({A}/fonts/cinzel/Cinzel-Variable.ttf); font-weight: 400 900; }}"
           "body { margin:0; width:1920px; height:1080px; overflow:hidden; position:relative; background:#0E1420; }")
    head = '<div style="position:absolute;left:40px;top:12px;font:700 40px Cinzel;color:#E8CB86;text-shadow:0 2px 0 #000">Classes, Moves, Dread and Guards</div>'
    return f"<!DOCTYPE html><html><head><meta charset='utf-8'><style>{css}</style></head><body>{''.join(b)}{head}</body></html>"


if __name__ == "__main__":
    write("tools/art/mockups/classes_moves_dread.html", page())
    print("classes preview page written")
