class_name DPMArena
extends Node3D
## Movement test range, independent of raids. Run scenes/tools/dpm_arena.tscn.
## Each station is stored in `spots`: stand there and face -Z.

const SURFACES := ["concrete", "metal", "wet_metal", "wood", "grass", "dirt", "gravel", "mud", "snow", "rubble", "water"]
const SURFACE_COLORS := {
	"concrete": Color(0.5, 0.5, 0.5), "metal": Color(0.45, 0.52, 0.6), "wet_metal": Color(0.25, 0.38, 0.5),
	"wood": Color(0.5, 0.36, 0.22), "grass": Color(0.28, 0.42, 0.2), "dirt": Color(0.4, 0.3, 0.2),
	"gravel": Color(0.58, 0.56, 0.5), "mud": Color(0.27, 0.2, 0.13), "snow": Color(0.88, 0.9, 0.94),
	"rubble": Color(0.42, 0.38, 0.34), "water": Color(0.15, 0.32, 0.45),
}

var player: Player
var spots: Dictionary = {}
## Tests build the range without a player and spawn their own.
var spawn_player := true

func _ready() -> void:
	_build()
	if spawn_player:
		_spawn()

func _spawn() -> void:
	player = Player.new()
	player.setup(Profile.loadout, Profile.character)
	add_child(player)
	player.global_position = spots.flat
	player.died.connect(_on_died)
	if DisplayServer.get_name() != "headless":
		Game.set_mouse_captured(true)

func _on_died() -> void:
	await get_tree().create_timer(2.0).timeout
	Profile.health = 100.0
	get_tree().reload_current_scene()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		Game.set_mouse_captured(Input.mouse_mode != Input.MOUSE_MODE_CAPTURED)

func _build() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -35, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color(0.5, 0.6, 0.7)
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color(0.7, 0.72, 0.75)
	world.environment.ambient_light_energy = 0.6
	add_child(world)
	_box(Vector3(0, -0.5, 0), Vector3(240, 1, 240), "concrete")

	# Row 1: flat run, barriers and a wall too tall to climb.
	spots.flat = Vector3(0, 0.02, 0)
	_station_barrier("low_barrier", Vector3(14, 0, 0), 0.9, 0.25)
	_station_barrier("mid_barrier", Vector3(24, 0, 0), 1.2, 0.3)
	_station_barrier("high_ledge", Vector3(34, 0, 0), 1.7, 2.5)
	_station_barrier("tall_wall", Vector3(44, 0, 0), 3.2, 0.4)

	# A ledge with a roof too low to fit under.
	spots.no_room = Vector3(54, 0.02, 0)
	_box(Vector3(54, 0.5, -2.6), Vector3(4, 1.0, 2.5), "concrete")
	_box(Vector3(54, 2.4, -2.6), Vector3(4, 1.6, 2.5), "concrete")

	# Crawl space with a 1.3 m and a 0.85 m ceiling.
	spots.low_ceiling = Vector3(64, 0.02, 0)
	_box(Vector3(64, 1.45, 0), Vector3(3, 0.3, 3), "concrete")
	spots.crawl = Vector3(72, 0.02, 0)
	_box(Vector3(72, 1.0, 0), Vector3(3, 0.3, 3), "concrete")

	# Row 2: slopes, stairs, corridor, doorway, rubble, gap.
	spots.ramp = Vector3(0, 0.02, 30)
	_ramp(Vector3(0, 0, 24), 25.0, 10.0, 4.0)
	spots.steep = Vector3(10, 0.02, 30)
	_ramp(Vector3(10, 0, 24), 40.0, 8.0, 4.0)
	spots.stairs = Vector3(20, 0.02, 30)
	for n in 10:
		_box(Vector3(20, 0.09 + n * 0.09, 27.0 - n * 0.3), Vector3(3, 0.18 + n * 0.18, 0.3), "wood")
	spots.corridor = Vector3(30, 0.02, 30)
	_box(Vector3(29.45, 1.25, 24), Vector3(0.3, 2.5, 9), "concrete")
	_box(Vector3(30.55, 1.25, 24), Vector3(0.3, 2.5, 9), "concrete")
	spots.doorway = Vector3(40, 0.02, 30)
	_box(Vector3(38.6, 1.1, 26), Vector3(2, 2.2, 0.3), "concrete")
	_box(Vector3(41.4, 1.1, 26), Vector3(2, 2.2, 0.3), "concrete")
	_box(Vector3(40, 2.3, 26), Vector3(4.8, 0.2, 0.3), "concrete")
	spots.rubble = Vector3(50, 0.02, 30)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for n in 46:
		var size := Vector3(rng.randf_range(0.2, 0.7), rng.randf_range(0.06, 0.26), rng.randf_range(0.2, 0.7))
		var p := Vector3(rng.randf_range(47.5, 52.5), size.y * 0.3, rng.randf_range(20, 28))
		_box(p, size, "rubble", Vector3(rng.randf_range(-0.2, 0.2), rng.randf(), rng.randf_range(-0.2, 0.2)))
	spots.gap = Vector3(62, 3.02, 30)
	_box(Vector3(62, 1.5, 29), Vector3(4, 3, 6), "metal")
	_box(Vector3(62, 1.5, 20), Vector3(4, 3, 6), "metal")

	# A walled tank to swim in: 2.7 m of water, its rim 0.3 m above the surface.
	spots.pool = Vector3(90, 1.22, 54)
	spots.poolside = Vector3(90, 3.02, 49.2)
	for side in [-1.0, 1.0]:
		_box(Vector3(90 + side * 5.0, 1.5, 55), Vector3(2, 3, 12), "concrete")
		_box(Vector3(90, 1.5, 55 + side * 5.0), Vector3(8, 3, 2), "concrete")
	var tank := WaterBody.new(Vector2(8, 8), 2.7)
	tank.position = Vector3(90, 2.7, 55)
	add_child(tank)

	# Row 3: one 18 m lane per surface material.
	for n in SURFACES.size():
		var id: String = SURFACES[n]
		var x := n * 5.0
		_box(Vector3(x, 0.01, 60), Vector3(4.6, 0.02, 24), id)
		spots["surface_" + id] = Vector3(x, 0.04, 70)

func _station_barrier(key: String, at: Vector3, h: float, depth: float) -> void:
	spots[key] = at + Vector3(0, 0.02, 0)
	_box(at + Vector3(0, h * 0.5, -2.2 - depth * 0.5), Vector3(4, h, depth), "concrete")

func _ramp(foot: Vector3, deg: float, length: float, width: float) -> void:
	var a := deg_to_rad(deg)
	var c := foot + Vector3(0, sin(a) * length * 0.5 - cos(a) * 0.1, -cos(a) * length * 0.5)
	_box(c, Vector3(width, 0.2, length), "concrete", Vector3(a, 0, 0))

func _box(center: Vector3, size: Vector3, surface: String, rot := Vector3.ZERO) -> void:
	var b := StaticBody3D.new()
	b.collision_layer = 1
	b.collision_mask = 0
	b.position = center
	b.rotation = rot
	b.set_meta("surface", surface)
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	b.add_child(cs)
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = SURFACE_COLORS.get(surface, Color.GRAY)
	mat.roughness = 0.25 if surface == "wet_metal" else 0.85
	mesh.material = mat
	mi.mesh = mesh
	b.add_child(mi)
	add_child(b)
