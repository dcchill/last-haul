extends "res://scripts/world/whiteout/fabrication.gd"
## Fit short retaining courses to the *existing* survey on downhill faces.
## Omit roads, portals, bridge mouths, the water intake and the D01 stair.
var terrain

func build() -> void:
	terrain = k.host.get_parent().terrain
	if w>=12:
		for s in [-1,1]:
			turn(Vector3(0,0,d*s),0 if s>0 else 180)
			_courses(w,7.1,true)
			restore()
			if code in ["C01","C02","D01","G04","H01","G01","G03","E02","G02"]:
				continue
			turn(Vector3(w*s,0,0),s*90)
			_courses(d,6.6,false)
			restore()
	if not k.visual:
		return
	turn(Vector3(0,0,d),0)
	_arrival()
	restore()

func _courses(extent: float,distance: float,portal: bool) -> void:
	var count := floori(extent/1.8)
	for i in count:
		var x := (i-(count-1)*.5)*3.6
		if portal and absf(x)<7.6:
			continue
		var site: Vector3 = k.host.transform*(m.xform*Vector3(x,0,distance))
		var mask: Vector3 = terrain.features_at(Vector2(site.x,site.z))
		var bottom: float = terrain.height_at(site.x,site.z)-site.y
		if bottom>-.91 or bottom< -6 or mask.x>.08 or mask.y>.05:
			continue
		var lift := -.24-bottom
		var p := Vector3(x,bottom+lift*.5-.48,distance)
		var size := Vector3(3.58,lift+.96,.61)
		var rot := Vector3(0,rad_to_deg(m.xform.basis.get_euler().y),0)
		k.solid(m.xform*p,size,rot)
		if not k.visual:
			continue
		m.box(CAST,p,size,.05)
		box(BASE,x,-.34,distance,3.59,.38,.88,.045)
		box(ICE,x,-.13,distance,3.58,.142,.88,.04)
		for s in [-1,1]:
			t.box(DARK,Vector3(x+s*1.32,-.37,distance+.454),Vector3(.24,.14,.044))
			t.box(WARM if powered and i%3==1 else ZINC,Vector3(x+s*1.32,-.37,distance+.481),Vector3(.166,.069,.026))
		if lift>1.2:
			box(BASE,x-1.56,p.y,distance+.34,.41,lift+.87,.42)
			t.tube(ZINC,Vector3(x,-.95,distance+.26),Vector3(x,-.95,distance+.54),.099,-1,10)

func _arrival() -> void:
	# The grated trench is inset at the public threshold. A narrow guide
	# line and three interrupted edge dashes lead through the swept snow.
	var entry := minf(3.8,w*.43)
	for s in [-1,1]:
		var x: float = s*entry
		for i in 4:
			var at := Vector3(x,-.096,.56+i*.86)
			t.box("road_line",at,Vector3(.092,.017,.52))
			if i==0 or i==3:
				t.box("road_line",at+Vector3(-s*.27,0,0),Vector3(.49,.017,.062))
		var u := Vector3(s*1.34,1.4,.348)
		n.box(DARK,u,Vector3(.178,.43,.093),.017)
		n.box(ZINC,u+Vector3(0,0,.053),Vector3(.144,.37,.021),.008)
		n.box("rubber",u+Vector3(0,.026,.071),Vector3(.118,.204,.018))
		n.box("light_green" if powered else "light_amber",u+Vector3(0,.141,.081),Vector3(.092,.019,.021))
		for y in [-.138,-.111]:
			n.box(DARK,u+Vector3(0,y,.067),Vector3(.078,.009,.012))
	if w<12:
		return
	# Protected wall luminaires carry the approach out to the service ends.
	var span := maxf(4,w*.72)
	for s in [-1,1]:
		var x: float = span*s
		var pos := Vector3(x,3.12,.59)
		t.box(DARK,pos,Vector3(1.03,.15,.67),.025)
		t.box(ZINC,pos-Vector3.BACK*.29,Vector3(.24,.19,.72))
		t.box(WARM if powered else "light_amber",pos-Vector3.UP*.094,Vector3(.87,.041,.43))
		if powered:
			k.marker(m.xform*(pos+Vector3(0,-.151,.259)))
		for i in 5:
			n.box(DARK,pos+Vector3((i-2)*.17,-.121,0),Vector3(.018,.029,.51))
		lamp(pos+Vector3(0,-.43,.81),6.92,3.67)
		if code in ["D01","C03","H01","G01","G03"]:
			var band := Vector3(s*(w-.56),1.74,.23)
			t.box(DARK,band,Vector3(.74,3.48,.37))
			for j in 6:
				t.box(FIRE,band+Vector3(0,.33*j-1.45,.192),Vector3(.52,.135,.03),0,Vector3(0,0,26*s))
