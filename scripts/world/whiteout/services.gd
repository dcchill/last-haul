extends RefCounted
## Fixture schedules for the transfer route. Labels face the work aisle.
const Structure := preload("res://scripts/world/whiteout/structure.gd")
var k: Structure
var code := ""
var available := true
var light_fraction := 1.0

func fit(builder: Structure, block: Node3D) -> void:
	k = builder
	code = block.code
	var zone: Node = block.get_parent()
	var profile: Dictionary = zone.conditions.get("facility",{})
	available = not code.left(1) in profile.get("disabled",[])
	light_fraction = (float(profile.get("lights",1.0)) if available else .08) if block.level!="B3" else 1.0
	if code == "D01":
		_exchange()
	elif code == "H05":
		_hydro_stair(block.decks[0].stairs[0])
	elif block.level!="":
		_buried(block)
	if k.visual:
		for deck in block.decks:
			_fixtures(block,deck)
			for shaft in deck.get("risers",[]):
				for j in int(shaft[4]):
					var p := Vector3(shaft[0],float(shaft[3])/shaft[4]*(j+.5)+1.96,shaft[1]+shaft[2]*(shaft[5]+.9))
					_lamp(p,3.45,true,.25)

func _hydro_stair(stair: Array) -> void:
	# The centre-line fixtures can't reach this dogleg. Give each landing
	# a short pendant on the service conduit and a bolted direction plate.
	var x := float(stair[0])
	var z := float(stair[1])+1.4
	var h := float(stair[3])
	var lip := Vector3(x,h,stair[1]+.09)
	k.guard(lip-Vector3.RIGHT*1.94,lip)
	if not k.visual:
		return
	var m := k.detail
	for y: float in [0,h]:
		_lamp(Vector3(x,y+h-.72,z),5.6,true,.46,.84)
		var junction := Vector3(x,y+h-.303,z)
		m.box("steel_dark",junction,Vector3(.25,.085,.26),.008)
		m.tube("metal_grey",junction,junction+Vector3.RIGHT*(-x),.026)
		for i in 5:
			m.box("steel_dark",junction+Vector3.RIGHT*(.68+i*1.56),Vector3(.049,.095,.104))
	# Both carriers sit on the corridor side of the finished wall.
	for upper in [false,true]:
		var anchor := Vector3(x-.29,h+2.56,z+1.32) if upper else Vector3(x-1.99,1.84,z)
		var yaw := PI if upper else PI*.5
		var frame := Transform3D(Basis(Vector3.UP,yaw),anchor)
		m.push(frame)
		m.box("steel_dark",Vector3(0,0,.027),Vector3(1.97,.71,.058),.009)
		m.box("metal_blue",Vector3(0,0,.062),Vector3(1.92,.666,.025),.006)
		m.box("paint_orange",Vector3(-.565,0,.079),Vector3(.028,.58,.012))
		for side: int in [-1,1]:
			for edge: int in [-1,1]:
				m.cyl("steel",Vector3(side*.911,edge*.28,.08),.019,.013,6,Vector3.BACK)
		m.pop()
		k.label_at("02" if upper else "↑",frame*Vector3(-.751,0,.087),yaw,.212,19)
		k.label_at("H05    /    CONTROL\n←    OPERATIONS" if upper else "MONITORING\nDAM TELEMETRY",
			frame*Vector3(.163,0,.087),yaw,.121,19)

func _fixtures(block: Node3D, deck: Dictionary) -> void:
	var roof: float = deck.y+deck.h-.26
	var h := minf(roof-.24,deck.y+3.74)
	var warmer: bool = code.left(1) in ["F","A","G"] and block.level==""
	var spine: bool = block.level=="" and code!="D01"
	var m := k.interior
	var span: float = block.footprint.size.y*.5
	for i in range(-floori(span/10),floori(span/10)+1):
		var unit := Vector3(0,deck.y+2.81,clampf(i*10,-span+1,span-1))
		k.detail.tube("steel_dark",unit,Vector3(unit.x,roof,unit.z),.027)
		k.detail.box("metal_grey",unit,Vector3(.24,.19,.18))
		for s in [-1,1]:
			var end := unit+Vector3(.27*s,-.07,0)
			k.detail.tube("metal_galv",unit,end,.05,.134,9)
			k.detail.cyl("rubber",end,.118,.013,10,Vector3.RIGHT)
	if spine:
		var z: float = block.footprint.position.y+2
		while z < block.footprint.end.y-1:
			_lamp(Vector3(0,h,z),6.7,warmer,roof-h,1.26)
			z+=6
		for x in [-.91,.91]:
			m.box("metal_grey",Vector3(x,roof-.12,0),Vector3(.21,.21,block.footprint.size.y-.45))
	for r in deck.rooms:
		var label: String = r[0]
		if label=="Riser service":
			_service_panel(r,deck.y)
			continue
		if label.begins_with("Core") or label.begins_with("Compute"):
			continue
		var center := Vector3((r[1]+r[3])*.5,h,(r[2]+r[4])*.5)
		var area: float = (r[3]-r[1])*(r[4]-r[2])
		var power := 1.16 if area>53 else .86
		var reach := clampf(sqrt(area)*.8,4.1,7.5)
		_lamp(center,reach,warmer,roof-h,power)
		if area>120:
			_lamp(center+Vector3(.0,0,(r[4]-r[2])*.32),reach,warmer,roof-h,.91)
		# Baseboard channel runs around the three serviced walls. Stay
		# clear of the access face and return walls with other doors.
		var back: int = int(r[5])
		var base: float = r[2-back] if r[6]>0 else r[4-back]
		var u: float = (r[back+1]+r[back+3])*.5
		var run: float = r[back+3]-r[back+1]
		var edge := Structure.along(back,u,deck.y+.14,base+.124*float(r[6]))
		m.box("metal_blue" if not warmer else "metal_grey",edge,Structure.along(back,run-.26,.235,.075))
		var socket := Structure.along(back,u-.8,deck.y+.45,base+.146*float(r[6]))
		k.detail.box("metal_galv",socket,Structure.along(back,.22,.12,.055))
		k.detail.box("rubber",socket,Structure.along(back,.14,.066,.058))

func _service_panel(r: Array, floor_y: float) -> void:
	var x: float = (r[1]+r[3])*.5
	var z: float = (r[2]+r[4])*.5
	var end: float = (float(r[1])+.19) if x<0 else float(r[3])-.19
	for j in 3:
		var p := Vector3(end,floor_y,z+(j-1)*.32)
		k.interior.cyl("paint_orange" if j==0 else "metal_galv",p+Vector3.UP*1.64,.094,3.28,8)
		for y: float in [.33,1.7,2.85]:
			k.detail.cyl("steel_dark",p+Vector3.UP*y,.113,.066,10)

func _lamp(p: Vector3, reach: float, warm: bool, drop: float, power := 1.0) -> void:
	if not k.visual:
		return
	var mk := k.interior
	var backup := posmod(hash(Vector3i(p*10)),100)>=roundi(light_fraction*100)
	if backup:
		power *= .41
		warm = true
	var tint := Color(1,.678,.39) if warm else Color(.68,.84,1)
	for side in [-1,1]:
		var q := p+Vector3(side*.54,0,0)
		mk.tube("steel_dark",q,q+Vector3.UP*drop,.015)
	mk.box("steel_dark",p,Vector3(1.56,.145,.31),.016)
	mk.box("light_warm" if warm else "light_cool",p-Vector3.UP*.09,Vector3(1.44,.055,.225))
	for i in 5:
		mk.box("metal_galv",p+Vector3((i-2)*.335,-.12,0),Vector3(.013,.02,.264))
	var light := OmniLight3D.new()
	light.light_color = tint
	light.position = p-Vector3.UP*.34
	light.omni_range = reach
	light.omni_attenuation = 1.18
	light.light_energy = 2.6*power
	light.distance_fade_enabled = true
	light.distance_fade_begin = 26
	light.distance_fade_length = 11
	light.shadow_enabled = false
	k.host.add_child(light)

func _buried(block: Node3D) -> void:
	var d: Dictionary = block.decks[0]
	var core: bool = block.level=="B3"
	var station: bool = d.has("station")
	var ceiling := float(d.h)-.26
	var light_y := minf(3.72,ceiling-.31)
	if k.visual:
		if station:
			_transfer_spine(block.level,ceiling)
			for x: float in [-15,-6,1,11,16]:
				_lamp(Vector3(x,light_y,-1.6),7,not core and x<0,ceiling-light_y)
			for z: float in [-18,-9,8,17]:
				_lamp(Vector3(0,light_y,z),6.8,not core and z>5,ceiling-light_y)
			var tag := str(block.level)
			k.interior.box("paint_orange",Vector3(-9,2.64,6.618),Vector3(3.75,.97,.045))
			k.label_at(tag+"   /   STAIRS",Vector3(-9,2.6,6.583),PI,.44)
			var sign_p := Vector3(-6.83,1.8,4.36)
			k.interior.box("steel_dark",sign_p,Vector3(.075,3.6,3.62))
			k.interior.box("paint_orange",sign_p+Vector3(.048,.64,0),Vector3(.027,1.77,3.62))
			_deck_mark(sign_p+Vector3(.099,.64,0),tag)
			_lamp(sign_p+Vector3(.62,1.96,0),4.4,false,ceiling-3.76)
			k.label_at(tag+"   /   NORTH   ↑  E02",sign_p+Vector3(.09,-.48,0),PI*.5,.265)
		else:
			for z: float in [-16,-6,5,16]:
				_lamp(Vector3(0,light_y,z),7.5,not core and z>0,ceiling-light_y)
			if str(block.code).contains("-"):
				for z: float in [-11.5,11.5]:
					for x: float in [-15,-7,0,7,15]:
						_lamp(Vector3(x,light_y,z),6.8,not core and x==0,ceiling-light_y)
		if str(block.code).contains("-"):
			var m := k.interior
			_runways(m,block.level,ceiling,station)
			for i in 3:
				var x := .61+i*.31
				m.tube("paint_orange" if i==0 else "metal_galv",Vector3(x,ceiling-.34,-22.69),Vector3(x,ceiling-.34,22.69),.11 if i==0 else .074)
			for z in range(-21,22,4):
				m.box("steel_dark",Vector3(.94,ceiling-.49,z),Vector3(1.06,.055,.09))
				for x: float in [.46,1.42]:
					m.box("metal_galv",Vector3(x,ceiling-.235,z),Vector3(.036,.52,.036))
			for end: int in [-1,1]:
				var yaw := PI if end>0 else 0.0
				k.interior.box("steel_dark",Vector3(0,2.98,22.64*end),Vector3(3.81,.78,.122))
				k.label_at(code,Vector3(0,3.0,22.57*end),yaw,.57)
			for line in d.walls:
				if line[4]>.27:
					continue
				var axis := int(line[0])
				var offset := float(line[1])
				var start := float(line[2])
				for gap in line[5]+[[line[3],0,""]]:
					var end := float(gap[0])-float(gap[1])*.5
					if end-start>.25:
						m.box("paint_orange" if not core else "metal_blue",Structure.along(axis,(end+start)*.5,1.02,offset),Structure.along(axis,end-start,.18,.17))
						m.box("steel_dark",Structure.along(axis,(end+start)*.5,.11,offset),Structure.along(axis,end-start,.22,.19))
					start = gap[0]+gap[1]*.5
	if code=="B1-07":
		for x in [-15,-12]:
			_header(Vector3(x,0,6.3))
	if code in ["B3-02","B3-04","B3-06"]:
		_racks(block)

func _deck_mark(origin: Vector3, tag: String) -> void:
	# Raised silver strips, fixed to the return stair's orange enamel face.
	var m := k.interior
	var a := origin+Vector3.BACK*.52
	m.box("metal_galv",a+Vector3.BACK*.363,Vector3(.035,1.23,.14))
	for j in [-1,0,1]:
		m.box("metal_galv",a+Vector3.UP*.55*j,Vector3(.035,.13,.65))
	for j in [-1,1]:
		m.box("metal_galv",a+Vector3(0,.273*j,-.34),Vector3(.036,.377,.14))
		for side in [-1,1]:
			m.box("metal_galv",a+Vector3(0,.275*j+.196*side,-.299),Vector3(.035,.17,.14),0,Vector3(side*43,0,0))
	var n := origin-Vector3.BACK*.53
	if tag=="B1":
		m.box("metal_galv",n,Vector3(.035,1.23,.159))
		m.box("metal_galv",n+Vector3(0,.446,.127),Vector3(.035,.139,.32),0,Vector3(31,0,0))
	else:
		for j in [-1,0,1]:
			m.box("metal_galv",n+Vector3.UP*(.55*j),Vector3(.035,.13,.797))
		m.box("metal_galv",n+Vector3(0,.273,-.33),Vector3(.035,.5,.139))
		m.box("metal_galv",n+Vector3(0,-.273,.33 if tag=="B2" else -.33),Vector3(.035,.5,.139))

func _header(at: Vector3) -> void:
	k.box(k.interior,"concrete_dark",at+Vector3.UP*.18,Vector3(2.4,.36,2.85))
	k.solid(at+Vector3.UP*1.8,Vector3(1.63,3.6,1.85),Vector3.ZERO,"metal")
	if not k.visual:
		return
	var m := k.interior
	m.cyl("metal_galv",at+Vector3.UP*2.02,.85,3.32,16)
	for y: float in [.56,2.44,3.22]:
		m.cyl("steel_dark",at+Vector3.UP*y,.89,.13,16)
	m.cyl("paint_orange",at+Vector3.UP*3.9,.32,1.75,14)
	m.cyl("steel_dark",at+Vector3(0,2.2,-.95),.27,.42,12,Vector3.BACK)

# All three compute halls use the same chassis. Keep the alternating status
# lights in the room mesh so the rows retain their individual patterns.
static var _chassis: ArrayMesh

static func _rack_mesh() -> ArrayMesh:
	if _chassis:
		return _chassis
	var m := MeshKit.new()
	m.box("steel_dark",Vector3.UP*1.16,Vector3(1.2,2.32,.75),.016)
	m.box("rubber",Vector3(-.604,1.16,0),Vector3(.036,2.2,.68))
	for u: float in [-.31,.31]:
		m.box("metal_galv",Vector3(.609,1.19,u),Vector3(.031,2.23,.024))
	for h: float in [.31,1.09,2.01]:
		m.box("metal_grey",Vector3(.615,h,0),Vector3(.045,.106,.64))
	# The supply branches from the near header. The return bends over it
	# and drops into the second header, clear of the cable tray at 2.43 m.
	for supply in [true,false]:
		var z := .086 if supply else -.086
		var y := 1.09 if supply else .31
		var top := 2.6 if supply else 2.84
		var outlet := Vector3(.68,y,z)
		var bend := Vector3(.68,top,z)
		var branch := Vector3(.22 if supply else -.22,top,z)
		var finish := "paint_orange" if supply else "rubber"
		m.box("metal_grey",outlet-Vector3.RIGHT*.031,Vector3(.157,.134,.123),.008)
		m.cyl("metal_galv",outlet+Vector3.UP*.086,.05,.066,8)
		m.tube(finish,outlet+Vector3.UP*.11,bend-Vector3.UP*.056,.031)
		m.tube(finish,bend-Vector3.UP*.056,bend-Vector3.RIGHT*.056,.031)
		m.tube(finish,bend-Vector3.RIGHT*.056,branch,.031)
		if not supply:
			m.tube("rubber",branch,branch-Vector3.UP*.15,.031)
		m.cyl("metal_galv",Vector3(.68,top-.136,z),.039,.053,8)
		m.box("metal_grey",branch,Vector3(.109,.107,.103),.009)
		if supply:
			m.cyl("metal_galv",branch+Vector3.RIGHT*.112,.047,.087,8,Vector3.RIGHT)
		else:
			m.cyl("metal_galv",branch-Vector3.UP*.106,.047,.093,8)
	m.box("steel_dark",Vector3(.668,2.01,0),Vector3(.102,.054,.316),.006)
	for i in 12:
		var p := Vector3(-.633,.26+.16*i,0)
		m.box("metal_grey",p,Vector3(.033,.131,.635),.006)
		m.box("steel_dark",p+Vector3(-.025,0,0),Vector3(.026,.084,.53))
		for j in 3:
			var face := p+Vector3(-.043,0,(j-1)*.148)
			m.box("metal_blue",face,Vector3(.017,.063,.128))
			m.box("metal_galv",face+Vector3(-.011,0,-.046),Vector3(.012,.048,.012))
		if i%3==0:
			# Return-side fan drawers on either side of the liquid pair.
			for j in [-1,1]:
				var back := Vector3(.606,p.y+.19,j*.232)
				m.box("metal_grey",back,Vector3(.036,.384,.178))
				for k0 in 8:
					m.box("rubber",back+Vector3(.022,.144-k0*.042,0),Vector3(.016,.024,.143))
	for j in 5:
		var previous := Vector3(-.67,2.12,.14-.047*j)
		for step in range(1,8):
			var t := step*PI/7
			var u := Vector3(-.669-.103*sin(t),1.971+.149*cos(t)-.038*j*sin(t),.14-.047*j-.039*sin(t))
			m.tube("metal_blue" if j%2 else "paint_orange",previous,u,.009,-1,5,false)
			previous = u
	m.box("paint_orange",Vector3(-.614,2.22,0),Vector3(.03,.08,.64))
	_chassis = m.build()
	Mats.make_still(_chassis)
	return _chassis

func _racks(block: Node3D) -> void:
	for r in block.decks[0].rooms:
		if not (r[0].begins_with("Core") or r[0].begins_with("Compute")):
			continue
		var racks: Array[Transform3D] = []
		# Leave the transverse fire aisle open beside the entry and a full
		# service aisle on either side of the paired internal rows.
		if k.visual:
			_aisle(r)
		for row in 4:
			var side := -1 if row%2==0 else 1
			var x: float = lerpf(r[1]+1.7,r[3]-1.7,[0.0,.325,.675,1.0][row])
			var z := (float(r[2])+float(r[4]))*.5
			var n := floori((float(r[4])-r[2]-3.6)/.78)
			k.solid(Vector3(x,1.16,z),Vector3(1.18,2.32,n*.78),Vector3.ZERO,"metal")
			if not k.visual:
				continue
			_lamp(Vector3(x-side*1.43,3.42,z),6.5,false,2.34)
			for j in n:
				var p := Vector3(x,0,z+(j-(n-1)*.5)*.78)
				racks.append(Transform3D(Basis(Vector3.UP,PI if side<0 else 0.0),p))
				for i in 12:
					var u := p+Vector3(-side*.676,.26+.16*i,side*.24)
					var status := "light_cool" if (i+j)%5 else "light_green"
					if (i+j*3+row)%7:
						k.interior.box(status,u,Vector3(.016,.024,.043))
					if i%3==0:
						k.interior.box(status,p+Vector3(side*.633,.618+.16*i,.227),Vector3(.013,.023,.108))
			for off in [-.22,.22]:
				k.interior.tube("metal_galv",Vector3(x+off,2.6,r[2]+.1),Vector3(x+off,2.6,r[4]-.1),.11)
			var end := float(r[6])*(n*.39+.04)
			var m := k.interior
			_bus(x,z,n*.78,side)
			var face := Vector3(x,1.91,z+end)
			m.box("metal_blue",face,Vector3(1.18,.49,.06),.012)
			k.label_at("%s   /   %02d" % [r[0].get_slice(" ",1),row+1],face+Vector3.BACK*signf(end)*.043,0 if end>0 else PI,.16)
			for off in [-.47,.47]:
				m.box("steel_dark",Vector3(x+off,4.10,z),Vector3(.055,3.32,.055))
			m.box("steel_dark",Vector3(x,2.43,z),Vector3(1.14,.07,n*.78))
			for j in range(-2,3):
				m.box("metal_grey",Vector3(x,.014,z+j),Vector3(1.86,.027,.956))
			for dx in [-.74,.74]:
				m.box("paint_orange",Vector3(x+dx,.006,z),Vector3(.07,.012,n*.78+.42))
		_rack_group(racks)

# Allow each closed chamber to cull independently while sharing the chassis.
func _rack_group(racks: Array[Transform3D]) -> void:
	if racks.is_empty():
		return
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = _rack_mesh()
	batch.instance_count = racks.size()
	for i in racks.size():
		batch.set_instance_transform(i,racks[i])
	var node := MultiMeshInstance3D.new()
	node.name = "ComputeRacks"
	node.multimesh = batch
	node.visibility_range_end = 43.0
	node.visibility_range_end_margin = 4.0
	k.host.add_child(node,true)

func _aisle(r: Array) -> void:
	var m := k.interior
	var end := float(r[2] if r[6]>0 else r[4])
	var mid := Vector3((r[1]+r[3])*.5,0,(r[2]+r[4])*.5)
	var width := float(r[3]-r[1])-.33
	var length := float(r[4]-r[2])-.33
	# Cable floors, the cross-room distribution pair and a fire-rated
	# plant end wall, outside the staffed cross aisle.
	for j in ceili(length/1.3):
		var at := mid+Vector3(0,.006,((j+.5)/ceili(length/1.3)-.5)*length)
		m.box("metal_grey",at,Vector3(width,.013,length/ceili(length/1.3)-.031))
	for z in [mid.z-2,mid.z+2]:
		for i in 2:
			var p := Vector3(mid.x,4.62,z+i*.48)
			m.tube("metal_blue" if i==0 else "metal_galv",p-Vector3.RIGHT*width*.5,p+Vector3.RIGHT*width*.5,.163,-1,16)
			for j in 7:
				var c := p+Vector3.RIGHT*(j-3)*width*.15
				m.cyl("steel_dark",c,.19,.14,14,Vector3.RIGHT)
				m.box("metal_grey",c+Vector3.UP*.61,Vector3(.071,1.04,.068))
	m.push_at(Vector3(mid.x,0,end+r[6]*.22),Vector3(0,0 if r[6]>0 else 180,0))
	m.box("steel_dark",Vector3(0,2.87,0),Vector3(width,5.64,.23))
	for j in 15:
		var x := (j-7)*width/15
		m.box("metal_blue",Vector3(x,2.93,.139),Vector3(width/15-.041,5.54,.083))
		if j%2==0:
			m.box("light_cool",Vector3(x,3.46,.19),Vector3(.043,4.28,.031))
	m.box("steel_dark",Vector3(0,3.45,.21),Vector3(5.94,2.17,.13),.04)
	var title := "E I D O S     /     "+str(r[0]).get_slice(" ",1)
	k.label_at(title,m.xform*Vector3(0,3.68,.29),m.xform.basis.get_euler().y,.57,42)
	k.label_at("BOREALIS    •    LIQUID COOLING",m.xform*Vector3(0,3.04,.29),m.xform.basis.get_euler().y,.24,32)
	_lamp(m.xform*Vector3(0,4.21,1.06),6.4,false,1.51,2.28)
	m.pop()

func _bus(x: float,z: float,length: float,side: int) -> void:
	var m := k.interior
	for lane in 2:
		var h := 3.14+lane*.71
		var p := Vector3(x,h,z)
		for s in [-1,1]:
			m.box("steel_dark",p+Vector3(s*.481,0,0),Vector3(.067,.163,length+.52))
		for j in 4:
			var a := p+Vector3(j*.196-.29,.051,-length*.5-.2)
			var color: String = ["rubber","metal_blue","metal_galv","paint_orange"][(j+lane)%4]
			m.tube(color,a,a+Vector3.BACK*(length+.43),.071,-1,8)
		for j in ceili(length/.44):
			m.box("metal_grey",p+Vector3(0,-.088,j*.44-length*.5),Vector3(1.09,.041,.093))
		for s in [-1,1]:
			var u := p+Vector3(side*.22,0,2.0*s+lane*.48)
			m.tube("metal_galv",u,Vector3(u.x,4.62,u.z),.082)
			m.box("steel_dark",u,Vector3(.33,.21,.49))
			m.box("metal_grey",p+Vector3(side*.45,1,s*1.993),Vector3(.043,2.11,.067))
	# Vertical patch lead drops to the network end of each row.
	for i in 4:
		var a := Vector3(x+side*.46,3.86,z-.49*length+i*.077)
		var b := a+Vector3(.33*side,-.37,0)
		var c := b-Vector3.UP*1.12
		var color := "metal_blue" if i%2 else "paint_orange"
		k.detail.tube(color,a,b,.022)
		k.detail.tube(color,b,c,.022)
		k.detail.tube(color,c,c+Vector3(-.24*side,-.29,0),.022)
	m.box("light_cool",Vector3(x,2.243,z),Vector3(1.26,.041,length-.1))

func _exchange() -> void:
	var skids: Array[Transform3D] = []
	for x: float in [-12.6,8.8,15.2]:
		for z: float in [-7.4,7.4]:
			var p := Vector3(x,0,z)
			_chiller(p)
			if not k.visual:
				continue
			var xf := Transform3D(Basis(Vector3.UP,PI if z>0 else 0.0),p)
			skids.append(xf)
			_lamp(xf*Vector3(.46,3.98,4.49),5.94,true,7.59,1.39)
			for s: int in [-1,1]:
				var u := xf*Vector3(.54*s,4.65 if s>0 else 5.9,-5.91)
				k.interior.tube("paint_orange",u,Vector3(u.x,u.y,14.76 if z>0 else -13.5),.278,-1,16)
	if not k.visual:
		return
	preload("res://scripts/world/whiteout/exchanger.gd").new().install(k,skids)
	var m := k.interior
	for xf in skids:
		m.push(xf)
		for s in [-1,1]:
			m.box("road_line",Vector3(s*2.03,.008,0),Vector3(.087,.013,8.41))
			for j in 4:
				m.box("road_line",Vector3(s*(1.71-j*.23),.011,4.16),Vector3(.115,.017,.39),0,Vector3(0,32,0))
		m.box("steel_dark",Vector3(0,.01,4.64),Vector3(3.53,.022,.34))
		for j in 47:
			k.detail.box("metal_galv",m.xform*Vector3(j*.073-1.68,.026,4.64),Vector3(.021,.016,.331))
		m.pop()
	for x in [-18,-13,-6,-2,4,10,16]:
		for y in [11.7,13.23]:
			m.box("steel_dark",Vector3(x,y,0),Vector3(.21,.23,34.6))
			m.box("metal_galv",Vector3(x,y-.13,0),Vector3(.48,.042,34.6))
		for j in 12:
			var a := Vector3(x,11.7 if j%2==0 else 13.23,-17.16+j*2.86)
			m.tube("metal_galv",a,a+Vector3(0,1.53 if j%2==0 else -1.53,2.86),.097)
		for z: float in [-13.85,13.85]:
			m.box("steel_dark",Vector3(x,9.28,z),Vector3(.34,4.56,.34))
			m.box("steel_dark",Vector3(x,3.38,z),Vector3(.43,6.76,.43))
	for z: float in [-13.5,14.76]:
		for y: float in [4.65,5.9]:
			m.tube("paint_orange",Vector3(-19.92,y,z),Vector3(19.92,y,z),.45,-1,16)
			for x in range(-19,20,3):
				m.cyl("steel_dark",Vector3(x,y,z),.485,.13,16,Vector3.RIGHT)
		m.box("paint_orange",Vector3(0,6.82,z+signf(z)*.26),Vector3(34,.33,.22))
	for x: float in [-15,-4,6,16]:
		for z: float in [-7,6]:
			_lamp(Vector3(x,10.8,z),13.6,x<0,2.66,2.8)
	for x: float in [-17,-8,1.5,14]:
		for z: float in [-15.6,15.6]:
			_lamp(Vector3(x,5.3,z),8.0,true,1.44,1.5)
	for x: float in [-15,14]:
		for z: float in [-3.2,3.2]:
			_lamp(Vector3(x,4.3,z),7.2,z>0,7.3,1.22)
	for z: float in [-18.2,18.2]:
		_lamp(Vector3(0,2.8,z),5.5,true,.1,1.25)
	for x: float in [-19.6,19.6]:
		var sign_p := Vector3(x,5.18,0)
		m.box("steel_dark",sign_p,Vector3(.35,1.4,7.65))
		k.label_at("D01    /    THERMAL EXCHANGE",sign_p-Vector3.RIGHT*signf(x)*.19,-signf(x)*PI*.5,.48)

func _chiller(p: Vector3) -> void:
	k.box(k.interior,"concrete_dark",p+Vector3.UP*.19,Vector3(3.65,.38,7.9))
	k.solid(p+Vector3.UP*2.38,Vector3(3.2,4.22,7.6),Vector3.ZERO,"metal")

func _runways(m: MeshKit,level: String,ceiling: float,station: bool) -> void:
	# Each spine carries different services. The cross aisle and lift
	# landings remain flush with the walking floor.
	if station:
		return
	for s in [-1,1]:
		var a := Vector3(1.27*s,.005,-22.67)
		m.box("metal_blue" if level=="B3" else "road_line",a+Vector3.BACK*22.67,Vector3(.069,.009,45.34))
		for i in 11:
			var pos := a+Vector3(0,.001,1.81+i*4.16)
			m.box("metal_grey",pos,Vector3(.18,.011,.571))
			for j in 4:
				m.box("steel_dark",pos+Vector3(0,.008,(j-1.5)*.123),Vector3(.133,.009,.044))
	var h := ceiling-.72
	var left := Vector3(-1.09,h,0)
	m.box("metal_white" if level=="B2" else "metal_grey",left,Vector3(.74,.59,45.46))
	for z in range(-21,22,3):
		var p := left+Vector3.BACK*z
		m.box("steel_dark",p,Vector3(.798,.657,.107))
		m.box("metal_galv",p+Vector3.UP*.428,Vector3(.061,.599,.072))
		if level=="B2":
			m.box("metal_blue",p+Vector3(0,-.309,1.33),Vector3(.45,.054,1.76))
			m.box("light_cool" if available else "light_amber",p+Vector3(0,-.343,1.33),Vector3(.079,.026,1.43))
		elif level=="B1":
			m.cyl("metal_grey",Vector3(.61,ceiling-.34,z),.157,.173,10,Vector3.BACK)

func _transfer_spine(level: String,roof: float) -> void:
	# The north run has no openings between -6 and -22.75. Finish both
	# jambs here and leave the stair, lift and crossing itself untouched.
	var m := k.interior
	var coat := "metal_blue" if level=="B3" else ("metal_white" if level=="B2" else "metal_grey")
	var title := "EIDOS" if level=="B3" else ("RESEARCH" if level=="B2" else "SERVICES")
	for s in [-1,1]:
		var p := Vector3(1.83*s,1.94,-14.33)
		m.box(coat,p,Vector3(.122,1.47,16.32))
		m.box("steel_dark",p-Vector3.UP*.649,Vector3(.167,.111,16.33))
		for i in 6:
			var at := Vector3(p.x,0,-6.43-i*3.13)
			m.box("steel_dark",at+Vector3.UP*roof*.5,Vector3(.163,roof,.211))
			m.box("metal_grey",at+Vector3.UP*.43,Vector3(.206,.86,.268))
			m.box("light_cool" if available else "light_amber",at+Vector3(-.086*s,2.23,0),Vector3(.049,.726,.088))
			if s>0:
				m.box("steel_dark",Vector3(0,roof-.19,at.z),Vector3(3.74,.29,.248))
		for z in [-20,-13,-8]:
			m.box("metal_galv",Vector3(s*1.67,.019,z),Vector3(.203,.036,2.6))
	m.box("steel_dark",Vector3(0,3.17,-6.12),Vector3(3.96,.66,.268))
	m.box("paint_orange",Vector3(-1.72,3.17,-5.972),Vector3(.23,.57,.057))
	k.label_at(level+"    /    "+title,Vector3(.108,3.17,-5.971),0,.319,26)
	if code.ends_with("-07"):
		m.box(coat,Vector3(10.5,2.09,-5.84),Vector3(4.11,3.98,.16))
		m.box("steel_dark",Vector3(10.5,2.54,-5.73),Vector3(3.76,2.16,.066))
		m.box("paint_orange",Vector3(10.49,1.77,-5.679),Vector3(3.75,.128,.063))
		k.label_at(level,Vector3(10.48,2.96,-5.68),0,.98,32)
		k.label_at(title,Vector3(10.48,2.161,-5.68),0,.331,28)
