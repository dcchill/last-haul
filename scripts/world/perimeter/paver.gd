class_name Paver
extends RefCounted
## Flat ground work (lots, aprons, paths, markings) merged into one mesh and one
## static body. Paving tops sit at 0.02 m so the player walks on and off freely.

const TOP := 0.02

var mk := MeshKit.new()
var body: StaticBody3D
var root: Node3D

func _init(parent: Node3D, name: String, surface := "concrete") -> void:
	root = Node3D.new()
	root.name = name
	parent.add_child(root)
	body = StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.set_meta("surface", surface)
	body.set_meta("pen_resist", 9999.0)
	root.add_child(body)

## Paved rect (x, z) from y -0.02 to `top`.
func slab(mat: String, r: Rect2, top := TOP, collide := true) -> void:
	var c := Vector3(r.get_center().x, (top - 0.02) * 0.5, r.get_center().y)
	var s := Vector3(r.size.x, top + 0.02, r.size.y)
	mk.box(mat, c, s)
	if collide:
		col(c, s)

## Painted marking on top of paving (no collision).
func paint(mat: String, r: Rect2, top := TOP) -> void:
	mk.box(mat, Vector3(r.get_center().x, top + 0.0015, r.get_center().y), Vector3(r.size.x, 0.003, r.size.y))

func box(mat: String, c: Vector3, s: Vector3, collide := true, rot := Vector3.ZERO) -> void:
	mk.box(mat, c, s, 0.0, rot)
	if collide:
		col(c, s, rot)

func col(c: Vector3, s: Vector3, rot := Vector3.ZERO) -> void:
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = s
	cs.shape = bs
	cs.position = c
	cs.rotation_degrees = rot
	body.add_child(cs)

## Parking bay lines along a row: bays `w` wide, `d` deep, from x0 for n bays,
## opening toward +z (dir 1) or -z (dir -1) from the row line z.
func bays_x(x0: float, z: float, n: int, dir := 1.0, w := 2.7, d := 5.0, top := TOP) -> void:
	for i in n + 1:
		var x := x0 + i * w
		paint("road_line", Rect2(x - 0.06, z if dir > 0 else z - d, 0.12, d), top)

func bays_z(x: float, z0: float, n: int, dir := 1.0, w := 2.7, d := 5.0, top := TOP) -> void:
	for i in n + 1:
		var zz := z0 + i * w
		paint("road_line", Rect2(x if dir > 0 else x - d, zz - 0.06, d, 0.12), top)

func finish() -> MeshInstance3D:
	var mi := mk.build_instance(false)
	mi.name = "Paving"
	root.add_child(mi)
	return mi
