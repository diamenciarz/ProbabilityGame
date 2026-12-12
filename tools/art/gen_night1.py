"""Night 1 assets: Old Gloam's telegraphs, HUD phase icons and VFX, Brinebloat and Toll-Taker effects,
the telegraph checklist extras, game-feel effects and every new SFX.

Run: python3 tools/art/gen_night1.py   (needs numpy)
See docs/campaign/first-night.md sections 1, 3.4 and 3.5, and docs/art/asset-manifest.md.
"""
from __future__ import annotations

import math

import numpy as np

import gen_sfx as S
from gen_board import AIMED, MARKED, R, axial, doc, hex_pts, rune, shape_canvas, tel_fill, tel_outline
from gen_vfx import BONE, BRASS, INK, LAMP, WHITE, Scene, burst, col
from svgkit import write

TEL = "assets/ui/telegraphs"
VERD, BRONZE, FERMENT, BRINE_GREEN, CANAL = "#5FA58E", "#A87A3D", "#59622A", "#3F9C8A", "#12343B"
RING6 = [(1, 0), (1, -1), (0, -1), (-1, 0), (-1, 1), (0, 1)]


# ------------------------------------------------------------------ telegraphs

def jagged_ring(cx: float, cy: float, r: float, teeth: int, depth: float) -> str:
    pts = []
    for i in range(teeth * 2):
        a = math.radians(i * 180 / teeth - 90)
        rr = r + (depth if i % 2 == 0 else -depth)
        pts.append(f"{cx + rr * math.cos(a):.1f},{cy + rr * math.sin(a):.1f}")
    return " ".join(pts)


def telegraphs() -> dict[str, str]:
    out = {}
    # Toll Ring: 6 marked hexes around a centre, the safe centre drawn with a Bone ring and no hatch
    cells = RING6 + [(0, 0)]
    ox, oy, w, h = shape_canvas(cells)
    outl, fill, clips = [], [], []
    for i, (q, r) in enumerate(RING6):
        cx, cy = axial(q, r, ox, oy)
        outl.append(tel_outline("marked", cx, cy))
        b, c = tel_fill("marked", cx, cy, f"c{i}")
        fill.append(b)
        clips.append(c)
    safe = (f'<polygon points="{hex_pts(ox, oy, R - 10)}" fill="none" stroke="{INK}" stroke-width="12"/>'
            f'<circle cx="{ox:.1f}" cy="{oy:.1f}" r="70" fill="none" stroke="{INK}" stroke-width="16"/>'
            f'<circle cx="{ox:.1f}" cy="{oy:.1f}" r="70" fill="none" stroke="{BONE}" stroke-width="8"/>')
    out[f"{TEL}/old_gloam/toll_ring_outline.svg"] = doc(w, h, "".join(outl) + safe)
    out[f"{TEL}/old_gloam/toll_ring_fill.svg"] = doc(w, h, "".join(fill), "".join(clips))
    out[f"{TEL}/old_gloam/toll_ring_safe_centre.svg"] = doc(256, 296, f'<circle cx="128" cy="148" r="70" fill="none" stroke="{INK}" stroke-width="16"/>'
                                                       f'<circle cx="128" cy="148" r="70" fill="none" stroke="{BONE}" stroke-width="8"/>'
                                                       f'<circle cx="128" cy="148" r="12" fill="{BONE}" stroke="{INK}" stroke-width="4"/>')
    # Clapper Swing: aimed line of 3 with push 2 arrows on the last hex
    cells = [(1, 0), (2, 0), (3, 0)]
    ox, oy, w, h = shape_canvas(cells)
    outl, fill, clips = [], [], []
    for i, (q, r) in enumerate(cells):
        cx, cy = axial(q, r, ox, oy)
        outl.append(tel_outline("aimed", cx, cy))
        b, c = tel_fill("aimed", cx, cy, f"c{i}")
        fill.append(b)
        clips.append(c)
    ex, ey = axial(3, 0, ox, oy)
    tether = (f'<line x1="{ox:.1f}" y1="{oy:.1f}" x2="{ex:.1f}" y2="{ey:.1f}" stroke="{INK}" stroke-width="12" stroke-linecap="round"/>'
              f'<line x1="{ox:.1f}" y1="{oy:.1f}" x2="{ex:.1f}" y2="{ey:.1f}" stroke="{AIMED}" stroke-width="6" stroke-linecap="round"/>')
    arrows = "".join(f'<path d="M {ex + 30 + k * 40:.1f} {ey - 26:.1f} L {ex + 56 + k * 40:.1f} {ey:.1f} L {ex + 30 + k * 40:.1f} {ey + 26:.1f}" '
                     f'fill="none" stroke="{INK}" stroke-width="16" stroke-linecap="round" stroke-linejoin="round"/>'
                     f'<path d="M {ex + 30 + k * 40:.1f} {ey - 26:.1f} L {ex + 56 + k * 40:.1f} {ey:.1f} L {ex + 30 + k * 40:.1f} {ey + 26:.1f}" '
                     f'fill="none" stroke="{BONE}" stroke-width="8" stroke-linecap="round" stroke-linejoin="round"/>' for k in range(2))
    out[f"{TEL}/old_gloam/clapper_swing_outline.svg"] = doc(w, h, tether + "".join(outl) + arrows)
    out[f"{TEL}/old_gloam/clapper_swing_fill.svg"] = doc(w, h, "".join(fill), "".join(clips))
    # One footprint marker under the boss's hex (its sprite leans over the neighbours)
    out[f"{TEL}/old_gloam/boss_footprint.svg"] = doc(256, 296, f'<polygon points="{hex_pts(128, 148, R - 8)}" fill="{INK}" fill-opacity="0.35" stroke="{BRONZE}" stroke-width="7" stroke-dasharray="30 14"/>'
                                                 f'<polygon points="{hex_pts(128, 148, R - 30)}" fill="none" stroke="{BRONZE}" stroke-width="4"/>')
    # Checklist extras (first-night.md 1.8): Snap jagged ring, Slow outer ring, chain link on a badge, enemy-on-enemy hint
    out[f"{TEL}/warning_ring_snap.svg"] = doc(64, 64, f'<polygon points="{jagged_ring(32, 32, 24, 12, 5)}" fill="none" stroke="{INK}" stroke-width="9" stroke-linejoin="round"/>'
                                              f'<polygon points="{jagged_ring(32, 32, 24, 12, 5)}" fill="none" stroke="{BONE}" stroke-width="5" stroke-linejoin="round"/>')
    out[f"{TEL}/warning_ring_slow_outer.svg"] = doc(80, 80, f'<circle cx="40" cy="40" r="34" fill="none" stroke="{INK}" stroke-width="8"/>'
                                                   f'<circle cx="40" cy="40" r="34" fill="none" stroke="{BONE}" stroke-width="4" stroke-dasharray="10 6"/>')
    out[f"{TEL}/order_link.svg"] = doc(32, 32, f'<circle cx="16" cy="16" r="15" fill="{INK}"/>'
                                       f'<rect x="4" y="11" width="13" height="10" rx="5" fill="none" stroke="{BONE}" stroke-width="3"/>'
                                       f'<rect x="15" y="11" width="13" height="10" rx="5" fill="none" stroke="{BONE}" stroke-width="3"/>')
    out[f"{TEL}/turnabout_hint.svg"] = doc(64, 64, f'<circle cx="32" cy="32" r="30" fill="{INK}"/>'
                                           f'<path d="M 16 44 A 18 18 0 1 1 46 40" fill="none" stroke="{BRASS}" stroke-width="7" stroke-linecap="round"/>'
                                           f'<path d="M 38 30 L 52 44 L 34 48 Z" fill="{BRASS}"/>')
    out["assets/ui/icons/offscreen_arrow.svg"] = doc(64, 64, f'<path d="M 10 12 L 56 32 L 10 52 L 20 32 Z" fill="{BONE}" stroke="{INK}" stroke-width="5" stroke-linejoin="round"/>')
    return out


# ------------------------------------------------------------------ HUD: boss bar phase icons

def bell_icon(cx: float, cy: float, cracked: bool, rings: bool, fill: str) -> str:
    d = (f"M {cx} {cy - 14} C {cx + 9} {cy - 14} {cx + 10} {cy - 4} {cx + 11} {cy + 3} L {cx + 15} {cy + 10} "
         f"L {cx - 15} {cy + 10} L {cx - 11} {cy + 3} C {cx - 10} {cy - 4} {cx - 9} {cy - 14} {cx} {cy - 14} Z")
    out = f'<path d="{d}" fill="{fill}" stroke="{INK}" stroke-width="3"/><circle cx="{cx}" cy="{cy + 13}" r="3" fill="{fill}" stroke="{INK}" stroke-width="2"/>'
    if cracked:
        out += f'<path d="M {cx + 2} {cy - 12} L {cx - 2} {cy - 3} L {cx + 3} {cy + 2} L {cx - 1} {cy + 9}" stroke="{INK}" stroke-width="2.5" fill="none"/>'
    if rings:
        out += "".join(f'<path d="M {cx + s * 18} {cy - 10} Q {cx + s * 24} {cy - 2} {cx + s * 18} {cy + 6}" stroke="{BONE}" stroke-width="3" fill="none"/>' for s in (-1, 1))
    else:
        out += f'<path d="M {cx - 18} {cy - 14} L {cx + 18} {cy + 12}" stroke="{BONE}" stroke-width="3" opacity="0.8"/>' if not cracked else ""
    return out


def hud() -> dict[str, str]:
    plate = f'<circle cx="24" cy="24" r="23" fill="{INK}"/><circle cx="24" cy="24" r="20" fill="#1A1620" stroke="{BRONZE}" stroke-width="2.5"/>'
    out = {
        "assets/ui/hud/boss_phase_icon_1.svg": doc(48, 48, plate + bell_icon(24, 23, False, False, BRONZE)),
        "assets/ui/hud/boss_phase_icon_2.svg": doc(48, 48, plate + bell_icon(24, 23, True, False, VERD)),
        "assets/ui/hud/boss_phase_icon_3.svg": doc(48, 48, plate + bell_icon(24, 23, True, True, VERD)),
        # a notch on the boss HP bar; the next phase's icon sits above it
        "assets/ui/hud/boss_hp_notch.svg": doc(16, 48, f'<path d="M 8 0 L 15 10 L 11 10 L 11 48 L 5 48 L 5 10 L 1 10 Z" fill="{BONE}" stroke="{INK}" stroke-width="2"/>'),
    }
    # a ghostly city worker for the saved-citizen effect
    out["assets/vfx/textures/citizen_ghost.svg"] = doc(64, 128, '<circle cx="32" cy="22" r="12" fill="#FFFFFF"/>'
                                                       '<path d="M 18 22 L 46 22 L 44 14 L 20 14 Z" fill="#FFFFFF"/>'
                                                       '<path d="M 20 38 L 44 38 L 48 96 L 38 96 L 34 126 L 28 126 L 26 96 L 16 96 Z" fill="#FFFFFF"/>')
    out["assets/vfx/textures/coin.svg"] = doc(24, 24, '<ellipse cx="12" cy="12" rx="10" ry="10" fill="#FFFFFF"/><ellipse cx="12" cy="12" rx="6" ry="6" fill="none" stroke="#B0B0B0" stroke-width="2"/>')
    return out


# ------------------------------------------------------------------ VFX

def scenes() -> dict[str, str]:
    out = {}

    def ring(s: Scene, anim: str, colour: str, length: float, s0: float, s1: float, tex: str = "ring") -> None:
        s.node("Ring", "Sprite2D", texture=s.tex(tex), scale=f"Vector2({s0:g}, {s0:g})", modulate=f"Color({col(colour)})")
        s.anim(anim, length, [("Ring:scale", [0, length], [f"Vector2({s0:g}, {s0:g})", f"Vector2({s1:g}, {s1:g})"]),
                              ("Ring:modulate", [0, length], [f"Color({col(colour)})", f"Color({col(colour, 0)})"])])

    # Old Gloam
    s = Scene()  # into phase 2: the bell cracks, bronze shards and verdigris, the basin rises
    ring(s, "crack", BONE, 0.6, 0.3, 3.0)
    burst(s, "Shards", "spark", 24, 0.7, (300, 520), [(0, WHITE, 1), (0.3, BRONZE, 1), (1, BRONZE, 0)], scale=(0.6, 1.2), align=True, gravity=(0, 500), damping=(100, 200))
    burst(s, "Verdigris", "puff", 18, 1.2, (60, 140), [(0, VERD, 0.9), (1, VERD, 0)], scale=(1.4, 2.4), radius=80, angular=(-60, 60), gravity=(0, -40))
    burst(s, "Water", "droplet", 30, 0.9, (200, 360), [(0, "#CFD6D0", 1), (1, CANAL, 0)], scale=(0.6, 1.1), direction=(0, -1), spread=70, gravity=(0, 700), radius=120, align=True)
    out["assets/vfx/bosses/old_gloam_phase2.tscn"] = s.text("OldGloamPhase2")
    s = Scene()  # into phase 3: hauled out of the water, Wellsprings seal, the ringer's eyes open
    ring(s, "haul", "#9DD07A", 0.5, 0.2, 2.2, "hex_glow")
    burst(s, "Surge", "droplet", 40, 1.0, (360, 560), [(0, BONE, 1), (1, CANAL, 0)], scale=(0.7, 1.3), direction=(0, -1), spread=30, gravity=(0, 900), radius=160, align=True)
    burst(s, "Foam", "puff", 20, 1.0, (80, 160), [(0, BONE, 0.8), (1, BONE, 0)], scale=(1.2, 2.0), radius=150, gravity=(0, -60))
    out["assets/vfx/bosses/old_gloam_phase3.tscn"] = s.text("OldGloamPhase3")
    s = Scene()  # the bell sinks with an in-tune toll: gold rings and bubbles
    ring(s, "sink", LAMP, 1.0, 0.2, 3.4)
    burst(s, "Bubbles", "dot_soft", 30, 1.4, (60, 160), [(0, BONE, 0.9), (1, BONE, 0)], scale=(0.3, 0.7), gravity=(0, -260), radius=140)
    burst(s, "Glints", "star4", 16, 1.0, (120, 240), [(0, WHITE, 1), (1, LAMP, 0)], scale=(0.5, 1.0), damping=(80, 120), angular=(-120, 120))
    out["assets/vfx/bosses/old_gloam_death.tscn"] = s.text("OldGloamDeath")
    s = Scene()  # Toll Ring resolves: a sound ring rolling out across the 6 hexes
    ring(s, "toll", BONE, 0.5, 0.3, 2.6)
    burst(s, "Notes", "star4", 12, 0.6, (240, 320), [(0, WHITE, 1), (1, MARKED, 0)], scale=(0.5, 0.8), damping=(200, 300))
    out["assets/vfx/bosses/old_gloam_toll_ring.tscn"] = s.text("OldGloamTollRing")
    s = Scene()  # Clapper Swing / Snap: a heavy bronze arc of sparks along +x
    burst(s, "Arc", "streak", 14, 0.35, (500, 700), [(0, WHITE, 1), (0.4, BRONZE, 1), (1, BRONZE, 0)], scale=(1.4, 2.0), direction=(1, 0), spread=25, align=True, shrink=False)
    burst(s, "Spray", "droplet", 16, 0.5, (240, 360), [(0, BONE, 1), (1, CANAL, 0)], scale=(0.5, 0.9), direction=(1, -0.4), spread=40, gravity=(0, 600), align=True)
    out["assets/vfx/bosses/old_gloam_clapper.tscn"] = s.text("OldGloamClapper")

    # Brinebloat and Toll-Taker
    s = Scene()  # Brinebloat burst: a ferment gas cloud and brine spatter over the adjacent hexes
    ring(s, "burst", FERMENT, 0.4, 0.2, 1.6, "hex_glow")
    burst(s, "Gas", "puff", 20, 0.9, (140, 240), [(0, "#C9D27A", 0.9), (0.4, FERMENT, 0.8), (1, FERMENT, 0)], scale=(1.0, 1.8), damping=(140, 220), angular=(-90, 90))
    burst(s, "Brine", "droplet", 22, 0.6, (260, 400), [(0, BONE, 1), (1, BRINE_GREEN, 0)], scale=(0.5, 0.9), gravity=(0, 700), align=True)
    out["assets/vfx/enemies/brinebloat_burst.tscn"] = s.text("BrinebloatBurst")
    s = Scene()  # Brinebloat swells (each Bell): a soft ferment pulse
    ring(s, "swell", FERMENT, 0.4, 0.3, 0.8, "hex_glow")
    burst(s, "Bubbles", "dot_soft", 6, 0.6, (40, 80), [(0, "#C9D27A", 0.8), (1, FERMENT, 0)], scale=(0.2, 0.4), gravity=(0, -120), radius=20)
    out["assets/vfx/enemies/brinebloat_swell.tscn"] = s.text("BrinebloatSwell")
    s = Scene()  # Toll-Taker strike: coins flung down the line (+x)
    s.ext.append('[ext_resource type="Texture2D" path="res://assets/vfx/textures/coin.svg" id="tx_coin"]')
    s.nodes.append("\n".join([
        '[node name="Coins" type="CPUParticles2D" parent="."]', "emitting = true", "amount = 14", "lifetime = 0.6", "one_shot = true", "explosiveness = 1",
        'texture = ExtResource("tx_coin")', "direction = Vector2(1, -0.3)", "spread = 30", "gravity = Vector2(0, 700)",
        "initial_velocity_min = 300", "initial_velocity_max = 480", "angular_velocity_min = -720", "angular_velocity_max = 720",
        "scale_amount_min = 0.6", "scale_amount_max = 1", f"color_ramp = {s.gradient([(0, LAMP, 1), (0.7, BRASS, 1), (1, BRASS, 0)])}"]) + "\n")
    burst(s, "Thrust", "streak", 6, 0.25, (500, 640), [(0, WHITE, 1), (1, BRASS, 0)], scale=(1.0, 1.6), direction=(1, 0), spread=6, align=True, shrink=False)
    out["assets/vfx/enemies/toll_taker_strike.tscn"] = s.text("TollTakerStrike")

    # Game feel: kills by tier and the saved citizen
    s = Scene()  # fodder: a burst of brine droplets
    burst(s, "Brine", "droplet", 14, 0.5, (160, 260), [(0, BONE, 1), (1, BRINE_GREEN, 0)], scale=(0.4, 0.8), gravity=(0, 600), align=True)
    out["assets/vfx/feel/kill_fodder.tscn"] = s.text("KillFodder")
    s = Scene()  # standard: a canal-water splash that runs off
    burst(s, "Splash", "droplet", 20, 0.7, (200, 320), [(0, BONE, 1), (1, CANAL, 0)], scale=(0.5, 1.0), gravity=(0, 700), spread=60, direction=(0, -1), align=True)
    burst(s, "Pool", "puff", 8, 0.9, (40, 80), [(0, "#1E4A50", 0.8), (1, CANAL, 0)], scale=(1.0, 1.6), direction=(0, 0), spread=180, damping=(40, 60))
    out["assets/vfx/feel/kill_standard.tscn"] = s.text("KillStandard")
    s = Scene()  # elite: a ring of water and light washing out over 3 hexes
    ring(s, "wash", LAMP, 0.8, 0.3, 5.0)
    burst(s, "Light", "star4", 18, 0.8, (200, 320), [(0, WHITE, 1), (1, LAMP, 0)], scale=(0.6, 1.1), damping=(120, 200), angular=(-180, 180))
    burst(s, "Water", "droplet", 26, 0.9, (260, 420), [(0, BONE, 1), (1, CANAL, 0)], scale=(0.5, 1.0), gravity=(0, 700), align=True)
    out["assets/vfx/feel/kill_elite.tscn"] = s.text("KillElite")
    s = Scene()  # saved citizen: black water runs out, a faint Bone figure walks away
    s.ext.append('[ext_resource type="Texture2D" path="res://assets/vfx/textures/citizen_ghost.svg" id="tx_ghost"]')
    s.node("Ghost", "Sprite2D", texture='ExtResource("tx_ghost")', position="Vector2(0, -64)", modulate=f"Color({col(BONE, 0)})")
    burst(s, "BlackWater", "droplet", 16, 0.7, (80, 160), [(0, "#0E1420", 1), (1, "#0E1420", 0)], scale=(0.5, 0.9), gravity=(0, 500), direction=(0, 1), spread=70, align=True)
    s.anim("home", 1.6, [("Ghost:modulate", [0, 0.3, 1.2, 1.6], [f"Color({col(BONE, 0)})", f"Color({col(BONE, 0.7)})", f"Color({col(BONE, 0.5)})", f"Color({col(BONE, 0)})"]),
                         ("Ghost:position", [0, 1.6], ["Vector2(0, -64)", "Vector2(90, -80)"])])
    out["assets/vfx/feel/citizen_saved.tscn"] = s.text("CitizenSaved")
    return out


# ------------------------------------------------------------------ SFX

def sfx() -> dict[str, tuple[np.ndarray, float]]:
    t_, env, noise, lp, bell, sweep, thud, mix = S.t_, S.env, S.noise, S.lowpass, S.bell, S.sweep, S.thud, S.mixdown
    o = {}
    gloam_parts = ((0.5, .6), (1, 1), (1.19, .5), (1.5, .3), (2.0, .4), (2.74, .2))
    # Old Gloam: a deep cracked bell. The "wrong" tolls are detuned partials.
    o["bosses/old_gloam_clapper_swing"] = (mix(1.0, [(lp(noise(0.3), 0.1) * np.sin(np.linspace(0, np.pi, int(S.SR * 0.3))), 0, 0.7), (bell(98, 0.8, 3, gloam_parts), 0.25, 1.0), (thud(60, 0.4, 8), 0.25, 0.6)]), -1.0)
    o["bosses/old_gloam_toll_ring"] = (mix(2.0, [(bell(110, 2.0, 1.8, gloam_parts), 0, 1.0), (bell(165, 1.6, 2.2, gloam_parts), 0.05, 0.4)]), -1.0)
    o["bosses/old_gloam_undertoll"] = (mix(2.4, [(bell(73, 2.4, 1.2, ((0.5, .7), (1, 1), (1.13, .6), (1.41, .5), (2.1, .3))), 0, 1.0), (thud(45, 1.0, 3), 0, 0.8)]), -1.0)
    o["bosses/old_gloam_clapper_snap"] = (mix(0.6, [(lp(noise(0.08), 0.6) * env(0.08, 0.0005, 40), 0, 0.9), (bell(147, 0.5, 8, gloam_parts), 0, 1.0)]), -1.0)
    crack = lp(noise(0.25), 0.7) * env(0.25, 0.0005, 14)
    off_key = bell(104, 3.0, 1.2, ((0.5, .6), (1, 1), (1.07, .9), (1.33, .5), (2.21, .4), (3.1, .2)))
    o["bosses/old_gloam_phase2"] = (mix(3.0, [(crack, 0, 1.0), (off_key, 0.02, 1.0), (thud(50, 1.2, 3), 0, 0.8)]), -1.0)
    surge = lp(noise(1.2), 0.15) * np.sin(np.linspace(0, np.pi, int(S.SR * 1.2)))
    fast = mix(1.6, [(bell(104, 0.6, 5, gloam_parts), k * (0.5 - k * 0.07), 0.7) for k in range(5)])
    o["bosses/old_gloam_phase3"] = (mix(2.2, [(surge, 0, 0.9), (fast, 0.3, 0.9)]), -1.0)
    o["bosses/old_gloam_death"] = (mix(3.6, [(bell(98, 3.4, 1.0, ((0.5, .6), (1, 1), (1.2, .5), (1.5, .4), (2.0, .4), (3.0, .2))), 0, 1.0),
                                              (bell(196, 3.0, 1.4), 0.9, 0.6), (bell(247, 2.6, 1.6), 1.0, 0.5), (bell(294, 2.4, 1.8), 1.1, 0.5),
                                              (lp(noise(1.5), 0.1) * env(1.5, 0.2, 1.5), 0, 0.4)]), -2.0)
    # Brinebloat and Toll-Taker
    gurgle = sweep(180, 420, 0.25) * (0.6 + 0.4 * np.sin(2 * np.pi * 30 * t_(0.25))) * env(0.25, 0.01, 8)
    o["enemies/brinebloat_spit"] = (mix(0.4, [(gurgle, 0, 0.8), (lp(noise(0.1), 0.4) * env(0.1, 0.002, 30), 0.15, 0.6)]), -2.0)
    o["enemies/brinebloat_swell"] = (mix(0.6, [(sweep(90, 160, 0.5) * env(0.5, 0.1, 3), 0, 0.8), (lp(noise(0.5), 0.05) * env(0.5, 0.1, 4), 0, 0.4)]), -4.0)
    o["enemies/brinebloat_burst"] = (mix(0.9, [(thud(90, 0.4, 10), 0, 1.0), (lp(noise(0.5), 0.35) * env(0.5, 0.001, 7), 0, 0.9), (sweep(400, 120, 0.3) * env(0.3, 0.01, 8), 0.05, 0.4)]), -1.0)
    coins = mix(0.6, [(bell(S.rng.uniform(2400, 3600), 0.12, 30, ((1, 1), (2.4, .4), (5.1, .2))), k * 0.04, 0.4) for k in range(10)])
    o["enemies/toll_taker_strike"] = (mix(0.8, [(lp(noise(0.2), 0.3) * np.sin(np.linspace(0, np.pi, int(S.SR * 0.2))), 0, 0.6), (thud(110, 0.3, 14), 0.18, 1.0), (coins, 0.18, 0.7)]), -1.0)
    o["enemies/toll_taker_coins"] = (coins, -4.0)
    # Game feel stings (section 1.5, 1.6, 1.9)
    seal = thud(140, 0.25, 22) + lp(noise(0.25), 0.3) * env(0.25, 0.001, 40) * 0.6
    o["feel/answer_stamp"] = (mix(0.8, [(seal, 0, 1.0), (bell(1319, 0.5, 6), 0.08, 0.5), (bell(1760, 0.5, 6), 0.16, 0.5)]), -1.0)
    o["feel/combo_sting"] = (mix(0.9, [(bell(659, 0.8, 4), 0, 0.7), (bell(988, 0.8, 4), 0.06, 0.6), (bell(1319, 0.8, 4), 0.12, 0.5), (thud(120, 0.3, 14), 0, 0.6)]), -1.0)
    o["feel/duet"] = (mix(0.9, [(bell(784, 0.8, 4), 0, 0.8), (bell(1175, 0.8, 4), 0.12, 0.8)]), -2.0)
    ratchet = mix(0.3, [(bell(2200, 0.02, 120, ((1, 1),)), k * 0.025, 0.5) for k in range(10)])
    crowd = lp(noise(0.8), 0.05) * np.sin(np.linspace(0, np.pi, int(S.SR * 0.8))) * (1 + 0.3 * np.sin(2 * np.pi * 4 * t_(0.8)))
    o["feel/turnabout"] = (mix(1.0, [(ratchet, 0, 0.8), (crowd, 0.2, 0.8)]), -2.0)
    o["feel/doubles"] = (mix(0.7, [(bell(1568, 0.5, 7), 0, 0.7), (bell(1568, 0.5, 7), 0.12, 0.7)]), -2.0)
    spill = mix(1.0, [(bell(S.rng.uniform(2600, 4200), 0.1, 40, ((1, 1), (2.3, .4))), 0.4 + k * 0.03, 0.35) for k in range(16)])
    o["feel/jackpot"] = (mix(1.6, [(bell(784, 0.9, 3), 0, 0.7), (bell(988, 0.9, 3), 0.12, 0.7), (bell(1175, 1.0, 3), 0.24, 0.8), (spill, 0, 1.0)]), -1.0)
    o["feel/overheat"] = (mix(1.2, [(sweep(900, 2200, 0.5) * env(0.5, 0.05, 0.5), 0, 0.5), (lp(noise(0.6), 0.6) * env(0.6, 0.002, 5), 0.55, 1.0), (thud(80, 0.4, 8), 0.55, 0.8)]), -1.0)
    o["feel/tide_turned"] = (mix(2.0, [(bell(392, 2.0, 2.0), 0, 1.0)]), -2.0)
    o["feel/drawback_paid"] = (mix(0.3, [(sweep(300, 140, 0.2) * env(0.2, 0.002, 14), 0, 1.0)]), -4.0)
    o["feel/drawback_free"] = (mix(0.2, [(bell(2637, 0.15, 30, ((1, 1),)), 0, 1.0)]), -6.0)
    o["feel/card_reject"] = (mix(0.3, [(thud(160, 0.2, 25), 0, 1.0)]), -4.0)
    o["feel/kill_fodder"] = (mix(0.3, [(sweep(500, 200, 0.12) * env(0.12, 0.001, 30), 0, 0.8), (lp(noise(0.1), 0.4) * env(0.1, 0.001, 40), 0, 0.6)]), -3.0)
    o["feel/kill_elite"] = (mix(1.6, [(sweep(260, 60, 0.8) * env(0.8, 0.01, 3), 0, 0.7), (bell(330, 1.5, 2.5), 0.3, 0.7)]), -1.0)
    breath = lp(noise(1.0), 0.06) * np.sin(np.linspace(0, np.pi, int(S.SR * 1.0)))
    o["feel/citizen_saved"] = (mix(1.6, [(breath, 0, 0.8), (thud(90, 0.3, 16), 1.1, 0.4)]), -3.0)
    chord = [(bell(n, 2.6, 1.6), 0, 0.6) for n in (196.0, 246.9, 293.7, 392.0)]
    o["feel/room_clear_chord"] = (mix(2.8, chord), -1.0)
    beat = thud(60, 0.15, 30)
    o["feel/heartbeat"] = (mix(0.8, [(beat, 0, 1.0), (beat, 0.22, 0.7)]), -3.0)
    return o


if __name__ == "__main__":
    files = {}
    files.update(telegraphs())
    files.update(hud())
    for p, t in files.items():
        write(p, t)
    sc = scenes()
    for p, t in sc.items():
        write(p, t)
    for sub in ("bosses", "enemies", "feel"):
        (S.ROOT / "assets/sfx" / sub).mkdir(parents=True, exist_ok=True)
    sounds = sfx()
    for name, (buf, peak) in sounds.items():
        S.save(name, buf, peak)
    print(f"{len(files)} SVGs, {len(sc)} scenes and {len(sounds)} SFX written")
