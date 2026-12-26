#!/usr/bin/env python3
"""Start Quest Studio as its own lightweight Godot application."""
from __future__ import annotations

import argparse
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile


ROOT = Path(__file__).resolve().parents[2]
APP_ID = "org.lasthaul.QuestStudio"
FILES = {
    "tools/quest_studio/desktop/main.gd": "app/main.gd",
    "tools/quest_studio/desktop/main.tscn": "app/main.tscn",
    "addons/quest_studio/studio.gd": "addons/quest_studio/studio.gd",
    "scripts/campaign/quest_catalog.gd": "scripts/campaign/quest_catalog.gd",
    "scripts/world/badlands/dispatch_catalog.gd": "scripts/world/badlands/dispatch_catalog.gd",
}
PROJECT_TEMPLATE = "tools/quest_studio/desktop/project.godot"


def godot_command() -> list[str]:
    configured = os.environ.get("GODOT_BIN")
    if configured:
        return [configured]
    for name in ("godot", "godot4", "godot-bin"):
        executable = shutil.which(name)
        if executable:
            return [executable]
    flatpak = shutil.which("flatpak")
    if flatpak:
        result = subprocess.run(
            [flatpak, "info", "org.godotengine.Godot"],
            stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
        )
        if result.returncode == 0:
            return [flatpak, "run", "org.godotengine.Godot"]
    raise RuntimeError("Godot 4.7 is required. Set GODOT_BIN to its executable.")


def atomic_bytes(path: Path, content: bytes) -> None:
    if path.is_file() and path.read_bytes() == content:
        return
    path.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile(dir=path.parent, delete=False) as handle:
        handle.write(content)
        temporary = Path(handle.name)
    try:
        temporary.replace(path)
    finally:
        temporary.unlink(missing_ok=True)


def prepare_app(root: Path) -> Path:
    if not (root / "data/campaign/dispatches.json").is_file():
        raise RuntimeError(f"Not a Last Haul quest project: {root}")

    # Only the shared workbench and data-only validation scripts are copied.
    # The game catalogues, thumbnails, playtest scene and assets stay in the
    # real source project. Source updates become available on the next launch.
    contents = {target: (root / source).read_bytes() for source, target in FILES.items()}
    project = (root / PROJECT_TEMPLATE).read_text()
    project += "\n[quest_studio]\nproject_root=" + json.dumps(root.as_posix(), ensure_ascii=False) + "\n"
    contents["project.godot"] = project.encode()
    digest = hashlib.sha256()
    for name, content in contents.items():
        digest.update(name.encode())
        digest.update(content)
    base = Path(os.environ.get("XDG_CACHE_HOME", Path.home() / ".cache"))
    app = base / "last-haul-quest-studio" / digest.hexdigest()[:16]
    for target, content in contents.items():
        atomic_bytes(app / target, content)
    return app


def desktop_quote(value: str) -> str:
    return '"' + value.replace("\\", "\\\\").replace('"', '\\"').replace("$", "\\$").replace("`", "\\`").replace("%", "%%") + '"'


def install_launcher(root: Path) -> Path:
    if sys.platform != "linux":
        raise RuntimeError("Desktop menu registration is available on Linux.")
    applications = Path(os.environ.get("XDG_DATA_HOME", Path.home() / ".local/share")) / "applications"
    launcher = applications / f"{APP_ID}.desktop"
    command = " ".join(
        desktop_quote(str(argument))
        for argument in (sys.executable, root / "tools/quest_studio/launch.py")
    )
    content = (
        "[Desktop Entry]\n"
        "Type=Application\n"
        "Name=Last Haul Quest Studio\n"
        "Comment=Author and publish Last Haul quests\n"
        f"Exec={command}\n"
        f"Icon={root / 'icon.svg'}\n"
        "Terminal=false\n"
        "Categories=Development;Game;\n"
        "StartupNotify=true\n"
    )
    atomic_bytes(launcher, content.encode())
    launcher.chmod(0o755)
    return launcher


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--project", type=Path, default=ROOT, help="Last Haul checkout")
    parser.add_argument("--install-launcher", action="store_true", help="Register the Linux app menu entry")
    parser.add_argument("--smoke", action="store_true", help="Validate in a disposable app session")
    parser.add_argument("--headless", action="store_true", help="Run without a window")
    parser.add_argument("--capture", type=Path, help="Capture the standalone app during a smoke test")
    args = parser.parse_args()

    try:
        root = args.project.expanduser().resolve()
        if args.install_launcher:
            print(install_launcher(root))
            return 0
        app = prepare_app(root)
        command = godot_command()
        if args.headless:
            command.append("--headless")
        command.extend(["--path", str(app)])
        if args.smoke or args.capture:
            command.extend(["--", "--smoke"])
            if args.capture:
                command.extend(["--capture", str(args.capture.resolve())])
        if sys.platform == "linux" and not (args.smoke or args.capture):
            import fcntl
            checkout_key = hashlib.sha256(os.fsencode(root)).hexdigest()[:16]
            with (app.parent / (checkout_key + ".lock")).open("a") as lock:
                try:
                    fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
                except BlockingIOError:
                    print("Quest Studio is already running for this checkout.")
                    return 0
                return subprocess.run(command).returncode
        return subprocess.run(command).returncode
    except (OSError, RuntimeError) as error:
        print(f"Quest Studio: {error}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
