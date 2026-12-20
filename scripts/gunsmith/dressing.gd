extends RefCounted
## 834 mm laminated top on a folded enamel cabinet.

const HINGE := Vector3(.45,1.48,-.04)
static var shade: ArrayMesh

static func _shade() -> ArrayMesh:
	var m := MeshKit.new()
	m.push_at(-HINGE)
	m.tube("steel_dark",HINGE,Vector3(.44,1.39,-.04),.042,.053,32)
	m.tube("metal_blue",Vector3(.44,1.39,-.04),Vector3(.44,1.28,-.04),.053,.129,36)
	m.tube("light_warm",Vector3(.44,1.281,-.04),Vector3(.44,1.278,-.04),.121,-1,36)
	m.tube("steel",Vector3(.44,1.284,-.04),Vector3(.44,1.28,-.04),.13,-1,36)
	m.pop()
	return m.build()

static func install(root: Node3D, tier: int) -> void:
	if not shade:
		shade = _shade()
	var lamp := MeshInstance3D.new()
	lamp.name = "TaskLamp"
	lamp.mesh = shade
	lamp.position = HINGE
	lamp.rotation.z = Profile.gunsmith.get("tilt",-.28)
	root.add_child(lamp)
	if tier >= 2:
		var screen := Label3D.new()
		screen.text = "BKR    /    SIM   0%d\n----------------\nRANGE      READY\nLINK       LOCAL" % tier
		screen.position = Vector3(-.66,1.35,-.255)
		screen.font_size = 32
		screen.pixel_size = .00115
		screen.outline_size = 0
		screen.modulate = Color("a8c7ab")
		root.add_child(screen)
	var light := OmniLight3D.new()
	light.position = Vector3(.43,1.22,-.03) - HINGE
	light.light_color = Color("ffdcad")
	light.light_energy = .62
	light.omni_range = 1.24
	lamp.add_child(light)

static func kit(m: MeshKit, tier: int) -> void:
	for i in 6:
		m.box("wood",Vector3(0,.802,-.375+i*.15),Vector3(2.04,.064,.149),.003)
	m.box("steel",Vector3(0,.804,.449),Vector3(2.039,.043,.005),.001)
	for i in 16:
		m.cyl("steel_dark",Vector3(-.96+i*.128,.804,.453),.005,.004,12,Vector3.BACK)
	for side in [-1,1]:
		var x: float = side*.69
		m.box("steel_dark",Vector3(x,.393,-.02),Vector3(.55,.746,.736),.009)
		m.box("metal_blue",Vector3(x,.408,.361),Vector3(.536,.689,.024),.004)
		for j in 6:
			m.box("steel_dark",Vector3(x,.66-j*.021,.375),Vector3(.28,.009,.007),.002)
		for y in [.14,.64]:
			m.cyl("steel",Vector3(side*.953,y,.369),.009,.076,16)
		m.box("steel",Vector3(side*.506,.44,.39),Vector3(.024,.135,.036),.005)
		m.box("steel_dark",Vector3(side*.96,1.21,-.412),Vector3(.045,.84,.05),.004)
	m.box("steel_dark",Vector3(0,1.618,-.412),Vector3(1.96,.04,.05),.004)
	m.box("plywood",Vector3(0,1.218,-.412),Vector3(1.88,.765,.03),.004)
	for i in 37:
		for j in 14:
			var pt := Vector3(-.9+i*.05,.89+j*.05,-.396)
			m.quad("steel_dark",pt+Vector3(-.004,-.004,0),pt+Vector3(.004,-.004,0),pt+Vector3(.004,.004,0),pt+Vector3(-.004,.004,0),Vector3.BACK)
	# Driver rail, staggered handles, ground tips.
	m.box("steel",Vector3(-.068,1.366,-.356),Vector3(.49,.024,.067),.003)
	for j in 8:
		var x := -.275+.06*j
		m.cyl("steel",Vector3(x,1.301,-.352),.004,.189-j*.008,14)
		m.cyl("steel_dark",Vector3(x,1.39,-.352),.014,.035,18)
		m.tube("metal_red" if j<4 else "polymer",Vector3(x,1.402,-.352),Vector3(x,1.512,-.352),.016,.021,20)
		m.cyl("steel_dark",Vector3(x,1.516,-.352),.02,.008,20)
	if tier == 1:
		for i in 6:
			var x := -.87+i*.08
			var y := 1.276+i*.023
			m.box("steel",Vector3(x,y,-.36),Vector3(.019,(1.51-y)*2,.009),.003)
			m.cyl("steel",Vector3(x,1.505,-.36),.029,.012,24,Vector3.BACK)
			m.cyl("steel_dark",Vector3(x,1.505,-.353),.018,.003,6,Vector3.BACK)
			m.cyl("brass",Vector3(x,1.505,-.34),.007,.024,16,Vector3.BACK)
			m.box("steel",Vector3(x,2*y-1.51,-.36),Vector3(.042,.022,.009),.003)
	# Service slips pinned clear of the driver rail.
	for j in 3:
		var x := .32+j*.201
		m.box("cardboard",Vector3(x,1.331,-.39),Vector3(.184,.265,.003),.001)
		m.cyl("metal_red",Vector3(x,1.45,-.385),.008,.009,12,Vector3.BACK)
		for i in 11:
			m.box("steel_dark",Vector3(x-.01,1.419-i*.019,-.388),Vector3(.11+(i%3)*.012,.002 if i else .012,.001))
	# Clamp body, opposed jaws and sliding tommy bar.
	m.cyl("steel_dark",Vector3(-.799,.856,.064),.122,.042,32)
	m.box("metal_blue",Vector3(-.799,.911,.084),Vector3(.114,.091,.306),.012)
	for z in [-.03,.151]:
		m.box("metal_blue",Vector3(-.799,.965,z),Vector3(.178,.114,.065),.008)
		m.box("steel",Vector3(-.799,1.018,z),Vector3(.192,.032,.068),.002)
	m.cyl("steel",Vector3(-.799,.914,.271),.017,.145,24,Vector3.BACK)
	m.cyl("steel",Vector3(-.799,.914,.33),.007,.24,16,Vector3.RIGHT)
	for x in [-.92,-.678]:
		m.sphere("steel_dark",Vector3(x,.914,.33),Vector3.ONE*.014,2)
	# Worn lip and measuring ticks along the front of the rubber pad.
	var rng := RandomNumberGenerator.new()
	rng.seed = 508
	for i in 98:
		var x := rng.randf_range(-.57,.57)
		m.box("wood_dark",Vector3(x,.8342,rng.randf_range(.315,.42)),Vector3(rng.randf_range(.006,.046),.0003,.0009),0,Vector3(0,rng.randf_range(-22,22),0))
	for i in 111:
		var depth := .019 if i%10==0 else (.012 if i%5==0 else .006)
		m.box("steel",Vector3(-.55+i*.01,.8442,.276-depth*.5),Vector3(.0008,.0003,depth))
	m.box("polymer",Vector3(0,.839,.02),Vector3(1.21,.01,.54),.003)
	# Rolled cabinet between the drums, recessed pulls and bright fasteners.
	m.box("steel_dark",Vector3(0,.381,.012),Vector3(.82,.72,.61),.008)
	for i in 5:
		var y := .1 + i*.14
		m.box("metal_blue",Vector3(0,y,.324),Vector3(.794,.132,.032),.004)
		m.box("steel_dark",Vector3(0,y+.026,.343),Vector3(.58,.046,.007),.002)
		m.box("steel",Vector3(0,y+.046,.354),Vector3(.58,.009,.028),.002)
		m.box("cardboard",Vector3(-.34,y+.02,.341),Vector3(.07,.03,.003),.001)
		for x in [-.38,.38]:
			m.tube("steel", Vector3(x,y,.338),Vector3(x,y,.344),.004,-1,12)
	# Paired spring arms and pivot pins.
	var joints := [Vector3(.86,.88,-.18),Vector3(.93,1.21,-.15),Vector3(.45,1.48,-.04)]
	m.tube("steel_dark",Vector3(.86,.834,-.18),joints[0],.099,.073,32)
	for i in 3:
		var at: Vector3 = joints[i]
		m.tube("steel",at-Vector3.BACK*.034,at+Vector3.BACK*.034,.019,-1,20)
		if i:
			for z in [-.023,.023]:
				var off := Vector3(0,0,z)
				m.tube("steel_dark",joints[i-1]+off,at+off,.011,-1,14)
	# Slotted tray, capped oil bottles and sockets.
	m.box("steel_dark",Vector3(.79,.845,.14),Vector3(.35,.018,.29),.004)
	for j in 5:
		var x := .622 + .084*j
		m.box("steel",Vector3(x,.874,.14),Vector3(.005,.05,.29),.001)
		if j < 3:
			var p := Vector3(x+.042,.854,.05)
			m.tube("polymer",p,p+Vector3.UP*.133,.033,.029,20)
			m.tube("cardboard",p+Vector3.UP*.036,p+Vector3.UP*.106,.0325,.0305,20)
			m.tube("metal_red",p+Vector3.UP*.133,p+Vector3.UP*.16,.016,-1,18)
			for k in 3:
				var q := p+Vector3.BACK*(.078+.045*k)
				m.tube("steel",q,q+Vector3.UP*.036,.018,-1,16)
				m.tube("steel_dark",q+Vector3.UP*.036,q+Vector3.UP*.037,.012,-1,6)
	if tier >= 2:
		m.box("steel_dark",Vector3(-.66,1.35,-.301),Vector3(.56,.34,.067),.013)
		m.box("polymer",Vector3(-.66,1.35,-.264),Vector3(.51,.289,.01),.004)
		for i in 6:
			m.box("light_warm",Vector3(-.86+i*.042,1.193,-.264),Vector3(.02,.006,.008),.002)
	if tier >= 3:
		for i in 2:
			var y := .97+i*.144
			m.box("steel",Vector3(-.16,y,-.287),Vector3(.88,.012,.17),.003)
			for j in 9:
				m.box("metal_blue" if j%3 else "metal_red",Vector3(-.546+j*.096,y+.053,-.288),Vector3(.091,.092,.163),.005)
				m.box("cardboard",Vector3(-.546+j*.096,y+.05,-.205),Vector3(.063,.03,.004),.001)

static func stand(gun: ItemStack) -> Node3D:
	var model := WeaponModels.build_stack(gun)
	model.basis = Basis(Vector3.RIGHT,-PI*.5) * Basis(Vector3.UP,-PI*.5)
	var box := ItemModels.visual_bounds(model)
	model.position = Vector3(0,.846,.02) - box.get_center() + Vector3.UP*box.size.y*.5
	return model
