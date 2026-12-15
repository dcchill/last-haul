extends RefCounted
## Common horizontal exchanger skid. Local +Z is the inspection aisle.
const Shop := preload("res://scripts/world/whiteout/fabrication.gd")
const DARK := "steel_dark"
const GREY := "metal_grey"
const EDGE := "metal_galv"
const ORANGE := "paint_orange"
const Z := Vector3.BACK
var shell := MeshKit.new()
var trim := MeshKit.new()

func install(builder, skids: Array[Transform3D]) -> void:
	_barrel()
	_panel()
	for i in skids.size():
		var xf := skids[i]
		var yaw := xf.basis.get_euler().y
		var p := Vector3(1.302,1.78,3.62)
		builder.label_at("HX   /   0%d       RETURN" % (i+1),xf*(p+Vector3(0,.436,.213)),yaw,.041,9)
		builder.label_at("IN      bar                  OUT     bar",xf*(p+Vector3(0,.047,.22)),yaw,.031,6)
		builder.label_at("TREND    06.40",xf*(p+Vector3(-.125,-.057,.234)),yaw,.031,6)
		builder.label_at("RUN          TEST        HOLD       TRIP",xf*(p+Vector3(0,-.2,.219)),yaw,.029,6)
		builder.label_at("EIDOLON   •   HEAT  SERVICES",xf*Vector3(0,.608,3.87),yaw,.062,8)
	for kit in [shell,trim]:
		var mesh: ArrayMesh = kit.build()
		Mats.make_still(mesh)
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = mesh
		batch.instance_count = skids.size()
		for i in skids.size():
			batch.set_instance_transform(i,skids[i])
		var node := MultiMeshInstance3D.new()
		node.name = "Vessels" if kit==shell else "Instruments"
		node.multimesh = batch
		node.visibility_range_end = 113.0 if kit==shell else 44.0
		node.visibility_range_end_margin = 6
		if kit==trim:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		builder.host.add_child(node)

func _barrel() -> void:
	var c := Vector3.UP*2.56
	shell.cyl(EDGE,c,1.418,5.97,48,Z)
	for j in range(-3,4):
		shell.cyl(GREY,c+Z*(j*.92),1.436,.072,48,Z)
		trim.cyl(EDGE,c+Z*(j*.92+.036),1.442,.019,48,Z)
	for s: int in [-1,1]:
		var foot := Vector3(0,.52,s*2.46)
		shell.box(DARK,foot,Vector3(3.23,.28,.8),.053)
		shell.box(ORANGE,foot+Vector3.UP*.15,Vector3(3.09,.067,.77))
		for x: int in [-1,1]:
			shell.box(GREY,foot+Vector3(x*.88,.59,0),Vector3(.26,1.19,.61),.026,Vector3(0,0,-x*32))
			for j in 3:
				trim.cyl(EDGE,foot+Vector3(x*1.42,.19,.23*(j-1)),.074,.135,6)
		shell.box(DARK,foot+Vector3.UP*.41,Vector3(1.77,.61,.51))
		# Rolled flange, inspection cover and dished pressure head.
		var end := c+Z*(s*3)
		Shop.flange(shell,trim,end,Z,1.393,32)
		var p := end+Z*(s*.14)
		var r := 1.38
		for i in 7:
			var a := (i+1)*PI/16
			var q := end+Z*s*(.14+.47*sin(a))
			shell.tube(GREY,p,q,r,1.38*cos(a),48,false)
			r = 1.38*cos(a)
			p = q
		shell.cyl(DARK,p,.31,.077,24,Z)
		shell.cyl(EDGE,p+Z*s*.054,.23,.095,24,Z)
		Shop.flange(shell,trim,p+Z*s*.104,Z,.21,8)
		shell.cyl(GREY,p+Z*s*.134,.195,.022,20,Z)
		# Two separate upper nozzles, non-intersecting supply and return.
		var neck := Vector3(.54*s,3.79,1.47*s)
		var top := 4.65 if s>0 else 5.9
		Shop.line(shell,ORANGE,[neck,Vector3(neck.x,top,neck.z),Vector3(neck.x,top,-5.91)],.278,16)
		Shop.flange(shell,trim,neck+Vector3.UP*.23,Vector3.UP,.279,10)
		shell.cyl(EDGE,Vector3(neck.x,top,-4.02),.309,.126,18,Z)
		for z in [-1.61,1.6]:
			var pos := Vector3(s*1.36,1.17,z)
			shell.box(DARK,pos,Vector3(.1,1.52,.1))
		shell.tube(GREY,Vector3(s*1.36,1.61,-3.16),Vector3(s*1.36,1.61,3.16),.109,-1,12)
	for x: float in [-.62,.62]:
		var p := Vector3(x,2.56,3.48)
		var q := Vector3(x,1.12,3.64)
		Shop.line(shell,ORANGE,[p,p+Z*.26,Vector3(x,1.12,3.74),q-Z*1.44],.142,16)
		Shop.flange(shell,trim,Vector3(x,1.82,3.74),Vector3.UP,.143,8)
		_wheel(Vector3(x,2.25,3.74))
	shell.box(DARK,Vector3(0,.61,3.825),Vector3(1.04,.156,.073),.018)
	for s: int in [-1,1]:
		shell.box(GREY,Vector3(.42*s,.51,3.79),Vector3(.076,.26,.088))
		shell.box(EDGE,Vector3(1.31*s,.79,0),Vector3(.36,.077,6.36))
		Shop.line(trim,EDGE,[Vector3(.83*s,3.56,3.21),Vector3(.83*s,3.56,3.69),Vector3(1.31*s,3.56,3.69),Vector3(1.31*s,2.24,3.69)],.035,12)
		trim.box(GREY,Vector3(s*1.31,2.755,3.39),Vector3(.167,.11,.66),.013)
	trim.box(GREY,Vector3(-1.31,2.19,3.57),Vector3(.22,.26,.36),.025)
	trim.cyl(ORANGE,Vector3(-1.31,2.19,3.766),.077,.11,14,Z)
	# Fasteners face the aisle. Service stripes stop at the saddle flanges.
	for s in [-1,1]:
		shell.box(DARK,Vector3(1.29*s,1.18,0),Vector3(.28,.47,4.26),.028)
		for j in 9:
			trim.box(ORANGE,Vector3(1.435*s,1.18,-1.83+j*.45),Vector3(.015,.44,.14),0,Vector3(24,0,0))

func _wheel(p: Vector3) -> void:
	shell.cyl(DARK,p,.18,.29,14)
	shell.cyl(EDGE,p+Z*.18,.071,.28,10,Z)
	for j in 20:
		var a := j*TAU/20
		var b := (j+1)*TAU/20
		var u := p+Z*.27+Vector3(cos(a),sin(a),0)*.217
		var v := p+Z*.27+Vector3(cos(b),sin(b),0)*.217
		trim.tube("medical_red",u,v,.024,-1,7,false)
		if j%5==0:
			trim.tube(GREY,p+Z*.27,u,.015,-1,6)

func _panel() -> void:
	var p := Vector3(1.302,1.78,3.62)
	shell.box(DARK,p-Vector3.UP*.65,Vector3(.092,1.46,.12))
	shell.box(GREY,p,Vector3(.78,1.06,.32),.047)
	shell.box(DARK,p+Z*.17,Vector3(.69,.96,.067),.02)
	shell.box(EDGE,p+Vector3(0,.52,.08),Vector3(.819,.06,.62),.022)
	for s: int in [-1,1]:
		var dial := p+Vector3(.166*s,.24,.215)
		shell.cyl(EDGE,dial,.143,.059,28,Z)
		trim.cyl("paper",dial+Z*.032,.116,.01,28,Z)
		for j in 13:
			var v := Vector3(-cos(j*.33-.43),sin(j*.33-.43),0)
			trim.tube(DARK,dial+v*.081+Z*.046,dial+v*.107+Z*.046,.005,-1,5)
		trim.tube("medical_red",dial+Z*.058,dial+Vector3(s*.062,.069,.058),.009,.006,6)
		trim.cyl(DARK,dial+Z*.061,.015,.01,12,Z)
		for y in [-.432,.43]:
			trim.cyl(EDGE,p+Vector3(s*.298,y,.204),.018,.021,6,Z)
	shell.box(GREY,p+Vector3(0,-.072,.208),Vector3(.583,.172,.024),.009)
	shell.box("screen_off",p+Vector3(0,-.072,.223),Vector3(.548,.14,.012))
	for i in 6:
		trim.box(GREY,p+Vector3(.044*i+.017,-.07,.232),Vector3(.002,.109,.003))
	var prev := p+Vector3(.006,-.081,.236)
	for i in 24:
		var at := p+Vector3(.018+.01*i,-.067+.016*sin(i*.8)-.042*exp(-.2*(i-15)*(i-15)),.236)
		trim.tube("screen",prev,at,.0034,-1,5)
		prev = at
	for j in 3:
		trim.box("screen",p+Vector3(-.214+j*.072,-.106,.232),Vector3(.047,.007,.004))
	for i in 4:
		var q := p+Vector3(i*.137-.21,-.31,.21)
		trim.cyl(EDGE,q,.056,.028,12,Z)
		trim.cyl(["light_green","rubber","rubber","medical_red"][i],q+Z*.023,.043,.051,12,Z)
		trim.tube("rubber",q+Vector3(0,-.18,-.21),q+Vector3(0,-.62,-.21),.021)
		trim.tube("rubber",q+Vector3(0,-.62,-.21),Vector3(1.32,.96,2.06),.021)
