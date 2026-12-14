"""Night 1 intent readability: wind-up poses, attack-kind glyphs, the final-0.75 s escalation and tick.

Run: python3 tools/art/gen_intent_telegraphs.py && node tools/art/render_batch.js /tmp/bb_intent_tel/jobs.json
     python3 tools/art/gen_intent_telegraphs.py --tres     (wind-up SpriteFrames and data/art/intent_telegraphs.tres)
     python3 tools/art/gen_intent_telegraphs.py --sfx      (assets/sfx/telegraphs/final_ticks.wav)
     python3 tools/art/gen_intent_telegraphs.py --mockup   (jobs for docs/art/mockups/night1_telegraphs.png; render the art first)
     python3 tools/art/gen_intent_telegraphs.py --audit    (prints the readability audit table used in the guide)

Art guide section 35. Every Night 1 monster and boss intent gets:
- A wind-up pose: `assets/sprites/enemies/<folder>/windups/<frames>_<intent id>_{0,1}.png` and a
  SpriteFrames `<frames>_<intent id>.tres` with the animation `windup` (frame 0 anticipation 0.15 s,
  frame 1 held) and `idle` (frame 1 alone, looping, so the held pose stays when the unit view returns to idle). It replaces the idle sprite from the declare (after the routine tell, if one plays)
  until the intent resolves or is cancelled. The pose is the monster's own draw function with its pose
  curves set, the body squashed, stretched or tipped about the feet so each intent of one monster has
  its own silhouette, and a Bone accent that names the attack (a swoosh, a coil, sound arcs). Small
  monsters (Spawnling, Brinebloat) are drawn 15% larger in their wind-ups with an Ink keyline so they
  read at 0.6x zoom. Old Gloam's bell body never moves (its clapper hangs on a fixed hinge): its
  wind-ups move only the tentacles and ringer and add a large accent, one per phase that uses the intent.
- An attack-kind glyph: `assets/ui/telegraphs/kinds/<kind>.svg`, 128 x 128 at 2x, Bone on an Ink disc
  with a 7 px+ Bone stroke, drawn on every threatened hex from the first frame and over the attacker.
  Eight kinds: strike, push, pull, leap, burst, snap, heavy, expose. Shape alone tells them apart, so
  they read in greyscale and for every colour-vision type; the anchor colour (Aimed orange, Marked
  violet, Summon teal) stays on the hex fill and outline.
- The final-0.75 s escalation: `assets/ui/telegraphs/escalate_rim.svg` (hex canvas, a thick Bone rim
  over an Ink band) pulsed 3 times and brightened, and `assets/sfx/telegraphs/final_ticks.wav`, three
  rising ticks at 0, 0.25 and 0.5 s that end on the impact.
"""
from __future__ import annotations

import base64
import json
import math
import sys
from pathlib import Path

import numpy as np

import gen_sprites as G
import gen_sfx as S
import gen_tells as T
from svgkit import ROOT, f

TMP = Path("/tmp/bb_intent_tel")
BONE, INK = "#E6E0D2", "#0E1420"
AIMED, MARKED, SIGNAL = "#FC6E0A", "#A861F2", "#42B6CB"
KINDS_DIR = "assets/ui/telegraphs/kinds/%s.svg"
RIM = "assets/ui/telegraphs/escalate_rim.svg"
TICKS = "telegraphs/final_ticks"
TABLE = "data/art/intent_telegraphs.tres"
MOCKUP = "docs/art/mockups/night1_telegraphs.png"
ESCALATE_SECONDS = 0.75
GLYPH = 128

# ------------------------------------------------------------------ intents (data/enemies/*.tres)
# intent id -> (kind, anchor, hex offsets for the mockup, monster frames names that use it)
# Kinds follow IntentTelegraphArt.derive_kind (no hexes: quiet; leap; Snap; Slow: heavy; pull; exposes;
# Aimed with push; Marked: burst; else strike); the test checks the table against the data.
LINE = lambda n: [(i, 0) for i in range(1, n + 1)]
FLOWER = [(0, 0), (1, 0), (1, -1), (0, -1), (-1, 0), (-1, 1), (0, 1)]
RING6 = FLOWER[1:]
RING12 = [(2, 0), (2, -1), (2, -2), (1, -2), (0, -2), (-1, -1), (-2, 0), (-2, 1), (-2, 2), (-1, 2), (0, 2), (1, 1)]
TRI = [(0, 0), (1, 0), (0, 1)]
INTENTS: dict[str, tuple[str, str, list, list[str]]] = {
    "spawnling_bite": ("strike", "aimed", LINE(1), ["spawnling"]),
    "spawnling_pounce_windup": ("quiet", "aimed", [], ["spawnling"]),
    "spawnling_pounce": ("leap", "marked", [(0, 0)], ["spawnling"]),
    "citizen_swing": ("strike", "aimed", [(1, 0), (1, -1)], ["drowned_citizen"]),
    "citizen_backhand": ("strike", "aimed", [(1, 0), (0, 1)], ["drowned_citizen"]),
    "citizen_clutch": ("pull", "aimed", LINE(3), ["drowned_citizen"]),
    "citizen_embrace": ("strike", "aimed", [(1, -1), (1, 0), (0, 1)], ["drowned_citizen"]),
    "brinebloat_bite": ("strike", "aimed", LINE(1), ["brinebloat"]),
    "brinebloat_belch_windup": ("quiet", "aimed", [], ["brinebloat"]),
    "brinebloat_belch": ("burst", "marked", RING6, ["brinebloat"]),
    "lamprey_lunge": ("push", "aimed", LINE(3), ["lamprey"]),
    "lamprey_thrash": ("burst", "marked", RING6, ["lamprey"]),
    "lamprey_leap_windup": ("quiet", "aimed", [], ["lamprey"]),
    "lamprey_leap": ("leap", "marked", TRI, ["lamprey"]),
    "lamprey_lash": ("pull", "aimed", LINE(3), ["lamprey"]),
    "lamprey_hurl": ("push", "aimed", LINE(1), ["lamprey"]),
    "choir_dirge": ("burst", "marked", TRI, ["choir_singer"]),
    "choir_echo": ("burst", "marked", TRI, ["choir_singer"]),
    "choir_lure": ("pull", "marked", [(0, 0)], ["choir_singer"]),
    "choir_chorus": ("burst", "marked", FLOWER, ["choir_singer"]),
    "choir_hum": ("quiet", "aimed", [], ["choir_singer"]),
    "choir_crescendo": ("burst", "marked", TRI, ["choir_singer"]),
    "toll_taker_line": ("push", "aimed", LINE(4), ["toll_taker"]),
    "toll_taker_coin": ("expose", "marked", [(0, 0)], ["toll_taker"]),
    "toll_taker_lamp_windup": ("quiet", "aimed", [], ["toll_taker"]),
    "toll_taker_lamp": ("push", "aimed", [(1, -1), (1, 0), (0, 1)], ["toll_taker"]),
    "gloam_clapper_swing": ("push", "aimed", LINE(3), ["old_gloam", "old_gloam_phase2", "old_gloam_phase3"]),
    "gloam_backswing": ("push", "aimed", [(-1, 0), (-2, 0), (-3, 0)], ["old_gloam", "old_gloam_phase3"]),
    "gloam_toll_ring": ("burst", "marked", RING6, ["old_gloam"]),
    "gloam_hush": ("burst", "marked", [(0, 0)], ["old_gloam"]),
    "gloam_winded": ("quiet", "aimed", [], ["old_gloam", "old_gloam_phase2"]),
    "gloam_undertoll": ("heavy", "marked", FLOWER, ["old_gloam_phase2"]),
    "gloam_backwash": ("burst", "marked", RING12, ["old_gloam_phase2"]),
    "gloam_toll_ring_peal": ("burst", "marked", RING6, ["old_gloam_phase3"]),
    "gloam_hush_peal": ("burst", "marked", [(0, 0)], ["old_gloam_phase3"]),
    "gloam_clapper_snap": ("snap", "aimed", LINE(1), ["old_gloam_phase3"]),
}
# The board's outline for an intent whose NightArt outline names the wrong anchor (a Marked area drawn
# with an Aimed outline): these use their anchor's own outline instead.
OUTLINE_FIX = {"brinebloat_belch": "marked_hex_outline", "toll_taker_coin": "marked_hex_outline"}
# Outline the board uses today (NightArt, else the anchor's): for the mockup.
NIGHT_OUTLINE = {
    "brinebloat_bite": "night1/brinebloat_bite_hex_outline", "toll_taker_line": "night1/toll_taker_line_hex_outline",
    "toll_taker_lamp": "night1/toll_taker_line_hex_outline", "gloam_clapper_swing": "night1/gloam_clapper_swing_hex_outline",
    "gloam_toll_ring": "night1/gloam_toll_ring_hex_outline", "gloam_toll_ring_peal": "night1/gloam_toll_ring_peal_hex_outline",
    "gloam_undertoll": "night1/gloam_undertoll_hex_outline", "gloam_clapper_snap": "night1/gloam_clapper_snap_hex_outline",
}
KINDS = ["strike", "push", "pull", "leap", "burst", "snap", "heavy", "expose"]
SMALL = {"spawnling", "brinebloat"}
BOSS = {"old_gloam", "old_gloam_phase2", "old_gloam_phase3"}


# ------------------------------------------------------------------ kind glyphs (128 x 128, centre 64,64)

def _stroke(d: str, w: float = 10) -> str:
    """Bone stroke over a wider Ink keyline."""
    return (f'<path d="{d}" fill="none" stroke="{INK}" stroke-width="{f(w + 8)}" stroke-linecap="round" stroke-linejoin="round"/>'
            f'<path d="{d}" fill="none" stroke="{BONE}" stroke-width="{f(w)}" stroke-linecap="round" stroke-linejoin="round"/>')


def _solid(d: str) -> str:
    return f'<path d="{d}" fill="{BONE}" stroke="{INK}" stroke-width="6" stroke-linejoin="round"/>'


GLYPHS = {
    # three claw slashes
    "strike": lambda: "".join(_stroke(f"M {34 + k * 20} 92 L {58 + k * 20} 36", 9) for k in range(3)),
    # double chevron pointing right (along the aim)
    "push": lambda: _stroke("M 34 36 L 60 64 L 34 92") + _stroke("M 66 36 L 92 64 L 66 92"),
    # a hook with chevrons pointing back left (towards the attacker)
    "pull": lambda: _stroke("M 94 30 L 94 70 Q 94 92 72 92 Q 54 92 54 76") + _stroke("M 50 40 L 30 58 L 50 76", 9),
    # an arrow dropping into a landing ring
    "leap": lambda: _stroke("M 64 22 L 64 74") + _stroke("M 46 58 L 64 76 L 82 58")
    + f'<ellipse cx="64" cy="98" rx="34" ry="10" fill="none" stroke="{INK}" stroke-width="16"/><ellipse cx="64" cy="98" rx="34" ry="10" fill="none" stroke="{BONE}" stroke-width="8"/>',
    # an eight-point burst
    "burst": lambda: _solid("M " + " L ".join(
        f"{f(64 + (44 if i % 2 == 0 else 20) * math.cos(math.radians(i * 22.5 - 90)))} {f(64 + (44 if i % 2 == 0 else 20) * math.sin(math.radians(i * 22.5 - 90)))}"
        for i in range(16)) + " Z"),
    # a lightning zigzag
    "snap": lambda: _solid("M 72 18 L 40 70 L 62 70 L 52 110 L 90 52 L 68 52 L 80 18 Z"),
    # a heavy weight with down bars
    "heavy": lambda: _solid("M 42 30 L 86 30 L 98 78 L 30 78 Z") + _stroke("M 46 90 L 46 104 M 64 90 L 64 108 M 82 90 L 82 104", 8)
    + f'<circle cx="64" cy="26" r="10" fill="none" stroke="{INK}" stroke-width="14"/><circle cx="64" cy="26" r="10" fill="none" stroke="{BONE}" stroke-width="8"/>',
    # an open eye (Exposed)
    "expose": lambda: _stroke("M 20 64 Q 64 22 108 64 Q 64 106 20 64 Z", 8)
    + f'<circle cx="64" cy="64" r="16" fill="{BONE}" stroke="{INK}" stroke-width="5"/><circle cx="64" cy="64" r="6" fill="{INK}"/>',
}


def glyph_svg(kind: str) -> str:
    disc = f'<circle cx="64" cy="64" r="60" fill="{INK}" fill-opacity="0.82"/>'
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{GLYPH}" height="{GLYPH}" viewBox="0 0 {GLYPH} {GLYPH}">'
            f'{disc}{GLYPHS[kind]()}</svg>')


def hex_pts(cx: float, cy: float, r: float) -> str:
    return " ".join(f"{f(cx + r * math.cos(math.radians(60 * i - 90)))},{f(cy + r * math.sin(math.radians(60 * i - 90)))}" for i in range(6))


def rim_svg() -> str:
    """Hex canvas 256 x 296: an Ink band under a thick Bone rim, inset like the outlines."""
    pts = hex_pts(128, 148, 136)
    return ('<svg xmlns="http://www.w3.org/2000/svg" width="256" height="296" viewBox="0 0 256 296">'
            f'<polygon points="{pts}" fill="none" stroke="{INK}" stroke-width="24" stroke-linejoin="round"/>'
            f'<polygon points="{pts}" fill="none" stroke="{BONE}" stroke-width="13" stroke-linejoin="round"/></svg>')


# ------------------------------------------------------------------ wind-up poses
# (frames name, intent id) -> pose: q overrides, body transform (sx, sy, rot, dx, dy) held in frame 1
# (frame 0 goes 50% of the way), accent drawn in frame 1 (sprite space: feet at 0,0, up is -y).

def swoosh(cx, cy, r, a0, a1, w=8) -> str:
    p0 = (cx + r * math.cos(math.radians(a0)), cy + r * math.sin(math.radians(a0)))
    p1 = (cx + r * math.cos(math.radians(a1)), cy + r * math.sin(math.radians(a1)))
    sweep = 1 if a1 > a0 else 0
    d = f"M {f(p0[0])} {f(p0[1])} A {r} {r} 0 0 {sweep} {f(p1[0])} {f(p1[1])}"
    return (f'<path d="{d}" fill="none" stroke="{INK}" stroke-width="{w + 6}" stroke-linecap="round" opacity="0.8"/>'
            f'<path d="{d}" fill="none" stroke="{BONE}" stroke-width="{w}" stroke-linecap="round"/>')


def chevrons(x, y, n=2, s=14, ang=0) -> str:
    out = ""
    for k in range(n):
        d = f"M {-s} {-s} L 0 0 L {-s} {s}"
        out += (f'<g transform="translate({f(x + k * s * 1.3 * math.cos(math.radians(ang)))} {f(y + k * s * 1.3 * math.sin(math.radians(ang)))}) rotate({ang})">'
                + _stroke(d, 5) + "</g>")
    return out


def bubble_ring(r, y=-60, n=8, c="#59622A") -> str:
    return "".join(f'<circle cx="{f(r * math.cos(a))}" cy="{f(y + r * 0.45 * math.sin(a))}" r="9" fill="{c}" stroke="{INK}" stroke-width="2.5"/>'
                   for a in [i * 2 * math.pi / n for i in range(n)])


def bolt(x, y, s=1.0) -> str:
    return f'<g transform="translate({x} {y}) scale({s}) translate(-64 -64)">{GLYPHS["snap"]()}</g>'


def weight(x, y, s=1.0) -> str:
    return f'<g transform="translate({x} {y}) scale({s}) translate(-64 -64)">{GLYPHS["heavy"]()}</g>'


def SWING_R() -> str:
    return swoosh(-40, -140, 250, -45, 25, 14) + chevrons(150, -160, 3, 26, 0)


def SWING_L() -> str:
    return swoosh(40, -140, 250, 225, 155, 14) + chevrons(-150, -160, 3, 26, 180)


def RING() -> str:
    return "".join(f'<ellipse cx="0" cy="10" rx="{rx}" ry="{f(rx * 0.24)}" fill="none" stroke="{INK}" stroke-width="16" opacity="0.7"/>'
                   f'<ellipse cx="0" cy="10" rx="{rx}" ry="{f(rx * 0.24)}" fill="none" stroke="{BONE}" stroke-width="8"/>' for rx in (150, 200, 238))


def HUSH() -> str:
    return "".join(f'<circle cx="0" cy="-120" r="{r}" fill="none" stroke="{INK}" stroke-width="14" opacity="0.7"/>'
                   f'<circle cx="0" cy="-120" r="{r}" fill="none" stroke="{BONE}" stroke-width="7"/>' for r in (20, 44, 68))


def WINDED() -> str:
    return "".join(f'<path d="M {x} -330 q 30 -16 22 14 q -8 24 22 24" fill="none" stroke="{BONE}" stroke-width="9" stroke-linecap="round" stroke-dasharray="16 10"/>'
                   for x in (-200, 150))


def WASH() -> str:
    return (T.wave_line(-235, 20, 120, 12) + T.wave_line(115, 20, 120, 12)
            + chevrons(-180, -40, 2, 22, 180) + chevrons(180, -40, 2, 22, 0))


POSES: dict[tuple[str, str], dict] = {
    # Spawnling: drawn 15% larger in every wind-up (SMALL)
    ("spawnling", "spawnling_bite"): dict(q=dict(reach=1.0), t=(1.0, 1.2, 16, 12, 0), acc=lambda: T.ticks(46, -44, 3, 12, 70, 0)),
    ("spawnling", "spawnling_pounce_windup"): dict(q=dict(step=1), t=(1.45, 0.7, 0, 0, 0), acc=lambda: T.ripples(0, 70, 12, 2)),
    ("spawnling", "spawnling_pounce"): dict(q=dict(reach=0.6), t=(0.9, 1.45, -10, 0, -24), acc=lambda: chevrons(-10, -170, 2, 12, -90)),
    # Drowned Citizen
    ("drowned_citizen", "citizen_swing"): dict(q=dict(arm=-90, reach=0.5), t=(1.0, 1.04, 16, 8, 0), acc=lambda: swoosh(20, -120, 70, -80, 20)),
    ("drowned_citizen", "citizen_backhand"): dict(q=dict(arm=60), t=(1.0, 1.04, -18, -8, 0), acc=lambda: swoosh(-20, -120, 70, 200, 100)),
    ("drowned_citizen", "citizen_clutch"): dict(q=dict(arm=-40, reach=1.0), t=(1.08, 0.95, -12, -10, 0), acc=lambda: chevrons(80, -110, 2, 14, 180)),
    ("drowned_citizen", "citizen_embrace"): dict(q=dict(arm=-70), t=(1.3, 1.0, 0, 0, 0), acc=lambda:
        f'<path d="M -24 -140 Q -60 -132 -86 -112 M 24 -140 Q 60 -132 86 -112" stroke="#2E3A44" stroke-width="12" fill="none" stroke-linecap="round"/>'
        + T.drops([(-86, -100), (86, -100)])),
    # Brinebloat: 15% larger (SMALL)
    ("brinebloat", "brinebloat_bite"): dict(q=dict(reach=1.0), t=(1.0, 0.92, 22, 12, 0), acc=lambda: T.ticks(50, -50, 2, 10, 50, 0)),
    ("brinebloat", "brinebloat_belch_windup"): dict(q=dict(reach=0.2), t=(1.3, 1.3, 0, 0, 0), acc=lambda: "".join(
        f'<circle cx="{x}" cy="{y}" r="{r}" fill="#59622A" stroke="{INK}" stroke-width="2" opacity="0.9"/>' for x, y, r in ((-10, -132, 9), (10, -150, 7), (-4, -168, 5)))),
    ("brinebloat", "brinebloat_belch"): dict(q=dict(reach=0.3), t=(1.45, 1.05, 0, 0, 0), acc=lambda: bubble_ring(88, -40)),
    # Lamprey
    ("lamprey", "lamprey_lunge"): dict(q=dict(reach=1.0), t=(0.85, 1.22, 20, 12, 0), acc=lambda: chevrons(80, -150, 2, 14, 0), fit=0.88),
    ("lamprey", "lamprey_thrash"): dict(q=dict(wig=2.0), t=(1.25, 0.95, -12, 0, 0), acc=lambda: T.arcs(-50, -90, 2, 30, 14, 150, 230) + T.arcs(50, -90, 2, 30, 14, -50, 30)),
    ("lamprey", "lamprey_leap_windup"): dict(q=dict(wig=2.4), t=(1.2, 0.7, 0, 0, 0), acc=lambda: T.ripples(-2, 80, 14)),
    ("lamprey", "lamprey_leap"): dict(q=dict(wig=1.0), t=(0.9, 1.25, 0, 0, -30), acc=lambda: T.drops([(-30, -10), (-10, -2), (20, -8), (36, 0)]), fit=0.84),
    ("lamprey", "lamprey_lash"): dict(q=dict(reach=-0.5), t=(1.0, 1.08, -22, -8, 0), acc=lambda: chevrons(90, -150, 2, 14, 180)),
    ("lamprey", "lamprey_hurl"): dict(q=dict(wig=4.2, reach=-0.3), t=(0.86, 0.86, -28, 0, 0), acc=lambda: T.circle_arrow(-10, -110, 52)),
    # Choir Singer
    ("choir_singer", "choir_dirge"): dict(q=dict(reach=1.0), t=(0.94, 1.14, 0, 0, 0), acc=lambda:
        f'<path d="M 10 -250 l 70 0" stroke="{BONE}" stroke-width="6" stroke-linecap="round"/>', fit=0.84),
    ("choir_singer", "choir_echo"): dict(q=dict(reach=0.6), t=(0.96, 1.02, 14, 6, 0), acc=lambda: T.arcs(30, -200, 3, 16, 12, -60, 60)),
    ("choir_singer", "choir_lure"): dict(q=dict(reach=1.0), t=(1.0, 1.0, -16, -10, 0), acc=lambda: chevrons(70, -150, 2, 14, 180)),
    ("choir_singer", "choir_chorus"): dict(q=dict(reach=1.0, wig=1.6), t=(1.3, 0.94, 0, 0, 0), acc=lambda: T.arcs(-50, -180, 2, 24, 12, 150, 230) + T.arcs(50, -180, 2, 24, 12, -50, 30), fit=0.92),
    ("choir_singer", "choir_hum"): dict(q=dict(reach=0.0), t=(0.92, 0.86, 0, 0, 0), acc=lambda: T.wave_line(-30, -190)),
    ("choir_singer", "choir_crescendo"): dict(q=dict(reach=1.0), t=(1.02, 1.16, -10, 0, 0), acc=lambda: T.arcs(0, -230, 3, 20, 14, -150, -30), fit=0.84),
    # Toll-Taker
    ("toll_taker", "toll_taker_line"): dict(q=dict(arm=300, reach=1.0), t=(1.08, 0.92, 12, 8, 0), acc=lambda: chevrons(96, -40, 2, 12, 0), fit=0.92),
    ("toll_taker", "toll_taker_coin"): dict(q=dict(arm=-60), t=(0.95, 1.06, -6, 0, 0), acc=lambda: T.coin(40, -220, 10) + T.star(40, -220, 18), fit=0.92),
    ("toll_taker", "toll_taker_lamp_windup"): dict(q=dict(arm=-420), t=(0.95, 1.08, -4, 0, 0), acc=lambda: T.glow(68, -232, 36), fit=0.84),
    ("toll_taker", "toll_taker_lamp"): dict(q=dict(arm=-200, reach=1.0), t=(1.12, 1.0, 16, 10, 0), acc=lambda: swoosh(30, -150, 90, -70, 40), fit=0.84),
    # Old Gloam: body still (no transform); tentacles, ringer and a large Bone accent kept inside the canvas
    # (x within +-240 of the feet, y from -370 to +200), most of it over the bell's front and the water.
    ("old_gloam", "gloam_clapper_swing"): dict(q=dict(reach=1.0, wig=0.5), acc=lambda: SWING_R()),
    ("old_gloam", "gloam_backswing"): dict(q=dict(reach=-1.0), acc=lambda: SWING_L()),
    ("old_gloam", "gloam_toll_ring"): dict(q=dict(arm=90), acc=lambda: RING()),
    ("old_gloam", "gloam_hush"): dict(q=dict(wig=3.0), acc=lambda: HUSH()),
    ("old_gloam", "gloam_winded"): dict(q=dict(reach=0.0, wig=0.2), acc=lambda: WINDED()),
    ("old_gloam_phase2", "gloam_clapper_swing"): dict(q=dict(reach=1.0, wig=0.5), acc=lambda: SWING_R()),
    ("old_gloam_phase2", "gloam_undertoll"): dict(q=dict(reach=0.0), acc=lambda: weight(-170, -110, 1.2) + weight(170, -110, 1.2) + weight(0, -60, 0.9)),
    ("old_gloam_phase2", "gloam_backwash"): dict(q=dict(wig=2.0), acc=lambda: WASH()),
    ("old_gloam_phase2", "gloam_winded"): dict(q=dict(reach=0.0, wig=0.2), acc=lambda: WINDED()),
    ("old_gloam_phase3", "gloam_clapper_swing"): dict(q=dict(reach=1.0, wig=0.5), acc=lambda: SWING_R()),
    ("old_gloam_phase3", "gloam_backswing"): dict(q=dict(reach=-1.0), acc=lambda: SWING_L()),
    ("old_gloam_phase3", "gloam_toll_ring_peal"): dict(q=dict(arm=90), acc=lambda: RING() + T.arcs(0, -300, 2, 30, 20, 200, 340)),
    ("old_gloam_phase3", "gloam_hush_peal"): dict(q=dict(wig=3.0), acc=lambda: HUSH() + T.ripples(-2, 70, 14, 2)),
    ("old_gloam_phase3", "gloam_clapper_snap"): dict(q=dict(reach=1.0, wig=3.6), acc=lambda: bolt(150, -150, 1.6)),
}


def folder(frames: str) -> str:
    return T.folder(frames)


def windup_png(frames: str, iid: str, fr: int) -> Path:
    return ROOT / f"assets/sprites/{folder(frames)}/windups/{frames}_{iid}_{fr}.png"


def windup_tres(frames: str, iid: str) -> str:
    return f"res://assets/sprites/{folder(frames)}/windups/{frames}_{iid}.tres"


def windup_svg(frames: str, iid: str, fr: int) -> str:
    p = POSES[(frames, iid)]
    q = G.pose("idle", 1)
    q.update(p["q"])
    sx, sy, rot, dx, dy = p.get("t", (1, 1, 0, 0, 0))
    k = 1.0 if fr == 1 else 0.5
    sx, sy, rot, dx, dy = 1 + (sx - 1) * k, 1 + (sy - 1) * k, rot * k, dx * k, dy * k
    grow = 1.15 if frames in SMALL else 1.0
    fit = p.get("fit", 1.0)
    base = getattr(G, frames)
    boss = frames in BOSS

    def draw(P, qq):
        body = base(P, qq)
        if frames in SMALL:  # an Ink keyline so a small body reads on dark cobbles and water
            key = (f'<defs><filter id="key" x="-20%" y="-20%" width="140%" height="140%">'
                   f'<feMorphology in="SourceAlpha" operator="dilate" radius="4" result="m"/>'
                   f'<feFlood flood-color="{INK}"/><feComposite in2="m" operator="in"/></filter></defs>')
            body = f'{key}<g filter="url(#key)">{body}</g>' + body
        if not boss:
            body = f'<g transform="translate({f(dx)} {f(dy)}) rotate({f(rot)}) scale({f(sx * grow)} {f(sy * grow)})">{body}</g>'
        body += p["acc"]() if fr == 1 else ""
        return f'<g transform="scale({f(fit)})">{body}</g>' if fit != 1.0 else body

    size = G.canvas(frames)
    seed = 300 + list(POSES).index((frames, iid))
    return G.frame_svg(draw, seed, q, size, boss)


def art_jobs() -> list[dict]:
    TMP.mkdir(parents=True, exist_ok=True)
    out = []
    for kind in KINDS:
        p = ROOT / (KINDS_DIR % kind)
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_text(glyph_svg(kind))
    (ROOT / RIM).write_text(rim_svg())
    for (frames, iid) in POSES:
        w, h, _ = G.canvas(frames)
        for fr in (0, 1):
            src = TMP / f"{frames}_{iid}_{fr}.svg"
            src.write_text(windup_svg(frames, iid, fr))
            dst = windup_png(frames, iid, fr)
            dst.parent.mkdir(parents=True, exist_ok=True)
            out.append({"in": str(src), "out": str(dst), "w": w, "h": h})
    return out


# ------------------------------------------------------------------ SpriteFrames and the table

def frames_tres(frames: str, iid: str) -> str:
    rel = f"assets/sprites/{folder(frames)}/windups/{frames}_{iid}"
    return ('[gd_resource type="SpriteFrames" load_steps=3 format=3]\n\n'
            f'[ext_resource type="Texture2D" path="res://{rel}_0.png" id="1"]\n'
            f'[ext_resource type="Texture2D" path="res://{rel}_1.png" id="2"]\n\n'
            '[resource]\nanimations = [{\n"frames": [{\n"duration": 1.0,\n"texture": ExtResource("1")\n}, '
            '{\n"duration": 1.0,\n"texture": ExtResource("2")\n}],\n"loop": false,\n"name": &"windup",\n"speed": 6.6667\n}, '
            '{\n"frames": [{\n"duration": 1.0,\n"texture": ExtResource("2")\n}],\n"loop": true,\n"name": &"idle",\n"speed": 1.0\n}]\n')


def table_tres() -> str:
    """IntentTelegraphArt: per intent its kind, an outline fix, and its wind-ups by SpriteFrames name."""
    rows = []
    for iid, (kind, anchor, _, frames_list) in INTENTS.items():
        ws = ", ".join(f'"{fr}": "{windup_tres(fr, iid)}"' for fr in frames_list if (fr, iid) in POSES)
        fix = f',\n"outline": "{OUTLINE_FIX[iid]}"' if iid in OUTLINE_FIX else ""
        rows.append(f'&"{iid}": {{\n"kind": &"{kind}",\n"windups": {{{ws}}}{fix}\n}}')
    return ('[gd_resource type="Resource" script_class="IntentTelegraphArt" format=3]\n\n'
            '[ext_resource type="Script" path="res://ui/fight/intent_telegraph_art.gd" id="1_art"]\n\n'
            '[resource]\nscript = ExtResource("1_art")\n'
            f'escalate_seconds = {ESCALATE_SECONDS}\n'
            'intents = Dictionary[StringName, Dictionary]({\n' + ",\n".join(rows) + "\n})\n")


def write_tres() -> None:
    for (frames, iid) in POSES:
        p = ROOT / windup_tres(frames, iid).removeprefix("res://")
        p.write_text(frames_tres(frames, iid))
    (ROOT / TABLE).write_text(table_tres())


# ------------------------------------------------------------------ the tick sound

def write_sfx() -> None:
    sr = S.SR
    n = int(ESCALATE_SECONDS * sr)
    buf = np.zeros(n)
    rng = np.random.default_rng(35)
    for k, (at, hz, ln) in enumerate(((0.0, 1500, 0.05), (0.25, 1900, 0.05), (0.5, 2500, 0.11))):
        m = int(ln * sr)
        t = np.arange(m) / sr
        env = np.exp(-t * (60 if k < 2 else 30))
        tone = np.sin(2 * np.pi * hz * t) + 0.45 * np.sin(2 * np.pi * hz * 2.01 * t)
        click = rng.normal(0, 1, m) * np.exp(-t * 400)
        i = int(at * sr)
        buf[i:i + m] += (tone * 0.7 + click * 0.5) * env * (0.7 + 0.15 * k)
    (ROOT / "assets/sfx/telegraphs").mkdir(parents=True, exist_ok=True)
    S.save(TICKS, buf, -6.0)


# ------------------------------------------------------------------ audit (art guide 35.1)

def audit_rows() -> list[tuple[str, ...]]:
    """(intent, monster, kind, before who, before hexes, before kind, before by 1 s, after).
    Before = the board before this work: the outline at frame 0, the fill growing from 5% of the hex,
    the damage number and order badge, a 3 px tether for Aimed intents only, push and pull only in the
    text label, the Snap and Slow badge rings, no drawing at all for a step with no hexes, and the
    monster idle for the whole warning (the routine tell poses were not played by the fight screen).
    After = this generator plus the board change: everything at frame 0, the held pose at 0.15 s."""
    rows = []
    for iid, (kind, anchor, hexes, frames_list) in INTENTS.items():
        monster = frames_list[0].replace("_phase2", "").replace("_phase3", "")
        boss = monster == "old_gloam"
        if kind == "quiet":
            who, hx, kd = "never", "none (no hexes)", "never (nothing drawn)"
        else:
            hx = "0 s (outline; fill 5%)"
            if anchor == "aimed" or boss:
                who = "0 s (3 px tether)" if not boss else "0 s (only boss)"
            else:
                who = "never (no link)"
            if kind == "strike" or kind == "burst" or iid == "gloam_clapper_swing":
                kd = "0 s"
            elif kind == "snap":
                kd = "0 s (Snap ring)"
            elif kind == "heavy":
                kd = "0 s (Slow ring)"
            elif kind in ("push", "pull"):
                kd = "text label only"
            elif kind == "leap":
                kd = "never (looks like any Marked hex)"
            else:
                kd = "never (Exposed not shown)"
            if iid in OUTLINE_FIX:
                kd += "; Aimed outline on a Marked area"
        ok = all(v.startswith("0 s") for v in (who, hx, kd)) and "Aimed outline" not in kd
        after = "0 s: wind-up badge over the monster and anticipation pose; held pose at 0.15 s" if kind == "quiet" else "0 s: full fill, kind glyph, attacker glyph" + ("" if anchor == "aimed" or boss else ", dashed link")
        rows.append((iid, monster, kind, who, hx, kd, "yes" if ok else "no", after))
    return rows


# ------------------------------------------------------------------ mockup

ZOOM = 0.6          # HUD zoom: hex art is 2x, so files draw at 0.5 * ZOOM
HEXW = 128 * ZOOM   # on-screen hex width at that zoom
HEXR = HEXW / math.sqrt(3)


def b64(path: Path, mime: str) -> str:
    return f"data:{mime};base64," + base64.b64encode(path.read_bytes()).decode()


def axial(qr: tuple[int, int]) -> tuple[float, float]:
    q, r = qr
    return HEXW * (q + r / 2), HEXR * 1.5 * r


def cell_svg(iid: str, t: float, ox: float, oy: float, cw: float, ch: float, cache: dict) -> str:
    """One intent at time t of a 2.5 s warning, drawn as the board would at 0.6x zoom."""
    kind, anchor, hexes, frames_list = INTENTS[iid]
    frames = frames_list[-1] if iid in ("gloam_clapper_swing", "gloam_backswing") else frames_list[0]
    boss = frames in BOSS
    col = AIMED if anchor == "aimed" else MARKED
    out = [f'<rect x="{ox}" y="{oy}" width="{cw}" height="{ch}" fill="#1E2630"/>']
    mx, my = ox + (cw * 0.5 if boss and anchor == "aimed" else cw * 0.22), oy + ch * 0.62
    # the board: a few hexes of cobbles
    for q in range(-4, 6):
        for r in range(-2, 3):
            x, y = axial((q, r))
            if abs(x) < cw / 2 + HEXW and abs(y) < ch:
                cx, cy = mx + x, my + y
                if ox - HEXW < cx < ox + cw + HEXW and oy - HEXW < cy < oy + ch + HEXW:
                    out.append(f'<polygon points="{hex_pts(cx, cy, HEXR - 1)}" fill="#2B3440" stroke="#151B23" stroke-width="2"/>')
    # Aimed shapes start beside the attacker; Marked areas centre on a hero 2 hexes away (Hush: the Toll Ring's centre).
    centre = (0, 0) if anchor == "aimed" else (2, 0)
    prog = min(t / 2.5, 1.0)
    esc = t >= 2.5 - ESCALATE_SECONDS
    s = 0.5 * ZOOM
    fill_key = ("aimed" if anchor == "aimed" else "marked") + "_hex_fill"
    outline_key = OUTLINE_FIX.get(iid) or NIGHT_OUTLINE.get(iid) or ("aimed" if anchor == "aimed" else "marked") + "_hex_outline"
    for key in (fill_key, outline_key, "escalate_rim"):
        if key not in cache:
            p = ROOT / ("assets/ui/telegraphs/%s.svg" % key)
            cache[key] = b64(p, "image/svg+xml")
    glyph = None
    if kind != "quiet":
        gk = "kind_" + kind
        if gk not in cache:
            cache[gk] = b64(ROOT / (KINDS_DIR % kind), "image/svg+xml")
        glyph = cache[gk]
    hw, hh = 256 * s, 296 * s
    if boss and anchor == "aimed":
        hexes = [(q + (1 if q > 0 else -1) if q != 0 else q, r) for q, r in hexes]  # the bell leans over its neighbours
    for h in hexes:
        cq, cr = centre
        x, y = axial((h[0] + cq, h[1] + cr))
        cx, cy = mx + x, my + y
        out.append(f'<image href="{cache[fill_key]}" x="{f(cx - hw / 2)}" y="{f(cy - hh / 2)}" width="{f(hw)}" height="{f(hh)}" opacity="{0.85 if esc else 0.55}"/>')
        k = max(prog, 0.05)
        out.append(f'<image href="{cache[fill_key]}" x="{f(cx - hw * k / 2)}" y="{f(cy - hh * k / 2)}" width="{f(hw * k)}" height="{f(hh * k)}" opacity="0.85"/>')
        out.append(f'<image href="{cache[outline_key]}" x="{f(cx - hw / 2)}" y="{f(cy - hh / 2)}" width="{f(hw)}" height="{f(hh)}"/>')
        if esc:
            out.append(f'<image href="{cache["escalate_rim"]}" x="{f(cx - hw * 0.53)}" y="{f(cy - hh * 0.53)}" width="{f(hw * 1.06)}" height="{f(hh * 1.06)}"/>')
        if glyph:
            g = GLYPH * s
            rot = 0  # push and pull glyphs point along the aim: east here
            if boss and h[0] < 0 and kind == "push":
                rot = 180
            out.append(f'<g transform="rotate({rot} {f(cx)} {f(cy)})"><image href="{glyph}" x="{f(cx - g / 2)}" y="{f(cy - g / 2)}" width="{f(g)}" height="{f(g)}"/></g>')
    # the attacker in its wind-up pose: frame 0 at 0 s, frame 1 after
    fr = 0 if t < 0.15 else 1
    key = f"w_{frames}_{iid}_{fr}"
    if key not in cache:
        cache[key] = b64(windup_png(frames, iid, fr), "image/png")
    w, h_, feet = G.canvas(frames)
    ss = 0.5 * ZOOM
    out.append(f'<image href="{cache[key]}" x="{f(mx - feet[0] * ss)}" y="{f(my - feet[1] * ss)}" width="{f(w * ss)}" height="{f(h_ * ss)}"/>')
    if kind == "quiet":
        bk = "quiet_winded_badge" if iid == "gloam_winded" else "quiet_windup_badge"
        if bk not in cache:
            cache[bk] = b64(ROOT / f"assets/ui/telegraphs/{bk}.svg", "image/svg+xml")
        g = 64 * s * 1.6
        top = my - (feet[1] - 20) * ss if not boss else my - 380 * ss
        out.append(f'<image href="{cache[bk]}" x="{f(mx - g / 2)}" y="{f(top - g)}" width="{f(g)}" height="{f(g)}"/>')
    # who: tether (Aimed) or dashed link (Marked) and the glyph over the attacker
    if hexes and anchor == "marked" and not boss:
        tx, ty = axial(centre)
        out.append(f'<path d="M {f(mx)} {f(my - 40)} L {f(mx + tx)} {f(my + ty)}" stroke="{col}" stroke-width="4" stroke-dasharray="10 8"/>')
    if glyph:
        g = GLYPH * s * 0.8
        top = my - (feet[1] - 20) * ss if not boss else my - 380 * ss
        out.append(f'<image href="{glyph}" x="{f(mx - g / 2)}" y="{f(top - g)}" width="{f(g)}" height="{f(g)}"/>')
    # countdown badge (no number): ring fills as time runs
    bx, by = ox + cw - 26, oy + 26
    a1 = -math.pi / 2 + 2 * math.pi * (1 - prog)
    big = 1 if (1 - prog) > 0.5 else 0
    out.append(f'<circle cx="{bx}" cy="{by}" r="16" fill="{INK}" stroke="{col}" stroke-width="3"/>')
    if prog < 1:
        out.append(f'<path d="M {bx} {by - 20} A 20 20 0 {big} 1 {f(bx + 20 * math.cos(a1))} {f(by + 20 * math.sin(a1))}" fill="none" stroke="{col}" stroke-width="4"/>')
    if esc:
        out.append(f'<circle cx="{bx}" cy="{by}" r="24" fill="none" stroke="{BONE}" stroke-width="4"/>')
    return "".join(out)


PLAYER_RINGS = ["#FBFFCE", "#BAE810", "#A4E0F5", "#3E8AA8", "#CFA780", "#A4596F"]
HEROES = ["stoker", "kitchen_witch", "lockkeeper", "affineur", "lamplighter", "bellringer"]


def crowded_svg(ox: float, oy: float, w: float, h: float, cache: dict) -> str:
    """Six heroes with player-coloured effects and four monster intents on one board at 0.6x zoom:
    the glyphs and the escalation rim must still lead the eye."""
    out = [f'<rect x="{ox}" y="{oy}" width="{w}" height="{h}" fill="#1E2630"/>']
    cx0, cy0 = ox + 120, oy + 90
    for r in range(0, 6):
        for q in range(-3, 40):
            x, y = axial((q, r))
            if ox - HEXW < cx0 + x < ox + w + HEXW:
                out.append(f'<polygon points="{hex_pts(cx0 + x, cy0 + y, HEXR - 1)}" fill="#2B3440" stroke="#151B23" stroke-width="2"/>')
    def at(q, r):
        x, y = axial((q, r))
        return cx0 + x, cy0 + y
    s = 0.5 * ZOOM
    hw, hh = 256 * s, 296 * s
    # player effects: tinted fills, rings, sparks, a teal summon area
    for k, (q, r) in enumerate(((3, 1), (6, 3), (10, 2), (14, 1), (17, 3), (21, 2))):
        col = PLAYER_RINGS[k]
        for dq, dr in ((0, 0), (1, 0), (0, 1)):
            x, y = at(q + dq, r + dr)
            out.append(f'<polygon points="{hex_pts(x, y, HEXR - 5)}" fill="{col}" fill-opacity="0.28" stroke="{col}" stroke-width="3" stroke-dasharray="8 6"/>')
        x, y = at(q, r)
        out.append(f'<circle cx="{f(x + 30)}" cy="{f(y - 40)}" r="16" fill="{col}" opacity="0.7"/><circle cx="{f(x - 26)}" cy="{f(y - 20)}" r="9" fill="#FFF4D0" opacity="0.8"/>')
    for q, r in ((8, 4), (9, 4), (9, 3)):
        x, y = at(q, r)
        out.append(f'<polygon points="{hex_pts(x, y, HEXR - 5)}" fill="{SIGNAL}" fill-opacity="0.35" stroke="{SIGNAL}" stroke-width="5"/>')
    # monster intents: (intent, attacker hex, centre hex, time)
    plan = [("toll_taker_line", (1, 2), (1, 2), 1.0, "toll_taker"), ("choir_chorus", (12, 4), (15, 3), 1.0, "choir_singer"),
            ("lamprey_lash", (19, 1), (19, 1), 2.3, "lamprey"), ("spawnling_bite", (26, 3), (26, 3), 2.4, "spawnling")]
    for iid, (aq, ar), (cq, cr), t, frames in plan:
        kind, anchor, hexes, _ = INTENTS[iid]
        esc = t >= 2.5 - ESCALATE_SECONDS
        fill_key = anchor + "_hex_fill"
        outline_key = NIGHT_OUTLINE.get(iid) or anchor + "_hex_outline"
        gk = "kind_" + kind
        for key, path in ((fill_key, f"assets/ui/telegraphs/{fill_key}.svg"), (outline_key, f"assets/ui/telegraphs/{outline_key}.svg"),
                          ("escalate_rim", RIM), (gk, KINDS_DIR % kind)):
            if key not in cache:
                cache[key] = b64(ROOT / path, "image/svg+xml")
        for dq, dr in hexes:
            x, y = at(cq + dq, cr + dr)
            out.append(f'<image href="{cache[fill_key]}" x="{f(x - hw / 2)}" y="{f(y - hh / 2)}" width="{f(hw)}" height="{f(hh)}" opacity="{0.85 if esc else 0.55}"/>')
            out.append(f'<image href="{cache[outline_key]}" x="{f(x - hw / 2)}" y="{f(y - hh / 2)}" width="{f(hw)}" height="{f(hh)}"/>')
            if esc:
                out.append(f'<image href="{cache["escalate_rim"]}" x="{f(x - hw * 0.53)}" y="{f(y - hh * 0.53)}" width="{f(hw * 1.06)}" height="{f(hh * 1.06)}"/>')
            g = GLYPH * s
            out.append(f'<image href="{cache[gk]}" x="{f(x - g / 2)}" y="{f(y - g / 2)}" width="{f(g)}" height="{f(g)}"/>')
        mx, my = at(aq - 1, ar) if anchor == "aimed" else at(aq, ar)
        key = f"w_{frames}_{iid}_1"
        if key not in cache:
            cache[key] = b64(windup_png(frames, iid, 1), "image/png")
        cw_, ch_, feet = G.canvas(frames)
        out.append(f'<image href="{cache[key]}" x="{f(mx - feet[0] * s)}" y="{f(my - feet[1] * s)}" width="{f(cw_ * s)}" height="{f(ch_ * s)}"/>')
        if anchor == "marked":
            tx, ty = at(cq, cr)
            out.append(f'<path d="M {f(mx)} {f(my - 40)} L {f(tx)} {f(ty)}" stroke="{MARKED}" stroke-width="4" stroke-dasharray="10 8"/>')
        g = GLYPH * s * 0.8
        out.append(f'<image href="{cache[gk]}" x="{f(mx - g / 2)}" y="{f(my - (feet[1] - 20) * s - g)}" width="{f(g)}" height="{f(g)}"/>')
    # the six heroes, with their player rings
    for k, (q, r) in enumerate(((3, 1), (6, 3), (10, 2), (14, 1), (17, 3), (21, 2))):
        x, y = at(q, r)
        key = "h_" + HEROES[k]
        if key not in cache:
            cache[key] = b64(ROOT / f"assets/sprites/heroes/{HEROES[k]}/{HEROES[k]}_idle_0.png", "image/png")
        out.append(f'<ellipse cx="{f(x)}" cy="{f(y + 4)}" rx="30" ry="10" fill="none" stroke="{PLAYER_RINGS[k]}" stroke-width="5"/>')
        out.append(f'<image href="{cache[key]}" x="{f(x - 128 * s)}" y="{f(y - 232 * s)}" width="{f(256 * s)}" height="{f(296 * s)}"/>')
    return "".join(out)


def mockup_job() -> dict:
    ids = list(INTENTS)
    times = (0.0, 1.0, 2.5)
    cw, ch, lab, gap = 380, 250, 230, 8
    half = math.ceil(len(ids) / 2)
    gw = lab + 3 * (cw + gap)
    W = 2 * gw + 80
    head = 70
    crowd_h = 470
    H = head + crowd_h + 40 + half * (ch + gap) + 20
    cache: dict = {}
    body = [f'<rect width="{W}" height="{H}" fill="#0B0F15"/>',
            f'<text x="20" y="44" font-family="sans-serif" font-size="30" fill="{BONE}">Night 1 intents at 0.6x zoom, at 0 s, 1 s and 2.5 s of a 2.5 s warning. '
            f'The last 0.75 s escalates: a pulsing Bone rim, a brighter fill and three ticks</text>']
    body.append(f'<text x="20" y="{head + 6}" font-family="sans-serif" font-size="20" fill="#9AA6B2">Six heroes with player-coloured effects and four monster intents '
                f'(Toll-Taker push and Choir Singer burst at 1 s, Lamprey pull and Spawnling strike escalating)</text>')
    body.append(f'<svg x="20" y="{head + 20}" width="{W - 40}" height="{crowd_h - 20}" viewBox="20 {head + 20} {W - 40} {crowd_h - 20}" overflow="hidden">'
                + crowded_svg(20, head + 20, W - 40, crowd_h - 20, cache) + '</svg>')
    for k, iid in enumerate(ids):
        gx = 20 + (k // half) * (gw + 40)
        gy = head + crowd_h + 40 + (k % half) * (ch + gap)
        kind, anchor, _, frames_list = INTENTS[iid]
        body.append(f'<text x="{gx}" y="{gy + 34}" font-family="sans-serif" font-size="17" fill="{BONE}">{iid}</text>'
                    f'<text x="{gx}" y="{gy + 62}" font-family="sans-serif" font-size="18" fill="#9AA6B2">{kind}, {anchor}</text>')
        for j, t in enumerate(times):
            ox = gx + lab + j * (cw + gap)
            body.append(f'<svg x="{ox}" y="{gy}" width="{cw}" height="{ch}" viewBox="{ox} {gy} {cw} {ch}" overflow="hidden">'
                        + cell_svg(iid, t, ox, gy, cw, ch, cache) + '</svg>')
            if k % half == 0:
                body.append(f'<text x="{ox + cw / 2}" y="{head + crowd_h + 34}" font-family="sans-serif" font-size="18" fill="#9AA6B2" text-anchor="middle">{t:.1f} s</text>')
    src = TMP / "mockup.svg"
    TMP.mkdir(parents=True, exist_ok=True)
    src.write_text(f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">{"".join(body)}</svg>')
    return {"in": str(src), "out": str(ROOT / MOCKUP), "w": W, "h": H}


if __name__ == "__main__":
    if "--tres" in sys.argv:
        write_tres()
        print(f"{len(POSES)} wind-up SpriteFrames and {TABLE} written")
    elif "--sfx" in sys.argv:
        write_sfx()
        print("final_ticks.wav written")
    elif "--audit" in sys.argv:
        print("| Intent | Monster | Kind | Who (before) | Hexes (before) | Kind read (before) | By 1.0 s (before) | After (all by 1.0 s) |\n|---|---|---|---|---|---|---|---|")
        for r in audit_rows():
            print("| `" + r[0] + "` | " + " | ".join(r[1:]) + " |")
    else:
        j = [mockup_job()] if "--mockup" in sys.argv else art_jobs()
        (TMP / "jobs.json").write_text(json.dumps(j))
        print(f"{len(j)} jobs written to {TMP / 'jobs.json'}")
