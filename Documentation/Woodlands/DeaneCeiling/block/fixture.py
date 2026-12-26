"""Match the existing grey store, in local metres. Only the aperture term changes."""
from pathlib import Path
here = Path(__file__).resolve().parent
base = (here.parent / "replay/grey.gd").read_text()
source = (here / "first").read_text()
prefix, term = source.split('"""')[1::2]
term = term[:term.index("vec3 q=")] + """
	vec3 receiver=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 facing=mat3(INV_VIEW_MATRIX)*NORMAL;
	""" + term[term.index("float f="):]
shader = """shader_type spatial;
""" + prefix + """
void fragment() {
	ALBEDO = vec3(.18);
	ROUGHNESS = .7;
"""
base = base[:base.index("var grey")] + '''var grey := ShaderMaterial.new()
	grey.shader = Shader.new()
	grey.shader.code = """''' + shader + '''}"""
	''' + base[base.index("var clear"):]
base = base[:base.index("for i in 30:")] + '''for i in 6: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://.godot/gap/neutral0.png")
	grey.shader.code = """''' + shader + term + '''}"""
	for i in 6: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://.godot/gap/neutral1.png")
	get_tree().quit()
'''
out = Path(".godot/gap/fixture.gd")
out.write_text(base)
out.with_suffix(".tscn").write_text(Path("tools/environment/regional.tscn").read_text().replace("tools/environment/regional.gd",str(out)))
