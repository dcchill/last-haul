extends RefCounted
## Compare in the part's authored axes. Do not divide by the observed scale.
var canonical := {}

func compare(s: ItemStack, slot: String, meshes: Array, model: Node3D) -> String:
	var frame := model.global_basis if model.is_inside_tree() else model.basis
	if not frame.is_finite() or not (frame.transposed()*frame).is_equal_approx(Basis.IDENTITY) or frame.determinant() < 0:
		return "scaled, sheared or mirrored presentation"
	var item: ItemStack = s.parts[slot]
	var p := WeaponParts.part_of(item)
	var folder := String(p.get("set",p.platform))
	var meta := WeaponModels._module(folder,p.model)
	# Companion leaves have independent pivots. A combined envelope measures
	# their separation on the host, so test the two imports individually.
	if meta.has("companion"):
		if meshes.size()!=2:
			return "missing paired mesh"
		for i in 2:
			var source := String(p.model if i==0 else meta.companion.model)
			var expected := WeaponModels.build_part(folder,source)
			var size := bounds(expected,expected.get_children(),Basis.IDENTITY)
			expected.free()
			if size==Vector3.ZERO or not size.is_equal_approx(bounds(model,[meshes[i]],Basis.IDENTITY)):
				return "companion "+source
		return ""
	var art := String(p.model)
	if s.id=="rifle_galil" and s.parts.has("handguard") and s.parts.has("stock") and s.parts.handguard.id=="part_galil_handguard_modern" and s.parts.stock.id=="part_galil_stock_modern" and slot in ["barrel","grip","muzzle"] and folder=="galil":
		art += "_ace"
	if s.id=="rifle_ak47" and item.id=="part_ak_muzzle_factory" and ["handguard","stock","grip","mount"].all(func(k): return s.parts.has(k) and s.parts[k].id.begins_with("part_ak_zenit_")):
		folder = "attachments"
		art = "ak47/zenit_muzzle_factory"
		meta = WeaponModels._module(folder,art)
	if art!=p.model or item.id=="part_barrel_145":
		var scene := WeaponModels._scene(WeaponModels.MODULE_DIR % [folder,art]+".glb").instantiate()
		var nodes := WeaponModels._sources(scene,meta.nodes)
		if item.id=="part_barrel_145":
			nodes = nodes.filter(func(m): return m.name!="FrontSight")
		var target := bounds(scene,nodes,Basis.IDENTITY)
		scene.free()
		if target==Vector3.ZERO or not target.is_equal_approx(bounds(model,meshes,Basis.IDENTITY)):
			return "variant "+art
		return ""
	var key := item.id+"@"+item.finish
	if not canonical.has(key):
		var loose := WeaponModels.build_part(folder,p.model,p.get("hides",[]),item.finish)
		canonical[key] = bounds(loose,loose.find_children("*","MeshInstance3D",true,false),Basis.IDENTITY)
		loose.free()
	var expected := Basis.IDENTITY
	if slot=="side":
		var row: Dictionary = WeaponParts.Rails.resolve(s.id,s.parts,s.rail_positions).seats.get(slot,{})
		expected = WeaponModels._turn(meta,row.get("seat",Vector3.ZERO),slot).basis
	elif item.id in ["part_vfg_bcm","part_vfg_freeman"] and not WeaponModels._module(s.def().weapon.model,"receiver").is_empty():
		# These two child nodes already have a half turn in the GLB. The
		# loose item merges it into vertices, modular hosts keep the node.
		expected = Basis(Vector3.UP,PI)
	elif slot=="cover" and s.id=="smg_vektor_m45" and item.id=="part_rail_covers":
		expected = Basis(Vector3.RIGHT,.07)
	var actual := bounds(model,meshes,expected)
	var reference: Vector3 = canonical[key]
	if actual == Vector3.ZERO or reference == Vector3.ZERO:
		return "invalid basis or empty geometry"
	if not actual.is_equal_approx(reference) and (actual-reference).abs().length() > .00008:
		return "size "+str(actual)+" expected "+str(reference)
	return ""

func bounds(model: Node3D, meshes: Array, expected: Basis) -> Vector3:
	var box := AABB()
	var inverse := Transform3D(expected.transposed(),Vector3.ZERO)
	for m: MeshInstance3D in meshes:
		var xf := inverse * WeaponModels._relative_xf(m,model)
		if not xf.is_finite() or not xf.basis.is_equal_approx(Basis.IDENTITY):
			return Vector3.ZERO
		var b := xf * m.get_aabb()
		box = box.merge(b) if box.has_surface() else b
	return box.size
