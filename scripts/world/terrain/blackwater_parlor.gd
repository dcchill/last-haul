@tool
extends MapFurniture
## The cabin, motel and staff rooms share the imported upholstery library.
## Keep each authored piece's anchor, gameplay kind and existing body.
const Parlor := preload("res://scripts/world/regional/parlor.gd")
const PROFILES := {
	"Living/armchair":[Parlor.ROCKER,""],
	"Living/sofa":[Parlor.QUILT,"dbd3bc"],
	"Living/coffee_table":[Parlor.PAINTED,"d4baa3"],
	"Bedroom/armchair":[Parlor.OVAL,"abc9bd"],
	"Lobby/sofa_red":[Parlor.SETTEE,"ca7767"],
	"Lobby/coffee_table":[Parlor.WALNUT,""],
	"Room2/armchair":[Parlor.CLUB,"b4d9cf"],
	"Room4/armchair":[Parlor.OVAL,"dbc8ab"],
	"Room5/armchair":[Parlor.CLUB,"d2bda0"],
	"Break/sofa":[Parlor.SETTEE,"a2b4a1"],
	"Office/armchair":[Parlor.ROCKER,""],
	"Manager/sofa":[Parlor.TUFTED,""],
	"Manager/armchair":[Parlor.SWIVEL,""],
	"Manager/coffee_table":[Parlor.INLAY,""],
	"DirectorDesk/armchair":[Parlor.SWIVEL,"c6d2d6"],
	"Sofa/sofa":[Parlor.TUFTED,"bfd3db"],
	"Sofa2/sofa":[Parlor.ROLL_ARM,"edcfab"]
}
static var _stock: WeakRef

func _preview() -> Node3D:
	var key := "%s/%s" % [get_parent().name,kind]
	if not PROFILES.has(key):
		push_error("No Blackwater furniture selected for "+key)
		return null
	var selection: Array = PROFILES[key]
	var library: Parlor = _stock.get_ref() if _stock else null
	if not library:
		library = Parlor.new()
		_stock = weakref(library)
	var group := Node3D.new()
	group.name = "Parlor_"+String(name)
	group.set_meta("_library",library)
	# Eden's two 2.4 m sofas retain their authored plank bodies. The
	# imported upholstery only needs a wider span between the arms.
	var fit := Transform3D.IDENTITY
	if kind=="sofa" and get_parent() is MapFitting:
		fit.basis.x *= 2.4 / Parlor.SIZE[selection[0]].x
	for part: Array in library.parts(selection[0],selection[1]):
		var mi := MeshInstance3D.new()
		mi.mesh = part[0]
		mi.transform = fit*part[1]
		group.add_child(mi)
	# The lobby has a clear table. The cabin keeps its loose-item area.
	if key=="Lobby/coffee_table":
		var pages := MeshInstance3D.new()
		pages.mesh = Parlor.Library.acquire("homestead").meshes["loose_pages"]
		pages.transform = Transform3D(Basis(Vector3.UP,-.12),Vector3(-.18,.426,0))
		group.add_child(pages)
	return group

func emit(zone: Zone) -> void:
	var host_building := building()
	var group := _preview()
	if group == null:
		return
	group.transform = host_xform(zone)
	host_building.furnish_body(kind,group.transform,solid)
	for mi: MeshInstance3D in group.get_children():
		mi.visibility_range_end = MapBuilding.INTERIOR_RANGE
		mi.visibility_range_end_margin = 10.
		mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	host_building.add_child(group,true)
