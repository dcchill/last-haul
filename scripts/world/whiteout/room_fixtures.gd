extends RefCounted
## Map-local fittings. Built once in metres, batched like the existing props.
## +Z faces the user. Keep walk-in bays hollow in the collision pass too.
const STEEL := "steel"
const Furniture := preload("res://scripts/world/whiteout/furniture.gd")
const DARK := "steel_dark"
const WHITE := "metal_white"
const BLUE := "metal_blue"
const GRIP := "rubber"
const KINDS := ["shower_bay","wc_screen","wash_sink","meal_counter","tray_counter","linen_cart","weight_rack","gym_bench"]
static var cache := {}
var m := MeshKit.new()
var boxes := []

static func entry(kind: String) -> Dictionary:
	if kind in Furniture.JOBS or kind=="transfer_bench":
		return Furniture.entry(kind)
	if kind not in KINDS:
		return Props.entry(kind)
	if not cache.has(kind):
		var item := new()
		item.call(kind)
		var mesh := item.m.build()
		preload("res://scripts/world/whiteout/shift_props.gd").finish_mesh(mesh)
		cache[kind] = {"mesh":mesh,"cols":item.boxes,"info":{"surface":"metal"}}
	return cache[kind]

func _solid(p: Vector3, size: Vector3) -> void:
	boxes.append([p,size])

# Enamel side sheets, crimped corners and adjustable shoes. The partition
# extends beyond the bowl, screening the occupant from the entrance.
func _sides(half: float, depth: float, height: float) -> void:
	for s in [-1,1]:
		var x: float = s*half
		m.box(BLUE,Vector3(x,height*.5+.06,0),Vector3(.028,height-.12,depth),.006)
		_solid(Vector3(x,height*.5,0),Vector3(.045,height,depth))
		for end in [-1,1]:
			var z: float = (depth*.5-.023)*end
			m.box(STEEL,Vector3(x,height*.5+.04,z),Vector3(.041,height-.08,.043),.006)
			m.cyl(DARK,Vector3(x,.05,z),.025,.10)
			m.cyl(STEEL,Vector3(x,.015,z),.047,.03,12)
			for y in [.19,height-.09]:
				m.cyl(DARK,Vector3(x,y,z+end*.023),.009,.008,8,Vector3.BACK)
		m.box(STEEL,Vector3(x,height,.0),Vector3(.04,.023,depth),.005)
		# Outside the stall, a pressed nameplate and a sacrificial kick strip.
		var face := Vector3(x+s*.018,1.542,.18)
		m.box(WHITE,face,Vector3(.011,.157,.38),.005)
		m.box(DARK,face+Vector3(.007*s,.047,0),Vector3(.005,.034,.366))
		for j in 7:
			m.box(DARK,face+Vector3(.007*s,-.023,(j-3)*.034),Vector3(.005,.039,.011+.003*(j%3)))
		m.box("metal_galv",Vector3(x+s*.018,.23,0),Vector3(.011,.173,.853),.004)

func wc_screen() -> void:
	_sides(.506,.94,1.87)
	m.box(WHITE,Vector3(0,.55,-.465),Vector3(.996,1.05,.05),.009)
	_solid(Vector3(0,.55,-.465),Vector3(.996,1.05,.05))
	m.box(STEEL,Vector3(0,1.08,-.45),Vector3(1.01,.023,.087),.005)
	m.box(DARK,Vector3(.465,.74,.16),Vector3(.065,.16,.173),.01)
	m.cyl("paper",Vector3(.385,.74,.17),.066,.101,18,Vector3.RIGHT)
	m.cyl("cardboard",Vector3(.332,.74,.17),.023,.007,12,Vector3.RIGHT)
	m.box("paper",Vector3(.384,.684,.235),Vector3(.096,.128,.004))

func shower_bay() -> void:
	_sides(.57,.94,2.22)
	m.box(WHITE,Vector3(0,1.11,-.441),Vector3(1.13,2.22,.058),.013)
	_solid(Vector3(0,1.11,-.441),Vector3(1.13,2.22,.058))
	m.box("tile",Vector3(0,.025,0),Vector3(1.105,.05,.916),.012)
	m.box(STEEL,Vector3(0,.054,.443),Vector3(1.106,.034,.044),.007)
	m.box(DARK,Vector3(0,.053,-.267),Vector3(.84,.007,.104))
	for i in 26:
		m.box(STEEL,Vector3((i-12.5)*.032,.058,-.267),Vector3(.018,.009,.103))
	for s in [-1,1]:
		var x: float = .129*s
		m.cyl(STEEL,Vector3(x,.556,-.362),.017,1.02,12)
		m.cyl(DARK,Vector3(x,.067,-.362),.045,.032,12)
		for y in [.34,.87]:
			m.box(STEEL,Vector3(x,y,-.388),Vector3(.059,.028,.062),.006)
		m.cyl(DARK,Vector3(x,1.067,-.333),.041,.086,12,Vector3.BACK)
		m.cyl(STEEL,Vector3(x,1.067,-.282),.034,.026,16,Vector3.BACK)
		m.cyl("medical_red" if s<0 else BLUE,Vector3(x,1.067,-.266),.021,.009,12,Vector3.BACK)
	m.cyl(STEEL,Vector3(0,1.067,-.362),.038,.38,16,Vector3.RIGHT)
	m.cyl(STEEL,Vector3(0,1.557,-.363),.018,.988,12)
	m.cyl(STEEL,Vector3(0,2.04,-.245),.018,.27,12,Vector3.BACK)
	var head := Vector3(0,1.988,-.089)
	m.tube(STEEL,Vector3(0,2.04,-.119),head,.024,.091,18)
	m.cyl(DARK,head,.087,.022,20,Vector3(0,-1,.4).normalized())
	# Pull the curtain to one end. Return the hem over the rail with clips.
	m.cyl(STEEL,Vector3(0,2.129,.378),.016,1.14,12,Vector3.RIGHT)
	for i in 7:
		var x := -.526+.047*i
		var z := .363+.033*(i%2)
		m.cyl(STEEL,Vector3(x,2.083,.378),.008,.111)
		m.box("fabric_blue",Vector3(x,1.103,z),Vector3(.057,1.882,.053),.013)
		m.box("fabric_tan",Vector3(x,1.796,z),Vector3(.058,.11,.059),.008)
		m.box("fabric_grey",Vector3(x,.201,z),Vector3(.057,.067,.058),.007)
	m.box(STEEL,Vector3(.363,1.23,-.33),Vector3(.279,.021,.169),.005)
	m.box("plastic_white",Vector3(.405,1.325,-.331),Vector3(.078,.173,.067),.014)
	m.cyl(BLUE,Vector3(.405,1.425,-.331),.026,.033)
	m.box("fabric_tan",Vector3(.304,1.259,-.309),Vector3(.094,.038,.064),.012)

func wash_sink() -> void:
	# Two deep bowls punched into the worktop, with a ribbed draining board.
	_solid(Vector3(0,.46,0),Vector3(2.20,.92,.71))
	for x in [-1.01,1.01]:
		for z in [-.283,.283]:
			m.box(STEEL,Vector3(x,.46,z),Vector3(.052,.90,.052),.006)
			m.cyl(GRIP,Vector3(x,.029,z),.044,.058)
		m.box(DARK,Vector3(x,.209,0),Vector3(.045,.044,.59))
	m.box(STEEL,Vector3(0,.20,0),Vector3(2.02,.039,.048))
	m.box(WHITE,Vector3(0,1.165,-.338),Vector3(2.20,.55,.034),.008)
	m.box(BLUE,Vector3(0,1.42,-.316),Vector3(2.20,.039,.019))
	for z in [-.293,.293]:
		m.box(STEEL,Vector3(0,.89,z),Vector3(2.20,.06,.124),.008)
	for x in [-1.069,-.424,.221]:
		m.box(STEEL,Vector3(x,.89,0),Vector3(.062,.06,.476),.006)
	for x in [-.747,-.102]:
		m.box(DARK,Vector3(x,.664,0),Vector3(.604,.047,.491),.015)
		for s in [-1,1]:
			m.box(STEEL,Vector3(x+s*.299,.769,0),Vector3(.02,.238,.493))
			m.box(STEEL,Vector3(x,.769,s*.236),Vector3(.584,.238,.018))
		m.cyl(STEEL,Vector3(x,.69,0),.059,.009,16)
		m.cyl(DARK,Vector3(x,.696,0),.043,.008,16)
		m.cyl(STEEL,Vector3(x,.545,0),.036,.212,12)
		m.cyl(STEEL,Vector3(x,.454,-.18),.036,.39,12,Vector3.BACK)
		m.cyl(DARK,Vector3(x,.601,0),.047,.054,12)
	# Swivel tap with service unions and a polished lever.
	var last := Vector3(-.424,.91,-.274)
	for i in 11:
		var a := PI*i/10
		var p := Vector3(-.424,1.197+.124*sin(a),-.15-.124*cos(a))
		m.tube(STEEL,last,p,.018,-1,12)
		last = p
	m.cyl(DARK,last,.024,.049,12)
	m.cyl(STEEL,Vector3(-.424,.984,-.274),.044,.136,16)
	m.tube(STEEL,Vector3(-.424,1.024,-.274),Vector3(-.25,1.107,-.24),.017)
	m.box(STEEL,Vector3(.673,.89,0),Vector3(.854,.06,.47))
	for i in 17:
		m.box("metal_galv",Vector3(.294+i*.047,.924,0),Vector3(.022,.008,.421),.003)
	m.box(BLUE,Vector3(0,.843,.341),Vector3(2.20,.085,.023))
	for i in 7:
		m.box(STEEL,Vector3(-.81+.091*i,.81,.354),Vector3(.022+.004*i,.011,.004))

func _counter() -> void:
	_solid(Vector3(0,.471,0),Vector3(2.08,.942,.86))
	m.box(DARK,Vector3(0,.085,-.081),Vector3(1.87,.17,.58),.022)
	m.box(WHITE,Vector3(0,.51,-.081),Vector3(2.04,.806,.654),.018)
	m.box(BLUE,Vector3(0,.723,.25),Vector3(2.032,.157,.023))
	m.box(STEEL,Vector3(0,.919,-.08),Vector3(2.08,.062,.69),.011)
	for x in [-.968,.968]:
		m.box(STEEL,Vector3(x,1.171,-.271),Vector3(.042,.51,.049))
		m.box(STEEL,Vector3(x,1.42,-.076),Vector3(.042,.039,.43))
		m.box(DARK,Vector3(x,.833,.326),Vector3(.052,.046,.18))
	for z in [.302,.39]:
		m.cyl(STEEL,Vector3(0,.872,z),.018,2.08,12,Vector3.RIGHT)
	m.box(BLUE,Vector3(0,1.464,-.082),Vector3(2.08,.083,.508),.012)
	m.box(STEEL,Vector3(0,1.418,-.082),Vector3(1.874,.019,.384))

func tray_counter() -> void:
	_counter()
	# Nested trays at the head of the line. The last one has slipped
	# against the raised edge. The napkin dispenser opens toward the queue.
	for i in 2:
		for j in (5 if i==0 else 9):
			m.push_at(Vector3(.667-i*.58,.957+.018*j,-.085),Vector3(0,2.2*sin(j+i),0))
			m.box(BLUE,Vector3.ZERO,Vector3(.513,.014,.354),.006)
			for s in [-1,1]:
				m.box(GRIP,Vector3(.25*s,.011,0),Vector3(.012,.021,.355),.004)
				m.box(BLUE,Vector3(0,.011,.17*s),Vector3(.493,.021,.014),.004)
			m.pop()
	var p := Vector3(-.692,1.061,-.095)
	m.box(STEEL,p,Vector3(.268,.222,.214),.025)
	m.box(DARK,p+Vector3.BACK*.107,Vector3(.197,.109,.012),.006)
	m.box("paper",p+Vector3(0,.028,.118),Vector3(.165,.051,.023),.008)
	m.box("paper",p+Vector3(0,.049,.149),Vector3(.165,.006,.058),0,Vector3(-16,0,0))
	for j in 3:
		var cup := Vector3(-.273,.997,-.17+.124*j)
		m.cyl(WHITE,cup,.053,.094,16)
		m.cyl(DARK,cup+Vector3.UP*.047,.046,.003,16)
		m.cyl(STEEL,cup+Vector3.UP*.041,.054,.009,16)
		for s in [-1,1]:
			m.tube(WHITE,cup+Vector3(-.045,s*.029,0),cup+Vector3(-.081,s*.024,0),.007)
		m.cyl(WHITE,cup-Vector3.RIGHT*.081,.007,.057,8)

func meal_counter() -> void:
	_counter()
	for i in 4:
		var p := Vector3(-.717+i*.478,.962,-.077)
		m.box(STEEL,p,Vector3(.439,.033,.513),.015)
		m.box(DARK,p+Vector3.UP*.019,Vector3(.402,.015,.476),.007)
		if i==3:
			for j in 8:
				var plate := p+Vector3.UP*(.03+.016*j)
				m.tube("plastic_white",plate-Vector3.UP*.005,plate+Vector3.UP*.007,.121,.154,24)
				m.cyl(WHITE,plate+Vector3.UP*.008,.155,.005,24)
		else:
			m.box("metal_galv",p+Vector3.UP*.036,Vector3(.391,.027,.463),.012)
			for s in [-1,1]:
				m.box(DARK,p+Vector3(.067*s,.071,0),Vector3(.014,.046,.018))
			m.box(GRIP,p+Vector3.UP*.094,Vector3(.145,.018,.025),.006)
		m.box(WHITE,Vector3(p.x,.724,.265),Vector3(.248,.074,.009))
		for j in 3:
			m.box(DARK,Vector3(p.x,.743-.018*j,.271),Vector3(.17-j*.032,.006,.005))

func linen_cart() -> void:
	_solid(Vector3(0,.532,0),Vector3(1.09,1.064,.55))
	for x in [-.49,.49]:
		for z in [-.22,.22]:
			m.cyl(GRIP,Vector3(x,.064,z),.064,.044,12,Vector3.RIGHT)
			m.cyl(STEEL,Vector3(x,.064,z),.029,.061,12,Vector3.RIGHT)
			m.box(STEEL,Vector3(x,.123,z),Vector3(.028,.122,.048))
			m.cyl(STEEL,Vector3(x,.619,z),.018,.909)
		m.cyl(STEEL,Vector3(x,1.075,0),.021,.47,12,Vector3.BACK)
		m.cyl(GRIP,Vector3(x,1.075,0),.027,.316,12,Vector3.BACK)
	for y in [.19,.548,.908]:
		m.box(BLUE,Vector3(0,y,0),Vector3(1.086,.046,.55),.009)
		m.box(STEEL,Vector3(0,y+.02,.274),Vector3(1.05,.009,.008))
		for s in [-1,1]:
			for i in (2 if y>.8 else 4):
				var p := Vector3(.23*s+.014*sin(i*4+y),y+.06+i*.071,.013*cos(i*3))
				m.box("fabric_tan" if s<0 else "fabric_grey",p,Vector3(.401,.075,.444),.023)
				m.box("fabric_blue",p+Vector3(.127,0,.222),Vector3(.039,.04,.006),.002)

func weight_rack() -> void:
	_solid(Vector3(0,.5,0),Vector3(2.04,1,.76))
	for s in [-1,1]:
		var x: float = .958*s
		m.box(DARK,Vector3(x,.056,0),Vector3(.075,.103,.72),.009)
		m.tube(DARK,Vector3(x,.051,.221),Vector3(x,.914,-.192),.049,-1,6)
		for z in [-.307,.307]:
			m.box(GRIP,Vector3(x,.037,z),Vector3(.096,.074,.134),.009)
	for j in 2:
		var y := .363+j*.438
		var z := .177-j*.351
		m.box(BLUE,Vector3(0,y,z),Vector3(2.038,.07,.339),.008)
		m.box(STEEL,Vector3(0,y+.034,z+.165),Vector3(2.01,.009,.013))
		for i in 8:
			if j==1 and i==5:
				continue
			var radius := .104-j*.027-floorf(i*.5)*.006
			var pos := Vector3((i-3.5)*.239,y+.035+radius*cos(PI/8),z)
			m.cyl(STEEL,pos,.019,.281,12,Vector3.BACK)
			for s in [-1,1]:
				m.cyl(GRIP,pos+Vector3.BACK*(s*.112),radius,.091,8,Vector3.BACK)
				m.cyl("metal_galv",pos+Vector3.BACK*(s*.158),radius*.64,.009,12,Vector3.BACK)
				m.cyl(STEEL,pos+Vector3.BACK*(s*.164),.017,.006,8,Vector3.BACK)

func gym_bench() -> void:
	_solid(Vector3(0,.228,0),Vector3(1.29,.456,.37))
	m.box(DARK,Vector3(0,.31,0),Vector3(1.18,.089,.09),.01)
	for s in [-1,1]:
		var x: float = s*.486
		m.box(BLUE,Vector3(x,.207,0),Vector3(.086,.367,.089),.007)
		m.box(BLUE,Vector3(x,.044,0),Vector3(.086,.076,.54),.007)
		m.box(STEEL,Vector3(x,.377,0),Vector3(.116,.033,.304),.007)
		for end in [-1,1]:
			m.box(GRIP,Vector3(x,.045,end*.251),Vector3(.097,.09,.085),.007)
			m.cyl(STEEL,Vector3(x,.313,end*.049),.018,.017,8,Vector3.BACK)
	m.box(GRIP,Vector3(0,.422,0),Vector3(1.29,.082,.34),.023)
	m.box("leather",Vector3(0,.458,0),Vector3(1.275,.021,.324),.009)
	for s in [-1,1]:
		m.box("fabric_tan",Vector3(0,.451,s*.164),Vector3(1.237,.006,.004))
