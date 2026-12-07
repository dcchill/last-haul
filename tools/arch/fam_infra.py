"""Infrastructure: ducts, housings, trays, conduits, panels, pipe supports."""
from catalog_lib import *
from fam_structural import ROT


def b(slot, c, s, **kw):
    d = {"slot": slot, "c": c, "s": s}
    d.update(kw)
    return d


def register(add):
    walls = ["wall", "partition"]
    GALV = {"surface": "pbr_steel_galvanised", "detail": "pbr_steel_dark", "trim": "pbr_steel_dark", "variants": ["clean", "aged", "rusted"], "colours": []}
    add(id="duct_vent", name="Ventilation duct", category="duct", group="infrastructure", kits=["industrial", "medtac", "corporate", "shared"], creation="procedural", generator="extrude",
        description="A rectangular sheet-steel duct with flanges every 1.2 m, hung from the ceiling line against a wall face (`hang_top`). Resizable length, width and height.",
        params={"profile": "duct", "length": 2.4, "w": 0.5, "h": 0.35, "count": 1, "mount": "top"}, ranges={"length": [0.3, 12.0], "w": [0.15, 1.5], "h": [0.1, 1.2], "count": [1, 1]},
        materials=GALV, rotation=ROT, only_categories=walls, tags=["infrastructure", "duct"])
    add(id="cable_tray", name="Cable tray", category="cable", group="infrastructure", kits=["industrial", "medtac", "shared"], creation="procedural", generator="extrude",
        description="A U-section steel cable tray with rungs and three cables, hung from the ceiling line against a wall.",
        params={"profile": "tray", "length": 2.4, "w": 0.3, "h": 0.07, "count": 1, "mount": "top"}, ranges={"length": [0.3, 12.0], "w": [0.1, 0.8], "h": [0.04, 0.2], "count": [1, 1]},
        materials={**GALV, "detail": "pbr_rubber_black"}, rotation=ROT, only_categories=walls, tags=["infrastructure", "cable"])
    add(id="conduit_run", name="Electrical conduit", category="cable", group="infrastructure", kits=["industrial", "medtac", "corporate", "shared"], creation="procedural", generator="extrude",
        description="A bundle of `count` parallel conduits with clamps every 0.6 m, mounted on a wall face at any height (`up`).",
        params={"profile": "conduit", "length": 2.4, "w": 0.0, "h": 0.03, "count": 3, "mount": "mid"}, ranges={"length": [0.3, 12.0], "w": [0.0, 0.0], "h": [0.015, 0.1], "count": [1, 8]},
        materials={**GALV, "surface": "pbr_steel_galvanised"}, rotation=ROT, only_categories=walls, tags=["infrastructure", "electrical"])
    add(id="hvac_housing", name="HVAC housing", category="hvac", group="infrastructure", kits=["industrial", "medtac"], creation="procedural", generator="boxes",
        description="A 1.6 m air-handling unit with louvred panels, a grille and an inlet stub, hung from the ceiling line against a wall.",
        params={"length": 1.6, "depth": 0.9, "height": 0.7,
                "boxes": [b("surface", ["length*0.5", "-height*0.5", "depth*0.5"], ["length", "height", "depth"]),
                          b("detail", ["length*0.2+0.0", "-height*0.5", "depth+0.01"], [0.35, "height*0.7", 0.02], repeat={"axis": 0, "count": 3, "step": 0.3}),
                          b("trim", ["length*0.5", "-height-0.03", "depth*0.5"], ["length+0.06", 0.06, "depth+0.06"], bottom=False),
                          b("trim", [0.25, "-height*0.5", -0.0], [0.4, 0.3, 0.02])],
                "sockets": [sock("mount", "hang_top", ["length*0.5", 0, 0], [0, 0, -1], "length", "height")], "size_box": [1.6, 0.7, 0.9]},
        ranges={"length": [0.8, 4.0], "depth": [0.4, 1.5], "height": [0.4, 1.2]}, materials={"surface": "pbr_metal_painted_grey", "detail": "pbr_steel_dark", "trim": "pbr_steel_galvanised", "variants": ["clean", "aged", "rusted"], "colours": []}, rotation=ROT, only_categories=walls, tags=["infrastructure", "hvac"])
    add(id="utility_panel", name="Utility panel", category="panel", group="infrastructure", kits=["industrial", "medtac", "corporate", "shared"], creation="procedural", generator="boxes",
        description="A wall-mounted electrical or utility cabinet with a door and conduit stubs, `width` by `height`, at any height (`up`).",
        params={"width": 0.6, "height": 0.8,
                "boxes": [b("surface", ["width*0.5", "height*0.5", 0.075], ["width", "height", 0.15]), b("trim", ["width*0.5", "height*0.5", 0.153], ["width-0.06", "height-0.06", 0.012]),
                          b("detail", ["width-0.08", "height*0.5", 0.162], [0.03, 0.12, 0.012]), b("detail", ["width*0.5", "height+0.05", 0.05], [0.03, 0.1, 0.03])],
                "sockets": [sock("mount", "trim_mid", ["width*0.5", 0, 0], [0, 0, -1], "width", "height")], "size_box": [0.6, 0.9, 0.17]},
        ranges={"width": [0.3, 1.5], "height": [0.4, 1.5]}, materials={"surface": "pbr_metal_painted_grey", "trim": "pbr_metal_painted_grey", "detail": "pbr_steel_dark", "variants": ["clean", "aged", "rusted"], "colours": ["grey", "olive"]}, rotation=ROT, only_categories=walls, tags=["infrastructure", "electrical", "panel"])
    add(id="pipe_support", name="Pipe support", category="pipe", group="infrastructure", kits=["industrial", "medtac", "shared"], creation="procedural", generator="boxes",
        description="A wall bracket carrying a pipe clamp, `reach` from the wall: supports service pipes on a wall face at any height.",
        params={"reach": 0.12,
                "boxes": [b("surface", [0, 0.03, 0.006], [0.08, 0.14, 0.012]), b("surface", [0, 0.065, "reach*0.5"], [0.03, 0.02, "reach"]),
                          {"slot": "detail", "shape": "cyl", "c": [0, "0.065+0.01", "reach"], "r": 0.05, "h": 0.04, "sides": 8}],
                "sockets": [sock("mount", "trim_mid", [0, 0, 0], [0, 0, -1], 0.08, 0.14)], "size_box": [0.1, 0.15, 0.2]},
        ranges={"reach": [0.06, 0.4]}, materials={"surface": "pbr_steel_dark", "detail": "pbr_steel_galvanised", "variants": ["clean", "aged", "rusted"], "colours": []}, rotation=ROT, only_categories=walls, tags=["infrastructure", "pipe"])
    add(id="access_panel", name="Service access panel", category="panel", group="infrastructure", kits=["medtac", "industrial", "corporate", "shared"], creation="procedural", generator="boxes",
        description="A flush-framed service hatch with a latch, `width` by `height`, on a wall face at any height.",
        params={"width": 0.5, "height": 0.5,
                "boxes": [b("trim", ["width*0.5", "height*0.5", 0.008], ["width+0.06", "height+0.06", 0.016]), b("surface", ["width*0.5", "height*0.5", 0.019], ["width", "height", 0.006]),
                          b("detail", ["width*0.82", "height*0.5", 0.028], [0.05, 0.05, 0.012])],
                "sockets": [sock("mount", "trim_mid", ["width*0.5", 0, 0], [0, 0, -1], "width+0.06", "height+0.06")], "size_box": [0.56, 0.56, 0.03]},
        ranges={"width": [0.2, 1.2], "height": [0.2, 1.2]}, materials={"surface": "pbr_metal_painted_white", "trim": "pbr_metal_painted_grey", "detail": "pbr_stainless_brushed", "variants": ["clean", "aged", "dirty"], "colours": ["white", "grey"]}, rotation=ROT, only_categories=walls, tags=["infrastructure", "access", "panel"])
