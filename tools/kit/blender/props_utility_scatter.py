"""Detached hardware and utility debris."""

from math import cos, pi, sin, tau

from scatter_geometry import (
    BLACK,
    BRASS,
    CERAMIC,
    ENAMEL,
    PLASTIC,
    RUBBER,
    RUST,
    STEEL,
    WOOD,
    ZINC,
    connect,
    faces,
    prism,
    scatter,
    sheet,
    sweep,
)


def coil(p, mat, radius, wire, loops, c=(0, 0, 0), rise=0.018, tail=None):
    count = 16 * loops
    x, y, z = c
    points = [
        (
            x + (radius - 0.012 * i / count) * cos(tau * i / 16),
            y + wire + rise * i / count,
            z + (radius - 0.012 * i / count) * sin(tau * i / 16),
        )
        for i in range(count + 1)
    ]
    if tail:
        points += tail
    sweep(p, mat, points, wire, 6)
    return points[-1]


@scatter((0.42, 0.028, 0.34))
def coiled_extension_cord(p, rng):
    mat = "pbr_plastic_yellow"
    end = coil(
        p,
        mat,
        0.15,
        0.004,
        2,
        rise=0.020,
        tail=[(0.166, 0.017, 0.059), (0.201, 0.012, 0.097), (0.226, 0.012, 0.105)],
    )
    p.box(BLACK, (end[0] + 0.021, 0.012, end[2]), (0.045, 0.024, 0.03), 0.005)
    for x in (0.269, 0.277):
        p.box(BLACK, (x, 0.011, 0.101), (0.012, 0.007, 0.006), rot=(0, -12, 0))


@scatter((0.82, 0.081, 0.58), "medium")
def loose_hose_with_fittings(p, rng):
    points = [
        (-0.43, 0.023, 0.105),
        (-0.29, 0.026, -0.073),
        (-0.16, 0.027, -0.21),
        (0.08, 0.025, -0.24),
        (0.30, 0.025, -0.15),
        (0.36, 0.031, 0.008),
        (0.30, 0.035, 0.17),
        (0.12, 0.046, 0.25),
        (-0.06, 0.055, 0.20),
        (-0.10, 0.052, 0.098),
        (0.015, 0.050, 0.02),
        (0.20, 0.023, 0.044),
    ]
    ends = (points[0], points[-1])
    for i, inside in ((0, 1), (-1, -2)):
        end = points[i]
        points[i] = tuple(0.86 * x + 0.14 * y for x, y in zip(end, points[inside]))
    sweep(p, RUBBER, points, 0.021, 8)
    for a, b in zip((points[0], points[-1]), ends):
        p.tube(BRASS, a, b, 0.028, sides=8, ch=0.004, caps="b")


@scatter((0.17, 0.112, 0.17), surface="metal")
def detached_pipe_elbow(p, rng):
    def cross(t, r):
        return [
            (
                0.087 - (0.115 + r * cos(i * tau / 8)) * cos(t),
                0.055 + r * sin(i * tau / 8),
                0.087 - (0.115 + r * cos(i * tau / 8)) * sin(t),
            )
            for i in range(8)
        ]

    angles = [i * pi / 16 for i in range(9)]
    outer = [cross(t, 0.055 if i in (0, 1, 7, 8) else 0.046) for i, t in enumerate(angles)]
    inner = [cross(t, 0.035) for t in angles]
    polygons = connect(outer[0], inner[0])
    for i in range(8):
        polygons.extend(connect(outer[i + 1], outer[i]))
        polygons.extend(connect(inner[i], inner[i + 1]))
    polygons.extend(connect(inner[-1], outer[-1]))
    faces(p, RUST, polygons)


@scatter((0.19, 0.067, 0.12), surface="metal")
def bent_pipe_bracket(p, rng):
    pts = [
        (-0.096, 0.006, 0),
        (-0.065, 0.006, 0),
        (-0.053, 0.025, 0),
        (-0.029, 0.051, 0),
        (0, 0.063, 0),
        (0.033, 0.044, 0.011),
        (0.052, 0.026, 0.027),
        (0.087, 0.013, 0.062),
    ]
    vertices = [(x, y, z + dz) for x, y, z in pts for dz in (-0.027, 0.027)]
    sheet(
        p,
        ZINC,
        vertices,
        [(2 * i, 2 * i + 1, 2 * i + 2) for i in range(7)]
        + [(2 * i + 1, 2 * i + 3, 2 * i + 2) for i in range(7)],
    )
    for x, y, z in (pts[0], pts[-1]):
        p.tube(RUST, (x + 0.007, y - 0.005, z), (x + 0.007, y + 0.008, z), 0.007, sides=6)


@scatter((0.99, 0.45, 0.60), "medium", surface="metal", boxes=(((0, 0.206, 0), (0.51, 0.412, 0.51)),))
def cable_spool_unwound(p, rng):
    for y in (0.025, 0.391):
        p.tube(WOOD, (0, y - 0.025, 0), (0, y + 0.025, 0), 0.286, sides=12, ch=0.008)
    p.tube(WOOD, (0, 0.027, 0), (0, 0.390, 0), 0.142, sides=12)
    p.tube(STEEL, (0, 0.416, 0), (0, 0.442, 0), 0.05, sides=8, ch=0.004)
    coil(
        p,
        BLACK,
        0.164,
        0.014,
        3,
        c=(0, 0.055, 0),
        rise=0.106,
        tail=[
            (0.245, 0.154, 0.065),
            (0.282, 0.044, 0.177),
            (0.38, 0.014, 0.212),
            (0.48, 0.014, 0.131),
            (0.64, 0.014, 0.141),
        ],
    )


@scatter((0.144, 0.028, 0.115), surface="metal")
def junction_box_cover(p, rng):
    p.shell(ZINC, ZINC, (0, 0.014, 0), (0.144, 0.028, 0.115), "+y", 0.006, ch=0.004)
    for x in (-0.052, 0.052):
        p.tube(RUST, (x, 0.007, 0.008), (x, 0.014, 0.008), 0.004, sides=6)


@scatter((0.61, 0.038, 0.21), "medium")
def broken_fluorescent_tube(p, rng):
    left = (-0.29, 0.017, -0.037)
    right = (0.32, 0.017, 0.05)
    for a, b in [(left, (-0.061, 0.017, -0.025)), (right, (0.139, 0.017, 0.045))]:
        direction = 1 if a[0] < b[0] else -1
        sleeve = (a[0] + direction * 0.024, a[1], a[2])
        p.tube(CERAMIC, sleeve, b, 0.016, sides=8, caps="")
        p.tube(ZINC, a, sleeve, 0.020, sides=8)
        for z in (-0.006, 0.006):
            p.tube(ZINC, (a[0] - direction * 0.009, a[1], a[2] + z), (a[0], a[1], a[2] + z), 0.0012, sides=5)
    for x, z in [(-0.1, 0.065), (-0.037, -0.127), (0.044, 0.04), (0.101, -0.05)]:
        prism(
            p,
            CERAMIC,
            [(x - 0.035, 0.002, z - 0.014), (x + 0.027, 0, z - 0.01), (x + 0.013, 0.011, z + 0.022)],
            0.003,
        )


@scatter((0.146, 0.045, 0.126))
def loose_socket_faceplate(p, rng):
    p.box(ENAMEL, (0, 0.025, 0), (0.144, 0.011, 0.086), 0.005)
    p.box(PLASTIC, (0, 0.012, -0.007), (0.087, 0.024, 0.052), 0.002)
    for x in (-0.034, 0.034):
        p.box(PLASTIC, (x, 0.035, 0), (0.047, 0.014, 0.047), 0.004)
        for z in (-0.009, 0.009):
            p.box(ENAMEL, (x, 0.043, z), (0.014, 0.0024, 0.005), 0.0008)
    sweep(p, PLASTIC, [(0.025, 0.010, -0.032), (0.04, 0.009, -0.049), (0.062, 0.006, -0.082)], 0.0025, 5)


@scatter((0.058, 0.022, 0.021), surface="metal")
def old_fuse_cartridge(p, rng):
    p.tube(CERAMIC, (-0.021, 0.011, 0), (0.021, 0.011, 0), 0.008, sides=8, caps="")
    for sign in (-1, 1):
        p.tube(BRASS, (sign * 0.017, 0.011, 0), (sign * 0.029, 0.011, 0), 0.011, sides=8, ch=0.001)


@scatter((0.68, 0.050, 0.26), "medium", surface="metal")
def rusted_chain_length(p, rng):
    for i in range(13):
        x = -0.31 + i * 0.050
        z = 0.095 * sin(i * 0.39)
        with p.at((x, 0.032 if i % 2 else 0.012, z), (i % 2 * 64, 8 * sin(i), 0)):
            points = [(0.036 * cos(j * tau / 10), 0, 0.020 * sin(j * tau / 10)) for j in range(10)]
            sweep(p, RUST, points, 0.006, 5, closed=True)


@scatter((0.056, 0.032, 0.093), surface="metal")
def loose_padlock(p, rng):
    p.box(BRASS, (0, 0.014, -0.023), (0.054, 0.028, 0.048), 0.004)
    sweep(
        p,
        STEEL,
        [
            (-0.02, 0.015, -0.006),
            (-0.02, 0.016, 0.026),
            (-0.012, 0.016, 0.040),
            (0.003, 0.016, 0.044),
            (0.017, 0.016, 0.036),
            (0.02, 0.017, 0.023),
        ],
        0.005,
        8,
    )
    p.box(STEEL, (0, 0.012, -0.048), (0.009, 0.007, 0.003), 0.001)


@scatter((0.046, 0.046, 0.135))
def doorstop_wedge(p, rng):
    p.extrude(
        RUBBER,
        [(-0.067, 0), (0.067, 0), (0.067, 0.042), (0.024, 0.041), (-0.067, 0.005)],
        0.046,
        axis="x",
        ch=0.002,
    )
    for z in (-0.004, 0.013, 0.031, 0.05):
        y = 0.042 - max(0, 0.024 - z) * 0.39
        p.box(RUBBER, (0, y, z), (0.038, 0.005, 0.004), 0.001, rot=(0, 0, 0))


@scatter((0.63, 0.075, 0.44), "medium", surface="metal")
def damaged_drain_grate(p, rng):
    for x in (-0.292, 0.292):
        p.box(RUST, (x, 0.020, 0), (0.034, 0.040, 0.45), 0.004)
    for z in (-0.207, 0.207):
        p.box(RUST, (0, 0.023, z), (0.556, 0.044, 0.028), 0.003)
    for i in range(8):
        x = -0.241 + 0.067 * i
        if i in (3, 4):
            sweep(p, RUST, [(x, 0.024, -0.2), (x, 0.025, -0.093), (x + 0.025, 0.071, -0.025)], 0.013, 6)
            sweep(p, RUST, [(x, 0.024, 0.2), (x - 0.012, 0.026, 0.09)], 0.013, 6)
        else:
            p.box(RUST, (x, 0.022, 0), (0.025, 0.041, 0.411), 0.003)
    p.box(RUST, (0, 0.016, 0.09), (0.562, 0.025, 0.017), 0.003)


@scatter((0.65, 0.063, 0.65), "medium", surface="metal")
def loose_manhole_cover(p, rng):
    p.tube(RUST, (0, 0, 0), (0, 0.048, 0), 0.325, sides=14, ch=0.008)
    p.tube(RUST, (0, 0.045, 0), (0, 0.054, 0), 0.270, sides=14, ch=0.002)
    for x in range(-3, 4):
        for z in range(-3, 4):
            if x * x + z * z < 11 and not (z == 0 and abs(x) >= 2):
                p.box(RUST, (x * 0.068, 0.055, z * 0.068), (0.058, 0.012, 0.013), 0.002, rot=(0, 45, 0))
    for x in (-0.192, 0.192):
        p.box(STEEL, (x, 0.060, 0), (0.057, 0.008, 0.024), 0.002)
