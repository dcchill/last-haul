"""Source contracts for the Woodlands corrective property kits.

Check the scene roots reached by the lot builders, including generated names.
A material on an unused mesh does not cover a missing finish on a live mesh.
"""
import re


def _library(w, name, required):
    path = w.COVE / (name + ".glb")
    w.recovery_import(path)
    model = w.glb(path)
    scene = model["scenes"][model.get("scene", 0)]
    meshes = {}
    for index in scene["nodes"]:
        node = model["nodes"][index]
        if "mesh" not in node:
            continue
        key = node["name"]
        w.require(key not in meshes, f"{name}: duplicate node {key}")
        parts = model["meshes"][node["mesh"]]["primitives"]
        w.require(parts and all({"POSITION", "NORMAL", "TEXCOORD_0"} <= p["attributes"].keys()
                                and "material" in p for p in parts), f"{name}/{key}: missing surface data")
        slots = {model["materials"][p["material"]]["name"] for p in parts}
        w.require((name, key) == ("fleet", "tractor") or not any(s.startswith("farm_") for s in slots),
                  f"{name}/{key}: tractor-only finish")
        meshes[key] = slots
    for key, finishes in required.items():
        w.require(key in meshes, f"{name}: missing node {key}")
        missing = set(finishes.split()) - meshes[key]
        w.require(not missing, f"{name}/{key}: missing finishes {sorted(missing)}")
    return set().union(*meshes.values())


def _samplers(w, shader, owner, channels):
    # Test both ends of each link. A correctly packed map can still be
    # plugged into a different channel or bypassed in the fragment shader.
    # The tractor and road vehicle shaders have several identically named
    # inputs. Only count writes to the material using this particular shader.
    assignment = f'.shader=preload("res://shaders/{shader}")'
    code = w.bindings(w.DEM / owner, assignment)
    methods = (re.sub(r"\s+", "", body) for body in re.split(r"^func ", code, flags=re.M))
    compact = next(body for body in methods if assignment in body)
    for key, value in channels.items():
        w.require(f'set_shader_parameter("{key}",{value})' in compact, f"{owner}: input {key}")
    source = w.bindings(w.ROOT / "shaders" / shader, *(f"texture({key}," for key in channels))
    for key in channels:
        sampler = re.search(rf"sampler2D\s+{key}\s*:(.*?);", source)
        w.require(sampler and "mipmap" in sampler[1]
                  and ("source_color" in sampler[1]) == (key in {"slab", "chaff", "paint", "oxide"})
                  and ("hint_normal" in sampler[1]) == (key in {"fracture", "stem", "relief", "pitting"}),
                  f"{shader}: incorrect sampler {key}")


def _literal_fittings(source, kit):
    ids = re.findall(rf'fitting\(\s*{kit}\s*,\s*"(\w+)"\s*,', source)
    return dict.fromkeys(ids, "")


def check_kits():
    # Called from woodlands.check_recovery, including the mutation tests.
    import woodlands as w

    cook = w.ROOT / "tools/maps/woodlands"
    for kit in ("grange", "fleet", "motor_service", "merchants", "homestead"):
        w.bindings(cook / (kit + ".py"), f"save('{kit}.glb')")
    props = w.DEM / "cove_building.gd"
    library = w.DEM / "cove_fittings.gd"
    w.bindings(library, 'load(ROOT+path+".glb").instantiate()', 'mesh.resource_name = str(item.name)',
               'elif slot.begins_with("road_"): mesh.surface_set_material(i,_motor_finish(slot))',
               'else: mesh.surface_set_material(i,finish(slot))',
               'load(path+"_normal.jpg")', 'load(path+"_orm.jpg")', 'load(path+"_albedo.jpg")')

    barn = {"feed_buggy": "patina zinc rubber oxide", "hay_fork": "oak iron turned",
            "slider": "iron corroded zinc", "pull": "iron bolt ironwood",
            "slate_marker": "cast", "tackle": "ironwood kraft zinc"}
    w.bindings(props, 'preload("res://scripts/world/terrain/cove_grange.gd")',
               'GRANGE.new(self).sliders(', 'GRANGE.new(self).hay_door()', 'stable.stalls()', 'stable.feed()',
               '"thresh" if barn', 'const CAST := "res://assets/terrain/cove/market/cracked_concrete_02"')
    w.bindings(w.DEM / "cove_grange.gd", *(f'lot.fitting("grange","{key}",' for key in barn),
               'preload("res://scripts/world/terrain/cove_hay.gd").chaff()')
    used = _library(w, "grange", barn)
    _samplers(w, "cove_thresh.gdshader", "cove_building.gd", {
        "slab": 'load(CAST+"_diffuse.jpg")', "fracture": 'load(CAST+"_nor_gl.jpg")',
        "arm": 'load(CAST+"_arm.jpg")', "chaff": 'load("res://assets/terrain/cove/hay_albedo.png")',
        "stem": 'load("res://assets/terrain/cove/hay_normal.png")',
        "dust": 'load("res://assets/materials/shared/wear_mask.jpg")'})
    for suffix in ("diffuse", "nor_gl", "arm"):
        w.recovery_import(w.COVE / "market" / f"cracked_concrete_02_{suffix}.jpg")
    for suffix in ("albedo", "normal", "orm"):
        w.recovery_import(w.COVE / f"hay_{suffix}.png")

    vehicles = {"car_green": "road_pine", "car_rust": "road_oxide", "pickup_truck": "road_red",
                "truck_box": "road_white road_blue rubber", "delivery_van": "road_white road_blue fleet_glass"}
    w.require(set(w.table("cove_fittings", "VEHICLES")) == vehicles.keys(), "Fleet dispatch")
    w.bindings(props, 'elif id in library.VEHICLES: parts = [fittings("fleet").fit(id,bounds)]')
    w.bindings(cook / "fleet.py", "from road_fleet import sedan", "running(w,r,axles,truck)",
               *(f"{'sedan' if k.startswith('car_') else 'commercial'}('{k}'," for k in vehicles))
    w.bindings(cook / "fidelity/road_fleet.py", "def sedan(", "def running(", "def lower(", "def cab(")
    for builder, names in {"cove_town": ["car_green", "car_rust", "delivery_van"],
                           "cove_intake": ["truck_box", "delivery_van"], "cove_building": ["pickup_truck"],
                           "cove_mill": ["pickup_truck"], "cove_crossings": ["pickup_truck"],
                           "school/campus": ["delivery_van", "pickup_truck"]}.items():
        w.bindings(w.DEM / (builder + ".gd"), *(f'prop("{key}",' for key in names))
    w.bindings(w.DEM / "school/campus.gd", 'fittings("fleet").meshes.pickup_truck',
               'mat.resource_name=="road_red"', 'mat.duplicate() as ShaderMaterial',
               'paint.set_shader_parameter("tint",Color(fittings("fleet").SURFACE["fleet_olive"][1]))',
               'local.surface_set_material(i,paint)', 'prop_batches[local] = prop_batches[pickup]')
    used |= _library(w, "fleet", {k: v + " road_tread road_glass road_ink fleet_frame" for k, v in vehicles.items()})
    gear = {"parts_bench": "oak turned road_ink", "trolley_jack": "road_scarlet bolt",
            "rolling_chest": "turned road_scarlet", "store_rack": "road_sage kraft",
            "compressor": "road_blue brass", "air_reel": "road_amber rubber",
            "shop_crane": "road_scarlet turned", "stack": "road_tread"}
    town = w.bindings(w.DEM / "cove_town.gd", 'const SERVICE := "motor_service"',
                      'fitting(SERVICE,"hydraulic_lift",', 'fitting(SERVICE,"service_slab",',
                      'fitting(SERVICE,id,p,axes)', *(f'_service_gear("{k}",' for k in gear))
    service = _literal_fittings(town, "SERVICE")
    service.update({f"service_notice{i}": "road_ink" for i in [7, 8, 12, 13, 15]})
    service.update(gear, hydraulic_lift="road_blue turned road_amber road_ink", service_slab="road_floor",
                   bay_letters="road_scarlet road_ink opal")
    used |= _library(w, "motor_service", service)
    _samplers(w, "cove_motor.gdshader", "cove_fittings.gd", {
        "paint": "paint.albedo_texture", "relief": "paint.normal_texture", "orm": "paint.roughness_texture",
        "oxide": "rust.albedo_texture", "pitting": "rust.normal_texture",
        "damage": 'preload("res://assets/materials/shared/wear_mask.jpg")'})
    w.bindings(library, 'preload("res://assets/terrain/cove/motor_print.png")', 'Color(FINISHES[slot])',
               'finish("cast" if slot=="road_floor" else "rubber" if slot=="road_tread" else "redpaint")')
    road = {key for key in used if key.startswith("road_")}
    w.require(road == set(w.table("cove_fittings", "FINISHES")) | {"road_ink", "road_glass"}, "Motor finishes")

    shops = w.bindings(w.DEM / "cove_commerce.gd", 'const SHOPS := "merchants"',
                       'lot.fitting(SHOPS,SIGNS[plan[6]],', 'lot.fitting(SHOPS,"sundry"+str(product),',
                       'lot.fitting(SHOPS,"department"+str(section),', 'lot.fitting(SHOPS,"pill_drawers",')
    signs = w.table("cove_commerce", "SIGNS")
    identity = {"Cove Diner": "diner_sign", "Pharmacy": "dispensary_sign", "Post Office": "post_sign",
                "Hardware": "tool_sign", "Mountain Hotel": "lodging_sign", "Sheriff": "county_sign",
                "Barber": "tonsorial_sign", "Valley Bank": "loan_sign"}
    plans = w.table("cove_commerce", "PLANS")
    for title, sign in identity.items():
        w.require(title in plans and 0 <= plans[title][6] < len(signs) and signs[plans[title][6]] == sign,
                  f"Merchant sign for {title}")
    stock = w.table("cove_commerce", "DEPARTMENTS")
    width = w.table("cove_commerce", "STOCK_WIDTH")
    w.require(len(stock) == 3 and all(len(rows) == 4 and all(len(row) == 4 for row in rows) for rows in stock)
              and len(width) == 16 and all(size > 0 for size in width)
              and {i for rows in stock for row in rows for i in row} == set(range(len(width))),
              "Pharmacy product range")
    items = _literal_fittings(shops, "SHOPS")
    w.bindings(props, 'fitting("merchants","script_header",')
    variants = "script_header staff_plate delivery_plate bulkhead base plinth spandrel socle".split()
    items.update(dict.fromkeys(signs + variants, ""))
    items.update({f"sundry{i}": "merchant_print" for i in range(len(width))})
    items.update({f"department{i}": "merchant_print" for i in range(len(stock))})
    items.update(pill_drawers="walnut brass merchant_print", script_awning="shop_canvas kraft", rx_disc="shop_green")
    used |= _library(w, "merchants", items)

    w.bindings(props, 'fittings("homestead").meshes[kind]', 'if id=="coffee_table": kind = "reading"',
               'fitting("homestead","single" if id=="bed_single" else "double",')
    w.bindings(w.DEM / "cove_frontage.gd", 'preload("res://scripts/world/terrain/cove_residence.gd")',
               'HOUSE.parlor(lot)', 'HOUSE.cabin(lot)', 'HOUSE.window(', 'HOUSE.entry(lot)')
    house = w.bindings(w.DEM / "cove_residence.gd", 'const KIT := "homestead"', 'finish("homestead_dogwood")',
                       'lot.fitting(KIT,pair,', 'lot.fitting(KIT,style,', 'lot.fitting(KIT,"place",')
    rooms = _literal_fittings(house, "KIT")
    rooms.update(dining="homestead_check oak", breakfast="homestead_spruce oak", reading="mosscloth denim",
                 parlor="homestead_spruce", cafe="homestead_check", storm="walnut", shutter="homestead_pine",
                 landscape="homestead_ridge", single="homestead_coverlet", double="homestead_coverlet")
    used |= _library(w, "homestead", rooms)
    finishes = w.bindings(library, 'load(ROOT+key+".png")',
                          'load(ROOT+"homestead/"+key.trim_prefix("homestead_")+".jpg")')
    # Require the print-specific branches as well as their files. Otherwise
    # a removed condition silently restores a generic base colour on import.
    prints = set(re.findall(r'"(\w+)"', finishes.split("func finish(", 1)[1]))
    w.require("merchant_print" in prints, "Merchant print dispatch")
    w.recovery_import(w.ROOT / "assets/materials/shared/wear_mask.jpg")
    for label in ("merchant_print", "motor_print"):
        w.recovery_import(w.COVE / (label + ".png"))
        w.bindings(cook / (label + ".py"), label + ".png")
    for fabric in ("check", "spruce", "coverlet", "dogwood", "ridge"):
        w.require("homestead_" + fabric in prints, f"Homestead print dispatch {fabric}")
        w.recovery_import(w.COVE / "homestead" / (fabric + ".jpg"))
    w.bindings(cook / "homestead_textiles.py", "def print_block(")

    # The tractor's special castings are covered by check_recovery. Paint,
    # corrosion and wallpaper are material lookups outside the imported slots.
    used -= road | set(w.table("cove_fittings", "FINISH"))
    used.update(["cast", "rubber", "redpaint", "corroded", "homestead_dogwood"])
    surfaces = w.table("cove_fittings", "SURFACE")
    w.require(used <= surfaces.keys(), f"Missing finishes {sorted(used-surfaces.keys())}")
    for material in {surfaces[key][0] for key in used - {"merchant_print"}}:
        for suffix in ("albedo", "normal", "orm"):
            w.recovery_import(w.ROOT / "assets/materials" / material / f"{material}_{suffix}.jpg")
