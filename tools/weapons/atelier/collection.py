"""Rebuild reviewed, nonfunctional exterior art for each Last Haul family."""

import argparse
import importlib
import posixpath
import shutil
from urllib.parse import quote

import bpy
import evidence as ev
import studio
from collection_art import GRAIN, KEYS, MATTE, MOLD, RUBBER, Art, Canvas
from forms import empty
from package import export, transforms
from PIL import Image, ImageDraw

# Only these source paths may have artwork replaced. The common service set is baked once.
FAMILIES = {
    "service": (
        ("rifle_m4_carbine", "rifle_m16_service"),
        "ar15",
        "service",
        "receiver carry_handle handguard_m4 handguard_m16 stock_m4 stock_m16 barrel_145 barrel_20",
        (80, 1, 0.825),
    ),
    "quarry": (
        ("rifle_galil",),
        "galil",
        "quarry",
        "receiver handguard_classic barrel_long stock_folding",
        (73, 1, 1),
    ),
    "lodge": (("rifle_rem700",), "rem700", "rem700", "rem700 rem700_split", (13, 1.037, 1)),
    "settlement": (("pistol_p9",), "pistol", "pistol", "pistol", (61, 1, 1)),
    "farm": (("shotgun_farmhand",), "shotgun", "shotgun", "shotgun", (22, 1, 1)),
    "harbor": (("smg_hornet",), "smg", "hornet", "smg", (98, 1, 1)),
    "pine": (("smg_vektor_m45",), "vektor_m45", "vektor_m45_M45", "vektor_m45 vektor_m45_split", (102, 1, 1)),
}

# Rectangles select the owner-supplied view before length registration. Right remains right.
REFERENCES = {
    "rifle_m4_carbine": ("m4.jpg", None, 25.68, "left", 151),
    "rifle_m16_service": ("m16.jpg", (0, 289, 960, 561), 0, "left", 140),
    "rifle_galil": ("galil.jpg", (0, 468, 1920, 1041), 0, "left", 154),
    "rifle_rem700": ("rm700.jpg", (0, 182, 770, 318), 0, "right", 151),
}


class Family:
    def __init__(self, key):
        self.key = key
        self.items, self.path, atlas, stems, self.canvas = FAMILIES[key]
        self.files = {self.path + "/" + stem: stem for stem in stems.split()}
        if key == "lodge":
            self.files["attachments/bolt_action/wooden_hunting_stock"] = "loose"
        self.maps = {
            p: self.path
            + "/"
            + atlas
            + (" " + (p.upper() if p == "orm" else p.title()) if key == "pine" else "_" + p)
            + ".png"
            for p in ("albedo", "orm", "normal")
        }

    def image_uris(self, stem):
        return [quote(posixpath.relpath(p, posixpath.dirname(stem))) for p in self.maps.values()]

    def transforms(self, stem, doc):
        meta = ev.read(ev.ROOT / "assets/weapons" / (stem.removesuffix("_split") + ".json"))
        direct = self.key in ("service", "quarry") or self.files[stem] == "loose"
        return transforms(doc, meta.get("origin", [0, 0, 0]), not direct and meta.get("forward", "x") == "x")

    def target(self, stem, row, doc):
        name, node, ref = self.files[stem], row["node"], row["companion"]
        materials = [m["name"] for m in doc["materials"]]
        color = KEYS.index(row["finish"])
        if self.key in ("service", "quarry"):
            if name != ref:
                return None
            desired = "Wood" if color == GRAIN else "Polymer" if color in (MOLD, MATTE, RUBBER) else "Metal"
            return node, desired if desired in materials else materials[0]
        if name == "loose":
            if node != "F_stock":
                return None
            return ref, materials[int(color == RUBBER)]
        if node.startswith("F_") and not name.endswith("_split"):
            node = "Body"
        return node, materials[0]

    def draw(self, interfaces, detail=False, alternate=False):
        board = Canvas(interfaces[self.items[0]], *self.canvas)
        art = Art(board, detail, alternate)
        art.alternate_angles = (52, 45, 38, 32)
        if self.key == "service":
            art.unwrap_angle = 38
            art.alternate_angles = (32, 41, 35, 29)
        module = importlib.import_module(
            self.key + "_art" if self.key in ("service", "quarry", "lodge") else "fiction_art"
        )
        getattr(module, "draw" if hasattr(module, "draw") else self.key)(art)
        return art


def reference(folder, item):
    if item not in REFERENCES:
        return {"basis": "Original fictional design", "item": item}
    name, crop, rotation, side, cutoff = REFERENCES[item]
    root = ev.capture.REVIEW / "references" / item
    records = ev.capture.supplied_references(root)
    record = next(r for r in records if r["file"] == name)
    if record["media"] != "image":
        raise ValueError("Choose a photographic profile")
    path = root / "supplied" / name
    if not path.exists():
        path = ev.ROOT / "Design References/gunref" / name
    im = Image.open(path).convert("RGB")
    if crop:
        im = im.crop(crop)
    if item == "rifle_galil":
        # Exclude the tip of the other view above the selected profile.
        ImageDraw.Draw(im).rectangle((700, 0, 994, 62), fill="white")
    if item == "rifle_rem700":
        # The story calls for a bare top. Exclude the optical accessory from the photo score.
        ImageDraw.Draw(im).rectangle((195, 0, 465, 3), fill="white")
    if rotation:
        im = im.rotate(rotation, Image.Resampling.BICUBIC, expand=True, fillcolor="white")
    im = im.crop(ev.threshold(im, cutoff).getbbox())
    im = im.resize((1200, round(1200 * im.height / im.width)), Image.Resampling.LANCZOS)
    im.save(folder / "reference.png")
    ev.threshold(im, cutoff + 23).save(folder / "reference-mask.png")
    score = ev.compare_masks(
        folder / "reference-mask.png", folder / (side + "-mask.png"), folder / "difference.png"
    )
    ev.write(folder / "silhouette.json", score)
    return {
        "photo": record,
        "crop": crop,
        "rotation": rotation,
        "side": side,
        "cutoff": cutoff,
        "limitations": "One length-aligned projection. Depth, ends and overhead are unverified.",
    }


def visible(item, art):
    return [o for o in art.objects if o["edition"] in ("both", item)]


def validate_draft(family, base, interfaces):
    for item in family.items:
        ev.verify(base / item, ev.BASE)
    ev.verify(base, ())
    if ev.read(base / "bounds.json") != interfaces:
        raise ValueError("Different interface from approved clay")
    bpy.ops.wm.open_mainfile(filepath=str(base / "study.blend"), use_scripts=False, load_ui=False)
    previous = {o.name: [tuple(v.co) for v in o.data.vertices] for o in bpy.context.scene.objects}
    empty()
    clay = family.draw(interfaces)
    if clay.report != ev.read(base / "components.json") or previous.keys() != clay.report.keys():
        raise ValueError("Recheck revised clay regions")
    for o in clay.objects:
        if any(
            abs(x - y) > clay.project.unit * 0.01
            for a, b in zip(previous[o.name], o.data.vertices, strict=True)
            for x, y in zip(a, b.co, strict=True)
        ):
            raise ValueError("Recheck edited contour " + o.name)


def build(work, destination, family, base=None, alternate=False, stats=False):
    ev.capture.check_benchmark()
    data = ev.read(work / "bounds/interfaces.json")
    interfaces = {i: data[i] for i in family.items}
    if base and not stats:
        validate_draft(family, base, interfaces)
    empty()
    art = family.draw(interfaces, detail=bool(base) or stats, alternate=alternate)
    for item in family.items:
        print(
            item,
            "Regions",
            len(visible(item, art)),
            "triangles",
            sum(o["triangles"] for o in visible(item, art)),
            flush=True,
        )
    if stats:
        return
    destination.mkdir(parents=True, exist_ok=False)
    ev.write(destination / "bounds.json", interfaces)
    ev.write(destination / "components.json", art.report)
    if base:
        from collection_paint import painter
        from surfaces import texture

        texture(art, destination, KEYS, family.maps, painter(family.key, art.project))
        outputs = export(art, destination, family.files, family)
        if set(art.report) != {r for e in outputs.values() for r in e["regions"]}:
            raise ValueError("Incomplete visual routing")
    # Keep overlapping editions in separate collections, with the first one visible.
    for item in family.items:
        group = bpy.data.collections.new(item)
        bpy.context.scene.collection.children.link(group)
        for o in art.objects:
            if o["edition"] == item:
                group.objects.link(o)
                bpy.context.scene.collection.objects.unlink(o)
                o.hide_set(item != family.items[0])
                o.hide_render = item != family.items[0]
    bpy.ops.wm.save_as_mainfile(filepath=str(destination / "study.blend"))
    if base:
        from roundtrip import verify_glbs

        verify_glbs(destination, family)
    for item in family.items:
        bpy.ops.wm.open_mainfile(filepath=str(destination / "study.blend"), use_scripts=False, load_ui=False)
        for o in bpy.context.scene.objects:
            hide = o["edition"] not in ("both", item)
            o.hide_set(hide)
            o.hide_render = hide
        folder = destination / item
        folder.mkdir()
        studio.render(folder, bool(base), roster=True)
        ev.write(folder / "source.json", reference(folder, item))
        if base:
            if ev.read(folder / "source.json") != ev.read(base / item / "source.json"):
                raise ValueError("Reference changed after clay approval")
            shutil.copy2(base / item / "review.json", folder / "clay-review.json")
        ev.seal(folder, ev.BASE + ev.FINISH if base else ev.BASE, folder.glob("*.*"))
    ev.seal(destination, (), [p for p in destination.rglob("*") if p.is_file() and p.name != "review.json"])
    ev.capture.check_benchmark()


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("work", type=ev.external)
    p.add_argument("name")
    p.add_argument("families", nargs="+", choices=FAMILIES)
    p.add_argument("--base")
    p.add_argument("--alternate", action="store_true")
    p.add_argument("--stats", action="store_true")
    args = p.parse_args()
    if not args.name.isidentifier() or (args.base and (not args.base.isidentifier() or args.alternate)):
        p.error("Use simple, distinct pass names. Alternate concepts are for clay only.")
    for key in args.families:
        build(
            args.work,
            args.work / args.name / key,
            Family(key),
            args.work / args.base / key if args.base else None,
            args.alternate,
            args.stats,
        )
