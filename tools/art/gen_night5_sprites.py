"""Night 5 (the Constant) sprites: the Precentor's three phases, the Hush Acolyte, the Leviathan Tendril
and their intent wind-ups (art guide section 40).

Run: python3 tools/art/gen_night5_sprites.py && node tools/art/render_batch.js /tmp/bb_night5_sprites/jobs.json
     python3 tools/art/gen_night5_sprites.py --tres    (SpriteFrames for the sprites and wind-ups)
     Add `--only precentor,hush_acolyte` to either command to redo only those.

Conventions are Night 1's and Night 2's (gen_sprites.py, gen_night2_sprites.py):
- Monsters: 256 x 296 PNG at 2x, feet at (128, 232); the Precentor uses the boss canvas, 512 x 592 with
  the feet at (256, 380). Animations idle 4, move 4, attack 4, hit 2, down 3 in `<id>_frames.tres`;
  each Precentor phase has its own SpriteFrames like the Vat-Mother's.
- Wind-ups: `windups/<frames>_<intent id>_{0,1}.png` and `<frames>_<intent id>.tres` with `windup`
  (frame 0 anticipation, frame 1 held) and `idle` (frame 1 looping), plus a Bone accent naming the attack.
Painted with the sprite paint filter (displacement and grain), so the output is PNG.
"""
from __future__ import annotations

import json
import math
import sys
from pathlib import Path

import gen_sprites as G
from svgkit import ROOT, f

TMP = Path("/tmp/bb_night5_sprites")
INK, BONE, LAMP = "#0E1420", "#E6E0D2", "#FFE08A"
ROBE, ROBE_D, ROBE_L = "#8E9298", "#5E6268", "#B8BCC2"
SKIN, SKIN_D = "#C9C2B6", "#8A8074"
VERD, VERD_D = "#5FA58E", "#2E6A5A"
BRASS, BRASS_D = "#C9A04A", "#6E5020"
TEAL, TEAL_D = "#2A6A72", "#16343A"
CANAL_BLACK = "#05080C"
TENDRIL, TENDRIL_D, TENDRIL_L = "#3A6A58", "#1A3A30", "#6A9A78"
EYE = "#E8C86A"
BOSS = {"precentor", "precentor_phase2", "precentor_phase3"}
BIG = G.BIG


def rot(deg, x, y, inner):
    return G.rot(deg, x, y, inner)


def tuning_fork(cx, cy, h=42, c=VERD) -> str:
    """A verdigris tuning fork, stem down, held at (cx, cy)."""
    return (f'<g transform="translate({f(cx)} {f(cy)})">'
            f'<path d="M 0 0 L 0 {f(-h * 0.42)} M {f(-h * 0.16)} {f(-h * 0.42)} L {f(-h * 0.16)} {f(-h)} '
            f'M {f(h * 0.16)} {f(-h * 0.42)} L {f(h * 0.16)} {f(-h)} M {f(-h * 0.16)} {f(-h * 0.42)} L {f(h * 0.16)} {f(-h * 0.42)}" '
            f'stroke="{c}" stroke-width="5" stroke-linecap="round" fill="none"/>'
            f'<rect x="-8" y="-6" width="16" height="10" fill="#3A3E46" stroke="{INK}" stroke-width="2"/></g>')


def stitched_smile(cx, cy, w=10) -> str:
    stitches = "".join(f'<path d="M {f(cx + x)} {f(cy - 2)} l 0 5" stroke="{INK}" stroke-width="1.3"/>'
                       for x in (-w * 0.6, -w * 0.3, 0, w * 0.3, w * 0.6))
    return (f'<path d="M {f(cx - w)} {f(cy)} Q {f(cx)} {f(cy + 7)} {f(cx + w)} {f(cy)}" stroke="#6A2A2A" stroke-width="2" fill="none"/>'
            + stitches)


def chord_aura(phase: int, wig: float) -> str:
    """Phase 2: a rising dark-teal and brass chord. Phase 3: a wide resonant glow."""
    if phase < 2:
        return ""
    pulse = 0.55 + 0.2 * math.sin(wig)
    if phase == 2:
        rings = "".join(
            f'<ellipse cx="0" cy="-160" rx="{90 + k * 28}" ry="{70 + k * 18}" fill="none" stroke="{TEAL if k % 2 == 0 else BRASS}" '
            f'stroke-width="{5 - k}" opacity="{f(pulse - k * 0.12)}"/>' for k in range(3))
        moat = (f'<ellipse cx="0" cy="-8" rx="110" ry="22" fill="{TEAL}" opacity="{f(0.28 + 0.1 * math.sin(wig * 2))}"/>'
                f'<ellipse cx="0" cy="-6" rx="70" ry="12" fill="{BRASS}" opacity="0.18"/>')
        return rings + moat
    glow = (f'<ellipse cx="0" cy="-170" rx="170" ry="150" fill="{TEAL}" opacity="{f(0.16 + 0.06 * math.sin(wig))}"/>'
            f'<ellipse cx="0" cy="-170" rx="120" ry="110" fill="{BRASS}" opacity="0.12"/>'
            f'<ellipse cx="0" cy="-10" rx="150" ry="28" fill="{TEAL}" opacity="0.35"/>')
    rings = "".join(
        f'<ellipse cx="0" cy="-170" rx="{130 + k * 36}" ry="{110 + k * 24}" fill="none" stroke="{LAMP if k == 0 else TEAL}" '
        f'stroke-width="{6 - k}" opacity="{f(0.7 - k * 0.15)}"/>' for k in range(3))
    return glow + rings


# ------------------------------------------------------------------ the Precentor (boss canvas, feet at 0, 0)

def _precentor(P, q: dict, phase: int) -> str:
    """Head of the Quiet Choir: a gaunt man in a grey cassock, black-water stain from a ruined throat,
    a bell-clapper baton. Phase 2 the Choir's song is audible; phase 3 he casts the baton aside and sings."""
    w, d = q["wig"], q["down"]
    bob = q["bob"]
    robe = (ROBE, "#7A7E86", "#6A6E76")[phase - 1]
    shade = (ROBE_D, "#4A4E56", "#3A3E46")[phase - 1]
    out = [chord_aura(phase, w)]
    # kneeling on down: knees on the stones, cassock pooled, head bowed, the voice silent
    kneel = d
    hip = -78 + 42 * kneel
    shoulder = -168 + 78 * kneel
    head_y = -214 + 86 * kneel
    body = []
    if kneel < 0.55:
        body.append(G.legs(P, q, (-28, 6), hip, 20, "#3A3C42", "#1C1E22", 7))
    else:  # knees and shins on the stones, cassock heaped over them
        body.append(G.shape(P, "M -58 -6 L -8 -6 L -4 -28 L -54 -34 Z", "#3A3C42", 2.5))
        body.append(G.shape(P, "M 8 -6 L 58 -6 L 54 -34 L 4 -28 Z", "#3A3C42", 2.5))
        body.append(f'<ellipse cx="-34" cy="-8" rx="16" ry="7" fill="#2A2C32" stroke="{INK}" stroke-width="2"/>')
        body.append(f'<ellipse cx="34" cy="-8" rx="16" ry="7" fill="#2A2C32" stroke="{INK}" stroke-width="2"/>')
    cassock = (f"M {f(-52 - 18 * kneel)} {f(hip)} L {f(52 + 18 * kneel)} {f(hip)} "
               f"Q {f(64 + 10 * kneel)} {f(shoulder + 20)} 40 {f(shoulder)} "
               f"Q 0 {f(shoulder - 16)} -40 {f(shoulder)} Q {f(-64 - 10 * kneel)} {f(shoulder + 20)} "
               f"{f(-52 - 18 * kneel)} {f(hip)} Z")
    body.append(G.shape(P, cassock, robe, 3.5))
    body.append(f'<path d="M -12 {f(shoulder + 8)} L -16 {f(hip - 4)} M 12 {f(shoulder + 8)} L 16 {f(hip - 4)}" '
                f'stroke="{shade}" stroke-width="3" opacity="0.7"/>')
    # black-water stain spreading from the ruined throat
    stain_h = 28 + 18 * (phase - 1)
    body.append(f'<path d="M -22 {f(shoulder + 4)} Q 0 {f(shoulder + 18)} 22 {f(shoulder + 4)} '
                f'Q 16 {f(shoulder + stain_h)} 0 {f(shoulder + stain_h + 8)} Q -16 {f(shoulder + stain_h)} -22 {f(shoulder + 4)} Z" '
                f'fill="{CANAL_BLACK}"/>')
    for x, ln in ((-12, 22 + 8 * phase), (0, 34 + 10 * phase), (14, 18 + 6 * phase)):
        body.append(f'<path d="M {x} {f(shoulder + 10)} q 2 {ln * 0.5} 0 {ln}" stroke="{CANAL_BLACK}" stroke-width="4" '
                    f'stroke-linecap="round" opacity="0.9"/>')
    # head: gaunt, hood down, ruined mouth; phase 3 the mouth is open in his own voice
    hx, hy = 8 * kneel, head_y
    bow = 18 * kneel
    body.append(f'<g transform="rotate({f(bow)} {f(hx)} {f(hy)})">')
    body.append(G.circ(P, hx, hy, 24, SKIN, 2.5))
    body.append(f'<path d="M {f(hx - 22)} {f(hy - 10)} Q {f(hx)} {f(hy - 28)} {f(hx + 22)} {f(hy - 10)}" stroke="{shade}" stroke-width="8" fill="none"/>')
    for ex in (-8, 8):
        body.append(f'<ellipse cx="{hx + ex}" cy="{f(hy - 2)}" rx="3.6" ry="4.2" fill="{CANAL_BLACK}"/>'
                    f'<circle cx="{hx + ex + 1.2}" cy="{f(hy - 3)}" r="1.2" fill="{EYE}"/>')
    if phase >= 3 and kneel < 0.5:
        body.append(f'<ellipse cx="{hx}" cy="{f(hy + 12)}" rx="8" ry="{f(6 + 4 * q["reach"])}" fill="{CANAL_BLACK}"/>')
        body.append(f'<ellipse cx="{hx}" cy="{f(hy + 12)}" rx="14" ry="10" fill="{TEAL}" opacity="0.25"/>')
    else:
        body.append(stitched_smile(hx, hy + 10, 9))
    body.append("</g>")
    # arms: phase 1-2 conduct with the clapper-baton; phase 3 the baton is gone, arms open to sing
    lift = q["arm"]
    reach = q["reach"]
    if kneel > 0.55:  # fallen silent: both hands on the stones, baton laid down
        body.append(f'<path d="M 28 {f(shoulder + 10)} Q 48 {f(hip + 8)} 36 {f(hip + 28)}" stroke="{robe}" '
                    f'stroke-width="16" fill="none" stroke-linecap="round"/>')
        body.append(f'<path d="M -28 {f(shoulder + 10)} Q -48 {f(hip + 8)} -36 {f(hip + 28)}" stroke="{robe}" '
                    f'stroke-width="16" fill="none" stroke-linecap="round"/>')
        body.append(G.circ(P, 36, hip + 32, 8, SKIN, 2) + G.circ(P, -36, hip + 32, 8, SKIN, 2))
        if phase < 3:
            body.append(f'<g transform="translate(78 -16) rotate(78)">'
                        f'<path d="M 0 0 L 0 -54" stroke="{BRASS_D}" stroke-width="6" stroke-linecap="round"/>'
                        f'<ellipse cx="0" cy="-62" rx="9" ry="12" fill="{BRASS}" stroke="{INK}" stroke-width="2"/></g>')
    elif phase < 3:
        baton_ang = -50 + lift * 0.7 + reach * 70
        arm_r = (f'<path d="M 36 {f(shoulder + 16)} Q 70 {f(shoulder - 10)} 78 {f(shoulder - 40)}" stroke="{robe}" '
                 f'stroke-width="16" fill="none" stroke-linecap="round"/>')
        baton = (f'<path d="M 0 0 L 0 -78" stroke="{BRASS_D}" stroke-width="7" stroke-linecap="round"/>'
                 f'<ellipse cx="0" cy="-86" rx="10" ry="14" fill="{P(BRASS)}" stroke="{P.edge(BRASS)}" stroke-width="2.5"/>'
                 f'<circle cx="0" cy="4" r="6" fill="{SKIN}" stroke="{SKIN_D}" stroke-width="2"/>')
        body.append(arm_r)
        body.append(rot(baton_ang, 78, shoulder - 40, f'<g transform="translate(78 {f(shoulder - 40)})">{baton}</g>'))
        body.append(f'<path d="M -36 {f(shoulder + 16)} Q -70 {f(shoulder + 8)} -62 {f(shoulder + 40)}" stroke="{robe}" '
                    f'stroke-width="16" fill="none" stroke-linecap="round"/>')
        body.append(G.circ(P, -62, shoulder + 44, 8, SKIN, 2))
    else:
        # baton cast aside on the stones; both arms open
        body.append(f'<g transform="translate(96 -18) rotate(70)">'
                    f'<path d="M 0 0 L 0 -50" stroke="{BRASS_D}" stroke-width="6" stroke-linecap="round"/>'
                    f'<ellipse cx="0" cy="-56" rx="8" ry="11" fill="{BRASS}" stroke="{INK}" stroke-width="2"/></g>')
        open_ = 20 + reach * 30
        body.append(f'<path d="M 36 {f(shoulder + 16)} Q {f(70 + open_)} {f(shoulder + 4)} {f(86 + open_)} {f(shoulder + 28)}" '
                    f'stroke="{robe}" stroke-width="16" fill="none" stroke-linecap="round"/>')
        body.append(f'<path d="M -36 {f(shoulder + 16)} Q {f(-70 - open_)} {f(shoulder + 4)} {f(-86 - open_)} {f(shoulder + 28)}" '
                    f'stroke="{robe}" stroke-width="16" fill="none" stroke-linecap="round"/>')
        body.append(G.circ(P, 90 + open_, shoulder + 32, 8, SKIN, 2) + G.circ(P, -90 - open_, shoulder + 32, 8, SKIN, 2))
    knock = q["knock"] * 0.6
    out.append(f'<g transform="translate({f(knock)} {f(bob)})">{"".join(body)}</g>')
    return "".join(out)


def precentor(P, q):
    return _precentor(P, q, 1)


def precentor_phase2(P, q):
    return _precentor(P, q, 2)


def precentor_phase3(P, q):
    return _precentor(P, q, 3)


# ------------------------------------------------------------------ Night 5 monsters (256 x 296, feet at 0, 0)

def hush_acolyte(P, q: dict) -> str:
    """Corrupted citizen: a Quiet Choir singer in a grey robe, mouth stitched into a smile, a verdigris
    tuning fork in one hand. Sings without sound; the canal listens."""
    w = q["wig"]
    out = [G.legs(P, q, (-22, 4), -70, 16, "#3A3C42", "#1C1E22", 6)]
    robe = "M -34 -68 Q -40 -130 -22 -176 Q 0 -192 22 -176 Q 40 -130 34 -68 Q 0 -56 -34 -68 Z"
    out.append(G.shape(P, robe, ROBE, 3))
    out.append(f'<path d="M -10 -170 L -14 -70 M 10 -170 L 14 -70" stroke="{ROBE_D}" stroke-width="3" opacity="0.7"/>')
    # hood and stitched smile, head tilted as if listening
    tilt = -10 + math.sin(w) * 3
    out.append(f'<g transform="rotate({f(tilt)} 0 -196)">'
               + G.shape(P, "M -24 -172 Q -28 -216 0 -224 Q 28 -216 24 -172 Q 0 -164 -24 -172 Z", ROBE_D, 3)
               + G.circ(P, 0, -192, 15, SKIN, 2)
               + f'<ellipse cx="-6" cy="-196" rx="2.4" ry="1.4" fill="{INK}"/><ellipse cx="6" cy="-196" rx="2.4" ry="1.4" fill="{INK}"/>'
               + stitched_smile(0, -186, 9)
               + "</g>")
    # the fork: raised on attack / wind-up (arm < 0 or reach)
    lift = max(-1.0, min(1.0, -q["arm"] / 70.0 + q["reach"]))
    fx = 28 + q["reach"] * 18
    fy = -130 - 36 * max(0.0, lift) + q["bob"]
    out.append(f'<path d="M 24 -150 Q 40 -160 {f(fx)} {f(fy + 10)}" stroke="{ROBE}" stroke-width="12" fill="none" stroke-linecap="round"/>')
    out.append(tuning_fork(fx, fy, 40 + 6 * lift))
    out.append(f'<path d="M -24 -150 Q -40 -140 -36 -110" stroke="{ROBE}" stroke-width="12" fill="none" stroke-linecap="round"/>')
    if q["reach"] > 0.4:  # silent song: faint teal rings from the fork
        out.append(f'<circle cx="{f(fx)}" cy="{f(fy - 36)}" r="{f(10 + 16 * q["reach"])}" fill="none" stroke="{VERD}" stroke-width="2" opacity="0.7"/>')
    return f'<g transform="scale(0.92)">{"".join(out)}</g>'


def leviathan_tendril(P, q: dict) -> str:
    """Canal-born, canal-bound: one grey-green finger of the Leviathan rising from the moat. It never
    walks; `move` is a surge, `down` sinks it back under the water."""
    w = q["wig"]
    surge = math.sin(w) * 6 + q["step"] * 4
    rise = 1.0 - 0.72 * q["down"]
    out = [f'<ellipse cx="0" cy="0" rx="70" ry="16" fill="{CANAL_BLACK}" opacity="0.85"/>'
           f'<ellipse cx="0" cy="-2" rx="52" ry="10" fill="{TEAL_D}" opacity="0.7"/>']
    body = []
    # the limb: a thick tentacle curling up, suckers along the inner curve
    tip_x = 18 + surge + q["reach"] * 50
    tip_y = -210 * rise - 10 * q["reach"]
    body.append(G.tentacle(P, [((0, -4), (-16, -70 * rise), (8 + surge, -140 * rise), (tip_x, tip_y))], 38, 12, TENDRIL, True))
    body.append(f'<path d="M -8 {f(-20 * rise)} Q {f(-20 + surge)} {f(-90 * rise)} {f(tip_x - 8)} {f(tip_y + 10)}" '
                f'stroke="{TENDRIL_L}" stroke-width="4" fill="none" opacity="0.55"/>')
    # a smaller questing tendril
    body.append(G.tentacle(P, [((10, -8), (36, -50 * rise), (48 + surge, -90 * rise), (40 + surge, -120 * rise))], 14, 4, TENDRIL_D, False))
    # slam / sweep: the tip thickens and lunges
    if q["reach"] > 0.3:
        body.append(f'<ellipse cx="{f(tip_x)}" cy="{f(tip_y)}" rx="{f(16 + 8 * q["reach"])}" ry="{f(12 + 4 * q["reach"])}" '
                    f'fill="{TENDRIL}" stroke="{INK}" stroke-width="2.5"/>')
    for k in range(4):  # canal water dripping
        body.append(f'<ellipse cx="{f(-10 + k * 12)}" cy="{f(-24 - ((q["puff"] * 28 + k * 9) % 26) * rise)}" rx="2.4" ry="4.2" '
                    f'fill="#3A6A6E" opacity="0.8"/>')
    out.append(f'<g transform="translate(0 {f((1 - rise) * 40)})">{"".join(body)}</g>')
    if q["down"] > 0.4:
        out.append(f'<ellipse cx="0" cy="-4" rx="{f(40 + 30 * q["down"])}" ry="{f(10 + 8 * q["down"])}" fill="{TEAL}" opacity="0.45"/>')
    return f'<g transform="scale(0.9)">{"".join(out)}</g>'


CHARACTERS = {
    "enemies/hush_acolyte": (hush_acolyte, 71),
    "enemies/leviathan_tendril": (leviathan_tendril, 72),
    "enemies/precentor": (precentor, 81),
    "enemies/precentor/precentor_phase2": (precentor_phase2, 82),
    "enemies/precentor/precentor_phase3": (precentor_phase3, 83),
}


def canvas(name: str):
    return BIG if name in BOSS else (G.W, G.H, G.FEET)


def frame_svg(draw, seed: int, q: dict, size) -> str:
    """Bosses kneel (Precentor) or sink (Tendril uses the small canvas). The Precentor does not topple."""
    if size != BIG:
        # the Tendril sinks rather than falling over
        if draw is leviathan_tendril:
            qq = dict(q)
            svg = G.frame_svg(lambda P, _q: draw(P, q), seed, dict(qq, down=0.0, lean=0.0), size)
            if q["down"]:
                svg = svg.replace('<g opacity="1"', f'<g opacity="{f(1 - 0.25 * q["down"])}"', 1)
            return svg
        return G.frame_svg(draw, seed, q, size)
    qq = dict(q)
    d = q["down"]
    # hold the feet on the stones: the kneel is drawn in the pose, not sunk into the floor
    svg = G.frame_svg(lambda P, _q: draw(P, q), seed, dict(qq, down=0.0, lean=0.0), size, sink=True)
    if d:
        svg = svg.replace('<g opacity="1"', f'<g opacity="{f(1 - 0.12 * d)}"', 1)
    return svg


# ------------------------------------------------------------------ wind-ups (gen_intent_telegraphs conventions)

def swoosh(cx, cy, r, a0, a1, w=8) -> str:
    p0 = (cx + r * math.cos(math.radians(a0)), cy + r * math.sin(math.radians(a0)))
    p1 = (cx + r * math.cos(math.radians(a1)), cy + r * math.sin(math.radians(a1)))
    return (f'<path d="M {f(p0[0])} {f(p0[1])} A {r} {r} 0 0 1 {f(p1[0])} {f(p1[1])}" stroke="{INK}" stroke-width="{w + 6}" fill="none" stroke-linecap="round"/>'
            f'<path d="M {f(p0[0])} {f(p0[1])} A {r} {r} 0 0 1 {f(p1[0])} {f(p1[1])}" stroke="{BONE}" stroke-width="{w}" fill="none" stroke-linecap="round"/>')


def swell_ring(y, rx, ry) -> str:
    return "".join(f'<ellipse cx="0" cy="{y}" rx="{rx + k * 16}" ry="{ry + k * 5}" fill="none" stroke="{BONE}" stroke-width="{4 - k}" opacity="{0.9 - k * 0.25}"/>' for k in range(3))


def fork_mark(x, y) -> str:
    return (f'<g transform="translate({x} {y})">'
            f'<path d="M 0 16 L 0 0 M -8 0 L -8 -22 M 8 0 L 8 -22 M -8 0 L 8 0" stroke="{INK}" stroke-width="10" fill="none" stroke-linecap="round"/>'
            f'<path d="M 0 16 L 0 0 M -8 0 L -8 -22 M 8 0 L 8 -22 M -8 0 L 8 0" stroke="{BONE}" stroke-width="5" fill="none" stroke-linecap="round"/></g>')


def summon_marks() -> str:
    return (swell_ring(-8, 70, 14)
            + f'<ellipse cx="-36" cy="-4" rx="16" ry="8" fill="none" stroke="{BONE}" stroke-width="3"/>'
            + f'<ellipse cx="36" cy="-4" rx="16" ry="8" fill="none" stroke="{BONE}" stroke-width="3"/>')


def chord_arcs() -> str:
    return "".join(f'<path d="M {-80 - k * 16} -200 Q 0 {f(-250 - k * 18)} {80 + k * 16} -200" fill="none" stroke="{BONE}" '
                   f'stroke-width="{5 - k}" opacity="{0.9 - k * 0.2}"/>' for k in range(3))


def downbeat_mark() -> str:
    return (f'<path d="M 70 -250 L 70 -190" stroke="{INK}" stroke-width="12" stroke-linecap="round"/>'
            f'<path d="M 70 -250 L 70 -190" stroke="{BONE}" stroke-width="6" stroke-linecap="round"/>'
            f'<path d="M 58 -198 L 70 -182 L 82 -198" stroke="{BONE}" stroke-width="5" fill="none"/>')


# (frames name, intent id) -> pose overrides, body transform, accent
POSES: dict[tuple[str, str], dict] = {
    ("hush_acolyte", "detune"): dict(q=dict(arm=-80, reach=0.4), t=(0.96, 1.06, -6, 0, 0), acc=lambda: fork_mark(70, -150)),
    ("hush_acolyte", "call_the_deep"): dict(q=dict(arm=-40, reach=0.2), t=(1.08, 1.04, 0, 0, 0), acc=summon_marks),
    ("leviathan_tendril", "tendril_slam"): dict(q=dict(reach=0.8), t=(1.1, 0.92, 8, 0, 0), acc=lambda: swell_ring(-8, 78, 16)),
    ("leviathan_tendril", "tendril_sweep"): dict(q=dict(reach=1.0, wig=2.0), t=(1.12, 0.94, -10, 4, 0), acc=lambda: swoosh(20, -120, 80, -40, 50)),
    ("precentor", "precentor_downbeat"): dict(q=dict(arm=-70, reach=0.2), acc=downbeat_mark),
    ("precentor", "precentor_detune"): dict(q=dict(arm=-40, reach=0.3), acc=lambda: fork_mark(90, -210)),
    ("precentor", "precentor_choir_chord"): dict(q=dict(reach=0.5, wig=2.4), acc=chord_arcs),
    ("precentor_phase2", "precentor_downbeat"): dict(q=dict(arm=-70, reach=0.2), acc=downbeat_mark),
    ("precentor_phase2", "precentor_detune"): dict(q=dict(arm=-40, reach=0.3), acc=lambda: fork_mark(90, -210)),
    ("precentor_phase2", "precentor_choir_chord"): dict(q=dict(reach=0.6, wig=2.8), acc=chord_arcs),
    ("precentor_phase3", "precentor_downbeat"): dict(q=dict(reach=0.4), acc=downbeat_mark),
    ("precentor_phase3", "precentor_detune"): dict(q=dict(reach=0.5), acc=lambda: fork_mark(90, -210)),
    ("precentor_phase3", "precentor_choir_chord"): dict(q=dict(reach=1.0, wig=3.2), acc=lambda: chord_arcs() + swell_ring(-200, 180, 50)),
}


def folder(frames: str) -> str:
    return "enemies/precentor" if frames.startswith("precentor") else f"enemies/{frames}"


def windup_png(frames: str, iid: str, fr: int) -> Path:
    return ROOT / f"assets/sprites/{folder(frames)}/windups/{frames}_{iid}_{fr}.png"


def windup_svg(frames: str, iid: str, fr: int) -> str:
    p = POSES[(frames, iid)]
    q = G.pose("idle", 1)
    q.update(p["q"])
    sx, sy, rt, dx, dy = p.get("t", (1, 1, 0, 0, 0))
    k = 1.0 if fr == 1 else 0.5
    sx, sy, rt, dx, dy = 1 + (sx - 1) * k, 1 + (sy - 1) * k, rt * k, dx * k, dy * k
    if fr == 0:
        q = {key: (v * 0.5 if key in p["q"] else v) for key, v in q.items()}
    base = globals()[frames]
    boss = frames in BOSS

    def draw(P, qq):
        body = base(P, qq)
        if not boss:
            body = f'<g transform="translate({f(dx)} {f(dy)}) rotate({f(rt)}) scale({f(sx)} {f(sy)})">{body}</g>'
        body += p["acc"]() if fr == 1 else ""
        return body

    seed = 700 + list(POSES).index((frames, iid))
    return frame_svg(draw, seed, q, canvas(frames))


def windup_frames_tres(frames: str, iid: str) -> str:
    rel = f"assets/sprites/{folder(frames)}/windups/{frames}_{iid}"
    return ('[gd_resource type="SpriteFrames" load_steps=3 format=3]\n\n'
            f'[ext_resource type="Texture2D" path="res://{rel}_0.png" id="1"]\n'
            f'[ext_resource type="Texture2D" path="res://{rel}_1.png" id="2"]\n\n'
            '[resource]\nanimations = [{\n"frames": [{\n"duration": 1.0,\n"texture": ExtResource("1")\n}, '
            '{\n"duration": 1.0,\n"texture": ExtResource("2")\n}],\n"loop": false,\n"name": &"windup",\n"speed": 6.6667\n}, '
            '{\n"frames": [{\n"duration": 1.0,\n"texture": ExtResource("2")\n}],\n"loop": true,\n"name": &"idle",\n"speed": 1.0\n}]\n')


# ------------------------------------------------------------------ run

def selected() -> tuple[list[str], list[tuple[str, str]]]:
    keys, poses = list(CHARACTERS), list(POSES)
    if "--only" in sys.argv:
        names = sys.argv[sys.argv.index("--only") + 1].split(",")
        keys = [k for k in keys if any(G.split_key(k)[1].startswith(n) for n in names)]
        poses = [p for p in poses if any(p[0].startswith(n) for n in names)]
    return keys, poses


def jobs() -> list[dict]:
    TMP.mkdir(parents=True, exist_ok=True)
    out = []
    keys, poses = selected()
    for key in keys:
        draw, seed = CHARACTERS[key]
        fold, name = G.split_key(key)
        w, h, _ = size = canvas(name)
        for anim, (n, _, _) in G.ANIMS.items():
            for i in range(n):
                src = TMP / f"{name}_{anim}_{i}.svg"
                src.write_text(frame_svg(draw, seed, G.pose(anim, i), size))
                out.append({"in": str(src), "out": str(ROOT / f"assets/sprites/{fold}/{name}_{anim}_{i}.png"), "w": w, "h": h})
    for frames, iid in poses:
        w, h, _ = canvas(frames)
        for fr in (0, 1):
            src = TMP / f"{frames}_{iid}_{fr}.svg"
            src.write_text(windup_svg(frames, iid, fr))
            out.append({"in": str(src), "out": str(windup_png(frames, iid, fr)), "w": w, "h": h})
    return out


def write_tres() -> None:
    keys, poses = selected()
    for key in keys:
        fold, name = G.split_key(key)
        (ROOT / f"assets/sprites/{fold}/{name}_frames.tres").write_text(G.sprite_frames_tres(key))
    for frames, iid in poses:
        p = ROOT / f"assets/sprites/{folder(frames)}/windups/{frames}_{iid}.tres"
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_text(windup_frames_tres(frames, iid))


if __name__ == "__main__":
    if "--tres" in sys.argv:
        write_tres()
        print("SpriteFrames written")
    else:
        j = jobs()
        (TMP / "jobs.json").write_text(json.dumps(j))
        print(f"{len(j)} frame jobs written to {TMP / 'jobs.json'}")
