"""Layered physical surfaces. Each factory returns build(ctx) -> {color, rough, metal, height}.

Wear follows the geometry: `edge` is the convex rim of the mesh, `cav` its recesses, `up` faces
that collect dust and lose colour to the sun, `z` the splash zone above the ground. Numbers in
metres unless a comment says otherwise."""
import bpy
from .graph import Graph, S, lin


class Ctx:
    """Shared masks, built once per material and only when used."""

    def __init__(self, mat, asset, radius):
        self.g = Graph(mat.node_tree)
        self.asset = asset
        self.radius = radius
        g = self.g
        self.geo = g.node("ShaderNodeNewGeometry")
        self.o = S(g, self.geo.outputs["Position"])
        self.n = S(g, self.geo.outputs["Normal"])
        self.p = g.attr("pco")
        self.pid = g.attr("pid", "Fac")
        # Every part samples a different piece of the noise.
        off = g.vec(self.pid * 37.0, self.pid * 91.0, self.pid * 53.0)
        self.q = g.vmath("ADD", self.p, off)
        self._c = {}

    def _memo(self, key, fn):
        if key not in self._c:
            self._c[key] = fn()
        return self._c[key]

    def texel(self):
        """Pixels per metre of the final map; Asset.finish fills it in after packing."""
        def make():
            n = self.g.node("ShaderNodeValue")
            n.name = "TEXEL"
            n.outputs[0].default_value = 400.0
            return S(self.g, n.outputs[0])
        return self._memo("texel", make)

    def ao(self, dist, inside=False):
        g = self.g
        return self._memo(("ao", dist, inside), lambda: S(g, g.node(
            "ShaderNodeAmbientOcclusion", {"samples": 8, "inside": inside, "only_local": False},
            Distance=dist).outputs["AO"]))

    def bevel(self, r):
        g = self.g
        return self._memo(("bev", r), lambda: S(g, g.node(
            "ShaderNodeBevel", {"samples": 8}, Radius=r).outputs[0]))

    def edge(self, r=None, gain=1.0):
        """1 on convex edges within r, 0 on flats and in recesses."""
        g = self.g
        r = r or self.radius * 2.0
        true_n = S(g, self.geo.outputs["True Normal"])
        bend = g.vmath("DOT_PRODUCT", self.bevel(r), true_n).inv()
        return g.ss(bend * gain, 0.004, 0.075) * g.ss(self.ao(r * 4.0), 0.50, 0.80)

    def cav(self, d):
        return self.g.ss(self.ao(d), 0.92, 0.35)

    def up(self):
        return self.g.ss(self.g.xyz(self.n)[2], 0.35, 0.95)

    def z(self):
        return self.g.xyz(self.o)[2]

    def scratches(self, density=1.0, width=1.0):
        """Fine hairlines in several directions; 0..1."""
        g = self.g
        total = None
        for i, st in enumerate(((2.0, 60.0, 9.0), (46.0, 3.0, 17.0), (19.0, 37.0, 2.5))):
            v = g.vmath("ADD", self.q, (3.1 * i, 7.7 * i, 1.3 * i))
            d = (g.noise(v, 1.6, 2.0, 0.5, 0.35, st) - 0.5).abs()
            line = g.ss(d, 0.010 * width, 0.002 * width)
            patch = g.ss(g.noise(v, 7.0, 2.0), 0.60 - 0.12 * density, 0.72)
            total = line * patch if total is None else total.max(line * patch)
        return total

    def drips(self, scale=26.0):
        """Vertical runs in asset space."""
        g = self.g
        return g.ss(g.noise(self.o, 1.0, 3.0, 0.6, 0.15, (scale, scale, 1.1)), 0.52, 0.72)

    def printed(self, color, rough):
        """Lay the asset's decals over a finish. Wear is applied on top by the caller."""
        g = self.g
        for d in self.asset.decals:
            if d["mats"] and self.name not in d["mats"]:
                continue
            rel = g.vmath("SUBTRACT", self.o, tuple(d["at"]))
            across, out = g.vmath("DOT_PRODUCT", rel, tuple(d["u"])), g.vmath("DOT_PRODUCT", rel, tuple(d["n"]))
            v = g.vmath("DOT_PRODUCT", rel, tuple(d["v"])) / d["size"][1] + 0.5
            facing = g.vmath("DOT_PRODUCT", self.n, tuple(d["n"]))
            if d.get("wrap"):
                r, deep = d["wrap"], out + d["wrap"]
                turn = g.math("ARCTAN2", across, deep)
                w = (g.math("SQRT", across * across + deep * deep) - r).abs()
                facing = facing * g.math("COSINE", turn) + g.vmath("DOT_PRODUCT", self.n, tuple(d["u"])) * g.math("SINE", turn)
                across = turn * r
            else:
                w = out.abs()
            u = across / d["size"][0] + 0.5
            img = bpy.data.images.load(d["image"], check_existing=True)
            t = g.node("ShaderNodeTexImage", {"image": img, "extension": "CLIP", "interpolation": "Cubic"},
                       Vector=g.vec(u, v, 0.0))
            fade = g.ss(g.noise(self.o, 60.0, 5.0, 0.7), d["wear"] - 0.14, d["wear"] + 0.06) if d["wear"] > 0 else 1.0
            a = S(g, t.outputs["Alpha"]) * g.math("LESS_THAN", w, d["depth"]) * g.math("GREATER_THAN", facing, 0.5) * fade
            a = a * d["alpha"]
            color = g.mix(a, color, S(g, t.outputs["Color"]))
            rough = g.lerp(a, rough, d["rough"])
        return color, rough


def _grime(c, color, rough, amount, tint="3a3226", reach=0.05, splash=0.0):
    """Dirt in recesses, on ledges and in the splash zone. Returns colour, roughness, mask."""
    g = c.g
    broken = g.ss(g.noise(c.o, 13.0, 8.0, 0.70), 0.30, 0.70)
    m = c.cav(reach) * g.lerp(broken, 0.45, 1.0)
    m = m.max(c.up() * g.ss(g.noise(c.o, 5.0, 8.0, 0.66), 0.46, 0.78) * 0.40)
    if splash:
        m = m.max(g.ss(c.z() + (broken - 0.5) * splash * 0.8, splash, 0.0) * 0.8)
    run = c.drips(34.0) * c.up().inv() * g.ss(g.noise(c.o, 3.0, 3.0), 0.40, 0.66)
    m = m.max(run * 0.55)
    # Years of settled film, uneven from panel to panel.
    film = g.ss(g.noise(c.o, 2.4, 8.0, 0.70, 0.3), 0.42, 0.74) * 0.34 + g.ss(c.ao(0.22), 0.95, 0.45) * 0.30
    m = m.max(film)
    m = (m * amount).sat()
    return g.mix(m * 0.9, color, tint), g.lerp(m, rough, 0.90), m


def painted(color, wear=0.5, rust=0.35, rough=0.5, dirt=0.5, splash=0.0, base="8b8c8b",
            primer="6b4a3d", fade=0.35, texture=0.5, chip_scale=1.0):
    """Paint over steel: film, orange peel, chips through primer to metal, rust at old chips."""
    def build(c):
        g = c.g
        big = g.noise(c.o, 2.3, 4.0, 0.6)
        col = g.value(color, g.lerp(big, 0.86, 1.10), g.lerp(big, 1.05, 0.93))
        # Sun and rain bleach the top faces and the upper body.
        sun = g.lerp(g.ss(g.noise(c.o, 11.0, 7.0, 0.68), 0.30, 0.70), 0.55, 1.0)
        col = g.mix(c.up() * fade * sun, col, g.value(g.mix(0.25, color, "a8a397"), 1.22, 0.72))
        rg = g.lerp(g.noise(c.q, 14.0, 4.0, 0.6), rough - 0.10, rough + 0.12)
        col, rg = c.printed(col, rg)
        scuff = g.ss(g.noise(c.q, 24.0, 6.0, 0.7, 0.6), 0.56, 0.74) * g.ss(g.noise(c.o, 3.0, 2.0), 0.45, 0.7)
        col = g.mix(scuff * 0.22 * wear * 2.0, col, g.value(color, 1.5, 0.7))
        hair = c.scratches(wear) * min(1.0, wear * 1.3)
        col = g.mix(hair * 0.45, col, g.value(color, 1.7, 0.55))
        # Chips: edges first, then isolated knocks.
        e = c.edge()
        n1 = g.noise(c.q, 46.0 * chip_scale, 6.0, 0.72, 0.4)
        n2 = g.noise(c.q, 9.0 * chip_scale, 5.0, 0.65)
        rim = e * g.ss(n1 * 0.55 + n2 * 0.6, 0.70 - wear * 0.34, 0.76 - wear * 0.34)
        knock = g.ss(n2 * 0.75 + n1 * 0.35, 0.745 - wear * 0.12, 0.765 - wear * 0.12)
        chip = rim.max(knock).sat()
        halo = (e * 0.8).max(g.ss(n2 * 0.75 + n1 * 0.35, 0.69 - wear * 0.12, 0.76 - wear * 0.12))
        rmask = (g.ss(g.noise(c.q, 7.0, 5.0, 0.62), 0.66 - rust * 0.42, 0.82 - rust * 0.36)).sat()
        under = g.mix(g.ss(n1, 0.48, 0.62), primer, base)
        rcol = g.mix(g.noise(c.q, 60.0, 5.0, 0.7), "3b1f12", "8a4a22")
        under = g.mix(rmask, under, rcol)
        col = g.mix(chip, col, under)
        metal = chip * g.ss(n1, 0.48, 0.62) * rmask.inv()
        rg = g.lerp(chip, rg, g.lerp(rmask, 0.42, 0.92))
        # Rust creeps out under the film and runs down from it.
        bleed = (halo * g.ss(g.noise(c.q, 20.0, 5.0, 0.7), 0.46, 0.66) * rmask * 0.8
                 + c.drips() * rmask * c.up().inv() * 0.30 * rust * 2.0).sat() * min(1.0, rust * 1.6)
        col = g.mix(bleed * chip.inv(), col, g.mix(g.noise(c.q, 33.0, 4.0), "5d3018", "8d5a31"))
        rg = g.lerp(bleed, rg, 0.9)
        col, rg, m = _grime(c, col, rg, dirt, splash=splash)
        peel = g.noise(c.q, 330.0, 2.0, 0.5)
        h = chip * -0.9 + (chip * rmask * g.noise(c.q, 90.0, 4.0, 0.7)) * 0.9 + peel * 0.10 * texture
        h = h - hair * 0.22
        return {"color": col, "rough": rg, "metal": metal * m.inv(), "height": h, "depth": 0.00035}
    return build


def bare(color="8f9190", rough=0.36, rust=0.2, dirt=0.35, brushed=0.4, splash=0.0, oil=0.0):
    """Unpainted metal: brushing along the part, tarnish, handling polish on edges, light rust."""
    def build(c):
        g = c.g
        col = g.value(color, g.lerp(g.noise(c.q, 6.0, 5.0, 0.6), 0.80, 1.12))
        grain = g.noise(c.q, 1.0, 3.0, 0.6, 0.0, (9.0, 420.0, 420.0))
        col = g.value(col, g.lerp(grain * brushed + 0.5 * (1.0 - brushed), 0.90, 1.10))
        rg = g.lerp(g.noise(c.q, 11.0, 6.0, 0.7), rough - 0.08, rough + 0.20) + (grain - 0.5) * 0.12 * brushed
        col, rg = c.printed(col, rg)
        e = c.edge()
        col = g.mix(e * 0.35, col, g.value(color, 1.35))
        rg = g.lerp(e * 0.5, rg, rough * 0.75)
        tarnish = g.ss(g.noise(c.q, 5.0, 6.0, 0.68, 0.5), 0.52, 0.80)
        col = g.mix(tarnish * 0.35, col, g.value(color, 0.48, 1.0))
        rg = rg + tarnish * 0.14
        n = g.noise(c.q, 26.0, 7.0, 0.74, 0.3)
        r = g.ss(n * 0.7 + c.cav(0.02) * 0.30 + g.noise(c.q, 4.0, 4.0) * 0.28, 0.80 - rust * 0.42, 0.92 - rust * 0.36)
        r = r * min(1.0, rust * 4.0)
        col = g.mix(r, col, g.mix(g.noise(c.q, 70.0, 5.0, 0.7), "3d2114", "8b5027"))
        hair = c.scratches(0.8)
        rg = g.lerp(r, rg - hair * 0.1, 0.92)
        col, rg, m = _grime(c, col, rg, dirt, "2c2822", 0.03, splash)
        if oil:
            wet = g.ss(g.noise(c.o, 6.0, 4.0, 0.6), 0.5, 0.66) * oil
            col, rg = g.mix(wet, col, g.value(col, 0.35)), g.lerp(wet, rg, 0.16)
        h = r * g.noise(c.q, 120.0, 4.0, 0.7) * 0.9 - hair * 0.25 + grain * 0.12 * brushed
        return {"color": col, "rough": rg, "metal": (r.inv() * m.inv()).sat(), "height": h, "depth": 0.00025}
    return build


def rusted(a="4a2716", b="9a5a2c", keep=0.15, paint=None, dirt=0.4, splash=0.0):
    """Old corrosion: scale, pitting, runs and a little surviving paint or metal."""
    def build(c):
        g = c.g
        n = g.noise(c.q, 14.0, 8.0, 0.72, 0.4)
        col = g.mix(g.ss(n, 0.30, 0.70), a, b)
        col = g.mix(g.ss(g.noise(c.q, 3.0, 5.0, 0.6), 0.45, 0.75) * 0.55, col, "2a1710")
        left = g.ss(g.noise(c.q, 6.0, 7.0, 0.68) + c.edge() * -0.2, 0.66 - keep * 0.5, 0.70 - keep * 0.5)
        col = g.mix(left, col, paint or "6f6a63")
        rg = g.lerp(left, g.lerp(n, 0.82, 0.98), 0.62)
        col, rg = c.printed(col, rg)
        col, rg, _ = _grime(c, col, rg, dirt, splash=splash)
        h = g.noise(c.q, 70.0, 6.0, 0.75) * 0.9 + left * 0.7
        return {"color": col, "rough": rg, "metal": 0.0, "height": h, "depth": 0.0006}
    return build


def plastic(color, rough=0.48, wear=0.35, dirt=0.4, texture=0.5, splash=0.0, bleach=0.3):
    """Moulded polymer: fine mould texture, whitened edges, scuffs, sun chalking."""
    def build(c):
        g = c.g
        col = g.value(color, g.lerp(g.noise(c.o, 3.0, 4.0), 0.90, 1.08))
        col = g.mix(c.up() * bleach * g.ss(g.noise(c.o, 5.0, 5.0), 0.35, 0.7), col, g.value(color, 1.6, 0.55))
        rg = g.lerp(g.noise(c.q, 18.0, 5.0, 0.6), rough - 0.07, rough + 0.12)
        col, rg = c.printed(col, rg)
        n = g.noise(c.q, 40.0, 6.0, 0.7, 0.4)
        e = c.edge() * g.ss(n, 0.62 - wear * 0.3, 0.80 - wear * 0.2)
        hair = c.scratches(wear)
        scuff = g.ss(g.noise(c.q, 28.0, 7.0, 0.75, 0.8), 0.58, 0.74) * g.ss(g.noise(c.o, 4.0, 3.0), 0.48, 0.7)
        lift = (e * 0.55 + hair * 0.35 + scuff * 0.22).sat() * min(1.0, wear * 2.0)
        col = g.mix(lift, col, g.value(g.mix(0.35, color, "b5b1a8"), 1.15, 0.7))
        rg = g.lerp(lift, rg, 0.72)
        col, rg, _ = _grime(c, col, rg, dirt, splash=splash)
        h = g.voronoi(c.q, 900.0) * 0.5 * texture - hair * 0.5 - e * 0.25
        return {"color": col, "rough": rg, "metal": 0.0, "height": h, "depth": 0.00018}
    return build


def rubber(color="1d1d1c", rough=0.80, dirt=0.5, splash=0.0, texture=0.4):
    def build(c):
        g = c.g
        col = g.value(color, g.lerp(g.noise(c.q, 8.0, 5.0, 0.6), 0.78, 1.30))
        bloom = g.ss(g.noise(c.o, 6.0, 6.0, 0.66), 0.46, 0.72)
        col = g.mix(bloom * 0.30, col, "57534c")
        col = g.mix(c.edge() * 0.35, col, "4a4743")
        col, rg = c.printed(col, g.lerp(bloom, rough - 0.12, rough + 0.10))
        col, rg, _ = _grime(c, col, rg, dirt, "4b4234", 0.02, splash)
        h = g.noise(c.q, 420.0, 3.0, 0.6) * texture
        return {"color": col, "rough": rg, "metal": 0.0, "height": h, "depth": 0.0003}
    return build


def wood(light="a5764a", dark="5f3d22", varnish=0.6, wear=0.4, dirt=0.4, ring=1.0, splash=0.0, grey=0.0):
    """Sawn timber. The part's local x is the grain. `grey` weathers it silver."""
    def build(c):
        g = c.g
        x, y, z = g.xyz(c.q)
        # Growth rings: cones round a pith line that misses each board differently, so a flat face
        # shows cathedrals on one board and straight grain on the next. Spacing is irregular.
        px, py, pz = g.xyz(c.p)
        k1, k2 = (c.pid * 7.13).frac(), (c.pid * 13.7).frac()
        oy, oz = py + g.lerp(k1, -0.16, 0.16), pz + g.lerp(k2, 0.03, 0.15)
        sway = g.noise(c.q, 1.0, 4.0, 0.55, 0.0, (1.1, 5.0, 5.0)) - 0.5
        r = g.math("SQRT", oy * oy + oz * oz) + px * g.lerp(k2, 0.035, -0.035) + sway * 0.055
        rings = g.noise(g.vec(r * 150.0 * ring, c.pid * 61.0, sway * 1.5), 1.0, 4.0, 0.62)
        late = g.ss(rings, 0.46, 0.72)
        fibre = g.noise(c.q, 1.0, 5.0, 0.7, 0.1, (14.0, 330.0, 330.0))
        pores = g.ss(g.noise(c.q, 1.0, 2.0, 0.6, 0.0, (26.0, 620.0, 620.0)), 0.60, 0.74)
        col = g.mix(late * 0.42 + fibre * 0.42, light, dark)
        col = g.value(col, 1.0, 0.94, 0.512)
        col = g.value(col, g.lerp(g.noise(c.q, 2.0, 4.0, 0.6, 0.0, (1.0, 5.0, 5.0)), 0.80, 1.18) * g.lerp(c.pid, 0.90, 1.10))
        col = g.mix(pores * 0.55, col, g.value(dark, 0.55))
        if grey:
            silver = g.mix(fibre, "6d665b", "a39b8c")
            col = g.mix(g.ss(g.noise(c.o, 4.0, 5.0, 0.6), 0.62 - grey * 0.5, 0.86 - grey * 0.5), col, silver)
        col, rg = c.printed(col, g.lerp(fibre, 0.70, 0.88))
        n = g.noise(c.q, 1.0, 6.0, 0.72, 0.4, (12.0, 42.0, 42.0))
        worn = (c.edge() * g.ss(n, 0.56 - wear * 0.3, 0.74 - wear * 0.2)).max(
            g.ss(g.noise(c.o, 5.0, 6.0, 0.7), 0.70 - wear * 0.12, 0.78 - wear * 0.10) * min(1.0, varnish * 1.6)).sat()
        coat = worn.inv() * varnish
        rg = g.lerp(coat, rg, g.lerp(g.noise(c.q, 16.0, 5.0), 0.30, 0.50))
        col = g.value(g.mix(coat * 0.35, col, g.value(g.mix(0.5, col, dark), 0.85, 1.0)), 0.92, 0.80)
        col = g.mix(worn * 0.55, col, g.value(light, 1.12, 0.72))
        hair = c.scratches(wear)
        col = g.mix(hair * 0.35, col, g.value(light, 0.9, 0.8))
        col, rg, _ = _grime(c, col, rg, dirt, "2b2119", 0.03, splash)
        h = late * -0.10 - pores * 0.8 * (1.0 - varnish * 0.6) - hair * 0.7 + fibre * 0.25 * (1.0 - varnish * 0.5)
        return {"color": col, "rough": rg, "metal": 0.0, "height": h, "depth": 0.0004 + grey * 0.0008}
    return build


def ply(light="b08d61", dark="7d5a36", wear=0.5, dirt=0.5, grey=0.0):
    """Rotary-cut panel: broad cathedral figure instead of tight rings."""
    inner = wood(light, dark, 0.05, wear, dirt, 0.18, 0.0, grey)
    return inner


def fabric(color, weave=0.0042, rough=0.92, wear=0.4, dirt=0.4, splash=0.0, second=None, fuzz=0.5, stain=0.4, stripe=None):
    """Woven upholstery or canvas, box-projected: threads alternate over and under."""
    def build(c):
        g = c.g
        nx, ny, nz = g.xyz(g.vmath("ABSOLUTE", g.attr("fn")))
        x, y, z = g.xyz(c.p)
        side = g.math("GREATER_THAN", nx, ny.max(nz))
        top = g.math("GREATER_THAN", nz, ny) * side.inv()
        u = g.lerp(side, x, y)
        v = g.lerp(top, z, y)
        k = 3.14159 / weave
        wob = g.noise(c.p, 40.0, 3.0, 0.6) * 0.9
        su, sv = (u * k + wob).sin(), (v * k + wob).sin()
        over = g.math("GREATER_THAN", su * sv, 0.0)
        # A weave finer than the map can hold fades to its average; the tiling detail carries it.
        fine = g.ss(c.texel() * weave, 2.6, 5.5)
        thread = g.lerp(fine, 0.64, g.lerp(over, su.abs(), sv.abs()))
        over = g.lerp(fine, 0.5, over)
        slub = g.noise(c.p, 1.0, 3.0, 0.6, 0.0, (30.0, 210.0, 210.0))
        col = g.mix(over * 0.8, color, second or g.value(color, 0.84))
        col = g.value(col, g.lerp(slub, 0.82, 1.16) * g.lerp(thread, 0.72, 1.08))
        if stripe:  # (colour, pitch, share): woven bands across the part's local x
            band = g.math("LESS_THAN", (x / stripe[1]).frac(), stripe[2])
            col = g.mix(band * 0.85, col, g.value(stripe[0], g.lerp(slub, 0.82, 1.16) * g.lerp(thread, 0.72, 1.08)))
        fadev = g.ss(g.noise(c.o, 2.2, 5.0, 0.6), 0.36, 0.70)
        col = g.mix((c.up() * 0.6 + fadev * 0.35).sat() * 0.45, col, g.value(color, 1.22, 0.66))
        col, rg = c.printed(col, rough)
        rub = c.edge(c.radius * 2.6, 0.8) * g.ss(g.noise(c.o, 34.0, 7.0, 0.72), 0.60 - wear * 0.30, 0.92 - wear * 0.20)
        col = g.mix(rub * 0.55, col, g.value(g.mix(0.30, color, "b9ad98"), 1.12, 0.75))
        tide = g.noise(c.o, 3.4, 6.0, 0.62, 0.4)
        ring = g.ss((tide - 0.62).abs(), 0.045, 0.004) * 0.30 + g.ss(tide, 0.52, 0.78) * 0.40
        col = g.mix((ring * stain).sat(), col, g.value(g.mix(0.6, color, "4d3a22"), 0.72))
        col, rg, _ = _grime(c, col, rg, dirt, "33291d", 0.05, splash)
        h = thread * 0.8 + g.noise(c.p, 260.0, 3.0, 0.7) * fuzz * 0.5
        return {"color": col, "rough": rg, "metal": 0.0, "height": h, "depth": weave * 0.16}
    return build


def leather(color="4a2d1c", rough=0.48, wear=0.5, dirt=0.4):
    def build(c):
        g = c.g
        cells = g.voronoi(c.q, 420.0, "DISTANCE_TO_EDGE")
        crack = g.ss(g.voronoi(g.vmath("ADD", c.q, g.vec(g.noise(c.q, 30.0) * 0.02, 0.0, 0.0)), 55.0, "DISTANCE_TO_EDGE"), 0.05, 0.0)
        crack = crack * g.ss(g.noise(c.o, 7.0, 5.0, 0.6), 0.62 - wear * 0.25, 0.80 - wear * 0.2)
        col = g.value(color, g.lerp(g.noise(c.o, 6.0, 5.0, 0.6), 0.72, 1.25))
        col, rg = c.printed(col, g.lerp(g.noise(c.o, 9.0, 4.0), rough - 0.12, rough + 0.14))
        rub = (c.edge(c.radius * 2.6) * 0.9 + g.ss(g.noise(c.o, 8.0, 6.0, 0.7), 0.60, 0.78) * 0.4).sat() * wear
        col = g.mix(rub, col, g.value(color, 2.1, 0.75))
        col = g.mix(crack * 0.8, col, g.value(color, 0.35))
        col, rg, _ = _grime(c, col, g.lerp(rub, rg, 0.7), dirt, "261d15", 0.03)
        h = g.ss(cells, 0.0, 0.16) * 0.4 - crack * 1.0
        return {"color": col, "rough": rg, "metal": 0.0, "height": h, "depth": 0.0004}
    return build


def concrete(color="8d8a82", dirt=0.5, splash=0.0, boards=0.0, damage=0.4):
    """Cast concrete: bug holes, tie marks left to geometry, board lines, stained runs."""
    def build(c):
        g = c.g
        n = g.noise(c.o, 3.0, 8.0, 0.62)
        col = g.value(color, g.lerp(n, 0.74, 1.20), g.lerp(g.noise(c.o, 1.4, 3.0), 0.8, 1.2))
        sand = g.noise(c.o, 240.0, 3.0, 0.7)
        col = g.value(col, g.lerp(sand, 0.88, 1.12))
        col, rg = c.printed(col, g.lerp(n, 0.80, 0.95))
        holes = g.ss(g.voronoi(c.o, 46.0), 0.17, 0.08) * g.ss(g.cell(c.o, 46.0), 0.72, 0.80)
        col = g.mix(holes * 0.8, col, g.value(color, 0.40))
        chip = c.edge(0.018) * g.ss(g.noise(c.o, 24.0, 6.0, 0.7), 0.70 - damage * 0.4, 0.82 - damage * 0.35)
        col = g.mix(chip * 0.8, col, g.mix(g.noise(c.o, 90.0, 4.0), "a39c8f", "6f6a61"))
        crack = g.ss(g.voronoi(g.vmath("ADD", c.o, g.vec(g.noise(c.o, 4.0, 5.0) * 0.5, g.noise(c.o, 5.0, 5.0) * 0.5, 0.0)),
                               1.7, "DISTANCE_TO_EDGE"), 0.008, 0.001) * g.ss(g.noise(c.o, 2.0), 0.5, 0.62) * damage
        col = g.mix(crack, col, g.value(color, 0.28))
        run = c.drips(18.0) * c.up().inv()
        col = g.mix(run * 0.40 * dirt * 2.0, col, "4d483d")
        col, rg, _ = _grime(c, col, rg, dirt, "3c372c", 0.08, splash)
        h = sand * 0.20 + n * 0.35 - holes * 1.4 - chip * 1.6 - crack * 1.5
        if boards:
            line = g.ss(((c.z() / boards).frac() - 0.5).abs(), 0.478, 0.496)
            h = h - line * 0.9 + g.cell(g.vec(0.0, 0.0, (c.z() / boards).floor()), 1.0) * 0.25
            col = g.mix(line * 0.4, col, g.value(color, 0.5))
        return {"color": col, "rough": rg, "metal": 0.0, "height": h, "depth": 0.0016}
    return build


def ceramic(color="cfc9b8", rough=0.16, dirt=0.4, wear=0.2, rust=0.0, tide=None):
    """Vitreous china or stove enamel. rust adds brown runs from chips and fittings; tide is the
    height of an old water line."""
    def build(c):
        g = c.g
        col = g.value(color, g.lerp(g.noise(c.o, 3.0, 4.0), 0.92, 1.05))
        col, rg = c.printed(col, g.lerp(g.noise(c.o, 10.0, 5.0), rough - 0.05, rough + 0.14))
        chip = c.edge() * g.ss(g.noise(c.q, 30.0, 5.0, 0.7), 0.78 - wear * 0.3, 0.82 - wear * 0.3)
        if rust:
            run = c.drips(48.0) * g.ss(g.noise(c.o, 5.0, 4.0, 0.6), 0.52, 0.72) * c.up().inv()
            halo = c.edge(c.radius * 5.0) * g.ss(g.noise(c.q, 18.0, 5.0, 0.7), 0.60, 0.76)
            col = g.mix((run * 0.75 + halo * 0.6).sat() * rust, col, g.mix(g.noise(c.o, 60.0, 4.0), "5b2f16", "8f5a2e"))
        if tide:
            lap = c.z() + (g.noise(c.o, 9.0, 4.0) - 0.5) * 0.03
            line = g.ss((lap - tide).abs(), 0.016, 0.002) * 0.6 + g.ss(lap, tide, tide - 0.06) * 0.30
            col = g.mix(line * c.cav(0.30), col, "6b5c3c")
        col = g.mix(chip, col, "3f2c20" if rust else "4a443b")
        col, rg, _ = _grime(c, col, g.lerp(chip, rg, 0.9), dirt, "55482f", 0.05)
        return {"color": col, "rough": rg, "metal": 0.0, "height": chip * -1.0, "depth": 0.0005}
    return build


def paper(color="cdc3a8", rough=0.9, dirt=0.4):
    def build(c):
        g = c.g
        col = g.value(color, g.lerp(g.noise(c.o, 12.0, 5.0, 0.6), 0.88, 1.06))
        col, rg = c.printed(col, rough)
        col = g.mix(g.ss(g.noise(c.o, 14.0, 5.0, 0.65), 0.55, 0.75) * 0.5 * dirt, col, "7d6a45")
        return {"color": col, "rough": rg, "metal": 0.0, "height": g.noise(c.q, 180.0, 4.0, 0.6) * 0.4, "depth": 0.0003}
    return build


def glow(color, strength=1.0, off="2a2a2a"):
    """An unlit lamp or display face; `emit` is baked into the emission map."""
    def build(c):
        g = c.g
        return {"color": color, "rough": 0.3, "metal": 0.0, "height": 0.0, "depth": 0.0001, "emit": color, "power": strength}
    return build


def card(color="a98a62", dirt=0.4, wear=0.5):
    """Corrugated board: faint flutes, crushed edges, scuffs and damp."""
    def build(c):
        g = c.g
        x, y, z = g.xyz(c.p)
        flute = (x * 900.0).sin() * 0.5 + 0.5
        fibre = g.noise(c.q, 160.0, 4.0, 0.7)
        col = g.value(color, g.lerp(g.noise(c.o, 5.0, 5.0, 0.6), 0.86, 1.08) * g.lerp(fibre, 0.92, 1.06) * g.lerp(flute, 0.97, 1.02))
        col, rg = c.printed(col, 0.90)
        rub = c.edge(0.006) * g.ss(g.noise(c.q, 40.0, 6.0, 0.7), 0.62 - wear * 0.3, 0.80 - wear * 0.25)
        col = g.mix(rub * 0.7, col, g.value(color, 1.28, 0.75))
        damp = g.ss(g.noise(c.o, 4.0, 6.0, 0.62, 0.3), 0.56, 0.66)
        col = g.mix(damp * 0.45 * dirt * 2.0, col, g.value(color, 0.52, 1.1))
        col, rg, _ = _grime(c, col, rg, dirt, "3a2d1e", 0.04)
        h = flute * 0.25 + fibre * 0.3 - rub * 0.6
        return {"color": col, "rough": rg, "metal": 0.0, "height": h, "depth": 0.0004}
    return build


def soil(a="3a2e22", b="5c4a35", wet=0.2, stones=0.4):
    """Earth, mulch and mud."""
    def build(c):
        g = c.g
        n = g.noise(c.o, 9.0, 9.0, 0.7, 0.3)
        col = g.mix(g.ss(n, 0.3, 0.7), a, b)
        grit = g.voronoi(c.o, 70.0)
        peb = g.ss(grit, 0.30, 0.16) * g.ss(g.cell(c.o, 70.0), 1.0 - stones, 1.0 - stones * 0.6)
        col = g.mix(peb * 0.8, col, g.mix(g.cell(c.o, 70.0), "6b655b", "8d8577"))
        damp = g.ss(g.noise(c.o, 3.0, 4.0), 0.6 - wet * 0.4, 0.75 - wet * 0.3)
        col, rg = c.printed(g.mix(damp * 0.5, col, g.value(a, 0.6)), g.lerp(damp, 0.95, 0.62))
        h = n * 0.9 + peb * 0.5 + g.noise(c.o, 160.0, 4.0, 0.7) * 0.4
        return {"color": col, "rough": rg, "metal": 0.0, "height": h, "depth": 0.004}
    return build


def stone(a="6f6c66", b="97928a", moss=0.25, scale=1.0):
    def build(c):
        g = c.g
        n = g.noise(c.o, 4.0 * scale, 10.0, 0.68, 0.5)
        col = g.mix(g.ss(n, 0.28, 0.72), a, b)
        fleck = g.noise(c.o, 180.0, 3.0, 0.7)
        col = g.value(col, g.lerp(fleck, 0.82, 1.18))
        crack = g.ss(g.voronoi(g.vmath("ADD", c.o, g.vec(n * 0.14, n * 0.2, 0.0)), 5.0 * scale, "DISTANCE_TO_EDGE"), 0.03, 0.0) * g.ss(g.noise(c.o, 3.0), 0.5, 0.65)
        col = g.mix(crack * 0.7, col, g.value(a, 0.45))
        lich = g.ss(g.noise(c.o, 15.0, 8.0, 0.75), 0.62, 0.68) * 0.5
        col = g.mix(lich, col, "a4a48d")
        m = (c.up() * g.ss(g.noise(c.o, 7.0, 8.0, 0.7), 0.62 - moss * 0.5, 0.74 - moss * 0.5)).max(c.cav(0.06) * moss)
        col = g.mix(m.sat() * 0.85, col, g.mix(g.noise(c.o, 90.0, 4.0), "3a4224", "636b35"))
        col, rg = c.printed(col, 0.9)
        h = n * 0.8 + fleck * 0.15 - crack * 0.8 + m * g.noise(c.o, 140.0, 3.0) * 0.5
        return {"color": col, "rough": rg, "metal": 0.0, "height": h, "depth": 0.006}
    return build


def film(color="1b1c1d", rough=0.30, dirt=0.4, crumple=1.0, splash=0.0):
    """Thin polythene: refuse sacks, sheeting, shrink wrap. Sharp creases at several scales."""
    def build(c):
        g = c.g
        def ridge(scale, seed, stretch=None):
            v = g.vmath("ADD", c.q, (seed, seed * 1.7, seed * 0.6))
            return ((g.noise(v, scale, 2.0, 0.5, 0.8, stretch) - 0.5).abs() * 2.0).sat()
        fold = ridge(9.0, 1.3) * 0.5 + ridge(21.0, 4.1) * 0.32 + ridge(52.0, 7.7) * 0.18
        col = g.value(color, g.lerp(fold, 1.18, 0.92))
        col, rg = c.printed(col, g.lerp(g.noise(c.q, 12.0, 4.0), rough - 0.06, rough + 0.14))
        line = g.ss(fold, 0.16, 0.02)
        col = g.mix(line * 0.25, col, g.value(color, 1.9, 0.7))
        col, rg, _ = _grime(c, col, rg, dirt, "5a4d3a", 0.05, splash)
        return {"color": col, "rough": rg, "metal": 0.0, "height": fold, "depth": 0.006 * crumple}
    return build
