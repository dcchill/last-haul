extends RefCounted
## Greybox pieces for the vehicle test scene and the physics tests. Not a game map.

## A solid box with a `surface` meta, optionally pitched or rolled.
static func slab(parent: Node, size: Vector3, at: Vector3, surface: String, mat := "concrete", turn := Vector3.ZERO) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	sb.set_meta("surface", surface)
	sb.position = at
	sb.rotation = turn
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	sb.add_child(cs)
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = Mats.get_mat(mat)
	mi.mesh = mesh
	sb.add_child(mi)
	parent.add_child(sb)
	return sb

## A ramp whose low edge sits on the ground at `foot`, rising toward -Z.
static func ramp(parent: Node, foot: Vector3, degrees: float, length: float, width: float, surface := "concrete", mat := "concrete") -> StaticBody3D:
	var a := deg_to_rad(degrees)
	var thick := 0.4
	var at := foot + Vector3(0, sin(a) * length * 0.5 - cos(a) * thick * 0.5, -cos(a) * length * 0.5 - sin(a) * thick * 0.5)
	return slab(parent, Vector3(width, thick, length), at, surface, mat, Vector3(a, 0, 0))

static func stripe(parent: Node, size: Vector3, at: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = mat
	mi.mesh = mesh
	mi.position = at
	parent.add_child(mi)

## The whole playable course. Returns [name, spawn transform] pairs.
static func build(root: Node3D) -> Array:
	var spots := []
	var see := func(label: String, at: Vector3):
		var l := Label3D.new()
		l.text = label
		l.position = at
		l.font_size = 200
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		root.add_child(l)
	# Flat asphalt: acceleration, braking, steering circles.
	slab(root, Vector3(400, 1, 500), Vector3(0, -0.5, 0), "asphalt", "concrete")
	# Stripes every 10 m and lane lines, so speed can be judged. Drawn only.
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.82, 0.8, 0.72)
	for i in 49:
		stripe(root, Vector3(24, 0.002, 0.18), Vector3(0, 0.004, 240.0 - i * 10.0), paint)
	for x in [-12.0, 0.0, 12.0]:
		stripe(root, Vector3(0.18, 0.002, 480), Vector3(x, 0.008, 0), paint)
	spots.append(["Main straight", Transform3D(Basis.IDENTITY, Vector3(0, 0.05, 200))])
	for i in 9:
		slab(root, Vector3(0.4, 0.4, 0.4), Vector3(-6, 0.2, 180.0 - i * 40.0), "concrete", "paint_red")
		see.call("%d m" % (i * 40 + 20), Vector3(-8, 1.5, 180.0 - i * 40.0))

	# Surface strips, west. A 1 cm skin above the asphalt.
	var strips := [["gravel", "gravel"], ["dirt", "dirt"], ["grass", "grass"], ["mud", "wood_dark"], ["sand", "sand"], ["ice", "glass"]]
	for i in strips.size():
		var x := -40.0 - i * 12.0
		slab(root, Vector3(10, 0.02, 120), Vector3(x, 0.0, 20), strips[i][0], strips[i][1])
		see.call(strips[i][0], Vector3(x, 3, 84))
	spots.append(["Surfaces", Transform3D(Basis.IDENTITY, Vector3(-40, 0.1, 100))])

	# Slopes, east: three ramps up onto short decks.
	var angles := [10.0, 18.0, 26.0]
	for i in angles.size():
		var x := 30.0 + i * 12.0
		var a := deg_to_rad(angles[i])
		ramp(root, Vector3(x, 0, 80), angles[i], 18.0, 6.0)
		var top := sin(a) * 18.0
		slab(root, Vector3(6, 0.4, 10), Vector3(x, top - 0.2, 80.0 - cos(a) * 18.0 - 5.0), "concrete", "concrete")
		see.call("%d deg" % int(angles[i]), Vector3(x, 3, 83))
	spots.append(["Slopes", Transform3D(Basis.IDENTITY, Vector3(30, 0.05, 105))])

	# Rough ground: staggered bumps that load each wheel in turn.
	for i in 40:
		var side := -0.9 if i % 2 == 0 else 0.9
		slab(root, Vector3(2.2, 0.16, 0.5), Vector3(30 + side, 0.0, -20.0 - i * 1.7), "concrete", "concrete_panel")
	see.call("bumps", Vector3(30, 3, -14))
	for i in 14:
		var h := 0.05 + (i % 4) * 0.03
		slab(root, Vector3(8, h * 2.0, 0.6), Vector3(48, 0.0, -20.0 - i * 3.1), "dirt", "dirt", Vector3(0, 0.15 * (1 if i % 2 == 0 else -1), 0))
	see.call("ruts", Vector3(48, 3, -14))
	spots.append(["Rough ground", Transform3D(Basis.IDENTITY, Vector3(30, 0.05, 0))])

	# A one-sided ramp to roll off.
	ramp(root, Vector3(71.0, 0, -20), 24.0, 9.0, 1.4, "concrete", "paint_red")
	see.call("rollover", Vector3(70, 4, -14))
	spots.append(["Rollover ramp", Transform3D(Basis.IDENTITY, Vector3(70, 0.05, 20))])

	# Collisions: a wall, a post and light crates.
	slab(root, Vector3(14, 3, 1), Vector3(-15, 1.5, -80), "concrete", "brick")
	slab(root, Vector3(0.35, 4, 0.35), Vector3(8, 2, -60), "metal", "rust")
	for i in 3:
		for j in 3 - i:
			var crate := RigidBody3D.new()
			crate.mass = 35.0
			crate.collision_mask = 1
			var cs := CollisionShape3D.new()
			var shape := BoxShape3D.new()
			shape.size = Vector3.ONE * 0.8
			cs.shape = shape
			crate.add_child(cs)
			var mi := MeshInstance3D.new()
			var mesh := BoxMesh.new()
			mesh.size = shape.size
			mesh.material = Mats.get_mat("wood")
			mi.mesh = mesh
			crate.add_child(mi)
			crate.position = Vector3(-2.0 + j * 0.85 + i * 0.42, 0.4 + i * 0.81, -60)
			root.add_child(crate)
	see.call("collisions", Vector3(-4, 4, -40))
	spots.append(["Collisions", Transform3D(Basis.IDENTITY, Vector3(0, 0.05, -25))])
	return spots
