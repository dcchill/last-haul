extends "res://scripts/world/badlands/bend_building.gd"
## Travelling airframe shade on twin bogie rails. Wind ties brace the first
## and last bays. The front and back edges stay clear for a tow tractor.
const CANVAS := "pbr_fabric_tan@weathered"
const HEM := "pbr_fabric_olive@aged"
const FLIGHT := preload("res://scripts/world/badlands/duty_flight.gd")

func _point(t: float,z: float,edge: float) -> Vector3:
	var a := (t-.5)*2.37
	return Vector3((12.64+edge)*sin(a),.73+(8.676+edge)*cos(a),z)

func _span(z: float,index: int) -> void:
	var a := _point(0,z,0)
	var b := _point(0,z,-.369)
	for j in 42:
		var u := _point((j+1)/42.,z,0)
		var v := _point((j+1)/42.,z,-.369)
		m.tube(GALV,a,u,.075,.075,12)
		m.tube(IRON,b,v,.051,.051,12)
		m.tube(GREY,b if j%2==0 else a,u if j%2==0 else v,.023)
		if j%6==0 and index<6:
			m.tube(GALV,a,a+Vector3.BACK*3.2,.054,.054,12)
		if index==0:
			var v1 := Vector3((a.x+u.x)*.5,(a.y+u.y)*.5+.036,0.)
			solid(v1,Vector3(a.distance_to(u)+.048,.146,19.29),Vector3(0,0,rad_to_deg(atan2(u.y-a.y,u.x-a.x))))
		if index<6:
			for k in 4:
				var l := .8*k
				var left := Vector3(0,.088-.086*sin(k*PI*.25),l)
				var right := Vector3(0,.088-.086*sin((k+1)*PI*.25),l+.8)
				for side: float in SIDES:
					m.quad(CANVAS,a+left,u+left,u+right,a+right,Vector3.UP*side)
		for s: float in SIDES:
			var lip := Vector3(0,.096,s*.083)
			m.quad(HEM,a+lip,u+lip,u+lip-Vector3.BACK*.094,a+lip-Vector3.BACK*.094,Vector3.UP)
		a = u
		b = v
	for s: float in SIDES:
		var x := 11.708*s
		var p := Vector3(x,0,z)
		m.box(GALV,p+Vector3.UP*.426,Vector3(.372,.304,.932),.013)
		for k: float in SIDES:
			m.cyl(IRON,p+Vector3(0,.242,.32*k),.151,.171,20,Vector3.RIGHT)
			m.cyl(GALV,p+Vector3(.093*s,.242,.32*k),.069,.061,16,Vector3.RIGHT)
			m.tube(IRON,p+Vector3(0,.572,k*.271),p+Vector3(0,1.137,0),.046)
		m.tube(GREY,p+Vector3.UP*.577,p+Vector3.UP*4.073,.112,.103,18)
		m.tube(GREY,p+Vector3.UP*2.014,p+Vector3(-.382*s,3.919,0),.05)
		m.cyl(OCHRE,p+Vector3.UP*1.518,.115,.406,18)
		solid(p+Vector3.UP*2,Vector3(.247,4.,.261))
		solid(p+Vector3.UP*.313,Vector3(.382,.619,.938))
		if index in [0,5]:
			for k in [0,1]:
				m.tube(IRON,p+Vector3(0,.619,3.2*k),p+Vector3(0,3.892,3.2*(1-k)),.024)
			solid(p+Vector3(0,2.013,1.6),Vector3(.078,3.6,3.17))

func build(plan: Dictionary) -> void:
	begin(plan)
	footprint = Rect2(-12,-10.,24,20)
	for j in 7:
		_span(-9.6+3.2*j,j)
	for s: float in SIDES:
		for z in [-8.64,-5.76,-2.88,0.,2.88,5.76,8.64]:
			var x := 11.689*s
			panel(CONCRETE,Vector3(x,.044,z),Vector3(.436,.115,2.88),.004)
			m.box(IRON,Vector3(x,.11,z),Vector3(.122,.044,2.878))
			m.box(WHITE,Vector3(x-.723*s,.017,z),Vector3(.088,.01,2.863))
		for z in [-11.763,11.763]:
			var p := Vector3(11.689*s,.044,z)
			panel(CONCRETE,p,Vector3(.436,.115,3.432))
			m.box(IRON,p+Vector3.UP*.065,Vector3(.122,.044,3.426))
			panel(OCHRE,p+Vector3(0,.186,signf(z)*1.593),Vector3(.368,.291,.306),.008)
		for z in [-6.4,0.,6.4]:
			var p := Vector3(s*5.496,7.947,z)
			m.cyl(IRON,p+Vector3.UP*.349,.024,.701,12)
			m.box(GREY,p,Vector3(1.7,.143,.383),.006)
			m.box("light_office",p-Vector3.UP*.09,Vector3(1.632,.057,.34),.009)
	for x in [-9.613,9.613]:
		m.box(GREEN,Vector3(x,5.674,9.713),Vector3(1.339,.439,.114),.008)
		stencil(Vector3(x,5.673,9.775),"TOW    24",.199)
		for dx in [-.475,.475]:
			m.cyl(GALV,Vector3(x+dx,6.077,9.633),.019,.636,12)
	light(Vector3(0,7.31,.79),3.16,11.89)
	m.box(GREEN,Vector3(0,8.517,9.66),Vector3(4.364,.798,.149),.007)
	stencil(Vector3(0,8.552,9.741),"DISPATCH    24",.427)
	for s: float in SIDES:
		m.box(IRON,Vector3(s*1.55,8.858,9.601),Vector3(.076,.962,.139))
	var aircraft := FLIGHT.new()
	aircraft.room = self
	aircraft.m = m
	for row: Array in layout.furniture:
		m.push_at(Vector3(row[1],.011,row[2]),Vector3(0,row[3],0))
		match row[0]:
			"freighter":
				aircraft._plane(24)
				aircraft._markings()
				aircraft._power_line()
			"stairs": aircraft._steps()
			"power": aircraft._cart()
			"nacelle": aircraft._engine(true)
			_: fitting(row[0],m.xform)
		m.pop()
	close_shell({CANVAS:"c1b59a",HEM:"645f52",GREY:"746e60"})
	for visual: VisualInstance3D in find_children("*","VisualInstance3D",true,false):
		visual.layers |= 512
	for lamp: Light3D in find_children("*","Light3D",true,false):
		lamp.light_cull_mask = 512
		lamp.shadow_caster_mask = 512
