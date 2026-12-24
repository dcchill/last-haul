"""Check manual wharf exits and failed admission with private Linux user data.

Run python -m tools.architecture.puas.lifecycle on an imported project.
Set GODOT to a native Godot executable or the Godot Flatpak command.
"""
import os
from pathlib import Path
import secrets
import shlex
import shutil
import subprocess
from tempfile import TemporaryDirectory

from .plan import ROOT

SCENE = "res://tools/architecture/puas/lifecycle.tscn"
# Expected status and diagnostic. A nested review must leave its host running.
CASES = {
    "abandon": (0, ""),
    "close": (0, ""),
    "unload": (0, ""),
    "hinge": (0, ""),
    "nested": (0, "The PUAS review requires an independent session"),
    "bounds": (1, "Review bounds must include the parcel and insertion"),
    "bindings": (1, "Incomplete bindings for wharf_17"),
}
OPTIONAL_EXTENSIONS = (
    "addons/latency_upscaling/latency_upscaling.gdextension",
    "native/lasthaul_scav.gdextension",
    "native/bin/liblasthaul_scav.linux.",
)


def run(mode, root):
    data = root / mode
    user = data / "godot/app_userdata/Last Haul"
    user.mkdir(parents=True)
    profile = user / "last_haul_profile.json"
    token = secrets.token_hex(16)
    profile.write_text(token, encoding="ascii")
    before = profile.stat()
    env = {"XDG_DATA_HOME": str(data), "XDG_CONFIG_HOME": str(data / "config")}
    godot = shlex.split(os.environ.get("GODOT") or shutil.which("godot") or "flatpak run org.godotengine.Godot")
    if Path(godot[0]).name == "flatpak" and godot[1:2] == ["run"]:
        # Flatpak ordinarily replaces the host XDG roots on startup.
        godot.insert(2, "--command=env")
        godot += [f"{key}={value}" for key, value in env.items()] + ["/app/bin/godot"]
    command = godot + ["--headless", "--path", str(ROOT), "--fixed-fps", "60", SCENE, "--", mode, token]
    result = subprocess.run(command, cwd=ROOT, env={**os.environ, **env}, timeout=60, text=True,
                            stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    status, diagnostic = CASES[mode]
    output = result.stdout
    # Accept only the known missing Linux libraries before the engine banner.
    startup, _, live = output.partition("Godot Engine v")
    lines = [line for line in startup.splitlines() if not any(ext in line for ext in OPTIONAL_EXTENSIONS)]
    errors = [line for line in lines + live.splitlines() if line.startswith(("ERROR:", "SCRIPT ERROR:", "WARNING:"))]
    expected = ["ERROR: " + diagnostic] if diagnostic else []
    passed = "PUAS LIFECYCLE PASS " + mode
    if result.returncode != status or passed not in output.splitlines() or errors != expected:
        raise SystemExit(f"Lifecycle {mode} returned {result.returncode}\n{output}")
    if (not profile.exists() or profile.read_text(encoding="ascii") != token
            or before.st_mtime_ns != profile.stat().st_mtime_ns or before.st_ino != profile.stat().st_ino):
        raise SystemExit(f"Lifecycle {mode} modified the prior profile")
    leftovers = [p.name for p in user.iterdir() if p.name.startswith(("puas_", profile.name)) and p != profile]
    if leftovers:
        raise SystemExit(f"Lifecycle {mode} left files or locks {leftovers}")
    print(passed, flush=True)


def main():
    with TemporaryDirectory(prefix="puas-lifecycle-", dir=ROOT / ".godot") as directory:
        for mode in CASES:
            run(mode, Path(directory))


if __name__ == "__main__":
    main()
