"""Compare matched rendered runs. Preserve the raw counters and failed samples."""
import argparse
import csv
import json
from pathlib import Path
from statistics import median


def read(path):
    raw = path.read_bytes()
    text = raw.decode("utf-16" if raw.startswith(b"\xff\xfe") else "utf-8-sig")
    rows = [json.loads(line[6:]) for line in text.splitlines() if line.startswith("BENCH {")]
    host = next(line[5:] for line in text.splitlines() if line.startswith("HOST "))
    if not rows or "BENCH failures " not in text:
        raise ValueError(f"Incomplete benchmark {path}")
    for row in rows:
        if row["count"] and row["horde"].get("ehis", False) != row["ehis"]:
            raise ValueError(f"Incorrect feature flag in {path}")
        row["host"] = host
        row["run"] = path.stem
    return rows


def flat(row):
    out = {k: v for k, v in row.items() if k != "horde"}
    out.update({"horde_" + k: v for k, v in row.get("horde", {}).items()})
    return out


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("logs", type=Path, nargs="+")
    parser.add_argument("--out", type=Path, required=True)
    args = parser.parse_args()
    rows = [row for path in args.logs for row in read(path)]
    if len({r["host"] for r in rows}) != 1:
        raise ValueError("Hardware, engine, resolution or render scale mismatch")
    args.out.mkdir(exist_ok=True, parents=True)
    samples = [flat(r) for r in rows]
    with (args.out / "samples.csv").open("w", encoding="utf-8", newline="") as out:
        writer = csv.DictWriter(out, sorted(set().union(*(r.keys() for r in samples))), lineterminator="\n")
        writer.writeheader()
        writer.writerows(samples)
    lines = ["# Rendered measurements", "", rows[0]["host"], "",
             "Each value is the median across runs. Times are in milliseconds. "
             "The frame delta uses the zero-body run in the same mode. "
             "The director column covers the whole manager per physics tick. "
             "See [all samples](samples.csv) for counters and exact times.", "",
             "| Scene | EHIS | Count | Runs | Mean | p95 | p99 | Δ p95 | Director | GPU | Min in frustum | Result |",
             "|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|"]
    for scene, enabled, count in sorted({(r["scenario"], r["ehis"], r["count"]) for r in rows}):
        mode = [r for r in rows if r["scenario"] == scene and r["ehis"] == enabled]
        group = [r for r in mode if r["count"] == count]
        control = [r for r in mode if r["count"] == 0]
        ms = [median(r[k] for r in group) for k in ["mean", "p95", "p99"]]
        director = median(r.get("director_ms", 0) for r in group)
        gpu = median(r["gpu"] for r in group)
        frustum = min(r["min_frustum"] for r in group)
        result = "Diagnostic"
        delta = None
        if control:
            delta = ms[1] - median(r["p95"] for r in control)
        if any(not r.get("horde", {}).get("conserved", True) for r in group):
            result = "Population failure"
        elif scene == "corridor" and frustum < count:
            result = "Frustum failure"
        elif count in (100, 200) and enabled and scene == "corridor" and delta is not None:
            if delta > count * .02:
                result = "Miss"
            elif min(len(group), len(control)) >= 3 and min(r["seconds"] for r in group + control) >= 60:
                result = "Frame target met"
        values = [scene, "On" if enabled else "Off", str(count), str(len(group))]
        values.extend(f"{v:.2f}" if v is not None else "—" for v in ms + [delta, director, gpu])
        lines.append("| " + " | ".join(values + [str(frustum), result]) + " |")
    (args.out / "README.md").write_text("\n".join(lines) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
