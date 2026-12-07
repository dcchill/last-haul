"""Wall components: concrete, reinforced, partitions, industrial metal, laboratory panels, glass,
security, damaged, transitions, recesses, curtain glass."""
from catalog_lib import *
from fam_structural import CONCRETE, ROT

DRYWALL = {"surface": "pbr_drywall_white", "trim": "pbr_metal_painted_grey", "glass": "pbr_glass_clear", "detail": "pbr_stainless_brushed", "accent": "pbr_metal_painted_yellow", "leaf": "pbr_metal_painted_grey",
           "variants": ["clean", "aged", "dirty"], "colours": ["white", "cream", "grey"],
           "finish_set": "drywall", "finish_pool": ["clean", "aged", "stained", "damaged"]}
METAL = {"surface": "pbr_steel_galvanised", "trim": "pbr_steel_dark", "glass": "pbr_glass_clear", "detail": "pbr_steel_dark", "accent": "pbr_metal_painted_yellow", "leaf": "pbr_steel_dark",
         "variants": ["clean", "aged", "rusted"], "colours": [], "finish_set": "metal", "finish_pool": ["clean", "aged", "rusted", "painted"]}
SEC = {**CONCRETE, "surface": "pbr_concrete_dark", "detail": "pbr_steel_dark", "trim": "pbr_steel_dark", "colours": ["dark", "grey"]}


def wall(add, id, name, desc, params, materials, tags, group="wall", kits=("shared",), category="wall", ranges=None, **kw):
    add(id=id, name=name, category=category, group=group, kits=list(kits), creation=kw.pop("creation", "procedural"), generator="wall", description=desc,
        params=params, ranges=ranges if ranges is not None else WALL_RANGES, materials=materials, rotation=ROT, tags=tags, socket_template="wall", **kw)


def register(add):
    wall(add, "wall_concrete_straight", "Straight concrete wall", "A 2.4 m concrete wall panel, fixed length, standard 3.34 m height. Control joints optional.",
         wall_params(2.4, 3.34), CONCRETE, ["structural", "concrete"], kits=("shared", "medtac", "corporate", "industrial"), ranges={**WALL_RANGES, "length": [2.4, 2.4]})
    wall(add, "wall_concrete_variable", "Variable-length concrete wall", "A concrete wall of any length 0.3-12 m and any height 2.4-6 m, with optional openings, control joints and surface finish.",
         wall_params(4.0, 3.34), CONCRETE, ["structural", "concrete", "variable"], kits=("shared", "medtac", "corporate", "industrial"))
    wall(add, "wall_concrete_taper", "Tapered concrete wall", "A wall whose top rises or falls linearly from `height` to `height_end` (0 = no taper): the transition between two ceiling heights.",
         wall_params(4.0, 3.34, height_end=4.24), CONCRETE, ["structural", "concrete", "transition"], kits=("shared",))
    wall(add, "wall_step_transition", "Stepped wall transition", "A wall that steps from one height to another at `top_profile` (a repeated x is a step): a split-level or two-ceiling-height transition with a square shoulder.",
         wall_params(4.0, 3.34, top_profile=[[0.0, 3.34], [2.0, 3.34], [2.0, 4.24], [4.0, 4.24]]), CONCRETE, ["structural", "concrete", "transition", "split-level"], kits=("shared", "industrial"))
    wall(add, "wall_door_opening", "Wall with door opening", "A procedural wall with a door opening (no leaf). Opening position, width and height are parameters.",
         wall_params(4.0, 3.34, openings=[opening("door", width=1.2, height=2.2)]), CONCRETE, ["structural", "opening", "door"], kits=("shared",))
    wall(add, "wall_window_opening", "Wall with window opening", "A procedural wall with a glazed window opening; the glass is a separate material slot.",
         wall_params(4.0, 3.34, openings=[opening("window", width=1.6, height=1.2, sill=0.95)]), CONCRETE, ["structural", "opening", "window"], kits=("shared", "corporate"))
    wall(add, "wall_door_leaf_hybrid", "Wall with door opening and handcrafted leaf", "Hybrid: a procedural wall whose door opening is sized for the handcrafted solid door leaf, which is instanced into it.",
         wall_params(4.0, 3.34, openings=[opening("door", width=1.55, height=2.12, leaf="kit_inst_doorleaf_solid_155", frame=False)]), CONCRETE, ["structural", "opening", "door", "hybrid"], kits=("shared",), creation="hybrid")
    wall(add, "partition_interior", "Interior partition", "A thin drywall partition, 0.1 m, 2.7 m high by default; it meets structural walls within the thickness tolerance.",
         wall_params(3.0, 2.7, 0.10), DRYWALL, ["interior", "light"], category="partition", kits=("shared", "corporate", "medtac"), ranges={**WALL_RANGES, "height": [2.2, 4.0], "thickness": [0.08, 0.15]})
    wall(add, "wall_reinforced", "Reinforced concrete wall", "A 0.3 m reinforced wall with pilasters and a plinth: load-bearing walls of plants, vaults and loading halls. Pilaster pitch is `pitch`.",
         wall_params(4.8, 3.34, 0.30, style="pilastered", pitch=2.4), {**CONCRETE, "detail": "pbr_concrete_dark"}, ["structural", "concrete", "reinforced"], kits=("shared", "industrial", "medtac"))
    wall(add, "wall_industrial_metal", "Industrial metal wall", "Corrugated steel cladding on a light frame, 0.15 m: sheds, loading bays, maintenance halls. Rib pitch is `pitch`.",
         wall_params(4.8, 3.34, 0.15, style="ribbed", pitch=0.3), METAL, ["industrial", "metal"], kits=("industrial",))
    wall(add, "wall_lab_panel", "Laboratory wall panel", "A clean prefabricated laboratory wall with panel reveals every `pitch` metres and a kick band: the MedTac standard wall.",
         wall_params(4.8, 3.34, 0.15, style="panelled", pitch=1.2), DRYWALL, ["interior", "laboratory"], kits=("medtac",))
    wall(add, "partition_glass", "Glass partition", "A glazed partition on a solid base band: one long window of `mullions` equal panes. Observation corridors, conference rooms, reception.",
         wall_params(4.0, 3.34, 0.12, openings=[opening("window", x="c", width=3.6, height=2.1, sill=0.9, mullions=2)]), DRYWALL, ["interior", "glass", "partition"], category="partition", kits=("medtac", "corporate"),
         ranges={**WALL_RANGES, "thickness": [0.08, 0.2]})
    wall(add, "wall_curtain_glass", "Glass curtain wall", "A large glazed facade panel: almost the full height in glass with a mullion grid and a low solid kerb. Exterior walls of offices and lobbies.",
         wall_params(3.0, 3.34, 0.15, openings=[opening("window", x="c", width=2.6, height=2.9, sill=0.2, mullions=3)]), {**CONCRETE, "trim": "pbr_steel_dark"}, ["exterior", "glass", "facade"], kits=("corporate", "medtac"))
    wall(add, "wall_security", "Reinforced security wall", "A 0.4 m dark concrete wall with riveted steel plate seams: vaults, armouries and containment cells.",
         wall_params(4.8, 3.34, 0.40, style="plated", pitch=1.2), SEC, ["structural", "concrete", "security"], kits=("medtac", "industrial"))
    wall(add, "wall_concrete_damaged", "Damaged concrete wall", "A wall with a seeded broken top edge (`damage` 0..1, `variation_seed`) and a water-damaged finish. The ends stay full height so it still joins its neighbours.",
         wall_params(4.0, 3.34, damage=0.6, variation_seed=1), CONCRETE, ["structural", "concrete", "damaged"], kits=("shared", "industrial", "medtac"))
    wall(add, "wall_thickness_transition", "Wall thickness transition", "A short wall that grows from `thickness` to `thickness_end` along its length (a trapezoid in plan, centreline straight): joins a thin partition to a thick structural wall without a step.",
         wall_params(0.8, 3.34, 0.15, thickness_end=0.30), CONCRETE, ["structural", "transition", "thickness"], kits=("shared", "medtac", "industrial"), ranges={**WALL_RANGES, "length": [0.4, 4.0]})
    wall(add, "wall_recess", "Wall with niche", "A 0.3 m wall with a recessed niche (`depth`, either face): equipment alcoves, display recesses, fire-equipment bays.",
         wall_params(3.0, 3.34, 0.30, openings=[opening("recess", width=1.0, height=1.4, sill=0.8, depth=0.15, side=1)]), CONCRETE, ["detail", "recess"], group="detail", kits=("medtac", "corporate", "industrial"))
