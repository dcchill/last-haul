"""Structural components: columns, beams, supports, foundations, corners, junctions, tees."""
from catalog_lib import *

ROT = {"snap_deg": 90, "free": True}
CONCRETE = {"surface": "pbr_concrete_grey", "trim": "pbr_metal_painted_grey", "glass": "pbr_glass_clear", "detail": "pbr_metal_painted_grey",
            "accent": "pbr_metal_painted_yellow", "leaf": "pbr_metal_painted_grey",
            "variants": ["clean", "aged", "dirty", "weathered"], "colours": ["grey", "dark", "light"],
            "finish_set": "concrete", "finish_pool": ["clean", "painted", "aggregate", "water_damaged", "cracked", "repaired"]}
STEEL = {"surface": "pbr_steel_dark", "trim": "pbr_steel_galvanised", "detail": "pbr_steel_dark", "variants": ["clean", "aged", "rusted"], "colours": [],
         "finish_set": "metal", "finish_pool": ["clean", "aged", "rusted", "painted"]}


def box(slot, c, s, **kw):
    b = {"slot": slot, "c": c, "s": s}
    b.update(kw)
    return b


def register(add):
    add(id="wall_corner_concrete", name="Corner wall", category="corner", group="structural", kits=["shared", "medtac", "corporate", "industrial"],
        creation="procedural", generator="corner",
        description="Two mitred wall arms meeting at `angle` degrees (interior). Any angle 60-175 is allowed: 90 for a square corner, other values for angled rooms.",
        params={"angle": 90.0, "arm": 0.6, "height": 3.34, "thickness": 0.15}, ranges={"angle": [60.0, 175.0], "arm": [0.3, 3.0], "height": [2.4, 6.0], "thickness": [0.1, 0.5]},
        materials=CONCRETE, rotation=ROT, tags=["structural", "concrete", "corner"], socket_template="corner")
    add(id="junction_post", name="Junction post", category="junction", group="structural", kits=["shared", "medtac", "corporate", "industrial"],
        creation="procedural", generator="junction",
        description="A square post with a wall socket on each face: crosses and tees at any thickness. Accepts walls up to its own height.",
        params={"size": 0.3, "height": 3.34, "thickness": 0.15}, ranges={"size": [0.15, 1.0], "height": [2.4, 6.0], "thickness": [0.1, 0.5]},
        materials=CONCRETE, rotation=ROT, tags=["structural", "junction"], socket_template="junction")
    add(id="wall_tee_concrete", name="Wall tee", category="tee", group="structural", kits=["shared", "medtac", "corporate", "industrial"],
        creation="procedural", generator="tee",
        description="A through wall of two arms with a branch stub leaving its face at right angles: a partition meets a wall without a post. Sockets a and b along the wall, c on the branch.",
        params={"arm": 0.6, "thickness": 0.15, "height": 3.34}, ranges={"arm": [0.3, 3.0], "thickness": [0.1, 0.5], "height": [2.4, 6.0]},
        materials=CONCRETE, rotation=ROT, tags=["structural", "junction", "tee"], socket_template="tee")
    add(id="column_concrete", name="Concrete column", category="column", group="structural", kits=["shared", "industrial", "medtac"],
        creation="procedural", generator="column",
        description="A square concrete column of any size and height, optional plinth and capital. Four wall faces take walls up to its height; the top carries beams.",
        params={"shape": "square", "size": 0.5, "height": 3.34, "thickness": 0.15, "sides": 12, "base": False, "capital": False},
        ranges={"size": [0.2, 1.2], "height": [2.4, 8.0], "thickness": [0.1, 0.5]}, materials=CONCRETE, rotation=ROT, tags=["structural", "concrete", "column"])
    add(id="column_steel", name="Steel H-column", category="column", group="structural", kits=["shared", "industrial"],
        creation="procedural", generator="column",
        description="A steel H-section column with base and cap plates. Takes walls up to its height on four faces; the top carries beams.",
        params={"shape": "h", "size": 0.3, "height": 3.34, "thickness": 0.15, "sides": 12, "base": False, "capital": False},
        ranges={"size": [0.15, 0.8], "height": [2.4, 8.0], "thickness": [0.1, 0.5]}, materials=STEEL, rotation=ROT, tags=["structural", "steel", "column"])
    add(id="beam_structural", name="Structural beam", category="beam", group="structural", kits=["shared", "industrial", "medtac"],
        creation="procedural", generator="beam",
        description="A steel I-beam, `length` along x, resting with its underside at y = 0 on columns through its two seat sockets.",
        params={"length": 4.0, "width": 0.3, "depth": 0.4, "section": "i"}, ranges={"length": [0.5, 12.0], "width": [0.1, 0.6], "depth": [0.1, 1.0]},
        materials={"surface": "pbr_steel_dark", "variants": ["clean", "aged", "rusted"], "colours": []}, rotation=ROT, tags=["structural", "steel"], socket_template="beam")
    add(id="beam_reinforced", name="Reinforced concrete beam", category="beam", group="structural", kits=["shared", "industrial", "medtac"],
        creation="procedural", generator="beam",
        description="A deep reinforced concrete beam with steel bearing plates and stiffener ribs: the heavy member of containment, plant and loading structures.",
        params={"length": 4.0, "width": 0.4, "depth": 0.6, "section": "reinforced"}, ranges={"length": [0.5, 12.0], "width": [0.2, 0.8], "depth": [0.3, 1.2]},
        materials={**CONCRETE, "trim": "pbr_steel_dark", "detail": "pbr_concrete_dark", "colours": ["grey", "dark"]}, rotation=ROT, tags=["structural", "concrete", "reinforced"], socket_template="beam")
    add(id="support_pier", name="Structural pier", category="support", group="structural", kits=["shared", "industrial"],
        creation="procedural", generator="boxes",
        description="A squat concrete pier with a plinth and cap: a heavy support taking walls on four faces and a beam on top. Resizable (`size`, `height`).",
        params={"size": 0.6, "height": 3.34, "thickness": 0.15,
                "boxes": [box("surface", [0, "height*0.5", 0], ["size", "height", "size"], solid=True, bottom=False),
                          box("trim", [0, 0.15, 0], ["size+0.1", 0.3, "size+0.1"], bottom=False),
                          box("trim", [0, "height-0.1", 0], ["size+0.1", 0.2, "size+0.1"], bottom=False)],
                "sockets": [sock("px", "wall_end", ["size*0.5", 0, 0], [1, 0, 0], "thickness", "height", ["accept_lower"]), sock("nx", "wall_end", ["-size*0.5", 0, 0], [-1, 0, 0], "thickness", "height", ["accept_lower"]),
                            sock("pz", "wall_end", [0, 0, "size*0.5"], [0, 0, 1], "thickness", "height", ["accept_lower"]), sock("nz", "wall_end", [0, 0, "-size*0.5"], [0, 0, -1], "thickness", "height", ["accept_lower"]),
                            sock("top", "support_top", [0, "height", 0], [0, 1, 0], "size")],
                "size_box": [0.6, 3.34, 0.6]},
        ranges={"size": [0.3, 1.5], "height": [2.4, 8.0], "thickness": [0.1, 0.5]}, materials={**CONCRETE, "trim": "pbr_concrete_dark"}, rotation=ROT, tags=["structural", "concrete", "support"])
    add(id="support_bracket", name="Support bracket", category="support", group="structural", kits=["shared", "industrial", "medtac"],
        creation="procedural", generator="boxes",
        description="A steel wall bracket: back plate, arm and brace. Mounts on a wall face at any height (`up`) to carry pipes, shelves or trays.",
        params={"arm": 0.3, "height": 0.3,
                "boxes": [box("surface", [0, "height*0.5", 0.006], [0.08, "height", 0.012]), box("surface", [0, "height-0.02", "arm*0.5"], [0.05, 0.04, "arm"]),
                          box("surface", [0, "height*0.4", "arm*0.35"], [0.03, 0.03, "arm*0.8"], yaw=0)],
                "sockets": [sock("mount", "trim_mid", [0, 0, 0], [0, 0, -1], 0.08, "height")]},
        ranges={"arm": [0.1, 1.0], "height": [0.1, 1.0]}, materials={"surface": "pbr_steel_dark", "variants": ["clean", "aged", "rusted"], "colours": []}, rotation=ROT, only_categories=["wall", "partition"], tags=["structural", "steel", "bracket"])
    add(id="ceiling_strut", name="Ceiling support strut", category="support", group="structural", kits=["shared", "industrial", "medtac"],
        creation="procedural", generator="boxes",
        description="A pair of hanger rods with a cross-channel, hanging `drop` metres from the ceiling: carries ducts, trays and suspended ceilings. Placed freely under a slab at y = 0.",
        params={"width": 0.6, "drop": 0.5,
                "boxes": [box("surface", [0, -0.01, 0], ["width+0.1", 0.02, 0.1]),
                          box("surface", ["width*0.5", "-drop*0.5", 0], [0.012, "drop", 0.012]), box("surface", ["-width*0.5", "-drop*0.5", 0], [0.012, "drop", 0.012]),
                          box("surface", [0, "-drop", 0], ["width+0.1", 0.04, 0.06])],
                "size_box": [0.7, 0.5, 0.1]},
        ranges={"width": [0.2, 3.0], "drop": [0.1, 2.0]}, materials={"surface": "pbr_steel_galvanised", "variants": ["clean", "aged", "rusted"], "colours": []}, rotation=ROT, tags=["structural", "ceiling", "support"])
    add(id="floor_foundation", name="Concrete foundation", category="foundation", group="structural", kits=["shared", "industrial"],
        creation="procedural", generator="floor",
        description="A thick footing slab, top at y = 0, 0.6 m deep: the base under a hall, plant or heavy wall line. Rectangle or any polygon.",
        params={"size": [6.0, 6.0], "outline": [], "thickness": 0.6, "elevation": 0.0, "rise": 0.0, "inset": 0.0, "pattern": "none", "pitch": 0.0},
        ranges={"thickness": [0.2, 1.5], "inset": [0.0, 0.5]},
        materials={"floor": "pbr_concrete_dark", "surface": "pbr_concrete_dark", "variants": ["clean", "aged", "dirty", "weathered"], "colours": ["dark", "grey"], "finish_set": "floor", "finish_pool": ["clean", "worn", "stained", "cracked"]},
        rotation=ROT, tags=["floor", "concrete", "foundation"], socket_template="slab")
