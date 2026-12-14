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
	elif block.level!="":
		_buried(block)
	if k.visual:
		for deck in block.decks:
			_fixtures(block,deck)
			for shaft in deck.get("risers",[]):
				for j in int(shaft[4]):
					var p := Vector3(shaft[0],float(shaft[3])/shaft[4]*(j+.5)+1.96,shaft[1]+shaft[2]*(shaft[5]+.9))
					_lamp(p,3.45,true,.25)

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

func _racks(block: Node3D) -> void:
	for r in block.decks[0].rooms:
		if not (r[0].begins_with("Core") or r[0].begins_with("Compute")):
			continue
		# Leave the transverse fire aisle open beside the entry and a full
		# service aisle on either side of the paired internal rows.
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
				var m := k.interior
				m.box("steel_dark",p+Vector3.UP*1.16,Vector3(1.2,2.32,.75),.016)
				m.box("rubber",p+Vector3(-side*.604,1.16,0),Vector3(.036,2.2,.68))
				for u: float in [-.31,.31]:
					m.box("metal_galv",p+Vector3(side*.609,1.19,u),Vector3(.031,2.23,.024))
				for h: float in [.31,1.09,2.01]:
					m.box("metal_grey",p+Vector3(side*.615,h,0),Vector3(.045,.106,.64))
				m.tube("paint_orange",p+Vector3(side*.643,2.6,.05),p+Vector3(side*.643,1.11,.05),.026)
				m.tube("rubber",p+Vector3(side*.651,2.6,-.072),p+Vector3(side*.651,.31,-.072),.033)
				for i in 12:
					var u := p+Vector3(-side*.633,.26+.16*i,0)
					m.box("metal_grey",u,Vector3(.033,.131,.635),.006)
					m.box("steel_dark",u+Vector3(-side*.025,0,0),Vector3(.026,.084,.53))
					m.box("light_cool" if (i+j)%5 else "light_green",u+Vector3(-side*.043,0,.24),Vector3(.016,.024,.043))
				m.box("paint_orange",p+Vector3(-side*.614,2.22,0),Vector3(.03,.08,.64))
			for off in [-.22,.22]:
				k.interior.tube("metal_galv",Vector3(x+off,2.6,r[2]+.1),Vector3(x+off,2.6,r[4]-.1),.11)
			var end := float(r[6])*(n*.39+.04)
			var m := k.interior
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

func _exchange() -> void:
	for x: float in [-12.6,8.8,15.2]:
		for z: float in [-7.4,7.4]:
			_chiller(Vector3(x,0,z))
	if not k.visual:
		return
	var m := k.interior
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
	if not k.visual:
		return
	var m := k.interior
	for z: float in [-2.59,2.59]:
		m.box("steel_dark",p+Vector3(0,.93,z),Vector3(2.8,1.12,.4))
		m.box("paint_orange",p+Vector3(0,.5,z),Vector3(3.25,.2,.76))
	var center := p+Vector3.UP*2.64
	m.cyl("metal_galv",center,1.51,6.52,24,Vector3.BACK)
	for j in range(-3,4):
		m.cyl("steel_dark",center+Vector3(0,0,j*1.04),1.546,.081,24,Vector3.BACK)
	for side: int in [-1,1]:
		var end := center+Vector3.BACK*side*3.32
		m.cyl("steel_dark",end,1.62,.25,24,Vector3.BACK)
		m.cyl("metal_grey",end,1.375,.34,24,Vector3.BACK)
		m.cyl("paint_orange",end,.68,.84,18,Vector3.BACK)
		for i in 16:
			var bolt := end+Vector3(cos(i*TAU/16),sin(i*TAU/16),0)*1.49
			k.detail.cyl("metal_galv",bolt,.052,.33,6,Vector3.BACK)
		var u := p+Vector3(.56*side,4.65,1.98*side)
		m.cyl("paint_orange",u-Vector3.UP*.67,.28,1.59,12)
		m.tube("paint_orange",u,Vector3(u.x,u.y,14.76 if p.z>0 else -13.5),.28,-1,12)
		m.cyl("steel_dark",u-Vector3.UP*.32,.356,.13,12)
	var toward := -signf(p.z)
	var face := center+Vector3(1.31,-.74,toward*3.64)
	m.box("metal_grey",face,Vector3(.8,1.13,.37),.032)
	m.box("screen",face+Vector3(0,.16,toward*.194),Vector3(.6,.33,.024))
	for i in 4:
		m.cyl("light_green" if i==0 else "rubber",face+Vector3(i*.127-.19,-.21,toward*.194),.033,.054,8,Vector3.BACK)
