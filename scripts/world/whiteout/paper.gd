extends RefCounted
## Printed faces use a single batched surface per atlas per building.
## The four landscape prints are unedited in-game photographs.
const STOCK := ["borealis_print.png","print_ridge.jpg","print_array.jpg","print_ice.jpg","print_cable.jpg"]
static var materials := {}
var surfaces := {}

func sheet(xf: Transform3D, center: Vector3, size: Vector2, cell: int, sub := 0) -> void:
	var cols := 1
	var rows := 1
	if cell>=14:
		cols = 8
		rows = 8
	elif cell>=12:
		cols = 2
		rows = 4
	var extent := Vector2(512.0/cols,512.0/rows)
	var origin := Vector2(cell%4,floori(cell/4.0))*512
	origin += Vector2(sub%cols,floori(float(sub)/cols))*extent
	_face(xf,center,size,0,Rect2((origin+Vector2.ONE*3)/2048,(extent-Vector2.ONE*6)/2048))

func photo(xf: Transform3D, center: Vector3, width: float, index: int) -> void:
	_face(xf,center,Vector2(width,width*.5625),1+posmod(index,4),Rect2(0,0,1,1))

func _face(xf: Transform3D, center: Vector3, size: Vector2, page: int, rect: Rect2) -> void:
	if not surfaces.has(page):
		surfaces[page] = [PackedVector3Array(),PackedVector3Array(),PackedVector2Array()]
	var data: Array = surfaces[page]
	for corner: Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ONE,Vector2.DOWN,Vector2.ZERO]:
		var v := (corner-Vector2(.5,.5))*size
		data[0].append(xf*(center+Vector3(v.x,-v.y,0)))
		data[1].append(xf.basis.z.normalized())
		data[2].append(rect.position+rect.size*corner)

func apply(mesh: ArrayMesh) -> void:
	for page in surfaces:
		if not materials.has(page):
			var mat := StandardMaterial3D.new()
			mat.albedo_texture = load("res://assets/terrain/whiteout/"+STOCK[page])
			mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			mat.roughness = .85 if page==0 else .48
			if page!=0:
				mat.albedo_color = Color(1.45,1.42,1.38)
			materials[page] = mat
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = surfaces[page][0]
		arrays[Mesh.ARRAY_NORMAL] = surfaces[page][1]
		arrays[Mesh.ARRAY_TEX_UV] = surfaces[page][2]
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		mesh.surface_set_material(mesh.get_surface_count()-1,materials[page])
