"""Showcase poses: one per class, for class select and story panels.

Run: python3 tools/art/gen_poses.py && node tools/art/render_batch.js /tmp/bb_poses/jobs.json

Each pose is the class's sprite design (the same draw function as its fight
sprite in gen_sprites.py) in a held, heroic stance, at 1.7 times the sprite size (so wide tools stay inside the canvas):
a 512 x 592 PNG with the feet at (256, 464), which is the sprite canvas and
feet anchor (256 x 296, feet at (128, 232)) doubled. A Sprite2D or TextureRect
that puts (256, 464) on the floor line shows the hero standing on it.
"""
from __future__ import annotations

import json
from pathlib import Path

import gen_sprites as G
from svgkit import ROOT, f

W, H = 512, 592
FEET = (256, 464)
SCALE = 1.7
TMP = Path("/tmp/bb_poses")
OUT = "assets/sprites/classes/%s/pose.png"

CLASSES = {
    "stoker": (G.stoker, 11), "kitchen_witch": (G.kitchen_witch, 12), "affineur": (G.affineur, 13),
    "bellringer": (G.bellringer, 14), "lamplighter": (G.lamplighter, 15), "lockkeeper": (G.lockkeeper, 16),
    "notary_of_the_deep": (G.notary_of_the_deep, 17), "scrap_shepherd": (G.scrap_shepherd, 18),
    "the_half_drowned": (G.the_half_drowned, 19), "underwriter": (G.underwriter, 20),
}

# A held stance: weight forward, tool raised, the class's effect mid-flourish.
SHOWCASE = {"bob": -2.0, "lean": 4.0, "arm": 40.0, "step": 0.5, "wig": 1.2, "flash": 0.0, "knock": 0.0,
            "down": 0.0, "puff": 0.25, "reach": 0.35}


def pose_svg(draw, seed: int) -> str:
    P = G.Paint()
    body = draw(P, dict(SHOWCASE))
    defs = "".join(P.defs.values())
    defs += (f'<filter id="paint" x="-30%" y="-30%" width="160%" height="160%">'
             f'<feTurbulence type="fractalNoise" baseFrequency="0.03" numOctaves="2" seed="{seed}" result="n"/>'
             f'<feDisplacementMap in="SourceGraphic" in2="n" scale="5" xChannelSelector="R" yChannelSelector="G" result="d"/>'
             f'<feTurbulence type="fractalNoise" baseFrequency="0.45" numOctaves="2" seed="{seed}" result="g"/>'
             f'<feColorMatrix in="g" type="matrix" values="0 0 0 0 0.05  0 0 0 0 0.05  0 0 0 0 0.08  0 0 0 -1.6 1.0" result="ga"/>'
             f'<feComposite in="ga" in2="d" operator="in" result="grain"/>'
             f'<feComposite in="grain" in2="d" operator="over"/></filter>'
             # warm lamp rim: the silhouette, offset up-left, tinted Lamp, behind the body
             f'<filter id="rim" x="-20%" y="-20%" width="140%" height="140%">'
             f'<feMorphology in="SourceAlpha" operator="dilate" radius="2" result="m"/>'
             f'<feOffset in="m" dx="-4" dy="-4" result="o"/>'
             f'<feFlood flood-color="{G.LAMP}" flood-opacity="0.6"/><feComposite in2="o" operator="in" result="rimc"/>'
             f'<feGaussianBlur in="rimc" stdDeviation="2"/></filter>'
             # steam and smoke rising past the top fade out instead of being cut off
             f'<linearGradient id="fadeg" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fff" stop-opacity="0"/>'
             f'<stop offset="0.12" stop-color="#fff" stop-opacity="1"/></linearGradient>'
             f'<mask id="fade" maskUnits="userSpaceOnUse" x="0" y="0" width="{W}" height="{H}"><rect width="{W}" height="{H}" fill="url(#fadeg)"/></mask>')
    fx, fy = FEET
    tr = f"translate({fx} {f(fy + SHOWCASE['bob'] * SCALE)}) scale({SCALE}) rotate({f(SHOWCASE['lean'])})"
    shadow = f'<ellipse cx="{fx}" cy="{fy}" rx="104" ry="24" fill="#05070B" opacity="0.4"/>'
    fig = f'<g transform="{tr}">{body}</g>'
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}"><defs>{defs}</defs>{shadow}'
            f'<g mask="url(#fade)"><g filter="url(#rim)">{fig}</g><g filter="url(#paint)">{fig}</g></g></svg>')


def jobs() -> list[dict]:
    TMP.mkdir(parents=True, exist_ok=True)
    out = []
    for cid, (draw, seed) in CLASSES.items():
        src = TMP / f"{cid}.svg"
        src.write_text(pose_svg(draw, seed))
        out.append({"in": str(src), "out": str(ROOT / (OUT % cid)), "w": W, "h": H})
    return out


if __name__ == "__main__":
    j = jobs()
    (TMP / "jobs.json").write_text(json.dumps(j))
    print(f"{len(j)} pose jobs written to {TMP / 'jobs.json'}")
