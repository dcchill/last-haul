"""Exercise emergency power and fallback access in a private two-building bake.

Reuse the imported downtown buildings and the game's backup generator. The
exercise runs on copies of the scripts. No live map, library or profile edits.
"""
import json
from pathlib import Path
import secrets
import shutil
import tempfile

from . import city_study as study, route_suite
from .credential_trial import change
from .plan import ROOT, require

WORKSHOP = "main_1787"
ISSUER = "main_1785"
BACKUP = dict(at=[.555, -.1505, 1.64], pitch=2.65, roll=0., operator=[.555, 3.4], portal="shop")


def pair():
    keys = [WORKSHOP, ISSUER]
    work = study.prepare(keys)
    for key in keys:
        for suffix in (".json", ".assembly.json", ".glb", ".glb.import"):
            path = study.LOT/(key+suffix)
            require((work/path).resolve().is_relative_to(work), "not a private asset")
            shutil.copyfile(ROOT/path, work/path)
        imported = ".godot/imported"
        for packet in (ROOT/imported).glob(key+".glb-*"):
            dest = work/imported/packet.name
            require(dest.resolve().is_relative_to(work), "not a private import")
            shutil.copyfile(packet, dest)
    scripts = work/"scripts/world/puas"
    require(scripts.resolve().is_relative_to(work), "not a private copy of the scripts")
    module = 'preload("res://tools/architecture/puas/power_source.gd")'
    marker = "\t_physics(host,spec)"
    change(scripts/"city.gd", marker, marker +
           f'\n\tif id == "{WORKSHOP}":\n\t\tplan = plan.duplicate()'
           f'\n\t\tplan["backup"] = {json.dumps(BACKUP)}'
           f'\n\tif not {module}.place(host,plan):\n\t\treturn false')
    marker = "return Access.connect_readers(buildings)"
    change(scripts/"city_runtime.gd", marker, marker+f" and {module}.install(self,buildings)")
    # Keep the normal walk's denial, all interactions and settlement. An
    # emergency release does not visit the issuer and never recovers a pass.
    marker = "\tvar opening := Access.public_entry(source.plan)"
    change(scripts/"city_route.gd", marker,
           '\tif "city-power" in OS.get_cmdline_user_args():\n'
           '\t\tif await preload("res://tools/architecture/puas/power_switch.gd").new().run(test,portal):\n'
           '\t\t\treturn\n' + marker)
    change(scripts/"city_walk.gd", "var visited := 2 if not returning",
           'var backup := "city-power" in OS.get_cmdline_user_args() and "city-fuel" not in OS.get_cmdline_user_args()'
           '\n\tvar visited := 2 if not backup and not returning')
    marker = 'if plan.access == "conditional":\n\t\tvar file: Dictionary = Profile.tablet'
    change(scripts/"city_walk.gd", marker,
           'if backup:\n\t\t_check(not Profile.tablet.files.has("credential/"+plan.condition),"no pass on recovery")'
           '\n\tel' + marker)
    return work


def walk(work, name, *args):
    with tempfile.TemporaryDirectory(dir=work/".godot") as folder:
        profile = Path(folder)/"profile"
        original = profile/"godot/app_userdata/Last Haul/last_haul_profile.json"
        original.parent.mkdir(parents=True)
        token = secrets.token_hex(16)
        original.write_text(token)
        before = original.stat()
        engine, env = route_suite.engine(profile)
        text = study.invoke(work, name, engine + [
            "--headless", "--path", str(work), "--audio-driver", "Dummy",
            "--fixed-fps", "60", "--quit-after", "17000", route_suite.SCENE, "--",
            "city-test", "city-stream", "puas-detail", "city-start="+WORKSHOP, "city-program", *args], env)
        require(original.read_text()==token and before.st_mtime_ns==original.stat().st_mtime_ns
                and before.st_ino==original.stat().st_ino
                and not any(p!=original and p.name.startswith(("puas_", original.name))
                            for p in original.parent.iterdir()), "profile or lock changed")
    _, banner, body = text.partition("Godot Engine")
    require(banner and not any(s.startswith(("ERROR:", "SCRIPT ERROR:", "WARNING:"))
                               for s in body.splitlines()), name+" diagnostics")
    (work/(name+".txt")).write_text(banner+body, encoding="utf-8")
    result, = [json.loads(s.removeprefix("CITY WALK PASS ")) for s in body.splitlines()
               if s.startswith("CITY WALK PASS ")]
    require(result["id"] == WORKSHOP and result["storage_views"] == 6 and result["door_transitions"] == 2
            and result["metres"] > 100 and "pass=false locked=true open=false" in body, "incomplete exercise")
    if args:
        for line in ("CITY backup grade 15 samples", "CITY emergency release active=false",
                     "CITY emergency release active=true interrupt=true"):
            require(line in body, "missing "+line)
    if "city-power" in args and "city-fuel" not in args:
        require("CITY credential " not in body and "CITY emergency release active=true interrupt=false" in body
                and "CITY machine running=false" in body, "missing powered release")
    else:
        require("CITY credential credential/main_1787_service from=main_1785/till" in body
                and "pass=true locked=false open=false" in body, "missing issuer route")
        if "city-fuel" in args:
            require("fuel=0.0 locked=true" in body, "missing fuel exhaustion")
    print(name, result, flush=True)
    return result


def main():
    work = pair()
    study.run_engine(work, WORKSHOP, "bake")
    rows = [walk(work, "backup", "city-power"),
            walk(work, "exhausted", "city-power", "city-fuel"),
            walk(work, "credential")]
    require(all(row["source_units"] == rows[0]["source_units"] for row in rows), "supply changed")
    print("CITY BACKUP PASS", sum(row["checks"] for row in rows))


if __name__ == "__main__":
    main()
