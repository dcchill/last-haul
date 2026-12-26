"""Create disposable regional survey scenes from the live Woodlands review."""
from pathlib import Path

here = Path(__file__).resolve().parent
out = Path(".godot/gap")
out.mkdir(exist_ok=True, parents=True)
survey = Path("tools/environment/regional.gd")


def scene(name, hook, functions):
    script = survey.read_text()
    anchor = '\t\tawait _frame(key,"clear",hour,0.)\n'
    assert script.count(anchor) == 1
    script = script.replace(anchor, anchor + hook) + "\n" + functions
    target = out / (name + ".gd")
    target.write_text(script)
    source = survey.with_suffix(".tscn").read_text()
    assert source.count(str(survey)) == 1
    target.with_suffix(".tscn").write_text(source.replace(str(survey), str(target)))


scene("export", (here / "capture").read_text(), (here / "extract").read_text())

# Use one disposable raid for the two separate comparisons.
scene("pilot", """		if key=="market_in":
			var site: Node3D = raid.zone.district.city.buildings.main_1801.host
			for experiment in ["first","second"]:
				var test = load("res://.godot/gap/"+experiment+".gd").new()
				await test.run(self,site)
""", "")
pilot = out / "pilot.gd"
pilot.write_text(pilot.read_text().replace("Vector2i(1920,1080)", "Vector2i(2560,1440)"))
for name in ["first","second"]:
    (out / (name+".gd")).write_text((here/"common").read_text()+(here/name).read_text())

# Repeat at UHD. After timing, expose the projected signal alone on the same panes.
for name in ("first","second"):
    code = (out/(name+".gd")).read_text().replace("gap/probes/", "gap/uhd/")
    if name=="second":
        code = code.replace('await measure(review,"road")','''await measure(review,"road")
	toggle(true)
	for sh in shaders.values():
		sh.code = sh.code.replace("RADIANCE=vec4(textureLod(opposite,uv,ROUGHNESS*5.).rgb,coverage);","ALBEDO=vec3(0.); SPECULAR=0.; EMISSION=textureLod(opposite,uv,ROUGHNESS*5.).rgb*coverage; ALPHA=1.;")
	await snap(review,"projection")''')
    (out/(name+"4k.gd")).write_text(code)
(out / "uhd.gd").write_text(pilot.read_text().replace("2560,1440","3840,2160").replace('["first","second"]','["first4k","second4k"]'))
(out / "uhd.tscn").write_text((out / "pilot.tscn").read_text().replace("pilot.gd","uhd.gd"))

third = (here/"common").read_text()
third = third[:third.index("func toggle")] + third[third.index("func snap"):]
third += (here/"third").read_text()
(out/"third.gd").write_text(third)
(out/"tiles.gd").write_text(pilot.read_text().replace('["first","second"]','["third"]'))
(out/"tiles.tscn").write_text((out/"pilot.tscn").read_text().replace("pilot.gd","tiles.gd"))
(out/"third4k.gd").write_text(third.replace("gap/probes/", "gap/uhd/"))
(out/"tiles4k.gd").write_text((out/"tiles.gd").read_text().replace("2560,1440","3840,2160").replace('["third"]','["third4k"]'))
(out/"tiles4k.tscn").write_text((out/"tiles.tscn").read_text().replace("tiles.gd","tiles4k.gd"))
