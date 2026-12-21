"""Night 3 (the Chancery Cut) sprites: the Auditor's two phases, the Witness clerk, the Repossessor, the
Galley Press, and their intent wind-ups (art guide section 39).

Run: python3 tools/art/gen_night3_sprites.py && node tools/art/render_batch.js /tmp/bb_night3_sprites/jobs.json
     python3 tools/art/gen_night3_sprites.py --tres    (SpriteFrames for the sprites and wind-ups)
     Add `--only auditor,witness_clerk` to either command to redo only those.

Conventions are Night 1's and Night 2's (gen_sprites.py, gen_night2_sprites.py):
- Monsters: 256 x 296 PNG at 2x, feet at (128, 232); the Auditor uses the boss canvas, 512 x 592 with
  the feet at (256, 380). Animations idle 4, move 4, attack 4, hit 2, down 3 in `<id>_frames.tres`;
  each Auditor phase has its own SpriteFrames like the Vat-Mother's.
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
from svgkit import ROOT, bell_path, f

TMP = Path("/tmp/bb_night3_sprites")
INK, BONE, LAMP = "#0E1420", "#E6E0D2", "#FFE08A"
GREY, GREY_D, GREY_L = "#6A6E78", "#3A3E48", "#9AA0AA"
COAT, COAT_D = "#2E323C", "#1A1C22"
LEDGER, LEDGER_D = "#3A342C", "#221E18"
BRASS, BRASS_D = "#C9A04A", "#6E5020"
IRON, IRON_L = "#3A3E46", "#8A909A"
TAPE, TAPE_D = "#C43A3A", "#7A1E1E"
INK_STAIN = "#1A1830"
CANAL_BLACK = "#05080C"
BELL_GLOW = "#F2C26B"
PHASE2_GLOW = "#FF8A3A"
SKIN = "#B9A48E"
BOSS = {"auditor", "auditor_phase2"}
BIG = G.BIG


def rot(deg, x, y, inner):
    return G.rot(deg, x, y, inner)


def pen(P, x, y, ang=0.0) -> str:
    """A clerk's pen: bone shaft, ink nib, held at (x, y)."""
    return rot(ang, x, y,
               f'<path d="M {f(x)} {f(y)} L {f(x)} {f(y - 28)}" stroke="{BONE}" stroke-width="4" stroke-linecap="round"/>'
               f'<path d="M {f(x - 2)} {f(y - 28)} L {f(x)} {f(y - 36)} L {f(x + 2)} {f(y - 28)} Z" fill="{INK_STAIN}" stroke="{INK}" stroke-width="1"/>'
               f'<circle cx="{f(x)}" cy="{f(y)}" r="3.5" fill="{SKIN}" stroke="{INK}" stroke-width="1.2"/>')


def closing_bell(P, cx, top, h, phase: int, ring: float) -> str:
    """The Exchange's Closing Bell hanging in the Auditor's ribcage."""
    b = bell_path(cx, top, h)
    x, y, r = (float(v) for v in b["clapper"].split(","))
    glow = PHASE2_GLOW if phase >= 2 else BELL_GLOW
    swing = ring * (10 if phase >= 2 else 6)
    out = [f'<path d="M {f(cx)} {f(top - 22)} L {f(cx)} {f(top)}" stroke="{IRON}" stroke-width="4"/>',
           f'<g transform="rotate({f(swing)} {f(cx)} {f(top)})">',
           f'<path d="{b["crown"]}" fill="{P(BRASS)}" stroke="{P.edge(BRASS)}" stroke-width="2.5"/>',
           f'<path d="{b["body"]}" fill="{P(BRASS)}" stroke="{P.edge(BRASS)}" stroke-width="3"/>',
           f'<path d="{b["band"]}" fill="{BRASS_D}" opacity="0.6"/><path d="{b["shine"]}" fill="#F8E2A8" opacity="0.55"/>',
           f'<path d="{b["lip"]}" fill="{P(BRASS)}" stroke="{P.edge(BRASS)}" stroke-width="2.5"/>',
           f'<circle cx="{f(x)}" cy="{f(y)}" r="{f(r)}" fill="#4A3418"/>']
    if phase >= 2:
        out.append(f'<circle cx="{f(cx)}" cy="{f(top + h * 0.5)}" r="{f(h * 0.7)}" fill="{glow}" opacity="0.22"/>')
        out.append(f'<path d="M {f(cx - 6)} {f(top + h * 0.25)} l 10 {f(h * 0.35)} l -8 {f(h * 0.25)}" stroke="{glow}" stroke-width="3" fill="none"/>')
    out.append("</g>")
    return "".join(out)


def eight_arms(P, q: dict, phase: int) -> str:
    """Eight pen-arms around the frock coat. Attack and wind-ups lift them; phase 2 is a Riposte stance."""
    lift = q["arm"]
    reach = q["reach"]
    riposte = 18 if phase >= 2 else 0
    specs = [
        (-78, -250, -150, -210, -168, -160, -20),
        (-70, -210, -148, -170, -160, -120, -8),
        (-64, -170, -140, -130, -150, -90, 6),
        (-58, -130, -128, -90, -136, -50, 18),
        (78, -250, 150, -210, 168, -160, 20),
        (70, -210, 148, -170, 160, -120, 8),
        (64, -170, 140, -130, 150, -90, -6),
        (58, -130, 128, -90, 136, -50, -18),
    ]
    out = []
    for i, (x0, y0, x1, y1, x2, y2, ang) in enumerate(specs):
        k = 1 if x0 > 0 else -1
        y_lift = lift * 0.35 + riposte * (1 if i < 4 else -0.4)
        x_reach = reach * 18 * k
        xm, ym = (x1 + x2) / 2 + x_reach * 0.7, (y1 + y2) / 2 - y_lift * 0.8
        arm = G.tentacle(P, [((x0, y0), (x1 + x_reach * 0.4, y1 - y_lift), (xm, ym), (x2 + x_reach, y2 - y_lift * 0.6))], 14, 7, GREY, False)
        arm += pen(P, x2 + x_reach, y2 - y_lift * 0.6, ang + lift * 0.2)
        out.append(arm)
    return "".join(out)


def _auditor(P, q: dict, phase: int) -> str:
    """Tall grey figure in a frock coat; the Closing Bell hangs in the ribcage; eight arms, each with a pen."""
    w, d = q["wig"], q["down"]
    bob = q["bob"] * 1.2
    knock = q["knock"] * 0.5
    coat = COAT if phase == 1 else "#242028"
    body = []
    # coat tails and legs
    body.append(G.legs(P, q, (-22, 6), -70, 16, "#2A2C32", "#16181C", 6))
    body.append(G.shape(P, "M -52 -68 L 52 -68 Q 70 -150 48 -230 Q 0 -252 -48 -230 Q -70 -150 -52 -68 Z", coat, 3.5))
    body.append(f'<path d="M -18 -230 L -28 -70 M 18 -230 L 28 -70" stroke="{COAT_D}" stroke-width="3" opacity="0.7"/>')
    # frock-coat lapels and brass buttons
    body.append(G.shape(P, "M -28 -228 L 0 -200 L 28 -228 L 18 -150 L -18 -150 Z", GREY_D, 2.5))
    for by in (-190, -160, -130):
        body.append(f'<circle cx="0" cy="{by}" r="4" fill="{BRASS}" stroke="{BRASS_D}" stroke-width="1.5"/>')
    # ribcage hollow with the Closing Bell
    body.append(f'<ellipse cx="0" cy="-188" rx="36" ry="48" fill="{CANAL_BLACK}" stroke="{GREY_D}" stroke-width="4"/>')
    body.append(closing_bell(P, 0, -214, 58, phase, math.sin(w * 2) * (0.5 + q["reach"])))
    # eight arms
    body.append(eight_arms(P, q, phase))
    # head: long grey face, lamp-amber eyes, a clerk's collar
    hx, hy = 0, -268
    body.append(G.shape(P, f"M -22 {hy + 18} Q -26 {hy - 8} 0 {hy - 28} Q 26 {hy - 8} 22 {hy + 18} Q 0 {hy + 28} -22 {hy + 18} Z", GREY, 3))
    body.append(f'<path d="M -18 {hy + 16} Q 0 {hy + 28} 18 {hy + 16}" fill="{BONE}" stroke="{GREY_D}" stroke-width="2"/>')
    eye = PHASE2_GLOW if phase >= 2 else LAMP
    for ex in (-8, 8):
        body.append(f'<ellipse cx="{ex}" cy="{hy}" rx="4.5" ry="3.5" fill="{eye}"/>'
                    f'<ellipse cx="{ex}" cy="{hy}" rx="9" ry="6" fill="{eye}" opacity="0.22"/>')
    body.append(f'<path d="M -8 {hy + 12} Q 0 {hy + 8 - q["reach"] * 4} 8 {hy + 12}" stroke="{CANAL_BLACK}" stroke-width="2.5" fill="none"/>')
    if phase >= 2:  # shutters fallen, harsher bell-glow, Riposte stance
        for i, y in enumerate((-150, -176, -202)):
            body.append(f'<path d="M -58 {y} L 58 {y + 6}" stroke="{IRON}" stroke-width="8" opacity="0.85"/>'
                        f'<path d="M -56 {y - 2} L 56 {y + 4}" stroke="{IRON_L}" stroke-width="2" opacity="0.5"/>')
        body.append(f'<circle cx="0" cy="-188" r="62" fill="{PHASE2_GLOW}" opacity="0.16"/>')
        body.append(f'<path d="M -70 -240 L -40 -200 M 70 -240 L 40 -200" stroke="{BONE}" stroke-width="4" opacity="0.55"/>')
    sink = 40 * d
    return (f'<g transform="translate({f(knock)} {f(bob + sink)})">{"".join(body)}</g>')


def auditor(P, q):
    return _auditor(P, q, 1)


def auditor_phase2(P, q):
    return _auditor(P, q, 2)


# ------------------------------------------------------------------ Night 3 monsters (256 x 296, feet at 0, 0)

def witness_clerk(P, q: dict) -> str:
    """Corrupted junior clerk: dark ledger coat, ink-stained cuffs, a spool of red tape."""
    coat, cuff = LEDGER, INK_STAIN
    out = [G.legs(P, q, (-22, 4), -62, 16, "#2A2824", "#161410", 8)]
    torso = "M -34 -60 L 34 -60 Q 42 -118 28 -148 Q 0 -160 -28 -148 Q -42 -118 -34 -60 Z"
    out.append(f'<path d="{torso}" fill="none" stroke="{LAMP}" stroke-width="6" stroke-linejoin="round" opacity="0.35"/>')
    out.append(G.shape(P, torso, coat))
    out.append(G.shape(P, "M -18 -146 L 18 -146 L 14 -70 L -14 -70 Z", LEDGER_D, 2))
    # ink-stained cuffs
    out.append(f'<rect x="-40" y="-92" width="14" height="18" rx="3" fill="{cuff}"/>'
               f'<rect x="26" y="-92" width="14" height="18" rx="3" fill="{cuff}"/>')
    # head, clerk's visor, dark eyes
    out.append(G.circ(P, 0, -172, 18, SKIN, 2.5))
    out.append(G.shape(P, "M -20 -178 Q 0 -196 22 -176 L 24 -170 L -20 -168 Z", "#2A2620", 2))
    for ex in (-6, 6):
        out.append(f'<ellipse cx="{ex}" cy="-170" rx="3.5" ry="4" fill="{CANAL_BLACK}"/>')
    # spool of red tape; reach pays the tape out
    r = q["reach"]
    sx, sy = 28 + r * 22, -108 - q["arm"] * 0.2
    out.append(f'<path d="M 22 -120 Q {f(sx - 8)} {f(sy)} {f(sx)} {f(sy)}" stroke="{coat}" stroke-width="12" fill="none" stroke-linecap="round"/>')
    out.append(G.circ(P, sx, sy, 14, TAPE, 2.5))
    out.append(f'<circle cx="{f(sx)}" cy="{f(sy)}" r="6" fill="{TAPE_D}"/>'
               f'<path d="M {f(sx + 12)} {f(sy)} Q {f(sx + 28 + r * 20)} {f(sy + 8)} {f(sx + 40 + r * 30)} {f(sy - 4)}" '
               f'stroke="{TAPE}" stroke-width="5" fill="none" stroke-linecap="round"/>')
    out.append(G.circ(P, sx - 4, sy + 10, 6, SKIN, 2))
    return f'<g transform="scale(0.9)">{"".join(out)}</g>'


def repossessor(P, q: dict) -> str:
    """Corrupted bailiff: heavy brass-buttoned coat, hauling a confiscated lamp-post and an iron seal."""
    coat = "#3A3428"
    out = [G.legs(P, q, (-26, 6), -70, 18, "#2A261E", "#141210", 7)]
    torso = "M -42 -68 L 42 -68 Q 54 -140 36 -176 Q 0 -192 -36 -176 Q -54 -140 -42 -68 Z"
    out.append(G.shape(P, torso, coat, 3.5))
    for by in (-150, -124, -98):
        out.append(f'<circle cx="0" cy="{by}" r="5" fill="{BRASS}" stroke="{BRASS_D}" stroke-width="1.5"/>')
    out.append(G.circ(P, 0, -200, 20, SKIN, 2.5))
    out.append(G.shape(P, "M -24 -206 Q 0 -228 26 -204 L 28 -196 L -24 -194 Z", "#1E1A14", 2.5))  # bailiff's hat
    out.append(f'<rect x="-18" y="-198" width="36" height="6" fill="{BRASS}"/>')
    for ex in (-7, 7):
        out.append(f'<ellipse cx="{ex}" cy="-198" rx="3.8" ry="4.2" fill="{CANAL_BLACK}"/>')
    # lamp-post over the shoulder; attack swings it
    swing = q["arm"] * 0.6 + q["reach"] * 40
    post = (f'<path d="M -8 -40 L -4 -210 L 8 -210 L 12 -40 Z" fill="{IRON}" stroke="{INK}" stroke-width="2"/>'
            f'<path d="M -16 -214 L 20 -214 L 14 -236 L -10 -236 Z" fill="{LAMP}" stroke="{INK}" stroke-width="2"/>'
            f'<path d="M -18 -236 L 2 -252 L 22 -236 Z" fill="{IRON}"/>')
    out.append(rot(-28 + swing, 0, -80, f'<g transform="translate(36 -40)">{post}</g>'))
    # iron seal in the other hand
    seal_y = -110 - q["reach"] * 16
    out.append(f'<path d="M -30 -140 Q -48 -120 -44 {f(seal_y)}" stroke="{coat}" stroke-width="12" fill="none" stroke-linecap="round"/>')
    out.append(G.circ(P, -48, seal_y, 12, IRON, 2.5))
    out.append(f'<rect x="-56" y="{f(seal_y - 4)}" width="16" height="8" fill="{BRASS}"/>')
    return f'<g transform="scale(0.86)">{"".join(out)}</g>'


def galley_press(P, q: dict) -> str:
    """Immovable cast-iron printing press: ink rollers, wet lead type bed. Move is a shudder; down is jammed."""
    shudder = q["step"] * 3 + math.sin(q["wig"]) * 1.5
    jam = q["down"]
    out = [f'<ellipse cx="0" cy="-2" rx="70" ry="12" fill="{CANAL_BLACK}" opacity="0.7"/>']
    body = []
    # base and type bed
    body.append(G.shape(P, "M -64 -18 L 64 -18 L 58 -48 L -58 -48 Z", IRON, 3))
    body.append(G.shape(P, "M -50 -48 L 50 -48 L 46 -62 L -46 -62 Z", "#6A6A62", 2.5))  # lead type
    for x in range(-40, 44, 10):
        body.append(f'<rect x="{x}" y="-60" width="6" height="8" fill="#C8C4B0" opacity="0.8"/>')
    # uprights and platen
    body.append(G.shape(P, "M -58 -48 L -50 -48 L -46 -150 L -62 -150 Z", IRON, 2.5))
    body.append(G.shape(P, "M 50 -48 L 58 -48 L 62 -150 L 46 -150 Z", IRON, 2.5))
    platen_y = -118 - q["reach"] * 18 + jam * 40
    body.append(G.shape(P, f"M -48 {f(platen_y)} L 48 {f(platen_y)} L 44 {f(platen_y - 22)} L -44 {f(platen_y - 22)} Z", IRON_L, 2.5))
    # ink rollers
    roll = q["wig"] * 8 + q["puff"] * 20
    for i, y in enumerate((-78, -96)):
        body.append(f'<ellipse cx="{f(math.sin(roll + i) * 6)}" cy="{y}" rx="46" ry="10" fill="#1A1420" stroke="{INK}" stroke-width="2"/>'
                    f'<ellipse cx="{f(math.sin(roll + i) * 6 - 10)}" cy="{y - 3}" rx="10" ry="4" fill="#3A3048" opacity="0.7"/>')
    # flywheel
    body.append(G.circ(P, 62, -100, 22, BRASS, 3))
    body.append(f'<circle cx="62" cy="-100" r="8" fill="{IRON}"/>')
    if jam > 0.3:  # cracked, jammed
        body.append(f'<path d="M -20 -40 l 12 -30 l -8 -20 l 14 -24" stroke="{BONE}" stroke-width="3" fill="none"/>')
        body.append(f'<path d="M 10 -70 l -6 24" stroke="{INK}" stroke-width="4"/>')
    out.append(f'<g transform="translate({f(shudder)} {f(jam * 18)}) rotate({f(jam * 8)})">{"".join(body)}</g>')
    return "".join(out)


CHARACTERS = {
    "enemies/witness_clerk": (witness_clerk, 71),
    "enemies/repossessor": (repossessor, 72),
    "enemies/galley_press": (galley_press, 73),
    "enemies/auditor": (auditor, 81),
    "enemies/auditor/auditor_phase2": (auditor_phase2, 82),
}


def canvas(name: str):
    return BIG if name in BOSS else (G.W, G.H, G.FEET)


def frame_svg(draw, seed: int, q: dict, size) -> str:
    """gen_sprites.frame_svg's paint, flash and fade; the Auditor stays planted (sinks a little on down)."""
    if size != BIG:
        # Galley Press is immovable: it shudders in place rather than falling over.
        if draw is galley_press:
            qq = dict(q)
            svg = G.frame_svg(lambda P, _q: draw(P, q), seed, dict(qq, down=0.0, lean=0.0), size)
            if q["down"]:
                svg = svg.replace('<g opacity="1"', f'<g opacity="{f(1 - 0.25 * q["down"])}"', 1)
            return svg
        return G.frame_svg(draw, seed, q, size)
    qq = dict(q)
    d = q["down"]
    svg = G.frame_svg(lambda P, _q: draw(P, q), seed, dict(qq, down=0.0), size, sink=True)
    if d:
        svg = svg.replace('<g opacity="1"', f'<g opacity="{f(1 - 0.2 * d)}"', 1)
    return svg


# ------------------------------------------------------------------ wind-ups

def swoosh(cx, cy, r, a0, a1, w=8) -> str:
    p0 = (cx + r * math.cos(math.radians(a0)), cy + r * math.sin(math.radians(a0)))
    p1 = (cx + r * math.cos(math.radians(a1)), cy + r * math.sin(math.radians(a1)))
    return (f'<path d="M {f(p0[0])} {f(p0[1])} A {r} {r} 0 0 1 {f(p1[0])} {f(p1[1])}" stroke="{INK}" stroke-width="{w + 6}" fill="none" stroke-linecap="round"/>'
            f'<path d="M {f(p0[0])} {f(p0[1])} A {r} {r} 0 0 1 {f(p1[0])} {f(p1[1])}" stroke="{BONE}" stroke-width="{w}" fill="none" stroke-linecap="round"/>')


def row_lines(y, n=4) -> str:
    return "".join(f'<path d="M -110 {y + k * 10} L 110 {y + k * 10}" stroke="{BONE}" stroke-width="4" opacity="{0.9 - k * 0.15}" stroke-linecap="round"/>' for k in range(n))


def tape_line() -> str:
    return (f'<path d="M -90 -80 L 90 -80" stroke="{INK}" stroke-width="12" fill="none"/>'
            f'<path d="M -90 -80 L 90 -80" stroke="{TAPE}" stroke-width="6" fill="none"/>')


def swell_ring(y, rx, ry) -> str:
    return "".join(f'<ellipse cx="0" cy="{y}" rx="{rx + k * 16}" ry="{ry + k * 5}" fill="none" stroke="{BONE}" stroke-width="{4 - k}" opacity="{0.9 - k * 0.25}"/>' for k in range(3))


POSES: dict[tuple[str, str], dict] = {
    ("auditor", "auditor_ledger_row"): dict(q=dict(arm=40, reach=0.6), acc=lambda: row_lines(-80)),
    ("auditor", "auditor_cosign"): dict(q=dict(arm=-30, reach=0.4), acc=lambda: tape_line()),
    ("auditor_phase2", "auditor_ledger_row"): dict(q=dict(arm=50, reach=0.8), acc=lambda: row_lines(-90, 5)),
    ("auditor_phase2", "auditor_closing_bell"): dict(q=dict(reach=1.0, wig=3.0), acc=lambda: swell_ring(-200, 160, 40)),
    ("witness_clerk", "witness_tape_line"): dict(q=dict(reach=1.0), t=(1.08, 0.94, 6, 4, 0), acc=tape_line, fit=0.92),
    ("witness_clerk", "witness_blot"): dict(q=dict(arm=30, reach=0.5), t=(1.12, 0.9, -8, 0, 0), acc=lambda: swoosh(20, -100, 60, -40, 40), fit=0.92),
    ("repossessor", "repossessor_foreclose"): dict(q=dict(arm=-20, reach=0.7), t=(1.06, 0.96, 4, 0, 0), acc=lambda: swell_ring(-20, 70, 14), fit=0.9),
    ("repossessor", "repossessor_swing"): dict(q=dict(arm=60, reach=0.8), t=(1.1, 0.92, 10, 6, 0), acc=lambda: swoosh(30, -140, 80, -50, 50), fit=0.9),
    ("galley_press", "galley_press_type_line"): dict(q=dict(reach=1.0), acc=lambda: row_lines(-40, 3)),
}


def folder(frames: str) -> str:
    return "enemies/auditor" if frames.startswith("auditor") else f"enemies/{frames}"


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
        fit = p.get("fit", 1.0)
        return f'<g transform="scale({f(fit)})">{body}</g>' if fit != 1.0 else body

    seed = 600 + list(POSES).index((frames, iid))
    return frame_svg(draw, seed, q, canvas(frames))


def windup_frames_tres(frames: str, iid: str) -> str:
    rel = f"assets/sprites/{folder(frames)}/windups/{frames}_{iid}"
    return ('[gd_resource type="SpriteFrames" load_steps=3 format=3]\n\n'
            f'[ext_resource type="Texture2D" path="res://{rel}_0.png" id="1"]\n'
            f'[ext_resource type="Texture2D" path="res://{rel}_1.png" id="2"]\n\n'
            '[resource]\nanimations = [{\n"frames": [{\n"duration": 1.0,\n"texture": ExtResource("1")\n}, '
            '{\n"duration": 1.0,\n"texture": ExtResource("2")\n}],\n"loop": false,\n"name": &"windup",\n"speed": 6.6667\n}, '
            '{\n"frames": [{\n"duration": 1.0,\n"texture": ExtResource("2")\n}],\n"loop": true,\n"name": &"idle",\n"speed": 1.0\n}]\n')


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
