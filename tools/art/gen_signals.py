"""Monster guards (Riposte, Barnacle) and card drawback markers.

Run: python3 tools/art/gen_signals.py   (needs numpy)
Writes:
- assets/ui/icons/{guard_riposte,guard_barnacle,guard_reflect}.svg
- assets/vfx/guards/*  one-shot CPUParticles2D scenes and ground auras.
- assets/ui/hud/drawback_*.svg  card badge, keyword icons and aiming tints.
- assets/sfx/guards/*.
"""
from __future__ import annotations

import math

import numpy as np

import gen_sfx as S
from gen_board import HOSTILE, R, doc, hex_pts
from gen_vfx import WHITE, Scene, burst, col
from svgkit import BONE, INK, write

ICONS = "assets/ui/icons"
HUD = "assets/ui/hud"
STEEL, SHELL, SHELL_DARK = "#C9D2DA", "#C9B9A0", "#6E5E48"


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
        "recoil": f'<path d="M 34 34 A 12 12 0 1 0 16 30" fill="none" stroke="{B}" stroke-width="4.5" stroke-linecap="round"/><path d="M 9 26 L 18 36 L 22 25 Z" fill="{B}"/>',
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
    return out


# ------------------------------------------------------------------ SFX

def sfx() -> dict[str, tuple[np.ndarray, float]]:
    t_, env, noise, lp, bell, sweep, thud, mix = S.t_, S.env, S.noise, S.lowpass, S.bell, S.sweep, S.thud, S.mixdown
    out = {}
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
    files.update(guard_files())
    files.update(guard_scenes())
    files.update(drawback_files())
    for p, t in files.items():
        write(p, t)
    for sub in ("guards",):
        (S.ROOT / "assets/sfx" / sub).mkdir(parents=True, exist_ok=True)
    for name, (buf, peak) in sfx().items():
        S.save(name, buf, peak)
    print(f"{len(files)} signal files and {len(sfx())} SFX written")
