"""Makes the paper and card textures. They tile without visible seams.

Needs numpy, scipy and Pillow. Run from the project folder.
"""
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, map_coordinates

N = 768
rng = np.random.default_rng(1692)


def cloud(sigma, seed_scale=1.0):
    x = gaussian_filter(rng.standard_normal((N, N)) * seed_scale, sigma, mode="wrap")
    return (x - x.mean()) / x.std()


def fibres(count, length, width):
    layer = np.zeros((N, N))
    for _ in range(count):
        x, y, a = rng.uniform(0, N), rng.uniform(0, N), rng.uniform(0, np.pi)
        bend, dark = rng.normal(0, 0.03), rng.uniform(0.3, 1)
        for _ in range(int(rng.uniform(0.4, 1) * length)):
            layer[int(y) % N, int(x) % N] += dark
            x, y, a = x + np.cos(a), y + np.sin(a), a + bend
    return gaussian_filter(layer, width, mode="wrap")


def shade(value, stops):
    value = np.clip(value, 0, 1)[..., None]
    out, last = np.zeros((N, N, 3)), len(stops) - 1
    for i in range(last):
        low, high = np.array(stops[i], float), np.array(stops[i + 1], float)
        t = np.clip(value * last - i, 0, 1)
        out = np.where(value * last >= i, low + (high - low) * t, out)
    return out


def save(name, rgb, quality):
    Image.fromarray(np.clip(rgb + rng.normal(0, 0.6, rgb.shape), 0, 255).astype("uint8")).save(
        f"assets/textures/{name}.webp", quality=quality, method=6
    )


# Parchment: broad blotches, foxing spots, pulp fibres and a fine tooth.
blotch = 0.55 * cloud(70) + 0.3 * cloud(26) + 0.18 * cloud(9)
spots = np.clip(cloud(6) - 2.2, 0, None) * np.clip(cloud(60) + 0.6, 0, None)
pulp = fibres(1500, 46, 0.55)
tooth = 0.6 * cloud(0.8) + 0.4 * cloud(2)
tone = 0.66 + 0.085 * blotch + 0.016 * tooth - 0.10 * pulp - 0.09 * gaussian_filter(spots, 2.2, mode="wrap")
save("parchment", shade(tone, [(120, 88, 48), (190, 158, 106), (226, 205, 160), (240, 226, 192)]), 82)

# Black card: near-black stock with scuffs where the ink has worn through.
wear = 0.5 * cloud(40) + 0.3 * cloud(10)
scuffs = np.clip(cloud(1.1) - 2.5, 0, None) * np.clip(cloud(34) - 0.2, 0, None)
scratches = fibres(70, 150, 0.4) * np.clip(cloud(50) + 0.2, 0, None)
tone = 0.30 + 0.075 * wear + 0.028 * tooth + 0.30 * scuffs + 0.10 * scratches
save("card", shade(tone, [(8, 7, 6), (22, 19, 17), (46, 40, 35), (120, 104, 86)]), 84)

for name in ("parchment", "card"):
    im = Image.open(f"assets/textures/{name}.webp").convert("RGB")
    tiled = Image.new("RGB", (N * 2, N * 2))
    for i in range(4):
        tiled.paste(im, ((i % 2) * N, (i // 2) * N))
    tiled.resize((700, 700)).save(f"/tmp/{name}-tiled.png")
