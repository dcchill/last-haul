"""Fit selected in-game palm and finger poses using contacts.tscn armory captures.

Supply a private job folder with bare/ and factory/ captures. Only write a
candidate there. The action tracks still come from each host's pose alias.
"""
import argparse
import json
from pathlib import Path

import numpy as np

from fit_contacts import region, solve


def profiles(job):
    for host in ("rifle_m200", "rifle_l115a3"):
        data = json.loads((job / "bare" / f"{host}.json").read_text())
        for side in ("left", "right"):
            points = region(host, data, side)
            shift = np.zeros(3)
            if host == "rifle_m200" and side == "left":
                # A convex hull around the entire open support also fills
                # the void above its lower bar. Fit that bar on its own.
                shift = np.array([0, -26, -45])
                points = (np.array(data["points"]["Body"]) - data[side]) * 1000
                points = points[(points[:, 2] > -106) & (points[:, 2] < 8)
                                & (points[:, 1] < -8)] - shift
            fit = solve(host, data, side, section=points)
            fit["origin"] += shift / 1000
            yield host, side, fit
    for host, key in (("lmg_m249_field", "part_m249_grip"),
                      ("lmg_m249_para", "part_m249_para_grip"),
                      ("rifle_slr", "part_slr_angled")):
        data = json.loads((job / "factory" / f"{host}.json").read_text())
        # Exclude the underside of the parent when wrapping a hanging grip.
        points = (np.array(data["points"]["Body"]) - data["left"]) * 1000
        vertical = key != "part_slr_angled"
        if vertical:
            patch = points[(np.abs(points[:, 2]) < 44) & (points[:, 1] < 18)]
        else:
            patch = points[(np.abs(points[:, 2]) < 59) & (points[:, 1] < 40)]
        yield key, "left", solve(host, data, "left", section=patch, vertical=vertical)


def generate(job):
    def vector(v):
        name = "Vector3" if len(v) == 3 else "Quaternion"
        return f"{name}(" + ", ".join(map(str, v.round(7))) + ")"

    lines = ["extends RefCounted", "## Fitted by tools/local_animation/fit_armory_hands.py.",
             "const POSES := {"]
    for key, side, row in profiles(job):
        lines.append(f'\t"{key}/{side}": [{vector(row["origin"])}, {vector(row["palm"])},')
        for digit in np.split(row["digits"], 5):
            lines.append("\t\t" + ", ".join(map(vector, digit)) + ",")
        lines.append("\t],")
    lines.append("}")
    (job / "armory_hands.gd").write_text("\n".join(lines) + "\n", newline="\n")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("job", type=Path)
    generate(parser.parse_args().job)
