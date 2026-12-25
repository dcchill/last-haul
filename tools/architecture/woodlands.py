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
        text = file.read_text(encoding="utf8")
        if file.stem == "cove_fidelity_details":
            # Old slot names are migration keys only. The dictionary must
            # resolve each one directly to its retained photographic mesh.
            for alias in ('"foundation_broadleaf_weeds":terrain._plants.meshes.nettle1',
                          '"dry_grass_tufts":terrain._plants.meshes.tuft0'):
                require(text.count(alias) == 1, "Missing scanned plant replacement: " + alias)
                text = text.replace(alias, "")
        match = legacy.search(text)
        require(not match, f"{file} reintroduced {match}")
    terrain = (DEM / "dem_terrain.gd").read_text(encoding="utf8")
    for marker in ["cove_woodlot.gd", "WOODLOT.bind_soil(", "WOODLOT.new(", "_far_tuft = _plants.meshes.pasture_far",
                   "_plants.trees", "_plants.ground[kind]", "_dress_far_tree"]:
        require(marker in terrain, "Missing stream dependency " + marker)
    # The fidelity scans are the original downloaded files, with native
    # Godot imports, rather than baked lighting or enlarged approximations.
    fidelity = COVE / "fidelity"
    scan_sources = json.loads((fidelity / "sources.json").read_text())
    for key, source in scan_sources.items():
        require(source["license"] == "CC0 1.0" and source["page"] in credits,
                "Missing verified fidelity credit " + key)
        require(set(source["maps"]) == {"diffuse", "nor_gl", "arm"},
                "Incomplete fidelity PBR family " + key)
        for channel, record in source["maps"].items():
            path = imported(fidelity / f"{key}_{channel}.jpg")
            require(path.stat().st_size == record["size"] and hashlib.md5(path.read_bytes()).hexdigest() == record["md5"],
                    "Fidelity scan digest " + str(path))
            settings = path.with_suffix(".jpg.import").read_text()
            require("mipmaps/generate=true" in settings and "compress/mode=2" in settings,
                    "Fidelity scan import " + str(path))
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
             "_plan_trees,_dress_full_tree", "_plan_trees.bind(true),_dress_far_tree",
             "_plan_grass.bind(true),_dress_far_grass", "RECOVERY.edge_brush(self,area,by_species,CANOPY.SPECIES.size(),trees)",
             "RECOVERY.plant(self,groups,point,f,rng,distant), 3 if distant else 1)",
             "SLOTS := [RECOVERY.FIRST,0,RECOVERY.BRUSH,6,7,RECOVERY.SCREE,RECOVERY.BRUSH]",
             "_far_tuft = _plants.meshes.pasture_far", "assert(kind==RECOVERY.FAR) mmi.multimesh.mesh = _far_tuft",
             "RECOVERY.dress_close(mmi,_plants,kind,GRASS_TILE)",
             "func _dress_full_tree(mmi: MultiMeshInstance3D, species: int) -> void: mmi.multimesh.mesh = _tree_kinds[species][0]",
             "func _dress_far_tree(mmi: MultiMeshInstance3D, species: int) -> void: if species==CANOPY.SPECIES.size():",
             "mmi.multimesh.mesh = _plants.meshes.edge_brush", "mmi.multimesh.mesh = _tree_kinds[species][1]")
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
    from woodlands_kits import check_kits
    check_recovery_streams()
    check_kits()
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
    prefix = "../Environment/Photoreal/Woodlands/Pass/"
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
    require(set(sheets) == proof["matched"].keys(), "Capture sheet mismatch")
    for name in set(sheets.values()):
        require((PROOF / name).is_file(), name)
    for tag in proof["comparisons"]:
        for step in ("before", "after"):
            require(tag in proof["matched"] and (PROOF / step / (tag+".jpg")).is_file(), tag)
    for page in ["index.html", "README.md", "survey.json"]:
        require((PROOF / page).is_file(), page)
    current = PROOF.parent / "Pass"
    manifest = (current/"frames.json").read_bytes()
    require(hashlib.sha256(manifest.replace(b"\r\n", b"\n")).hexdigest() ==
            "5bdeebff4951761fcea554f908829261ee8d1cd329c8c93bfc256f354bbe127d",
            "Preserve the approved Checkpoint B manifest at 44f92dde")
    report = json.loads(manifest)
    require(report["matched"] == proof["matched"], "Capture positions, light or weather changed")
    sheets = report["sheets"]
    for page in ["index.html", "README.md", "Fleet.md", "Homes.md", "Shops.md"]:
        require((current/page).is_file(), page)
    for station, reference in proof["matched"].items():
        run = report["runs"][report["source"][station]]
        frame = run["frames"].get(station, run["frames"].get(station+"_clear"))
        require(frame and reference.items() <= frame.items(), "Unmatched Godot station " + station)
        for setting in ("resolution", "scale", "tier", "renderer", "sample_seed"):
            require(run[setting] == proof[setting], "Woodlands settings " + setting)
        require(station in sheets, "Missing review sheet " + station)
    low = report["runs"]["low"]
    require(low["tier"] == "Low" and low["conditions"] == proof["conditions"]
            and len(low["frames"]) == 12, "Low quality regression run")
    for name, frame in low["frames"].items():
        station = name.removesuffix("_clear")
        require("low_" + name in sheets and all(frame[k] == v
                for k,v in proof["matched"][station].items() if k != "shadow_range"),
                "Low station " + station)
    for batch, count in (("market", 19), ("diner", 17)):
        walk = report["runs"][batch]
        require(walk["visited"] and len(walk["frames"]) == count
                and all(batch+"_"+key in sheets for key in walk["frames"]) and all(
            point["reached"] and point["grounded"] and point["route_samples"]
            for point in walk["frames"].values()), "Controller stops at " + batch)
    for station in proof["performance"]:
        require(report["runs"]["time"]["frames"][station+"_clear"]["samples"] == 100,
                "Missing timed station " + station)
    originals = {"plain", "road_03", "road_07", "lookout", "eidolon_bunker_bank_rear",
                 "motor_service_lift", "farmhouse_drive", "farmhouse_tractor", "farmhouse_inside",
                 "meadow_cabin_table", "cove_diner_approach", "cove_diner_inside", "cove_diner_table",
                 "hay_barn_inside", "pharmacy_evening_west", "pharmacy_stock"}
    require(originals <= set(report["views"]) <= set(sheets), "Missing owner comparison")
    viewer = (current/"index.html").read_text(encoding="utf8")
    gallery = re.findall(r'\["(\w+)","[^"]+",(true|false),', viewer)
    require([name for name, _ in gallery] == report["views"] and
            {name for name, matched in gallery if matched == "true"} == originals,
            "Woodlands viewer pairs")
    counts = re.findall(r'\["(\w+)","[^"]+",(\d+)\]', viewer)
    require({f"sheets/{name}-{i:02d}.jpg" for name,count in counts for i in range(1,int(count)+1)}
            == set(sheets.values()), "Woodlands viewer sheet links")
    for file in (set(sheets.values()) | {"after/"+v+".jpg" for v in report["views"]}
                 | {"before/"+v+".webp" for v in originals}):
        require(hashlib.sha256((current/file).read_bytes()).hexdigest()==report["sha256"][file],
                "Changed Woodlands review file " + file)

    def sheet(station):
        return prefix + sheets[station]

    treatment = {
        "shop": "flat signs and repeated shades → merchants.glb lettering, wall brackets, returns and planted curb",
        "chapel": "plain tower → cove_grange four-sided louvres, flashed spire, plinth and dressed markers",
        "farmhouse": "bare parlor → homestead.glb, wainscot, pantry, porch, tilled rows and revised fleet tractor",
        "barn": "bare bays and overlapping hay → cove_grange, grange.glb, sliding doors, feed cart, loft and thresh floor",
        "cabin": "repeated furnishings → cove_residence and homestead.glb, fitted table, textiles, porch and rain goods",
        "cottage": "generic closed shell → cove_residence gable and service variants. Retain closed access",
        "garage": "matching flat X doors → cove_grange sliders, hardware, local trim and utility service",
        "ruin": "isolated upright posts → cove_residence remains, charred or collapsed courses. Retain hearth",
        "cove_town": "retain market bins and stock. Fit new van, planted edge and aggregate",
        "cove_bunker": "landscape only. Bridge open fill to wing walls and root grass on the collision triangles",
        "cove_relay": "retain exchange and feeds. Replace soil, edge growth and tree sources",
        "cove_intake": "lap the canvas eave, replace van, truck, grass and loose aggregate",
        "cove_mill": "retain saw and infeed. Replace yard pickup, edge cover, soil and landing rock",
        "school": "worn_asphalt, revised pickup and van, set windbreak back from gym and clinic glazing",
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
            row[-1] += ". Woodlands B regression, 19 controller stops. See " + sheet("general_store_approach")
            continue
        if title.endswith("Station 07"):
            key, work = "station_approach", "Retain Station 07. Recheck indirect light, tree and ground replacement at entry"
        elif title in kits:
            kit = kits.pop(title)
            if kit == "school":
                key = "school"
            work = treatment[kit]
            if title == "Motor Service":
                work = "block lift and cars → motor_service.glb, rebuilt fleet.glb sedans, fitted bench, compressor and forecourt"
            if title in ("Cove Diner", "Pharmacy"):
                work += " plus " + ("lunch_room.glb booths and counter" if title == "Cove Diner" else "dispensary, customer counter and stocked shelves")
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
        if title in ("Burned Homestead", "Old Homestead", "Ridge Cabin", "Hunting Shack", "Forestry Shack"):
            review += ". Below-canopy view in " + sheet(title.lower().replace(" ", "_")+"_rake")
        row[-3:] = ["Woodlands B. " + work, sheet(key), review + " Owner approved Woodlands B at 44f92dde."]
        if row[2] in {"North Closure", "South Closure"}:
            row[-3:] = ["Regional road correction. Original closure site retains the physical limit.",
                        "Richmond/woodlands/regional/README.md",
                        "Open. Inspect the replacement natural obstruction and its approach in both directions."]
    for row in rows[1:]:
        if row[0] == "woodlands" and row[2] in {"General Store", "HELIX • Station 07", "Meadow Cabin"}:
            row[-1] += " SDFGI comparison in ../GI/README.md. Traversal and release checks remain open."
        if row[0] == "woodlands" and row[2] == "HELIX • Station 07":
            row[-3] += " Regional road utility clearance corrected along the north verge."
            row[-1] += " See Richmond/woodlands/regional/README.md for the road traversal and retained station."
    for row in rows[1:]:
        if row[0] == "woodlands":
            row[-1] += " Later regional material, lighting and landscape review in ../Environment/Photoreal/Woodlands/Fidelity/README.md."
    repair = " ../Environment/Photoreal/Woodlands/Repair/README.md"
    for row in rows[1:]:
        if row[0] == "woodlands" and row[2] in {
                "Mountain Hotel", "Sheriff", "Valley Bank", "Cove Diner", "Pharmacy", "Hardware",
                "Post Office", "Barber", "Farmhouse", "Industrial Sawmill", "Hay Barn", "Ridge Cabin",
                "Hollow Cabin", "Orchard Cottage", "Potter House", "Motor Service", "Small Town"}:
            row[-1] += " Vacant lighting and site-specific repairs. See inspection limits in" + repair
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
            row[3] += " Woodlands B. Retain route, replace ground, vegetation and rocks via cove_recovery and cove_canopy. " + sheet(tag)
        if tag == "lookout":
            row[3] += " stone0–2 → talus0–6 and scree. " + prefix + "after/lookout.jpg"
    for site in sectors:
        tag = "sector_" + site["sector"].lower()
        structures.append(["woodlands", tag, terrain,
            f"Woodlands B. {site['classification']}. Repetitive floor and crowns. "
            f"cove_woodlot crowns, grass and soil → cove_canopy + cove_recovery. Keep access. "
            f"One eye station in {sheet(tag)}. Check continuous travel separately."])
        if site["sector"] in {"A3", "A7", "B7", "C3", "E2"}:
            structures[-1][-1] += " Obstructed. Secondary footing in " + sheet(site["sector"].lower()+"_path")
        if site["sector"] == "E2":
            structures[-1][-1] += (" Dense thicket. Cross-slope and elevated checks in " + sheet("e2_above")
                                    + ". Check the ford separately in " + sheet("ford"))
    for road in roads:
        tag = f"road_{road['id']:02d}"
        if road["id"] in (4,17,20,36,42,45,49):
            description = "Paved county through corridor; surveyed grade and 6.6 m carriageway."
            if road.get("span"):
                description += " Engineered deck over the retained stream and separate collision."
            if road.get("visual_only"):
                description += " Visual continuation beyond the original playable limit."
            structures.append(["woodlands", tag, terrain,
                description + " Richmond/woodlands/redevelopment/README.md"])
            continue
        if road["id"] >= 40:
            if road.get("visual_only"):
                description = "Visual continuation beyond the existing limit."
            elif road["id"] in (40,47,48):
                description = "Retained survey vertices after junction split."
            else:
                description = "Surveyed connection; route and appearance review open."
            structures.append(["woodlands", tag, terrain,
                "Regional correction. " + description + " Richmond/woodlands/regional/README.md"])
            continue
        scan = {"main": "worn_asphalt", "gravel": "stony_dirt_path + gravel_ground_01"}[road["cls"]]
        structures.append(["woodlands", tag, terrain,
            f"Woodlands B. {road['cls']} ribbon. Generic shared road → {scan} with separate edge masks. "
            f"Keep alignment and grade. Midpoint in {sheet(tag)}. Ends not individually walked."
            + (" Road 34 divided at its northern junction; regional review open." if road["id"] == 34 else (" Original fork arm split at the new county turning connection." if road["id"] in (6,20) else ""))])
    fidelity = " ../Environment/Photoreal/Woodlands/Fidelity/README.md"
    structures.extend([
        ["woodlands", "Deane and vacant properties", "scripts/world/terrain/cove_vacancy.gd",
         "Shopfront, display lighting, returns, ceiling, threshold wear and co-op stock." + repair],
        ["woodlands", "Sealed frontage variations", "tools/architecture/puas/cove_fronts.gd",
         "Porch, roof and loading frontage changes. Studies remain closed." + repair],
        ["woodlands", "West End parcel furnishings", "tools/architecture/puas/cove_grounds.gd",
         "Market stall, roadside services, fence lines and parked fleet. Recheck baked routes." + repair],
        ["woodlands", "Mill handling equipment", "scripts/world/terrain/cove_mill.gd",
         "Chain trolley, load supports and cut waste." + repair],
        ["woodlands", "Woodland margin succession", "scripts/world/terrain/cove_recovery.gd",
         "Sheltered brush and fallen branches outside travel lanes." + repair],
        ["woodlands", "District finish and wet wear", "scripts/world/terrain/cove_fidelity.gd",
         "51 opening-led material atlases, 157 survey-grade sealed exterior finishes, wet asphalt and paving." + fidelity],
        ["woodlands", "Drainage and residential corners", "scripts/world/terrain/cove_fidelity_details.gd",
         "Inlet debris, rooted house corner vegetation, rain leaders fitted to surveyed exposed wall runs." + fidelity],
        ["woodlands", "Regional road and woodland floor fidelity", terrain,
         "Photographic asphalt repair and joined ground courses; mature-tree coppice and shadow detail." + fidelity],
    ])
    redevelopment = " Richmond/woodlands/redevelopment/README.md"
    for name in ("Ridge Lane", "County Road", "County Close", "Works Road", "Works Yard", "Field Lane"):
        structures.append(["woodlands", name, "tools/architecture/puas/cove_redevelopment.py",
            "Surveyed local connection, regenerated terrain, street deck and address register." + redevelopment])
    structures.extend([
        ["woodlands", "County highway bridge", "scripts/world/terrain/cove_highway_crossing.gd",
         "Continuous concrete slab, steel rails, bearings and approach collision. Multi-angle retest." + redevelopment],
        ["woodlands", "County utilities", "assets/terrain/cove/regional_utilities.glb",
         "CC0 cabinet and aged hydrant, six fitted installations; close inspection." + redevelopment],
        ["woodlands", "Aerial canopy", "scripts/world/terrain/cove_aerial_canopy.gd",
         "Top projections of the approved five canopy species at survey altitude; ground model retained." + redevelopment],
    ])
    for entries, expected, pattern in [
        (sectors, {"sector_"+s["sector"].lower() for s in sectors}, r"sector_[a-z]\d+"),
        ([r for r in roads if r["id"] < 40], {f"road_{r['id']:02d}" for r in roads if r["id"] < 40}, r"road_\d+"),
    ]:
        require(len(entries) == len(expected) and
                expected == {name for name in sheets if re.fullmatch(pattern, name)}, pattern + " coverage")
