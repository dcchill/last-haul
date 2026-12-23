@tool
extends RefCounted
## Shared floor-centered seats and low tables. Each region owns its selection,
## collision, dressing and visibility range. Imported fronts face local +Z.
const Library := preload("res://scripts/world/terrain/cove_fittings.gd")
const PARLOR := "res://assets/terrain/bend/parlor/"
const CLUB := "modern_arm_chair_01"
const SWIVEL := "mid_century_lounge_chair"
const ROCKER := "Rockingchair_01"
const OVAL := "ArmChair_01"
const ROLL_ARM := "sofa_03"
const TUFTED := "sofa_02"
const SETTEE := "Sofa_01"
const QUILT := "vintage_day_bed"
const WALNUT := "reading"
const PAINTED := "CoffeeTable_01"
const INLAY := "modern_coffee_table_01"
# Finished sizes in the room frame. Seat pans land around 420–460 mm.
const SIZE := {
	CLUB:Vector3(.88,.93,.89), SWIVEL:Vector3(.84,1.045,.89),
	ROCKER:Vector3(.77,1.01,.88), OVAL:Vector3(.86,1.01,.83),
	ROLL_ARM:Vector3(1.99,.92,.89), TUFTED:Vector3(1.97,.79,.89),
	SETTEE:Vector3(1.96,.959,.84), QUILT:Vector3(1.98,1.045,.87),
	PAINTED:Vector3(1.10,.426,.60), INLAY:Vector3(1.10,.426,.60)
}

var _scans := Library.new()
var _home: Library
var _parts := {}

# Reuse one mesh per finish within the map. Callers may compose the returned
# transforms with a room frame, but must leave the cached materials untouched.
func parts(id: String, dye: String = "") -> Array:
	var key := id+"#"+dye
	if _parts.has(key):
		return _parts[key]
	if not dye.is_empty():
		var tinted := []
		for part: Array in parts(id):
			var mesh: Mesh = part[0].duplicate()
			for i in mesh.get_surface_count():
				var base := mesh.surface_get_material(i) as StandardMaterial3D
				if base:
					var material: StandardMaterial3D = base.duplicate()
					material.albedo_color *= Color(dye)
					mesh.surface_set_material(i,material)
			tinted.append([mesh,part[1]])
		_parts[key] = tinted
	elif id==WALNUT:
		if not _home:
			_home = Library.acquire("homestead")
		_parts[key] = [[_home.meshes[id],Transform3D.IDENTITY.scaled_local(Vector3(1,.426/.44,1))]]
	else:
		_parts[key] = _fit(id)
	return _parts[key]

func _fit(id: String) -> Array:
	var shared := id in [CLUB,ROLL_ARM]
	var scan: Array = _scans.furniture_parts(id) if shared else _scans.furniture_parts(id,PARLOR)
	# Rotate the inlaid top's long axis into the support frame. Center both
	# pieces of the tufted sofa together so the cushion retains its recess.
	var turn := Basis(Vector3.UP,PI*.5) if id==INLAY else Basis.IDENTITY
	var source: AABB = Transform3D(turn,Vector3.ZERO)*scan[0]
	var size: Vector3 = SIZE[id]
	var scale := Basis.from_scale(size/source.size)
	var fit := Transform3D(scale*turn,Vector3.UP*size.y*.5-scale*source.get_center())
	var result := []
	for part: Array in scan[1]:
		result.append([part[0],fit*part[1]])
	return result
