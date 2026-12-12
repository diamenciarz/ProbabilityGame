"""Generates the 9-slice UI textures and the Godot Theme for Bell & Brine.

Run: python3 tools/art/gen_theme.py
Writes assets/ui/theme/*.svg and assets/ui/theme/bell_and_brine_theme.tres.
The textures import at 1x so 9-slice margins are screen pixels at 1080p.

State rule: every state differs by shape or brightness, never by hue alone.
  normal   raised plate (dark lip along the bottom), brass frame, small rivets
  hover    brighter frame, a Lamp glow inner line, lit rivets
  pressed  sunk plate: shadow along the top, no lip, content shifted 2 px down
  disabled dark iron frame broken into dashes, hatched fill, dim text
  focus    Bone corner brackets drawn over any state
"""
from __future__ import annotations

from svgkit import (BONE, BRASS, BRASS_DARK, BRASS_DEEP, BRASS_LIGHT, INK, IRON, IRON_LIGHT, LAMP, ROOT,
                    TEXT_DIM, VELVET, VELVET_LIGHT, f, lin, svg_doc, write)

OUT = "assets/ui/theme"


def rect(x, y, w, h, fill, rx=0, op=1.0) -> str:
    return (f'<rect x="{f(x)}" y="{f(y)}" width="{f(w)}" height="{f(h)}" fill="{fill}"'
            + (f' rx="{f(rx)}"' if rx else "") + (f' opacity="{f(op)}"' if op < 1 else "") + "/>")


def border(w, h, t, fill, inset=0.0, op=1.0) -> str:
    """Four flat bands forming a frame of thickness t (9-slice safe)."""
    i = inset
    return (rect(i, i, w - 2 * i, t, fill, op=op) + rect(i, h - i - t, w - 2 * i, t, fill, op=op)
            + rect(i, i + t, t, h - 2 * i - 2 * t, fill, op=op) + rect(w - i - t, i + t, t, h - 2 * i - 2 * t, fill, op=op))


def rivet(x, y, r, lit=False) -> str:
    return (f'<circle cx="{f(x)}" cy="{f(y)}" r="{f(r + 1)}" fill="{INK}"/>'
            f'<circle cx="{f(x)}" cy="{f(y)}" r="{f(r)}" fill="{LAMP if lit else BRASS}"/>'
            f'<circle cx="{f(x - r * 0.3)}" cy="{f(y - r * 0.3)}" r="{f(r * 0.4)}" fill="{BONE if lit else BRASS_LIGHT}" opacity="0.8"/>')


def corner_brackets(w, h, arm, t, colour, inset) -> str:
    out = []
    for cx, cy, sx, sy in ((inset, inset, 1, 1), (w - inset, inset, -1, 1), (inset, h - inset, 1, -1), (w - inset, h - inset, -1, -1)):
        x0 = cx if sx > 0 else cx - arm
        y0 = cy if sy > 0 else cy - t
        out.append(rect(x0, y0, arm, t, colour))
        x1 = cx if sx > 0 else cx - t
        y1 = cy if sy > 0 else cy - arm
        out.append(rect(x1, y1, t, arm, colour))
    return "".join(out)


# ------------------------------------------------------------------ textures

def panel() -> str:
    W = H = 96
    body = [
        rect(0, 0, W, H, INK, rx=6),
        rect(3, 3, W - 6, H - 6, VELVET),
        rect(10, 10, W - 20, H - 20, VELVET_LIGHT, op=0.55),
        border(W, H, 5, BRASS, 3),
        border(W, H, 1.5, BRASS_LIGHT, 3, 0.7),
        border(W, H, 2, BRASS_DEEP, 8),
        corner_brackets(W, H, 22, 4, BRASS, 12),
    ]
    for x, y in ((9, 9), (W - 9, 9), (9, H - 9), (W - 9, H - 9)):
        body.append(rivet(x, y, 3.5))
    return svg_doc(W, H, "".join(body))


def hatch(x0, y0, w, h, colour, op, period=8) -> str:
    """Diagonal hatch clipped to a box, built from short segments (no clip paths)."""
    lines = []
    k = -h
    while k < w:
        xa, ya = x0 + max(k, 0), y0 + max(-k, 0)
        xb_ = min(x0 + k + h, x0 + w)
        yb = y0 + (xb_ - (x0 + k))
        lines.append(f'<line x1="{f(xa)}" y1="{f(ya)}" x2="{f(xb_)}" y2="{f(yb)}" stroke="{colour}" stroke-width="2" opacity="{f(op)}"/>')
        k += period
    return "".join(lines)


BW = BH = 68  # button texture; margins 18, centre 32 (a multiple of the 8 px hatch period)


def button(state: str) -> str:
    W, H = BW, BH
    b = [rect(0, 0, W, H, INK, rx=5)]
    if state == "normal":
        b += [rect(3, 3, W - 6, H - 6, "#241C29"), rect(3, H - 8, W - 6, 5, "#0B0910"),
              rect(6, 6, W - 12, 2, BONE, op=0.10), border(W, H, 3, BRASS, 3)]
        b += [rivet(x, y, 2.5) for x, y in ((9, 9), (W - 9, 9), (9, H - 12), (W - 9, H - 12))]
    elif state == "hover":
        b += [rect(3, 3, W - 6, H - 6, "#352A3A"), rect(3, H - 8, W - 6, 5, "#0B0910"),
              rect(6, 6, W - 12, 2, BONE, op=0.25), border(W, H, 3, BRASS_LIGHT, 3),
              border(W, H, 2, LAMP, 8, 0.9)]
        b += [rivet(x, y, 2.5, True) for x, y in ((9, 9), (W - 9, 9), (9, H - 12), (W - 9, H - 12))]
    elif state == "pressed":
        b += [rect(3, 3, W - 6, H - 6, "#120E16"), rect(3, 3, W - 6, 7, "#050407"),
              border(W, H, 3, BRASS_DARK, 3), border(W, H, 1, BRASS, 7, 0.8)]
        b += [rivet(x, y, 2.5) for x, y in ((9, 12), (W - 9, 12), (9, H - 9), (W - 9, H - 9))]
    elif state == "disabled":
        b += [rect(3, 3, W - 6, H - 6, "#17161B"), hatch(5, 5, W - 10, H - 10, IRON, 0.55)]
        # dashed iron frame: 4 px dashes every 8 px, aligned with the tiled centre
        for x in range(4, W - 4, 8):
            b.append(rect(x, 3, 4, 3, IRON_LIGHT))
            b.append(rect(x, H - 6, 4, 3, IRON_LIGHT))
        for y in range(4, H - 4, 8):
            b.append(rect(3, y, 3, 4, IRON_LIGHT))
            b.append(rect(W - 6, y, 3, 4, IRON_LIGHT))
    return svg_doc(W, H, "".join(b))


def focus() -> str:
    W = H = 48
    return svg_doc(W, H, corner_brackets(W, H, 14, 3, INK, 0) + corner_brackets(W, H, 12, 2, BONE, 1))


def tab(state: str) -> str:
    W, H = 64, 48
    if state == "selected":
        b = [rect(0, 0, W, H, INK), rect(3, 3, W - 6, H - 3, VELVET), rect(3, 3, W - 6, 5, BRASS_LIGHT),
             rect(0, 3, 3, H - 3, BRASS), rect(W - 3, 3, 3, H - 3, BRASS), rect(3, 8, W - 6, 2, LAMP, op=0.6)]
    elif state == "hover":
        b = [rect(0, 6, W, H - 6, INK), rect(3, 9, W - 6, H - 12, "#2A2230"), rect(3, 9, W - 6, 3, LAMP),
             rect(0, 9, 3, H - 12, BRASS_DARK), rect(W - 3, 9, 3, H - 12, BRASS_DARK), rect(0, H - 3, W, 3, BRASS)]
    else:  # unselected: lower, darker, dull frame
        b = [rect(0, 6, W, H - 6, INK), rect(3, 9, W - 6, H - 12, "#16131A"), rect(3, 9, W - 6, 2, BRASS_DARK),
             rect(0, 9, 3, H - 12, BRASS_DEEP), rect(W - 3, 9, 3, H - 12, BRASS_DEEP), rect(0, H - 3, W, 3, BRASS)]
    return svg_doc(W, H, "".join(b))


def scroll(part: str, horizontal: bool) -> str:
    L, T = 48, 16  # long and thick
    if part == "track":
        b = [rect(0, 0, L, T, INK, rx=8), rect(2, 2, L - 4, T - 4, "#0A090D", rx=6), rect(4, 3, L - 8, 2, "#000000", op=0.6)]
    else:
        face = {"grabber": BRASS, "grabber_hover": BRASS_LIGHT, "grabber_pressed": BRASS_DARK}[part]
        b = [rect(1, 1, L - 2, T - 2, INK, rx=7), rect(3, 3, L - 6, T - 6, face, rx=5),
             rect(5, 4, L - 10, 2, BONE, op=0.35 if part != "grabber_pressed" else 0.1)]
        if part == "grabber_pressed":
            b.append(rect(6, 6, L - 12, T - 12, LAMP, rx=2))
    inner = "".join(b)
    if horizontal:
        return svg_doc(L, T, inner)
    # vertical: rotate the horizontal drawing a quarter turn
    return svg_doc(T, L, f'<g transform="translate({T} 0) rotate(90)">{inner}</g>')


def tooltip() -> str:
    W = H = 48
    b = [rect(0, 0, W, H, INK, rx=4), rect(2, 2, W - 4, H - 4, "#1E1A17", rx=3),
         border(W, H, 1.5, BRASS, 2), rect(4, 4, W - 8, 1, BONE, op=0.12)]
    b += [rivet(x, y, 2) for x, y in ((7, 7), (W - 7, 7), (7, H - 7), (W - 7, H - 7))]
    return svg_doc(W, H, "".join(b))


def slot_frame() -> str:
    W, H = 96, 96
    b = [rect(0, 0, W, H, INK, rx=8), rect(2, 2, W - 4, H - 4, BRASS_DARK, rx=6),
         border(W, H, 4, BRASS, 2), border(W, H, 1.5, BRASS_LIGHT, 2, 0.7),
         rect(10, 10, W - 20, H - 20, "#050407", rx=3), rect(12, 12, W - 24, H - 24, "#0F0D12"),
         rect(12, 12, W - 24, 5, "#000000", op=0.7)]
    b += [rivet(x, y, 2.5) for x, y in ((6, 6), (W - 6, 6), (6, H - 6), (W - 6, H - 6))]
    return svg_doc(W, H, "".join(b))


def line_edit(state: str) -> str:
    W, H = 48, 48
    frame = {"normal": BRASS_DARK, "focus": BRASS_LIGHT}[state]
    b = [rect(0, 0, W, H, INK, rx=4), rect(3, 3, W - 6, H - 6, "#0B0A0E"), rect(3, 3, W - 6, 4, "#000000", op=0.8),
         border(W, H, 2, frame, 1)]
    if state == "focus":
        b.append(border(W, H, 1.5, LAMP, 5, 0.8))
    return svg_doc(W, H, "".join(b))


def slider(part: str) -> str:
    if part in ("track", "fill"):
        W, H = 32, 14
        if part == "track":
            b = [rect(0, 0, W, H, INK, rx=7), rect(2, 2, W - 4, H - 4, "#0A090D", rx=5), rect(4, 3, W - 8, 2, "#000", op=0.7)]
        else:
            b = [rect(0, 0, W, H, INK, rx=7), rect(2, 3, W - 4, H - 6, BRASS, rx=4), rect(4, 4, W - 8, 2, BRASS_LIGHT, op=0.8)]
        return svg_doc(W, H, "".join(b))
    lit = part == "grabber_hover"
    S = 32
    b = [f'<circle cx="16" cy="16" r="14" fill="{INK}"/>',
         f'<circle cx="16" cy="16" r="12" fill="{BRASS_LIGHT if lit else BRASS}"/>',
         f'<circle cx="16" cy="16" r="7" fill="{BRASS_DARK}"/>',
         rect(14.5, 5, 3, 9, BONE if lit else INK)]
    if lit:
        b.insert(0, f'<circle cx="16" cy="16" r="16" fill="{LAMP}" opacity="0.35"/>')
    return svg_doc(S, S, "".join(b))


def checkbox(on: bool, disabled: bool = False) -> str:
    S = 32
    frame = IRON_LIGHT if disabled else BRASS
    b = [rect(2, 2, 28, 28, INK, rx=4), rect(4, 4, 24, 24, "#0B0A0E", rx=3), border(S, S, 2, frame, 3)]
    if on:
        b.append(rect(7, 7, 18, 18, IRON if disabled else BRASS, rx=2))
        b.append(f'<path d="M 9.5 16.5 L 14 21 L 23 10.5" fill="none" stroke="{INK}" stroke-width="5" '
                 f'stroke-linecap="round" stroke-linejoin="round"/>')
        b.append(f'<path d="M 9.5 16.5 L 14 21 L 23 10.5" fill="none" stroke="{BONE}" stroke-width="2.5" '
                 f'stroke-linecap="round" stroke-linejoin="round"/>')
    return svg_doc(S, S, "".join(b))


def arrow_down() -> str:
    return svg_doc(24, 24, f'<path d="M 4 8 L 12 17 L 20 8 Z" fill="{INK}"/><path d="M 6.5 9 L 12 15 L 17.5 9 Z" fill="{BRASS_LIGHT}"/>')


TEXTURES = {
    "panel": panel,
    "button_normal": lambda: button("normal"),
    "button_hover": lambda: button("hover"),
    "button_pressed": lambda: button("pressed"),
    "button_disabled": lambda: button("disabled"),
    "focus_brackets": focus,
    "tab_selected": lambda: tab("selected"),
    "tab_hover": lambda: tab("hover"),
    "tab_unselected": lambda: tab("unselected"),
    "scroll_track_v": lambda: scroll("track", False),
    "scroll_grabber_v": lambda: scroll("grabber", False),
    "scroll_grabber_hover_v": lambda: scroll("grabber_hover", False),
    "scroll_grabber_pressed_v": lambda: scroll("grabber_pressed", False),
    "scroll_track_h": lambda: scroll("track", True),
    "scroll_grabber_h": lambda: scroll("grabber", True),
    "scroll_grabber_hover_h": lambda: scroll("grabber_hover", True),
    "scroll_grabber_pressed_h": lambda: scroll("grabber_pressed", True),
    "tooltip": tooltip,
    "slot_frame": slot_frame,
    "line_edit_normal": lambda: line_edit("normal"),
    "line_edit_focus": lambda: line_edit("focus"),
    "slider_track": lambda: slider("track"),
    "slider_fill": lambda: slider("fill"),
    "slider_grabber": lambda: slider("grabber"),
    "slider_grabber_hover": lambda: slider("grabber_hover"),
    "checkbox_off": lambda: checkbox(False),
    "checkbox_on": lambda: checkbox(True),
    "checkbox_off_disabled": lambda: checkbox(False, True),
    "checkbox_on_disabled": lambda: checkbox(True, True),
    "arrow_down": arrow_down,
}

# name: (texture, margins l t r b, content l t r b, axis stretch h/v: 0 stretch, 2 tile fit)
STYLES = {
    "panel": ("panel", (32, 32, 32, 32), (28, 24, 28, 24), 0),
    "slot_frame": ("slot_frame", (22, 22, 22, 22), (14, 14, 14, 14), 0),
    "button_normal": ("button_normal", (18, 18, 18, 18), (22, 10, 22, 14), 0),
    "button_hover": ("button_hover", (18, 18, 18, 18), (22, 10, 22, 14), 0),
    "button_pressed": ("button_pressed", (18, 18, 18, 18), (22, 13, 22, 11), 0),
    "button_disabled": ("button_disabled", (18, 18, 18, 18), (22, 10, 22, 14), 2),
    "focus": ("focus_brackets", (16, 16, 16, 16), (0, 0, 0, 0), 0),
    "tab_selected": ("tab_selected", (14, 12, 14, 6), (20, 10, 20, 8), 0),
    "tab_hover": ("tab_hover", (14, 14, 14, 6), (20, 12, 20, 8), 0),
    "tab_unselected": ("tab_unselected", (14, 14, 14, 6), (20, 12, 20, 8), 0),
    "scroll_v": ("scroll_track_v", (0, 10, 0, 10), (4, 4, 4, 4), 0),
    "grabber_v": ("scroll_grabber_v", (0, 10, 0, 10), (4, 4, 4, 4), 0),
    "grabber_hover_v": ("scroll_grabber_hover_v", (0, 10, 0, 10), (4, 4, 4, 4), 0),
    "grabber_pressed_v": ("scroll_grabber_pressed_v", (0, 10, 0, 10), (4, 4, 4, 4), 0),
    "scroll_h": ("scroll_track_h", (10, 0, 10, 0), (4, 4, 4, 4), 0),
    "grabber_h": ("scroll_grabber_h", (10, 0, 10, 0), (4, 4, 4, 4), 0),
    "grabber_hover_h": ("scroll_grabber_hover_h", (10, 0, 10, 0), (4, 4, 4, 4), 0),
    "grabber_pressed_h": ("scroll_grabber_pressed_h", (10, 0, 10, 0), (4, 4, 4, 4), 0),
    "tooltip": ("tooltip", (12, 12, 12, 12), (14, 10, 14, 10), 0),
    "line_edit_normal": ("line_edit_normal", (10, 10, 10, 10), (14, 10, 14, 10), 0),
    "line_edit_focus": ("line_edit_focus", (10, 10, 10, 10), (14, 10, 14, 10), 0),
    "slider_track": ("slider_track", (8, 0, 8, 0), (0, 7, 0, 7), 0),
    "slider_fill": ("slider_fill", (8, 0, 8, 0), (0, 7, 0, 7), 0),
}


def c(hexs: str, a: float = 1.0) -> str:
    h = hexs.lstrip("#")
    r, g, b = (int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))
    return f"Color({r:.4g}, {g:.4g}, {b:.4g}, {a:.4g})"


def theme_tres() -> str:
    ext = []
    ids: dict[str, str] = {}
    for i, name in enumerate(sorted(TEXTURES), start=1):
        ids[name] = f"t{i}"
        ext.append(f'[ext_resource type="Texture2D" path="res://{OUT}/{name}.svg" id="t{i}"]')
    ext.append('[ext_resource type="FontFile" path="res://assets/fonts/atkinson_hyperlegible/AtkinsonHyperlegible-Regular.ttf" id="f_ui"]')
    ext.append('[ext_resource type="FontFile" path="res://assets/fonts/atkinson_hyperlegible/AtkinsonHyperlegible-Bold.ttf" id="f_ui_bold"]')
    ext.append('[ext_resource type="FontFile" path="res://assets/fonts/cinzel/Cinzel-Variable.ttf" id="f_cinzel"]')

    sub = []
    sub.append('[sub_resource type="FontVariation" id="display_font"]\nbase_font = ExtResource("f_cinzel")\n'
               'variation_opentype = {2003265652: 700}\n')
    for name, (tex, m, cm, axis) in STYLES.items():
        s = [f'[sub_resource type="StyleBoxTexture" id="sb_{name}"]',
             f'content_margin_left = {cm[0]}.0', f'content_margin_top = {cm[1]}.0',
             f'content_margin_right = {cm[2]}.0', f'content_margin_bottom = {cm[3]}.0',
             f'texture = ExtResource("{ids[tex]}")',
             f'texture_margin_left = {m[0]}.0', f'texture_margin_top = {m[1]}.0',
             f'texture_margin_right = {m[2]}.0', f'texture_margin_bottom = {m[3]}.0']
        if axis:
            s += [f"axis_stretch_horizontal = {axis}", f"axis_stretch_vertical = {axis}"]
        sub.append("\n".join(s) + "\n")
    sub.append('[sub_resource type="StyleBoxEmpty" id="sb_empty"]\n')
    sub.append(f'[sub_resource type="StyleBoxLine" id="sb_separator"]\ncolor = {c(BRASS_DARK)}\nthickness = 2\n')

    p: list[str] = []

    def prop(k: str, v: str) -> None:
        p.append(f"{k} = {v}")

    sb = lambda n: f'SubResource("sb_{n}")'  # noqa: E731
    tex = lambda n: f'ExtResource("{ids[n]}")'  # noqa: E731
    prop("default_font", 'ExtResource("f_ui")')
    prop("default_font_size", "22")
    # Button and the buttons built on it
    for t in ("Button", "OptionButton"):
        prop(f"{t}/colors/font_color", c(BONE))
        prop(f"{t}/colors/font_hover_color", c("#FFF6E2"))
        prop(f"{t}/colors/font_pressed_color", c(LAMP))
        prop(f"{t}/colors/font_focus_color", c(BONE))
        prop(f"{t}/colors/font_hover_pressed_color", c(LAMP))
        prop(f"{t}/colors/font_disabled_color", c(TEXT_DIM))
        prop(f"{t}/colors/font_outline_color", c(INK))
        prop(f"{t}/constants/outline_size", "4")
        prop(f"{t}/fonts/font", 'ExtResource("f_ui_bold")')
        prop(f"{t}/font_sizes/font_size", "24")
        prop(f"{t}/styles/normal", sb("button_normal"))
        prop(f"{t}/styles/hover", sb("button_hover"))
        prop(f"{t}/styles/pressed", sb("button_pressed"))
        prop(f"{t}/styles/hover_pressed", sb("button_pressed"))
        prop(f"{t}/styles/disabled", sb("button_disabled"))
        prop(f"{t}/styles/focus", sb("focus"))
    prop("OptionButton/icons/arrow", tex("arrow_down"))
    prop("OptionButton/constants/arrow_margin", "14")
    # Title-screen and menu buttons: display face, larger
    prop("TitleButton/base_type", '&"Button"')
    prop("TitleButton/fonts/font", 'SubResource("display_font")')
    prop("TitleButton/font_sizes/font_size", "34")
    # Labels
    prop("Label/colors/font_color", c(BONE))
    prop("Label/colors/font_outline_color", c(INK))
    prop("Label/colors/font_shadow_color", c("#000000", 0.6))
    prop("Label/constants/shadow_offset_y", "2")
    prop("Label/constants/shadow_offset_x", "0")
    for name, size, col, outline in (("HeaderLarge", 56, BRASS_LIGHT, 8), ("HeaderMedium", 36, BRASS_LIGHT, 6),
                                     ("HeaderSmall", 26, LAMP, 4), ("TitleLabel", 64, BRASS_LIGHT, 8),
                                     ("HeaderLabel", 36, BRASS_LIGHT, 6)):
        prop(f"{name}/base_type", '&"Label"')
        prop(f"{name}/fonts/font", 'SubResource("display_font")')
        prop(f"{name}/font_sizes/font_size", str(size))
        prop(f"{name}/colors/font_color", c(col))
        prop(f"{name}/constants/outline_size", str(outline))
    prop("RulesText/base_type", '&"Label"')
    prop("RulesText/font_sizes/font_size", "20")
    prop("DimLabel/base_type", '&"Label"')
    prop("DimLabel/colors/font_color", c(TEXT_DIM))
    prop("DimLabel/font_sizes/font_size", "18")
    prop("RichTextLabel/colors/default_color", c(BONE))
    prop("RichTextLabel/fonts/bold_font", 'ExtResource("f_ui_bold")')
    # Panels
    prop("Panel/styles/panel", sb("panel"))
    prop("PanelContainer/styles/panel", sb("panel"))
    prop("SlotFrame/base_type", '&"PanelContainer"')
    prop("SlotFrame/styles/panel", sb("slot_frame"))
    prop("TooltipPanel/styles/panel", sb("tooltip"))
    prop("TooltipLabel/colors/font_color", c(BONE))
    prop("TooltipLabel/font_sizes/font_size", "20")
    prop("PopupMenu/styles/panel", sb("tooltip"))
    prop("PopupMenu/styles/hover", sb("button_hover"))
    prop("PopupMenu/colors/font_color", c(BONE))
    prop("PopupMenu/colors/font_hover_color", c("#FFF6E2"))
    # Tabs
    for t in ("TabContainer", "TabBar"):
        prop(f"{t}/styles/tab_selected", sb("tab_selected"))
        prop(f"{t}/styles/tab_hovered", sb("tab_hover"))
        prop(f"{t}/styles/tab_unselected", sb("tab_unselected"))
        prop(f"{t}/styles/tab_focus", sb("focus"))
        prop(f"{t}/colors/font_selected_color", c("#FFF6E2"))
        prop(f"{t}/colors/font_hovered_color", c(BONE))
        prop(f"{t}/colors/font_unselected_color", c(TEXT_DIM))
        prop(f"{t}/fonts/font", 'SubResource("display_font")')
        prop(f"{t}/font_sizes/font_size", "22")
    prop("TabContainer/styles/panel", sb("panel"))
    # Scroll bars
    for t, k in (("VScrollBar", "v"), ("HScrollBar", "h")):
        prop(f"{t}/styles/scroll", sb(f"scroll_{k}"))
        prop(f"{t}/styles/scroll_focus", sb(f"scroll_{k}"))
        prop(f"{t}/styles/grabber", sb(f"grabber_{k}"))
        prop(f"{t}/styles/grabber_highlight", sb(f"grabber_hover_{k}"))
        prop(f"{t}/styles/grabber_pressed", sb(f"grabber_pressed_{k}"))
    # Fields
    prop("LineEdit/styles/normal", sb("line_edit_normal"))
    prop("LineEdit/styles/focus", sb("line_edit_focus"))
    prop("LineEdit/styles/read_only", sb("line_edit_normal"))
    prop("LineEdit/colors/font_color", c(BONE))
    prop("LineEdit/colors/font_placeholder_color", c(TEXT_DIM))
    prop("LineEdit/colors/caret_color", c(LAMP))
    prop("LineEdit/colors/selection_color", c(BRASS, 0.45))
    prop("HSlider/styles/slider", sb("slider_track"))
    prop("HSlider/styles/grabber_area", sb("slider_fill"))
    prop("HSlider/styles/grabber_area_highlight", sb("slider_fill"))
    prop("HSlider/icons/grabber", tex("slider_grabber"))
    prop("HSlider/icons/grabber_highlight", tex("slider_grabber_hover"))
    for t in ("CheckBox", "CheckButton"):
        for st in ("normal", "pressed", "hover", "hover_pressed", "disabled"):
            prop(f"{t}/styles/{st}", sb("empty"))
        prop(f"{t}/styles/focus", sb("focus"))
        prop(f"{t}/colors/font_color", c(BONE))
        prop(f"{t}/colors/font_hover_color", c("#FFF6E2"))
        prop(f"{t}/colors/font_pressed_color", c(BONE))
        prop(f"{t}/colors/font_disabled_color", c(TEXT_DIM))
        prop(f"{t}/constants/h_separation", "12")
    prop("CheckBox/icons/checked", tex("checkbox_on"))
    prop("CheckBox/icons/unchecked", tex("checkbox_off"))
    prop("CheckBox/icons/checked_disabled", tex("checkbox_on_disabled"))
    prop("CheckBox/icons/unchecked_disabled", tex("checkbox_off_disabled"))
    prop("HSeparator/styles/separator", 'SubResource("sb_separator")')
    prop("HSeparator/constants/separation", "12")

    n = len(ext) + len(sub) + 1
    head = f'[gd_resource type="Theme" load_steps={n} format=3]\n'
    return head + "\n" + "\n".join(ext) + "\n\n" + "\n".join(sub) + "\n[resource]\n" + "\n".join(p) + "\n"


if __name__ == "__main__":
    for name, fn in TEXTURES.items():
        write(f"{OUT}/{name}.svg", fn())
    write(f"{OUT}/bell_and_brine_theme.tres", theme_tres())
    print(f"{len(TEXTURES)} textures and the theme written")
