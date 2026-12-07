"""Floors, ceilings and their transitions."""
from catalog_lib import *
from fam_structural import ROT, STEEL, CONCRETE
from fam_walls import DRYWALL

FLOOR_FIN = {"finish_set": "floor", "finish_pool": ["clean", "worn", "stained", "cracked"]}
FP = {"size": [4.0, 4.0], "outline": [], "thickness": 0.2, "elevation": 0.0, "rise": 0.0, "inset": 0.0, "pattern": "none", "pitch": 0.0}
FR = {"thickness": [0.03, 1.5], "elevation": [-1.0, 12.0], "rise": [-2.0, 2.0], "inset": [0.0, 0.5], "pitch": [0.0, 2.0]}
CP = {"size": [4.0, 4.0], "outline": [], "height": 3.34, "height_end": 0.0, "thickness": 0.15, "inset": 0.0, "style": "slab"}
CR = {"height": [2.0, 8.0], "height_end": [0.0, 8.0], "thickness": [0.03, 0.6], "inset": [0.0, 0.5]}


def register(add):
    add(id="floor_concrete", name="Concrete floor section", category="floor", group="floor_ceiling", kits=["shared", "medtac", "corporate", "industrial"], creation="procedural", generator="floor",
        description="A 0.2 m concrete slab with its top at `elevation` (0). A rectangle (`size` = [x, z], centred) or any simple polygon (`outline` = [[x, z], ...]); `rise` makes a ramp, `inset` keeps it off the walls. One floor_edge socket and one rail_seat per edge.",
        params=dict(FP), ranges=FR, materials={"floor": "pbr_concrete_dark", "surface": "pbr_concrete_dark", "variants": ["clean", "aged", "dirty", "weathered"], "colours": ["dark", "grey"], **FLOOR_FIN},
        rotation=ROT, tags=["floor", "concrete"], socket_template="slab")
    add(id="floor_industrial", name="Industrial plate floor", category="floor", group="floor_ceiling", kits=["industrial"], creation="procedural", generator="floor",
        description="A steel floor of ribbed plate (`pattern` plate, or grating): factory floors, catwalks and gantries.",
        params={**FP, "thickness": 0.1, "pattern": "plate"}, ranges=FR, materials={"floor": "pbr_steel_dark", "surface": "pbr_steel_dark", "detail": "pbr_steel_galvanised", "variants": ["clean", "aged", "rusted"], "colours": [], "finish_set": "metal", "finish_pool": ["clean", "aged", "rusted"]},
        rotation=ROT, tags=["floor", "steel", "industrial"], socket_template="slab")
    add(id="floor_raised", name="Raised access floor", category="floor", group="floor_ceiling", kits=["medtac", "corporate"], creation="procedural", generator="floor",
        description="Tile panels on pedestals, top 0.3 m above the slab and 7.5 cm clear of every wall: server rooms, labs and offices with floor services.",
        params={**FP, "thickness": 0.06, "elevation": 0.3, "inset": 0.075, "pattern": "tiles", "pitch": 0.6}, ranges=FR,
        materials={"floor": "pbr_plastic_grey", "surface": "pbr_plastic_grey", "detail": "pbr_metal_painted_grey", "variants": ["clean", "aged", "dirty"], "colours": ["grey", "white"], **FLOOR_FIN},
        rotation=ROT, tags=["floor", "raised"], socket_template="slab")
    add(id="floor_ramp_transition", name="Floor ramp transition", category="floor", group="floor_ceiling", kits=["shared", "medtac", "industrial"], creation="procedural", generator="floor",
        description="A short ramp slab that rises `rise` metres along x: the transition between two floor elevations (a threshold, a loading dock, a raised lab).",
        params={**FP, "size": [2.0, 1.6], "thickness": 0.12, "rise": 0.3}, ranges=FR,
        materials={"floor": "pbr_concrete_dark", "surface": "pbr_concrete_dark", "variants": ["clean", "aged", "dirty"], "colours": ["dark", "grey"], **FLOOR_FIN},
        rotation=ROT, tags=["floor", "transition", "ramp"], socket_template="slab")
    add(id="ceiling_concrete", name="Ceiling section", category="ceiling", group="floor_ceiling", kits=["shared", "industrial", "medtac", "corporate"], creation="procedural", generator="ceiling",
        description="A concrete ceiling slab with its underside at `height`. `height_end` (0 = same as height) slopes it along x for ramped ceilings. One ceiling_edge socket per edge.",
        params=dict(CP), ranges=CR, materials={"surface": "pbr_concrete_light", "variants": ["clean", "aged", "dirty"], "colours": ["light", "grey"], "finish_set": "concrete", "finish_pool": ["clean", "water_damaged", "cracked", "repaired"]},
        rotation=ROT, tags=["ceiling", "concrete"], socket_template="slab")
    add(id="ceiling_suspended", name="Suspended ceiling", category="ceiling", group="floor_ceiling", kits=["medtac", "corporate"], creation="procedural", generator="ceiling",
        description="A tile-grid ceiling hung below the wall head at `height` (2.7 m), 7.5 cm clear of the walls, on a 0.6 m grid. Its edges are ceiling_hang sockets: they meet a wall head without a level check.",
        params={**CP, "height": 2.7, "thickness": 0.04, "inset": 0.075, "style": "suspended"}, ranges=CR,
        materials={"surface": "pbr_drywall_white", "detail": "pbr_metal_painted_grey", "variants": ["clean", "aged", "dirty"], "colours": ["white", "cream"], "finish_set": "drywall", "finish_pool": ["clean", "aged", "stained", "damaged"]},
        rotation=ROT, tags=["ceiling", "suspended"], socket_template="slab")
    add(id="ceiling_industrial", name="Industrial ceiling", category="ceiling", group="floor_ceiling", kits=["industrial"], creation="procedural", generator="ceiling",
        description="A steel deck ceiling with a purlin every 1.5 m and rib lines: the exposed ceiling of halls and workshops.",
        params={**CP, "height": 4.24, "style": "industrial", "thickness": 0.1}, ranges=CR,
        materials={"surface": "pbr_steel_galvanised", "trim": "pbr_steel_dark", "detail": "pbr_steel_dark", "variants": ["clean", "aged", "rusted"], "colours": [], "finish_set": "metal", "finish_pool": ["clean", "aged", "rusted"]},
        rotation=ROT, tags=["ceiling", "industrial", "steel"], socket_template="slab")
    add(id="ceiling_access_panel", name="Ceiling access panel", category="panel", group="floor_ceiling", kits=["medtac", "corporate", "industrial"], creation="procedural", generator="boxes",
        description="A 0.6 m hinged access hatch with frame and latch, set in the underside of a ceiling slab (place it at the slab's underside).",
        params={"width": 0.6, "depth": 0.6,
                "boxes": [{"slot": "trim", "c": [0, -0.01, 0], "s": ["width+0.08", 0.02, "depth+0.08"]}, {"slot": "surface", "c": [0, -0.025, 0], "s": ["width", 0.01, "depth"]},
                          {"slot": "detail", "c": ["width*0.3", -0.036, 0], "s": [0.06, 0.012, 0.03]}],
                "size_box": [0.7, 0.04, 0.7]},
        ranges={"width": [0.3, 1.2], "depth": [0.3, 1.2]}, materials={"surface": "pbr_drywall_white", "trim": "pbr_metal_painted_white", "detail": "pbr_stainless_brushed", "variants": ["clean", "aged"], "colours": ["white"]},
        rotation=ROT, tags=["ceiling", "access", "detail"])
