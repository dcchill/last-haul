extends RefCounted
## Weapon models: every weapon loads its cmodel asset (real-firearm model) with the parts and
## markers the viewmodel animation needs, in the right orientation. The guns are bare cmodel remakes
## of CC0 models: no scopes, red dots or other attachments.

var t

## model -> expected length in metres
const MODELS := {"rifle": 1.1, "smg": 0.5, "shotgun": 1.0, "pistol": 0.19, "m1911": 0.21, "m4": 0.84,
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
