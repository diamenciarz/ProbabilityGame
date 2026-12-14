"""Combo cue: a glow ring on the hero's HUD portrait and a short sting when a combo becomes playable.

Run: python3 tools/art/gen_combo_cue.py            (ring art, scene, sting, mockup HTML)
     python3 tools/art/gen_combo_cue.py --render   (also renders the mockup PNG with node tools/art/render.js)

- Ring art: res://assets/vfx/combo/combo_glow.svg (soft glow), combo_ring.svg
  (crisp ring with eight studs) and combo_keyline.svg (an Ink and Bone line
  just outside it), 320 x 320, centred on a 256 x 256 portrait
  (AssetLookup.class_portrait). The glow and ring are white so they take the
  player colour (art guide 4.5); the keyline is not tinted, so the dark rings
  (Steel blue, Berry) still read on dark panels. Crisp SVG: gradients only.
- Scene: res://assets/vfx/combo/combo_glow.tscn. Node2D root, no scripts:
  Keyline, Tint (set Tint.modulate to the player colour) holding Glow, Ring
  and Sparks (slow orbiting glints), Pop (one-shot burst on appear) and an
  AnimationPlayer that loops "pulse" (1.25 s, two beats at 96 BPM) while the
  node is in the tree. Centre it on the portrait; scale it with the portrait.
- Sting: res://assets/sfx/combo/combo_sting.wav, 0.5 s, 44.1 kHz 16-bit mono,
  -9 dBFS peak: two soft glass notes a fifth apart (A5 then E6) over a short
  shimmer, so it sits under the music (art guide 11).
- Mockup: docs/art/mockups/combo_cue.html (+ .png with --render).
"""
from __future__ import annotations

import math
import subprocess
import sys
import wave

import numpy as np

import gen_sfx as S
from gen_vfx import Scene, burst, col
from svgkit import BONE, BRASS_DARK, BRASS_LIGHT, INK, ROOT, f, svg_doc, write

DIR = "assets/vfx/combo"
SIZE = 320
C = SIZE / 2
RING_R = 136  # just outside the portrait's own brass ring (radius 128)
STING_SECONDS = 0.5
PULSE = 1.25
# Player ring colours and marks (art guide 4.5).
PLAYERS = [("Ivory", "#FBFFCE", "dot"), ("Lime", "#BAE810", "cross"), ("Sky", "#A4E0F5", "diamond"),
           ("Steel blue", "#3E8AA8", "bar"), ("Tan", "#CFA780", "chevron"), ("Berry", "#A4596F", "star")]


def glow_svg() -> str:
    defs = ('<radialGradient id="g" cx="0.5" cy="0.5" r="0.5">'
            '<stop offset="0.70" stop-color="#FFFFFF" stop-opacity="0"/>'
            '<stop offset="0.80" stop-color="#FFFFFF" stop-opacity="0.55"/>'
            '<stop offset="0.86" stop-color="#FFFFFF" stop-opacity="0.9"/>'
            '<stop offset="0.93" stop-color="#FFFFFF" stop-opacity="0.35"/>'
            '<stop offset="1" stop-color="#FFFFFF" stop-opacity="0"/></radialGradient>')
    return svg_doc(SIZE, SIZE, f'<circle cx="{C}" cy="{C}" r="{C}" fill="url(#g)"/>', defs)


def ring_svg() -> str:
    b = [f'<circle cx="{C}" cy="{C}" r="{RING_R}" fill="none" stroke="#FFFFFF" stroke-width="7"/>',
         f'<circle cx="{C}" cy="{C}" r="{RING_R - 7}" fill="none" stroke="#FFFFFF" stroke-width="1.5" opacity="0.7"/>']
    for k in range(8):
        a = k * math.pi / 4 - math.pi / 2
        x, y = C + RING_R * math.cos(a), C + RING_R * math.sin(a)
        r = 11 if k % 2 == 0 else 7
        pts = [(x + r * math.cos(a + j * math.pi / 2), y + r * math.sin(a + j * math.pi / 2)) for j in range(4)]
        b.append(f'<path d="M {" L ".join(f"{f(px)} {f(py)}" for px, py in pts)} Z" fill="#FFFFFF" stroke="#FFFFFF" stroke-width="1" stroke-linejoin="round"/>')
    return svg_doc(SIZE, SIZE, "".join(b))


def keyline_svg() -> str:
    b = [f'<circle cx="{C}" cy="{C}" r="{RING_R + 6}" fill="none" stroke="{INK}" stroke-width="3" opacity="0.85"/>',
         f'<circle cx="{C}" cy="{C}" r="{RING_R + 4}" fill="none" stroke="{BONE}" stroke-width="1.5" opacity="0.9"/>']
    for k in range(0, 8, 2):
        a = k * math.pi / 4 - math.pi / 2
        x, y = C + RING_R * math.cos(a), C + RING_R * math.sin(a)
        pts = [(x + 14 * math.cos(a + j * math.pi / 2), y + 14 * math.sin(a + j * math.pi / 2)) for j in range(4)]
        b.append(f'<path d="M {" L ".join(f"{f(px)} {f(py)}" for px, py in pts)} Z" fill="none" stroke="{INK}" stroke-width="3" stroke-linejoin="round"/>')
    return svg_doc(SIZE, SIZE, "".join(b))


def scene() -> str:
    s = Scene()

    def own(name: str) -> str:
        rid = f"cc_{name}"
        s.ext.append(f'[ext_resource type="Texture2D" path="res://{DIR}/{name}.svg" id="{rid}"]')
        return f'ExtResource("{rid}")'

    s.node("Keyline", "Sprite2D", texture=own("combo_keyline"))
    s.node("Tint", "Node2D")
    s.node("Glow", "Sprite2D", parent="Tint", texture=own("combo_glow"), modulate="Color(1, 1, 1, 0.6)")
    s.node("Ring", "Sprite2D", parent="Tint", texture=own("combo_ring"))
    burst(s, "Sparks", "star4", 10, 1.25, (0, 6), [(0, "#FFFFFF", 0), (0.3, "#FFFFFF", 1), (1, "#FFFFFF", 0)], scale=(0.25, 0.45),
          radius=RING_R, one_shot=False, explosiveness=0, angular=(-90, 90), parent="Tint")
    burst(s, "Pop", "star4", 16, 0.45, (160, 240), [(0, "#FFFFFF", 1), (0.5, BRASS_LIGHT, 1), (1, BRASS_LIGHT, 0)], scale=(0.4, 0.8),
          radius=RING_R - 8, damping=(320, 420), angular=(-240, 240), parent="Tint")
    half = PULSE / 2
    s.anim("pulse", PULSE, [("Tint/Glow:modulate", [0, half, PULSE], ["Color(1, 1, 1, 0.45)", "Color(1, 1, 1, 1)", "Color(1, 1, 1, 0.45)"]),
                            ("Tint/Ring:scale", [0, half, PULSE], ["Vector2(1, 1)", "Vector2(1.03, 1.03)", "Vector2(1, 1)"])])
    # Loop the pulse for as long as the combo stays playable.
    s.sub = [t.replace(f"length = {PULSE:g}\n", f"length = {PULSE:g}\nloop_mode = 1\n", 1) for t in s.sub]
    # Sparks and Pop start on the ring itself (sphere surface), not inside the portrait.
    return s.text("ComboGlow").replace("emission_shape = 1\n", "emission_shape = 2\n")


def sting() -> np.ndarray:
    rng = np.random.default_rng(1214)
    SR = S.SR
    parts = ((1, 1), (2.0, .25), (3.0, .12), (4.2, .05))
    n1 = S.bell(880.0, 0.42, 9, parts)
    n2 = S.bell(1318.5, 0.36, 10, parts)
    # A soft shimmer: high band noise under the notes, fading in and out.
    t = np.arange(int(SR * 0.3)) / SR
    shimmer = (rng.uniform(-1, 1, len(t)) - S.lowpass(rng.uniform(-1, 1, len(t)), 0.15)) * np.sin(np.pi * t / 0.3) ** 2
    buf = S.mixdown(STING_SECONDS, [(shimmer, 0.0, 0.12), (n1, 0.01, 0.8), (n2, 0.11, 0.75)])
    # Soft attack so it never pokes above the music.
    a = int(0.008 * SR)
    buf[:a] *= np.linspace(0, 1, a)
    return buf


def save(rel: str, buf: np.ndarray, peak_db: float) -> None:
    buf = buf / (np.max(np.abs(buf)) or 1) * 10 ** (peak_db / 20)
    fade = min(int(0.04 * S.SR), len(buf) // 4)
    buf[-fade:] *= np.linspace(1, 0, fade)
    path = ROOT / rel
    path.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(path), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(S.SR)
        w.writeframes((buf * 32767).astype("<i2").tobytes())


# ---------------------------------------------------------------- mockup

A = "../../../assets"


def tinted(file: str, colour: str, x: float, y: float, px: float, op: float = 1.0) -> str:
    """A white SVG tinted with a colour (CSS mask), as Tint.modulate does in Godot."""
    return (f'<div class="abs" style="left:{f(x)}px;top:{f(y)}px;width:{f(px)}px;height:{f(px)}px;background:{colour};opacity:{op};'
            f'-webkit-mask:url({A}/vfx/combo/{file}.svg) center/100% 100%;mask:url({A}/vfx/combo/{file}.svg) center/100% 100%"></div>')


def portrait(cls: str, colour: str | None, x: float, y: float, px: float, lit: bool = True) -> str:
    """Portrait at px with the cue around it (ring art is 320/256 of the portrait)."""
    rp = px * SIZE / 256
    o = (rp - px) / 2
    out = f'<img class="abs" src="{A}/ui/lobby/portrait_{cls}.png" style="left:{f(x)}px;top:{f(y)}px;width:{f(px)}px;height:{f(px)}px">'
    if colour and lit:
        out += f'<img class="abs" src="{A}/vfx/combo/combo_keyline.svg" style="left:{f(x - o)}px;top:{f(y - o)}px;width:{f(rp)}px;height:{f(rp)}px">'
        out += tinted("combo_glow", colour, x - o, y - o, rp, 0.9) + tinted("combo_ring", colour, x - o, y - o, rp)
    return out


def wave_svg(buf: np.ndarray, w: int, h: int) -> str:
    step = max(1, len(buf) // w)
    peaks = [float(np.max(np.abs(buf[i:i + step]))) for i in range(0, len(buf), step)]
    top = " ".join(f"{i * w / len(peaks):.1f},{h / 2 - p * h / 2:.1f}" for i, p in enumerate(peaks))
    bot = " ".join(f"{i * w / len(peaks):.1f},{h / 2 + p * h / 2:.1f}" for i, p in reversed(list(enumerate(peaks))))
    return (f'<svg width="{w}" height="{h}"><rect width="{w}" height="{h}" fill="#10161F" rx="6"/>'
            f'<polygon points="{top} {bot}" fill="{BRASS_LIGHT}" opacity="0.85"/></svg>')


def mockup_html(buf: np.ndarray) -> str:
    body = '<div class="abs h1" style="left:40px;top:24px">Combo cue</div>'
    body += ('<div class="abs note" style="left:40px;top:72px;width:1820px">When a combo becomes playable, the hero\'s HUD portrait gets a glow ring '
             'in their player colour with a brass pop, then a slow pulse (1.25 s) while it stays playable, and <code>combo_sting</code> plays. '
             'Top: every player colour on a portrait at 1× (128 px), the Ivory to Lime and Steel blue to Berry pairs side by side. '
             'Middle: the same in greyscale, and the art layers. Bottom: the sting.</div>')
    y = 150
    for i, (name, colour, mark) in enumerate(PLAYERS):
        x = 80 + i * 300
        cls = ["stoker", "kitchen_witch", "lamplighter", "lockkeeper", "bellringer", "affineur"][i]
        body += portrait(cls, colour, x, y + 20, 128)
        body += (f'<img class="abs" src="{A}/ui/icons/player_mark_{mark}.svg" style="left:{x + 150}px;top:{y + 40}px;width:28px;height:28px">'
                 f'<div class="abs label" style="left:{x + 186}px;top:{y + 42}px">P{i + 1} {name}</div>')
    y2 = 380
    body += f'<div class="abs label" style="left:40px;top:{y2 - 34}px">Greyscale</div>'
    for i, (name, colour, mark) in enumerate(PLAYERS):
        x = 80 + i * 300
        cls = ["stoker", "kitchen_witch", "lamplighter", "lockkeeper", "bellringer", "affineur"][i]
        body += f'<div class="abs grey" style="left:{x}px;top:{y2}px;width:200px;height:200px">{portrait(cls, colour, 0, 20, 128)}</div>'
    y3 = 610
    body += f'<div class="abs label" style="left:40px;top:{y3 - 34}px">Off and on, at the HUD size (64 px), and the layers</div>'
    body += portrait("stoker", None, 80, y3 + 20, 64) + portrait("stoker", "#BAE810", 200, y3 + 20, 64)
    body += portrait("kitchen_witch", None, 320, y3 + 20, 64) + portrait("kitchen_witch", "#A4596F", 440, y3 + 20, 64)
    for k, (file, lab) in enumerate((("combo_keyline", "Keyline (not tinted)"), ("combo_glow", "Glow (white, tinted)"), ("combo_ring", "Ring (white, tinted)"))):
        x = 640 + k * 260
        body += f'<div class="abs" style="left:{x}px;top:{y3}px;width:180px;height:180px;background:#0B0F16;border-radius:8px"></div>'
        body += f'<img class="abs" src="{A}/vfx/combo/{file}.svg" style="left:{x + 10}px;top:{y3 + 10}px;width:160px;height:160px">'
        body += f'<div class="abs label" style="left:{x}px;top:{y3 + 188}px">{lab}</div>'
    y4 = 880
    body += f'<div class="abs label" style="left:40px;top:{y4 - 34}px"><code>combo_sting.wav</code>: {STING_SECONDS} s, A5 then E6 over a soft shimmer, -9 dBFS peak</div>'
    body += f'<div class="abs" style="left:40px;top:{y4}px">{wave_svg(buf, 1200, 140)}</div>'
    return f"""<!DOCTYPE html><html><head><meta charset='utf-8'><style>
@font-face {{ font-family: Cinzel; src: url({A}/fonts/cinzel/Cinzel-Variable.ttf); font-weight: 400 900; }}
@font-face {{ font-family: Atkinson; src: url({A}/fonts/atkinson_hyperlegible/AtkinsonHyperlegible-Regular.ttf); font-weight: 400; }}
body {{ margin: 0; width: 1920px; height: 1080px; overflow: hidden; position: relative; background: #1A2130; font-family: Atkinson; color: {BONE}; }}
.abs {{ position: absolute; }}
.h1 {{ font-family: Cinzel; font-weight: 700; font-size: 34px; color: {BRASS_LIGHT}; }}
.note {{ font-size: 19px; color: #C8C0B0; }}
.label {{ font-size: 18px; color: #B8B0A0; white-space: nowrap; }}
.grey {{ filter: grayscale(1); }}
code {{ color: {BRASS_LIGHT}; }}
</style></head><body>{body}</body></html>
"""


def main() -> None:
    write(f"{DIR}/combo_glow.svg", glow_svg())
    write(f"{DIR}/combo_ring.svg", ring_svg())
    write(f"{DIR}/combo_keyline.svg", keyline_svg())
    write(f"{DIR}/combo_glow.tscn", scene())
    buf = sting()
    assert len(buf) < int(S.SR * 0.6)
    save("assets/sfx/combo/combo_sting.wav", buf, -9.0)
    write("docs/art/mockups/combo_cue.html", mockup_html(buf))
    if "--render" in sys.argv[1:]:
        subprocess.run(["node", str(ROOT / "tools/art/render.js"), str(ROOT / "docs/art/mockups/combo_cue.html"),
                        str(ROOT / "docs/art/mockups/combo_cue.png"), "1920", "1080", "1"], check=True)
    print("combo glow ring, scene, sting and the mockup written")


if __name__ == "__main__":
    main()
