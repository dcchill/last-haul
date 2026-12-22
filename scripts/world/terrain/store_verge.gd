extends Node3D
## Ground cover and trees where the old trading street meets the timber line.
## Register after the service lanes are graded and before the DEM primes.
const LIBRARY := "res://assets/terrain/cove/store_verge/"
const PLANTS := preload("res://assets/terrain/cove/store_verge/plants.glb")
const LEAF := preload("res://shaders/store_verge.gdshader")
const PLOT := Rect2(-2183,239,38,33)
const POLE_BED := Rect2(-2148.45,258,1.15,4.5)
# Natural regeneration around the north and west edge of the old clearing.
# Juveniles have a low whorl of live branches, unlike the overstory.
const SAPLINGS := [
	[-2149.,251.6,.26],[-2151.,249.2,.43],[-2152.8,251.9,.19],
	[-2154.3,250.7,.51],[-2157.3,250.3,.23],[-2158.8,252.1,.34],
	[-2160.3,251.1,.41],[-2161.5,249.4,.32],[-2163.9,252.4,.22],
	[-2165.9,251.3,.47],[-2166.8,253.8,.27],[-2169.6,252.1,.36],
	[-2168.2,255.8,.38],[-2169.4,258.3,.24],[-2167.5,261.4,.47],
	[-2169.8,262.5,.31],[-2167.9,264.,.24],[-2168.7,265.9,.4],
	[-2167.5,267.2,.19],[-2169.,269.8,.27],[-2170.8,270.1,.47],
	[-2174.,263.2,.39],[-2174.8,258.4,.36],[-2173.,251.4,.42],
]
# Both the north delivery turn and the 3.04 m wide west lane stay open.
# x, z, scale, variant. Firs under the power leads would intersect the drop.
const STAND := [
	[-2148.4,249.8,.79,1], [-2151.7,245.4,1.08,0], [-2156.5,250.8,.66,0],
	[-2160.0,246.2,1.18,1], [-2162.6,251.7,1.04,0], [-2168.3,248.8,.83,1],
	[-2170.1,255.1,.91,0], [-2168.3,259.3,1.14,1], [-2172.5,264.2,.77,1],
	[-2169.5,268.5,.93,0], [-2176.6,247.7,1.04,0], [-2176.8,253.6,1.19,1],
	[-2179.3,260.1,.83,0], [-2177.0,268.1,1.22,1], [-2158.1,241.6,.76,0],
]
var terrain: DemTerrain
var rng := RandomNumberGenerator.new()
var batches := {}
var finishes := {}


func build(ground: DemTerrain) -> void:
	terrain = ground
	name = "StoreVerge"
	terrain.add_child(self)
	terrain.reserve_plot(PLOT)
	rng.seed = 408259
	# Keep transforms near zero to preserve precision in repeated plants.
	position = Vector3(-2156,terrain.height_at(-2156,265),265)
	_stand()
	_frontage()
	_woodside()
	_install()
	_wet(terrain.rain)
	terrain.rain_changed.connect(_wet)
	# prime() sets the deployment's vegetation detail after building the lots.
	_distance.call_deferred()
	Game.settings_changed.connect(_distance)


func _place(kind: String, p: Vector2, size: float, sink := .016) -> Vector3:
	var at := Vector3(p.x,terrain.height_at(p.x,p.y)-sink,p.y) - position
	if not batches.has(kind):
		batches[kind] = []
	var axes := Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*size)
	batches[kind].append(Transform3D(axes,at))
	return at


func _stand() -> void:
	var trunks := StaticBody3D.new()
	trunks.name = "Trunks"
	trunks.set_meta("surface","wood")
	add_child(trunks)
	for row: Array in STAND+SAPLINGS:
		var young := row.size() == 3
		var p := Vector2(row[0],row[1])
		var at := _place("fir1" if young else "fir%d" % row[3],p,row[2],.039 if young else .065)
		var trunk := CylinderShape3D.new()
		trunk.radius = .19*row[2]
		trunk.height = 10.*row[2] if young else 5.
		var solid := CollisionShape3D.new()
		solid.position = at + Vector3.UP*(trunk.height*.5-.07)
		solid.shape = trunk
		trunks.add_child(solid)
	# Multi-level shade at the root flares. Keep the service lanes clear.
	for row: Array in STAND+SAPLINGS:
		for i in 13:
			var p := Vector2(row[0],row[1])+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(.32,1.7)
			if p.x > -2166.7 and p.y > 253.37:
				continue
			if i < 3:
				_place("shrub%d" % rng.randi_range(0,3),p,rng.randf_range(.74,1.81),.03)
			else:
				_place("fern%d" % rng.randi_range(0,3),p,rng.randf_range(.82,1.83),.022)


func _grass(p: Vector2, scale_factor: float) -> void:
	_place("grass%d" % rng.randi_range(1,3),p,scale_factor*rng.randf_range(.79,1.34),.009)


func _nettles(p: Vector2, size: float) -> void:
	for i in rng.randi_range(4,9):
		var q := p + Vector2.from_angle(rng.randf()*TAU)*rng.randf()*.22
		_place("nettle%d" % (i%3),q,size*rng.randf_range(.61,1.28),.008)


func _frontage() -> void:
	# Unpaved recess around the utility pole, tapering into the street grit.
	for i in 375:
		var p := POLE_BED.position + Vector2(rng.randf(),rng.randf())*POLE_BED.size
		var distance := p.distance_to(Vector2(-2148.24,260.56))
		if distance < .14 or (distance > .88 and rng.randf() < .44):
			continue
		_grass(p,lerpf(1.57,.69,smoothstep(.22,1.55,distance)))
	for p: Vector2 in [Vector2(-2147.85,260.28),Vector2(-2148.13,261.04),Vector2(-2147.72,258.39)]:
		_nettles(p,1.65)
	for i in 8:
		var p := Vector2(-2147.87+rng.randf_range(-.26,.23),rng.randf_range(259.14,261.18))
		_place("shrub%d" % (i%4),p,rng.randf_range(.41,.88))
	for i in 16:
		var p := Vector2(-2147.85+rng.randf_range(-.27,.21),rng.randf_range(258.47,262.31))
		_place("fern%d" % (i%4),p,rng.randf_range(.61,1.17))
	# Loose soil trapped at the edge of the asphalt and concrete joints.
	for seam in [260.4,261.83,263.54,267.64,269.45,270.32]:
		for i in 17:
			var p := Vector2(-2148.19+rng.randf_range(-.031,.035),seam+rng.randfn(.0,.21))
			_place("grass0",p,rng.randf_range(.49,1.1),-.018)
	# The north wall gets small colonising patches near the drip edge.
	# Leave a clear path between them and the delivery lane.
	for p: Vector2 in [Vector2(-2149.58,258.68),Vector2(-2151.2,259.53),
			Vector2(-2154.45,259.19),Vector2(-2155.52,259.48),Vector2(-2159.15,259.55),
			Vector2(-2161.48,265.64),Vector2(-2161.66,269.36),Vector2(-2150.37,270.32)]:
		_nettles(p,1.43)
		for i in 64:
			var q := p + Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(.06,1.19)
			if q.y < 259.8 and q.y > 257.26 and (q.x < -2151.1 or q.y < 258.94):
				_grass(q,1.1)
			elif q.x < -2161.19 and q.x > -2162.95 and q.y > 264.8:
				_grass(q,.92)
			elif q.y > 270.16 and q.y < 271.51:
				_grass(q,1.15)
		_place("fern%d" % rng.randi_range(0,3),p,1.19)
	_place("shrub3",Vector2(-2151.69,259.21),.92)
	_place("shrub0",Vector2(-2154.94,258.89),1.12)
	_place("shrub2",Vector2(-2155.71,259.27),.52)
	_place("shrub1",Vector2(-2160.3,259.37),.64)
	# Fill the shaded drip line with arching leaves. Leave the broad strip
	# beside the wall and the receiving stoop open to pedestrians.
	for bed: Array in [[-2151.59,259.14,1.51],[-2154.79,259.21,1.64],
			[-2159.44,259.28,1.05],[-2161.71,265.56,.76],[-2161.64,269.55,.85],
			[-2149.76,258.45,.94],[-2149.18,270.56,.83]]:
		for i in 35:
			var p := Vector2(bed[0],bed[1])+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(.03,.67)
			var size := rng.randf_range(.49,1.21)*float(bed[2])
			_place(("shrub" if i<6 else "fern")+str(i%4),p,size)
	for i in 290:
		var p := Vector2(rng.randf_range(-2160.77,-2151.13),rng.randf_range(258.02,259.83))
		_grass(p,rng.randf_range(.91,1.62))
	for i in 160:
		var p := Vector2(rng.randf_range(-2162.14,-2161.31),rng.randf_range(265.18,270.3))
		_grass(p,rng.randf_range(.6,1.47))


func _woodside() -> void:
	# Concentrate understory near the shallow ditch and at the fir roots.
	var noise := FastNoiseLite.new()
	noise.seed = 693
	noise.frequency = .17
	for i in 4300:
		var p := PLOT.position + Vector2(rng.randf(),rng.randf())*PLOT.size
		if p.x > -2166.71 and p.y > 253.21:
			continue
		if p.x > -2146.45:
			continue
		var cut := minf(-2146.45-p.x,maxf(-2166.71-p.x,253.21-p.y))
		var patch := clampf(.51+noise.get_noise_2dv(p)*1.07,.0,1.)
		if rng.randf() > patch:
			continue
		var kind := rng.randf()
		if cut > .92 and kind < .128:
			_place("shrub%d" % rng.randi_range(0,3),p,rng.randf_range(.64,1.83)*(.62+patch*.62),.036)
		elif cut > .33 and kind < .52:
			_place("fern%d" % rng.randi_range(0,3),p,rng.randf_range(.81,1.73),.025)
		else:
			_grass(p,.71+patch*.74)


func _finish(slot: String) -> ShaderMaterial:
	if finishes.has(slot):
		return finishes[slot]
	var material := ShaderMaterial.new()
	material.resource_name = slot
	material.shader = LEAF
	var tree := slot.begins_with("fir")
	var foliage := not tree or slot.ends_with("_twig")
	var prefix := LIBRARY + slot
	material.set_shader_parameter("pigment",load(prefix + ("_color.png" if foliage else "_color.jpg")))
	material.set_shader_parameter("relief",load(prefix+"_normal.jpg"))
	material.set_shader_parameter("arm",load(prefix+"_arm.jpg"))
	material.set_shader_parameter("foliage",foliage)
	material.set_shader_parameter("height",12. if tree else (1.35 if slot.begins_with("shrub") else .32))
	material.set_shader_parameter("wind",(.027 if tree else .014) if foliage else .0)
	material.set_shader_parameter("clip_at",.18 if tree or slot.begins_with("grass") else .28)
	material.set_shader_parameter("fade_grow",0. if tree else 1.)
	finishes[slot] = material
	return material


func _install() -> void:
	var source := PLANTS.instantiate()
	for item: MeshInstance3D in source.find_children("*","MeshInstance3D",true,false):
		var key := str(item.name)
		var transforms: Array = batches[key]
		var mesh: Mesh = item.mesh.duplicate()
		for i in mesh.get_surface_count():
			mesh.surface_set_material(i,_finish(mesh.surface_get_material(i).resource_name))
		var group := MultiMesh.new()
		group.transform_format = MultiMesh.TRANSFORM_3D
		group.mesh = mesh
		group.instance_count = transforms.size()
		for i in transforms.size():
			group.set_instance_transform(i,transforms[i])
		var plants := MultiMeshInstance3D.new()
		plants.name = key
		plants.multimesh = group
		# Thin blades disappear at ordinary approach distance when simplified
		# against the bounds of the entire planting bed.
		plants.lod_bias = 5. if key.begins_with("grass") else (1. if key.begins_with("fir") else 2.4)
		add_child(plants)
	source.free()
	batches.clear()


func _wet(rate: float) -> void:
	for material: ShaderMaterial in finishes.values():
		material.set_shader_parameter("rain",rate)


func _range_for(key: String) -> float:
	if key.begins_with("fir"):
		return DemTerrain.TREE_RANGE
	var reach := terrain._foliage_reach()
	return reach*1.94 if key.begins_with("shrub") else reach


func _distance() -> void:
	for key: String in finishes:
		var reach := _range_for(key)
		finishes[key].set_shader_parameter("fade_far",Vector2(.72,1.)*reach)
	for node in get_children():
		if node is MultiMeshInstance3D:
			node.visibility_range_end = _range_for(str(node.name)) + 29.
