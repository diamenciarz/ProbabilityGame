"""Class Move effects: VFX scenes, SFX and reach-preview overlays.

Run: python3 tools/art/gen_moves.py   (needs numpy)
Writes assets/vfx/moves/*.tscn, assets/sfx/moves/*.wav and assets/ui/telegraphs/moves/*.svg.
Move ids follow docs/rules/core-rules.md section 3.1. Each Move has a main scene
`<move_id>.tscn`; some add `_arrive`, `_trail`, `_hit` or `_beat` variants (see the asset manifest).
Line effects are drawn facing east (+x); rotate the node to the move direction.
"""
from __future__ import annotations

import math

import numpy as np

import gen_sfx as S
from gen_board import R, doc, hex_pts, _edge_points
from gen_vfx import BONE, BRASS, INK, LAMP, WHITE, Scene, burst, col
from svgkit import write

V = "assets/vfx/moves"
TEL = "assets/ui/telegraphs/moves"

STEAM, FLAME, BRINE, INKC, RUST, CHEESE, BUTTER, GOLD, BRONZE, TIN = (
    "#C9CED2", "#FFD27A", "#3F9C8A", "#262B5E", "#B5562A", "#E2C14C", "#F3D774", "#D8C27A", "#C9963F", "#9EA6AD")


def ring_anim(s: Scene, name: str, tex: str, colour: str, length: float, s0: float, s1: float) -> None:
    s.node("Ring", "Sprite2D", texture=s.tex(tex), scale=f"Vector2({s0:g}, {s0:g})", modulate=f"Color({col(colour)})")
    s.anim(name, length, [("Ring:scale", [0, length], [f"Vector2({s0:g}, {s0:g})", f"Vector2({s1:g}, {s1:g})"]),
                          ("Ring:modulate", [0, length], [f"Color({col(colour)})", f"Color({col(colour, 0)})"])])


def trail(s: Scene, name: str, tex: str, colours, amount=20, life=0.5, scale=(0.8, 1.3), **kw) -> None:
    burst(s, name, tex, amount, life, kw.pop("vel", (0, 20)), colours, scale=scale, one_shot=False, explosiveness=0, local=False, **kw)


def scenes() -> dict[str, str]:
    out: dict[str, str] = {}

    # Kitchen Witch, Butter Glide: a butter splat where the trail is laid (the glide itself uses ../butter_glide.tscn)
    s = Scene()
    burst(s, "Splat", "droplet", 16, 0.5, (160, 260), [(0, "#FFF1B0", 1), (1, BUTTER, 0)], scale=(0.5, 0.9), gravity=(0, 500), spread=80, align=True)
    burst(s, "Gloss", "star4", 8, 0.5, (40, 90), [(0, WHITE, 1), (1, BUTTER, 0)], scale=(0.4, 0.8), radius=30, angular=(-200, 200))
    ring_anim(s, "lay", "hex_glow", BUTTER, 0.4, 0.3, 0.9)
    out["butter_glide"] = s.text("ButterGlideLay")

    # Lamplighter, Wick Jump: vanish in flame at the start, flame flash on each crossed hex, land beside the lamp
    s = Scene()
    burst(s, "Flame", "dot_soft", 14, 0.4, (60, 140), [(0, WHITE, 1), (0.3, FLAME, 1), (1, "#C98F3A", 0)], scale=(1.0, 1.8), gravity=(0, -300), spread=40, radius=24)
    burst(s, "Embers", "spark", 10, 0.5, (200, 320), [(0, FLAME, 1), (1, "#C98F3A", 0)], scale=(0.3, 0.6), align=True, damping=(300, 400), direction=(0, -1), spread=60)
    out["wick_jump"] = s.text("WickJump")
    s = Scene()
    ring_anim(s, "flash", "hex_glow", FLAME, 0.3, 0.5, 0.55)
    burst(s, "Flare", "spark", 8, 0.3, (180, 260), [(0, WHITE, 1), (1, FLAME, 0)], scale=(0.4, 0.8), align=True, damping=(500, 600))
    out["wick_jump_flash"] = s.text("WickJumpFlash")
    s = Scene()
    ring_anim(s, "land", "ring", FLAME, 0.35, 0.1, 1.0)
    burst(s, "Sparks", "star4", 10, 0.4, (160, 240), [(0, WHITE, 1), (1, FLAME, 0)], scale=(0.4, 0.8), damping=(300, 400))
    out["wick_jump_arrive"] = s.text("WickJumpArrive")

    # Lockkeeper, Lock Swim: dive and surface splashes; on the street use ../step_dust.tscn
    for key, up in (("lock_swim", False), ("lock_swim_arrive", True)):
        s = Scene()
        burst(s, "Splash", "droplet", 18, 0.6, (220, 340) if up else (160, 240), [(0, "#CFD6D0", 1), (1, BRINE, 0)], scale=(0.5, 0.9), gravity=(0, 700), spread=45, align=True)
        burst(s, "Salt", "star4", 6, 0.5, (60, 120), [(0, "#FFFFFF", 1), (1, "#CFD6D0", 0)], scale=(0.3, 0.6), radius=20)
        ring_anim(s, "surface" if up else "dive", "ring", BRINE, 0.5, 0.2, 1.1)
        out[key] = s.text("LockSwimSurface" if up else "LockSwimDive")

    # Notary, Substitution: an ink swap; instance one at each of the two hexes
    s = Scene()
    burst(s, "Ink", "droplet", 14, 0.45, (160, 260), [(0, "#3A4A9A", 1), (1, INKC, 0)], scale=(0.5, 1.0), gravity=(0, 400), align=True)
    burst(s, "Blot", "puff", 6, 0.6, (20, 60), [(0, INKC, 0.9), (1, INK, 0)], scale=(1.0, 1.6), radius=18, angular=(-60, 60))
    burst(s, "Quill", "streak", 6, 0.3, (220, 300), [(0, BONE, 1), (1, BONE, 0)], scale=(0.6, 1.0), align=True, shrink=False)
    out["substitution"] = s.text("Substitution")

    # Bellringer, Carry on the Peal: a small chime ring at the feet; the beat version is louder and gold
    s = Scene()
    ring_anim(s, "peal", "ring", BRONZE, 0.35, 0.15, 0.7)
    burst(s, "Notes", "star4", 5, 0.4, (60, 120), [(0, BONE, 1), (1, BRONZE, 0)], scale=(0.3, 0.5))
    out["carry_on_the_peal"] = s.text("CarryOnThePeal")
    s = Scene()
    ring_anim(s, "peal", "ring", GOLD, 0.5, 0.2, 1.4)
    burst(s, "Notes", "star4", 12, 0.6, (120, 200), [(0, WHITE, 1), (0.5, GOLD, 1), (1, BRONZE, 0)], scale=(0.4, 0.8), damping=(150, 200), angular=(-180, 180))
    trail(s, "Wake", "streak", [(0, GOLD, 0.8), (1, BRONZE, 0)], amount=16, life=0.3, radius=10, shrink=False)
    out["carry_on_the_peal_beat"] = s.text("CarryOnThePealBeat")

    # Stoker, Steam Dash: a valve burst at the start, a steam trail while dashing, a scald on each unit passed through
    s = Scene()
    burst(s, "Steam", "puff", 14, 0.7, (120, 220), [(0, STEAM, 0.9), (1, STEAM, 0)], scale=(1.0, 1.8), direction=(-1, 0), spread=50, damping=(120, 180), angular=(-90, 90))
    burst(s, "Rust", "spark", 8, 0.4, (200, 300), [(0, RUST, 1), (1, RUST, 0)], scale=(0.3, 0.6), direction=(-1, 0), spread=60, align=True)
    out["steam_dash"] = s.text("SteamDash")
    s = Scene()
    trail(s, "Steam", "puff", [(0, STEAM, 0.7), (1, STEAM, 0)], amount=24, life=0.6, radius=14, angular=(-90, 90))
    trail(s, "Streaks", "streak", [(0, WHITE, 0.8), (1, STEAM, 0)], amount=16, life=0.25, shrink=False)
    out["steam_dash_trail"] = s.text("SteamDashTrail")
    s = Scene()
    burst(s, "Scald", "puff", 10, 0.5, (80, 160), [(0, WHITE, 1), (0.4, STEAM, 0.9), (1, STEAM, 0)], scale=(0.6, 1.1), gravity=(0, -200), radius=16)
    burst(s, "Sting", "spark", 8, 0.25, (200, 300), [(0, WHITE, 1), (1, "#F0A050", 0)], scale=(0.3, 0.6), align=True)
    out["steam_dash_hit"] = s.text("SteamDashHit")

    # Affineur, Ride the Wheel: crumbs kicked up at the start and while riding, a thunk where the wheel strikes
    s = Scene()
    burst(s, "Crumbs", "dot_soft", 12, 0.5, (120, 200), [(0, CHEESE, 1), (1, CHEESE, 0)], scale=(0.3, 0.6), direction=(-1, -0.5), spread=40, gravity=(0, 500))
    burst(s, "Dust", "puff", 6, 0.5, (40, 80), [(0, "#8A8F9A", 0.6), (1, "#8A8F9A", 0)], scale=(0.6, 1.0), direction=(-1, 0), spread=60)
    out["ride_the_wheel"] = s.text("RideTheWheel")
    s = Scene()
    trail(s, "Streak", "streak", [(0, CHEESE, 0.9), (1, CHEESE, 0)], amount=18, life=0.4, shrink=False)
    trail(s, "Crumbs", "dot_soft", [(0, CHEESE, 1), (1, CHEESE, 0)], amount=12, life=0.4, scale=(0.2, 0.4), vel=(40, 100), gravity=(0, 400))
    out["ride_the_wheel_trail"] = s.text("RideTheWheelTrail")
    s = Scene()
    ring_anim(s, "thunk", "ring", CHEESE, 0.3, 0.2, 1.1)
    burst(s, "Crumbs", "dot_soft", 18, 0.6, (200, 320), [(0, "#FFF1B0", 1), (1, CHEESE, 0)], scale=(0.3, 0.6), gravity=(0, 600), spread=90, direction=(0, -1))
    out["ride_the_wheel_hit"] = s.text("RideTheWheelHit")

    # Scrap Shepherd, Shepherd's Crook: tin sparks and a steam puff; instance one at each swapped hex
    s = Scene()
    ring_anim(s, "swap", "hex_glow", TIN, 0.35, 0.5, 0.5)
    burst(s, "Cogs", "star4", 10, 0.45, (160, 240), [(0, WHITE, 1), (1, TIN, 0)], scale=(0.4, 0.8), damping=(300, 400), angular=(-360, 360))
    burst(s, "Steam", "puff", 6, 0.6, (30, 70), [(0, STEAM, 0.8), (1, STEAM, 0)], scale=(0.8, 1.2), gravity=(0, -80), radius=16)
    out["shepherds_crook"] = s.text("ShepherdsCrook")

    # Underwriter, Hedged Leap: a coin glint at take-off; at landing a gold ring (and a second one if the coin slips her aside)
    s = Scene()
    burst(s, "Glints", "star4", 10, 0.4, (140, 220), [(0, WHITE, 1), (1, GOLD, 0)], scale=(0.4, 0.8), direction=(0, -1), spread=50, damping=(200, 300))
    burst(s, "Dust", "puff", 6, 0.4, (60, 110), [(0, "#8A8F9A", 0.6), (1, "#8A8F9A", 0)], scale=(0.5, 0.8), direction=(0, 0), spread=180)
    out["hedged_leap"] = s.text("HedgedLeap")
    s = Scene()
    ring_anim(s, "land", "ring", GOLD, 0.35, 0.15, 0.95)
    burst(s, "Stars", "star4", 8, 0.5, (120, 200), [(0, WHITE, 1), (1, GOLD, 0)], scale=(0.4, 0.7), damping=(200, 300))
    burst(s, "Dust", "puff", 6, 0.4, (60, 110), [(0, "#8A8F9A", 0.6), (1, "#8A8F9A", 0)], scale=(0.5, 0.8))
    out["hedged_leap_arrive"] = s.text("HedgedLeapArrive")

    # Half-Drowned, Drag Under: sink into an ink swirl, surface in a splash with weed
    s = Scene()
    burst(s, "Swirl", "puff", 14, 0.7, (-80, -40), [(0, "#3A3F78", 0), (0.3, "#2A2F5A", 0.9), (1, INK, 0)], scale=(1.0, 1.6), radius=60, angular=(120, 240))
    burst(s, "Bubbles", "dot_soft", 10, 0.6, (60, 120), [(0, BONE, 0.8), (1, BONE, 0)], scale=(0.2, 0.4), gravity=(0, -200), radius=24)
    ring_anim(s, "sink", "ring", "#3A3F78", 0.6, 1.0, 0.1)
    out["drag_under"] = s.text("DragUnder")
    s = Scene()
    burst(s, "Splash", "droplet", 16, 0.6, (220, 320), [(0, BONE, 1), (1, "#2A2F5A", 0)], scale=(0.5, 0.9), gravity=(0, 700), spread=40, align=True)
    burst(s, "Weed", "streak", 6, 0.6, (120, 200), [(0, "#59622A", 1), (1, "#1E2A22", 0)], scale=(0.5, 0.8), spread=50, gravity=(0, 300), align=True, shrink=False)
    ring_anim(s, "surface", "ring", "#3A3F78", 0.45, 0.2, 1.1)
    out["drag_under_arrive"] = s.text("DragUnderArrive")
    return out


# ------------------------------------------------------------------ SFX

def sfx() -> dict[str, np.ndarray]:
    t_, env, noise, lp, bell, sweep, thud, mix = S.t_, S.env, S.noise, S.lowpass, S.bell, S.sweep, S.thud, S.mixdown
    out = {}
    hiss = lambda d, a=0.35: lp(noise(d), a)  # noqa: E731
    # butter glide: a wet slap then a greasy slide
    slide = lp(noise(0.4), 0.12) * np.sin(np.linspace(0, np.pi, int(S.SR * 0.4))) * (1 + 0.4 * np.sin(2 * np.pi * 9 * t_(0.4)))
    out["butter_glide"] = mix(0.5, [(lp(noise(0.06), 0.4) * env(0.06, 0.001, 50), 0, 0.9), (slide, 0.04, 0.8)])
    # wick jump: gas whump, a flame rush and a glass ping on landing
    whump = thud(120, 0.25, 14) + hiss(0.25, 0.2) * env(0.25, 0.01, 10) * 0.6
    out["wick_jump"] = mix(0.6, [(whump, 0, 1.0), (hiss(0.3, 0.5) * np.sin(np.linspace(0, np.pi, int(S.SR * 0.3))), 0.08, 0.6), (bell(2093, 0.25, 18), 0.35, 0.35)])
    # lock swim: a crank ratchet, a plunge and a surfacing gurgle
    clicks = mix(0.2, [(bell(2600, 0.03, 80, ((1, 1), (2.2, .4))), k * 0.05, 0.5) for k in range(4)])
    plunge = hiss(0.3, 0.25) * env(0.3, 0.004, 9)
    out["lock_swim"] = mix(0.7, [(clicks, 0, 0.8), (plunge, 0.2, 1.0), (sweep(200, 420, 0.2) * env(0.2, 0.01, 10), 0.45, 0.4)])
    # substitution: a quill scratch, a wet blot and a soft stamp
    scratch = lp(noise(0.12), 0.8) * (0.5 + 0.5 * np.sin(2 * np.pi * 40 * t_(0.12))) * env(0.12, 0.005, 12)
    out["substitution"] = mix(0.45, [(scratch, 0, 0.8), (lp(noise(0.08), 0.3) * env(0.08, 0.002, 40), 0.13, 0.9), (thud(160, 0.2, 25), 0.2, 0.6)])
    # carry on the peal: a light hand-bell; the beat version is in sfx() as a separate file
    out["carry_on_the_peal"] = mix(0.6, [(bell(1047, 0.6, 6), 0, 0.8), (lp(noise(0.05), 0.5) * env(0.05, 0.001, 60), 0, 0.3)])
    out["carry_on_the_peal_beat"] = mix(1.0, [(bell(1047, 0.9, 4), 0, 0.8), (bell(1319, 0.9, 4), 0.08, 0.6), (bell(1568, 0.9, 4), 0.16, 0.6)])
    # steam dash: valve bang, a long hiss, a scald sizzle
    out["steam_dash"] = mix(0.7, [(thud(90, 0.2, 18), 0, 1.0), (hiss(0.5, 0.6) * env(0.5, 0.01, 4), 0.02, 0.7), (lp(noise(0.15), 0.9) * env(0.15, 0.01, 14), 0.4, 0.4)])
    # ride the wheel: a rolling rumble that rises, then a wooden thunk
    rumble = sweep(60, 140, 0.5) * (0.6 + 0.4 * np.sin(2 * np.pi * 14 * t_(0.5))) * env(0.5, 0.05, 1)
    out["ride_the_wheel"] = mix(0.8, [(rumble, 0, 0.8), (thud(130, 0.25, 16), 0.5, 1.0)])
    # shepherd's crook: a two-note tin whistle and a clockwork whirr
    whistle = np.concatenate([np.sin(2 * np.pi * 1760 * t_(0.1)), np.sin(2 * np.pi * 2349 * t_(0.12))]) * 0.6
    whirr = lp(noise(0.2), 0.5) * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 50 * t_(0.2)))) * env(0.2, 0.01, 8)
    out["shepherds_crook"] = mix(0.5, [(whistle, 0, 0.6), (whirr, 0.22, 0.7)])
    # hedged leap: a coin ring and spin, then a soft landing
    spin = bell(3136, 0.4, 5, ((1, 1), (1.5, .5))) * (0.6 + 0.4 * np.sin(2 * np.pi * 18 * t_(0.4)))
    out["hedged_leap"] = mix(0.6, [(spin, 0, 0.6), (thud(150, 0.2, 22), 0.4, 0.8)])
    # drag under: a wet gurgle down, a bubbling pause, a splash up
    down = sweep(260, 60, 0.35) * (0.6 + 0.4 * np.sin(2 * np.pi * 24 * t_(0.35))) * env(0.35, 0.01, 4)
    out["drag_under"] = mix(0.9, [(down, 0, 0.8), (hiss(0.25, 0.3) * env(0.25, 0.003, 10), 0.6, 0.8)])
    return out


# ------------------------------------------------------------------ reach-preview overlays (256 x 296 per hex unless noted)

def chevron(cx: float, cy: float, s: float = 1.0) -> str:
    d = f"M {cx - 26 * s:.1f} {cy - 34 * s:.1f} L {cx + 14 * s:.1f} {cy:.1f} L {cx - 26 * s:.1f} {cy + 34 * s:.1f}"
    return (f'<path d="{d}" fill="none" stroke="{INK}" stroke-width="22" stroke-linecap="round" stroke-linejoin="round"/>'
            f'<path d="{d}" fill="none" stroke="{BONE}" stroke-width="12" stroke-linecap="round" stroke-linejoin="round"/>')


def overlays() -> dict[str, str]:
    h = hex_pts(128, 148, R - 10)
    base = f'<polygon points="{h}" fill="{BONE}" fill-opacity="0.14"/>'
    keyline = (f'<polygon points="{h}" fill="none" stroke="{INK}" stroke-width="10"/>'
               f'<polygon points="{h}" fill="none" stroke="{LAMP}" stroke-width="5"/>')
    out = {}
    # line moves (Steam Dash, Butter Glide, Lock Swim, Ride the Wheel): chevrons on each path hex, facing east
    out["move_path_hex"] = doc(256, 296, base + chevron(116, 148, 0.8) + chevron(156, 148, 0.8))
    out["move_path_end"] = doc(256, 296, base + keyline + f'<polygon points="{hex_pts(128, 148, 50)}" fill="{LAMP}" stroke="{INK}" stroke-width="6"/>')
    # hexes the Move will damage (Steam Dash scald, Wick Jump flash, Ride the Wheel strike); allies there also get ally_danger
    lines = "".join(f'<line x1="{x}" y1="0" x2="{x + 120}" y2="296" stroke="{LAMP}" stroke-width="5" opacity="0.7"/>' for x in range(-120, 260, 30))
    out["move_hit_hex"] = doc(256, 296, f'<g clip-path="url(#c)">{lines}</g>' + keyline + _burst_mark(128, 148),
                              f'<clipPath id="c"><polygon points="{h}"/></clipPath>')
    # jump target (Wick Jump, Hedged Leap, Drag Under): a ring with four ticks
    ticks = "".join(f'<line x1="{128 + 40 * math.cos(a):.1f}" y1="{148 + 40 * math.sin(a):.1f}" x2="{128 + 78 * math.cos(a):.1f}" y2="{148 + 78 * math.sin(a):.1f}" '
                    f'stroke="{BONE}" stroke-width="10" stroke-linecap="round"/>' for a in (0, math.pi / 2, math.pi, 3 * math.pi / 2))
    out["move_jump_target"] = doc(256, 296, base + keyline + f'<circle cx="128" cy="148" r="60" fill="none" stroke="{INK}" stroke-width="18"/>'
                                  f'<circle cx="128" cy="148" r="60" fill="none" stroke="{BONE}" stroke-width="9"/>' + ticks)
    # Hedged Leap: the 6 neighbours the coin toss can slip her to (place on each neighbour hex)
    dots = "".join(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="5" fill="{LAMP}" stroke="{INK}" stroke-width="2"/>' for x, y in _edge_points(128, 148, R - 14, 4))
    out["move_leap_scatter"] = doc(256, 296, f'<polygon points="{h}" fill="{LAMP}" fill-opacity="0.08"/>' + dots + _coin(128, 148))
    # swaps (Substitution, Shepherd's Crook): an end marker on both hexes and a tileable link for a Line2D
    out["move_swap_end"] = doc(256, 296, base + keyline + _swap_arrows(128, 148))
    out["move_swap_link"] = doc(64, 24, f'<rect x="0" y="6" width="64" height="12" fill="{INK}"/>'
                                f'<path d="M 4 12 L 28 12 M 36 12 L 60 12" stroke="{BONE}" stroke-width="6" stroke-linecap="round"/>')
    # step-like reach (Bellringer, Lock Swim on the street): soft fill; the beat version adds bell marks
    out["move_reach_hex"] = doc(256, 296, base + f'<polygon points="{hex_pts(128, 148, R - 12)}" fill="none" stroke="{BONE}" stroke-width="4" stroke-dasharray="18 12"/>')
    bells = "".join(_bell(128 + 90 * math.cos(math.radians(a)), 148 + 90 * math.sin(math.radians(a))) for a in (-90, 30, 150))
    out["move_reach_hex_beat"] = doc(256, 296, f'<polygon points="{h}" fill="{GOLD}" fill-opacity="0.2"/>'
                                     f'<polygon points="{hex_pts(128, 148, R - 12)}" fill="none" stroke="{GOLD}" stroke-width="6"/>' + bells)
    # Wick Jump: a lamp anchor marker on lamps that can be jumped to
    out["move_lamp_anchor"] = doc(256, 296, f'<polygon points="{hex_pts(128, 148, R - 10)}" fill="none" stroke="{INK}" stroke-width="12"/>'
                                  f'<polygon points="{hex_pts(128, 148, R - 10)}" fill="none" stroke="{FLAME}" stroke-width="6" stroke-dasharray="26 14"/>')
    return out


def _burst_mark(cx: float, cy: float) -> str:
    pts = " ".join(f"{cx + (34 if i % 2 == 0 else 16) * math.cos(math.radians(i * 30 - 90)):.1f},"
                   f"{cy + (34 if i % 2 == 0 else 16) * math.sin(math.radians(i * 30 - 90)):.1f}" for i in range(12))
    return f'<polygon points="{pts}" fill="{BONE}" stroke="{INK}" stroke-width="5" stroke-linejoin="round"/>'


def _coin(cx: float, cy: float) -> str:
    return (f'<ellipse cx="{cx}" cy="{cy}" rx="22" ry="26" fill="{GOLD}" stroke="{INK}" stroke-width="5"/>'
            f'<path d="M {cx - 8} {cy - 6} L {cx + 8} {cy + 6}" stroke="{INK}" stroke-width="4"/>')


def _swap_arrows(cx: float, cy: float) -> str:
    a = f"M {cx - 40} {cy - 14} L {cx + 30} {cy - 14} L {cx + 18} {cy - 30} M {cx + 40} {cy + 14} L {cx - 30} {cy + 14} L {cx - 18} {cy + 30}"
    return (f'<path d="{a}" fill="none" stroke="{INK}" stroke-width="18" stroke-linecap="round" stroke-linejoin="round"/>'
            f'<path d="{a}" fill="none" stroke="{BONE}" stroke-width="9" stroke-linecap="round" stroke-linejoin="round"/>')


def _bell(cx: float, cy: float) -> str:
    return (f'<path d="M {cx:.1f} {cy - 16:.1f} C {cx + 10:.1f} {cy - 16:.1f} {cx + 11:.1f} {cy - 4:.1f} {cx + 12:.1f} {cy + 4:.1f} L {cx + 16:.1f} {cy + 10:.1f} '
            f'L {cx - 16:.1f} {cy + 10:.1f} L {cx - 12:.1f} {cy + 4:.1f} C {cx - 11:.1f} {cy - 4:.1f} {cx - 10:.1f} {cy - 16:.1f} {cx:.1f} {cy - 16:.1f} Z" '
            f'fill="{GOLD}" stroke="{INK}" stroke-width="4"/>')


if __name__ == "__main__":
    for name, text in scenes().items():
        write(f"{V}/{name}.tscn", text)
    (S.ROOT / "assets/sfx/moves").mkdir(parents=True, exist_ok=True)
    for name, buf in sfx().items():
        S.save(f"moves/{name}", buf)
    for name, text in overlays().items():
        write(f"{TEL}/{name}.svg", text)
    print("Move VFX, SFX and overlays written")
