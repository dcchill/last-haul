class_name WeaponModels
extends RefCounted
## Detailed low-poly weapon models. Built in a side-view frame (x = forward,
## y = up, z = width), then rotated so the muzzle points along -Z.
## Child nodes: Body, Mag (removable), Action (pump/slide/charging handle),
## and markers Muzzle, Sight, GripR, GripL.

static func build(model: String) -> Node3D:
	var root := Node3D.new()
	root.name = "Weapon_" + model
	match model:
		"rifle": _rifle(root)
		"smg": _smg(root)
		"shotgun": _shotgun(root)
		"pistol": _pistol(root)
		_: _smg(root)
	return root

static func _side(mk: MeshKit) -> void:
	# x forward -> -Z
	mk.push_at(Vector3.ZERO, Vector3(0, 90, 0))

static func _part(root: Node3D, part_name: String, mk: MeshKit, pos := Vector3.ZERO) -> Node3D:
	var holder := Node3D.new()
	holder.name = part_name
	holder.position = pos
	var mi := mk.build_instance()
	mi.name = "Mesh"
	holder.add_child(mi)
	root.add_child(holder)
	return holder

static func _marker(root: Node3D, marker_name: String, side_pos: Vector3) -> void:
	var m := Marker3D.new()
	m.name = marker_name
	# side frame (x fwd, y up, z width) -> weapon frame (x width, y up, -z fwd)
	m.position = Vector3(side_pos.z, side_pos.y, -side_pos.x)
	root.add_child(m)

static func _pts(arr: Array) -> PackedVector2Array:
	var p := PackedVector2Array()
	for v in arr:
		p.append(Vector2(v[0], v[1]))
	return p

static func _rifle(root: Node3D) -> void:
	var mk := MeshKit.new()
	_side(mk)
	# Stock: thumbhole-free sporter profile with a cheek riser
	mk.extrude("polymer_tan", _pts([[-0.44, -0.075], [-0.44, 0.055], [-0.30, 0.06], [-0.22, 0.05], [-0.12, 0.035], [-0.09, 0.0], [-0.10, -0.03], [-0.20, -0.035], [-0.33, -0.06]]), 0.042)
	mk.push_at(Vector3(-0.30, 0.066, 0))
	mk.box("polymer", Vector3.ZERO, Vector3(0.14, 0.02, 0.034), 0.006)
	mk.pop()
	mk.box("rubber", Vector3(-0.452, -0.01, 0), Vector3(0.024, 0.135, 0.046), 0.006)
	# Receiver
	mk.box("steel_dark", Vector3(0.08, 0.012, 0), Vector3(0.36, 0.06, 0.05), 0.008)
	mk.box("steel", Vector3(0.05, 0.03, 0.026), Vector3(0.09, 0.022, 0.004), 0.0)  # ejection port
	mk.box("steel_dark", Vector3(0.12, 0.047, 0), Vector3(0.26, 0.012, 0.03), 0.003) # rail
	for i in 7:
		mk.box("steel_dark", Vector3(0.0 + i * 0.035, 0.056, 0), Vector3(0.012, 0.006, 0.032))
	# Grip
	mk.extrude("polymer", _pts([[-0.06, -0.015], [-0.005, -0.015], [-0.03, -0.125], [-0.075, -0.12], [-0.068, -0.06]]), 0.034)
	mk.extrude("steel_dark", _pts([[-0.005, -0.03], [0.07, -0.03], [0.07, -0.038], [0.035, -0.06], [-0.005, -0.06], [-0.012, -0.05]]), 0.012)
	mk.box("steel", Vector3(0.02, -0.042, 0), Vector3(0.006, 0.026, 0.006))
	# Handguard with vent slots
	mk.box("polymer_tan", Vector3(0.41, 0.006, 0), Vector3(0.30, 0.062, 0.056), 0.012)
	for i in 5:
		mk.box("polymer", Vector3(0.32 + i * 0.045, 0.012, 0.0285), Vector3(0.025, 0.014, 0.002))
		mk.box("polymer", Vector3(0.32 + i * 0.045, 0.012, -0.0285), Vector3(0.025, 0.014, 0.002))
	mk.box("steel_dark", Vector3(0.56, 0.006, 0), Vector3(0.02, 0.05, 0.048), 0.004)
	# Barrel + brake
	mk.tube("steel_dark", Vector3(0.56, 0.012, 0), Vector3(0.80, 0.012, 0), 0.011, 0.01, 8)
	mk.tube("steel_dark", Vector3(0.80, 0.012, 0), Vector3(0.86, 0.012, 0), 0.017, 0.017, 8)
	for i in 3:
		mk.box("polymer", Vector3(0.815 + i * 0.016, 0.012, 0), Vector3(0.006, 0.012, 0.036))
	# Scope: tube, bells, rings, turrets, lens
	var sy := 0.098
	mk.tube("steel_dark", Vector3(-0.02, sy, 0), Vector3(0.22, sy, 0), 0.016, 0.016, 10)
	mk.tube("steel_dark", Vector3(0.22, sy, 0), Vector3(0.29, sy, 0), 0.017, 0.026, 10)
	mk.tube("steel_dark", Vector3(-0.07, sy, 0), Vector3(-0.02, sy, 0), 0.021, 0.017, 10)
	mk.tube("glass", Vector3(0.289, sy, 0), Vector3(0.291, sy, 0), 0.023, 0.023, 10)
	for rx in [0.03, 0.16]:
		mk.box("steel_dark", Vector3(rx, 0.074, 0), Vector3(0.026, 0.03, 0.03), 0.004)
		mk.tube("steel_dark", Vector3(rx - 0.012, sy, 0), Vector3(rx + 0.012, sy, 0), 0.019, 0.019, 10)
	mk.tube("steel", Vector3(0.09, sy + 0.012, 0), Vector3(0.09, sy + 0.03, 0), 0.01, 0.01, 8)
	mk.tube("steel", Vector3(0.09, sy, 0.012), Vector3(0.09, sy, 0.03), 0.01, 0.01, 8)
	_part(root, "Body", mk)
	# Detachable box magazine
	var mag := MeshKit.new()
	_side(mag)
	mag.push_at(Vector3(0.0, 0.0, 0), Vector3(0, 0, -6))
	mag.box("steel_dark", Vector3(0, -0.055, 0), Vector3(0.075, 0.11, 0.036), 0.006)
	mag.box("polymer", Vector3(0, -0.114, 0), Vector3(0.082, 0.012, 0.04), 0.003)
	mag.box("brass", Vector3(0.0, 0.002, 0), Vector3(0.05, 0.008, 0.012))
	mag.pop()
	_part(root, "Mag", mag, Vector3(0, -0.02, -0.08))
	var act := MeshKit.new()
	_side(act)
	act.box("steel", Vector3(0, 0, 0.0), Vector3(0.02, 0.01, 0.02))
	act.tube("steel", Vector3(0, 0, 0.01), Vector3(0, 0, 0.04), 0.006, 0.008, 6)
	_part(root, "Action", act, Vector3(0.028, 0.028, -0.02))
	_marker(root, "Muzzle", Vector3(0.87, 0.012, 0))
	_marker(root, "Sight", Vector3(-0.12, sy, 0))
	_marker(root, "GripR", Vector3(-0.04, -0.07, 0))
	_marker(root, "GripL", Vector3(0.40, -0.03, 0))
	root.set_meta("sight_kind", "scope")

static func _smg(root: Node3D) -> void:
	var mk := MeshKit.new()
	_side(mk)
	# Boxy polymer receiver with an upper steel rail
	mk.extrude("polymer", _pts([[-0.06, -0.03], [-0.06, 0.04], [0.20, 0.04], [0.24, 0.02], [0.24, -0.03], [0.12, -0.045], [0.02, -0.045]]), 0.052)
	mk.box("steel_dark", Vector3(0.08, 0.05, 0), Vector3(0.26, 0.018, 0.034), 0.004)
	for i in 8:
		mk.box("steel_dark", Vector3(-0.03 + i * 0.03, 0.061, 0), Vector3(0.01, 0.006, 0.036))
	mk.box("steel", Vector3(0.0, 0.02, 0.0275), Vector3(0.07, 0.016, 0.003))
	# Shroud + barrel
	mk.tube("steel_dark", Vector3(0.24, 0.008, 0), Vector3(0.33, 0.008, 0), 0.02, 0.02, 10)
	for i in 3:
		mk.box("polymer", Vector3(0.26 + i * 0.025, 0.008, 0.0), Vector3(0.012, 0.03, 0.042))
	mk.tube("steel_dark", Vector3(0.33, 0.008, 0), Vector3(0.36, 0.008, 0), 0.012, 0.012, 8)
	# Grip, trigger guard, vertical foregrip
	mk.extrude("polymer", _pts([[-0.035, -0.03], [0.015, -0.03], [-0.005, -0.13], [-0.05, -0.125]]), 0.036)
	mk.extrude("polymer", _pts([[0.015, -0.035], [0.09, -0.04], [0.085, -0.06], [0.015, -0.065]]), 0.012)
	mk.box("steel", Vector3(0.035, -0.045, 0), Vector3(0.006, 0.022, 0.006))
	mk.extrude("polymer", _pts([[0.17, -0.04], [0.21, -0.04], [0.205, -0.13], [0.175, -0.13]]), 0.032)
	# Folding wire stock
	mk.tube("steel_dark", Vector3(-0.06, 0.02, 0.018), Vector3(-0.30, 0.0, 0.018), 0.006, 0.006, 6)
	mk.tube("steel_dark", Vector3(-0.06, 0.02, -0.018), Vector3(-0.30, 0.0, -0.018), 0.006, 0.006, 6)
	mk.tube("steel_dark", Vector3(-0.06, -0.02, 0), Vector3(-0.30, -0.04, 0), 0.006, 0.006, 6)
	mk.box("rubber", Vector3(-0.305, -0.02, 0), Vector3(0.018, 0.1, 0.05), 0.006)
	# Red-dot sight
	mk.box("steel_dark", Vector3(0.05, 0.072, 0), Vector3(0.06, 0.012, 0.03), 0.003)
	mk.extrude("steel_dark", _pts([[0.02, 0.078], [0.08, 0.078], [0.075, 0.115], [0.025, 0.115]]), 0.034)
	mk.box("glass", Vector3(0.05, 0.1, 0), Vector3(0.004, 0.028, 0.026))
	_part(root, "Body", mk)
	var mag := MeshKit.new()
	_side(mag)
	mag.box("steel_dark", Vector3(0, -0.075, 0), Vector3(0.04, 0.15, 0.028), 0.005)
	mag.box("polymer", Vector3(0, -0.153, 0), Vector3(0.046, 0.01, 0.032), 0.003)
	_part(root, "Mag", mag, Vector3(0, -0.04, -0.1))
	var act := MeshKit.new()
	_side(act)
	act.box("steel", Vector3.ZERO, Vector3(0.024, 0.012, 0.02))
	_part(root, "Action", act, Vector3(-0.03, 0.03, -0.18))
	_marker(root, "Muzzle", Vector3(0.37, 0.008, 0))
	_marker(root, "Sight", Vector3(-0.05, 0.1, 0))
	_marker(root, "GripR", Vector3(-0.02, -0.08, 0))
	_marker(root, "GripL", Vector3(0.19, -0.09, 0))
	root.set_meta("sight_kind", "dot")

static func _shotgun(root: Node3D) -> void:
	var mk := MeshKit.new()
	_side(mk)
	# Walnut stock with pistol-grip wrist
	mk.extrude("wood", _pts([[-0.50, -0.09], [-0.50, 0.04], [-0.40, 0.035], [-0.16, 0.02], [-0.06, 0.02], [-0.05, -0.02], [-0.09, -0.05], [-0.13, -0.075], [-0.20, -0.06], [-0.36, -0.075]]), 0.044)
	mk.box("rubber", Vector3(-0.51, -0.025, 0), Vector3(0.022, 0.13, 0.046), 0.006)
	# Receiver
	mk.extrude("steel_dark", _pts([[-0.06, -0.035], [-0.06, 0.03], [0.14, 0.03], [0.16, 0.018], [0.16, -0.035]]), 0.046)
	mk.box("steel", Vector3(0.06, 0.004, 0.0235), Vector3(0.08, 0.026, 0.002))
	mk.extrude("steel_dark", _pts([[-0.02, -0.035], [0.05, -0.035], [0.04, -0.06], [-0.02, -0.06], [-0.03, -0.05]]), 0.012)
	mk.box("steel", Vector3(0.01, -0.045, 0), Vector3(0.006, 0.022, 0.006))
	# Barrel and magazine tube
	mk.tube("steel_dark", Vector3(0.16, 0.012, 0), Vector3(0.82, 0.012, 0), 0.014, 0.013, 10)
	mk.tube("steel_dark", Vector3(0.16, -0.022, 0), Vector3(0.70, -0.022, 0), 0.013, 0.013, 10)
	mk.box("steel_dark", Vector3(0.69, -0.005, 0), Vector3(0.03, 0.045, 0.024), 0.004)
	mk.tube("brass", Vector3(0.815, 0.028, 0), Vector3(0.815, 0.034, 0), 0.003, 0.003, 6)
	mk.box("steel_dark", Vector3(0.0, 0.034, 0), Vector3(0.05, 0.008, 0.012))
	_part(root, "Body", mk)
	var pump := MeshKit.new()
	_side(pump)
	pump.extrude("wood_dark", _pts([[-0.09, -0.045], [0.09, -0.045], [0.095, -0.03], [0.09, 0.0], [-0.09, 0.0], [-0.095, -0.03]]), 0.05)
	for i in 6:
		pump.box("wood", Vector3(-0.065 + i * 0.026, -0.022, 0.0255), Vector3(0.012, 0.03, 0.002))
		pump.box("wood", Vector3(-0.065 + i * 0.026, -0.022, -0.0255), Vector3(0.012, 0.03, 0.002))
	_part(root, "Action", pump, Vector3(0, 0, -0.38))
	var mag := MeshKit.new()
	_side(mag)
	mag.tube("medical_red", Vector3(0, 0, 0), Vector3(0.06, 0, 0), 0.0105, 0.0105, 8)
	mag.tube("brass", Vector3(-0.012, 0, 0), Vector3(0.0, 0, 0), 0.0115, 0.0115, 8)
	var shell := _part(root, "Mag", mag, Vector3(0, -0.05, -0.05))
	shell.visible = false
	_marker(root, "Muzzle", Vector3(0.83, 0.012, 0))
	_marker(root, "Sight", Vector3(-0.14, 0.05, 0))
	_marker(root, "GripR", Vector3(-0.09, -0.07, 0))
	_marker(root, "GripL", Vector3(0.38, -0.04, 0))
	root.set_meta("sight_kind", "bead")

static func _pistol(root: Node3D) -> void:
	var mk := MeshKit.new()
	_side(mk)
	mk.extrude("polymer", _pts([[-0.035, -0.012], [0.12, -0.012], [0.12, -0.03], [0.04, -0.035], [0.03, -0.04], [-0.01, -0.04], [-0.02, -0.03]]), 0.03)
	mk.extrude("polymer", _pts([[-0.04, -0.012], [0.005, -0.015], [-0.012, -0.12], [-0.055, -0.115], [-0.05, -0.04]]), 0.032)
	mk.box("rubber", Vector3(-0.03, -0.07, 0), Vector3(0.03, 0.06, 0.033), 0.002)
	mk.box("steel", Vector3(0.012, -0.028, 0), Vector3(0.005, 0.016, 0.005))
	_part(root, "Body", mk)
	var slide := MeshKit.new()
	_side(slide)
	slide.box("steel_dark", Vector3(0.04, 0.012, 0), Vector3(0.18, 0.03, 0.028), 0.004)
	for i in 5:
		slide.box("polymer", Vector3(-0.035 + i * 0.008, 0.012, 0.0142), Vector3(0.003, 0.022, 0.002))
	slide.box("steel", Vector3(0.12, 0.03, 0), Vector3(0.008, 0.008, 0.006))
	slide.box("steel", Vector3(-0.04, 0.03, 0), Vector3(0.008, 0.008, 0.016))
	slide.tube("steel_dark", Vector3(0.13, 0.012, 0), Vector3(0.135, 0.012, 0), 0.006, 0.006, 8)
	_part(root, "Action", slide)
	var mag := MeshKit.new()
	_side(mag)
	mag.push_at(Vector3.ZERO, Vector3(0, 0, 12))
	mag.box("steel_dark", Vector3(0, -0.05, 0), Vector3(0.03, 0.1, 0.022), 0.003)
	mag.pop()
	_part(root, "Mag", mag, Vector3(0, -0.02, 0.03))
	_marker(root, "Muzzle", Vector3(0.14, 0.012, 0))
	_marker(root, "Sight", Vector3(-0.15, 0.034, 0))
	_marker(root, "GripR", Vector3(-0.03, -0.07, 0))
	_marker(root, "GripL", Vector3(-0.03, -0.08, 0.02))
	root.set_meta("sight_kind", "iron")
