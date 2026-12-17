"""Validate the source register before Godot collapses duplicate JSON keys."""
import json
import math
from pathlib import Path

SOURCE = Path(__file__).resolve().parents[1] / "data" / "helix.json"


def unique(pairs):
    obj = {}
    for key, value in pairs:
        if key in obj:
            raise ValueError(f"Duplicate definition or property {key}")
        obj[key] = value
    return obj


def check(condition, detail):
    if not condition:
        raise ValueError(detail)


def validate(data):
    roster = data["families"]
    paths = data["paths"]
    check(len(set(paths)) == len(paths) == 6, "Expected six distinct pathways")
    check(len(roster) == 56 and sum(bool(f.get("passive")) for f in roster.values()) == 33, "Roster size")
    check(not {"thermal_masking", "hydraulic_strike", "adrenal_burst", "myofiber_surge",
               "carapace", "coagulation"} & roster.keys(), "Excluded or duplicate active")
    check(data["points"] == [1, 2, 3, 4, 5] and data["loadout_slots"] == 3, "AP or slot count")
    for name, row in roster.items():
        check(row["branch"] in paths and row["branch"] in data["research"], name)
        seen = set()
        current = name
        while current:
            check(current in roster and current not in seen, f"Invalid prerequisite {name} -> {current}")
            seen.add(current)
            current = roster[current]["requires"]
        if row.get("passive"):
            check(1 <= row["capacity"] <= 4 and len(row["tiers"]) == 1, name)
            check(row["tiers"][0]["effects"], name)
        else:
            check(len(row["tiers"]) == 5, name)
            previous = None
            for level in row["tiers"]:
                for cost in ("stamina", "instability", "cooldown", "cost", "duration"):
                    check(math.isfinite(level[cost]) and level[cost] >= 0, f"{name} {cost}")
                check(level["duration"] > 0 and (level["cooldown"] or name == "last_stand"), name)
                effect = {k: v for k, v in level.items() if k not in ("name", "desc")}
                check(effect != previous, f"No change at {level['name']}")
                previous = effect
    pairs = set()
    for pair in data["conflicts"] + data["synergies"]:
        key = frozenset(pair)
        check(len(key) == 2 and key <= roster.keys() and key not in pairs, pair)
        pairs.add(key)
    for name in data["predator_allowed"]:
        check(not roster[name].get("passive") and roster[name]["branch"] in ("Offensive", "Motor"), name)


if __name__ == "__main__":
    validate(json.loads(SOURCE.read_text(encoding="utf8"), object_pairs_hook=unique))
    print("HELIX source validated. 6 pathways, 115 active levels, 33 passives.")
