"""Printed graphics, drawn with Pillow into the work folder and projected onto models while
baking. Lettering is rasterised from fonts installed on Windows; no font ships with the game.
Makers and marks are invented for Last Haul."""
from PIL import Image, ImageDraw, ImageFont

FONTS = {"sans": "arialbd.ttf", "cond": "bahnschrift.ttf", "mono": "consolab.ttf", "light": "arial.ttf", "pen": "segoesc.ttf", "slab": "rockb.ttf"}


def font(kind, size):
    for f in (FONTS[kind], "arialbd.ttf"):
        try:
            return ImageFont.truetype(f, size)
        except OSError:
            continue


class Sheet:
    """A label in millimetres."""

    def __init__(self, w, h, ppmm=8, bg=None):
        self.k = ppmm
        self.im = Image.new("RGBA", (int(w * ppmm), int(h * ppmm)), bg or (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.im)

    def box(self, x, y, w, h, fill=None, line=None, lw=0.6, r=0):
        k = self.k
        self.d.rounded_rectangle((x * k, y * k, (x + w) * k - 1, (y + h) * k - 1), r * k, fill, line, max(1, int(lw * k)) if line else 0)

    def line(self, pts, fill, lw=0.5):
        self.d.line([(x * self.k, y * self.k) for x, y in pts], fill, max(1, int(lw * self.k)), joint="curve")

    def poly(self, pts, fill):
        self.d.polygon([(x * self.k, y * self.k) for x, y in pts], fill)

    def disc(self, x, y, r, fill=None, line=None, lw=0.5):
        k = self.k
        self.d.ellipse(((x - r) * k, (y - r) * k, (x + r) * k, (y + r) * k), fill, line, max(1, int(lw * k)) if line else 0)

    def text(self, x, y, s, size, fill, kind="sans", anchor="lm", track=0.0):
        k = self.k
        f = font(kind, max(4, int(size * k)))
        if not track:
            self.d.text((x * k, y * k), s, fill, f, anchor=anchor)
            return
        w = sum(f.getlength(c) + track * k for c in s) - track * k
        cx = x * k - (w / 2 if anchor[0] == "m" else w if anchor[0] == "r" else 0)
        for c in s:
            self.d.text((cx, y * k), c, fill, f, anchor="l" + anchor[1])
            cx += f.getlength(c) + track * k

    def save(self, work, name):
        p = work / f"label_{name}.png"
        # Bleed colour into transparent pixels so filtering never darkens an edge.
        self.im.save(p)
        return str(p)


INK, PALE, YEL, RED = (26, 27, 28, 255), (222, 217, 201, 255), (214, 163, 38, 255), (158, 38, 30, 255)


def warning(work, name, head, lines, symbol="bolt", w=110, h=60, tone=YEL, word="WARNING"):
    s = Sheet(w, h)
    s.box(0, 0, w, h, PALE, INK, 0.8, 3)
    s.box(1.5, 1.5, w - 3, h * 0.27, tone, None, 0, 2)
    s.text(w / 2, h * 0.16, word, h * 0.19, INK if tone == YEL else PALE, "cond", "mm", 1.0)
    cx, cy, r = h * 0.36, h * 0.64, h * 0.25
    s.poly([(cx, cy - r), (cx + r * 1.12, cy + r * 0.85), (cx - r * 1.12, cy + r * 0.85)], INK)
    q = r * 0.76
    s.poly([(cx, cy - q), (cx + q * 1.06, cy + q * 0.85), (cx - q * 1.06, cy + q * 0.85)], YEL)
    if symbol == "bolt":
        s.poly([(cx + r * 0.10, cy - r * 0.42), (cx - r * 0.24, cy + r * 0.20), (cx - r * 0.02, cy + r * 0.16), (cx - r * 0.12, cy + r * 0.60), (cx + r * 0.26, cy - r * 0.04), (cx + r * 0.04, cy + r * 0.0)], INK)
    elif symbol == "hot":
        for dx in (-0.26, 0.0, 0.26):
            s.line([(cx + dx * r, cy + r * 0.55), (cx + dx * r + r * 0.09, cy + r * 0.30), (cx + dx * r - r * 0.07, cy + r * 0.05), (cx + dx * r + r * 0.05, cy - r * 0.2)], INK, r * 0.10)
    else:
        s.text(cx, cy + r * 0.12, "!", r * 1.2, INK, "sans", "mm")
    x = h * 0.72
    s.text(x, h * 0.42, head, h * 0.135, INK, "cond")
    for i, l in enumerate(lines):
        s.text(x, h * 0.57 + i * h * 0.125, l, h * 0.088, INK, "light")
    return s.save(work, name)


def plate(work, name, title, rows, w=90, h=58):
    """A stamped data plate."""
    s = Sheet(w, h, 10)
    s.box(0, 0, w, h, (164, 163, 156, 255), (70, 70, 68, 255), 0.5, 2)
    s.box(2, 2, w - 4, 10, (44, 46, 47, 255), None, 0, 1)
    s.text(w / 2, 7, title, 5.0, (205, 203, 194, 255), "cond", "mm", 0.8)
    for i, (k, v) in enumerate(rows):
        y = 17 + i * (h - 20) / len(rows)
        s.text(4, y, k, 2.9, (40, 41, 42, 255), "light")
        s.line([(w * 0.42, y + 2.0), (w - 4, y + 2.0)], (80, 80, 78, 255), 0.25)
        s.text(w * 0.44, y - 0.2, v, 3.6, (30, 31, 32, 255), "mono")
    return s.save(work, name)


def dial(work, name, lo, hi, unit, needle=0.1, red=None):
    import math
    s = Sheet(60, 60, 10)
    s.disc(30, 30, 30, (214, 209, 192, 255))
    for i in range(21):
        a = math.radians(225 - 270 * i / 20)
        r0 = 21 if i % 5 else 19
        c = RED if red is not None and i / 20 >= red else INK
        s.line([(30 + r0 * math.cos(a), 30 - r0 * math.sin(a)), (30 + 25 * math.cos(a), 30 - 25 * math.sin(a))], c, 0.8 if i % 5 else 1.4)
        if i % 5 == 0:
            s.text(30 + 14.5 * math.cos(a), 30 - 14.5 * math.sin(a), str(round(lo + (hi - lo) * i / 20)), 4.6, INK, "sans", "mm")
    s.text(30, 41, unit, 4.4, INK, "light", "mm")
    a = math.radians(225 - 270 * needle)
    s.line([(30 - 5 * math.cos(a), 30 + 5 * math.sin(a)), (30 + 21 * math.cos(a), 30 - 21 * math.sin(a))], (150, 40, 28, 255), 1.1)
    s.disc(30, 30, 3.2, INK)
    return s.save(work, name)


def generator(work):
    s = Sheet(620, 120, 4)
    s.poly([(4, 100), (44, 20), (64, 20), (24, 100)], INK)
    s.poly([(40, 100), (80, 20), (100, 20), (60, 100)], (150, 52, 32, 255))
    s.text(118, 46, "NORTHLINE", 62, INK, "cond", "lm", 3)
    s.text(120, 94, "STANDBY POWER", 25, INK, "cond", "lm", 6)
    s.text(612, 92, "85 kVA", 34, INK, "cond", "rm")
    s.save(work, "brand")
    warning(work, "volt", "400 V LIVE PARTS", ["Isolate and lock off before", "opening this enclosure."], "bolt", word="DANGER", tone=RED)
    warning(work, "hot", "HOT SURFACE", ["Exhaust stays hot for", "30 min after shutdown."], "hot", 80, 44)
    plate(work, "plate", "NORTHLINE POWER", [("MODEL", "NL-85S"), ("SERIAL", "0419-7733"), ("OUTPUT", "68 kW / 50 Hz"), ("MASS DRY", "1240 kg"), ("YEAR", "2031")])
    s = Sheet(90, 24)
    s.text(45, 12, "DIESEL ONLY", 13, PALE, "cond", "mm", 1)
    s.save(work, "diesel")
    dial(work, "dial_v", 0, 500, "V", 0.0)
    dial(work, "dial_hz", 0, 60, "Hz", 0.0)
    dial(work, "dial_t", 0, 120, "degC", 0.14, 0.8)
    s = Sheet(150, 60)
    for x, t in ((20, "START"), (56, "STOP"), (96, "AUTO"), (130, "TEST")):
        s.text(x, 8, t, 6, PALE, "cond", "mm", 0.5)
    s.text(75, 52, "EMERGENCY STOP", 6, PALE, "cond", "mm", 0.5)
    s.save(work, "panel")
    s = Sheet(120, 44)
    s.text(60, 22, "UNIT 04", 38, PALE, "slab", "mm", 1)
    s.save(work, "unit")


def armchair(work):
    import random
    rng = random.Random(4)
    # Duct tape: two crossing strips with torn ends and dirty edges.
    s = Sheet(150, 110, 8)
    for x, y, w, h, tone in ((6, 22, 138, 34, 118), (48, 6, 34, 98, 104)):
        n = 26
        if w > h:
            a = [(x + rng.uniform(0, 4), y + h * i / n) for i in range(n + 1)]
            b = [(x + w - rng.uniform(0, 4), y + h * (n - i) / n) for i in range(n + 1)]
        else:
            a = [(x + w * i / n, y + rng.uniform(0, 4)) for i in range(n + 1)]
            b = [(x + w * (n - i) / n, y + h - rng.uniform(0, 4)) for i in range(n + 1)]
        s.poly(a + b, (tone, tone + 1, tone - 2, 255))
        for i in range(40):
            if w > h:
                yy = y + h * i / 40
                s.line([(x + 4, yy), (x + w - 4, yy)], (tone - rng.randint(4, 14),) * 3 + (90,), 0.2)
            else:
                xx = x + w * i / 40
                s.line([(xx, y + 4), (xx, y + h - 4)], (tone - rng.randint(4, 14),) * 3 + (90,), 0.2)
    s.save(work, "tape")


def med_kit(work):
    s = Sheet(46, 46, 14)
    s.box(0, 0, 46, 46, (38, 84, 58, 255), (24, 48, 34, 255), 1.4, 5)
    s.box(18.2, 9, 9.6, 28, (222, 219, 205, 255))
    s.box(9, 18.2, 28, 9.6, (222, 219, 205, 255))
    s.save(work, "cross")
    s = Sheet(62, 16, 14)
    s.box(0, 0, 62, 16, (66, 64, 47, 255), None, 0, 1.5)
    s.text(31, 5.6, "TRAUMA", 7.4, (214, 208, 186, 255), "cond", "mm", 0.9)
    s.text(31, 12.0, "IFAK-3   EXP 04/34", 3.5, (190, 184, 164, 255), "cond", "mm", 0.3)
    s.save(work, "id")
    s = Sheet(30, 12, 16)
    s.text(15, 6, "TIME", 7, (30, 30, 30, 255), "cond", "mm", 0.4)
    s.save(work, "time")


def draw(name, work):
    f = globals().get(name)
    if callable(f):
        f(work)


# ---------------------------------------------------------------- inline graphics (Asset.art)

def _hex(c):
    if c is None or isinstance(c, (tuple, list)):
        return tuple(c) if c else None
    c = {"ink": "1a1b1c", "pale": "ded9c9", "yellow": "d6a326", "red": "9e261e", "green": "26543a", "blue": "25425e", "white": "dcdad2"}.get(c, c)
    v = tuple(int(c[i:i + 2], 16) for i in range(0, len(c), 2))
    return v if len(v) == 4 else (*v, 255)


class _Out(Sheet):
    pass


def art_text(out, s, color, font, track):
    k = 24
    f = globals()["font"](font, int(k * 10 * 1.38))
    w = f.getlength(s) / k + track * max(0, len(s) - 1) * 1.0
    sh = Sheet(w + 1.2, 10.8, k)
    col = _hex(color)
    # Colour fills the transparent area too, so filtering never darkens the edge.
    sh.im.paste((*col[:3], 0), (0, 0, *sh.im.size))
    sh.text(0.6, 5.4, s, 13.8, col, font, "lm", track if track else 0.0)
    sh.im.save(out)


def art_warn(out, head, lines, symbol, word, tone):
    import pathlib, shutil, tempfile
    d = pathlib.Path(tempfile.mkdtemp())
    t = {"yellow": YEL, "red": RED, "blue": (37, 66, 94, 255), "orange": (196, 92, 30, 255)}[tone]
    p = warning(d, "x", head, lines, symbol, 110, 60, t, word)
    shutil.copy(p, out)
    shutil.rmtree(d)


def art_tag(out, title, rows):
    import pathlib, shutil, tempfile
    d = pathlib.Path(tempfile.mkdtemp())
    p = plate(d, "x", title, rows)
    shutil.copy(p, out)
    shutil.rmtree(d)


def art_dial(out, lo, hi, unit, needle=0.1, red=None):
    import pathlib, shutil, tempfile
    d = pathlib.Path(tempfile.mkdtemp())
    p = dial(d, "x", lo, hi, unit, needle, red)
    shutil.copy(p, out)
    shutil.rmtree(d)


def art_sheet(out, w, h, ops, bg):
    """ops are lists: ["box", x, y, w, h, fill, line, lw, r], ["line", pts, fill, lw], ["poly", pts, fill],
    ["disc", x, y, r, fill, line, lw], ["text", x, y, s, size, fill, font, anchor, track],
    ["rows", x, y, w, n, step, fill, lw] ruled lines, ["scrawl", x, y, w, n, step, fill, seed] handwriting,
    ["noise", amount, seed] uneven ink, ["cross", x, y, size, arm, fill]."""
    import random
    sh = Sheet(w, h, max(4, min(24, int(1400 / max(w, h)))), _hex(bg) if bg else None)
    for op in ops:
        n, a = op[0], list(op[1:])
        if n == "box":
            sh.box(*a[:4], _hex(a[4] if len(a) > 4 else None), _hex(a[5] if len(a) > 5 else None), *(a[6:8]))
        elif n == "line":
            sh.line(a[0], _hex(a[1]), a[2] if len(a) > 2 else 0.5)
        elif n == "poly":
            sh.poly(a[0], _hex(a[1]))
        elif n == "disc":
            sh.disc(*a[:3], _hex(a[3] if len(a) > 3 else None), _hex(a[4] if len(a) > 4 else None), a[5] if len(a) > 5 else 0.5)
        elif n == "text":
            kind, anchor, track = (a[5:8] + ["sans", "lm", 0.0][len(a[5:8]):])
            size, room = a[3], (w * 0.95 if anchor[0] == "m" else w * 0.98 - a[0])
            run = font(kind, int(size * 20)).getlength(a[2]) / 20 + track * max(0, len(a[2]) - 1)
            if run > room:
                size, track = size * room / run, track * room / run
            sh.text(a[0], a[1], a[2], size, _hex(a[4] if len(a) > 4 else "ink"), kind, anchor, track)
        elif n == "rows":
            x, y, ww, cnt, step, fill, lw = a
            for i in range(cnt):
                sh.line([(x, y + i * step), (x + ww, y + i * step)], _hex(fill), lw)
        elif n == "scrawl":
            x, y, ww, cnt, step, fill, seed = a
            rng = random.Random(seed)
            for i in range(cnt):
                cx, yy = x, y + i * step
                end = x + ww * rng.uniform(0.55, 1.0)
                while cx < end:
                    word = rng.uniform(step * 0.8, step * 3.2)
                    pts = [(cx + word * t / 9, yy + rng.uniform(-0.26, 0.26) * step * (1 if t % 2 else 0.7)) for t in range(10)]
                    sh.line(pts, _hex(fill), step * 0.075)
                    cx += word + step * 0.45
        elif n == "cross":
            x, y, size, arm, fill = a
            sh.box(x - arm / 2, y - size / 2, arm, size, _hex(fill))
            sh.box(x - size / 2, y - arm / 2, size, arm, _hex(fill))
    sh.im.save(out)


if __name__ == "__main__":
    import json, os, sys
    out = sys.argv[1]
    kind, args = json.loads(sys.stdin.buffer.read().decode("utf8"))
    tmp = out + ".part.png"
    globals()["art_" + kind](tmp, **args)
    os.replace(tmp, out)
