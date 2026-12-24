extends RefCounted
## Isolated shop installations. Keep regional imports immutable, and fit
## all shelf goods and mechanical details before baking the movement mesh.
const Components := preload("res://scripts/world/puas/furnish.gd")


static func build(host: Node3D, plan: Dictionary) -> bool:
	if plan.get("archetype", "").is_empty() or plan.get("fixtures", []).is_empty():
		return false
	var shop := Installation.new()
	shop._root.name = "Fittings"
	shop.begin(plan,host)
	for group: String in shop.GROUPS.get(shop.family, []):
		if not host.get_node_or_null(group) is MeshInstance3D:
			shop._root.free()
			return false
	for fixture: Dictionary in plan.fixtures:
		if not shop.install(fixture):
			push_error("Unresolved downtown fitting " + str(fixture.id))
			shop._root.free()
			return false
	if not shop.finish():
		shop._root.free()
		return false
	host.add_child(shop._root)
	return true


# The pharmacy and diner use the clerk display from the market till.
# This belongs to the visual layer, alongside its matching piece of stock.
class Clerk extends Label3D:
	const Station := preload("res://scripts/field_os/station.gd")
	var address: String
	var refresh := 0.

	func mount(root: Node3D, pose: Transform3D, key: String) -> void:
		address = key
		font = preload("res://assets/ui/type/ibmplexmono/IBMPlexMono-Medium.ttf")
		text = "FIELD OS\nPLANS"
		font_size = 64
		horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		pixel_size = .00079
		line_spacing = 18
		outline_size = 0
		double_sided = false
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		modulate = Color("dce4cd")
		visibility_range_end = 8.
		# Local axes of the clerk-facing glass in market.register().
		var tilt := Basis(Vector3.BACK,-.233)
		var center := Vector3(-.164,1.36,1.32) + tilt * Vector3(-.0315,0,-.147)
		transform = pose * Transform3D(tilt * Basis(Vector3.UP,-PI/2.),center)
		visible = false
		root.add_child(self)

	func _process(delta: float) -> void:
		refresh -= delta
		if refresh > 0.:
			return
		refresh = .2
		var desk := get_parent().get_parent().get_node_or_null(address) as Station
		visible = desk and desk.live() and desk.catalog.has("software/plans")


class Installation extends Components:
	const Finish := preload("city_finish.gd")
	const GROUPS := {
		"market_hall/1": ["Stalls", "Porters"],
		"counter_shop/1": ["Tackle", "Porcelain"],
		"loft_conversion/1": ["Proofing", "Racks"],
		"shop_flat/1": ["Porcelain", "Shower"],
		"walkup/1": ["Concierge", "Mail", "Shower", "Porcelain"],
		"counting_house/1": ["Cashiers","Arcade"],
		"lunch_room/1": ["Hall", "Privacy", "Porcelain"],
		"workshop/1": ["Winding", "Dispatch"],
		"neighborhood_hall/1": ["HallJoinery", "Register"]
	}
	const STATIONARY := {
		"market_hall/1": ["joinery/vendor", "joinery/prep_table", "joinery/dray", "joinery/rinse", "joinery/cold_case"],
		"counter_shop/1": ["joinery/boat", "joinery/fly_case", "joinery/wc", "joinery/basin"],
		"loft_conversion/1": ["joinery/racking", "joinery/pattern_table",
			"joinery/warehouse_desk", "joinery/drum", "joinery/press"],
		"shop_flat/1": ["joinery/wc", "joinery/basin", "joinery/shower"],
		"walkup/1": ["joinery/concierge", "joinery/leases", "joinery/mail", "joinery/basin", "joinery/wc", "joinery/shower"],
		"counting_house/1": ["joinery/cashiers"],
		"lunch_room/1": ["joinery/trestle", "joinery/basin", "joinery/wc", "joinery/partition", "joinery/roast_bar"],
		"workshop/1": ["joinery/winding_bench", "joinery/service_desk", "joinery/work_orders",
			"joinery/watch_bench", "joinery/cases", "joinery/wheel", "joinery/press_stand",
			"joinery/toolboard"],
		"neighborhood_hall/1": ["joinery/ward_seat", "joinery/lectern", "joinery/ward_table",
			"joinery/ward_register", "joinery/coat_rail", "joinery/ward_board", "joinery/hatch",
			"joinery/ward_archive"]
	}
	const MENUS := ["lunch_room/closed_menu", "lunch_room/clean_setting", "lunch_room/last_check"]
	const COATING := preload("res://scripts/world/puas/coating.gdshader")
	const MASK := preload("res://assets/materials/shared/wear_mask.jpg")
	const WEATHER := ["market/till", "main_street/lunch_counter", "valley_props/shopbench",
		"main_street/script_counter", "merchants/pill_drawers", "valley_props/medical_cabinet",
		"valley_props/dresser", "valley_props/wardrobe", "valley_props/bed_double",
		"lunch_room/stool", "valley_props/steel_locker", "valley_props/steel_locker_damaged",
		"valley_props/fridge", "valley_props/kitchen_counter", "valley_props/stove",
		"valley_props/tool_chest", "valley_props/industrial_workbench"]
	var family: String
	var survey_corner := false
	var _local_menu: ShaderMaterial
	var _coated := {}
	var _end: Mesh
	var _bays := 0
	var _ends := 0

	var history: RefCounted

	func begin(plan: Dictionary, host: Node3D) -> void:
		if host.has_meta("vacancy"):
			history = preload("city_history.gd").new(plan,host.get_meta("vacancy"))
		family = plan.archetype
		survey_corner = family == "corner_store/1" and plan.has("survey_frame")

	func _part(asset: String, xf: Transform3D) -> bool:
		# Stationary components share a coordinate frame with the imported shell.
		if asset.begins_with("joinery/"):
			return asset in STATIONARY.get(family, [])
		var printed := family == "lunch_room/1" and asset in MENUS
		var valley := asset.begins_with("valley_props/")
		if not valley and not printed and asset not in WEATHER and asset != "market/wall_bay":
			return super._part(asset, xf)
		if asset.get_slice_count("/") != 2:
			return false
		var bank := asset.get_slice("/", 0)
		if not _libraries.has(bank):
			_libraries[bank] = Finish.valley() if valley else Library.acquire(bank)
		var source: Mesh = _libraries[bank].meshes.get(asset.get_slice("/", 1))
		if not source or not source.get_surface_count():
			return false
		if asset == "market/wall_bay":
			if not _end:
				_end = source.duplicate()
			_emit(_end, xf)
			return true
		if not _coated.has(source):
			_coated[source] = _menu(source) if printed else (_wear(source) if asset in WEATHER else source)
			if not _coated[source]:
				return false
		_emit(_coated[source], xf)
		return true

	func _menu(source: Mesh) -> Mesh:
		var mesh: Mesh = source.duplicate()
		for slot in mesh.get_surface_count():
			var material := mesh.surface_get_material(slot) as StandardMaterial3D
			if material and material.resource_name == "imprint":
				if not _local_menu:
					_local_menu = ShaderMaterial.new()
					_local_menu.shader = preload("lunch_imprint.gdshader")
					_local_menu.set_shader_parameter("transfer", material.albedo_texture)
					_local_menu.set_shader_parameter("masthead",
						preload("res://assets/puas/downtown/juniper_cover.png"))
				mesh.surface_set_material(slot, _local_menu)
				return mesh
		return null

	# Preserve lettering, transparent glass, padding and printed transfers.
	# Low drawer fronts gather dirt. The handled areas lose roughness first.
	func _wear(source: Mesh) -> Mesh:
		var mesh: Mesh = source.duplicate()
		for slot in mesh.get_surface_count():
			var mat := mesh.surface_get_material(slot) as StandardMaterial3D
			if not mat or mat.resource_name not in ["oak", "slate", "patina", "iron", "walnut",
					"turned", "enamel", "brass", "vinyl"]:
				continue
			var paint := ShaderMaterial.new()
			paint.shader = COATING
			paint.set_shader_parameter("base", mat.albedo_texture)
			paint.set_shader_parameter("arm", mat.roughness_texture)
			paint.set_shader_parameter("relief", mat.normal_texture)
			paint.set_shader_parameter("wear", MASK)
			paint.set_shader_parameter("span", 1.0)
			paint.set_shader_parameter("tone", mat.albedo_color)
			paint.set_shader_parameter("depth", mat.normal_scale)
			paint.set_shader_parameter("metal", mat.metallic)
			paint.set_shader_parameter("iron", mat.resource_name in ["enamel", "iron", "slate", "patina"])
			mesh.surface_set_material(slot, paint)
		return mesh

	func install(f: Dictionary) -> bool:
		if f.asset == "homestead/braid":
			# The woven runner has a one-metre plan and a fixed hem thickness.
			if not f.has("span") or f.span.size() != 2 or f.has("surface") or not f.stock.is_empty():
				return false
			var axes := Basis(Vector3.UP, deg_to_rad(f.yaw))
			axes = axes.scaled_local(Vector3(f.span[0], 1.0, f.span[1]))
			return _part(f.asset, Transform3D(axes, _vec(f.at)))
		if f.asset == "market/low_bay":
			_bays += 1
			if _bays > 16 or _ends:
				return false
		# All 18 contact columns address either island or wall stock, in that order.
		if f.asset == "market/wall_bay" and (_bays == 0 or _bays + _ends >= 18):
			return false
		if history:
			f = history.deplete(f)
		if not _install(f):
			return false
		var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(f.yaw)), _vec(f.at))
		if f.id == "till" or f.has("terminal"):
			var key: String = "ShopRegister" if f.id == "till" else "Terminal_" + f.id
			if f.asset == "market/till":
				Clerk.new().mount(_root,xf,key)
			for stock: Array in f.stock:
				if stock[0] == "main_street/point_of_sale":
					var offset := Vector3(stock[1],stock[2],stock[3])
					var kit := Transform3D(Basis(Vector3.UP,deg_to_rad(stock[4])),offset)
					Clerk.new().mount(_root,xf * kit,key)
		match f.asset:
			"market/wall_bay":
				for item: Array in f.stock:
					if item[0].begins_with("market/sku_"):
						var level := roundi((item[2]-.165)/.36)
						var pixel := Vector2i((_bays+_ends)*128+64+roundi(item[1]*100),
							level*64+roundi(item[3]*100+5.5))
						var group := floori(int(item[0].right(2)) / 8.0)
						_contact.blend_rect(_shapes[group], Rect2i(0,0,24,24), pixel-Vector2i(12,12))
				_ends += 1
			"kit/office_desk":
				var lamp := _root.get_node("DeskLight") as SpotLight3D
				lamp.basis = xf.basis * lamp.basis
			"valley_props/stove":
				_hood(xf, _root.get_node(f.id), f.get("flue",4.068))
			"market/till":
				var body := _root.get_node(f.id) as StaticBody3D
				_solid(body, xf, Vector3(-.13, 1.241, 1.32), Vector3(.47, .512, .48))
				_solid(body, xf, Vector3(.272, 1.165, .048), Vector3(.343, .36, .765))
			"valley_props/bed_double":
				var body := _root.get_node(f.id) as StaticBody3D
				_solid(body,xf,Vector3(0,.92,-.995),Vector3(1.633,.505,.07))
			"main_street/lunch_counter", "main_street/script_counter", "joinery/roast_bar":
				var body := _root.get_node(f.id) as StaticBody3D
				for item: Array in f.stock:
					if item[0] == "lunch_room/pass":
						_solid(body,xf,Vector3(item[1]-.227,1.427,item[3]),Vector3(.388,.764,1.931))
					if item[0] == "merchants/fill_shelf":
						_solid(body,xf,Vector3(item[1],1.444,item[3]),Vector3(.295,.798,.984))
					if item[0] == "main_street/point_of_sale":
						_solid(body,xf,Vector3(-.13,1.301,1.32),Vector3(.47,.512,.48))
		return true

	func finish() -> bool:
		if history and not history.scatter(self):
			return false
		if family != "corner_store/1":
			if _bays or _ends:
				return false
			_flush()
			return true
		if survey_corner:
			if _bays < 2 or _bays + _ends > 18:
				return false
		elif _bays != 16 or _ends != 2:
			return false
		_finish_shelves()
		if not _ends:
			_flush()
			return true
		# Offset wall units by the number of low islands on this installation.
		var enamel: ShaderMaterial
		for i in _gondola.get_surface_count():
			var material := _gondola.surface_get_material(i)
			if material is ShaderMaterial:
				enamel = material.duplicate()
				enamel.set_shader_parameter("first_bay", float(_bays))
		if not enamel:
			return false
		for i in _end.get_surface_count():
			if _end.surface_get_material(i).resource_name == "enamel":
				_end.surface_set_material(i, enamel)
		_flush()
		return true

	func _luminaire(f: Dictionary, xf: Transform3D) -> void:
		var pendant: bool = f.asset == "main_street/pendant"
		var rise: float = f.ceiling - xf.origin.y
		_iron.push(xf)
		if pendant:
			_iron.cyl(PAINT, Vector3.UP*(rise-.019), .081, .038, 24)
			_iron.tube(PAINT, Vector3.UP*(rise-.08), Vector3.UP*(rise-.035), .025, .068, 24)
			_iron.tube(BLACK, Vector3.UP*.105, Vector3.UP*(rise-.075), .009, .009, 12)
			_iron.cyl(TRIM, Vector3.UP*.133, .022, .036, 18)
		else:
			if not _tubes:
				_tubes = Tubes.fluorescent()
			for sign: int in [-1, 1]:
				var pin := Vector3(.49*sign, 0, 0)
				_iron.cyl(TRIM, pin+Vector3.UP*(rise-.012), .031, .024, 20)
				_iron.tube(DARK, pin+Vector3.UP*.055, pin+Vector3.UP*rise, .007, .007, 12)
				_iron.cyl(TRIM, pin+Vector3.UP*.086, .016, .035, 6)
				_emit(_tubes, xf.translated_local(Vector3(0, 0, .058*sign)))
			_iron.cyl(DARK, Vector3.UP*(rise-.021), .067, .042, 8)
			_iron.tube(BLACK, Vector3.UP*.059, Vector3.UP*(rise-.02), .009, .009, 12)
		_iron.pop()
		var cone := SpotLight3D.new()
		cone.name = f.id
		cone.position = xf.origin - Vector3.UP*(.193 if pendant else .126)
		cone.rotation.x = -PI*.5
		cone.spot_angle = 59.0 if pendant else 68.0
		cone.spot_angle_attenuation = .57
		cone.spot_attenuation = .74
		cone.spot_range = 3.44 if pendant else 5.89
		cone.light_color = Color("ffdbac") if pendant else Color("fff7ea")
		cone.light_energy = 1.17 if pendant else 2.14
		cone.light_specular = .22
		cone.shadow_enabled = f.shadow
		cone.shadow_opacity = .78
		cone.light_size = .091
		cone.distance_fade_enabled = true
		cone.distance_fade_begin = 26.0
		cone.distance_fade_shadow = 19.0
		_root.add_child(cone)

	func _hood(xf: Transform3D, body: StaticBody3D, flue: float) -> void:
		# Brake-formed canopy. Return lips enclose angled baffles, a light
		# strip and grease channel. A banded flue meets the ceiling sleeve.
		_iron.push(xf)
		const BONE := "pbr_metal_painted_beige@aged"
		var lower := [Vector3(-.446,1.94,-.371), Vector3(.446,1.94,-.371),
			Vector3(.446,1.94,.399), Vector3(-.446,1.94,.399)]
		var upper := [Vector3(-.272,2.23,-.341), Vector3(.100,2.23,-.341),
			Vector3(.100,2.23,.031), Vector3(-.272,2.23,.031)]
		for i in 4:
			var out: Vector3 = (lower[i]+lower[i-1])*.5 - Vector3(0,1.94,.014)
			_iron.quad(BONE, lower[i-1], lower[i], upper[i], upper[i-1], out.normalized())
			_iron.tube(TRIM, lower[i], upper[i], .006, .006, 12)
		_iron.box(DARK, Vector3(0,1.916,.009), Vector3(.875,.066,.756), .006)
		_iron.box(TRIM, Vector3(0,1.888,.387), Vector3(.905,.126,.043), .008)
		_iron.box(BONE, Vector3(0,1.895,.409), Vector3(.766,.097,.01), .003)
		for i in range(3):
			_iron.box(BLACK, Vector3(.207+i*.053,1.892,.419), Vector3(.037,.05,.016), .003)
		for side: int in [-1, 1]:
			_iron.box(TRIM, Vector3(.436*side,1.888,-.003), Vector3(.026,.126,.747), .004)
			for y: float in [1.86, 1.918]:
				_iron.cyl(DARK, Vector3(.426*side,y,.410), .005, .004, 12, Vector3.BACK)
		for i in 13:
			_iron.box(TRIM, Vector3(0,1.856,-.3+i*.038), Vector3(.806,.029,.026),
				.003, Vector3(34,0,0))
		_iron.box("light_warm", Vector3(0,1.86,.281), Vector3(.65,.052,.084), .01)
		var duct := Vector3(-.086,0,-.155)
		_iron.box(TRIM, duct+Vector3.UP*2.236, Vector3(.392,.047,.392), .005)
		_iron.tube(TRIM, duct+Vector3.UP*2.249, duct+Vector3.UP*flue, .156, .156, 32)
		for y: float in [2.292, 2.978, 3.666, flue-.023]:
			if y > flue:
				continue
			_iron.cyl(DARK, duct+Vector3.UP*y, .164, .037, 32)
			_iron.cyl(TRIM, duct+Vector3.UP*y, .166, .023, 32)
			_iron.box(DARK, duct+Vector3(0,y,-.182), Vector3(.054,.043,.072), .004)
		_iron.pop()
		_solid(body, xf, Vector3(0,2.01,0), Vector3(.899,.36,.768))
		var light := SpotLight3D.new()
		light.position = xf * Vector3(0,1.822,.281)
		light.rotation.x = -PI*.5
		light.light_color = Color("ffefd5")
		light.light_energy = .55
		light.spot_angle = 54.0
		light.spot_range = 1.46
		light.distance_fade_enabled = true
		light.distance_fade_begin = 14.0
		_root.add_child(light)
