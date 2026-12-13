"""Preview of the card frames and Night 1 card art: docs/art/mockups/card_frames.png.

Run: python3 tools/art/gen_cards_preview.py && node tools/art/render.js /tmp/bb_cards/preview.html docs/art/mockups/card_frames.png 1920 1000 1 '#0E1420'

Top row: the ten class frames at 1x (150 x 210) with sample labels in the
slots. Below: the thirteen Night 1 cards in their class frame.
"""
from __future__ import annotations

from pathlib import Path

import gen_cards as C
from svgkit import ROOT

OUT = Path("/tmp/bb_cards/preview.html")
A = f"file://{ROOT}"
FONT = f"{A}/assets/fonts/atkinson_hyperlegible"

NIGHT1 = {"stoker": ["shovel", "blow_the_valve", "banked_coals", "keen_eye", "brass_hound", "jab", "lunge", "brace", "heavy_swing", "construct"],
          "kitchen_witch": ["simmer", "ladle_lob", "three_course_supper"]}


def card(cid: str, art: str | None, name: str, x: int, y: int) -> str:
    s = 0.5
    S = C.FRAME_SLOTS

    def box(k: str) -> str:
        bx, by, bw, bh = S[k]
        return f"left:{x + bx * s}px;top:{y + by * s}px;width:{bw * s}px;height:{bh * s}px"
    h = f'<img src="{A}/{C.FRAMES % cid}" style="position:absolute;left:{x}px;top:{y}px;width:{C.FW * s}px;height:{C.FH * s}px">'
    if art:
        h = f'<img src="{A}/{C.ART % art}" style="position:absolute;{box("art")}">' + h
    lab = "position:absolute;display:flex;align-items:center;justify-content:center;color:#E6E0D2;font-family:sans-serif;"
    h += f'<div style="{lab}{box("name")};font-size:11px;font-weight:bold">{name}</div>'
    h += f'<div style="{lab}{box("cost")};font-size:12px;font-weight:bold">2</div>'
    h += f'<div style="{lab}{box("cooldown")};font-size:10px">5s</div>'
    h += f'<div style="{lab}{box("category")};font-size:8px;letter-spacing:1px">ARTS</div>'
    h += f'<div style="{lab}{box("text")};font-size:8px;padding:2px;text-align:center">2 damage to an adjacent unit and push 1.</div>'
    return h


def main() -> None:
    p = ['<html><body style="margin:0;background:#0E1420"><div style="position:relative;width:1920px;height:1000px">']
    for i, cid in enumerate(C.CLASSES):
        p.append(card(cid, None, cid.replace("_", " ").title(), 30 + i * 188, 20))
    i = 0
    for cid, cards in NIGHT1.items():
        for c in cards:
            x, y = 30 + (i % 10) * 188, 270 + (i // 10) * 240
            p.append(card(cid, c, c.replace("_", " ").title(), x, y))
            i += 1
    p.append("</div></body></html>")
    OUT.write_text("".join(p))
    print(f"preview page written to {OUT}")


if __name__ == "__main__":
    main()
