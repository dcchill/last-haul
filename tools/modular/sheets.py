"""Renders every modular prop to review sheets: one per family, and one of the conditions.

    python tools/modular/sheets.py <godot console exe> <out dir>
"""
import json
import os
import subprocess
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
CONDITIONS = ["clean", "worn", "damaged", "abandoned", "contaminated"]
SAMPLES = ["mod_cab_supply", "mod_rack_light", "mod_bench_lab", "mod_encl_server"]
NEW = ["mod_chm_pod", "mod_dsp_surveillance", "mod_cmp_planter", "mod_mch_robot"]
FIXTURES = ["mod_sign_biohazard", "mod_vent_louvre", "mod_tray_ladder", "mod_fire_powder"]


def render(godot, columns, kinds, out):
    view = "msheet:%d:%s" % (columns, "|".join(kinds))
    subprocess.run([godot, "--path", ROOT, "--position", "-4000,-4000", "res://tools/modular/review.tscn", "--", view, out],
                   check=True, stdout=subprocess.DEVNULL)


def main():
    godot, out = sys.argv[1], os.path.abspath(sys.argv[2])
    os.makedirs(out, exist_ok=True)
    with open(os.path.join(ROOT, "data", "modular_props.json"), encoding="utf8") as f:
        props = json.load(f)["props"]
    for family in ["cabinet", "rack", "bench", "enclosure", "fixture", "chamber", "display", "campus", "machine"]:
        keys = [k for k, v in props.items() if v["family"] == family]
        columns = (len(keys) + 1) // 2 if len(keys) < 14 else 6
        render(godot, columns, keys, os.path.join(out, family + ".png"))
        render(godot, columns, [k + "#open" for k in keys], os.path.join(out, family + "_open.png"))
    for name, keys in [("conditions", SAMPLES), ("conditions_fixture", FIXTURES), ("conditions_new", NEW)]:
        render(godot, 5, ["%s#%s" % (k, c) for k in keys for c in CONDITIONS], os.path.join(out, name + ".png"))


if __name__ == "__main__":
    main()
