"""Open the River Bend study from a checkout with imported Godot assets.

Use the GeoWorld Python interpreter. Pass --godot if the editor isn't on PATH.
The viewer runs independently of Operations and never deploys a saved character.
"""
import argparse
import os
from pathlib import Path
import shutil
import subprocess
import sys

HERE=Path(__file__).resolve().parent
ROOT=HERE.parents[2]
CACHE=ROOT/"tools/geo/cache/redrock"
SCENE="res://tools/maps/badlands/bend_review.tscn"
# Drawing module to viewer station. Keep bake and check order together.
PLANS={"cottage":"house", "hangar":"repair", "command":"command",
       "flight_ops":"ops", "quarters":"quarters", "exchange":"exchange",
       "intake":"intake", "custody":"custody", "shade":"shade", "motor":"motor", "haven":"haven", "weaver":"weaver"}


def check(command,expected):
    # Godot can return 0 for a dependency parse failure. Require the result
    # marker as well as a clean engine log, even with the frame guard.
    result=subprocess.run(command,cwd=ROOT,stdout=subprocess.PIPE,
                          stderr=subprocess.STDOUT,encoding="utf8",errors="replace")
    print(result.stdout,end="",flush=True)
    result.check_returncode()
    if "ERROR:" in result.stdout or expected not in result.stdout:
        raise SystemExit("Incomplete Godot check for "+" ".join(command[-2:]))


def main():
    parser=argparse.ArgumentParser()
    parser.add_argument("--godot",default=os.environ.get("GODOT_BIN") or shutil.which("godot"))
    parser.add_argument("--natural",action="store_true",help="Use only the pre-construction terrain and trial road")
    parser.add_argument("--rebuild",action="store_true",help="Rebuild cached geometry even if it is current")
    parser.add_argument("--check",action="store_true",help="Test the selected scene headlessly and exit")
    args=parser.parse_args()
    if not args.godot:
        parser.error("Supply --godot with the path to a Godot 4 console executable")
    def build(name):
        subprocess.run([sys.executable,"-B",str(HERE/(name+".py"))],cwd=ROOT,check=True)
    build("stone_sources")
    target=CACHE/("landscape.bin" if args.natural else "network.bin")
    inputs=[HERE/(k+".py") for k in ["bend","build","redrock"]]
    inputs.append(HERE/"source/river_bend.npz")
    if not args.natural:
        inputs.extend(HERE/(k+".py") for k in ["basin","yards","engineering","towns","measured",*PLANS,"layout","rooms"])
    if args.rebuild or not target.exists() or max(p.stat().st_mtime for p in inputs)>target.stat().st_mtime:
        if args.natural:
            build("bend")
        else:
            for k in ["basin",*PLANS,"yards","engineering"]:
                build(k)
    cmd=[args.godot,"--path",str(ROOT)]
    if args.check:
        cmd.extend(["--headless","--fixed-fps","60","--quit-after","4096"])
    cmd.extend([SCENE,"--","user://river_bend"])
    if args.check:
        if args.natural:
            check(cmd+["physics"],"Scan shapes activated")
        else:
            check(cmd+["network","settled","physics"],"Total network errors 0")
            for name in PLANS.values():
                check(cmd+["network",name,"physics"],"contacts 0 missing or uneven floor 0")
    else:
        if not args.natural:
            cmd.extend(["network","house"])
        subprocess.run(cmd+["explore"],cwd=ROOT,check=True)


if __name__=="__main__":
    main()
