"""A small expression layer over Blender shader nodes, so a material reads as arithmetic.

S wraps an output socket and overloads + - * / and comparisons into Math nodes. Graph creates
the nodes. Everything is evaluated by Cycles while baking; nothing here reaches the game."""
import bpy


def lin(hexstr):
    """sRGB hex to linear RGBA."""
    h = hexstr.lstrip("#")
    out = []
    for i in (0, 2, 4):
        c = int(h[i:i + 2], 16) / 255.0
        out.append(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4)
    return (*out, 1.0)


class S:
    __slots__ = ("g", "s")

    def __init__(self, g, s):
        self.g, self.s = g, s

    def __add__(self, o): return self.g.math("ADD", self, o)
    __radd__ = __add__
    def __sub__(self, o): return self.g.math("SUBTRACT", self, o)
    def __rsub__(self, o): return self.g.math("SUBTRACT", o, self)
    def __mul__(self, o): return self.g.math("MULTIPLY", self, o)
    __rmul__ = __mul__
    def __truediv__(self, o): return self.g.math("DIVIDE", self, o)
    def __pow__(self, o): return self.g.math("POWER", self, o)
    def __neg__(self): return self.g.math("MULTIPLY", self, -1.0)
    def abs(self): return self.g.math("ABSOLUTE", self)
    def inv(self): return self.g.math("SUBTRACT", 1.0, self)
    def sat(self): return self.g.math("ADD", self, 0.0, clamp=True)
    def max(self, o): return self.g.math("MAXIMUM", self, o)
    def min(self, o): return self.g.math("MINIMUM", self, o)
    def sin(self): return self.g.math("SINE", self)
    def frac(self): return self.g.math("FRACT", self)
    def floor(self): return self.g.math("FLOOR", self)


class Graph:
    def __init__(self, tree):
        self.t = tree

    def node(self, kind, props=None, **inputs):
        n = self.t.nodes.new(kind)
        for k, v in (props or {}).items():
            setattr(n, k, v)
        for k, v in inputs.items():
            self.put(n.inputs[k.replace("_", " ")], v)
        return n

    def put(self, sock, v):
        if v is None:
            return
        if isinstance(v, S):
            self.t.links.new(v.s, sock)
        elif isinstance(v, str):
            sock.default_value = lin(v)
        else:
            sock.default_value = v

    def math(self, op, a, b=0.0, c=None, clamp=False):
        n = self.t.nodes.new("ShaderNodeMath")
        n.operation = op
        n.use_clamp = clamp
        self.put(n.inputs[0], a)
        if op not in ("ABSOLUTE", "SINE", "FRACT", "FLOOR", "SQRT"):
            self.put(n.inputs[1], b)
        if c is not None:
            self.put(n.inputs[2], c)
        return S(self, n.outputs[0])

    def vmath(self, op, a, b=None, scale=None):
        n = self.t.nodes.new("ShaderNodeVectorMath")
        n.operation = op
        self.put(n.inputs[0], a)
        if b is not None:
            self.put(n.inputs[1], b)
        if scale is not None:
            self.put(n.inputs["Scale"], scale)
        return S(self, n.outputs["Value"] if op in ("DOT_PRODUCT", "LENGTH", "DISTANCE") else n.outputs[0])

    def xyz(self, v):
        n = self.t.nodes.new("ShaderNodeSeparateXYZ")
        self.put(n.inputs[0], v)
        return [S(self, o) for o in n.outputs]

    def vec(self, x, y, z):
        n = self.t.nodes.new("ShaderNodeCombineXYZ")
        for i, v in enumerate((x, y, z)):
            self.put(n.inputs[i], v)
        return S(self, n.outputs[0])

    def noise(self, v, scale=5.0, detail=4.0, rough=0.55, dist=0.0, stretch=None, kind="FBM"):
        """Perlin noise 0..1. `stretch` scales the axes first, for grain and streaks."""
        if stretch:
            v = self.vmath("MULTIPLY", v, stretch)
        n = self.node("ShaderNodeTexNoise", {"noise_dimensions": "3D", "noise_type": kind, "normalize": True},
                      Vector=v, Scale=scale, Detail=detail, Roughness=rough, Distortion=dist)
        return S(self, n.outputs[0])

    def voronoi(self, v, scale=5.0, feature="F1", stretch=None, rand=1.0):
        if stretch:
            v = self.vmath("MULTIPLY", v, stretch)
        n = self.node("ShaderNodeTexVoronoi", {"feature": feature}, Vector=v, Scale=scale, Randomness=rand)
        return S(self, n.outputs["Distance"])

    def cell(self, v, scale=5.0, stretch=None):
        """Random value per Voronoi cell."""
        if stretch:
            v = self.vmath("MULTIPLY", v, stretch)
        n = self.node("ShaderNodeTexVoronoi", {}, Vector=v, Scale=scale)
        return self.xyz(S(self, n.outputs["Color"]))[0]

    def ss(self, x, lo, hi, a=0.0, b=1.0):
        """Smoothstep of x from lo..hi into a..b. lo > hi inverts."""
        n = self.node("ShaderNodeMapRange", {"interpolation_type": "SMOOTHSTEP", "clamp": True})
        for i, v in enumerate((x, lo, hi, a, b)):
            self.put(n.inputs[i], v)
        return S(self, n.outputs[0])

    def lerp(self, f, a, b):
        n = self.node("ShaderNodeMix", {"data_type": "FLOAT", "clamp_factor": True})
        for i, v in zip((0, 2, 3), (f, a, b)):
            self.put(n.inputs[i], v)
        return S(self, n.outputs[0])

    def mix(self, f, a, b, mode="MIX"):
        n = self.node("ShaderNodeMix", {"data_type": "RGBA", "blend_type": mode, "clamp_factor": True})
        for i, v in zip((0, 6, 7), (f, a, b)):
            self.put(n.inputs[i], v)
        return S(self, n.outputs[2])

    def value(self, col, v, sat=1.0, hue=0.5):
        """Scale a colour's value and saturation."""
        n = self.node("ShaderNodeHueSaturation", {}, Hue=hue, Saturation=sat, Value=v, Color=col)
        return S(self, n.outputs[0])

    def attr(self, name, out="Vector"):
        n = self.node("ShaderNodeAttribute", {"attribute_name": name})
        return S(self, n.outputs[out])
