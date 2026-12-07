"""Stairs, landings and railings."""
from catalog_lib import *
from fam_structural import ROT
from fam_floors import FP, FR, FLOOR_FIN


def stair(add, id, name, desc, style, mats, kits, tags, width=1.2):
    add(id=id, name=name, category="stair", group="stair", kits=kits, creation="procedural", generator="stair", description=desc,
        params={"rise": 3.0, "tread": 0.28, "width": width, "style": style}, ranges={"rise": [0.5, 8.0], "tread": [0.2, 0.4], "width": [0.7, 3.0]},
        materials=mats, rotation=ROT, tags=tags)


def register(add):
    stair(add, "stair_standard", "Standard staircase", "A straight flight of rubber-faced treads with open risers on steel stringers. `rise` is divided into whole steps of 12-22 cm. Offices, labs, stairwells.", "standard",
          {"surface": "pbr_metal_painted_grey", "tread": "pbr_rubber_black", "trim": "pbr_steel_dark", "variants": ["clean", "aged", "dirty"], "colours": []}, ["shared", "corporate", "medtac"], ["stair", "standard"])
    stair(add, "stair_concrete", "Concrete staircase", "A solid cast flight with a 0.25 m soffit: fire stairs and main stairwells.", "concrete",
          {"surface": "pbr_concrete_grey", "variants": ["clean", "aged", "dirty", "weathered"], "colours": ["grey", "dark", "light"], "finish_set": "concrete", "finish_pool": ["clean", "aggregate", "cracked"]}, ["shared", "corporate", "medtac", "industrial"], ["stair", "concrete"])
    stair(add, "stair_industrial", "Industrial staircase", "Open grating treads between deep yellow channel stringers: plant rooms, catwalks, gantries.", "industrial",
          {"surface": "pbr_steel_dark", "trim": "pbr_steel_galvanised", "detail": "pbr_steel_dark", "accent": "pbr_metal_painted_yellow", "variants": ["clean", "aged", "rusted"], "colours": []}, ["industrial"], ["stair", "industrial", "steel"])
    stair(add, "stair_metal", "Metal staircase", "A closed-riser steel flight on channel stringers: service stairs and mezzanines.", "metal",
          {"surface": "pbr_steel_dark", "trim": "pbr_steel_galvanised", "variants": ["clean", "aged", "rusted"], "colours": []}, ["industrial", "medtac"], ["stair", "metal", "steel"])
    add(id="landing_slab", name="Landing", category="landing", group="stair", kits=["shared", "medtac", "industrial", "corporate"], creation="procedural", generator="floor",
        description="A 1.5 m square steel landing, top at `elevation`. Its edges are floor_edge sockets (stairs and floors join them at the same level) and rail_seat sockets (railings stand on them).",
        params={**FP, "size": [1.5, 1.5], "thickness": 0.12, "elevation": 3.0, "pattern": "plate"}, ranges=FR,
        materials={"floor": "pbr_steel_dark", "surface": "pbr_steel_dark", "detail": "pbr_steel_galvanised", "variants": ["clean", "aged", "rusted"], "colours": [], "finish_set": "metal", "finish_pool": ["clean", "aged", "rusted"]},
        rotation=ROT, tags=["stair", "landing", "floor"], socket_template="slab")
    rp = {"length": 2.4, "height": 1.05, "spacing": 1.2, "rise": 0.0, "style": "standard"}
    rr = {"length": [0.3, 8.0], "height": [0.9, 1.3], "spacing": [0.6, 2.4], "rise": [-4.0, 4.0]}
    add(id="railing_standard", name="Railing", category="railing", group="stair", kits=["shared", "corporate", "medtac"], creation="procedural", generator="railing",
        description="A post-and-rail railing 1.05 m high with a top and two intermediate rails. Seats on a slab, landing or stair edge (`rail_base` to `rail_seat`), chains end to end, or climbs with a stair (`rise`).",
        params=dict(rp), ranges=rr, materials={"trim": "pbr_stainless_brushed", "variants": ["clean", "aged"], "colours": []}, rotation=ROT, tags=["railing"])
    add(id="guardrail_industrial", name="Industrial guardrail", category="railing", group="stair", kits=["industrial"], creation="procedural", generator="railing",
        description="A heavy guardrail with steel posts, two rails and a yellow toe board: catwalks, platforms and stair voids.",
        params={**rp, "style": "guard", "height": 1.1}, ranges=rr, materials={"trim": "pbr_metal_painted_yellow", "accent": "pbr_metal_painted_yellow", "variants": ["clean", "aged", "rusted"], "colours": []}, rotation=ROT, tags=["railing", "industrial"])
    add(id="railing_glass", name="Glass balustrade", category="railing", group="stair", kits=["corporate", "medtac"], creation="procedural", generator="railing",
        description="A frameless glass panel balustrade with a steel cap rail and posts: atria, mezzanines, reception stairs.",
        params={**rp, "style": "glass", "length": 2.4}, ranges=rr, materials={"trim": "pbr_stainless_brushed", "glass": "pbr_glass_clear", "variants": ["clean", "aged"], "colours": []}, rotation=ROT, tags=["railing", "glass"])
