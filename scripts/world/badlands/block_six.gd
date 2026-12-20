extends "res://scripts/world/badlands/bend_building.gd"
## Block Six. Sleeping halls in the west and east gables, meeting in
## the lower recreation wing. Its porch opens onto the north court.
const DUTY := preload("res://scripts/world/badlands/duty.gd")
const HOUSE := preload("res://scripts/world/badlands/domestic.gd")
const DARK := "pbr_wood_dark@aged"
const WALNUT := "pbr_planks_bare@aged"
const WALL := "pbr_brick_repair@weathered"
const CREAM := "pbr_drywall_cream@aged"
const SAGE := "pbr_drywall_green@aged"
const DECK := "pbr_planks_bare@weathered"
const COPPER := "pbr_metal_painted_red@weathered"
const TILE := "pbr_tile_cream@dirty"
const TWILL := "pbr_fabric_olive@aged"
var duty := DUTY.new()
var home := HOUSE.new()

func _plan() -> void:
	for row: Array in layout.parts:
		masonry(row,WALL,CREAM,BLOCK,DARK)
	for wall: Array in layout.walls:
		for gap: Array in wall[6]:
			var w: float = gap[1]
			var h: float = gap[3]-gap[2]
			var outer: bool = wall[5]!=0.
			at_opening(wall,gap)
			if gap[2]>0:
				glazing(w,h,.32,2,1 if h<.88 else 2,GREEN)
				m.box(BLOCK,Vector3(0,-.045,.049),Vector3(w+.231,.126,.512),.009)
				m.box(DARK,Vector3(0,h+.041,.162),Vector3(w+.238,.128,.134),.006)
				for s: float in SIDES:
					m.box(WHITE,Vector3(s*(w*.5+.04),h*.5,.166),Vector3(.079,h,.062),.004)
				if gap[2]<1.1:
					m.cyl(DARK,Vector3(0,h+.086,-.278),.017,w+.354,14,Vector3.RIGHT)
					for s: float in SIDES:
						var at := Vector3(s*(w*.5+.093),h+.096,-.267)
						m.cyl(GALV,at+Vector3.BACK*.043,.019,.147,12,Vector3.BACK)
						var width := .291 if wall[1]>0. else w*.374
						# Pleat depth increases below the sewn heading.
						var top := Vector3.ZERO
						var low := Vector3.ZERO
						for j in 30:
							var r := j/29.
							var x := s*(w*.5+.113-r*width)
							var z := -.295-.041*cos(r*TAU*6.2)
							var u := Vector3(x,h+.064,z)
							var v := Vector3(x-.05*s*r,-.189-.019*sin(r*13.),z+.017*cos(9.*r))
							if j:
								for facing: float in SIDES:
									m.quad(TWILL,top,low,v,u,Vector3.BACK*facing)
								m.tube(WALNUT,low,v,.006)
							top=u
							low=v
			else:
				jamb(w,h,wall[4],DARK)
				var nameplate: String = gap[4]
				if w<1.5:
					var hinge := 1. if nameplate in ["06 A","06 C","wash","service"] else -1.
					pinned(w,h,wall[4],hinge,1. if outer or wall[1]<0 else -1.,GREEN if outer else WALNUT,outer)
				var face := 1. if outer or wall[1]<0 else -1.
				var y := h+.207
				var z := face*(.21 if outer else .12)
				m.box(GREEN,Vector3(0,y,z),Vector3(.84,.198,.044),.006)
				stencil(Vector3(0,y,z+face*.025),"DAY ROOM" if nameplate=="six" else nameplate.to_upper(),.095,"f8eece",180. if face<0 else 0.)
			m.pop()
	for s: float in SIDES:
		var at := Vector3(9.166*s,0,.5)
		panel(BLOCK,at-Vector3.UP*.31,Vector3(8.077,.55,15.416),.012)
		panel(TILE if s>0 else DECK,at-Vector3.UP*.018,Vector3(7.981,.036,15.366))
		panel(CREAM,at+Vector3.UP*2.884,Vector3(7.971,.089,15.334))
		steps(Vector3(s*13.16,0,0),90*s,2.17,2,.146,1.21)
	panel(BLOCK,Vector3(0,-.328,-1.21),Vector3(10.264,.584,11.932),.011)
	panel(DECK,Vector3(0,-.017,-1.203),Vector3(10.351,.034,11.968))
	m.box(TILE,Vector3(.0,.004,-3.871),Vector3(10.46,.01,5.847))
	m.box(CREAM,Vector3(0,2.914,-1.209),Vector3(10.59,.148,11.857))
	steps(Vector3(3.14,0,-7.174),180,2.122,2,.145,1.041)

func _roof() -> void:
	# Gables use raking fascias, a continuous ridge and hung channel.
	for s: float in SIDES:
		m.push_at(Vector3(s*9.155,2.934,.5))
		for end: float in SIDES:
			var z := 7.61*end
			var normal := Vector3.BACK*end
			m.poly(WALL,[Vector3(-4.,0,z),Vector3(4.,0,z),Vector3(0,1.549,z)],normal)
			m.box(DARK,Vector3(0,.012,z),Vector3(8.088,.249,.292),.014)
			m.box(IRON,Vector3(0,.644,z+.049*end),Vector3(1.284,.637,.097),.011)
			for j in 8:
				m.box(WHITE,Vector3(0,.373+j*.078,z+.119*end),Vector3(1.224,.036,.103),0.,Vector3(22*end,0,0))
		for g: float in SIDES:
			var a := rad_to_deg(atan2(1.718,4.497))
			m.push_at(Vector3(2.248*g,.695,0),Vector3(0,0,-a*g))
			panel(GREY,Vector3.ZERO,Vector3(4.841,.16,16.708),.007)
			for k in range(-9,10):
				m.box(DARK,Vector3(0,-.134,k*.883),Vector3(4.819,.106,.076))
			for j in 27:
				m.box(GALV,Vector3(0,.091,(j-13)*.611),Vector3(4.816,.049,.037))
			for side: float in SIDES:
				m.box(GREEN,Vector3(0,-.036,8.36*side),Vector3(4.92,.259,.099),.005)
			m.pop()
			m.box(GREEN,Vector3(4.509*g,-.236,0),Vector3(.171,.201,16.762),.025)
		m.cyl(GREEN,Vector3(0,1.543,0),.127,16.869,12,Vector3.BACK)
		for z in [-7.01,7.04]:
			m.cyl(GALV,Vector3(s*4.125,-1.552,z),.076,3.21,15)
			m.tube(GALV,Vector3(s*4.125,-.115,z),Vector3(s*4.436,-.206,z),.076)
			m.tube(GALV,Vector3(s*4.125,-3.137,z),Vector3(s*4.374,-3.186,z),.076)
		m.pop()
	panel(GREY,Vector3(0,3.041,-1.145),Vector3(10.413,.132,12.719))
	for x in range(-8,9):
		m.box(GALV,Vector3(x*.578,3.129,-1.145),Vector3(.034,.056,12.718))
	# Replacement swamp cooler and insulated duct over the wash wing.
	m.box(GALV,Vector3(3.149,3.39,-3.084),Vector3(2.067,.54,1.833),.019)
	m.box(GREEN,Vector3(3.149,3.768,-3.084),Vector3(2.26,.823,2.037),.026)
	m.box(WHITE,Vector3(3.149,4.219,-3.084),Vector3(2.308,.099,2.104),.011)
	for i in 11:
		m.box(GREY,Vector3(3.149,3.46+i*.062,-4.13),Vector3(2.033,.033,.071))
	m.box(GALV,Vector3(5.354,3.639,-3.084),Vector3(2.223,.607,1.004),.023)

func _shade() -> void:
	panel(BLOCK,Vector3(0,-.268,6.561),Vector3(10.236,.536,3.561),.011)
	steps(Vector3(.211,0,8.34),0,2.79,2,.15,.568)
	for x in [-4.719,-1.762,2.109,4.69]:
		var p := Vector3(x,0,8.019)
		panel(DARK,p+Vector3.UP*1.352,Vector3(.182,2.704,.182),.008)
		m.box(GALV,p+Vector3.UP*.131,Vector3(.21,.264,.212),.005)
		for s: float in SIDES:
			m.tube(WALNUT,p+Vector3.UP*2.067,p+Vector3(s*.563,2.613,0),.081,.081,4)
		m.cyl(IRON,p+Vector3(0,.132,.12),.033,.031,6,Vector3.BACK)
	for z in [4.84,8.]:
		m.box(DARK,Vector3(0,2.643,z),Vector3(10.273,.206,.208),.008)
	for j in 28:
		var x := (j-13.5)*.369
		m.box(WALNUT,Vector3(x,2.816,6.705),Vector3(.145,.187,3.947),.009)
		m.box(GREY,Vector3(x,2.814,8.688),Vector3(.151,.19,.031))
	for i in 6:
		m.box(GREEN,Vector3(0,2.941,5.165+i*.609),Vector3(10.31,.035,.138),0.,Vector3(-12,0,0))
	for s: float in SIDES:
		m.box(IRON,Vector3(.193+s*1.363,1.854,4.881),Vector3(.186,.421,.187),.019)
		m.cyl("light_office",Vector3(.193+s*1.363,1.874,4.986),.088,.262,16)
	m.box(GREEN,Vector3(.195,2.671,8.16),Vector3(3.365,.426,.107),.009)
	stencil(Vector3(.199,2.679,8.219),"WEST    /    QUARTERS    06",.183)

func _rooms() -> void:
	home.m = m
	home.host = self
	home.kit = kit
	home.story = 2
	home.accent = home.SAGE
	home.ceiling = layout.ceiling
	home.rear = -6.83
	var setup := layout.duplicate()
	setup.fittings = layout.furniture
	duty.place(self,m,kit,[],["B009","Relief",0,0,0,26.,15.],setup)
	var i := 0
	var showers := 0
	for bit: Array in layout.furniture:
		i += 1
		m.push_at(Vector3(bit[1],0,bit[2]),Vector3(0,bit[3],0))
		match bit[0]:
			"trunk":
				duty._trunk(i)
				solid(Vector3(0,.2,0),Vector3(.949,.397,.556))
			"shower":
				duty._shower(showers)
				for s: float in SIDES:
					solid(Vector3(s*.747,1.043,0),Vector3(.056,1.984,1.29))
				solid(Vector3(0,1.126,-.628),Vector3(1.51,2.247,.064))
				showers += 1
			_:
				fitting(bit[0],m.xform)
				match bit[0]:
					"kitchen_counter": home._counter(false)
					"stove": home._range()
					"tv_stand": home._media()
					"washer": home._wash(false)
					"desk":
						home.story = i%4
						home._study()
		m.pop()
	home._clock(-1.481,-6.823)
	home._fan(Vector3(-9.809,2.83,-3.642))
	home._fan(Vector3(8.721,2.83,4.322))
	home._fan(Vector3(-1.774,2.83,2.459))
	home._landscape(Vector3(-9.487,1.874,1.036),1.248)
	home._landscape(Vector3(6.966,1.734,1.036),.824)
	home._runner(Vector3(-1.61,.01,.069),11.01,1.24,home.CLAY)
	for p: Vector3 in [Vector3(-9.43,2.744,4.504),Vector3(-4.192,2.743,.01),
			Vector3(-2.34,2.736,-4.214),Vector3(3.79,2.729,-3.754),Vector3(7.853,2.744,-3.113),
			Vector3(11.91,2.723,-3.55),Vector3(8.629,2.744,.019),Vector3(2.72,2.745,2.185)]:
		m.box(WHITE,p,Vector3(1.326,.124,.312),.013)
		m.box("light_office",p-Vector3.UP*.072,Vector3(1.226,.036,.264),.009)
		light(p-Vector3.UP*.287,1.156,5.32,"ffdcaa")

func _washrooms() -> void:
	# Quarry-tile floor falls to a drain in front of each curtained bay.
	m.box("pbr_tile_white@aged",Vector3(9.096,.01,-3.891),Vector3(7.46,.018,5.85))
	for x in [6.376,8.971]:
		m.cyl(GALV,Vector3(x,.021,-5.005),.113,.007,24)
		for i in 5:
			m.box(IRON,Vector3(x+(i-2)*.032,.026,-5.005),Vector3(.011,.004,.13))
	for entry: Array in [[5.405,-2.794,90.,2.48],[9.944,-3.427,-90.,3.147],[12.804,-4.194,-90.,4.62],[11.493,-6.812,0,2.61]]:
		m.push_at(Vector3(entry[0],0,entry[1]),Vector3(0,entry[2],0))
		m.box("pbr_tile_teal@aged",Vector3(0,.588,0),Vector3(entry[3],1.175,.044))
		m.box(GALV,Vector3(0,1.179,.022),Vector3(entry[3],.031,.036))
		for i in 4:
			m.box("pbr_tile_cream@aged",Vector3(0,.28+i*.275,.023),Vector3(entry[3],.009,.002))
		m.pop()
	for z in [-3.35,-2.256]:
		m.box(GALV,Vector3(5.449,1.628,z),Vector3(.092,.84,.836),.009)
		m.box("pbr_steel_chrome",Vector3(5.501,1.628,z),Vector3(.013,.783,.771))
		m.box(WHITE,Vector3(5.514,2.108,z),Vector3(.224,.101,.851),.011)
		m.box("light_office",Vector3(5.567,2.067,z),Vector3(.101,.059,.742))
	for i in 3:
		m.push_at(Vector3(9.883,0,-4.296+i*.929),Vector3(0,-90,0))
		home.accent = [home.SAGE,home.CANVAS,home.CLAY][i]
		home._towel_bar(Vector3(0,1.73,0))
		m.pop()
	m.push_at(Vector3(12.712,0,-2.408),Vector3(0,-90,0))
	home._towel_bar(Vector3(0,1.45,0))
	m.pop()
	m.box(GALV,Vector3(10.183,.76,-5.91),Vector3(.131,.238,.254),.009)
	m.cyl("pbr_paper_offwhite@aged",Vector3(10.282,.726,-5.912),.091,.186,22,Vector3.BACK)
	duty._loose("shower_caddy",Vector3(9.391,.47,-4.06),-74)
	m.cyl(GALV,Vector3(11.451,1.064,-6.641),.023,.751,12)
	m.box(WHITE,Vector3(11.452,1.424,-6.649),Vector3(.336,.15,.155),.007)

func _living() -> void:
	# Sand is left in a drip tray by the change of shift. Corrections on
	# the roster distinguish the occupied relief bunks from the empty one.
	m.push_at(Vector3(1.471,0,4.414),Vector3(0,180,0))
	home._peg_rail()
	home._footwear()
	m.pop()
	m.push_at(Vector3(-10.557,1.669,-.794))
	m.box(DARK,Vector3.ZERO,Vector3(1.246,.972,.067),.009)
	m.box("pbr_paper_kraft@aged",Vector3(0,0,.04),Vector3(1.178,.903,.019))
	m.box(GREEN,Vector3(0,.307,.054),Vector3(1.09,.191,.019))
	stencil(Vector3(0,.314,.066),"SIX   /   WATCH",.087)
	for j in 3:
		var p := Vector3((j-1)*.337,-.077,.059)
		m.box(home.PAPER,p,Vector3(.284,.41,.008),.001,Vector3(0,0,3-j*2))
		for i in 8:
			m.box(IRON,p+Vector3(0,.132-i*.038,.006),Vector3(.216,.005,.002))
		m.box(COPPER,p+Vector3(0,.042-.056*j,.009),Vector3(.224,.011,.003),0.,Vector3(0,0,6))
		m.cyl(RED,p+Vector3(0,.17,.014),.011,.01,14,Vector3.BACK)
	m.pop()
	home._runner(Vector3(-9.21,.011,-3.36),3.176,1.645,home.SAGE)
	home._runner(Vector3(-8.887,.008,4.241),3.931,2.154,home.CANVAS)
	home._runner(Vector3(8.421,.009,4.342),2.485,1.476,home.CLAY)
	m.push_at(Vector3(-6.439,0,7.813),Vector3(0,180,0))
	home._towel_bar(Vector3(0,1.664,0))
	m.pop()
	m.push_at(Vector3(-5.409,0,-4.512),Vector3(0,-90,0))
	home._landscape(Vector3(0,1.729,0),1.591)
	m.pop()
	m.push_at(Vector3(12.798,0,2.967),Vector3(0,-90,0))
	home._landscape(Vector3(0,1.746,0),1.129)
	m.pop()
	duty._form(Vector3(-8.461,.768,7.192),150,COPPER)
	duty._loose("portable_radio",Vector3(-10.164,.399,6.852),106)
	duty._loose("chipped_ceramic_mug",Vector3(-8.136,.771,7.041),14)
	duty._loose("shower_caddy",Vector3(4.743,.868,-5.834),-61)
	# Dish towel, stove hood, chipped cups and route notes by the table.
	m.push_at(Vector3(1.639,0,-3.916),Vector3(0,-90,0))
	home._towel_bar(Vector3(0,1.601,0))
	home._clock(.69,0)
	m.pop()
	m.box(GREEN,Vector3(-9.137,2.668,-6.793),Vector3(6.702,.16,.101))
	stencil(Vector3(-9.137,2.671,-6.736),"06 A     /     NIGHT    WATCH",.087)
	for p: Vector3 in [Vector3(-11.612,.433,-6.782),Vector3(7.021,.42,7.789)]:
		m.box(WHITE,p,Vector3(.155,.136,.049),.004)
	

func _porch_detail() -> void:
	# One continuous support beneath the scored walk to Flight Service.
	solid(Vector3(.2,-.416,53.32),Vector3(2.413,.271,87.14))
	for j in 45:
		var z := 9.675+(j+.5)*1.939
		m.box(CONCRETE if j in [6,14,15,19,29,40] else BLOCK,Vector3(.2,-.402,z),Vector3(2.401,.246,1.936),.009)
		if j%6==1:
			for side: float in SIDES:
				var p := Vector3(.2+1.503*side,-.373,z)
				m.cyl(GREY,p+Vector3.UP*.345,.061,.712,16)
				m.cyl(GREEN,p+Vector3.UP*.648,.094,.264,16)
				m.cyl("light_office",p+Vector3.UP*.693,.097,.069,16)
				solid(p+Vector3.UP*.357,Vector3(.168,.711,.168))
	for s: float in SIDES:
		m.push_at(Vector3(s*9.719,0,8.179))
		m.box(GREEN,Vector3(0,1.842,0),Vector3(.639,.696,.076),.008)
		stencil(Vector3(0,1.871,.046),"06",.33)
		m.box(WHITE,Vector3(0,2.316,.113),Vector3(.826,.088,.29),.009)
		m.pop()
		var x := 13.214*s
		for i in 3:
			m.cyl(GALV,Vector3(x,.715,-4.285-.117*i),.024,1.441,14)
		m.box(GREY,Vector3(x,1.51,-4.383),Vector3(.171,.741,.632),.011)
		m.cyl(IRON,Vector3(x+.079*s,1.664,-4.411),.113,.121,19,Vector3.RIGHT)
	for x in [-2.187,2.509]:
		m.cyl(GALV,Vector3(x,2.514,6.606),.034,.586,12)
		m.tube(GREEN,Vector3(x,2.287,6.606),Vector3(x,2.081,6.606),.058,.241,20)
		m.cyl("light_office",Vector3(x,2.078,6.606),.212,.037,20)
		light(Vector3(x,1.893,6.606),.661,3.863)

func build(plan: Dictionary) -> void:
	begin(plan)
	footprint = Rect2(-13.19,-7.21,26.38,15.65)
	_plan()
	_roof()
	_shade()
	_rooms()
	_living()
	_washrooms()
	_porch_detail()
	close_shell({WALL:Palette.material(Palette.BRICK,"a87958","c5ac8b"),
		GREY:"806254",CREAM:"e1d7bf",GREEN:"456251"})
	for visual: VisualInstance3D in find_children("*","VisualInstance3D",true,false):
		visual.layers |= 32
	for lamp: Light3D in find_children("*","Light3D",true,false):
		lamp.light_cull_mask = 32
		lamp.shadow_caster_mask = 32
