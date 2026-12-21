extends "res://scripts/world/whiteout/fabrication.gd"
## Mechanical control, emergency exhaust and assembly crane houses.
## All offsets start at the top of the existing load-bearing shell.

func build() -> void:
	turn(Vector3(0,h,0),0)
	match code:
		"D04": _control()
		"E02": _extraction()
		"G02": _crane()
	restore()

func _control() -> void:
	# Recess the watch gallery behind the brow. Carry the cantilever
	# over the portal on the two solid corner returns.
	cap(0,.55,d+1.02,w*2+1.63,3.23,BASE,.72)
	cap(0,-3.52,d+1.12,w*2+.64,2.83)
	rail(0,-3.37,d+2.34,2*w-.88,FIRE)
	for x in [-9.58,-5.57,-1.4,1.4,5.57,9.58]:
		box(DARK,x,-1.84,d+2.34,.164,3.47,.178)
		box(ZINC,x,-.36,d+1.34,.154,.311,2.55)
	for side in [-1,1]:
		var x: float = side*(w-.42)
		box(CAST,x,-1.87,d+.93,.81,3.41,1.87)
		m.tube(BASE,Vector3(x,-6.25,d+.04),Vector3(x,-3.79,d+2.24),.248,-1,8)
	# Thermal telemetry, jacketed return and a maintenance walk above
	# the repair side. A frost hood protects the exposed gauge bank.
	plant(-w*.46,.41,-2,8.18,4.81,9.27,SKIN)
	for s in [-1,1]:
		turn(Vector3(-w*.46+4.11*s,0,-2),90*s)
		grille(0,2.83,.11,7.75,2.91,12)
		restore()
	beacon(-7.94,5.23,-5.35,4.8)
	cap(-4.51,1.28,3.36,9.62,2.34,DARK,.37)
	rail(-4.51,1.39,4.34,9.55,FIRE)
	for x in [-8.45,-4.51,-.58]:
		box(DARK,x,.66,3.55,.235,.89,.272)
	for i in 2:
		var z := -4.6+4.93*i
		line(m,ZINC,[Vector3(-.59,3.26,z),Vector3(6.73,3.26,z),
				Vector3(6.73,.32,z)],.609)
		flange(t,n,Vector3(3.68,3.26,z),Vector3.RIGHT,.61)
		box(FLUTE,6.73,.78,z,2.24,1.16,2.27,.061)
		for x in [1.14,5.2]:
			m.cyl(DARK,Vector3(x,3.26,z),.71,.18,16,Vector3.RIGHT)
			box(DARK,x,1.5,z,.26,2.33,.27)
			box(FIRE,x,.57,z,.66,.46,.72)
	turn(Vector3(w,0,0),90)
	for x in [-4.64,0,4.64]:
		grille(x,-2.87,.214,3.71,1.32,6)
	restore()

func _extraction() -> void:
	# Each response stall has a short tailpipe pickup. The three risers
	# collect into a screened fan bank clear of the vehicle headroom.
	plant(3.82,.33,0,6.42,4.19,16.41,SKIN)
	for side in [-1,1]:
		turn(Vector3(3.82+side*3.21,0,0),side*90)
		for j in 3:
			grille((j-1)*5.36,2.28,.12,4.96,2.86,12)
		restore()
	for j in 3:
		var z := 1.24+j*3.14
		box(FLUTE,11.98,.94,z,2.02,1.47,2.08,.062)
		line(m,ZINC,[Vector3(11.98,1.53,z),Vector3(11.98,3.04,z),Vector3(6.94,3.04,z)],.576)
		flange(t,n,Vector3(9.52,3.04,z),Vector3.RIGHT,.582)
		var p := Vector3(3.82,4.49,(j-1)*5.82)
		m.cyl(DARK,p+Vector3.UP*.27,.996,.62,24)
		m.tube(ZINC,p+Vector3.UP*.52,p+Vector3.UP*2.69,.725,1.026,24)
		t.cyl(DARK,p+Vector3.UP*2.71,1.063,.12,24)
		t.cyl(FLUTE,p+Vector3.UP*2.78,.964,.03,24)
	cap(-.21,.89,0,2.4,17.43,DARK,.46)
	turn(Vector3(-1.26,1,0),-90)
	rail(0,0,0,17.05,FIRE)
	restore()
	# Radio repeater for the response crews. Its kick braces terminate
	# on a common steel curb, away from both maintenance routes.
	box(BASE,-9.51,.73,-3.4,5.04,.86,5.04)
	beacon(-9.51,1.16,-3.4,9.17)
	for side in [-1,1]:
		for end in [-1,1]:
			m.tube(DARK,Vector3(-9.51+side*2.29,1.15,-3.4+end*2.29),Vector3(-9.51,6.89,-3.4),.096)

func _crane() -> void:
	# A transverse bridge over the service lane. The stepped ends bear
	# above the original portal frames, leaving the adjacent benches low.
	turn(Vector3(9.5,0,-6.25),0)
	box(SKIN,0,2.45,0,15.52,4.42,11.21)
	cap(0,4.81,0,16.71,12.47,FLUTE,.52)
	for side in [-1,1]:
		turn(Vector3(0,0,5.61*side),0 if side>0 else 180)
		ribbon(0,2.86,.08,15.28,2.31,1.95,true)
		for i in 5:
			var x := (i-2)*3.82
			box(DARK,x,2.44,.22,.24,4.28,.43)
			if side>0:
				m.tube(DARK,Vector3(x,.39,2.15),Vector3(x,1.58,.24),.142,-1,8)
		restore()
		turn(Vector3(side*7.76,0,0),90*side)
		grille(0,2.69,.11,7.95,2.62,11)
		cap(0,1.17,.93,10.06,2.27,DARK,.33)
		rail(0,1.27,1.94,9.75,FIRE)
		for x in [-4.72,0,4.72]:
			m.tube(DARK,Vector3(x,-.89,-.09),Vector3(x,.93,1.98),.126)
		restore()
	restore()
	plant(-9.74,.37,-7.35,10.92,2.69,8.63)
	for z in [-9.35,-5.35]:
		m.tube(ZINC,Vector3(-4.33,2.19,z),Vector3(1.81,2.19,z),.516,-1,16)
		flange(t,n,Vector3(-2.36,2.19,z),Vector3.RIGHT,.52)
