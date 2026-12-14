"""Projectiles: bodies, path chevrons and sounds (art guide section 28).

Run: python3 tools/art/gen_projectiles.py              (bodies rendered to PNG, SpriteFrames, path SVGs, sounds, mockup HTML)
     python3 tools/art/gen_projectiles.py --render     (also renders the mockup PNG with node tools/art/render.js)
     python3 tools/art/gen_projectiles.py --no-bodies  (skips rendering the body PNGs; needs them to exist already)

- Bodies: res://assets/sprites/projectiles/<id>/<id>_<anim>_<i>.png, 192 x 192
  at 2x (draw at 0.5), the body's centre at the canvas centre (96, 96) and
  facing east (+x): rotate the node to the shot's facing. Animations, in
  <id>_frames.tres: idle (2 frames, 4 fps, loop: the wobble) and lunge
  (2 frames over 0.15 s, once: the hop on each step). Ids are the projectile
  ids of art guide section 28 (AssetLookup.PROJECTILE_IDS). round_shot_chain
  is the Hermit Carronade's Chain Shot (two balls one hex apart, 192 x 448,
  pivot (96, 224) halfway between them). The ember has a white rim layer,
  ember_rim_<anim>_<i>.png in ember_rim_frames.tres, drawn over the body and
  tinted with the player colour. Painted with the card-art paint filter, so
  they are PNG, not SVG.
- Path pieces: res://assets/ui/projectiles/path_<owner>_<piece>.svg, 256 x 296
  hex canvas at 2x like the telegraphs, centred on the hex. Owner monster
  (Aimed orange with its diagonal hatch) or hero (white, tinted with the
  player colour). Pieces: straight, turn_left (leaves towards the facing turned
  60 degrees anticlockwise), turn_right, end (last hex; on the hero's end ring
  draw the player's shape mark, ui/icons/player_mark_<mark>.svg). All face east.
- Sounds: res://assets/sfx/projectiles/, 44.1 kHz 16-bit mono WAV:
  step_tick_monster, step_tick_hero (-15 dBFS peak, under the music),
  front_warning, clash and <id>_launch/_hit/_wall/_fizzle (-3 dBFS peak).
  Each projectile sound is under 0.4 s; clash under 0.6 s. Fixed seeds.
- Mockup: docs/art/mockups/projectiles.html (+ .png with --render).
"""
from __future__ import annotations

import json
import math
import subprocess
import sys
import wave

import numpy as np

import gen_sfx as S
from svgkit import BONE, BRASS, BRASS_LIGHT, INK, ROOT, f, svg_doc, write

IDS = ["bilge_gob", "corpse_light", "round_shot", "ember", "clinker", "drift_log"]
BODIES = IDS + ["round_shot_chain"]
RIMS = ["ember"]
OWNER = {"bilge_gob": "monster", "corpse_light": "monster", "round_shot": "monster", "ember": "hero", "clinker": "hero", "drift_log": "hero"}
SPRITE_DIR = "assets/sprites/projectiles"
PATH_DIR = "assets/ui/projectiles"
SFX_DIR = "assets/sfx/projectiles"
TMP = "/tmp/bb_projectiles"
BODY = 192
CHAIN_H = 448
AIMED = "#FC6E0A"
AIMED_DARK = "#7A2E00"
SOUND_KINDS = ["launch", "hit", "wall", "fizzle"]
SFX_LIMIT = 0.4
CLASH_LIMIT = 0.6
# anim -> (frames, fps, loop). The lunge's 2 frames last 0.15 s.
ANIMS = {"idle": (2, 4.0, True), "lunge": (2, round(2 / 0.15, 3), False)}
# (frame key) -> (tail wobble, dx, sx, sy)
FRAMES = {("idle", 0): (0.0, 0, 1.0, 1.0), ("idle", 1): (1.0, 0, 1.04, 0.96),
          ("lunge", 0): (2.0, 10, 1.16, 0.88), ("lunge", 1): (-1.0, 4, 0.92, 1.08)}


# ---------------------------------------------------------------- bodies (drawn around (0, 0), front at +x)

def bilge_gob(w: float) -> tuple[str, str]:
    defs = ('<radialGradient id="gob" cx="0.62" cy="0.36" r="0.75"><stop offset="0" stop-color="#4E7A4A"/>'
            '<stop offset="0.45" stop-color="#1E3A24"/><stop offset="1" stop-color="#08120C"/></radialGradient>')
    t = 10 * w
    tail = (f'<path d="M 4 -24 C -30 -22 -52 {f(-6 + t * .4)} -74 {f(2 + t * .6)} C -50 {f(10 + t * .3)} -30 22 4 24 Z" fill="url(#gob)"/>'
            f'<path d="M -20 18 C -21 26 -18 34 -16 36 C -13 33 -12 26 -14 18 Z" fill="#14281A"/>'
            f'<circle cx="{f(-40 + t)}" cy="{f(22 + abs(t) * .4)}" r="5" fill="#1E3A24"/>'
            f'<circle cx="{f(-58 + t * 1.4)}" cy="{f(12 + abs(t) * .3)}" r="3.5" fill="#1E3A24"/>')
    body = ('<ellipse cx="8" cy="0" rx="34" ry="29" fill="url(#gob)"/>'
            '<ellipse cx="16" cy="-12" rx="12" ry="6" fill="#DDEFD0" opacity="0.75" transform="rotate(-18 16 -12)"/>'
            '<circle cx="30" cy="2" r="3" fill="#DDEFD0" opacity="0.6"/>'
            '<path d="M -10 20 C 0 28 20 28 32 16" fill="none" stroke="#6FA84F" stroke-width="3" opacity="0.6"/>')
    return defs, tail + body


def corpse_light(w: float) -> tuple[str, str]:
    defs = ('<radialGradient id="wisp" cx="0.55" cy="0.5" r="0.55"><stop offset="0" stop-color="#FFFFFF" stop-opacity="0.95"/>'
            '<stop offset="0.5" stop-color="#CFEAF7" stop-opacity="0.85"/><stop offset="1" stop-color="#7FB4D6" stop-opacity="0"/></radialGradient>'
            '<linearGradient id="curl" x1="1" y1="0" x2="0" y2="0"><stop offset="0" stop-color="#E4F4FB" stop-opacity="0.85"/>'
            '<stop offset="1" stop-color="#9FCBE6" stop-opacity="0"/></linearGradient>')
    t = 12 * w
    tail = (f'<path d="M 0 -14 C -30 -22 -48 {f(-30 + t)} -66 {f(-14 + t)} C -78 {f(-4 + t)} -70 {f(12 + t)} -58 {f(8 + t * .6)} '
            f'C -46 {f(4 + t * .4)} -40 18 0 16 Z" fill="url(#curl)"/>')
    body = ('<circle cx="6" cy="0" r="40" fill="url(#wisp)"/>'
            '<circle cx="8" cy="0" r="22" fill="#F4FBFF" opacity="0.8"/>'
            # a faint face
            '<ellipse cx="16" cy="-7" rx="3.2" ry="4.5" fill="#4A6A8A" opacity="0.55"/><ellipse cx="4" cy="-6" rx="3" ry="4.2" fill="#4A6A8A" opacity="0.55"/>'
            '<path d="M 2 8 C 6 13 14 13 18 8" fill="none" stroke="#4A6A8A" stroke-width="2.5" stroke-linecap="round" opacity="0.5"/>')
    return defs, f'<g opacity="0.88">{tail}{body}</g>'


def _barnacles(cx: float, cy: float) -> str:
    out = ""
    for x, y, r in ((-14, -16, 6), (8, -22, 5), (18, 12, 6), (-6, 18, 4.5), (-20, 4, 4)):
        out += (f'<circle cx="{f(cx + x)}" cy="{f(cy + y)}" r="{r}" fill="#CFC6B0" stroke="#2A2620" stroke-width="1.5"/>'
                f'<circle cx="{f(cx + x)}" cy="{f(cy + y)}" r="{f(r * .45)}" fill="#3A342A"/>')
    return out


def _ball(cx: float, cy: float) -> str:
    return (f'<circle cx="{f(cx)}" cy="{f(cy)}" r="31" fill="url(#iron)" stroke="#121316" stroke-width="2"/>'
            f'<ellipse cx="{f(cx + 8)}" cy="{f(cy - 12)}" rx="10" ry="6" fill="#C9CED6" opacity="0.55" transform="rotate(-25 {f(cx + 8)} {f(cy - 12)})"/>'
            + _barnacles(cx, cy))


IRON_DEFS = ('<radialGradient id="iron" cx="0.62" cy="0.35" r="0.8"><stop offset="0" stop-color="#9AA0A8"/>'
             '<stop offset="0.5" stop-color="#4A4D54"/><stop offset="1" stop-color="#1C1D21"/></radialGradient>')


def _smoke(w: float, cy: float = 0) -> str:
    t = 6 * w
    out = ""
    for k, (x, y, r, o) in enumerate(((-38, -4, 16, .55), (-58, 4, 13, .4), (-74, -6, 10, .28))):
        out += f'<circle cx="{f(x - abs(t) * (k + 1) * .5)}" cy="{f(cy + y + t * (1 if k % 2 else -1))}" r="{r}" fill="#9A9CA2" opacity="{o}"/>'
    return out


def round_shot(w: float) -> tuple[str, str]:
    return IRON_DEFS, _smoke(w) + _ball(6, 0)


def round_shot_chain(w: float) -> tuple[str, str]:
    half = 128  # one hex apart at 2x
    sag = -70 - 10 * w
    links = ""
    for k in range(1, 18):
        u = k / 18
        y = -half + 2 * half * u
        x = sag * 4 * u * (1 - u)
        ang = math.degrees(math.atan2(2 * half, sag * 4 * (1 - 2 * u)))
        links += (f'<ellipse cx="{f(x)}" cy="{f(y)}" rx="9" ry="5" fill="none" stroke="#121316" stroke-width="5" transform="rotate({f(ang)} {f(x)} {f(y)})"/>'
                  f'<ellipse cx="{f(x)}" cy="{f(y)}" rx="9" ry="5" fill="none" stroke="#7A7E86" stroke-width="2.5" transform="rotate({f(ang)} {f(x)} {f(y)})"/>')
    return IRON_DEFS, _smoke(w, -half) + _smoke(w, half) + links + _ball(6, -half) + _ball(6, half)


def ember(w: float) -> tuple[str, str]:
    defs = ('<radialGradient id="emb" cx="0.55" cy="0.5" r="0.5"><stop offset="0" stop-color="#FFFFFF"/>'
            '<stop offset="0.45" stop-color="#FFF1C8"/><stop offset="0.75" stop-color="#F8AF3E"/><stop offset="1" stop-color="#C9701E" stop-opacity="0"/></radialGradient>')
    t = 8 * w
    sparks = ""
    for k, (x, y, l) in enumerate(((-34, -14, 16), (-46, 8, 12), (-62, -4, 10), (-28, 20, 10), (-54, -20, 8))):
        dy = t * (1 if k % 2 else -1) * .5
        sparks += f'<line x1="{f(x)}" y1="{f(y + dy)}" x2="{f(x - l)}" y2="{f(y + dy)}" stroke="#FFD27A" stroke-width="3" stroke-linecap="round"/>'
    body = ('<circle cx="6" cy="0" r="34" fill="url(#emb)"/>'
            '<circle cx="8" cy="0" r="16" fill="#FFFFFF"/>')
    return defs, sparks + body


def ember_rim(w: float) -> tuple[str, str]:
    """The ember's rim, white, tinted at draw time with the player colour."""
    return "", ('<circle cx="6" cy="0" r="24" fill="none" stroke="#FFFFFF" stroke-width="7" opacity="0.95"/>'
                '<circle cx="6" cy="0" r="30" fill="none" stroke="#FFFFFF" stroke-width="2" opacity="0.6"/>')


def clinker(w: float) -> tuple[str, str]:
    defs = ('<radialGradient id="slag" cx="0.55" cy="0.45" r="0.6"><stop offset="0" stop-color="#FFFFFF"/>'
            '<stop offset="0.4" stop-color="#FFE7A8"/><stop offset="0.75" stop-color="#F08A2A"/><stop offset="1" stop-color="#6A2A10"/></radialGradient>')
    rot = 25 * w
    pts = [(34, -4), (24, -24), (2, -30), (-20, -22), (-30, 0), (-22, 22), (0, 30), (22, 24)]
    poly = " ".join(f"{x},{y}" for x, y in pts)
    t = 5 * w
    shimmer = "".join(f'<path d="M {f(-36 - k * 14)} {f(-22 + k * 4)} c -6 {f(8 + t)} 6 {f(16 - t)} 0 {f(26)} c -6 8 6 14 0 20" fill="none" '
                      f'stroke="#FFE7A8" stroke-width="2.5" opacity="{f(.45 - k * .12)}"/>' for k in range(3))
    body = (f'<g transform="translate(6 0) rotate({f(rot)})"><polygon points="{poly}" fill="url(#slag)" stroke="#3A1608" stroke-width="3" stroke-linejoin="round"/>'
            '<path d="M -14 -8 L -2 -2 L 4 -14 M 8 6 L 18 14 M -6 12 L 2 4" fill="none" stroke="#7A3010" stroke-width="3" stroke-linecap="round"/></g>')
    return defs, shimmer + body


def drift_log(w: float) -> tuple[str, str]:
    defs = ('<linearGradient id="bark" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#8A6A48"/>'
            '<stop offset="0.5" stop-color="#5A3E26"/><stop offset="1" stop-color="#2E1E12"/></linearGradient>')
    rot = 18 * w
    t = 8 * w
    rope = (f'<path d="M -30 4 C -44 {f(10 + t)} -52 {f(-6 - t)} -70 {f(2 + t * .5)}" fill="none" stroke="#2A2014" stroke-width="7" stroke-linecap="round"/>'
            f'<path d="M -30 4 C -44 {f(10 + t)} -52 {f(-6 - t)} -70 {f(2 + t * .5)}" fill="none" stroke="#C9B48A" stroke-width="4" stroke-linecap="round" stroke-dasharray="5 3"/>')
    body = (f'<g transform="rotate({f(rot)})"><rect x="-34" y="-17" width="64" height="34" rx="12" fill="url(#bark)" stroke="#1E140C" stroke-width="2.5"/>'
            '<path d="M -26 -8 L 14 -10 M -20 6 L 20 8" stroke="#3A2818" stroke-width="2.5" stroke-linecap="round"/>'
            '<path d="M -28 -13 L 20 -14" stroke="#A9C3C4" stroke-width="2.5" opacity="0.55" stroke-linecap="round"/>'
            '<ellipse cx="30" cy="0" rx="9" ry="17" fill="#B09068" stroke="#1E140C" stroke-width="2.5"/>'
            '<ellipse cx="30" cy="0" rx="5" ry="10" fill="none" stroke="#7A5A38" stroke-width="2"/>'
            '<circle cx="30" cy="0" r="2" fill="#7A5A38"/></g>')
    return defs, rope + body


PAINTERS = {"bilge_gob": bilge_gob, "corpse_light": corpse_light, "round_shot": round_shot, "round_shot_chain": round_shot_chain,
            "ember": ember, "ember_rim": ember_rim, "clinker": clinker, "drift_log": drift_log}
# The halo each body gets for contrast on cobbles and canal water (section 28 colour check).
HALO = {"bilge_gob": "#B8D8A8", "corpse_light": "#DDEFF8", "round_shot": "#D8D2C2", "round_shot_chain": "#D8D2C2",
        "ember": "#FFE7A8", "clinker": "#FFE7A8", "drift_log": "#D8C8A8"}


def body_svg(key: str, anim: str, i: int, seed: int) -> str:
    w, dx, sx, sy = FRAMES[(anim, i)]
    defs, art = PAINTERS[key](w)
    h = CHAIN_H if key == "round_shot_chain" else BODY
    cx, cy = BODY / 2, h / 2
    g = f'translate({f(cx + dx)} {f(cy)}) scale({f(sx)} {f(sy)})'
    if key == "ember_rim":
        return svg_doc(BODY, h, f'<g transform="{g}">{art}</g>', defs)
    filt = (f'<filter id="paint" x="-10%" y="-10%" width="120%" height="120%">'
            f'<feTurbulence type="fractalNoise" baseFrequency="0.05" numOctaves="2" seed="{seed}" result="n"/>'
            f'<feDisplacementMap in="SourceGraphic" in2="n" scale="3" xChannelSelector="R" yChannelSelector="G" result="d"/>'
            f'<feTurbulence type="fractalNoise" baseFrequency="0.6" numOctaves="2" seed="{seed}" result="g"/>'
            f'<feColorMatrix in="g" type="matrix" values="0 0 0 0 0.05  0 0 0 0 0.05  0 0 0 0 0.08  0 0 0 -1.8 1.0" result="ga"/>'
            f'<feComposite in="ga" in2="d" operator="in" result="grain"/><feComposite in="grain" in2="d" operator="over"/></filter>'
            f'<filter id="halo" x="-20%" y="-20%" width="140%" height="140%">'
            f'<feMorphology in="SourceAlpha" operator="dilate" radius="3" result="m"/>'
            f'<feFlood flood-color="{HALO[key]}" flood-opacity="0.75"/><feComposite in2="m" operator="in" result="h"/>'
            f'<feGaussianBlur in="h" stdDeviation="1.2"/></filter>')
    return svg_doc(BODY, h, f'<g transform="{g}"><g filter="url(#halo)">{art}</g><g filter="url(#paint)">{art}</g></g>', defs + filt)


def frame_name(key: str, anim: str, i: int) -> str:
    owner = "ember" if key == "ember_rim" else key
    return f"{SPRITE_DIR}/{owner}/{key}_{anim}_{i}.png"


def body_jobs() -> list[dict]:
    from pathlib import Path
    tmp = Path(TMP)
    tmp.mkdir(parents=True, exist_ok=True)
    jobs = []
    for k, key in enumerate(BODIES + [f"{r}_rim" for r in RIMS]):
        h = CHAIN_H if key == "round_shot_chain" else BODY
        for anim, (n, _, _) in ANIMS.items():
            for i in range(n):
                src = tmp / f"{key}_{anim}_{i}.svg"
                src.write_text(body_svg(key, anim, i, 40 + k))
                jobs.append({"in": str(src), "out": str(ROOT / frame_name(key, anim, i)), "w": BODY, "h": h})
    return jobs


def frames_tres(key: str) -> str:
    ext, anims, idx = [], [], 1
    for anim, (n, fps, loop) in ANIMS.items():
        frames = []
        for i in range(n):
            ext.append(f'[ext_resource type="Texture2D" path="res://{frame_name(key, anim, i)}" id="{idx}"]')
            frames.append(f'{{\n"duration": 1.0,\n"texture": ExtResource("{idx}")\n}}')
            idx += 1
        anims.append(f'{{\n"frames": [{", ".join(frames)}],\n"loop": {"true" if loop else "false"},\n"name": &"{anim}",\n"speed": {fps:g}\n}}')
    return (f'[gd_resource type="SpriteFrames" load_steps={idx} format=3]\n\n' + "\n".join(ext)
            + "\n\n[resource]\nanimations = [" + ", ".join(anims) + "]\n")


# ---------------------------------------------------------------- path pieces (256 x 296 hex canvas, facing east)

HX, HY = 128, 148
CHEV = [(-14, -24), (-1, -24), (19, 0), (-1, 24), (-14, 24), (6, 0)]


def _chev_pts(x: float, y: float, deg: float, s: float = 1.0) -> str:
    a = math.radians(deg)
    out = []
    for px, py in CHEV:
        px, py = px * s, py * s
        out.append(f"{f(HX + x + px * math.cos(a) - py * math.sin(a))},{f(HY + y + px * math.sin(a) + py * math.cos(a))}")
    return " ".join(out)


def _chevrons(owner: str, placed: list[tuple[float, float, float]], spine: str) -> str:
    pts = [_chev_pts(*p) for p in placed]
    if owner == "monster":
        clip = "".join(f'<polygon points="{p}"/>' for p in pts)
        hatch = "".join(f'<line x1="{x}" y1="296" x2="{x + 296}" y2="0"/>' for x in range(-300, 260, 9))
        return (f'<defs><clipPath id="ch">{clip}</clipPath></defs>'
                f'<path d="{spine}" fill="none" stroke="{INK}" stroke-width="7" stroke-linecap="round" opacity="0.6"/>'
                f'<path d="{spine}" fill="none" stroke="{AIMED}" stroke-width="3" stroke-linecap="round" opacity="0.7"/>'
                + "".join(f'<polygon points="{p}" fill="{AIMED}" stroke="{INK}" stroke-width="5" stroke-linejoin="round"/>' for p in pts)
                + "".join(f'<polygon points="{p}" fill="{AIMED}"/>' for p in pts)
                + f'<g clip-path="url(#ch)" stroke="{AIMED_DARK}" stroke-width="3">{hatch}</g>')
    return (f'<path d="{spine}" fill="none" stroke="{INK}" stroke-width="7" stroke-linecap="round" opacity="0.6"/>'
            f'<path d="{spine}" fill="none" stroke="#FFFFFF" stroke-width="3" stroke-linecap="round" opacity="0.75"/>'
            + "".join(f'<polygon points="{p}" fill="#FFFFFF" stroke="{INK}" stroke-width="5" stroke-linejoin="round"/>' for p in pts)
            + "".join(f'<polygon points="{p}" fill="#FFFFFF"/>' for p in pts))


def path_svg(owner: str, piece: str) -> str:
    if piece == "straight":
        body = _chevrons(owner, [(-64, 0, 0), (64, 0, 0)], f"M 0 {HY} L 256 {HY}")
    elif piece in ("turn_left", "turn_right"):
        sgn = -1 if piece == "turn_left" else 1
        ex, ey = 64 * math.cos(math.radians(60)), sgn * 64 * math.sin(math.radians(60))
        edge = (HX + 128 * math.cos(math.radians(60)), HY + sgn * 128 * math.sin(math.radians(60)))
        spine = f"M 0 {HY} L {HX} {HY} L {f(edge[0])} {f(edge[1])}"
        body = _chevrons(owner, [(-64, 0, 0), (0, 0, sgn * 30), (ex, ey, sgn * 60)], spine)
    else:  # end: the line stops here
        if owner == "monster":
            body = _chevrons(owner, [(-64, 0, 0)], f"M 0 {HY} L {HX} {HY}")
            body += (f'<rect x="{HX - 6}" y="{HY - 30}" width="14" height="60" rx="4" fill="{AIMED}" stroke="{INK}" stroke-width="4"/>')
        else:
            body = _chevrons(owner, [(-64, 0, 0)], f"M 0 {HY} L {HX - 30} {HY}")
            body += (f'<circle cx="{HX}" cy="{HY}" r="30" fill="none" stroke="{INK}" stroke-width="10"/>'
                     f'<circle cx="{HX}" cy="{HY}" r="30" fill="none" stroke="#FFFFFF" stroke-width="5"/>')
    return svg_doc(256, 296, body)


# ---------------------------------------------------------------- sounds

SR = S.SR
_rng = np.random.default_rng(2814)


def n(d: float) -> np.ndarray:
    return _rng.uniform(-1, 1, int(SR * d))


def t(d: float) -> np.ndarray:
    return np.arange(int(SR * d)) / SR


def band(x: np.ndarray, lo: float, hi: float) -> np.ndarray:
    """Rough band-pass: difference of two one-pole low-passes."""
    return S.lowpass(x, hi) - S.lowpass(x, lo)


def env(d: float, a: float, dec: float) -> np.ndarray:
    return S.env(d, a, dec)


def tone(freq: float, d: float, dec: float) -> np.ndarray:
    return np.sin(2 * np.pi * freq * t(d)) * env(d, 0.002, dec)


def drop(f0: float, f1: float, d: float, dec: float) -> np.ndarray:
    return S.sweep(f0, f1, d) * env(d, 0.003, dec)


def crackle(d: float, rate: float, dec: float) -> np.ndarray:
    out = np.zeros(int(SR * d))
    for _ in range(int(rate * d)):
        i = int(_rng.uniform(0, len(out) - 200))
        out[i:i + 60] += _rng.uniform(-1, 1, 60) * np.exp(-np.arange(60) / 12)
    return out * env(d, 0.002, dec)


def mix(total: float, parts) -> np.ndarray:
    return S.mixdown(total, parts)


def sounds() -> dict[str, np.ndarray]:
    out: dict[str, np.ndarray] = {}
    # Step ticks: one per step for every projectile stepping. Monster: low and woody; hero: higher and glassy.
    out["step_tick_monster"] = mix(0.08, [(tone(320, 0.06, 90), 0, 0.8), (band(n(0.02), 0.08, 0.3) * env(0.02, 0.0005, 300), 0, 0.5)])
    out["step_tick_hero"] = mix(0.1, [(S.bell(1760, 0.09, 60, ((1, 1), (2.7, .3))), 0, 0.8), (np.diff(n(0.006), prepend=0) * env(0.006, 0.0003, 800), 0, 0.3)])
    # Front-hex warning: a short rising tick over the last 0.5 s, on the threatened hero's layer.
    ticks = [(S.bell(900 * 2 ** (k / 6), 0.06, 70, ((1, 1), (2, .3))), k * 0.12, 0.6 + k * 0.1) for k in range(4)]
    out["front_warning"] = mix(0.48, ticks + [(drop(600, 1400, 0.46, 3) * 0.2, 0, 0.6)])
    # Clash: a bright double impact with a ring-out, for everyone.
    out["clash"] = mix(0.56, [(band(n(0.05), 0.05, 0.6) * env(0.05, 0.0005, 80), 0, 1.0), (S.thud(140, 0.2, 18), 0, 0.8),
                              (band(n(0.05), 0.05, 0.6) * env(0.05, 0.0005, 80), 0.06, 0.9), (S.thud(110, 0.2, 18), 0.06, 0.7),
                              (S.bell(1480, 0.48, 7, ((1, 1), (2.4, .5), (3.9, .3), (6.1, .15))), 0.06, 0.55)])

    # bilge_gob: wet canal sludge.
    out["bilge_gob_launch"] = mix(0.3, [(band(n(0.12), 0.02, 0.25) * env(0.12, 0.004, 30), 0, 0.9), (drop(260, 90, 0.18, 14), 0.01, 0.6)])
    out["bilge_gob_hit"] = mix(0.32, [(band(n(0.08), 0.03, 0.4) * env(0.08, 0.001, 45), 0, 1.0), (S.thud(110, 0.2, 20), 0, 0.7),
                                      (drop(500, 200, 0.05, 40), 0.12, 0.25), (drop(450, 180, 0.05, 40), 0.2, 0.2)])
    out["bilge_gob_wall"] = mix(0.34, [(band(n(0.1), 0.02, 0.3) * env(0.1, 0.001, 35), 0, 1.0), (S.thud(90, 0.16, 26), 0, 0.5),
                                       (drop(700, 300, 0.04, 50), 0.16, 0.3), (drop(650, 260, 0.04, 50), 0.25, 0.25), (drop(600, 240, 0.04, 50), 0.31, 0.2)])
    out["bilge_gob_fizzle"] = mix(0.36, [(drop(420, 160, 0.06, 35), 0, 0.6), (drop(380, 150, 0.06, 35), 0.1, 0.5),
                                         (band(n(0.2), 0.02, 0.2) * env(0.2, 0.01, 18), 0.12, 0.5)])
    # corpse_light: a breathy wisp.
    out["corpse_light_launch"] = mix(0.36, [(band(n(0.34), 0.1, 0.5) * np.sin(np.pi * t(0.34) / 0.34), 0, 0.5), (drop(700, 1100, 0.3, 6) * 0.5, 0.02, 0.7)])
    out["corpse_light_hit"] = mix(0.34, [(S.bell(1240, 0.3, 14, ((1, 1), (2.1, .4), (3.3, .2))), 0, 0.8), (band(n(0.2), 0.1, 0.5) * env(0.2, 0.002, 18), 0, 0.5)])
    out["corpse_light_wall"] = mix(0.3, [(S.bell(980, 0.25, 22, ((1, 1), (2.6, .3))), 0, 0.7), (band(n(0.06), 0.1, 0.6) * env(0.06, 0.001, 60), 0, 0.5)])
    out["corpse_light_fizzle"] = mix(0.38, [(drop(1100, 380, 0.36, 7), 0, 0.7), (band(n(0.36), 0.1, 0.5) * env(0.36, 0.01, 9), 0, 0.35)])
    # round_shot: barnacled iron.
    out["round_shot_launch"] = mix(0.38, [(S.thud(90, 0.36, 9), 0, 1.0), (S.lowpass(n(0.3), 0.08) * env(0.3, 0.002, 12), 0, 0.9),
                                          (band(n(0.04), 0.1, 0.6) * env(0.04, 0.0005, 90), 0, 0.5)])
    out["round_shot_hit"] = mix(0.34, [(S.thud(120, 0.3, 14), 0, 1.0), (band(n(0.06), 0.04, 0.4) * env(0.06, 0.0005, 60), 0, 0.6)])
    out["round_shot_wall"] = mix(0.38, [(S.thud(100, 0.3, 14), 0, 0.9), (S.bell(420, 0.34, 12, ((1, 1), (2.3, .5), (3.7, .3))), 0, 0.5),
                                        (crackle(0.25, 60, 10), 0.02, 0.35)])
    out["round_shot_fizzle"] = mix(0.38, [(S.thud(80, 0.2, 20), 0, 0.9), (S.lowpass(n(0.3), 0.05) * env(0.3, 0.02, 8) * (1 + 0.5 * np.sin(2 * np.pi * 18 * t(0.3))), 0.06, 0.6)])
    # ember: gaslight sparks.
    out["ember_launch"] = mix(0.3, [(crackle(0.25, 160, 12), 0, 0.7), (band(n(0.2), 0.05, 0.5) * env(0.2, 0.01, 16), 0, 0.5), (tone(1900, 0.12, 30), 0, 0.2)])
    out["ember_hit"] = mix(0.3, [(crackle(0.22, 260, 14), 0, 0.9), (S.thud(200, 0.12, 30), 0, 0.5)])
    out["ember_wall"] = mix(0.3, [(crackle(0.18, 220, 18), 0, 0.7), (band(n(0.22), 0.2, 0.8) * env(0.22, 0.005, 14), 0.02, 0.4)])
    out["ember_fizzle"] = mix(0.36, [(crackle(0.34, 70, 8), 0, 0.6), (band(n(0.3), 0.3, 0.9) * env(0.3, 0.02, 10), 0.02, 0.3)])
    # clinker: white-hot slag.
    out["clinker_launch"] = mix(0.36, [(band(n(0.2), 0.03, 0.4) * env(0.2, 0.02, 10) * (1 + 0.6 * np.sin(2 * np.pi * 34 * t(0.2))), 0, 0.8),
                                       (band(n(0.22), 0.3, 0.9) * env(0.22, 0.01, 12), 0.1, 0.4)])
    out["clinker_hit"] = mix(0.34, [(S.thud(150, 0.2, 20), 0, 0.9), (crackle(0.16, 300, 16), 0, 0.7), (band(n(0.2), 0.3, 0.9) * env(0.2, 0.01, 14), 0.04, 0.4)])
    out["clinker_wall"] = mix(0.34, [(crackle(0.2, 420, 16), 0, 1.0), (S.thud(130, 0.14, 26), 0, 0.5)])
    out["clinker_fizzle"] = mix(0.38, [(band(n(0.36), 0.3, 0.9) * env(0.36, 0.01, 7), 0, 0.6), (crackle(0.3, 40, 8), 0, 0.3)])
    # drift_log: waterlogged wood.
    out["drift_log_launch"] = mix(0.36, [(band(n(0.18), 0.04, 0.4) * env(0.18, 0.004, 18), 0, 0.8), (drop(180, 120, 0.2, 14), 0.02, 0.5)])
    out["drift_log_hit"] = mix(0.3, [(tone(210, 0.18, 22), 0, 0.9), (tone(330, 0.12, 30), 0, 0.4), (band(n(0.03), 0.06, 0.4) * env(0.03, 0.0005, 120), 0, 0.6)])
    out["drift_log_wall"] = mix(0.32, [(tone(150, 0.25, 16), 0, 0.9), (tone(240, 0.15, 24), 0, 0.5), (band(n(0.04), 0.05, 0.3) * env(0.04, 0.0005, 90), 0, 0.6)])
    out["drift_log_fizzle"] = mix(0.38, [(band(n(0.2), 0.03, 0.3) * env(0.2, 0.004, 14), 0, 0.7), (drop(300, 120, 0.12, 20), 0.12, 0.4), (drop(260, 100, 0.1, 25), 0.22, 0.3)])
    for k, v in out.items():
        limit = CLASH_LIMIT if k == "clash" else (0.5 if k == "front_warning" else SFX_LIMIT)
        assert len(v) < int(SR * limit), k
    return out


def peak_db(name: str) -> float:
    return -15.0 if name.startswith("step_tick") else -3.0


def save(name: str, buf: np.ndarray) -> None:
    buf = buf / (np.max(np.abs(buf)) or 1) * 10 ** (peak_db(name) / 20)
    fade = min(int(0.01 * SR), len(buf) // 4)
    buf[-fade:] *= np.linspace(1, 0, fade)
    path = ROOT / SFX_DIR / f"{name}.wav"
    path.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(path), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((buf * 32767).astype("<i2").tobytes())


# ---------------------------------------------------------------- mockup

A = "../../../assets"
PLAYER = {"ember": "#BAE810", "clinker": "#FBFFCE", "drift_log": "#A4596F"}
MARK = {"ember": "cross", "clinker": "dot", "drift_log": "star"}


def hex_xy(q: int, r: int, size: float, ox: float, oy: float) -> tuple[float, float]:
    """Pointy-top axial -> pixel centre; size is the hex width."""
    return ox + size * (q + r / 2), oy + size * 0.866 * r


def tinted(src: str, colour: str, x: float, y: float, w: float, h: float, rot: float = 0, op: float = 1.0) -> str:
    return (f'<div class="abs" style="left:{f(x)}px;top:{f(y)}px;width:{f(w)}px;height:{f(h)}px;background:{colour};opacity:{op};'
            f'transform:rotate({f(rot)}deg);-webkit-mask:url({src}) center/100% 100%;mask:url({src}) center/100% 100%"></div>')


def board_html(ox: float, oy: float, grey: bool) -> str:
    """A small board: cobbles with a canal row, one monster shot bending, one hero shot, every body on it."""
    size = 96  # hex width on the mockup (0.75 of 1x)
    sh = size * 296 / 256
    out = ""
    for r in range(5):
        for q in range(-2, 10):
            x, y = hex_xy(q, r, size, ox, oy)
            tile = "tile_water_canal" if r == 4 else "tile_floor_cobble"
            out += f'<img class="abs" src="{A}/tiles/{tile}.svg" style="left:{f(x - size / 2)}px;top:{f(y - sh / 2)}px;width:{size}px;height:{f(sh)}px">'

    def piece(owner: str, name: str, q: int, r: int, deg: float, colour: str | None = None, op: float = 1.0) -> str:
        x, y = hex_xy(q, r, size, ox, oy)
        src = f"{A}/ui/projectiles/path_{owner}_{name}.svg"
        if colour:
            return tinted(src, colour, x - size / 2, y - sh / 2, size, sh, deg, op)
        return (f'<img class="abs" src="{src}" style="left:{f(x - size / 2)}px;top:{f(y - sh / 2)}px;width:{size}px;height:{f(sh)}px;'
                f'transform:rotate({f(deg)}deg);opacity:{op}">')

    def body(key: str, q: int, r: int, deg: float, anim: str = "idle", i: int = 0) -> str:
        x, y = hex_xy(q, r, size, ox, oy)
        s = size / 128 * 0.5 * BODY  # 2x art at 0.5, scaled to the mockup hex
        o = f'<img class="abs" src="{A}/sprites/projectiles/{key}/{key}_{anim}_{i}.png" style="left:{f(x - s / 2)}px;top:{f(y - s / 2)}px;width:{f(s)}px;height:{f(s)}px;transform:rotate({f(deg)}deg)">'
        if key in PLAYER:
            o += tinted(f"{A}/sprites/projectiles/ember/ember_rim_{anim}_{i}.png", PLAYER[key], x - s / 2, y - s / 2, s, s, deg) if key == "ember" else ""
        return o

    # Row 0: the Lantern Angler's corpse light going east, bending to the south-east after two steps.
    out += piece("monster", "straight", 1, 0, 0) + piece("monster", "turn_right", 2, 0, 0)
    out += piece("monster", "straight", 2, 1, 60, op=0.6) + piece("monster", "end", 2, 2, 60, op=0.3)
    out += body("corpse_light", 0, 0, 0)
    # Row 1: a bilge gob going west.
    out += piece("monster", "straight", 6, 1, 180) + piece("monster", "straight", 5, 1, 180, op=0.6) + piece("monster", "end", 4, 1, 180, op=0.3)
    out += body("bilge_gob", 7, 1, 180)
    # Row 2: a round shot going west, lunging.
    out += piece("monster", "straight", 5, 2, 180) + piece("monster", "end", 4, 2, 180, op=0.6)
    out += body("round_shot", 6, 2, 180, "lunge", 0)
    # Row 3: player 2's ember going east, and player 1's clinker going north-east.
    for q, name, op in ((0, "straight", 1), (1, "straight", 1), (2, "straight", 0.6), (3, "end", 0.3)):
        out += piece("hero", name, q, 3, 0, PLAYER["ember"], op)
    x, y = hex_xy(3, 3, size, ox, oy)
    out += tinted(f"{A}/ui/icons/player_mark_{MARK['ember']}.svg", PLAYER["ember"], x - 9, y - 9, 18, 18, 0, 0.5)
    out += body("ember", -1, 3, 0)
    out += piece("hero", "end", 6, 3, 0, PLAYER["clinker"], 0.6)
    x, y = hex_xy(6, 3, size, ox, oy)
    out += tinted(f"{A}/ui/icons/player_mark_{MARK['clinker']}.svg", PLAYER["clinker"], x - 9, y - 9, 18, 18, 0, 0.6)
    out += piece("hero", "straight", 5, 3, 0, PLAYER["clinker"])
    out += body("clinker", 4, 3, 0, "lunge", 0)
    # Row 4 (canal): player 6's drift log.
    out += body("drift_log", 1, 4, 0) + piece("hero", "straight", 2, 4, 0, PLAYER["drift_log"]) + piece("hero", "end", 3, 4, 0, PLAYER["drift_log"], 0.6)
    g = "filter:grayscale(1);" if grey else ""
    return f'<div class="abs" style="left:0;top:0;width:1920px;height:1080px;{g}">{out}</div>'


def mockup_html(snd: dict[str, np.ndarray]) -> str:
    body = '<div class="abs h1" style="left:40px;top:20px">Projectiles</div>'
    body += ('<div class="abs note" style="left:40px;top:66px;width:1840px">Bodies face east and are rotated to the shot\'s facing. '
             'Left: each body\'s idle wobble and lunge frames at 1×, on cobbles and on canal water. Right: a board in colour and greyscale '
             '(monster paths Aimed orange with hatch; hero paths white tinted with the player colour, the shape mark on the end ring; '
             'the last two hexes fade). Bottom: path pieces and sounds.</div>')
    y0 = 128
    for k, key in enumerate(BODIES):
        y = y0 + k * 92
        h = 96 * (CHAIN_H / BODY) if key == "round_shot_chain" else 96
        body += f'<div class="abs label" style="left:40px;top:{y + 30}px;width:150px">{key}</div>'
        for j, (anim, i) in enumerate(FRAMES):
            for b, bg in enumerate(("tile_floor_cobble", "tile_water_canal")):
                x = 200 + j * 106 + b * 440 - (b * 16)
                if key == "round_shot_chain" and b == 1:
                    continue
                body += f'<div class="abs tilebg" style="left:{x}px;top:{y}px;width:96px;height:{f(min(h, 88))}px;background-image:url({A}/tiles/{bg}.svg)"></div>'
                if key == "round_shot_chain":
                    body += f'<img class="abs" src="{A}/sprites/projectiles/{key}/{key}_{anim}_{i}.png" style="left:{f(x + 48 - 44 * BODY / CHAIN_H)}px;top:{y}px;width:{f(88 * BODY / CHAIN_H)}px;height:88px">'
                else:
                    body += f'<img class="abs" src="{A}/sprites/projectiles/{key}/{key}_{anim}_{i}.png" style="left:{x}px;top:{y}px;width:96px;height:96px">'
                    if key == "ember":
                        body += tinted(f"{A}/sprites/projectiles/ember/ember_rim_{anim}_{i}.png", "#BAE810", x, y, 96, 96)
        if k == 0:
            for j, (anim, i) in enumerate(FRAMES):
                body += f'<div class="abs small" style="left:{200 + j * 106}px;top:{y0 - 22}px">{anim} {i}</div>'
            body += '<div class="abs small" style="left:624px;top:106px">on canal water</div>'
    # board, colour and greyscale, clipped side by side
    body += f'<div class="abs clip" style="left:1060px;top:118px;width:820px;height:420px">{board_html(70, 40, False)}</div>'
    body += f'<div class="abs clip" style="left:1060px;top:552px;width:820px;height:300px">{board_html(70, -20, True)}</div>'
    # path pieces
    yp = 790
    body += f'<div class="abs label" style="left:40px;top:{yp - 30}px">Path pieces (east), monster and hero</div>'
    for j, piece in enumerate(("straight", "turn_left", "turn_right", "end")):
        for o, owner in enumerate(("monster", "hero")):
            x = 40 + j * 236 + o * 110
            src = f"{A}/ui/projectiles/path_{owner}_{piece}.svg"
            body += f'<div class="abs" style="left:{x}px;top:{yp}px;width:100px;height:116px;background:#2A3140;border-radius:6px"></div>'
            body += (tinted(src, "#A4E0F5", x, yp, 100, 116) if owner == "hero" else f'<img class="abs" src="{src}" style="left:{x}px;top:{yp}px;width:100px;height:116px">')
        body += f'<div class="abs small" style="left:{40 + j * 236}px;top:{yp + 120}px">{piece.replace("_", " ")}</div>'
    # sounds
    ys = 960
    names = list(snd)
    body += f'<div class="abs label" style="left:40px;top:{ys - 30}px">Sounds ({len(names)}), length in seconds</div>'
    chips = "".join(f'<span class="chip">{nme} {len(snd[nme]) / SR:.2f}</span>' for nme in names)
    body += f'<div class="abs chips" style="left:40px;top:{ys}px;width:1840px">{chips}</div>'
    return f"""<!DOCTYPE html><html><head><meta charset='utf-8'><style>
@font-face {{ font-family: Cinzel; src: url({A}/fonts/cinzel/Cinzel-Variable.ttf); font-weight: 400 900; }}
@font-face {{ font-family: Atkinson; src: url({A}/fonts/atkinson_hyperlegible/AtkinsonHyperlegible-Regular.ttf); font-weight: 400; }}
body {{ margin: 0; width: 1920px; height: 1080px; overflow: hidden; position: relative; background: #1A2130; font-family: Atkinson; color: {BONE}; }}
.abs {{ position: absolute; }}
.h1 {{ font-family: Cinzel; font-weight: 700; font-size: 34px; color: {BRASS_LIGHT}; }}
.note {{ font-size: 18px; color: #C8C0B0; }}
.label {{ font-size: 18px; color: #B8B0A0; white-space: nowrap; }}
.small {{ font-size: 14px; color: #A8A090; white-space: nowrap; }}
.tilebg {{ background-size: 120px 139px; background-position: center; border-radius: 6px; }}
.clip {{ overflow: hidden; border: 2px solid {BRASS}; border-radius: 8px; }}
.chips {{ font-size: 13px; line-height: 1.9; color: #C8C0B0; }}
.chip {{ display: inline-block; margin: 0 6px 4px 0; padding: 0 8px; border-radius: 10px; background: #10161F; border: 1px solid #3A4250; }}
</style></head><body>{body}</body></html>
"""


def main() -> None:
    if "--no-bodies" not in sys.argv[1:]:
        jobs = body_jobs()
        (__import__("pathlib").Path(TMP) / "jobs.json").write_text(json.dumps(jobs))
        subprocess.run(["node", str(ROOT / "tools/art/render_batch.js"), f"{TMP}/jobs.json"], check=True)
    for key in BODIES + [f"{r}_rim" for r in RIMS]:
        owner = "ember" if key == "ember_rim" else key
        write(f"{SPRITE_DIR}/{owner}/{key}_frames.tres", frames_tres(key))
    for owner in ("monster", "hero"):
        for piece in ("straight", "turn_left", "turn_right", "end"):
            write(f"{PATH_DIR}/path_{owner}_{piece}.svg", path_svg(owner, piece))
    snd = sounds()
    for name, buf in snd.items():
        save(name, buf)
    write("docs/art/mockups/projectiles.html", mockup_html(snd))
    if "--render" in sys.argv[1:]:
        subprocess.run(["node", str(ROOT / "tools/art/render.js"), str(ROOT / "docs/art/mockups/projectiles.html"),
                        str(ROOT / "docs/art/mockups/projectiles.png"), "1920", "1080", "1"], check=True)
    print(f"{len(BODIES)} projectile bodies, 8 path pieces, {len(snd)} sounds and the mockup written")


if __name__ == "__main__":
    main()
