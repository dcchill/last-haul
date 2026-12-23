extends RefCounted
## The room staves follow the cut spans of the existing walls, including the
## two storeys of Eden. A single shell receives both its inside and outside.
const Kit := preload("res://scripts/world/terrain/cove_fittings.gd")
const Surface := preload("res://scripts/world/terrain/blackwater_finish.gd")
const Wall := preload("res://scripts/world/terrain/blackwater_walls.gd")
const Work := preload("res://scripts/world/terrain/blackwater_work.gd")
const SCHEDULE := "res://data/terrain/blackwater_joinery.json"

var finishes := Surface.new()
var libraries := {}
var key: String
var host: MapBuilding
var campus: bool
var outside: MeshKit
var inside: MeshKit
var groups: Dictionary

func fit(zone: ZoneOutdoor) -> void:
	var sites: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SCHEDULE))
	for b: MapBuilding in zone.find_children("*","MapBuilding",true,false):
		host = b
		key = b.scene_file_path.get_file().get_basename()
		if not sites.has(key):
			push_error("Missing Blackwater construction schedule for "+key)
			continue
		campus = key in ["headquarters","visitor_center","conservatory"]
		outside = MeshKit.new()
		inside = MeshKit.new()
		groups = {}
		for shell in host.get_children():
			if shell is MeshInstance3D and shell.mesh is ArrayMesh:
				finishes.skin(shell,key)
		for decal: Decal in host.find_children("*","Decal",true,false):
			# Discard large random black floor stamps. Keep incident traces,
			# marker paint and localized damp below open seams.
			if decal.texture_albedo and decal.texture_albedo.resource_path.ends_with("/grime_patch.png"):
				decal.visible = false
		var walls := Wall.new()
		for storey: Dictionary in sites[key]:
			walls.dress(self,storey)
		Work.new().dress(self,zone)
		_batch(inside,"Room finish",MapBuilding.INTERIOR_RANGE)
		_batch(outside,"Exterior work",0.)
		_repeat()
		sites.erase(key)
	if not sites.is_empty():
		push_error("Unfitted Blackwater sites "+str(sites.keys()))

func part(library: String, id: String, at: Transform3D, distance := 75.) -> void:
	if not libraries.has(library):
		libraries[library] = Kit.acquire(library)
	var mesh: Mesh = libraries[library].meshes[id]
	var group: Dictionary = groups.get_or_add(mesh,{"range":distance,"xforms":[]})
	group.xforms.append(at)
	group.range = maxf(group.range,distance)

func _mesh(m: MeshKit) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for id: String in m._surfaces:
		var s: Dictionary = m._surfaces[id]
		var data := []
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX] = s.v
		data[Mesh.ARRAY_NORMAL] = s.n
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		var i := mesh.get_surface_count()-1
		mesh.surface_set_name(i,id)
		mesh.surface_set_material(i,finishes.get_finish(id))
	return mesh

func _batch(m: MeshKit, title: String, distance: float) -> void:
	if m.is_empty():
		return
	var piece := MeshInstance3D.new()
	piece.mesh = _mesh(m)
	piece.name = title
	if distance>0:
		DistanceFade.settle(piece,distance,10.)
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(piece)

func _repeat() -> void:
	for mesh: Mesh in groups:
		var group: Dictionary = groups[mesh]
		var node: GeometryInstance3D
		if group.xforms.size()==1:
			var piece := MeshInstance3D.new()
			piece.mesh = mesh
			piece.transform = group.xforms[0]
			node = piece
		else:
			var batch := MultiMesh.new()
			batch.transform_format = MultiMesh.TRANSFORM_3D
			batch.mesh = mesh
			batch.instance_count = group.xforms.size()
			for i in batch.instance_count:
				batch.set_instance_transform(i,group.xforms[i])
			var pieces := MultiMeshInstance3D.new()
			pieces.multimesh = batch
			node = pieces
		node.name = "Coast_"+mesh.resource_name
		if group.range<=MapBuilding.INTERIOR_RANGE:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visibility_range_end = group.range
		node.visibility_range_end_margin = 8.
		node.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		host.add_child(node,true)

# MapDoor has now emitted its moving leaf. Keep that body, its hinge,
# key, swing, visibility and registration. Eden retains its own kit leaves.
func doors(zone: ZoneOutdoor) -> void:
	var leaves := {}
	for building: MapBuilding in zone.find_children("*","MapBuilding",true,false):
		var name := building.scene_file_path.get_file().get_basename()
		for door: Door in building.find_children("*","Door",true,false):
			if door.panel.has_node("KitLeaf"):
				continue
			var finish := "teal" if door.material=="metal" else "wood"
			if finish=="wood" and name in ["family_cabin","cook_shack","gulf_lodge"]:
				finish = "cypress"
			# The mudroom uses flush-faced interior leaves. The chair
			# beside the return leaves no room for projecting mouldings.
			var flush := name=="family_cabin" and door.position.x>4.5
			var variant := [finish,door.width,door.height,flush]
			if not leaves.has(variant):
				leaves[variant] = _leaf(door.width,door.height,finish,flush)
			for child in door.panel.get_children():
				if child is MeshInstance3D:
					# Remove the old per-slot material keys before swapping
					# the original flat leaf for its raised panel counterpart.
					for i in child.get_surface_override_material_count():
						child.set_surface_override_material(i,null)
					child.mesh = leaves[variant]

func _leaf(w: float,h: float,finish: String,flush: bool) -> ArrayMesh:
	var m := MeshKit.new()
	m.box(finish,Vector3(w*.5,h*.5,0),Vector3(w-.022,h-.022,.045),.006)
	var steel := finish=="teal"
	for s in [-1.,1.]:
		m.push_at(Vector3(w*.5,0,0),Vector3(0,90.-90.*s,0))
		var edge: float = (w*.5-.127)*s
		if steel:
			m.box("tin",Vector3(0,.15,.023),Vector3(w-.082,.212,.014),.002)
			m.box("iron",Vector3(0,.523,.026),Vector3(w*.422,.349,.019),.006)
			for j in 7:
				m.box("tin",Vector3(0,.392+.043*j,.038),Vector3(w*.4,.042,.012),0,Vector3(25,0,0))
			m.box("cream",Vector3(0,h-.283,.03),Vector3(.359,.167,.018),.004)
			for x in [-.151,.151]:
				m.cyl("iron",Vector3(x,h-.283,.041),.007,.011,8,Vector3.BACK)
		elif flush:
			m.box("tin",Vector3(0,.145,.023),Vector3(w-.091,.195,.008),.002)
		else:
			var inset := (w-.411)*.5
			for x in [-1.,1.]:
				for y in [.538,h-.527]:
					m.box("iron",Vector3(x*(inset*.5+.065),y,.026),Vector3(inset,.717,.013),.005)
					m.box(finish,Vector3(x*(inset*.5+.065),y,.041),Vector3(inset-.036,.675,.027),.011)
					m.box(finish,Vector3(x*(inset*.5+.065),y,.054),Vector3(inset-.103,.613,.018),.007)
			m.box("tin",Vector3(0,.097,.027),Vector3(w-.098,.109,.009),.003)
		for y in [.213,1.,h-.195]:
			m.cyl("iron",Vector3((.016-w*.5)*s,y,.032),.016,.132,12)
			m.box("tin",Vector3((.054-w*.5)*s,y,.025),Vector3(.078,.128,.01),.004)
		m.box("iron",Vector3(edge,1.,.028),Vector3(.106,.241,.022),.009)
		for y in [.901,1.102]:
			m.cyl("tin",Vector3(edge,y,.039),.008,.011,8,Vector3.BACK)
		m.cyl("tin",Vector3(edge,.953,.045),.024,.028,18,Vector3.BACK)
		m.box("iron",Vector3(edge,.953,.061),Vector3(.007,.024,.006))
		m.cyl("tin",Vector3(edge,1.049,.067),.027,.072,16,Vector3.BACK)
		m.cyl("tin",Vector3(edge-s*.056,1.049,.11),.017,.166,14,Vector3.RIGHT)
		m.cyl("iron",Vector3(edge-s*.085,1.049,.11),.019,.089,14,Vector3.RIGHT)
		m.pop()
	return _mesh(m)
