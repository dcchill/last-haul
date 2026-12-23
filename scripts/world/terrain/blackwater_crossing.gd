extends RefCounted
## Read each surviving span from the authored timber collision. One rail
## on each bridge is missing. Its opening must remain visible and usable.
const FINISH := {
	"wood":"pbr_wood_oak@weathered","wood_dark":"pbr_wood_dark@abandoned",
	"plywood":"pbr_planks_grey@weathered","steel":"pbr_steel_galvanised@rusted",
	"rust":"pbr_steel_dark@aged","wood_floor":"pbr_wood_dark@weathered"
}

static func fit(node: MapMesh) -> void:
	var body := node.get_node("../Body_plank") as StaticBody3D
	var floor_shape := body.get_node("Box0") as CollisionShape3D
	var size: Vector3 = floor_shape.shape.size
	var length := size.x
	var mk := MeshKit.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(node.get_parent().name)
	# Model in the deck's frame so the wood texture follows the bridge.
	var origin := floor_shape.transform.translated(Vector3.UP*.05)
	var count := int(length/.31)
	var pitch := length/count
	for i in count:
		var x := -.5*length+(i+.5)*pitch
		var h := rng.randf_range(.006,.010)
		var board := rng.randf()
		mk.push_at(Vector3(x,h,rng.randf_range(-.032,.032)),Vector3(0,rng.randf_range(-.18,.18),0))
		mk.box("wood" if board>.21 else "plywood" if board<.07 else "wood_floor",Vector3.ZERO,Vector3(pitch-.011,.064,size.z),.006)
		for side in [-1.,1.]:
			for offset in [-.079,.079]:
				mk.cyl("rust",Vector3(offset,.031,side*(size.z*.5-.3)),.012,.005,8)
		mk.pop()
	for side in [-1.,1.]:
		mk.box("wood_dark",Vector3(0,-.153,side*(size.z*.5-.3)),Vector3(length-.09,.24,.18),.009)
	for piece: CollisionShape3D in body.get_children():
		if piece==floor_shape:
			continue
		var span: Vector3 = piece.shape.size
		var xf := origin.affine_inverse()*piece.transform
		mk.push(xf)
		if span.x>1.:
			mk.box("wood",Vector3.ZERO,span-Vector3.RIGHT*.12,.008)
			# Angle cleats let into posts just under each handrail.
			for s in [-1.,1.]:
				var corner := Vector3(s*(span.x*.5-.06),-.045,0.)
				mk.box("steel",corner-Vector3(s*.056,.006,0),Vector3(.112,.012,.087),.003)
				mk.box("steel",corner-Vector3(s*.006,.059,0),Vector3(.012,.118,.087),.003)
				mk.cyl("rust",corner+Vector3(-s*.078,.092,0.),.013,.007,8)
		else:
			mk.box("wood_floor",Vector3.ZERO,span,.007)
			mk.box("wood_dark",Vector3(0,-1.75,0),Vector3(.2,2.9,.2),.016)
			mk.box("steel",Vector3(0,-.365,0),Vector3(.21,.085,.21),.009)
			mk.box("steel",Vector3(0,.502,0),Vector3(.131,.019,.131),.005)
			for z in [-1.,1.]:
				for y in [-.365,.428]:
					var pt := Vector3(0,y,z*(.105 if y<0 else .06))
					var dir: Vector3 = Vector3.BACK*z
					mk.cyl("steel",pt,.028,.007,12,dir)
					mk.cyl("rust",pt+dir*.008,.017,.014,6,dir)
		mk.pop()
	node.transform = body.transform*origin
	var mesh := mk.build()
	mesh.resource_name = "Blackwater_"+String(node.get_parent().name)
	for i in mesh.get_surface_count():
		mesh.surface_set_material(i,PbrLib.get_mat(FINISH[mesh.surface_get_name(i)],PbrLib.Mapping.OBJECT))
	node.mesh = mesh
