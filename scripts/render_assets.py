"""
TEST вЂ” procedural brand asset renderer.

Renders all bundled artwork (hero, products, abstract glass, app icon) with
Pillow + numpy: fully original, offline, no third-party image services.
Outputs optimised images straight into TEST/Resources/Assets.xcassets.
"""

from __future__ import annotations

import json
import math
import os
import random

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ASSETS = os.path.join(ROOT, "TEST", "Resources", "Assets.xcassets")
RAW = os.path.join(ROOT, "Design", "out")

SS = 2  # supersampling factor

OBSIDIAN = (8, 9, 11)
GRAPHITE = (17, 20, 23)
TITANIUM = (36, 41, 47)
EMERALD = (0, 223, 162)
DEEP_EMERALD = (0, 107, 80)
SILVER = (138, 145, 155)
WHITE = (245, 247, 250)


# --------------------------------------------------------------------------- #
# helpers
# --------------------------------------------------------------------------- #
def size_pair(w: int, h: int) -> tuple[int, int]:
    return (w * SS, h * SS)


def s(v: float) -> int:
    return int(round(v * SS))


def vgrad(size, stops):
    w, h = size
    y = np.linspace(0.0, 1.0, h, dtype=np.float32)
    arr = np.zeros((h, 3), np.float32)
    for i in range(len(stops) - 1):
        p0, c0 = stops[i]
        p1, c1 = stops[i + 1]
        m = (y >= p0) & (y <= p1)
        if not m.any():
            continue
        t = np.clip((y[m] - p0) / max(p1 - p0, 1e-6), 0, 1)[:, None]
        arr[m] = np.array(c0, np.float32) * (1 - t) + np.array(c1, np.float32) * t
    arr = np.repeat(arr[:, None, :], w, axis=1)
    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGB").convert("RGBA")


def radial(size, center, radius, color, strength=1.0):
    w, h = size
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    cx, cy = center[0] * w, center[1] * h
    d = np.sqrt((xx - cx) ** 2 + (yy - cy) ** 2) / (radius * max(w, h))
    a = np.clip(1.0 - d, 0, 1) ** 2 * strength
    layer = np.zeros((h, w, 4), np.float32)
    layer[..., 0] = color[0]
    layer[..., 1] = color[1]
    layer[..., 2] = color[2]
    layer[..., 3] = a * 255
    return Image.fromarray(np.clip(layer, 0, 255).astype(np.uint8), "RGBA")


def background(w, h, glow_y=0.30, glow=0.10):
    img = vgrad((w, h), [(0.0, (10, 12, 15)), (0.45, (17, 20, 24)), (1.0, (5, 6, 8))])
    img.alpha_composite(radial((w, h), (0.5, glow_y), 0.42, EMERALD, glow))
    img.alpha_composite(radial((w, h), (0.08, 0.06), 0.38, DEEP_EMERALD, 0.20))
    img.alpha_composite(radial((w, h), (0.94, 0.92), 0.36, EMERALD, 0.045))

    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    nx = (xx / w - 0.5) * 2.0
    ny = (yy / h - 0.5) * 2.0
    v = np.clip(1.0 - 0.42 * (nx * nx * 0.9 + ny * ny), 0, 1)[..., None]
    arr = np.asarray(img.convert("RGB"), np.float32) * v
    # fine film grain
    rng = np.random.default_rng(7)
    arr += rng.normal(0, 2.1, (h, w, 1))
    out = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGB").convert("RGBA")
    return out


def mask_of(size, fn):
    m = Image.new("L", size, 0)
    fn(ImageDraw.Draw(m))
    return m


def fill(img, mask, grad):
    g = grad.copy()
    g.putalpha(mask)
    img.alpha_composite(g)


def halo(img, mask, color, blur, alpha=1.0):
    a = mask.filter(ImageFilter.GaussianBlur(blur)).point(
        lambda v: min(255, int(v * alpha))
    )
    layer = Image.new("RGBA", img.size, color + (0,))
    layer.putalpha(a)
    img.alpha_composite(layer)


def bevel(img, mask, top=70, bottom=110, spread=9, blur_lo=7):
    """Inner bevel: bright top-left edge, dark bottom-right edge."""
    inner_hi = ImageChops.subtract(mask, ImageChops.offset(mask, s(spread), s(spread)))
    inner_lo = ImageChops.subtract(mask, ImageChops.offset(mask, -s(spread), -s(spread)))
    hi = Image.new("RGBA", img.size, (255, 255, 255, 0))
    hi.putalpha(inner_hi.point(lambda v: v * top // 255))
    lo = Image.new("RGBA", img.size, (0, 0, 0, 0))
    lo.putalpha(inner_lo.point(lambda v: v * bottom // 255))
    img.alpha_composite(hi.filter(ImageFilter.GaussianBlur(s(4))))
    img.alpha_composite(lo.filter(ImageFilter.GaussianBlur(s(blur_lo))))


def sweep(img, mask, alpha=26, x0=0.62, width=0.20):
    """Diagonal studio specular sweep clipped to a shape."""
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    w, h = img.size
    d.polygon([
        (w * x0, 0), (w * (x0 + width), 0),
        (w * (x0 + width - 0.34), h), (w * (x0 - 0.34), h),
    ], fill=(255, 255, 255, alpha))
    layer = ImageChops.multiply(layer, mask.convert("RGBA"))
    img.alpha_composite(layer.filter(ImageFilter.GaussianBlur(s(22))))


def brushed(img, mask, alpha=18):
    """Horizontal brushed-metal micro streaks."""
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    w, h = img.size
    rng = random.Random(2)
    y = 0
    while y < h:
        a = rng.randint(0, alpha)
        d.line([(0, y), (w, y)], fill=(255, 255, 255, a), width=1)
        y += max(1, s(rng.uniform(1.2, 3.4)))
    layer = ImageChops.multiply(layer, mask.convert("RGBA"))
    img.alpha_composite(layer.filter(ImageFilter.GaussianBlur(s(0.6))))


def mirror_floor(canvas, product, horizon, fade_height, blur=6, opacity=0.28):
    """Soft studio reflection of the product layer below the horizon."""
    w, h = canvas.size
    top = max(0, horizon - fade_height)
    strip = product.crop((0, top, w, horizon)).transpose(Image.FLIP_TOP_BOTTOM)
    strip = strip.filter(ImageFilter.GaussianBlur(s(blur)))
    fade = Image.new("L", strip.size, 0)
    fd = ImageDraw.Draw(fade)
    for i in range(strip.height):
        a = int(255 * opacity * (1.0 - i / max(1, strip.height)) ** 1.6)
        fd.line([(0, i), (strip.width, i)], fill=a)
    strip.putalpha(ImageChops.multiply(strip.getchannel("A"), fade))
    canvas.alpha_composite(strip, (0, horizon))


def soft_highlight(img, box, alpha=60, blur=40):
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    d.ellipse(box, fill=(255, 255, 255, alpha))
    img.alpha_composite(layer.filter(ImageFilter.GaussianBlur(blur)))


def contact_shadow(img, box, blur=45, alpha=150):
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    d.ellipse(box, fill=(0, 0, 0, alpha))
    img.alpha_composite(layer.filter(ImageFilter.GaussianBlur(blur)))


def grain(img, amount=2.0):
    arr = np.asarray(img.convert("RGB"), np.float32)
    rng = np.random.default_rng(11)
    arr += rng.normal(0, amount, arr.shape[:2])[..., None]
    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGB").convert("RGBA")


def smooth(img):
    return img.resize((img.width // SS, img.height // SS), Image.LANCZOS)


# --------------------------------------------------------------------------- #
# products
# --------------------------------------------------------------------------- #
def draw_headphones(img, cx, cy, scale=1.0, rim=EMERALD):
    """Front-facing premium over-ear headphones."""
    band_w = s(44 * scale)
    band_box = (
        s(cx - 330 * scale), s(cy - 300 * scale),
        s(cx + 330 * scale), s(cy + 330 * scale),
    )
    band_mask = mask_of(img.size, lambda d: d.arc(
        band_box, 196, 344, fill=255, width=band_w))
    fill(img, band_mask, vgrad(img.size, [
        (0.0, (58, 64, 72)), (0.4, (30, 34, 40)), (1.0, (12, 14, 17))]))
    # padding under the band
    pad_box = (
        s(cx - 300 * scale), s(cy - 268 * scale),
        s(cx + 300 * scale), s(cy + 300 * scale),
    )
    pad_mask = mask_of(img.size, lambda d: d.arc(
        pad_box, 200, 340, fill=255, width=s(22 * scale)))
    fill(img, pad_mask, vgrad(img.size, [(0, (22, 24, 28)), (1, (8, 9, 11))]))

    cup_w, cup_h = 250 * scale, 320 * scale
    for side in (-1, 1):
        ccx = cx + side * 292 * scale
        ccy = cy + 118 * scale
        box = (
            s(ccx - cup_w / 2), s(ccy - cup_h / 2),
            s(ccx + cup_w / 2), s(ccy + cup_h / 2),
        )
        radius = s(cup_w * 0.44)
        cup_mask = mask_of(img.size, lambda d, b=box, r=radius: d.rounded_rectangle(
            b, radius=r, fill=255))
        halo(img, cup_mask, rim if side > 0 else DEEP_EMERALD, s(26), 0.30 if side > 0 else 0.18)
        fill(img, cup_mask, vgrad(img.size, [
            (0.0, (52, 58, 66)), (0.18, (34, 39, 46)),
            (0.62, (17, 19, 23)), (1.0, (7, 8, 10))]))
        bevel(img, cup_mask, 95, 150)
        sweep(img, cup_mask, 24, 0.66, 0.17)
        # brushed metal ring
        ring_inset = s(14 * scale)
        ring_box = (box[0] + ring_inset, box[1] + ring_inset,
                    box[2] - ring_inset, box[3] - ring_inset)
        ring_mask = mask_of(img.size, lambda d, b=ring_box, r=radius: d.rounded_rectangle(
            b, radius=r, outline=255, width=s(7 * scale)))
        fill(img, ring_mask, vgrad(img.size, [
            (0.0, (150, 158, 168)), (0.5, (74, 81, 90)), (1.0, (168, 176, 186))]))
        # cushion
        cus_inset = s(38 * scale)
        cus_box = (box[0] + cus_inset, box[1] + cus_inset,
                   box[2] - cus_inset, box[3] - cus_inset)
        cus_mask = mask_of(img.size, lambda d, b=cus_box, r=radius: d.rounded_rectangle(
            b, radius=r, fill=255))
        fill(img, cus_mask, vgrad(img.size, [
            (0.0, (18, 20, 24)), (0.55, (11, 12, 15)), (1.0, (4, 5, 6))]))
        soft_highlight(
            img, (box[0] + s(10 * scale), box[1] + s(8 * scale),
                  box[0] + s(80 * scale), box[1] + s(120 * scale)),
            alpha=52, blur=s(26))
        # emerald edge accent on the outer rim
        edge_x = box[2] - s(10) if side > 0 else box[0] + s(4)
        layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
        d = ImageDraw.Draw(layer)
        d.rounded_rectangle(
            (edge_x, box[1] + s(70 * scale), edge_x + s(9), box[3] - s(70 * scale)),
            radius=s(6), fill=rim + (150,))
        img.alpha_composite(layer.filter(ImageFilter.GaussianBlur(s(5))))

    # yoke arms
    for side in (-1, 1):
        arm = (
            s(cx + side * 300 * scale - 16 * scale), s(cy - 150 * scale),
            s(cx + side * 300 * scale + 16 * scale), s(cy + 10 * scale),
        )
        m = mask_of(img.size, lambda d, b=arm: d.rounded_rectangle(
            b, radius=s(16 * scale), fill=255))
        fill(img, m, vgrad(img.size, [(0, (96, 104, 114)), (1, (34, 38, 44))]))


def draw_glasses(img, cx, cy, scale=1.0, rim=EMERALD):
    visor = (
        s(cx - 360 * scale), s(cy - 130 * scale),
        s(cx + 360 * scale), s(cy + 140 * scale),
    )
    radius = s(118 * scale)
    m = mask_of(img.size, lambda d: d.rounded_rectangle(visor, radius=radius, fill=255))
    halo(img, m, rim, s(30), 0.32)
    fill(img, m, vgrad(img.size, [
        (0.0, (36, 42, 50)), (0.35, (18, 21, 26)),
        (0.72, (9, 10, 13)), (1.0, (3, 4, 5))]))
    bevel(img, m, 105, 140)
    sweep(img, m, 30, 0.58, 0.2)

    # smoked glass reflections
    refl = Image.new("RGBA", img.size, (0, 0, 0, 0))
    rd = ImageDraw.Draw(refl)
    rd.polygon([
        (s(cx - 320 * scale), s(cy + 130 * scale)),
        (s(cx - 120 * scale), s(cy - 120 * scale)),
        (s(cx - 30 * scale), s(cy - 120 * scale)),
        (s(cx - 230 * scale), s(cy + 130 * scale)),
    ], fill=(255, 255, 255, 26))
    rd.polygon([
        (s(cx + 40 * scale), s(cy + 130 * scale)),
        (s(cx + 240 * scale), s(cy - 120 * scale)),
        (s(cx + 300 * scale), s(cy - 120 * scale)),
        (s(cx + 100 * scale), s(cy + 130 * scale)),
    ], fill=(255, 255, 255, 16))
    refl = ImageChops.multiply(refl, m.convert("RGBA"))
    img.alpha_composite(refl.filter(ImageFilter.GaussianBlur(s(3))))

    # emerald inner glow band
    inner = (
        s(cx - 300 * scale), s(cy + 40 * scale),
        s(cx + 300 * scale), s(cy + 118 * scale),
    )
    im = mask_of(img.size, lambda d: d.rounded_rectangle(
        inner, radius=s(60 * scale), fill=255))
    halo(img, im, EMERALD, s(28), 0.55)

    # titanium rim
    rim_m = mask_of(img.size, lambda d: d.rounded_rectangle(
        visor, radius=radius, outline=255, width=s(9 * scale)))
    fill(img, rim_m, vgrad(img.size, [
        (0.0, (176, 184, 194)), (0.5, (92, 100, 110)), (1.0, (54, 59, 66))]))

    # temples
    for side in (-1, 1):
        x0 = s(cx + side * 360 * scale)
        x1 = s(cx + side * 520 * scale)
        temple = (min(x0, x1), s(cy - 96 * scale),
                  max(x0, x1), s(cy - 62 * scale))
        tm = mask_of(img.size, lambda d, b=temple: d.rounded_rectangle(
            b, radius=s(18 * scale), fill=255))
        fill(img, tm, vgrad(img.size, [(0, (120, 128, 138)), (1, (44, 49, 56))]))


def draw_watch(img, cx, cy, scale=1.0, rim=EMERALD):
    # band
    for top in (True, False):
        box = (
            s(cx - 108 * scale), s(cy - 420 * scale) if top else s(cy + 150 * scale),
            s(cx + 108 * scale), s(cy - 150 * scale) if top else s(cy + 420 * scale),
        )
        m = mask_of(img.size, lambda d, b=box: d.rounded_rectangle(
            b, radius=s(54 * scale), fill=255))
        fill(img, m, vgrad(img.size, [(0, (30, 34, 40)), (1, (14, 16, 19))]))

    case = (
        s(cx - 205 * scale), s(cy - 200 * scale),
        s(cx + 205 * scale), s(cy + 200 * scale),
    )
    radius = s(96 * scale)
    m = mask_of(img.size, lambda d: d.rounded_rectangle(case, radius=radius, fill=255))
    halo(img, m, rim, s(28), 0.35)
    fill(img, m, vgrad(img.size, [
        (0.0, (74, 82, 92)), (0.22, (34, 39, 46)),
        (0.75, (16, 18, 22)), (1.0, (7, 8, 10))]))
    bevel(img, m, 100, 150)
    brushed(img, m, 16)

    rim_m = mask_of(img.size, lambda d: d.rounded_rectangle(
        case, radius=radius, outline=255, width=s(8 * scale)))
    fill(img, rim_m, vgrad(img.size, [
        (0.0, (196, 204, 214)), (0.5, (96, 104, 114)), (1.0, (58, 63, 70))]))

    screen = (case[0] + s(26 * scale), case[1] + s(26 * scale),
              case[2] - s(26 * scale), case[3] - s(26 * scale))
    sm = mask_of(img.size, lambda d: d.rounded_rectangle(
        screen, radius=s(72 * scale), fill=255))
    fill(img, sm, vgrad(img.size, [(0, (7, 8, 10)), (1, (3, 4, 5))]))

    # emerald dial rings
    cx_i = (screen[0] + screen[2]) / 2
    cy_i = (screen[1] + screen[3]) / 2
    rings = Image.new("RGBA", img.size, (0, 0, 0, 0))
    rd = ImageDraw.Draw(rings)
    for r, w, a in ((150, 9, 210), (118, 5, 130), (86, 3, 90)):
        rd.arc((cx_i - s(r * scale), cy_i - s(r * scale),
                cx_i + s(r * scale), cy_i + s(r * scale)),
               210, 470, fill=EMERALD + (a,), width=s(w * scale))
    rings = ImageChops.multiply(rings, sm.convert("RGBA"))
    img.alpha_composite(rings)
    halo(img, rings.getchannel("A").filter(ImageFilter.GaussianBlur(s(1))),
         EMERALD, s(14), 0.4)

    # crown
    crown = (case[2] - s(4), s(cy - 34 * scale), case[2] + s(26), s(cy + 34 * scale))
    cm = mask_of(img.size, lambda d: d.rounded_rectangle(
        crown, radius=s(12 * scale), fill=255))
    fill(img, cm, vgrad(img.size, [(0, (150, 158, 168)), (1, (50, 55, 62))]))


def draw_speaker(img, cx, cy, scale=1.0, rim=EMERALD):
    body = (
        s(cx - 228 * scale), s(cy - 250 * scale),
        s(cx + 228 * scale), s(cy + 300 * scale),
    )
    radius = s(92 * scale)
    m = mask_of(img.size, lambda d: d.rounded_rectangle(body, radius=radius, fill=255))
    halo(img, m, rim, s(26), 0.28)
    fill(img, m, vgrad(img.size, [
        (0.0, (40, 45, 52)), (0.3, (24, 28, 33)),
        (0.7, (13, 15, 18)), (1.0, (6, 7, 9))]))
    bevel(img, m, 90, 140)
    sweep(img, m, 18, 0.7, 0.12)

    # acoustic mesh
    mesh = Image.new("RGBA", img.size, (0, 0, 0, 0))
    md = ImageDraw.Draw(mesh)
    step = s(13 * scale)
    y = body[1] + s(20)
    while y < body[3] - s(20):
        md.line([(body[0] + s(18), y), (body[2] - s(18), y)],
                fill=(255, 255, 255, 12), width=s(2))
        y += step
    mesh = ImageChops.multiply(mesh, m.convert("RGBA"))
    img.alpha_composite(mesh)

    # titanium caps
    for top, yy in ((True, body[1]), (False, body[3])):
        cap = (body[0] + s(6), yy - s(34 * scale), body[2] - s(6), yy + s(34 * scale))
        cm = mask_of(img.size, lambda d, b=cap: d.ellipse(b, fill=255))
        fill(img, cm, vgrad(img.size, [
            (0.0, (124, 132, 142)), (0.5, (56, 62, 70)), (1.0, (28, 32, 38))]))
        if top:
            inner = (cap[0] + s(30), cap[1] + s(12), cap[2] - s(30), cap[3] - s(12))
            im = mask_of(img.size, lambda d, b=inner: d.ellipse(b, fill=255))
            fill(img, im, vgrad(img.size, [(0, (18, 20, 24)), (1, (6, 7, 9))]))

    # emerald light ring
    ring = (body[0] + s(26), body[1] + s(70 * scale),
            body[2] - s(26), body[1] + s(96 * scale))
    rm = mask_of(img.size, lambda d: d.ellipse(ring, outline=255, width=s(7 * scale)))
    fill(img, rm, Image.new("RGBA", img.size, EMERALD + (255,)))
    halo(img, rm, EMERALD, s(20), 0.85)

    # vertical specular
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    d.rounded_rectangle((body[0] + s(34), body[1] + s(40),
                         body[0] + s(74), body[3] - s(40)),
                        radius=s(20), fill=(255, 255, 255, 22))
    img.alpha_composite(layer.filter(ImageFilter.GaussianBlur(s(10))))


def _pod(img, cx, cy, scale, angle=-18, rim=EMERALD):
    """One glossy earbud."""
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ld = ImageDraw.Draw(layer)
    body = (s(cx - 96 * scale), s(cy - 86 * scale),
            s(cx + 96 * scale), s(cy + 86 * scale))
    ld.ellipse(body, fill=(255, 255, 255, 255))
    stem = (s(cx - 30 * scale), s(cy + 20 * scale),
            s(cx + 30 * scale), s(cy + 200 * scale))
    ld.rounded_rectangle(stem, radius=s(30 * scale), fill=(255, 255, 255, 255))
    layer = layer.rotate(angle, center=(s(cx), s(cy)), resample=Image.BICUBIC)
    m = layer.getchannel("A")
    halo(img, m, rim, s(22), 0.6)
    fill(img, m, vgrad(img.size, [
        (0.0, (24, 140, 112)), (0.3, (8, 88, 70)),
        (0.7, (6, 44, 38)), (1.0, (3, 14, 13))]))
    # gloss
    gloss = Image.new("RGBA", img.size, (0, 0, 0, 0))
    gd = ImageDraw.Draw(gloss)
    gd.ellipse((s(cx - 62 * scale), s(cy - 62 * scale),
                s(cx - 6 * scale), s(cy - 14 * scale)),
               fill=(255, 255, 255, 60))
    gloss = gloss.rotate(angle, center=(s(cx), s(cy)), resample=Image.BICUBIC)
    gloss = ImageChops.multiply(gloss, m.convert("RGBA"))
    img.alpha_composite(gloss.filter(ImageFilter.GaussianBlur(s(6))))
    # metal stem ring
    ring = Image.new("RGBA", img.size, (0, 0, 0, 0))
    rd = ImageDraw.Draw(ring)
    rd.rounded_rectangle((s(cx - 32 * scale), s(cy + 96 * scale),
                          s(cx + 32 * scale), s(cy + 112 * scale)),
                         radius=s(8), fill=(190, 198, 208, 200))
    ring = ring.rotate(angle, center=(s(cx), s(cy)), resample=Image.BICUBIC)
    img.alpha_composite(ring)


def draw_pods(img, cx, cy, scale=1.0, rim=EMERALD):
    # case
    case = (s(cx - 120 * scale), s(cy + 130 * scale),
            s(cx + 300 * scale), s(cy + 460 * scale))
    cm = mask_of(img.size, lambda d: d.rounded_rectangle(
        case, radius=s(90 * scale), fill=255))
    halo(img, cm, DEEP_EMERALD, s(28), 0.28)
    fill(img, cm, vgrad(img.size, [
        (0.0, (28, 32, 38)), (0.5, (14, 16, 20)), (1.0, (5, 6, 8))]))
    bevel(img, cm, 90, 140)
    lid = (case[0] + s(10), case[1] + s(10), case[2] - s(10), case[1] + s(120 * scale))
    lm = mask_of(img.size, lambda d: d.rounded_rectangle(
        lid, radius=s(74 * scale), fill=255))
    fill(img, lm, vgrad(img.size, [(0, (48, 54, 62)), (1, (20, 23, 28))]))
    edge = (case[0], case[1] + s(118 * scale), case[2], case[1] + s(126 * scale))
    em = mask_of(img.size, lambda d: d.rectangle(edge, fill=255))
    fill(img, em, Image.new("RGBA", img.size, EMERALD + (70,)))

    _pod(img, cx - 120 * scale, cy - 40 * scale, scale * 0.92, -22, rim)
    _pod(img, cx + 130 * scale, cy + 10 * scale, scale * 0.92, 16, rim)


def draw_phone(img, cx, cy, scale=1.0, rim=EMERALD):
    slab = (
        s(cx - 190 * scale), s(cy - 390 * scale),
        s(cx + 190 * scale), s(cy + 390 * scale),
    )
    radius = s(76 * scale)
    m = mask_of(img.size, lambda d: d.rounded_rectangle(slab, radius=radius, fill=255))
    halo(img, m, rim, s(30), 0.32)
    fill(img, m, vgrad(img.size, [
        (0.0, (58, 64, 73)), (0.16, (28, 32, 38)),
        (0.8, (12, 14, 17)), (1.0, (6, 7, 9))]))
    bevel(img, m, 110, 150)
    brushed(img, m, 14)

    rim_m = mask_of(img.size, lambda d: d.rounded_rectangle(
        slab, radius=radius, outline=255, width=s(8 * scale)))
    fill(img, rim_m, vgrad(img.size, [
        (0.0, (188, 196, 206)), (0.45, (98, 106, 116)), (1.0, (46, 51, 58))]))

    screen = (slab[0] + s(16), slab[1] + s(16), slab[2] - s(16), slab[3] - s(16))
    sm = mask_of(img.size, lambda d: d.rounded_rectangle(
        screen, radius=s(62 * scale), fill=255))
    fill(img, sm, vgrad(img.size, [(0, (10, 12, 15)), (0.6, (6, 7, 9)), (1, (4, 5, 6))]))
    # emerald screen sheen
    sheen = Image.new("RGBA", img.size, (0, 0, 0, 0))
    sd = ImageDraw.Draw(sheen)
    sd.polygon([
        (screen[0], screen[3] * 0.55 + screen[1] * 0.45),
        (screen[2] * 0.62 + screen[0] * 0.38, screen[1]),
        (screen[0] + (screen[2] - screen[0]) * 0.8, screen[1]),
        (screen[0] + (screen[2] - screen[0]) * 0.36, screen[3]),
    ], fill=(0, 223, 162, 26))
    sheen = ImageChops.multiply(sheen, sm.convert("RGBA"))
    img.alpha_composite(sheen.filter(ImageFilter.GaussianBlur(s(18))))

    # camera island
    island = (slab[0] + s(36), slab[1] + s(36),
              slab[0] + s(170), slab[1] + s(240))
    im = mask_of(img.size, lambda d: d.rounded_rectangle(
        island, radius=s(40 * scale), fill=255))
    fill(img, im, vgrad(img.size, [(0, (40, 45, 52)), (1, (16, 18, 22))]))
    for ox, oy in ((62, 66), (120, 66), (91, 150)):
        lens = (island[0] + s(ox - 26), island[1] + s(oy - 26),
                island[0] + s(ox + 26), island[1] + s(oy + 26))
        lm = mask_of(img.size, lambda d, b=lens: d.ellipse(b, fill=255))
        fill(img, lm, vgrad(img.size, [(0, (14, 16, 20)), (1, (2, 3, 4))]))
        rm = mask_of(img.size, lambda d, b=lens: d.ellipse(b, outline=255, width=s(4)))
        fill(img, rm, Image.new("RGBA", img.size, EMERALD + (150,)))
    halo(img, im, EMERALD, s(22), 0.25)


# --------------------------------------------------------------------------- #
# compositions
# --------------------------------------------------------------------------- #
def streaks(img, count=5, seed=3):
    rng = random.Random(seed)
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    w, h = img.size
    for _ in range(count):
        x = rng.uniform(0.05, 0.95) * w
        y0 = rng.uniform(0.05, 0.35) * h
        y1 = y0 + rng.uniform(0.35, 0.75) * h
        d.line([(x, y0), (x + rng.uniform(-0.12, 0.12) * w, y1)],
               fill=(0, 223, 162, rng.randint(10, 26)), width=s(rng.uniform(2, 7)))
    img.alpha_composite(layer.filter(ImageFilter.GaussianBlur(s(26))))


def particles(img, count=90, seed=5):
    rng = random.Random(seed)
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    w, h = img.size
    for _ in range(count):
        x, y = rng.uniform(0, w), rng.uniform(0, h)
        r = s(rng.uniform(0.6, 2.4))
        a = rng.randint(20, 90)
        col = (0, 223, 162, a) if rng.random() > 0.35 else (255, 255, 255, a // 2)
        d.ellipse((x - r, y - r, x + r, y + r), fill=col)
    img.alpha_composite(layer.filter(ImageFilter.GaussianBlur(s(1.2))))


def render_hero():
    w, h = size_pair(1200, 1500)
    img = background(w, h, glow_y=0.34, glow=0.16)
    streaks(img, 6, seed=21)
    particles(img, 110, seed=8)
    cx, cy = 1200 // 2, int(1500 * 0.44)
    contact_shadow(img, (cx - s(330), cy + s(330), cx + s(330), cy + s(430)), s(60), 190)
    layer = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    draw_headphones(layer, cx, cy, scale=1.18)
    mirror_floor(img, layer, horizon=cy + s(372), fade_height=s(360), blur=7, opacity=0.22)
    img.alpha_composite(layer)
    # emerald floor pool
    refl = Image.new("RGBA", img.size, (0, 0, 0, 0))
    rd = ImageDraw.Draw(refl)
    rd.ellipse((cx - s(300), cy + s(360), cx + s(300), cy + s(470)),
               fill=(0, 223, 162, 34))
    img.alpha_composite(refl.filter(ImageFilter.GaussianBlur(s(70))))
    img = grain(img, 2.2)
    return smooth(img)


def render_product(product_id: str):
    w, h = size_pair(1200, 1200)
    img = background(w, h, glow_y=0.42, glow=0.13)
    cx, cy = 1200 // 2, int(1200 * 0.5)
    contact_shadow(img, (cx - s(300), cy + s(330), cx + s(300), cy + s(410)), s(50), 170)
    layer = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    if product_id == "obsidian-x1":
        draw_headphones(layer, cx, cy, 1.0)
    elif product_id == "vision-pro-x":
        draw_glasses(layer, cx, cy, 1.0)
    elif product_id == "aura-watch":
        draw_watch(layer, cx, cy, 0.95)
    elif product_id == "core-one":
        draw_speaker(layer, cx, cy, 1.0)
    elif product_id == "emerald-pods":
        draw_pods(layer, cx - s(40), cy - s(40), 0.95)
    elif product_id == "phantom":
        draw_phone(layer, cx, cy, 0.95)
    mirror_floor(img, layer, horizon=cy + s(330), fade_height=s(330), blur=6, opacity=0.20)
    img.alpha_composite(layer)
    img = grain(img, 2.0)
    return smooth(img)


def render_abstract():
    w, h = size_pair(1200, 1600)
    img = background(w, h, glow_y=0.35, glow=0.2)
    rng = np.random.default_rng(4)
    blobs = Image.new("RGBA", img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(blobs)
    specs = [
        (0.32, 0.30, 0.42, (0, 223, 162, 90)),
        (0.72, 0.46, 0.34, (0, 150, 112, 70)),
        (0.46, 0.68, 0.46, (0, 90, 70, 110)),
        (0.22, 0.80, 0.26, (0, 223, 162, 40)),
    ]
    for px, py, pr, col in specs:
        d.ellipse((w * (px - pr / 2), h * (py - pr / 2),
                   w * (px + pr / 2), h * (py + pr / 2)), fill=col)
    blobs = blobs.filter(ImageFilter.GaussianBlur(s(60)))
    img.alpha_composite(blobs)
    # glass ribbons
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ld = ImageDraw.Draw(layer)
    for i in range(5):
        y0 = h * (0.18 + i * 0.14)
        pts = [(w * (0.02 + k * 0.16), y0 + math.sin(k * 1.3 + i) * h * 0.05)
               for k in range(8)]
        ld.line(pts, fill=(0, 223, 162, 22 + i * 4), width=s(3 + i), joint="curve")
    img.alpha_composite(layer.filter(ImageFilter.GaussianBlur(s(9))))
    img = grain(img, 2.4)
    return smooth(img)


def render_icon():
    n = 1024
    img = Image.new("RGBA", (n, n), OBSIDIAN + (255,))
    img.alpha_composite(radial((n, n), (0.5, 0.32), 0.55, EMERALD, 0.22))
    img.alpha_composite(radial((n, n), (0.1, 0.95), 0.5, DEEP_EMERALD, 0.35))

    def tmask(draw):
        draw.rounded_rectangle((int(n * 0.20), int(n * 0.22),
                                int(n * 0.80), int(n * 0.36)),
                               radius=int(n * 0.07), fill=255)
        draw.rounded_rectangle((int(n * 0.435), int(n * 0.30),
                                int(n * 0.565), int(n * 0.80)),
                               radius=int(n * 0.065), fill=255)

    m = mask_of(img.size, tmask)
    halo(img, m, EMERALD, 34, 0.9)
    fill(img, m, vgrad(img.size, [
        (0.15, (206, 214, 224)), (0.42, (128, 137, 148)),
        (0.72, (66, 73, 82)), (0.9, (36, 41, 48))]))
    # top specular on the bars
    hi = mask_of(img.size, lambda d: d.rounded_rectangle(
        (int(n * 0.20), int(n * 0.22), int(n * 0.80), int(n * 0.26)),
        radius=int(n * 0.02), fill=255))
    fill(img, hi, Image.new("RGBA", img.size, (255, 255, 255, 40)))
    # emerald underline accent
    acc = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ad = ImageDraw.Draw(acc)
    ad.rounded_rectangle((int(n * 0.24), int(n * 0.865), int(n * 0.76), int(n * 0.895)),
                         radius=int(n * 0.015), fill=EMERALD + (210,))
    img.alpha_composite(acc.filter(ImageFilter.GaussianBlur(6)))
    return img.filter(ImageFilter.GaussianBlur(0.4))


# --------------------------------------------------------------------------- #
# asset catalog
# --------------------------------------------------------------------------- #
def write_json(path, payload):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8") as fh:
        json.dump(payload, fh, indent=2)
        fh.write("\n")


def imageset(name, image, max_width, quality=87):
    folder = os.path.join(ASSETS, f"{name}.imageset")
    os.makedirs(folder, exist_ok=True)
    if image.width > max_width:
        ratio = max_width / image.width
        image = image.resize((max_width, int(image.height * ratio)), Image.LANCZOS)
    filename = f"{name}.jpg"
    image.convert("RGB").save(os.path.join(folder, filename), "JPEG",
                              quality=quality, optimize=True, progressive=True)
    write_json(os.path.join(folder, "Contents.json"), {
        "images": [
            {"filename": filename, "idiom": "universal", "scale": "1x"},
            {"idiom": "universal", "scale": "2x"},
            {"idiom": "universal", "scale": "3x"},
        ],
        "info": {"author": "xcode", "version": 1},
    })


def colorset(name, rgb, dark=None):
    folder = os.path.join(ASSETS, f"{name}.colorset")
    os.makedirs(folder, exist_ok=True)

    def comp(r, g, b):
        return {"color-space": "srgb",
                "components": {"alpha": "1.000", "blue": f"{b/255:.3f}",
                               "green": f"{g/255:.3f}", "red": f"{r/255:.3f}"}}

    payload = {
        "colors": [
            {"color": comp(*rgb), "idiom": "universal"},
        ],
        "info": {"author": "xcode", "version": 1},
    }
    if dark:
        payload["colors"].append({"appearances": [
            {"appearance": "luminosity", "value": "dark"}],
            "color": comp(*dark), "idiom": "universal"})
    write_json(os.path.join(folder, "Contents.json"), payload)


def build_catalog(hero, products, abstract, icon):
    os.makedirs(ASSETS, exist_ok=True)
    write_json(os.path.join(ASSETS, "Contents.json"),
               {"info": {"author": "xcode", "version": 1}})
    imageset("HeroObsidian", hero.resize((1200, 1500), Image.LANCZOS), 1100, 86)
    for pid, image in products.items():
        imageset(f"Product-{pid}", image, 900, 86)
    imageset("AbstractGlass", abstract, 900, 82)

    appicon = os.path.join(ASSETS, "AppIcon.appiconset")
    os.makedirs(appicon, exist_ok=True)
    icon.convert("RGB").save(os.path.join(appicon, "AppIcon-1024.png"), "PNG", optimize=True)
    write_json(os.path.join(appicon, "Contents.json"), {
        "images": [{"filename": "AppIcon-1024.png", "idiom": "universal",
                    "platform": "ios", "size": "1024x1024"}],
        "info": {"author": "xcode", "version": 1},
    })

    colorset("AccentColor", EMERALD)
    colorset("LaunchBackground", OBSIDIAN)
    colorset("Emerald", EMERALD)
    colorset("Obsidian", OBSIDIAN)


def main():
    os.makedirs(RAW, exist_ok=True)
    hero = render_hero()
    hero.save(os.path.join(RAW, "hero.png"))

    products = {}
    for pid in ("obsidian-x1", "vision-pro-x", "aura-watch",
                "core-one", "emerald-pods", "phantom"):
        image = render_product(pid)
        image.save(os.path.join(RAW, f"{pid}.png"))
        products[pid] = image

    abstract = render_abstract()
    abstract.save(os.path.join(RAW, "abstract-glass.png"))

    icon = render_icon()
    icon.save(os.path.join(RAW, "appicon.png"))

    build_catalog(hero, products, abstract, icon)
    print("rendered", len(products) + 3, "assets")


if __name__ == "__main__":
    main()
