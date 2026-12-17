extends RefCounted
## Shared by the audit, the graphical verifier and the headless art tests.
## Imported fitted gear carries its own UVs. The two exoframe parts occupy
## clothing slots but are rigid. The medical bag is sewn like the backpacks.
static func sewn(id: String, category: String) -> bool:
	if ItemModels.GLB_MODELS.has(id) or id in ["eframe_stabilizer","eframe_mobility","jcc_r4","jcc_g2"]:
		return false
	return category in ["clothing","armor","rig","backpack"] or id in [
		"med_kit","med_jcc_mk3","med_jcc_tq1","jcc_pouches","jcc_s2"]

static func check(model: Node3D, id: String, expect: Callable) -> void:
	var category: String = ItemDB.get_def(id).category
	var needs_sewing := sewn(id,category)
	var found := false
	var stitched := false
	for mi: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		if not mi.mesh:
			continue
		for i in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(i) as ShaderMaterial
			if not mat or mat.shader not in [ItemModels.FINISH,ItemModels.EQUIPMENT_SURFACE.SURFACE]:
				continue
			var patina := mat.get_shader_parameter("patina") as Texture2D
			var bound := patina != null and patina.resource_path == "res://assets/loot/wear/patina.png"
			expect.call(bound,id+" missing wear texture on "+mi.name)
			found = found or bound
			if needs_sewing and mat.shader == ItemModels.FINISH:
				var chart := mat.get_shader_parameter("sewing") as Texture2D
				stitched = stitched or (mat.get_shader_parameter("tailored") == true
					and mat.get_shader_parameter("fibre") is Texture2D
					and chart != null and chart.resource_path == "res://assets/loot/wear/"+id+".png"
					and chart.get_height()==2*chart.get_width())
	if needs_sewing:
		expect.call(stitched,id+" missing sewing map. Run the loot audit, studio and weather.py, then reimport.")
	if category not in ["weapon","part"]:
		expect.call(found,id+" missing wear material")
