"""Run the isolated building-budget study and stocked / empty physical routes."""
import json
from pathlib import Path
import secrets
import subprocess
import tempfile
from . import route_suite
from .plan import ROOT, require


def exercise(folder, scene, filename, *arguments):
    with tempfile.TemporaryDirectory(dir=folder) as scratch:
        data = Path(scratch)
        original = data/"godot/app_userdata/Last Haul/last_haul_profile.json"
        original.parent.mkdir(parents=True)
        marker = secrets.token_hex()
        original.write_text(marker)
        before = original.stat()
        executable, env = route_suite.engine(data)
        cmd = executable + ["--path",str(ROOT),"--headless","--audio-driver","Dummy",
                            "--fixed-fps","60","--quit-after","17000",
                            f"res://tools/architecture/puas/{scene}.tscn","--",*arguments]
        run = subprocess.run(cmd, env=env, cwd=ROOT, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                             timeout=360, text=True)
        require(original.read_text()==marker and original.stat().st_ino==before.st_ino and
                original.stat().st_mtime_ns==before.st_mtime_ns and not any(
                    p!=original and p.name.startswith(("puas_",original.name)) for p in original.parent.iterdir()),
                "review profile or lock changed")
    pre, header, body = run.stdout.partition("Godot Engine")
    (folder/filename).write_text(header+body,encoding="utf-8")
    extra = [s for s in pre.splitlines() if not any(p in s for p in route_suite.OPTIONAL_EXTENSIONS)]
    require(header and not run.returncode and not any(
        s.startswith(("WARNING:","ERROR:","SCRIPT ERROR:")) for s in extra+body.splitlines()),
        f"engine diagnostics in {folder/filename}")
    return body.splitlines()


def take(rows, prefix):
    result, = [json.loads(r.removeprefix(prefix)) for r in rows if r.startswith(prefix)]
    return result


def main():
    folder = Path(tempfile.mkdtemp(dir=ROOT/".godot", prefix="puas-supply-"))
    print(folder,flush=True)
    run = exercise(folder,"scarcity","simulation.txt")
    study = take(run,"CITY scarcity ")
    receipt = study["checks"]
    require(receipt["failed"]==0 and receipt["sites"]==140 and receipt["sealed"]==60
            and receipt["min_appearances"]>0 and receipt["min_districts"]==6,
            "unexpected pressure sample")
    (folder/"availability.json").write_text(json.dumps(study, indent=2)+"\n")
    print("Pressure", receipt,flush=True)
    paths = []
    for i in range(2):
        key = "main_1801" if not i else paths[0]["withheld"][0]
        options = ["city-test","city-stream","city-start="+key,"puas-detail"]
        if not i:
            options.append("city-cycle")
        rows = exercise(folder,"supply_walk",key+".txt",*options)
        report = take(rows,"CITY district supply ")
        proof = take(rows,"CITY WALK PASS ")
        require(proof["id"]==key and proof["metres"]>0 and proof["storage_views"]>0,
                "missing physical control")
        if not i:
            require(key in report["selected"] and proof["stacks"]>0 and report["withheld"]
                    and any(s.startswith("CITY cycle "+key+" ") for s in rows), "missing stocked cycle")
        else:
            require(report==paths[0] and proof["stacks"]==0 and not proof["source_units"]
                    and any(s.startswith("CITY withheld visit "+key+" ") for s in rows),
                    "missing repeat, empty source or visit")
        paths.append(report)
        print(key,proof,flush=True)
    print("CITY SUPPLY PASS",paths[0]["total"])


if __name__ == "__main__":
    main()
