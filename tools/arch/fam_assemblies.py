"""Multi-component assemblies (prefabs): parts placed or snapped to each other in a fixed
recipe, instantiated as one unit by ArchAssembly.add_prefab(). A string value starting with
"=" is an expression over the assembly's own parameters."""


def part(key, comp, params=None, at=None, snap=None):
    p = {"key": key, "comp": comp, "params": params or {}}
    if at is not None:
        p["at"] = at
    if snap is not None:
        p["snap"] = snap
    return p


def sn(to, socket, to_socket, **opts):
    return {"to": to, "socket": socket, "to_socket": to_socket, "opts": opts}


def register(add):
    add({"id": "frame_bay", "name": "Reinforced structural frame bay", "kits": ["shared", "industrial", "medtac"],
         "description": "Two columns carrying a reinforced beam: the repeating bay of a hall or plant. `span` is the column spacing.",
         "params": {"span": 6.0, "height": 3.34},
         "parts": [part("col_a", "column_concrete", {"height": "=height"}, at={"pos": [0, 0, 0], "yaw": 0}),
                   part("beam", "beam_reinforced", {"length": "=span"}, snap=sn("col_a", "seat_start", "top")),
                   part("col_b", "column_concrete", {"height": "=height"}, snap=sn("beam", "top", "seat_end"))]})
    add({"id": "stairwell", "name": "Stairwell assembly", "kits": ["shared", "industrial", "medtac", "corporate"],
         "description": "A landing, a concrete flight, an upper landing at `rise` and railings on the flight and the upper landing. Heading +x from the lower landing.",
         "params": {"rise": 3.0, "width": 1.2},
         "parts": [part("lo", "landing_slab", {"elevation": 0.0, "pattern": "none"}, at={"pos": [0, 0, 0], "yaw": 0}),
                   part("flight", "stair_concrete", {"rise": "=rise", "width": "=width"}, snap=sn("lo", "bottom", "edge_1")),
                   part("hi", "landing_slab", {"elevation": "=rise", "pattern": "none"}, snap=sn("flight", "edge_3", "top")),
                   part("rail_n", "railing_standard", {"length": 1.5}, snap=sn("hi", "rail_base", "rail_0")),
                   part("rail_e", "railing_standard", {"length": 1.5}, snap=sn("hi", "rail_base", "rail_1")),
                   part("rail_s", "railing_standard", {"length": 1.5}, snap=sn("hi", "rail_base", "rail_2")),
                   part("rail_fl", "railing_standard", {"length": "=0.28*round(rise/0.18)", "rise": "=rise"}, at={"pos": [0.75, 0, "=width*0.5"], "yaw": 0}),
                   part("rail_fr", "railing_standard", {"length": "=0.28*round(rise/0.18)", "rise": "=rise"}, at={"pos": [0.75, 0, "=-width*0.5+0.06"], "yaw": 0})]})
    add({"id": "glass_corner", "name": "Glazed corner bay", "kits": ["medtac", "corporate"],
         "description": "Two glass partitions meeting at a square corner: reception counters, meeting rooms, observation galleries.",
         "params": {"length_a": 4.4, "length_b": 4.4},
         "parts": [part("a", "partition_glass", {"length": "=length_a"}, at={"pos": [0, 0, 0], "yaw": 0}),
                   part("c", "wall_corner_concrete", {"angle": 90.0, "arm": 0.4, "thickness": 0.12}, snap=sn("a", "a", "end")),
                   part("b", "partition_glass", {"length": "=length_b"}, snap=sn("c", "start", "b"))]})
    add({"id": "window_assembly", "name": "Window and frame assembly", "kits": ["shared", "corporate", "medtac"],
         "description": "A wall with a framed window opening, a projecting sill under it, skirting and cornice along its inside face.",
         "params": {"length": 4.0},
         "parts": [part("wall", "wall_window_opening", {"length": "=length"}, at={"pos": [0, 0, 0], "yaw": 0}),
                   part("sill", "window_sill", {"length": 1.9}, snap=sn("wall", "mount", "face_mid_a", up=0.86)),
                   part("skirt", "trim_skirting", {"length": "=length"}, snap=sn("wall", "mount", "face_base_a")),
                   part("cornice", "trim_cornice", {"length": "=length"}, snap=sn("wall", "mount", "face_top_a"))]})
    add({"id": "containment_airlock", "name": "Containment airlock", "kits": ["medtac"],
         "description": "A closed rectangular cell, 3.0 by 2.4 m on its centrelines, with a containment door in each long wall: two walls, four corners and two side walls snapped into a ring.",
         "params": {},
         "parts": [part("a", "door_containment", {"length": 1.8}, at={"pos": [0.6, 0, 0], "yaw": 0}),
                   part("c1", "wall_corner_concrete", {"angle": 90.0, "arm": 0.6}, snap=sn("a", "a", "end")),
                   part("s1", "wall_concrete_variable", {"length": 1.2}, snap=sn("c1", "start", "b")),
                   part("c2", "wall_corner_concrete", {"angle": 90.0, "arm": 0.6}, snap=sn("s1", "a", "end")),
                   part("b", "door_containment", {"length": 1.8}, snap=sn("c2", "start", "b")),
                   part("c3", "wall_corner_concrete", {"angle": 90.0, "arm": 0.6}, snap=sn("b", "a", "end")),
                   part("s2", "wall_concrete_variable", {"length": 1.2}, snap=sn("c3", "start", "b")),
                   part("c4", "wall_corner_concrete", {"angle": 90.0, "arm": 0.6}, snap=sn("s2", "a", "end"))],
         "connect": [["c4", "b", "a", "start"]]})
