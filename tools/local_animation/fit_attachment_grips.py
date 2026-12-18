"""Fit modular contacts from grip_contacts.tscn, preserving the factory takes."""
import json
from pathlib import Path
import sys

import numpy as np

from fit_contacts import solve

# Millimetres of clearance for the receiver and rail lips measured on
# assembled weapons. These surfaces are absent from the loose part clouds.
CLEARANCE = {
    "part_ak_grip_ergo": (0, -4, 0),
    "part_vfg_heretic": (0, -6, 0),
    "part_vfg_minimal": (0, -4, 0),
    "part_vfg_ridged": (0, -6, 0),
}


def generate(folder):
    calibration = json.loads((folder / "contacts.json").read_text())
    lines = ["extends RefCounted", "## Fitted by fit_attachment_grips.py. Same joint order as weapon_grips.gd.",
             "const POSES := {"]
    for name, part in sorted(calibration["parts"].items()):
        if name in {"part_ak_handguard_wood", "part_handguard_m4", "part_handguard_m16",
                    "part_galil_handguard_classic"}:
            continue
        right = part["slot"] == "grip"
        # Only the attachable foregrips have distinct left-hand markers.
        points = np.array(part["points"]) * 1000
        if right:
            points -= [0, -72, 60] if name.startswith("part_ak_") else [0, -78, 50]
        if name == "part_ak_zenit_rl1":
            points -= [0, -31.375, -223.285]  # sculpted stop, relative to its mesh pivot
        vertical = name.startswith("part_vfg_") or name in {
            "part_grip_stubby", "part_grip_vertical", "part_galil_grip_vertical"}
        if vertical:
            # Fit the handle below the clamp, leaving the thumb below the rail.
            points = points[points[:, 1] < points[:, 1].max() - 12]
        elif not right:
            points = points[(abs(points[:, 2]) < 78) & (points[:, 1] < 62)]
            if part["slot"] == "under":
                # The short stops bear against the rail. Include its underside.
                top = min(points[:, 1].max(), 42)
                rail = [[x, y, z] for x in (-20, 20) for y in (top, top+18) for z in (-53, 53)]
                points = np.vstack([points, rail])
        pose = solve(name, calibration, "right" if right else "left", section=points, vertical=vertical)
        if name in CLEARANCE:
            pose["origin"] += np.array(CLEARANCE[name]) / 1000
        def vec(v):
            return ("Quaternion" if len(v) == 4 else "Vector3") + "(" + ", ".join(map(str, v.round(7))) + ")"
        lines.append(f'\t"{name}": [{vec(pose["origin"])}, {vec(pose["palm"])},')
        for digit in np.split(pose["digits"], 5):
            lines.append("\t\t" + ", ".join(map(vec, digit)) + ",")
        lines.append("\t],")
    lines.append("}")
    (folder / "attachment_grips.gd").write_text("\n".join(lines) + "\n", newline="\n")


if __name__ == "__main__":
    generate(Path(sys.argv[1]))
