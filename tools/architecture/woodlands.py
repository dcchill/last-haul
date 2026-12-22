"""Audit the deployed Woodlands families and join their evidence to the regional ledger."""
import ast
import csv
import hashlib
import json
import re
import struct
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
DEM = ROOT / "scripts/world/terrain"
COVE = ROOT / "assets/terrain/cove"
PHOTO = ROOT / "Documentation/Environment/Photoreal"
PROOF = PHOTO / "Woodlands/Phase2"
BENCHMARK = [
    "10166cdeaf48178e4e8430c182f0c501b1f21a7ecbe85351ec038559426c63f0",
    "5ed6cd70b01c67c3ca459475f770f4c60a2f2165726f57ca8a98dbe6897f22b0",
    "7f56ff850f5ddf54dace2eac13b83368884f10096b407f58f195a9b539c9ab19",
    "e9a69721295fda433c11c031a72abaf68b78c968434997171f0dc6929ac810ff",
]


def require(condition, message):
    if not condition:
        raise ValueError("Woodlands survey: " + str(message))


def table(file, name):
    text = (DEM / (file + ".gd")).read_text(encoding="utf8")
    # Only literal data tables. Reject expressions, references and duplicate keys.
    source = text.split("const " + name + " := ", 1)[1]
    end = {"{": "}", "[": "]"}[source[0]]
    depth = 0
    for i, c in enumerate(source):
        depth += int(c == source[0]) - int(c == end)
        if depth == 0:
            code = re.sub(r'\b(true|false)\b', lambda m: m[0].title(), source[:i+1])
            parsed = ast.parse(code, mode="eval").body
            value = ast.literal_eval(parsed)
            if isinstance(value, dict):
                require(len(value) == len(parsed.keys), "Duplicate " + name)
            return value
    raise ValueError("Unclosed survey table " + file + "." + name)


def imported(path):
    require(path.is_file() and path.stat().st_size and Path(str(path)+".import").is_file(), path)
    return path


def glb(path):
    with imported(path).open("rb") as stream:
        magic, version, size, length, kind = struct.unpack("<4sIII4s", stream.read(20))
        require((magic, version, size, kind) == (b"glTF", 2, path.stat().st_size, b"JSON"), path)
        return json.loads(stream.read(length))


def check_sources():
    refs = sorted((ROOT / "Documentation/Architecture/Benchmark").glob("*.webp"))
    require([hashlib.sha256(p.read_bytes()).hexdigest() for p in refs] == BENCHMARK,
            "Check original approved store images")
    wood = COVE / "woodlot"
    verge = COVE / "store_verge"
    cooker = ast.parse((ROOT / "tools/maps/woodlands/woodlot.py").read_text(encoding="utf8"))
    sources = {n.targets[0].id: ast.literal_eval(n.value) for n in cooker.body
               if isinstance(n, ast.Assign) and isinstance(n.targets[0], ast.Name)
               and n.targets[0].id in ("GROUND", "FURNITURE", "SCANS")}
    credits = (COVE / "CREDITS.md").read_text(encoding="utf8")
    for name in (*sources["GROUND"], *sources["FURNITURE"], *sources["SCANS"]):
        require("polyhaven.com/a/"+name+")" in credits, "Missing license record for " + name)
    for name in sources["FURNITURE"]:
        file = imported(wood / name / (name + ".gltf"))
        model = json.loads(file.read_text(encoding="utf8"))
        for buf in model["buffers"]:
            require((file.parent / buf["uri"]).stat().st_size >= buf["byteLength"], file)
        for image in model["images"]:
            imported(file.parent / image["uri"])
    for file in ["main_street.glb", "main_street_print.png", "market.glb", "fleet.glb",
                 "woodlot/current.png", "market/storefront.glb"]:
        imported(COVE / file)
    soil = table("cove_woodlot", "SOIL")
    require(soil == {"creek": "gravel_stones"} and "gravel_stones" in sources["GROUND"],
            "Only the submerged gravel course remains from the previous ground library")
    shader = (ROOT / "shaders/dem_terrain.gdshader").read_text(encoding="utf8")
    for key, name in soil.items():
        base = wood
        for suffix, channel in [("", "_diffuse"), ("_n", "_nor_gl"), ("_orm", "_arm")]:
            imported(base / (name + channel + ".jpg"))
            binding = re.search(r"sampler2D "+key+suffix+r"\s*:(.*?);", shader)
            require(binding and ("source_color" in binding[1]) == (not suffix)
                    and "mipmap" in binding[1], "Texture binding " + key + suffix)
    scans = table("cove_building", "SCANS")
    for key in ("drive", "earth", "grit", "basalt", "brick", "umber", "wash", "floor_oak", "stone", "paving"):
        require(key in scans, "Missing fitted surface " + key)
    for key, source in {"drive": "worn_asphalt", "earth": "forest_ground_05", "grit": "stony_dirt_path"}.items():
        require(scans[key][0] == source, "Fitted surface " + key)
    for key, (name, _, _) in scans.items():
        base = wood / "recovery" if key in ("drive","earth","grit") else COVE / "market"
        for tail in ("_diffuse", "_nor_gl", "_arm"):
            imported(base / (name + tail + ".jpg"))
    for suffix in ("_diffuse", "_nor_gl", "_arm"):
        imported(COVE / "market" / ("leaf_scattered_gravel" + suffix + ".jpg"))
    nodes, slots = set(), set()
    for library in (wood / "woodlot.glb", verge / "plants.glb"):
        model = glb(library)
        nodes.update(n["name"] for n in model["nodes"] if "mesh" in n)
        slots.update(m["name"] for m in model["materials"])
    for name, (stem, picks, _) in sources["SCANS"].items():
        require(all(stem+str(i) in nodes for i in range(len(picks)))
                and any(s.startswith(name) for s in slots), "Missing scan " + name)
    ground = table("cove_woodlot", "BED")
    fixed = table("cove_woodlot", "FIXED")
    require(ground == ["fern1", "fern3", "fern0", "nettle1", "twig0", "twig1", "stump0", "windfall0"]
            and fixed == ["fern2","nettle0","nettle2"] and set(ground + fixed) <= nodes, "Retained woodland floor")
    bindings(DEM/"cove_woodlot.gd", "id not in BED and id not in FIXED")
    for slot in slots:
        if slot.endswith("_horizon"):
            imported(wood / (slot+".png"))
            continue
        base = verge if slot.startswith(("fir_tree_", "shrub_02", "nettle_plant", "fern_02", "grass_medium_02")) else wood
        for tail in ["_normal.jpg", "_arm.jpg", "_color.png" if (base / (slot+"_color.png")).exists() else "_color.jpg"]:
            imported(base / (slot + tail))
    # The old library and earth normal remain external dependencies of protected regions.
    legacy = re.compile(r'cove_(?:plants|bramble)\.gd|cove_(?:foliage|outcrop)\.gdshader|'
                        r'cove/(?:sward|duff|earth)(?:_n|_orm)?\.jpg|materials/(?:gravel|asphalt)/|'
                        r'dry_grass_tufts|flattened_grass_patch|weeds_through_pavement|foundation_broadleaf_weeds')
    files = [DEM.parent / "zone_woodlands.gd", DEM / "dem_terrain.gd",
             *DEM.glob("cove_*.gd"), *DEM.glob("school/*.gd"), ROOT / "tools/maps/woodlands/woodlot.py"]
    for file in files:
        if file.stem in ("cove_plants", "cove_bramble", "cove_bounds"):
            continue
        match = legacy.search(file.read_text(encoding="utf8"))
        require(not match, f"{file} reintroduced {match}")
    terrain = (DEM / "dem_terrain.gd").read_text(encoding="utf8")
    for marker in ["cove_woodlot.gd", "WOODLOT.bind_soil(", "WOODLOT.new(", "_far_tuft = _plants.meshes.pasture_far",
                   "_plants.trees", "_plants.ground[kind]", "_dress_far_tree"]:
        require(marker in terrain, "Missing stream dependency " + marker)
    check_recovery()


def recovery_import(path):
    lines = Path(str(imported(path))+".import").read_text(encoding="utf8").splitlines()
    settings = dict(line.split("=", 1) for line in lines if "=" in line)
    expected = {"source_file": f'"res://{path.relative_to(ROOT).as_posix()}"'}
    if path.suffix == ".glb":
        expected.update({"meshes/generate_lods": "true", "meshes/ensure_tangents": "true"})
    else:
        expected.update({"compress/mode": "2", "mipmaps/generate": "true", "process/size_limit": "0",
                         "process/normal_map_invert_y": "false"})
        if COVE in path.parents:
            expected["compress/high_quality"] = "true"
        normal = path.stem.endswith(("_nor_gl", "_normal"))
        require(settings.get("compress/normal_map") in ({"1"} if normal else {"0", "2"}),
                f"{path} normal packing")
    for key, value in expected.items():
        require(settings.get(key) == value, f"{path} import {key}")


def recovery_slots(path, expected):
    # A spare mesh or material elsewhere in the GLB does not cover an active node.
    recovery_import(path)
    data = glb(path)
    nodes = [data["nodes"][i] for i in data["scenes"][data.get("scene", 0)]["nodes"]]
    for name, slots in expected.items():
        found = [n for n in nodes if n.get("name") == name and "mesh" in n]
        require(len(found) == 1, f"{path} mesh {name}")
        parts = data["meshes"][found[0]["mesh"]]["primitives"]
        require(all({"POSITION", "NORMAL", "TEXCOORD_0"} <= p["attributes"].keys()
                    and "material" in p for p in parts), f"{name} missing PBR geometry")
        actual = {data["materials"][p["material"]]["name"] for p in parts}
        require(actual == set(slots.split()), f"{name} material slots {sorted(actual)}")


def bindings(path, *markers):
    source = path.read_text(encoding="utf8")
    source = re.sub(r"#.*" if path.suffix in {".gd", ".py"} else r"(?<!:)//.*", "", source)
    compact = re.sub(r"\s+", "", source)
    for marker in markers:
        require(re.sub(r"\s+", "", marker) in compact, f"{path.name} missing binding {marker}")
    return source


def check_recovery_streams():
    # No area switch, alternate crown table or older fixed planting may
    # restore the superseded family in a different district or detail tier.
    for path in (DEM/"dem_terrain.gd", DEM/"cove_recovery.gd", DEM/"cove_woodlot.gd",
                 ROOT/"shaders/dem_terrain.gdshader", ROOT/"shaders/cove_recovery.gdshaderinc"):
        source = path.read_text(encoding="utf8")
        require(not re.search(r"plot_weight|plot_radius|RECOVERY.contains|CANOPY.FIRST|woodlot.SPECIES|"
                              r"make_far_grass|\bAREAS\b|sod2", source, re.I), "Regional fallback " + path.name)
    for path in [*DEM.glob("cove_*.gd"), *DEM.glob("school/*.gd")]:
        if path.stem in {"cove_store", "cove_plants", "cove_bramble", "cove_bounds"}:
            continue
        require(not re.search(r'"(?:rough|grass|sod|shrub|stone)\d"', path.read_text(encoding="utf8")),
                "Retired planting " + path.name)
    bindings(DEM/"dem_terrain.gd", "RECOVERY.bind_soil(_material)", "_material.duplicate()",
             'CANOPY := preload("res://scripts/world/terrain/cove_canopy.gd")',
             'RECOVERY := preload("res://scripts/world/terrain/cove_recovery.gd")',
             "RECOVERY.install(_plants,_reach)", "CANOPY.install(_plants,_tree_swap(),TREE_RANGE)",
             "for i in CANOPY.SPECIES.size():", "by_species[species].append(tree[0])", "_tree_kinds = _plants.trees",
             "_plan_trees,_dress_full_tree", "_plan_trees,_dress_far_tree",
             "_plan_grass.bind(true),_dress_far_grass", "RECOVERY.edge_brush(self,area,groups)",
             "RECOVERY.plant(self,groups,point,f,rng,distant), 3 if distant else 1)",
             "SLOTS := [RECOVERY.FIRST,0,RECOVERY.BRUSH,6,7,RECOVERY.SCREE,RECOVERY.BRUSH]",
             "_far_tuft = _plants.meshes.pasture_far", "assert(kind==RECOVERY.FAR) mmi.multimesh.mesh = _far_tuft",
             "RECOVERY.dress_close(mmi,_plants,kind,GRASS_TILE)",
             *(f"func _dress_{band}_tree(mmi: MultiMeshInstance3D, species: int)"
               f" -> void: mmi.multimesh.mesh = _tree_kinds[species][{i}]" for i, band in enumerate(("full", "far"))))
    bindings(DEM/"cove_canopy.gd", '"res://assets/terrain/cove/canopy/"', 'preload(ROOT+"canopy.glb")',
             'mat.shader = SHADER', 'mesh.surface_set_material(i,plants.palette[slot])',
             'plants.trees.append([plants.meshes[id],plants.meshes[id+"_far"]])',
             'set_shader_parameter("bearing_normals",load(ROOT+slot+"_field.jpg"))')
    bindings(DEM/"cove_recovery.gd", '"res://assets/terrain/cove/woodlot/recovery/"',
             'const FIRST := 8', 'plants.meshes["basal"+str(i)].duplicate()', 'plants.palette["margin"] = margin',
             'preload(ROOT+"understory.glb")', 'ROOT+SOIL[key]+tail+".jpg"',
             'set_shader_parameter(key+tail,scan)',
             'mat.shader = LEAF', 'mesh.surface_set_material(0,plants.palette[id])',
             'plants.ground.append(plants.meshes[id])', 'plants.meshes["basal"+str(kind-FIRST)]',
             'if far: kind = FAR', 'if far and kind!=FAR: return', '"res://assets/terrain/cove/canopy/serrate"')


def check_recovery():
    check_recovery_streams()
    canopy, field, lunch = COVE/"canopy", COVE/"woodlot/recovery", COVE/"lunch"
    shaders, cook = ROOT/"shaders", ROOT/"tools/maps/woodlands"
    for owner, shader, channels in [
            ("canopy", "canopy", "pigment relief arm bearing_normals"),
            ("recovery", "understory", "pigment relief arm"),
            ("building", "diner_floor", "tile relief arm use_marks"),
            ("fittings", "tractor", "paint relief orm oxide pitting damage")]:
        name = f"cove_{shader}.gdshader"
        bindings(DEM/f"cove_{owner}.gd", f'preload("res://shaders/{name}")',
                 *(f'set_shader_parameter("{k}",' for k in channels.split()))
        bindings(shaders/name, *(f"texture({k}," for k in channels.split()))

    trees = table("cove_canopy", "SPECIES")
    require(trees == ["ridge_hardwood","hemlock","forked_maple","pasture_hardwood","pasture_maple"],
            "Woodlands canopy order")
    bark = "trident_maple_bark"
    oak = "jolcham_oak_bark_01 serrate"
    slots = dict(zip(trees, [oak, bark+" needles", bark+" palmate", oak, bark+" palmate"]))
    for tree in trees:
        slots[tree+"_far"] = tree+"_far"
        for tail in ("_far.png", "_far_field.jpg"):
            recovery_import(canopy/(tree+tail))
    recovery_slots(canopy/"canopy.glb", slots)
    bindings(cook/"cove_canopy.py", "tree.export() horizon(tree)", 'DEST / "canopy.glb"')

    soil = table("cove_recovery", "SOIL")
    require(soil == dict(turf="sparse_grass", humus="forest_leaves_04", loam="forest_ground_05",
                         chippings="gravel_ground_01", fines="stony_dirt_path", tarmac="worn_asphalt",
                         bedrock="rock_face_03"), "Woodlands soil")
    bindings(shaders/"dem_terrain.gdshader", '#include "res://shaders/cove_recovery.gdshaderinc"',
             "if(dist<430.){ field_surface(world,n,UV")
    layer = bindings(shaders/"cove_recovery.gdshaderinc",
                     *(f"course({k}_diffuse,{k}_nor_gl,{k}_arm," for k in soil))
    for key in soil:
        for channel in ("diffuse", "nor_gl", "arm"):
            sampler = re.search(rf"sampler2D {key}_{channel}\s*:(.*?);", layer)
            require(sampler and ("source_color" in sampler[1]) == (channel == "diffuse")
                    and "mipmap" in sampler[1], f"Woodlands sampler {key}_{channel}")
    pasture = [f"pasture{i}" for i in range(3)]
    require(table("cove_recovery", "BED") == pasture + ["bloom", "scree"], "Woodlands plant order")
    rocks = [f"talus{i}" for i in range(7)]
    bindings(DEM/"cove_outcrop.gd", 'var collection := '+json.dumps(rocks),
             '_ledges(center,radius)', 'ground.local_plant("scree")')
    plants = dict.fromkeys(pasture + ["basal0","basal1","basal2","pasture_far"], "grass_medium_01")
    plants.update(dict.fromkeys(rocks + ["scree"], "rock_moss_set_02"))
    plants.update(bloom="dandelion_01", edge_brush="serrate")
    recovery_slots(field/"understory.glb", plants)
    bindings(cook/"cove_recovery.py", "GROUND = "+json.dumps(list(soil.values())),
             'groups["pasture_far"] = sward(', 'write_glb(groups, OUT / "understory.glb")')

    bindings(DEM/"cove_building.gd", '_tractor(-21,4)', 'fitting("fleet","tractor",',
             'if id=="diner_booth": parts = [[fittings("lunch_room").meshes[id]',
             'if title=="Cove Diner": deck = "marble_tile"', 'load(SHEET+"service_lane.png")')
    bindings(DEM/"cove_commerce.gd", 'const DINER := "lunch_room"', 'if lunch: _lunch_room()',
             'lot.prop("diner_booth",', 'lot.fitting(DINER,["clean_setting","last_check","closed_menu"][j],')
    bindings(DEM/"cove_fittings.gd", 'if item.name=="tractor" and slot.begins_with("farm_"):'
             'mesh.surface_set_material(i,_tractor_finish(slot))', 'mesh.surface_set_material(i,finish(slot))',
             'elif key in ["oxblood","linen_top"]: var src := ROOT+"lunch/"+key')
    bindings(cook/"fleet.py", "from farm_tractor import tractor", "tractor() save('fleet.glb')")
    bindings(cook/"lunch_room.py", "booth() furniture()", "save('lunch_room.glb')")
    finish = table("cove_fittings", "FINISH")
    require(set(finish) == {"farm_cast","farm_iron","farm_tire","farm_enamel","farm_vermilion"},
            "Tractor finishes")
    trim = "zinc fleet_steel fleet_trim fleet_tail fleet_amber rubber"
    recovery_slots(COVE/"fleet.glb", {"tractor": " ".join([*finish, trim])})
    recovery_slots(COVE/"lunch_room.glb", {
        "diner_booth": "rubber walnut turned ironwood oak bolt oxblood lunch_welt lunch_side iron linen_top",
        "last_check": "rubber imprint ivory patina linen turned ironwood ochre walnut",
        "clean_setting": "ivory patina linen turned rubber imprint", "closed_menu": "rubber imprint",
        "cafe_chair": "turned rubber lunch_side iron bolt", "two_top": "turned iron bolt linen_top"})

    for base, names, color in [(canopy, ["palmate","needles","serrate"], "_Diffuse.png"),
                               (canopy, [bark, oak.split()[0]], "_Diffuse.jpg"),
                               (field, ["grass_medium_01","dandelion_01"], "_diffuse.png"),
                               (field, [*soil.values(), "rock_moss_set_02"], "_diffuse.jpg"),
                               (lunch, ["oxblood","linen_top","marble_tile"], ".jpg")]:
        for name in names:
            for tail in (color, "_arm.jpg", "_nor_gl.jpg"):
                recovery_import(base/(name+tail))
    for path in (lunch/"imprint.png", lunch/"service_lane.png", ROOT/"assets/materials/shared/wear_mask.jpg"):
        recovery_import(path)
    surface = table("cove_fittings", "SURFACE")
    for key in {spec[0] for spec in finish.values()} | {"corroded"}:
        name = surface[key][0]
        for tail in ("_albedo.jpg", "_normal.jpg", "_orm.jpg"):
            recovery_import(ROOT/"assets/materials"/name/(name+tail))


def check_lots():
    sites = table("cove_settlements", "SITES") + table("cove_plan", "HOUSES")
    fit = table("cove_lots", "FIT")
    shops = table("cove_commerce", "PLANS")
    require(len(fit)+len(shops) == len(sites) == len({s[0] for s in sites})
            and not (fit.keys() & shops.keys()), "Duplicated or missing kit")
    for title, _, _, _, w, d, access in sites:
        if title in shops:
            require(shops[title][:3] == [w/2, d/2, access], title)
        else:
            require(title in fit and fit[title][:3] == [w, d, access], title)
    plan = (DEM / "cove_plan.gd").read_text(encoding="utf8")
    special = re.findall(r'\["([^"]+)",Vector2', plan.split("const SITES := [")[1].split("\n]")[0])
    builders = re.findall(r'"([^"]+)":preload\("res://([^"]+)"\)', plan.split("# Title")[0])
    require(sorted(special) == sorted(k for k, _ in builders) and all((ROOT / p).is_file()
            for _, p in builders), "Valley builders")
    require(all(v[3] in {"store", "ruin", "barn", "farmhouse", "chapel", "garage", "cottage", "cabin"}
                for v in fit.values()), "Unreviewed residential kit")
    return {**{k: v[3] for k, v in fit.items()}, **dict.fromkeys(shops, "shop"),
            **{k: Path(path).stem for k, path in builders}, "Woodlands Elementary": "school"}


def extend_coverage(rows, structures):
    check_sources()
    kits = check_lots()
    proof = json.loads((PROOF / "frames.json").read_text(encoding="utf8"))
    sheets = proof["sheets"]
    prefix = "../Environment/Photoreal/Woodlands/Phase2/"
    recovery = "../Environment/Photoreal/Woodlands/Recovery/"
    trial = PROOF.parent / "Recovery"
    for name in ("index.html", "README.md", "frames.json"):
        require((trial / name).is_file(), "Missing recovery record " + name)
    pairs = json.loads((trial / "frames.json").read_text(encoding="utf8"))
    views = ["road_07", "plain", "lookout", "farmhouse_tractor", "cove_diner_inside", "cove_diner_table"]
    require(pairs["views"] == views, "Recovery review stations")
    for run in ("baseline", "candidate"):
        record = pairs[run]
        for name in ("resolution", "scale", "tier", "conditions", "sample_seed", "renderer"):
            require(record[name] == proof[name], "Recovery capture settings " + name)
        for station in views + ["road_03", "farmhouse_drive", "general_store_approach", "cove_diner_approach"]:
            frame = record["frames"][station + "_clear"]
            require(frame["samples"] == 100 and proof["matched"][station].items() <= frame.items(),
                    "Unmatched recovery shot " + station)
    for view in views:
        for folder, ext in (("before", ".webp"), ("after", ".jpg")):
            path = trial / folder / (view + ext)
            require(hashlib.sha256(path.read_bytes()).hexdigest() == pairs["sha256"][folder][view],
                    "Changed recovery view " + str(path))
    pending = {
        "Cove Diner": "main_street booth → lunch_room.glb, tiled service floor and fitted tables. Verge open",
        "Farmhouse": "fleet tractor reconstructed in place. Woodlands drive. Parlor and wider farm open",
        "Motor Service": "Rejected fleet car, lift, equipment and work areas",
        "Meadow Cabin": "Rejected repeated furnishings and sparse table",
        "Hay Barn": "Rejected bay joints, hay staging and equipment",
        "Pharmacy": "Keep frontage and stock layout. Revisit signs, stock variation, truck and verge",
        "Eidolon bunker": "Landscape only. Bank unresolved. Structure excluded",
    }

    def sheet(station):
        name = sheets[station]
        require((PROOF / name).is_file() and station in proof["matched"], station)
        return prefix + name

    require(set(sheets) == proof["matched"].keys(), "Capture sheet mismatch")
    for name in set(sheets.values()):
        require((PROOF / name).is_file(), name)
    for tag in proof["comparisons"]:
        for step in ("before", "after"):
            require(tag in proof["matched"] and (PROOF / step / (tag+".jpg")).is_file(), tag)
    for page in ["index.html", "README.md", "survey.json"]:
        require((PROOF / page).is_file(), page)
    treatment = {
        "shop": "generic _shop → cove_commerce + main_street.glb. Fit front, return, lettering and apron",
        "chapel": "retain chapel, repair bare thresholds with scanned pavement and verge",
        "farmhouse": "bare parlor and yard → cove_frontage + woodlot furniture, cove_lots, fleet",
        "barn": "empty farm apron → cove_lots, hay staging and scanned track. Retain loft",
        "cabin": "repeated room → cove_frontage + main_street table fittings and scanned floor",
        "cottage": "uniform yard → cove_lots, woodlot planting and scanned finishes. Retain closed shell",
        "garage": "bare approach → cove_lots and scanned drive. Retain door clearance",
        "ruin": "retain break and hearth. Replace slab weeds and coarse ground with woodlot",
        "cove_town": "generic rack → cove_market dry goods and fitted stock. Retain produce bins",
        "cove_bunker": "flat berm and tufts → grass_ground and woodlot rough1. Retain cut and doors",
        "cove_relay": "retain exchange and feeds. Replace generic apron, wall and light finishes",
        "cove_intake": "retain quarantine tents. Replace weed and fleet sources, gravel and fixtures",
        "cove_mill": "retain infeed and saw. Replace verge, gravel, fleet and light sources",
        "school": "shared asphalt and weed dressing → asphalt_02 and woodlot. Retain school plan",
    }
    for row in rows[1:]:
        if row[0] != "woodlands":
            continue
        title = row[2]
        key = title.lower().replace(" ", "_")
        if title == "Covered Market":
            row[-3:] = ["Retain map alias for Small Town", sheet("small_town_stock"), "No separate building"]
            continue
        if title == "General Store":
            kits.pop(title)
            row[-1] += ". Woodlands 2 regression, 19 controller stops. See " + sheet("general_store_approach")
            continue
        if title.endswith("Station 07"):
            key, work = "station_approach", "Retain Station 07. Recheck indirect light, tree and ground replacement at entry"
        elif title in kits:
            kit = kits.pop(title)
            if kit == "school":
                key = "school"
            work = treatment[kit]
            if title == "Motor Service":
                work = "old static car bodies → fleet.glb. Retain service lift and work bays"
            if title in ("Cove Diner", "Pharmacy"):
                work += " plus " + ("booths and counter" if title == "Cove Diner" else "dispensary and stock")
            rear = {"eidolon_bunker": "bank_rear"}.get(key, "rear")
            side = "bank" if key == "eidolon_bunker" else ("alley" if kit in ("shop", "chapel") else "side")
            for view in ("jamb", "roof", rear, side):
                sheet(key+"_"+view)
            if row[4] in ("open", "authored site"):
                sheet("school_hall" if key == "school" else key+"_inside")
            key += "_approach"
        else:
            work = "retain crossing or closure. Replace shared road, margin and stand sources"
        review = "Surveyed in Godot. Access and allocation retained. Limits and follow-up in " + prefix + "README.md"
        if title in ("Burned Homestead", "Forestry Shack"):
            review += ". Second diagnostic under the canopy in " + sheet(title.lower().replace(" ", "_")+"_pitch")
        row[-3:] = ["Woodlands 2. " + work, sheet(key), review]
        if title in pending:
            row[-3] += ". Recovery A. " + pending[title]
            row[-2] += " | " + recovery + "README.md"
            row[-1] = "Phase 2 rejected. Open pending owner review. " + review
    require(not kits, f"Unrecorded properties {list(kits)}")
    terrain = "scripts/world/terrain/dem_terrain.gd"
    with (PHOTO / "sectors.csv").open(newline="", encoding="utf8") as source:
        sectors = [s for s in csv.DictReader(source) if s["map"] == "woodlands"]
    roads = json.loads((ROOT / "data/terrain/woodlands_roads.json").read_text(encoding="utf8"))["roads"]
    for row in structures[1:]:
        if row[0] != "woodlands":
            continue
        tag = {"Creek Footbridge": "bank", "Meadow ford": "ford", "Headwaters": "headwaters",
               "Lookout": "lookout", "West service lane": "general_store_service",
               "East service lane": "pharmacy_return_lane"}.get(row[1])
        if row[1].startswith("Survey post "):
            tag = "post_" + ("northwest", "northeast", "southeast", "southwest")[int(row[1][-1])-1]
        if tag:
            row[3] += " Woodlands 2. Retain route, replace ground and vegetation with cove_woodlot. " + sheet(tag)
        if tag == "lookout":
            row[3] += " Recovery A trial. stone0–2 → talus0–6 and scree. Pending. " + recovery + "index.html#lookout"
    for site in sectors:
        tag = "sector_" + site["sector"].lower()
        structures.append(["woodlands", tag, terrain,
            f"Woodlands 2. {site['classification']}. Repetitive floor and crowns. "
            f"cove_plants + original soil → cove_woodlot BED, SPECIES, SOIL. Keep access. "
            f"One eye station in {sheet(tag)}. Check continuous travel separately."])
        if site["sector"] in {"A7", "B5", "C4", "C5"}:
            structures[-1][-1] += " Local trial only. Canopy, soil and understory pending. " + recovery + "README.md"
    for road in roads:
        tag = f"road_{road['id']:02d}"
        scan = {"main": "asphalt_02", "gravel": "gravel_road + gravel_floor_03"}[road["cls"]]
        structures.append(["woodlands", tag, terrain,
            f"Woodlands 2. {road['cls']} ribbon. Generic shared road → {scan} with separate edge masks. "
            f"Keep alignment and grade. Midpoint in {sheet(tag)}. Ends not individually walked."])
        if tag in ("road_03", "road_07"):
            structures[-1][-1] += " Recovery A midpoint only. cove_recovery.SOIL pending. " + recovery + "README.md"
    for entries, expected, pattern in [
        (sectors, {"sector_"+s["sector"].lower() for s in sectors}, r"sector_[a-z]\d+"),
        (roads, {f"road_{r['id']:02d}" for r in roads}, r"road_\d+"),
    ]:
        require(len(entries) == len(expected) and
                expected == {name for name in sheets if re.fullmatch(pattern, name)}, pattern + " coverage")
