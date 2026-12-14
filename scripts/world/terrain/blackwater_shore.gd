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
		mm.mesh = DistanceFade.mesh(model(kind),Vector2.ZERO,band)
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
		elif kind in Props.GROUND_PLANTS and key != "duckweed":
			mesh.surface_set_material(i,Mats.ground_plant(mesh.surface_get_material(i),mesh.get_aabb().end.y))
	meshes[kind] = mesh
	return mesh

func radial(a: float) -> Vector3:
	return Vector3(cos(a),0,sin(a))

func palm(mk: MeshKit) -> void:
	# Fan segments share a folded base and split into downturned tips.
	for i in 10:
		var a := 2.4*i
		var d := radial(a)
		var rise := i/10.0
		var hub := d*(0.48-0.23*rise)+Vector3.UP*(0.24+0.51*rise)
		var elbow := hub*0.54+Vector3.UP*0.073
		mk.tube("sawgrass_dry",Vector3.ZERO,elbow,0.026,0.015,6)
		mk.tube("sawgrass_dry",elbow,hub,0.015,0.01,6)
		var mat := "needles_palm_dry" if i<2 else "needles_palm"
		for j in range(-8,9):
			var v := radial(a+j*0.132)
			var side := v.cross(Vector3.UP)
			var length := (0.65-absf(j)*0.023)*rng.randf_range(0.88,1.1)
			var mid := hub+(v+Vector3.UP*rise)*length*0.56
			var ridge := mid+Vector3.UP*0.018
			var tip := hub+(v+Vector3.UP*(rise-0.37))*length
			for s: int in [-1,1]:
				var edge := mid+side*s*length*0.042
				mk.poly(mat,[hub,edge,ridge],Vector3.UP)
				mk.poly(mat,[ridge,edge,tip+side*s*0.007],Vector3.UP)

func blades(mk: MeshKit, foot: Vector3, count: int, height: float) -> void:
	for j in count:
		var d := radial(j*2.4+foot.x*7)
		var side := d.cross(Vector3.UP)*0.016
		var h := height*rng.randf_range(0.6,1.15)
		var v := Vector3.UP*h
		var bend := d*h*rng.randf_range(0.17,0.56)
		var mat := "sawgrass_dry" if j%6 == 0 else "sawgrass"
		var mid := foot+v*0.62+bend*0.16
		var end := foot+v*0.91+bend*0.47
		mk.quad(mat,foot-side,foot+side,mid+side,mid-side,d)
		mk.quad(mat,mid-side,mid+side,end+side*0.64,end-side*0.64,d)
		mk.poly(mat,[end-side*0.64,end+side*0.64,foot+v+bend],d)

func reeds(mk: MeshKit) -> void:
	for i in 8:
		var foot := radial(i*2.4)*sqrt(i/8.0)*0.42
		var axis := Vector3.UP*rng.randf_range(1.27,1.83)+foot*0.47
		blades(mk,foot,8,axis.y*0.86)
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
			foot+v*0.94,foot+v],[r*1.54,r,r*0.59,r*0.42,r*0.22],12)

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
