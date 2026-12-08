"""Read-only foundation gate. Never downloads, converts, or overwrites assets.

python tools/art_direction/validate_assets.py --out <report.json>
python tools/art_direction/validate_assets.py --self-test
"""
import argparse
import json
import math
import re
import struct
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools/assets"))
from audit_models import measure, read_glb

REQUIRED = ("path", "purpose", "category", "dimensions_m", "material_family", "condition",
            "contamination", "texels_per_m", "texture_max_px", "uv", "collision", "lod",
            "source", "generator", "visual_review")


def check_spec(spec, budgets):
    reasons = []
    for key in REQUIRED:
        if key not in spec or spec[key] is None or spec[key] == "":
            reasons.append(f"missing {key}")
    for key in ("purpose", "material_family", "uv", "collision", "lod", "source", "generator", "visual_review"):
        if not isinstance(spec.get(key), str) or not spec[key].strip():
            reasons.append(f"{key} must be a nonempty string")
    if not isinstance(spec.get("category"), str) or spec["category"] not in budgets:
        reasons.append("unknown budget category")
    dimensions = spec.get("dimensions_m", [])
    if not isinstance(dimensions, list) or len(dimensions) != 3 or not all(
            isinstance(n, (int, float)) and math.isfinite(n) and n > 0 for n in dimensions):
        reasons.append("dimensions_m must contain three positive finite numbers")
    for name, low, high in [("condition", 0, 4), ("contamination", 0, 1)]:
        value = spec.get(name)
        if not isinstance(value, (int, float)) or not math.isfinite(value) or not low <= value <= high:
            reasons.append(f"{name} outside {low}..{high}")
        elif name == "condition" and int(value) != value:
            reasons.append("condition must be an integer")
    for name in ("texels_per_m", "texture_max_px"):
        value = spec.get(name)
        if not isinstance(value, (int, float)) or not math.isfinite(value) or value <= 0:
            reasons.append(f"{name} must be positive and finite")
    path = spec.get("path", "")
    if not isinstance(path, str) or not path or not (ROOT / path).resolve().is_relative_to(ROOT):
        reasons.append("asset must be inside the repository")
    return reasons


def audit(spec, budgets):
    failures = check_spec(spec, budgets)
    report = {"path": spec.get("path"), "checks": [], "exception": spec.get("exception", "")}
    def record(status, reason):
        report["checks"].append({"status": status, "reason": reason})
    for reason in failures:
        record("fail", reason)
    if failures:
        report["status"] = "fail"
        return report
    try:
        path = ROOT / spec["path"]
        gltf = read_glb(path)
        triangles, surfaces, uv, dimensions, _ = measure(gltf)
        report["measured"] = {"triangles": triangles, "surfaces": surfaces, "uv": uv, "dimensions_m": dimensions}
        target, maximum = budgets[spec["category"]]
        record("fail" if triangles > maximum and not spec.get("exception") else
               "warn" if triangles > target else "pass", f"{triangles} triangles; target {target}, soft maximum {maximum}")
        record("pass" if uv else "fail", "mesh UV attributes")
        normals = all("NORMAL" in p["attributes"] for m in gltf.get("meshes", []) for p in m["primitives"])
        record("pass" if normals else "fail", "mesh normal attributes (orientation still needs visual review)")
        matches = all(abs(actual - wanted) <= max(0.02, wanted * 0.1)
                      for actual, wanted in zip(dimensions, spec["dimensions_m"]))
        record("pass" if matches else "fail", "bounds match specified dimensions within 10% / 2 cm")
        record("warn" if surfaces > 6 else "pass", f"{surfaces} surfaces; inspect actual in-engine draw calls")
        record("pass" if (ROOT / spec["generator"]).exists() else "fail", "declared generator exists")
        record("warn", "Texture resolution, UV distortion/density, alpha coverage, collision, LOD and rig deformation require Godot/Blender review")
        record("warn", "Visual approval pending; an audit cannot approve silhouette, wear, anatomy or material response")
    except (OSError, ValueError, KeyError, IndexError, TypeError, AttributeError, struct.error) as exc:
        record("fail", f"cannot measure source: {exc}")
    report["status"] = "fail" if any(c["status"] == "fail" for c in report["checks"]) else "warn" if any(
        c["status"] == "warn" for c in report["checks"]) else "pass"
    return report


def audit_building(spec):
    checks = []
    for field in ("path", "layout_source", "purpose", "family", "era", "palette", "condition", "contamination", "footprint_m"):
        if field not in spec or spec[field] is None or spec[field] == "":
            checks.append({"status": "fail", "reason": "missing " + field})
    if spec.get("family") not in ("monumental_brutalism", "industrial_retrofuturism", "near_future_corporate"):
        checks.append({"status": "fail", "reason": "unknown architecture family"})
    condition = spec.get("condition")
    if type(condition) is not int or not 0 <= condition <= 4:
        checks.append({"status": "fail", "reason": "condition must be an integer from 0 to 4"})
    contamination = spec.get("contamination")
    if not isinstance(contamination, (int, float)) or not math.isfinite(contamination) or not 0 <= contamination <= 1:
        checks.append({"status": "fail", "reason": "contamination must be from 0 to 1"})
    palette = spec.get("palette")
    if not isinstance(palette, list) or not palette or not all(isinstance(color, str) and color for color in palette):
        checks.append({"status": "fail", "reason": "palette must name its materials or colors"})
    for field in ("path", "layout_source"):
        value = spec.get(field)
        if not isinstance(value, str) or not (ROOT / value).resolve().is_relative_to(ROOT) or not (ROOT / value).is_file():
            checks.append({"status": "fail", "reason": "invalid repository path: " + field})
    if not checks:
        text = (ROOT / spec["path"]).read_text(encoding="utf-8")
        footprint = re.search(r"^footprint = Rect2\(([^)]+)\)", text, re.M)
        measured = [float(n) for n in footprint[1].split(",")] if footprint else None
        checks.append({"status": "pass" if measured == spec["footprint_m"] else "fail", "reason": "approved footprint metadata matches source scene"})
        checks.append({"status": "warn", "reason": "Footprint metadata does not prove route, floorplan, collision or structural plausibility; run Godot traversal/QA and inspect renders"})
    return {"path": spec.get("path"), "status": "fail" if any(c["status"] == "fail" for c in checks) else "warn", "checks": checks}


def self_test(data):
    good = data["assets"][0]
    assert not check_spec(good, data["budgets"])
    for changes in [{"condition": 5}, {"condition": 1.5}, {"contamination": -1},
                    {"dimensions_m": [1, 0, 2]}, {"dimensions_m": [1, float("nan"), 2]},
                    {"path": "../outside.glb"}, {"category": "unknown"}, {"texels_per_m": 0}]:
        assert check_spec(good | changes, data["budgets"]), changes
    assert audit(good | {"path": "missing.glb"}, data["budgets"])["status"] == "fail"
    assert audit(good, data["budgets"])["status"] != "fail"
    assert audit_building(data["buildings"][0])["status"] == "warn"
    assert audit_building(data["buildings"][0] | {"family": "unknown"})["status"] == "fail"
    assert audit_building(data["buildings"][0] | {"footprint_m": [0, 0, 1, 1]})["status"] == "fail"
    assert audit_building(data["buildings"][0] | {"condition": 8})["status"] == "fail"
    assert audit_building(data["buildings"][0] | {"contamination": float("nan")})["status"] == "fail"
    print("asset spec: 16 self-checks passed")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--spec", type=Path, default=Path(__file__).with_name("asset_spec.json"))
    parser.add_argument("--out", type=Path)
    parser.add_argument("--self-test", action="store_true")
    args = parser.parse_args()
    data = json.loads(args.spec.read_text(encoding="utf-8"))
    if args.self_test:
        self_test(data)
        return 0
    reports = [audit(spec, data["budgets"]) for spec in data["assets"]]
    buildings = [audit_building(spec) for spec in data.get("buildings", [])]
    result = {"direction": data["direction"], "visual_approval": "pending", "assets": reports, "buildings": buildings}
    text = json.dumps(result, indent=2, allow_nan=False)
    if args.out:
        args.out.parent.mkdir(parents=True, exist_ok=True)
        args.out.write_text(text + "\n", encoding="utf-8")
    else:
        print(text)
    return int(any(report["status"] == "fail" for report in reports + buildings))


if __name__ == "__main__":
    raise SystemExit(main())
