"""Launch a single GI comparison in a new folder with isolated saves on Linux."""
import argparse
import json
import os
from pathlib import Path
import platform
import shutil
import subprocess

ROOT = Path(__file__).resolve().parents[2]
CASES = {
    "woodlands": "general_store_approach,general_store_inside,forest,walk,drive,flight",
    "whiteout": "valley-snow,mess", "badlands": "highway,lounge", "everglades": "marina,desk",
    "eidolon": "spawn", "perimeter": "spawn", "terminal": "spawn",
}


def capture(*command):
    try:
        return subprocess.check_output(command, cwd=ROOT, text=True, stderr=subprocess.DEVNULL).strip()
    except (OSError, subprocess.CalledProcessError):
        return None


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("out", type=Path)
    parser.add_argument("--zone", choices=CASES, default="woodlands")
    parser.add_argument("--size", default="3840x2160")
    parser.add_argument("--profiles", default="reference,balanced,off")
    parser.add_argument("--cases")
    parser.add_argument("--runs", type=int, default=3)
    for flag in ("video", "settle", "scaled", "quick", "live", "landing", "adaptive", "gpu-profile", "capped"):
        parser.add_argument("--" + flag, action="store_true")
    opts = parser.parse_args()
    if opts.landing:
        if opts.zone != "woodlands":
            parser.error("The meadow landing is in Woodlands.")
        opts.live = True
    if opts.runs < 1 or (opts.live and (opts.runs != 1 or "," in opts.profiles)):
        parser.error("Use positive repetitions. Live input needs one profile and --runs 1.")
    if opts.live and (opts.profiles not in {"off", "performance", "balanced", "high", "ultra", "reference"}
                      or opts.video or opts.settle):
        parser.error("Live trials use one fixed tier and their own capture schedule.")
    if opts.adaptive and not opts.live:
        parser.error("Use --live for adaptive trials to keep the paired comparison fixed.")
    if opts.zone != "woodlands" and set((opts.cases or "").split(",")) & {"drive", "flight", "walk"}:
        parser.error("Synthetic traversal paths are specific to Woodlands.")
    godot = os.getenv("GODOT") or shutil.which("godot")
    if not godot:
        parser.error("Set GODOT to the installed Godot 4.7 executable.")
    out = opts.out.resolve()
    out.mkdir(parents=True, exist_ok=False)
    env = os.environ.copy()
    if platform.system() == "Linux":
        env["XDG_DATA_HOME"] = str(out / "userdata")
    env["LH_GI_REVISION"] = capture("git", "rev-parse", "HEAD") or "unknown"
    command = [godot, "--path", ".", "--resolution", opts.size, "--audio-driver", "Dummy",
               "--position", "-5000,-5000"]
    if not opts.capped:
        command.append("--disable-vsync")
    if opts.gpu_profile:
        command.append("--gpu-profile")
    if opts.live:
        command.extend(["--fixed-fps", "60"])
    command.extend(["res://tools/gi/benchmark.tscn", "--", str(out), opts.zone,
                    opts.profiles, str(opts.runs), opts.cases or CASES[opts.zone]])
    command.extend(k for k in ("video", "settle", "scaled", "quick", "live", "landing", "adaptive", "capped") if getattr(opts, k))
    smi = ("nvidia-smi", "--query-gpu=name,driver_version,clocks.gr,temperature.gpu,power.draw", "--format=csv")
    host = {"command": command, "system": platform.platform(), "revision": env["LH_GI_REVISION"],
            "dirty": capture("git", "status", "--short"), "godot": capture(godot, "--version"),
            "start_gpu": capture(*smi)}
    log = out / "godot.log"
    with log.open("w") as handle:
        status = subprocess.run(command, cwd=ROOT, env=env, stdout=handle, stderr=subprocess.STDOUT,
                                timeout=1800, check=False)
    host["end_gpu"] = capture(*smi)
    (out / "host.json").write_text(json.dumps(host, indent=2))
    result = out / ("live.json" if opts.live else "run.json")
    if status.returncode or not result.exists() or "SCRIPT ERROR:" in log.read_text(errors="replace"):
        raise SystemExit(f"Run incomplete. Inspect {log}")
    data = json.loads(result.read_text())
    if opts.live:
        if len(data["samples"]) != (2400 if opts.landing else 1440):
            raise SystemExit("Incomplete camera trace")
        print(data["commands"])
        if opts.landing:
            flights = [s for s in data["samples"] if s[6] is not None]
            if (not flights or max(s[6] for s in flights) < 5 or not flights[-1][5]["grounded"]
                    or data["samples"][-1][5]["view"] not in ("foot", "third_person")):
                raise SystemExit("Incomplete takeoff, touchdown or exit. Inspect live.json")
    else:
        expected = opts.runs * len(opts.profiles.split(",")) * len((opts.cases or CASES[opts.zone]).split(","))
        if len(data["frames"]) != expected:
            raise SystemExit("Incomplete frame set")
        subprocess.run([os.sys.executable, str(ROOT / "tools/gi/summary.py"), str(out)], check=True)


if __name__ == "__main__":
    main()
