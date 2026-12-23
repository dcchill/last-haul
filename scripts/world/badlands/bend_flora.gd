extends RefCounted
## Deterministic River Bend nursery. The survey still owns every placement.
## In the atlas, rows 0–3 have three leafy shoots followed by a solid tile.
## Negative U is unwrapped wood. The last three kinds live in the washes.
const WILLOW := 0
const RICE := 5
const PEAR := 6
const YUCCA := 7
const RUSH := 8
const UP := Vector3.UP
const BRUSH := preload("res://scripts/world/badlands/brush.gdshader")
const ROSETTE := preload("res://scripts/world/badlands/rosette.gdshader")
var _rng := RandomNumberGenerator.new()
var _vertices := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _uvs := PackedVector2Array()
var _full := PackedInt32Array()
var _coarse := PackedInt32Array()
var _distant := false

func build(kind: int, distant := false) -> ArrayMesh:
	_rng.seed = 10831 + kind * 43
	_distant = distant
	match kind:
		WILLOW: _willow()
		1,2,3: _scrub(kind)
		RICE: _ricegrass()
		PEAR: _pear()
		YUCCA,RUSH: _rosette(kind==RUSH)
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = _vertices
	data[Mesh.ARRAY_NORMAL] = _normals
	data[Mesh.ARRAY_TEX_UV] = _uvs
	data[Mesh.ARRAY_COLOR] = _colors
	data[Mesh.ARRAY_INDEX] = _coarse if distant else _full
	var mesh := ArrayMesh.new()
	var error := .018 if kind==WILLOW else .007
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,[],{} if distant else {error:_coarse})
	var mat := ShaderMaterial.new()
	mat.shader = ROSETTE if kind>=PEAR else BRUSH
	mat.set_shader_parameter("kind",kind)
	mat.set_shader_parameter("pigment",preload("res://assets/terrain/river_bend/bend_foliage_albedo.png"))
	mat.set_shader_parameter("relief",preload("res://assets/terrain/river_bend/bend_foliage_normal.jpg"))
	mat.set_shader_parameter("arm",preload("res://assets/terrain/river_bend/bend_foliage_orm.jpg"))
	if kind<PEAR:
		mat.set_shader_parameter("bark",preload("res://assets/terrain/cove/canopy/jolcham_oak_bark_01_Diffuse.jpg"))
		mat.set_shader_parameter("furrow",preload("res://assets/terrain/cove/canopy/jolcham_oak_bark_01_nor_gl.jpg"))
		mat.set_shader_parameter("rind",preload("res://assets/terrain/cove/canopy/jolcham_oak_bark_01_arm.jpg"))
	mat.set_shader_parameter("cloud_field",ZoneOutdoor._clouds())
	mesh.surface_set_material(0,mat)
	return mesh

func _rand(lo: float, hi: float) -> float:
	return _rng.randf_range(lo,hi)

func _dir(a: float) -> Vector3:
	return Vector3(cos(a),0,sin(a))

func _v(p: Vector3, n: Vector3, uv: Vector2, tint: Color) -> void:
	_vertices.append(p)
	_normals.append(n.normalized())
	_uvs.append(uv)
	_colors.append(tint)

func _atlas(tile: Vector2, u: float, v: float) -> Vector2:
	# Half texel padding at the shoot base keeps its attachment on the wood.
	return (tile + Vector2(u,v)*.998 + Vector2.ONE*.001)*.25

func _strip(target: PackedInt32Array, a: int, b: int, step := 1) -> void:
	target.append_array(PackedInt32Array([a,b,a+step,a+step,b,b+step]))

func _limb(path: PackedVector3Array, radii: PackedFloat32Array, sides: int, twig := false) -> void:
	# Transport the ring along each crook, keeping longitudinal cracks
	# continuous and no open cylinders between a fork and its shoulder.
	var across := Vector3.RIGHT
	var run := 0.
	var start := _vertices.size()
	for j in path.size():
		var axis := path[maxi(0,j-1)].direction_to(path[mini(j+1,path.size()-1)])
		across = across.slide(axis).normalized()
		if j>0:
			run += path[j-1].distance_to(path[j])
		var col := Color(.92,.82,.74)*(.52+.48*smoothstep(-.09,.31,path[j].y))
		for i in sides+1:
			var u := float(i)/sides
			var n := across.rotated(axis,TAU*u)
			var radius := radii[j]*(1.+.068*cos(18.85*u+j*.41)+.041*sin(31.42*u))
			_v(path[j]+n*radius,n,Vector2(-1.-u*minf(1.,radii[0]*6.),-run*.58),col)
			if j>0 and i<sides:
				var a := start+(j-1)*(sides+1)+i
				_strip(_full,a,a+sides+1)
				# A subpixel dry stem keeps a single panel down its whole length.
				if not twig or i==0:
					_strip(_coarse,a,a+sides+1)

func _spray(root: Vector3, shoot: Vector3, half_width: Vector3, arc: Vector3, tile: Vector2, tone: Color) -> void:
	var idx := _vertices.size()
	var normal := half_width.cross(shoot).normalized()
	if normal.y<0.:
		normal = -normal
	for i in 3:
		var t := i*.5
		var center := root+shoot*t+(arc if i==1 else Vector3.ZERO)
		var w := half_width.rotated(shoot.normalized(),.32*t)
		for side in 2:
			var tint := tone*(.55+.58*t)
			_v(center+w*(side*2-1),normal+w*(side*2-1)*.64,_atlas(tile,side,1.-t),tint)
	_strip(_full,idx,idx+2)
	_strip(_full,idx+2,idx+4)
	_strip(_coarse,idx,idx+4)

func _willow() -> void:
	# Keep the bole within the raid's trunk cylinder. Split above its
	# shoulder into unequal scaffolds, then hanging and upright whips.
	_limb([Vector3(0,-.24,0),Vector3(-.02,.09,0),Vector3(.023,.48,.01),
		Vector3(.008,1.05,-.022),Vector3(0,1.46,0),Vector3(.01,1.67,0)],
		[.265,.223,.169,.15,.125,.026],14)
	for j in 7:
		var d := _dir(j*2.4)
		if not _distant:
			_limb([UP*(.37+.08*sin(j)),d*.215+UP*.081,d*.38,d*.64-UP*.18],[.096,.074,.046,.016],7)
		var base := UP*(1.22+.058*j)
		var knee := base + d*_rand(.19,.48) + UP*_rand(.42,.83)
		var rise := _rand(.39,1.37)
		var fork := knee + d*(1.02-rise*.45) + UP*rise
		var twist := d.cross(UP)*_rand(-.22,.22)
		_limb([base,knee,knee.lerp(fork,.61)+twist,fork],[.103,.075,.057,.031],4 if _distant else 8)
		for k in 4:
			var out := _dir(j*2.4+k*1.72)
			var start := fork if k else knee
			var end := start + d*.28 + out*_rand(.31,.95) + UP*_rand(.12,1.13)
			var crook := start.lerp(end,.49)+UP*.16
			_limb([start,crook,end],[.036,.022,.007],3 if _distant else 5,true)
			for i in 10:
				var dir := _dir(i*2.4+j+k)
				var root := end.lerp(crook,.099*i)
				var v := dir*_rand(.38,.94)+UP*(_rand(.37,.93) if i%3==1 else _rand(-1.48,-.71))
				var w := dir.cross(UP)*_rand(.54,.81)
				var tint := Color(.78,.72,.76)*_rand(.71,1.24)
				if not _distant or i%2==0:
					_spray(root,v,w,dir*.17+UP*.13,Vector2((j+k+i)%3,0),tint)

func _scrub(kind: int) -> void:
	# Open woody sage stools, low wide saltbush and denser, upright
	# rabbitbrush. Older growth stays low on the outside of each stool.
	var spread: float = [.87,.68,.54][kind-1]
	var height: float = [1.08,.58,.97][kind-1]
	var heads: int = [11,9,10][kind-1]
	for j in heads:
		var dir := _dir(j*2.4+_rand(-.36,.36))
		var reach := sqrt(_rand(.03,1.))
		var elbow := dir*spread*reach*.32+UP*height*_rand(.066,.146)
		var tip := elbow+dir*spread*reach*.29+UP*height*_rand(.077,.21)
		var radius := .023*spread
		_limb([dir*.052-UP*.092,elbow,tip],[radius,radius*.71,radius*.24],4,true)
		for i in 5:
			var d := _dir(i*2.4+j*1.6)
			var out := spread*_rand(.16,.48)
			var v := d*out+UP*height*_rand(.5,.81)*(1.21-reach*.44)
			var w := d.cross(UP)*spread*_rand(.32,.54)
			var tint := Color(.76,.80,.78)*_rand(.64,1.2)
			if i==4 and j%2==0:
				tint = Color(.97,.68,.42)
			_spray(tip.lerp(elbow,.237*i),v,w,d*.056-UP*.028,Vector2((i+j)%3,kind),tint)

func _blade(root: Vector3, stem: Vector3, bend: Vector3, w: Vector3, row: int, tint: Color, simple: bool) -> void:
	# Rolled keel and attenuated margins. Reduce each blade along the
	# same spine when its fold is narrower than a pixel.
	var steps := 2 if simple else 6
	var stride := 2 if simple else 3
	var idx := _vertices.size()
	var across := w.normalized()
	for i in steps+1:
		var t := float(i)/steps
		var mid := root+stem*t+bend*t*t
		var n := w.cross(stem+2.*bend*t).normalized()
		if n.dot(stem)<0.:
			n = -n
		var width := .74+.35*sin(t*PI)-.97*pow(t,4.)
		for j in stride:
			var side := 2.*j/(stride-1)-1.
			var fold := .47*(1.-absf(side))
			var p := mid + (w*side-n*w.length()*fold)*width
			var tone := tint*(.38+.81*smoothstep(0.,.69,t))*(1.-fold*.29)
			_v(p,n-across*side*.54,_atlas(Vector2(3,row),.5+.475*side,.972-.944*t),tone)
		if i>0:
			var a := idx+(i-1)*stride
			for s in stride-1:
				_strip(_full,a+s,a+s+stride)
			if simple or i%2==0:
				var b := idx+i*stride
				_strip(_coarse,b-(stride if simple else stride*2),b,stride-1)

func _spike(p: Vector3, axis: Vector3, w: Vector3, tint: Color) -> void:
	var n := w.cross(axis)
	var idx := _vertices.size()
	var uv := _atlas(Vector2(3,3),.5,.5)
	_v(p-w,n,uv,tint*.74)
	_v(p+w,n,uv,tint)
	_v(p+axis,n,uv,tint)
	_full.append_array(PackedInt32Array([idx,idx+1,idx+2]))

func _ricegrass() -> void:
	for i in 57:
		var d := _dir(i*2.4)
		var a := d*_rand(.01,.086)-UP*.059
		var w := d.cross(UP)*_rand(.0035,.0075)
		var reach := _rand(.08,.33)
		var rise := _rand(.34,.59)-reach*.42
		var tint := Color(1.,.65,.49)*_rand(.52,1.07)
		_blade(a,UP*rise+d*.044,d*reach-UP*reach*.47,w,3,tint,true)
		if i%6==0:
			var stalk := UP*_rand(.49,.66)+d*.078
			_blade(a,stalk,d*.056,w*.58,3,tint,true)
			for j in 5:
				var t := .69+.058*j
				var node := a+stalk*t+d*.056*t*t
				var axis := UP*_rand(.046,.09)+_dir(i+j*2.4)*.046
				_spike(node,axis,w*.32,tint)
				_spike(node+axis*.84,axis*.32,w*.79,Color.WHITE)

func _rosette(sedge: bool) -> void:
	for i in (68 if sedge else 45):
		var dir := _dir(i*2.4+_rand(-.22,.22))
		var across := dir.cross(UP)
		var age := _rand(.02,1.)
		var root := dir*age*(.26 if sedge else .071)-UP*.079
		var length := _rand(.61,1.02) if sedge else _rand(.74,1.14)
		var width := _rand(.009,.021) if sedge else _rand(.027,.047)
		var stem := UP*length+dir*age*.38
		var bend := (dir*.42-UP*length*.88)*age*age+across*_rand(-.079,.079)
		var tint := Color(.71,.81,.84).lerp(Color(1.,.52,.38),smoothstep(.51,.91,age))*_rand(.67,1.09)
		_blade(root,stem,bend,across*width,2 if sedge else 1,tint,false)
		if sedge and i%9==0:
			var stalk := UP*_rand(.77,1.18)+dir*.17
			_blade(root,stalk,dir*.072,across*.004,2,tint,false)
			for j in 10:
				var t := .92+.008*j
				var p := root+stalk*t+dir*.072*t*t
				_spike(p,UP*.034+_dir(j*2.4)*.018,across*.011,Color(.33,.24,.15))

func _pear() -> void:
	# Old violet pads spread out from the woody foot. Buds sprout at
	# the shoulder rather than the pole. A few retain their fruit.
	for i in 5:
		var d := _dir(i*2.4)
		var root := d*.051-UP*.073
		var point := root+UP*_rand(.23,.362)+d*_rand(.134,.25)
		var sage := Color(.77,.94,.72)
		var violet := Color(1.,.33,.95)
		var tint := sage.lerp(violet,_rand(.23,.79))
		_pad(root,point,.123,.037,tint,i*.68)
		# Anchor each bud in the plane of the broad pad. The narrow
		# axis has less than 3 cm of flesh at this height.
		var edge := Vector3.FORWARD.rotated(UP,i*.68).cross(root.direction_to(point)).normalized()
		for side: int in [-1,1]:
			if i==1 and side==1:
				continue
			var out := d.rotated(UP,side*1.08)
			var seat := point.lerp(root,.22)
			var bud := seat+edge*(side*.061)
			var end := seat+UP*_rand(.18,.32)+out*.199
			_pad(bud,end,.098,.026,sage.lerp(tint,.52),i*.68+side*.47)
			if (i+side)%3==0:
				_pad(end.lerp(bud,.083),end+UP*.063,.029,.024,Color(1.,.19,.34),i,true)

func _pad(a: Vector3, b: Vector3, radius: float, thickness: float, tint: Color, angle: float, fruit := false) -> void:
	var axis := a.direction_to(b)
	var right := Vector3.FORWARD.rotated(UP,angle).cross(axis).normalized()
	var face := axis.cross(right)
	var idx := _vertices.size()
	for j in 9:
		var t := .5-.5*cos(PI*j/8.)
		var p := a.lerp(b,t)
		var r := sin(PI*j/8.)*(.74+.43*t)
		for i in 16:
			var x := cos(TAU*i/16.)
			var z := sin(TAU*i/16.)
			var n := (right*x/radius + face*z/thickness)*r + axis*(t-.5)*4./a.distance_to(b)
			var pos := p+r*(right*radius*x+face*thickness*z)
			var shade := (.49+.56*t)*(.52 if fruit and j==8 else 1.)
			_v(pos,n,_atlas(Vector2(3,0),.5+.464*x*r,.97-.94*t),tint*shade)
			if j>0:
				var last := idx+16*(j-1)
				_pad_edge(_full,last+i,last+16+i,(i+1)%16-i,j,1)
				if j%2==0 and i%2==0:
					_pad_edge(_coarse,last-16+i,last+16+i,(i+2)%16-i,j,2)
	if not fruit:
		for i in 14:
			var dir := right*(-1. if i%2 else 1.)
			var t := .2+.051*i
			var p := a.lerp(b,t)+dir*sqrt(4.*t*(1.-t))*(.74+.43*t)*radius
			_spike(p,dir*.019+axis*.017,face*.003,Color(1.,.96,.76))


func _pad_edge(target: PackedInt32Array, a: int, b: int, step: int, ring: int, stride: int) -> void:
	# Top and bottom rings collapse to points at both resolutions.
	if ring!=stride:
		target.append_array(PackedInt32Array([a,b,a+step]))
	if ring!=8:
		target.append_array(PackedInt32Array([a+step,b,b+step]))
