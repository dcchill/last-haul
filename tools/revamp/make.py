"""Builds revamp assets: Blender model, baked maps, GLB, review sheet and checks.

  py tools/revamp/make.py <name>|@<family module>... [--draft] [--views a,b] [--no-render] [--jobs 3]

--draft renders the source surfaces without unwrapping to maps, for fast shape and finish work.
A full run writes assets/revamp/<group>/<name>.glb with its maps beside it, contact sheets
<work>/review_N.jpg and rows in tools/revamp/results.json. Work files live outside the repository in
%LOCALAPPDATA%/LastHaulRevamp/work."""
import argparse, json, os, struct, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
ROOT = HERE.parent.parent
sys.path.insert(0, str(HERE))
import labels, specs

BLENDER = os.environ.get("LH_BLENDER", r"C:\Users\daria\AppData\Local\SINNON\AssetGenerator\modules\blender\blender-4.5.17-windows-x64\blender.exe")
WORK = Path(os.environ["LOCALAPPDATA"]) / "LastHaulRevamp" / "work"


def blender(name, work, stage, views=None):
    cmd = [BLENDER, "-b", "--factory-startup", "-P", str(HERE / "run.py"), "--", name, str(work), stage] + ([views] if views else [])
    r = subprocess.run(cmd, capture_output=True, text=True, encoding="utf8", errors="replace")
    (work / f"{stage}.log").write_text(r.stdout + r.stderr, encoding="utf8")
    keep = [l for l in r.stdout.splitlines() if l.startswith(("STATS", "DONE", "NOTE"))]
    for l in keep:
        if "missing" in l:
            print(name, l)
    if not any(l.startswith("DONE") for l in keep):
        raise RuntimeError(stage + " failed\n" + "\n".join(l for l in (r.stdout + r.stderr).splitlines()[-40:] if "Warning" not in l)[-1800:])


def link_maps(glb, dest, name, files):
    """Point the opaque material at texture files beside the GLB."""
    b = glb.read_bytes()
    n = struct.unpack_from("<I", b, 12)[0]
    j = json.loads(b[20:20 + n])
    rest = b[20 + n:]
    j["images"] = [{"uri": f.name, "mimeType": "image/webp"} for f in files.values()]
    j["textures"] = [{"source": i} for i in range(len(files))]
    at = {k: {"index": i} for i, k in enumerate(files)}
    for m in j["materials"]:
        if m["name"] == name:
            m["pbrMetallicRoughness"] = {"baseColorTexture": at["albedo"], "metallicRoughnessTexture": at["orm"]}
            m["normalTexture"], m["occlusionTexture"] = at["normal"], at["orm"]
            if "emission" in at:
                m["emissiveTexture"], m["emissiveFactor"] = at["emission"], [1, 1, 1]
    head = json.dumps(j, separators=(",", ":")).encode()
    head += b" " * (-len(head) % 4)
    out = struct.pack("<4sII", b"glTF", 2, 20 + len(head) + len(rest)) + struct.pack("<I4s", len(head), b"JSON") + head + rest
    dest.write_bytes(out)


SIDECAR = """[remap]

importer="texture"
type="CompressedTexture2D"

[deps]

[params]

compress/mode=2
compress/high_quality=%s
compress/lossy_quality=0.7
compress/hdr_compression=1
compress/normal_map=%d
compress/channel_pack=0
mipmaps/generate=true
mipmaps/limit=-1
roughness/mode=0
roughness/src_normal=""
process/fix_alpha_border=true
process/premult_alpha=false
process/normal_map_invert_y=false
process/hdr_as_srgb=false
process/hdr_clamp_exposure=false
process/size_limit=0
detect_3d/compress_to=0
"""


def sidecar(path):
    """VRAM compression and mipmaps from the first import; Godot fills in the rest."""
    f = Path(str(path) + ".import")
    if not f.exists():
        nm = path.stem.endswith("_normal")
        f.write_text(SIDECAR % ("true" if path.stem.endswith("_albedo") else "false", 1 if nm else 2), newline="\n")


def tile(p, w, h, mark):
    im = Image.open(p).convert("RGB").resize((w, h), Image.LANCZOS)
    d = ImageDraw.Draw(im)
    d.text((9, 6), mark, (232, 232, 226), ImageFont.truetype("arial.ttf", 17), stroke_width=2, stroke_fill=(20, 20, 20))
    return im


def board(tiles, cols, out, w, h):
    rows = -(-len(tiles) // cols)
    im = Image.new("RGB", (w * cols, h * rows), (24, 26, 28))
    for i, t in enumerate(tiles):
        im.paste(t, (i % cols * w, i // cols * h))
    im.save(out, quality=88)
    print("SHEET", out)


def order(p):
    k = p.stem.split("_", 1)[1]
    return ({"front": 0, "back": 1, "open": 2}.get(k, 50), k)


def note(st):
    """One line for the review: what a person must check, problems first."""
    bad = []
    size = [b - a for a, b in zip(*st["envelope"])]
    for i, (d, sp) in enumerate(zip(st["dev_pct"], st["spill_mm"])):
        if abs(d) > 1.0 and abs(d) * size[i] / 100 > 0.004:
            bad.append("%s %+.1f%%" % ("xyz"[i], d))
        if sp > 4:
            bad.append("%s spills %.0fmm" % ("xyz"[i], sp))
    return "%s  %.1fk tris  %dpx %d/m%s" % (st["name"], st["tris"] / 1000, st["texture"], st["texels_per_m"], "   ! " + ", ".join(bad) if bad else "")


def build(name, o):
    work = WORK / name
    work.mkdir(parents=True, exist_ok=True)
    labels.draw(name, work)
    prefix = "draft" if o.draft else "final"
    if not o.views:
        for p in work.glob(f"{prefix}_*.png"):
            p.unlink()
    if o.draft:
        blender(name, work, "draft", o.views)
    else:
        for p in work.glob(f"{name}_*.png"):
            p.unlink()
        blender(name, work, "bake")
        st = json.loads((work / "stats.json").read_text())
        dest = ROOT / "assets" / "revamp" / st["group"]
        dest.mkdir(parents=True, exist_ok=True)
        files = {}
        for k in ("albedo", "normal", "orm", "emission"):
            src = work / f"{name}_{k}.png"
            if src.exists():
                files[k] = dest / f"{name}_{k}.webp"
                Image.open(src).convert("RGB").save(files[k], quality=95 if k == "normal" else 90, method=5)
                sidecar(files[k])
        link_maps(work / f"{name}.glb", dest / f"{name}.glb", name, files)
        if not o.no_render:
            blender(name, work, "render", o.views)
    return json.loads((work / "stats.json").read_text())


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("names", nargs="+", help="asset names, or @module for a whole family file")
    ap.add_argument("--draft", action="store_true")
    ap.add_argument("--views")
    ap.add_argument("--no-render", action="store_true")
    ap.add_argument("--jobs", type=int, default=3)
    ap.add_argument("--cols", type=int, default=4)
    ap.add_argument("--width", type=int, default=500)
    ap.add_argument("--out", default="review")
    o = ap.parse_args()
    for f in (ROOT / "assets" / "revamp" / "shared").glob("*.webp"):
        sidecar(f)
    names = []
    for n in o.names:
        names += specs.props_in(n[1:]) if n.startswith("@") else [n]
    done, failed = {}, []
    with ThreadPoolExecutor(o.jobs) as pool:
        jobs = {n: pool.submit(build, n, o) for n in names}
        for n, j in jobs.items():
            try:
                done[n] = j.result()
            except Exception as e:
                failed.append(n)
                print("FAILED", n, e)
    prefix = "draft" if o.draft else "final"
    tiles, h = [], int(o.width * 0.75)
    for n, st in done.items():
        print("OK", note(st))
        if o.no_render and not o.draft:
            continue
        shots = sorted((WORK / n).glob(f"{prefix}_*.png"), key=order)
        if o.views:
            shots = [p for p in shots if p.stem.split("_", 1)[1] in o.views.split(",")]
        tiles += [tile(p, o.width, h, note(st) if i == 0 else p.stem.split("_", 1)[1]) for i, p in enumerate(shots)]
    for i in range(0, len(tiles), o.cols * 3):
        board(tiles[i:i + o.cols * 3], o.cols, WORK / f"{o.out}_{i // (o.cols * 3) + 1}.jpg", o.width, h)
    if not o.draft:
        book = HERE / "results.json"
        data = json.loads(book.read_text()) if book.exists() else {}
        data.update(done)
        book.write_text(json.dumps(data, indent=1, sort_keys=True) + "\n", newline="\n")
    if failed:
        sys.exit("failed: " + " ".join(failed))


main()
