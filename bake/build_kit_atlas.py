"""Pack the kit renders into tile atlases, in both styles of the style test.

Input  (from bake/kit_bake.tscn, 4x supersampled, gitignored):
  art/kit/raw/<piece>_color.png, <piece>_height.png, pieces.json
Output (committed build artifacts, D9: re-bake, never hand-edit):
  art/kit/kit_smooth.png  full colour, antialiased, soft alpha
  art/kit/kit_pixel.png   snapped to the 16-colour palette, ordered dither,
                          hard alpha
  art/kit/kit_normal.png  normal map shared by both (green = up)
  art/kit/kit_meta.json   where each piece sits in the atlas, in tiles

The normal map comes from the height pass: the bake camera looks straight at
every face, so geometry alone gives flat normals. Height edges become bevels,
plus a faint bump from the colour texture.
"""
import json
import os

from PIL import Image, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
RAW = os.path.join(HERE, "..", "art", "kit", "raw")
OUT = os.path.join(HERE, "..", "art", "kit")
ATLAS_W_TILES = 8

PALETTE = [
    "0B0C14", "161826", "23243A", "2F3044",
    "474A61", "6E7088", "A9A8B8",
    "3A2A22", "6B573D", "A87A4A",
    "F2B866", "FFE9C2",
    "1E5A6B", "3FC6D6", "D8FBFF",
    "E0384A",
]
PAL = [tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) for h in PALETTE]
BAYER4 = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]
DITHER = 10.0          # dither amplitude in 0..255 units; low keeps it subtle
BEVEL = 2.2            # how strongly height edges tilt the normal
BUMP = 0.6             # faint surface bump from colour luminance


def nearest(c):
    r, g, b = c
    return min(PAL, key=lambda p: (p[0] - r) ** 2 * 0.3 + (p[1] - g) ** 2 * 0.59 + (p[2] - b) ** 2 * 0.11)


def to_pixel(img):
    """Hard-pixel style: palette snap with a light ordered dither."""
    out = Image.new("RGBA", img.size)
    src = img.load()
    dst = out.load()
    for y in range(img.height):
        for x in range(img.width):
            r, g, b, a = src[x, y]
            if a < 128:
                dst[x, y] = (0, 0, 0, 0)
                continue
            d = (BAYER4[y % 4][x % 4] / 15.0 - 0.5) * DITHER
            c = nearest((r + d, g + d, b + d))
            dst[x, y] = (c[0], c[1], c[2], 255)
    return out


def normal_from_height(height, color, ss):
    """height: 4x 'L' image, 0..255 = 0..16 game px. Returns 1x RGBA normal."""
    h = height.filter(ImageFilter.GaussianBlur(ss * 0.35))
    lum = color.convert("L").filter(ImageFilter.GaussianBlur(ss * 0.5))
    w, hh = h.size
    hp = h.load()
    lp = lum.load()
    alpha = color.getchannel("A").load()
    big = Image.new("RGBA", (w, hh))
    bp = big.load()
    k = 16.0 / 255.0 * ss  # height units per game px, scaled to the 4x grid

    def H(x, y):
        x = min(max(x, 0), w - 1)
        y = min(max(y, 0), hh - 1)
        return hp[x, y] * k * BEVEL + lp[x, y] / 255.0 * BUMP * ss

    for y in range(hh):
        for x in range(w):
            dx = (H(x + 1, y) - H(x - 1, y)) * 0.5
            dy = (H(x, y + 1) - H(x, y - 1)) * 0.5
            # Image y runs down; green = up, so a rise toward +y faces up.
            nx, ny, nz = -dx, dy, 1.0
            m = (nx * nx + ny * ny + nz * nz) ** 0.5
            bp[x, y] = (int((nx / m * 0.5 + 0.5) * 255), int((ny / m * 0.5 + 0.5) * 255),
                        int((nz / m * 0.5 + 0.5) * 255), alpha[x, y])
    return big.resize((w // ss, hh // ss), Image.BOX)


def pack(pieces):
    """Shelf-pack pieces (tallest first) into an ATLAS_W_TILES-wide grid."""
    order = sorted(pieces, key=lambda n: (-pieces[n]["h"], -pieces[n]["w"], n))
    taken = set()
    place = {}
    for n in order:
        w, h = pieces[n]["w"], pieces[n]["h"]
        y = 0
        while n not in place:
            for x in range(ATLAS_W_TILES - w + 1):
                cells = {(x + i, y + j) for i in range(w) for j in range(h)}
                if not cells & taken:
                    taken |= cells
                    place[n] = {"x": x, "y": y, "w": w, "h": h}
                    break
            y += 1
    rows = max(p["y"] + p["h"] for p in place.values())
    return place, rows


def main():
    meta_in = json.load(open(os.path.join(RAW, "pieces.json")))
    tile, ss = meta_in["tile"], meta_in["supersample"]
    place, rows = pack(meta_in["pieces"])
    size = (ATLAS_W_TILES * tile, rows * tile)
    smooth = Image.new("RGBA", size, (0, 0, 0, 0))
    pixel = Image.new("RGBA", size, (0, 0, 0, 0))
    normal = Image.new("RGBA", size, (128, 128, 255, 0))
    for name, p in sorted(place.items()):
        col = Image.open(os.path.join(RAW, name + "_color.png")).convert("RGBA")
        hgt = Image.open(os.path.join(RAW, name + "_height.png")).convert("L")
        small = col.resize((col.width // ss, col.height // ss), Image.BOX)
        at = (p["x"] * tile, p["y"] * tile)
        smooth.alpha_composite(small, at)
        pixel.alpha_composite(to_pixel(small), at)
        normal.paste(normal_from_height(hgt, col, ss), at)
        print("atlas: %-9s %dx%d tiles at %d,%d" % (name, p["w"], p["h"], p["x"], p["y"]))
    smooth.save(os.path.join(OUT, "kit_smooth.png"))
    pixel.save(os.path.join(OUT, "kit_pixel.png"))
    normal.save(os.path.join(OUT, "kit_normal.png"))
    json.dump({"tile": tile, "atlas_tiles": [ATLAS_W_TILES, rows], "pieces": place},
              open(os.path.join(OUT, "kit_meta.json"), "w"), indent=2, sort_keys=True)
    print("atlas: wrote kit_smooth/pixel/normal.png %dx%d" % size)


if __name__ == "__main__":
    main()
