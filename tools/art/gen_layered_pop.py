"""Layered pop: the word, the pip flares and the sounds for a third different status on one monster.

Run: python3 tools/art/gen_layered_pop.py            (flare art, scene, sounds, mockup HTML)
     python3 tools/art/gen_layered_pop.py --render   (also renders the mockup PNG with node tools/art/render.js)

The pop is described in docs/campaign/first-night.md section 1.5: "LAYERED" in
Brass over the monster's pip row, each pip flaring in turn, one short rising
note per status, then the layer sting.

- Scene: res://assets/vfx/layered/layered_pop.tscn, a Node2D with no scripts.
  Its origin is the centre of the monster's first status pip. Flare0 to Flare5
  sit along +x every AssetLookup.LAYERED_PIP_SPACING (24 px at 1x), one per
  pip; hide the flares past the monster's pip count and set Word.position.x to
  the middle of the row. Word is "LAYERED" in Cinzel 700, Brass with an Ink
  outline, 40 px, 34 px above the row. One AnimationPlayer plays "pop" once
  (0.9 s, the pop's life): the word scales up to 1.3 and settles at 1, the
  flares go off in turn every 0.09 s, and everything fades out by 0.9 s. Free
  the node after 0.9 s.
- Flare art: res://assets/vfx/layered/pip_flare.svg, 64 x 64.
- Sounds: res://assets/sfx/layered/layer_status_note_<0..5>.wav, one short
  note per status in the row (0.16 s each, rising through D minor: D5 F5 G5
  A5 C6 D6; play note i for the i-th pip as its flare goes off), and
  layer_sting.wav (0.55 s, a bright bell chord on D, after the last note).
  44.1 kHz 16-bit mono, pure partials with no noise and a fade to silence, so
  they stay clean when chain escalation raises them by up to 3 semitones. Notes
  peak at -6 dBFS, the sting at -3 dBFS.
- Mockup: docs/art/mockups/layered_pop.html (+ .png with --render).
"""
from __future__ import annotations

import subprocess
import sys
import wave

import numpy as np

import gen_sfx as S
from gen_vfx import Scene, col
from svgkit import BONE, BRASS, BRASS_DARK, BRASS_LIGHT, INK, ROOT, f, svg_doc, write

VFX_DIR = "assets/vfx/layered"
SFX_DIR = "assets/sfx/layered"
FLARES = 6
PIP_SPACING = 24.0  # px at 1x between status pip centres (AssetLookup.LAYERED_PIP_SPACING)
WORD_RISE = 34.0  # the word's centre above the pip row
LIFE = 0.9
FLARE_STEP = 0.09
FLARE_START = 0.08
FLARE_LEN = 0.3
NOTE_SECONDS = 0.16
STING_SECONDS = 0.55
# D minor, rising: D5 F5 G5 A5 C6 D6.
NOTE_HZ = [587.33, 698.46, 783.99, 880.0, 1046.5, 1174.66]
WGHT = 0x77676874  # OpenType 'wght' tag as an int, for FontVariation


def flare_svg() -> str:
    c = 32
    defs = ('<radialGradient id="g"><stop offset="0" stop-color="#FFFFFF" stop-opacity="0.95"/>'
            f'<stop offset="0.35" stop-color="{BRASS_LIGHT}" stop-opacity="0.8"/>'
            f'<stop offset="1" stop-color="{BRASS}" stop-opacity="0"/></radialGradient>')
    star = "M 32 2 L 36 28 L 62 32 L 36 36 L 32 62 L 28 36 L 2 32 L 28 28 Z"
    body = (f'<circle cx="{c}" cy="{c}" r="30" fill="url(#g)"/>'
            f'<circle cx="{c}" cy="{c}" r="17" fill="none" stroke="{BRASS_LIGHT}" stroke-width="3"/>'
            f'<path d="{star}" fill="#FFFFFF" stroke="{BRASS_LIGHT}" stroke-width="1"/>')
    return svg_doc(64, 64, body, defs)


def scene() -> str:
    s = Scene()
    s.ext.append(f'[ext_resource type="Texture2D" path="res://{VFX_DIR}/pip_flare.svg" id="lp_flare"]')
    s.ext.append('[ext_resource type="FontFile" path="res://assets/fonts/cinzel/Cinzel-Variable.ttf" id="lp_font"]')
    s.sub.append(f'[sub_resource type="FontVariation" id="lp_bold"]\nbase_font = ExtResource("lp_font")\nvariation_opentype = {{\n{WGHT}: 700\n}}\n')
    s.sub.append('[sub_resource type="LabelSettings" id="lp_label"]\nfont = SubResource("lp_bold")\nfont_size = 40\n'
                 f'font_color = Color({col(BRASS_LIGHT)})\noutline_size = 10\noutline_color = Color({col(INK)})\n')
    for k in range(FLARES):
        s.node(f"Flare{k}", "Sprite2D", texture='ExtResource("lp_flare")', position=f"Vector2({k * PIP_SPACING:g}, 0)",
               scale="Vector2(0, 0)", modulate="Color(1, 1, 1, 0)")
    s.node("Word", "Node2D", position=f"Vector2(0, {-WORD_RISE:g})", scale="Vector2(0, 0)")
    s.node("Label", "Label", parent="Word", offset_left="-140.0", offset_top="-28.0", offset_right="140.0", offset_bottom="28.0",
           text='"LAYERED"', label_settings='SubResource("lp_label")', horizontal_alignment="1", vertical_alignment="1")
    tracks = [("Word:scale", [0, 0.12, 0.22, LIFE], ["Vector2(0.2, 0.2)", "Vector2(1.3, 1.3)", "Vector2(1, 1)", "Vector2(1, 1)"]),
              ("Word:modulate", [0, 0.7, LIFE], ["Color(1, 1, 1, 1)", "Color(1, 1, 1, 1)", "Color(1, 1, 1, 0)"])]
    for k in range(FLARES):
        t0 = FLARE_START + k * FLARE_STEP
        tracks.append((f"Flare{k}:scale", [0, t0, t0 + 0.08, t0 + FLARE_LEN],
                       ["Vector2(0, 0)", "Vector2(0.3, 0.3)", "Vector2(0.75, 0.75)", "Vector2(0.45, 0.45)"]))
        tracks.append((f"Flare{k}:modulate", [0, t0, t0 + 0.05, t0 + FLARE_LEN],
                       ["Color(1, 1, 1, 0)", "Color(1, 1, 1, 0)", "Color(1, 1, 1, 1)", "Color(1, 1, 1, 0)"]))
    s.anim("pop", LIFE, tracks)
    return s.text("LayeredPop")


# ---------------------------------------------------------------- sounds

def _partials(freq: float, d: float, decay: float, parts: tuple) -> np.ndarray:
    t = np.arange(int(S.SR * d)) / S.SR
    out = sum(a * np.sin(2 * np.pi * freq * r * t) * np.exp(-t * decay * (0.7 + 0.3 * r)) for r, a in parts)
    attack = np.minimum(t / 0.004, 1.0)
    return out * attack


def note(i: int) -> np.ndarray:
    # A soft glass mallet: fundamental, octave and a quiet twelfth; all below 8 kHz even +3 semitones up.
    return _partials(NOTE_HZ[i], NOTE_SECONDS, 22, ((1, 1), (2, 0.28), (3, 0.08)))


def sting() -> np.ndarray:
    # D major-ish bright bell chord on D: D5, A5, D6, F#6 with soft bell partials, staggered 15 ms.
    parts = ((1, 1), (2, 0.35), (2.76, 0.12))
    chord = [(587.33, 0.0, 0.9), (880.0, 0.015, 0.7), (1174.66, 0.03, 0.6), (1479.98, 0.045, 0.45)]
    buf = np.zeros(int(S.SR * STING_SECONDS))
    for hz, at, gain in chord:
        sig = _partials(hz, STING_SECONDS - at, 7.5, parts) * gain
        i = int(at * S.SR)
        buf[i:i + len(sig)] += sig[:len(buf) - i]
    return buf


def save(name: str, buf: np.ndarray, peak_db: float) -> None:
    buf = buf / (np.max(np.abs(buf)) or 1) * 10 ** (peak_db / 20)
    fade = int(len(buf) * 0.25)
    buf[-fade:] *= np.linspace(1, 0, fade) ** 2  # fade fully to silence: no click when pitched
    path = ROOT / SFX_DIR / f"{name}.wav"
    path.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(path), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(S.SR)
        w.writeframes((buf * 32767).astype("<i2").tobytes())


def sounds() -> dict[str, tuple[np.ndarray, float]]:
    out = {f"layer_status_note_{i}": (note(i), -6.0) for i in range(FLARES)}
    out["layer_sting"] = (sting(), -3.0)
    return out


# ---------------------------------------------------------------- mockup

A = "../../../assets"
STATUS_ICONS = ["brine", "steam", "ink", "rust", "cheese", "gaslight"]


def wave_svg(buf: np.ndarray, w: int, h: int) -> str:
    n = 240
    step = max(1, len(buf) // n)
    peaks = [float(np.max(np.abs(buf[i:i + step]))) for i in range(0, len(buf), step)][:n]
    top = " ".join(f"{i * w / len(peaks):.1f},{h / 2 - p * h / 2:.1f}" for i, p in enumerate(peaks))
    bot = " ".join(f"{i * w / len(peaks):.1f},{h / 2 + p * h / 2:.1f}" for i, p in reversed(list(enumerate(peaks))))
    return (f'<svg width="{w}" height="{h}"><rect width="{w}" height="{h}" fill="#10161F" rx="6"/>'
            f'<polygon points="{top} {bot}" fill="{BRASS_LIGHT}" opacity="0.85"/></svg>')


def frame_html(x: float, y: float, t: float, pips: int, grey: bool = False) -> str:
    """The pop at time t over a Brinebloat carrying `pips` statuses, at 1x."""
    z = 1.0
    g = "filter:grayscale(1);" if grey else ""
    out = f'<div class="abs cell" style="left:{f(x)}px;top:{f(y)}px;{g}">'
    out += f'<img class="abs" src="{A}/sprites/enemies/brinebloat/brinebloat_idle_0.png" style="left:74px;top:96px;width:128px;height:148px">'
    row_x = 138 - (pips - 1) * PIP_SPACING * z / 2
    row_y = 110
    for k in range(pips):
        px = row_x + k * PIP_SPACING * z
        out += f'<img class="abs" src="{A}/ui/icons/element_{STATUS_ICONS[k]}.svg" style="left:{f(px - 10)}px;top:{f(row_y - 10)}px;width:20px;height:20px">'
        t0 = FLARE_START + k * FLARE_STEP
        if t0 <= t <= t0 + FLARE_LEN:
            u = (t - t0) / FLARE_LEN
            sc = 0.3 + 0.45 * min(1, (t - t0) / 0.08) if t - t0 < 0.08 else 0.75 - 0.3 * (t - t0 - 0.08) / (FLARE_LEN - 0.08)
            op = min(1, (t - t0) / 0.05) * (1 - max(0, u - 0.17) / 0.83)
            s = 64 * sc * z
            out += f'<img class="abs" src="{A}/vfx/layered/pip_flare.svg" style="left:{f(px - s / 2)}px;top:{f(row_y - s / 2)}px;width:{f(s)}px;height:{f(s)}px;opacity:{f(op)}">'
    if t < 0.12:
        ws = 0.2 + 1.1 * t / 0.12
    elif t < 0.22:
        ws = 1.3 - 0.3 * (t - 0.12) / 0.1
    else:
        ws = 1.0
    wo = 1.0 if t < 0.7 else max(0, 1 - (t - 0.7) / 0.2)
    out += (f'<div class="abs word" style="left:{f(138 - 150)}px;top:{f(row_y - WORD_RISE * z - 30)}px;width:300px;height:60px;'
            f'transform:scale({f(ws)});opacity:{f(wo)}">LAYERED</div>')
    out += f'<div class="abs small" style="left:8px;top:252px">t = {t:.2f} s</div></div>'
    return out


def mockup_html(snd: dict[str, tuple[np.ndarray, float]]) -> str:
    body = '<div class="abs h1" style="left:40px;top:20px">Layered pop</div>'
    body += ('<div class="abs note" style="left:40px;top:66px;width:1840px">A third different status lands on one monster: '
             '"LAYERED" in Brass over its pip row, each pip flaring in turn with one short rising note, then the layer sting. '
             'Life 0.9 s, 60 ms hit-stop on the target (first-night.md 1.5). Top: the pop over time on three statuses. '
             'Middle: four and six statuses at the flare peak, greyscale, and the flare. Bottom: the sounds.</div>')
    for i, t in enumerate((0.0, 0.1, 0.2, 0.3, 0.45, 0.85)):
        body += frame_html(40 + i * 300, 120, t, 3)
    body += frame_html(40, 420, 0.4, 4) + frame_html(340, 420, 0.55, 6) + frame_html(640, 420, 0.3, 3, grey=True) + frame_html(940, 420, 0.55, 6, grey=True)
    body += (f'<div class="abs cell" style="left:1240px;top:420px;width:280px"><img class="abs" src="{A}/vfx/layered/pip_flare.svg" '
             f'style="left:76px;top:66px;width:128px;height:128px"><div class="abs small" style="left:8px;top:252px">pip_flare.svg (2×)</div></div>')
    y = 740
    body += '<div class="abs label" style="left:40px;top:710px">One note per status (rising, D minor), then the sting; all pure tones so they pitch up cleanly to +3 semitones</div>'
    for i, (name, (buf, db)) in enumerate(snd.items()):
        x = 40 + i * 262
        w = 240
        body += f'<div class="abs" style="left:{x}px;top:{y}px">{wave_svg(buf, w, 90)}</div>'
        body += f'<div class="abs small" style="left:{x}px;top:{y + 96}px">{name}.wav · {len(buf) / S.SR:.2f} s · {db:g} dBFS</div>'
    body += (f'<div class="abs note" style="left:40px;top:880px;width:1840px">Scene <code>layered_pop.tscn</code>: origin on the first pip; '
             f'Flare0 to Flare5 every {PIP_SPACING:g} px along +x (hide the ones past the pip count); Word 34 px above the row '
             '(set Word.position.x to the middle of the row); AnimationPlayer "pop" plays once. No scripts.</div>')
    return f"""<!DOCTYPE html><html><head><meta charset='utf-8'><style>
@font-face {{ font-family: Cinzel; src: url({A}/fonts/cinzel/Cinzel-Variable.ttf); font-weight: 400 900; }}
@font-face {{ font-family: Atkinson; src: url({A}/fonts/atkinson_hyperlegible/AtkinsonHyperlegible-Regular.ttf); font-weight: 400; }}
body {{ margin: 0; width: 1920px; height: 1080px; overflow: hidden; position: relative; background: #1A2130; font-family: Atkinson; color: {BONE}; }}
.abs {{ position: absolute; }}
.h1 {{ font-family: Cinzel; font-weight: 700; font-size: 34px; color: {BRASS_LIGHT}; }}
.note {{ font-size: 18px; color: #C8C0B0; }}
.label {{ font-size: 18px; color: #B8B0A0; white-space: nowrap; }}
.small {{ font-size: 14px; color: #A8A090; white-space: nowrap; }}
.cell {{ width: 280px; height: 280px; border-radius: 8px; overflow: hidden; border: 2px solid {BRASS_DARK};
  background: url({A}/tiles/tile_floor_cobble.svg) center / 240px 278px, #2A3140; }}
.word {{ display: flex; align-items: center; justify-content: center; font-family: Cinzel; font-weight: 700; font-size: 40px;
  color: {BRASS_LIGHT}; -webkit-text-stroke: 5px {INK}; paint-order: stroke fill; transform-origin: center; }}
code {{ color: {BRASS_LIGHT}; }}
</style></head><body>{body}</body></html>
"""


def main() -> None:
    write(f"{VFX_DIR}/pip_flare.svg", flare_svg())
    write(f"{VFX_DIR}/layered_pop.tscn", scene())
    snd = sounds()
    for name, (buf, db) in snd.items():
        assert len(buf) <= int(S.SR * 0.6), name
        save(name, buf, db)
    write("docs/art/mockups/layered_pop.html", mockup_html(snd))
    if "--render" in sys.argv[1:]:
        subprocess.run(["node", str(ROOT / "tools/art/render.js"), str(ROOT / "docs/art/mockups/layered_pop.html"),
                        str(ROOT / "docs/art/mockups/layered_pop.png"), "1920", "1080", "1"], check=True)
    print(f"layered pop scene, flare, {len(snd)} sounds and the mockup written")


if __name__ == "__main__":
    main()
