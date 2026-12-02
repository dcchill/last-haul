extends RefCounted
## Weapon models: every weapon loads its cmodel asset (real-firearm model) with the parts and
## markers the viewmodel animation needs, in the right orientation. The guns are bare cmodel remakes
## of CC0 models: no scopes, red dots or other attachments.

var t

## model -> expected length in metres
const MODELS := {"rifle": 1.1, "smg": 0.69, "shotgun": 1.0, "pistol": 0.19, "m1911": 0.21, "m4": 0.84,
		"ak47": 0.88, "rem700": 1.1, "coachgun": 0.72}
## Loaded one round at a time: "Mag" is a hidden procedural round, not a cut magazine.
const SINGLE_ROUND := ["shotgun", "rem700", "coachgun"]

func test_weapon_assets_load() -> void:
	for m in MODELS:
		var w := WeaponModels.build(m)
		t.check(String(w.get_meta("real", "")) != "", "%s uses its cmodel asset" % m)
		t.check(String(w.get_meta("sight_kind", "")) in ["iron", "bead"], "%s is bare: no optic" % m)
		for part in ["Body", "Mag", "Action"]:
			t.check(w.get_node_or_null(part) is Node3D, "%s has %s" % [m, part])
		var body_meshes := w.get_node("Body").find_children("*", "MeshInstance3D", true, false)
		t.check(not body_meshes.is_empty(), "%s body has a mesh" % m)
		for mk in ["Muzzle", "Sight", "GripR", "GripL"]:
			t.check(w.get_node_or_null(mk) is Marker3D, "%s has marker %s" % [m, mk])
		var muzzle := (w.get_node("Muzzle") as Marker3D).position
		var sight := (w.get_node("Sight") as Marker3D).position
		var grip := (w.get_node("GripR") as Marker3D).position
		t.check(muzzle.z < -0.05, "%s muzzle points along -Z (%.2f)" % [m, muzzle.z])
		t.check(sight.z > muzzle.z and grip.y < sight.y, "%s sight behind the muzzle, grip below the sight" % m)
		var aabb := _aabb(w)
		t.check(absf(aabb.size.z - MODELS[m]) < MODELS[m] * 0.35, "%s is real-world size (%.2f m long)" % [m, aabb.size.z])
		if m not in SINGLE_ROUND:
			var mag := w.get_node("Mag") as Node3D
			t.check(not mag.find_children("*", "MeshInstance3D", true, false).is_empty(), "%s magazine is a separate mesh" % m)
		w.free()
	var proc := WeaponModels.build("smg", true)
	t.eq(String(proc.get_meta("real", "")), "", "procedural fallback still builds")
	proc.free()

## The AK-47 is built by tools/weapons/ak47/build_ak47.py from separate, animatable components.
func test_ak47_parts() -> void:
	var w := WeaponModels.build("ak47")
	t.check(w.get_node_or_null("Trigger") is Node3D, "ak47 has a separate trigger")
	var tris := 0
	var mats := {}
	for mi in w.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = mi.mesh
		for s in mesh.get_surface_count():
			tris += mesh.surface_get_arrays(s)[Mesh.ARRAY_INDEX].size() / 3
			mats[mesh.surface_get_material(s).resource_name] = true
	t.check(tris >= 1500 and tris <= 3000, "ak47 tri budget (%d)" % tris)
	t.eq(mats.size(), 3, "ak47 uses Wood, Metal and MetalWorn")
	var muzzle: Vector3 = w.get_node("Muzzle").position
	var sight: Vector3 = w.get_node("Sight").position
	var box := _aabb(w)
	t.check(absf(muzzle.z - box.position.z) < 0.002, "ak47 muzzle marker is at the muzzle tip")
	t.check(absf(sight.x) < 0.0005 and absf(muzzle.x) < 0.0005, "ak47 sights and bore are centred")
	var knob: AABB = w.get_node("Action").get_child(0).mesh.get_aabb()
	t.check(knob.end.x > 0.03 and knob.position.x > 0.0, "ak47 charging handle is on the right")
	var mag: AABB = w.get_node("Mag").get_child(0).mesh.get_aabb()
	t.check(mag.end.y < 0.02 and mag.position.y < -0.15, "ak47 magazine hangs from its seat")
	w.free()

func test_ak47_standalone_viewmodel() -> void:
	var cam := Camera3D.new()
	var vm: Node3D = load("res://scripts/player/ak47_viewmodel.gd").new()
	vm.read_input = false
	cam.add_child(vm)
	t.add_child(cam)
	t.check(vm.magazine != null and vm.charging_handle != null and vm.trigger != null, "viewmodel finds its moving parts")
	t.check(vm.fire() and not vm.fire(), "viewmodel fires at its rate of fire")
	vm._kick = 0.0
	vm._aim_t = 1.0
	vm._place()
	var p: Vector3 = cam.global_transform.affine_inverse() * vm.ads_point.global_position
	t.check(Vector2(p.x, p.y).length() < 0.0005, "aiming puts ADS_Point on the camera axis (%s)" % p)
	vm.reload()
	t.check(not vm.fire(), "no firing during a reload")
	cam.free()

## The UMP-45 is built by tools/weapons/ump45/build_ump45.py from separate, animatable components.
func test_ump45_parts() -> void:
	var w := WeaponModels.build("smg")
	t.check(w.get_node_or_null("Trigger") is Node3D, "ump45 has a separate trigger")
	var tris := 0
	var mats := {}
	for mi in w.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = mi.mesh
		for s in mesh.get_surface_count():
			tris += mesh.surface_get_arrays(s)[Mesh.ARRAY_INDEX].size() / 3
			mats[mesh.surface_get_material(s).resource_name] = true
	t.check(tris >= 1500 and tris <= 3000, "ump45 tri budget (%d)" % tris)
	t.eq(mats.size(), 3, "ump45 uses Polymer, Metal and MetalWorn")
	var muzzle: Vector3 = w.get_node("Muzzle").position
	var sight: Vector3 = w.get_node("Sight").position
	var box := _aabb(w)
	t.check(absf(muzzle.z - box.position.z) < 0.002, "ump45 muzzle marker is at the muzzle tip")
	t.check(absf(sight.x) < 0.0005 and absf(muzzle.x) < 0.0005, "ump45 sights and bore are centred")
	var knob: AABB = w.get_node("Action").get_child(0).mesh.get_aabb()
	t.check(knob.position.x < -0.03 and knob.end.x < 0.0, "ump45 charging handle is on the left")
	var mag: AABB = w.get_node("Mag").get_child(0).mesh.get_aabb()
	t.check(mag.end.y < 0.02 and mag.position.y < -0.13, "ump45 magazine hangs from its seat")
	t.check(mag.size.z < 0.055, "ump45 magazine is straight")
	w.free()

func test_ump45_standalone_viewmodel() -> void:
	var cam := Camera3D.new()
	var vm: Node3D = load("res://scripts/player/ump45_viewmodel.gd").new()
	vm.read_input = false
	cam.add_child(vm)
	t.add_child(cam)
	t.check(vm.magazine != null and vm.charging_handle != null and vm.trigger != null, "viewmodel finds its moving parts")
	t.check(vm.fire() and not vm.fire(), "viewmodel fires at its rate of fire")
	vm._kick = 0.0
	vm._aim_t = 1.0
	vm._place()
	var p: Vector3 = cam.global_transform.affine_inverse() * vm.ads_point.global_position
	t.check(Vector2(p.x, p.y).length() < 0.0005, "aiming puts ADS_Point on the camera axis (%s)" % p)
	t.check(vm.muzzle_point.position.z < vm.ads_point.position.z, "barrel points down -Z")
	vm.reload()
	t.check(not vm.fire(), "no firing during a reload")
	cam.free()

func _aabb(root: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var xf := Transform3D.IDENTITY
		var n: Node = mi
		while n != null and n != root:
			xf = (n as Node3D).transform * xf
			n = n.get_parent()
		var b: AABB = xf * (mi as MeshInstance3D).mesh.get_aabb()
		if mi.get_parent().name == "Mag" and not (mi.get_parent() as Node3D).visible:
			continue
		out = b if first else out.merge(b)
		first = false
	return out

const ROSTER := ["pistol_p9", "rifle_ak47", "rifle_galil", "rifle_m16_service", "rifle_m4_carbine", "rifle_rem700", "shotgun_farmhand", "smg_hornet"]
## Built from swappable parts, so they have no fixed stats to record.
const MODULAR := ["rifle_galil", "rifle_m16_service", "rifle_m4_carbine"]

func test_roster() -> void:
	var ids: Array = ItemDB.items.keys().filter(func(id): return ItemDB.items[id].has("weapon"))
	ids.sort()
	t.eq(ids, ROSTER, "the weapons of the game")
	for id in ItemDB.items:
		if ItemDB.items[id].has("ammo"):
			var cal: String = ItemDB.items[id].ammo.caliber
			t.check(ids.any(func(w): return ItemDB.weapon(w).caliber == cal), "something fires %s" % id)
	for table in ItemDB.loot_tables:
		for e in ItemDB.loot_tables[table].entries:
			t.check(ItemDB.has(e[0]), "%s: %s exists" % [table, e[0]])
	var vendors: Dictionary = load("res://scripts/ui/hub.gd").VENDORS
	for v in vendors:
		for id in vendors[v]:
			t.check(ItemDB.has(id), "%s sells a real item (%s)" % [v, id])

## Stats as they were before attachments existed. A bare gun must keep them exactly.
func test_bare_weapons_match_the_recorded_stats() -> void:
	var rec: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/bare_weapons.json"))
	t.eq(rec.size(), ROSTER.size() - MODULAR.size(), "every weapon is recorded")
	for id in rec:
		t.eq(float(ItemDB.get_def(id).weight), float(rec[id].weight), "%s weight" % id)
		t.check(ItemDB.weapon(id) == rec[id].weapon, "%s weapon block" % id)
