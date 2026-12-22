extends Node3D
## Owens Valley wash margins, sage slopes and dry fans. The six positions
## match the survey stream. Only the willow trunks obstruct the player.
const BRUSH := preload("res://scripts/world/badlands/brush.gdshader")
const NAMES := ["Red willow","Big sagebrush","Desert saltbush","Rubber rabbitbrush","Talus","Indian ricegrass"]
const REACH := [860.0,290.0,146.0,252.0,115.0,78.0]
var _plants: Array[ArrayMesh] = []
var _groups: Array[Node3D] = []
var _quality := 2
var _crown: ArrayMesh
var _rng := RandomNumberGenerator.new()
var _surface: SurfaceTool
const WILLOW := Color("758c5a")
var _wood := Color("76634e").srgb_to_linear()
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
			0: _willow()
			1,2,3: _scrub(k)
			4: _talus()
			5: _ricegrass()
		_surface.generate_normals()
		_surface.index()
		var mesh := _scrub_mesh() if k>=1 and k<=3 else _surface.commit()
		if k == 4:
			var stone := StandardMaterial3D.new()
			stone.albedo_texture = load("res://assets/materials/badlands/rock_face_03_albedo.jpg")
			stone.normal_enabled = true
			stone.normal_texture = load("res://assets/materials/badlands/rock_face_03_normal.jpg")
			stone.roughness_texture = preload("res://assets/materials/badlands/rock_face_03_orm.jpg")
			stone.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
			# World projection keeps vertical fractures in scale with outcrops
			# and avoids stretching a planar projection down the broken faces.
			stone.uv1_triplanar = true
			stone.uv1_world_triplanar = true
			stone.uv1_scale = Vector3.ONE / 2.7
			stone.vertex_color_use_as_albedo = true
			mesh.surface_set_material(0,stone)
		else:
			var mat := ShaderMaterial.new()
			mat.shader = BRUSH
			if k < 4:
				mat.set_shader_parameter("sprig",_sprig(k))
			if k==0:
				mat.set_shader_parameter("willow",true)
				mat.set_shader_parameter("bark",preload("res://assets/terrain/cove/pine.jpg"))
				mat.set_shader_parameter("ridges",preload("res://assets/terrain/cove/pine_n.jpg"))
			mat.set_shader_parameter("grass",k==5)
			mesh.surface_set_material(0,mat)
		_plants.append(mesh)
	# The distant canopy shares the branch texture but has no twig geometry.
	_surface = SurfaceTool.new()
	_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_limb(Vector3.DOWN*.15,Vector3.UP*1.36,.21,.09,5)
	for j in 6:
		var d := _radial(j*2.4)
		var end := Vector3.UP*(2.98+.52*sin(4.1*j))+d*1.18
		_limb(Vector3.UP*.83,end,.113,.042,3)
		for i in 6:
			var dir := _radial(i*2.4+j)
			_fan(end-dir*.3,dir*1.72+Vector3.UP*_rand(-1.1,1.6),dir.cross(Vector3.UP)*1.1,WILLOW.srgb_to_linear())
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
	# Negative U identifies solid wood. Unroll the circumference so the
	# grain runs along each fork and the texture closes on the trunk.
	var end_v := a.y+a.distance_to(b)*.87
	for i in n:
		var next := across.rotated(axis,TAU*(i+1)/n)
		var wood := _wood*(.94+.18*sin(i*2.4+a.y))
		var base := wood*lerpf(.55,1.0,clampf(a.y*2.5,0,1))
		var u := -1.0-i/float(n)
		var v := -1.0-(i+1)/float(n)
		_v(a+last*r,base,Vector2(u,a.y))
		_v(b+last*tip,wood,Vector2(u,end_v))
		_v(a+next*r,base,Vector2(v,a.y))
		_v(a+next*r,base,Vector2(v,a.y))
		_v(b+last*tip,wood,Vector2(u,end_v))
		_v(b+next*tip,wood,Vector2(v,end_v))
		last = next

func _fan(a: Vector3,v: Vector3,w: Vector3,col: Color) -> void:
	# The cutout's stems all start at the middle of its lower edge.
	# Arch the middle above the side sprays to avoid a flat blade in profile.
	var shade := col*.58
	shade.a = 1.0
	var mid := a+v+v.cross(w).normalized()*w.length()*.44
	_v(a-w,shade,Vector2(0,1))
	_v(a-w+v*.78,col,Vector2(0,0))
	_v(mid,col,Vector2(.5,0))
	_v(a-w,shade,Vector2(0,1))
	_v(mid,col,Vector2(.5,0))
	_v(a+w,shade,Vector2(1,1))
	_v(a+w,shade,Vector2(1,1))
	_v(mid,col,Vector2(.5,0))
	_v(a+w+v*.83,col,Vector2(1,0))

func _willow() -> void:
	# Keep the bole inside the existing collision footprint. The lower
	# forks carry long narrow leaves on hanging sprays at the outer edge.
	var fork := Vector3(.05,1.37,-.03)
	var base := Vector3(-.035,.41,.014)
	_limb(Vector3(0,-.26,0),base,.218,.17,12)
	_limb(base-Vector3.UP*.04,fork,.17,.133,12)
	for i in 5:
		var root := _radial(i*2.4)
		var foot := base+root*(.19+.04*sin(i)) - Vector3.UP*.36
		var toe := root*(.54+.12*cos(i))-Vector3.UP*.14
		_limb(base,foot.lerp(base,-.12),.095,.066,6)
		_limb(foot.lerp(toe,-.19),toe,.071,.023,6)
	for j in 6:
		var dir := _radial(2.40*j)
		var knee := fork+dir*_rand(.3,.75)+Vector3.UP*_rand(.56,1.1)
		var elbow := knee+dir*_rand(.21,.6)+Vector3.UP*_rand(.66,1.36)
		_limb(fork-Vector3.UP*(.09+.035*j),knee,.102,.077,6)
		_limb(knee,elbow,.077,.043,5)
		for k in 4:
			var shoot := elbow+_radial(k*1.64+j)*_rand(.47,1.24)+Vector3.UP*_rand(-.09,.86)
			_limb(elbow,shoot,.039,.011,4)
			for i in 7:
				var d := _radial(i*2.4+j+k)
				var leaf := WILLOW.srgb_to_linear()*_rand(.71,1.32)
				var rise := _rand(-1.36,-.79) if i%3 else _rand(.38,.78)
				var v := d*_rand(.31,.85)+Vector3.UP*rise
				var joint := shoot.lerp(elbow,.065*i)
				_fan(joint,v,d.cross(Vector3.UP)*_rand(.43,.68),leaf)
				if i==3:
					_limb(joint,joint+v*.47,.014,.003,3)

func _scrub_mesh() -> ArrayMesh:
	# Keep every spray and the full bend of each stem. Once the stem width
	# is subpixel, retain only its first double-sided panel. _limb starts
	# that panel at U = -1 and unwraps the other two towards U = -2.
	var arrays := _surface.commit_to_arrays()
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var full: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var far := PackedInt32Array()
	for i in range(0,full.size(),3):
		var a := full[i]
		var b := full[i+1]
		var c := full[i+2]
		if uv[a].x>=-1.0 or uv[b].x>=-1.0 or uv[c].x>=-1.0:
			far.append(a)
			far.append(b)
			far.append(c)
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{0.045:far})
	return mesh

func _scrub(kind: int) -> void:
	# Twisted sage stems, low silver saltbush and upright late-season
	# rabbitbrush. Stagger the side shoots down each of the main forks.
	var tint := Color(["78846a","9ba788","9d996b"][kind-1]).srgb_to_linear()
	var spread: float = [.89,.68,.57][kind-1]
	var height: float = [1.08,.56,.97][kind-1]
	var heads: int = [11,8,10][kind-1]
	for j in heads:
		var dir := _radial(j*2.4+_rand(-.32,.32))
		var arm := _rand(.2,1.0)
		var elbow := dir*spread*arm*.28+Vector3.UP*height*_rand(.055,.14)
		var tip := elbow+dir*spread*arm*.34+Vector3.UP*height*_rand(.075,.24)
		_limb(Vector3.DOWN*.088,elbow,.024*spread,.015*spread,3)
		_limb(elbow,tip,.015*spread,.005*spread,3)
		for i in 3:
			var d := _radial(i*2.09+j)
			var branch := d*_rand(.17,.53)*spread+Vector3.UP*height*_rand(.42,.74)*(1.14-arm*.29)
			var leaf := tint*_rand(.61,1.25)
			if j%4==0 and i==0:
				leaf = Color("b09770").srgb_to_linear()
			_fan(tip.lerp(elbow,i*.46),branch,d.cross(Vector3.UP)*spread*_rand(.33,.52),leaf)

func _ricegrass() -> void:
	# Bowed dry blades with a few taller seed stalks rising above each tuft.
	for i in 39:
		var d := _radial(i*2.4)
		var a := d*_rand(.01,.075)-Vector3.UP*.045
		var w := d.cross(Vector3.UP)*_rand(.002,.005)
		var reach := _rand(.08,.37)
		var rise := _rand(.21,.53)-reach*.51
		var m := a+d*reach*.31+Vector3.UP*rise*.79
		var tip := a+d*reach+Vector3.UP*rise
		var tint := Color("b69b60").srgb_to_linear()*_rand(.51,1.21)
		_v(a-w,tint*.38)
		_v(m+w,tint)
		_v(m-w,tint)
		_v(m-w,tint)
		_v(m+w,tint)
		_v(tip,tint*1.19)
		if i%7 == 0:
			var head := a+d*.16+Vector3.UP*_rand(.41,.64)
			_v(a-w*.52,tint*.55)
			_v(a+w*.52,tint)
			_v(head,tint*1.3)
			for side in [-1,1]:
				var node := a.lerp(head,.77)
				_v(node-w*.38,tint)
				_v(node+w*.38,tint)
				_v(head+w*13.0*side,tint*1.63)

func _talus() -> void:
	# A tilted slab, two split neighbours, then chips below the lip.
	# Vary the joint line, flattening and grain across the same broken bed.
	for j in 7:
		var r := .31 if j==0 else (_rand(.108,.18) if j<3 else _rand(.023,.074))
		var center := _radial(j*2.4)*(0.0 if j==0 else _rand(.37,.74))
		var col := Color(.92,.88,.85)*_rand(.61,1.16)
		var n := 8 if j==0 else (6 if j<3 else 4)
		var width := _rand(.44,.87)
		var slope := _rand(-.25,.27)
		var rise := _rand(.31,.63)
		var rim := PackedVector3Array()
		var edge := PackedVector3Array()
		for i in n:
			var p := _radial((i+_rand(-.21,.21))*TAU/n)*_rand(.82,1.19)
			p.z *= width
			var lip := maxf(.12,rise+slope*p.x)
			rim.append(center+Vector3(p.x*.62,lip,p.z*.74)*r)
			edge.append(center+Vector3(p.x,_rand(.09,.39)*lip,p.z)*r)
		for i in n:
			var a := edge[i]
			var b := edge[i-1]
			var x := a-Vector3.UP*r*.89
			var y := b-Vector3.UP*r*.89
			if i>1:
				for v: Vector3 in [rim[0],rim[i-1],rim[i]]:
					_v(v,col)
			for v: Vector3 in [rim[i],rim[i-1],a,a,rim[i-1],b]:
				_v(v,col*.91)
			for v: Vector3 in [x,a,y,y,a,b]:
				_v(v,col*.67)

# Branch silhouettes for the fine stems and leaf clusters on the shrub fans.
# Draw directly into the material's cutout channel, then build filtered mips.
func _sprig(kind: int) -> ImageTexture:
	var im := Image.create_empty(256,256,false,Image.FORMAT_RGBA8)
	im.fill(Color(.61,.6,.58,0))
	# Fan axes spread across the whole crown. Leave windows between
	# sprays and taper lateral growth instead of clipping every tip
	# into the same rectangular inset on the atlas.
	for stem in (6 if kind==0 else 5):
		var start := Vector2(128,255)
		var lateral := (float(stem)/(5. if kind==0 else 4.)-.5)*1.8
		var tip := Vector2(128+96*lateral+_rand(-10,10),_rand(24,60)+lateral*lateral*83)
		_line(im,start,tip,Color(.50,.39,.27))
		for j in 14:
			var a := start.lerp(tip,_rand(.18,.97))
			var dir := Vector2(_rand(-.92,.92)+.28*lateral,_rand(-1.0,-.16)).normalized()
			var b := a+dir*_rand(17,49)
			if b.x<17 or b.x>239 or b.y<17:
				b = a.lerp(b,.33)
			_line(im,a,b,Color(.59,.52,.39))
			if kind==3 and j%2==0:
				# Small clusters of faded golden flower heads, held above the leaves.
				for q in 6:
					var flower := b+Vector2(_rand(-6,6),_rand(-7,1))
					_line(im,flower,flower+Vector2(1,3),Color(1,.83,.32))
			for s in 8:
				var p := a.lerp(b,.15+.10*s)
				var v := dir.rotated(.91 if s%2 else -.91)*_rand(5,12)
				if kind==0:
					v *= 1.65
				var width := 2.37 if kind==2 else 1.55
				var tone := _rand(.65,1.0)
				var colour := Color(tone,tone,tone*_rand(.72,1.06))
				for i in 9:
					var t := i/8.0
					var curve := sin(PI*t)
					if kind==1:
						curve *= .29+1.7*t
					var half := v.normalized().orthogonal()*curve*width
					_line(im,p+v*t-half,p+v*t+half,colour)
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)

func _line(image: Image,a: Vector2,b: Vector2,col: Color) -> void:
	var steps := maxi(1,ceili(a.distance_to(b)))
	for i in steps+1:
		var q := Vector2i(a.lerp(b,float(i)/steps))
		if q.x>=0 and q.x<256 and q.y>=0 and q.y<256:
			image.set_pixelv(q,col)
