extends Node3D
## Example layouts built only from PropRegistry calls. Set `layout` to "interior" or "exterior".
##   godot --path . res://scenes/tools/prop_example_interior.tscn
##   godot --path . res://scenes/tools/prop_example_exterior.tscn

const INTERIOR := [
	["office_desk", -3.4, -2.6, 0, 1], ["office_chair", -3.4, -1.8, 170, 0], ["filing_cabinet", -5.1, -3.4, 0, 0],
	["computer_workstation", -3.1, -2.6, 0, -2], ["bookshelf", -1.5, -3.6, 0, 1], ["wall_clock", -3.0, -3.94, 0, 0],
	["medical_cart", 1.0, -3.3, 0, 0], ["hospital_bed", 3.0, -2.6, 0, 3], ["patient_monitor", 4.3, -3.4, -20, 0], ["iv_stand", 1.9, -2.5, 0, 1],
	["biohazard_bin", 5.1, -1.2, -90, 0], ["first_aid_cabinet", 0.2, -3.94, 0, 0], ["pharma_fridge", 5.2, -3.4, 0, 1],
	["military_locker", -5.3, 1.0, 90, 2], ["weapon_rack", -5.3, 2.4, 90, 2], ["ammo_box", -3.9, 3.3, 15, 0], ["metal_crate", -3.3, 2.0, 12, 0],
	["duffel_bag", -2.1, 3.1, -25, 0], ["backpack", -1.2, 3.4, 30, 3], ["tool_chest", 1.0, 3.4, 180, 0], ["research_case", 3.1, 3.2, 170, 0],
	["wall_safe", 5.9, 1.4, -90, 0], ["cash_register", 3.8, 0.7, 90, 2], ["guard_desk", 3.8, 0.7, 90, 0], ["food_cooler", 0.2, 0.5, 10, 0],
]
const EXTERIOR := [
	["delivery_van", -7.0, -4.2, 8, 3], ["hatchback", 0.2, -4.6, -6, 2], ["pickup_truck", 7.2, -3.8, 176, 2], ["military_truck", -8.0, 4.8, 3, 2],
	["concrete_roadblock", -1.8, 0.2, 18, 1], ["concrete_road_barrier", 1.0, 0.5, -12, 1], ["traffic_cone", 2.8, 0.1, 0, 1], ["traffic_cone", 3.4, 0.5, 40, 2],
	["highway_guardrail", 6.6, 1.2, 0, 2], ["razor_wire", 0.4, 2.6, 4, 1], ["sandbag_barricade", -2.4, 3.0, 5, 1], ["searchlight", -1.0, 4.4, 150, 0],
	["scavenger_tent", 3.6, 5.2, -24, 2], ["campfire_ring", 5.8, 3.8, 0, 1], ["makeshift_stove", 6.8, 5.8, 200, 0], ["drying_rack", 8.6, 3.9, -80, 1],
	["notice_board", 2.0, 8.0, 180, 1], ["scrap_storage", 9.4, 7.0, 40, 0], ["buried_cache", 11.2, 2.6, 0, 0], ["dead_tree", 12.0, -2.0, 0, 0],
	["fallen_trunk", -4.5, 9.4, 12, 1], ["stump", 13.0, 1.4, 0, 2], ["climbing_vines", -12.0, -1.0, 90, 1], ["puddle_overlay", -3.8, -1.2, 25, 2],
	["puddle_overlay", 5.0, -1.0, 80, 1], ["garbage_pile", -11.0, 0.8, 30, 1], ["shopping_cart", -9.4, 0.3, 66, 3], ["bicycle", 11.0, 5.2, 72, 2],
]

var layout := "interior"
var containers: Array = []

func _ready() -> void:
	_build()
	var cam := Camera3D.new()
	add_child(cam)
	if layout == "interior":
		cam.look_at_from_position(Vector3(0, 7.5, 9.5), Vector3(0, 0.4, 0))
	else:
		cam.look_at_from_position(Vector3(0, 13, 19), Vector3(0, 0.6, 0.8))
	cam.current = true

func screenshot_setup() -> void:
	await get_tree().process_frame

func _build() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.46, 0.5, 0.52)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.74, 0.76, 0.8)
	e.ambient_light_energy = 0.5
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-54, -32, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var m := MeshKit.new()
	if layout == "interior":
		m.box("tile", Vector3(0, -0.05, 0), Vector3(12.4, 0.1, 8.4))
		m.box("plaster", Vector3(0, 1.4, -4.1), Vector3(12.4, 2.8, 0.2))
		m.box("plaster_green", Vector3(-6.1, 1.4, 0), Vector3(0.2, 2.8, 8.4))
		m.box("plaster_green", Vector3(6.1, 1.4, 0), Vector3(0.2, 2.8, 8.4))
	else:
		m.box("asphalt", Vector3(0, -0.05, -3.4), Vector3(34, 0.1, 8.0))
		m.box("dirt", Vector3(0, -0.06, 6), Vector3(34, 0.1, 13))
		m.box("concrete_panel", Vector3(-12.3, 1.5, -1.0), Vector3(0.3, 3.0, 5.0))
	add_child(m.build_instance())
	for row in (INTERIOR if layout == "interior" else EXTERIOR):
		PropRegistry.spawn(self, row[0], Vector3(row[1], _base_y(row), row[2]), row[3], maxi(row[4], 0), rng, containers)

## Items that sit on furniture or hang on walls in the example rooms.
func _base_y(row: Array) -> float:
	match row[0]:
		"computer_workstation": return 0.76
		"cash_register": return 0.78
		"wall_clock": return 1.9
		"first_aid_cabinet", "wall_safe": return 1.15
	return 0.0
