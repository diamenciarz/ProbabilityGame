"""Night 1 story panels: intro (1-5), boss approach (6) and outro (7-9).

Run: python3 tools/art/gen_story.py && node tools/art/render_batch.js /tmp/bb_story/jobs.json
     python3 tools/art/gen_story.py --finish   (quantises the PNGs; run after rendering)

Each panel is a painted 1920 x 1080 PNG in assets/story/night1/panel_NN.png,
drawn as an SVG with the same paint filter as the sprites (displacement and
grain), then rasterised. The pictures follow docs/campaign/first-night.md
sections 3.1 (intro), 3.2 (boss approach) and 3.7 (outro). Monsters and heroes
reuse the sprite draw functions from gen_sprites.py so they match the fight.

Panel 5 is the empty bridge: the story screen stands the party's class poses
(assets/sprites/classes/<class>/pose.png) on it at BRIDGE_SLOTS.
"""
from __future__ import annotations

import json
import math
import random
import sys
from pathlib import Path

import gen_sprites as G
from svgkit import ROOT, bell_path, f

W, H = 1920, 1080
TMP = Path("/tmp/bb_story")
OUT = "assets/story/night1/panel_%02d.png"

INK, NIGHT0, NIGHT1, NIGHT2 = "#0E1420", "#0A1220", "#14243A", "#22394F"
DUSK_V, DUSK_O, DUSK_Y = "#4A3A5E", "#C9774A", "#E8B36A"
LAMP, LAMP_SOFT, BRASS, BRONZE, BONE = "#F2C26B", "#D9B98A", "#B08D46", "#A87A3D", "#E6E0D2"
CANAL, CANAL2, STONE, STONE_D, STONE_L = "#163C44", "#1E5560", "#3A3E48", "#23262E", "#5A5F6A"
WOOD, WOOD_D = "#5A4630", "#33281C"

# Panel 5: where the story screen puts each hero's pose (feet point, pose scale).
BRIDGE_SLOTS = [(660, 812), (880, 800), (1100, 800), (1320, 812)]
BRIDGE_POSE_SCALE = 0.62


class Scene:
    def __init__(self, seed: int) -> None:
        self.P = G.Paint()
        self.defs: list[str] = []
        self.ids = 0
        self.r = random.Random(seed)
        self.seed = seed

    def uid(self, p: str) -> str:
        self.ids += 1
        return f"{p}{self.ids}"

    def lin(self, stops, x1=0, y1=0, x2=0, y2=1) -> str:
        i = self.uid("l")
        s = "".join(f'<stop offset="{f(o)}" stop-color="{c}" stop-opacity="{f(a)}"/>' for o, c, a in stops)
        self.defs.append(f'<linearGradient id="{i}" x1="{f(x1)}" y1="{f(y1)}" x2="{f(x2)}" y2="{f(y2)}">{s}</linearGradient>')
        return f"url(#{i})"

    def rad(self, stops) -> str:
        i = self.uid("r")
        s = "".join(f'<stop offset="{f(o)}" stop-color="{c}" stop-opacity="{f(a)}"/>' for o, c, a in stops)
        self.defs.append(f'<radialGradient id="{i}">{s}</radialGradient>')
        return f"url(#{i})"

    # ---------------------------------------------------------- pieces

    def glow(self, x, y, r, c=LAMP, op=0.8) -> str:
        return f'<circle cx="{f(x)}" cy="{f(y)}" r="{f(r)}" fill="{self.rad([(0, c, op), (0.35, c, op * 0.35), (1, c, 0)])}"/>'

    def sky(self, stops) -> str:
        return f'<rect width="{W}" height="{H}" fill="{self.lin(stops)}"/>'

    def stars(self, n, ymax, op=0.7) -> str:
        out = []
        for _ in range(n):
            x, y, r = self.r.uniform(0, W), self.r.uniform(0, ymax), self.r.uniform(0.8, 2.2)
            out.append(f'<circle cx="{f(x)}" cy="{f(y)}" r="{f(r)}" fill="{BONE}" opacity="{f(self.r.uniform(0.3, op))}"/>')
        return "".join(out)

    def moon(self, x, y, r) -> str:
        return (self.glow(x, y, r * 4, "#C8D6DE", 0.35)
                + f'<circle cx="{f(x)}" cy="{f(y)}" r="{f(r)}" fill="{self.lin([(0, "#F3EEDC", 1), (1, "#B9C2C0", 1)], 0, 0, 1, 1)}"/>'
                + f'<circle cx="{f(x + r * 0.3)}" cy="{f(y - r * 0.2)}" r="{f(r * 0.22)}" fill="#9AA5A6" opacity="0.35"/>'
                + f'<circle cx="{f(x - r * 0.35)}" cy="{f(y + r * 0.3)}" r="{f(r * 0.14)}" fill="#9AA5A6" opacity="0.3"/>')

    def house(self, x, base, w, h, c, win_p, roof: str) -> str:
        top = base - h
        if roof == "gable":
            d = f"M {f(x)} {f(base)} L {f(x)} {f(top)} L {f(x + w / 2)} {f(top - w * 0.55)} L {f(x + w)} {f(top)} L {f(x + w)} {f(base)} Z"
        elif roof == "step":
            s = w / 6
            d = (f"M {f(x)} {f(base)} L {f(x)} {f(top)} L {f(x + s)} {f(top)} L {f(x + s)} {f(top - s)} L {f(x + 2 * s)} {f(top - s)} "
                 f"L {f(x + 2 * s)} {f(top - 2 * s)} L {f(x + 4 * s)} {f(top - 2 * s)} L {f(x + 4 * s)} {f(top - s)} L {f(x + 5 * s)} {f(top - s)} "
                 f"L {f(x + 5 * s)} {f(top)} L {f(x + w)} {f(top)} L {f(x + w)} {f(base)} Z")
        else:
            d = f"M {f(x)} {f(base)} L {f(x)} {f(top)} L {f(x + w)} {f(top - 8)} L {f(x + w)} {f(base)} Z"
        out = [f'<path d="{d}" fill="{c}"/>']
        if self.r.random() < 0.55:  # chimney
            cx = x + w * self.r.uniform(0.15, 0.75)
            out.append(f'<rect x="{f(cx)}" y="{f(top - w * 0.6)}" width="{f(w * 0.12)}" height="{f(w * 0.6)}" fill="{c}"/>')
        rows, cols = max(1, int(h / (w * 0.42))), 2 if w < 60 else 3
        for i in range(rows):
            for j in range(cols):
                if self.r.random() < win_p:
                    wx = x + w * (0.18 + j * (0.64 / max(1, cols - 1)) if cols > 1 else 0.4) - w * 0.06
                    wy = top + 10 + i * (h - 20) / rows
                    ww, wh = w * 0.12, min(h / rows * 0.45, w * 0.2)
                    out.append(f'<rect x="{f(wx)}" y="{f(wy)}" width="{f(ww)}" height="{f(wh)}" fill="{LAMP}" opacity="{f(self.r.uniform(0.55, 0.95))}"/>')
        return "".join(out)

    def skyline(self, base, hmin, hmax, c, win_p, x0=-40, x1=W + 40, wmin=50, wmax=110) -> str:
        out, x = [], x0
        while x < x1:
            w = self.r.uniform(wmin, wmax)
            h = self.r.uniform(hmin, hmax)
            out.append(self.house(x, base, w, h, c, win_p, self.r.choice(["gable", "gable", "step", "flat"])))
            x += w + self.r.uniform(-6, 4)
        return "".join(out)

    def steam(self, x, y, s=1.0, op=0.35, n=5) -> str:
        out = []
        for k in range(n):
            out.append(f'<ellipse cx="{f(x + k * 14 * s + self.r.uniform(-6, 6))}" cy="{f(y - k * 26 * s)}" rx="{f((16 + k * 9) * s)}" '
                       f'ry="{f((12 + k * 6) * s)}" fill="#AEB6BE" opacity="{f(op * (1 - k / (n + 1)))}" filter="url(#soft)"/>')
        return "".join(out)

    def water(self, y0, y1, top=CANAL2, bottom=NIGHT0) -> str:
        return f'<rect x="0" y="{f(y0)}" width="{W}" height="{f(y1 - y0)}" fill="{self.lin([(0, top, 1), (1, bottom, 1)])}"/>'

    def ripples_band(self, y0, y1, n, c=BONE, op=0.18) -> str:
        out = []
        for _ in range(n):
            y = self.r.uniform(y0, y1)
            x = self.r.uniform(-50, W)
            ln = self.r.uniform(40, 160) * (0.5 + (y - y0) / max(1, y1 - y0))
            out.append(f'<path d="M {f(x)} {f(y)} q {f(ln / 2)} -3 {f(ln)} 0" stroke="{c}" stroke-width="2" fill="none" opacity="{f(op * self.r.uniform(0.4, 1))}"/>')
        return "".join(out)

    def reflection(self, x, y0, y1, c=LAMP, w=26, op=0.7) -> str:
        out = []
        y = y0
        while y < y1:
            t = (y - y0) / max(1, y1 - y0)
            ln = w * (1.4 - t) * self.r.uniform(0.6, 1.3)
            out.append(f'<path d="M {f(x - ln / 2 + self.r.uniform(-6, 6))} {f(y)} l {f(ln)} 0" stroke="{c}" stroke-width="{f(3 + 2 * (1 - t))}" '
                       f'stroke-linecap="round" opacity="{f(op * (1 - t))}"/>')
            y += self.r.uniform(7, 13)
        return "".join(out)

    def lamp_post(self, x, base, h, lit=True, s=1.0) -> str:
        top = base - h
        out = [f'<path d="M {f(x - 4 * s)} {f(base)} L {f(x - 3 * s)} {f(top + 20 * s)} L {f(x + 3 * s)} {f(top + 20 * s)} L {f(x + 4 * s)} {f(base)} Z" fill="{INK}"/>',
               f'<rect x="{f(x - 9 * s)}" y="{f(base - 10 * s)}" width="{f(18 * s)}" height="{f(10 * s)}" fill="{INK}"/>',
               f'<path d="M {f(x - 12 * s)} {f(top + 20 * s)} L {f(x + 12 * s)} {f(top + 20 * s)} L {f(x + 9 * s)} {f(top - 8 * s)} L {f(x - 9 * s)} {f(top - 8 * s)} Z" '
               f'fill="{LAMP if lit else "#3B3A3F"}" stroke="{INK}" stroke-width="{f(3 * s)}"/>',
               f'<path d="M {f(x - 13 * s)} {f(top - 8 * s)} L {f(x)} {f(top - 20 * s)} L {f(x + 13 * s)} {f(top - 8 * s)} Z" fill="{INK}"/>']
        if lit:
            out.insert(0, self.glow(x, top + 6 * s, 110 * s, LAMP, 0.55))
        return "".join(out)

    def char(self, draw, x, y, s, q=None, flip=False, extra="") -> str:
        q = q or G.pose("idle", 1)
        sx = -s if flip else s
        return f'<g transform="translate({f(x)} {f(y)}) scale({f(sx)} {f(s)})"{extra}>{draw(self.P, q)}</g>'

    def silhouette(self, draw, x, y, s, q=None, flip=False, rim=LAMP_SOFT) -> str:
        return self.char(draw, x, y, s, q, flip, ' filter="url(#sil)"') if rim else ""

    def gear(self, cx, cy, r, teeth, c=BRASS, rot=0.0) -> str:
        pts = []
        for i in range(teeth * 4):
            a = math.radians(rot) + i * 2 * math.pi / (teeth * 4)
            rr = r if (i % 4) in (0, 1) else r * 0.86
            pts.append(f"{f(cx + rr * math.cos(a))},{f(cy + rr * math.sin(a))}")
        return (f'<polygon points="{" ".join(pts)}" fill="{self.P(c)}" stroke="{self.P.edge(c)}" stroke-width="4"/>'
                f'<circle cx="{f(cx)}" cy="{f(cy)}" r="{f(r * 0.55)}" fill="none" stroke="{self.P.edge(c)}" stroke-width="5"/>'
                + "".join(f'<path d="M {f(cx)} {f(cy)} L {f(cx + r * 0.55 * math.cos(math.radians(rot + k * 60)))} {f(cy + r * 0.55 * math.sin(math.radians(rot + k * 60)))}" '
                          f'stroke="{self.P.edge(c)}" stroke-width="6"/>' for k in range(6))
                + f'<circle cx="{f(cx)}" cy="{f(cy)}" r="{f(r * 0.14)}" fill="{INK}"/>')

    def big_bell(self, cx, top, h, c=BRONZE, op=1.0) -> str:
        b = bell_path(cx, top, h)
        x, y, r = (float(v) for v in b["clapper"].split(","))
        return (f'<g opacity="{f(op)}"><path d="{b["crown"]}" fill="{self.P(c)}" stroke="{self.P.edge(c)}" stroke-width="5"/>'
                f'<path d="{b["body"]}" fill="{self.P(c)}" stroke="{self.P.edge(c)}" stroke-width="6"/>'
                f'<path d="{b["band"]}" fill="{BRASS}" opacity="0.8"/><path d="{b["shine"]}" fill="#F3D9A0" opacity="0.45"/>'
                f'<path d="{b["lip"]}" fill="{self.P(c)}" stroke="{self.P.edge(c)}" stroke-width="5"/>'
                f'<circle cx="{f(x)}" cy="{f(y)}" r="{f(r)}" fill="#4A3418"/></g>')

    def dark_ring(self, cx, cy, rx, ry, glow_c=BRONZE) -> str:
        out = [self.glow(cx, cy, rx * 1.3, glow_c, 0.35)]
        out.append(f'<ellipse cx="{f(cx)}" cy="{f(cy)}" rx="{f(rx)}" ry="{f(ry)}" fill="{self.rad([(0, "#02050A", 1), (0.7, "#061016", 0.95), (1, CANAL, 0)])}"/>')
        for k in range(1, 5):
            out.append(f'<ellipse cx="{f(cx)}" cy="{f(cy)}" rx="{f(rx * (1 + k * 0.22))}" ry="{f(ry * (1 + k * 0.22))}" fill="none" '
                       f'stroke="{BONE if k % 2 else glow_c}" stroke-width="{f(4 - k * 0.6)}" opacity="{f(0.45 - k * 0.08)}"/>')
        return "".join(out)

    def render(self, body: str, grade: str = "#0E1420", vign: float = 0.7) -> str:
        s = self.seed
        defs = "".join(self.P.defs.values()) + "".join(self.defs)
        defs += (f'<filter id="paint" x="0" y="0" width="100%" height="100%">'
                 f'<feTurbulence type="fractalNoise" baseFrequency="0.011" numOctaves="3" seed="{s}" result="n"/>'
                 f'<feDisplacementMap in="SourceGraphic" in2="n" scale="9" xChannelSelector="R" yChannelSelector="G" result="d"/>'
                 f'<feTurbulence type="fractalNoise" baseFrequency="0.35" numOctaves="2" seed="{s + 7}" result="g"/>'
                 f'<feColorMatrix in="g" type="matrix" values="0 0 0 0 0.06  0 0 0 0 0.06  0 0 0 0 0.09  0 0 0 -1.4 0.82" result="ga"/>'
                 f'<feComposite in="ga" in2="d" operator="in" result="grain"/>'
                 f'<feComposite in="grain" in2="d" operator="over"/></filter>'
                 f'<filter id="soft" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="8"/></filter>'
                 f'<filter id="fog" x="-20%" y="-50%" width="140%" height="200%"><feGaussianBlur stdDeviation="30"/></filter>'
                 # silhouette with a thin warm rim on the upper left
                 f'<filter id="sil" x="-20%" y="-20%" width="140%" height="140%">'
                 f'<feFlood flood-color="{LAMP_SOFT}"/><feComposite in2="SourceAlpha" operator="in" result="rim"/>'
                 f'<feFlood flood-color="#070A10"/><feComposite in2="SourceAlpha" operator="in" result="dark"/>'
                 f'<feOffset in="dark" dx="3" dy="3" result="darko"/><feComposite in="darko" in2="SourceAlpha" operator="in" result="inner"/>'
                 f'<feMerge><feMergeNode in="rim"/><feMergeNode in="inner"/></feMerge></filter>'
                 f'<radialGradient id="vig" cx="0.5" cy="0.48" r="0.75"><stop offset="0.55" stop-color="{grade}" stop-opacity="0"/>'
                 f'<stop offset="1" stop-color="{grade}" stop-opacity="{f(vign)}"/></radialGradient>')
        return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}"><defs>{defs}</defs>'
                f'<g filter="url(#paint)">{body}</g><rect width="{W}" height="{H}" fill="url(#vig)"/></svg>')


# ------------------------------------------------------------------ people

def keeper(P: G.Paint, q: dict, coat="#3A3550", hat="#2A2430", skin="#C99A78", hair="#D8D2C4", blanket=False,
           point=False, wet=False, crank=False) -> str:
    """A plain townsman in sprite units (feet at 0, 0, about 230 tall): the Bell keeper and the drowned ringer."""
    out = []
    out.append(G.legs(P, q, (-14, 4), -40, 13, "#2A2620", "#1A1612", 4))
    out.append(G.shape(P, "M -30 -150 Q 0 -162 30 -150 L 38 -36 L -38 -36 Z", coat))
    if wet:
        for x in (-24, -8, 10, 26):
            out.append(f'<path d="M {x} -40 l 0 {12 + abs(x) % 9}" stroke="#7FB2BC" stroke-width="3" stroke-linecap="round" opacity="0.8"/>')
    if blanket:
        out.append(G.shape(P, "M -40 -160 Q 0 -180 40 -160 L 48 -50 Q 0 -40 -48 -50 Z", "#6B4E3A"))
        out.append(f'<path d="M -42 -120 L 42 -128 M -46 -86 L 46 -92" stroke="#A87A3D" stroke-width="5" opacity="0.8"/>')
    out.append(G.circ(P, 0, -174, 20, skin))
    out.append(G.shape(P, "M -18 -168 Q 0 -140 18 -168 Q 10 -150 0 -146 Q -10 -150 -18 -168 Z", hair, 2))  # beard
    if hat:
        out.append(G.shape(P, "M -26 -186 L 26 -186 L 20 -196 L -20 -196 Z", hat, 2) + G.shape(P, "M -16 -196 L 16 -196 L 14 -214 L -14 -214 Z", hat, 2))
    else:
        out.append(G.shape(P, "M -20 -184 Q 0 -204 20 -184 Q 10 -192 0 -192 Q -10 -192 -20 -184 Z", hair, 2))
    if point:  # right arm out, pointing
        out.append(G.shape(P, "M 20 -140 L 96 -168 L 100 -156 L 26 -124 Z", "#6B4E3A" if blanket else coat, 2.5) + G.circ(P, 102, -164, 8, skin, 2)
                   + f'<path d="M 106 -168 l 18 -6" stroke="{skin}" stroke-width="5" stroke-linecap="round"/>')
    elif crank:
        out.append(G.shape(P, "M 20 -140 L 70 -112 L 64 -100 L 16 -124 Z", coat, 2.5) + G.circ(P, 70, -106, 8, skin, 2))
        out.append(G.shape(P, "M -20 -140 L 50 -96 L 44 -86 L -24 -124 Z", coat, 2.5) + G.circ(P, 50, -90, 8, skin, 2))
    else:
        out.append(G.shape(P, "M 20 -140 L 40 -60 L 28 -56 L 14 -120 Z", coat, 2.5) + G.circ(P, 34, -56, 8, skin, 2))
    if not crank:
        out.append(G.shape(P, "M -20 -140 L -40 -60 L -28 -56 L -14 -120 Z", coat, 2.5) + G.circ(P, -34, -56, 8, skin, 2))
    return "".join(out)


def toll_taker_crying(P: G.Paint, q: dict) -> str:
    body = G.toll_taker(P, q)
    # black water from the eyes, over the head lamp-glass face
    tears = "".join(f'<path d="M {x} -184 q {d} 24 {d * 0.5} 64" stroke="#05080C" stroke-width="4" fill="none" stroke-linecap="round" opacity="0.95"/>'
                    f'<circle cx="{x}" cy="-186" r="3.5" fill="#05080C"/>' for x, d in ((10, -3), (26, 4)))
    return body + tears


# ------------------------------------------------------------------ panels

def panel_01(S: Scene) -> str:
    """Lockhaven at dusk from the bell tower: locks, chimneys, gas lamps coming on along the canals."""
    b = [S.sky([(0, "#1B2340", 1), (0.38, DUSK_V, 1), (0.6, DUSK_O, 1), (0.72, DUSK_Y, 1)])]
    b.append(S.stars(60, 260, 0.6))
    b.append(S.glow(1250, 640, 520, DUSK_Y, 0.55))
    b.append(S.skyline(640, 60, 150, "#4A3A55", 0.05, wmin=40, wmax=80))
    b.append(S.skyline(700, 80, 180, "#33293F", 0.12, wmin=50, wmax=95))
    # the canals: two bright curves catching the sky
    for y0, amp, wdt in ((690, 14, 24), (770, 26, 34)):
        g = S.lin([(0, DUSK_Y, 0.9), (0.5, DUSK_O, 0.9), (1, DUSK_V, 0.9)], 0, 0, 1, 0)
        b.append(f'<path d="M -20 {y0} C 500 {y0 - amp} 900 {y0 + amp} 1940 {y0 - amp / 2} L 1940 {y0 - amp / 2 + wdt} '
                 f'C 900 {y0 + amp + wdt} 500 {y0 - amp + wdt} -20 {y0 + wdt} Z" fill="{g}"/>')
        for x in range(60, 1900, 140):  # gas lamps coming on along the banks
            yy = y0 + amp * math.sin(x / 300) * 0.4 - 6
            if S.r.random() < 0.7:
                b.append(S.glow(x, yy, 34, LAMP, 0.9) + f'<circle cx="{x}" cy="{f(yy)}" r="3.5" fill="#FFF1C8"/>')
    # a lock: gates and a keeper's hut on the near canal
    b.append(f'<rect x="980" y="752" width="12" height="62" fill="{INK}"/><rect x="1040" y="752" width="12" height="62" fill="{INK}"/>'
             f'<path d="M 986 760 L 1046 798 M 986 798 L 1046 760" stroke="{BRASS}" stroke-width="4"/>')
    b.append(S.skyline(960, 70, 150, "#211A2A", 0.22, wmin=70, wmax=130))
    for x in (220, 520, 760, 1420, 1680):
        b.append(S.steam(x, 640 + S.r.uniform(-20, 40), 1.3, 0.3))
    # foreground: the tower's stone arch and balustrade, lit from the west
    arch = (f'<path d="M 0 0 L 1920 0 L 1920 1080 L 1700 1080 L 1700 300 Q 1700 90 960 80 Q 220 90 220 300 L 220 1080 L 0 1080 Z" fill="{S.lin([(0, "#2A2530", 1), (1, "#141218", 1)])}"/>'
            f'<path d="M 220 1080 L 220 300 Q 220 90 960 80 Q 1700 90 1700 300 L 1700 1080" fill="none" stroke="{DUSK_O}" stroke-width="6" opacity="0.5"/>')
    b.append(arch)
    b.append(f'<rect x="200" y="930" width="1520" height="150" fill="#1C1820"/><rect x="200" y="922" width="1520" height="16" fill="#4A3F45"/>')
    for x in range(250, 1700, 90):
        b.append(f'<path d="M {x} 938 q 14 30 0 60 q -14 30 0 60 l 30 0 q 14 -30 0 -60 q -14 -30 0 -60 Z" fill="#2E2830"/>')
    # the edge of the great Bell's lip hanging into the frame
    b.append(f'<g transform="translate(1520 -330) rotate(-6)">{S.big_bell(0, 0, 520)}</g>')
    return S.render("".join(b), "#120C18", 0.65)


def panel_02(S: Scene) -> str:
    """The great Bell in its tower, its keeper winding the clockwork that strikes it."""
    b = [f'<rect width="{W}" height="{H}" fill="{S.lin([(0, "#1A1820", 1), (1, "#0D0C12", 1)])}"/>']
    # arched window with the night outside
    b.append(f'<path d="M 120 900 L 120 360 Q 120 200 290 200 Q 460 200 460 360 L 460 900 Z" fill="{S.lin([(0, NIGHT1, 1), (1, NIGHT2, 1)])}"/>')
    b.append(S.moon(330, 330, 46))
    b.append(f'<path d="M 120 900 L 120 360 Q 120 200 290 200 Q 460 200 460 360 L 460 900 M 290 200 L 290 900 M 120 560 L 460 560" fill="none" stroke="#2A2530" stroke-width="16"/>')
    # beams
    for y in (110, 170):
        b.append(f'<rect x="0" y="{y}" width="{W}" height="34" fill="{WOOD_D}"/>')
    b.append(f'<path d="M 560 0 L 700 180 M 1500 0 L 1340 180" stroke="{WOOD_D}" stroke-width="40"/>')
    # warm lantern light from the left
    b.append(S.glow(560, 640, 700, LAMP, 0.45))
    # the great Bell
    b.append(S.big_bell(960, 160, 640))
    b.append(f'<rect x="930" y="120" width="60" height="70" fill="{WOOD}"/>')
    # clockwork on the right: gears and the striking hammer
    b.append(S.gear(1500, 520, 150, 14, BRASS, 8) + S.gear(1690, 360, 96, 10, BRONZE, 20) + S.gear(1660, 720, 120, 12, BRASS, 4))
    b.append(S.gear(1340, 800, 70, 9, BRONZE, 12))
    b.append(f'<path d="M 1500 520 L 1300 640" stroke="#3B3A3F" stroke-width="22" stroke-linecap="round"/>'
             f'<rect x="1258" y="604" width="70" height="90" rx="10" fill="{S.P("#6A6670")}" stroke="#141218" stroke-width="5"/>')
    # floor
    b.append(f'<rect x="0" y="930" width="{W}" height="150" fill="#16131A"/>' + f'<path d="M 0 930 L {W} 930" stroke="#3A3036" stroke-width="8"/>')
    # the keeper at the winding wheel
    b.append(S.gear(700, 760, 110, 12, BRONZE, 0))
    b.append(f'<path d="M 700 760 L 760 700" stroke="{WOOD}" stroke-width="14" stroke-linecap="round"/>')
    b.append(S.char(lambda P, q: keeper(P, q, crank=True), 600, 930, 1.75))
    b.append(S.lamp_post(420, 930, 60, True, 1.4))
    return S.render("".join(b), "#0A0810", 0.75)


def panel_03(S: Scene) -> str:
    """Night on a quay: the canal surface bulges; wet, jointed shapes crawl up the steps."""
    b = [S.sky([(0, NIGHT0, 1), (0.6, NIGHT1, 1), (1, NIGHT2, 1)])]
    b.append(S.stars(120, 400))
    b.append(S.moon(1500, 190, 58))
    b.append(S.skyline(520, 120, 260, "#10192A", 0.12))
    b.append(S.water(520, 1080, CANAL2, NIGHT0))
    b.append(S.reflection(1500, 540, 820, "#C8D6DE", 60, 0.45))
    b.append(S.ripples_band(540, 1060, 90))
    # the bulge: a dome of water with rings around it
    b.append(S.glow(1180, 700, 260, "#3F9C8A", 0.35))
    b.append(f'<ellipse cx="1180" cy="700" rx="230" ry="62" fill="{S.lin([(0, "#3A7C84", 1), (1, CANAL, 1)])}"/>'
             f'<path d="M 1000 690 Q 1180 610 1360 690" stroke="{BONE}" stroke-width="5" fill="none" opacity="0.5"/>')
    for k in range(1, 4):
        b.append(f'<ellipse cx="1180" cy="704" rx="{230 + k * 70}" ry="{62 + k * 18}" fill="none" stroke="{BONE}" stroke-width="3" opacity="{f(0.35 - k * 0.08)}"/>')
    # quay and steps coming down to the water on the left
    b.append(f'<path d="M 0 560 L 640 560 L 640 600 L 0 600 Z" fill="{STONE}"/>')
    for i in range(8):
        y = 600 + i * 50
        x1 = 640 - i * 30
        b.append(f'<path d="M 0 {y} L {x1} {y} L {x1 + 40} {y + 50} L 0 {y + 50} Z" fill="{STONE if i % 2 else STONE_D}"/>'
                 f'<path d="M 0 {y} L {x1} {y}" stroke="{STONE_L}" stroke-width="4"/>')
    b.append(f'<path d="M 640 560 L 460 1080" stroke="#0A0E14" stroke-width="10" opacity="0.6"/>')
    b.append(S.lamp_post(160, 560, 220, True, 1.5))
    b.append(S.reflection(160, 1000, 1080, LAMP, 40, 0.3))
    # spawnlings climbing out
    for x, y, s, fl in ((660, 700, 1.7, False), (560, 830, 2.0, True), (440, 990, 2.5, False), (800, 640, 1.3, True)):
        b.append(S.char(G.spawnling, x, y, s, G.pose("move", int(x) % 4), fl))
        b.append(f'<ellipse cx="{x}" cy="{y + 2}" rx="{f(40 * s)}" ry="{f(8 * s)}" fill="#7FB2BC" opacity="0.25"/>')
    return S.render("".join(b))


def panel_04(S: Scene) -> str:
    """A lock-toll collector in his booth, black water running from his eyes, still counting coins."""
    b = [S.sky([(0, NIGHT0, 1), (1, NIGHT1, 1)])]
    b.append(S.skyline(560, 160, 320, "#0F1726", 0.08))
    b.append(S.water(760, 1080, CANAL, NIGHT0))
    b.append(S.ripples_band(780, 1060, 50))
    b.append(f'<path d="M -20 940 L 1940 940 L 1940 1080 L -20 1080 Z" fill="{S.lin([(0, STONE, 1), (1, STONE_D, 1)])}"/><rect x="-20" y="934" width="1960" height="12" fill="{STONE_L}"/>')
    # the booth: brass and timber box with a wide window
    b.append(f'<path d="M 520 120 L 1400 120 L 1460 200 L 460 200 Z" fill="{WOOD_D}"/>'
             f'<rect x="500" y="200" width="920" height="760" fill="{S.lin([(0, "#3A2E22", 1), (1, "#1E1812", 1)])}"/>'
             f'<rect x="580" y="270" width="760" height="420" fill="#2A2014"/>')
    b.append(S.glow(1180, 360, 460, LAMP, 0.65))
    b.append(f'<path d="M 1180 280 l 0 40" stroke="{INK}" stroke-width="4"/>' + f'<rect x="1150" y="318" width="60" height="80" rx="8" fill="{LAMP}" stroke="{BRASS}" stroke-width="6"/>')
    # the collector
    b.append(S.char(toll_taker_crying, 860, 900, 2.3, G.pose("idle", 0)))
    # counter, coins, ledger
    b.append(f'<rect x="560" y="660" width="800" height="50" fill="{S.P(WOOD)}" stroke="{WOOD_D}" stroke-width="5"/>'
             f'<rect x="500" y="710" width="920" height="250" fill="{S.P("#3A2E22")}"/>')
    for i, (x, n) in enumerate(((1020, 6), (1080, 9), (1140, 4), (700, 5))):
        for k in range(n):
            b.append(f'<ellipse cx="{x}" cy="{656 - k * 9}" rx="24" ry="8" fill="{S.P("#D4A84A")}" stroke="#6A4A1A" stroke-width="2"/>')
    b.append(f'<path d="M 1190 650 L 1320 640 L 1330 662 L 1200 670 Z" fill="{BONE}" stroke="#8F897C" stroke-width="3"/>')
    # black water running over the counter's edge
    b.append(f'<path d="M 700 662 Q 780 650 860 664 L 856 676 Q 780 668 704 676 Z" fill="#04070B" opacity="0.9"/>')
    for x, ln in ((730, 40), (772, 90), (812, 60), (846, 30)):
        b.append(f'<path d="M {x} 672 q 3 {ln / 2} 0 {ln}" stroke="#04070B" stroke-width="6" fill="none" stroke-linecap="round" opacity="0.85"/>'
                 f'<circle cx="{x}" cy="{672 + ln + 14}" r="4.5" fill="#04070B" opacity="0.8"/>'
                 f'<path d="M {x - 1} 680 l 0 {ln * 0.5}" stroke="#7FB2BC" stroke-width="1.5" opacity="0.5"/>')
    b.append(f'<ellipse cx="790" cy="950" rx="140" ry="14" fill="#04070B" opacity="0.75"/><path d="M 700 946 q 60 -6 150 0" stroke="#7FB2BC" stroke-width="2" fill="none" opacity="0.4"/>')
    # window frame and the toll board
    b.append(f'<rect x="580" y="270" width="760" height="420" fill="none" stroke="{BRASS}" stroke-width="12"/>'
             )
    b.append(f'<rect x="760" y="140" width="400" height="48" rx="6" fill="#1A1410" stroke="{BRASS}" stroke-width="5"/>'
             + "".join(f'<circle cx="{800 + i * 64}" cy="164" r="11" fill="{S.P("#D4A84A")}"/>' for i in range(6)))
    b.append(S.lamp_post(300, 960, 300, True, 1.6))
    return S.render("".join(b))


def panel_05(S: Scene) -> str:
    """The heroes on a bridge, lamps lit, tools in hand. The bridge is empty: the screen stands the party's poses at BRIDGE_SLOTS."""
    b = [S.sky([(0, NIGHT0, 1), (0.55, NIGHT1, 1), (1, "#2C3A55", 1)])]
    b.append(S.stars(140, 420))
    b.append(S.moon(380, 210, 50))
    # the Tallow Reach tower with its wrong, sickly ring of light
    b.append(f'<path d="M 1560 520 L 1560 230 L 1600 170 L 1640 230 L 1640 520 Z" fill="#0E1626"/>')
    b.append(S.glow(1600, 250, 140, "#3F9C8A", 0.55))
    for k in range(3):
        b.append(f'<circle cx="1600" cy="250" r="{40 + k * 34}" fill="none" stroke="#7FD1C0" stroke-width="3" opacity="{f(0.5 - k * 0.14)}"/>')
    b.append(S.skyline(560, 100, 260, "#121C2E", 0.14))
    b.append(S.water(600, 1080, CANAL2, NIGHT0))
    b.append(S.ripples_band(620, 1070, 80))
    # the bridge: one wide stone arch, deck at y ~800
    deck = 800
    b.append(f'<path d="M -20 {deck} L 1940 {deck} L 1940 1080 L 1600 1080 Q 1560 860 960 850 Q 360 860 320 1080 L -20 1080 Z" fill="{S.lin([(0, STONE, 1), (1, STONE_D, 1)])}"/>')
    b.append(f'<path d="M 320 1080 Q 360 860 960 850 Q 1560 860 1600 1080" fill="none" stroke="{STONE_L}" stroke-width="8"/>')
    for x in range(330, 1600, 70):  # voussoirs
        t = (x - 960) / 640
        y = 852 + 230 * t * t
        b.append(f'<path d="M {x} {f(y)} l {f(-t * 20)} 34" stroke="{STONE_D}" stroke-width="4"/>')
    b.append(f'<rect x="-20" y="{deck - 12}" width="1960" height="20" fill="{STONE_L}"/>')
    # parapet behind the heroes
    b.append(f'<rect x="-20" y="{deck - 110}" width="1960" height="16" fill="{STONE_L}"/><rect x="-20" y="{deck - 96}" width="1960" height="84" fill="{STONE}" opacity="0.9"/>')
    for x in range(0, 1940, 64):
        b.append(f'<rect x="{x}" y="{deck - 96}" width="26" height="84" fill="{STONE_D}" opacity="0.7"/>')
    b.append(S.lamp_post(420, deck - 8, 280, True, 1.4) + S.lamp_post(1500, deck - 8, 280, True, 1.4))
    b.append(S.reflection(420, 1000, 1080, LAMP, 50, 0.3) + S.reflection(1500, 1000, 1080, LAMP, 50, 0.3))
    # soft pools of light where the party stands
    for x, y in BRIDGE_SLOTS:
        b.append(f'<ellipse cx="{x}" cy="{y}" rx="120" ry="20" fill="{LAMP}" opacity="0.12"/>')
    return S.render("".join(b))


def panel_06(S: Scene) -> str:
    """Boss approach: the Sunken Steps. A dark ring in the water, and a bell tolling on the wrong beat."""
    b = [S.sky([(0, "#070C16", 1), (1, NIGHT1, 1)])]
    b.append(S.stars(60, 300, 0.5))
    b.append(S.skyline(430, 140, 300, "#0B1220", 0.06))
    b.append(S.water(430, 1080, "#14343A", "#050A10"))
    b.append(S.ripples_band(450, 1060, 60, BONE, 0.12))
    # a faint bell under the water, then the ring above it
    b.append(f'<g transform="translate(1160 560) scale(1 0.55)">{S.big_bell(0, 0, 360, BRONZE, 0.35)}</g>')
    b.append(S.dark_ring(1160, 700, 320, 80))
    # sound of the wrong toll
    for k in range(4):
        b.append(f'<ellipse cx="1160" cy="660" rx="{420 + k * 110}" ry="{120 + k * 30}" fill="none" stroke="#7FD1C0" stroke-width="2" '
                 f'stroke-dasharray="20 16" opacity="{f(0.32 - k * 0.07)}"/>')
    # the Sunken Steps going down into it from the left
    for i in range(10):
        y = 520 + i * 56
        x1 = 760 - i * 46
        sub = i >= 6
        b.append(f'<path d="M -20 {y} L {x1} {y} L {x1 + 50} {y + 56} L -20 {y + 56} Z" fill="{STONE_D if i % 2 else STONE}" opacity="{0.45 if sub else 1}"/>'
                 f'<path d="M -20 {y} L {x1} {y}" stroke="{STONE_L}" stroke-width="4" opacity="{0.3 if sub else 0.9}"/>')
    b.append(f'<rect x="0" y="830" width="{W}" height="250" fill="#05101A" opacity="0.4"/>')
    b.append(S.lamp_post(240, 520, 240, True, 1.4))
    b.append(f'<g filter="url(#fog)"><ellipse cx="600" cy="560" rx="700" ry="60" fill="#8AA0A8" opacity="0.18"/>'
             f'<ellipse cx="1500" cy="800" rx="600" ry="50" fill="#8AA0A8" opacity="0.14"/></g>')
    return S.render("".join(b), "#03060C", 0.8)


def panel_07(S: Scene) -> str:
    """Outro: the basin, calm. The party pulls the drowned bell-ringer out of the water, alive and coughing."""
    b = [S.sky([(0, NIGHT1, 1), (0.6, "#2C3A55", 1), (1, "#4A5068", 1)])]
    b.append(S.stars(90, 360))
    b.append(S.moon(1460, 180, 62))
    b.append(S.skyline(520, 110, 240, "#162238", 0.16))
    b.append(S.water(520, 1080, "#2E5A66", NIGHT0))
    b.append(S.reflection(1460, 540, 900, "#DDE6E8", 70, 0.5))
    b.append(S.ripples_band(540, 1060, 40, BONE, 0.12))
    # stone basin edge in the foreground
    b.append(f'<path d="M -20 760 L 1100 760 L 1100 800 L -20 800 Z" fill="{STONE_L}"/><path d="M -20 800 L 1100 800 L 1080 1080 L -20 1080 Z" fill="{STONE}"/>')
    # the ringer half out of the water, coughing
    S.defs.append('<clipPath id="above_water"><rect x="0" y="0" width="1920" height="905"/></clipPath>')
    ringer = keeper(S.P, G.pose("idle", 0), coat="#2A3A44", hat="", wet=True)
    b.append(f'<g clip-path="url(#above_water)"><g transform="translate(1180 985) rotate(-22) scale(1.5)">{ringer}</g></g>')
    b.append(f'<ellipse cx="1150" cy="912" rx="120" ry="16" fill="#0A1A22" opacity="0.6"/>')
    for k in range(3):
        b.append(f'<ellipse cx="1210" cy="904" rx="{90 + k * 60}" ry="{14 + k * 6}" fill="none" stroke="{BONE}" stroke-width="3" opacity="{f(0.45 - k * 0.12)}"/>')
    b.append(S.steam(1150, 690, 0.6, 0.35, 3))  # breath
    # the party kneeling at the edge, hauling
    b.append(S.char(G.stoker, 880, 800, 1.5, G.pose("attack", 3)))
    b.append(S.char(G.kitchen_witch, 600, 790, 1.45, G.pose("idle", 2)))
    b.append(f'<path d="M 960 670 Q 1060 700 1130 730" stroke="#8A7A5A" stroke-width="7" fill="none" stroke-linecap="round"/>')
    b.append(S.lamp_post(140, 760, 240, True, 1.4))
    return S.render("".join(b))


def panel_08(S: Scene) -> str:
    """The ringer, wrapped in a blanket, pointing upriver to the brewery chimneys."""
    b = [S.sky([(0, NIGHT0, 1), (0.55, "#2A2E4A", 1), (0.8, "#5A3A3A", 1)])]
    b.append(S.stars(80, 300))
    # brewery chimneys far upriver, glowing from below
    b.append(S.glow(1500, 560, 420, DUSK_O, 0.45))
    for x, h in ((1300, 330), (1420, 400), (1560, 360), (1700, 300)):
        b.append(f'<path d="M {x - 22} 600 L {x - 14} {600 - h} L {x + 14} {600 - h} L {x + 22} 600 Z" fill="#141018"/>'
                 f'<rect x="{x - 18}" y="{600 - h}" width="36" height="12" fill="#2A1E1E"/>')
        b.append(S.steam(x, 600 - h - 20, 1.6, 0.28, 6))
    b.append(f'<path d="M 1220 600 L 1220 520 Q 1290 470 1360 520 L 1360 600 Z M 1600 600 L 1600 530 Q 1680 480 1760 530 L 1760 600 Z" fill="#141018"/>')
    b.append(S.skyline(620, 80, 200, "#161A2A", 0.12, x1=1200))
    b.append(S.water(600, 1080, "#2A3A4E", NIGHT0))
    b.append(S.reflection(1500, 620, 880, DUSK_O, 120, 0.35))
    b.append(S.ripples_band(620, 1060, 40, BONE, 0.12))
    # quay in the foreground with a lamp
    b.append(f'<path d="M -20 820 L 1100 820 L 1180 1080 L -20 1080 Z" fill="{S.lin([(0, STONE, 1), (1, STONE_D, 1)])}"/>')
    b.append(S.lamp_post(260, 830, 300, True, 1.5))
    b.append(S.glow(560, 760, 420, LAMP, 0.3))
    b.append(S.char(lambda P, q: keeper(P, q, coat="#2A3A44", hat="", blanket=True, point=True), 600, 960, 2.3))
    return S.render("".join(b))


def panel_09(S: Scene) -> str:
    """Far upriver in the Brewery Wharves, a second dark ring opens in the water; on a rooftop a hooded figure with a tentacle arm watches."""
    b = [S.sky([(0, "#06090F", 1), (0.6, NIGHT1, 1), (1, "#1E2A40", 1)])]
    b.append(S.stars(140, 420))
    b.append(S.moon(1460, 240, 120))
    # wharves: warehouses and a crane
    b.append(S.skyline(600, 120, 220, "#0C1220", 0.1, wmin=120, wmax=220))
    b.append(f'<path d="M 520 600 L 520 300 L 540 300 L 540 600 Z M 530 310 L 760 360 L 760 372 L 530 330 Z" fill="#0C1220"/>'
             f'<path d="M 740 370 L 740 470" stroke="#0C1220" stroke-width="4"/><rect x="724" y="470" width="32" height="26" fill="#0C1220"/>')
    for x in (300, 900, 1180):
        b.append(f'<ellipse cx="{x}" cy="590" rx="60" ry="22" fill="#0C1220"/><rect x="{x - 60}" y="530" width="120" height="60" fill="#0C1220"/>')
    b.append(S.water(600, 1080, "#16323C", "#03070C"))
    b.append(S.reflection(1460, 620, 1000, "#DDE6E8", 150, 0.35))
    b.append(S.ripples_band(620, 1060, 60, BONE, 0.1))
    b.append(S.dark_ring(820, 760, 280, 66))
    # the rooftop and the hooded watcher, against the moon
    b.append(f'<path d="M 1180 1080 L 1180 640 L 1500 540 L 1940 640 L 1940 1080 Z" fill="#06090F"/>'
             f'<path d="M 1180 640 L 1500 540 L 1940 640" stroke="#2A3448" stroke-width="6" fill="none"/>')
    b.append(f'<rect x="1700" y="520" width="44" height="100" fill="#06090F"/>')
    b.append(S.silhouette(G.the_half_drowned, 1470, 556, 1.45, G.pose("idle", 1)))
    b.append(f'<g filter="url(#fog)"><ellipse cx="700" cy="640" rx="800" ry="50" fill="#8AA0A8" opacity="0.15"/></g>')
    return S.render("".join(b), "#03060C", 0.8)


PANELS = [panel_01, panel_02, panel_03, panel_04, panel_05, panel_06, panel_07, panel_08, panel_09]


def jobs() -> list[dict]:
    TMP.mkdir(parents=True, exist_ok=True)
    only = sys.argv[sys.argv.index("--only") + 1].split(",") if "--only" in sys.argv else None
    out = []
    for i, fn in enumerate(PANELS, 1):
        if only and str(i) not in only:
            continue
        src = TMP / f"panel_{i:02d}.svg"
        src.write_text(fn(Scene(100 + i)))
        out.append({"in": str(src), "out": str(ROOT / (OUT % i)), "w": W, "h": H})
    return out


def finish() -> None:
    """Quantise the rendered panels to 256 colours with dithering: the grain hides it and the files shrink to a quarter."""
    from PIL import Image
    for i in range(1, len(PANELS) + 1):
        p = ROOT / (OUT % i)
        im = Image.open(p).convert("RGB")
        im.quantize(256, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.FLOYDSTEINBERG).save(p, optimize=True)
    print("panels quantised")


if __name__ == "__main__":
    if "--finish" in sys.argv:
        finish()
        sys.exit(0)
    j = jobs()
    (TMP / "jobs.json").write_text(json.dumps(j))
    print(f"{len(j)} panel jobs written to {TMP / 'jobs.json'}")
