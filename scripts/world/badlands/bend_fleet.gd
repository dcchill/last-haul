extends RefCounted
## Parked scenery only. Keep the catalog's static body, visibility distances
## and measured space around the drive. Wheels sit on the same ground plane.
const Stock := preload("res://scripts/world/terrain/cove_fittings.gd")
const TYPES := {
	"car_white":"car_green", "car_red":"car_green", "car_green":"car_green",
	"car_rust":"car_rust", "pickup_truck":"pickup_truck", "delivery_van":"delivery_van"
}
const TINT := {"car_white":"d8d4bd", "car_red":"9e2920"}
const SLOT := {"car_green":0,"car_rust":1,"pickup_truck":2,"delivery_van":3}
var stock = Stock.acquire("fleet")
var enamel := {}
var issued := 0

func fit(node: Node3D, kind: String) -> void:
	if not TYPES.has(kind):
		return
	var view := node.get_child(0) as MeshInstance3D
	var bounds := view.mesh.get_aabb()
	var id: String = TYPES[kind]
	var parts: Array = stock.fit(id,bounds)
	view.mesh = parts[0]
	view.transform = view.transform*parts[1]
	for i in view.mesh.get_surface_count():
		var mat := view.mesh.surface_get_material(i)
		if mat.resource_name=="road_pine" and TINT.has(kind):
			if not enamel.has(kind):
				var paint := mat.duplicate() as ShaderMaterial
				paint.set_shader_parameter("tint",Color(TINT[kind]))
				enamel[kind] = paint
			view.set_surface_override_material(i,enamel[kind])
		elif mat.resource_name=="road_ink":
			# The fleet sheet uses four quarter-width plates across its
			# second row. Give each vehicle a separate local registration.
			var tag := mat.duplicate() as StandardMaterial3D
			tag.albedo_texture = preload("res://assets/terrain/bend/registrations.png")
			tag.uv1_scale = Vector3(.5,4./9.,1.)
			tag.uv1_offset = Vector3((issued%8-SLOT[id])*.125,floorf(issued/8.)/12.-1./9.,0.)
			view.set_surface_override_material(i,tag)
			issued += 1
