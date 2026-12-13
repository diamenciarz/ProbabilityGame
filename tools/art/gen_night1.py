"""Night 1 assets: Old Gloam's telegraphs, HUD phase icons and VFX, Brinebloat and Toll-Taker effects,
the telegraph checklist extras, game-feel effects and every new SFX.

Run: python3 tools/art/gen_night1.py   (needs numpy)
See docs/campaign/first-night.md sections 1, 3.4 and 3.5, and docs/art/asset-manifest.md.
"""
from __future__ import annotations

import math

import numpy as np

import gen_sfx as S
from gen_gloam_heart import CLAPPER_PIVOT, ICON_PIVOT
from gen_sprites import HEART_RIM_DEG, heart_hinge_canvas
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


# ------------------------------------------------------------------ Night 1 wiring (intent ids, phases, the art table)

def motif(kind: str, cx: float, cy: float) -> str:
    """A small Bone-on-Ink mark low in the hex naming the attack; it never replaces the anchor pattern."""
    y = cy + 78
    st = lambda d, w=6: (f'<path d="{d}" fill="none" stroke="{INK}" stroke-width="{w + 6}" stroke-linecap="round" stroke-linejoin="round"/>'
                         f'<path d="{d}" fill="none" stroke="{BONE}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round"/>')
    if kind == "bubbles":
        return "".join(f'<circle cx="{cx + dx:.1f}" cy="{y + dy:.1f}" r="{r}" fill="{BONE}" stroke="{INK}" stroke-width="5"/>'
                       for dx, dy, r in ((-18, 4, 10), (6, -6, 13), (24, 8, 7)))
    if kind == "coin":
        return (f'<circle cx="{cx}" cy="{y}" r="17" fill="{BONE}" stroke="{INK}" stroke-width="5"/>'
                f'<rect x="{cx - 3}" y="{y - 10}" width="6" height="20" fill="{INK}"/>')
    if kind == "clapper":
        return st(f"M {cx} {y - 22} L {cx} {y + 4}") + f'<circle cx="{cx}" cy="{y + 10}" r="10" fill="{BONE}" stroke="{INK}" stroke-width="5"/>'
    if kind == "snap":
        return f'<polygon points="{jagged_ring(cx, y, 15, 7, 6)}" fill="{BONE}" stroke="{INK}" stroke-width="5" stroke-linejoin="round"/>'
    if kind == "bell":
        return bell_icon(cx, y, False, False, BONE)
    if kind == "peal":
        return bell_icon(cx, y, False, True, BONE)
    if kind == "undertoll":
        return st(f"M {cx - 26} {y - 6} q 13 -10 26 0 t 26 0 M {cx - 26} {y + 8} q 13 -10 26 0 t 26 0", 5)
    raise ValueError(kind)


INTENT_HEX = {  # intent id: (anchor, motif)
    "brinebloat_bite": ("aimed", "bubbles"),
    "toll_taker_line": ("aimed", "coin"),
    "gloam_clapper_swing": ("aimed", "clapper"),
    "gloam_clapper_snap": ("aimed", "snap"),
    "gloam_toll_ring": ("marked", "bell"),
    "gloam_toll_ring_peal": ("marked", "peal"),
    "gloam_undertoll": ("marked", "undertoll"),
}


def intent_hexes() -> dict[str, str]:
    out = {}
    for iid, (anchor, kind) in INTENT_HEX.items():
        out[f"{TEL}/night1/{iid}_hex_outline.svg"] = doc(256, 296, tel_outline(anchor, 128, 148) + motif(kind, 128, 148))
    return out


def wiring_scenes() -> dict[str, str]:
    out = {}
    s = Scene()  # Brinebloat's adjacent bite: a short gas puff along +x
    burst(s, "Gas", "puff", 10, 0.5, (160, 260), [(0, "#C9D27A", 0.9), (1, FERMENT, 0)], scale=(0.7, 1.2), direction=(1, 0), spread=35, damping=(200, 300))
    burst(s, "Spit", "droplet", 8, 0.4, (280, 380), [(0, BONE, 1), (1, BRINE_GREEN, 0)], scale=(0.4, 0.7), direction=(1, -0.2), spread=20, gravity=(0, 600), align=True)
    out["assets/vfx/enemies/brinebloat_bite.tscn"] = s.text("BrinebloatBite")
    s = Scene()  # a Brinebloat add surfaces from the canal: gas bubbles break the water
    burst(s, "Bubbles", "dot_soft", 18, 0.9, (60, 140), [(0, "#C9D27A", 0.9), (1, FERMENT, 0)], scale=(0.3, 0.6), gravity=(0, -200), radius=40)
    burst(s, "Ripple", "droplet", 12, 0.6, (140, 220), [(0, BONE, 1), (1, CANAL, 0)], scale=(0.4, 0.7), direction=(0, -1), spread=80, gravity=(0, 600), align=True)
    out["assets/vfx/enemies/brinebloat_surface.tscn"] = s.text("BrinebloatSurface")
    s = Scene()  # a Toll-Taker climbs out: black water and a scatter of coins
    burst(s, "BlackWater", "droplet", 20, 0.8, (180, 300), [(0, "#0E1420", 1), (1, CANAL, 0)], scale=(0.5, 0.9), direction=(0, -1), spread=60, gravity=(0, 700), align=True)
    burst(s, "Glint", "star4", 8, 0.6, (80, 160), [(0, WHITE, 1), (1, BRASS, 0)], scale=(0.4, 0.7), damping=(120, 200))
    out["assets/vfx/enemies/toll_taker_surface.tscn"] = s.text("TollTakerSurface")
    s = Scene()  # Old Gloam rises (fight start, phase Muffled): a dome of canal water and a low bronze ring

    def ring(s: Scene, anim: str, colour: str, length: float, s0: float, s1: float, tex: str = "ring") -> None:
        s.node("Ring", "Sprite2D", texture=s.tex(tex), scale=f"Vector2({s0:g}, {s0:g})", modulate=f"Color({col(colour)})")
        s.anim(anim, length, [("Ring:scale", [0, length], [f"Vector2({s0:g}, {s0:g})", f"Vector2({s1:g}, {s1:g})"]),
                              ("Ring:modulate", [0, length], [f"Color({col(colour)})", f"Color({col(colour, 0)})"])])
    ring(s, "rise", BRONZE, 1.0, 0.4, 3.6)
    burst(s, "Dome", "droplet", 46, 1.2, (300, 520), [(0, BONE, 1), (1, CANAL, 0)], scale=(0.7, 1.3), direction=(0, -1), spread=50, gravity=(0, 800), radius=120, align=True)
    burst(s, "Mist", "puff", 16, 1.6, (40, 90), [(0, "#9FB3B0", 0.6), (1, CANAL, 0)], scale=(1.6, 2.6), radius=160, gravity=(0, -30))
    out["assets/vfx/bosses/old_gloam_rise.tscn"] = s.text("OldGloamRise")
    s = Scene()  # Undertoll resolves: the canal heaves up through the flower, dark and heavy
    ring(s, "undertoll", "#3B3A3F", 0.7, 0.4, 3.2, "hex_glow")
    burst(s, "Heave", "droplet", 40, 1.0, (260, 440), [(0, "#CFD6D0", 1), (0.4, CANAL, 1), (1, "#0E1420", 0)], scale=(0.7, 1.2), direction=(0, -1), spread=40, gravity=(0, 900), radius=190, align=True)
    burst(s, "Murk", "puff", 14, 1.2, (60, 120), [(0, "#1E2A30", 0.9), (1, "#0E1420", 0)], scale=(1.6, 2.6), radius=170)
    out["assets/vfx/bosses/old_gloam_undertoll.tscn"] = s.text("OldGloamUndertoll")
    s = Scene()  # Toll Ring at full peal (Last Peal): two bright rings and more notes
    ring(s, "peal", LAMP, 0.6, 0.3, 3.0)
    burst(s, "Notes", "star4", 22, 0.8, (260, 380), [(0, WHITE, 1), (0.5, LAMP, 1), (1, MARKED, 0)], scale=(0.6, 1.0), damping=(180, 260), angular=(-200, 200))
    burst(s, "Spray", "droplet", 18, 0.7, (240, 360), [(0, BONE, 1), (1, CANAL, 0)], scale=(0.5, 0.9), gravity=(0, 700), align=True, radius=200)
    out["assets/vfx/bosses/old_gloam_toll_ring_peal.tscn"] = s.text("OldGloamTollRingPeal")
    return out


def wiring_sfx() -> dict[str, tuple[np.ndarray, float]]:
    t_, env, noise, lp, bell, sweep, thud, mix = S.t_, S.env, S.noise, S.lowpass, S.bell, S.sweep, S.thud, S.mixdown
    gloam_parts = ((0.5, .6), (1, 1), (1.19, .5), (1.5, .3), (2.0, .4), (2.74, .2))
    o = {}
    groan = sweep(70, 55, 1.2) * (0.7 + 0.3 * np.sin(2 * np.pi * 11 * t_(1.2))) * env(1.2, 0.25, 1.5)
    o["bosses/old_gloam_creak"] = (mix(1.4, [(groan, 0, 1.0), (lp(noise(1.2), 0.05) * env(1.2, 0.3, 2), 0, 0.5)]), -3.0)
    rise = lp(noise(2.0), 0.12) * np.sin(np.linspace(0, np.pi, int(S.SR * 2.0)))
    o["bosses/old_gloam_rise"] = (mix(3.2, [(rise, 0, 1.0), (bell(98, 2.4, 1.2, gloam_parts), 0.9, 0.9), (thud(48, 1.0, 3), 0.9, 0.7)]), -1.0)
    o["bosses/old_gloam_toll_ring_peal"] = (mix(2.2, [(bell(123, 2.0, 1.6, gloam_parts), 0, 1.0), (bell(185, 1.8, 2.0, gloam_parts), 0.04, 0.6), (bell(247, 1.5, 2.6), 0.08, 0.5)]), -1.0)
    o["enemies/brinebloat_surface"] = (mix(0.8, [(sweep(200, 520, 0.4) * env(0.4, 0.02, 6), 0, 0.6), (lp(noise(0.6), 0.3) * env(0.6, 0.05, 5), 0.1, 0.7)]), -4.0)
    return o


# Night 1 art table: every intent id and phase id in data/enemies/*.tres to its files.
# Paths are relative to AssetLookup's folders (telegraphs, vfx, sfx, hud) unless they start with res://.
ART_TABLE = {
    "intents": {
        "brinebloat_bite": {"hex_outline": "night1/brinebloat_bite_hex_outline", "hex_fill": "aimed_hex_fill",
                            "resolve_vfx": "enemies/brinebloat_bite", "resolve_sfx": "enemies/brinebloat_spit", "aim": "line"},
        "toll_taker_line": {"hex_outline": "night1/toll_taker_line_hex_outline", "hex_fill": "aimed_hex_fill", "declare_sfx": "enemies/toll_taker_coins",
                            "resolve_vfx": "enemies/toll_taker_strike", "resolve_sfx": "enemies/toll_taker_strike", "aim": "line"},
        "gloam_clapper_swing": {"hex_outline": "night1/gloam_clapper_swing_hex_outline", "hex_fill": "aimed_hex_fill", "declare_sfx": "bosses/old_gloam_creak",
                                "resolve_vfx": "bosses/old_gloam_clapper", "resolve_sfx": "bosses/old_gloam_clapper_swing", "aim": "line"},
        "gloam_toll_ring": {"hex_outline": "night1/gloam_toll_ring_hex_outline", "hex_fill": "marked_hex_fill", "centre": "old_gloam/toll_ring_safe_centre",
                            "declare_sfx": "bosses/old_gloam_creak", "resolve_vfx": "bosses/old_gloam_toll_ring", "resolve_sfx": "bosses/old_gloam_toll_ring", "aim": "centre"},
        "gloam_undertoll": {"hex_outline": "night1/gloam_undertoll_hex_outline", "hex_fill": "marked_hex_fill", "badge_ring": "warning_ring_slow_outer",
                            "declare_sfx": "bosses/old_gloam_undertoll", "resolve_vfx": "bosses/old_gloam_undertoll", "resolve_sfx": "dread_impact", "aim": "centre"},
        "gloam_toll_ring_peal": {"hex_outline": "night1/gloam_toll_ring_peal_hex_outline", "hex_fill": "marked_hex_fill", "centre": "old_gloam/toll_ring_safe_centre",
                                 "declare_sfx": "bosses/old_gloam_creak", "resolve_vfx": "bosses/old_gloam_toll_ring_peal", "resolve_sfx": "bosses/old_gloam_toll_ring_peal", "aim": "centre"},
        "gloam_clapper_snap": {"hex_outline": "night1/gloam_clapper_snap_hex_outline", "hex_fill": "aimed_hex_fill", "badge_ring": "warning_ring_snap",
                               "declare_sfx": "bosses/old_gloam_clapper_snap", "resolve_vfx": "bosses/old_gloam_clapper", "resolve_sfx": "bosses/old_gloam_clapper_snap", "aim": "line"},
    },
    "phases": {
        "muffled": {"frames": "res://assets/sprites/enemies/old_gloam/old_gloam_frames.tres", "icon": "boss_phase_icon_1",
                    "enter_vfx": "bosses/old_gloam_rise", "enter_sfx": "bosses/old_gloam_rise", "music": "boss",
                    "clapper_hinge": heart_hinge_canvas(1)},
        "cracked": {"frames": "res://assets/sprites/enemies/old_gloam/old_gloam_phase2_frames.tres", "icon": "boss_phase_icon_2",
                    "enter_vfx": "bosses/old_gloam_phase2", "enter_sfx": "bosses/old_gloam_phase2", "sting": "res://assets/music/night1/sting_cracked.ogg", "music": "boss",
                    "clapper_hinge": heart_hinge_canvas(2)},
        "last_peal": {"frames": "res://assets/sprites/enemies/old_gloam/old_gloam_phase3_frames.tres", "icon": "boss_phase_icon_3",
                      "enter_vfx": "bosses/old_gloam_phase3", "enter_sfx": "bosses/old_gloam_phase3", "sting": "res://assets/music/night1/sting_last_peal.ogg", "music": "peal",
                      "clapper_hinge": heart_hinge_canvas(3)},
    },
    "enemies": {
        "brinebloat": {"surface_vfx": "enemies/brinebloat_surface", "surface_sfx": "enemies/brinebloat_surface",
                       "burst_vfx": "enemies/brinebloat_burst", "burst_sfx": "enemies/brinebloat_burst", "swell_vfx": "enemies/brinebloat_swell", "swell_sfx": "enemies/brinebloat_swell"},
        "toll_taker": {"surface_vfx": "enemies/toll_taker_surface", "surface_sfx": "enemies/toll_taker_coins"},
        "old_gloam": {"surface_vfx": "bosses/old_gloam_rise", "surface_sfx": "bosses/old_gloam_rise", "death_vfx": "bosses/old_gloam_death",
                      "death_sfx": "bosses/old_gloam_death", "death_sting": "res://assets/music/night1/sting_defeated.ogg", "footprint": "old_gloam/boss_footprint",
                      # the Gloam Bell's bell heart (art guide 16.2, gen_gloam_heart.py); clapper_hinge is per phase
                      "clapper": "res://assets/sprites/enemies/old_gloam/clapper.png",
                      "clapper_strike_l": "res://assets/sprites/enemies/old_gloam/clapper_strike_l.tres",
                      "clapper_strike_r": "res://assets/sprites/enemies/old_gloam/clapper_strike_r.tres",
                      "clapper_pivot": CLAPPER_PIVOT, "clapper_rim_degrees": HEART_RIM_DEG,
                      "clapper_strike_sfx": "bosses/old_gloam_clapper_strike", "clapper_strike_sfx_l": "bosses/old_gloam_clapper_strike_l",
                      "clapper_strike_sfx_r": "bosses/old_gloam_clapper_strike_r", "clapper_fallback_sfx": "bosses/old_gloam_clapper_snap",
                      "gloam_icon": "gloam_clapper_icon", "gloam_icon_clapper": "gloam_clapper_icon_clapper", "gloam_icon_pivot": ICON_PIVOT},
    },
    "music": {
        "ambience": "res://assets/music/night1/ambience.ogg", "night": "res://assets/music/night1/night.ogg",
        "boss": "res://assets/music/night1/boss.ogg", "peal": "res://assets/music/night1/peal.ogg",
    },
}


def art_table_tres() -> str:
    def val(v) -> str:
        if isinstance(v, tuple):
            return f"Vector2({v[0]:g}, {v[1]:g})"
        if isinstance(v, float):
            return f"{v:g}.0" if v == int(v) else f"{v:g}"
        return f'"{v}"'

    def d(entries: dict) -> str:
        return "{\n" + ",\n".join(f'"{k}": {val(v)}' for k, v in entries.items()) + "\n}"
    parts = ['[gd_resource type="Resource" script_class="NightArt" format=3]', "",
             '[ext_resource type="Script" path="res://ui/fight/night_art.gd" id="1_art"]', "", "[resource]", 'script = ExtResource("1_art")', "night = 1"]
    for key in ("intents", "phases", "enemies"):
        body = ",\n".join(f'&"{k}": {d(v)}' for k, v in ART_TABLE[key].items())
        parts.append(f"{key} = Dictionary[StringName, Dictionary]({{\n{body}\n}})")
    parts.append("music = Dictionary[String, String](" + d(ART_TABLE["music"]) + ")")
    return "\n".join(parts) + "\n"


# ------------------------------------------------------------------ push and skid paths (assets/ui/telegraphs/paths/)

SIGNAL_TEAL, HOSTILE_RED = "#42B6CB", "#E5484D"
# variant: (colour, dash pattern, round caps). Enemy pushes use the enemy telegraph colour (Aimed orange) and long
# dashes; a player's card preview uses Signal teal and dots; a path that hits a hero (friendly fire) uses the
# friendly-fire Hostile red with dash-and-tick, so the three read apart in greyscale too.
PATH_VARIANTS = {"enemy": (AIMED, "30 16", False), "player": (SIGNAL_TEAL, "0.1 20", True), "ally_hit": (HOSTILE_RED, "22 10 4 10", False)}


def path_files() -> dict[str, str]:
    out = {}
    P = f"{TEL}/paths"
    for v, (colour, dash, round_cap) in PATH_VARIANTS.items():
        cap = "round" if round_cap else "butt"
        # one hex step: 256 px at 2x from hex centre to hex centre, pivot at (0, 32), pointing +x
        line = (f'<line x1="8" y1="32" x2="248" y2="32" stroke="{INK}" stroke-width="16" stroke-linecap="round"/>'
                f'<line x1="12" y1="32" x2="244" y2="32" stroke="{colour}" stroke-width="9" stroke-dasharray="{dash}" stroke-linecap="{cap}"/>')
        if v == "ally_hit":  # small cross ticks every half step
            line += "".join(f'<path d="M {x - 8} 22 L {x + 8} 42 M {x + 8} 22 L {x - 8} 42" stroke="{colour}" stroke-width="5" stroke-linecap="round"/>' for x in (64, 192))
        out[f"{P}/path_step_{v}.svg"] = doc(256, 64, line)
        # arrowhead for the final hex, centred, pointing +x
        if v == "player":
            head = (f'<path d="M 30 18 L 72 48 L 30 78" fill="none" stroke="{INK}" stroke-width="22" stroke-linecap="round" stroke-linejoin="round"/>'
                    f'<path d="M 30 18 L 72 48 L 30 78" fill="none" stroke="{colour}" stroke-width="11" stroke-linecap="round" stroke-linejoin="round"/>')
        else:
            head = f'<path d="M 22 14 L 80 48 L 22 82 L 36 48 Z" fill="{colour}" stroke="{INK}" stroke-width="7" stroke-linejoin="round"/>'
            if v == "ally_hit":
                head += f'<path d="M 34 34 L 58 48 L 34 62" fill="none" stroke="{INK}" stroke-width="5" stroke-linejoin="round"/>'
        out[f"{P}/path_arrow_{v}.svg"] = doc(96, 96, head)
        # bump: jagged starburst where the path stops against a unit, wall or object; a badge slot for "+N" (a Label)
        star = jagged_ring(64, 64, 44, 9, 14)
        bump = (f'<polygon points="{star}" fill="{colour}" stroke="{INK}" stroke-width="7" stroke-linejoin="round"/>'
                f'<polygon points="{jagged_ring(64, 64, 22, 9, 6)}" fill="{BONE}" opacity="0.85"/>'
                f'<circle cx="104" cy="22" r="20" fill="{INK}"/><circle cx="104" cy="22" r="16" fill="#1A1620" stroke="{BONE}" stroke-width="3"/>')
        out[f"{P}/bump_{v}.svg"] = doc(128, 128, bump)
    # canal splash: the path ends in the canal. A ring with ripples over canal blue; drowned adds a skull.
    def splash(drowned: bool) -> str:
        b = (f'<circle cx="80" cy="80" r="62" fill="#1E5560" opacity="0.9"/>'
             f'<circle cx="80" cy="80" r="56" fill="none" stroke="{INK}" stroke-width="15"/>'
             f'<circle cx="80" cy="80" r="56" fill="none" stroke="{BONE}" stroke-width="8"/>'
             f'<path d="M 44 70 q 9 -8 18 0 t 18 0 t 18 0 t 18 0 M 44 92 q 9 -8 18 0 t 18 0 t 18 0 t 18 0" fill="none" stroke="{BONE}" stroke-width="5" stroke-linecap="round"/>')
        if drowned:
            b += (f'<circle cx="80" cy="80" r="26" fill="{INK}"/><circle cx="80" cy="76" r="15" fill="{BONE}"/>'
                  f'<rect x="72" y="86" width="16" height="10" rx="2" fill="{BONE}"/>'
                  f'<circle cx="74" cy="76" r="4.5" fill="{INK}"/><circle cx="86" cy="76" r="4.5" fill="{INK}"/>')
        return doc(160, 160, b)
    out[f"{P}/canal_splash.svg"] = splash(False)
    out[f"{P}/canal_drowned.svg"] = splash(True)
    return out


PATH_THEME = "assets/ui/theme/path_overlay_theme.tres"
PATH_THEME_TYPE = "PathOverlay"
CANAL_WATER = "#1E5560"


def _godot_colour(hex_: str) -> str:
    r, g, b = (int(hex_[i:i + 2], 16) / 255 for i in (1, 3, 5))
    return f"Color({r:.6g}, {g:.6g}, {b:.6g}, 1)"


def path_theme() -> str:
    """A Godot Theme holding the path overlay colours and textures, so overlay code reads them by name:
    theme.get_color(&"enemy", &"PathOverlay"), theme.get_icon(&"step_enemy", &"PathOverlay")."""
    colours = {v: c for v, (c, _, _) in PATH_VARIANTS.items()}
    colours.update({"outline": INK, "splash_ring": BONE, "splash_water": CANAL_WATER})
    icons = {}
    for v in PATH_VARIANTS:
        for part, name in (("path_step_", "step_"), ("path_arrow_", "arrow_"), ("bump_", "bump_")):
            icons[name + v] = f"res://{TEL}/paths/{part}{v}.svg"
    icons["canal_splash"] = f"res://{TEL}/paths/canal_splash.svg"
    icons["canal_drowned"] = f"res://{TEL}/paths/canal_drowned.svg"
    ext = "".join(f'[ext_resource type="Texture2D" path="{path}" id="{i + 1}"]\n' for i, path in enumerate(icons.values()))
    lines = [f'{PATH_THEME_TYPE}/colors/{k} = {_godot_colour(c)}' for k, c in sorted(colours.items())]
    lines += [f'{PATH_THEME_TYPE}/icons/{k} = ExtResource("{i + 1}")' for i, k in enumerate(icons)]
    return (f'[gd_resource type="Theme" load_steps={len(icons) + 1} format=3]\n\n{ext}\n[resource]\n'
            + "\n".join(lines) + "\n")


if __name__ == "__main__":
    files = {}
    files.update(telegraphs())
    files.update(hud())
    files.update(intent_hexes())
    files.update(path_files())
    files[PATH_THEME] = path_theme()
    for p, t in files.items():
        write(p, t)
    sc = scenes()
    sc.update(wiring_scenes())
    for p, t in sc.items():
        write(p, t)
    for sub in ("bosses", "enemies", "feel"):
        (S.ROOT / "assets/sfx" / sub).mkdir(parents=True, exist_ok=True)
    sounds = sfx()
    sounds.update(wiring_sfx())
    for name, (buf, peak) in sounds.items():
        S.save(name, buf, peak)
    (S.ROOT / "data/art").mkdir(parents=True, exist_ok=True)
    (S.ROOT / "data/art/night1_art.tres").write_text(art_table_tres())
    print(f"{len(files)} SVGs, {len(sc)} scenes and {len(sounds)} SFX written")
