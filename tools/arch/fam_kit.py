"""Handcrafted components: modules of data/kit.json (Blender-built and adapted third-party) given sockets."""
from catalog_lib import *
from fam_structural import ROT

KIT_MATS = {"surface": "pbr_concrete_grey", "variants": ["clean", "aged", "dirty"], "colours": ["grey", "dark", "light"]}


def kit(add, id, name, cat, group, kits, kit_id, desc, sockets, mats=None, rot=None, tags=None):
    add(id=id, name=name, category=cat, group=group, kits=kits, creation="handcrafted", generator="kit", kit=kit_id, description=desc, params={}, ranges={},
        materials=KIT_MATS if mats is None else mats, rotation=rot or {"snap_deg": 90, "free": False}, tags=(tags or []) + ["handcrafted"], sockets=sockets)


def register(add):
    ALL = ["shared", "medtac", "corporate", "industrial"]
    kit(add, "wall_concrete_kit", "Handcrafted concrete wall section", "wall", "wall", ALL, "kit_inst_wall_plain_240_h334",
        "The kit's plain 2.4 m wall panel, 3.34 m high (0.148 m thick), re-materialled from drywall to concrete.", kit_wall_sockets(0.0, 2.4, 0.148, 3.34), rot=ROT, tags=["structural"])
    kit(add, "wall_corner_kit", "Handcrafted corner wall", "corner", "structural", ALL, "kit_inst_corner_inside_060_h334",
        "The kit's square corner: two 0.6 m arms meeting at 90 degrees, vertex at the origin.",
        [sock("a", "wall_end", [-0.6, 0, 0], [-1, 0, 0], 0.148, 3.34), sock("b", "wall_end", [0, 0, 0.6], [0, 0, 1], 0.148, 3.34)], tags=["structural", "corner"])
    kit(add, "door_single_kit", "Single door assembly", "door", "opening", ALL, "kit_inst_doorway_single_240_h334",
        "A 2.4 m wall panel with a framed single-door opening (1.55 x 2.12 m). Does not rotate off the 90 degree grid.", kit_wall_sockets(-1.2, 1.2, 0.154, 3.34), tags=["opening", "door"])
    kit(add, "door_double_kit", "Double-door assembly", "door", "opening", ALL, "kit_inst_doorway_double_360_h334",
        "A 3.6 m wall panel with a framed double-door opening (2.4 x 2.12 m).", kit_wall_sockets(-1.8, 1.8, 0.154, 3.34), tags=["opening", "door"])
    kit(add, "window_kit", "Window assembly", "window", "opening", ALL, "kit_inst_window_intact_240_h334",
        "A 2.4 m wall panel with a glazed 1.2 m window, sill 0.95 m. It is 0.2 m thick: within the thickness tolerance of 0.15 m walls.", kit_wall_sockets(-1.2, 1.2, 0.2, 3.34), tags=["opening", "window"])
    kit(add, "column_concrete_kit", "Structural column", "column", "structural", ALL, "kit_ind_column_concrete_040_h334",
        "A 0.5 m square concrete column, 3.34 m high. Four wall faces take walls up to its height; the top carries beams.",
        [sock("px", "wall_end", [0.25, 0, 0], [1, 0, 0], 0.15, 3.34, ["accept_lower"]), sock("nx", "wall_end", [-0.25, 0, 0], [-1, 0, 0], 0.15, 3.34, ["accept_lower"]),
         sock("pz", "wall_end", [0, 0, 0.25], [0, 0, 1], 0.15, 3.34, ["accept_lower"]), sock("nz", "wall_end", [0, 0, -0.25], [0, 0, -1], 0.15, 3.34, ["accept_lower"]),
         sock("top", "support_top", [0, 3.34, 0], [0, 1, 0], 0.5)], mats={"surface": "pbr_concrete_grey"}, rot=ROT, tags=["structural", "column"])
    kit(add, "column_steel_kit", "Steel column (handcrafted)", "column", "structural", ["industrial", "shared"], "kit_ind_column_steel_025_h334",
        "A yellow-banded steel column, 0.36 m, 3.34 m high, with four wall faces and a beam seat.",
        [sock("px", "wall_end", [0.18, 0, 0], [1, 0, 0], 0.15, 3.34, ["accept_lower"]), sock("nx", "wall_end", [-0.18, 0, 0], [-1, 0, 0], 0.15, 3.34, ["accept_lower"]),
         sock("pz", "wall_end", [0, 0, 0.18], [0, 0, 1], 0.15, 3.34, ["accept_lower"]), sock("nz", "wall_end", [0, 0, -0.18], [0, 0, -1], 0.15, 3.34, ["accept_lower"]),
         sock("top", "support_top", [0, 3.34, 0], [0, 1, 0], 0.36)], mats={}, rot=ROT, tags=["structural", "column", "steel"])
    kit(add, "wall_tiled_med_kit", "Tiled clinical wall", "wall", "wall", ["medtac"], "kit_med_wall_tiled_240_h334",
        "A 2.4 m clinical wall with white tile to head height and a painted upper band (0.148 m).", kit_wall_sockets(0.0, 2.4, 0.148, 3.34), mats={}, rot=ROT, tags=["structural", "clinical"])
    kit(add, "partition_glazed_kit", "Glazed partition (handcrafted)", "partition", "wall", ["medtac", "corporate"], "kit_inst_partition_glazed_240_h334",
        "A 2.4 m partition with a framed glass band over a solid base (0.148 m).", kit_wall_sockets(-1.2, 1.2, 0.148, 3.34), mats={}, tags=["interior", "glass"])
    kit(add, "wall_cladding_kit", "Industrial cladding wall", "wall", "wall", ["industrial"], "kit_ind_wall_cladding_240_h334",
        "A 2.4 m heavy clad wall, 0.3 m thick, two-tone concrete: joins the 0.3 m reinforced walls.", kit_wall_sockets(0.0, 2.4, 0.3, 3.34), mats={}, rot=ROT, tags=["structural", "industrial"])
    kit(add, "ceiling_grid_kit", "Ceiling grid tile", "ceiling", "floor_ceiling", ["medtac", "corporate"], "kit_inst_ceiling_grid_240",
        "A 2.4 m square ceiling-grid module with tiles, 3 cm thick, origin at its corner. Placed under a slab or between walls with place_at.", [], mats={}, rot=ROT, tags=["ceiling", "suspended"])
    kit(add, "duct_straight_kit", "Ventilation duct (handcrafted)", "duct", "infrastructure", ["industrial", "medtac"], "kit_ind_duct_straight_240",
        "A 2.4 m round-cornered duct with flanges, hung from the ceiling line against a wall.", [sock("mount", "hang_top", [1.2, 0.166, -0.216], [0, 0, -1], 2.4, 0.332)], mats={}, rot=ROT, tags=["infrastructure", "duct"])
    kit(add, "cabletray_kit", "Cable tray (handcrafted)", "cable", "infrastructure", ["industrial", "medtac"], "kit_inst_cabletray_240",
        "A 2.4 m cable tray with cables, mounted on a wall face at any height.", [sock("mount", "trim_mid", [1.2, 0.0, -0.154], [0, 0, -1], 2.4, 0.06)], mats={}, rot=ROT, tags=["infrastructure", "cable"])
    kit(add, "pipe_straight_kit", "Service pipe (handcrafted)", "pipe", "infrastructure", ["industrial", "medtac"], "kit_ind_pipe_straight_240",
        "A 2.4 m, 0.14 m service pipe, mounted on a wall face at any height.", [sock("mount", "trim_mid", [1.2, -0.0695, -0.0695], [0, 0, -1], 2.4, 0.139)], mats={}, rot=ROT, tags=["infrastructure", "pipe"])
    kit(add, "trim_crashrail_kit", "Crash rail", "trim", "detail", ["medtac"], "kit_med_trim_crashrail_240",
        "A 2.4 m corridor crash rail at 0.855 m: mounts on a wall face with `up` = 0.855.", [sock("mount", "trim_mid", [1.2, 0.855, 0.0], [0, 0, -1], 2.4, 0.09)], mats={}, rot=ROT, tags=["trim", "clinical"])
    kit(add, "light_panel_kit", "Ceiling light panel", "light", "detail", ["medtac", "corporate", "industrial", "shared"], "kit_inst_light_panel_060",
        "A 0.6 m recessed light panel with its lamp. Decorative: placed freely on a ceiling, no sockets.", [], mats={}, rot=ROT, tags=["light"])
