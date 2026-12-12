"""Preview of the slice placeholders on a hex board (docs/art/mockups/slice_sprites.png).

Run: python3 tools/art/gen_slice_preview.py && node tools/art/render.js tools/art/mockups/slice_sprites.html docs/art/mockups/slice_sprites.png 1920 1080
Drawn at 1x: hexes 128 px wide, sprites at half their 2x size with feet on the hex centre.
"""
from __future__ import annotations

from svgkit import write

A = "../../../assets"
OX, OY = 110, 120
COLS, ROWS = 13, 8
CANAL_ROW = 4
WALLS = {(2, 1), (3, 1), (9, 6), (10, 6)}
HAZARD = {(7, 2), (11, 2)}
BUTTER = {(4, 6), (5, 6), (6, 6)}


def centre(c: int, r: int) -> tuple[float, float]:
    return OX + 128 * c + (64 if r % 2 else 0), OY + 111 * r


def img(src: str, x: float, y: float, w: float, h: float, extra: str = "") -> str:
    return f'<img src="{src}" style="position:absolute;left:{x:.1f}px;top:{y:.1f}px;width:{w:.1f}px;height:{h:.1f}px;{extra}">'


def hexsvg(name: str, c: int, r: int, folder: str = "tiles") -> str:
    x, y = centre(c, r)
    return img(f"{A}/{folder}/{name}.svg" if folder == "tiles" else f"{A}/ui/telegraphs/{name}.svg", x - 64, y - 74, 128, 148)


def sprite(path: str, c: int, r: int, frame: str = "idle_0") -> str:
    x, y = centre(c, r)
    name = path.split("/")[-1]
    return img(f"{A}/sprites/{path}/{name}_{frame}.png", x - 64, y - 116, 128, 148)


def ring(c: int, r: int, colour: str, mark: str, n: int) -> str:
    x, y = centre(c, r)
    return (f'<div style="position:absolute;left:{x - 34:.0f}px;top:{y - 14:.0f}px;width:68px;height:28px;border-radius:50%;'
            f'border:5px solid {colour};box-shadow:0 0 0 2px #0E1420"></div>'
            f'<div style="position:absolute;left:{x + 18:.0f}px;top:{y + 4:.0f}px;width:18px;height:18px;background:{colour};'
            f'-webkit-mask:url({A}/ui/icons/player_mark_{mark}.svg) center/contain no-repeat"></div>')


def label(c: int, r: int, text: str, dy: float = 30) -> str:
    x, y = centre(c, r)
    return (f'<div style="position:absolute;left:{x - 90:.0f}px;top:{y + dy:.0f}px;width:180px;text-align:center;font:700 15px Atkinson;'
            f'color:#E6E0D2;text-shadow:0 0 3px #000,0 1px 0 #000">{text}</div>')


def page() -> str:
    b = []
    for r in range(ROWS):
        for c in range(COLS):
            t = "tile_water_canal" if r == CANAL_ROW else ("tile_wall" if (c, r) in WALLS else ("tile_hazard_bile" if (c, r) in HAZARD else "tile_floor_cobble"))
            b.append(hexsvg(t, c, r))
    for c, r in BUTTER:
        b.append(hexsvg("overlay_butter_trail", c, r))
    b.append(hexsvg("overlay_butter_trail_melting", 7, 6))
    # highlights
    b.append(hexsvg("highlight_reachable", 3, 5) + hexsvg("highlight_reachable", 2, 5) + hexsvg("highlight_reachable", 3, 6))
    b.append(hexsvg("highlight_hover", 1, 6) + hexsvg("highlight_selected", 2, 6))
    # telegraphs: Lamprey aimed line of 3 (fill grown to 60% on the last hex), choir marked cluster, abbess marked flower
    for c in (6, 7, 8):
        b.append(hexsvg("aimed_hex_fill", c, 3, "tel") + hexsvg("aimed_hex_outline", c, 3, "tel"))
    lx, ly = centre(9, 3)
    ex, ey = centre(6, 3)
    b.append(f'<svg style="position:absolute;left:0;top:0" width="1920" height="1080"><line x1="{lx}" y1="{ly - 20}" x2="{ex}" y2="{ey}" stroke="#0E1420" stroke-width="7"/>'
             f'<line x1="{lx}" y1="{ly - 20}" x2="{ex}" y2="{ey}" stroke="#FC6E0A" stroke-width="3"/></svg>')
    for c, r in ((2, 2), (3, 2), (2, 3)):
        b.append(hexsvg("marked_hex_fill", c, r, "tel") + hexsvg("marked_hex_outline", c, r, "tel"))
    for c, r in ((10, 1), (11, 1), (10, 0), (9, 1), (10, 2), (9, 2), (11, 0)):
        b.append(hexsvg("marked_hex_outline", c, r, "tel"))
    b.append(hexsvg("summon_hex_fill", 0, 6, "tel") + hexsvg("summon_hex_outline", 0, 6, "tel"))
    b.append(hexsvg("ally_danger_hex_outline", 5, 2, "tel"))
    b.append(hexsvg("impact_flash", 12, 5, "tel"))
    # heroes with player rings
    for (path, c, r, col, mark, n, fr) in (("heroes/stoker", 5, 2, "#FBFFCE", "dot", 1, "idle_0"),
                                           ("heroes/kitchen_witch", 4, 5, "#BAE810", "cross", 2, "attack_1"),
                                           ("heroes/affineur", 3, 6, "#A4E0F5", "diamond", 3, "idle_1")):
        b.append(ring(c, r, col, mark, n) + sprite(path, c, r, fr))
    # enemies
    for path, c, r, fr in (("enemies/lamprey", 9, 4, "idle_0"), ("enemies/spawnling", 7, 5, "move_1"), ("enemies/spawnling", 8, 5, "idle_2"),
                           ("enemies/drowned_citizen", 11, 3, "idle_0"), ("enemies/choir_singer", 1, 2, "attack_2"),
                           ("enemies/bell_jar_abbess", 10, 1, "idle_0")):
        b.append(sprite(path, c, r, fr))
    for t, c, r in (("Stoker", 5, 2), ("Kitchen Witch", 4, 5), ("Affineur", 3, 6), ("Lamprey", 9, 4), ("Spawnlings", 7, 5),
                    ("Drowned Citizen", 11, 3), ("Choir Singer", 1, 2), ("Bell-Jar Abbess (elite)", 10, 1)):
        b.append(label(c, r, t))
    legend = ("Aimed line (hatch + tether) · Marked cluster and flower (rune sigils) · Summon (dotted) · Ally in danger (double red) · "
              "Impact flash · Hover / selected / reachable · Butter trail (fresh and melting) · Wall, hazard, canal, cobbles")
    css = (f"@font-face {{ font-family: Atkinson; src: url({A}/fonts/atkinson_hyperlegible/AtkinsonHyperlegible-Bold.ttf); font-weight: 700; }}"
           f"@font-face {{ font-family: Cinzel; src: url({A}/fonts/cinzel/Cinzel-Variable.ttf); font-weight: 400 900; }}"
           "body { margin:0; width:1920px; height:1080px; overflow:hidden; position:relative; background:#0E1420; }")
    head = ('<div style="position:absolute;left:40px;top:16px;font:700 40px Cinzel;color:#E8CB86;text-shadow:0 2px 0 #000">Playable slice placeholders</div>'
            f'<div style="position:absolute;left:40px;bottom:16px;right:40px;font:700 17px Atkinson;color:#E6E0D2">{legend}</div>')
    return f"<!DOCTYPE html><html><head><meta charset='utf-8'><style>{css}</style></head><body>{''.join(b)}{head}</body></html>"


if __name__ == "__main__":
    write("tools/art/mockups/slice_sprites.html", page())
    print("slice preview page written")
