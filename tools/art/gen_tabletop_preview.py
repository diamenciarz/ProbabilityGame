"""Preview of the tabletop HUD art at 1x: docs/art/mockups/tabletop.png.

Run: python3 tools/art/gen_tabletop_preview.py && node tools/art/render.js /tmp/bb_tabletop/preview.html docs/art/mockups/tabletop.png 1920 760 1 '#0E1420'

Top: the table strip with two dice trays (class group and Satchel) holding
landed dice and their faces, and an empty card row. Below: every die's four
tumble frames and landed frame, then every face icon on a landed Brass d6.
"""
from __future__ import annotations

from pathlib import Path

import gen_tabletop as T
from svgkit import ROOT

OUT = Path("/tmp/bb_tabletop/preview.html")
A = f"file://{ROOT}/assets"


def die(die_id: str, face: str | None, x: float, y: float, frame: str = "landed") -> str:
    """A landed face uses the vector <category>/<face>.svg the HUD loads; a
    tumble frame uses the painted PNG."""
    s = T.DIE / 2
    cat = T.CATEGORY[die_id]
    src = f"{A}/ui/hud/dice/{cat}/{face}.svg" if face else f"{A}/ui/hud/dice/{cat}/{frame}.png"
    return f'<img src="{src}" style="position:absolute;left:{x}px;top:{y}px;width:{s}px;height:{s}px">'


def main() -> None:
    p = ['<html><body style="margin:0;background:#0E1420;font:14px sans-serif;color:#E6E0D2">',
         '<div style="position:relative;width:1920px;height:760px">',
         f'<img src="{A}/ui/hud/table_surface.svg" style="position:absolute;left:0;top:0;width:1920px;height:320px">']
    # two spots, left of the hand; Firebox holds two attuned Witchbone and a Cog
    for sx, grp, dice in ((40, "firebox", [("witchbone_d10", "essence_steam"), ("witchbone_d10", "5"), ("cog_d4", "motion")]),
                          (300, "satchel_starter", [("cog_d4", "2"), ("cog_d4", "ward")])):
        p.append(f'<img src="{A}/ui/hud/dice_tray_{grp}.svg" style="position:absolute;left:{sx}px;top:50px;width:240px;height:240px">')
        pos = [(60, 48), (100, 112), (140, 48)] if len(dice) == 3 else [(58, 80), (142, 80)]
        for (dx, dy), (d, fc) in zip(pos, dice):
            p.append(die(d, fc, sx + dx - 20, 50 + dy - 20))
    for i in range(5):
        p.append(f'<div style="position:absolute;left:{640 + i * 170}px;top:60px;width:150px;height:210px;border:2px dashed #8F897C;border-radius:10px;opacity:0.5"></div>')
    # tumble strips
    y = 350
    for k, d in enumerate(T.DICE):
        x = 40 + (k % 3) * 620
        yy = y + (k // 3) * 100
        p.append(f'<div style="position:absolute;left:{x}px;top:{yy - 18}px">{d}: tumble 0-3, landed</div>')
        for i in range(4):
            p.append(die(d, None, x + i * 90, yy, f"tumble_{i}"))
        p.append(die(d, "3", x + 4 * 90 + 20, yy))
    # faces
    faces = sorted(pp.stem for pp in (ROOT / "assets/ui/hud/dice/faces").glob("*.svg"))
    p.append(f'<div style="position:absolute;left:40px;top:570px">faces on a landed Brass d6 (80 px)</div>')
    for i, fc in enumerate(faces):
        x, yy = 40 + (i % 21) * 88, 595 + (i // 21) * 84
        p.append(die("brass_d6", fc, x, yy))
    p.append("</div></body></html>")
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text("".join(p))
    print(f"preview page written to {OUT}")


if __name__ == "__main__":
    main()
