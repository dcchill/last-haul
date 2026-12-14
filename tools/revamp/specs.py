"""Revamp assets: where each goes, what it replaces and its recorded envelope, in game axes
(x right, y up, z front). Props take theirs from tools/props/baseline.json, which was measured on the
models being replaced, and their moving parts from data/prop_models.json."""
import json, re
from functools import lru_cache
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent.parent

ASSETS = {
    "med_kit": {"group": "items", "replaces": "item:med_kit", "min": [-0.11, 0, -0.065], "max": [0.11, 0.103, 0.0675], "micro": "cloth",
        "desc": "Soft trauma pouch: zip body, webbing front, tourniquet under elastic."},
}


@lru_cache(None)
def _load(path):
    return json.loads((ROOT / path).read_text(encoding="utf8"))


def get(name):
    if name in ASSETS:
        return {"moving": {}, "ground": True, "wall": False, **ASSETS[name]}
    b = _load("tools/props/baseline.json")[name]
    moving = _load("data/prop_models.json").get(name, {}).get("moving", {})
    ops = {o for d in _load("data/props.json")["props"] if d["kind"].split("#")[0] == name for v in d["variants"] for o in v["ops"]}
    # A prop that is also laid on its side, hung or shown from below keeps its underside.
    flat = b["min"][1] > -0.3 and not ops & {"topple", "tilt", "bend"}
    wall = b["min"][2] >= -0.021 and b["max"][2] > 0.03 and b["min"][1] >= -0.3 and "topple" not in ops
    return {"group": "props", "replaces": "prop:" + name, "min": b["min"], "max": b["max"], "moving": moving, "ground": flat, "wall": wall}


def blender_bounds(name):
    s = get(name)
    a, b = s["min"], s["max"]
    return ((a[0], -b[2], a[1]), (b[0], -a[2], b[1]))


def module_of(name):
    """The family module that builds an asset."""
    here = ROOT / "tools" / "revamp" / "assets"
    if (here / (name + ".py")).exists():
        return name
    for f in sorted(here.glob("*.py")):
        s = f.read_text(encoding="utf8")
        for m in re.finditer(r"^@prop\((.*)$", s, re.M):
            head = m.group(1).split("=")[0]
            if '"%s"' % name in head:
                return f.stem
        for m in re.finditer(r"^# props: (.*)$", s, re.M):
            if name in m.group(1).split():
                return f.stem
    raise KeyError("no module builds " + name)


def props_in(module):
    s = (ROOT / "tools" / "revamp" / "assets" / (module + ".py")).read_text(encoding="utf8")
    out = []
    for m in re.finditer(r"^@prop\((.*)$", s, re.M):
        out += re.findall(r'"([a-z0-9_]+)"', m.group(1).split("=")[0])
    for m in re.finditer(r"^# props: (.*)$", s, re.M):
        out += m.group(1).split()
    return out
