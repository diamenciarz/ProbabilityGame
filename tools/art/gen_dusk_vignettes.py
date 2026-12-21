"""Dusk vignette paintings for Nights 2 to 5 (onboarding.md 5).

Run: python3 tools/art/gen_dusk_vignettes.py
     python3 tools/art/gen_dusk_vignettes.py --only affineur,night2
     python3 tools/art/gen_dusk_vignettes.py --mockup   (contact sheet only; needs the PNGs)

Each shot is a painted 1920 x 1080 PNG in assets/art/dusk/, drawn as an SVG
with gen_story.py's Scene (palette, paint filter, vignette, Lamp rim) and
rasterised. Heroes reuse the sprite draw functions from gen_sprites.py so
they match the fight. Ten hero shots (hero_<class_id>.png) and four
party-together meeting-spot shots (night{2,3,4,5}_together.png). The
contact sheet is docs/art/mockups/dusk_vignettes.png.
"""
from __future__ import annotations

import hashlib
import json
import os
import subprocess
import sys
from pathlib import Path

import gen_sprites as G
from gen_night2_scenes import barrels, malt_house, wharf
from gen_story import (BONE, BRASS, BRONZE, CANAL, CANAL2, DUSK_O, DUSK_V, DUSK_Y, H, INK, LAMP, LAMP_SOFT,
                       NIGHT0, NIGHT1, STONE, STONE_D, W, WOOD, WOOD_D, Scene)
from svgkit import ROOT, f

TMP = Path("/tmp/bb_dusk")
ART = "assets/art/dusk"
MOCKUP = "docs/art/mockups/dusk_vignettes.png"
HEROES = ["affineur", "bellringer", "kitchen_witch", "lamplighter", "lockkeeper",
          "notary_of_the_deep", "scrap_shepherd", "stoker", "the_half_drowned", "underwriter"]
NIGHTS = (2, 3, 4, 5)
PARTY = (G.stoker, G.kitchen_witch, G.affineur, G.bellringer, G.lamplighter, G.lockkeeper)

IMPORT_TMPL = """[remap]

importer="texture"
type="CompressedTexture2D"
uid="{uid}"
path="res://.godot/imported/{name}-{digest}.ctex"
metadata={{
"vram_texture": false
}}

[deps]

source_file="res://{rel}"
dest_files=["res://.godot/imported/{name}-{digest}.ctex"]

[params]

compress/mode=0
compress/high_quality=false
compress/high_quality_mode=0
compress/lossy_quality=0.7
compress/uastc_level=0
compress/rdo_quality_loss=0.0
compress/hdr_compression=1
compress/normal_map=0
compress/channel_pack=0
mipmaps/generate=false
mipmaps/limit=-1
mipmaps/preserve_alpha_test_coverage=false
mipmaps/alpha_test_threshold=0.5
roughness/mode=0
roughness/src_normal=""
process/channel_remap/red=0
process/channel_remap/green=1
process/channel_remap/blue=2
process/channel_remap/alpha=3
process/fix_alpha_border=true
process/premult_alpha=false
process/normal_map_invert_y=false
process/hdr_as_srgb=false
process/hdr_clamp_exposure=false
process/size_limit=0
detect_3d/compress_to=1
"""


def dusk_sky(S: Scene, night: float = 0.0) -> list[str]:
    """Warm dusk sky, optionally pushed towards night (0 dusk .. 1 midnight)."""
    top = "#1B2340" if night < 0.5 else "#0A1020"
    mid = DUSK_V if night < 0.4 else "#2A2440"
    low = DUSK_O if night < 0.6 else "#6A3A38"
    rim = DUSK_Y if night < 0.7 else "#8A5A40"
    return [S.sky([(0, top, 1), (0.38, mid, 1), (0.62, low, 1), (0.78, rim, 1)]),
            S.stars(40 + int(80 * night), 280 + 80 * night, 0.45 + 0.3 * night),
            S.glow(1280, 620, 480, DUSK_Y, 0.45 * (1 - 0.4 * night))]


def floor_band(S: Scene, y: float, top: str, bot: str) -> str:
    return (f'<rect x="0" y="{f(y)}" width="{W}" height="{f(H - y + 8)}" fill="{S.lin([(0, top, 1), (1, bot, 1)])}"/>'
            f'<path d="M 0 {f(y)} L {W} {f(y)}" stroke="{LAMP_SOFT}" stroke-width="4" opacity="0.25"/>')


def cheese_wheel(S: Scene, cx: float, cy: float, r: float) -> str:
    return (f'<ellipse cx="{f(cx)}" cy="{f(cy + 8)}" rx="{f(r)}" ry="{f(r * 0.38)}" fill="#05070B" opacity="0.35"/>'
            f'<ellipse cx="{f(cx)}" cy="{f(cy)}" rx="{f(r)}" ry="{f(r * 0.42)}" fill="{S.P("#C9A93C")}" stroke="#3A2A10" stroke-width="5"/>'
            f'<ellipse cx="{f(cx)}" cy="{f(cy - r * 0.18)}" rx="{f(r * 0.92)}" ry="{f(r * 0.32)}" fill="{S.P("#E0C45A")}"/>'
            f'<ellipse cx="{f(cx)}" cy="{f(cy - r * 0.18)}" rx="{f(r * 0.55)}" ry="{f(r * 0.16)}" fill="#F0D878" opacity="0.45"/>')


def brine_lantern(S: Scene, x: float, y: float, s: float = 1.0) -> str:
    return (S.glow(x, y, 90 * s, "#7FCBB0", 0.55)
            + f'<rect x="{f(x - 16 * s)}" y="{f(y - 28 * s)}" width="{f(32 * s)}" height="{f(48 * s)}" rx="{f(6 * s)}" '
            f'fill="#1A3A34" stroke="{INK}" stroke-width="{f(3 * s)}"/>'
            f'<rect x="{f(x - 10 * s)}" y="{f(y - 18 * s)}" width="{f(20 * s)}" height="{f(28 * s)}" fill="#7FCBB0" opacity="0.85"/>'
            f'<path d="M {f(x - 10 * s)} {f(y - 28 * s)} L {f(x)} {f(y - 42 * s)} L {f(x + 10 * s)} {f(y - 28 * s)}" fill="{BRASS}"/>')


def hanging_lamp(S: Scene, x: float, y: float, shade: str = LAMP) -> str:
    return (S.glow(x, y + 20, 140, shade, 0.55)
            + f'<path d="M {f(x)} 0 L {f(x)} {f(y - 18)}" stroke="{INK}" stroke-width="4"/>'
            f'<path d="M {f(x - 28)} {f(y)} L {f(x + 28)} {f(y)} L {f(x + 18)} {f(y + 36)} L {f(x - 18)} {f(y + 36)} Z" '
            f'fill="{shade}" stroke="{INK}" stroke-width="3"/>')


def window_canal(S: Scene, x: float, y: float, w: float, h: float) -> str:
    return (f'<rect x="{f(x)}" y="{f(y)}" width="{f(w)}" height="{f(h)}" fill="#1A2438" stroke="{WOOD}" stroke-width="14"/>'
            f'<rect x="{f(x + 10)}" y="{f(y + 10)}" width="{f(w - 20)}" height="{f(h - 20)}" fill="{S.lin([(0, DUSK_V, 1), (1, DUSK_O, 1)])}"/>'
            f'<path d="M {f(x + w / 2)} {f(y + 10)} L {f(x + w / 2)} {f(y + h - 10)} M {f(x + 10)} {f(y + h / 2)} L {f(x + w - 10)} {f(y + h / 2)}" '
            f'stroke="{WOOD_D}" stroke-width="8"/>'
            + S.glow(x + w * 0.7, y + h * 0.7, 80, DUSK_Y, 0.35))


def party_gather(S: Scene, y: float, scale: float = 1.55) -> str:
    xs = (520, 740, 960, 1180, 1400)
    draws = PARTY[:5]
    out = []
    for i, (x, draw) in enumerate(zip(xs, draws)):
        out.append(S.silhouette(draw, x, y + (8 if i % 2 else 0), scale, G.pose("idle", i % 4), flip=i % 2 == 1))
        out.append(S.glow(x + 18, y - 210 * scale / 1.55, 70, LAMP, 0.45))
        out.append(f'<circle cx="{f(x + 22)}" cy="{f(y - 200)}" r="10" fill="{LAMP}" opacity="0.9"/>')
    return "".join(out)


# ------------------------------------------------------------------ hero shots

def hero_affineur(S: Scene) -> str:
    """Cheese and curd cellar: stacked wheels, a brine lantern, the Affineur turning the last wheel."""
    b = dusk_sky(S, 0.15)
    b.append(f'<rect x="0" y="0" width="{W}" height="{H}" fill="#1A1612" opacity="0.55"/>')
    b.append(f'<path d="M 0 220 Q 960 80 1920 220 L 1920 0 L 0 0 Z" fill="#2A2218"/>')
    for x in range(80, 1900, 160):
        b.append(f'<path d="M {x} 180 Q {x + 40} 420 {x} 900" stroke="#3A2E22" stroke-width="10" fill="none" opacity="0.5"/>')
    b.append(floor_band(S, 820, "#3A2E22", "#1A140E"))
    for row, n, y in ((0, 5, 860), (1, 4, 760), (2, 3, 660)):
        for k in range(n):
            b.append(cheese_wheel(S, 180 + k * 150 + row * 70, y, 62))
    b.append(brine_lantern(S, 1480, 520, 1.6))
    b.append(S.glow(420, 700, 220, LAMP, 0.28))
    b.append(cheese_wheel(S, 1180, 900, 110))
    b.append(S.char(G.affineur, 980, 1040, 2.35, G.pose("idle", 2)))
    b.append(f'<g filter="url(#fog)"><ellipse cx="960" cy="780" rx="900" ry="50" fill="#C8B898" opacity="0.12"/></g>')
    return S.render("".join(b), "#120E0A", 0.72)


def hero_bellringer(S: Scene) -> str:
    """Tower belfry: the rope, a brass bell, dusk through the arches, the Bellringer at evensong."""
    b = dusk_sky(S, 0.2)
    b.append(f'<rect x="0" y="0" width="{W}" height="{H}" fill="#1A1624"/>')
    for x in (180, 700, 1220, 1740):
        b.append(f'<path d="M {x - 140} 780 L {x - 140} 280 Q {x} 140 {x + 140} 280 L {x + 140} 780 Z" fill="#2A2438"/>'
                 f'<path d="M {x - 110} 760 L {x - 110} 300 Q {x} 180 {x + 110} 300 L {x + 110} 760 Z" '
                 f'fill="{S.lin([(0, DUSK_V, 1), (1, DUSK_O, 1)])}"/>')
    b.append(f'<rect x="0" y="0" width="{W}" height="160" fill="#14101C"/>')
    b.append(f'<path d="M 200 160 L 1720 160" stroke="{WOOD}" stroke-width="28"/>')
    b.append(S.big_bell(960, 180, 280, BRONZE))
    b.append(f'<path d="M 960 470 Q 980 700 940 1040" stroke="#9A8A62" stroke-width="12"/>'
             f'<path d="M 960 470 Q 980 700 940 1040" stroke="#5A4A32" stroke-width="12" stroke-dasharray="8 12"/>')
    b.append(floor_band(S, 860, "#2A2430", "#121018"))
    b.append(S.glow(960, 360, 260, LAMP, 0.3))
    b.append(S.char(G.bellringer, 860, 1040, 2.3, G.pose("attack", 1)))
    return S.render("".join(b), "#0C0A12", 0.7)


def hero_kitchen_witch(S: Scene) -> str:
    """Soup kitchen by a canal window: steaming cauldron, ladle, the Kitchen Witch tasting the night stew."""
    b = dusk_sky(S, 0.1)
    b.append(f'<rect x="0" y="0" width="{W}" height="{H}" fill="#241C18"/>')
    b.append(window_canal(S, 1180, 140, 560, 520))
    b.append(S.lamp_post(1680, 640, 220, True, 0.9))
    b.append(hanging_lamp(S, 420, 80))
    b.append(floor_band(S, 800, "#4A3424", "#241810"))
    b.append(f'<ellipse cx="980" cy="900" rx="200" ry="48" fill="#1A100C"/>')
    b.append(f'<path d="M 800 820 Q 800 940 980 950 Q 1160 940 1160 820 Z" fill="{S.P("#9A5E36")}" stroke="{INK}" stroke-width="8"/>')
    b.append(f'<ellipse cx="980" cy="820" rx="180" ry="48" fill="{S.P("#7A4A2A")}" stroke="{INK}" stroke-width="6"/>')
    b.append(f'<ellipse cx="980" cy="812" rx="150" ry="34" fill="{S.rad([(0, "#E8C878", 1), (1, "#8A4A22", 1)])}"/>')
    b.append(f'<path d="M 800 800 Q 760 800 760 840" stroke="#6A4030" stroke-width="10" fill="none"/>'
             f'<path d="M 1160 800 Q 1200 800 1200 840" stroke="#6A4030" stroke-width="10" fill="none"/>')
    b.append(S.steam(900, 780, 1.6, 0.4, 6) + S.steam(1040, 770, 1.4, 0.35, 5))
    b.append(S.char(G.kitchen_witch, 620, 1040, 2.4, G.pose("idle", 1)))
    b.append(S.glow(980, 800, 220, "#E8A84A", 0.4))
    return S.render("".join(b), "#140E0C", 0.68)


def hero_lamplighter(S: Scene) -> str:
    """A canal street at dusk: the Lamplighter lighting a gaslamp as the sky goes indigo."""
    b = dusk_sky(S, 0.25)
    b.append(S.skyline(620, 80, 200, "#2A2438", 0.35))
    b.append(S.water(640, 860, CANAL2, NIGHT0))
    b.append(S.ripples_band(660, 840, 28, BONE, 0.14))
    b.append(S.reflection(420, 650, 840, LAMP, 40, 0.4))
    b.append(floor_band(S, 840, STONE, STONE_D))
    b.append(S.lamp_post(420, 860, 340, True, 1.6))
    b.append(S.lamp_post(1500, 860, 320, True, 1.5))
    b.append(S.glow(1500, 560, 180, LAMP, 0.75))
    b.append(S.char(G.lamplighter, 1280, 1060, 2.35, G.pose("attack", 2)))
    b.append(f'<g filter="url(#fog)"><ellipse cx="960" cy="700" rx="1000" ry="40" fill="#8AA0A8" opacity="0.16"/></g>')
    return S.render("".join(b), "#0C1018", 0.65)


def hero_lockkeeper(S: Scene) -> str:
    """Mill Lock at dusk: iron lock wheel, timber pole, canal water, the Lockkeeper closing the gates."""
    b = dusk_sky(S, 0.2)
    b.append(S.skyline(560, 70, 160, "#243038", 0.2))
    b.append(S.water(560, 900, "#1E5560", NIGHT0))
    b.append(S.ripples_band(580, 880, 36, BONE, 0.16))
    b.append(f'<rect x="0" y="520" width="280" height="400" fill="#2A3338"/>'
             f'<rect x="1640" y="520" width="280" height="400" fill="#2A3338"/>')
    b.append(f'<rect x="260" y="500" width="80" height="420" fill="#3A3E44"/>'
             f'<rect x="1580" y="500" width="80" height="420" fill="#3A3E44"/>')
    b.append(S.gear(960, 620, 150, 10, "#6A7078", 18))
    b.append(f'<path d="M 960 470 L 960 300" stroke="{WOOD}" stroke-width="22"/>'
             f'<path d="M 820 300 L 1100 300" stroke="{WOOD_D}" stroke-width="18"/>')
    b.append(floor_band(S, 880, "#3A4038", "#1A201C"))
    b.append(S.char(G.lockkeeper, 700, 1060, 2.3, G.pose("attack", 2)))
    b.append(S.lamp_post(1480, 900, 260, True, 1.2))
    b.append(S.glow(960, 620, 180, LAMP, 0.22))
    return S.render("".join(b), "#0A1214", 0.68)


def hero_notary(S: Scene) -> str:
    """Quill Court chambers: wax seals, a quill, a damp ledger, the Notary sealing a drowned man's will."""
    b = dusk_sky(S, 0.35)
    b.append(f'<rect x="0" y="0" width="{W}" height="{H}" fill="#16141E"/>')
    b.append(window_canal(S, 80, 120, 420, 380))
    b.append(hanging_lamp(S, 960, 60, "#C8B070"))
    b.append(floor_band(S, 780, "#2A2430", "#121018"))
    b.append(f'<rect x="520" y="700" width="980" height="40" fill="{WOOD}"/>'
             f'<rect x="560" y="740" width="40" height="280" fill="{WOOD_D}"/>'
             f'<rect x="1420" y="740" width="40" height="280" fill="{WOOD_D}"/>')
    b.append(f'<rect x="700" y="620" width="280" height="90" rx="6" fill="#D9CDAE" stroke="#3A2A18" stroke-width="4"/>'
             + "".join(f'<path d="M 720 {640 + k * 14} l 240 0" stroke="#6A5A46" stroke-width="2"/>' for k in range(4)))
    b.append(f'<ellipse cx="1100" cy="680" rx="36" ry="22" fill="#4E8F79" stroke="#1A2A22" stroke-width="3"/>'
             f'<ellipse cx="1180" cy="690" rx="28" ry="18" fill="#8E2A24" stroke="#3A1010" stroke-width="3"/>')
    b.append(f'<ellipse cx="860" cy="710" rx="50" ry="16" fill="#1A2438" opacity="0.45"/>')  # damp blot
    b.append(S.char(G.notary_of_the_deep, 980, 1040, 2.25, G.pose("idle", 1)))
    b.append(S.glow(960, 200, 240, LAMP, 0.28))
    return S.render("".join(b), "#0C0A12", 0.72)


def hero_scrap_shepherd(S: Scene) -> str:
    """Tinpen Lane scrapyard: clockwork lambs stirring among scrap, the Shepherd winding the flock."""
    b = dusk_sky(S, 0.2)
    b.append(S.skyline(600, 60, 140, "#2A2420", 0.15))
    b.append(floor_band(S, 700, "#3A342C", "#1A1612"))
    for x, y, r in ((220, 780, 70), (340, 820, 50), (1600, 800, 80), (1740, 760, 46)):
        b.append(S.gear(x, y, r, 8, "#6A5A48", x))
    b.append(f'<rect x="1480" y="620" width="200" height="90" fill="#4A4038" stroke="{INK}" stroke-width="4"/>')
    for i, (x, y, s) in enumerate(((780, 980, 1.6), (980, 1000, 1.8), (1180, 970, 1.5), (620, 960, 1.3))):
        b.append(S.char(G.tin_lamb, x, y, s, G.pose("idle", i % 4), flip=i % 2 == 1))
    b.append(S.char(G.scrap_shepherd, 480, 1040, 2.3, G.pose("idle", 2)))
    b.append(S.lamp_post(1400, 720, 240, True, 1.1))
    b.append(S.steam(1600, 640, 1.2, 0.25, 4))
    return S.render("".join(b), "#100E0C", 0.68)


def hero_stoker(S: Scene) -> str:
    """Pumping-station boiler room: iron firebox glowing ember-orange, shovel, the Stoker banking the fire."""
    b = [S.sky([(0, "#120C0C", 1), (1, "#2A1810", 1)])]
    b.append(f'<rect x="0" y="0" width="{W}" height="{H}" fill="#1A1210"/>')
    b.append(f'<rect x="980" y="220" width="720" height="620" rx="20" fill="#2A2220" stroke="#3A2A22" stroke-width="16"/>')
    b.append(f'<rect x="1080" y="360" width="520" height="360" rx="12" fill="#1A0C08"/>')
    b.append(S.glow(1340, 560, 380, "#FC6E0A", 0.7))
    b.append(f'<ellipse cx="1340" cy="620" rx="220" ry="140" fill="{S.rad([(0, "#FFE08A", 1), (0.4, "#FC6E0A", 1), (1, "#7A2A10", 1)])}"/>')
    for x in range(1120, 1560, 50):
        b.append(f'<path d="M {x} 700 Q {x + 20} 520 {x + 8} 400" stroke="#FC6E0A" stroke-width="6" fill="none" opacity="0.35"/>')
    b.append(f'<circle cx="1340" cy="280" r="36" fill="#3A3A40" stroke="{BRASS}" stroke-width="6"/>'
             f'<path d="M 1340 280 L 1368 258" stroke="#E5484D" stroke-width="4"/>')
    b.append(floor_band(S, 840, "#2A2220", "#100C0A"))
    b.append(S.char(G.stoker, 620, 1060, 2.45, G.pose("attack", 2)))
    b.append(S.steam(1500, 240, 1.6, 0.3, 5))
    return S.render("".join(b), "#0C0806", 0.75)


def hero_half_drowned(S: Scene) -> str:
    """Canal stairs at dusk: a hooded figure stepping up from the dark water, dripping."""
    b = dusk_sky(S, 0.45)
    b.append(S.skyline(480, 70, 160, "#1A2030", 0.2))
    b.append(S.water(500, 1080, "#163C44", "#05080C"))
    b.append(S.ripples_band(520, 900, 40, BONE, 0.18))
    b.append(f'<path d="M 0 620 L 520 620 L 520 1080 L 0 1080 Z" fill="{STONE_D}"/>')
    for i, y in enumerate((640, 720, 800, 880, 960)):
        b.append(f'<rect x="80" y="{y}" width="{520 - i * 20}" height="70" fill="{STONE if i % 2 == 0 else "#2E333C"}" stroke="{INK}" stroke-width="3"/>'
                 f'<path d="M 80 {y} L {600 - i * 20} {y}" stroke="{LAMP_SOFT}" stroke-width="3" opacity="0.25"/>')
    b.append(S.reflection(900, 520, 900, LAMP, 50, 0.35))
    b.append(S.char(G.the_half_drowned, 340, 980, 2.35, G.pose("move", 1)))
    for x, y in ((300, 860), (360, 900), (400, 840), (330, 940)):
        b.append(f'<path d="M {x} {y} q 4 18 0 36" stroke="#7FB2BC" stroke-width="4" fill="none" opacity="0.8"/>')
    b.append(S.lamp_post(1500, 560, 280, True, 1.3))
    b.append(f'<g filter="url(#fog)"><ellipse cx="800" cy="700" rx="700" ry="50" fill="#8AA0A8" opacity="0.18"/></g>')
    return S.render("".join(b), "#060A10", 0.75)


def hero_underwriter(S: Scene) -> str:
    """Insurance house at dusk: monocle, ledger and brass stamp under a green-shaded lamp."""
    b = dusk_sky(S, 0.3)
    b.append(f'<rect x="0" y="0" width="{W}" height="{H}" fill="#141820"/>')
    b.append(window_canal(S, 1360, 100, 460, 400))
    b.append(hanging_lamp(S, 860, 50, "#3F7D63"))
    b.append(S.glow(860, 220, 280, "#5FA58E", 0.4))
    b.append(floor_band(S, 800, "#2A2830", "#121018"))
    b.append(f'<rect x="480" y="700" width="1000" height="36" fill="{WOOD}"/>'
             f'<rect x="520" y="736" width="36" height="280" fill="{WOOD_D}"/>'
             f'<rect x="1400" y="736" width="36" height="280" fill="{WOOD_D}"/>')
    b.append(f'<rect x="700" y="600" width="320" height="110" rx="4" fill="#E4DCC8" stroke="#2A2620" stroke-width="4"/>'
             + "".join(f'<path d="M 720 {624 + k * 16} l 280 0" stroke="#5A5E6E" stroke-width="2"/>' for k in range(5)))
    b.append(f'<rect x="1100" y="640" width="70" height="50" rx="6" fill="{BRASS}" stroke="#3A2B14" stroke-width="4"/>'
             f'<rect x="1118" y="600" width="34" height="44" fill="#5E4720"/>')
    b.append(f'<circle cx="1280" cy="660" r="22" fill="none" stroke="{BRASS}" stroke-width="5"/>'
             f'<path d="M 1300 676 L 1340 720" stroke="{BRASS}" stroke-width="4"/>')
    b.append(S.char(G.underwriter, 900, 1040, 2.3, G.pose("idle", 1)))
    return S.render("".join(b), "#0A0C12", 0.7)


HERO_DRAW = {
    "affineur": hero_affineur,
    "bellringer": hero_bellringer,
    "kitchen_witch": hero_kitchen_witch,
    "lamplighter": hero_lamplighter,
    "lockkeeper": hero_lockkeeper,
    "notary_of_the_deep": hero_notary,
    "scrap_shepherd": hero_scrap_shepherd,
    "stoker": hero_stoker,
    "the_half_drowned": hero_half_drowned,
    "underwriter": hero_underwriter,
}

HERO_USE = {
    "affineur": "Dusk vignette: Affineur in the cheese cellar with stacked wheels and a brine lantern",
    "bellringer": "Dusk vignette: Bellringer in the tower belfry with the rope and brass bell",
    "kitchen_witch": "Dusk vignette: Kitchen Witch at a steaming cauldron by a canal window",
    "lamplighter": "Dusk vignette: Lamplighter lighting a street gaslamp at dusk",
    "lockkeeper": "Dusk vignette: Lockkeeper at the iron lock wheel and timber pole by the canal",
    "notary_of_the_deep": "Dusk vignette: Notary of the Deep with wax seals, quill and damp ledger",
    "scrap_shepherd": "Dusk vignette: Scrap Shepherd in a yard of stirring clockwork lambs",
    "stoker": "Dusk vignette: Stoker at an iron furnace firebox with a shovel, ember-orange",
    "the_half_drowned": "Dusk vignette: the Half-Drowned stepping up from dark canal stairs, dripping",
    "underwriter": "Dusk vignette: Underwriter with monocle, ledger and brass stamp under a green-shaded lamp",
}


# ------------------------------------------------------------------ together shots

def night2_together(S: Scene) -> str:
    """Timber wharf at the Brewery Wharves at dusk: barrels, wort canal, distant Great Vat, party gathering with lamps."""
    b = dusk_sky(S, 0.2)
    for x, h in ((1180, 280), (1320, 340), (1480, 300), (1640, 250)):
        b.append(f'<path d="M {x - 20} 560 L {x - 12} {560 - h} L {x + 12} {560 - h} L {x + 20} 560 Z" fill="#2A1A20"/>')
        b.append(S.steam(x, 560 - h - 16, 1.5, 0.28, 5))
    b.append(malt_house(S, 860, 560, 150, 190, "#2A1A20") + malt_house(S, 1700, 560, 160, 210, "#2A1A20"))
    b.append(f'<ellipse cx="1480" cy="640" rx="280" ry="90" fill="#3A220E"/>'
             f'<ellipse cx="1480" cy="620" rx="240" ry="70" fill="#8A5A28"/>'
             f'<path d="M 1240 560 L 1280 420 L 1680 420 L 1720 560" stroke="#1A1218" stroke-width="16" fill="none"/>')
    b.append(S.water(580, 820, "#6A5A4A", "#1A1A26"))
    b.append(S.reflection(1500, 590, 800, DUSK_Y, 120, 0.4))
    b.append(S.ripples_band(600, 800, 30, "#D9B06A", 0.2))
    b.append(wharf(S, 800))
    b.append(barrels(S, 80, 980, 4, 42, 3) + barrels(S, 1560, 980, 4, 42, 3))
    b.append(S.lamp_post(200, 820, 260, True, 1.3) + S.lamp_post(1720, 820, 240, True, 1.2))
    b.append(party_gather(S, 1040, 1.5))
    return S.render("".join(b), "#1A1020", 0.62)


def night3_together(S: Scene) -> str:
    """The Chancery Cut at dusk under the clerks' lit windows: straight black canal, counting-houses, party gathering."""
    b = dusk_sky(S, 0.35)
    # counting-houses leaning over a straight cut
    b.append(f'<path d="M 0 180 L 560 220 L 560 780 L 0 820 Z" fill="#1A1C28"/>'
             f'<path d="M 1920 160 L 1360 220 L 1360 780 L 1920 800 Z" fill="#1A1C28"/>')
    for col, x0, lean in ((0, 40, 8), (1, 1420, -8)):
        for i in range(4):
            for j in range(6):
                lit = (i + j + col) % 3 != 0
                wx = x0 + i * 120 + lean * j
                wy = 250 + j * 80
                b.append(f'<rect x="{f(wx)}" y="{wy}" width="54" height="46" fill="{LAMP if lit else "#2A2E3A"}" '
                         f'opacity="{0.9 if lit else 0.45}"/>')
    b.append(f'<rect x="560" y="620" width="800" height="200" fill="#070B10"/>')
    b.append(S.ripples_band(640, 800, 20, BONE, 0.1))
    for x in (180, 360, 1560, 1740):
        b.append(S.reflection(x, 630, 800, LAMP, 22, 0.4))
    b.append(floor_band(S, 800, STONE, STONE_D))
    b.append(S.lamp_post(620, 820, 260, True, 1.25) + S.lamp_post(1300, 820, 260, True, 1.25))
    b.append(party_gather(S, 1040, 1.5))
    return S.render("".join(b), "#080A12", 0.68)


def night4_together(S: Scene) -> str:
    """The Foundry Locks at dusk under glowing orange chimneys and rising steam."""
    b = dusk_sky(S, 0.3)
    for x, h in ((240, 320), (420, 380), (1500, 360), (1700, 300)):
        b.append(f'<path d="M {x - 28} 580 L {x - 16} {580 - h} L {x + 16} {580 - h} L {x + 28} 580 Z" fill="#2A1814"/>')
        b.append(S.glow(x, 580 - h, 90, "#FC6E0A", 0.55))
        b.append(S.steam(x, 580 - h - 10, 1.8, 0.35, 6))
    b.append(S.skyline(600, 80, 160, "#2A1C18", 0.25, x0=560, x1=1400))
    b.append(S.water(620, 860, "#3A2A22", "#120C0C"))
    b.append(S.ripples_band(640, 840, 26, "#E8A84A", 0.18))
    b.append(f'<rect x="700" y="640" width="520" height="80" fill="#3A2A22"/>'
             f'<rect x="860" y="560" width="200" height="90" fill="#2A1C18"/>')
    b.append(floor_band(S, 840, "#3A2A22", "#16100C"))
    b.append(S.lamp_post(180, 860, 240, True, 1.2) + S.lamp_post(1740, 860, 240, True, 1.2))
    b.append(party_gather(S, 1040, 1.5))
    b.append(f'<g filter="url(#fog)"><ellipse cx="960" cy="700" rx="1000" ry="50" fill="#C8A888" opacity="0.16"/></g>')
    return S.render("".join(b), "#140C0A", 0.68)


def night5_together(S: Scene) -> str:
    """The foot of the Constant at midnight: glowing canals converging, the bell tower, party lamps lit."""
    b = dusk_sky(S, 0.85)
    b.append(S.moon(280, 180, 70))
    b.append(f'<path d="M 860 1080 L 900 220 L 1020 220 L 1060 1080 Z" fill="#12141C"/>'
             f'<path d="M 880 220 L 960 80 L 1040 220 Z" fill="#1A1C28"/>')
    b.append(S.big_bell(960, 140, 160, BRONZE, 0.95))
    b.append(S.glow(960, 220, 200, LAMP, 0.35))
    b.append(S.skyline(620, 60, 140, "#0C1018", 0.2, x1=820))
    b.append(S.skyline(620, 60, 140, "#0C1018", 0.2, x0=1100))
    b.append(S.water(640, 900, "#12343B", "#071014"))
    # canals converging on the tower foot
    for x0, x1 in ((-40, 900), (1960, 1020), (200, 930), (1720, 990)):
        b.append(f'<path d="M {x0} 900 Q {(x0 + x1) / 2} 760 {x1} 680 L {x1 + 36} 680 Q {(x0 + x1) / 2 + 40} 780 {x0 + 90} 900 Z" '
                 f'fill="#1A4A48" opacity="0.9"/>')
        b.append(f'<path d="M {x0 + 20} 890 Q {(x0 + x1) / 2} 770 {x1 + 10} 690" stroke="#4AA898" stroke-width="5" fill="none" opacity="0.55"/>')
    b.append(floor_band(S, 880, "#1A1C24", "#0A0C12"))
    b.append(party_gather(S, 1060, 1.45))
    return S.render("".join(b), "#04060C", 0.78)


TOGETHER = {2: night2_together, 3: night3_together, 4: night4_together, 5: night5_together}
TOGETHER_USE = {
    2: "Dusk vignette together shot: timber wharf at the Brewery Wharves, barrels, wort canal, Great Vat, party lamps",
    3: "Dusk vignette together shot: the Chancery Cut under the clerks' lit windows, party gathering",
    4: "Dusk vignette together shot: the Foundry Locks under glowing orange chimneys and steam",
    5: "Dusk vignette together shot: the foot of the Constant, glowing canals converging, party lamps lit",
}


def shot_jobs(only: list[str] | None) -> list[tuple[str, str, int]]:
    """(stem, svg, seed) for each requested shot."""
    out = []
    seed = 400
    for cid in HEROES:
        if only and cid not in only:
            continue
        out.append((f"hero_{cid}", HERO_DRAW[cid](Scene(seed)), seed))
        seed += 1
    for n in NIGHTS:
        key = f"night{n}"
        if only and key not in only and f"night{n}_together" not in only:
            continue
        out.append((f"night{n}_together", TOGETHER[n](Scene(seed)), seed))
        seed += 1
    return out


def write_jobs(only: list[str] | None) -> list[dict]:
    TMP.mkdir(parents=True, exist_ok=True)
    (ROOT / ART).mkdir(parents=True, exist_ok=True)
    jobs = []
    for stem, svg, _seed in shot_jobs(only):
        src = TMP / f"{stem}.svg"
        src.write_text(svg)
        jobs.append({"in": str(src), "out": str(ROOT / ART / f"{stem}.png"), "w": W, "h": H})
    (TMP / "jobs.json").write_text(json.dumps(jobs))
    return jobs


def render(jobs_path: Path) -> None:
    env = os.environ.copy()
    candidates = [
        ROOT / "node_modules",
        Path("/tmp/bb_playwright/node_modules"),
        Path("/usr/lib/node_modules"),
        Path("/usr/local/lib/node_modules"),
    ]
    extra = [str(p) for p in candidates if (p / "playwright").exists()]
    if extra:
        env["NODE_PATH"] = os.pathsep.join(extra + ([env["NODE_PATH"]] if env.get("NODE_PATH") else []))
    subprocess.check_call(["node", str(ROOT / "tools/art/render_batch.js"), str(jobs_path)], env=env)


def finish(only: list[str] | None = None) -> None:
    from PIL import Image
    names = []
    for cid in HEROES:
        if only and cid not in only:
            continue
        names.append(f"hero_{cid}")
    for n in NIGHTS:
        if only and f"night{n}" not in only and f"night{n}_together" not in only:
            continue
        names.append(f"night{n}_together")
    for stem in names:
        p = ROOT / ART / f"{stem}.png"
        if p.exists():
            im = Image.open(p).convert("RGB")
            im.quantize(256, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.FLOYDSTEINBERG).save(p, optimize=True)
    print("dusk vignettes quantised")


def godot_uid(rel: str) -> str:
    alphabet = "abcdefghijklmnopqrstuvwxyz0123456789"
    n = int(hashlib.md5(rel.encode()).hexdigest(), 16)
    chars = []
    for _ in range(13):
        chars.append(alphabet[n % 36])
        n //= 36
    return "uid://" + "".join(chars)


def write_imports() -> None:
    for p in sorted((ROOT / ART).glob("*.png")):
        rel = f"{ART}/{p.name}"
        digest = hashlib.md5(f"res://{rel}".encode()).hexdigest()
        (ROOT / ART / f"{p.name}.import").write_text(
            IMPORT_TMPL.format(uid=godot_uid(rel), name=p.name, digest=digest, rel=rel))
    print("import files written")


def write_mockup() -> None:
    """Contact sheet of the ten hero shots and the four meeting-spot shots."""
    from PIL import Image, ImageDraw, ImageFont
    MW, MH = 1920, 1480
    sheet = Image.new("RGB", (MW, MH), "#0E1420")
    draw = ImageDraw.Draw(sheet)
    try:
        font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 20)
        title = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 28)
    except OSError:
        font = ImageFont.load_default()
        title = font
    draw.text((40, 24), "Dusk vignettes: Nights 2 to 5", fill="#E6E0D2", font=title)
    draw.text((40, 64), "Ten hero shots, then the party together at each night's meeting spot.", fill="#E6E0D2", font=font)
    for i, cid in enumerate(HEROES):
        x, y = 40 + (i % 5) * 376, 110 + (i // 5) * 250
        im = Image.open(ROOT / ART / f"hero_{cid}.png").convert("RGB").resize((360, 202), Image.Resampling.LANCZOS)
        sheet.paste(im, (x, y))
        draw.text((x, y + 210), cid.replace("_", " "), fill="#E6E0D2", font=font)
    for i, n in enumerate(NIGHTS):
        x, y = 40 + (i % 2) * 940, 640 + (i // 2) * 400
        im = Image.open(ROOT / ART / f"night{n}_together.png").convert("RGB").resize((900, 360), Image.Resampling.LANCZOS)
        sheet.paste(im, (x, y))
        draw.text((x, y + 368), f"Night {n} together", fill="#E6E0D2", font=font)
    out = ROOT / MOCKUP
    out.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(out, optimize=True)
    print(f"mockup written to {MOCKUP}")


def main() -> None:
    only = sys.argv[sys.argv.index("--only") + 1].split(",") if "--only" in sys.argv else None
    if "--mockup" in sys.argv:
        write_mockup()
        return
    jobs = write_jobs(only)
    print(f"{len(jobs)} dusk vignette jobs")
    if "--svg-only" not in sys.argv:
        render(TMP / "jobs.json")
        finish(only)
        write_imports()
        if only is None:
            write_mockup()


if __name__ == "__main__":
    main()
