"""Generates the Bell & Brine wordmark and app icon SVGs.

Run: python3 tools/art/gen_logo.py  (needs fonttools)
Letterforms are Cinzel Decorative Black (OFL, tools/art/fonts/), outlined to paths.
"""
from __future__ import annotations

from svgkit import (BONE, BRASS, BRASS_DARK, BRASS_DEEP, BRASS_LIGHT, INK, LAMP, ROOT, TEAL,
                    VERDIGRIS, VERDIGRIS_DARK, Outliner, bell_path, f, lin, polyline, rad, svg_doc,
                    tapered, waves, write)

DECO = ROOT / "tools/art/fonts/CinzelDecorative-Black.ttf"
PLAIN = ROOT / "assets/fonts/cinzel/Cinzel-Variable.ttf"


def setword(deco: Outliner, plain: Outliner, text: str, x: float, base: float, size: float, track: float):
    """Decorative initial capital, Cinzel Black for the rest."""
    d0, w0 = deco.word(text[0], x, base, size * 1.08, 0)
    d1, w1 = plain.word(text[1:], x + w0 + track, base, size, track)
    return d0 + " " + d1, w0 + track + w1


def brass_defs(prefix: str, y0: float, y1: float) -> str:
    """Brass body gradient and verdigris tide gradient in user space between y0 and y1."""
    return (
        lin(f"{prefix}brass", [(0, BRASS_LIGHT, 1), (0.38, "#C9A55A", 1), (0.62, BRASS, 1), (1, BRASS_DARK, 1)],
            0, y0, 0, y1, "userSpaceOnUse")
        + lin(f"{prefix}tide", [(0, VERDIGRIS, 0), (0.55, VERDIGRIS, 0), (0.78, VERDIGRIS, 0.75), (1, VERDIGRIS_DARK, 0.95)],
              0, y0, 0, y1, "userSpaceOnUse")
    )


def metal_layers(d: str, prefix: str, keyline: float, depth: float) -> str:
    """Keyline, extruded shadow, brass face, verdigris tide, edge line."""
    return (
        f'<path d="{d}" fill="{INK}" stroke="{INK}" stroke-width="{f(keyline)}" stroke-linejoin="round"/>'
        f'<path d="{d}" transform="translate(0 {f(depth)})" fill="{BRASS_DEEP}"/>'
        f'<path d="{d}" fill="url(#{prefix}brass)"/>'
        f'<path d="{d}" fill="url(#{prefix}tide)"/>'
    )


def bell_group(cx: float, top: float, h: float, prefix: str, keyline: float) -> str:
    b = bell_path(cx, top, h)
    ccx, ccy, cr = (float(v) for v in b["clapper"].split(","))
    shell = b["body"] + " " + b["lip"]
    return (
        metal_layers(b["crown"], prefix, keyline, 0)
        +
        f'<circle cx="{f(ccx)}" cy="{f(ccy)}" r="{f(cr + keyline / 2)}" fill="{INK}"/>'
        f'<circle cx="{f(ccx)}" cy="{f(ccy)}" r="{f(cr)}" fill="url(#{prefix}brass)"/>'
        + metal_layers(shell, prefix, keyline, h * 0.035)
        + f'<path d="{b["band"]}" fill="{BRASS_DEEP}" opacity="0.55"/>'
        + f'<path d="{b["shine"]}" fill="{BRASS_LIGHT}" opacity="0.55"/>'
    )


def tentacle(segs, w0, w1, keyline, sucker=True) -> str:
    pts = polyline(segs, 48)
    d, suckers = tapered(pts, w0, w1)
    out = (
        f'<path d="{d}" fill="{INK}" stroke="{INK}" stroke-width="{f(keyline)}" stroke-linejoin="round"/>'
        f'<path d="{d}" fill="url(#tent)"/>'
    )
    if sucker:
        out += "".join(
            f'<circle cx="{f(x)}" cy="{f(y)}" r="{f(r)}" fill="{LAMP}" opacity="0.55"/>' for x, y, r in suckers
        )
    return out


def logo() -> str:
    W, H = 1600, 480
    deco = Outliner(DECO)
    plain = Outliner(PLAIN, {"wght": 900})
    base = 360
    bell_w = 250
    gap = 18
    _, w1 = setword(deco, plain, "BELL", 0, base, 100, 4)
    _, w2 = setword(deco, plain, "BRINE", 0, base, 100, 4)
    size = 100 * (1400 - bell_w - 2 * gap) / (w1 + w2)
    d1, w1 = setword(deco, plain, "BELL", 0, base, size, size * 0.04)
    d2, w2 = setword(deco, plain, "BRINE", 0, base, size, size * 0.04)
    total = w1 + gap + bell_w + gap + w2
    x0 = (W - total) / 2
    d1, _ = setword(deco, plain, "BELL", x0, base, size, size * 0.04)
    xb = x0 + w1 + gap
    d2, _ = setword(deco, plain, "BRINE", xb + bell_w + gap, base, size, size * 0.04)
    cap_top = base - size * 0.72
    defs = (
        brass_defs("w", cap_top - 10, base + 6)
        + brass_defs("b", 120, 400)
        + lin("tent", [(0, VERDIGRIS_DARK, 1), (0.5, VERDIGRIS, 1), (1, "#9BD3BE", 1)], 0, 0, 1, 0)
        + lin("water", [(0, TEAL, 0.95), (1, INK, 0)], 0, 0, 0, 1)
        + rad("halo", [(0, LAMP, 0.32), (0.55, LAMP, 0.08), (1, LAMP, 0)])
    )
    bcx = xb + bell_w / 2
    body = []
    # lamp halo behind the bell keeps it the focal point on any dark backdrop
    body.append(f'<ellipse cx="{f(bcx)}" cy="250" rx="210" ry="190" fill="url(#halo)"/>')
    # tentacle rising behind the bell from the water, curling over its shoulder
    body.append(tentacle(
        [((bcx + 96, 418), (bcx + 190, 360), (bcx + 186, 170), (bcx + 92, 104)),
         ((bcx + 92, 104), (bcx + 20, 56), (bcx - 92, 64), (bcx - 118, 128)),
         ((bcx - 118, 128), (bcx - 134, 170), (bcx - 96, 196), (bcx - 82, 166))],
        38, 5, 10))
    body.append(bell_group(bcx, 104, 300, "b", 12))
    amp, aw = deco.word("&", 0, 0, 130)
    amp, _ = deco.word("&", bcx - aw / 2, 318, 130)
    body.append(f'<path d="{amp}" fill="{BRASS_DEEP}" stroke="{BRASS_LIGHT}" stroke-width="2.5" opacity="0.95"/>')
    # wordmark
    body.append(metal_layers(d1, "w", 14, 9))
    body.append(metal_layers(d2, "w", 14, 9))
    # waterline: the brine laps at the letters' feet
    wx0, wx1 = x0 - 40, x0 + total + 40
    body.append(f'<path d="{waves(wx0, wx1, 402, 9, 92, 70)}" fill="{INK}" opacity="0.55"/>')
    body.append(f'<path d="{waves(wx0, wx1, 402, 9, 92, 70)}" fill="url(#water)"/>')
    crest = waves(wx0, wx1, 400, 9, 92, 0).split(" L ")[0]
    body.append(f'<path d="{crest}" fill="none" stroke="{INK}" stroke-width="12" stroke-linecap="round"/>')
    body.append(f'<path d="{crest}" fill="none" stroke="{VERDIGRIS}" stroke-width="5" stroke-linecap="round"/>')
    # small tentacle tip breaking the surface under the E, and one under the first B
    # brass rule with rivets under the water
    ry = 476
    body.append(f'<rect x="{f(x0 + 140)}" y="{ry}" width="{f(total - 280)}" height="10" rx="5" fill="{INK}"/>')
    body.append(f'<rect x="{f(x0 + 144)}" y="{ry + 2}" width="{f(total - 288)}" height="6" rx="3" fill="{BRASS}"/>')
    for x in (x0 + 140, x0 + total - 140, bcx):
        body.append(f'<circle cx="{f(x)}" cy="{ry + 5}" r="11" fill="{INK}"/>'
                    f'<circle cx="{f(x)}" cy="{ry + 5}" r="7" fill="{BRASS_LIGHT}"/>')
    return svg_doc(W, H, '<g transform="translate(0 -40)">' + "".join(body) + "</g>", defs)


def icon() -> str:
    S = 512
    defs = (
        brass_defs("b", 96, 430)
        + lin("plate", [(0, "#1B2433", 1), (1, INK, 1)])
        + lin("rim", [(0, BRASS_LIGHT, 1), (0.5, BRASS, 1), (1, BRASS_DARK, 1)])
        + lin("tent", [(0, VERDIGRIS_DARK, 1), (0.5, VERDIGRIS, 1), (1, "#9BD3BE", 1)], 0, 0, 1, 0)
        + lin("water", [(0, VERDIGRIS_DARK, 1), (1, TEAL, 1)])
        + rad("halo", [(0, LAMP, 0.45), (0.6, LAMP, 0.1), (1, LAMP, 0)])
        + '<clipPath id="pc"><rect x="28" y="28" width="456" height="456" rx="80"/></clipPath>'
    )
    body = [
        f'<rect x="8" y="8" width="496" height="496" rx="96" fill="url(#rim)"/>',
        f'<rect x="22" y="22" width="468" height="468" rx="84" fill="{INK}"/>',
        f'<rect x="28" y="28" width="456" height="456" rx="80" fill="url(#plate)"/>',
        f'<circle cx="256" cy="230" r="190" fill="url(#halo)"/>',
    ]
    body.append(tentacle(
        [((340, 440), (440, 360), (436, 170), (346, 100)),
         ((346, 100), (274, 50), (150, 58), (124, 124)),
         ((124, 124), (108, 168), (146, 192), (160, 162))],
        48, 7, 12).join(['<g clip-path="url(#pc)">', '</g>']))
    body.append(bell_group(256, 104, 290, "b", 14))
    # water across the base, clipped by the plate's rounded corners
    body.append(f'<g clip-path="url(#pc)"><path d="{waves(0, 512, 418, 12, 110, 120)}" fill="url(#water)"/>'
                 f'<path d="{waves(0, 512, 418, 12, 110, 0).split(" L ")[0]}" fill="none" stroke="{BONE}" '
                 f'stroke-width="6" stroke-linecap="round" opacity="0.8"/></g>')
    for x, y in ((64, 64), (448, 64), (64, 448), (448, 448)):
        body.append(f'<circle cx="{x}" cy="{y}" r="11" fill="{INK}"/><circle cx="{x}" cy="{y}" r="7" fill="{BRASS}"/>')
    return svg_doc(S, S, "".join(body), defs)


if __name__ == "__main__":
    write("assets/ui/logo/bell_and_brine_logo.svg", logo())
    write("assets/ui/logo/bell_and_brine_icon.svg", icon())
    print("logo and icon written")
