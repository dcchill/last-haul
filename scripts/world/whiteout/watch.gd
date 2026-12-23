extends AnimatableBody3D
## One raid-local encounter prop. Housing, rotor guards and replaceable
## faceplates use the same finish kit as the lift and exchange.
var style := ""
var intact := true
var power := true
var anchor := Vector3.ZERO
var lights := []
var rotors := []
var condition := 0
var cycle := 0.0
var health := 65.0
var feed: Camera3D

func assemble(at: Vector3, type: String, supplied: bool) -> void:
	anchor = at
	sync_to_physics = false
	position = at
	power = supplied
	style = type
	if style in ["SD-4", "Rover", "Turret"]:
		add_to_group("autonomous_machine")
	collision_mask = 0
	set_meta("surface","metal")
	var shape := Vector3(.72,.49,1.02) if style=="SD-4" else Vector3(.5,.52,.62)
	Zone.add_boxes(self,[[Vector3.ZERO,shape]],Transform3D.IDENTITY)
	if DisplayServer.get_name()=="headless":
		return
	var m := MeshKit.new()
	if style=="SD-4":
		_airframe(m)
	else:
		m.cyl("steel_dark",Vector3(0,.26,0),.27,.13,16)
		m.cyl("metal_galv",Vector3(0,.15,0),.164,.16,18)
		m.box("metal_grey",Vector3.ZERO,Vector3(.48,.24,.57),.049)
		m.box("paint_orange",Vector3(0,.095,-.12),Vector3(.49,.06,.27),.012)
		if style=="Turret":
			m.box("steel_dark",Vector3(0,-.16,.01),Vector3(.57,.2,.51),.036)
			for i in 6:
				m.box("metal_grey",Vector3(0,-.16,.21-.051*i),Vector3(.59,.144,.017))
		m.cyl("rubber",Vector3(0,-.02,-.294),.102,.12,14,Vector3.BACK)
		m.cyl("glass_blue",Vector3(0,-.02,-.363),.071,.024,14,Vector3.BACK)
	if style=="Rover":
		m.box("steel_dark",Vector3(0,-.18,0),Vector3(.58,.23,.74),.032)
		m.box("metal_grey",Vector3(0,-.07,.13),Vector3(.52,.12,.42),.018)
		m.cyl("steel_dark",Vector3(0,.325,0),.19,.026,24)
		m.cyl("glass_blue",Vector3(0,.344,0),.143,.022,24)
		m.cyl("steel_dark",Vector3(0,.36,0),.159,.013,24)
		for i in 7:
			m.box("steel_dark",Vector3((i-3)*.044,-.168,-.374),Vector3(.028,.094,.012),.003)
		for side in [-1,1]:
			m.cyl("metal_galv",Vector3(side*.204,-.17,-.381),.043,.026,16,Vector3.BACK)
			m.cyl("glass_blue",Vector3(side*.204,-.17,-.397),.031,.019,16,Vector3.BACK)
			for j in 6:
				m.box("steel_dark",Vector3(side*.245,.012,.02+j*.041),Vector3(.014,.082,.022),.002)
		for side in [-1,1]:
			for axle in [-.25,.25]:
				var hub := Vector3(.31*side,-.254,axle)
				m.cyl("rubber",hub,.202,.12,24,Vector3.RIGHT)
				m.cyl("steel_dark",hub,.135,.132,20,Vector3.RIGHT)
				m.cyl("metal_galv",hub,.076,.14,16,Vector3.RIGHT)
				for j in 16:
					var angle := TAU*j/16
					m.box("rubber",hub+Vector3.UP.rotated(Vector3.RIGHT,angle)*.201,Vector3(.112,.015,.038),.004,Vector3(rad_to_deg(angle),0,0))
	add_child(m.build_instance())
	for mat in ["light_cool","light_amber","light_red"]:
		var led := MeshKit.new()
		for dir in [-1,1]:
			var p := Vector3(dir*.27,-.113,-.489) if style=="SD-4" else Vector3(dir*.17,-.025,-.29)
			led.box(mat,p,Vector3(.058,.091,.018),.005)
		var lamp := led.build_instance(false)
		add_child(lamp)
		lights.append(lamp)
	display(0)

func _airframe(m: MeshKit) -> void:
	m.box("steel_dark",Vector3(0,-.053,0),Vector3(.57,.246,.99),.068)
	m.box("metal_grey",Vector3(0,.077,0),Vector3(.664,.239,.976),.066)
	m.box("paint_orange",Vector3(.182,.09,-.008),Vector3(.163,.24,.998),.047)
	m.box("steel_dark",Vector3(0,.193,.03),Vector3(.24,.029,.82),.009)
	for s in [-1,1]:
		m.tube("steel_dark",Vector3(s*.24,.16,.31),Vector3(s*.24,.38,.31),.013,.009)
		for j in 5:
			m.box("rubber",Vector3(s*.334,.055,.16+j*.04),Vector3(.019,.086,.021))
		for e in [-1,1]:
			var hub := Vector3(.697*s,.07,.593*e)
			m.tube("steel_dark",Vector3(s*.26,-.042,e*.248),hub,.092,.055,8)
			m.tube("metal_galv",Vector3(s*.23,-.136,e*.24),Vector3(s*.295,-.386,e*.365),.029,.016)
			m.cyl("steel_dark",hub,.079,.198,14)
			m.cyl("light_amber",hub-Vector3.UP*.105,.036,.019,10)
			for i in 24:
				var p := hub+Vector3(.287,0,0).rotated(Vector3.UP,TAU*i/24)
				var turn := Vector3(0,i*15,0)
				m.box("steel_dark",p,Vector3(.026,.083,.079),0,turn)
				m.box("metal_galv",p+Vector3.UP*.042,Vector3(.027,.009,.08),0,turn)
			var fan := MeshKit.new()
			for i in 3:
				fan.box("rubber",Vector3(.146,0,0).rotated(Vector3.UP,TAU*i/3),Vector3(.218,.017,.043),.006,Vector3(8,i*120,0))
			var rotor := fan.build_instance(false)
			rotor.position = hub
			add_child(rotor)
			rotors.append(rotor)
	m.box("steel_dark",Vector3(0,-.22,-.385),Vector3(.273,.231,.224),.023)
	for x: float in [-.06,.06]:
		for y: float in [-.266,-.169]:
			m.cyl("rubber",Vector3(x,y,-.51),.049,.048,14,Vector3.BACK)
			m.cyl("glass_blue",Vector3(x,y,-.537),.036,.011,14,Vector3.BACK)
	var builder := preload("res://scripts/world/whiteout/structure.gd").new(self)
	builder.label_at("SD–4",Vector3(-.336,.058,-.156),-PI*.5,.077,22)

func display(stage: int) -> void:
	condition = stage
	var lamp := 0 if stage in [0,4] else (1 if stage==1 else 2)
	for j in lights.size():
		lights[j].visible = intact and power and j==lamp

func live() -> bool:
	return power and intact

func patrol(dt: float) -> void:
	if style!="SD-4" or not live():
		return
	cycle += dt
	var t := cycle*.27
	position = anchor+Vector3(6.1*sin(t),sin(4.0*t)*.18,2.6*cos(t))
	rotation = Vector3(.018*sin(t),atan2(-6.1*cos(t),2.6*sin(t)),.07*sin(t))
	for j in rotors.size():
		rotors[j].rotate_y(dt*(58 if j in [0,3] else -58))

func apply_ballistic(info: DamageInfo) -> void:
	if not intact:
		return
	health -= info.amount
	if health>0:
		return
	intact = false
	if is_in_group("autonomous_machine"):
		remove_from_group("autonomous_machine")
	display(0)
	Sfx.play_at("extract_beep",global_position,-8,12)
	if style=="SD-4":
		collision_layer = 0
		var fall := create_tween().set_parallel()
		fall.tween_property(self,"position:y",float(get_meta("floor",0.0))+.33,.84).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		fall.tween_property(self,"rotation:z",.37,.84)
