"""Doors and windows: procedural frames and leaves, handcrafted leaves instanced into openings."""
from catalog_lib import *
from fam_structural import CONCRETE, ROT
from fam_walls import DRYWALL, METAL, WALL_RANGES, wall

WOOD = {**DRYWALL, "leaf": "pbr_wood_oak"}


def register(add):
    wall(add, "door_interior", "Interior door", "A wall with a framed 1.0 m door and a swing leaf standing ajar (`ajar` degrees). Offices, labs, stores.",
         wall_params(3.6, 3.34, 0.15, openings=[opening("door", width=1.0, height=2.1, leaf_style="swing", ajar=75.0, frame_style="light")]), WOOD, ["opening", "door", "interior"], group="opening", kits=("corporate", "medtac", "shared"))
    wall(add, "door_double", "Double door", "A wall with a framed 1.8 m double door, both leaves standing ajar. Corridors, halls, lobbies.",
         wall_params(4.8, 3.34, 0.15, openings=[opening("door", width=1.8, height=2.2, leaf_style="double", ajar=65.0, frame_style="light")]), WOOD, ["opening", "door", "double"], group="opening", kits=("corporate", "medtac", "shared"))
    wall(add, "door_industrial", "Industrial roller door", "A 3 m wide 3 m high steel roller shutter, raised `open` (0..1) into its housing above the opening. Loading bays and workshops.",
         wall_params(5.4, 4.24, 0.15, openings=[opening("door", width=3.0, height=3.0, leaf_style="roller", open=0.6, frame_style="light")]), METAL, ["opening", "door", "industrial", "loading"], group="opening", kits=("industrial",))
    wall(add, "door_sliding", "Sliding door", "A 1.6 m door whose leaf runs on a track across the wall face, `open` (0..1) of the way. Clean rooms, wards, retail.",
         wall_params(4.0, 3.34, 0.15, openings=[opening("door", width=1.6, height=2.2, leaf_style="sliding", open=0.55, frame_style="light")]), {**DRYWALL, "leaf": "pbr_stainless_brushed"}, ["opening", "door", "sliding"], group="opening", kits=("medtac", "corporate"))
    wall(add, "door_security", "Reinforced security door", "Hybrid: a heavy yellow steel frame around the handcrafted security leaf, in a 0.15 m wall.",
         wall_params(4.0, 3.34, 0.15, openings=[opening("door", width=1.55, height=2.12, leaf="kit_inst_doorleaf_security_155", frame_style="heavy")]), {**CONCRETE, "accent": "pbr_metal_painted_yellow"}, ["opening", "door", "security", "hybrid"], group="opening", kits=("medtac", "industrial"), creation="hybrid")
    wall(add, "door_containment", "Containment door", "Hybrid: the handcrafted airlock leaf in a heavy hazard-yellow frame. The door of a sealed lab, a cell or an airlock.",
         wall_params(4.0, 3.34, 0.15, openings=[opening("door", width=1.55, height=2.12, leaf="kit_inst_doorleaf_airlock_155", frame_style="heavy")]), {**DRYWALL, "accent": "pbr_metal_painted_yellow"}, ["opening", "door", "containment", "hybrid"], group="opening", kits=("medtac",), creation="hybrid")
    wall(add, "window_observation", "Observation window", "A 3 m glazed observation window with two mullions in a laboratory wall, sill at 0.9 m: looking into a lab or a containment cell.",
         wall_params(4.8, 3.34, 0.15, openings=[opening("window", width=3.0, height=1.4, sill=0.9, mullions=2, frame_style="heavy")]), {**DRYWALL, "accent": "pbr_stainless_brushed"}, ["opening", "window", "observation"], group="opening", kits=("medtac",))
