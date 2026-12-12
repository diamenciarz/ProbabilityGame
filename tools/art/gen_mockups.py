"""Builds the menu and HUD mockups as HTML pages that use the real theme SVGs and fonts.

Run: python3 tools/art/gen_mockups.py && tools/art/render_mockups.sh
CSS border-image slices the SVGs with the same margins as the Godot theme, so
the panels look as they do in engine. Screen content follows docs/ui/menus.md,
docs/ui/codex.md and the current core rules. Writes tools/art/mockups/*.html.
"""
from __future__ import annotations

import math

from svgkit import ROOT, write

A = "../../../assets"
T = f"{A}/ui/theme"
H = f"{A}/ui/hud"
I = f"{A}/ui/icons"

CSS = f"""
@font-face {{ font-family: Cinzel; src: url({A}/fonts/cinzel/Cinzel-Variable.ttf); font-weight: 400 900; }}
@font-face {{ font-family: Atkinson; src: url({A}/fonts/atkinson_hyperlegible/AtkinsonHyperlegible-Regular.ttf); font-weight: 400; }}
@font-face {{ font-family: Atkinson; src: url({A}/fonts/atkinson_hyperlegible/AtkinsonHyperlegible-Bold.ttf); font-weight: 700; }}
* {{ box-sizing: border-box; }}
body {{ margin: 0; width: 1920px; height: 1080px; overflow: hidden; position: relative; background: #0E1420;
  font-family: Atkinson; font-size: 22px; color: #E6E0D2; }}
.bg {{ position: absolute; left: -64px; top: -36px; width: 2048px; height: 1152px; }}
.dim {{ position: absolute; inset: 0; background: radial-gradient(ellipse at 50% 45%, rgba(9,12,20,.62), rgba(5,7,12,.9)); }}
.abs {{ position: absolute; }}
.panel {{ border-style: solid; border-width: 32px; border-image: url({T}/panel.svg) 32 fill stretch; padding: 0 4px; }}
.slot {{ border-style: solid; border-width: 22px; border-image: url({T}/slot_frame.svg) 22 fill stretch; }}
.tip {{ border-style: solid; border-width: 12px; border-image: url({T}/tooltip.svg) 12 fill stretch; padding: 2px 6px; }}
.btn {{ display: inline-flex; align-items: center; justify-content: center; height: 60px; padding: 0 10px 4px;
  border-style: solid; border-width: 18px; border-image: url({T}/button_normal.svg) 18 fill stretch;
  font-family: Atkinson; font-weight: 700; font-size: 24px; color: #E6E0D2; text-shadow: 0 0 3px #0E1420, 0 2px 0 #0E1420; position: relative; white-space: nowrap; }}
.btn.title {{ font-family: Cinzel; font-weight: 700; font-size: 32px; height: 76px; }}
.btn.hover {{ border-image-source: url({T}/button_hover.svg); color: #FFF6E2; }}
.btn.pressed {{ border-image-source: url({T}/button_pressed.svg); color: #D9B98A; padding: 4px 10px 0; }}
.btn.disabled {{ border-image-source: url({T}/button_disabled.svg); border-image-repeat: round; color: #8F897C; text-shadow: none; }}
.focus::after {{ content: ""; position: absolute; inset: -22px; border-style: solid; border-width: 16px;
  border-image: url({T}/focus_brackets.svg) 16 stretch; pointer-events: none; }}
.field {{ height: 52px; border-style: solid; border-width: 10px; border-image: url({T}/line_edit_normal.svg) 10 fill stretch;
  padding: 0 6px; display: flex; align-items: center; color: #E6E0D2; }}
.field.focused {{ border-image-source: url({T}/line_edit_focus.svg); }}
.field .ph {{ color: #8F897C; }}
h1, .h1 {{ font-family: Cinzel; font-weight: 700; font-size: 56px; color: #E8CB86; margin: 0;
  text-shadow: 0 0 6px #0E1420, 0 3px 0 #0E1420; letter-spacing: 1px; }}
h2, .h2 {{ font-family: Cinzel; font-weight: 700; font-size: 34px; color: #E8CB86; margin: 0 0 10px; text-shadow: 0 2px 0 #0E1420; }}
h3, .h3 {{ font-family: Cinzel; font-weight: 700; font-size: 24px; color: #D9B98A; margin: 0 0 6px; }}
.dimtxt {{ color: #8F897C; font-size: 18px; }}
.rules {{ font-size: 20px; line-height: 1.35; }}
.sep {{ height: 2px; background: #5E4720; margin: 12px 0; }}
.tabs {{ display: flex; align-items: flex-end; gap: 2px; }}
.tab {{ border-style: solid; border-width: 14px 14px 6px; border-image: url({T}/tab_unselected.svg) 14 14 6 fill stretch;
  font-family: Cinzel; font-weight: 700; font-size: 22px; color: #8F897C; padding: 0 8px 2px; height: 52px; display: flex; align-items: center; }}
.tab.sel {{ border-image: url({T}/tab_selected.svg) 12 14 6 fill stretch; border-width: 12px 14px 6px; color: #FFF6E2; height: 58px; }}
.tab.hov {{ border-image-source: url({T}/tab_hover.svg); color: #E6E0D2; }}
.check {{ display: flex; align-items: center; gap: 12px; margin: 10px 0; }}
.check img {{ width: 32px; height: 32px; }}
.slider {{ position: relative; height: 32px; width: 100%; }}
.slider .track {{ position: absolute; left: 0; right: 0; top: 9px; height: 14px; border-style: solid; border-width: 0 8px;
  border-image: url({T}/slider_track.svg) 0 8 fill stretch; }}
.slider .fill {{ position: absolute; left: 0; top: 9px; height: 14px; border-style: solid; border-width: 0 8px;
  border-image: url({T}/slider_fill.svg) 0 8 fill stretch; }}
.slider img {{ position: absolute; top: 0; width: 32px; height: 32px; margin-left: -16px; }}
.row {{ display: flex; align-items: center; gap: 14px; }}
.col {{ display: flex; flex-direction: column; gap: 12px; }}
.prompt {{ display: inline-flex; align-items: center; gap: 8px; color: #E6E0D2; font-size: 20px; }}
.key {{ display: inline-flex; min-width: 34px; height: 34px; padding: 0 8px; align-items: center; justify-content: center;
  border: 2px solid #B08D46; border-radius: 6px; background: #17131D; font-weight: 700; font-size: 18px; }}
.badge {{ display: inline-block; padding: 1px 8px; border-radius: 4px; background: #3A2B14; border: 1.5px solid #B08D46;
  font-size: 16px; font-weight: 700; color: #E8CB86; }}
.scroll {{ position: absolute; right: 6px; width: 16px; border-style: solid; border-width: 10px 0;
  border-image: url({T}/scroll_track_v.svg) 10 0 fill stretch; }}
.scroll .grab {{ position: absolute; left: 0; width: 16px; border-style: solid; border-width: 10px 0;
  border-image: url({T}/scroll_grabber_v.svg) 10 0 fill stretch; }}
"""


def page(body: str, bg: bool = True, extra_css: str = "") -> str:
    layers = ""
    if bg:
        layers = "".join(f'<img class="bg" src="{A}/ui/title/title_bg_{n}.svg">' for n in ("sky", "far", "mid", "fog", "canal", "near"))
        layers += '<div class="dim"></div>'
    return (f"<!DOCTYPE html><html><head><meta charset='utf-8'><style>{CSS}{extra_css}</style></head>"
            f"<body>{layers}{body}</body></html>")


def footer(prompts: list[tuple[str, str]], right: str = "") -> str:
    p = "".join(f'<span class="prompt"><span class="key">{k}</span>{t}</span>' for k, t in prompts)
    return (f'<div class="abs row" style="left:64px;bottom:34px;gap:34px">{p}</div>'
            f'<div class="abs dimtxt" style="right:64px;bottom:40px">{right}</div>')


def header(title: str, sub: str = "") -> str:
    logo = f'<img class="abs" src="{A}/ui/logo/bell_and_brine_logo.svg" style="right:56px;top:30px;height:96px">'
    s = f'<div class="dimtxt" style="margin-top:4px;font-size:20px">{sub}</div>' if sub else ""
    return f'<div class="abs" style="left:64px;top:44px"><h1>{title}</h1>{s}</div>{logo}'


def check(on: bool, label: str, disabled: bool = False, note: str = "") -> str:
    icon = f"checkbox_{'on' if on else 'off'}{'_disabled' if disabled else ''}.svg"
    col = "#8F897C" if disabled else "#E6E0D2"
    n = f'<span class="dimtxt">{note}</span>' if note else ""
    return f'<div class="check"><img src="{T}/{icon}"><span style="color:{col}">{label}</span>{n}</div>'


def slider(frac: float, label: str, value: str, hover: bool = False) -> str:
    g = "slider_grabber_hover" if hover else "slider_grabber"
    return (f'<div class="row" style="margin:12px 0"><span style="width:200px;flex:none">{label}</span>'
            f'<div class="slider" style="flex:1"><div class="track"></div><div class="fill" style="width:{frac * 100:.0f}%"></div>'
            f'<img src="{T}/{g}.svg" style="left:{frac * 100:.0f}%"></div><span style="width:80px;text-align:right">{value}</span></div>')


RINGS = [("#FBFFCE", "dot"), ("#BAE810", "cross"), ("#A4E0F5", "diamond"), ("#3E8AA8", "bar"), ("#CFA780", "chevron"), ("#A4596F", "star")]


def player_badge(n: int, size: int = 56) -> str:
    """Ring colour, shape mark and number for player slot n (art guide 4.5)."""
    col, mark = RINGS[n - 1]
    key = n in (4, 6)
    ring = (f'<circle cx="28" cy="28" r="23" fill="none" stroke="#E6E0D2" stroke-width="16"/>' if key else "")
    ring += (f'<circle cx="28" cy="28" r="23" fill="none" stroke="#0E1420" stroke-width="12"/>'
             f'<circle cx="28" cy="28" r="23" fill="none" stroke="{col}" stroke-width="8"/>')
    svg = (f'<svg width="{size}" height="{size}" viewBox="0 0 56 56" style="overflow:visible">{ring}'
           f'<circle cx="28" cy="28" r="17" fill="#0E1420"/></svg>')
    mk = (f'<div style="position:absolute;left:{size / 2 - 13}px;top:{size / 2 - 13}px;width:26px;height:26px;'
          f'background:{col};-webkit-mask:url({I}/player_mark_{mark}.svg) center/contain no-repeat"></div>')
    key_img = f'<img src="{I}/player_mark_{mark}.svg" style="position:absolute;left:{size / 2 - 13}px;top:{size / 2 - 13}px;width:26px;height:26px;filter:brightness(0)">'
    num = (f'<div style="position:absolute;right:-8px;bottom:-6px;background:#0E1420;border:2px solid {col};border-radius:50%;'
           f'width:24px;height:24px;font-size:15px;font-weight:700;display:flex;align-items:center;justify-content:center">{n}</div>')
    return f'<div style="position:relative;width:{size}px;height:{size}px;flex:none">{svg}{key_img}{mk}{num}</div>'


def el(name: str, size: int = 28) -> str:
    return f'<img src="{I}/element_{name}.svg" style="width:{size}px;height:{size}px;vertical-align:middle">'


# ------------------------------------------------------------------ title (in-engine shot is the main mockup)

# ------------------------------------------------------------------ play menu

def play_menu() -> str:
    slots = ""
    for i, (name, info, focus) in enumerate((("Slot 1", "Night 3 of 7 · Fathom 2 · 4 classes unlocked", True),
                                              ("Slot 2", "Night 1 of 7 · Fathom 0", False),
                                              ("Slot 3", "Empty", False))):
        cls = "btn hover focus" if focus else "btn"
        slots += (f'<div class="{cls}" style="width:100%;height:84px;justify-content:space-between;padding:0 12px 4px">'
                  f'<span style="font-family:Cinzel;font-size:26px">{name}</span><span style="font-weight:400;font-size:19px">{info}</span></div>')
    recent = "".join(f'<div class="row dimtxt" style="justify-content:space-between;font-size:19px;margin:6px 0"><span>{a}</span><span>{t}</span></div>'
                     for a, t in (("192.168.1.24:24565", "today"), ("10.0.0.7:24565", "yesterday"), ("brine.example.net:24565", "3 days ago")))
    body = header("Play", "Choose how to face the night") + f"""
<div class="abs panel" style="left:64px;top:190px;width:880px;height:780px">
  <h2>Campaign</h2><div class="dimtxt" style="margin-bottom:14px">Pick a save slot, then a night on the city map. Each night opens with a short story (skippable).</div>
  <div class="col" style="gap:20px">{slots}</div>
  <div class="sep" style="margin:26px 0"></div>
  <h2>Endless: The Long Night</h2>
  <div class="row" style="justify-content:space-between"><span class="rules">Generated waves until the party falls.</span><span class="badge">Best wave 14</span></div>
  <div style="margin-top:18px" class="btn">Start the Long Night</div>
</div>
<div class="abs panel" style="left:976px;top:190px;width:880px;height:370px">
  <h2>Host</h2>
  <div class="row" style="margin-bottom:14px"><div class="tabs"><div class="tab sel">Campaign</div><div class="tab">Endless</div></div></div>
  <div class="rules">Share this address with your friends:</div>
  <div class="row" style="margin:10px 0 18px"><div class="field" style="width:420px;font-size:26px;font-weight:700">192.168.1.24 : 24565</div><div class="btn">Copy</div></div>
  <div class="btn" style="width:260px">Open lobby</div>
</div>
<div class="abs panel" style="left:976px;top:584px;width:880px;height:386px">
  <h2>Join by IP</h2>
  <div class="row"><div class="field focused" style="flex:1">10.0.0.7<span style="color:#D9B98A">|</span><span class="ph">&nbsp;: port</span></div><div class="btn pressed">Join</div></div>
  <div class="tip row" style="margin:14px 0 8px;gap:10px"><span style="font-weight:700;color:#FFF6E2">✕ Could not join:</span><span>host is full (6 of 6 players).</span></div>
  <div class="dimtxt" style="margin-top:8px">Last addresses</div>{recent}
</div>
""" + footer([("Enter", "Select"), ("Esc", "Back"), ("F1", "Codex")], "Solo play: Host with no one else, straight to the lobby")
    return page(body)


# ------------------------------------------------------------------ lobby

def lobby() -> str:
    players = [("Stan (host)", "Kitchen Witch", "—", True), ("Mira", "Lamplighter", "38 ms", True), ("Odo", "Stoker", "52 ms", False),
               ("Wren", "Notary of the Deep", "61 ms", True), ("Pell", "Kitchen Witch", "44 ms", True), (None, None, None, None)]
    rows = ""
    for i, (name, cls, ping, ready) in enumerate(players, start=1):
        if name is None:
            rows += (f'<div class="slot row" style="height:96px;margin-bottom:12px;opacity:.65">{player_badge(i)}'
                     f'<span class="dimtxt" style="font-size:20px">Open slot: waiting for a player…</span></div>')
            continue
        rd = (f'<span class="row" style="gap:8px"><img src="{T}/checkbox_on.svg" width="28">Ready</span>' if ready else
              f'<span class="row dimtxt" style="gap:8px;font-size:20px"><img src="{T}/checkbox_off.svg" width="28">Not ready</span>')
        kick = '<span class="dimtxt" style="font-size:16px;margin-left:10px">Kick</span>' if i > 1 else ""
        rows += (f'<div class="slot row" style="height:96px;margin-bottom:12px;justify-content:space-between">'
                 f'<div class="row">{player_badge(i)}<div><div style="font-weight:700">{name}</div>'
                 f'<div class="dimtxt">{cls}{" · Boon: Second Breakfast" if i == 2 else ""}{" · Burden: Brittle Dice" if i == 3 else ""}</div></div></div>'
                 f'<div class="row" style="gap:20px"><span class="dimtxt">{ping}</span>{rd}{kick}</div></div>')
    fathom = "".join(f'<div style="width:46px;height:46px;display:flex;align-items:center;justify-content:center;font-weight:700;'
                     f'border:{"3px solid #E8CB86;background:#3A2B14" if n == 3 else "2px solid #5E4720;background:#0F0D12"};border-radius:6px;'
                     f'{"color:#FFF6E2" if n == 3 else "color:#8F897C"}">{n}</div>' for n in range(9))
    body = header("Lobby", "Campaign · Night 3 · hosted at 192.168.1.24:24565") + f"""
<div class="abs panel" style="left:64px;top:190px;width:860px;height:780px">
  <h2>Party · 5 of 6</h2>{rows}
</div>
<div class="abs panel" style="left:952px;top:190px;width:904px;height:520px">
  <h2>Difficulty <span class="dimtxt" style="font-family:Atkinson;font-size:18px">(host sets, everyone sees)</span></h2>
  <div class="row" style="justify-content:space-between"><h3 style="margin:0">Fathom</h3><span class="dimtxt">Suggested 2 from average Renown · rewards ×1.30</span></div>
  <div class="row" style="gap:8px;margin:10px 0 18px">{fathom}</div>
  <div class="row" style="align-items:flex-start;gap:40px">
    <div style="flex:1"><h3>Omens (harder)</h3>{check(True, "Restless Tide", note="+20%")}{check(False, "Iron Rain", note="+20%")}{check(False, "Choir at Dusk", note="+20%")}</div>
    <div style="flex:1"><h3>Easings (gentler)</h3>{check(True, "Steady Clock (80% speed)", note="−20%")}{check(False, "Thick Walls", note="−20%")}{check(False, "Warm Hearths", note="−20%")}</div>
  </div>
</div>
<div class="abs panel" style="left:952px;top:730px;width:440px;height:240px">
  <h3>Scaling for 5 players</h3>
  <div class="rules">Threat ×1.40 per hero<br>Elites 2 · Wellsprings 4<br><span class="dimtxt">Core rules section 11</span></div>
</div>
<div class="abs panel" style="left:1412px;top:730px;width:444px;height:240px">
  <h3>Chat</h3>
  <div class="dimtxt" style="font-size:18px">Mira: lamps on the bridge again?</div>
  <div class="dimtxt" style="font-size:18px">Odo: give me a sec, changing Burden</div>
  <div class="field" style="margin-top:10px;height:46px"><span class="ph">Say something…</span></div>
</div>
""" + footer([("Space", "Ready"), ("Tab", "Next panel"), ("Esc", "Leave lobby")]) + f"""
<div class="abs row" style="right:64px;bottom:22px;gap:18px">
  {check(True, "Allow pause requests")}<div class="btn" style="width:200px">Ready</div><div class="btn disabled" style="width:320px">Start (4 of 5 ready)</div>
</div>"""
    return page(body)


# ------------------------------------------------------------------ class select

CLASSES = [
    ("Kitchen Witch", "tri", ["milk", "cheese", "ferment"], True, 2),
    ("Lamplighter", "pole", ["gaslight", "steam"], True, 1),
    ("Lockkeeper", "box", ["brine", "rust"], True, 0),
    ("Notary of the Deep", "column", ["ink", "brine"], True, 1),
    ("Bellringer", "dome", ["milk", "gaslight"], True, 0),
    ("Stoker", "big", ["steam", "rust"], True, 1),
    ("Affineur", "wheel", ["cheese", "brine"], False, 0),
    ("Scrap Shepherd", "crook", ["rust", "steam"], False, 0),
    ("Underwriter", "invtri", ["ink"], False, 0),
    ("The Half-Drowned", "lean", ["ink", "ferment"], False, 0),
]


def silhouette(kind: str, fill: str) -> str:
    """Flat primary-shape placeholders from docs/art/class-visuals.md (no painted art yet)."""
    head = f'<circle cx="60" cy="38" r="12" fill="{fill}"/>'
    shapes = {
        "tri": f'<path d="M 60 6 L 72 30 L 48 30 Z" fill="{fill}"/>{head}<path d="M 60 48 L 96 132 L 24 132 Z" fill="{fill}"/><rect x="82" y="60" width="34" height="5" fill="{fill}"/>',
        "pole": f'{head}<rect x="50" y="50" width="20" height="82" fill="{fill}"/><rect x="88" y="4" width="5" height="128" fill="{fill}"/><circle cx="90" cy="6" r="7" fill="{fill}"/>',
        "box": f'{head}<rect x="34" y="50" width="52" height="82" fill="{fill}"/><path d="M 80 54 L 108 26 L 112 30 L 86 58 Z M 104 24 L 114 34" stroke="{fill}" stroke-width="8" fill="{fill}"/>',
        "column": f'{head}<rect x="50" y="50" width="20" height="70" fill="{fill}"/><path d="M 30 132 L 90 132 L 76 118 L 44 118 Z" fill="{fill}"/><path d="M 70 54 Q 100 0 30 10" stroke="{fill}" stroke-width="7" fill="none"/>',
        "dome": f'<path d="M 30 36 Q 60 -4 90 36 Z" fill="{fill}"/><rect x="30" y="34" width="60" height="5" fill="{fill}"/><circle cx="60" cy="56" r="11" fill="{fill}"/><rect x="46" y="68" width="28" height="64" fill="{fill}"/>',
        "big": f'<circle cx="56" cy="30" r="13" fill="{fill}"/><path d="M 22 44 L 98 44 L 90 132 L 30 132 Z" fill="{fill}"/><rect x="82" y="6" width="16" height="40" fill="{fill}"/>',
        "wheel": f'<circle cx="54" cy="52" r="12" fill="{fill}"/><rect x="36" y="64" width="40" height="68" fill="{fill}"/><circle cx="92" cy="96" r="24" fill="{fill}"/>',
        "crook": f'<circle cx="54" cy="42" r="12" fill="{fill}"/><ellipse cx="54" cy="74" rx="30" ry="18" fill="{fill}"/><rect x="40" y="80" width="28" height="52" fill="{fill}"/><path d="M 20 132 L 96 20 Q 110 6 104 26" stroke="{fill}" stroke-width="6" fill="none"/><ellipse cx="96" cy="124" rx="14" ry="9" fill="{fill}"/>',
        "invtri": f'{head}<path d="M 24 50 L 96 50 L 66 104 L 54 104 Z" fill="{fill}"/><rect x="52" y="100" width="6" height="32" fill="{fill}"/><rect x="62" y="100" width="6" height="32" fill="{fill}"/><rect x="36" y="66" width="48" height="6" fill="{fill}"/>',
        "lean": f'<circle cx="52" cy="38" r="12" fill="{fill}"/><path d="M 40 50 L 66 50 L 74 132 L 40 132 Z" fill="{fill}" transform="rotate(8 60 90)"/><path d="M 70 60 Q 108 70 100 120 Q 96 132 88 120 Q 96 90 68 80 Z" fill="{fill}"/>',
    }
    return f'<svg width="120" height="136" viewBox="0 0 120 136">{shapes[kind]}</svg>'


def class_select() -> str:
    tiles = ""
    for i, (name, kind, els, unlocked, count) in enumerate(CLASSES):
        sel = i == 0
        fill = "#B08D46" if unlocked else "#2B2830"
        cls = "slot focus" if sel else "slot"
        outline = 'outline:3px solid #D9B98A;outline-offset:-10px;' if sel else ""
        cnt = f'<span class="badge" style="position:absolute;right:16px;top:14px">×{count}</span>' if count else ""
        lock = "" if unlocked else f'<img src="{I}/codex_lock.svg" style="position:absolute;left:16px;top:14px;width:30px">'
        label = name if unlocked else "???"
        hint = "" if unlocked else '<div class="dimtxt" style="font-size:16px;text-align:center">Unlocks at 40 Renown</div>'
        pips = "".join(el(e, 24) for e in els) if unlocked else ""
        tiles += (f'<div class="{cls}" style="position:relative;width:236px;height:330px;{outline}display:flex;flex-direction:column;align-items:center;'
                  f'justify-content:space-between;padding:6px 0">{cnt}{lock}{silhouette(kind, fill)}'
                  f'<div style="text-align:center;font-family:Cinzel;font-weight:700;font-size:21px;color:{"#E6E0D2" if unlocked else "#8F897C"};line-height:1.1">{label}</div>'
                  f'<div class="row" style="gap:6px;min-height:26px">{pips}</div>{hint}</div>')
    body = header("Choose your trade", "Two players may pick the same class") + f"""
<div class="abs" style="left:64px;top:186px;width:1280px;display:flex;flex-wrap:wrap;gap:18px 20px">{tiles}</div>
<div class="abs panel" style="left:1370px;top:186px;width:486px;height:790px">
  <h2 style="margin-bottom:2px">Kitchen Witch</h2>
  <div class="dimtxt" style="font-style:italic;font-size:18px;margin-bottom:10px">"Nobody fights well on an empty stomach."</div>
  <div class="rules">Support: sustain and buffs</div>
  <div class="row" style="margin:8px 0">{el("milk")} Milk {el("cheese")} Cheese {el("ferment")} Ferment</div>
  <div class="sep"></div>
  <div class="rules"><b>HP</b> 22 &nbsp;·&nbsp; <b>Hand</b> 5 slots &nbsp;·&nbsp; <b>Keepsake</b> Simmer</div>
  <div class="rules" style="margin-top:8px"><b>Dice</b> Pantry: Moon d12 ×3 (Milk, Cheese, Ferment), 5 s</div>
  <div class="rules" style="margin-top:8px"><b>Trait, Larder:</b> your Tray holds 8 faces instead of 6.</div>
  <div class="sep"></div>
  <h3>Signature cards</h3>
  <div class="row" style="gap:10px">
    <div style="text-align:center"><img src="{H}/card_frame_arts.svg" width="120"><div style="font-size:17px">Ladle Lob</div></div>
    <div style="text-align:center"><img src="{H}/card_frame_rites.svg" width="120"><div style="font-size:17px">Simmer</div></div>
    <div style="text-align:center"><img src="{H}/card_frame_calls.svg" width="120"><div style="font-size:17px">Three-Course</div></div>
  </div>
  <div class="btn hover" style="width:100%;margin-top:26px">Confirm Kitchen Witch</div>
</div>
""" + footer([("Arrows", "Browse"), ("Enter", "Confirm"), ("F1", "Codex entry"), ("Esc", "Back")])
    return page(body)


# ------------------------------------------------------------------ deck view, reward pick, Workshop, night summary

def card_row(name, cat, n, cd, dps, sel=False):
    style = "outline:3px solid #D9B98A;outline-offset:2px;" if sel else ""
    return (f'<div class="row" style="justify-content:space-between;padding:8px 12px;margin:4px 0;background:#0F0D12;border:1.5px solid #3A2B14;{style}">'
            f'<span class="row" style="gap:10px"><img src="{H}/card_frame_{cat}.svg" height="34">{name}</span>'
            f'<span class="row" style="gap:28px"><span>×{n}</span><span style="width:64px;text-align:right">{cd}</span>'
            f'<span class="dimtxt" style="width:74px;text-align:right">{dps}</span></span></div>')


def deck_list(sel: str = "") -> str:
    arts = (card_row("Ladle Lob", "arts", 2, "3.0 s", "0.67", sel == "Ladle Lob") + card_row("Jab", "arts", 2, "2.5 s", "0.80", sel == "Jab")
            + card_row("Lunge", "arts", 1, "3.5 s", "0.57"))
    rites = card_row("Brace", "rites", 1, "6.0 s", "—")
    calls = card_row("Three-Course Supper", "calls", 2, "12.0 s", "0.50") + card_row("Brass Hound", "calls", 1, "8.0 s", "0.38")
    return (f'''<div class="row" style="justify-content:space-between"><h2>Kitchen Witch deck</h2><span class="badge">9 cards · limits 8 to 20</span></div>
  <div class="row" style="gap:12px;margin-bottom:8px">
    {''.join(f'<img src="{H}/hand_slot_frame.svg" height="54">' for _ in range(4))}<img src="{H}/hand_slot_frame_keepsake.svg" height="60">
    <span class="rules" style="margin-left:10px">Hand 5 slots, 1 keepsake (Simmer)</span></div>
  <div class="row dimtxt" style="justify-content:flex-end;gap:28px;font-size:16px;padding-right:12px"><span>count</span><span>cooldown</span><span>dmg/s of cd</span></div>
  <h3>Arts</h3>{arts}<h3 style="margin-top:12px">Rites</h3>{rites}<h3 style="margin-top:12px">Calls</h3>{calls}''')


def deck_view() -> str:
    odds = "".join(f'<div class="row" style="justify-content:space-between;margin:6px 0"><span>{a}</span><span class="dimtxt">{b}</span></div>'
                   for a, b in (("Pips 1 or 2", "50%"), ("Motion (tap: Step 1 hex)", "25%"), ("Ward (tap: gain 2 Ward)", "25%")))
    body = header("Deck view", "Before fight 3 · read only during a fight") + f"""
<div class="abs panel" style="left:64px;top:190px;width:1000px;height:780px">{deck_list("Ladle Lob")}
  <div class="scroll" style="top:110px;height:560px;right:-26px"><div class="grab" style="top:30px;height:220px"></div></div></div>
<div class="abs panel" style="left:1092px;top:190px;width:764px;height:430px">
  <h2>Ladle Lob</h2>
  <div class="row" style="gap:20px;align-items:flex-start"><img src="{H}/card_frame_arts.svg" width="150">
  <div class="rules">Arts · cooldown 3.0 s · range 3<br>2 damage. Up to two [E] sockets: applies each element in turn. If the two form a combo, the combo fires.<br>
  <span class="badge" style="margin-top:10px">Codex entry</span> <span class="badge">Combos: Fondue, Curdle</span></div></div></div>
<div class="abs panel" style="left:1092px;top:640px;width:764px;height:330px">
  <h2>Satchel</h2><div class="rules">Cog d4 ×2, cooldown 4 s</div>{odds}</div>
""" + footer([("Arrows", "Browse"), ("F1", "Codex entry"), ("Enter", "Continue to fight"), ("Esc", "Back")])
    return page(body)


def reward_pick() -> str:
    offers = [("arts", "Fish-Hook Throw", "Arts · 3.5 s", "avg cooldown −0.2 s", "Party combo: Salt Crust with Wren (Brine)", True),
              ("rites", "Rising Dough", "Rites · 8.0 s", "avg cooldown +0.3 s", "", False),
              ("calls", "Pot Golem", "Calls · 12.0 s", "avg cooldown +0.6 s", "", False)]
    cards = ""
    for cat, name, meta, delta, tag, sel in offers:
        cls = "slot focus" if sel else "slot"
        ol = "outline:3px solid #D9B98A;outline-offset:-10px;" if sel else ""
        t = f'<div class="tip" style="margin-top:8px;font-size:17px">★ {tag}</div>' if tag else '<div style="height:52px"></div>'
        cards += (f'<div class="{cls}" style="width:380px;height:560px;{ol};display:flex;flex-direction:column;align-items:center;padding:10px 0;position:relative">'
                  f'<img src="{H}/card_frame_{cat}.svg" width="220"><h3 style="margin-top:10px">{name}</h3>'
                  f'<div class="rules">{meta}</div><div class="dimtxt">{delta}</div>{t}</div>')
    dice = "".join(
        f'<div class="slot" style="width:400px;height:150px"><div class="row" style="justify-content:space-between"><h3 style="margin:0">{n}</h3>'
        f'<span class="dimtxt">{c}</span></div><div class="rules" style="font-size:18px">{o}</div></div>'
        for n, c, o in (("Copper d8 (Brine)", "vs Cog d4", "Essence 25% · Crack 12.5% · 1.25 pips"), ("Brass d6 (Milk)", "vs Cog d4", "Essence 16.7% · Ward 16.7% · 1.0 pips")))
    strip = "".join(f'<div class="row" style="gap:8px">{player_badge(n, 40)}<span class="dimtxt" style="font-size:17px">{t}</span></div>'
                    for n, t in ((1, "choosing"), (2, "done"), (3, "done"), (4, "choosing"), (5, "done")))
    body = header("Choose a reward", "After fight 2 of Night 3") + f"""
<div class="abs row" style="left:64px;top:190px;gap:30px">{cards}</div>
<div class="abs panel" style="left:1330px;top:190px;width:526px;height:560px">
  <h2>Or a Satchel die</h2><div class="dimtxt" style="margin-bottom:12px">Swaps into your Satchel group, face odds against the current one</div>
  <div class="col">{dice}</div></div>
<div class="abs row" style="left:64px;top:790px;gap:30px">{strip}</div>
<div class="abs row" style="right:64px;top:780px;gap:18px"><div class="btn" style="width:200px">Skip</div><div class="btn hover" style="width:300px">Take Fish-Hook Throw</div></div>
""" + footer([("Arrows", "Browse"), ("Enter", "Take"), ("F1", "Codex entry")], "Each player picks on their own screen")
    return page(body)


def workshop() -> str:
    body = header("Workshop", "After fight 2 · remove one card or upgrade one card") + f"""
<div class="abs panel" style="left:64px;top:190px;width:900px;height:780px">{deck_list("Jab")}</div>
<div class="abs panel" style="left:992px;top:190px;width:864px;height:780px">
  <div class="tabs" style="margin:-8px 0 16px"><div class="tab">Remove</div><div class="tab sel">Upgrade</div></div>
  <h2>Upgrade Jab</h2>
  <div class="row" style="gap:30px;align-items:flex-start;justify-content:center;margin-top:10px">
    <div style="text-align:center"><div class="dimtxt">Before</div><img src="{H}/card_frame_arts.svg" width="230">
      <div class="rules">2 damage, range 1<br>Cooldown 2.5 s</div></div>
    <div style="font-family:Cinzel;font-size:64px;color:#E8CB86;margin-top:130px">›</div>
    <div style="text-align:center"><div class="dimtxt">After</div><img src="{H}/card_frame_arts.svg" width="230" style="outline:3px solid #D9B98A;outline-offset:3px">
      <div class="rules"><b style="color:#FFF6E2">3 damage</b>, range 1<br>Cooldown 2.5 s</div></div>
  </div>
  <div class="tip" style="margin-top:22px"><span class="rules">Remove is blocked at the minimum of 8 cards. This deck has 9, so one removal is allowed.</span></div>
  <div class="row" style="gap:18px;margin-top:24px;justify-content:center"><div class="btn" style="width:240px">Cancel</div><div class="btn hover focus" style="width:320px">Upgrade Jab</div></div>
</div>
""" + footer([("Tab", "Remove or Upgrade"), ("Enter", "Confirm"), ("F1", "Codex entry"), ("Esc", "Back")])
    return page(body)


def night_summary() -> str:
    stats = "".join(f'<div class="row" style="justify-content:space-between;margin:8px 0"><span>{a}</span><span style="font-weight:700">{b}</span></div>'
                    for a, b in (("Fights won", "5 of 5"), ("Buildings saved", "11 of 13"), ("Renown earned", "+64")))
    party = "".join(f'<div class="row" style="justify-content:space-between;margin:6px 0"><span>{a}</span><span>{b}</span></div>'
                    for a, b in (("Damage", "2,914"), ("Answers", "38"), ("Volleys", "21"), ("Duets", "17"), ("Turnabouts", "9"), ("Jackpots", "1")))
    unlocks = "".join(f'<div class="slot row" style="height:84px;margin-bottom:10px;gap:14px">{el(e, 34)}<div><b>{n}</b><div class="dimtxt">{k} · Codex link</div></div></div>'
                      for e, n, k in (("brine", "Fish-Hook Throw", "Card"), ("cheese", "Affineur", "Class"), ("ferment", "The Undercroft", "Lore")))
    body = header("Dawn over Lockhaven", "Night 3 won") + f"""
<div class="abs panel" style="left:64px;top:190px;width:580px;height:560px"><h2>The night</h2><div class="rules" style="font-size:24px">{stats}</div></div>
<div class="abs panel" style="left:672px;top:190px;width:580px;height:560px"><h2>Party stats</h2><div class="rules" style="font-size:24px">{party}</div></div>
<div class="abs panel" style="left:1280px;top:190px;width:576px;height:560px"><h2>Unlocked</h2>{unlocks}</div>
<div class="abs row" style="right:64px;top:790px"><div class="btn hover focus" style="width:320px">Back to lobby</div></div>
""" + footer([("Enter", "Continue"), ("F1", "Codex")])
    return page(body)


# ------------------------------------------------------------------ settings

def settings() -> str:
    tabs = "".join(f'<div class="tab{" sel" if t == "Accessibility" else (" hov" if t == "Gameplay" else "")}">{t}</div>'
                   for t in ("Audio", "Video", "Controls", "Accessibility", "Gameplay", "Network"))
    presets = "".join(
        f'<div class="btn{" pressed" if p == "Deuteranopia" else ""}" style="height:56px;font-size:20px">{p}</div>'
        for p in ("Default", "Deuteranopia", "Protanopia", "Tritanopia", "Custom"))
    body = header("Settings") + f"""
<div class="abs" style="left:64px;top:170px;width:1792px"><div class="tabs">{tabs}</div></div>
<div class="abs panel" style="left:64px;top:228px;width:1792px;height:742px">
  <div class="row" style="align-items:flex-start;gap:60px">
    <div style="flex:1.1">
      <h3>Telegraph colours</h3>
      <div class="row" style="gap:10px;flex-wrap:wrap">{presets}</div>
      <div class="row" style="gap:24px;margin:16px 0 6px">
        <div class="row" style="gap:10px"><svg width="60" height="52"><polygon points="30,2 56,15 56,39 30,50 4,39 4,15" fill="#FC6E0A" fill-opacity=".35" stroke="#FC6E0A" stroke-width="3"/>
          <g stroke="#FC6E0A" stroke-width="2" opacity=".9">{"".join(f'<line x1="{x}" y1="50" x2="{x + 30}" y2="2"/>' for x in range(-20, 50, 9))}</g></svg>Aimed: hatch and tether</div>
        <div class="row" style="gap:10px"><svg width="60" height="52"><polygon points="30,2 56,15 56,39 30,50 4,39 4,15" fill="#A861F2" fill-opacity=".3" stroke="#A861F2" stroke-width="3"/>
          <path d="M 30 12 L 38 26 L 30 40 L 22 26 Z M 22 26 L 38 26" stroke="#E6E0D2" stroke-width="2.5" fill="none"/></svg>Marked: rune sigils</div>
      </div>
      {check(True, "Telegraph patterns", True, "always on")}
      {check(True, "Element icons on every status", True, "always on")}
      {check(False, "High-contrast HUD")}
      {check(True, "Subtitles for story intros")}
      {check(False, "Reduced motion")}
    </div>
    <div style="flex:1">
      <h3>Text</h3>
      {slider(0.5, "Text size", "100%", True)}
      {check(False, "Dyslexia-friendly font")}
      {slider(0.33, "UI scale", "100%")}
      <div class="sep"></div>
      <h3>Clock</h3>
      <div class="rules">Steady Clock runs the fight at 80% speed. It is an Easing the host sets in the lobby.</div>
      <div class="btn" style="margin-top:12px">Open lobby difficulty</div>
      <div class="sep"></div>
      <h3>Flashes and shake</h3>
      {slider(0.5, "Screen shake", "50%")}
      {check(True, "Flash reduction")}
    </div>
  </div>
</div>
""" + footer([("Tab", "Next tab"), ("Enter", "Change"), ("R", "Reset tab"), ("Esc", "Back")], "Changes apply at once")
    return page(body)


# ------------------------------------------------------------------ credits

def credits() -> str:
    roles = [("Game director", "Stan"),
             ("Fonts", "Cinzel by Natanael Gama (OFL) · Atkinson Hyperlegible by the Braille Institute (OFL)"),
             ("Engine", "Godot Engine 4.8"), ("Testing", "GUT")]
    rows = "".join(f'<div style="margin-bottom:30px"><div class="h3" style="font-size:26px">{r}</div><div style="font-size:26px">{n}</div></div>' for r, n in roles)
    body = f"""<img class="abs" src="{A}/ui/logo/bell_and_brine_logo.svg" style="left:560px;top:70px;width:800px">
<div class="abs" style="left:360px;top:380px;width:1200px;text-align:center">{rows}</div>""" + footer([("Esc", "Skip")])
    return page(body)


# ------------------------------------------------------------------ codex

def hex_pts(cx, cy, r):
    return " ".join(f"{cx + r * math.cos(math.radians(60 * i - 30)):.1f},{cy + r * math.sin(math.radians(60 * i - 30)):.1f}" for i in range(6))


def intent_diagram() -> str:
    r = 34
    w = r * math.sqrt(3)
    cells = []
    for q in range(-2, 4):
        for row in range(-1, 2):
            x = 60 + q * w + (w / 2 if row % 2 else 0)
            y = 120 + row * r * 1.5
            cells.append((x, y, q, row))
    out = [f'<svg width="430" height="240" viewBox="0 0 430 240">']
    for x, y, q, row in cells:
        hit = row == 0 and q in (1, 2, 3)
        mon = row == 0 and q == 0
        fill = "#FC6E0A" if hit else "#1A202B"
        op = ".35" if hit else "1"
        out.append(f'<polygon points="{hex_pts(x, y, r - 1)}" fill="{fill}" fill-opacity="{op}" stroke="{"#FC6E0A" if hit else "#2A3140"}" stroke-width="{3 if hit else 2}"/>')
        if hit:
            out += [f'<line x1="{x - 30 + k}" y1="{y + 26}" x2="{x - 6 + k}" y2="{y - 26}" stroke="#FC6E0A" stroke-width="2" opacity=".8"/>' for k in range(0, 40, 10)]
        if mon:
            out.append(f'<circle cx="{x}" cy="{y}" r="18" fill="#06100F" stroke="#E5484D" stroke-width="3"/>')
    y0 = 120
    x1 = 60 + w
    out.append(f'<line x1="78" y1="{y0}" x2="{x1 + 2 * w}" y2="{y0}" stroke="#FC6E0A" stroke-width="3"/>')
    out.append(f'<path d="M {x1 + 2 * w + 34} {y0} l -14 -9 l 0 18 z" fill="#FC6E0A"/>')
    out.append(f'<circle cx="{x1 + w}" cy="{y0 - 52}" r="15" fill="#0E1420" stroke="#E6E0D2" stroke-width="2"/>'
               f'<text x="{x1 + w}" y="{y0 - 46}" font-size="17" font-weight="700" fill="#E6E0D2" text-anchor="middle" font-family="Atkinson">1</text>')
    out.append(f'<text x="{x1 + w}" y="{y0 + 8}" font-size="26" font-weight="700" fill="#FFF6E2" text-anchor="middle" font-family="Atkinson" stroke="#0E1420" stroke-width="5" paint-order="stroke">6</text>')
    out.append("</svg>")
    return "".join(out)


def codex() -> str:
    cats = [("Classes", "6 / 10"), ("Cards", "41 / 120"), ("Dice", "6 / 14"), ("Elements and combos", "9 / 21"), ("Enemies", "4 / 9"), ("Lore", "7 / 52")]
    tabs = "".join(
        f'<div class="btn{" pressed" if n == "Enemies" else ""}" style="width:100%;height:66px;justify-content:space-between;padding:0 8px 4px;font-size:21px">'
        f'<span>{n}</span><span class="dimtxt" style="font-size:16px">{c}</span></div>' for n, c in cats)
    enemies = [("Spawnling", "known", False), ("Drowned Citizen", "known", False), ("Lamprey", "known", True), ("Choir Singer", "seen", True),
               ("Bell-Jar Abbess", "seen", False), ("???", "locked", False), ("???", "locked", False), ("???", "locked", False), ("???", "locked", False)]
    blob = '<path d="M 20 100 C 10 60 30 30 60 26 C 92 22 112 52 104 84 C 100 100 112 106 104 112 C 80 100 70 116 56 104 C 44 116 30 102 20 100 Z" fill="{c}"/>'
    grid = ""
    for i, (n, st, new) in enumerate(enemies):
        c = "#4F8A3A" if st == "known" else ("#36503A" if st == "seen" else "#0A090D")
        sel = i == 2
        border = "outline:3px solid #D9B98A;outline-offset:-10px;" if sel else ""
        sil = f'<svg width="96" height="96" viewBox="0 0 120 120">{blob.format(c=c)}' + ('' if st == "locked" else '<circle cx="62" cy="58" r="8" fill="#B6E38F"/>') + '</svg>'
        if st == "locked":
            sil = f'<svg width="96" height="96" viewBox="0 0 120 120">{blob.format(c="#060508")}<path d="M 20 100 C 10 60 30 30 60 26 C 92 22 112 52 104 84" fill="none" stroke="#3B3A3F" stroke-width="2"/></svg>'
        badge = '<span class="badge" style="position:absolute;right:14px;top:12px;font-size:14px">New</span>' if new else ""
        lock = f'<img src="{I}/codex_lock.svg" style="position:absolute;left:14px;top:12px;width:26px">' if st == "locked" else ""
        state = {"known": "", "seen": '<div class="dimtxt" style="font-size:15px">Seen</div>', "locked": '<div class="dimtxt" style="font-size:15px">Trigger Salt Crust in a fight</div>' if i == 5 else '<div class="dimtxt" style="font-size:15px">Reach Night 4</div>'}[st]
        grid += (f'<div class="slot{" focus" if sel else ""}" style="position:relative;width:196px;height:200px;{border}display:flex;flex-direction:column;align-items:center;justify-content:center;text-align:center">'
                 f'{badge}{lock}{sil}<div style="font-weight:700;font-size:19px;color:{"#8F897C" if st == "locked" else "#E6E0D2"}">{n}</div>{state}</div>')
    body = header("Codex", "Enemies and telegraphs") + f"""
<div class="abs col" style="left:64px;top:190px;width:330px;gap:14px">{tabs}</div>
<div class="abs panel" style="left:416px;top:190px;width:720px;height:780px">
  <div class="row" style="gap:12px"><div class="field" style="flex:1"><span class="ph">Search: names, rules text, keywords ("push", "Lulled")</span></div></div>
  <div class="row" style="gap:10px;margin:12px 0 14px;flex-wrap:wrap">
    <span class="badge">Tier: all</span><span class="badge">Canal-born</span><span class="badge">Speed: all</span><span class="badge">Anchor: Aimed</span><span class="dimtxt" style="font-size:16px">Sort: name</span></div>
  <div style="display:flex;flex-wrap:wrap;gap:12px">{grid}</div>
</div>
<div class="abs panel" style="left:1158px;top:190px;width:698px;height:780px">
  <div class="row" style="justify-content:space-between"><h2 style="margin:0">Lamprey</h2><span class="badge">Standard · Canal-born</span></div>
  <div class="rules dimtxt" style="margin:4px 0 10px">HP 14 · Threat 3 · moves 2 along canals</div>
  <h3>Intent: Bite Line</h3>
  {intent_diagram()}
  <div class="rules">Aimed, line of 3, <b>6 damage</b>, push 1. Resolves on the next Bell. The tether shows it is Aimed: push or rotate the Lamprey and the attack moves with it.</div>
  <div class="sep"></div>
  <h3>How to answer it</h3>
  <div class="rules">Push it so the line misses every hero, rotate it with Blotted, delay it with Lulled, or kill it first. Turn it towards another monster for a Turnabout.</div>
  <div class="row" style="gap:16px;margin-top:16px"><span class="badge">Telegraphs page</span><span class="badge">Lulled (Milk)</span><span class="badge">Blotted (Ink)</span></div>
</div>
""" + footer([("Tab", "Category"), ("Arrows", "Browse"), ("Right", "Into entry"), ("Esc", "Back along links")])
    return page(body)


# ------------------------------------------------------------------ fight HUD

def board() -> str:
    """Dark placeholder hex board with a hero, two monsters and their telegraphs."""
    r = 74
    w = r * math.sqrt(3)
    out = ['<svg class="abs" style="left:0;top:0" width="1920" height="1080">']
    for row in range(-1, 10):
        for q in range(-1, 15):
            x = q * w + (w / 2 if row % 2 else 0) + 40
            y = row * r * 1.5 + 30
            canal = row in (2, 3)
            out.append(f'<polygon points="{hex_pts(x, y, r - 1.5)}" fill="{"#11303A" if canal else "#232A36"}" stroke="#171C26" stroke-width="3"/>')
    out.append("</svg>")
    return "".join(out)


def hud() -> str:
    r = 74
    w = r * math.sqrt(3)

    def hx(q, row):
        return q * w + (w / 2 if row % 2 else 0) + 40, row * r * 1.5 + 30

    tel = ['<svg class="abs" style="left:0;top:0" width="1920" height="1080">']
    # aimed intent from the Lamprey at (7,3) towards the hero: hexes (6,4),(5,4),(4,4) style line
    for q, row in ((6, 4), (5, 4), (4, 4)):
        x, y = hx(q, row)
        tel.append(f'<polygon points="{hex_pts(x, y, r - 5)}" fill="#FC6E0A" fill-opacity=".33" stroke="#FC6E0A" stroke-width="3"/>')
        tel += [f'<line x1="{x - 50 + k}" y1="{y + 50}" x2="{x - 10 + k}" y2="{y - 50}" stroke="#FC6E0A" stroke-width="2" opacity=".7"/>' for k in range(0, 70, 14)]
    mx, my = hx(7, 3)
    ex, ey = hx(4, 4)
    tel.append(f'<line x1="{mx}" y1="{my}" x2="{ex}" y2="{ey}" stroke="#FC6E0A" stroke-width="3"/>')
    bx, by = hx(5, 4)
    tel.append(f'<circle cx="{bx}" cy="{by - 52}" r="16" fill="#0E1420" stroke="#E6E0D2" stroke-width="2"/><text x="{bx}" y="{by - 46}" font-size="18" font-weight="700" fill="#E6E0D2" text-anchor="middle" font-family="Atkinson">1</text>')
    tel.append(f'<circle cx="{bx + 58}" cy="{by - 52}" r="14" fill="none" stroke="#3B3A3F" stroke-width="5"/><path d="M {bx + 58} {by - 66} A 14 14 0 1 1 {bx + 44} {by - 52}" fill="none" stroke="#FC6E0A" stroke-width="5"/>')
    tel.append(f'<text x="{bx}" y="{by + 12}" font-size="34" font-weight="700" fill="#FFF6E2" text-anchor="middle" font-family="Atkinson" stroke="#0E1420" stroke-width="6" paint-order="stroke">6</text>')
    # marked intent sigils from a Choir Singer
    for q, row in ((2, 1), (3, 1), (2, 0)):
        x, y = hx(q, row)
        tel.append(f'<polygon points="{hex_pts(x, y, r - 5)}" fill="#A861F2" fill-opacity=".25" stroke="#A861F2" stroke-width="3"/>'
                   f'<path d="M {x} {y - 26} L {x + 16} {y} L {x} {y + 26} L {x - 16} {y} Z M {x - 16} {y} L {x + 16} {y}" stroke="#E6E0D2" stroke-width="3" fill="none"/>')
    # units
    hxp, hyp = hx(4, 5)
    tel.append(f'<ellipse cx="{hxp}" cy="{hyp + 30}" rx="50" ry="20" fill="none" stroke="#0E1420" stroke-width="10"/>'
               f'<ellipse cx="{hxp}" cy="{hyp + 30}" rx="50" ry="20" fill="none" stroke="#FBFFCE" stroke-width="6"/>'
               f'<path d="M {hxp} {hyp - 70} L {hxp + 14} {hyp - 44} L {hxp - 14} {hyp - 44} Z" fill="#0A0D14"/><circle cx="{hxp}" cy="{hyp - 34}" r="12" fill="#0A0D14"/>'
               f'<path d="M {hxp} {hyp - 24} L {hxp + 40} {hyp + 30} L {hxp - 40} {hyp + 30} Z" fill="#0A0D14"/><rect x="{hxp + 24}" y="{hyp - 14}" width="36" height="5" fill="#0A0D14"/>'
               f'<path d="M {hxp} {hyp - 70} L {hxp + 14} {hyp - 44} L {hxp - 14} {hyp - 44} Z M {hxp} {hyp - 24} L {hxp + 40} {hyp + 30} L {hxp - 40} {hyp + 30} Z" fill="none" stroke="#D9B98A" stroke-width="2" opacity=".6"/>')
    tel.append(f'<circle cx="{hxp + 26}" cy="{hyp + 46}" r="10" fill="#0E1420"/><circle cx="{hxp + 26}" cy="{hyp + 46}" r="6" fill="#FBFFCE"/>')
    tel.append(f'<path d="M {mx - 40} {my + 30} C {mx - 50} {my - 20} {mx - 10} {my - 50} {mx + 20} {my - 30} C {mx + 50} {my - 10} {mx + 40} {my + 30} {mx + 30} {my + 34} Z" fill="#06100F" stroke="#4F8A3A" stroke-width="2"/>'
               f'<circle cx="{mx - 4}" cy="{my - 12}" r="7" fill="#B6E38F"/>')
    sx, sy = hx(3, 0)
    tel.append(f'<path d="M {sx + 70} {sy + 50} C {sx + 60} {sy} {sx + 100} {sy - 30} {sx + 130} {sy - 4} C {sx + 150} {sy + 20} {sx + 140} {sy + 50} {sx + 130} {sy + 54} Z" fill="#06100F" stroke="#4F8A3A" stroke-width="2"/>')
    tel.append("</svg>")

    def slot(state: str, cat: str = "arts", name: str = "", cd: str = "", frac: float = 0.0, key: str = "1", keepsake: bool = False, answer: bool = False):
        frame = "hand_slot_frame_keepsake" if keepsake else "hand_slot_frame"
        top = -10 if keepsake else 0
        inner = ""
        if state == "ready":
            inner = (f'<img src="{H}/card_frame_{cat}.svg" style="position:absolute;left:7px;top:7px;width:150px;height:210px">'
                     f'<div style="position:absolute;left:7px;top:143px;width:150px;text-align:center;font-weight:700;font-size:17px;text-shadow:0 1px 0 #000">{name}</div>'
                     f'<div style="position:absolute;left:24px;top:176px;font-size:16px" class="dimtxt">{cd}</div>')
        elif state in ("locked", "answer"):
            ang = frac * 360
            inner = (f'<img src="{H}/hand_slot_empty.svg" style="position:absolute;left:7px;top:7px;width:150px;height:210px">'
                     f'<div style="position:absolute;left:7px;top:7px;width:150px;height:210px;border-radius:5px;'
                     f'background:conic-gradient(transparent 0deg {ang}deg, rgba(14,20,32,.78) {ang}deg 360deg)"></div>'
                     f'<img src="{H}/cooldown_ring_under.svg" style="position:absolute;left:26px;top:56px;width:112px">'
                     f'<div style="position:absolute;left:26px;top:56px;width:112px;height:112px;-webkit-mask:url({H}/cooldown_ring_fill.svg) center/contain;'
                     f'background:conic-gradient(#D9B98A 0deg {ang}deg, transparent {ang}deg)"></div>'
                     f'<img src="{H}/cooldown_sweep_hand.svg" style="position:absolute;left:26px;top:56px;width:112px;transform:rotate({ang}deg)">'
                     + (f'<img src="{H}/cooldown_answer_mark.svg" style="position:absolute;left:26px;top:56px;width:112px">' if answer else "")
                     + f'<div style="position:absolute;left:7px;top:100px;width:150px;text-align:center;font-weight:700;font-size:24px;text-shadow:0 0 4px #000">{cd}</div>')
        elif state == "drawing":
            inner = (f'<img src="{H}/draw_pop_burst.svg" style="position:absolute;left:-78px;top:-48px;width:320px;opacity:.9">'
                     f'<img src="{H}/card_frame_{cat}.svg" style="position:absolute;left:1px;top:-2px;width:162px;height:227px">'
                     f'<div style="position:absolute;left:7px;top:146px;width:150px;text-align:center;font-weight:700;font-size:17px">{name}</div>'
                     f'<img src="{H}/hand_slot_ready_outline.svg" style="position:absolute;left:-4px;top:-6px;width:172px;height:236px">')
        k = f'<div class="key" style="position:absolute;left:62px;top:228px">{key}</div>'
        return (f'<div style="position:relative;width:164px;height:270px;margin-top:{top}px">'
                f'<img src="{H}/{frame}.svg" style="position:absolute;left:0;top:{-10 if keepsake else 0}px;width:164px">{inner}{k}</div>')

    hand = (slot("ready", "arts", "Ladle Lob", "3.0 s", key="1")
            + slot("locked", cd="1.6 s", frac=0.47, key="2")
            + slot("answer", cd="0.4 s", frac=0.87, key="3", answer=True)
            + slot("drawing", "calls", "Three-Course", key="4")
            + slot("ready", "rites", "Simmer", "10 s", key="5", keepsake=True))
    faces = ""
    for i, (fill, label) in enumerate((("milk", ""), ("cheese", ""), ("", "4"), ("ferment", ""), ("", "★"))):
        frac = (0.9, 0.7, 0.55, 0.3, 0.15)[i]
        ang = frac * 360
        content = el(fill, 30) if fill else f'<span style="font-weight:700;font-size:26px;color:#FFF6E2">{label}</span>'
        faces += (f'<div style="position:relative;width:72px;height:72px"><img src="{H}/tray_face_frame.svg" width="72">'
                  f'<div style="position:absolute;inset:0;-webkit-mask:url({H}/tray_face_drain_ring.svg) center/contain;background:conic-gradient(#E6E0D2 0deg {ang}deg, transparent {ang}deg)"></div>'
                  f'<div style="position:absolute;inset:0;display:flex;align-items:center;justify-content:center">{content}</div></div>')
    party = ""
    for n, (name, cls, hp) in enumerate((("Stan", "Kitchen Witch", 0.8), ("Mira", "Lamplighter", 0.5), ("Odo", "Stoker", 0.95)), start=1):
        party += (f'<div class="tip row" style="width:330px;gap:12px;margin-bottom:10px">{player_badge(n, 44)}<div style="flex:1">'
                  f'<div style="font-weight:700;font-size:18px">{name} <span class="dimtxt" style="font-size:15px">{cls}</span></div>'
                  f'<div style="height:10px;background:#0A090D;border:1.5px solid #3B3A3F;margin-top:4px"><div style="height:100%;width:{hp * 100:.0f}%;background:#E6E0D2"></div></div>'
                  f'</div></div>')
    dice = ""
    for name, frac, faces_txt, ready in (("Pantry", 1.0, "Moon d12 ×3", True), ("Satchel", 0.4, "Cog d4 ×2", False)):
        dice += (f'<div style="position:relative;width:212px;height:104px"><img src="{H}/dice_group_frame.svg" width="212">'
                 f'<div style="position:absolute;left:20px;top:12px;font-family:Cinzel;font-weight:700;font-size:20px;color:#E8CB86">{name}</div>'
                 f'<div style="position:absolute;left:20px;top:42px;font-size:16px" class="dimtxt">{faces_txt}</div>'
                 f'<div style="position:absolute;right:18px;top:16px;font-weight:700;font-size:17px">{"READY" if ready else "1.4 s"}</div>'
                 f'<img src="{H}/dice_group_timer_fill.svg" style="position:absolute;left:8px;top:84px;width:{196 * frac:.0f}px;height:12px;object-fit:cover;object-position:left">'
                 + ('<div style="position:absolute;inset:-3px;border:3px solid #D9B98A;border-radius:14px"></div>' if ready else "")
                 + f'<div class="key" style="position:absolute;right:12px;top:44px">{"Q" if name == "Pantry" else "E"}</div></div>')
    vx, vy = mx + 130, my - 30
    volley = (f'<div class="abs" style="left:{vx - 84:.0f}px;top:{vy - 84:.0f}px;width:168px;height:168px">'
              f'<img src="{H}/volley_window_ring_under.svg" width="168" style="position:absolute;left:0;top:0">'
              f'<div style="position:absolute;inset:0;-webkit-mask:url({H}/volley_window_ring_fill.svg) center/contain;'
              f'background:conic-gradient(#E6E0D2 0deg 216deg, transparent 216deg)"></div>'
              f'<img src="{H}/volley_badge_x3.svg" width="140" style="position:absolute;left:14px;top:14px">'
              f'<div style="position:absolute;inset:0;display:flex;align-items:center;justify-content:center;font-family:Cinzel;font-weight:900;'
              f'font-size:44px;color:#FFF6E2;text-shadow:0 0 4px #0E1420,0 3px 0 #0E1420">×3</div></div>'
              f'<div class="abs" style="left:{vx + 96:.0f}px;top:{vy - 34:.0f}px;font-family:Cinzel;font-weight:700;font-size:26px;color:#E8CB86;'
              f'text-shadow:0 0 4px #000,0 2px 0 #000">VOLLEY ×1.75</div>'
              f'<div class="abs" style="left:{vx + 96:.0f}px;top:{vy + 2:.0f}px;font-weight:700;font-size:30px;color:#FFF6E2;'
              f'text-shadow:0 0 4px #000,0 2px 0 #000">−9</div>')
    volley_x2 = (f'<div class="abs tip" style="left:1180px;top:520px;width:300px"><div class="row" style="gap:12px">'
                 f'<div style="position:relative;width:76px;height:76px"><img src="{H}/volley_badge_x2.svg" width="76">'
                 f'<div style="position:absolute;inset:0;display:flex;align-items:center;justify-content:center;font-family:Cinzel;font-weight:900;font-size:24px;color:#FFF6E2">×2</div></div>'
                 f'<div class="rules" style="font-size:17px">2nd card: round plate, ×1.25. 3rd and later: toothed plate with rays, ×1.75. Ring = 1.5 s window.</div></div></div>')
    bell_frac = 0.62
    ang = bell_frac * 360
    body = board() + "".join(tel) + f"""
<div class="abs" style="left:20px;top:20px">{party}</div>{volley}{volley_x2}
<div class="abs" style="left:872px;top:14px;width:176px;text-align:center">
  <div style="position:relative;width:176px;height:176px"><img src="{H}/bell_dial_frame.svg" width="176">
    <div style="position:absolute;inset:0;-webkit-mask:url({H}/bell_dial_fill.svg) center/contain;background:conic-gradient(#E8CB86 0deg {ang}deg, transparent {ang}deg)"></div>
    <img src="{H}/bell_dial_enemy_badge.svg" style="position:absolute;left:56px;top:150px;width:64px"></div>
  <div style="margin:44px -80px 0;white-space:nowrap;font-weight:700;font-size:20px;text-shadow:0 0 4px #000,0 2px 0 #000">Enemies act in 1.5 s</div>
</div>
<div class="abs" style="left:0;right:0;bottom:0;height:330px;background:linear-gradient(to top, rgba(7,10,18,.95), rgba(7,10,18,.75) 70%, rgba(7,10,18,0))"></div>
<div class="abs row" style="left:600px;bottom:36px;gap:18px;align-items:flex-end">{hand}</div>
<div class="abs col" style="left:1490px;bottom:58px;gap:14px">
  <div class="row" style="gap:20px">
    <div style="position:relative"><img src="{H}/deck_counter.svg" width="64"><img src="{H}/counter_plate.svg" style="position:absolute;left:24px;top:40px" width="56">
      <div style="position:absolute;left:24px;top:43px;width:56px;text-align:center;font-weight:700">4</div><div class="dimtxt" style="font-size:15px">Deck</div></div>
    <div style="position:relative"><img src="{H}/discard_counter.svg" width="64"><img src="{H}/counter_plate.svg" style="position:absolute;left:24px;top:40px" width="56">
      <div style="position:absolute;left:24px;top:43px;width:56px;text-align:center;font-weight:700">3</div><div class="dimtxt" style="font-size:15px">Discard</div></div>
  </div>
</div>
<div class="abs col" style="left:40px;bottom:40px;gap:16px">{dice}</div>
<div class="abs" style="left:300px;bottom:40px"><div class="dimtxt" style="font-size:16px;margin-bottom:6px">Tray 5 / 8</div>
  <div style="display:grid;grid-template-columns:repeat(3,72px);gap:10px">{faces}</div></div>
<div class="abs tip" style="left:1490px;bottom:200px;width:390px">
  <div style="font-weight:700">Slot states</div>
  <div class="rules" style="font-size:18px">1, 5 ready · 2 locked, sweep fills clockwise · 3 Answer: locked for half the cooldown (notch) · 4 drawing: pop as the slot unlocks · 5 keepsake (wax seal)</div></div>
"""
    return page(body, bg=False)


def pause() -> str:
    body = hud().split("<body>", 1)[1].rsplit("</body>", 1)[0] + f"""
<div class="abs" style="inset:0;background:rgba(7,10,18,.62)"></div>
<div class="abs" style="left:580px;top:110px;width:760px;height:220px"><img src="{H}/pause_plaque.svg" width="760">
  <div class="abs row" style="left:0;right:0;top:92px;justify-content:center;gap:20px">
    <img src="{H}/pause_icon.svg" width="54"><span class="h1" style="font-size:46px">Paused by Stan</span></div></div>
<div class="abs" style="left:880px;top:400px;width:160px;height:160px">
  <img src="{H}/resume_ring_under.svg" width="160">
  <div style="position:absolute;inset:0;-webkit-mask:url({H}/resume_ring_fill.svg) center/contain;background:conic-gradient(#E6E0D2 0deg 216deg, transparent 216deg)"></div>
  <div style="position:absolute;inset:0;display:flex;align-items:center;justify-content:center;font-family:Cinzel;font-weight:700;font-size:52px;color:#FFF6E2">0.4</div>
  <div style="position:absolute;top:172px;left:-100px;right:-100px;text-align:center;font-weight:700;font-size:22px">Resuming: everyone's clocks restart together</div></div>
<div class="abs panel" style="left:1440px;top:110px;width:420px;height:560px">
  <h2>Host</h2><div class="col" style="gap:16px">
  <div class="btn pressed focus">Resume</div><div class="btn">Deck view</div><div class="btn">Codex</div><div class="btn">Settings</div><div class="btn">Leave to lobby</div><div class="btn">Quit to title</div></div></div>
<div class="abs tip" style="left:60px;top:360px;width:420px"><div class="rules" style="font-size:18px">While paused, every clock is frozen: Bell, slot cooldowns, dice groups, Tray faces, telegraphs. Players can still read the board and ping.</div></div>
"""
    return page(body, bg=False)


def theme_states() -> str:
    """Every control state, in colour and in greyscale: states must read without hue."""
    def strip(grey: bool) -> str:
        flt = "filter:grayscale(1);" if grey else ""
        btns = "".join(f'<div style="text-align:center"><div class="btn {c}" style="width:230px">{l}</div><div class="dimtxt" style="margin-top:14px">{l}</div></div>'
                       for c, l in (("", "Normal"), ("hover", "Hover"), ("pressed", "Pressed"), ("disabled", "Disabled"), ("focus", "Focus")))
        tabs = '<div class="tabs"><div class="tab sel">Selected</div><div class="tab hov">Hover</div><div class="tab">Unselected</div></div>'
        checks = check(True, "On") + check(False, "Off") + check(True, "On, disabled", True)
        return (f'<div class="panel" style="{flt}width:1792px;height:330px"><h2>{"Greyscale check" if grey else "Colour"}</h2>'
                f'<div class="row" style="gap:46px">{btns}</div><div class="row" style="gap:60px;margin-top:20px;align-items:center">{tabs}'
                f'<div style="width:640px">{slider(0.6, "Slider", "60%", True)}</div><div class="row" style="gap:20px">{checks}</div></div></div>')
    body = (f'<div class="abs" style="left:64px;top:40px"><h1 style="font-size:44px">Theme states</h1></div>'
            f'<div class="abs col" style="left:64px;top:130px;gap:24px">{strip(False)}{strip(True)}</div>')
    return page(body)


MOCKUPS = {
    "theme_states": theme_states,
    "play_menu": play_menu, "lobby": lobby, "class_select": class_select,
    "deck_view": deck_view, "reward_pick": reward_pick, "workshop": workshop, "night_summary": night_summary,
    "settings": settings, "credits": credits, "codex": codex, "fight_hud": hud, "pause_menu": pause,
}

if __name__ == "__main__":
    for name, fn in MOCKUPS.items():
        write(f"tools/art/mockups/{name}.html", fn())
    print(f"{len(MOCKUPS)} mockup pages written to {ROOT / 'tools/art/mockups'}")
