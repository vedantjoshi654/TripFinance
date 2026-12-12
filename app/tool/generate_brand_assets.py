"""Generates the Tour Expense Tracker launcher and splash artwork.

Run from the app directory:
    python tool/generate_brand_assets.py
"""

from __future__ import annotations

import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[1]
BRAND = ROOT / "assets" / "branding"
BRAND.mkdir(parents=True, exist_ok=True)

SIZE = 2048
SCALE = 2
W = SIZE * SCALE


def lerp(a: int, b: int, t: float) -> int:
    return int(round(a + (b - a) * t))


def mix(c1: tuple[int, int, int], c2: tuple[int, int, int], t: float) -> tuple[int, int, int]:
    return tuple(lerp(c1[i], c2[i], t) for i in range(3))


def gradient_background(size: int) -> Image.Image:
    small = 192
    img = Image.new("RGB", (small, small))
    pixels = img.load()
    top = (8, 23, 42)
    bottom = (19, 88, 152)
    for y in range(small):
        for x in range(small):
            t = (x / (small - 1) * 0.45 + y / (small - 1) * 0.55)
            pixels[x, y] = mix(top, bottom, t)
    glow = Image.new("L", (small, small), 0)
    glow_draw = ImageDraw.Draw(glow)
    cx, cy, radius = 0.76 * small, 0.19 * small, 0.52 * small
    steps = 24
    for i in range(steps, 0, -1):
        alpha = int(54 * (i / steps) ** 2.1)
        r = radius * i / steps
        glow_draw.ellipse((cx - r, cy - r, cx + r, cy + r), fill=alpha)
    mint = Image.new("RGB", (small, small), (59, 227, 180))
    img = Image.composite(mint, img, glow.filter(ImageFilter.GaussianBlur(9)))
    return img.resize((size, size), Image.Resampling.BICUBIC)


def rounded_mask(size: int, radius: int) -> Image.Image:
    mask = Image.new("L", (size, size), 0)
    draw = ImageDraw.Draw(mask)
    draw.rounded_rectangle((0, 0, size - 1, size - 1), radius=radius, fill=255)
    return mask


def bezier(p0, p1, p2, p3, t):
    u = 1 - t
    return (
        u**3 * p0[0] + 3 * u**2 * t * p1[0] + 3 * u * t**2 * p2[0] + t**3 * p3[0],
        u**3 * p0[1] + 3 * u**2 * t * p1[1] + 3 * u * t**2 * p2[1] + t**3 * p3[1],
    )


def draw_route(layer: Image.Image, scale: int, alpha: int = 118) -> None:
    draw = ImageDraw.Draw(layer)
    p0 = (560 * scale, 1630 * scale)
    p1 = (690 * scale, 1160 * scale)
    p2 = (980 * scale, 1210 * scale)
    p3 = (1280 * scale, 770 * scale)
    count = 60
    for i in range(count):
        if i % 2 == 0:
            continue
        t = i / (count - 1)
        x, y = bezier(p0, p1, p2, p3, t)
        radius = (7 + 9 * math.sin(math.pi * t)) * scale
        draw.ellipse(
            (x - radius, y - radius, x + radius, y + radius),
            fill=(217, 239, 255, alpha),
        )


def draw_route_shadow(layer: Image.Image, scale: int) -> None:
    draw = ImageDraw.Draw(layer)
    p0 = (560 * scale, 1630 * scale)
    p1 = (690 * scale, 1160 * scale)
    p2 = (980 * scale, 1210 * scale)
    p3 = (1280 * scale, 770 * scale)
    count = 60
    for i in range(count):
        if i % 2 == 0:
            continue
        t = i / (count - 1)
        x, y = bezier(p0, p1, p2, p3, t)
        radius = (7 + 9 * math.sin(math.pi * t)) * scale
        draw.ellipse(
            (x - radius + 7 * scale, y - radius + 9 * scale,
             x + radius + 7 * scale, y + radius + 9 * scale),
            fill=(2, 12, 24, 42),
        )


def plane_layer(scale: int) -> Image.Image:
    base = 700 * scale
    plane = Image.new("RGBA", (base, base), (0, 0, 0, 0))
    draw = ImageDraw.Draw(plane)
    ox, oy = 90 * scale, 170 * scale
    nose = (ox + 480 * scale, oy + 10 * scale)
    tail_top = (ox + 0, oy + 135 * scale)
    fold = (ox + 238 * scale, oy + 168 * scale)
    tail_bottom = (ox + 195 * scale, oy + 320 * scale)
    # soft shadow under the plane
    shadow = Image.new("RGBA", plane.size, (0, 0, 0, 0))
    sdraw = ImageDraw.Draw(shadow)
    sdraw.polygon(
        [
            (nose[0] + 16 * scale, nose[1] + 28 * scale),
            (tail_top[0] + 16 * scale, tail_top[1] + 28 * scale),
            (tail_bottom[0] + 16 * scale, tail_bottom[1] + 28 * scale),
        ],
        fill=(2, 12, 24, 70),
    )
    shadow = shadow.filter(ImageFilter.GaussianBlur(12 * scale))
    plane.alpha_composite(shadow)
    # upper wing
    draw.polygon([nose, tail_top, fold], fill=(255, 255, 255, 255))
    # lower folded wing
    draw.polygon([nose, fold, tail_bottom], fill=(205, 230, 252, 255))
    # crease highlight
    draw.line([fold, nose], fill=(255, 255, 255, 255), width=max(2, 2 * scale))
    return plane.rotate(-24, resample=Image.Resampling.BICUBIC, expand=True)


def draw_coin(layer: Image.Image, scale: int) -> None:
    draw = ImageDraw.Draw(layer)
    cx, cy = 1475 * scale, 665 * scale
    outer = 202 * scale
    draw.ellipse(
        (cx - outer, cy - outer + 16 * scale, cx + outer, cy + outer + 16 * scale),
        fill=(2, 12, 24, 48),
    )
    draw.ellipse(
        (cx - outer, cy - outer, cx + outer, cy + outer),
        fill=(57, 224, 178, 255),
    )
    inner = 154 * scale
    draw.ellipse(
        (cx - inner, cy - inner, cx + inner, cy + inner),
        fill=(10, 40, 63, 255),
    )
    # small highlight arc on the coin ring
    draw.arc(
        (cx - outer + 10 * scale, cy - outer + 10 * scale,
         cx + outer - 10 * scale, cy + outer - 10 * scale),
        start=198, end=318, fill=(185, 255, 236, 210), width=8 * scale,
    )

    font_path = ROOT / "assets" / "fonts" / "InterDisplay-Bold.ttf"
    font = ImageFont.truetype(str(font_path), 212 * scale)
    text = "₹"
    bbox = draw.textbbox((0, 0), text, font=font)
    tw = bbox[2] - bbox[0]
    th = bbox[3] - bbox[1]
    draw.text(
        (cx - tw / 2 - bbox[0], cy - th / 2 - bbox[1] - 4 * scale),
        text,
        font=font,
        fill=(255, 255, 255, 255),
    )


def emblem(scale: int) -> Image.Image:
    layer = Image.new("RGBA", (SIZE * scale, SIZE * scale), (0, 0, 0, 0))
    draw_route_shadow(layer, scale)
    draw_route(layer, scale)
    draw_coin(layer, scale)
    plane = plane_layer(scale)
    # place the plane over the beginning of the route
    layer.alpha_composite(plane, (520 * scale, 1180 * scale))
    return layer


def build_icon() -> Image.Image:
    bg = gradient_background(W).convert("RGBA")
    # faint concentric travel ring for depth
    ring = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    rdraw = ImageDraw.Draw(ring)
    rdraw.ellipse(
        (300 * SCALE, 300 * SCALE, 1760 * SCALE, 1760 * SCALE),
        outline=(255, 255, 255, 18),
        width=3 * SCALE,
    )
    rdraw.ellipse(
        (420 * SCALE, 420 * SCALE, 1640 * SCALE, 1640 * SCALE),
        outline=(255, 255, 255, 12),
        width=2 * SCALE,
    )
    bg.alpha_composite(ring)
    bg.alpha_composite(emblem(SCALE))
    mask = rounded_mask(W, 450 * SCALE)
    out = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    out.paste(bg, (0, 0), mask)
    return out.resize((SIZE, SIZE), Image.Resampling.LANCZOS)


def build_splash() -> Image.Image:
    layer = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    layer.alpha_composite(emblem(SCALE))
    return layer.resize((SIZE, SIZE), Image.Resampling.LANCZOS)


def main() -> None:
    icon = build_icon()
    icon.save(BRAND / "app-icon.png")
    splash = build_splash()
    splash.save(BRAND / "splash-emblem.png")
    # A square, opaque copy is convenient for stores and README previews.
    store = Image.new("RGB", (SIZE, SIZE), (8, 23, 42))
    store.paste(icon, (0, 0), icon)
    store.save(BRAND / "app-icon-store.png")
    print("Wrote", BRAND / "app-icon.png")
    print("Wrote", BRAND / "app-icon-store.png")
    print("Wrote", BRAND / "splash-emblem.png")


if __name__ == "__main__":
    main()
