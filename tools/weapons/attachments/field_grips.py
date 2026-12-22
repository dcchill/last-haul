"""Blender 4.3 / bpy. Build the two fictional exterior props into a review tree.

Run from the repository root with an absolute external output directory.
The editable sections use the same art frame as exterior_art, not the
authoring frame of the two supplied assemblies. No gameplay metadata changes.
"""
import shutil
import sys
from pathlib import Path

import exterior_art as art


def sculpt(para):
    art.group = "Accessory"
    # The two receiver paintings have slightly different origins and slopes.
    dx, dy, dz = (.45, 2.4, -3.4) if para else (1.35, 0, 0)

    def at(x, y, z):
        return x + dx, y + dy, z + dz

    def skin(material, sections, intensity=1):
        rings = [[at(x, y, z + center) for x, z in art.rounded(width, depth, radius, 7)]
                 for y, center, width, depth, radius in sections]
        art.emit(material, art.loft(rings), shade=intensity)

    # Shoulder with a narrow rolled return and two recessed side strips.
    skin(art.M, [
        (-1, -3, 35, 66, 4), (-1.8, -3, 37, 68, 4.5),
        (-3, -3, 38, 69, 5), (-13, -3, 38, 69, 5),
        (-15, -3, 36, 67, 5), (-16, -3, 33, 64, 5),
    ])
    for sign in (-1, 1):
        art.box(art.R, at(sign * 18.9, -8.3, -3), (1, 8.8, 62), 4, .28, 0, .65)
        for z in (-28, 22):
            art.rivet(*at(sign * 19.4, -8.3, z), 2.45)
    skin(art.P, [
        (-15, -3, 33, 62, 8), (-17, -3, 34, 62, 8),
        (-20, -3, 33, 58, 9), (-24, -2, 29, 50, 11),
        (-28, -1, 27, 44, 12), (-31, -.5, 27, 42, 12),
        (-32, -.5, 26, 41, 12),
    ])
    # The cross section narrows above the soft overmould and flares at
    # the heel. Shallow grooves break highlights only over the handled band.
    section = [
        (-31, -.5, 25.5, 40, 12), (-33, -.4, 26, 40, 12),
        (-38, 0, 26, 38, 12), (-44, .6, 25.6, 36, 12),
        (-50, 1.4, 25.6, 35.5, 12), (-55, 2, 26, 36, 12),
        (-58, 2.3, 26, 37, 12),
    ]
    for i in range(8 if para else 6):
        step = 5 if para else 6.5
        y = -59 - step * i
        z = 2.5 + .125 * (-59 - y)
        width = 26.5 + i * .32
        depth = 37 + 1.1 * art.cos(i * 1.1)
        for offset, relief in [(0, -.42), (.7, .45), (1.5, .85), (step - 1, .25)]:
            section.append((y - offset, z + offset * .125, width + relief, depth + relief, 12))
    skin(art.R, section + [
        (-100, 7.6, 30, 39, 12.8), (-103, 8, 30.5, 40, 13),
        (-104, 8, 30, 39, 13), (-105, 8, 28, 37, 12),
    ], 1.25)
    skin(art.P, [
        (-104.5, 8, 28, 37, 12), (-105.2, 8, 30, 39, 13),
        (-106, 8, 30.6, 39.6, 13), (-109, 8, 30.6, 39.6, 13),
        (-111, 8, 29, 38, 12), (-112, 8, 26, 35, 11),
    ])
    # A pressed oval on each side, with a short, rubbed mould line.
    for sign in (-1, 1):
        art.disc(art.P, at(12.6 * sign, -44, 1), 8.3, 1.6, shade=.95)
        art.disc(art.R, at(13.4 * sign, -44, 1), 6.7, .55, shade=.72)
        for i in (-1, 0, 1):
            art.box(art.P, at(13.8 * sign, -44 + i * 2.4, 1),
                    (.6, 1.1, 8 - abs(i) * 2), .48, .12, 0)


if __name__ == "__main__":
    root = Path(sys.argv[-1]).resolve()
    if root.is_relative_to(Path.cwd()) or not Path(sys.argv[-1]).is_absolute():
        raise SystemExit("Use an absolute review folder outside the project")
    textures = root / art.TILES
    textures.mkdir(exist_ok=True, parents=True)
    for tile in art.TILES.glob("casting_*.png"):
        shutil.copyfile(tile, textures / tile.name)
    art.TILES = textures
    for name in ("m249", "m249_para"):
        target = root / art.ROOT / name / "grip.glb"
        target.parent.mkdir(exist_ok=True, parents=True)
        sculpt(name == "m249_para")
        art.write(target)
