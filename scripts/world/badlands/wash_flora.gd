extends Node3D
## Original, solid pads and folded strap leaves. The same mesh is reused
## across a size cohort. The survey chooses soil, grade and exposure.
const REACH := [84.,105.,0.,0.,0.,88.]
var rng := RandomNumberGenerator.new()
var surface: SurfaceTool
var materials: Array[ShaderMaterial] = []
var groups: Array[Node3D] = []

func populate(stream: StreamPeerBuffer, stock: Node3D) -> void:
	rng.seed = 71140
	var meshes: Array[ArrayMesh] = []
	for k in REACH.size():
		var group := Node3D.new()
		add_child(group)
		groups.append(group)
		if REACH[k]==0.:
			meshes.append(null)
			materials.append(null)
			continue
		surface = SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		if k==0:
			_pear()
		else:
			_rosette(k==5)
		surface.generate_normals()
		surface.index()
		var mesh := surface.commit()
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://scripts/world/badlands/rosette.gdshader")
		mat.set_shader_parameter("pad",k==0)
		mat.set_shader_parameter("fibres",preload("res://assets/materials/badlands/dry_ground_rocks_albedo.jpg"))
		mesh.surface_set_material(0,mat)
		meshes.append(mesh)
		materials.append(mat)
	var quality := Graphics.level("vegetation",3)
	while true:
		var k := stream.get_8()-1
		if k<0:
			break
		var buf: PackedFloat32Array = stream.get_data(stream.get_32())[1].to_float32_array()
		if not meshes[k]:
			# Use the existing saltbush, ricegrass and stone chip families.
			stock.populate(5 if k==3 else k,buf)
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = meshes[k]
		mm.instance_count = buf.size()/12
		mm.buffer = buf
		mm.visible_instance_count = ceili(float(mm.instance_count)/maxi(1,3-quality))
		var patch := MultiMeshInstance3D.new()
		patch.multimesh = mm
		if quality<2:
			patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		groups[k].add_child(patch)
	Game.settings_changed.connect(_range_update)
	_range_update()

func _range_update() -> void:
	var scale := clampf(float(Graphics.setting("foliage_distance"))/100.,.5,1.5)
	for k in materials.size():
		if materials[k]:
			var reach: float = REACH[k]*scale
			materials[k].set_shader_parameter("reach",reach)
			for patch in groups[k].get_children():
				patch.visibility_range_end = reach+92.

func _v(point: Vector3, color: Color, uv: Vector2) -> void:
	surface.set_color(color)
	surface.set_uv(uv)
	surface.add_vertex(point)

func _rosette(sedge: bool) -> void:
	for i in (56 if sedge else 39):
		var outward := Vector3.RIGHT.rotated(Vector3.UP,float(i)*2.4+rng.randf_range(-.23,.23))
		var across := outward.cross(Vector3.UP)
		var age := rng.randf()
		var root := outward*age*(.23 if sedge else .057)
		var h := rng.randf_range(.57,.95) if sedge else rng.randf_range(.63,1.07)
		var width := rng.randf_range(.009,.021) if sedge else rng.randf_range(.029,.044)
		var live := Color("849455") if sedge else Color("708269")
		var old := Color("bc9958") if sedge else Color("b79764")
		var tint := live.lerp(old,smoothstep(.55,.98,age)).srgb_to_linear()*rng.randf_range(.78,1.17)
		var last := PackedVector3Array()
		for j in 6:
			var t := j*.2
			var reach := (.37 if sedge else .79)*age
			var bend := reach*(.38*t+.62*t*t)
			var p := root+outward*bend+Vector3.UP*(t*h*(1.-age*t*(.65 if sedge else .95)))
			var half := across*width*(1.-pow(t,1.58))
			var row := PackedVector3Array([p-half,p-outward*half.length()*.54,p+half])
			if j>0:
				for side in 2:
					for code: int in ([0,3,1] if j==5 else [0,3,1,1,3,4]):
						var f := t if code>=3 else t-.2
						var index := side+code%3
						var tone := tint*(.44+.81*f)*(1.0 if index==1 else 1.15)
						_v(row[index] if code>=3 else last[index],tone,Vector2(.5*index,f))
			last = row

func _pear() -> void:
	var sage := Color("727e50").srgb_to_linear()
	var violet := Color("885a5f").srgb_to_linear()
	var tip := Color("cf4559").srgb_to_linear()
	for i in 5:
		var radial := Vector3.RIGHT.rotated(Vector3.UP,i*2.4)
		var foot := radial*.072
		var point := foot+Vector3.UP*rng.randf_range(.16,.31)+radial*rng.randf_range(.095,.246)
		var tint := sage.lerp(violet,rng.randf_range(.07,.46))
		_pad(foot,point,.101,.033,tint,i*.79)
		for side in [-1,1]:
			var end := point+Vector3.UP*rng.randf_range(.142,.24)+radial.rotated(Vector3.UP,.92*side)*.15
			_pad(point.lerp(foot,.12),end,.086,.021,tint.lerp(violet,rng.randf()*.46),i+side*.74)
			if rng.randf()>.49:
				_pad(end.lerp(point,.055),end+Vector3.UP*.045,.023,.019,tip,i)

func _pad(a: Vector3, b: Vector3, radius: float, thickness: float, tint: Color, angle: float) -> void:
	var axis := a.direction_to(b)
	var right := Vector3.FORWARD.rotated(Vector3.UP,angle).cross(axis).normalized()
	var face := axis.cross(right)
	var last := PackedVector3Array()
	for j in 8:
		var t := .5-.5*cos(PI*j/7.)
		var p := a.lerp(b,t)
		var r := sin(PI*j/7.)*(.74+.38*t)
		var row := PackedVector3Array()
		for i in 12:
			var u := TAU*i/12.
			row.append(p+r*(right*radius*cos(u)+face*thickness*sin(u)))
		if j>0:
			for i in 12:
				for code: int in ([1,3,2] if j==1 else ([0,1,2] if j==7 else [0,1,2,1,3,2])):
					var h := t if code>=2 else .5-.5*cos(PI*(j-1)/7.)
					var k: int = (i+code%2)%12
					_v(row[k] if code>=2 else last[k],tint*(.55+.66*h),Vector2(.5*cos(TAU*k/12.)+.5,h))
		last = row
