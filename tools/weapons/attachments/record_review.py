"""Record review evidence after inspecting the batch captures and Godot validation output."""
import argparse
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
MANIFEST = ROOT / "assets/weapons/attachments/manifest.json"
PREVIEWS = ROOT / "tools/weapons/attachments/previews"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("batch")
    parser.add_argument("godot_log", type=Path)
    args = parser.parse_args()
    log = args.godot_log.read_text(encoding="utf-8-sig")
    rows = json.loads(MANIFEST.read_text(encoding="utf-8"))
    reviewed = 0
    for row in rows:
        if row["batch"] != args.batch:
            continue
        assert row["preview"] and (ROOT / row["preview"]).is_file(), row["id"]
        for field in ("source", "model"):
            assert row[field] and (ROOT / row[field]).is_file(), row["id"]
        assert f"{row['id']}: {row['triangles']} triangles, materials valid" in log, row["id"]
        folder = PREVIEWS / args.batch / row["id"].split("/")[1]
        row["host_previews"] = {}
        angles = ("first", "third", "first_m16", "third_m16") if args.batch == "E" else ("first", "third")
        for angle in angles:
            path = folder / (angle + ".png")
            assert path.is_file(), path
            row["host_previews"][angle] = path.relative_to(ROOT).as_posix()
        row["review_host_platforms"] = (
            ["SMG"] if row["id"] == "muzzle/compact_smg_suppressor"
            else ["M4"] if row["platforms"] == ["Universal"]
            else row["platforms"]
        )
        row["validation"].update(godot_import="passed", isolated_views="reviewed",
                                 host_views="reviewed")
        if row["production"] != "reused":
            row["production"] = "reviewed"
        reviewed += 1
    assert reviewed, args.batch
    MANIFEST.write_text(json.dumps(rows, indent=2, ensure_ascii=False)+"\n", encoding="utf-8")
    print(f"Recorded review for {reviewed} assets in batch {args.batch}.")


if __name__ == "__main__":
    main()
