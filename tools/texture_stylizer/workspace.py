"""Create isolated, immutable trial outputs; never replace project files."""
import hashlib
import io
import json
import os
import shutil
import tempfile
import uuid
from dataclasses import asdict
from datetime import datetime, timezone
from pathlib import Path

import numpy as np
from PIL import Image, __version__ as pillow_version

if __package__:
    from .engine import ENGINE_VERSION, Profile, process, validate_image
else:
    from engine import ENGINE_VERSION, Profile, process, validate_image


def _hash(data):
    return hashlib.sha256(data).hexdigest()


def create_trial(source, output_root, channel, profile=Profile(), flip_normal_y=False, *, dry_run=False):
    """Write one trial atomically in a fresh directory; return its manifest path."""
    source = Path(source).resolve(strict=True)
    if not source.is_file():
        raise ValueError("source must be a file")
    if source.name == "processed.png" and (source.parent / "manifest.json").is_file():
        raise ValueError("select the original source, not a previous trial output")
    data = source.read_bytes()
    with Image.open(io.BytesIO(data)) as original:
        validate_image(original)
        original.load()
        result = process(original, channel, profile, flip_normal_y)
        source_size = original.size
        source_format, source_mode = original.format, original.mode
    encoded = io.BytesIO()
    result.save(encoded, format="PNG")
    png = encoded.getvalue()
    manifest = {"schema": 1, "engine_version": ENGINE_VERSION, "source": str(source), "source_sha256": _hash(data),
                "output_sha256": _hash(png), "channel": channel,
                "profile": asdict(profile), "flip_normal_y": flip_normal_y,
                "source_size": source_size, "output_size": result.size,
                "source_format": source_format, "source_mode": source_mode,
                "runtime": {"pillow": pillow_version, "numpy": np.__version__},
                "warning": "Visual approval required before adopting output in game assets."}
    if dry_run:
        return manifest
    output_root = Path(output_root).resolve()
    output_root.mkdir(parents=True, exist_ok=True)
    trial_id = uuid.uuid4().hex
    temp = Path(tempfile.mkdtemp(prefix=".lhts-", dir=output_root))
    destination = output_root / trial_id
    try:
        (temp / ("original" + source.suffix.lower())).write_bytes(data)
        (temp / "processed.png").write_bytes(png)
        manifest["created_utc"] = datetime.now(timezone.utc).isoformat()
        manifest["original_file"] = "original" + source.suffix.lower()
        manifest["output_file"] = "processed.png"
        (temp / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
        os.rename(temp, destination)
    except BaseException:
        shutil.rmtree(temp, ignore_errors=True)
        raise
    return destination / "manifest.json"
