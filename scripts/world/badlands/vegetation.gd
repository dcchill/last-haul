extends Node3D
## Deterministic Mojave assemblage. One shared mesh per growth form, grouped by
## cell for culling. Only the woody mesquite trunks obstruct the player.
const BRUSH := preload("res://scripts/world/badlands/brush.gdshader")
const NAMES := ["Honey mesquite","Creosote","White bursage","Mojave yucca","Talus","Big galleta"]
const REACH := [860.0,290.0,146.0,252.0,115.0,78.0]
var _plants: Array[ArrayMesh] = []
var _groups: Array[Node3D] = []
var _quality := 2
var _crown: ArrayMesh
var _rng := RandomNumberGenerator.new()
var _surface: SurfaceTool
var _wood := Color("654531").srgb_to_linear()
const SOLID := Vector2(-1,-1)

func prepare() -> void:
	_quality = Graphics.level("vegetation",3)
	_rng.seed = 7011
	for k in NAMES.size():
		var group := Node3D.new()
		group.name = NAMES[k]
		add_child(group)
		_groups.append(group)
		_surface = SurfaceTool.new()
		_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		match k:
			0: _mesquite()
			1: _scrub(false)
			2: _scrub(true)
			3: _yucca()
			4: _talus()
			5: _galleta()
		_surface.generate_normals()
		_surface.index()
		var mesh := _surface.commit()
		if k == 4:
			var stone := StandardMaterial3D.new()
			stone.albedo_texture = load("res://assets/materials/badlands/rock_face_03_albedo.jpg")
			stone.normal_enabled = true
			stone.normal_texture = load("res://assets/materials/badlands/rock_face_03_normal.jpg")
			stone.roughness = .89
			stone.vertex_color_use_as_albedo = true
			mesh.surface_set_material(0,stone)
		else:
			var mat := ShaderMaterial.new()
			mat.shader = BRUSH
			if k < 3:
				mat.set_shader_parameter("sprig",_sprig(k))
			mesh.surface_set_material(0,mat)
		_plants.append(mesh)
	# The distant canopy shares the branch texture but has no twig geometry.
	_surface = SurfaceTool.new()
	_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_limb(Vector3.DOWN*.15,Vector3.UP*1.36,.21,.09,5)
	for j in 6:
		var d := _radial(j*2.4)
		var end := Vector3.UP*(2.1+.38*sin(4.1*j))+d*1.32
		_limb(Vector3.UP*.83,end,.113,.042,3)
		for i in 6:
			var dir := _radial(i*2.4+j)
			_fan(end-dir*.3,dir*1.82+Vector3.UP*_rand(-.84,1.06),dir.cross(Vector3.UP)*1.2,Color("879351").srgb_to_linear())
	_surface.generate_normals()
	_surface.index()
	_crown = _surface.commit()
	_crown.surface_set_material(0,_plants[0].surface_get_material(0))
	_update_reach()
	Game.settings_changed.connect(_update_reach)

func _range_end(k: int) -> float:
	var scale: float = [.56,.79,1.0,1.15][_quality]
	if k!=0:
		scale *= clampf(float(Graphics.setting("foliage_distance"))/100.0,.5,1.5)
	return REACH[k]*scale

func _update_reach() -> void:
	for k in _groups.size():
		var mat := _plants[k].surface_get_material(0) as ShaderMaterial
		if mat:
			mat.set_shader_parameter("reach",_range_end(k))
		for cell: MultiMeshInstance3D in _groups[k].get_children():
			cell.visibility_range_end = _range_end(k)+_cell_radius(k)

func _cell_radius(k: int) -> float:
	# Godot culls by the centre of the whole MultiMesh, the shader by plant.
	return 285.0 if k==0 else 94.0 if k>=4 else 140.0

func populate(k: int, transforms: PackedFloat32Array) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _plants[k]
	if k!=0 and _quality<2:
		# Thin the CPU buffer before upload. Reading transforms back from
		# the renderer one at a time stalls loading on integrated GPUs.
		var stride := 3 if _quality==0 else 2
		var subset := PackedFloat32Array()
		for start in range(0,transforms.size(),12*stride):
			subset.append_array(transforms.slice(start,start+12))
		transforms = subset
	mm.instance_count = transforms.size()/12
	mm.buffer = transforms
	var view := MultiMeshInstance3D.new()
	view.multimesh = mm
	view.visibility_range_end = _range_end(k)+_cell_radius(k)
	if k==5 or (k!=0 and _quality==0):
		view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_groups[k].add_child(view)
	if k != 0:
		return view
	var lod := MultiMeshInstance3D.new()
	var distant := MultiMesh.new()
	distant.transform_format = MultiMesh.TRANSFORM_3D
	distant.mesh = _crown
	distant.instance_count = mm.instance_count
	distant.buffer = transforms
	lod.multimesh = distant
	lod.visibility_range_begin = 350.0 if _quality>=2 else 285.0
	lod.visibility_range_begin_margin = 20
	lod.visibility_range_end = view.visibility_range_end
	lod.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_groups[0].add_child(lod)
	view.visibility_parent = view.get_path_to(lod)
	var trunks := StaticBody3D.new()
	trunks.set_meta("surface","wood")
	view.add_child(trunks)
	for i in mm.instance_count:
		var pose := mm.get_instance_transform(i)
		var shape := CylinderShape3D.new()
		shape.radius = .16*pose.basis.x.length()
		shape.height = 1.95*pose.basis.y.length()
		var trunk := CollisionShape3D.new()
		trunk.shape = shape
		trunk.position = pose.origin+Vector3.UP*(shape.height*.5-.14)
		trunks.add_child(trunk)
	return view

func _rand(lo: float,hi: float) -> float:
	return _rng.randf_range(lo,hi)

func _radial(angle: float) -> Vector3:
	return Vector3(cos(angle),0,sin(angle))

func _v(p: Vector3,col: Color,uv := SOLID) -> void:
	_surface.set_uv(uv)
	_surface.set_color(col)
	_surface.add_vertex(p)

func _limb(a: Vector3,b: Vector3,r: float,tip: float,n: int) -> void:
	var axis := (b-a).normalized()
	var across := axis.cross(Vector3.RIGHT).normalized()
	var last := across
	for i in n:
		var next := across.rotated(axis,TAU*(i+1)/n)
		_v(a+last*r,_wood)
		_v(b+last*tip,_wood)
		_v(a+next*r,_wood)
		_v(a+next*r,_wood)
		_v(b+last*tip,_wood)
		_v(b+next*tip,_wood)
		last = next

func _fan(a: Vector3,v: Vector3,w: Vector3,col: Color) -> void:
	var shade := col*.58
	shade.a = 1.0
	_v(a-w,shade,Vector2(0,1))
	_v(a-w+v,col,Vector2(0,0))
	_v(a+w+v,col,Vector2(1,0))
	_v(a-w,shade,Vector2(0,1))
	_v(a+w+v,col,Vector2(1,0))
	_v(a+w,shade,Vector2(1,1))

func _mesquite() -> void:
	# Short, crooked bole, several heavy forks, a broad open crown.
	var fork := Vector3(.11,.89,-.03)
	_limb(Vector3(0,-.26,0),fork,.21,.135,8)
	for i in 5:
		_limb(Vector3(.04,.35,0),_radial(i*2.40)*.51-Vector3.UP*.15,.115,.04,5)
	for j in 6:
		var dir := _radial(2.40*j)
		var knee := fork+dir*_rand(.45,.9)+Vector3.UP*_rand(.34,1.1)
		var elbow := knee+dir*_rand(.33,.81)+Vector3.UP*_rand(.5,1.3)
		_limb(fork,knee,.102,.077,6)
		_limb(knee,elbow,.077,.043,5)
		for k in 4:
			var shoot := elbow+_radial(k*1.64+j)*_rand(.41,1.16)+Vector3.UP*_rand(-.24,1.28)
			_limb(elbow,shoot,.039,.011,4)
			for i in 7:
				var d := _radial(i*2.4+j+k)
				var leaf := Color("879351").srgb_to_linear()*_rand(.71,1.32)
				var v := (d*_rand(.34,1.33)+Vector3.UP*_rand(-.57,1.16))
				_fan(shoot-v*.09,v,d.cross(Vector3.UP)*_rand(.45,.83),leaf)
				if i%3==0:
					_limb(shoot,shoot+v*.63,.014,.003,3)

func _scrub(silver: bool) -> void:
	var tint := Color("a3a07a" if silver else "828334").srgb_to_linear()
	var size := .58 if silver else 1.0
	for j in (8 if silver else 11):
		var dir := _radial(j*2.4)
		var elbow := (dir*_rand(.04,.39)+Vector3.UP*_rand(.04,.23))*size
		var tip := elbow+(dir*_rand(.12,.53)+Vector3.UP*_rand(.06,.36))*size
		_limb(Vector3.DOWN*.09,elbow,.018*size,.011*size,3)
		_limb(elbow,tip,.011*size,.003*size,3)
		for i in 4:
			var d := _radial(i*1.57+j)
			var branch := (d*_rand(.09,.47)+Vector3.UP*_rand(.15,.69))*size
			var leaf := tint*_rand(.53,1.21)
			if j%5==0 and i==0:
				leaf = Color("946542").srgb_to_linear()
			_fan(tip.lerp(elbow,_rand(.0,.88)),branch,d.cross(Vector3.UP)*size*_rand(.19,.42),leaf)

func _yucca() -> void:
	_limb(Vector3(0,-.14,0),Vector3(0,.63,0),.12,.08,7)
	# The lower skirt retains dead leaves. The inner blades rise more steeply.
	for j in 76:
		var t := j/76.0
		var dir := _radial(j*2.4)
		var w := dir.cross(Vector3.UP)*_rand(.018,.036)
		var foot := dir*.06+Vector3.UP*(.31+.39*t)
		var aim := (dir*(1.0-t)+Vector3.UP*(1.35*t-.24)).normalized()
		var bend := aim*_rand(.45,.89)
		var mid := foot+bend*.51
		var tip := foot+bend-Vector3.UP*.20*(1.0-t)
		var tint := Color("ab814c" if j<19 else "838958").srgb_to_linear()*_rand(.58,1.22)
		var fold := mid+Vector3.UP*.011-dir*.008
		for s in [-1,1]:
			_v(foot,tint*.48)
			_v(mid+w*s,tint*.81)
			_v(fold,tint)
			_v(fold,tint)
			_v(mid+w*s,tint*.81)
			_v(tip,tint*1.24)

func _galleta() -> void:
	# Bowed dry blades with a few taller seed stalks rising above each tuft.
	for i in 44:
		var d := _radial(i*2.4)
		var a := d*_rand(.01,.075)-Vector3.UP*.045
		var w := d.cross(Vector3.UP)*_rand(.003,.009)
		var reach := _rand(.08,.37)
		var rise := _rand(.21,.53)-reach*.51
		var m := a+d*reach*.31+Vector3.UP*rise*.79
		var tip := a+d*reach+Vector3.UP*rise
		var tint := Color("c4a866").srgb_to_linear()*_rand(.61,1.19)
		_v(a-w,tint*.38)
		_v(m+w,tint)
		_v(m-w,tint)
		_v(m-w,tint)
		_v(m+w,tint)
		_v(tip,tint*1.19)
		if i%7 == 0:
			_v(a-w*.38,tint*.55)
			_v(a+w*.38,tint)
			_v(a+d*.11+Vector3.UP*.57,tint*1.3)

func _talus() -> void:
	# Broken, flattened facets in small groups, partly buried in the fan.
	for j in 8:
		var r := .31 if j==0 else _rand(.025,.145)
		var center := _radial(j*2.4)*(.0 if j==0 else _rand(.23,.74))
		var crown := center+Vector3(.12,.67,.01)*r
		var col := Color(.9,.88,.87)
		var side := PackedVector3Array()
		for i in 7:
			var p := _radial(i*TAU/7)*_rand(.77,1.21)
			side.append(center+Vector3(p.x,_rand(.04,.5),p.z*.74)*r)
		for i in 7:
			var a := side[i]
			var b := side[(i+1)%7]
			var x := a-Vector3.UP*r*.83
			var y := b-Vector3.UP*r*.83
			for p: Vector3 in [a,b,crown,x,y,a,a,y,b]:
				_v(p,col,Vector2(p.x+p.y*.52,p.z+p.y*.28))

# Branch silhouettes for the fine stems and leaf clusters on the shrub fans.
# Draw directly into the material's cutout channel, then build filtered mips.
func _sprig(kind: int) -> ImageTexture:
	var im := Image.create_empty(256,256,false,Image.FORMAT_RGBA8)
	im.fill(Color(.61,.6,.58,0))
	for stem in (6 if kind==0 else 5):
		var start := Vector2(128,255)
		var tip := Vector2(128+_rand(-110,110),_rand(9,88))
		_line(im,start,tip,Color(.50,.39,.27))
		for j in 17:
			var a := start.lerp(tip,_rand(.18,.97))
			var dir := Vector2(_rand(-.98,.98),_rand(-1.0,-.09)).normalized()
			var b := a+dir*_rand(18,68)
			_line(im,a,b,Color(.59,.52,.39))
			for s in 8:
				var p := a.lerp(b,.15+.10*s)
				var v := dir.rotated(.91 if s%2 else -.91)*_rand(4,13)
				var width := (2.12 if kind==2 else 1.31)
				var tone := _rand(.65,1.0)
				var colour := Color(tone,tone,tone*_rand(.72,1.06))
				for i in 9:
					var t := i/8.0
					var half := v.normalized().orthogonal()*sin(PI*t)*width
					_line(im,p+v*t-half,p+v*t+half,colour)
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)

func _line(image: Image,a: Vector2,b: Vector2,col: Color) -> void:
	var steps := maxi(1,ceili(a.distance_to(b)))
	for i in steps+1:
		var q := Vector2i(a.lerp(b,float(i)/steps))
		if q.x>=0 and q.x<256 and q.y>=0 and q.y<256:
			image.set_pixelv(q,col)
