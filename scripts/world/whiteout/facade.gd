extends RefCounted
## Service elevations, working entrances and penthouse equipment.
## All face transforms look outward along their local +Z.
var k
var shell: MeshKit
var near: MeshKit
var trim: MeshKit
var code: String
var station: String
var sector: String
var w: float
var d: float
var height: float
var powered: bool
var rng := RandomNumberGenerator.new()
const INDUSTRY := ["D","G","H"]

func install(builder, name: String, half: Vector2, top: float) -> void:
	k = builder
	shell = k.exterior
	near = k.detail
	trim = k.intermediate
	code = name
	sector = code.left(1)
	rng.seed = hash(code)
	w = half.x
	d = half.y
	height = top
	var zone: Zone = k.host.get_parent()
	station = str(zone.terrain.plan.sites[code].name).to_upper()
	powered = not sector in zone.conditions.facility.disabled
	shell.box("concrete_white",Vector3(0,top+.07,0),Vector3(w*2+.38,.14,d*2+.38))
	for side in [1,-1]:
		var turn := 0.0 if side==1 else PI
		_push(Vector3(0,0,d*side),turn)
		_face(side)
		_portal(turn,side)
		_pop()
		turn = side*PI*.5
		_push(Vector3(w*side,0,0),turn)
		_return_face(side,turn)
		_pop()
	_plant()

func _push(origin: Vector3, yaw: float) -> void:
	var xf := Transform3D(Basis(Vector3.UP,yaw),origin)
	for m in [shell,near,trim]:
		m.push(xf)

func _pop() -> void:
	for m in [shell,near,trim]:
		m.pop()

func _face(side: int) -> void:
	var material := "metal_blue" if sector in ["F","A","C"] else "steel_dark"
	var industrial := sector in INDUSTRY
	var blade := Vector2(0,0)
	var gaps := [Vector2(-w+.32,-1.66),Vector2(1.66,w-.32)]
	for deck in k.host.decks:
		var y := float(deck.y)
		var roof: float = y+deck.h
		shell.box(material,Vector3(0,roof-.19,.08),Vector3(2*w,.39,.29))
		trim.box("metal_galv",Vector3(0,roof-.395,.18),Vector3(2*w,.052,.24))
		if y>.1:
			shell.box("concrete_white",Vector3(0,y+.03,.12),Vector3(2*w,.085,.37))
		if float(deck.h)>4.3:
			shell.box("metal_grey",Vector3(0,roof-.85,.032),Vector3(2*w,.96,.083))
			for j in 3:
				trim.box("steel_dark",Vector3(0,roof-.62-.22*j,.087),Vector3(2*w,.045,.064))
		if y==0:
			for sign_x in [-1,1]:
				var width := w-1.5
				shell.box("concrete_dark",Vector3(sign_x*(w+1.5)*.5,.34,.027),Vector3(width,.78,.11))
				shell.box("paint_orange",Vector3(sign_x*(w+1.5)*.5,.84,.048),Vector3(width,.24,.11))
		for line in deck.walls:
			if line[0]!=0 or line[4]<.27 or signf(line[1])!=side:
				continue
			for gap in line[5]:
				if gap[2]!="glass":
					continue
				var x := float(gap[0])*side
				var width := float(gap[1])
				_window(x,y,width)
				var left := x-width*.5-.08
				var right := x+width*.5+.08
				var kept := []
				for pair: Vector2 in gaps:
					if left>pair.x:
						kept.append(Vector2(pair.x,minf(pair.y,left)))
					if right<pair.y:
						kept.append(Vector2(maxf(pair.x,right),pair.y))
				gaps = kept
	for pair: Vector2 in gaps:
		if pair.y-pair.x>blade.y-blade.x:
			blade = pair
		if pair.y-pair.x>.44:
			shell.box("concrete_dark",Vector3((pair.x+pair.y)*.5,height*.5,.069),Vector3(.33,height,.17))
	if blade.y-blade.x>.59:
		var width := minf(4.8,blade.y-blade.x)
		var x := (blade.x+blade.y)*.5
		_vertical(x,width,1.28 if industrial else .68)
	for sign_x in [-1,1]:
		var x := float(sign_x)*(w-.093)
		shell.box(material,Vector3(x,height*.5,.1),Vector3(.24,height+.15,.3))
		trim.box("metal_galv",Vector3(x,height*.5,.26),Vector3(.135,height,.067))
		for y in range(1,ceili(height),2):
			near.box("steel_dark",Vector3(x,y,.307),Vector3(.189,.077,.048))
	# The heat main penetrates D01 from the cooling yard, below the high walk.
	if code in ["D01","C03","H01","G03","A01"]:
		var h: float = k.host.decks[0].h-.1
		var end := w-.71
		var start := 2.63 if code!="D01" else -w+1
		_walk(start,end,h,1.16)
	_parapet(w)

func _window(x: float,y: float,width: float) -> void:
	var at := Vector3(x,y,0)
	trim.box("metal_grey",at+Vector3(0,1.08,.103),Vector3(width+.32,.094,.28))
	trim.box("concrete_white",at+Vector3(0,1.15,.16),Vector3(width+.23,.067,.22))
	trim.box("steel_dark",at+Vector3(0,2.88,.099),Vector3(width+.33,.16,.34))
	for sign_x in [-1,1]:
		trim.box("steel_dark",at+Vector3(sign_x*(width*.5+.05),1.97,.071),Vector3(.102,1.88,.166))
	if powered and rng.randf()<(.47 if sector=="F" else .23):
		trim.box("light_warm" if sector!="C" else "light_cool",at+Vector3(0,2.64,-.24),Vector3(width-.17,.08,.06))
	for j in rng.randi_range(0,3):
		var pos := at+Vector3(rng.randf_range(-.47,.47)*width,1.14,.26)
		near.tube("concrete_white",pos,pos-Vector3.UP*rng.randf_range(.08,.35),.036,.004,5)

func _parapet(half: float) -> void:
	shell.box("steel_dark",Vector3(0,height+.24,.0),Vector3(half*2+.26,.32,.36))
	shell.box("concrete_white",Vector3(0,height+.47,.015),Vector3(half*2+.35,.15,.47))
	for j in ceili(half*.52):
		var pos := Vector3(rng.randf_range(-half,half),height+.45,.248)
		for chip in rng.randi_range(2,5):
			var root := pos+Vector3(chip*.094,0,0)
			trim.tube("concrete_white",root,root-Vector3.UP*rng.randf_range(.12,.71),.066,.004,5)

func _vertical(x: float, width: float, extra: float) -> void:
	var h := height+extra
	var pos := Vector3(x,h*.5,.14)
	shell.box("steel_dark",pos,Vector3(width,h,.32))
	var orange := minf(width-.18,1.27 if sector!="F" else .59)
	var accent := pos+Vector3((width-orange)*.5-.08,0,.195)
	shell.box("paint_orange",accent,Vector3(orange,h-.22,.13))
	shell.box("concrete_white",Vector3(x,h+.06,.16),Vector3(width+.07,.12,.62))
	if width-orange>1.52 and h>5.5:
		var emblem := Vector3(x-orange*.5,h-.99,.451)
		_mark(emblem,.66)
		var yaw := shell.xform.basis.get_euler().y
		var title := "BOREALIS" if sector=="A" else "EIDOLON"
		k.label_at(title,shell.xform*(emblem-Vector3.UP*.912),yaw,minf(.36,(width-orange)*.17),108)
		k.label_at(code,shell.xform*(emblem-Vector3.UP*2.11),yaw,minf(1.21,(width-orange)*.36),208)
	for i in range(1,ceili(h),2):
		trim.box("metal_grey",Vector3(x,i,.407),Vector3(width-.1,.03,.026))
		for sign_x in [-1,1]:
			near.cyl("metal_galv",Vector3(accent.x+sign_x*(orange*.5-.07),i+.08,.411),.029,.03,6,Vector3.BACK)

func _mark(p: Vector3, r: float) -> void:
	# Three folded enamel returns of the Eidolon insignia.
	var arms := [Vector3(0,1,0),Vector3(-.866,-.5,0),Vector3(.866,-.5,0)]
	for j in 3:
		var u: Vector3 = arms[j]
		var v: Vector3 = arms[(j+1)%3]
		var edge := u-v
		var peak := u+v
		var outline := [peak-edge*.38,peak,peak+edge*.35,peak*.69+edge*.25,peak*.66,peak*.66-edge*.28]
		for i in range(1,outline.size()-1):
			trim.poly("metal_white",[p+outline[0]*r,p+outline[i]*r,p+outline[i+1]*r],Vector3.BACK)
		trim.tube("metal_white",p+u*.14*r,p+u*.79*r,.038,.087,6)

func _portal(turn: float, side: int) -> void:
	var front := side==1
	var big := w>=14 and front
	var depth := 2.92 if big else 1.72
	var span := 6.17 if big else 4.08
	var name_y := 4.62 if code=="D01" else 3.97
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
	_threshold(front,depth,span,yaw)
	if big and height>4.8:
		var pos := Vector3(0,name_y,.36)
		var band := Vector3(4.95,1.09,.27)
		if code=="D01":
			band = Vector3(10.32,1.96,.27)
		shell.box("steel_dark",pos,band)
		shell.box("paint_orange",pos+Vector3(-band.x*.5+.14,0,.15),Vector3(.22,band.y,.08))
		k.label_at(station,shell.xform*(pos+Vector3(.13,0,.15)),yaw,minf(.66,(band.x-.5)*1.48/station.length()),128)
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
		k.label_at("PLANT  /  "+code,near.xform*(p+Vector3(0,.299,.157)),yaw,.052,15)
		for j in 7:
			near.box("steel_dark",p+Vector3(.098,.202-j*.023,.143),Vector3(.143,.012,.014))
		var grip := p+Vector3(-.104,-.036,.218)
		near.box("steel_dark",grip,Vector3(.081,.411,.106),.019)
		for end in [-1,1]:
			near.box("steel_dark",grip+Vector3(0,end*.174,-.023),Vector3(.132,.108,.151),.019)
		var previous := grip-Vector3.UP*.2
		for j in range(1,13):
			var a := j*PI/12
			var next := p+Vector3(-.104*cos(a),-.24-.354*sin(a),.203)
			near.tube("steel_dark",previous,next,.013,-1,6)
			previous = next
		near.cyl("light_amber" if powered else "steel_dark",p+Vector3(.093,-.067,.165),.044,.035,12,Vector3.BACK)
		near.tube("metal_galv",p+Vector3(.11,.32,0),Vector3(-1.8,2.94,.222),.026)
		for y in [2.13,2.68]:
			near.box("steel_dark",Vector3(-1.8,y,.19),Vector3(.099,.034,.144))
	# Melt freezes at the two drip corners, out of the main flow of traffic.
	for side in [-1,1]:
		var drip := Vector3(side*(span*.5-.26),3.266,depth+.082)
		near.box("concrete_white",drip,Vector3(.477,.092,.094),.027)
		for j in 5:
			var tip := drip+Vector3(.087*(j-2),0,0)
			var drop := .074+absf(.19*sin(j*2.7+float(side)*w))
			near.tube("concrete_white",tip,tip-Vector3.UP*drop,.046,.004,6)

func _walk(a: float,b: float,level: float,depth: float) -> void:
	var center := Vector3((a+b)*.5,level,.08+depth*.5)
	var length := b-a
	shell.box("steel_dark",center-Vector3.UP*.093,Vector3(length,.2,depth))
	trim.box("concrete_white",center+Vector3.UP*.039,Vector3(length,.075,depth))
	var count := ceili(length/2.26)
	var far := .06+depth
	for i in count+1:
		var x := lerpf(a,b,float(i)/count)
		trim.box("steel_dark",Vector3(x,level+.47,far),Vector3(.069,1.18,.064))
		if i%2==0:
			trim.tube("metal_grey",Vector3(x,level-.76,.065),Vector3(x,level-.1,far-.08),.061)
	for y in [.54,1.08]:
		trim.box("paint_orange",Vector3(center.x,level+y,far),Vector3(length,.064,.068))
	trim.box("paint_orange",Vector3(center.x,level+.13,far),Vector3(length,.17,.069))

func _return_face(side: int,yaw: float) -> void:
	_parapet(d)
	for i in range(-floori(d)+1,floori(d),4):
		if code in ["C01","C02"] and absf(i)<4:
			continue
		shell.box("concrete_dark",Vector3(i,height*.5,.094),Vector3(.42,height,.23))
	var x := d*.61
	_vertical(-x,minf(2.39,d*.37),1.73 if w>16 else .66)
	if d>6.8:
		var scale := minf(height*.36,d*.27)
		var pos := Vector3(x,minf(height*.61,6.55),.29)
		shell.box("concrete_dark",pos,Vector3(2.49*scale,1.18*scale,.26))
		k.label_at(code,shell.xform*(pos+Vector3(0,0,.14)),yaw,scale,260)
		if height>6:
			shell.box("paint_orange",pos-Vector3.UP*scale*.68,Vector3(2.46*scale,.23,.24))
	if sector=="C" and code!="C03":
		return
	if sector in INDUSTRY and d>7:
		for j in 2:
			var start := Vector3(-d*.27+j*.89,.39,.44)
			shell.tube("paint_orange",start,start+Vector3.UP*(height+.44),.34,-1,10)
			shell.tube("paint_orange",start+Vector3.UP*(height+.37),start+Vector3(0,height+.37,-2.8),.34,-1,10)
			for h in range(1,ceili(height),2):
				trim.cyl("steel_dark",start+Vector3.UP*h,.37,.143,12)
				trim.box("metal_grey",start+Vector3(0,h,-.26),Vector3(.28,.28,.47))
			shell.cyl("steel_dark",start+Vector3(0,height+.08,-2.8),.43,.78,10)
	elif d>6.2:
		var size := minf(4,d*.47)
		var center := Vector3(0,height-.98,.194)
		shell.box("steel_dark",center,Vector3(size,1.66,.32))
		for j in 9:
			trim.box("metal_galv",center+Vector3(0,.70-j*.17,.22),Vector3(size-.19,.058,.21),0,Vector3(19,0,0))

func _plant() -> void:
	var industrial := sector in INDUSTRY
	var pos := Vector3(-w*.37,height+.13,-d*.19)
	var length := minf(w*.85,14.0)
	var tall := 3.14 if industrial or code in ["A01","B01"] else 1.79
	shell.box("steel_dark",pos+Vector3.UP*(tall*.5),Vector3(length,tall,3.35))
	shell.box("concrete_white",pos+Vector3.UP*(tall+.085),Vector3(length+.19,.19,3.52))
	var count := maxi(1,floori(length/2.6))
	for j in count:
		var x := ((j+.5)/count-.5)*length
		var vent := pos+Vector3(x,tall*.51,1.76)
		shell.box("metal_grey",vent,Vector3(length/count-.18,tall*.74,.21))
		for i in 7:
			trim.box("steel_dark",vent+Vector3(0,(i-3)*tall*.092,.137),Vector3(length/count-.4,.103,.08))
	if industrial or code in ["A01","B01","B03","E01","C02"]:
		_push(Vector3(0,0,d-1.6),0)
		_walk(-w*.77,w*.79,height+.23,.86)
		_pop()
		var base := Vector3(w*.55,height+.1,-d*.34)
		var stack := sector in ["D","H"]
		var rise := 10.7 if stack else (14.2 if code in ["A01","B01"] else 6.1)
		for j in (2 if stack else 1):
			var p := base+Vector3(j*1.97,0,0)
			var size := .83 if stack else .23
			shell.tube("metal_grey",p,p+Vector3.UP*rise,size,size*.61,12)
			for i in 4:
				shell.cyl("paint_orange" if i%2==0 else "steel_dark",p+Vector3.UP*(rise-i*.64),size*.78,.36,10)
			if not stack:
				for a in [-1,1]:
					shell.box("metal_galv",p+Vector3(.63*a,rise*.74,0),Vector3(.16,2.24,.32))
					trim.box("steel_dark",p+Vector3(.34*a,rise*.7,0),Vector3(.74,.11,.18))
					trim.tube("steel_dark",p+Vector3.UP*rise*.74,p+Vector3(a*3.1,0,1.93),.026)
			shell.cyl("light_red",p+Vector3.UP*(rise+.29),.123,.21,8)
