"""Verify the regional survey and print comparable per-view frame statistics."""
import json
from pathlib import Path
from statistics import mean

ROOT = Path(__file__).resolve().parents[2] / "Documentation/Environment/Atmosphere"


def load(stage, region):
    folder = ROOT / stage / region
    report = json.loads((folder / "manifest.json").read_text(encoding="utf8"))
    for key in report["frames"]:
        image = folder / (key + ".jpg")
        with image.open("rb") as stream:
            assert stream.read(2) == b"\xff\xd8", image
    return report


def compare(region, matrix, passage, fronts, vista):
    before, after, plain, live = [load(stage, region) for stage in ("before", "after", "plain", "live")]
    for field in ("engine", "renderer", "gpu", "conditions", "resolution", "scale", "tier"):
        assert before[field] == after[field] == plain[field], (region, field)
    old = before["frames"]
    new = after["frames"]
    assert len(old) == 12
    for name, frame in old.items():
        for field in ("eye", "basis", "fov", "hour", "cover", "samples"):
            assert frame[field] == new[name][field], (region, name, field)
    for name, frame in plain["frames"].items():
        assert frame["eye"] == old[name]["eye"] and frame["basis"] == old[name]["basis"]
    for pose in matrix:
        for state in ("broken", "overcast", "gold", "night"):
            row = new[f"{pose}_{state}"]
            assert row["eye"] == old[pose + "_clear"]["eye"]
    for i in range(6):
        assert new[f"{passage}_in{i}"]["eye"] == new[f"{passage}_out{5-i}"]["eye"]
    for pose in fronts:
        seq = [new[f"{pose}_front_{t:03}"] for t in (0, 35, 70, 105, 140, 180)]
        assert all(a["cover"] <= b["cover"] for a, b in zip(seq, seq[1:]))
        assert (seq[-1]["wet"] > 0) == (region == "woodlands")
    play = live["frames"]
    assert play["sights"]["scope"] > .9 and play["third"]["camera"] == "ChaseCamera"
    assert not play["low"]["haze"] and play["restored"]["haze"]
    assert all(r["air"] and abs(r["rain"] - r["wet"]) < .025 for r in play.values())
    print(region, "matched", len(old), "views")
    for stage, frames in (("before", old), ("after", new)):
        stats = {k: round(mean(frames[p][k] for p in old), 3)
                 for k in ("mean_ms", "p95", "p99", "gpu_ms", "cpu_ms", "vram", "calls", "primitives")}
        print(stage, stats, "worst", max(frames[p]["worst"] for p in old))
    for state in ("clear", "overcast"):
        pairs = new[f"{vista}_range_{state}"]["swatches"]
        assert set(pairs) == {"300", "500", "800"}
        print(state, {d: round(light - dark, 3) for d, (dark, light) in pairs.items()})
        assert all(light > dark for dark, light in pairs.values()), (region, state, pairs)


if __name__ == "__main__":
    compare("woodlands", ["forest", "road", "office", "distance", "creek"], "door", ["road", "ford"], "distance")
    compare("badlands", ["highway", "rim", "lounge", "guide", "command"], "porch", ["highway", "guide"], "rim")
