"""Keep photo evidence, read-only style measurements and review decisions separate."""

import json
import sys
from pathlib import Path

import numpy as np
import subject
from PIL import Image

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))
import audit_art
import capture_review as capture

ROOT = capture.ROOT
BENCH = capture.REFERENCE
PILOT = subject.ITEM
CAMERAS = ("inventory", "chase", "profile")
BASE = ("silhouette", "proportions", "left", "right", "perspective")
BLOCK_VIEWS = {
    "silhouette": ("reference.png", "difference.png"),
    "proportions": ("reference.png", "difference.png"),
    "left": ("left.png",),
    "right": ("right.png",),
    "perspective": ("front.png", "rear.png", "perspective.png"),
}
FINISH = (
    "features",
    "symmetry",
    "asymmetry",
    "shading",
    "materials",
    "first_person",
    "parallax",
    "godot_import",
    "performance",
    "photo_coverage",
)


def read(path):
    return json.loads(path.read_text(encoding="utf8"))


def write(path, value):
    path.write_text(json.dumps(value, indent=2, allow_nan=False) + "\n", encoding="utf8")


def external(path):
    path = Path(path).resolve()
    if path.is_relative_to(ROOT):
        raise ValueError("Staging must be outside the game project")
    return path


def benchmark():
    capture.check_benchmark()
    root = ROOT / "assets/weapons/parallax"
    stats = {}
    for name in ("albedo", "normal", "orm"):
        pixels = np.asarray(Image.open(root / f"eidolon_{name}.png").convert("RGB"))
        stats[name] = {
            "size": list(pixels.shape[:2]),
            "rgb_p10_50_90": np.percentile(pixels.reshape(-1, 3), [10, 50, 90], axis=0).tolist(),
        }
    return {
        "item": BENCH,
        "source_triangles": {p.name: audit_art.audit(p)[0] for p in root.glob("*.glb")},
        "textures": stats,
        "sources": read(capture.REVIEW / "parallax.json"),
        "style": read(HERE / "field07.json"),
    }


def register(folder, item, layout):
    """Classify distinct sources by role. Never count a supplied duplicate twice."""
    source = capture.REVIEW / "references" / item
    photos = capture.check_photos(source)
    supplied = capture.supplied_references(source)
    index = {r["file"]: r for r in photos + supplied}
    if len(index) != len(photos + supplied):
        raise ValueError("Ambiguous photo names")
    for name, info in layout["references"].items():
        if index[name]["sha256"] != info["sha256"]:
            raise ValueError(f"Evidence changed for {name}")
    main = layout["primary"]
    photo = source / main
    if not photo.exists():
        photo = ROOT / "Design References/gunref" / main
    with Image.open(photo) as im:
        aligned = im.convert("RGB").rotate(
            layout["rotation"], Image.Resampling.BICUBIC, expand=True, fillcolor="white"
        )
    # Conservative bounds ignore JPEG specks. Include bright specular pixels in the final mask.
    mask = threshold(aligned, layout["crop_cutoff"])
    aligned = aligned.crop(mask.getbbox())
    w = layout["width"]
    aligned = aligned.resize((w, round(aligned.height * w / aligned.width)), Image.Resampling.LANCZOS)
    aligned.save(folder / "reference.png")
    threshold(aligned, layout["cutoff"]).save(folder / "reference-mask.png")
    write(
        folder / "references.json",
        {
            "item": item,
            "layout": layout,
            "photos": photos,
            "supplied": supplied,
            "unique": len({r["sha256"] for r in index.values()}),
        },
    )


def threshold(image, cutoff):
    mask = image.convert("L").point(lambda p: 255 if p < cutoff else 0)
    if mask.getextrema() != (0, 255):
        raise ValueError("Blank reference mask")
    return mask


def compare_masks(ref, candidate, destination):
    """Align by overall length only. Independent height scaling would hide proportion errors."""
    images = []
    for path in (ref, candidate):
        with Image.open(path) as im:
            im = im.convert("L").point(lambda p: 255 if p >= 128 else 0)
            if im.getextrema() != (0, 255):
                raise ValueError(f"Empty or solid silhouette {path}")
            if path == candidate and (
                0 in im.getbbox()[:2] or any(a == b for a, b in zip(im.getbbox()[2:], im.size))
            ):
                raise ValueError("Candidate is clipped")
            images.append(im.crop(im.getbbox()))
    a, b = images
    b = b.resize((a.width, round(b.height * a.width / b.width)), Image.Resampling.LANCZOS)

    def centered(im):
        canvas = Image.new("L", (a.width, max(a.height, b.height)))
        canvas.paste(im, (0, (canvas.height - im.height) // 2))
        return np.asarray(canvas) > 127

    x, y = centered(a), centered(b)
    board = np.zeros(x.shape + (3,), dtype=np.uint8)
    board[:] = (28, 34, 39)
    board[x & y] = (189, 199, 201)
    board[x & ~y] = (255, 119, 54)
    board[y & ~x] = (49, 214, 164)
    Image.fromarray(board).save(destination)
    return {
        "iou": np.count_nonzero(x & y) / np.count_nonzero(x | y),
        "missing_orange": np.count_nonzero(x & ~y),
        "extra_green": np.count_nonzero(y & ~x),
        "ref_height": a.height,
        "render_height": b.height,
    }


def seal(folder, checks, evidence):
    """A successful script leaves every artistic judgement open."""
    paths = {p.relative_to(folder).as_posix(): capture.digest(p) for p in evidence}
    write(
        folder / "review.json",
        {
            "evidence": paths,
            "gates": {key: {"status": "pending", "observation": "", "views": []} for key in checks},
        },
    )


def verify(folder, keys):
    review = read(folder / "review.json")
    if not review["evidence"]:
        raise ValueError("Missing review evidence")
    for name, signature in review["evidence"].items():
        if not (folder / name).resolve().is_relative_to(folder.resolve()):
            raise ValueError("Evidence escaped the review directory")
        if capture.digest(folder / name) != signature:
            raise ValueError(f"Stale evidence {name}")
    for key in keys:
        entry = review["gates"][key]
        if (
            entry["status"] != "pass"
            or not entry["observation"].strip()
            or not entry["views"]
            or not set(entry["views"]) <= review["evidence"].keys()
            or not any(Path(v).suffix.lower() in (".png", ".jpg") for v in entry["views"])
        ):
            raise ValueError(f"Review required for {key}")
    return review


def reviewed_block(folder):
    review = verify(folder, BASE)
    if (folder / "block-review.json").exists():
        raise ValueError("Select a reviewed clay pass")
    for name, views in BLOCK_VIEWS.items():
        if not set(views) <= set(review["gates"][name]["views"]):
            raise ValueError(f"Missing required clay views for {name}")
    return review
