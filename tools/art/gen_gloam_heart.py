"""Old Gloam's bell heart: the clapper, its strike flashes, the off-screen HUD icon and the strike sound.

Run: python3 tools/art/gen_gloam_heart.py && node tools/art/render_batch.js /tmp/bb_gloam_heart/jobs.json
     (needs numpy; the second command rasterises the clapper PNGs)
The body's heart itself is drawn by gen_sprites.py (`gloam_heart`), which holds the shared geometry:
HEART_HINGE, HEART_BALL, HEART_BALL_R and HEART_RIM_DEG. See docs/art-audio-guide.md section 16.2.

Every clapper image is CLAPPER_SIZE with the hinge at CLAPPER_PIVOT (the top centre), drawn at the boss sprite's 2x scale.
The clapper hangs straight down; the game rotates it about the hinge. In Godot positive rotation is
clockwise on screen, so +35 degrees puts the ball against the left rim and -35 degrees against the right.
The strike flashes are drawn unrotated, for the ball already at the rim, and sit on the same hinge.
"""
from __future__ import annotations

import json
import math
from pathlib import Path

import numpy as np

import gen_sfx as S
from gen_sprites import HEART_BALL, HEART_BALL_R, HEART_RIM_DEG
from svgkit import BONE, INK, LAMP, ROOT, f, write

TMP = Path("/tmp/bb_gloam_heart")
SPR = "assets/sprites/enemies/old_gloam"
CLAPPER_SIZE = (224, 128)
CLAPPER_PIVOT = (112, 0)   # top centre: ui/fight/gloam_clapper_view.gd hangs the texture from its top edge
STRIKE_FRAMES = 3
STRIKE_FPS = 25.0          # 3 frames at 25 fps = 120 ms
WHITE = "#FFFFFF"

ICON = 48
ICON_PIVOT = (24, 8)       # hinge on the 48 x 48 bell outline (ui/fight/gloam_clapper_icon.gd)
ICON_CLAPPER = (16, 32)    # the icon clapper, hinge at its top centre; drawn 32 px tall by the HUD
ICON_BALL, ICON_BALL_R = 25.0, 5.0


def svg(w: int, h: int, body: str, defs: str = "") -> str:
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}">'
            f'<defs>{defs}</defs>{body}</svg>\n')


# ------------------------------------------------------------------ the clapper (PNG, 2x)

GRAIN = ('<filter id="grain" x="-10%" y="-10%" width="120%" height="120%">'
         '<feTurbulence type="fractalNoise" baseFrequency="0.6" numOctaves="2" seed="44" result="g"/>'
         '<feColorMatrix in="g" type="matrix" values="0 0 0 0 0.05  0 0 0 0 0.05  0 0 0 0 0.08  0 0 0 -1.6 1.0" result="ga"/>'
         '<feComposite in="ga" in2="SourceGraphic" operator="in" result="gr"/>'
         '<feComposite in="gr" in2="SourceGraphic" operator="over"/></filter>')
LIT = ('<radialGradient id="lit" cx="0.35" cy="0.3" r="0.8"><stop offset="0" stop-color="#FFF8EA"/>'
       f'<stop offset="0.5" stop-color="{BONE}"/><stop offset="1" stop-color="#9C9384"/></radialGradient>'
       '<linearGradient id="shaft" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#FFF8EA"/>'
       f'<stop offset="0.45" stop-color="{BONE}"/><stop offset="1" stop-color="#8E8576"/></linearGradient>')


def clapper_svg() -> str:
    """Bone clapper with an Ink keyline: a ring at the hinge, a tapering shaft, a heavy ball."""
    px, py = CLAPPER_PIVOT
    bx, by = px, py + HEART_BALL
    shaft = f"M {f(px - 6)} {f(py + 4)} L {f(px + 6)} {f(py + 4)} L {f(px + 9)} {f(by - 12)} L {f(px - 9)} {f(by - 12)} Z"
    body = (f'<path d="{shaft}" fill="url(#shaft)" stroke="{INK}" stroke-width="5" stroke-linejoin="round"/>'
            f'<path d="M {f(px - 11)} 2.5 L {f(px + 11)} 2.5 L {f(px + 9)} 13 L {f(px - 9)} 13 Z" fill="{BONE}" stroke="{INK}" stroke-width="5" stroke-linejoin="round"/>'
            f'<circle cx="{f(bx)}" cy="{f(by)}" r="{f(HEART_BALL_R)}" fill="url(#lit)" stroke="{INK}" stroke-width="5"/>'
            f'<path d="M {f(bx - 12)} {f(by + 6)} Q {f(bx)} {f(by + 13)} {f(bx + 12)} {f(by + 6)}" stroke="#6E6656" stroke-width="3" fill="none"/>')
    return svg(*CLAPPER_SIZE, f'<g filter="url(#grain)">{body}</g>', GRAIN + LIT)


def star(cx: float, cy: float, r: float, points: int, inner: float, turn: float = 0) -> str:
    pts = []
    for i in range(points * 2):
        a = math.radians(i * 180 / points + turn)
        rr = r if i % 2 == 0 else r * inner
        pts.append(f"{f(cx + rr * math.cos(a))},{f(cy + rr * math.sin(a))}")
    return " ".join(pts)


def strike_svg(side: str, frame: int) -> str:
    """A flash where the ball meets the rim. side 'l' = ball on the left rim (+35 degrees), 'r' = right (-35)."""
    px, py = CLAPPER_PIVOT
    sgn = -1 if side == "l" else 1
    a = math.radians(HEART_RIM_DEG)
    bx, by = px + sgn * HEART_BALL * math.sin(a), py + HEART_BALL * math.cos(a)
    cx, cy = bx + sgn * HEART_BALL_R, by          # contact point on the rim
    k = [1.0, 0.6, 0.3][frame]
    parts = []
    # the ball lights up
    parts.append(f'<circle cx="{f(bx)}" cy="{f(by)}" r="{f(HEART_BALL_R + 4)}" fill="{WHITE}" opacity="{f(0.85 * k)}"/>')
    # a bright stroke along the rim, above and below the contact point
    parts.append(f'<path d="M {f(cx + sgn * 4)} {f(cy - 30 * (0.6 + k))} Q {f(cx + sgn * 10)} {f(cy)} {f(cx + sgn * 4)} {f(cy + 26 * (0.6 + k))}" '
                 f'stroke="{LAMP}" stroke-width="{f(10 * k + 3)}" fill="none" stroke-linecap="round" opacity="{f(min(1, 0.5 + k))}"/>')
    # the strike star and sparks thrown back off the rim
    if frame < 2:
        parts.append(f'<polygon points="{star(cx, cy, 30 * (1.2 - 0.4 * frame), 8, 0.38, 11)}" fill="{WHITE}" stroke="{INK}" stroke-width="3" stroke-linejoin="round" opacity="{f(0.6 + 0.4 * k)}"/>')
        for i, deg in enumerate((-50, -20, 10, 40)):
            d = math.radians(deg)
            r0, r1 = 26 + 10 * frame, 46 + 16 * frame
            dx, dy = -sgn * math.cos(d), math.sin(d)
            parts.append(f'<path d="M {f(cx + dx * r0)} {f(cy + dy * r0)} L {f(cx + dx * r1)} {f(cy + dy * r1)}" stroke="{BONE}" stroke-width="{f(5 - frame * 2)}" stroke-linecap="round"/>')
    # an outgoing ring
    parts.append(f'<circle cx="{f(cx)}" cy="{f(cy)}" r="{f(14 + 18 * frame)}" fill="none" stroke="{BONE}" stroke-width="{f(6 - 2 * frame)}" opacity="{f(0.9 * k)}"/>')
    return svg(*CLAPPER_SIZE, "".join(parts))


def strike_frames_tres(side: str) -> str:
    ext = "\n".join(f'[ext_resource type="Texture2D" path="res://{SPR}/clapper_strike_{side}_{i}.png" id="{i + 1}"]'
                    for i in range(STRIKE_FRAMES))
    frames = ", ".join(f'{{\n"duration": 1.0,\n"texture": ExtResource("{i + 1}")\n}}' for i in range(STRIKE_FRAMES))
    return (f'[gd_resource type="SpriteFrames" load_steps={STRIKE_FRAMES + 1} format=3]\n\n{ext}\n\n[resource]\n'
            f'animations = [{{\n"frames": [{frames}],\n"loop": false,\n"name": &"default",\n"speed": {STRIKE_FPS}\n}}]\n')


# ------------------------------------------------------------------ HUD icons (SVG, 1x, no filters)

def icon_bell_svg() -> str:
    """A bell outline, open at the front; the clapper icon hangs from ICON_PIVOT and meets the walls at 35 degrees."""
    hx, hy = ICON_PIVOT
    d = (f"M {hx - 7} {hy - 4} C {hx - 15} {hy - 4} {hx - 19} {hy + 4} {hx - 20} {hy + 12} "
         f"L {hx - 20.8} {hy + 21} Q {hx - 21} {hy + 27} {hx - 21} {hy + 31} L {hx + 21} {hy + 31} "
         f"Q {hx + 21} {hy + 27} {hx + 20.8} {hy + 21} L {hx + 20} {hy + 12} C {hx + 19} {hy + 4} {hx + 15} {hy - 4} {hx + 7} {hy - 4} Z")
    body = (f'<path d="{d}" fill="{INK}" fill-opacity="0.6" stroke="{INK}" stroke-width="6" stroke-linejoin="round"/>'
            f'<path d="{d}" fill="none" stroke="{BONE}" stroke-width="3" stroke-linejoin="round"/>'
            f'<rect x="{hx - 4}" y="{hy - 8}" width="8" height="5" rx="1.5" fill="{BONE}" stroke="{INK}" stroke-width="1.5"/>'
            f'<circle cx="{hx}" cy="{hy}" r="2.5" fill="{INK}"/>')
    return svg(ICON, ICON, body)


def icon_clapper_svg() -> str:
    """The icon's clapper alone, hanging from the top centre of its own small canvas."""
    w, h = ICON_CLAPPER
    hx = w / 2
    by = ICON_BALL
    body = (f'<path d="M {f(hx)} 2 L {f(hx)} {f(by - 3)}" stroke="{INK}" stroke-width="5.5" stroke-linecap="round"/>'
            f'<path d="M {f(hx)} 2 L {f(hx)} {f(by - 3)}" stroke="{BONE}" stroke-width="2.5" stroke-linecap="round"/>'
            f'<circle cx="{f(hx)}" cy="{f(by)}" r="{f(ICON_BALL_R)}" fill="{BONE}" stroke="{INK}" stroke-width="2"/>')
    return svg(w, h, body)


# ------------------------------------------------------------------ the strike sound

CITY_BELL_HZ = 196.0                       # gen_sfx.py bell_toll
GLOAM_HZ = CITY_BELL_HZ * 2 ** (-0.5 / 12)  # a quarter-tone flat


def strike(freq: float, crack_ratio: float, seed: int) -> np.ndarray:
    """A cracked, off-key toll with a hard clack at sample 0: the clapper hitting the rim."""
    rng = np.random.default_rng(seed)
    d = 1.6
    t = S.t_(d)
    n = len(t)
    clack = rng.uniform(-1, 1, n) * np.exp(-t * 90)                # metal-on-metal, full level at sample 0
    clack = S.lowpass(clack, 0.5)
    parts = ((0.5, .55), (1, 1), (1.17, .5), (1.47, .3), (2.03, .35), (2.71, .15))
    toll = sum(a * np.sin(2 * np.pi * freq * r * t + 0.4 * r) * np.exp(-t * 2.6 * (0.6 + r * 0.3)) for r, a in parts)
    # the crack: an inharmonic partial that buzzes against itself
    buzz = np.sin(2 * np.pi * freq * crack_ratio * t) * (0.55 + 0.45 * np.sign(np.sin(2 * np.pi * 37 * t))) * np.exp(-t * 5.5)
    gurgle = S.lowpass(rng.uniform(-1, 1, n), 0.04) * (0.5 + 0.5 * np.sin(2 * np.pi * 6 * t)) * np.exp(-t * 3) * np.minimum(t / 0.05, 1)
    out = 0.9 * clack + toll + 0.45 * buzz + 0.5 * gurgle
    return out


SOUNDS = {  # name: (fundamental, crack partial ratio, seed). Left rings a shade lower than right.
    "bosses/old_gloam_clapper_strike": (GLOAM_HZ, 2.37, 71),
    "bosses/old_gloam_clapper_strike_l": (GLOAM_HZ * 2 ** (-0.15 / 12), 2.31, 72),
    "bosses/old_gloam_clapper_strike_r": (GLOAM_HZ * 2 ** (0.15 / 12), 2.43, 73),
}
STRIKE_PEAK_DB = -4.0  # 3 dB under the city Bell toll (-1 dBFS)


def main() -> None:
    TMP.mkdir(parents=True, exist_ok=True)
    jobs = []
    w, h = CLAPPER_SIZE

    def job(name: str, text: str) -> None:
        src = TMP / f"{name}.svg"
        src.write_text(text)
        jobs.append({"in": str(src), "out": str(ROOT / SPR / f"{name}.png"), "w": w, "h": h})

    job("clapper", clapper_svg())
    for side in ("l", "r"):
        for i in range(STRIKE_FRAMES):
            job(f"clapper_strike_{side}_{i}", strike_svg(side, i))
        (ROOT / SPR / f"clapper_strike_{side}.tres").write_text(strike_frames_tres(side))
    (TMP / "jobs.json").write_text(json.dumps(jobs))
    write("assets/ui/hud/gloam_clapper_icon.svg", icon_bell_svg())
    write("assets/ui/hud/gloam_clapper_icon_clapper.svg", icon_clapper_svg())
    for name, (freq, crack, seed) in SOUNDS.items():
        S.save(name, strike(freq, crack, seed), STRIKE_PEAK_DB)
    print(f"{len(jobs)} clapper frame jobs written to {TMP / 'jobs.json'}, 2 HUD icons and {len(SOUNDS)} sounds written")


if __name__ == "__main__":
    main()
