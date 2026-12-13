"""Answer feedback art and sound (docs/art-audio-guide.md, "Answer feedback").

Run: python3 tools/art/gen_answer_feedback.py  (needs numpy and Pillow)

Writes:
  assets/vfx/feel/answer_plus_one.png   brass "+1" pop, 320 x 224 at 2x (drawn at 0.5, centred on the hit hex)
  assets/ui/hud/answer_glow_edge.png    brass edge glow for a hand card, 300 x 400 at 2x (the card is 150 x 200 at 1x)
  assets/sfx/feel/answer_chime.wav      short bright bell chime, 0.36 s, 44.1 kHz 16-bit mono, peak -3 dBFS

The pop is a Cinzel Bold "+1" with a brass fill, a Bone rim and a thick Ink keyline plus a soft Ink shadow, so it
reads over every tile and over Aimed orange, Marked violet, Signal teal and Hostile red. The glow is a hollow brass
frame that fades inward; the HUD pulses its alpha. Both come from fixed numbers, so reruns give identical files.
"""
from __future__ import annotations

import wave

import numpy as np

from svgkit import BONE, BRASS, BRASS_DARK, BRASS_LIGHT, INK, ROOT

SR = 44100
POP_SIZE = (320, 224)
GLOW_SIZE = (300, 400)
CHIME_SECONDS = 0.36
FONT = ROOT / "assets/fonts/cinzel/Cinzel-Variable.ttf"


def rgb(hex_: str) -> np.ndarray:
    return np.array([int(hex_[i:i + 2], 16) for i in (1, 3, 5)], dtype=np.float32)


def grow(mask: np.ndarray, px: float) -> np.ndarray:
    """Round dilation of a 0..1 mask by px pixels (max over a disc of offsets)."""
    out = mask.copy()
    r = int(np.ceil(px))
    for dy in range(-r, r + 1):
        for dx in range(-r, r + 1):
            if dx * dx + dy * dy <= px * px:
                out = np.maximum(out, np.roll(np.roll(mask, dy, axis=0), dx, axis=1))
    return out


def blur(a: np.ndarray, r: float) -> np.ndarray:
    from PIL import Image, ImageFilter
    im = Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(r))
    return np.asarray(im, dtype=np.float32) / 255.0


def over(dst: np.ndarray, colour: np.ndarray, alpha: np.ndarray) -> None:
    """Composite a flat or per-pixel colour with alpha over an RGBA float image (0..255, alpha 0..1)."""
    a_dst = dst[..., 3]
    a_out = alpha + a_dst * (1 - alpha)
    safe = np.maximum(a_out, 1e-6)[..., None]
    col = np.broadcast_to(colour, dst[..., :3].shape)
    dst[..., :3] = (col * alpha[..., None] + dst[..., :3] * (a_dst * (1 - alpha))[..., None]) / safe
    dst[..., 3] = a_out


def make_pop() -> "object":
    from PIL import Image, ImageDraw, ImageFont
    w, h = POP_SIZE
    font = ImageFont.truetype(str(FONT), 176)
    font.set_variation_by_axes([700])
    m = Image.new("L", (w, h), 0)
    d = ImageDraw.Draw(m)
    box = d.textbbox((0, 0), "+1", font=font)
    d.text(((w - (box[2] - box[0])) / 2 - box[0], (h - (box[3] - box[1])) / 2 - box[1]), "+1", font=font, fill=255)
    mask = grow(np.asarray(m, dtype=np.float32) / 255.0, 2.0)
    img = np.zeros((h, w, 4), dtype=np.float32)
    # soft Ink shadow, then Ink keyline, then Bone rim, then the brass fill
    over(img, rgb(INK), np.clip(blur(grow(mask, 18), 8) * 0.8, 0, 1))
    over(img, rgb(INK), grow(mask, 11))
    over(img, rgb(BONE), grow(mask, 4))
    ys = np.linspace(0.0, 1.0, h, dtype=np.float32)[:, None, None]
    top, mid, low = rgb(BRASS_LIGHT), rgb(BRASS), rgb(BRASS_DARK)
    grad = np.where(ys < 0.55, top + (mid - top) * (ys / 0.55), mid + (low - mid) * ((ys - 0.55) / 0.45))
    over(img, np.broadcast_to(grad, (h, w, 3)), mask)
    # a bright bevel line along the upper-left edge of the letters
    shifted = np.roll(np.roll(mask, 4, axis=0), 4, axis=1)
    over(img, rgb("#FFF1C2"), np.clip(mask - shifted, 0, 1) * 0.8)
    out = np.clip(img, 0, 255)
    out[..., :3] = np.clip(out[..., :3], 0, 255)
    rgba = np.concatenate([out[..., :3], out[..., 3:] * 255.0], axis=-1)
    return Image.fromarray(np.clip(np.rint(rgba), 0, 255).astype(np.uint8), "RGBA")


def make_glow() -> "object":
    from PIL import Image
    w, h = GLOW_SIZE
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    cx, cy, radius = w / 2.0, h / 2.0, 22.0
    qx = np.abs(xx + 0.5 - cx) - (w / 2.0 - radius)
    qy = np.abs(yy + 0.5 - cy) - (h / 2.0 - radius)
    sdf = np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) + np.minimum(np.maximum(qx, qy), 0) - radius
    inside = np.clip(-sdf, 0, None)  # px inside the card edge
    glow = np.exp(-inside / 16.0) * 0.55 + np.exp(-inside / 5.0) * 0.35
    line = np.clip(1.0 - np.abs(inside - 4.0) / 2.5, 0, 1)  # a crisp 5 px brass line
    alpha = np.clip((glow + line * 0.6) * (sdf < 0), 0, 1)
    colour = np.broadcast_to(rgb(BRASS_LIGHT) * (1 - line[..., None] * 0.25) + rgb(BRASS) * (line[..., None] * 0.25), (h, w, 3))
    rgba = np.concatenate([colour, alpha[..., None] * 255.0], axis=-1)
    return Image.fromarray(np.clip(np.rint(rgba), 0, 255).astype(np.uint8), "RGBA")


def bell(freq: float, dur: float, decay: float) -> np.ndarray:
    """A glass-bright bell: near-harmonic partials (1, 2, 3, 4.15) so it rings clean, unlike the inharmonic toll."""
    t = np.arange(int(SR * dur)) / SR
    parts = [(1.0, 1.0), (2.0, 0.5), (3.0, 0.28), (4.15, 0.12)]
    sig = sum(a * np.sin(2 * np.pi * freq * r * t) * np.exp(-t * decay * (1 + 0.25 * r)) for r, a in parts)
    return sig * np.minimum(t / 0.0015, 1.0)


def make_chime() -> np.ndarray:
    buf = np.zeros(int(SR * CHIME_SECONDS))
    g6, d7, g7 = 1567.98, 2349.32, 3135.96
    for freq, at, gain, decay in ((g6, 0.0, 0.7, 11.0), (d7, 0.075, 0.85, 12.0), (g7, 0.075, 0.28, 16.0)):
        sig = bell(freq, CHIME_SECONDS - at, decay)
        i = int(at * SR)
        buf[i:i + len(sig)] += sig * gain
    rng = np.random.default_rng(13)
    tick = rng.uniform(-1, 1, int(SR * 0.012))
    tick = (tick - np.convolve(tick, np.ones(8) / 8, mode="same")) * np.exp(-np.arange(len(tick)) / SR * 400)
    buf[: len(tick)] += tick * 0.35
    buf = buf / np.max(np.abs(buf)) * 10 ** (-3 / 20)
    fade = int(0.03 * SR)
    buf[-fade:] *= np.linspace(1, 0, fade)
    return buf


def main() -> None:
    pop = ROOT / "assets/vfx/feel/answer_plus_one.png"
    glow = ROOT / "assets/ui/hud/answer_glow_edge.png"
    wav = ROOT / "assets/sfx/feel/answer_chime.wav"
    for p in (pop, glow, wav):
        p.parent.mkdir(parents=True, exist_ok=True)
    make_pop().save(pop, optimize=True)
    make_glow().save(glow, optimize=True)
    data = (make_chime() * 32767).astype("<i2").tobytes()
    with wave.open(str(wav), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data)
    print("answer feedback assets written")


if __name__ == "__main__":
    main()
