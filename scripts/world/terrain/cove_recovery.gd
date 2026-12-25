extends RefCounted
## Woodlands ground cover. The stand, verge and site kits share plant sources.
const ROOT := "res://assets/terrain/cove/woodlot/recovery/"
const LIBRARY := preload(ROOT+"understory.glb")
const LEAF := preload("res://shaders/cove_understory.gdshader")
const SOIL := {"turf":"sparse_grass","humus":"forest_leaves_04","loam":"forest_ground_05",
	"chippings":"gravel_ground_01","fines":"stony_dirt_path","tarmac":"worn_asphalt","bedrock":"rock_face_03"}
const BED := ["pasture0","pasture1","pasture2","bloom","scree"]
const FIRST := 8
const FAR := FIRST + 5
const BRUSH := FAR+1
const TWIGS := BRUSH+1
const FLOWER := FIRST+3
const SCREE := FIRST+4
const CLOSE := Vector2(4.2,7.8)

static func bind_soil(material: ShaderMaterial) -> void:
	for key: String in SOIL:
		for tail in ["_diffuse","_nor_gl","_arm"]:
			var path: String = ROOT+SOIL[key]+tail+".jpg"
			var scan := load(path) as Texture2D
			assert(scan, "Missing recovery scan "+path)
			material.set_shader_parameter(key+tail,scan)

static func install(plants, reach: float) -> void:
	var root: Node3D = LIBRARY.instantiate()
	for part: MeshInstance3D in root.find_children("*","MeshInstance3D",true,false):
		var mesh: Mesh = part.mesh.duplicate()
		var key := str(part.name)
		var slot := mesh.surface_get_material(0).resource_name
		var basal := key.begins_with("basal")
		var grass := basal or key.begins_with("pasture")
		var cutout := grass or key=="bloom" or key=="edge_brush"
		var base := ROOT+slot
		if key=="edge_brush":
			base = "res://assets/terrain/cove/canopy/serrate"
		var id := "pasture" if grass and key!="pasture_far" else key
		if basal:
			id = "basal"
		if key.begins_with("talus"):
			id = "talus"
		if not plants.palette.has(id):
			var mat := ShaderMaterial.new()
			mat.shader = LEAF
			mat.resource_name = id
			mat.set_shader_parameter("cloud_field",ZoneOutdoor._clouds())
			mat.set_shader_parameter("meadow",grass)
			mat.set_shader_parameter("brush",key=="edge_brush")
			if basal:
				mat.set_shader_parameter("fade_far",CLOSE)
			elif id=="pasture":
				mat.set_shader_parameter("fade_near",CLOSE-Vector2.ONE*1.4)
			mat.set_shader_parameter("live",cutout)
			mat.set_shader_parameter("fade_grow",1. if cutout else 0.)
			mat.set_shader_parameter("pigment",load(base+("_Diffuse.png" if key=="edge_brush" else ("_diffuse.png" if cutout else "_diffuse.jpg"))))
			mat.set_shader_parameter("relief",load(base+"_nor_gl.jpg"))
			mat.set_shader_parameter("arm",load(base+"_arm.jpg"))
			plants.palette[id] = mat
		mesh.resource_name = key
		mesh.surface_set_material(0,plants.palette[id])
		plants.meshes[key] = mesh
	root.free()
	assert(plants.ground.size()==FIRST and FIRST+BED.size()==FAR)
	for id in BED:
		plants.ground.append(plants.meshes[id])
	# Fixed plantings have no second band. Keep their detailed stems through
	# the site's own distance fade and register their independent rain state.
	var margin: ShaderMaterial = plants.palette.basal.duplicate()
	margin.set_shader_parameter("fade_far",Vector2(27.,40.))
	plants.palette["margin"] = margin
	for i in 3:
		var tuft: Mesh = plants.meshes["basal"+str(i)].duplicate()
		tuft.resource_name = "tuft"+str(i)
		tuft.surface_set_material(0,margin)
		plants.meshes[tuft.resource_name] = tuft
	plants.set_ground_reach(reach)

# The two versions share positions and wind. Only tiles intersecting the
# player's immediate surroundings need to draw individually modelled stems.
static func dress_close(batch: MultiMeshInstance3D, plants, kind: int, tile: float) -> void:
	var stems := MultiMeshInstance3D.new()
	stems.gi_mode = batch.gi_mode
	stems.multimesh = batch.multimesh.duplicate()
	stems.multimesh.mesh = plants.meshes["basal"+str(kind-FIRST)]
	stems.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stems.visibility_range_end = CLOSE.y+tile*.75+1.
	batch.add_child(stems)

# Coppice follows established trees rather than an independent random
# grid. Root each cluster in the same tile as its parent. The outer grass
# tile holds these at every distance, so the near band cannot double them.
static func edge_brush(terrain, area: Rect2, groups: Array, slot := BRUSH, trees = null) -> void:
	if trees == null:
		trees = terrain._trees_in(area)
	var rng := RandomNumberGenerator.new()
	for tree in trees:
		var base: Vector3 = tree[0].origin
		var parent := Vector2(base.x,base.z)
		rng.seed = hash(parent)
		var bank: float = terrain._noise.get_noise_2d(base.x*.29,base.z*.29)
		if bank<-.38 or rng.randf()>.91+bank*.53:
			continue
		var lead := rng.randf_range(0.,TAU)
		var h := rng.randf_range(.92,1.83)+.43*smoothstep(-.33,.28,bank)
		for i in rng.randi_range(5,10):
			var a := lead+rng.randf_range(-1.88,1.88)
			var q := parent+Vector2.from_angle(a)*rng.randf_range(.86,4.91)
			if terrain.YARD.has_point(q) or terrain.plot_at(q) or terrain._cleared(q.x,q.y) or terrain._on_feature(q.x,q.y,1.):
				continue
			var size := h*rng.randf_range(.66,1.28)
			# Young shoots along the margins of the four maintained clearings.
			# Keep the walk out below eye level, then blend into mature coppice.
			for pin: Vector3 in terrain._pins:
				var r2 := q.distance_squared_to(Vector2(pin.x,pin.z))
				if r2 < 28.*28.:
					size = lerpf(.4+.15*size,size,smoothstep(17.,28.,sqrt(r2)))
					break
			var axis := Basis(Vector3.UP,a).scaled_local(Vector3(1.12,1.16,1.06)*size)
			var at := Vector3(q.x,terrain.height_at(q.x,q.y)-.056,q.y)
			groups[slot].append(Transform3D(axis,at))

# Sample a community per patch. Use the same ecology and roots in the two
# streaming bands. Skip non-grass species in the distant band.
static func plant(terrain, groups: Array, p: Vector2, f: Vector2, rng: RandomNumberGenerator, far: bool) -> void:
	var x := p.x
	var z := p.y
	var clearance := 25.
	if f.x>.26 and terrain._roads:
		var road: Dictionary = terrain._roads.nearest(x,z,10.)
		if not road.is_empty():
			clearance = road.dist-road.half
			if clearance<-.03:
				return
	var slope: float = terrain.slope_at(x,z)
	var y: float = terrain.height_at(x,z)
	var woodland: float = terrain._forest(slope,y)
	var damp := smoothstep(.09,.42,f.y)
	var refuge := 1.-smoothstep(.1,3.,clearance)
	var patch: float = terrain._noise.get_noise_2d(x*.42,z*.42)
	var lower: float = terrain._noise.get_noise_2d(x*1.83+48.,z*1.83)
	var vigor := clampf(.54+patch*.68+lower*.25+.2*damp,.12,1.)
	var margin := smoothstep(.12,1.42,clearance+.19*lower)
	var pick := rng.randf()
	if pick > (.59+.44*vigor)*(.58+terrain._detail*.16) or slope>.82:
		return
	var kind := FIRST
	var width := rng.randf_range(.86,1.23)
	var height := width
	var thicket := (woodland*.72+.58*damp+.51*refuge)*smoothstep(-.29,.29,patch+.23*lower)
	# Break up the continuous exposed grass line. Along the sheltered
	# side of a bank, coppice can extend out from the tree line. Broken
	# branch tips accumulate below it, away from the travelled surface.
	var verge := clearance>1.5 and clearance<6.5
	var sheltered: bool = lower>-.16 and patch>.09 and not terrain._cleared(x,z)
	if sheltered and verge and pick<.077 and slope<.51:
		kind = BRUSH
		width *= .83+woodland*.61+damp*.36
		height = width*(.72+patch)
	elif pick<.018 and slope<.29 and clearance>.84 and (woodland>.67 or (damp>.4 and verge)):
		kind = TWIGS
		width *= .89+patch*.31
		height = width
	elif clearance<.53 or pick<(.011+.09*refuge+.06*damp):
		if pick>.36:
			return
		kind = SCREE
		width = rng.randf_range(.017,.076)*(1.+.66*damp)
		height = width
	elif thicket > .27 and pick < minf(.57,thicket):
		# Retain the shop's high resolution fern and blackberry scans.
		if pick < .22 and lower>.03:
			kind = 3
		else:
			kind = rng.randi_range(0,2)
			width *= .84+.88*vigor
		height = width
	elif woodland>.56 and pick<.085:
		kind = [4,5,6,7][rng.randi_range(0,3)] if clearance>2. and not terrain._cleared(x,z) else 4
		width *= .62
		height = width
	elif woodland<.48 and lower>.11 and patch>-.18 and pick<.16:
		# Flowering colonies prefer shorter grass in disturbed patches.
		kind = FLOWER
		height = width*1.94
		width *= 1.23
	else:
		if pick > (.57+.57*vigor-.23*woodland)*margin:
			return
		kind = FIRST+clampi(floori(2.67*vigor+.65*rng.randf()-.27),0,2)
		height = (.6+vigor*1.16)*rng.randf_range(.7,1.18)*(.55+margin*.45)*(1.-.37*woodland)
		width *= 1.09+.21*vigor
		if far:
			kind = FAR
			width *= 1.27
			height *= .67
	if far and kind!=FAR:
		return
	# Follow the actual two terrain triangles instead of leaving the downhill
	# half of each spreading tuft suspended above the surface.
	if p.distance_squared_to(terrain._parked)<40.:
		var local: Vector2 = (p-terrain._parked).abs()
		var bay := 1.-smoothstep(1.82,2.71,local.x)
		height *= 1.-.83*bay*(1.-smoothstep(.96,1.49,local.y))
		height *= 1.-.81*(1.-smoothstep(.08,.39,absf(local.y-.82)))*(1.-smoothstep(2.,5.,local.x))
	var dx: float = terrain.height_at(x-.32,z)-terrain.height_at(x+.32,z)
	var dz: float = terrain.height_at(x,z-.32)-terrain.height_at(x,z+.32)
	var up := Vector3(dx,.64,dz).normalized()
	var frame := Basis(Quaternion(Vector3.UP,up))*Basis(Vector3.UP,rng.randf()*TAU)
	var buried := .066 if kind==7 else (.002 if kind in [SCREE,TWIGS] else .013)
	groups[kind].append(Transform3D(frame.scaled_local(Vector3(width,height,width)),Vector3(x,y-buried,z)))
