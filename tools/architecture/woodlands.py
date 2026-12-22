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
    require(soil == dict(sward="grass_ground", duff="forest_leaves_02", earth="forest_ground_06",
                         gravel="gravel_floor_03", asphalt="asphalt_02", shale="mossy_rock",
                         creek="gravel_stones", trackbed="gravel_road"), "Changed surface family")
    require(set(sources["GROUND"]) == set(soil.values()) - {"asphalt_02"}, "Ground cooker drift")
    shader = (ROOT / "shaders/dem_terrain.gdshader").read_text(encoding="utf8")
    for key, name in soil.items():
        base = COVE / "market" if key == "asphalt" else wood
        for suffix, channel in [("", "_diffuse"), ("_n", "_nor_gl"), ("_orm", "_arm")]:
            imported(base / (name + channel + ".jpg"))
            binding = re.search(r"sampler2D "+key+suffix+r"\s*:(.*?);", shader)
            require(binding and ("source_color" in binding[1]) == (not suffix)
                    and "mipmap" in binding[1], "Texture binding " + key + suffix)
    scans = table("cove_building", "SCANS")
    for key in ("drive", "earth", "grit", "basalt", "brick", "umber", "wash", "floor_oak", "stone", "paving"):
        require(key in scans, "Missing fitted surface " + key)
    for name, _, _ in scans.values():
        base = wood if name in sources["GROUND"] else COVE / "market"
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
    trees = table("cove_woodlot", "SPECIES")
    ground = table("cove_woodlot", "BED")
    require(len(trees) == 5 and set(trees) == {"fir0", "fir1", "hardwood0"}, "Tree coverage")
    require(len(ground) == len(set(ground)) == 23 and set(ground + trees + ["sod2"]) <= nodes, "Near stream")
    require(ground[:8] == ["grass2", "fern1", "shrub2", "stump0", "windfall0", "stone2", "shrub1", "nettle1"],
            "Regrowth, snags and edge habitat rely on the first eight slots")
    for tree in trees:
        require(tree+"_far" in nodes and tree+"_horizon" in slots, "Tree handoff " + tree)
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
    for marker in ["cove_woodlot.gd", "WOODLOT.bind_soil(", "WOODLOT.new(", "_plants.make_far_grass()",
                   "_plants.trees", "_plants.ground[kind]", "_dress_far_tree"]:
        require(marker in terrain, "Missing stream dependency " + marker)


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
    for site in sectors:
        tag = "sector_" + site["sector"].lower()
        structures.append(["woodlands", tag, terrain,
            f"Woodlands 2. {site['classification']}. Repetitive floor and crowns. "
            f"cove_plants + original soil → cove_woodlot BED, SPECIES, SOIL. Keep access. "
            f"One eye station in {sheet(tag)}. Check continuous travel separately."])
    for road in roads:
        tag = f"road_{road['id']:02d}"
        scan = {"main": "asphalt_02", "gravel": "gravel_road + gravel_floor_03"}[road["cls"]]
        structures.append(["woodlands", tag, terrain,
            f"Woodlands 2. {road['cls']} ribbon. Generic shared road → {scan} with separate edge masks. "
            f"Keep alignment and grade. Midpoint in {sheet(tag)}. Ends not individually walked."])
    for entries, expected, pattern in [
        (sectors, {"sector_"+s["sector"].lower() for s in sectors}, r"sector_[a-z]\d+"),
        (roads, {f"road_{r['id']:02d}" for r in roads}, r"road_\d+"),
    ]:
        require(len(entries) == len(expected) and
                expected == {name for name in sheets if re.fullmatch(pattern, name)}, pattern + " coverage")
