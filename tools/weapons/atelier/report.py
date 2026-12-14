"""Build a local review gallery and fail closed on missing visual or engine evidence."""

import argparse
import hashlib
import html
import json
import re
import zipfile

import evidence as ev
from compare_benchmark import RAID, STUDIO
from subject import (
    ASSEMBLED_BUDGET,
    FILES,
    LABEL,
    PARTS,
    SLUG,
    STANDALONE_BUDGET,
    TARGETS,
)

REQUIRED = {
    "silhouette": ["difference.png", "reference.png", "left-mask.png", "right-mask.png"],
    "proportions": ["left.png", "reference.png", "difference.png"],
    "left": ["left.png"],
    "right": ["right.png"],
    "perspective": ["perspective.png", "front.png", "rear.png"],
    "features": ["quarter.png", "upper_close.png"],
    "symmetry": ["front.png", "rear.png", "components.json", "roundtrip.json"],
    "asymmetry": ["left.png", "right.png", "roundtrip.json"],
    "shading": ["upper_close.png", "warm_close.png"],
    "materials": ["warm_close.png", "maps.json", f"raid/{ev.PILOT}/entered.jpg"],
    "first_person": ["first_person.png", f"raid/{ev.PILOT}/day.jpg", f"raid/{ev.PILOT}/approach.jpg"],
    "parallax": [f"pairs/{ev.PILOT}/quarter.jpg", f"pairs/{ev.PILOT}/entered.jpg"],
    "godot_import": ["engine.json", "interface_changes.json", f"raid/{ev.PILOT}/reload.jpg"],
    "performance": ["distance/distance.csv", "distance/change.png", "coverage.json"],
    "photo_coverage": ["references.json", "reference.png"],
}


def technical(folder):
    blockers = []
    engine = ev.read(folder / "engine.json")
    tests = (folder / "tests.log").read_text(encoding="utf8")
    for item in (ev.PILOT, ev.BENCH):
        log = (folder / f"{item}.log").read_text(encoding="utf8")
        for name in ev.CAMERAS:
            if f"CAMERA {name} verified" not in log:
                blockers.append(f"Unverified {name} camera for {item}")
    end = re.search(r"[1-9]\d* checks, 0 failures", tests)
    if engine["test_exit"] or not end:
        blockers.append("Regression tests incomplete or failed")
    elif "ERROR:" in tests[: end.start()] or any(
        "ERROR:" in line and "still in use at exit" not in line and "Pages in use exist at exit" not in line
        for line in tests[end.end() :].splitlines()
    ):
        blockers.append("Unexpected test diagnostics")
    compile_log = (folder / "compile.log").read_text(encoding="utf8")
    if not re.search(r"compiled \d+ scripts, 0 failures", compile_log):
        blockers.append("Compile check incomplete")
    interfaces = ev.read(folder / "interface_changes.json")
    if set(interfaces) != {ev.PILOT, ev.BENCH} or set(engine["imports"]) != set(TARGETS):
        blockers.append("Incomplete engine contract evidence")
    for item, changes in interfaces.items():
        for key, delta in changes.items():
            if key not in ("bounds_min_delta", "bounds_max_delta") or max(map(abs, delta)) > 1e-6:
                blockers.append(f"Changed interface for {item} ({key})")
    if ev.read(folder / "maps.json")["overlaps"]:
        blockers.append("Overlapping atlas pixels")
    models = engine["assemblies"]
    pilot = models[ev.PILOT]
    imported = ev.read(folder / "imported_maps.json")
    for item in (ev.PILOT, ev.BENCH):
        if imported[item]["surfaces"] != models[item]["surfaces"]:
            blockers.append("Different material coverage after engine export for " + item)
    baseline = ev.read(folder.parent / "before/assemblies.json")
    measured = ev.read(folder / "measured.json")
    if measured[ev.BENCH] != baseline[ev.BENCH] or any(
        value != baseline[ev.BENCH].get(k) for k, value in models[ev.BENCH].items()
    ):
        blockers.append("Changed benchmark assembly")
    if measured[ev.PILOT]["geometry"] == baseline[ev.PILOT]["geometry"]:
        blockers.append("Stale pilot assembly")
    if any(value != measured[ev.PILOT].get(k) for k, value in pilot.items()):
        blockers.append("Export and runtime measurements disagree")
    if not ASSEMBLED_BUDGET[0] <= pilot["triangles"] <= ASSEMBLED_BUDGET[1]:
        blockers.append("Assembly outside repository regression limits")
    exports = ev.read(folder / "exports.json")
    for stem, mode in FILES.items():
        if mode == "whole" and not STANDALONE_BUDGET[0] <= exports[stem]["triangles"] <= STANDALONE_BUDGET[1]:
            blockers.append("Standalone outside repository regression limits")
    if (
        pilot["missing_material"]
        or pilot["surfaces"] != pilot["with_tangents"]
        or pilot["normal_mapped"] != pilot["surfaces"]
    ):
        blockers.append("Missing surfaces, tangents or normal maps")
    stats = ev.read(folder / "roundtrip.json")
    if (
        stats.keys() != FILES.keys()
        or any(r["max_position_error"] > 1e-6 for r in stats.values())
        or any(
            stats[key]["regions"] != len(ev.read(folder / "components.json"))
            for key, mode in FILES.items()
            if mode in ("whole", "split")
        )
    ):
        blockers.append("Incomplete region preservation")
    loose = {}
    for name in ("default", "black", "olive", "tan", "worn"):
        key = f"loose-{name}/parts.json"
        before = ev.read(folder.parent / "before" / key)
        after = ev.read(folder / "export" / key)
        for part in PARTS:
            a = after[part]
            if (
                a["missing_material"]
                or a["normal_mapped"] != a["surfaces"]
                or a["with_tangents"] != a["surfaces"]
                or not a["with_lod"]
            ):
                blockers.append(f"Loose material check failed for {name} {part}")
        loose[name] = {"before": before, "after": after}
        if after != loose["default"]["after"]:
            blockers.append(f"Unpainted timber changed under {name}")
    ev.write(folder / "finishes.json", loose)
    return blockers


def evaluate(out):
    ev.capture.check_benchmark()
    review = ev.verify(out, ())
    blockers = []
    bound = review["evidence"]
    for key in ev.BASE + ev.FINISH:
        gate = review["gates"][key]
        if gate["status"] != "pass" or not gate["observation"].strip():
            blockers.append(key)
        elif (
            not gate["views"]
            or not set(gate["views"]) <= bound.keys()
            or not any(v.endswith((".png", ".jpg")) for v in gate["views"])
        ):
            blockers.append("Missing visual decision evidence for " + key)
        if gate["status"] == "pass" and not set(REQUIRED[key]) <= set(gate["views"]):
            blockers.append("Missing decision views for " + key)
        if not set(REQUIRED[key]) <= bound.keys():
            blockers.append("Missing required files for " + key)
    if not set(TARGETS) <= bound.keys():
        blockers.append("Incomplete staged package")
    for name in STUDIO + RAID:
        if f"pairs/{ev.PILOT}/{name}.jpg" not in bound:
            blockers.append("Incomplete matched set")
            break
    technical_files = {
        "roundtrip.json",
        "engine.json",
        "coverage.json",
        "compile.log",
        "tests.log",
        "measured.json",
        "imported_maps.json",
        "exports.json",
        "interface_changes.json",
        "maps.json",
        "components.json",
        f"{ev.PILOT}.log",
        f"{ev.BENCH}.log",
    }
    technical_files.update(
        f"export/loose-{name}/parts.json" for name in ("default", "black", "olive", "tan", "worn")
    )
    if technical_files <= bound.keys():
        blockers.extend(technical(out))
    else:
        blockers.append("Incomplete technical review")
    return review, blockers


def performance_table(out, bound):
    """Use the viewport counters from the existing review runner, including the original camera."""
    rows = []
    for label, path in [
        ("Original", out.parent / "baseline" / (ev.PILOT + ".log")),
        ("Staged", out / (ev.PILOT + ".log")),
        ("Parallax", out / (ev.BENCH + ".log")),
        ("Low rain", out / "wet" / (ev.PILOT + ".log")),
    ]:
        if label == "Original":
            if not path.exists():
                path = out.parent / f"baseline-{ev.PILOT}.log"
            if not path.exists():
                continue
        elif path.relative_to(out).as_posix() not in bound:
            continue
        data = path.read_bytes()
        log = data.decode("utf16" if data.startswith(b"\xff\xfe") else "utf8")
        line = next((s.split()[2:] for s in log.splitlines() if s.startswith("BENCH ")), [])
        if line:
            values = dict(zip(line[::2], line[1::2], strict=True))
            cells = "".join(
                f"<td>{html.escape(values[k])}</td>"
                for k in ("fps", "mean", "p95", "p99", "calls", "prim", "video")
            )
            rows.append(f"<tr><th>{label}</th>{cells}</tr>")
    if not rows:
        return ""
    return (
        '<div class="scroll"><table><tr><th>View</th><th>FPS</th><th>Mean ms</th><th>p95 ms</th><th>p99 ms</th><th>Calls</th><th>Primitives</th><th>Video MiB</th></tr>'
        + "".join(rows)
        + "</table></div>"
    )


def comparison(bound):
    """A native-size wipe between two real captures. No alignment transform or server required."""
    options = "".join(
        f'<option value="{n}">{n.replace("_", " ").title()}</option>'
        for n in RAID
        if f"before/{n}.jpg" in bound and f"raid/{ev.PILOT}/{n}.jpg" in bound
    )
    if not options:
        return ""
    return f"""
<h2>Game artwork before and after</h2>
<label>Camera <select id="pose">{options}</select></label>
<p>The working copy is on the left. The staged study is on the right. Drag the slider or use the arrow keys.</p>
<div id="wipe">
  <img id="old" alt="Working game artwork">
  <img id="new" alt="Staged study">
</div>
<input id="split" type="range" min="0" max="100" value="60" aria-label="Percentage of original frame visible">
<script>
const el = id => document.getElementById(id)
function refresh() {{
  const file = el('pose').value + '.jpg'
  el('old').src = 'before/' + file
  el('new').src = 'raid/{ev.PILOT}/' + file
}}
el('pose').onchange = refresh
el('split').oninput = () => el('wipe').style.setProperty('--at', el('split').value + '%')
if (el('pose').querySelector('option[value="entered"]')) el('pose').value = 'entered'
refresh()
el('split').oninput()
</script>"""


def bundle(out, destination, page, evidence):
    """Create an offline owner review, excluding the private photo, masks, caches and engine logs."""
    if destination.suffix.lower() != ".zip" or destination.is_relative_to(out):
        raise ValueError("Choose a new ZIP outside this pass")
    if not set(TARGETS) <= evidence.keys() or "study.blend" not in evidence:
        raise ValueError("Cannot package incomplete artwork")
    files = {
        key
        for key in evidence
        if key.endswith((".jpg", ".png", ".glb", ".blend")) and not key.startswith("reference")
    }
    files.update(
        {"review.json", "status.json", "components.json", "silhouette.json", "maps.json", "exports.json"}
    )
    files.update(
        key
        for key in evidence
        if key.endswith(".csv")
        or key
        in (
            "roundtrip.json",
            "coverage.json",
            "interface_changes.json",
            "imported_maps.json",
            "measured.json",
        )
    )
    note = f"""Last Haul / {LABEL} / {out.name}
Internal review of a nonfunctional game exterior. Keep in staging.

Extract the full archive and open review.html. The comparison slider uses the original
and staged game frames. Open study.blend in Blender 4.3 for the editable scene.
Keep the assets folder intact. The GLBs use relative paths to external textures.

Codex authored the exterior locally in Blender Python. The grain uses the project's
ambientCG Planks023A (CC0). See assets/materials/CREDITS.md in the project.
The game frames and Parallax comparisons are for project review.
Source photos, import caches and raw logs stay in the local workspace.
review.json indexes the full local record, including files omitted here.
SHA256.json covers the files in this archive except the checksum list itself.
"""
    hashes = {}
    with zipfile.ZipFile(destination, "x", compression=zipfile.ZIP_DEFLATED, compresslevel=4) as archive:

        def add(name, payload):
            hashes[name] = hashlib.sha256(payload).hexdigest()
            if name in evidence and hashes[name] != evidence[name]:
                raise ValueError(f"Changed packaging input {name}")
            archive.writestr(name, payload)

        add("README.txt", note.encode("utf8"))
        add("review.html", page.encode("utf8"))
        for key in sorted(files):
            add(key, (out / key).read_bytes())
        archive.writestr("SHA256.json", json.dumps(hashes, indent=2))
    with zipfile.ZipFile(destination) as archive:
        for key, checksum in json.loads(archive.read("SHA256.json")).items():
            if hashlib.sha256(archive.read(key)).hexdigest() != checksum:
                raise ValueError(f"Failed archive verification for {key}")
    print("Verified", len(hashes), "files in", destination)


def gallery(out, archive=None):
    review, blockers = evaluate(out)
    status = "Hold in staging" if blockers else "Ready for owner review"
    ev.write(out / "status.json", {"status": status, "blockers": blockers})
    esc = html.escape

    def tile(file, label=None):
        if file not in review["evidence"]:
            return ""
        return (
            f'<figure><a href="{esc(file)}"><img loading="lazy" alt="{esc(file)}" src="{esc(file)}"></a>'
            f"<figcaption>{esc(label or file.split('/')[-1].split('.')[0].replace('_', ' ').title())}</figcaption></figure>"
        )

    compare = "".join(tile(f"pairs/{ev.PILOT}/{n}.jpg") for n in STUDIO + RAID)
    gates = "".join(
        f"<tr><th>{esc(k.replace('_', ' ').title())}</th><td>{esc(v['status'])}</td>"
        f"<td>{esc(v['observation'])}</td></tr>"
        for k, v in review["gates"].items()
    )
    stats = ev.read(out / "silhouette.json")
    refs = ev.read(out / "references.json")["layout"]
    photo = tile("reference.png", "Primary photograph · private review")
    extras = ""
    for label, description in (
        ("wet", "Low preset in rain"),
        ("alternate", "Alternate appearance in rain"),
        ("reverse", "Reverse catalog order in clear weather"),
    ):
        images = "".join(tile(f"{label}/raid/{ev.PILOT}/{name}.jpg") for name in RAID)
        if images:
            extras += f"<details><summary>{description}</summary><section>{images}</section></details>"
    issues = " · ".join(k.replace("_", " ").capitalize() if k in REQUIRED else k for k in blockers)
    metrics = performance_table(out, review["evidence"])
    if "coverage.json" in review["evidence"]:
        for sample in ev.read(out / "coverage.json").values():
            metrics += "<pre>" + esc("\n".join(sample["counters"])) + "</pre>"
    page = f"""<!doctype html><html lang="en"><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Last Haul | {esc(LABEL)} art review</title>
<style>body{{background:#151a1d;color:#e7e5dd;font:16px/1.5 system-ui;margin:4% auto;width:92%;max-width:1300px}}
header,section{{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(100%,420px),1fr));gap:1.2rem}}
a,h2,b{{color:#e9b877}} figure{{margin:0}}img{{display:block;width:100%;height:auto}}figcaption{{padding:6px 0}}
td,th{{text-align:left;vertical-align:top;padding:10px;border-top:1px solid #465158}}pre{{overflow:auto;background:#21292d;padding:14px}}
#wipe{{position:relative;aspect-ratio:16/9}}#new{{position:absolute;inset:0;clip-path:inset(0 0 0 var(--at))}}
#wipe::after{{content:"";position:absolute;inset:0 auto 0 var(--at);width:2px;background:#ffe3aa}}
#split{{width:100%;margin:12px 0;accent-color:#e9b877}}select{{font:inherit;color:inherit;background:#21292d;padding:4px 12px}}
.scroll{{overflow:auto}}.scroll th{{white-space:nowrap}}
@media(max-width:600px){{.notes tr,.notes th,.notes td{{display:block}}.notes td{{border:0;padding-top:0}}}}
table{{border-collapse:collapse;width:100%}}h1{{line-height:1.1}}.pairs{{grid-template-columns:1fr}}summary{{cursor:pointer;font-size:1.2rem;margin:1em 0}}</style>
<body><b>LAST HAUL &nbsp; / &nbsp; EQUIPMENT ART &nbsp; / &nbsp; {esc(status.upper())}</b>
<h1>{esc(LABEL)} &nbsp;·&nbsp; {esc(out.name)}</h1>
{f"<p><b>Pending review</b> &nbsp;{esc(issues)}</p>" if issues else ""}
<p>{esc(refs["limits"])}</p>
<p><a href="study.blend">Packed Blender scene</a> &nbsp; <a href="assets/weapons/{esc(SLUG)}/">GLBs and required maps</a>
 &nbsp; <a href="review.json">Review record</a> &nbsp; <a href="components.json">Region inventory</a></p>
{tile("quarter.png", "Neutral studio · open any frame at native size")}
<header>{tile("left.png")}{tile("right.png")}{tile("warm_close.png")}{tile("upper_close.png")}</header>
<details><summary>End views and camera studies</summary>
<section>{tile("front.png")}{tile("rear.png")}{tile("perspective.png")}{tile("first_person.png")}</section></details>
<h2>Silhouette</h2>
<p>Length-aligned overlap {stats["iou"]:.2%}. Orange marks photo-only pixels. Green marks model-only pixels.
The dark background inside the gaps and reflective areas affect this score.</p>
{photo}{tile("difference.png", "Mask comparison")}
<h2>Player camera</h2><section>{tile(f"raid/{ev.PILOT}/approach.jpg")}{tile(f"raid/{ev.PILOT}/entered.jpg")}</section>
{comparison(review["evidence"])}
<h2>Decisions</h2><table class="notes">{gates}</table>
<details><summary>Matched studio and gameplay pairs</summary><p>Field 07 Parallax on the left. Staged study on the right.</p><section class="pairs">{compare}</section></details>
{extras}
<details><summary>Viewport measurements and distance</summary>
<p>Each 150-frame sample measures the entire viewport. Low rain also changes the render scale and weather.</p>{metrics}
{tile(f"lod/{ev.PILOT}/comparison.png", "Full detail and automatic LOD")}
{tile("distance/change.png", "Original and revised silhouettes")}</details>
</body></html>"""
    (out / "review.html").write_text(page, encoding="utf8")
    if archive:
        portable = (
            page.replace(photo, "<p>The primary photograph stays in the private workspace.</p>")
            if photo
            else page
        )
        bundle(out, archive, portable, review["evidence"])
    print(status, blockers)
    return not blockers


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folder", type=ev.external)
    parser.add_argument("--check", action="store_true", help="Exit 1 while any gate is open")
    parser.add_argument("--bundle", type=ev.external, help="New ZIP for offline review without source photos")
    args = parser.parse_args()
    if not gallery(args.folder, args.bundle) and args.check:
        raise SystemExit(1)
