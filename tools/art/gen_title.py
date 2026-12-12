"""Generates the layered night-canal background for the title screen.

Run: python3 tools/art/gen_title.py
Six 2048 x 1152 layers (a 64 px margin each side of 1920 x 1080 for parallax),
back to front: sky, far, mid, fog, canal, near. Placeholder vector art: the final
background may be repainted at the playable slice (see the art guide).
"""
from __future__ import annotations

import math

from svgkit import (BILE, BONE, BRASS, BRASS_DARK, BRASS_LIGHT, INK, LAMP, PLUM, TEAL, f, lin, rad,
                    rng, svg_doc, waves, write)

W, H = 2048, 1152
HORIZON = 800  # quay line where buildings meet the canal


def sky() -> str:
    r = rng(1)
    defs = (
        lin("sky", [(0, "#070A12", 1), (0.55, INK, 1), (0.85, "#1C2738", 1), (1, "#27324A", 1)])
        + rad("moonhalo", [(0, BONE, 0.22), (0.4, LAMP, 0.06), (1, LAMP, 0)])
        + lin("moon", [(0, "#F1ECDF", 1), (1, "#BDB6A6", 1)], 0, 0, 1, 1)
    )
    b = [f'<rect width="{W}" height="{H}" fill="url(#sky)"/>']
    for _ in range(90):
        x, y = r.uniform(0, W), r.uniform(0, 520)
        b.append(f'<circle cx="{f(x)}" cy="{f(y)}" r="{f(r.uniform(0.8, 2.0))}" fill="{BONE}" '
                 f'opacity="{f(r.uniform(0.15, 0.55))}"/>')
    mx, my = 1720, 220
    b.append(f'<circle cx="{mx}" cy="{my}" r="300" fill="url(#moonhalo)"/>')
    b.append(f'<circle cx="{mx}" cy="{my}" r="74" fill="url(#moon)"/>')
    for dx, dy, cr in ((-28, -18, 14), (24, 24, 10), (0, -34, 7), (40, -10, 6)):
        b.append(f'<circle cx="{mx + dx}" cy="{my + dy}" r="{cr}" fill="#A7A08F" opacity="0.35"/>')
    # thin plum clouds across the moon
    for cx, cy, rx, ry, a in ((1420, 260, 260, 18, 0.55), (1700, 300, 300, 14, 0.5), (500, 180, 380, 16, 0.35),
                              (900, 330, 420, 20, 0.3), (1180, 140, 260, 12, 0.3)):
        b.append(f'<ellipse cx="{cx}" cy="{cy}" rx="{rx}" ry="{ry}" fill="{PLUM}" opacity="{a}"/>')
    return svg_doc(W, H, "".join(b), defs)


def roofline(r, x0: float, x1: float, base: float, hmin: float, hmax: float, wmin: float, wmax: float,
             fill: str, windows: str | None, win_p: float, chimney_p: float) -> list[str]:
    out = []
    x = x0
    while x < x1:
        w = r.uniform(wmin, wmax)
        h = r.uniform(hmin, hmax)
        top = base - h
        kind = r.random()
        if kind < 0.4:  # gable
            peak = top - r.uniform(30, 70)
            d = f"M {f(x)} {base} L {f(x)} {f(top)} L {f(x + w / 2)} {f(peak)} L {f(x + w)} {f(top)} L {f(x + w)} {base} Z"
        elif kind < 0.7:  # mansard
            d = (f"M {f(x)} {base} L {f(x)} {f(top)} L {f(x + 12)} {f(top - 34)} L {f(x + w - 12)} {f(top - 34)} "
                 f"L {f(x + w)} {f(top)} L {f(x + w)} {base} Z")
        else:  # flat with parapet
            d = f"M {f(x)} {base} L {f(x)} {f(top)} L {f(x + w)} {f(top)} L {f(x + w)} {base} Z"
        out.append(f'<path d="{d}" fill="{fill}"/>')
        if r.random() < chimney_p:
            cx = x + r.uniform(10, w - 30)
            ch = r.uniform(30, 70)
            out.append(f'<rect x="{f(cx)}" y="{f(top - ch)}" width="16" height="{f(ch + 4)}" fill="{fill}"/>')
            out.append(f'<rect x="{f(cx - 3)}" y="{f(top - ch)}" width="22" height="6" fill="{fill}"/>')
        if r.random() < chimney_p * 0.4:  # brass steam pipe
            px = x + r.uniform(8, w - 8)
            out.append(f'<path d="M {f(px)} {f(top + 20)} L {f(px)} {f(top - 50)} Q {f(px)} {f(top - 70)} '
                       f'{f(px + 20)} {f(top - 70)}" fill="none" stroke="{BRASS_DARK}" stroke-width="5" opacity="0.6"/>')
        if windows:
            cols = max(1, int((w - 20) // 30))
            rows = max(1, int((h - 30) // 46))
            for i in range(cols):
                for j in range(rows):
                    if r.random() < win_p:
                        wx = x + 14 + i * 30
                        wy = top + 20 + j * 46
                        out.append(f'<rect x="{f(wx)}" y="{f(wy)}" width="12" height="20" rx="2" fill="{windows}" '
                                   f'opacity="{f(r.uniform(0.45, 0.95))}"/>')
        x += w + r.uniform(-6, 10)
    return out


def bell_tower(cx: float, base: float, fill: str, rim: str, top: float = 360) -> list[str]:
    w = 150
    out = [
        f'<rect x="{f(cx - w / 2)}" y="{top}" width="{w}" height="{f(base - top)}" fill="{fill}"/>',
        # rim light on the upper-left edge (key light)
        f'<rect x="{f(cx - w / 2)}" y="{top}" width="5" height="{f(base - top)}" fill="{rim}" opacity="0.35"/>',
        # belfry
        f'<rect x="{f(cx - w / 2 - 12)}" y="{top - 10}" width="{w + 24}" height="16" fill="{fill}"/>',
        f'<rect x="{f(cx - w / 2 + 6)}" y="{top - 150}" width="{w - 12}" height="150" fill="{fill}"/>',
        f'<path d="M {f(cx - 44)} {top - 14} L {f(cx - 44)} {top - 96} Q {f(cx)} {top - 140} {f(cx + 44)} {top - 96} '
        f'L {f(cx + 44)} {top - 14} Z" fill="#0A0E16"/>',
        # spire
        f'<path d="M {f(cx - w / 2)} {top - 150} L {f(cx)} {top - 330} L {f(cx + w / 2)} {top - 150} Z" fill="{fill}"/>',
        f'<rect x="{f(cx - 2)}" y="{top - 380}" width="4" height="60" fill="{BRASS_DARK}"/>',
        f'<circle cx="{f(cx)}" cy="{top - 384}" r="6" fill="{BRASS}"/>',
    ]
    # the bell inside the belfry, lit warm
    by = top - 104
    out.append(f'<path d="M {f(cx)} {by} C {f(cx + 22)} {by} {f(cx + 24)} {by + 30} {f(cx + 26)} {by + 46} '
               f'L {f(cx + 34)} {by + 62} L {f(cx - 34)} {by + 62} L {f(cx - 26)} {by + 46} '
               f'C {f(cx - 24)} {by + 30} {f(cx - 22)} {by} {f(cx)} {by} Z" fill="{BRASS}"/>')
    out.append(f'<rect x="{f(cx - 34)}" y="{by + 60}" width="68" height="5" fill="{BRASS_LIGHT}" opacity="0.7"/>')
    # clock face
    cy = top + 110
    out.append(f'<circle cx="{f(cx)}" cy="{cy}" r="46" fill="{BRASS_DARK}"/>')
    out.append(f'<circle cx="{f(cx)}" cy="{cy}" r="40" fill="{LAMP}" opacity="0.85"/>')
    for i in range(12):
        a = i * math.pi / 6
        out.append(f'<rect x="{f(cx - 1.5)}" y="{cy - 38}" width="3" height="8" fill="{INK}" '
                   f'transform="rotate({f(math.degrees(a))} {f(cx)} {cy})"/>')
    out.append(f'<path d="M {f(cx)} {cy} L {f(cx)} {cy - 30}" stroke="{INK}" stroke-width="4" stroke-linecap="round"/>')
    out.append(f'<path d="M {f(cx)} {cy} L {f(cx + 18)} {cy + 8}" stroke="{INK}" stroke-width="5" stroke-linecap="round"/>')
    # windows down the shaft
    for j in range(5):
        out.append(f'<rect x="{f(cx - 8)}" y="{cy + 80 + j * 64}" width="16" height="30" rx="8" fill="{LAMP}" opacity="0.55"/>')
    return out


def far() -> str:
    r = rng(2)
    b = roofline(r, -20, W + 20, HORIZON - 40, 150, 320, 70, 150, "#161D2A", "#7D6A4E", 0.12, 0.5)
    b += bell_tower(400, HORIZON - 30, "#121926", LAMP)
    return svg_doc(W, H, "".join(b))


def gas_lamp(x: float, base: float, h: float, fill: str, glow_id: str, glow_r: float) -> list[str]:
    head = base - h
    return [
        f'<circle cx="{f(x)}" cy="{f(head + 10)}" r="{f(glow_r)}" fill="url(#{glow_id})"/>',
        f'<rect x="{f(x - 4)}" y="{f(head + 22)}" width="8" height="{f(h - 22)}" fill="{fill}"/>',
        f'<rect x="{f(x - 10)}" y="{f(base - 16)}" width="20" height="16" fill="{fill}"/>',
        f'<path d="M {f(x - 12)} {f(head)} L {f(x + 12)} {f(head)} L {f(x + 8)} {f(head + 24)} L {f(x - 8)} {f(head + 24)} Z" '
        f'fill="{LAMP}"/>',
        f'<path d="M {f(x - 15)} {f(head + 1)} L {f(x)} {f(head - 12)} L {f(x + 15)} {f(head + 1)} Z" fill="{fill}"/>',
    ]


def mid() -> str:
    r = rng(3)
    defs = rad("lampglow", [(0, LAMP, 0.55), (0.3, LAMP, 0.18), (1, LAMP, 0)])
    b = roofline(r, -20, 760, HORIZON, 140, 300, 90, 170, "#1F2633", LAMP, 0.22, 0.6)
    b += roofline(r, 1460, W + 20, HORIZON, 160, 320, 90, 170, "#1F2633", LAMP, 0.22, 0.6)
    # a low iron footbridge across the canal in the middle distance
    b.append(f'<path d="M 700 {HORIZON} Q 1020 {HORIZON - 120} 1500 {HORIZON} L 1500 {HORIZON - 18} '
             f'Q 1020 {HORIZON - 140} 700 {HORIZON - 18} Z" fill="#1A202B"/>')
    for i in range(16):
        x = 740 + i * 48
        t = (x - 700) / 800
        y = HORIZON - 18 - 4 * 122 * t * (1 - t)
        b.append(f'<rect x="{f(x)}" y="{f(y - 34)}" width="4" height="34" fill="#1A202B"/>')
    b.append(f'<path d="M 700 {HORIZON - 52} Q 1020 {HORIZON - 174} 1500 {HORIZON - 52}" fill="none" '
             f'stroke="#1A202B" stroke-width="6"/>')
    for x in (180, 520, 1560, 1880):
        b += gas_lamp(x, HORIZON + 4, 150, "#141A24", "lampglow", 120)
    # quay wall
    b.append(f'<rect x="-20" y="{HORIZON}" width="{W + 40}" height="22" fill="#1B212C"/>')
    b.append(f'<rect x="-20" y="{HORIZON}" width="{W + 40}" height="3" fill="{LAMP}" opacity="0.25"/>')
    return svg_doc(W, H, "".join(b), defs)


def fog() -> str:
    defs = (
        lin("fogA", [(0, BONE, 0), (0.45, BONE, 0.16), (1, BONE, 0)])
        + lin("fogB", [(0, "#9FB4C0", 0), (0.5, "#9FB4C0", 0.13), (1, "#9FB4C0", 0)])
    )
    b = [
        f'<path d="{waves(-40, W + 40, 680, 26, 520, 200)}" fill="url(#fogA)"/>',
        f'<path d="{waves(-40, W + 40, 770, 18, 380, 160)}" fill="url(#fogB)"/>',
        f'<path d="{waves(-40, W + 40, 560, 30, 700, 160)}" fill="url(#fogB)" opacity="0.6"/>',
    ]
    return svg_doc(W, H, "".join(b), defs)


def canal() -> str:
    r = rng(5)
    defs = (
        lin("water", [(0, "#163C44", 1), (0.35, TEAL, 1), (1, "#071015", 1)])
        + lin("streak", [(0, LAMP, 0.6), (1, LAMP, 0)])
        + rad("bile", [(0, BILE, 0.5), (1, BILE, 0)])
    )
    top = HORIZON + 20
    b = [f'<rect x="0" y="{top}" width="{W}" height="{H - top}" fill="url(#water)"/>']
    # lamp reflections broken into ripples
    for x in (180, 520, 1560, 1880, 400):
        for i in range(14):
            y = top + 10 + i * 22
            w = r.uniform(14, 40) * (1 + i * 0.05)
            b.append(f'<rect x="{f(x - w / 2 + r.uniform(-8, 8))}" y="{f(y)}" width="{f(w)}" height="4" rx="2" '
                     f'fill="{LAMP}" opacity="{f(max(0.05, 0.5 - i * 0.034))}"/>')
    # ripple lines
    for _ in range(70):
        x = r.uniform(0, W)
        y = r.uniform(top + 20, H)
        w = r.uniform(40, 160)
        b.append(f'<rect x="{f(x)}" y="{f(y)}" width="{f(w)}" height="2" rx="1" fill="{BONE}" '
                 f'opacity="{f(r.uniform(0.04, 0.12))}"/>')
    # something below the surface: bile-lit eyes and a breaking tentacle
    for x, y in ((760, 930), (790, 926), (1380, 1010)):
        b.append(f'<circle cx="{x}" cy="{y}" r="34" fill="url(#bile)"/>')
        b.append(f'<ellipse cx="{x}" cy="{y}" rx="6" ry="3" fill="#B6E38F" opacity="0.85"/>')
    b.append(f'<path d="M 1300 1040 C 1290 980 1340 940 1320 900 C 1312 884 1296 888 1300 902 '
             f'C 1310 930 1270 960 1278 1040 Z" fill="#0A1A1E"/>')
    b.append(f'<path d="{waves(1250, 1360, 1040, 5, 40, 8)}" fill="{BONE}" opacity="0.18"/>')
    return svg_doc(W, H, "".join(b), defs)


def near() -> str:
    defs = (
        rad("bigglow", [(0, LAMP, 0.6), (0.25, LAMP, 0.22), (1, LAMP, 0)])
        + lin("stone", [(0, "#232A36", 1), (1, "#0B0F17", 1)])
    )
    b = []
    # quay corners framing the bottom edge
    b.append(f'<path d="M -20 {H} L -20 960 L 260 948 L 430 990 L 470 {H} Z" fill="url(#stone)"/>')
    b.append(f'<path d="M {W + 20} {H} L {W + 20} 930 L 1800 940 L 1600 1000 L 1570 {H} Z" fill="url(#stone)"/>')
    b.append(f'<path d="M -20 960 L 260 948 L 430 990" fill="none" stroke="{LAMP}" stroke-width="3" opacity="0.3"/>')
    # railing on the left quay
    for i in range(9):
        x = 10 + i * 46
        b.append(f'<rect x="{x}" y="{870 + i * 4}" width="7" height="{90 - i * 2}" fill="#0A0D14"/>')
    b.append('<path d="M 0 872 L 430 908" stroke="#0A0D14" stroke-width="10"/>')
    b.append('<path d="M 0 912 L 430 944" stroke="#0A0D14" stroke-width="6"/>')
    # big gas lamp, right quay
    x, base, hh = 1740, 945, 520
    head = base - hh
    b.append(f'<circle cx="{x}" cy="{head + 16}" r="260" fill="url(#bigglow)"/>')
    b.append(f'<rect x="{x - 9}" y="{head + 40}" width="18" height="{hh - 40}" fill="#090C12"/>')
    b.append(f'<rect x="{x - 22}" y="{base - 40}" width="44" height="40" fill="#090C12"/>')
    b.append(f'<path d="M {x - 30} {head} L {x + 30} {head} L {x + 20} {head + 48} L {x - 20} {head + 48} Z" fill="{LAMP}"/>')
    b.append(f'<path d="M {x - 36} {head + 2} L {x} {head - 30} L {x + 36} {head + 2} Z" fill="#090C12"/>')
    b.append(f'<rect x="{x - 24}" y="{head + 46}" width="48" height="8" fill="#090C12"/>')
    b.append(f'<path d="M {x} {head + 120} Q {x - 70} {head + 110} {x - 90} {head + 150}" stroke="#090C12" '
             f'stroke-width="8" fill="none"/>')
    # mooring bollard and coiled rope
    b.append('<path d="M 1640 1000 L 1640 960 Q 1660 944 1680 960 L 1680 1000 Z" fill="#090C12"/>')
    # a tentacle hooked over the left quay edge
    b.append('<path d="M 330 1152 C 340 1060 360 1000 420 980 C 460 968 488 990 476 1014 C 468 1030 446 1024 448 1010 '
             'C 450 996 428 994 410 1010 C 380 1040 380 1100 392 1152 Z" fill="#06100F"/>')
    b.append(f'<path d="M 420 980 C 460 968 488 990 476 1014" fill="none" stroke="{BILE}" stroke-width="3" opacity="0.6"/>')
    return svg_doc(W, H, "".join(b), defs)


if __name__ == "__main__":
    for name, fn in (("sky", sky), ("far", far), ("mid", mid), ("fog", fog), ("canal", canal), ("near", near)):
        write(f"assets/ui/title/title_bg_{name}.svg", fn())
    print("title layers written")
