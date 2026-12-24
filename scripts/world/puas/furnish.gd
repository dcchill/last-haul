extends RefCounted
## Fit local shelves, display stock and real solids before nav baking. Only
## runtime.gd registers searches. Packages in the retail batches are scenery.
const Library := preload("res://scripts/world/terrain/cove_fittings.gd")
const Parlor := preload("res://scripts/world/regional/parlor.gd")
const Tubes := preload("res://scripts/world/terrain/cove_store.gd")
const Shelves := preload("res://scripts/world/terrain/cove_market.gd")
const BANKS := ["merchants", "market", "valley_props", "main_street", "lunch_room", "homestead"]
const PAINT := "pbr_metal_painted_green@aged"
const DARK := "pbr_steel_dark"
const BLACK := "pbr_plastic_black"
const TRIM := "pbr_stainless_brushed"

var _libraries := {}
var _batches := {}
var _contact_batches := {}
var _iron := MeshKit.new()
var _tubes: Mesh
var _gondola: Mesh
var _contact: Image
var _shapes: Array[Image] = []
var _root := Node3D.new()


static func build(host: Node3D, plan: Dictionary) -> bool:
	var shop = new()
	shop._root.name = "Fittings"
	for fixture: Dictionary in plan.fixtures:
		if not shop._install(fixture):
			push_error("Invalid PUAS fitting or contents " + str(fixture.id))
			shop._root.free()
			return false
	if shop._gondola:
		shop._finish_shelves()
	shop._flush()
	host.add_child(shop._root)
	return true


static func _vec(p: Array) -> Vector3:
	return Vector3(p[0], p[1], p[2])


func _emit(mesh: Mesh, xf: Transform3D) -> void:
	if not _batches.has(mesh):
		_batches[mesh] = []
	_batches[mesh].append(xf)


func _part(asset: String, xf: Transform3D) -> bool:
	var bank := asset.get_slice("/", 0)
	var key := asset.get_slice("/", 1)
	if bank not in BANKS or asset.get_slice_count("/") != 2:
		return false
	if not _libraries.has(bank):
		if not ResourceLoader.exists(Library.ROOT + bank + ".glb", "PackedScene"):
			return false
		_libraries[bank] = Library.acquire(bank)
	var mesh: Mesh = _libraries[bank].meshes.get(key)
	if mesh == null or mesh.get_surface_count() == 0:
		return false
	if asset == "market/low_bay":
		if not _gondola:
			# Give this shop its own contact map. Never write to the
			# material or mesh held in the regional cache.
			_gondola = mesh.duplicate()
			_contact = Image.create_empty(18 * 128, 5 * 64, false, Image.FORMAT_RGBA8)
			_contact.fill(Color.WHITE)
			for size in [Vector2(7.75, 2.8), Vector2(4.4, 4.4), Vector2(6.8, 4), Vector2(3.36, 3.36)]:
				_shapes.append(Shelves._footprint(size))
		mesh = _gondola
	# Retain the shelf contact map for goods. Printed labels and the small
	# grocery stock do not need a separate pass per lamp and sun cascade.
	if bank == "market" and (key.begins_with("sku_") or key.begins_with("ticket_")):
		_contact_batches[mesh] = true
	_emit(mesh, xf)
	return true


func _install(f: Dictionary) -> bool:
	var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(f.yaw)), _vec(f.at))
	match f.asset:
		"kit/office_desk":
			if not KitLib.has("office_desk") or KitLib.meshes("office_desk").is_empty():
				return false
			var desk := KitLib.instance("office_desk")
			desk.transform = xf
			desk.set_meta("fixture_id", f.id)
			_root.add_child(desk)
			_task_lamp(xf.translated_local(Vector3(-.627, .7875, -.235)))
		"parlor/mid_century_lounge_chair":
			var parts := Parlor.new().parts(Parlor.SWIVEL)
			if parts.is_empty():
				return false
			for part in parts:
				_emit(part[0], xf * part[1])
		_:
			if not _part(f.asset, xf):
				return false
	if f.has("surface") and f.asset != "kit/office_desk":
		var body := StaticBody3D.new()
		body.name = f.id
		body.set_meta("fixture_id", f.id)
		body.set_meta("surface", f.surface)
		body.collision_mask = 0
		_root.add_child(body)
		_solid(body, xf, _vec(f.center), _vec(f.size))
		if f.asset == "valley_props/kitchen_counter":
			_appliance(xf)
			_solid(body, xf, Vector3(0, 1.768, -.112), Vector3(2.4, .64, .349))
	if f.asset in ["lunch_room/housing", "main_street/pendant"]:
		_luminaire(f, xf)
	for item: Array in f.stock:
		var anchor := Vector3(item[1], item[2], item[3])
		if not _part(item[0], xf * Transform3D(Basis(Vector3.UP, deg_to_rad(item[4])), anchor)):
			return false
		if f.asset == "market/low_bay" and item[0].begins_with("market/sku_"):
			var column: int = _batches[_gondola].size()-1
			var level := roundi((anchor.y-.165)/.36)
			var pixel := Vector2i(column*128+64+roundi(anchor.x*100), level*64+roundi(anchor.z*100+5.5))
			var group := floori(int(item[0].right(2)) / 8.0)
			_contact.blend_rect(_shapes[group], Rect2i(0, 0, 24, 24), pixel-Vector2i(12, 12))
	return true


static func _solid(body: StaticBody3D, xf: Transform3D, center: Vector3, size: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var solid := CollisionShape3D.new()
	solid.shape = shape
	solid.transform = xf.translated_local(center)
	body.add_child(solid)


func _finish_shelves() -> void:
	# Instance ID and installation order must agree with the shader's columns.
	_contact.convert(Image.FORMAT_R8)
	_contact.generate_mipmaps()
	var texture := ImageTexture.create_from_image(_contact)
	for i in _gondola.get_surface_count():
		var finish: StandardMaterial3D = _gondola.surface_get_material(i)
		if finish.resource_name == "enamel":
			var paint := ShaderMaterial.new()
			paint.shader = preload("res://shaders/cove_shelf.gdshader")
			paint.set_shader_parameter("base", finish.albedo_texture)
			paint.set_shader_parameter("relief", finish.normal_texture)
			paint.set_shader_parameter("orm", finish.roughness_texture)
			paint.set_shader_parameter("enamel", finish.albedo_color)
			paint.set_shader_parameter("first_bay", 0.0)
			paint.set_shader_parameter("contact", texture)
			_gondola.surface_set_material(i, paint)


func _luminaire(f: Dictionary, xf: Transform3D) -> void:
	var pendant: bool = f.asset == "main_street/pendant"
	var rise := 3.85 - xf.origin.y
	_iron.push(xf)
	if pendant:
		_iron.cyl(DARK, Vector3.UP*(rise-.024), .071, .048, 24)
		_iron.tube(BLACK, Vector3.UP*.11, Vector3.UP*(rise-.036), .009, .009, 12)
	else:
		if not _tubes:
			_tubes = Tubes.fluorescent()
		for sign: int in [-1, 1]:
			var pin := Vector3(.485*sign, 0, 0)
			_iron.cyl(TRIM, pin+Vector3.UP*(rise-.014), .034, .028, 18)
			_iron.tube(DARK, pin+Vector3.UP*.06, pin+Vector3.UP*(rise-.013), .007, .007, 12)
			_emit(_tubes, xf.translated_local(Vector3(0, 0, .058*sign)))
		_iron.tube(BLACK, Vector3.UP*.062, Vector3.UP*rise, .009, .009, 12)
		_iron.cyl(DARK, Vector3.UP*(rise-.018), .05, .036, 24)
	_iron.pop()
	var spot := SpotLight3D.new()
	spot.name = f.id
	spot.position = xf.origin - Vector3.UP*(.20 if pendant else .126)
	spot.rotation.x = -PI*.5
	spot.spot_angle = 62.0 if pendant else 72.0
	spot.spot_angle_attenuation = .51
	spot.spot_attenuation = .72
	spot.spot_range = 3.32 if pendant else 5.53
	spot.light_color = Color("ffdbac") if pendant else Color("fff7ea")
	spot.light_energy = 1.26 if pendant else 1.85
	spot.light_specular = .21
	spot.shadow_enabled = f.id in ["sales_pendant_1", "sales_strip_3", "sales_strip_4",
		"office_pendant_0", "receiving_strip_1"]
	spot.shadow_opacity = .79
	spot.light_size = .092
	spot.distance_fade_enabled = true
	spot.distance_fade_begin = 27.0
	spot.distance_fade_shadow = 21.0
	_root.add_child(spot)


func _appliance(xf: Transform3D) -> void:
	# Recessed duplex between the bottom of the upper cabinet and the
	# backsplash. The cord runs back to the dry end of the staff counter.
	_iron.push(xf)
	var plate := Vector3(-.644, 1.187, -.351)
	_iron.box("pbr_metal_painted_beige@aged", plate, Vector3(.079, .124, .014), .005)
	for y: float in [-.028, .028]:
		var face := plate + Vector3(0, y, .008)
		_iron.box("pbr_metal_painted_beige", face, Vector3(.039, .044, .011), .006)
		for s: int in [-1, 1]:
			_iron.box(BLACK, face + Vector3(.007*s, .006, .006), Vector3(.003, .012, .002))
		_iron.cyl(BLACK, face + Vector3(0, -.008, .006), .003, .003, 14, Vector3.BACK)
	_iron.cyl(TRIM, plate + Vector3.BACK*.009, .003, .003, 16, Vector3.BACK)
	_iron.box(BLACK, plate + Vector3(0, -.028, .033), Vector3(.039, .04, .043), .006)
	var wire := [Vector3(-.974, .93, -.147), Vector3(-.939, .909, -.209),
		Vector3(-.858, .908, -.221), Vector3(-.738, .913, -.204), Vector3(-.685, .937, -.206),
		Vector3(-.657, .989, -.227), Vector3(-.644, 1.132, -.275), Vector3(-.644, 1.159, -.298)]
	for i in range(1, wire.size()):
		_iron.tube(BLACK, wire[i-1], wire[i], .004)
	_iron.pop()


func _task_lamp(xf: Transform3D) -> void:
	# Old enamel spring lamp. A knurled foot, parallel links, offset pivot
	# and flared shade leave the ledger and all drawer handles in reach.
	_iron.push(xf)
	var base := Vector3.UP*.046
	var knee := Vector3(-.09, .351, .086)
	var neck := Vector3(.204, .529, .213)
	var rim := neck+Vector3(.063, -.142, .024)
	_iron.tube(DARK, Vector3.ZERO, Vector3.UP*.012, .116, .119, 32)
	_iron.tube(PAINT, Vector3.UP*.012, base, .119, .087, 32)
	_iron.tube(TRIM, base, base+Vector3.UP*.033, .021, .019, 20)
	for side: int in [-1, 1]:
		var offset := Vector3.BACK*.019*side
		_iron.tube(PAINT, base+offset, knee+offset, .009, .009, 16)
		_iron.tube(PAINT, knee+offset, neck+offset, .009, .009, 16)
		_iron.tube(TRIM, base+offset+Vector3.UP*.035, knee*.72+offset, .003, .003)
	for bolt in [knee, neck]:
		_iron.cyl(DARK, bolt, .021, .058, 20, Vector3.BACK)
		_iron.cyl(TRIM, bolt, .009, .066, 18, Vector3.BACK)
	_iron.tube(PAINT, neck, rim, .051, .129, 36)
	_iron.cyl(TRIM, rim, .131, .007, 36, (rim-neck).normalized())
	_iron.cyl("light_warm", rim+(rim-neck)*.034, .119, .007, 32, (rim-neck).normalized())
	# The cable drops behind the rolled edge to the wall receptacle.
	var cable := [base*.34, Vector3(.105, .005, -.216), Vector3(.114, .005, -.24),
		Vector3(.116, -.004, -.25), Vector3(.145, -.259, -.254), Vector3(.145, -.324, -.272)]
	for i in range(1, cable.size()):
		_iron.tube(BLACK, cable[i-1], cable[i], .004)
	_iron.box(TRIM, Vector3(.145, -.324, -.31), Vector3(.077, .117, .016), .004)
	_iron.box(BLACK, Vector3(.145, -.324, -.287), Vector3(.039, .041, .036), .004)
	# The clerk was tallying a delivery. Mixed pencils and a grease marker
	# stand beside the open daybook, clear of the invoice envelope.
	var cup := Vector3(.846, 0, .15)
	_iron.tube(PAINT, cup, cup+Vector3.UP*.107, .039, .046, 24)
	_iron.cyl(DARK, cup+Vector3.UP*.108, .041, .003, 24)
	for i in 6:
		var lean := Vector3(cos(i*2.4), 0, sin(i*2.4))
		var tip := cup + lean*.046 + Vector3.UP*(.16+.023*cos(i*1.4))
		_iron.tube(BLACK if i%3 == 0 else "pbr_wood_oak", cup+lean*.019+Vector3.UP*.10, tip, .004)
		_iron.tube("pbr_wood_pine", tip, tip+Vector3.UP*.013, .004, .001)
	_iron.pop()
	var glow := SpotLight3D.new()
	glow.name = "DeskLight"
	glow.position = xf * (rim + Vector3(.025, -.037, .014))
	glow.basis = Basis.looking_at((rim-neck).normalized())
	glow.spot_angle = 63.0
	glow.spot_range = 1.045
	glow.light_energy = .28
	glow.light_color = Color("ffce83")
	glow.distance_fade_enabled = true
	glow.distance_fade_begin = 18
	_root.add_child(glow)


func _flush() -> void:
	if not _iron.is_empty():
		var fittings := _iron.build_instance()
		Mats.make_still(fittings.mesh)
		DistanceFade.settle(fittings, 56, 6)
		_root.add_child(fittings)
	# Batching by immutable imported mesh retains material slots, normals
	# and Godot's generated LODs. No child per bottle and no per-frame work.
	for mesh: Mesh in _batches:
		var poses: Array = _batches[mesh]
		var node: GeometryInstance3D
		if poses.size() == 1:
			var single := MeshInstance3D.new()
			single.mesh = mesh
			single.transform = poses[0]
			node = single
		else:
			var packed := MultiMesh.new()
			packed.transform_format = MultiMesh.TRANSFORM_3D
			packed.mesh = mesh
			packed.instance_count = poses.size()
			for i in poses.size():
				packed.set_instance_transform(i, poses[i])
			var repeated := MultiMeshInstance3D.new()
			repeated.multimesh = packed
			node = repeated
		if mesh in _contact_batches:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		DistanceFade.settle(node, 56, 6)
		_root.add_child(node)
