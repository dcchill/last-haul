"""Join the deployment survey to the new regional evidence without editing past reviews."""
import csv
import json
import woodlands
import river_bend
import regional_furniture
import regional_pass
from pathlib import Path

BASE = Path(__file__).resolve().parents[2] / "Documentation/Environment"
FACES = ["earth render", "lap", "board and batten", "brick", "block", "enamel", "pressed sheet", "plaster"]


def extend_coverage(rows, structures):
    district = BASE / "Photoreal"
    rollout = {}
    with (district / "rollout.csv").open(encoding="utf8", newline="") as file:
        for item in csv.DictReader(file):
            key = item["map"], item["instance"]
            proof = district / item["proof"]
            if key in rollout or not proof.is_file() or not item["work"].strip():
                raise ValueError(f"Duplicate property or missing rollout evidence for {key}")
            rollout[key] = item
    fixtures = {}
    with (BASE / "Interiors/iterations.csv").open(encoding="utf8", newline="") as file:
        for item in csv.DictReader(file):
            fixtures.setdefault((item["map"], item["instance"]), []).append(item)
    inventory = {zone: json.loads((BASE / "revised" / f"{zone}_materials.json").read_text())
                 for zone in ("woodlands", "badlands")}
    lighting = {
        ("woodlands", "HELIX \u2022 Station 07"): "office",
        ("woodlands", "Valley/Industrial Sawmill"): "mill",
        ("woodlands", "Valley/Relay Station"): "relay",
        ("woodlands", "Valley/Eidolon bunker"): "vault",
        ("badlands", "Districts/command"): "command",
        ("badlands", "Districts/cottage"): "lounge",
    }
    rows[0].extend(["regional_work", "regional_evidence", "regional_review"])
    for row in rows[1:]:
        zone, instance, title = row[:3]
        proof = "README.md"
        work = "Existing allocation and geometry"
        review = "Open property review"
        if zone in ("perimeter", "terminal", "eidolon"):
            work, review, proof = "Excluded", "Frozen deployment", f"after/{zone}.json"
        elif (zone, instance) in fixtures:
            items = fixtures.pop((zone, instance))
            work = " | ".join(item["view_key"] for item in items)
            review = "Fixture retested. Open property review"
            proof = "Interiors/" + items[0]["after_near"]
        elif zone == "badlands" and instance.startswith("Districts/block_"):
            key = instance.removeprefix("Districts/block_")
            slots = inventory[zone].pop(key)["surfaces"]
            work = FACES[int(slots["pbr_concrete_light@weathered"].split("/")[0].split()[-1])]
            if (BASE / f"detail_after/{key}_utility.jpg").exists():
                work += " + domestic cistern and joinery"
            proof = f"revised/{key}_approach.jpg"
            review = "Street survey. Open full property review"
        elif zone == "badlands" and instance == "Districts/cottage":
            work = "Earth render recipe"
            proof = "revised/badlands.json"
        elif zone == "woodlands":
            key = title.lower().replace(" ", "_")
            if key in inventory[zone]:
                slots = inventory[zone].pop(key)["surfaces"]
                parts = sorted(k for k,v in slots.items() if v.endswith("boards.gdshader"))
                if (BASE / f"detail_after/{key}_service.jpg").exists():
                    parts.append("service entrance and lane")
                work = " + ".join(parts) or "Existing local finishes"
                proof = f"revised/{key}_approach.jpg"
                review = "Approach surveyed. Open full property review"
        if not (BASE / proof).is_file():
            raise ValueError(f"Missing evidence for {instance} at {proof}")
        if (zone, instance) in lighting:
            key = lighting.pop((zone, instance))
            # The old Atmosphere archive was never distributed with this checkout.
            # Require two new renders per station, including the supplementary views.
            stages = ("before_support", "support") if key in ("command", "vault") else ("before", "after")
            for stage in stages:
                frame = f"Photoreal/{stage}/{zone}/{key}_clear.jpg"
                if not (BASE / frame).is_file():
                    raise ValueError(f"Missing light comparison {frame}")
            work += " + regional daylight"
            review += f". Matched light in ../Environment/{frame}"
        if (zone, instance) in rollout:
            item = rollout.pop((zone, instance))
            work += " + " + item["work"]
            review += f". Current view in ../Environment/Photoreal/{item['proof']}. Full acceptance open"
        if (zone, instance) == ("woodlands", "Settlements/General Store"):
            proof = "Market/index.html"
            for stage in ("before", "after"):
                for view in ("approach", "jamb", "inside", "stock"):
                    image = BASE / "Market" / stage / f"general_store_{view}_clear.jpg"
                    if not image.is_file():
                        raise ValueError(f"Missing store benchmark view {image}")
            if not (BASE / proof).is_file():
                raise ValueError("Missing store comparison")
            work = ("cove_building._shop / floor_oak → cove_store.gd / market/storefront.glb / wood_floor_worn"
                    " | valley_props rack → cove_market.gd / market.glb"
                    " | _regrow + DEM scatter → store_verge/plants.glb + cove_market_ground.gdshaderinc")
            review = ("Recovery Phase 1. Owner approved. Earlier review in "
                      "../Environment/Photoreal/Woodlands/after/general_store_stock.jpg")
        row.extend([work, "../Environment/" + proof, review])
    if rollout:
        raise ValueError(f"Unknown deployment entries {list(rollout)}")
    if lighting:
        raise ValueError(f"Unmatched lighting survey {list(lighting)}")
    if fixtures or any(inventory.values()):
        raise ValueError(f"Unmatched survey entries {list(fixtures)} / {[list(x) for x in inventory.values()]}")
    for name, policy in [("Creek Footbridge", "Pedestrian crossing and approach"),
                         ("Meadow ford", "Wading route"), ("Headwaters", "Stepped reach"),
                         ("Lookout", "Hunters' trail")]:
        structures.append(["woodlands", name, "scripts/world/terrain/cove_backcountry.gd",
                           policy + ". Exploration only."])
    for side in ("West", "East"):
        structures.append(["woodlands", side + " service lane", "scripts/world/terrain/cove_settlements.gd",
                           "Foot access behind sealed shops. No inventory."])
    with (BASE / "Badlands/waypoints.csv").open(encoding="utf8", newline="") as file:
        for point in csv.DictReader(file):
            structures.append(["badlands", "Wash / " + point["site"], "scripts/world/badlands/washes.gd",
                               point["role"] + ". No new search budget."])

    woodlands.extend_coverage(rows, structures)
    river_bend.extend_coverage(rows)
    regional_furniture.extend_coverage(rows)
    regional_pass.extend_coverage(rows, structures)
