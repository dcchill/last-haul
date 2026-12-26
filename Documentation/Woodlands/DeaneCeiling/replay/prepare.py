"""Build disposable Deane survey copies under .godot. Run from repository root."""

from pathlib import Path

source = Path(__file__).resolve().parent
out = Path(".godot/ceiling")
out.mkdir(exist_ok=True)


def replace(text, key, value):
    if text.count(key) != 1:
        raise ValueError(f"Review changed survey hook {key!r}")
    return text.replace(key, value)


def scene(original, name, script):
    path = Path(original + ".tscn")
    scene_text = replace(path.read_text(), original + ".gd", str(out / (name + ".gd")))
    (out / (name + ".tscn")).write_text(scene_text)
    (out / (name + ".gd")).write_text(script)


survey = "tools/environment/regional"
base = Path(survey + ".gd").read_text()
anchor = '\t\tawait _frame(key,"clear",hour,0.)\n'
for name, size in [
    ("trial", "2560,1440"),
    ("perf", "2560,1440"),
    ("high4k", "3840,2160"),
    ("export", "2560,1440"),
]:
    text = replace(base, "Vector2i(1920,1080)", f"Vector2i({size})")
    if name == "export":
        text += "\n" + (source / "extract").read_text()
        hook = '\t\tif key=="market_in": extract(raid.zone.district)\n'
    else:
        hook = (source / ("paired" if name == "trial" else "measure")).read_text()
    scene(survey, name, replace(text, anchor, anchor + hook))
scene(survey, "grey", (source / "grey.gd").read_text())

walk = "tools/architecture/puas/cove_check"
text = Path(walk + ".gd").read_text()
text = replace(
    text,
    '"res://.godot/daylight/" + ("reverse" if "reverse" in OS.get_cmdline_user_args() else "walk")',
    '"res://.godot/ceiling/" + ("Bwalk" if "occluded" in OS.get_cmdline_user_args() else "Awalk")',
)
store = "\tvar store: Node3D = district.city.buildings.main_1801.host\n"
text = replace(
    text,
    store,
    store
    + '\tif "occluded" in OS.get_cmdline_user_args():\n\t\tfor k in [0,2]: district.deane.spill[k].shadow_enabled = true\n',
)
start = "\tvar distance := 0.\n\tvar ticks := 0\n"
text = replace(
    text,
    start,
    "\tif market:\n\t\troute.resize(5)\n\t\tfor i in [3,2,1,0]: route.append(route[i])\n"
    + start,
)
scene(walk, "walk", text)
