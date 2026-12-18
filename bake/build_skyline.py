"""Night skyline for the parallax layer behind windows, both styles.

Seeded and procedural, so it obeys D9 (regenerable from this file). In the
layered plan this is the layer where an AI-generated image would also be
fine, because nothing has to join up except the left and right edges; this
placeholder is generated here so the test needs no image-model account.

Output: art/kit/skyline_smooth.png, art/kit/skyline_pixel.png (480x200,
tiles horizontally).
"""
import os
import random

from PIL import Image, ImageDraw, ImageFilter

from build_kit_atlas import to_pixel

W, H = 480, 200
SEED = 1982
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "art", "kit")


def hexc(h, a=255):
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(4))


def towers(rng, draw, base_y, min_h, max_h, colour, lit, lit_odds, sign_odds):
    x = -20
    signs = []
    while x < W + 20:
        w = rng.randint(18, 46)
        h = rng.randint(min_h, max_h)
        top = base_y - h
        for dx in (0, W, -W):   # draw wrapped copies so the edges tile
            draw.rectangle([x + dx, top, x + dx + w, H], fill=colour)
            if rng.random() < 0.3:  # stepped roof / mast
                draw.rectangle([x + dx + w // 3, top - 8, x + dx + w // 3 + 3, top], fill=colour)
        for wy in range(top + 4, H - 4, 5):
            for wx in range(x + 3, x + w - 3, 4):
                if rng.random() < lit_odds:
                    c = rng.choice(lit)
                    for dx in (0, W, -W):
                        draw.rectangle([wx + dx, wy, wx + dx + 1, wy + 1], fill=c)
        if rng.random() < sign_odds:
            signs.append((x + 2, top + rng.randint(8, 30)))
        x += w + rng.randint(-4, 6)
    return signs


def build():
    rng = random.Random(SEED)
    img = Image.new("RGBA", (W, H))
    sky = ImageDraw.Draw(img)
    top, mid, glow = hexc("0B0C14"), hexc("161826"), hexc("3A2A22")
    for y in range(H):
        t = y / H
        c = lerp(top, mid, min(t * 1.6, 1.0)) if t < 0.62 else lerp(mid, glow, (t - 0.62) / 0.38)
        sky.line([(0, y), (W, y)], fill=c)

    far = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    towers(rng, ImageDraw.Draw(far), 190, 60, 130, hexc("23243A"),
           [hexc("6B573D"), hexc("1E5A6B")], 0.06, 0.0)
    far = far.filter(ImageFilter.GaussianBlur(0.8))   # haze
    img.alpha_composite(far)

    near = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    nd = ImageDraw.Draw(near)
    signs = towers(rng, nd, 205, 30, 95, hexc("161826"),
                   [hexc("F2B866"), hexc("F2B866"), hexc("3FC6D6"), hexc("FFE9C2")], 0.08, 0.35)
    for sx, sy in signs:
        cyan = rng.random() < 0.6
        c = hexc("3FC6D6") if cyan else hexc("F2B866")
        hgt = rng.randint(14, 26)
        for dx in (0, W, -W):
            nd.rectangle([sx + dx, sy, sx + dx + 4, sy + hgt], fill=hexc("0B0C14"))
            for k in range(sy + 2, sy + hgt - 1, 4):   # vertical sign letters
                nd.rectangle([sx + dx + 1, k, sx + dx + 3, k + 2], fill=c)
    img.alpha_composite(near)

    # Glow bloom around lights in the smooth version only.
    glow_layer = near.filter(ImageFilter.GaussianBlur(3))
    smooth = img.copy()
    smooth.alpha_composite(Image.blend(Image.new("RGBA", (W, H), (0, 0, 0, 0)), glow_layer, 0.35))
    smooth.alpha_composite(near)
    smooth.save(os.path.join(OUT, "skyline_smooth.png"))
    to_pixel(img).save(os.path.join(OUT, "skyline_pixel.png"))
    print("skyline: wrote skyline_smooth.png, skyline_pixel.png %dx%d" % (W, H))


if __name__ == "__main__":
    build()
