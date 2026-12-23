extends RefCounted
## The plan installed by a raid must pass even when the GIS toolchain isn't installed.
const Stock := preload("res://scripts/world/environmental_loot.gd")
const Parlor := preload("res://scripts/world/regional/parlor.gd")
var t

func test_regional_seating() -> void:
	var library := Parlor.new()
	for id: String in Parlor.SIZE:
		var bounds := AABB()
		for part: Array in library.parts(id):
			var box: AABB = part[1]*part[0].get_aabb()
			bounds = box if not bounds.has_volume() else bounds.merge(box)
		t.check(bounds.size.distance_to(Parlor.SIZE[id])<.002,id+" finished dimensions")
		t.check(bounds.get_center().distance_to(Vector3.UP*bounds.size.y*.5)<.002,id+" floor pivot")
	var plain: Mesh = library.parts(Parlor.SETTEE)[0][0]
	var original: Color = plain.surface_get_material(0).albedo_color
	var red: Mesh = library.parts(Parlor.SETTEE,"bf6658")[0][0]
	t.check(red!=plain and red.surface_get_material(0).albedo_color!=original,"separate upholstery")
	t.eq(plain.surface_get_material(0).albedo_color,original,"source material unchanged")
	t.eq(library.parts(Parlor.SETTEE,"bf6658")[0][0],red,"instances share a finish")

func test_coffee_table_supports() -> void:
	# Check actual faces under the radio, paperback and mug. Outer bounds
	# alone cannot detect a sunken top or an open frame under a prop.
	var library := Parlor.new()
	for id: String in [Parlor.WALNUT,Parlor.PAINTED,Parlor.INLAY]:
		var part: Array = library.parts(id)[0]
		var xf: Transform3D = part[1]
		var faces: PackedVector3Array = xf*part[0].get_faces()
		for point: Vector2 in [Vector2(-.16,-.117),Vector2(-.18,0),Vector2(.36,.08)]:
			var origin := Vector3(point.x,.6,point.y)
			var top := 0.
			for i in range(0,faces.size(),3):
				var hit = Geometry3D.ray_intersects_triangle(origin,Vector3.DOWN,faces[i],faces[i+1],faces[i+2])
				if hit!=null:
					top = maxf(top,hit.y)
			t.check(absf(top-.426)<.001,"%s tabletop at %s" % [id,point])

func test_regional_furniture_body() -> void:
	var building := MapBuilding.new()
	var pose := Transform3D(Basis(Vector3.UP,PI/3.),Vector3(4.,1.,-7.))
	building.furnish_body("sofa",pose,false)
	t.check(building._bodies.is_empty(),"visual only sofa")
	building.furnish_body("sofa",pose,true)
	t.check(building._kit.is_empty() and building._textured.is_empty(),"no second display mesh")
	var body: StaticBody3D = building._bodies.sofa
	t.eq(body.get_child_count(),1,"one sofa collision")
	t.check(body.get_child(0).transform.basis.is_equal_approx(pose.basis),"sofa orientation")
	t.eq(body.get_meta("surface"),Props.entry("sofa").info.surface,"sofa impact material")
	building.free()

func test_installed_storage_contract() -> void:
	var land: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/terrain/river_bend.json"))
	var homes := 0
	for group in ["buildings","blocks"]:
		for key: String in land[group]:
			if key in ["shade","custody"]:
				continue
			var p: Dictionary = land[group][key]
			t.check(Stock.valid_plan(p),key+" has physical storage")
			t.check(not p.containers.has("stores"),key+" has no duplicate allocation")
			if group=="blocks":
				t.check(p.has_all(["family","role","use","site","rooms","walls","paths","bays","stock"]),key+" has a building program")
				if p.family=="house":
					homes += 1
	t.check(homes>=102,"retained occupied dwellings")
	var plan: Dictionary = land.blocks.block_164.duplicate(true)
	var initial: Array = plan.searches.duplicate(true)
	plan.searches = [initial[0]]
	t.check(not Stock.valid_plan(plan),"reject one generic holder")
	plan.searches = initial.duplicate(true)
	plan.searches.append(initial[0])
	t.check(not Stock.valid_plan(plan),"reject duplicated fixture")
	plan.searches = initial.duplicate(true)
	plan.searches[0].role = "misc"
	t.check(not Stock.valid_plan(plan),"reject unknown room role")
	plan.searches = initial.duplicate(true)
	plan.furniture[int(initial[0].index)][0] = "duffel_bag"
	t.check(not Stock.valid_plan(plan),"reject portable replacement")
	t.eq(Stock.purpose("val_antibiotics"),"health","medical supplies go to health fixtures")
	t.eq(Stock.purpose("book_fieldcraft_1"),"personal","books belong in household storage")
