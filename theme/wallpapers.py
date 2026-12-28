#!/usr/bin/env python3
"""Renders the wallpapers, each for day and for night: wallpapers.py OUTPUT_DIR [WIDTH]  ->  <Name>-day.png, <Name>-night.png
Sheets of silk under a moon: every sheet has a lit edge that faces the moon, and leaves a soft shadow on the one behind it."""
import os, sys
from concurrent.futures import ProcessPoolExecutor

import numpy as np
from PIL import Image

W = int(sys.argv[2]) if len(sys.argv) > 2 else 3840
H = W * 9 // 16
MOON = (1.22, .335, .135)                       # x, y, radius, in screen heights
# sky from top to horizon | sheets far to near | light on the edges, moon in the middle and at its rim | stars
SETS = {
    "Orelune": dict(
        day=(("7fb0ea", "b9d6f6", "f6ead9"), ("d5e4fa", "b3cef5", "8fb5ee", "6d9be3", "4f7fd2", "3863b8", "284c98"), ("fff4e0", "ffffff", "fff3dc"), 0),
        night=(("040817", "0c1f45", "35639b"), ("3e6aa6", "2b5291", "1f3f7c", "162f65", "0f224e", "0a1737", "060d22"), ("ffd9a0", "fff6df", "eebd68"), 1)),
    "Lagoon": dict(
        day=(("6fc3cf", "b5e3e2", "f7f1dc"), ("cfeee8", "a3dcd6", "76c6c2", "4dabaa", "318e91", "207277", "15575d"), ("fffbe8", "ffffff", "f4fbef"), 0),
        night=(("020c11", "07303a", "2b7a78"), ("2f807c", "1f6769", "155157", "0e3e46", "092d35", "061e25", "031116"), ("c8ffe6", "f4fffa", "8fdcc4"), 1)),
    "Blossom": dict(
        day=(("e7a9c4", "f7d3d9", "fff0e0"), ("fbe0e0", "f5c0cc", "eb9bb4", "da779c", "bf5a88", "9c4474", "79335f"), ("fff5ea", "ffffff", "fff0e6"), 0),
        night=(("12050f", "3b1236", "a04a63"), ("a14f6c", "82375f", "662852", "4c1d43", "351433", "220c22", "130613"), ("ffcfb8", "fff3ea", "f3a58f"), 1)),
    "Graphite": dict(
        day=(("c9ced6", "e2e5ea", "f6f5f3"), ("eef0f3", "dadee4", "c3c8d0", "a9b0ba", "8f97a3", "757d8a", "5d6572"), ("ffffff", "ffffff", "f7f6f3"), 0),
        night=(("07080a", "15171b", "3a3e46"), ("454a53", "363a42", "2a2d34", "202328", "17191e", "101115", "08090b"), ("e8ecf4", "ffffff", "b9bfca"), 1)),
}


def rgb(code):
    return np.array([int(code[i:i + 2], 16) / 255 for i in (0, 2, 4)], np.float32)


def screen(picture, light, amount):
    return 1 - (1 - picture) * (1 - np.clip(amount, 0, 1)[..., None] * light)


def smooth(x):
    x = np.clip(x, 0, 1)
    return x * x * (3 - 2 * x)


def render(job):
    name, mode, folder = job
    sky, sheets, (edge, core, rim), stars = SETS[name][mode]
    rnd, sown = np.random.default_rng(7), np.random.default_rng(3)      # the same landscape in every colour, by day and by night
    x, y = np.meshgrid(np.arange(W, dtype=np.float32) / H, np.arange(H, dtype=np.float32) / H)
    edge, core, rim = rgb(edge), rgb(core), rgb(rim)
    night = mode == "night"

    t = np.clip(y / .78, 0, 1)[..., None]
    a, b, c = (rgb(s) for s in sky)
    picture = np.where(t < .5, a + (b - a) * smooth(t * 2), b + (c - b) * smooth(t * 2 - 1))

    mx, my, mr = MOON
    far = np.hypot(x - mx, y - my)
    if stars:
        for sx, sy, size, glow in zip(sown.uniform(0, W / H, 130), .62 * sown.random(130) ** 1.3, sown.uniform(.0005, .0013, 130), sown.uniform(.15, .8, 130)):
            i, j, n = int(sx * H), int(sy * H), max(3, int(.008 * H))
            box = np.s_[max(0, j - n):j + n, max(0, i - n):i + n]
            picture[box] = screen(picture[box], core, glow * np.exp(-((x[box] - sx) ** 2 + (y[box] - sy) ** 2) / size ** 2))
    picture = screen(picture, edge, (.50 if night else .75) * np.exp(-np.clip(far - mr, 0, None) / .085) + (.20 if night else .35) * np.exp(-np.clip(far - mr, 0, None) / .34))
    ball = np.clip((mr - far) * H + .5, 0, 1)
    shade = np.clip(np.hypot(x - mx + .35 * mr, y - my + .4 * mr) / (1.75 * mr), 0, 1) ** 1.6
    seas = sum(k * np.exp(-((x - mx - p * mr) ** 2 + (y - my - q * mr) ** 2) / (s * mr) ** 2) for p, q, s, k in
               ((-.32, -.3, .34, 1), (.18, -.42, .24, .8), (.34, .12, .4, .9), (-.2, .42, .3, .7), (.02, .0, .28, .6)))
    face = core + (rim - core) * shade[..., None]
    face = face * (1 - (.13 if night else .06) * np.clip(seas, 0, 1)[..., None])
    picture += (face - picture) * ball[..., None]

    for i, colour in enumerate(sheets):
        near = i / (len(sheets) - 1)
        s = x[0]
        ridge, slope = np.full(W, .47 + .088 * i, np.float32), np.zeros(W, np.float32)
        side = 1 if i % 2 else -1
        for f, size in ((rnd.uniform(.9, 1.5), .088), (rnd.uniform(2, 3), .042), (rnd.uniform(3.6, 5), .012)):
            turn = rnd.uniform(0, 6.28)
            ridge += size * np.sin(f * s + turn)
            slope += size * f * np.cos(f * s + turn)
        ridge += side * .075 * (s - .89)
        slope += side * .075
        long = np.sqrt(1 + slope ** 2)
        down = (y - ridge) / long
        # The sheet's shadow on what lies behind it
        dark = np.zeros(3, np.float32) if night else rgb(sheets[min(i + 3, len(sheets) - 1)])
        picture += (dark - picture) * ((.42 if night else .30) * np.exp(-np.clip(-down, 0, None) / .05) * (down < .01))[..., None]
        # How much the edge faces the moon
        dx, dy = mx - s, my - ridge
        faces = np.clip((dx * slope - dy) / long / np.hypot(dx, dy), 0, 1) / (1 + 1.1 * np.hypot(dx, dy) ** 2)
        top = rgb(colour)
        deep = rgb(sheets[min(i + 2, len(sheets) - 1)]) * (.8 if night else .97)
        cloth = top + (deep - top) * smooth(np.clip(down, 0, None) / (.30 - .06 * near))[..., None]
        fold = np.sin(down * 21 + 3.2 * np.sin(1.7 * s + i * 1.9) + 1.3 * i)
        cloth = cloth * (1 + (.075 if night else .035) * (fold * smooth(down / .10) * smooth((.42 - down) / .3))[..., None])
        d = np.clip(down, 0, None)
        strength = (1 - .35 * near) * (1 if night else .95)
        cloth = screen(cloth, edge, faces * strength * (.85 * np.exp(-d / .0035) + .42 * np.exp(-d / .024) + .24 * np.exp(-d / .11)))
        cover = np.clip(down * long * H + .5, 0, 1)[..., None]
        picture = picture + (cloth - picture) * cover

    grain = np.random.default_rng(1).normal(0, .55 / 255, (H, W, 1)).astype(np.float32)      # keeps soft skies from showing bands
    Image.fromarray(np.clip((picture + grain) * 255 + .5, 0, 255).astype(np.uint8)).save(os.path.join(folder, f"{name}-{mode}.png"), compress_level=1)


if __name__ == "__main__":
    with ProcessPoolExecutor(4) as pool:        # shortcut: 4 at a time, about 2 GB of memory each at full size
        list(pool.map(render, [(name, mode, sys.argv[1]) for name in SETS for mode in ("day", "night")]))
