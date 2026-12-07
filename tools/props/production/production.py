"""Import the prop backlog, materialize pilot prefabs, and checkpoint review evidence."""
import argparse
from collections import Counter
import csv
import hashlib
from html import escape
import json
from pathlib import Path
import re

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
CATALOG = ROOT / "Documentation/development/last_haul_prop_catalog.md"
PREFABS = ROOT / "scenes/props/production"
MANIFEST = HERE / "manifest.json"
REUSE_AUDIT = HERE / "reuse_audit.csv"
REPORT = ROOT / ".godot/prop-production/review"
STOP_WORDS = set("and of wall floor modular modularity industrial portable broken abandoned improvised small cluster assembly assortment".split())
PLACEMENT_AREAS = {
    "ARC": ["Eidolon HQ", "Terminal"],
    "IND": ["Eidolon service areas", "Terminal utilities"],
    "ENV": ["Eidolon HQ", "Terminal", "Survivor settlement"],
    "CLT": ["Eidolon service areas", "Terminal", "Survivor settlement"],
    "DST": ["Eidolon substructure", "Terminal", "Outdoors"],
    "MED": ["Eidolon R&D", "MedTac"],
    "LOG": ["Terminal", "Eidolon loading bay"],
    "OFF": ["Eidolon HQ", "Terminal administration"],
    "SUR": ["Survivor settlement"],
    "OUT": ["Everglades", "Perimeter", "Survivor settlement"],
}


def read(path, default=None):
    if default is not None and not path.exists():
        return default
    return json.loads(path.read_text(encoding="utf-8"))


def write(path, data):
    path.parent.mkdir(parents=True, exist_ok=True)
    temporary = path.with_suffix(path.suffix + ".tmp")
    temporary.write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n", encoding="utf-8", newline="\n")
    temporary.replace(path)


def project_path(path):
    return path.resolve().relative_to(ROOT).as_posix()


def catalog_rows():
    source = CATALOG.read_text(encoding="utf-8")
    full = source.split("## Full asset backlog\n", 1)[1].split("## Environmental composition prefabs", 1)[0]
    pilot = source.split("## Proof of concept", 1)[1].split("## Full asset backlog", 1)[0]
    heading = re.compile(r"^### (.+) \((Critical|High|Normal)\)$")
    row = re.compile(r"^\| ([A-Z]{3}-\d\d) \| (.+?) \| ([1-4]) \|$")
    definitions = {}
    category = priority = None
    for line in full.splitlines():
        if match := heading.fullmatch(line):
            category, priority = match.groups()
        if match := row.fullmatch(line):
            asset_id, name, variants = match.groups()
            if asset_id in definitions or category is None:
                raise ValueError(f"Duplicate or uncategorized catalog ID {asset_id}")
            definitions[asset_id] = {"name": name, "category": category, "priority": priority,
                                     "variant_target": int(variants)}
    counts = Counter(item["category"] for item in definitions.values())
    order = [match[1] for line in pilot.splitlines() if (match := row.fullmatch(line))]
    if len(counts) != 10 or set(counts.values()) != {15} or len(order) != 10 or set(order) - definitions.keys():
        raise ValueError(f"Unexpected catalog or proof-of-concept shape: {counts}, {order}")
    return definitions, order


def vocabulary(text):
    return {word.removesuffix("s") for word in re.findall(r"[a-z]+", text.lower())} - STOP_WORDS


def inventory():
    rows = []
    for kind, data in (("kit", read(ROOT / "data/kit.json")),
                       ("modular", read(ROOT / "data/modular_props.json")["props"])):
        for key, record in data.items():
            rows.append((kind, key, vocabulary(key + " " + record.get("name", ""))))
    for record in read(ROOT / "data/props.json")["props"]:
        rows.append(("registry", record["key"], vocabulary(f'{record["key"]} {record["kind"]} {record["name"]}')))
    for record in read(ROOT / "data/arch/catalog.json")["components"]:
        rows.append(("arch", record["id"], vocabulary(f'{record["id"]} {record["name"]}')))
    for key, record in read(ROOT / "data/items.json")["items"].items():
        rows.append(("item", key, vocabulary(f'{key} {record["name"]}')))
    for path in sorted((ROOT / "assets").rglob("*.glb")):
        rows.append(("model", project_path(path), vocabulary(path.stem)))
    return rows


def plan_backlog(definitions, pilot, kits):
    registry = read(ROOT / "data/props.json")["props"]
    legacy_models = read(ROOT / "data/prop_models.json")
    prop_keys = ({entry["kind"] for entry in registry} | legacy_models.keys()
                 | read(ROOT / "data/modular_props.json")["props"].keys())
    keys = {
        "prop": prop_keys,
        "kit": kits.keys(),
        "arch": {entry["id"] for entry in read(ROOT / "data/arch/catalog.json")["components"]},
        "item": read(ROOT / "data/items.json")["items"].keys(),
    }
    expected = definitions.keys() - set(pilot)
    plans = {}
    with REUSE_AUDIT.open(encoding="utf-8", newline="") as file:
        for row in csv.DictReader(file):
            asset_id, route = row["id"], row["route"]
            if asset_id not in expected or asset_id in plans:
                raise ValueError(f"Unexpected or duplicate audit ID {asset_id}")
            if route not in {"reuse", "adapt", "compose", "new"} or not row["remaining_work"]:
                raise ValueError(f"{asset_id}: incomplete production route")
            sources = []
            for reference in filter(None, row["sources"].split("|")):
                source, _, key = reference.partition(":")
                if key not in keys.get(source, ()):
                    raise ValueError(f"{asset_id}: unknown asset {reference}")
                if source == "prop" and key in legacy_models and not (ROOT / "assets/props" / f"{key}.glb").is_file():
                    raise ValueError(f"{asset_id}: missing legacy model {reference}")
                if source == "kit" and not (ROOT / kits[key]["path"].removeprefix("res://")).is_file():
                    raise ValueError(f"{asset_id}: missing kit model {reference}")
                sources.append({"source": source, "key": key})
            if route != "new" and not sources:
                raise ValueError(f"{asset_id}: {route} requires an existing asset")
            plans[asset_id] = {"route": route, "sources": sources, "remaining_work": row["remaining_work"]}
            if route == "reuse":
                plans[asset_id]["existing_base"] = sources[0]
    if missing := expected - plans.keys():
        raise ValueError(f"Missing backlog audit rows: {', '.join(sorted(missing))}")
    return plans


def bulk_batches(definitions, plans, approval):
    """Prepare the catalog's category order in the requested 10–15-family batches."""
    by_category = {}
    for asset_id, item in definitions.items():
        if asset_id in plans:
            by_category.setdefault(item["category"], []).append(asset_id)
    for index, ids in enumerate(by_category.values(), 1):
        if not 10 <= len(ids) <= 15:
            raise ValueError(f"Batch {index} has {len(ids)} families. Revisit the catalog batch plan.")
        first = definitions[ids[0]]
        yield {"batch": index, "category": first["category"], "priority": first["priority"],
               "status": "planned" if approval == "approved" else "awaiting_pilot_approval",
               "families": ids}


def candidate_matches(name, rows):
    terms = vocabulary(name)
    scored = []
    for source, key, words in rows:
        overlap = terms & words
        if overlap and (terms <= words or len(overlap) >= 2):
            scored.append((len(overlap) / len(terms | words), source, key))
    return [{"source": source, "key": key} for _, source, key in sorted(scored, reverse=True)[:6]]


def prefab_path(spec):
    return PREFABS / (spec["key"] + ".tscn")


def create_prefab(asset_id, item, spec):
    scene = prefab_path(spec)
    loot = spec.get("loot", {})
    properties = [
        f'catalog_id = {json.dumps(asset_id)}',
        f'category = {json.dumps(item["category"])}',
        f'asset_key = {json.dumps(spec["key"])}',
        'kit_asset = true' if spec["source"] == "kit" else 'kit_asset = false',
        'variations = PackedStringArray(' + ", ".join(map(json.dumps, spec["variants"])) + ')',
    ]
    if loot:
        properties.extend(f'loot_{field} = {json.dumps(loot[field])}' for field in ("table", "label"))
    if "surface_swaps" in spec:
        properties.append("surface_swaps = " + json.dumps(spec["surface_swaps"]))
    node_name = spec["key"].title().replace("_", "")
    contents = (
        "[gd_scene load_steps=2 format=3]\n\n"
        '[ext_resource type="Script" path="res://scripts/art/production_prop.gd" id="1"]\n\n'
        f'[node name="{node_name}" type="Node3D"]\nscript = ExtResource("1")\n'
        + "\n".join(properties) + "\n"
    )
    if not scene.exists():
        scene.parent.mkdir(parents=True, exist_ok=True)
        scene.write_text(contents, encoding="utf-8", newline="\n")


def evaluate_score(asset_id, rating, critical):
    acceptance = read(HERE / "art_profile.json")["acceptance"]
    weights = acceptance["weights"]
    scores = rating.get("scores", {})
    if not rating.get("reviewer") or scores.keys() != weights.keys():
        raise ValueError(f"{asset_id} requires a reviewer and all weighted criteria.")
    if any(type(value) not in (int, float) or not 0 <= value <= 100 for value in scores.values()):
        raise ValueError(f"{asset_id} requires criterion scores between 0 and 100.")
    score = sum(scores[criterion] * weight for criterion, weight in weights.items()) / sum(weights.values())
    return {**rating, "weighted_score": round(score, 2),
            "meets_threshold": score >= acceptance["minimum_score"] and not critical}


def gallery(report_dir, order, definitions):
    sections = []
    for asset_id in order:
        item = definitions[asset_id]
        metrics = item.get("validation", {})
        captures = metrics.get("captures", {})
        if "neutral" not in captures:
            continue
        name = escape(item["name"])
        photos = []
        for view, capture in captures.items():
            if not (report_dir / capture["file"]).is_file():
                continue
            photo = escape(Path(capture["file"]).name, quote=True)
            label = escape(view.capitalize())
            photos.append((view, f'<a href="{photo}" title="Open full-size {label} image">'
                                f'<img src="{photo}" alt="{name}, {label}" loading="lazy"></a>'))
        hero = next((photo for view, photo in photos if view == "neutral"), "")
        extras = "".join(photo for view, photo in photos if view != "neutral")
        sections.append(
            f'<section id="{asset_id}"><h2>{name}</h2><p>{asset_id} · {metrics["triangles"]:,} triangles'
            f' · {len(metrics["materials"])} materials · {metrics["collision_boxes"]} collision boxes</p>'
            + hero + f'<details><summary>Detail, lighting and collision</summary><div>{extras}</div></details></section>'
        )
    if not sections:
        return
    links = " ".join(f'<a href="#{asset_id}">{escape(definitions[asset_id]["name"])}</a>' for asset_id in order)
    html = """<!DOCTYPE html>
<html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>Last Haul prop pilot</title>
<style>
* {box-sizing:border-box} body {margin:0 auto;max-width:1480px;padding:2rem;background:#181b20;color:#e8e9e6;
font:16px/1.5 system-ui,sans-serif} a {color:#c2d4ea} h1,h2,p {margin:.4rem 0}
nav {display:flex;flex-wrap:wrap;gap:.5rem 1rem;margin:1rem 0 1.5rem}
main {display:grid;grid-template-columns:repeat(auto-fit,minmax(min(100%, 30rem),1fr));gap:1.4rem}
section {background:#242930;padding:1rem;border-radius:.4rem;scroll-margin-top:1rem} img {display:block;width:100%;height:auto}
summary {cursor:pointer;padding:.7rem 0} details div {display:grid;gap:.5rem}
</style>
<h1>Last Haul prop pilot</h1>
<p>Godot comparisons show the repository exemplar on the left and the candidate on the right. Select an image for full size.</p>
"""
    (report_dir / "index.html").write_text(html + f"<nav>{links}</nav><main>{''.join(sections)}</main></html>\n",
                                                encoding="utf-8")


def sync(report_dir, scores_path=None):
    definitions, order = catalog_rows()
    pilot = read(HERE / "pilot.json")
    if set(order) != pilot.keys():
        raise ValueError("Pilot specifications must match the catalog proof of concept.")
    report_file = report_dir / "metrics.json"
    metrics = read(report_file, {})
    report_time = report_file.stat().st_mtime_ns if report_file.exists() else 0
    variant_file = report_dir / "variants.json"
    variant_metrics = read(variant_file, {})
    variant_time = variant_file.stat().st_mtime_ns if variant_file.exists() else 0
    kits = read(ROOT / "data/kit.json")
    plans = plan_backlog(definitions, pilot, kits)
    rows = inventory()
    scores = read(scores_path) if scores_path else {}
    if scores.keys() - pilot.keys():
        raise ValueError("Scores contain IDs outside the current pilot.")
    ai = read(HERE / "ai_evidence.json", {})
    previous = read(MANIFEST, {"families": {}})
    for asset_id, item in definitions.items():
        old = previous["families"].get(asset_id, {})
        item.update({
            "stage": old.get("stage", "inventory_screened"), "approval": old.get("approval", "pending"),
            "generation_attempts": old.get("generation_attempts", 0), "failures": old.get("failures", []),
            "existing_candidates": candidate_matches(item["name"], rows),
            "intended_map_usage": old.get("intended_map_usage", PLACEMENT_AREAS[asset_id.split("-")[0]]),
        })
        if asset_id not in pilot:
            # Refresh catalog data and the planned route while retaining production checkpoints.
            item = {**old, **item}
            definitions[asset_id] = item
            item["production_plan"] = plans[asset_id]
            if item["stage"] == "inventory_screened":
                item["stage"] = "inventory_audited"
            continue
        spec = pilot[asset_id]
        create_prefab(asset_id, item, spec)
        key = spec["key"]
        is_kit = spec["source"] == "kit"
        model = ROOT / "assets/props" / f"{key}.glb"
        final_files = [project_path(prefab_path(spec))]
        if is_kit and key in kits:
            final_files.append(kits[key]["path"])
        elif not is_kit and model.exists():
            final_files.append(project_path(model))
        item.update({
            "method": "procedural_blender" if is_kit else "reuse_with_pbr_remap",
            "existing_equivalent": spec.get("existing", [] if is_kit else [key]),
            "intended_map_usage": spec["usage"], "gameplay": spec["purpose"],
            "reference_assets": [spec["reference"]], "source_files": (
                ["tools/kit/blender/props.py", "data/kit.json"] if is_kit else
                ["data/modular_props.json"] if key.startswith("mod_") else
                ([project_path(model), "scripts/art/props.gd"] if model.exists() else ["scripts/art/props.gd"])
            ),
            "final_files": final_files, "available_variations": spec["variants"],
            "loot": spec.get("loot"), "stage": "prefab",
        })
        if "surface_swaps" in spec:
            item["surface_swaps"] = spec["surface_swaps"]
        if "concept" in spec:
            concept = spec["concept"]
            item["generation"] = {
                "seed": concept["seed"], "brief": concept["brief"],
                "reference_image": concept["reference"],
                **ai.get(asset_id, {}),
            }
            item["generation_attempts"] = item["generation"].get("generation_attempts", item["generation_attempts"])
        input_paths = [
            HERE / "pilot.json", HERE / "art_profile.json", HERE / "review.gd",
            ROOT / "scripts/art/production_prop.gd", ROOT / "data/pbr_materials.json",
            ROOT / "data/pbr_remat.json",
        ]
        input_paths += [ROOT / path.removeprefix("res://")
                        for path in item["source_files"] + final_files]
        signature = hashlib.sha256()
        for path in input_paths:
            signature.update(path.read_bytes())
        item["candidate_signature"] = signature.hexdigest()
        same_candidate = item["candidate_signature"] == old.get("candidate_signature")
        if not same_candidate:
            item["approval"] = "pending"
        latest_input = max(path.stat().st_mtime_ns for path in input_paths)
        validation = metrics.get(asset_id) if report_time >= latest_input else None
        validation = validation or (old.get("validation") if same_candidate else None)
        if validation:
            item["validation"] = validation
            item["stage"] = "validation_failed" if validation["critical"] else "awaiting_visual_approval"
            if asset_id in scores:
                item["visual_screening"] = evaluate_score(asset_id, scores[asset_id], validation["critical"])
            elif same_candidate and "visual_screening" in old:
                item["visual_screening"] = old["visual_screening"]
        variant_checks = dict(old.get("variant_validation", {})) if same_candidate else {}
        if variant_time >= latest_input:
            for key in spec["variants"]:
                check = variant_metrics.get(key, {})
                if check.get("catalog_id") == asset_id:
                    variant_checks[key] = check
        if variant_checks:
            item["variant_validation"] = variant_checks
            item["available_variations"] = [
                key for key in spec["variants"] if not variant_checks.get(key, {}).get("critical")
            ]
        if is_kit and key in kits:
            item["textures"] = {"embedded_px": [], "shared_materials": kits[key]["materials"],
                                "library_path": "data/pbr_materials.json"}
    approval = previous.get("bulk_approval", "pending")
    result = {
        "version": 1, "catalog": project_path(CATALOG), "art_profile": project_path(HERE / "art_profile.json"),
        "proof_of_concept": order, "bulk_approval": approval,
        "family_count": len(definitions),
        "variant_target": sum(item["variant_target"] for item in definitions.values()),
        "inventory_entries": dict(sorted(Counter(kind for kind, _, _ in rows).items())),
        "bulk_batches": list(bulk_batches(definitions, plans, approval)),
        "families": definitions,
    }
    write(MANIFEST, result)
    gallery(report_dir, order, definitions)
    print(f'{result["family_count"]} families, {result["variant_target"]} target variants, {len(order)} pilot prefabs')


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--report", type=Path, default=REPORT, help="Directory from the Godot review scene")
    parser.add_argument("--scores", type=Path, help="Optional reviewer scorecard JSON")
    args = parser.parse_args()
    sync(args.report, args.scores)
