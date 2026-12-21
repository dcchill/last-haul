"""Build a disposable Windows debug benchmark without editing production presets."""
import argparse
from pathlib import Path
import shutil
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[2]


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--godot", type=Path, required=True, help="Godot 4.7.2 console executable")
    parser.add_argument("--template", type=Path, required=True, help="Matching windows_debug_x86_64.exe")
    args = parser.parse_args()
    template = args.template.resolve(strict=True)
    godot = args.godot.resolve(strict=True)
    if not (ROOT / ".godot/imported").is_dir():
        parser.error("Import the project in Godot first")
    scratch = ROOT / ".tmp"
    scratch.mkdir(exist_ok=True)
    output = Path(tempfile.mkdtemp(dir=scratch, prefix="ehis-export-"))
    project = output / "source"
    binary = output / "bin/EHIS.exe"
    binary.parent.mkdir()
    print(f"Staging in {output}", flush=True)
    ignore = shutil.ignore_patterns(".git", "*.blend", "*.blend1", "__pycache__")
    for folder in [".godot/imported", "scripts", "assets", "scenes", "data", "shaders",
                   "audio", "rendering", "addons", "native/bin", "tools/drifters"]:
        shutil.copytree(ROOT / folder, project / folder, ignore=ignore)
    for path in [".godot/global_script_class_cache.cfg", ".godot/uid_cache.bin",
                 ".godot/extension_list.cfg", "icon.svg", "icon.svg.import",
                 "native/lasthaul_scav.gdextension", "native/lasthaul_scav.gdextension.uid"]:
        shutil.copyfile(ROOT / path, project / path)
    preset = (ROOT / "export_presets.cfg").read_text(encoding="utf-8")
    preset = preset.replace('custom_template/debug=""', f'custom_template/debug="{template.as_posix()}"')
    (project / "export_presets.cfg").write_text(preset.replace("tools/*,", ""), encoding="utf-8")
    settings = (ROOT / "project.godot").read_text(encoding="utf-8")
    (project / "project.godot").write_text(
        settings.replace("res://scenes/main.tscn", "res://tools/drifters/benchmark.tscn"), encoding="utf-8")
    subprocess.run([str(godot), "--headless", "--path", str(project),
                    "--export-debug", "Windows Desktop", str(binary)], check=True)
    print(binary.with_suffix(".console.exe"))


if __name__ == "__main__":
    main()
