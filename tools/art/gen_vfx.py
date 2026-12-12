"""Placeholder VFX scenes: CPUParticles2D (GL Compatibility safe) plus small SVG textures.

Run: python3 tools/art/gen_vfx.py
Writes assets/vfx/textures/*.svg, assets/vfx/*.tscn and the damage number LabelSettings.
One-shot effects emit when added to the tree; the owner frees them after `lifetime`.
Trail effects (dash_trail, butter_glide) emit continuously while `emitting` is true.
No scripts: animation is in particles or an autoplaying AnimationPlayer.
"""
from __future__ import annotations

from svgkit import write

V = "assets/vfx"
TX = f"{V}/textures"


def svg(w, h, body, defs=""):
    d = f"<defs>{defs}</defs>" if defs else ""
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}">{d}{body}</svg>\n'


TEXTURES = {
    "spark": svg(16, 48, '<path d="M 8 0 L 13 24 L 8 48 L 3 24 Z" fill="#FFFFFF"/>'),
    "dot_soft": svg(32, 32, '<circle cx="16" cy="16" r="16" fill="url(#g)"/>',
                    '<radialGradient id="g"><stop offset="0" stop-color="#FFFFFF"/><stop offset="0.5" stop-color="#FFFFFF" stop-opacity="0.6"/>'
                    '<stop offset="1" stop-color="#FFFFFF" stop-opacity="0"/></radialGradient>'),
    "puff": svg(64, 64, '<circle cx="24" cy="36" r="18" fill="url(#g)"/><circle cx="40" cy="30" r="20" fill="url(#g)"/><circle cx="32" cy="42" r="16" fill="url(#g)"/>',
                '<radialGradient id="g"><stop offset="0" stop-color="#FFFFFF" stop-opacity="0.9"/><stop offset="1" stop-color="#FFFFFF" stop-opacity="0"/></radialGradient>'),
    "plus": svg(32, 32, '<path d="M 12 2 L 20 2 L 20 12 L 30 12 L 30 20 L 20 20 L 20 30 L 12 30 L 12 20 L 2 20 L 2 12 L 12 12 Z" fill="#FFFFFF" stroke="#0E1420" stroke-width="2"/>'),
    "ring": svg(128, 128, '<circle cx="64" cy="64" r="56" fill="none" stroke="#FFFFFF" stroke-width="10"/>'),
    "star4": svg(32, 32, '<path d="M 16 0 L 19 13 L 32 16 L 19 19 L 16 32 L 13 19 L 0 16 L 13 13 Z" fill="#FFFFFF"/>'),
    "droplet": svg(24, 32, '<path d="M 12 0 C 12 0 22 14 22 21 A 10 10 0 0 1 2 21 C 2 14 12 0 12 0 Z" fill="#FFFFFF"/>'),
    "streak": svg(64, 12, '<rect x="0" y="2" width="64" height="8" rx="4" fill="url(#g)"/>',
                  '<linearGradient id="g"><stop offset="0" stop-color="#FFFFFF" stop-opacity="0"/><stop offset="1" stop-color="#FFFFFF"/></linearGradient>'),
    "hex_glow": svg(256, 296, '<polygon points="128,4 252,76 252,220 128,292 4,220 4,76" fill="url(#g)"/>',
                    '<radialGradient id="g"><stop offset="0" stop-color="#FFFFFF" stop-opacity="0.9"/><stop offset="1" stop-color="#FFFFFF" stop-opacity="0"/></radialGradient>'),
}


def col(h: str, a: float = 1.0) -> str:
    h = h.lstrip("#")
    r, g, b = (int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))
    return f"{r:.4g}, {g:.4g}, {b:.4g}, {a:.4g}"


class Scene:
    def __init__(self) -> None:
        self.ext: list[str] = []
        self.sub: list[str] = []
        self.nodes: list[str] = []
        self.n = 0

    def tex(self, name: str) -> str:
        rid = f"tx_{name}"
        line = f'[ext_resource type="Texture2D" path="res://{TX}/{name}.svg" id="{rid}"]'
        if line not in self.ext:
            self.ext.append(line)
        return f'ExtResource("{rid}")'

    def gradient(self, stops: list[tuple[float, str, float]]) -> str:
        self.n += 1
        gid = f"grad_{self.n}"
        offs = ", ".join(f"{o:g}" for o, _, _ in stops)
        cols = ", ".join(col(c, a) for _, c, a in stops)
        self.sub.append(f'[sub_resource type="Gradient" id="{gid}"]\noffsets = PackedFloat32Array({offs})\ncolors = PackedColorArray({cols})\n')
        return f'SubResource("{gid}")'

    def curve(self, pts: list[tuple[float, float]]) -> str:
        self.n += 1
        cid = f"curve_{self.n}"
        data = ", ".join(f"Vector2({x:g}, {y:g}), 0.0, 0.0, 0, 0" for x, y in pts)
        self.sub.append(f'[sub_resource type="Curve" id="{cid}"]\n_data = [{data}]\npoint_count = {len(pts)}\n')
        return f'SubResource("{cid}")'

    def particles(self, name: str, parent: str = ".", **kw: str) -> None:
        lines = [f'[node name="{name}" type="CPUParticles2D" parent="{parent}"]']
        lines += [f"{k} = {v}" for k, v in kw.items()]
        self.nodes.append("\n".join(lines) + "\n")

    def node(self, name: str, type_: str, parent: str = ".", **kw: str) -> None:
        lines = [f'[node name="{name}" type="{type_}" parent="{parent}"]']
        lines += [f"{k} = {v}" for k, v in kw.items()]
        self.nodes.append("\n".join(lines) + "\n")

    def anim(self, name: str, length: float, tracks: list[tuple[str, list[float], list[str]]]) -> None:
        self.n += 1
        aid = f"anim_{self.n}"
        t = [f'[sub_resource type="Animation" id="{aid}"]', f'resource_name = "{name}"', f"length = {length:g}"]
        for i, (path, times, values) in enumerate(tracks):
            t += [f'tracks/{i}/type = "value"', f"tracks/{i}/imported = false", f"tracks/{i}/enabled = true",
                  f'tracks/{i}/path = NodePath("{path}")', f"tracks/{i}/interp = 1", f"tracks/{i}/loop_wrap = true",
                  f'tracks/{i}/keys = {{\n"times": PackedFloat32Array({", ".join(f"{x:g}" for x in times)}),\n'
                  f'"transitions": PackedFloat32Array({", ".join("1" for _ in times)}),\n"update": 0,\n"values": [{", ".join(values)}]\n}}']
        self.sub.append("\n".join(t) + "\n")
        self.n += 1
        lid = f"lib_{self.n}"
        self.sub.append(f'[sub_resource type="AnimationLibrary" id="{lid}"]\n_data = {{\n&"{name}": SubResource("{aid}")\n}}\n')
        self.nodes.append(f'[node name="AnimationPlayer" type="AnimationPlayer" parent="."]\nlibraries = {{\n&"": SubResource("{lid}")\n}}\nautoplay = &"{name}"\n')

    def text(self, root: str, root_type: str = "Node2D", root_extra: str = "") -> str:
        head = f"[gd_scene load_steps={len(self.ext) + len(self.sub) + 1} format=3]\n\n"
        root_node = f'[node name="{root}" type="{root_type}"]\n{root_extra}'
        return head + "\n".join(self.ext) + "\n\n" + "\n".join(self.sub) + "\n" + root_node + "\n" + "\n".join(self.nodes)


def burst(s: Scene, name: str, tex: str, amount: int, life: float, vel: tuple[float, float], colours, scale=(0.6, 1.0),
          gravity=(0, 0), spread=180.0, direction=(0, -1), radius=0.0, angular=(0, 0), damping=(0, 0), one_shot=True,
          explosiveness=1.0, align=False, shrink=True, parent=".", local=True) -> None:
    kw = {
        "emitting": "true", "amount": str(amount), "lifetime": f"{life:g}", "one_shot": "true" if one_shot else "false",
        "explosiveness": f"{explosiveness:g}", "local_coords": "true" if local else "false", "texture": s.tex(tex),
        "direction": f"Vector2({direction[0]:g}, {direction[1]:g})", "spread": f"{spread:g}",
        "gravity": f"Vector2({gravity[0]:g}, {gravity[1]:g})",
        "initial_velocity_min": f"{vel[0]:g}", "initial_velocity_max": f"{vel[1]:g}",
        "scale_amount_min": f"{scale[0]:g}", "scale_amount_max": f"{scale[1]:g}",
        "color_ramp": s.gradient(colours),
    }
    if radius:
        kw["emission_shape"] = "1"
        kw["emission_sphere_radius"] = f"{radius:g}"
    if angular != (0, 0):
        kw["angular_velocity_min"], kw["angular_velocity_max"] = f"{angular[0]:g}", f"{angular[1]:g}"
    if damping != (0, 0):
        kw["damping_min"], kw["damping_max"] = f"{damping[0]:g}", f"{damping[1]:g}"
    if align:
        kw["particle_flag_align_y"] = "true"
    if shrink:
        kw["scale_amount_curve"] = s.curve([(0, 1), (1, 0)])
    s.particles(name, parent, **kw)


BONE, LAMP, WHITE, BILE, INK, BRASS = "#E6E0D2", "#D9B98A", "#FFFFFF", "#4F8A3A", "#0E1420", "#B08D46"


def scenes() -> dict[str, str]:
    out = {}

    s = Scene()  # hit spark: white-hot sparks and a soft flash
    burst(s, "Flash", "dot_soft", 1, 0.12, (0, 0), [(0, WHITE, 1), (1, LAMP, 0)], scale=(5, 5), shrink=False)
    burst(s, "Sparks", "spark", 14, 0.35, (260, 420), [(0, WHITE, 1), (0.4, LAMP, 1), (1, LAMP, 0)], scale=(0.5, 1.0), damping=(500, 700), align=True)
    out["hit_spark"] = s.text("HitSpark")

    s = Scene()  # heal pop: cream plus signs rising and a soft ring
    burst(s, "Plus", "plus", 8, 0.9, (40, 90), [(0, BONE, 1), (0.7, BONE, 1), (1, BONE, 0)], scale=(0.5, 0.9), gravity=(0, -60), spread=60, radius=30, shrink=False)
    burst(s, "Glow", "dot_soft", 6, 0.6, (10, 30), [(0, "#FAF6E9", 0.8), (1, "#FAF6E9", 0)], scale=(2, 3), radius=20)
    out["heal_pop"] = s.text("HealPop")

    s = Scene()  # status puff: neutral puff, tint with the element colour via modulate
    burst(s, "Puff", "puff", 10, 0.7, (40, 90), [(0, WHITE, 0.9), (1, WHITE, 0)], scale=(0.8, 1.4), damping=(60, 90), radius=16, angular=(-90, 90))
    out["status_puff"] = s.text("StatusPuff")

    s = Scene()  # death puff: dark smoke, bile droplets thrown up
    burst(s, "Smoke", "puff", 16, 1.0, (50, 110), [(0, "#2A3140", 0.9), (1, INK, 0)], scale=(1.2, 2.0), damping=(60, 100), radius=26, angular=(-60, 60), gravity=(0, -30))
    burst(s, "Bile", "droplet", 10, 0.8, (180, 280), [(0, "#6FA84F", 1), (1, BILE, 0)], scale=(0.5, 0.9), gravity=(0, 600), spread=70, align=True)
    out["death_puff"] = s.text("DeathPuff")

    s = Scene()  # card play flash: brass ring expands, glints scatter
    s.node("Ring", "Sprite2D", texture=s.tex("ring"), modulate=f"Color({col(BRASS)})", scale="Vector2(0.2, 0.2)")
    burst(s, "Glints", "star4", 10, 0.45, (160, 260), [(0, WHITE, 1), (1, LAMP, 0)], scale=(0.6, 1.1), damping=(300, 400), angular=(-200, 200))
    s.anim("flash", 0.35, [("Ring:scale", [0, 0.35], ["Vector2(0.2, 0.2)", "Vector2(1.6, 1.6)"]),
                           ("Ring:modulate", [0, 0.35], [f"Color({col(BRASS)})", f"Color({col(LAMP, 0)})"])])
    out["card_play_flash"] = s.text("CardPlayFlash")

    # ---- movement set
    s = Scene()  # step dust: a low puff at the feet on each Step
    burst(s, "Dust", "puff", 8, 0.5, (60, 120), [(0, "#8A8F9A", 0.7), (1, "#8A8F9A", 0)], scale=(0.5, 0.9), direction=(0, 0), spread=180, damping=(200, 260), gravity=(0, -20))
    out["step_dust"] = s.text("StepDust")

    s = Scene()  # dash trail: continuous streaks left behind (world coordinates)
    burst(s, "Streaks", "streak", 24, 0.35, (0, 10), [(0, BONE, 0.9), (1, LAMP, 0)], scale=(0.8, 1.2), one_shot=False, explosiveness=0, local=False, radius=10, shrink=False)
    out["dash_trail"] = s.text("DashTrail")

    s = Scene()  # teleport blink out: implode to a point, Bone glints spin in
    s.node("Glow", "Sprite2D", texture=s.tex("hex_glow"), scale="Vector2(0.6, 0.6)", modulate=f"Color({col(BONE)})")
    burst(s, "Glints", "star4", 12, 0.3, (-260, -200), [(0, BONE, 0), (0.3, BONE, 1), (1, WHITE, 1)], scale=(0.5, 0.9), radius=70, shrink=True)
    s.anim("blink_out", 0.3, [("Glow:scale", [0, 0.3], ["Vector2(0.6, 0.6)", "Vector2(0.05, 0.05)"]),
                              ("Glow:modulate", [0, 0.3], [f"Color({col(BONE)})", f"Color({col(WHITE, 0)})"])])
    out["teleport_blink_out"] = s.text("TeleportBlinkOut")

    s = Scene()  # teleport blink in: burst out from a point with a ring
    s.node("Ring", "Sprite2D", texture=s.tex("ring"), scale="Vector2(0.1, 0.1)", modulate=f"Color({col(BONE)})")
    burst(s, "Glints", "star4", 12, 0.35, (200, 300), [(0, WHITE, 1), (1, BONE, 0)], scale=(0.5, 0.9), damping=(400, 500))
    s.anim("blink_in", 0.3, [("Ring:scale", [0, 0.3], ["Vector2(0.1, 0.1)", "Vector2(1.2, 1.2)"]),
                             ("Ring:modulate", [0, 0.3], [f"Color({col(BONE)})", f"Color({col(BONE, 0)})"])])
    out["teleport_blink_in"] = s.text("TeleportBlinkIn")

    s = Scene()  # swap flash: two hex glows flash at once; place one at each swapped hex
    s.node("Glow", "Sprite2D", texture=s.tex("hex_glow"), scale="Vector2(0.5, 0.5)", modulate=f"Color({col(LAMP)})")
    burst(s, "Arcs", "spark", 10, 0.3, (220, 320), [(0, WHITE, 1), (1, LAMP, 0)], scale=(0.4, 0.8), align=True, damping=(500, 600))
    s.anim("swap", 0.35, [("Glow:modulate", [0, 0.08, 0.35], [f"Color({col(LAMP, 0)})", f"Color({col(LAMP)})", f"Color({col(LAMP, 0)})"])])
    out["swap_flash"] = s.text("SwapFlash")

    s = Scene()  # butter glide (Kitchen Witch trail, allies): glossy sparkles behind the glider
    burst(s, "Shine", "star4", 16, 0.5, (0, 20), [(0, "#FFF6D0", 1), (1, "#F3D774", 0)], scale=(0.4, 0.8), one_shot=False, explosiveness=0, local=False, radius=18, angular=(-120, 120))
    burst(s, "Smear", "dot_soft", 20, 0.6, (0, 5), [(0, "#F3D774", 0.6), (1, "#F3D774", 0)], scale=(1.0, 1.6), one_shot=False, explosiveness=0, local=False, radius=10, shrink=False)
    out["butter_glide"] = s.text("ButterGlide")

    s = Scene()  # enemy skid on butter: butter spray and a scraping streak behind the sliding unit
    burst(s, "Spray", "droplet", 18, 0.45, (120, 220), [(0, "#FFF1B0", 1), (1, "#F3D774", 0)], scale=(0.4, 0.7), direction=(-1, 0), spread=35, gravity=(0, 400), one_shot=False, explosiveness=0, local=False, align=True)
    burst(s, "Scrape", "streak", 12, 0.3, (0, 10), [(0, BONE, 0.8), (1, BONE, 0)], scale=(0.8, 1.2), one_shot=False, explosiveness=0, local=False, shrink=False)
    out["enemy_skid"] = s.text("EnemySkid")

    s = Scene()  # skid collision: comic impact stars and a Bone ring where the skid stops
    s.node("Ring", "Sprite2D", texture=s.tex("ring"), scale="Vector2(0.2, 0.2)", modulate=f"Color({col(BONE)})")
    burst(s, "Stars", "star4", 8, 0.6, (180, 260), [(0, "#FFF6D0", 1), (1, LAMP, 0)], scale=(0.9, 1.4), damping=(300, 400), angular=(-300, 300), shrink=True)
    s.anim("bonk", 0.3, [("Ring:scale", [0, 0.3], ["Vector2(0.2, 0.2)", "Vector2(1.1, 1.1)"]),
                         ("Ring:modulate", [0, 0.3], [f"Color({col(BONE)})", f"Color({col(BONE, 0)})"])])
    out["skid_collision"] = s.text("SkidCollision")

    # ---- damage number: Label with Theme fonts, pop then rise and fade
    s = Scene()
    s.ext.append('[ext_resource type="LabelSettings" path="res://assets/vfx/damage_number_plain.tres" id="ls_plain"]')
    s.node("Label", "Label", offset_left="-80.0", offset_top="-40.0", offset_right="80.0", offset_bottom="40.0",
           pivot_offset="Vector2(80, 40)", text='"6"', label_settings='ExtResource("ls_plain")', horizontal_alignment="1", vertical_alignment="1")
    s.anim("pop", 0.9, [("Label:scale", [0, 0.08, 0.2], ["Vector2(0.6, 0.6)", "Vector2(1.3, 1.3)", "Vector2(1, 1)"]),
                        ("Label:position", [0, 0.2, 0.9], ["Vector2(-80, -40)", "Vector2(-80, -52)", "Vector2(-80, -110)"]),
                        ("Label:modulate", [0, 0.6, 0.9], ["Color(1, 1, 1, 1)", "Color(1, 1, 1, 1)", "Color(1, 1, 1, 0)"])])
    out["damage_number"] = s.text("DamageNumber")
    return out


def label_settings(colour: str, size: int, outline: int) -> str:
    return ('[gd_resource type="LabelSettings" load_steps=2 format=3]\n\n'
            '[ext_resource type="FontFile" path="res://assets/fonts/atkinson_hyperlegible/AtkinsonHyperlegible-Bold.ttf" id="1_font"]\n\n'
            f'[resource]\nfont = ExtResource("1_font")\nfont_size = {size}\nfont_color = Color({col(colour)})\n'
            f'outline_size = {outline}\noutline_color = Color({col(INK)})\nshadow_size = 0\n')


if __name__ == "__main__":
    for name, text in TEXTURES.items():
        write(f"{TX}/{name}.svg", text)
    write(f"{V}/damage_number_plain.tres", label_settings(BONE, 40, 10))
    write(f"{V}/damage_number_element.tres", label_settings(WHITE, 40, 10))
    write(f"{V}/damage_number_boosted.tres", label_settings(BRASS, 52, 12))
    for name, text in scenes().items():
        write(f"{V}/{name}.tscn", text)
    print("VFX written")
