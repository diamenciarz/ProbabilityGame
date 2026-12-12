"""Dread intents, monster guards (Riposte, Barnacle) and card drawback markers.

Run: python3 tools/art/gen_signals.py   (needs numpy)
Writes:
- assets/ui/telegraphs/dread/*  Dread overlays, drawn ON TOP of the normal aimed or marked hex so the
  anchor colour still shows, plus the skull badge and a looping pulse scene.
- assets/ui/icons/{guard_riposte,guard_barnacle,guard_reflect,status_staggered,status_braced}.svg
- assets/vfx/guards/*, assets/vfx/dread/*  one-shot CPUParticles2D scenes and ground auras.
- assets/ui/hud/drawback_*.svg  card badge, keyword icons and aiming tints.
- assets/sfx/dread_warn.wav, dread_impact.wav, sfx/dread/*, sfx/guards/*.
Dread never relies on hue: it is a heavier triple band with inward teeth, a cross-hatch and a skull.
"""
from __future__ import annotations

import math

import numpy as np

import gen_sfx as S
from gen_board import AIMED, HOSTILE, MARKED, R, SHAPES, axial, doc, hex_pts, rune, shape_canvas
from gen_vfx import LAMP, WHITE, Scene, burst, col
from svgkit import BONE, INK, write

TEL = "assets/ui/telegraphs/dread"
ICONS = "assets/ui/icons"
HUD = "assets/ui/hud"
STEEL, SHELL, SHELL_DARK = "#C9D2DA", "#C9B9A0", "#6E5E48"


# ------------------------------------------------------------------ Dread

def dread_outline(cx: float, cy: float) -> str:
    """Outer and inner heavy bands around the anchor's own outline (which sits at R - 6), with inward teeth."""
    out = []
    for r, w_ink, w_bone in ((R - 1, 12, 6), (R - 28, 14, 7)):
        out.append(f'<polygon points="{hex_pts(cx, cy, r)}" fill="none" stroke="{INK}" stroke-width="{w_ink}" stroke-linejoin="round"/>')
        out.append(f'<polygon points="{hex_pts(cx, cy, r)}" fill="none" stroke="{BONE}" stroke-width="{w_bone}" stroke-linejoin="round"/>')
    # teeth: small inward triangles along the inner band, 3 per edge
    pts = [(cx + (R - 28) * math.cos(math.radians(60 * i - 90)), cy + (R - 28) * math.sin(math.radians(60 * i - 90))) for i in range(6)]
    for i in range(6):
        (ax, ay), (bx, by) = pts[i], pts[(i + 1) % 6]
        for t in (0.25, 0.5, 0.75):
            mx, my = ax + (bx - ax) * t, ay + (by - ay) * t
            vx, vy = cx - mx, cy - my
            n = math.hypot(vx, vy)
            vx, vy = vx / n, vy / n
            px, py = -vy, vx
            tri = (f"{mx + px * 11:.1f},{my + py * 11:.1f} {mx - px * 11:.1f},{my - py * 11:.1f} {mx + vx * 20:.1f},{my + vy * 20:.1f}")
            out.append(f'<polygon points="{tri}" fill="{BONE}" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>')
    return "".join(out)


def dread_fill(cx: float, cy: float, cid: str) -> tuple[str, str]:
    clip = f'<clipPath id="{cid}"><polygon points="{hex_pts(cx, cy, R - 10)}"/></clipPath>'
    lines = []
    for k in range(-300, 300, 30):
        lines.append(f'<line x1="{cx + k - 160:.1f}" y1="{cy + 170:.1f}" x2="{cx + k + 160:.1f}" y2="{cy - 170:.1f}" stroke="{INK}" stroke-width="9" opacity="0.55"/>')
        lines.append(f'<line x1="{cx + k - 160:.1f}" y1="{cy - 170:.1f}" x2="{cx + k + 160:.1f}" y2="{cy + 170:.1f}" stroke="{INK}" stroke-width="9" opacity="0.55"/>')
    return f'<g clip-path="url(#{cid})"><polygon points="{hex_pts(cx, cy, R - 10)}" fill="{INK}" fill-opacity="0.25"/>{"".join(lines)}</g>', clip


def skull(cx: float, cy: float, s: float, fill: str, stroke: str, sw: float) -> str:
    d = (f"M {cx - 20 * s:.1f} {cy + 4 * s:.1f} C {cx - 24 * s:.1f} {cy - 24 * s:.1f} {cx + 24 * s:.1f} {cy - 24 * s:.1f} {cx + 20 * s:.1f} {cy + 4 * s:.1f} "
         f"L {cx + 14 * s:.1f} {cy + 10 * s:.1f} L {cx + 12 * s:.1f} {cy + 20 * s:.1f} L {cx - 12 * s:.1f} {cy + 20 * s:.1f} L {cx - 14 * s:.1f} {cy + 10 * s:.1f} Z")
    eyes = (f'<circle cx="{cx - 8 * s:.1f}" cy="{cy - 2 * s:.1f}" r="{6 * s:.1f}" fill="{stroke}"/>'
            f'<circle cx="{cx + 8 * s:.1f}" cy="{cy - 2 * s:.1f}" r="{6 * s:.1f}" fill="{stroke}"/>'
            f'<path d="M {cx:.1f} {cy + 4 * s:.1f} l {-3 * s:.1f} {6 * s:.1f} l {6 * s:.1f} 0 Z" fill="{stroke}"/>'
            f'<path d="M {cx - 6 * s:.1f} {cy + 14 * s:.1f} l 0 {6 * s:.1f} M {cx:.1f} {cy + 14 * s:.1f} l 0 {6 * s:.1f} M {cx + 6 * s:.1f} {cy + 14 * s:.1f} l 0 {6 * s:.1f}" stroke="{stroke}" stroke-width="{2 * s:.1f}"/>')
    return f'<path d="{d}" fill="{fill}" stroke="{stroke}" stroke-width="{sw}" stroke-linejoin="round"/>' + eyes


def dread_files() -> dict[str, str]:
    out = {}
    out[f"{TEL}/dread_hex_outline.svg"] = doc(256, 296, dread_outline(128, 148))
    body, clip = dread_fill(128, 148, "c")
    out[f"{TEL}/dread_hex_fill.svg"] = doc(256, 296, body, clip)
    # skull order badge: toothed rim, a faint skull behind the order number (drawn as a Label)
    teeth = " ".join(f"{32 + (30 if i % 2 == 0 else 25) * math.cos(math.radians(i * 15)):.1f},{32 + (30 if i % 2 == 0 else 25) * math.sin(math.radians(i * 15)):.1f}" for i in range(24))
    out[f"{TEL}/dread_badge.svg"] = doc(64, 64, f'<polygon points="{teeth}" fill="{BONE}" stroke="{INK}" stroke-width="3"/>'
                                         f'<circle cx="32" cy="32" r="21" fill="#1A1620" stroke="{INK}" stroke-width="3"/>'
                                         + skull(32, 30, 0.82, "#3B3540", "#1A1620", 0))
    # the Dread 7-hex flower (Undertow, Abbess flower, Leviathan Surge), composed with the marked anchor underneath
    cells = SHAPES["flower7"]
    ox, oy, w, h = shape_canvas(cells)
    o, fl, clips = [], [], []
    for i, (q, r) in enumerate(cells):
        cx, cy = axial(q, r, ox, oy)
        o.append(f'<polygon points="{hex_pts(cx, cy, R - 6)}" fill="none" stroke="{INK}" stroke-width="12"/>'
                 f'<polygon points="{hex_pts(cx, cy, R - 6)}" fill="none" stroke="{MARKED}" stroke-width="7"/>' + rune(cx, cy, 0.5) + dread_outline(cx, cy))
        b, c = dread_fill(cx, cy, f"c{i}")
        fl.append(f'<polygon points="{hex_pts(cx, cy, R - 10)}" fill="{MARKED}" fill-opacity="0.35"/>' + b)
        clips.append(c)
    out[f"{TEL}/dread_marked_flower7_outline.svg"] = doc(w, h, "".join(o))
    out[f"{TEL}/dread_marked_flower7_fill.svg"] = doc(w, h, "".join(fl), "".join(clips))
    # Dread version of the countdown ring: thicker, toothed
    out[f"{TEL}/dread_warning_ring_fill.svg"] = doc(64, 64, f'<circle cx="32" cy="32" r="24" fill="none" stroke="{BONE}" stroke-width="11"/>')
    out[f"{TEL}/dread_warning_ring_under.svg"] = doc(64, 64, f'<polygon points="{teeth}" fill="{INK}"/><circle cx="32" cy="32" r="24" fill="none" stroke="#3B3A3F" stroke-width="11"/>')
    # status icons for the hero: Staggered (cracked hourglass), Braced (shield with a bar)
    out[f"{ICONS}/status_staggered.svg"] = doc(64, 64, f'<circle cx="32" cy="32" r="30" fill="{INK}"/>'
        f'<path d="M 18 10 L 46 10 L 46 14 Q 46 26 34 32 Q 46 38 46 50 L 46 54 L 18 54 L 18 50 Q 18 38 30 32 Q 18 26 18 14 Z" fill="{BONE}" stroke="{INK}" stroke-width="3"/>'
        f'<path d="M 22 46 Q 32 38 42 46 L 42 50 L 22 50 Z" fill="{LAMP}"/>'
        f'<path d="M 40 8 L 30 24 L 38 30 L 26 48" stroke="{HOSTILE}" stroke-width="4" fill="none" stroke-linejoin="round"/>')
    out[f"{ICONS}/status_braced.svg"] = doc(64, 64, f'<circle cx="32" cy="32" r="30" fill="{INK}"/>'
        f'<path d="M 32 8 L 52 16 L 50 36 Q 46 50 32 58 Q 18 50 14 36 L 12 16 Z" fill="{BONE}" stroke="{INK}" stroke-width="3"/>'
        f'<path d="M 18 30 L 46 30 M 18 38 L 46 38" stroke="{INK}" stroke-width="5"/>')
    return out


def loop_anim(text: str) -> str:
    return text.replace('resource_name = "pulse"\n', 'resource_name = "pulse"\nloop_mode = 1\n')


def dread_scenes() -> dict[str, str]:
    out = {}
    s = Scene()  # looping pulse for the final 1 s: put on each Dread hex while the intent is under 1 s from resolving
    s.ext.append(f'[ext_resource type="Texture2D" path="res://{TEL}/dread_hex_outline.svg" id="tx_dread"]')
    s.node("Outline", "Sprite2D", texture='ExtResource("tx_dread")', scale="Vector2(0.5, 0.5)")
    s.anim("pulse", 0.5, [("Outline:scale", [0, 0.25, 0.5], ["Vector2(0.5, 0.5)", "Vector2(0.53, 0.53)", "Vector2(0.5, 0.5)"]),
                          ("Outline:modulate", [0, 0.25, 0.5], ["Color(1, 1, 1, 1)", f"Color({col(WHITE, 0.45)})", "Color(1, 1, 1, 1)"])])
    out[f"{TEL}/dread_pulse.tscn"] = loop_anim(s.text("DreadPulse"))

    s = Scene()  # Dread impact: a heavy dark shockwave and debris on each hit hex
    s.node("Ring", "Sprite2D", texture=s.tex("ring"), scale="Vector2(0.2, 0.2)", modulate=f"Color({col(BONE)})")
    burst(s, "Smoke", "puff", 14, 0.8, (120, 220), [(0, "#3B3540", 0.95), (1, INK, 0)], scale=(1.2, 2.0), damping=(120, 200), angular=(-60, 60))
    burst(s, "Debris", "spark", 16, 0.5, (300, 460), [(0, WHITE, 1), (0.4, BONE, 1), (1, BONE, 0)], scale=(0.5, 1.0), align=True, damping=(500, 700))
    s.anim("impact", 0.45, [("Ring:scale", [0, 0.45], ["Vector2(0.2, 0.2)", "Vector2(2, 2)"]),
                            ("Ring:modulate", [0, 0.45], [f"Color({col(BONE)})", f"Color({col(BONE, 0)})"])])
    out["assets/vfx/dread/dread_impact.tscn"] = s.text("DreadImpact")

    s = Scene()  # Staggered: small hourglasses... drawn as Bone stars circling the head
    burst(s, "Daze", "star4", 6, 0.9, (0, 0), [(0, BONE, 1), (0.8, BONE, 1), (1, BONE, 0)], scale=(0.5, 0.7), radius=36, angular=(180, 240), shrink=False, gravity=(0, -20))
    burst(s, "Crack", "spark", 8, 0.3, (200, 280), [(0, HOSTILE, 1), (1, HOSTILE, 0)], scale=(0.4, 0.7), align=True, damping=(400, 500))
    out["assets/vfx/dread/staggered.tscn"] = s.text("Staggered")

    s = Scene()  # Braced: a Bone shield flash, chips bouncing off
    s.node("Glow", "Sprite2D", texture=s.tex("hex_glow"), scale="Vector2(0.45, 0.45)", modulate=f"Color({col(BONE, 0)})")
    burst(s, "Chips", "spark", 10, 0.35, (220, 320), [(0, WHITE, 1), (1, BONE, 0)], scale=(0.4, 0.7), align=True, direction=(0, -1), spread=80, damping=(400, 500))
    s.anim("brace", 0.4, [("Glow:modulate", [0, 0.06, 0.4], [f"Color({col(BONE, 0)})", f"Color({col(BONE)})", f"Color({col(BONE, 0)})"])])
    out["assets/vfx/dread/braced.tscn"] = s.text("Braced")
    return out


# ------------------------------------------------------------------ guards

def blades(cx: float, cy: float, s: float, colour: str = STEEL) -> str:
    out = []
    for a in (45, -45):
        b = (f"M {cx:.1f} {cy - 26 * s:.1f} L {cx + 4 * s:.1f} {cy - 20 * s:.1f} L {cx + 4 * s:.1f} {cy + 12 * s:.1f} "
             f"L {cx - 4 * s:.1f} {cy + 12 * s:.1f} L {cx - 4 * s:.1f} {cy - 20 * s:.1f} Z")
        hilt = (f'<path d="M {cx - 10 * s:.1f} {cy + 12 * s:.1f} L {cx + 10 * s:.1f} {cy + 12 * s:.1f}" stroke="#B08D46" stroke-width="{4 * s:.1f}" stroke-linecap="round"/>'
                f'<path d="M {cx:.1f} {cy + 12 * s:.1f} L {cx:.1f} {cy + 22 * s:.1f}" stroke="#5A4630" stroke-width="{4 * s:.1f}" stroke-linecap="round"/>')
        out.append(f'<g transform="rotate({a} {cx:.1f} {cy:.1f})"><path d="{b}" fill="{colour}" stroke="{INK}" stroke-width="{2.5 * s:.1f}" stroke-linejoin="round"/>{hilt}</g>')
    return "".join(out)


def shell(cx: float, cy: float, s: float, number_window: bool = True) -> str:
    fan = (f"M {cx - 26 * s:.1f} {cy + 14 * s:.1f} Q {cx - 30 * s:.1f} {cy - 24 * s:.1f} {cx:.1f} {cy - 26 * s:.1f} "
           f"Q {cx + 30 * s:.1f} {cy - 24 * s:.1f} {cx + 26 * s:.1f} {cy + 14 * s:.1f} L {cx + 10 * s:.1f} {cy + 22 * s:.1f} L {cx - 10 * s:.1f} {cy + 22 * s:.1f} Z")
    ribs = "".join(f'<path d="M {cx:.1f} {cy + 20 * s:.1f} L {cx + 26 * s * math.sin(math.radians(a)):.1f} {cy + 20 * s - 44 * s * math.cos(math.radians(a)):.1f}" '
                   f'stroke="{SHELL_DARK}" stroke-width="{2.5 * s:.1f}"/>' for a in (-50, -25, 0, 25, 50))
    win = f'<circle cx="{cx:.1f}" cy="{cy + 2 * s:.1f}" r="{13 * s:.1f}" fill="#1A1620" stroke="{INK}" stroke-width="{2 * s:.1f}"/>' if number_window else ""
    return f'<path d="{fan}" fill="{SHELL}" stroke="{INK}" stroke-width="{3 * s:.1f}" stroke-linejoin="round"/>{ribs}{win}'


def guard_files() -> dict[str, str]:
    out = {}
    plate = f'<circle cx="32" cy="32" r="30" fill="{INK}"/><circle cx="32" cy="32" r="26" fill="#1A1620" stroke="{STEEL}" stroke-width="3"/>'
    out[f"{ICONS}/guard_riposte.svg"] = doc(64, 64, plate + blades(32, 32, 0.95))
    out[f"{ICONS}/guard_barnacle.svg"] = doc(64, 64, f'<circle cx="32" cy="32" r="30" fill="{INK}"/>' + shell(32, 34, 1.0))
    # while aiming at a guarded monster: a red return arrow next to the reflected damage
    out[f"{ICONS}/guard_reflect.svg"] = doc(64, 64, f'<circle cx="32" cy="32" r="30" fill="{INK}"/>'
        f'<path d="M 46 44 A 16 16 0 1 0 20 40" fill="none" stroke="{HOSTILE}" stroke-width="7" stroke-linecap="round"/>'
        f'<path d="M 10 34 L 22 46 L 28 32 Z" fill="{HOSTILE}"/>')
    # ground auras under the guarded monster (256 x 296, hex centre)
    tips = []
    for i in range(6):
        a = math.radians(60 * i - 90)
        x, y = 128 + (R - 22) * math.cos(a), 148 + (R - 22) * math.sin(a)
        tips.append(f'<g transform="rotate({60 * i} {x:.1f} {y:.1f})">{blades(x, y, 0.7)}</g>')
    out["assets/vfx/guards/riposte_aura.svg"] = doc(256, 296, f'<polygon points="{hex_pts(128, 148, R - 8)}" fill="{STEEL}" fill-opacity="0.12" stroke="{INK}" stroke-width="10"/>'
        f'<polygon points="{hex_pts(128, 148, R - 8)}" fill="none" stroke="{STEEL}" stroke-width="5" stroke-dasharray="40 14"/>' + "".join(tips))
    scallops = []
    for i in range(18):
        a = math.radians(i * 20)
        x, y = 128 + 108 * math.cos(a), 148 + 118 * math.sin(a)
        deg = i * 20 + 90  # small shell fans pointing outward, so the rim never reads as the summon dots
        scallops.append(f'<g transform="translate({x:.1f} {y:.1f}) rotate({deg})">{shell(0, 0, 0.55, False)}</g>')
    out["assets/vfx/guards/barnacle_aura.svg"] = doc(256, 296, f'<polygon points="{hex_pts(128, 148, R - 8)}" fill="{SHELL}" fill-opacity="0.12"/>' + "".join(scallops))
    # shard texture for the shell break
    out["assets/vfx/textures/shell_shard.svg"] = doc(24, 24, f'<path d="M 2 18 L 10 2 L 22 8 L 16 22 Z" fill="{SHELL}" stroke="{SHELL_DARK}" stroke-width="2"/>')
    out["assets/vfx/textures/blade.svg"] = doc(24, 64, f'<path d="M 12 0 L 17 10 L 17 52 L 7 52 L 7 10 Z" fill="#FFFFFF"/><rect x="2" y="52" width="20" height="5" fill="#FFFFFF"/>')
    return out


def guard_scenes() -> dict[str, str]:
    out = {}
    V = "assets/vfx/guards"
    s = Scene()  # Riposte raised: two blades cross over the monster with a glint
    s.ext.append('[ext_resource type="Texture2D" path="res://assets/vfx/textures/blade.svg" id="tx_blade"]')
    for name, a0, a1 in (("BladeA", -1.6, -0.785), ("BladeB", 1.6, 0.785)):
        s.node(name, "Sprite2D", texture='ExtResource("tx_blade")', position="Vector2(0, -120)", rotation=f"{a0:g}", modulate=f"Color({col(STEEL)})")
    burst(s, "Glint", "star4", 4, 0.4, (0, 30), [(0, WHITE, 1), (1, STEEL, 0)], scale=(0.8, 1.3), radius=10, angular=(-90, 90))
    s.nodes[-1] = s.nodes[-1].replace('parent="."]', 'parent="."]\nposition = Vector2(0, -120)')
    s.anim("raise", 0.35, [("BladeA:rotation", [0, 0.25], [f"{-1.6:g}", f"{-0.785:g}"]), ("BladeB:rotation", [0, 0.25], [f"{1.6:g}", f"{0.785:g}"]),
                           ("BladeA:modulate", [0, 0.3, 0.35], [f"Color({col(STEEL)})", f"Color({col(STEEL)})", f"Color({col(STEEL, 0)})"]),
                           ("BladeB:modulate", [0, 0.3, 0.35], [f"Color({col(STEEL)})", f"Color({col(STEEL)})", f"Color({col(STEEL, 0)})"])])
    out[f"{V}/riposte_raise.tscn"] = s.text("RiposteRaise")

    s = Scene()  # Riposte parry: a white counter-flash, an X of streaks and sparks thrown back at the hitter (-x; rotate to face the hitter)
    burst(s, "Flash", "dot_soft", 1, 0.12, (0, 0), [(0, WHITE, 1), (1, STEEL, 0)], scale=(6, 6), shrink=False)
    burst(s, "Cross", "streak", 4, 0.25, (300, 380), [(0, WHITE, 1), (1, STEEL, 0)], scale=(1.2, 1.6), align=True, shrink=False)
    burst(s, "Counter", "spark", 14, 0.35, (380, 520), [(0, WHITE, 1), (0.4, HOSTILE, 1), (1, HOSTILE, 0)], scale=(0.5, 1.0), direction=(-1, 0), spread=25, align=True, damping=(300, 500))
    out[f"{V}/riposte_parry.tscn"] = s.text("RiposteParry")

    s = Scene()  # Barnacle absorb: a dull clack, a few chips and one reflected sting back (-x)
    s.node("Ring", "Sprite2D", texture=s.tex("ring"), scale="Vector2(0.25, 0.25)", modulate=f"Color({col(SHELL)})")
    s.ext.append('[ext_resource type="Texture2D" path="res://assets/vfx/textures/shell_shard.svg" id="tx_shard"]')
    s.anim("absorb", 0.3, [("Ring:scale", [0, 0.3], ["Vector2(0.25, 0.25)", "Vector2(0.7, 0.7)"]),
                           ("Ring:modulate", [0, 0.3], [f"Color({col(SHELL)})", f"Color({col(SHELL, 0)})"])])
    burst(s, "Chips", "dot_soft", 6, 0.35, (120, 200), [(0, SHELL, 1), (1, SHELL_DARK, 0)], scale=(0.3, 0.5), gravity=(0, 500))
    burst(s, "Reflect", "spark", 3, 0.3, (360, 440), [(0, WHITE, 1), (1, HOSTILE, 0)], scale=(0.5, 0.8), direction=(-1, 0), spread=10, align=True)
    out[f"{V}/barnacle_absorb.tscn"] = s.text("BarnacleAbsorb")

    s = Scene()  # Barnacle break: the whole shell bursts into shards, a ring and dust
    s.ext.append('[ext_resource type="Texture2D" path="res://assets/vfx/textures/shell_shard.svg" id="tx_shard"]')
    s.node("Ring", "Sprite2D", texture=s.tex("ring"), scale="Vector2(0.2, 0.2)", modulate=f"Color({col(SHELL)})")
    burst(s, "Shards", "dot_soft", 1, 0.1, (0, 0), [(0, WHITE, 1), (1, WHITE, 0)], scale=(4, 4), shrink=False)
    s.nodes.append("\n".join([
        '[node name="ShellShards" type="CPUParticles2D" parent="."]', "emitting = true", "amount = 18", "lifetime = 0.8", "one_shot = true",
        "explosiveness = 1", 'texture = ExtResource("tx_shard")', "direction = Vector2(0, -1)", "spread = 120", "gravity = Vector2(0, 700)",
        "initial_velocity_min = 220", "initial_velocity_max = 380", "angular_velocity_min = -540", "angular_velocity_max = 540",
        "scale_amount_min = 0.8", "scale_amount_max = 1.4", f"color_ramp = {s.gradient([(0, '#FFFFFF', 1), (0.7, SHELL, 1), (1, SHELL, 0)])}"]) + "\n")
    burst(s, "Dust", "puff", 8, 0.6, (60, 120), [(0, SHELL, 0.6), (1, SHELL_DARK, 0)], scale=(0.8, 1.3), radius=20)
    s.anim("break", 0.4, [("Ring:scale", [0, 0.4], ["Vector2(0.2, 0.2)", "Vector2(1.4, 1.4)"]),
                          ("Ring:modulate", [0, 0.4], [f"Color({col(SHELL)})", f"Color({col(SHELL, 0)})"])])
    out[f"{V}/barnacle_break.tscn"] = s.text("BarnacleBreak")
    return out


# ------------------------------------------------------------------ drawbacks (HUD)

def icon_plate(inner: str, size: int = 48) -> str:
    c = size / 2
    return doc(size, size, f'<circle cx="{c}" cy="{c}" r="{c - 1}" fill="{INK}"/><circle cx="{c}" cy="{c}" r="{c - 4}" fill="#2A1A1E" stroke="{HOSTILE}" stroke-width="2.5"/>' + inner)


def drawback_files() -> dict[str, str]:
    out = {}
    B = BONE
    # generic badge for the card frame corner: a notched red tab with a Bone "cost" mark (a downward bar and dot)
    out[f"{HUD}/drawback_badge.svg"] = doc(40, 40, f'<path d="M 4 4 L 36 4 L 36 28 L 20 38 L 4 28 Z" fill="{HOSTILE}" stroke="{INK}" stroke-width="3" stroke-linejoin="round"/>'
                                           f'<rect x="17" y="9" width="6" height="14" rx="2" fill="{B}"/><circle cx="20" cy="28" r="3.2" fill="{B}"/>')
    icons = {
        "enrage": f'<path d="M 12 34 Q 8 16 18 10 Q 16 20 22 26 Z M 36 34 Q 40 16 30 10 Q 32 20 26 26 Z" fill="{B}"/><path d="M 16 34 Q 24 40 32 34" stroke="{B}" stroke-width="3" fill="none"/>',
        "jam": f'<rect x="8" y="18" width="18" height="12" rx="6" fill="none" stroke="{B}" stroke-width="4"/><rect x="22" y="18" width="18" height="12" rx="6" fill="none" stroke="{B}" stroke-width="4"/>',
        "kick": f'<path d="M 30 12 L 30 36 M 30 24 L 10 24 M 16 16 L 8 24 L 16 32" stroke="{B}" stroke-width="4.5" fill="none" stroke-linecap="round" stroke-linejoin="round"/><circle cx="36" cy="16" r="4" fill="{B}"/>',
        "spoil": f'<rect x="12" y="10" width="22" height="22" rx="4" fill="none" stroke="{B}" stroke-width="4"/><path d="M 18 32 Q 18 40 22 40 Q 26 40 26 32" fill="{B}"/><circle cx="20" cy="18" r="2.5" fill="{B}"/><circle cx="27" cy="24" r="2.5" fill="{B}"/>',
        "recoil": f'<path d="M 34 34 A 12 12 0 1 0 16 30" fill="none" stroke="{B}" stroke-width="4.5" stroke-linecap="round"/><path d="M 9 26 L 18 36 L 22 25 Z" fill="{B}"/>',
        "exhaust": f'<rect x="12" y="12" width="24" height="24" rx="4" fill="none" stroke="{B}" stroke-width="4"/><circle cx="24" cy="24" r="3" fill="{B}"/><path d="M 10 38 L 38 10" stroke="{HOSTILE}" stroke-width="5" stroke-linecap="round"/>',
        "corruption": f'<path d="M 24 10 Q 34 14 32 24 Q 30 32 36 38 Q 26 38 24 30 Q 22 38 12 38 Q 18 32 16 24 Q 14 14 24 10 Z" fill="{B}"/><circle cx="24" cy="20" r="3" fill="#2A1A1E"/>',
    }
    for k, inner in icons.items():
        out[f"{HUD}/drawback_icon_{k}.svg"] = icon_plate(inner)
    h = hex_pts(128, 148, R - 10)
    # hexes where the drawback hurts YOU: red fill, thick dashed rim, inward red chevrons (pattern differs from ally danger)
    chev = []
    for i in range(6):
        a = math.radians(60 * i - 60)
        x, y = 128 + (R - 40) * math.cos(a), 148 + (R - 40) * math.sin(a)
        chev.append(f'<path d="M -14 -10 L 0 6 L 14 -10" transform="translate({x:.1f} {y:.1f}) rotate({60 * i - 60 - 90 + 180})" fill="none" stroke="{HOSTILE}" stroke-width="7" stroke-linecap="round"/>')
    out[f"{HUD}/drawback_self_hex.svg"] = doc(256, 296, f'<polygon points="{h}" fill="{HOSTILE}" fill-opacity="0.22"/>'
        f'<polygon points="{h}" fill="none" stroke="{INK}" stroke-width="14"/><polygon points="{h}" fill="none" stroke="{HOSTILE}" stroke-width="8" stroke-dasharray="30 16"/>' + "".join(chev))
    # ally hit by the drawback: double outline (as ally_danger) plus a red cross-hatch tint
    lines = "".join(f'<line x1="{x}" y1="0" x2="{x + 150}" y2="296" stroke="{HOSTILE}" stroke-width="5" opacity="0.6"/>'
                    f'<line x1="{x + 150}" y1="0" x2="{x}" y2="296" stroke="{HOSTILE}" stroke-width="5" opacity="0.6"/>' for x in range(-150, 260, 36))
    out[f"{HUD}/drawback_ally_hex.svg"] = doc(256, 296, f'<g clip-path="url(#c)">{lines}</g>'
        f'<polygon points="{hex_pts(128, 148, R - 6)}" fill="none" stroke="{HOSTILE}" stroke-width="6"/><polygon points="{hex_pts(128, 148, R - 22)}" fill="none" stroke="{HOSTILE}" stroke-width="6"/>',
        f'<clipPath id="c"><polygon points="{h}"/></clipPath>')
    # where a Kick would land you: a red target ring with a landing arrow
    out[f"{HUD}/drawback_kick_landing.svg"] = doc(256, 296, f'<polygon points="{h}" fill="{HOSTILE}" fill-opacity="0.12"/>'
        f'<circle cx="128" cy="160" r="52" fill="none" stroke="{INK}" stroke-width="16"/><circle cx="128" cy="160" r="52" fill="none" stroke="{HOSTILE}" stroke-width="8"/>'
        f'<path d="M 128 70 L 128 140 M 106 120 L 128 146 L 150 120" stroke="{INK}" stroke-width="18" fill="none" stroke-linecap="round" stroke-linejoin="round"/>'
        f'<path d="M 128 70 L 128 140 M 106 120 L 128 146 L 150 120" stroke="{BONE}" stroke-width="9" fill="none" stroke-linecap="round" stroke-linejoin="round"/>')
    # the hand slot a Jam would lock: dark veil and a diagonal chain with a padlock (sized like hand_slot_frame)
    links = "".join(f'<g transform="rotate(-52 {16 + k * 22} {204 - k * 28})"><rect x="{4 + k * 22}" y="{196 - k * 28}" width="26" height="16" rx="8" fill="none" stroke="{INK}" stroke-width="9"/>'
                    f'<rect x="{4 + k * 22}" y="{196 - k * 28}" width="26" height="16" rx="8" fill="none" stroke="{BONE}" stroke-width="5"/></g>' for k in range(7))
    out[f"{HUD}/drawback_jam_slot.svg"] = doc(164, 224, f'<rect x="4" y="4" width="156" height="216" rx="12" fill="{INK}" fill-opacity="0.55"/>' + links
        + f'<rect x="64" y="104" width="36" height="30" rx="5" fill="{HOSTILE}" stroke="{INK}" stroke-width="4"/>'
        f'<path d="M 72 104 L 72 94 Q 82 80 92 94 L 92 104" fill="none" stroke="{INK}" stroke-width="9"/><path d="M 72 104 L 72 94 Q 82 80 92 94 L 92 104" fill="none" stroke="{BONE}" stroke-width="5"/>')
    # Tray face a Spoil would take: red X with a drip, sized like tray_face_frame (72 x 72)
    out[f"{HUD}/drawback_spoil_face.svg"] = doc(72, 72, f'<rect x="4" y="4" width="64" height="64" rx="10" fill="{HOSTILE}" fill-opacity="0.25" stroke="{HOSTILE}" stroke-width="4" stroke-dasharray="12 6"/>'
        f'<path d="M 18 18 L 54 54 M 54 18 L 18 54" stroke="{INK}" stroke-width="13" stroke-linecap="round"/><path d="M 18 18 L 54 54 M 54 18 L 18 54" stroke="{HOSTILE}" stroke-width="7" stroke-linecap="round"/>'
        f'<path d="M 36 56 Q 32 66 36 68 Q 40 66 36 56 Z" fill="{HOSTILE}"/>')
    return out


# ------------------------------------------------------------------ SFX

def sfx() -> dict[str, tuple[np.ndarray, float]]:
    t_, env, noise, lp, bell, sweep, thud, mix = S.t_, S.env, S.noise, S.lowpass, S.bell, S.sweep, S.thud, S.mixdown
    out = {}
    # Dread warn: two low drum hits under a dark swell (declare and the last 1 s)
    drum = thud(70, 0.5, 7) + lp(noise(0.5), 0.08) * env(0.5, 0.002, 12) * 0.5
    swell = np.sin(2 * np.pi * 55 * t_(1.0)) * np.sin(np.linspace(0, np.pi, int(S.SR * 1.0))) * 0.5
    out["dread_warn"] = (mix(1.1, [(drum, 0, 1.0), (drum, 0.32, 0.8), (swell, 0, 0.5)]), -1.0)
    # Dread impact: a huge low slam, a crack and a sub drop
    crack = lp(noise(0.2), 0.5) * env(0.2, 0.0005, 18)
    out["dread_impact"] = (mix(1.2, [(thud(55, 1.0, 4), 0, 1.0), (crack, 0, 0.8), (sweep(120, 35, 0.8) * env(0.8, 0.01, 3), 0.02, 0.7)]), -1.0)
    out["dread/stagger"] = (mix(0.8, [(sweep(600, 180, 0.6) * (0.5 + 0.5 * np.sin(2 * np.pi * 12 * t_(0.6))) * env(0.6, 0.01, 4), 0, 0.6), (thud(120, 0.3, 14), 0, 0.8)]), -2.0)
    out["dread/brace"] = (mix(0.6, [(thud(150, 0.3, 16), 0, 1.0), (bell(880, 0.5, 8, ((1, 1), (2.4, .5), (3.9, .2))), 0.005, 0.5)]), -1.0)
    # guards
    scrape = lp(noise(0.25), 0.9) * np.linspace(0.2, 1, int(S.SR * 0.25)) * env(0.25, 0.01, 2)
    out["guards/riposte_raise"] = (mix(0.5, [(scrape, 0, 0.6), (bell(2637, 0.3, 10, ((1, 1), (2.7, .4))), 0.24, 0.5)]), -2.0)
    clang = bell(1760, 0.5, 9, ((1, 1), (1.47, .6), (2.09, .5), (3.1, .3)))
    out["guards/riposte_parry"] = (mix(0.6, [(clang, 0, 1.0), (lp(noise(0.12), 0.6) * env(0.12, 0.001, 30), 0, 0.6), (sweep(900, 300, 0.15) * env(0.15, 0.002, 18), 0.08, 0.4)]), -1.0)
    out["guards/barnacle_absorb"] = (mix(0.3, [(thud(260, 0.15, 30), 0, 1.0), (lp(noise(0.05), 0.5) * env(0.05, 0.001, 60), 0, 0.6)]), -2.0)
    shards = mix(0.5, [(bell(S.rng.uniform(2500, 4200), 0.08, 50, ((1, 1), (1.9, .4))), k * 0.025, 0.4) for k in range(12)])
    out["guards/barnacle_break"] = (mix(0.7, [(lp(noise(0.18), 0.6) * env(0.18, 0.0005, 18), 0, 1.0), (thud(140, 0.3, 14), 0, 0.8), (shards, 0.03, 0.8)]), -1.0)
    return out


if __name__ == "__main__":
    files = {}
    files.update(dread_files())
    files.update(dread_scenes())
    files.update(guard_files())
    files.update(guard_scenes())
    files.update(drawback_files())
    for p, t in files.items():
        write(p, t)
    for sub in ("dread", "guards"):
        (S.ROOT / "assets/sfx" / sub).mkdir(parents=True, exist_ok=True)
    for name, (buf, peak) in sfx().items():
        S.save(name, buf, peak)
    print(f"{len(files)} signal files and {len(sfx())} SFX written")
