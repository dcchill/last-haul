extends RefCounted
## Local replacements for shore scatter and the textured motor in boat sheds.
## Keep authored transforms, shadow flags and physics. Smaller cells let the
## renderer drop fine leaves without submitting a whole 128 m batch.
const RANGE := {"palmetto":85,"cattail_reeds":78,"cypress_knees":68,
	"lilypad_patch":52,"lilypad_cluster":55,"duckweed_mat":39,"grass_raft":65}
const KINDS := ["palmetto","cattail_reeds","cypress_knees","driftwood","lilypad_patch",
	"lilypad_cluster","duckweed_mat","grass_raft","outboard_motor"]
static var meshes := {}
var rng := RandomNumberGenerator.new()

var cells := {}
const LEAVES := {"needles_palm":"647833","needles_palm_dry":"947045","sawgrass":"809449",
	"sawgrass_dry":"c39c5d","lilypad":"557837","lilypad_brown":"765c35","duckweed":"668240"}
var foliage := {}

func _wet_mesh(kind: String, band: Vector2, rain: float) -> Mesh:
	# DistanceFade caches shared meshes. Keep each raid's rain on a private
	# copy to avoid changing a simultaneously loaded map or tool preview.
	if not foliage.has(kind):
		var mesh: ArrayMesh = DistanceFade.mesh(model(kind),Vector2.ZERO,band).duplicate()
		for i in mesh.get_surface_count():
			var m := mesh.surface_get_material(i)
			if m is ShaderMaterial and m.get_shader_parameter("rain")!=null:
				m = m.duplicate()
				m.set_shader_parameter("rain",rain)
				mesh.surface_set_material(i,m)
		foliage[kind] = mesh
	return foliage[kind]

# Only non-colliding plants use this path. Read the original transforms before
# submission, since the headless renderer cannot read back MultiMesh buffers.
func scatter(kind: String, xf: Transform3D) -> void:
	var x := floori(xf.origin.x/32)
	var z := floori(xf.origin.z/32)
	var key := "Batch_%s_%d_%d" % [kind,x,z]
	if not cells.has(key):
		cells[key] = {"kind":kind,"transforms":[]}
	cells[key].transforms.append(xf)

func dress(zone: Node3D) -> void:
	var climate: Dictionary = zone.conditions.get("climate",{}) if zone is ZoneEverglades else {}
	var rain: float = climate.get("precip_rate",0.) if climate.get("precip")=="rain" else 0.
	for node in zone.find_children("*","MultiMeshInstance3D",true,false):
		var label := String(node.name)
		if label == "Textured_outboard_motor":
			node.multimesh.mesh = model("outboard_motor")
		elif label.begins_with("Batch_outboard_motor_") or label.begins_with("Batch_driftwood_"):
			var kind := "driftwood" if label.begins_with("Batch_driftwood_") else "outboard_motor"
			var original: Mesh = node.multimesh.mesh
			var fade := DistanceFade.band(PropBatch.vis_range(original.get_aabb()))
			node.multimesh.mesh = DistanceFade.mesh(model(kind),Vector2.ZERO,fade)
	for key in cells:
		var kind: String = cells[key].kind
		var transforms: Array = cells[key].transforms
		var band := DistanceFade.band(RANGE[kind])
		var part := MultiMeshInstance3D.new()
		part.name = key.replace("-","m")
		if not Props.entry(kind).info.shadow:
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _wet_mesh(kind,band,rain)
		mm.instance_count = transforms.size()
		for i in transforms.size():
			mm.set_instance_transform(i,transforms[i])
		part.multimesh = mm
		DistanceFade.reach(part,mm.mesh.get_aabb(),transforms,Vector2.ZERO,band)
		zone.add_child(part)
	cells.clear()

func model(kind: String) -> ArrayMesh:
	if meshes.has(kind):
		return meshes[kind]
	rng.seed = hash(kind)
	var mk := MeshKit.new()
	match kind:
		"outboard_motor": PropModels.draw(kind,false,mk)
		"palmetto": palm(mk)
		"cattail_reeds": reeds(mk)
		"driftwood": log_mesh(mk)
		"cypress_knees": knees(mk)
		"lilypad_patch","lilypad_cluster": lilies(mk,kind == "lilypad_cluster")
		"duckweed_mat","grass_raft": duckweed(mk,kind == "grass_raft")
	var mesh := mk.build()
	if kind == "outboard_motor":
		PbrRemat.dress_prop(mesh,kind+"#worn")
	for i in mesh.get_surface_count():
		var key := mesh.surface_get_name(i)
		if key == "driftwood":
			mesh.surface_set_material(i,PbrLib.get_mat("pbr_wood_dark@weathered",PbrLib.Mapping.OBJECT))
		elif key=="bark_cypress":
			var wood_surface := ShaderMaterial.new()
			wood_surface.shader = preload("res://shaders/blackwater_bark.gdshader")
			var path := "res://assets/terrain/cove/canopy/jolcham_oak_bark_01"
			wood_surface.set_shader_parameter("bark",load(path+"_Diffuse.jpg"))
			wood_surface.set_shader_parameter("bark_n",load(path+"_nor_gl.jpg"))
			wood_surface.set_shader_parameter("arm",load(path+"_arm.jpg"))
			mesh.surface_set_material(i,wood_surface)
		elif key in LEAVES:
			var blade := ShaderMaterial.new()
			blade.shader = preload("res://shaders/blackwater_blade.gdshader")
			blade.set_shader_parameter("tint",Color(LEAVES[key]))
			blade.set_shader_parameter("film",preload("res://assets/terrain/cove/canopy/trident_maple_bark_arm.jpg"))
			blade.set_shader_parameter("height",maxf(mesh.get_aabb().end.y,.12))
			mesh.surface_set_material(i,blade)
		elif kind in Props.GROUND_PLANTS and key != "duckweed":
			mesh.surface_set_material(i,Mats.ground_plant(mesh.surface_get_material(i),mesh.get_aabb().end.y))
	meshes[kind] = mesh
	return mesh

func radial(a: float) -> Vector3:
	return Vector3(cos(a),0,sin(a))

func palm(mk: MeshKit) -> void:
	# A pleated fan shares its lower web. Each pair of half-leaves then
	# separates, with its own torn length, crest and downturned end.
	for i in 13:
		var a := i*2.4+rng.randf_range(-.21,.21)
		var d := radial(a)
		var rise := i/13.+rng.randf_range(-.046,.046)
		var hub := d*(.57-.31*rise)+Vector3.UP*(.14+.57*rise)
		var elbow := hub*.52+Vector3.UP*.05
		mk.tube("sawgrass_dry",Vector3.ZERO,elbow,.022,.016,6)
		mk.tube("sawgrass",elbow,hub,.016,.008,6)
		var mat := "needles_palm_dry" if i<3 else "needles_palm"
		var droop := rng.randf_range(.34,.7)
		for j in range(-11,12):
			var v := radial(a+j*.104)
			var across := v.cross(Vector3.UP)
			var reach := (.67-absf(j)*.016)
			var length := rng.randf_range(.73,1.09)
			var curl := rng.randf_range(.014,.123)
			var previous := hub
			var width := 0.
			for step in range(1,5):
				var t := [.0,.27,.57,.81*length,length][step] as float
				var c := hub+v*reach*t+Vector3.UP*reach*(t*(rise*.94+.33)-t*t*droop)-Vector3.UP*curl*smoothstep(.57,.99,t)
				var w := .053*reach*t*(1. if step<=2 else .67 if step==3 else .05)
				for sign_ in [-1.,1.]:
					var normal: Vector3 = (Vector3.UP+across*sign_*.46+v*(t*droop*2.-rise-.33)).normalized()
					var edge: Vector3 = c+(across*sign_-Vector3.UP*.44)*w
					if step==1:
						mk.poly(mat,[previous,c,edge],normal)
					else:
						mk.quad(mat,previous,c,edge,previous+(across*sign_-Vector3.UP*.44)*width,normal)
				previous=c
				width=w

func blades(mk: MeshKit, foot: Vector3, count: int, height: float) -> void:
	for j in count:
		var d := radial(j*2.4+foot.x*7.)
		var h := height*rng.randf_range(.57,1.2)
		var bend := d*h*rng.randf_range(.19,.64)
		var mat := "sawgrass_dry" if j%6==0 else "sawgrass"
		var side := d.cross(Vector3.UP)*rng.randf_range(.009,.021)
		var last := foot
		var prev := side
		for k in range(1,7):
			var t := k/6.
			var pos := foot+Vector3.UP*h*(t-t*t*t*.21)+bend*t*t
			var edge := side*(1.-t*t*.98)
			mk.quad(mat,last-prev,last+prev,pos+edge,pos-edge,(d+Vector3.UP*t).normalized())
			prev=edge
			last=pos

func reeds(mk: MeshKit) -> void:
	for i in 8:
		var foot := radial(i*2.4)*sqrt(i/8.0)*0.42
		var axis := Vector3.UP*rng.randf_range(1.27,1.83)+foot*0.47
		blades(mk,foot,13,axis.y*1.03)
		mk.tube("sawgrass",foot,foot+axis,0.012,0.004,7)
		var base := foot+axis*0.813
		var head := foot+axis*0.95
		mk.tube("bark",base,head,0.022,0.019,10,false)
		mk.tube("bark",head,head+axis*0.012,0.019,0.006,10)
		mk.tube("bark",base,base-axis*0.009,0.022,0.009,10)

## Fluted growth and a broken end grain following the centre line.
func wood(mk: MeshKit, mat: String, line: Array, radii: Array, sides: int) -> void:
	var axis: Vector3 = (line.back()-line.front()).normalized()
	var right := axis.cross(Vector3.FORWARD).normalized()
	var up := right.cross(axis)
	var prev := []
	for i in line.size():
		var ring := []
		for j in sides:
			var a := TAU*j/sides
			var size: float = radii[i]*(1.0+0.15*sin(a*5+i*0.56)+0.069*cos(a*3))
			var p: Vector3 = line[i]+size*(right*cos(a)+up*sin(a))
			if i == line.size()-1:
				p += axis*size*rng.randf_range(-0.35,0.4)
			ring.append(p)
		for j in sides:
			if i:
				mk.quad(mat,prev[j-1],prev[j],ring[j],ring[j-1],ring[j]-line[i])
			if i == 0 or i == line.size()-1:
				mk.poly(mat,[line[i],ring[j-1],ring[j]],axis if i else -axis)
		prev = ring

func knees(mk: MeshKit) -> void:
	for i in 10:
		var foot := radial(2.4*i)*sqrt(i/10.0)*1.07-Vector3.UP*0.19
		var h := rng.randf_range(0.42,0.86)
		var r := rng.randf_range(0.075,0.141)
		var v := Vector3.UP*h+radial(i)*0.086
		wood(mk,"bark_cypress",[foot,foot+v*0.38,foot+v*0.69+radial(i)*0.045,
			foot+v*0.94,foot+v],[r*1.54,r,r*0.63,r*0.39,r*0.13],22)

func log_mesh(mk: MeshKit) -> void:
	var path := []
	for i in 10:
		path.append(Vector3(-1.29+i*0.29,0.121+0.05*sin(i*0.44),0.119*sin(i*0.62)))
	wood(mk,"driftwood",path,[0.114,0.13,0.108,0.163,0.158,0.14,0.118,0.091,0.104,0.065],21)
	for i in range(1,9):
		var p: Vector3 = path[i]
		var v := Vector3(0.12,rng.randf_range(0.1,0.39),0.29 if i%2 else -0.26)
		wood(mk,"driftwood",[p,p+v*0.48,p+v+Vector3.RIGHT*0.09],[0.095,0.044,0.019],10)

func lilies(mk: MeshKit, bloom: bool) -> void:
	for i in (11 if bloom else 7):
		var c := radial(i*2.4)*sqrt(i)*0.39+Vector3.UP*(i*0.002)
		var mat := "lilypad_brown" if i%5==4 else "lilypad"
		var radius := rng.randf_range(0.15,0.27)
		var last := c
		for j in 23:
			var a := j*6.02/22
			var p := c+radial(a+i)*radius*(0.88+0.09*cos(a)+0.035*sin(7*a))
			p.y += 0.011+0.008*sin(5*a+i)
			if j:
				mk.poly(mat,[c,last,p],Vector3.UP)
			last = p
		if bloom and i in [0,6]:
			for j in 18:
				var d := radial(2.4*j)
				var side := d.cross(Vector3.UP)*0.023
				var tip := c+d*(0.112-j*0.004)+Vector3.UP*(0.032+0.004*j)
				var mid := c.lerp(tip,0.57)-Vector3.UP*0.009
				mk.quad("lily_bloom",c,mid+side,tip,mid-side,Vector3.UP)
			mk.sphere("warning_yellow",c+Vector3.UP*0.046,Vector3(0.028,0.023,0.028),1)

func duckweed(mk: MeshKit, raft: bool) -> void:
	# Paired floating leaves collect in windrows, especially around sedge roots.
	for i in (22 if raft else 33):
		var p := radial(i*2.4)*rng.randf_range(0.12,1.32 if raft else 1.65)
		p.z *= 0.74
		if raft and i<5:
			for k in 3:
				blades(mk,p+radial(k*2.1)*0.051,7,rng.randf_range(0.21,0.52))
		for k in (10 if raft and i<5 else 4):
			var c := p+radial(2.4*k+i)*sqrt(k)*0.059
			c.y = rng.randf_range(0.001,0.011)
			var radius := rng.randf_range(0.019,0.043)
			var points := []
			for j in 7:
				var offset := radial(j*TAU/7+i)*radius
				offset.z *= 0.73
				points.append(c+offset)
			mk.poly("duckweed",points,Vector3.UP)
