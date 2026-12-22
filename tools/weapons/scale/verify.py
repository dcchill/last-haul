"""Read-only weapon art gate. Run from the project root, with optional external job."""
import argparse
from collections import Counter
import csv
import gzip
import hashlib
import json
import os
from pathlib import Path
from statistics import median
import subprocess
import sys

HERE = Path(__file__).resolve().parent
DOC = Path("Documentation/WeaponScale")
REF = json.loads((HERE/"reference-v1.json").read_text())
OPTIONAL = {"rifle_parallax", "launcher_rook", "smg_vektor_m45", "smg_hornet",
            "shotgun_farmhand", "pistol_p9"}
FIXES = {
    "part_ak_zenit_b13": "mount",
    "part_rail_covers": "cover",
    "part_m249_magnifier": "field",
    "part_m249_para_magnifier": "para",
    "part_magnifier_3x": "holo",
    "lmg_m249_field": "field",
}


def read(path):
    return path.read_text(encoding="utf8")


def digest(path):
    data = path.read_bytes()
    if path.suffix != ".glb":
        data = data.replace(b"\r\n", b"\n")
    return hashlib.sha256(data).hexdigest()


def items():
    result = {}
    for name in ["items", "armory", "whiteout_items", "badlands_items", "attachments"]:
        for key, row in json.loads(read(Path("data")/(name+".json"))).get("items", {}).items():
            if "weapon" in row or "part" in row:
                result.setdefault(key, row)
    return result


def snapshot():
    files = {}
    for root in ("assets/weapons", "assets/weapons_hd"):
        for source in sorted(Path(root).rglob("*.glb")):
            files[source.as_posix()] = [digest(source), digest(Path(str(source)+".import"))]
            meta = source.with_suffix(".json")
            if meta.exists():
                files[source.as_posix()].append(digest(meta))
    for key, row in items().items():
        data = row.get("weapon",row.get("part"))
        binding = {k:data[k] for k in ("model","platform","set","slot","slots","factory","finishes","hides","needs","also","hosts") if k in data}
        files[key] = binding
    return files


def changes(current):
    baseline = json.loads(read(HERE/"bindings-v1.json"))
    issues = sorted(k for k in set(current)|set(baseline) if current.get(k)!=baseline.get(k))
    if current.get(REF["source"],[None])[0]!=REF["sha256"]:
        issues.append("master revision")
    return issues


def landmarks(job):
    # The selector identifies a repeated vertex row in the sampled art, not a size target.
    # Use like-facing edges two vertices apart and require a repeated run.
    measured = {}
    for key, (shoulder, level) in REF["rows"].items():
        rows = csv.reader(read(job/(key+".csv")).splitlines())
        samples = [(float(z),float(x)) for z,x,y in rows if
                   abs(abs(float(x))-shoulder)<.055 and abs(float(y)-level)<.055]
        zs = sorted({round(z,3) for z,x in samples})
        periods = [b-a for a,b in zip(zs,zs[2:])]
        if len(periods)<8:
            raise ValueError(key+": missing repeated edges")
        period = median(periods)
        if period<=0 or sum(abs(p/period-1)<.02 for p in periods)<8:
            raise ValueError(key+": ambiguous edge sequence")
        measured[key] = (period,median(abs(x) for z,x in samples))
    master = measured[REF["reference"]]
    return {key:[round(a/b,4) for a,b in zip(pair,master)] for key,pair in measured.items()}


def source_for(row):
    if "part" in row:
        p = row["part"]
        name = p.get("set",p["platform"])+"/"+p["model"]
        if name in ("ar15/stock_m4","ar15/handguard_m4"):
            name = "ar15/checkpoint"
    else:
        model = row["weapon"]["model"]
        folder = Path("assets/weapons")/model
        name = model+"/"+("receiver" if (folder/"receiver.glb").exists() else
                          model+"_split" if (folder/(model+"_split.glb")).exists() else model)
    return "assets/weapons/"+name+".glb"


def report(job):
    data = json.loads(read(job/"catalog.json"))
    records = items()
    if set(records)!={key for key in data if not key.startswith("case_")}:
        raise ValueError("Registry and imported catalog differ")
    samples = landmarks(job)
    ledger = {}
    for key,row in sorted(records.items()):
        source = source_for(row)
        entry = data[key]
        if not Path(source).is_file() or min(entry["size"])<=0:
            raise ValueError(key+": missing source or empty art")
        p = row.get("part",row.get("weapon"))
        weapon = "weapon" in row
        anchor = "authored "+p["slot"]+" mesh and mounted frame" if not weapon else "authored contacts and factory assembly"
        decision, triage = "ALTERNATIVE_ANCHOR","review"
        if key in samples:
            anchor = REF["version"]
            error = max(abs(1-x) for x in samples[key])
            error = round(error,5)
            triage = "investigate" if error>REF["investigate"] else "warn" if error>REF["warn"] else "within tolerance"
            decision = "BLOCKED" if error>REF["warn"] else "PASS"
        if key in FIXES:
            decision = "TRANSFORM_FIX"
        ledger[key] = dict(source=source, family=p.get("platform",p["model"]), slot=p["slot"],
                           finish=p.get("finishes",[]), reference=anchor, ratios=samples.get(key),
                           confidence="low" if decision=="BLOCKED" else "medium" if weapon else "high for transform only",
                           disposition=decision, visual="optional" if key in OPTIONAL else triage,
                           case=FIXES.get(key), **entry)
    return ledger


def check_matrix(job):
    def keys(rows):
        fields = ("weapon","part","slot","finish","face","stop","build","surfaces","screen")
        return Counter(tuple(row[k] for k in fields) for row in rows)

    with (job/"fit.csv").open(encoding="utf8") as f:
        rows = list(csv.DictReader(f))
    with gzip.open(DOC/"review.csv.gz","rt",encoding="utf8") as f:
        expected = keys(csv.DictReader(f))
    missing = {k for k,v in items().items() if "part" in v}-{r["part"] for r in rows}
    if missing or any(r["visual"]=="FAIL" for r in rows) or keys(rows)!=expected:
        raise ValueError("Assembly matrix changed. Review fit.csv and the affected catalog entries.")
    with (job/"cycles.csv").open(encoding="utf8") as f:
        cycles = list(csv.DictReader(f))
    with gzip.open(DOC/"cycles.csv.gz","rt",encoding="utf8") as f:
        expected_cycles = Counter(tuple(r.values()) for r in csv.DictReader(f))
    if any(r["result"]!="pass" for r in cycles) or Counter(tuple(r.values()) for r in cycles)!=expected_cycles:
        raise ValueError("Switch cycles failed or coverage changed")
    print(len(rows),"assemblies and",len(cycles),"refits matched")


def run(godot, job, capture, full):
    env = dict(os.environ, APPDATA=str(job/"profile"))
    def scene(name, output, *flags):
        command = [godot,"--path","."]
        command += ["--position","-6000,-6000","--resolution","1280x720","--disable-vsync"] if capture else ["--headless"]
        command += ["res://tools/weapons/"+name+".tscn","--",str(output),*flags]
        result = subprocess.run(command,env=env,stdout=subprocess.PIPE,stderr=subprocess.STDOUT)
        (job/(Path(name).stem+".log")).write_bytes(result.stdout)
        if result.returncode or b"SCRIPT ERROR:" in result.stdout or b"ERROR:" in result.stdout:
            raise RuntimeError("Inspect "+name+" log")
    scene("scale/studio",job)
    if full:
        scene("attachments/fit_review",job,"--scale","--stops","--finishes","--cycles",
              *(["--capture"] if capture else []))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--job",type=Path,help="External evidence directory. Reads an existing studio run unless --godot is set.")
    parser.add_argument("--godot")
    parser.add_argument("--capture",action="store_true")
    parser.add_argument("--full",action="store_true")
    args = parser.parse_args()
    current = snapshot()
    issues = changes(current)
    if (args.godot or args.full) and not args.job or args.capture and not args.godot:
        parser.error("Use --job PATH for evidence and --godot EXE for fresh runtime checks")
    if args.job:
        job = args.job.resolve()
        if job.is_relative_to(Path.cwd()):
            parser.error("Keep candidate output outside the project")
        if args.godot and job.exists() and any(job.iterdir()):
            parser.error("Choose an empty directory for a fresh run")
        job.mkdir(exist_ok=True,parents=True)
        if args.godot:
            (job/"bindings.json").write_text(json.dumps(current,sort_keys=True,indent=1))
            run(args.godot,job,args.capture,args.full)
        elif (job/"bindings.json").exists() and json.loads(read(job/"bindings.json"))!=current:
            issues.append("evidence from another input revision")
        rows = report(job)
        if args.full:
            check_matrix(job)
        (job/"ledger.json").write_text(json.dumps(rows,sort_keys=True,indent=1))
        previous = json.loads(read(DOC/"ledger.json"))
        for key,row in rows.items():
            if previous.get(key)!=row:
                issues.append("evaluated change "+key)
        print("Triage",Counter(row["visual"] for row in rows.values()))
    for issue in issues:
        print("REVIEW",issue)
    print(REF["version"],len(items()),"registered items,",len(issues),"unreviewed changes")
    return int(bool(issues))


if __name__=="__main__":
    sys.exit(main())
