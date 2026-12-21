extends RefCounted
## Window hardware, threshold fittings and rear service entrances.
## All face transforms look outward along their local +Z.
var k
var shell: MeshKit
var near: MeshKit
var trim: MeshKit
var code: String
var sector: String
var w: float
var d: float
var powered: bool
var rng := RandomNumberGenerator.new()
const INDUSTRY := ["D","G","H"]
const Aftermath := preload("res://scripts/world/whiteout/aftermath.gd")
var aftermath: Aftermath

func install(builder, name: String, half: Vector2, top: float) -> void:
	k = builder
	shell = k.exterior
	near = k.detail
	aftermath = Aftermath.new(near,k.labels,k.host)
	trim = k.intermediate
	code = name
	sector = code.left(1)
	rng.seed = hash(code)
	w = half.x
	d = half.y
	var zone: Zone = k.host.get_parent()
	powered = not sector in zone.conditions.facility.disabled
	if code not in preload("res://scripts/world/whiteout/service_buildings.gd").SITES:
		shell.box("concrete_white",Vector3(0,top+.07,0),Vector3(w*2+.38,.14,d*2+.38))
	for sign_z in [-1,1]:
		var angle := 0.0 if sign_z>0 else PI
		_push(Vector3(0,0,sign_z*d),angle)
		_reveals(sign_z)
		if sign_z>0:
			_threshold(true,3.62 if code in ["A01","D01"] else 3.18,minf(w,7.6),angle)
			if code in ["D01","C03","G02"]:
				aftermath.cabinet(-3.42,code=="D01")
		else:
			_portal(angle)
		aftermath.entrance(code,sign_z>0)
		_pop()
	aftermath.finish()

func _push(origin: Vector3, yaw: float) -> void:
	var xf := Transform3D(Basis(Vector3.UP,yaw),origin)
	for m in [shell,near,trim]:
		m.push(xf)

func _pop() -> void:
	for m in [shell,near,trim]:
		m.pop()

func _reveals(side: int) -> void:
	for deck in k.host.decks:
		for line in deck.walls:
			if line[0]!=0 or line[4]<.27 or signf(line[1])!=side:
				continue
			for gap in line[5]:
				if gap[2]=="glass":
					_window(gap[0]*side,deck.y,gap[1])

func _window(x: float,y: float,width: float) -> void:
	var at := Vector3(x,y,0)
	trim.box("metal_grey",at+Vector3(0,1.08,.103),Vector3(width+.32,.094,.28))
	trim.box("concrete_white",at+Vector3(0,1.15,.16),Vector3(width+.23,.067,.22))
	trim.box("steel_dark",at+Vector3(0,2.88,.099),Vector3(width+.33,.16,.34))
	for sign_x in [-1,1]:
		trim.box("steel_dark",at+Vector3(sign_x*(width*.5+.05),1.97,.071),Vector3(.102,1.88,.166))
	if powered and rng.randf()<(.23 if sector=="F" else .12):
		trim.box("light_warm" if sector!="C" else "light_cool",at+Vector3(0,2.64,-.24),Vector3(width-.17,.08,.06))
	if y==0:
		var roll := posmod(hash(str(near.xform*at)+code),100)
		if roll<64 or absf(x)<5:
			aftermath.runoff(x+width*.14*sin(x),width*.67,roll%2==0)
		# Quarantine ribbons fixed to the two steel jambs, never the glass.
		var sealed := code in ["C02","F04","C04","E01","A01","G03"]
		if (absf(x)<5.6 and sealed and (x>0 or sector=="C")) or roll<7:
			_ribbon(x,width,1 if x>0 else -1,roll)
			if roll%3==1 or code in ["C02","F04"]:
				_ribbon(x,width,-1 if x>0 else 1,roll+7)
	for j in rng.randi_range(0,3):
		var pos := at+Vector3(rng.randf_range(-.47,.47)*width,1.14,.26)
		near.tube("concrete_white",pos,pos-Vector3.UP*rng.randf_range(.08,.35),.036,.004,5)

func _ribbon(x: float, width: float, slope: int, roll: int) -> void:
	var rise := slope*(.43+.094*(roll%8))
	var center := Vector3(x,1.95+.08*sin(roll),.172+.009*slope)
	var half := Vector3(width+.1,rise,0)*.5
	var torn := roll%3==0 or (code=="C02" and x>0 and slope<0)
	for s: int in [-1,1]:
		var pin := center+half*s
		near.box("metal_grey",pin,Vector3(.071,.171,.061),0,Vector3(0,0,6*s))
		if torn:
			var fold := pin+Vector3(-.27*s,-.08,0)
			var end := fold+Vector3(-.12*s,-(.32 if s*slope<0 else .89),0)
			_band(pin,fold)
			_band(fold,end)
	if not torn:
		_band(center-half,center+half)

func _band(a: Vector3, b: Vector3) -> void:
	var length := a.distance_to(b)
	near.push_at((a+b)*.5,Vector3(0,0,rad_to_deg(atan2(b.y-a.y,b.x-a.x))))
	near.box("warning_yellow",Vector3.ZERO,Vector3(length,.092,.006))
	for i in floori(length/.21):
		var p := Vector3(.109+i*.21-length*.5,0,.004)
		near.quad("rubber",p+Vector3(-.072,-.046,0),p+Vector3(.009,-.046,0),
			p+Vector3(.072,.046,0),p+Vector3(-.009,.046,0),Vector3.BACK)
	near.pop()

func _portal(turn: float) -> void:
	var depth := 1.72
	var span := 4.08
	var yaw := turn
	shell.box("steel_dark",Vector3(0,3.09,depth*.5),Vector3(span,.31,depth+.09))
	shell.box("concrete_white",Vector3(0,3.31,depth*.5),Vector3(span+.085,.14,depth+.175))
	shell.box("paint_orange",Vector3(0,3.11,depth+.064),Vector3(span,.17,.054))
	for sign_x in [-1,1]:
		var x := float(sign_x)*1.466
		shell.box("steel_dark",Vector3(x,1.46,.085),Vector3(.195,2.92,.22))
		trim.box("metal_galv",Vector3(x,1.69,.217),Vector3(.139,2.36,.074))
		for i in 5:
			near.box("paint_orange",Vector3(x,.21+i*.224,.263),Vector3(.151,.096,.036),0,Vector3(0,0,18))
		trim.tube("steel_dark",Vector3(x,2.14,.18),Vector3(x,2.98,depth*.77),.085)
		trim.box("steel_dark",Vector3(x,2.85,depth*.5),Vector3(.11,.17,depth))
		var lamp := Vector3(sign_x*.91,2.89,depth*.59)
		trim.box("steel_dark",lamp,Vector3(.64,.14,.37))
		trim.box("light_warm" if powered else "light_amber",lamp-Vector3.UP*.079,Vector3(.55,.044,.29))
		for j in 4:
			near.box("metal_galv",lamp+Vector3((j-1.5)*.14,-.106,0),Vector3(.015,.02,.34))
	var plate := Vector3(0,2.599,depth-.14)
	shell.box("steel_dark",plate,Vector3(2.39,.69,.115))
	trim.box("paint_orange",plate+Vector3(-1.09,0,.064),Vector3(.099,.50,.03))
	k.label_at(code,trim.xform*(plate+Vector3(0,0,.066)),yaw,.57)
	_threshold(false,depth,span,yaw)
	var lamp := OmniLight3D.new()
	lamp.position = shell.xform*Vector3(0,2.62,depth*.61)
	lamp.light_color = Color(1,.69,.4) if powered else Color(1,.35,.11)
	lamp.omni_range = 6.7
	lamp.light_energy = 4.6 if powered else 1.7
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 55
	lamp.distance_fade_length = 25
	k.host.add_child(lamp)

func _threshold(front: bool, depth: float, span: float, yaw: float) -> void:
	# A recessed scraper tray, bright wear on the teeth, sand in the foot
	# channels. Keep it below the door sweep and flush with the snow apron.
	var width := 2.42 if sector in INDUSTRY else 1.89
	var length := 1.43 if front else .82
	var base := Vector3(0,-.122,.13+length*.5)
	trim.box("steel_dark",base,Vector3(width,.028,length))
	for side in [-1,1]:
		near.box("metal_grey",base+Vector3(side*width*.49,.015,0),Vector3(.039,.025,length))
		near.box("metal_galv",base+Vector3(0,.014,side*(length*.5-.025)),Vector3(width,.025,.048))
	for j in range(1,floori(length/.058)):
		var at := base+Vector3(0,.018,.058*j-length*.5)
		near.box("metal_grey",at,Vector3(width-.074,.014,.018))
		if j%4!=0:
			near.box("metal_galv",at+Vector3(.15*sin(j*.79),.008,0),Vector3(.49+.24*cos(j),.002,.013))
	# Enclosed wall phone on a backplate. A flexible cord loops under
	# the handset. The covered conduit follows the sunken jamb to the lamps.
	if front:
		var p := Vector3(-1.91,1.53,.222)
		trim.box("steel_dark",p,Vector3(.502,.779,.23),.017)
		near.box("metal_galv",p+Vector3(0,0,.122),Vector3(.443,.712,.033),.009)
		near.box("paint_orange",p+Vector3(0,.297,.145),Vector3(.435,.104,.018))
		k.label_at("CALL  /  "+code,near.xform*(p+Vector3(0,.299,.157)),yaw,.052,15)
		for j in 7:
			near.box("steel_dark",p+Vector3(.098,.202-j*.023,.143),Vector3(.143,.012,.014))
		var dropped := code in ["A01","B01","C03","D03","E01","E04","F04","G03","G04","H02"]
		var grip := p+(Vector3(-.033,-.933,.243) if dropped else Vector3(-.104,-.036,.218))
		near.push_at(grip,Vector3(0,0,-13 if dropped else 0))
		near.box("steel_dark",Vector3.ZERO,Vector3(.081,.411,.106),.019)
		for end in [-1,1]:
			near.box("steel_dark",Vector3(0,end*.174,-.023),Vector3(.132,.108,.151),.019)
		near.pop()
		var previous := grip+(Vector3(.047,.212,0) if dropped else -Vector3.UP*.2)
		for j in range(1,13):
			var a := j*PI/12
			var next := p+Vector3(-.104*cos(a),-.24-.354*sin(a),.203)
			if dropped:
				next = grip+Vector3(.047+.09*j/12+.018*sin(a*2),.212+.481*j/12,-.04*j/12)
			near.tube("steel_dark",previous,next,.013,-1,6)
			previous = next
		near.cyl("light_amber" if powered else "steel_dark",p+Vector3(.093,-.067,.165),.044,.035,12,Vector3.BACK)
		near.tube("metal_galv",p+Vector3(.11,.32,0),Vector3(-1.8,2.94,.222),.026)
		for y in [2.13,2.68]:
			near.box("steel_dark",Vector3(-1.8,y,.19),Vector3(.099,.034,.144))
		# The new entrance canopies carry their own ice along their true edge.
		return
	# Melt freezes at the two drip corners, out of the main flow of traffic.
	for side in [-1,1]:
		var drip := Vector3(side*(span*.5-.26),3.266,depth+.082)
		near.box("concrete_white",drip,Vector3(.477,.092,.094),.027)
		for j in 5:
			var tip := drip+Vector3(.087*(j-2),0,0)
			var drop := .074+absf(.19*sin(j*2.7+float(side)*w))
			near.tube("concrete_white",tip,tip-Vector3.UP*drop,.046,.004,6)
