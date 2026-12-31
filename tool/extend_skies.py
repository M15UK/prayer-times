"""Paints the sky above each painting behind the Times tab, for the Qibla
tab, which looks up past the painting's top.

Every painting NAME.jpg gets a NAME_sky.jpg, as wide as it and square: its
foot carries on the painting's top row, the painting's colours deepen upwards
at the rate they already do there, and its stars are copies of painted ones.

    python3 tool/extend_skies.py

Needs Pillow, NumPy and SciPy. Run it again after adding a painting, with the
name added to PAINTINGS. The same paintings always give the same skies.
"""

from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

BACKGROUNDS = Path(__file__).parent.parent / "assets" / "backgrounds"

# Each painting, and whose stars its sky gets: Valley's own are too faint to
# see, and Al Ghat has none.
PAINTINGS = {
    "valley": "riyadh",
    "riyadh": "riyadh",
    "al_ghat": "al_ghat_road",
    "al_ghat_road": "al_ghat_road",
}

# The rows at a painting's top that show how its colours change upwards.
TOP_ROWS = 200
# How soon the colours settle further up, as a share of the width.
SETTLING = 0.45
# How much brighter than the sky around it a star is (the faintest painted ones
# are left out), and half a star's box.
STAR_LIGHT = 40
STAR_REACH = 7
STARS = 24
# The least room between two stars, as a share of the width.
STAR_ROOM = 0.11
# The paintings' own fine grain, which keeps a smooth sky free of bands.
GRAIN = 0.5
QUALITY = 92


def read(name: str) -> np.ndarray:
    return np.asarray(Image.open(BACKGROUNDS / f"{name}.jpg").convert("RGB"), float)


def star_shapes(painting: np.ndarray) -> list[np.ndarray]:
    """The light of each star in the painting's top fifth, without its sky."""
    sky = painting[: len(painting) // 5]
    light = sky - ndimage.median_filter(sky, size=(15, 15, 1))
    marks, _ = ndimage.label(light.mean(2) > STAR_LIGHT, np.ones((3, 3)))
    shapes = []
    for rows, columns in ndimage.find_objects(marks):
        y = (rows.start + rows.stop) // 2
        x = (columns.start + columns.stop) // 2
        shape = light[
            max(y - STAR_REACH, 0) : y + STAR_REACH + 1,
            max(x - STAR_REACH, 0) : x + STAR_REACH + 1,
        ]
        if shape.shape[:2] == (2 * STAR_REACH + 1,) * 2:
            shapes.append(np.clip(shape, 0, None))
    return shapes


def star_places(size: int, chance: np.random.Generator) -> list[tuple[int, int]]:
    """Scattered, never two close together, clear of the picture's edges."""
    places: list[tuple[int, int]] = []
    edge = 2 * STAR_REACH
    while len(places) < STARS:
        y, x = chance.integers(edge, size - edge, 2)
        if all(np.hypot(y - v, x - u) > STAR_ROOM * size for v, u in places):
            places.append((int(y), int(x)))
    return places


def sky_above(painting: np.ndarray, stars: list[np.ndarray], seed: int) -> np.ndarray:
    size = painting.shape[1]
    top = ndimage.median_filter(painting[:TOP_ROWS], size=(9, 9, 1))
    top = ndimage.gaussian_filter1d(top, size / 20, axis=1)
    # A straight line through each column's top rows, as each colour's value
    # at the painting's edge and its change per row.
    rows = np.arange(TOP_ROWS)
    line = np.polyfit(rows, top.reshape(TOP_ROWS, -1), 1)
    change, edge = line.reshape(2, size, 3)
    up = np.arange(size, 0, -1)[:, None, None]
    settling = SETTLING * size
    left = np.exp(-up / settling)
    # One change for the whole width, and an evening out from side to side:
    # columns left to themselves drift apart into upright stripes.
    even = edge.mean(0)
    sky = even + (edge - even) * left - change.mean(0) * settling * (1 - left)
    chance = np.random.default_rng(seed)
    sky = sky + chance.normal(0, GRAIN, sky.shape[:2])[..., None]
    for index, (y, x) in enumerate(star_places(size, chance)):
        shape = stars[index % len(stars)][:: chance.choice((-1, 1))]
        box = np.s_[
            y - STAR_REACH : y + STAR_REACH + 1, x - STAR_REACH : x + STAR_REACH + 1
        ]
        sky[box] += shape
    return np.clip(sky.round(), 0, 255).astype(np.uint8)


def main() -> None:
    for seed, (name, stars_from) in enumerate(PAINTINGS.items()):
        sky = sky_above(read(name), star_shapes(read(stars_from)), seed)
        Image.fromarray(sky).save(
            BACKGROUNDS / f"{name}_sky.jpg", quality=QUALITY, optimize=True
        )


if __name__ == "__main__":
    main()
