"""Use the previous return walk with a single experimental material path per run."""
from pathlib import Path

out = Path(".godot/gap")
old = Path(".godot/ceiling/walk.gd")
text = old.read_text()
text = text.replace('"res://.godot/ceiling/" + ("Bwalk" if "occluded" in OS.get_cmdline_user_args() else "Awalk")',
                    '"res://.godot/gap/" + ("portal" if "portal" in OS.get_cmdline_user_args() else "reflection")')
start = text.index('\tif "occluded" in OS.get_cmdline_user_args():')
end = text.index("\tif market:",start)
setup = (out / "second.gd").read_text().split("\tvar buildings = ")[1].split("\tfor flag in")[0]
setup = "\tvar buildings = "+setup
setup = setup.replace("review.raid.zone.district","district").replace("install(","probe.install(").replace(",PREFIX,REFLECT",",probe.PREFIX,probe.REFLECT").replace("variants.values()","probe.variants.values()")
text = text[:start]+'''	var probe
	if "portal" in OS.get_cmdline_user_args():
		probe = load("res://.godot/gap/first.gd").new()
		probe.install(store,["cove_sales_floor.gdshader","cove_weathered_surface.gdshader","coating.gdshader"],probe.WINDOWS,probe.WEIGHT)
	else:
		probe = load("res://.godot/gap/second.gd").new()
'''+ "".join("\t"+line for line in setup.splitlines(True))+'''	probe.toggle(true)
''' + text[end:]
assert "occluded" not in text and ".godot/ceiling/" not in text
(out / "walk.gd").write_text(text)
(out / "walk.tscn").write_text(old.with_suffix(".tscn").read_text().replace("ceiling/","gap/"))

# Replay the third test without changing the original walk's movement or lighting.
text = text.replace('("portal" if "portal" in OS.get_cmdline_user_args() else "reflection")','"transfer"')
text = text[:text.index("\tvar probe\n")] + """	var probe = load("res://.godot/gap/third.gd").new()
	probe.configure(store,district.deane.spill)
	probe.toggle(true)
""" + text[text.index("\tif market:",text.index("\tvar probe\n")):]
text = text.replace("\t\t\tcam.rotation.y = player._yaw","\t\t\tcam.rotation.y = player._yaw\n\t\t\tprobe.update_energy()")
(out / "transfer.gd").write_text(text)
(out / "transfer.tscn").write_text((out / "walk.tscn").read_text().replace("walk.gd","transfer.gd"))
