"""Architectural details: trim, decorative columns, panels, sills, covers."""
from catalog_lib import *
from fam_structural import ROT


def b(slot, c, s, **kw):
    d = {"slot": slot, "c": c, "s": s}
    d.update(kw)
    return d


def register(add):
    walls = ["wall", "partition"]
    add(id="trim_skirting", name="Wall skirting", category="trim", group="detail", kits=["shared", "corporate", "medtac"], creation="procedural", generator="trim",
        description="A 0.12 m skirting board that mounts on a wall face at floor level. Decorative: no collision.",
        params={"length": 2.4, "height": 0.12, "depth": 0.03, "mount": "base"}, ranges={"length": [0.2, 12.0], "height": [0.04, 0.4], "depth": [0.01, 0.1]},
        materials={"trim": "pbr_metal_painted_grey"}, rotation=ROT, only_categories=walls, tags=["trim"], socket_template="trim")
    add(id="trim_cornice", name="Ceiling cornice", category="trim", group="detail", kits=["shared", "corporate", "medtac"], creation="procedural", generator="trim",
        description="A chamfered cornice that mounts where a wall face meets the ceiling: the ceiling trim. Decorative: no collision.",
        params={"length": 2.4, "height": 0.15, "depth": 0.15, "mount": "top"}, ranges={"length": [0.2, 12.0], "height": [0.04, 0.4], "depth": [0.01, 0.4]},
        materials={"trim": "pbr_metal_painted_grey"}, rotation=ROT, only_categories=walls, tags=["trim", "ceiling"], socket_template="trim")
    add(id="trim_corner", name="Corner guard", category="trim", group="detail", kits=["medtac", "corporate", "industrial"], creation="procedural", generator="boxes",
        description="A vertical protective strip with a raised centre rib, `height` tall, mounted on a wall face at any height and position: corridor corner guards, door-edge protection.",
        params={"height": 1.2,
                "boxes": [b("trim", [0, "height*0.5", 0.006], [0.1, "height", 0.012]), b("detail", [0, "height*0.5", 0.018], [0.03, "height", 0.012])],
                "sockets": [sock("mount", "trim_mid", [0, 0, 0], [0, 0, -1], 0.1, "height")], "size_box": [0.1, 1.2, 0.03]},
        ranges={"height": [0.2, 3.0]}, materials={"trim": "pbr_stainless_brushed", "detail": "pbr_rubber_black", "variants": ["clean", "aged"], "colours": []}, rotation=ROT, only_categories=walls, tags=["trim", "protection"])
    add(id="window_sill", name="Window sill", category="trim", group="detail", kits=["shared", "corporate", "medtac"], creation="procedural", generator="boxes",
        description="A projecting sill slab with end returns, `length` long: mounts under a window opening at the sill height (`up`).",
        params={"length": 1.8,
                "boxes": [b("trim", ["length*0.5", 0.015, 0.09], ["length", 0.03, 0.18]), b("trim", [0.015, -0.03, 0.015], [0.03, 0.06, 0.03]), b("trim", ["length-0.015", -0.03, 0.015], [0.03, 0.06, 0.03])],
                "sockets": [sock("mount", "trim_mid", ["length*0.5", -0.06, 0], [0, 0, -1], "length", 0.09)], "size_box": [1.8, 0.09, 0.18]},
        ranges={"length": [0.4, 4.0]}, materials={"trim": "pbr_metal_painted_grey", "variants": ["clean", "aged"], "colours": []}, rotation=ROT, only_categories=walls, tags=["trim", "window"])
    add(id="wall_panel", name="Wall panel", category="detail", group="detail", kits=["corporate", "medtac"], creation="procedural", generator="boxes",
        description="A framed raised panel, `width` by `height`, with an inset field: wainscot, reception cladding and display panels. Mounts on a wall face at any height.",
        params={"width": 1.2, "height": 1.0,
                "boxes": [b("surface", ["width*0.5", "height*0.5", 0.01], ["width", "height", 0.02]),
                          b("trim", ["width*0.5", 0.03, 0.026], ["width", 0.06, 0.012]), b("trim", ["width*0.5", "height-0.03", 0.026], ["width", 0.06, 0.012]),
                          b("trim", [0.03, "height*0.5", 0.026], [0.06, "height-0.12", 0.012]), b("trim", ["width-0.03", "height*0.5", 0.026], [0.06, "height-0.12", 0.012])],
                "sockets": [sock("mount", "trim_mid", ["width*0.5", 0, 0], [0, 0, -1], "width", "height")], "size_box": [1.2, 1.0, 0.04]},
        ranges={"width": [0.3, 4.0], "height": [0.3, 3.0]}, materials={"surface": "pbr_wood_oak", "trim": "pbr_wood_dark", "variants": ["clean", "aged", "dirty"], "colours": ["oak", "dark", "pine"]}, rotation=ROT, only_categories=walls, tags=["detail", "panel"])
    add(id="column_decorative", name="Decorative column", category="column", group="detail", kits=["corporate", "medtac"], creation="procedural", generator="column",
        description="A round 12-sided column with plinth and capital: lobbies, atria, reception halls. Takes walls and beams like any column.",
        params={"shape": "round", "size": 0.5, "height": 3.34, "thickness": 0.15, "sides": 12, "base": True, "capital": True},
        ranges={"size": [0.3, 1.0], "height": [2.4, 8.0], "thickness": [0.1, 0.5]},
        materials={"surface": "pbr_concrete_light", "trim": "pbr_metal_painted_beige", "variants": ["clean", "aged", "dirty"], "colours": ["light", "grey"], "finish_set": "concrete", "finish_pool": ["clean", "painted", "aggregate"]},
        rotation=ROT, tags=["structural", "decorative", "column"])
    add(id="structural_cover", name="Structural cover", category="detail", group="detail", kits=["corporate", "medtac"], creation="procedural", generator="boxes",
        description="A boxed casing with a shadow gap, `length` long: hides a beam or duct run. Placed freely over a member; it has no collision.",
        params={"length": 2.4, "width": 0.4, "depth": 0.5,
                "boxes": [b("surface", ["length*0.5", "depth*0.5", 0], ["length", "depth", "width"]), b("trim", ["length*0.5", 0.01, 0], ["length", 0.02, "width+0.03"])],
                "size_box": [2.4, 0.5, 0.4]},
        ranges={"length": [0.4, 8.0], "width": [0.1, 1.0], "depth": [0.1, 1.0]}, materials={"surface": "pbr_drywall_white", "trim": "pbr_metal_painted_grey", "variants": ["clean", "aged"], "colours": ["white", "cream"]}, rotation=ROT, tags=["detail", "cover"])
