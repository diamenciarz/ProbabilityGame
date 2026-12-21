"""Night 2 (the Brewery Wharves) sprites: the Vat-Mother's three phases, the Drayman, the Hop Bine, the
Head of Froth and its split half, their intent wind-ups, and the Rolling Keg projectile (art guide section 38).

Run: python3 tools/art/gen_night2_sprites.py && node tools/art/render_batch.js /tmp/bb_night2_sprites/jobs.json
     python3 tools/art/gen_night2_sprites.py --tres    (SpriteFrames for the sprites, wind-ups and kegs)
     Add `--only drayman,vat_mother` to either command to redo only those (keg ids work too).

Conventions are Night 1's (gen_sprites.py, gen_intent_telegraphs.py, gen_projectiles.py):
- Monsters: 256 x 296 PNG at 2x, feet at (128, 232); the Vat-Mother uses the boss canvas, 512 x 592 with
  the feet (the base of the Great Vat) at (256, 380). Animations idle 4, move 4, attack 4, hit 2, down 3
  in `<id>_frames.tres`; each Vat-Mother phase has its own SpriteFrames like Old Gloam's.
- Wind-ups: `windups/<frames>_<intent id>_{0,1}.png` and `<frames>_<intent id>.tres` with `windup`
  (frame 0 anticipation, frame 1 held) and `idle` (frame 1 looping), plus a Bone accent naming the attack.
- Rolling Keg: `assets/sprites/projectiles/rolling_keg/` and `rolling_keg_reversed/`, 192 x 192 at 2x,
  centred and facing east, `idle` (2 frames, the roll) and `lunge` (0.15 s, the hop on each step). The
  monster keg is dark oak with an Aimed orange and canal-sludge wake; the reversed keg, sent home by a
  hero, has a lamp-lit brass rim, sparks and a bright wake.
Painted with the sprite paint filter (displacement and grain), so the output is PNG.
"""
from __future__ import annotations

import json
import math
import sys
from pathlib import Path

import gen_sprites as G
import gen_projectiles as GP
from svgkit import ROOT, bell_path, f, svg_doc

TMP = Path("/tmp/bb_night2_sprites")
INK, BONE, LAMP = "#0E1420", "#E6E0D2", "#FFE08A"
FROTH, FROTH_D, FROTH_L = "#E4D3A6", "#A88C5A", "#F6EDD2"
WORT, WORT_D = "#8A5A1E", "#3E260E"
OAK, OAK_D, OAK_L = "#7A5230", "#40281A", "#A87C50"
IRON, IRON_L = "#3A3E46", "#8A909A"
BRASS, BRASS_D = "#C9A04A", "#6E5020"
VERD = "#5FA58E"
EYE = "#FFD27A"
BILE = "#B6E38F"
CANAL_BLACK = "#05080C"
AIMED, AIMED_DARK = GP.AIMED, GP.AIMED_DARK
BOSS = {"vat_mother", "vat_mother_phase2", "vat_mother_phase3"}
BIG = G.BIG


def rot(deg, x, y, inner):
    return G.rot(deg, x, y, inner)


def bubbles(cx, cy, rx, ry, n, seed, c=FROTH_L, rmin=3.0, rmax=9.0, wig=0.0) -> str:
    """A scatter of froth bubbles in an ellipse, each with a highlight; fixed per seed."""
    import random
    r = random.Random(seed)
    out = []
    for _ in range(n):
        a, d = r.uniform(0, 2 * math.pi), math.sqrt(r.uniform(0, 1))
        x, y = cx + math.cos(a) * rx * d, cy + math.sin(a) * ry * d + math.sin(wig + a * 3) * 2
        rr = r.uniform(rmin, rmax)
        out.append(f'<circle cx="{f(x)}" cy="{f(y)}" r="{f(rr)}" fill="{c}" stroke="{FROTH_D}" stroke-width="1.5" opacity="0.9"/>'
                   f'<circle cx="{f(x - rr * 0.35)}" cy="{f(y - rr * 0.35)}" r="{f(rr * 0.3)}" fill="#FFFFFF" opacity="0.7"/>')
    return "".join(out)


def froth_blob(P, cx, cy, rx, ry, lobes, seed, c=FROTH, sw=3.0, wig=0.0) -> str:
    """A lumpy foam outline: an ellipse of overlapping lobes."""
    import random
    r = random.Random(seed)
    pts = []
    for i in range(lobes):
        a = 2 * math.pi * i / lobes
        k = 1 + 0.08 * math.sin(wig + i * 1.7) + r.uniform(-0.05, 0.08)
        pts.append((cx + math.cos(a) * rx * k, cy + math.sin(a) * ry * k))
    d = f"M {f(pts[0][0])} {f(pts[0][1])} "
    for i in range(lobes):
        x0, y0 = pts[i]
        x1, y1 = pts[(i + 1) % lobes]
        mx, my = (x0 + x1) / 2, (y0 + y1) / 2
        ox, oy = mx - cx, my - cy
        ln = math.hypot(ox, oy) or 1
        bulge = 0.22 * math.hypot(x1 - x0, y1 - y0)
        d += f"Q {f(mx + ox / ln * bulge)} {f(my + oy / ln * bulge)} {f(x1)} {f(y1)} "
    return G.shape(P, d + "Z", c, sw)


def keg_side(P, cx, cy, w, h, c=OAK, hoop=IRON, ang=0.0) -> str:
    """A small oak keg seen from the side, iron-hooped, rotated by ang degrees."""
    x0, y0 = cx - w / 2, cy - h / 2
    body = (f'<path d="M {f(x0)} {f(y0 + h * 0.12)} Q {f(cx)} {f(y0 - h * 0.08)} {f(x0 + w)} {f(y0 + h * 0.12)} L {f(x0 + w)} {f(y0 + h * 0.88)} '
            f'Q {f(cx)} {f(y0 + h * 1.08)} {f(x0)} {f(y0 + h * 0.88)} Z" fill="{P(c)}" stroke="{P.edge(c)}" stroke-width="2.5"/>')
    for t in (0.25, 0.5, 0.75):
        body += f'<path d="M {f(x0 + w * t)} {f(y0 + h * 0.04)} L {f(x0 + w * t)} {f(y0 + h * 0.96)}" stroke="{OAK_D}" stroke-width="1.5" opacity="0.7"/>'
    for t in (0.2, 0.8):
        body += f'<path d="M {f(x0)} {f(y0 + h * t)} Q {f(cx)} {f(y0 + h * t - h * 0.06)} {f(x0 + w)} {f(y0 + h * t)}" stroke="{hoop}" stroke-width="{f(h * 0.09)}" fill="none"/>'
    return f'<g transform="rotate({f(ang)} {f(cx)} {f(cy)})">{body}</g>'


# ------------------------------------------------------------------ the Vat-Mother (boss canvas, feet = base of the vat)

def great_vat_back(P, slosh: float) -> str:
    return (f'<ellipse cx="0" cy="-122" rx="172" ry="30" fill="{OAK_D}" stroke="{INK}" stroke-width="3"/>'
            f'<ellipse cx="0" cy="-118" rx="156" ry="22" fill="{WORT_D}"/>'
            f'<ellipse cx="{f(slosh * 6)}" cy="-118" rx="140" ry="16" fill="{WORT}" opacity="0.8"/>')


def great_vat_front(P, slosh: float, phase: int) -> str:
    out = [f'<path d="M -172 -122 Q 0 -80 172 -122 L 160 -8 Q 0 22 -160 -8 Z" fill="{P(OAK)}" stroke="{P.edge(OAK)}" stroke-width="3.5"/>']
    for x in range(-150, 160, 26):  # staves
        out.append(f'<path d="M {x} {f(-112 + abs(x) * 0.05)} L {f(x * 0.93)} {f(-2 + abs(x) * -0.04)}" stroke="{OAK_D}" stroke-width="2" opacity="0.7"/>')
    for y, k in ((-104, 1.0), (-58, 0.96), (-16, 0.93)):  # iron hoops with rivets
        out.append(f'<path d="M {f(-171 * k)} {y} Q 0 {y + 40} {f(171 * k)} {y}" stroke="{IRON}" stroke-width="11" fill="none"/>'
                   f'<path d="M {f(-168 * k)} {y - 3} Q 0 {y + 36} {f(168 * k)} {y - 3}" stroke="{IRON_L}" stroke-width="2.5" fill="none" opacity="0.7"/>')
        out += [f'<circle cx="{x}" cy="{f(y + 40 * (1 - (x / 171) ** 2) * 0.5 + 2)}" r="3" fill="{IRON_L}"/>' for x in (-120, -60, 0, 60, 120)]
    # froth spilling over the rim and down the staves
    out.append(froth_blob(P, slosh * 4, -116, 176, 18, 22, 7, FROTH, 2.5, slosh))
    for x, ln in ((-130, 46), (-70, 70), (20, 38), (96, 58), (140, 30)):
        out.append(f'<path d="M {x} -110 q 4 {ln * 0.5} 0 {ln} q -4 6 -8 0 q -2 {-ln * 0.4} 0 {-ln}" fill="{FROTH}" stroke="{FROTH_D}" stroke-width="1.5"/>')
    if phase >= 2:  # sprung staves leaking wort
        out.append(f'<path d="M 62 -86 l 10 30 l -6 22" stroke="{INK}" stroke-width="3" fill="none"/>'
                   f'<path d="M 66 -60 q 12 20 6 56" stroke="{WORT}" stroke-width="6" fill="none" stroke-linecap="round" opacity="0.9"/>')
    if phase >= 3:
        out.append(f'<path d="M -84 -90 l -8 26 l 10 20 l -4 30" stroke="{INK}" stroke-width="3" fill="none"/>'
                   f'<path d="M -88 -50 q -16 24 -10 48" stroke="{WORT}" stroke-width="7" fill="none" stroke-linecap="round"/>')
    return "".join(out)


def shift_bell(P, cx, top, h, phase: int, ring: float) -> str:
    """The dented brass shift bell on its chain, with the Quiet Choir's tuning fork clamped to its lip."""
    b = bell_path(cx, top, h)
    x, y, r = (float(v) for v in b["clapper"].split(","))
    out = [f'<path d="M {f(cx)} {f(top - 30)} L {f(cx)} {f(top)}" stroke="{IRON}" stroke-width="5" stroke-dasharray="6 3"/>',
           f'<g transform="rotate({f(ring * 6)} {f(cx)} {f(top)})">',
           f'<path d="{b["crown"]}" fill="{P(BRASS)}" stroke="{P.edge(BRASS)}" stroke-width="3"/>',
           f'<path d="{b["body"]}" fill="{P(BRASS)}" stroke="{P.edge(BRASS)}" stroke-width="3.5"/>',
           f'<path d="{b["band"]}" fill="{BRASS_D}" opacity="0.6"/><path d="{b["shine"]}" fill="#F8E2A8" opacity="0.55"/>',
           f'<path d="{b["lip"]}" fill="{P(BRASS)}" stroke="{P.edge(BRASS)}" stroke-width="3"/>',
           # dents
           f'<path d="M {f(cx - h * 0.18)} {f(top + h * 0.5)} q {f(h * 0.06)} {f(h * 0.06)} {f(h * 0.12)} 0" stroke="{BRASS_D}" stroke-width="3" fill="none"/>'
           f'<path d="M {f(cx + h * 0.08)} {f(top + h * 0.3)} q {f(h * 0.05)} {f(h * 0.05)} {f(h * 0.1)} 0" stroke="{BRASS_D}" stroke-width="2.5" fill="none"/>',
           f'<circle cx="{f(x)}" cy="{f(y)}" r="{f(r)}" fill="#4A3418"/>']
    # the tuning fork clamped to the lip, humming verdigris
    fx, fy = cx + h * 0.42, top + h * 0.86
    out.append(f'<g transform="rotate(-28 {f(fx)} {f(fy)})"><path d="M {f(fx)} {f(fy)} l 0 {f(-h * 0.5)} M {f(fx - 7)} {f(fy - h * 0.5)} l 0 {f(-h * 0.42)} '
               f'M {f(fx + 7)} {f(fy - h * 0.5)} l 0 {f(-h * 0.42)} M {f(fx - 7)} {f(fy - h * 0.5)} L {f(fx + 7)} {f(fy - h * 0.5)}" '
               f'stroke="{VERD}" stroke-width="5" stroke-linecap="round" fill="none"/>'
               f'<rect x="{f(fx - 9)}" y="{f(fy - 6)}" width="18" height="10" fill="{IRON}" stroke="{INK}" stroke-width="2"/></g>')
    if phase >= 3:  # cracked, ringing on its own
        out.append(f'<path d="M {f(cx - 4)} {f(top + h * 0.2)} l 8 {f(h * 0.22)} l -10 {f(h * 0.2)} l 8 {f(h * 0.3)}" stroke="{BILE}" stroke-width="4" fill="none"/>')
    out.append("</g>")
    return "".join(out)


def _vat_mother(P, q: dict, phase: int) -> str:
    froth = (FROTH, "#CDB680", "#B49A66")[phase - 1]
    shade = (FROTH_D, "#8E7444", "#74582E")[phase - 1]
    eye = (EYE, EYE, BILE)[phase - 1]
    w, d = q["wig"], q["down"]
    bob = q["bob"] * 1.5
    slosh = math.sin(w)
    sink = 250 * d
    out = [great_vat_back(P, slosh)]
    body = []
    # the froth column rising out of the wort, narrowing to the shoulders
    body.append(G.shape(P, "M -120 -118 Q -138 -190 -96 -246 Q -70 -282 0 -284 Q 70 -282 96 -246 Q 138 -190 120 -118 Z", froth, 3.5))
    body.append(f'<path d="M 60 -130 Q 112 -170 92 -244" stroke="{shade}" stroke-width="22" fill="none" opacity="0.55" stroke-linecap="round"/>')
    body.append(bubbles(0, -190, 110, 60, 26, 11 + phase, FROTH_L, 3, 10, w))
    # the chest hollow where the bell hangs
    body.append(f'<ellipse cx="0" cy="-200" rx="54" ry="60" fill="{WORT_D}" stroke="{shade}" stroke-width="5"/>'
                f'<ellipse cx="0" cy="-196" rx="40" ry="46" fill="{CANAL_BLACK}" opacity="0.6"/>')
    body.append(shift_bell(P, 0, -238, 72, phase, math.sin(w * 2) * (0.4 + q["reach"])))
    # barrel hoops round her as ribs: whole, bent, then snapped
    hoops = [(-150, 118, 22), (-196, 112, 20), (-240, 92, 16)]
    for i, (y, rx, ry) in enumerate(hoops):
        if phase == 1 or (phase == 2 and i != 1):
            body.append(f'<path d="M {-rx} {y} Q 0 {y + ry * 2} {rx} {y}" stroke="{IRON}" stroke-width="10" fill="none"/>'
                        f'<path d="M {-rx + 4} {y - 3} Q 0 {y + ry * 2 - 4} {rx - 4} {y - 3}" stroke="{IRON_L}" stroke-width="2.5" fill="none" opacity="0.7"/>')
        elif phase == 2:  # bent outwards
            body.append(f'<path d="M {-rx} {y} Q -40 {y + ry * 2.6} 10 {y + ry * 1.4} Q 70 {y + ry * 2.4} {rx + 10} {y - 14}" stroke="{IRON}" stroke-width="10" fill="none"/>')
        else:  # snapped ends sticking out
            body.append(f'<path d="M {-rx} {y} Q -60 {y + ry * 1.9} -22 {y + ry * 1.8}" stroke="{IRON}" stroke-width="10" fill="none" stroke-linecap="round"/>'
                        f'<path d="M 30 {y + ry * 1.6} Q 70 {y + ry * 1.4} {rx + 18} {y - 22}" stroke="{IRON}" stroke-width="10" fill="none" stroke-linecap="round"/>')
    # arms: the west one a froth ladle-arm, the east one cradling a keg to roll
    lift = q["arm"]
    arm_w = G.tentacle(P, [((-92, -244), (-150, -230), (-176, -170 + slosh * 6), (-170, -124))], 34, 18, froth, False)
    arm_w += f'<path d="M -176 -170 l 18 6" stroke="{IRON}" stroke-width="9"/>'
    arm_w += G.shape(P, "M -186 -128 Q -170 -108 -150 -126 L -160 -132 Z", OAK_L, 2.5)  # ladle bowl
    body.append(arm_w)
    keg = keg_side(P, 186, -230, 62, 74, OAK, IRON, 90 + lift * 0.6)
    arm_e = (G.tentacle(P, [((92, -244), (140, -262), (170, -250), (176, -228))], 34, 20, froth, False) + keg
             + f'<path d="M 150 -258 l 4 18" stroke="{IRON}" stroke-width="9"/>')
    # attack: the keg arm swings down and forward to roll the keg out (reach), wind-ups lift it (arm < 0)
    body.append(rot(lift * 0.35 + q["reach"] * 55, 96, -244, arm_e))
    # the head: a foam brewster's cap over a wort face with lamp eyes
    hx, hy = 0, -306
    body.append(froth_blob(P, hx, hy, 46, 40, 12, 3, froth, 3, w))
    body.append(f'<ellipse cx="{hx}" cy="{hy + 8}" rx="30" ry="24" fill="{WORT_D}"/>')
    body.append(froth_blob(P, hx, hy - 30, 56, 18, 14, 5, FROTH_L, 2.5, w))  # cap brim of foam
    body.append(bubbles(hx, hy - 40, 40, 10, 8, 21, FROTH_L, 3, 7, w))
    for ex in (-12, 12):
        body.append(f'<ellipse cx="{hx + ex}" cy="{hy + 4}" rx="7" ry="4" fill="{eye}"/><ellipse cx="{hx + ex}" cy="{hy + 4}" rx="13" ry="8" fill="{eye}" opacity="0.25"/>')
    body.append(f'<path d="M {hx - 12} {hy + 22} Q {hx} {hy + 16 - q["reach"] * 8} {hx + 12} {hy + 22}" stroke="{CANAL_BLACK}" stroke-width="4" fill="none"/>')
    if phase >= 2:  # sloughing froth and wort running from the chest
        body.append(f'<path d="M -20 -150 q -6 30 4 48 M 22 -146 q 10 26 0 44" stroke="{WORT}" stroke-width="8" fill="none" stroke-linecap="round" opacity="0.85"/>')
    if phase >= 3:
        body.append(f'<path d="M -96 -246 q -20 20 -14 50 M 98 -230 q 20 24 8 60" stroke="{shade}" stroke-width="12" fill="none" stroke-linecap="round"/>')
        body.append(f'<circle cx="0" cy="-200" r="70" fill="{BILE}" opacity="0.12"/>')
    # a hit knocks her back; dying she sinks into her vat
    knock = q["knock"] * 0.6
    # clipped at the vat's rim, so sinking she goes down into the wort, not out of the bottom of the vat
    out.append(f'<clipPath id="vatrim"><rect x="-300" y="-430" width="600" height="318"/></clipPath>'
               f'<g clip-path="url(#vatrim)"><g transform="translate({f(knock)} {f(bob + sink)})">{"".join(body)}</g></g>')
    out.append(great_vat_front(P, slosh, phase))
    if d:
        out.append(froth_blob(P, 0, -122, 150 + 30 * d, 22 + 30 * d, 20, 9, froth, 2.5, w))
        out.append(bubbles(0, -130, 140, 20 + 20 * d, int(12 + 20 * d), 31, FROTH_L, 4, 11, w))
    return "".join(out)


def vat_mother(P, q):
    return _vat_mother(P, q, 1)


def vat_mother_phase2(P, q):
    return _vat_mother(P, q, 2)


def vat_mother_phase3(P, q):
    return _vat_mother(P, q, 3)


# ------------------------------------------------------------------ Night 2 monsters (256 x 296, feet at 0, 0)

def drayman(P, q: dict) -> str:
    """Corrupted citizen: a broad brewery drayman in a leather apron and flat cap, black canal water at his
    collar, dark eyes, hoisting a hand-cask over his head to lob it."""
    shirt, apron, skin, cap, trousers = "#6E5A48", "#5A3A22", "#B9A48E", "#2A2622", "#33302C"
    rim = "#E8B866"
    out = [G.legs(P, q, (-30, 6), -76, 22, trousers, "#1C1814", 8)]
    torso = "M -46 -74 L 46 -74 Q 58 -126 40 -160 Q 0 -176 -40 -160 Q -58 -126 -46 -74 Z"
    out.append(f'<path d="{torso}" fill="none" stroke="{rim}" stroke-width="8" stroke-linejoin="round" opacity="0.6"/>')
    out.append(G.shape(P, torso, shirt))
    out.append(G.shape(P, "M -32 -150 L 32 -150 L 38 -64 Q 0 -54 -38 -64 Z", apron, 2.5))
    out.append(f'<path d="M -26 -150 L -36 -172 M 26 -150 L 36 -172" stroke="{apron}" stroke-width="5"/>')
    out.append(f'<rect x="-10" y="-118" width="20" height="14" rx="3" fill="none" stroke="{BRASS}" stroke-width="3"/>')  # buckle
    # black canal water welling at the collar and running down
    out.append(f'<path d="M -30 -162 Q 0 -150 30 -162 Q 24 -146 0 -144 Q -24 -146 -30 -162 Z" fill="{CANAL_BLACK}"/>')
    for x, ln in ((-18, 30), (-4, 46), (14, 24), (24, 38)):
        out.append(f'<path d="M {x} -150 q 2 {ln * 0.5} 0 {ln}" stroke="{CANAL_BLACK}" stroke-width="4" stroke-linecap="round" opacity="0.9"/>')
    # head: broad, stubbled, flat cap, black eyes
    out.append(G.circ(P, 0, -184, 22, skin))
    out.append(G.shape(P, "M -26 -192 Q 0 -216 28 -196 L 34 -190 L -24 -188 Z", cap, 2.5))
    for ex in (-8, 8):
        out.append(f'<ellipse cx="{ex}" cy="-182" rx="4.5" ry="5" fill="{CANAL_BLACK}"/>')
    out.append(f'<circle cx="9" cy="-183" r="1.4" fill="{BILE}"/>')
    out.append(f'<path d="M -8 -170 Q 0 -166 8 -170" stroke="#3A2A22" stroke-width="2.5" fill="none"/>')
    # arms raised with the hand-cask; arm < 0 lifts it higher (wind-up), reach throws it forward
    lift = max(-1.0, min(1.0, -q["arm"] / 70))
    cy = -236 - 18 * max(0.0, lift) + q["bob"]
    cx = 6 + q["reach"] * 40
    arms = (f'<path d="M -38 -150 Q -48 -196 {f(cx - 24)} {f(cy + 16)}" stroke="{shirt}" stroke-width="15" fill="none" stroke-linecap="round"/>'
            f'<path d="M 38 -150 Q 48 -196 {f(cx + 24)} {f(cy + 16)}" stroke="{shirt}" stroke-width="15" fill="none" stroke-linecap="round"/>')
    out.append(arms)
    out.append(keg_side(P, cx, cy, 52, 40, OAK_L, IRON, -6 + q["reach"] * 40))
    out.append(G.circ(P, cx - 24, cy + 14, 8, skin, 2) + G.circ(P, cx + 24, cy + 14, 8, skin, 2))
    return f'<g transform="scale(0.86)">{"".join(out)}</g>'


def hop_bine(P, q: dict) -> str:
    """Canal-born, rooted: a dark-green canal vine coiled round a wharf timber pile, hop cones and thorns,
    tendrils that reach out and hook a unit to pull it in."""
    vine, vine_d, hop, thorn = "#2F5A2E", "#163018", "#9CC06A", "#D8D2B0"
    w = q["wig"]
    sway = math.sin(w) * 4 + q["step"] * 4
    out = []
    # the pile: a tarred timber post standing in a ring of black water
    out.append(f'<ellipse cx="0" cy="0" rx="58" ry="14" fill="{CANAL_BLACK}" opacity="0.8"/>')
    out.append(G.shape(P, "M -24 4 L -22 -196 Q 0 -206 22 -196 L 24 4 Z", "#4A3A2A", 3))
    out.append(f'<ellipse cx="0" cy="-198" rx="22" ry="7" fill="#7A6040" stroke="#2A2018" stroke-width="2"/>'
               f'<ellipse cx="0" cy="-198" rx="12" ry="4" fill="none" stroke="#4A3A2A" stroke-width="2"/>')
    out.append(f'<path d="M -14 -180 L -12 -10 M 8 -186 L 10 -20" stroke="#2A2018" stroke-width="2" opacity="0.6"/>')
    # the vine coiling round it, back strands first
    for k in range(5):
        y = -24 - k * 38
        out.append(f'<path d="M -30 {y} Q 0 {y - 22} 30 {y - 12}" stroke="{vine_d}" stroke-width="10" fill="none" opacity="0.8"/>')
    for k in range(5):
        y = -14 - k * 38
        out.append(f'<path d="M 30 {y - 22} Q {f(4 + sway)} {y + 8} -30 {y - 10}" stroke="{vine}" stroke-width="13" fill="none" stroke-linecap="round"/>'
                   f'<path d="M 26 {y - 22} Q {f(2 + sway)} {y + 2} -26 {y - 12}" stroke="#5A8A4A" stroke-width="3" fill="none" opacity="0.7"/>')
        for tx in (-12, 14):  # thorns
            out.append(f'<path d="M {tx} {y - 6} l 4 -10 l 3 10 Z" fill="{thorn}" stroke="{INK}" stroke-width="1.2"/>')
    # hop cones and leaves
    for x, y in ((-30, -70), (30, -128), (-26, -168), (28, -40)):
        out.append(G.shape(P, f"M {x} {y} q 10 4 6 18 q -6 10 -12 0 q -4 -14 6 -18 Z", hop, 2)
                   + f'<path d="M {x - 3} {y + 6} l 8 2 M {x - 4} {y + 11} l 8 2" stroke="#5A7A3A" stroke-width="1.5"/>')
    for x, y, a in ((-36, -108, -30), (38, -88, 30), (34, -176, 40)):
        out.append(rot(a, x, y, G.shape(P, f"M {x} {y} q 14 -16 26 0 q -12 14 -26 0 Z", vine, 2)))
    # a crown of tendrils at the top, swaying
    for k, (dx, h) in enumerate(((-30, 50), (0, 66), (30, 46))):
        tip = (dx * 1.6 + math.sin(w + k) * 8, -200 - h)
        out.append(G.tentacle(P, [((dx * 0.4, -196), (dx, -214), (dx * 1.4 + sway, -200 - h * 0.7), tip)], 9, 2, vine, False))
    # the pulling tendril: lashes out east on attack (reach) and curls back with a hook
    r = q["reach"]
    ex, ey = 40 + 70 * r, -150 + 40 * r
    out.append(G.tentacle(P, [((14, -150), (40 + 20 * r, -190 + 10 * r), (60 + 50 * r, -170 + 30 * r), (ex, ey))], 12, 4, vine, False))
    out.append(f'<path d="M {f(ex)} {f(ey)} q 14 -2 12 14 q -2 8 -10 6" stroke="{thorn}" stroke-width="4" fill="none" stroke-linecap="round"/>')
    for k in range(3):  # black water dripping off the coils
        out.append(f'<ellipse cx="{-22 + k * 20}" cy="{f(-30 + ((q["puff"] * 30 + k * 11) % 28))}" rx="2.5" ry="4.5" fill="#3A6A6E" opacity="0.8"/>')
    return f'<g transform="scale(0.82)">{"".join(out)}</g>'


def _froth_body(P, q: dict, s: float, seed: int, split: bool) -> str:
    """A frothing heap of eldritch beer foam on a puddle of dark wort, two small dark eyes and a gaping mouth."""
    w = q["wig"]
    swell = 1 + 0.05 * math.sin(w * 1.5) + 0.1 * q["reach"]
    lunge = q["reach"] * 16
    out = [f'<ellipse cx="0" cy="-2" rx="{f(66 * s)}" ry="{f(12 * s)}" fill="{WORT_D}" opacity="0.9"/>'
           f'<ellipse cx="0" cy="-4" rx="{f(54 * s)}" ry="{f(8 * s)}" fill="{WORT}" opacity="0.8"/>']
    body = []
    body.append(froth_blob(P, 0, -40 * s, 54 * s, 38 * s, 14, seed, FROTH, 3, w))  # base heap
    body.append(f'<path d="M {f(-50 * s)} {f(-32 * s)} Q 0 {f(-4 * s)} {f(50 * s)} {f(-32 * s)}" stroke="{WORT}" stroke-width="{f(10 * s)}" fill="none" opacity="0.65"/>')
    body.append(froth_blob(P, -8 * s, -84 * s, 40 * s, 32 * s, 12, seed + 1, FROTH, 3, w + 1))  # top heap
    body.append(froth_blob(P, 10 * s, -112 * s, 22 * s, 18 * s, 9, seed + 2, FROTH_L, 2.5, w + 2))
    body.append(bubbles(0, -70 * s, 46 * s, 40 * s, 14 if not split else 8, seed + 3, FROTH_L, 3 * s, 9 * s, w))
    # eyes and mouth in the foam
    for ex in (-14, 10):
        body.append(f'<ellipse cx="{f(ex * s)}" cy="{f(-80 * s)}" rx="{f(6 * s)}" ry="{f(7 * s)}" fill="{CANAL_BLACK}"/>'
                    f'<circle cx="{f((ex + 2) * s)}" cy="{f(-82 * s)}" r="{f(1.8 * s)}" fill="{EYE}"/>')
    body.append(f'<ellipse cx="{f(-2 * s)}" cy="{f(-52 * s)}" rx="{f(16 * s)}" ry="{f((7 + 6 * q["reach"]) * s)}" fill="{WORT_D}" stroke="{FROTH_D}" stroke-width="2"/>')
    if split:  # a raw seam where it tore from its other half
        body.append(f'<path d="M {f(-40 * s)} {f(-20 * s)} l {f(10 * s)} {f(-16 * s)} l {f(-6 * s)} {f(-14 * s)} l {f(12 * s)} {f(-18 * s)} l {f(-4 * s)} {f(-20 * s)}" '
                    f'stroke="{WORT}" stroke-width="{f(5 * s)}" fill="none" stroke-linecap="round"/>')
    out.append(f'<g transform="translate({f(lunge)} 0) translate(0 {f(-40 * s)}) scale({f(swell)}) translate(0 {f(40 * s)})">{"".join(body)}</g>')
    if q["reach"] > 0.5:  # a slop of froth thrown forward
        out.append(f'<circle cx="{f((60 + lunge) * s)}" cy="{f(-50 * s)}" r="{f(12 * s)}" fill="{FROTH}" stroke="{FROTH_D}" stroke-width="2"/>'
                   f'<circle cx="{f((78 + lunge) * s)}" cy="{f(-62 * s)}" r="{f(7 * s)}" fill="{FROTH}" stroke="{FROTH_D}" stroke-width="2"/>')
    for k in range(3):  # rising foam flecks
        y = -110 * s - ((q["puff"] * 40 + k * 14) % 40) * s
        out.append(f'<circle cx="{f((-20 + k * 20) * s)}" cy="{f(y)}" r="{f(3 * s)}" fill="{FROTH_L}" opacity="0.8"/>')
    return "".join(out)


def head_of_froth(P, q: dict) -> str:
    return _froth_body(P, q, 1.25, 41, False)


def head_of_froth_split(P, q: dict) -> str:
    """The half left when a Head of Froth splits on a big hit: the same foam at a little over half the size."""
    return _froth_body(P, q, 0.72, 47, True)


def quiet_choir(P, q: dict, turned: bool = False) -> str:
    """A Quiet Choir watcher: a tall grey-robed figure standing perfectly still, hood up, mouth stitched into a
    smile, head tilted. Turned away, only the robe's back and the hood show."""
    robe, robe_d, skin = "#8E9298", "#5E6268", "#C9C2B6"
    out = [G.shape(P, "M -30 0 Q -34 -120 -20 -176 Q 0 -190 20 -176 Q 34 -120 30 0 Z", robe, 3)]
    out.append(f'<path d="M -10 -170 L -14 -6 M 10 -170 L 14 -6" stroke="{robe_d}" stroke-width="3" opacity="0.7"/>')
    if turned:
        out.append(G.shape(P, "M -22 -174 Q -26 -214 0 -222 Q 26 -214 22 -174 Q 0 -166 -22 -174 Z", robe_d, 3))
        return "".join(out)
    out.append(f'<g transform="rotate(-14 0 -196)">'
               + G.shape(P, "M -24 -172 Q -28 -216 0 -224 Q 28 -216 24 -172 Q 0 -164 -24 -172 Z", robe_d, 3)
               + G.circ(P, 0, -192, 15, skin, 2)
               + f'<ellipse cx="-6" cy="-196" rx="2.4" ry="1.4" fill="{INK}"/><ellipse cx="6" cy="-196" rx="2.4" ry="1.4" fill="{INK}"/>'
               + f'<path d="M -9 -186 Q 0 -179 9 -186" stroke="#6A2A2A" stroke-width="2" fill="none"/>'
               + "".join(f'<path d="M {x} -188 l 0 5" stroke="{INK}" stroke-width="1.3"/>' for x in (-6, -3, 0, 3, 6))
               + "</g>")
    out.append(f'<path d="M -16 -120 Q 0 -110 16 -120" stroke="{robe_d}" stroke-width="5" fill="none"/>')  # folded hands under the sleeves
    return "".join(out)


CHARACTERS = {
    "enemies/drayman": (drayman, 51),
    "enemies/hop_bine": (hop_bine, 52),
    "enemies/head_of_froth": (head_of_froth, 53),
    "enemies/head_of_froth_split": (head_of_froth_split, 54),
    "enemies/vat_mother": (vat_mother, 61),
    "enemies/vat_mother/vat_mother_phase2": (vat_mother_phase2, 62),
    "enemies/vat_mother/vat_mother_phase3": (vat_mother_phase3, 63),
}


def canvas(name: str):
    return BIG if name in BOSS else (G.W, G.H, G.FEET)


def frame_svg(draw, seed: int, q: dict, size) -> str:
    """gen_sprites.frame_svg's paint, flash and fade; the boss stays planted in its vat (it sinks inside the draw)."""
    if size != BIG:
        return G.frame_svg(draw, seed, q, size)
    qq = dict(q)
    d = q["down"]
    svg = G.frame_svg(lambda P, _q: draw(P, q), seed, dict(qq, down=0.0), size, sink=True)
    if d:  # fade and desaturate a little as she sinks, like a falling sprite
        svg = svg.replace('<g opacity="1"', f'<g opacity="{f(1 - 0.2 * d)}"', 1)
    return svg


# ------------------------------------------------------------------ wind-ups (gen_intent_telegraphs conventions)

def swoosh(cx, cy, r, a0, a1, w=8) -> str:
    p0 = (cx + r * math.cos(math.radians(a0)), cy + r * math.sin(math.radians(a0)))
    p1 = (cx + r * math.cos(math.radians(a1)), cy + r * math.sin(math.radians(a1)))
    return (f'<path d="M {f(p0[0])} {f(p0[1])} A {r} {r} 0 0 1 {f(p1[0])} {f(p1[1])}" stroke="{INK}" stroke-width="{w + 6}" fill="none" stroke-linecap="round"/>'
            f'<path d="M {f(p0[0])} {f(p0[1])} A {r} {r} 0 0 1 {f(p1[0])} {f(p1[1])}" stroke="{BONE}" stroke-width="{w}" fill="none" stroke-linecap="round"/>')


def lob_arc(x0, y0, x1, y1, h) -> str:
    d = f"M {x0} {y0} Q {(x0 + x1) / 2} {y0 - h} {x1} {y1}"
    return (f'<path d="{d}" stroke="{INK}" stroke-width="12" fill="none" stroke-dasharray="14 10" stroke-linecap="round"/>'
            f'<path d="{d}" stroke="{BONE}" stroke-width="6" fill="none" stroke-dasharray="14 10" stroke-linecap="round"/>')


def hook_in(x, y) -> str:
    return (f'<path d="M {x} {y} l -30 0 m 10 -10 l -10 10 l 10 10" stroke="{INK}" stroke-width="12" fill="none" stroke-linecap="round"/>'
            f'<path d="M {x} {y} l -30 0 m 10 -10 l -10 10 l 10 10" stroke="{BONE}" stroke-width="6" fill="none" stroke-linecap="round"/>')


def swell_ring(y, rx, ry) -> str:
    return "".join(f'<ellipse cx="0" cy="{y}" rx="{rx + k * 16}" ry="{ry + k * 5}" fill="none" stroke="{BONE}" stroke-width="{4 - k}" opacity="{0.9 - k * 0.25}"/>' for k in range(3))


def roll_lines(x, y, n=3) -> str:
    return "".join(f'<path d="M {x + k * 22} {y - 18 + k * 6} l 30 0" stroke="{BONE}" stroke-width="5" stroke-linecap="round" opacity="{0.9 - k * 0.2}"/>' for k in range(n))


# (frames name, intent id) -> pose overrides, body transform (sx, sy, rot, dx, dy) for the held frame, accent
POSES: dict[tuple[str, str], dict] = {
    ("drayman", "drayman_cask_lob"): dict(q=dict(arm=-80), t=(0.94, 1.08, -8, 0, 0), acc=lambda: lob_arc(36, -196, 112, -24, 40), fit=0.88),
    ("drayman", "drayman_shove"): dict(q=dict(arm=20, reach=0.3), t=(1.12, 0.9, 10, 6, 0), acc=lambda: swoosh(20, -110, 76, -50, 40), fit=0.9),
    ("hop_bine", "hop_bine_pull"): dict(q=dict(reach=1.0), t=(1.0, 1.0, 6, 0, 0), acc=lambda: hook_in(104, -100)),
    ("hop_bine", "hop_bine_lash"): dict(q=dict(reach=0.5, wig=2.0), t=(1.08, 0.94, -8, 0, 0), acc=lambda: swoosh(10, -140, 72, -60, 30)),
    ("head_of_froth", "froth_slosh"): dict(q=dict(reach=0.4), t=(1.2, 0.86, 8, -6, 0), acc=lambda: swoosh(40, -70, 60, -40, 50)),
    ("head_of_froth", "froth_swell"): dict(q=dict(reach=0.2), t=(1.24, 1.2, 0, 0, 0), acc=lambda: swell_ring(-8, 80, 16)),
    ("head_of_froth_split", "froth_spatter"): dict(q=dict(reach=0.4), t=(1.2, 0.86, 8, -4, 0), acc=lambda: swoosh(30, -50, 44, -40, 50, 6)),
    ("vat_mother", "vat_keg_roll"): dict(q=dict(arm=-70), acc=lambda: roll_lines(150, -110)),
    ("vat_mother", "vat_ladle_sweep"): dict(q=dict(wig=2.2), acc=lambda: swoosh(-150, -150, 120, 110, 220, 10)),
    ("vat_mother_phase2", "vat_keg_volley"): dict(q=dict(arm=-90), acc=lambda: roll_lines(150, -120) + roll_lines(150, -60)),
    ("vat_mother_phase2", "vat_froth_surge"): dict(q=dict(reach=0.6), acc=lambda: swell_ring(-130, 190, 34)),
    ("vat_mother_phase3", "vat_keg_roll"): dict(q=dict(arm=-70), acc=lambda: roll_lines(150, -110)),
    ("vat_mother_phase3", "vat_last_orders"): dict(q=dict(reach=1.0, wig=3.4), acc=lambda: swell_ring(-200, 200, 60) + swoosh(0, -230, 130, -150, -30, 10)),
}
SMALL = {"head_of_froth_split"}


def folder(frames: str) -> str:
    return "enemies/vat_mother" if frames.startswith("vat_mother") else f"enemies/{frames}"


def windup_png(frames: str, iid: str, fr: int) -> Path:
    return ROOT / f"assets/sprites/{folder(frames)}/windups/{frames}_{iid}_{fr}.png"


def windup_svg(frames: str, iid: str, fr: int) -> str:
    p = POSES[(frames, iid)]
    q = G.pose("idle", 1)
    q.update(p["q"])
    sx, sy, rt, dx, dy = p.get("t", (1, 1, 0, 0, 0))
    k = 1.0 if fr == 1 else 0.5
    sx, sy, rt, dx, dy = 1 + (sx - 1) * k, 1 + (sy - 1) * k, rt * k, dx * k, dy * k
    if fr == 0:  # anticipation: halfway through the pose curves too
        q = {key: (v * 0.5 if key in p["q"] else v) for key, v in q.items()}
    grow = 1.15 if frames in SMALL else 1.0
    base = globals()[frames]
    boss = frames in BOSS

    def draw(P, qq):
        body = base(P, qq)
        if frames in SMALL:  # an Ink keyline so the small body reads on dark planks and water
            key = (f'<defs><filter id="key" x="-20%" y="-20%" width="140%" height="140%">'
                   f'<feMorphology in="SourceAlpha" operator="dilate" radius="4" result="m"/>'
                   f'<feFlood flood-color="{INK}"/><feComposite in2="m" operator="in"/></filter></defs>')
            body = f'{key}<g filter="url(#key)">{body}</g>' + body
        if not boss:
            body = f'<g transform="translate({f(dx)} {f(dy)}) rotate({f(rt)}) scale({f(sx * grow)} {f(sy * grow)})">{body}</g>'
        body += p["acc"]() if fr == 1 else ""
        fit = p.get("fit", 1.0)
        return f'<g transform="scale({f(fit)})">{body}</g>' if fit != 1.0 else body

    seed = 500 + list(POSES).index((frames, iid))
    return frame_svg(draw, seed, q, canvas(frames))


def windup_frames_tres(frames: str, iid: str) -> str:
    rel = f"assets/sprites/{folder(frames)}/windups/{frames}_{iid}"
    return ('[gd_resource type="SpriteFrames" load_steps=3 format=3]\n\n'
            f'[ext_resource type="Texture2D" path="res://{rel}_0.png" id="1"]\n'
            f'[ext_resource type="Texture2D" path="res://{rel}_1.png" id="2"]\n\n'
            '[resource]\nanimations = [{\n"frames": [{\n"duration": 1.0,\n"texture": ExtResource("1")\n}, '
            '{\n"duration": 1.0,\n"texture": ExtResource("2")\n}],\n"loop": false,\n"name": &"windup",\n"speed": 6.6667\n}, '
            '{\n"frames": [{\n"duration": 1.0,\n"texture": ExtResource("2")\n}],\n"loop": true,\n"name": &"idle",\n"speed": 1.0\n}]\n')


# ------------------------------------------------------------------ the Rolling Keg (gen_projectiles conventions)

KEGS = ["rolling_keg", "rolling_keg_reversed"]
KEG_SCALE = 1.3   # the keg body about 55 px long on screen at 1x, a little over the round shot


def _keg(w: float, reversed_: bool) -> tuple[str, str]:
    """An iron-hooped oak keg rolling east, drawn end-on-ish so its roll reads: staves turn with the wobble."""
    defs = ('<linearGradient id="oak" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#B08458"/>'
            '<stop offset="0.45" stop-color="#7A5230"/><stop offset="1" stop-color="#3A2414"/></linearGradient>'
            '<radialGradient id="lampglow"><stop offset="0" stop-color="#FFE7A8" stop-opacity="0.9"/>'
            '<stop offset="1" stop-color="#FFE7A8" stop-opacity="0"/></radialGradient>')
    hoop = "#E0B45A" if reversed_ else IRON
    hoop_l = "#FFF0B8" if reversed_ else IRON_L
    # the wake behind it (west): sludge and Aimed orange for the monster keg, lamp-light and sparks once turned
    if reversed_:
        wake = (f'<path d="M -30 -30 Q -70 -26 -92 -8 Q -70 4 -92 22 Q -66 30 -30 30 Z" fill="url(#lampglow)"/>'
                + "".join(f'<path d="M {x} {y} l {l} 0" stroke="#FFF0B8" stroke-width="3" stroke-linecap="round" opacity="0.9"/>'
                          for x, y, l in ((-60, -18 + 4 * w, -18), (-72, 6 - 3 * w, -14), (-56, 20, -20)))
                + "".join(f'<circle cx="{f(x)}" cy="{f(y)}" r="{r}" fill="#FFE08A" stroke="#7A4A10" stroke-width="1"/>'
                          for x, y, r in ((-48 - 6 * w, -30, 3), (-64, 28 + 3 * w, 2.5), (-80 + 4 * w, -4, 2))))
    else:
        wake = (f'<path d="M -28 -26 Q -64 -30 -88 -14 Q -64 -2 -86 14 Q -62 30 -28 28 Z" fill="#1E2A20" opacity="0.85"/>'
                f'<path d="M -30 -20 Q -58 -20 -76 -10 M -30 18 Q -58 20 -78 10" stroke="{AIMED}" stroke-width="5" fill="none" stroke-linecap="round"/>'
                f'<path d="M -40 0 l -36 {f(2 * w)}" stroke="{AIMED}" stroke-width="3" opacity="0.7" stroke-linecap="round"/>'
                + "".join(f'<ellipse cx="{f(x)}" cy="{f(y)}" rx="4" ry="3" fill="#3A5A3A" stroke="{INK}" stroke-width="1"/>' for x, y in ((-70, -24 + 3 * w), (-84, 18)))
                )
    ang = 22 * w
    staves = "".join(f'<path d="M {f(-30 + ((k * 15 + ang) % 60))} -32 L {f(-30 + ((k * 15 + ang) % 60))} 32" stroke="#3A2414" stroke-width="2.5" opacity="0.75"/>' for k in range(4))
    body = (f'<path d="M -32 -30 Q 0 -40 32 -30 L 32 30 Q 0 40 -32 30 Z" fill="url(#oak)" stroke="#1E140C" stroke-width="3"/>'
            f'<clipPath id="kc"><path d="M -32 -30 Q 0 -40 32 -30 L 32 30 Q 0 40 -32 30 Z"/></clipPath>'
            f'<g clip-path="url(#kc)">{staves}</g>'
            + "".join(f'<path d="M {x} -34 Q {x + 3} 0 {x} 34" stroke="{hoop}" stroke-width="7" fill="none"/>'
                      f'<path d="M {x - 2} -32 Q {x + 1} -10 {x - 2} 6" stroke="{hoop_l}" stroke-width="2" fill="none" opacity="0.8"/>' for x in (-22, 22))
            # the leading head of the keg (east), with its bung
            + f'<ellipse cx="32" cy="0" rx="10" ry="31" fill="#A87C50" stroke="#1E140C" stroke-width="3"/>'
            f'<ellipse cx="32" cy="0" rx="10" ry="31" fill="none" stroke="{hoop}" stroke-width="5"/>'
            f'<circle cx="{f(32 + 2 * math.sin(ang / 20))}" cy="{f(10 * math.sin(math.radians(ang * 4)))}" r="4" fill="#3A2414"/>')
    if reversed_:  # a lamp-lit brass rim all round so the turned keg reads at a glance
        body = (f'<path d="M -34 -32 Q 0 -43 34 -32 L 42 -26 L 42 26 L 34 32 Q 0 43 -34 32 Z" fill="none" stroke="#FFE08A" stroke-width="6" opacity="0.9"/>' + body)
    return defs, f'<g transform="translate(-30 0) scale(0.7 1) translate(30 0)">{wake}</g>' + body


def keg_svg(key: str, anim: str, i: int, seed: int) -> str:
    w, dx, sx, sy = GP.FRAMES[(anim, i)]
    rev = key.endswith("reversed")
    defs, art = _keg(w, rev)
    cx, cy = GP.BODY / 2, GP.BODY / 2
    g = f'translate({f(cx + dx)} {f(cy)}) scale({f(sx * KEG_SCALE)} {f(sy * KEG_SCALE)})'
    halo = "#FFE7A8" if rev else "#D8C8A8"
    filt = (f'<filter id="paint" x="-10%" y="-10%" width="120%" height="120%">'
            f'<feTurbulence type="fractalNoise" baseFrequency="0.05" numOctaves="2" seed="{seed}" result="n"/>'
            f'<feDisplacementMap in="SourceGraphic" in2="n" scale="3" xChannelSelector="R" yChannelSelector="G" result="d"/>'
            f'<feTurbulence type="fractalNoise" baseFrequency="0.6" numOctaves="2" seed="{seed}" result="g"/>'
            f'<feColorMatrix in="g" type="matrix" values="0 0 0 0 0.05  0 0 0 0 0.05  0 0 0 0 0.08  0 0 0 -1.8 1.0" result="ga"/>'
            f'<feComposite in="ga" in2="d" operator="in" result="grain"/><feComposite in="grain" in2="d" operator="over"/></filter>'
            f'<filter id="halo" x="-20%" y="-20%" width="140%" height="140%">'
            f'<feMorphology in="SourceAlpha" operator="dilate" radius="3" result="m"/>'
            f'<feFlood flood-color="{halo}" flood-opacity="0.75"/><feComposite in2="m" operator="in" result="h"/>'
            f'<feGaussianBlur in="h" stdDeviation="1.2"/></filter>')
    return svg_doc(GP.BODY, GP.BODY, f'<g transform="{g}"><g filter="url(#halo)">{art}</g><g filter="url(#paint)">{art}</g></g>', defs + filt)


def keg_frame(key: str, anim: str, i: int) -> str:
    return f"{GP.SPRITE_DIR}/{key}/{key}_{anim}_{i}.png"


def keg_frames_tres(key: str) -> str:
    ext, anims, idx = [], [], 1
    for anim, (n, fps, loop) in GP.ANIMS.items():
        frames = []
        for i in range(n):
            ext.append(f'[ext_resource type="Texture2D" path="res://{keg_frame(key, anim, i)}" id="{idx}"]')
            frames.append(f'{{\n"duration": 1.0,\n"texture": ExtResource("{idx}")\n}}')
            idx += 1
        anims.append(f'{{\n"frames": [{", ".join(frames)}],\n"loop": {"true" if loop else "false"},\n"name": &"{anim}",\n"speed": {fps:g}\n}}')
    return (f'[gd_resource type="SpriteFrames" load_steps={idx} format=3]\n\n' + "\n".join(ext)
            + "\n\n[resource]\nanimations = [" + ", ".join(anims) + "]\n")


# ------------------------------------------------------------------ run

def selected() -> tuple[list[str], list[tuple[str, str]], list[str]]:
    keys, poses, kegs = list(CHARACTERS), list(POSES), list(KEGS)
    if "--only" in sys.argv:
        names = sys.argv[sys.argv.index("--only") + 1].split(",")
        keys = [k for k in keys if any(G.split_key(k)[1].startswith(n) for n in names)]
        poses = [p for p in poses if any(p[0].startswith(n) for n in names)]
        kegs = [k for k in kegs if any(k.startswith(n) for n in names)]
    return keys, poses, kegs


def jobs() -> list[dict]:
    TMP.mkdir(parents=True, exist_ok=True)
    out = []
    keys, poses, kegs = selected()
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
    for k, key in enumerate(kegs):
        for anim, (n, _, _) in GP.ANIMS.items():
            for i in range(n):
                src = TMP / f"{key}_{anim}_{i}.svg"
                src.write_text(keg_svg(key, anim, i, 70 + k))
                out.append({"in": str(src), "out": str(ROOT / keg_frame(key, anim, i)), "w": GP.BODY, "h": GP.BODY})
    return out


def write_tres() -> None:
    keys, poses, kegs = selected()
    for key in keys:
        fold, name = G.split_key(key)
        (ROOT / f"assets/sprites/{fold}/{name}_frames.tres").write_text(G.sprite_frames_tres(key))
    for frames, iid in poses:
        p = ROOT / f"assets/sprites/{folder(frames)}/windups/{frames}_{iid}.tres"
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_text(windup_frames_tres(frames, iid))
    for key in kegs:
        (ROOT / f"{GP.SPRITE_DIR}/{key}/{key}_frames.tres").write_text(keg_frames_tres(key))


if __name__ == "__main__":
    if "--tres" in sys.argv:
        write_tres()
        print("SpriteFrames written")
    else:
        j = jobs()
        (TMP / "jobs.json").write_text(json.dumps(j))
        print(f"{len(j)} frame jobs written to {TMP / 'jobs.json'}")
