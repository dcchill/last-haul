extends "res://scripts/world/whiteout/fabrication.gd"
## Borealis outbuildings. The lower panels and working doors come from the
## room survey. Each upper volume serves the working bay immediately below.
const SITES := ["B04","C04","F06","F07"]
const WOOD := "wood_dark"
const ENAMEL := "metal_white"

func build() -> void:
	# Carry the outer edge of each covered route on surveyed footings.
	# All ground-level columns exist in the physics build as well.
	match code:
		"B04":
			for x in [2.7,w-.2]:
				footing(DARK,x,d+3.23,.24,.29,4.52)
		"C04":
			for x in [-w+.32,-2.45,2.45,w-.32]:
				footing(ENAMEL,x,-d-3.6,.29,.34,3.56)
			for s in [-1,1]:
				var span := 9.01 if s<0 else 6.19
				var mid := .78 if s<0 else 3.71
				for x in [mid-span*.45,mid+span*.45]:
					footing(ENAMEL,s*(w+.63),-s*x,.88,.22,7.39 if s<0 else 5.62)
		"F06":
			for x in [-w+.31,-2.66,2.66]:
				footing(DARK,x,-d-3.02,.24,.27,3.47)
			for x in [-2.61,w-.32]:
				footing(DARK,x,d+2.97,.24,.27,3.28)
		"F07":
			for x in [-w+.46,w-.46]:
				footing(WOOD,x,d+2.91,.26,.29,4.49)
	if code in ["C04","F06"]:
		_returns()
	if code!="C04":
		footing(BASE,-w-.36,2.04,.782,2.35,.71)
		k.solid(Vector3(-w-.338,1.49,2.04),Vector3(.66,1.58,2.31),Vector3.ZERO,"metal")
	if not k.visual:
		return
	match code:
		"B04": _cable_shop()
		"C04": _decon()
		"F06": _wash_house()
		"F07": _refuge()
	if code!="C04":
		_switchboard()
	# Keep the call station and swipe readers on the sheltered portal.
	for s in [-1,1]:
		box(DARK,s*1.45,1.49,d+.124,.24,3,.35)
		t.box(ZINC,Vector3(s*1.45,1.42,d+.33),Vector3(.122,2.79,.084))

func _switchboard() -> void:
	turn(Vector3(-w,0,2.04),-90)
	box(DARK,0,1.49,.338,2.31,1.58,.66,.021)
	var paint := FLUTE if code=="B04" else SKIN
	for j in 3:
		var x := (j-1)*.759
		t.box(paint,Vector3(x,1.49,.685),Vector3(.744,1.53,.066),.013)
		grille(x,1.926,.677,.562,.347,4)
		n.box(ZINC,Vector3(x,1.653,.723),Vector3(.229,.084,.019),.006)
		n.box(DARK,Vector3(x+.247,1.39,.737),Vector3(.091,.221,.046),.013)
		n.cyl(ZINC,Vector3(x+.247,1.39,.781),.027,.076,8,Vector3.BACK)
		for i in 2:
			var u := x-.13+i*.26
			line(t,ZINC,[Vector3(u,2.21,.44),Vector3(u,2.72+i*.24,.44),
				Vector3(u,2.72+i*.24,0)],.063,10)
	for x in [-1.19,1.19]:
		m.tube(DARK,Vector3(x,2.43,.024),Vector3(x,3.26,1.08),.067)
	cap(0,3.42,.562,2.96,1.24,paint,.169)
	restore()

# The steel or timber roof, soffit, sloped gable and side return share their
# exact endpoints. z0 and z1 are the eaves beyond the two occupied end walls.
func _pitch(a: Vector2,b: Vector2,z0: float,z1: float,skin: String) -> void:
	var delta := b-a
	var mid := (a+b)*.5
	var angle := Vector3(0,0,rad_to_deg(delta.angle()))
	var p := Vector3(mid.x,mid.y,(z0+z1)*.5)
	var timber := skin==WOOD
	m.box(DARK if not timber else WOOD,p,Vector3(delta.length(),.29,z1-z0),.016,angle)
	m.box(ICE,p+Vector3.UP*.225,Vector3(delta.length()+.047,.198,z1-z0+.093),.047,angle)
	var lo := maxf(a.x,-w)
	var hi := minf(b.x,w)
	var start := a.y+(lo-a.x)*delta.y/delta.x
	var end := a.y+(hi-a.x)*delta.y/delta.x
	for s in [-1,1]:
		var z: float = s*d
		m.quad(skin,Vector3(lo,h,z),Vector3(hi,h,z),Vector3(hi,end,z),Vector3(lo,start,z),Vector3.BACK*s)
		var z_edge := z1 if s>0 else z0
		var projection := absf(z-z_edge)
		m.box(skin,Vector3(mid.x,mid.y-.047,z_edge),Vector3(delta.length()+.013,.263,.097),.009,angle)
		m.box(ZINC,Vector3(mid.x,mid.y+.061,z_edge+.055*s),Vector3(delta.length(),.058,.042),0,angle)
		for j in ceili(hi-lo):
			var x := lerpf(lo,hi,(j+.5)/ceili(hi-lo))
			var y := start+(x-lo)*delta.y/delta.x
			t.box("wood" if timber else DARK,Vector3(x,y-.24,(z_edge+z)*.5),Vector3(.112,.236,projection),0,angle)
	var side := -1 if a.y<b.y else 1
	var edge := lo if side<0 else hi
	var rise := (start if side<0 else end)-h
	var gutter := a if side<0 else b
	box(skin,edge,h+rise*.5,0,.164,rise,d*2)
	# Twin rails on cleats hold a sliding snow slab away from the gutter.
	for offset in [.65,1.12]:
		var x: float = gutter.x-side*offset
		var y: float = gutter.y+absf(delta.y/delta.x)*offset+.44
		m.tube(ZINC,Vector3(x,y,z0+.18),Vector3(x,y,z1-.18),.043)
		for j in ceili((z1-z0)/2.1):
			t.box(DARK,Vector3(x,y-.172,lerpf(z0,z1,(j+.5)/ceili((z1-z0)/2.1))),Vector3(.084,.49,.086))
	box(DARK,gutter.x,gutter.y-.084,p.z,.256,.212,z1-z0,.031)
	# Return water to the corner leader on the original insulated shell.
	var leader: float = side*(w-.157)
	for s in [-1,1]:
		var y := gutter.y-.18
		var z: float = s*(d+.328)
		line(t,ZINC,[Vector3(gutter.x,y+.11,z),Vector3(gutter.x,y-.13,z),
			Vector3(leader,y-.13,z),Vector3(leader,h-.083,z)],.078,10)
	for j in 6:
		var root := Vector3(gutter.x+.086*side,gutter.y-.155,z1-.15-j*.078)
		n.tube(ICE,root,root-Vector3.UP*(.175+.118*cos(j*17)),.043,.004,8)

# Windward joint between two roof pitches of unequal height. The slatted
# opening provides a recessed, snow-protected air path over the wet bay.
func _monitor(split: float,low: float,high: float,side: int,finish: String) -> void:
	var rise := high-low
	turn(Vector3(split,(high+low)*.5,0),90*side)
	box(finish,0,0,0,d*2,rise,.21)
	var count := ceili(d*.54)
	for j in count:
		var pitch := d*2/count
		grille(-d+pitch*(j+.5),0,.135,pitch-.39,rise-.33,7)
	restore()
	for s in [-1,1]:
		box(ZINC,split,(high+h)*.5,s*(d+.055),.18,high-h,.16)

func _sign(width: float,depth: float,top: float) -> void:
	var title := str(k.host.get_parent().terrain.plan.sites[code].name).to_upper()
	var small := code in ["C04","F06"]
	if small:
		width = 3.46
	var at := Vector3(0,top-(.208 if small else .288),d+depth)
	box(DARK,0,at.y,at.z,width,.395 if small else .555,.136,.018)
	box(FIRE,-width*.5+1,at.y,at.z+.074,.056,.303 if small else .47,.021)
	label(code,-width*.5+.57,at.y,at.z+.086,.212 if small else .263,64)
	label(title,.51,at.y,at.z+.086,minf(.311,(width-1.34)*1.51/title.length()),72)
	for s in [-1,1]:
		bulkhead(Vector3(s*(width*.5-.18),top+.13,at.z),code=="C04")
		t.box(WARM if powered else DARK,Vector3(s*1.18,3.002,d+1.37),Vector3(.134,.085,1.92))
	lamp(Vector3(0,2.56,d+1.41),6.41,4.13,code=="C04")

func _column(x: float,z: float,top: float,dir: float) -> void:
	var stock := WOOD if code=="F07" else DARK
	var p := Vector3(x,top-.76,z)
	m.tube(stock,p,p+Vector3(dir*1.07,.81,0),.095,-1,8)
	m.tube(stock,p,p+Vector3(0,.81,-signf(z)*1.03),.095,-1,8)
	t.box(ZINC,Vector3(x,.581,z),Vector3(.29,.41,.331),.013)
	for s in [-1,1]:
		for y in [.46,.71,top-.77]:
			n.cyl(ZINC if y>1 else DARK,Vector3(x,y,z+s*.166),.034,.047,6,Vector3.BACK)
	if code!="F07":
		for i in 3:
			t.box(FIRE,Vector3(x,1.04+i*.238,z),Vector3(.266,.097,.318),.009)

func _flue(x: float,z: float,foot: float,rise: float,r: float) -> void:
	var axis := Vector3(x,foot,z)
	m.tube(ZINC,axis,axis+Vector3.UP*rise,r,-1,24)
	m.tube(DARK,axis,axis+Vector3.UP*.7,r*1.68,r*1.12,24)
	for y in [.72,rise-.42]:
		t.cyl(DARK,axis+Vector3.UP*y,r*1.13,.079,24)
	m.cyl(DARK,axis+Vector3.UP*rise,r*.94,.28,20)
	m.tube(ZINC,axis+Vector3.UP*(rise+.13),axis+Vector3.UP*(rise+.28),r*1.45,r*.72,24)
	m.cyl(ICE,axis+Vector3.UP*(rise+.296),r*.83,.071,18)

func _wash_house() -> void:
	# Two spans bear at the laundry corridor wall. The high side carries
	# insulated air returns. Drum outlets pass through the low eave.
	_pitch(Vector2(-w-.72,4.69),Vector2(1.4,5.92),-d-.69,d+.73,FLUTE)
	_pitch(Vector2(1.4,7.65),Vector2(w+.94,4.82),-d-1.24,d+1.31,SKIN)
	_monitor(1.4,5.92,7.65,-1,SKIN)
	for side in [-1,1]:
		turn(Vector3(1.4,0,d*side),0 if side>0 else 180)
		grille(1.73*side,5.67,.109,2.64,1.39)
		for j in 4:
			var x := .29+j*1.94
			var rise := 3.39-x*.33
			box(DARK,x*side,h+rise*.5,.094,.104,rise,.158)
		restore()
	for z in [-3.86,-2.48,-1.10]:
		_flue(7.62,z,5.04,2.85,.344)
	turn(Vector3(w,0,-2.48),90)
	for x in [-1.38,0,1.38]:
		grille(x,2.75,.436,1.22,1.95,10)
		m.tube(ZINC,Vector3(x,1.83,.51),Vector3(x,1.83,.94),.251)
		line(m,"metal_grey",[Vector3(x,1.83,.83),Vector3(x,1.83,1.12),Vector3(x,4.34,1.12),Vector3(x,4.34,.06)],.207)
		flange(t,n,Vector3(x,2.21,1.12),Vector3.UP,.211,8)
		m.tube(DARK,Vector3(x,4.34,.093),Vector3(x,4.34,.291),.342,.224,24)
		for y: float in [2.58,3.48]:
			t.tube(DARK,Vector3(x,y,.371),Vector3(x,y,.981),.039,-1,12)
			t.cyl(ZINC,Vector3(x,y,1.12),.224,.094,24)
	restore()
	# Separate receiving at the back and collection under the front return.
	cap(-3.3,3.83,-d-1.61,12.16,3.56,SKIN,.36)
	cap(3.11,3.62,d+1.53,12.68,3.41,SKIN,.34,true)
	for x in [-w+.31,-2.66,2.66]:
		_column(x,-d-3.02,3.47,1 if x<0 else -1)
	for x in [-2.61,w-.32]:
		_column(x,d+2.97,3.28,1 if x<0 else -1)
	box(DARK,3.11,3.14,d+2.97,12.39,.28,.171)
	for x in [-2.61,1.4,w-.32]:
		box(DARK,x,3.144,d+1.49,.155,.268,3)
	_sign(5.93,3.02,3.27)
	for z in [-d-2.88,d+2.79]:
		var x := -5.43 if z<0 else 5.18
		bulkhead(Vector3(x,3.09,z))
		t.box(DARK,Vector3(x,3.29,z),Vector3(.3,.4,.12))
		for s in [-1,1]:
			for i in 5:
				t.box("road_line",Vector3(x+1.37*s,-.098,z*.714+signf(z)*(.73*i)),Vector3(.096,.012,.49))

func _cable_shop() -> void:
	# The extended right-hand span carries the reel trolley. A narrow
	# suspended canopy protects the pedestrian entry beside the runway.
	cap(-2.52,4.51,0,7.88,11.18,FLUTE,.52)
	_pitch(Vector2(1.4,8.01),Vector2(6.82,5.87),-5.91,8.99,SKIN)
	_monitor(1.4,4.51,8.01,-1,SKIN)
	turn(Vector3(3.7,0,0),0)
	for s in [-1,1]:
		turn(Vector3(0,0,d*s),0 if s>0 else 180)
		grille(0,5.03,.11,3.63,1.24,7)
		restore()
	truss(Vector3(-1,4.51,8.23),Vector3(2.1,4.51,8.23),1.1,4)
	for x in [-1,2.1]:
		_column(x,8.23,4.52,-1 if x>0 else 1)
		box(DARK,x,4.29,6.58,.23,.42,3.41)
		var rise: float = 8.01-(x+2.3)*2.14/5.42-4.51
		box(DARK,x,4.51+rise*.5,8.23,.21,rise,.21)
	box(DARK,0,4.32,8.23,.266,.413,.246)
	for level in [3.78,4.12]:
		box(FIRE,0,level,6.93,.327,.081,4.13)
	box(FIRE,0,3.95,6.93,.097,.28,4.11)
	box(DARK,0,3.68,6.39,.49,.31,.62,.036)
	m.cyl(ZINC,Vector3(0,3.47,6.39),.166,.51,14,Vector3.RIGHT)
	for s in [-1,1]:
		t.tube("rubber",Vector3(.11*s,3.56,6.39),Vector3(.11*s,2.92,6.39),.024)
	box(FIRE,0,2.89,6.39,.32,.27,.25,.055)
	restore()
	cap(-1.12,3.37,d+1.36,7.12,2.86,FLUTE,.34)
	for x in [-4.36,2.18]:
		m.tube(DARK,Vector3(x,4.36,d+.03),Vector3(x,3.28,d+2.65),.061)
	_sign(4.53,2.63,3.07)
	# Cable entry conduits and the lightning mast on the uphill return.
	for x in [-1.92,-1.39,-.86]:
		line(m,ZINC,[Vector3(w,1.19,x),Vector3(w+.83,1.19,x),Vector3(w+.83,4.13,x),Vector3(w,4.13,x)],.129)
	beacon(2.47,7.48,-3.77,3.72)

func _refuge() -> void:
	_pitch(Vector2(-7.27,4.14),Vector2(0,7.57),-6.04,8.81,WOOD)
	_pitch(Vector2(0,7.57),Vector2(7.27,4.14),-6.04,8.81,WOOD)
	box(ZINC,0,7.72,1.38,.45,.27,14.92,.025)
	for s in [-1,1]:
		var x: float = s*(w-.46)
		_column(x,d+2.91,4.49,-s)
		m.tube(WOOD,Vector3(x,4.44,7.91),Vector3(0,7.29,7.91),.158,-1,8)
		m.tube(WOOD,Vector3(0,4.41,7.91),Vector3(x*.49,5.89,7.91),.138,-1,8)
		turn(Vector3(0,0,d*s),0 if s>0 else 180)
		for i in range(-15,16):
			var rise := 3.36-absf(i)*.179
			t.box("wood",Vector3(i*.37,4+rise*.5,.032),Vector3(.091,rise,.09))
		grille(0,5.03,.16,2.34,.91,6)
		restore()
	box(WOOD,0,4.42,d+2.91,11.54,.38,.263)
	box(WOOD,0,5.84,d+2.91,.284,2.89,.261)
	box(WOOD,0,3.129,d+1.57,5.2,.247,3.21)
	for x in [-2.42,2.42]:
		box(WOOD,x,3.75,d+2.91,.174,1.08,.188)
		box(WOOD,x,3.67,d+.16,.174,1,.33)
		m.tube(WOOD,Vector3(x,3.17,d+1.87),Vector3(x,4.44,d+2.91),.091,-1,8)
	_sign(5.04,3.07,3.07)
	_flue(4.92,-1.5,4.68,3.92,.261)
	_flue(-4.79,1.37,4.73,2.88,.206)

func _decon() -> void:
	# Independent dirty return above the change/disposal wing. The tank
	# room and fresh intake stay on the other side of the central passage.
	cap(0,4.35,0,w*2+.81,d*2+.65,ENAMEL,.37)
	plant(-5.71,4.41,.81,8.14,4.42,12.24,SKIN)
	plant(5.57,4.41,-3.81,8.04,2.23,6.37,ENAMEL)
	for j in 3:
		var x := -8.23+2.48*j
		_flue(x,2.49,8.87,1.67,.496)
		line(m,ZINC,[Vector3(x,6.92,-5.18),Vector3(x,6.92,-8.41),Vector3(x,2.32,-8.41),Vector3(x,2.32,-7.5)],.382)
		flange(t,n,Vector3(x,5.32,-8.41),Vector3.UP,.38)
		m.tube(DARK,Vector3(x,4.02,-8.41),Vector3(x,4.33,-8.41),.653,.433,28)
		t.cyl(ZINC,Vector3(x,4.342,-8.41),.448,.058,28)
		t.cyl(ZINC,Vector3(x,3.53,-8.41),.471,.082,28)
		flange(t,n,Vector3(x,2.32,-7.946),Vector3.BACK,.38,8)
		box(DARK,x,1.87,-7.71,1.91,1.83,.417,.029)
	for s in [-1,1]:
		turn(Vector3(s*w,0,0),s*90)
		var span := 9.01 if s<0 else 6.19
		var upper := 7.39 if s<0 else 5.62
		var mid := .78 if s<0 else 3.71
		grille(mid,upper-1.67,.36,span,3.19,13)
		box(SKIN,mid,upper-1.67,-.19,span,3.27,.956)
		cap(mid,upper+.13,.52,span+.89,1.64,ENAMEL,.26)
		restore()
	cap(0,3.93,-d-1.94,w*2+.56,4.07,SKIN,.37)
	for x in [-w+.32,-2.45,2.45,w-.32]:
		_column(x,-d-3.6,3.56,1 if x<0 else -1)
		box(DARK,x,3.42,-d-1.8,.174,.29,3.69)
	# The rear trolley route passes under the duct bends. Keep it separate
	# from the original 2 m gate and the rear entrance sign.
	box(DARK,0,3.46,-d-3.59,w*2,.24,.24)
	cap(3.77,3.49,d+2.11,13.16,4.46,ENAMEL,.44,true)
	for x in [-2.43,2.17,5.61,9.89]:
		m.tube(ZINC,Vector3(x,4.21,d+.12),Vector3(x,3.37,d+4.09),.064)
		box(SKIN,x,3.012,d+2.11,.142,.189,4.36)
	_sign(5.36,4.15,3.11)
	for x in [3.31,5.43,7.55]:
		var p := Vector3(x,4.38,2.33)
		m.cyl(ENAMEL,p+Vector3.UP*.79,.87,1.5,20)
		m.cyl(DARK,p+Vector3.UP*1.57,.92,.17,20)
		t.cyl(ZINC,p+Vector3.UP*1.67,.816,.086,20)
		line(m,ZINC,[p+Vector3.UP*.71,p+Vector3.UP*.71+Vector3.FORWARD*1.87,Vector3(x,5.86,-.81)],.162)
	rail(5.41,4.51,d-.38,8.06,FIRE)

# Opposing wind returns shelter the clean handoff and the soiled intake.
# Only the end bay is enclosed. Neither side crosses the gate or reader.
func _returns() -> void:
	for side: int in [-1,1]:
		var front := side>0
		var reach := (3.97 if front else 3.6) if code=="C04" else (2.97 if front else 3.02)
		var rise := (3.05 if front else 3.56) if code=="C04" else (3.28 if front else 3.47)
		var x := w-(.32 if code=="C04" or front else .31)
		if code=="C04" and front:
			footing(ENAMEL,x,d+reach,.22,.25,rise)
		var span := reach-.56
		var center := Vector3(side*x,0,side*(d+.43+span*.5))
		var cart := Vector3(-x+.82,0,-d-1.83)
		if not front:
			k.solid(cart+Vector3.UP*.85,Vector3(1.12,1.73,.846),Vector3.ZERO,"metal")
		k.solid(center+Vector3.UP*(rise-.28)*.5,Vector3(.177,rise+.28,span),Vector3.ZERO,"metal")
		if not k.visual:
			continue
		# +Z faces in, +X runs away from the facade on either elevation.
		turn(center,-90*side)
		_screen(span,rise,front)
		restore()
		if front:
			# Bridge the external drip edge back to the sloping roof line.
			box(DARK,x,rise-.087,d+reach*.5,.182,.171,reach)
		if not front:
			# Clear the dirty-air risers at C04 and leave the wash-house
			# window, trim and service phone untouched.
			turn(cart,180)
			_tender()
			restore()
	if k.visual:
		_bump_rails()

func _screen(span: float,rise: float,front: bool) -> void:
	var edge := span*.5
	var metal := ENAMEL if code=="C04" else SKIN
	# The louvred head spills the pressure above a solid upstand. Bolt
	# the retaining toes through the split cap into a continuous kerb.
	box(BASE,0,.023,0,span,.68,.231,.022)
	box(metal,0,1.138,0,span,1.59,.117,.014)
	for x: float in [-edge+.045,edge-.045]:
		box(DARK,x,(rise+.32)*.5,0,.098,rise-.32,.156,.008)
		t.box(ZINC,Vector3(x,.376,0),Vector3(.185,.034,.224),.004)
		for y: float in [.454,1.81,rise-.24]:
			n.cyl(ZINC,Vector3(x,y,.083),.024,.027,6,Vector3.BACK)
	for j in ceili(span/.24):
		var x := span*((j+.5)/ceili(span/.24)-.5)
		t.box(metal,Vector3(x,1.15,-.07),Vector3(.036,1.525,.037),.006)
	for y: float in [.41,1.94,rise-.08]:
		box(DARK,0,y,0,span,.087,.181,.008)
		t.box(ZINC,Vector3(0,y+.043,-.018),Vector3(span,.017,.237))
	for i in 5:
		var y := lerpf(2.01,rise-.157,(i+.5)*.2)
		m.box(metal,Vector3(0,y,0),Vector3(span-.15,.037,.213),.007,Vector3(-34,0,0))
	box(ICE,0,1.996,-.119,span,.043,.085,.016)
	# Leave a bank on the outer side only, tapered at the windward end.
	var previous := []
	for j in 17:
		var u := j/16.
		var x := (u-.5)*span
		var height := .32+.092*sin(u*PI)+.058*cos(u*14+span)-.16*u
		var row := []
		for i in 5:
			var v := i*.25
			var p := Vector3(x,(1.-v*v)*height-.035,-.096-v*(height+.176))
			if j in [0,16] or i==4:
				p.y = -.39
			if i>0 and j>0:
				m.quad(ICE,previous[i-1],previous[i],p,row[i-1],Vector3.UP)
			row.append(p)
		previous = row
	if front:
		t.box(ZINC,Vector3(0,1.204,.083),Vector3(span-.29,.135,.055),.009)
		_scoop(-.48,FIRE)
		_scoop(.29,SKIN if code=="C04" else ENAMEL)
		for x in [-.91,.76,.96]:
			n.tube(DARK,Vector3(x,1.203,.099),Vector3(x,1.203,.202),.016,-1,10)
			n.cyl(ZINC,Vector3(x,1.226,.202),.016,.068,10)
	else:
		t.tube(ZINC,Vector3(-edge+.061,.44,.12),Vector3(edge-.061,1.879,.12),.036,-1,10)

# Stamped scoop with folded cheeks, a wear strip and a hollow D grip.
func _scoop(x: float,paint: String) -> void:
	t.push_at(Vector3(x,.096,.167))
	var point := func(u: float,v: float) -> Vector3:
		return Vector3(u*(.249+.038*v),.415*(1.-v),.035+.136*v*v+.047*pow(absf(u),10))
	for j in 7:
		var v := j/7.
		var next := (j+1)/7.
		for i in 8:
			var u := i*.25-1.
			var a: Vector3 = point.call(u,v)
			var b: Vector3 = point.call(u+.25,v)
			var c: Vector3 = point.call(u+.25,next)
			var e: Vector3 = point.call(u,next)
			for sign_z in [-1,1]:
				t.quad(paint,a,b,c,e,Vector3.BACK*sign_z)
			if j==6:
				t.tube(ZINC,e,c,.014,-1,8,false)
			if i in [1,3,5,7] and j<6:
				t.tube(paint,a,e,.012,-1,8,false)
	t.tube(DARK,Vector3(0,.252,.085),Vector3(0,.513,0),.045,.025,16)
	t.cyl(ZINC,Vector3(0,.82,0),.021,.716,16)
	t.cyl("rubber",Vector3(0,.978,0),.024,.167,16)
	t.box(DARK,Vector3(0,1.108,0),Vector3(.091,.069,.089),.013)
	for side in [-1,1]:
		t.tube(paint,Vector3(0,1.169,0),Vector3(.091*side,1.312,0),.019,-1,12)
	t.cyl("rubber",Vector3(0,1.312,0),.024,.201,16,Vector3.RIGHT)
	t.pop()

# Staged transfer stock stays on a braked roll cage, off the main lane.
func _tender() -> void:
	for x: float in [-.473,.473]:
		for z: float in [-.343,.343]:
			var wheel := Vector3(x,-.016,z)
			t.cyl("rubber",wheel,.108,.061,20,Vector3.RIGHT)
			t.cyl(ZINC,wheel,.058,.077,14,Vector3.RIGHT)
			for s in [-1,1]:
				t.box(DARK,wheel+Vector3(.044*s,.061,0),Vector3(.014,.139,.093),.006)
			t.cyl(ZINC,wheel+Vector3.UP*.124,.069,.043,12)
			m.cyl(ZINC,Vector3(x,.933,z),.026,1.53,12)
		for y: float in [.41,.894,1.68]:
			t.cyl(ZINC,Vector3(x,y,0),.021,.702,10,Vector3.BACK)
		for j in 6:
			t.cyl(ZINC,Vector3(x,1.045,(j-2.5)*.096),.008,1.27,8)
	box(DARK,0,.145,0,1.12,.087,.844,.017)
	for i in 6:
		t.box(ZINC,Vector3(0,.195,(i-2.5)*.126),Vector3(1.06,.022,.117),.004)
	for y: float in [.41,1.05,1.68]:
		t.cyl(ZINC,Vector3(0,y,-.343),.022,.96,10,Vector3.RIGHT)
	# Returned rolls have different loads but use the same tie points.
	var rows := 2 if code=="F06" else 1
	for row in rows:
		for j in 3:
			var p := Vector3((j-1)*.298,.354+row*.297,.01*row)
			m.cyl("pbr_fabric_tan" if j==1 else "pbr_fabric_blue",p,.145,.624,24,Vector3.BACK)
			t.cyl(DARK,p+Vector3.BACK*.313,.041,.016,16,Vector3.BACK)
			for z: float in [-.218,.209]:
				t.cyl("rubber",p+Vector3.BACK*z,.15,.038,24,Vector3.BACK)
	# Put the second restraint on the outside of the first at the crossing.
	for x in [-.46,.46]:
		var face := .368 if x<0 else .4
		for point in [Vector3(x,.226,.367),Vector3(-x,1.046,.367)]:
			t.box(ZINC,point,Vector3(.072,.076,.084),.008)
		t.tube(FIRE,Vector3(x,.226,face),Vector3(-x,1.046,face),.016,-1,8)

func _bump_rails() -> void:
	# Follow only solid faces of the central corridor. Stop at every jamb.
	for wall in k.host.decks[0].walls:
		if wall[0]!=1 or absf(absf(wall[1])-1.4)>.01:
			continue
		var offset: float = wall[1]-signf(wall[1])*.11
		var cursor: float = wall[2]
		var cuts: Array = wall[5].duplicate()
		cuts.append([wall[3],0.])
		for cut in cuts:
			var end: float = cut[0]-cut[1]*.5
			var span := end-cursor-.36
			if span>.23:
				var at := Vector3(offset,.864,(end+cursor)*.5)
				t.box(ZINC,at,Vector3(.043,.192,span),.009)
				t.box(SKIN,at-Vector3.RIGHT*signf(offset)*.028,Vector3(.038,.133,span-.038),.012)
				t.box(DARK,Vector3(offset,.166,at.z),Vector3(.042,.327,span),.008)
			cursor = cut[0]+cut[1]*.5
