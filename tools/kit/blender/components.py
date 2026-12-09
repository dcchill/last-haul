"""
Shared components for original kit props (props.py): a carcass, doors, drawers, handles,
plinths and shelves, so related props are assembled from the same parts at the same
detail level and a fix in one part reaches every prop that uses it. Authoring frame as in
kitlib (x right, y up, z front, metres); `p` is a kitlib Part (usually `a.body`), `a` the
Asset (for parts and collision).

Damage is a state of a component, not a separate model: `door(..., state=)` draws a door
shut, ajar, hanging off its lower hinge or gone; `drawer(..., state=)` shut, pulled or gone.
Material wear (dirty, abandoned, rusted...) stays a runtime option (KitLib), so a variant
here only changes shape.
"""
import math

from mathutils import Vector


def handle(p, mat, c, length=0.13, vertical=True):
    """A bar pull on two stand-offs, 22 mm proud of the face it is centred on."""
    x, y, z = c
    if vertical:
        p.box(mat, (x, y, z + 0.018), (0.014, length, 0.012), 0.003)
        for s in (-1, 1):
            p.box(mat, (x, y + s * (length / 2 - 0.012), z + 0.006), (0.012, 0.012, 0.012), 0.002)
    else:
        p.box(mat, (x, y, z + 0.018), (length, 0.014, 0.012), 0.003)
        for s in (-1, 1):
            p.box(mat, (x + s * (length / 2 - 0.012), y, z + 0.006), (0.012, 0.012, 0.012), 0.002)


def carcass(a, mat, w, h, d, y0=0.0, back=True, top=True, sheet=0.018, ch=0.004, col=True):
    """Open-fronted sheet-metal box: two sides, bottom, top, back. Front face at z = d/2."""
    p = a.body
    cy = y0 + h / 2
    for x in (-w / 2 + sheet / 2, w / 2 - sheet / 2):
        p.box(mat, (x, cy, 0), (sheet, h, d), ch)
    p.box(mat, (0, y0 + sheet / 2, 0), (w - 2 * sheet - 0.002, sheet, d), ch)
    if top:
        p.box(mat, (0, y0 + h - sheet / 2, 0), (w - 2 * sheet - 0.002, sheet, d), ch)
    if back:
        p.box(mat, (0, cy, -d / 2 + 0.006), (w - 2 * sheet - 0.002, h - 2 * sheet - 0.002, 0.012))
    if col:
        a.col((0, cy, 0), (w, h, d))


def plinth(p, mat, w, d, h=0.08, inset=0.05):
    """A recessed toe kick under a carcass."""
    p.box(mat, (0, h / 2, -inset / 2), (w - 0.02, h, d - inset), 0.003)


def shelf(p, mat, w, d, y, sheet=0.016):
    p.box(mat, (0, y, 0), (w, sheet, d), 0.003)


def door(a, name, mat, hinge_x, side, w, h, y0, z, pull=None, state="shut", glass=None, swing=100):
    """A hinged door on the carcass front (z = front face). side -1 hinges on the left edge,
    +1 on the right. state: shut (a moving part), ajar, hanging (dropped off its top hinge,
    resting on the floor at an angle), gone (nothing drawn). glass: (frame width, glass key)
    for a glazed door. Returns the part, or None when gone."""
    if state == "gone":
        return None
    thick = 0.022
    part = a.part(name, (hinge_x, y0, z))
    if state == "shut":
        part.swing((0, 1, 0), -side * swing)
        pose = None
    elif state == "ajar":
        pose = ((hinge_x, 0, z), (0, -side * 38, 0))
    else:  # hanging
        pose = ((hinge_x, 0, z), (0, -side * 70, 0))
    cx = hinge_x - side * w / 2

    def draw():
        if glass:
            frame, key = glass
            for x in (hinge_x - side * frame / 2, hinge_x - side * (w - frame / 2)):
                part.box(mat, (x, y0 + h / 2, z + thick / 2), (frame, h, thick), 0.003)
            for y in (y0 + frame / 2, y0 + h - frame / 2):
                part.box(mat, (cx, y, z + thick / 2), (w - 2 * frame - 0.002, frame, thick), 0.003)
            gx0, gx1 = sorted((hinge_x - side * frame, hinge_x - side * (w - frame)))
            part.quad(key, [(gx0, y0 + frame, z + thick / 2), (gx1, y0 + frame, z + thick / 2),
                            (gx1, y0 + h - frame, z + thick / 2), (gx0, y0 + h - frame, z + thick / 2)], (0, 0, 1))
        else:
            part.box(mat, (cx, y0 + h / 2, z + thick / 2), (w - 0.004, h, thick), 0.004)
        if pull:
            handle(part, pull, (hinge_x - side * (w - 0.05), y0 + h * 0.5, z + thick))

    if pose is None:
        draw()
    else:
        # Posed in place: drawn about the hinge, then turned. The hinge stays on the carcass
        # (ajar) or the door drops to the floor (hanging), so nothing floats.
        drop = -y0 + 0.004 if state == "hanging" else 0.0
        with part.at((pose[0][0], drop, pose[0][2]), pose[1]):
            with part.at((-pose[0][0], 0, -pose[0][2])):
                draw()
    return part


def drawer(a, name, mat, inner_mat, pull, w, h, y0, z, depth, state="shut", travel=None):
    """A drawer front with its box behind it. state: shut (a sliding part), pulled (drawn
    out by half its depth), gone (an empty slot, nothing drawn). Returns the part or None."""
    if state == "gone":
        return None
    part = a.part(name, (0, y0, z))
    out = 0.0
    if state == "shut":
        part.slide((0, 0, travel if travel is not None else depth * 0.7))
    else:
        out = depth * 0.5
    part.box(mat, (0, y0 + h / 2, z + 0.011 + out), (w - 0.006, h - 0.006, 0.022), 0.005)
    part.box(inner_mat, (0, y0 + h * 0.4, z - depth / 2 + out), (w - 0.04, h * 0.7, depth - 0.02), 0.003)
    handle(part, pull, (0, y0 + h * 0.62, z + 0.022 + out), length=min(0.2, w * 0.4), vertical=False)
    return part


# ------------------------------------------------------------ shared primitives

def lathe(p, mat, c, profile, sides=12, axis="y", mats=None):
    """A profile [(radius, height), ...] turned about an axis through `c`. Trace it
    anticlockwise in (radius right, height up): out along the bottom, up the outside, in
    over the rim, down the inside. mats(i) picks the material of segment i."""
    def pt(r, h, k):
        t = (k + 0.5) * math.tau / sides
        a, b = r * math.cos(t), r * math.sin(t)
        q = {"x": (h, a, b), "y": (a, h, b), "z": (a, b, h)}[axis]
        return (c[0] + q[0], c[1] + q[1], c[2] + q[2])
    faces = []
    for i in range(len(profile) - 1):
        (r0, h0), (r1, h1) = profile[i], profile[i + 1]
        if r0 == 0 and r1 == 0:
            continue
        m = mats(i) if mats else mat
        for k in range(sides):
            pts = [pt(r0, h0, k)]
            if r0 > 0:
                pts.append(pt(r0, h0, k + 1))
            if r1 > 0:
                pts.append(pt(r1, h1, k + 1))
            pts.append(pt(r1, h1, k))
            t = (k + 1) * math.tau / sides
            nr, nh = h1 - h0, r0 - r1
            a, b = nr * math.cos(t), nr * math.sin(t)
            hint = {"x": (nh, a, b), "y": (a, nh, b), "z": (a, b, nh)}[axis]
            faces.append((p._toward([Vector(q) for q in pts], Vector(hint)), m, 0.0))
    p._emit(faces)


def strut(p, mat, a, b, w, t, side=(1, 0, 0)):
    """A rectangular bar from a to b: `w` across towards `side`, `t` the other way."""
    a, b = Vector(a), Vector(b)
    ax = (b - a).normalized()
    u = Vector(side) - ax * ax.dot(Vector(side))
    if u.length < 1e-4:
        u = ax.orthogonal()
    u = u.normalized() * (w / 2)
    v = ax.cross(u).normalized() * (t / 2)
    ra = [a + u + v, a - u + v, a - u - v, a + u - v]
    rb = [q + (b - a) for q in ra]
    faces = [(p._toward(ra, -ax), mat, 0.0), (p._toward(rb, ax), mat, 0.0)]
    for i in range(4):
        j = (i + 1) % 4
        quad = [ra[i], ra[j], rb[j], rb[i]]
        faces.append((p._toward(quad, (ra[i] + ra[j]) / 2 - a), mat, 0.0))
    p._emit(faces)


def prism(p, mat, outline, y0, y1, ch=0.0):
    """A solid from a plan outline [(x, z), ...] between heights y0 and y1."""
    with p.at((0, (y0 + y1) / 2, 0), (90, 0, 0)):
        p.extrude(mat, outline, y1 - y0, ch=ch)


def caster(p, wheel, fork, x, z, r=0.05, sides=10):
    """A fixed caster: wheel (axle along x), two fork cheeks and a top plate at 2r + 0.02."""
    width = r * 0.7
    p.tube(wheel, (x - width / 2, r, z), (x + width / 2, r, z), r, sides=sides)
    for s in (-1, 1):
        p.box(fork, (x + s * (width / 2 + 0.004), r * 1.6, z), (0.006, r * 1.4, r * 0.7))
    p.box(fork, (x, r * 2.3 + 0.004, z), (width + 0.02, 0.012, r * 1.1))
    return r * 2.3 + 0.01
