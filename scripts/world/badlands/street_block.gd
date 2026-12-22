extends "res://scripts/world/badlands/street_frame.gd"

const Cladding := preload("res://scripts/world/badlands/bend_cladding.gd")

func build(plan: Dictionary) -> void:
	begin(plan)
	a = plan.w*.5
	b = plan.d*.5
	h = plan.ceiling
	family = plan.family
	tenant = plan.use
	serial = int(plan.serial)
	large = family in ["shed","depot","hangar"]
	home = family=="house"
	footprint = Rect2(-a,-b,2.*a,2.*b)
	for wing: Dictionary in plan.bays:
		footprint = footprint.expand(Vector2(wing.x,wing.z))
	var materials := Palette.schedule(plan)
	facing = materials.kind
	trim = GREEN if plan.site==0 else BLUE
	# Keep each full layer together in one MeshKit surface. Keys used
	# for furnishings, trim, slabs and window glass remain independent.
	coat = {BLOCK:materials.wall,LIME:materials.lining,FLOOR:materials.floor,
			GREY:materials.roof,trim:materials.trim,PINE:"a78057",OAK:"64402a"}
	if home and tenant!="adobe":
		coat[GABLE] = Palette.material(Palette.BATTEN,["876746","b79e78","98815e","cbc1a4"][serial%4],"7d623e")
	_slab()
	_shell()
	# Broad, low ridge parallel to the road. The other houses keep their
	# street gable or stepped parapet. The collision rotates with the skin.
	if tenant=="ranch":
		var half := a
		a = b
		b = half
		m.push_at(Vector3.ZERO,Vector3(0,90,0))
		_roof()
		m.pop()
		b = a
		a = half
	elif Palette.flat_roof(layout):
		_lantern()
	elif _is_machine_shop():
		_sawtooth()
	else:
		_roof()
	if large:
		_loading()
		_works()
	elif tenant=="chapel":
		_chapel()
	else:
		if tenant=="cafe":
			_diner()
		elif tenant=="bungalow":
			_craftsman()
		elif family=="hall" and layout.columns.size()>2:
			_arcade()
		else:
			_veranda()
		for wing: Dictionary in plan.bays:
			_extension(wing)
	if home:
		_court()
	else:
		_receiving()
	# Keep lintels, door openings, roof geometry and the veranda from
	# aircraft height. Fine ironwork and interior props have local ranges.
	_surface(m,self,"Mesh",coat)
	if not plinth.is_empty():
		_surface(plinth,self,"Courses",coat)
		DistanceFade.settle(get_node("Courses"),58.,8.)
	m = MeshKit.new()
	_joinery()
	_services()
	_fit_out()
	_occupation()
	if home:
		# Preserve windows, trim, lamps and service runs across the street.
		# Kitchen fittings and textiles have their own shorter draw distance.
		_surface(m,self,"Envelope",coat)
		get_node("Envelope").visibility_range_end = 116.
		m = MeshKit.new()
	preload("res://scripts/world/badlands/street_interiors.gd").new().dress(self)
	_surface(m,self,"Hardware",coat)
	var detail := get_node("Hardware") as MeshInstance3D
	detail.visibility_range_end = 154. if large else 48. if home else 116.
	detail.visibility_range_end_margin = 8.
	if home:
		detail.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	add_kit(kit,Transform3D.IDENTITY,global_position.y)
	finish()
	if tenant=="cafe":
		Diner.fit_counter(self)
	for child in get_children():
		if child is GeometryInstance3D and child.name in [&"Interior",&"FittingKit"]:
			child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			if home:
				child.visibility_range_end = 56.

func _slab() -> void:
	var intake: bool = layout.road=="Intake road" and family=="hall"
	var depth := 3.65 if intake else maxf(1.36,layout.drop+.57)
	panel(CONCRETE,Vector3(0,-.5*depth-.02,0),Vector3(2.*a+.08,depth,2.*b+.08))
	panel(FLOOR,
			Vector3(0,-.012,0),Vector3(2.*a+.06,.024,2.*b+.06))
	if not home:
		# A landing and sloped exit cover the change from the slab datum
		# to each individual terrace, including the uphill quarry shops.
		var fall: float = layout.rear_drop-.027
		var incline := Vector3(-rad_to_deg(atan2(fall,2.77)),0.,0.)
		var dim := Vector3(2.38,.155,sqrt(2.77*2.77+fall*fall)+.076)
		var centre := Vector3(0,-.103-fall*.5,-b-2.215)
		panel(CONCRETE,Vector3(0,-.48,-b-.434),Vector3(2.49,.91,.868),.007)
		m.box(CONCRETE,centre,dim,.009,incline)
		solid(centre,dim,incline)
		for s: float in SIDES:
			m.push_at(Vector3(s*1.093,-.063,-b-.834),Vector3(0,90,0))
			m.extrude(CONCRETE,PackedVector2Array([Vector2(0,0),Vector2(2.78,-fall),
				Vector2(2.78,-fall-.6),Vector2(0,-fall-.6)]),.186)
			m.pop()
	if family=="hangar":
		return
	var w := 7.2 if large else 2.63
	var pad := .55 if large else 2.76
	panel(CONCRETE,Vector3(0,-depth*.5-.031,b+pad*.5),Vector3(2.*a+.23,depth,pad),.012)
	# Slope the entrance down to the measured yard elevation. Retain a
	# thick buried toe on the downhill side, including the Mill Street cuts.
	var run := 7.6-pad
	var dy: float = layout.drop-.036
	if tenant=="adobe" and dy<.53:
		# The low courtyard sits on the near terrace. The far driveway
		# reading can be half a metre below this bench. End the walk
		# inside the court and bury the toe below the near grade.
		run = 1.65
		dy = clampf(layout.drop*.51,.145,.27)
	if intake:
		dy = global_position.y - (.031 + (14.38 if tenant=="records" else 14.54))
	if intake:
		_guard_veranda(pad,w)
	if not large and dy>.36:
		_front_steps(pad,run,dy,w)
		return
	var angle := rad_to_deg(atan2(dy,run))
	var size := Vector3(w,.19,sqrt(dy*dy+run*run)+.11)
	var at := Vector3(0,-.128-dy*.5,b+pad+run*.5)
	m.box(CONCRETE,at,size,.009,Vector3(angle,0,0))
	solid(at,size,Vector3(angle,0,0))
	for s: float in SIDES:
		m.push_at(Vector3((w*.5-.098)*s,-.067,b+pad),Vector3(0,-90,0))
		m.extrude(CONCRETE,PackedVector2Array([Vector2(0,0),Vector2(run,-dy),
			Vector2(run,-depth-.37),Vector2(0,-depth-.37)]),.189)
		m.pop()

# Return the steel guard to the wall at each end of the elevated walk.
func _guard_veranda(pad: float,width: float) -> void:
	for side: float in SIDES:
		var start := Vector3(side*(width*.5-.103),0,b+pad-.12)
		var corner := Vector3(side*(a-.13),0,start.z)
		for pair in [[start,corner],[corner,corner-Vector3.BACK*(pad-.24)]]:
			var p: Vector3 = pair[0]
			var q: Vector3 = pair[1]
			var count := ceili(p.distance_to(q)/1.9)
			for i in count:
				var foot := p.lerp(q,float(i)/count)
				m.cyl(GREY,foot+Vector3.UP*.48,.027,1.03,12)
				m.cyl(IRON,foot-Vector3.UP*.01,.078,.048,12)
			for y: float in [.27,.61,.99]:
				m.tube(GREY,p+Vector3.UP*y,q+Vector3.UP*y,.027,.027,12)
			solid((p+q)*.5+Vector3.UP*.48,(q-p).abs()+Vector3(.065,1.,.065))

# Cast flights with a continuous collision plane so wheels and feet cannot
# snag a nosing. Keep the surveyed toe and clear central route.
func _front_steps(pad: float,run: float,fall: float,width: float) -> void:
	var count := ceili(fall/.174)
	var tread := run/count
	var rise := fall/count
	var start := b+pad
	var angle := rad_to_deg(atan2(fall,run))
	solid(Vector3(0,-.111-fall*.5,start+run*.5),
		Vector3(width,.16,Vector2(run,fall).length()),Vector3(angle,0,0))
	for i in count:
		var z := start+(i+.5)*tread
		var top := -.031-(i+.5)*rise
		var thick := fall+.43+top
		m.box(CONCRETE,Vector3(0,top-thick*.5,z),Vector3(width,thick,tread),.006)
		m.box("pbr_concrete_light@weathered",Vector3(0,top-.016,z+tread*.5),
			Vector3(width-.018,.038,.046),.005)
	if fall<.53:
		return
	for side: float in SIDES:
		var x := side*(width*.5-.103)
		var first := Vector3(x,.89,start)
		var last := first+Vector3(0,-fall,run)
		for j in 5:
			var head := first.lerp(last,j*.25)
			m.cyl(GREY,head-Vector3.UP*.51,.027,1.02,12)
		for offset in [0.,.43]:
			var down := Vector3.DOWN*float(offset)
			m.tube(GREY,first+down,last+down,.029,.029,12)
		solid((first+last)*.5-Vector3.UP*.45,Vector3(.065,.86,Vector2(run,fall).length()),Vector3(angle,0,0))

# Change the return material at the inside face without a second skin.
# The same six quads and solid still define each measured wall segment.
func _wall(w: float,ht: float,t: float,side: float) -> void:
	var size := Vector3(w,ht,t)
	var mid := Vector3.UP*ht*.5
	if not side:
		panel(LIME,mid,size)
		return
	solid(mid,size)
	var x := Vector3.RIGHT*w*.5
	var y := Vector3.UP*ht*.5
	var z := Vector3.BACK*t*.5
	for s: float in SIDES:
		var p := mid+z*s
		m.quad(BLOCK if s==side else LIME,p-x-y,p+x-y,p+x+y,p-x+y,z*s)
		p = mid+x*s
		m.quad(BLOCK,p-z-y,p+z-y,p+z+y,p-z+y,x*s)
		p = mid+y*s
		m.quad(BLOCK,p-x-z,p+x-z,p+x+z,p-x+z,y*s)

func _shell() -> void:
	var belt := .94 if large else .33
	for part: Array in layout.parts:
		var along: bool = part[0]=="x"
		var mid: float = (part[2]+part[3])*.5
		var w: float = part[3]-part[2]
		var t: float = part[4]
		var y: float = part[5]
		var ht: float = part[6]-y
		var side: float = part[7]
		var point := Vector3(mid,y,part[1]) if along else Vector3(part[1],y,mid)
		m.push_at(point,Vector3(0,0 if along else 90,0))
		_wall(w,ht,t,side)
		if side and facing in [Palette.LAP,Palette.BATTEN,Palette.SHEET]:
			# The detail skin follows the exact cut list, including the bay
			# returns. Keep the structural mesh and all surveyed solids intact.
			plinth.push(m.xform)
			Cladding.run(plinth,BLOCK,facing,part,belt)
			plinth.pop()
		if y==0.:
			# Stop the protective lining at each actual jamb and sill.
			if family=="hall" and not along and side:
				var top := minf(ht,1.48)
				m.box(trim,Vector3(0,top*.5,-side*(t*.5+.011)),Vector3(w,top,.021))
				m.box(GALV,Vector3(0,top-.033,-side*(t*.5+.024)),Vector3(w,.05,.025),.004)
			if side:
				m.box(CONCRETE,Vector3(0,belt*.5-.017,side*(t*.5+.027)),Vector3(w,belt+.034,.056))
				m.box(trim,Vector3(0,belt,side*(t*.5+.044)),Vector3(w,.068,.106),.003)
			for s: float in SIDES:
				if s!=side:
					m.box(OAK if home else IRON,Vector3(0,.061,s*(t*.5+.011)),Vector3(w,.122,.025))
		m.pop()
	for s: float in SIDES:
		for t: float in SIDES:
			var corner := trim if large or facing in [Palette.LAP,Palette.BATTEN] else BLOCK
			# Wrap the exposed end of the 320 mm side wall. Carry the
			# projecting plinth and its flashing around the same return.
			m.box(corner,Vector3(s*(a+.02),h*.5,t*b),Vector3(.324,h,.366),.008)
			m.box(CONCRETE,Vector3(s*(a+.109),belt*.5-.017,t*(b+.027)),Vector3(.229,belt+.034,.39),.004)
			m.box(trim,Vector3(s*(a+.124),belt,t*(b+.042)),Vector3(.286,.074,.448),.004)
			if facing in [Palette.LAP,Palette.BATTEN,Palette.SHEET]:
				m.box(trim,Vector3(s*(a+.177),h*.5,t*(b+.091)),Vector3(.055,h,.221),.004)
				m.box(trim,Vector3(s*(a+.067),h*.5,t*(b+.183)),Vector3(.175,h,.053),.004)
		if large:
			var count := ceili(b*.5)
			for j in count+1:
				var z := lerpf(.21-b,b-.21,float(j)/count)
				m.box(trim,Vector3(s*(a+.039),h*.5,z),Vector3(.099,h,.152))
		elif not Palette.flat_roof(layout):
			m.box(LIME,Vector3(0,h-.027,s*b*.5),Vector3(2.*a,.054,b))

func _roof() -> void:
	roof_height = h
	# Chorded bowstring hangar, or a pitched standing-seam roof built
	# over timber rafters. The wall infill follows the underside of each sheet.
	var bow := family=="hangar" or tenant in ["supply","rescue","gym"]
	var rise := a*(.286 if bow else .47 if tenant=="chapel" else .19 if large else .23 if tenant=="ranch" else .32+.056*(serial%3))
	var n := 24 if bow else 2
	var overhang := .26 if large else .45
	var length := (b+overhang)*2.
	var high := h+rise
	roof_height = high
	for i in n:
		var x0 := (2.*float(i)/n-1.)*(a+overhang)
		var x1 := (2.*float(i+1)/n-1.)*(a+overhang)
		var y0 := high-rise*pow(absf(x0)/(a+overhang),2. if bow else 1.)
		var y1 := high-rise*pow(absf(x1)/(a+overhang),2. if bow else 1.)
		var angle := rad_to_deg(atan2(y1-y0,x1-x0))
		var dim := Vector3(Vector2(x1-x0,y1-y0).length()+.015,.164,length)
		var at := Vector3((x0+x1)*.5,(y0+y1)*.5+.064,0)
		m.box(GREY,at,dim,0.,Vector3(0,0,angle))
		solid(at,dim,Vector3(0,0,angle))
		for s: float in SIDES:
			var end := Vector3(0,h,b*s)
			m.push_at(end)
			var base := 0.
			if bow and large and i>=6 and i<18:
				base = _end_light(x0,x1,rise,s)
			m.extrude(GABLE if home else BLOCK,PackedVector2Array([Vector2(x0,base-.027),Vector2(x1,base-.027),
				Vector2(x1,y1-h),Vector2(x0,y0-h)]),.211)
			m.pop()
			m.box(trim,Vector3(at.x,at.y-.034,s*length*.5),Vector3(dim.x,.24,.075),.004,Vector3(0,0,angle))
		m.box(GALV,Vector3(x0,y0+.156,0),Vector3(.039,.055,length))
	m.box(trim,Vector3(0,high+.169,0),Vector3(.265,.067,length+.054),.014)
	for s: float in SIDES:
		m.box(trim,Vector3((a+overhang)*s,h,0),Vector3(.149,.235,length),.008)
		if home:
			# Lap flashing protects the plank ends. The gable vent has
			# a recessed dark screen behind inclined rain louvres.
			m.box(trim,Vector3(0,h+.026,s*(b+.152)),Vector3(2.*a+.37,.1,.123),.005)
			var at := Vector3(0,h+rise*.49,s*(b+.125))
			m.box(IRON,at,Vector3(.848,.441,.05),.005)
			for j in 6:
				m.box(trim,at+Vector3(0,.17-j*.068,s*.057),Vector3(.797,.024,.114),.003,Vector3(27*s,0,0))
			m.box(GALV,at+Vector3(0,.247,s*.063),Vector3(.925,.027,.188),.004,Vector3(8*s,0,0))
		# Rolled gutter with a dark trough, end dams and straps.
		var drip := Vector3((a+overhang+.108)*s,h-.073,0)
		m.cyl(GALV,drip,.079,length,12,Vector3.BACK)
		m.box(IRON,drip+Vector3.UP*.059,Vector3(.109,.018,length-.048))
		for j in ceili(length):
			m.box(trim,drip+Vector3(0,-.046,-length*.5+.34+j),Vector3(.221,.023,.038))
	if home:
		var chimney := Vector3(-a*.42,high-rise*.42,-.34*b)
		panel(VENEER,chimney+Vector3.UP*.49,Vector3(.61,1.45,.86))
		m.box(CONCRETE,chimney+Vector3.UP*1.23,Vector3(.739,.109,.991),.01)
		for j in [-.193,.193]:
			m.cyl(IRON,chimney+Vector3(0,1.412,j),.121,.288,18)
			m.cyl(GALV,chimney+Vector3(0,1.577,j),.153,.046,18)

func _loading() -> void:
	var w: float = layout.walls[0][6][0][1]
	var door: float = layout.walls[0][6][0][3]
	if _motor_bay():
		_folding_door(w,door)
	else:
		_sliding_door(w,door)
		if family=="depot" or tenant in ["shed","stores","salvage"]:
			_freight_cover(w,door)
	_trusses(w)

func _sliding_door(w: float,door: float) -> void:
	for s: float in SIDES:
		var span := a-w*.5-.31
		var x := s*(w*.5+.17+span*.5)
		m.box(trim,Vector3(x,door*.5,b+.287),Vector3(span,door,.138),.01)
		for j in ceili(door/.416):
			m.box(IRON,Vector3(x,.134+j*.416,b+.362),Vector3(span,.026,.029))
		m.box(GALV,Vector3(s*(w*.5+.167),door*.5,b+.421),Vector3(.145,door,.134),.007)
		for y in [.32,.62,.92]:
			m.box(OCHRE,Vector3(s*(w*.5+.167),y,b+.496),Vector3(.145,.17,.02))
	var wall_h := h-door
	m.box(IRON,Vector3(0,door+.091,b+.26),Vector3(a*2+.336,.18,.32))
	if family=="depot" or tenant in ["shed","stores","salvage"]:
		return
	m.box(trim,Vector3(0,door+wall_h*.587,b+.193),Vector3(a*2+.32,wall_h*.649,.154),.013)
	stencil(Vector3(0,door+wall_h*.575,b+.274),layout.sign,clampf(wall_h*.256,.221,.585))

func _trusses(w: float) -> void:
	var beams := ceili(b*.4)
	for i in beams+1:
		var z := (float(i)/beams-.5)*(b*2-.929)
		for s: float in SIDES:
			m.box(IRON,Vector3((a-.279)*s,h*.5,z),Vector3(.187,h,.246))
			if not _is_machine_shop():
				m.tube(GALV,Vector3((a-.351)*s,h-.331,z),Vector3(0,roof_height-.37,z),.109)
				m.tube(IRON,Vector3(a*s*.54,h-.331,z),Vector3(a*s*.38,lerpf(h,roof_height,.57)-.41,z),.061)
		m.box(IRON,Vector3(0,h-.251,z),Vector3(a*2-.45,.21,.173))
		for s: float in SIDES:
			m.box(OCHRE,Vector3(s*w*.421,.005,z),Vector3(.096,.009,1.83))

func _veranda() -> void:
	var pitch := 8. if home else 4.
	var height := 2.667 if home else 2.847
	var canopy := PINE if home else trim
	var left := -a-.26
	var right := a+.26
	for wing: Dictionary in layout.bays:
		if wing.side<0:
			left = wing.x+wing.width*.5+.03
		else:
			right = wing.x-wing.width*.5-.03
	var width := right-left
	var centre := (left+right)*.5
	var end := height-1.43*tan(deg_to_rad(pitch))
	var roof := Vector3(centre,height,b+1.36)
	m.box(canopy,roof,Vector3(width,.129,3.01),.008,Vector3(pitch,0,0))
	solid(roof,Vector3(width,.129,3.01),Vector3(pitch,0,0))
	m.box(trim,Vector3(centre,end,b+2.854),Vector3(width+.064,.204,.074),.005)
	m.box(GALV,Vector3(centre,end+.099,b+2.884),Vector3(width+.087,.034,.06))
	for j in ceili(width/.61):
		m.box(OAK if home else IRON,roof+Vector3(left-centre+.24+j*.61,-.104,0),Vector3(.062,.11,3.094),.003,Vector3(pitch,0,0))
	if tenant=="adobe":
		for i in 5:
			m.cyl(OAK,Vector3((i-2)*.67,end-.095,b+2.791),.087,.632,14,Vector3.BACK)
	for col: Array in layout.columns:
		var p := Vector3(col[0],0,col[1])
		panel(OAK if home else trim,p+Vector3.UP*(end*.5-.02),Vector3(col[2],end+.067,col[3]),.008)
		m.box(CONCRETE,p+Vector3.UP*.113,Vector3(.326,.322,.331),.01)
		m.box(GALV,p+Vector3.UP*.283,Vector3(.236,.119,.245),.003)
		var v := p+Vector3.UP*(end-.755)
		m.tube(OAK if home else IRON,v,v+Vector3(-signf(col[0])*.699,.721,0),.055)
	if home:
		m.box(trim,Vector3(-1.24,1.77,b+.187),Vector3(.58,.298,.043),.004)
		stencil(Vector3(-1.24,1.77,b+.211),layout.sign,.126)
		for s: float in SIDES:
			var span := a-2.47
			if tenant!="adobe" and not _bay_on(s):
				var x := s*(span*.5+1.89)
				for j in ceili(span/.18):
					m.box(PINE,Vector3(x-span*.5+j*.18,.426,b+2.32),Vector3(.064,.913,.059))
				m.box(OAK,Vector3(x,.911,b+2.32),Vector3(span,.078,.141),.009)
				solid(Vector3(x,.451,b+2.32),Vector3(span,.926,.122))
	else:
		if family=="trade" and layout.site!=0:
			_store_sign()
		else:
			var sign_y := h-.197 if family=="trade" else end
			var sign_z := b+2.267 if family=="trade" else b+2.906
			width = minf(a*1.7,9.23)
			if family=="trade":
				for s: float in SIDES:
					m.tube(IRON,Vector3(s*1.01,h+.482,b+.18),Vector3(s*1.01,sign_y+.28,sign_z),.038)
					m.box(IRON,Vector3(s*1.01,sign_y-.343,sign_z-.082),Vector3(.068,.763,.08))
			m.box(trim,Vector3(0,sign_y,sign_z),Vector3(width,.765,.122),.014)
			for s: float in SIDES:
				m.box(WHITE,Vector3(0,sign_y+s*.328,sign_z+.063),Vector3(width-.09,.026,.01))
			stencil(Vector3(0,sign_y,sign_z+.071),layout.sign,minf(.357,width*.97/layout.sign.length()))
	if tenant in ["cafe","barber","pharmacy"]:
		var panels := ceili((right-left)/.47)
		var fold := (right-left)/panels
		for j in panels:
			var x := left+fold*(j+.5)
			m.box(WHITE if j%2==0 else trim,Vector3(x,end-.084,b+2.911),Vector3(fold,.19,.02))
	elif tenant in ["market","post","laundry"]:
		for y in [-.071,.066]:
			m.box(WHITE,Vector3(centre,end+y,b+2.899),Vector3(right-left,.024,.023),.003)

# Keep business identification at street distance. The generic office
# descriptor belongs on a tenant plate within the recess.
func _store_sign() -> void:
	if tenant=="office":
		# A held-open door hides a side plate. Set it on the lintel
		# above the jamb and below the awning brackets.
		var plate := Vector3(0,2.455,b+.186)
		m.box(IRON,plate,Vector3(.831,.204,.05),.006)
		for side: float in SIDES:
			m.cyl(GALV,plate+Vector3(side*.389,0,.025),.008,.009,8,Vector3.BACK)
		stencil(plate+Vector3.BACK*.028,layout.sign,.047)
		return
	var width := clampf(layout.sign.length()*.217+.47,2.96,5.56)
	var pos := Vector3(0,h-.258,b+2.61)
	m.box(trim,pos,Vector3(width,.532,.162),.012)
	for side: float in SIDES:
		var foot := Vector3(side*.994,2.84,b+2.53)
		m.box(IRON,foot,Vector3(.197,.065,.346),.005)
		m.box(IRON,foot+Vector3.UP*.282,Vector3(.076,.579,.082),.004)
		m.tube(GALV,foot+Vector3(0,.475,0),foot+Vector3(0,0,-.748),.024)
		m.box(GALV,pos+Vector3(0,side*.253,.021),Vector3(width+.043,.041,.164),.005)
	stencil(pos+Vector3.BACK*.085,layout.sign,minf(.236,width*.89/layout.sign.length()))
	if tenant=="barber":
		_barber_pole()

# A wall bracket and painted diagonal bands specify the business from
# the sidewalk. No light, motor or interaction is connected to the pole.
func _barber_pole() -> void:
	m.push_at(Vector3(-1.205,1.608,b+.376))
	m.box(IRON,Vector3(0,0,-.186),Vector3(.136,.794,.061),.006)
	for s: float in SIDES:
		m.cyl(GALV,Vector3(0,s*.334,-.083),.023,.201,12,Vector3.BACK)
		m.cyl(GALV,Vector3(0,s*.334,0),.131,.096,24)
		m.sphere(WHITE,Vector3(0,s*.387,0),Vector3(.115,.079,.115),2)
	m.cyl(WHITE,Vector3.ZERO,.103,.596,32)
	for i in 64:
		var t := float(i)/64.
		var p := Vector3.RIGHT.rotated(Vector3.UP,t*TAU*2.)*.1045+Vector3.UP*(.504*t-.286)
		var q := Vector3.RIGHT.rotated(Vector3.UP,(t+1./64.)*TAU*2.)*.1045+Vector3.UP*(.504*(t+1./64.)-.286)
		m.quad(RED,p,q,q+Vector3.UP*.066,p+Vector3.UP*.066,Vector3(p.x,0,p.z))
	m.pop()

func _joinery() -> void:
	for wall: Array in layout.walls:
		for gap: Array in wall[6]:
			at_opening(wall,gap)
			var w: float = gap[1]
			var t: float = wall[4]
			var height: float = gap[3]-gap[2]
			if gap[4]=="bay":
				m.box(OAK if home else trim,Vector3(0,height-.045,0),Vector3(w,.108,t+.055),.005)
				for s: float in SIDES:
					m.box(OAK if home else WHITE,Vector3(s*(w*.5-.018),height*.5,0),Vector3(.048,height,t+.044),.004)
			elif gap[4]=="pass":
				_order_window(w,height)
			elif gap[4]=="glass":
				var wet: bool = home and ((wall[0]=="z" and wall[1]>0. and gap[0]<0.) or (wall[0]=="x" and wall[1]<0. and gap[0]>0.))
				glazing(w,height,t,ceili(w/1.36),3 if tenant=="chapel" else 2 if large or family=="trade" else 1,trim,"pbr_glass_frosted@aged" if wet or tenant=="chapel" else GLASS)
				m.box(GALV,Vector3(0,height+.09,t*.5+.12),Vector3(w+.24,.071,.33),.005,Vector3(11.,0,0))
				if home and tenant=="ranch" and w>1.4 and wall[1]<=b:
					for s: float in SIDES:
						m.box(trim,Vector3(s*(w*.5+.254),height*.5,.205),Vector3(.417,height,.067))
						for i in 11:
							m.box(OAK,Vector3(s*(w*.5+.254),.09+i*.101,.245),Vector3(.363,.043,.041))
			elif gap[4]!="slider":
				jamb(w,height,t,OAK if gap[4]=="arch" else trim)
				if gap[4]=="entry" and (home or family=="hall"):
					pinned(w,height,t,1.,1.,trim)
				elif gap[4]=="entry" and family=="trade":
					Diner.entry(self,w,height,t)
				elif gap[4]=="exit":
					pinned(w,height,t,-1.,1.,trim,false)
			m.pop()

func _services() -> void:
	# Rain head, downpipe straps, cast shoe and electrical service.
	var x := a+.346
	var z := b-.51
	m.cyl(GALV,Vector3(x,h*.5+.12,z),.055,h-.24,12)
	m.box(GALV,Vector3(x,h-.124,z),Vector3(.183,.226,.217),.012)
	m.tube(GALV,Vector3(x,h-.085,z),Vector3(a+.14,h-.044,z),.067)
	for i in ceili((h-.27)/1.32):
		var y := .31+i*1.32
		m.cyl(IRON,Vector3(x,y,z),.068,.043,10)
		m.box(IRON,Vector3(x-.117,y,z),Vector3(.171,.037,.047),.003)
	m.tube(IRON,Vector3(x,.24,z),Vector3(x+.21,.063,z),.059)
	conduit(Vector3(-a*.81,0,-b-.166),180.,h)
	if tenant=="cafe":
		Diner.meter(self)
	if home:
		var pos := Vector3(a-.67,0,-b-1.08)
		m.cyl(CONCRETE,pos+Vector3.DOWN*.481,.857,1.002,24)
		_cistern(pos)
		solid(pos+Vector3.UP*.842,Vector3(1.21,1.82,1.21))
	else:
		m.box(IRON,Vector3(1.43,2.437,b+.243),Vector3(.48,.126,.166),.014)
		m.box(WHITE,Vector3(1.43,2.382,b+.319),Vector3(.413,.064,.099),.009)

func _fit_out() -> void:
	# Interior luminaires at the truss line or on the ceiling.
	var span := 3 if large else 2
	for i in span:
		var z := (float(i)/(span-1)-.5)*b
		var ceiling := roof_height if Palette.flat_roof(layout) and (family=="hall" or z>0) else h
		m.box(IRON,Vector3(0,h-.479,z),Vector3(1.4,.086,.247),.006)
		m.box(WHITE,Vector3(0,h-.548,z),Vector3(1.24,.065,.211),.005)
		for x in [-.492,.492]:
			m.cyl(GALV,Vector3(x,(ceiling+h-.433)*.5,z),.012,ceiling-h+.433,6)
	if large:
		for i in range(1,ceili(2.*b/3.6)):
			m.box(IRON,Vector3(0,.001,-b+i*3.6),Vector3(a*2-.35,.004,.017))
	if family=="hall":
		for s: float in SIDES:
			for t: float in SIDES:
				var y := 1.724
				var lobby := tenant in ["clinic","dental","records","police","pay","admin"] and t>0
				var at := Vector3(s*1.403,y,t*b*.51+(2.279 if lobby else 1.247))
				if lobby:
					m.box(trim,Vector3(s*1.52,2.84,t*b*.51),Vector3(.248,.228,4.26),.007)
					m.box(WHITE,Vector3(s*1.52,2.72,t*b*.51),Vector3(.304,.036,3.94),.003)
				if tenant in ["clinic","dental","ward","lab"]:
					# Rail ends on the pier between the two openings.
					var length := b*.51-(2.15 if lobby else 1.19)
					m.box(trim,Vector3(s*1.387,.917,t*length*.5),Vector3(.073,.142,length),.014)
					m.cyl(GALV,Vector3(s*1.35,1.019,t*length*.5),.026,length,10,Vector3.BACK)
				m.box(trim,at,Vector3(.064,.235,.447),.004)
				stencil(at-Vector3.RIGHT*s*.037,str(100+int(4.+s+t*2.)),.114,"e9dfc4",-90.*s)
	if serial%3==0 or family=="trade":
		light(Vector3(0,2.256,b-.406),.74,4.35,"ffddad")
		var fixture := get_child(-1) as OmniLight3D
		fixture.distance_fade_begin = 39.
		fixture.shadow_enabled = false

func _occupation() -> void:
	var wear := preload("res://scripts/world/badlands/finishes.gd")
	wear.mark(self,Vector3(.31,.011,b-.416),Vector3(2.16,.164,2.24),-.213,.63)
	for s: float in SIDES:
		wear.mark(self,Vector3(s*(a-.39),1.18,b+.182),Vector3(1.163,.32,2.42),0,.48,true)
	if large:
		# The handling lane is left clear. Separate steel strike plates,
		# kick rails and paint scars follow the trolley and truck paths.
		var g: float = layout.walls[0][6][0][1]*.5
		for s: float in SIDES:
			var x := (a*.5+.63)*s
			var w := a-1.54
			m.box(trim,Vector3(x,1.12,-b+.184),Vector3(w,2.22,.043))
			m.box(OCHRE,Vector3(x,2.23,-b+.205),Vector3(w,.138,.068))
			m.box(IRON,Vector3(x,.269,-b+.26),Vector3(w,.21,.165))
			for y in [.156,.476,1.86]:
				m.box(IRON,Vector3(s*(a-.19),y,0),Vector3(.076,.071,2.*b-.24))
			for j in ceili(a*.5):
				var at := (1.22+j*1.94)*s
				m.box(IRON,Vector3(at,h*.5,-b+.217),Vector3(.081,h,.112))
			var bay := Vector3(s*g*.781,.012,.0)
			m.box(OCHRE,bay,Vector3(.126,.008,2.*b-.56))
			for j in ceili(b*.61):
				var z := j*2.81-b*.86
				m.box(WHITE,Vector3(bay.x-s*.41,.014,z),Vector3(.81,.006,.07))
			for j in 5:
				wear.mark(self,Vector3(s*1.19,.014,b-1.4-j*b*.332),Vector3(.494,.095,4.24),s*.033,.51)
			for j in 3:
				m.box(IRON,Vector3(s*a*.42,h-.66,(j-1)*b*.61),Vector3(2.03,.153,.38))
				m.box(WHITE,Vector3(s*a*.42,h-.754,(j-1)*b*.61),Vector3(1.844,.051,.294))
		if family=="shed" and layout.site!=0:
			_service_bay()
			return
		var title := "WEST   /   JCC" if layout.site==0 else "RECEIVING"
		m.box(trim,Vector3(0,h*.664,-b+.245),Vector3(a*.91,h*.288,.085))
		stencil(Vector3(0,h*.664,-b+.296),title,h*.098)
		stencil(Vector3(-a*.64,h*.607,-b+.292),"%02d" % (serial+1),h*.194,"3c4340")
		return
	# Sheltered notice board. Tack heads, curling job sheets and dated
	# slips sit beside the door where the player can read the room use.
	if layout.mounts[0][0]=="notices":
		var board: Array = layout.mounts[0]
		m.push_at(Vector3(board[1],board[2],board[3]+.031))
		m.box(OAK,Vector3.ZERO,Vector3(.904,.784,.06),.006)
		m.box(PINE,Vector3(0,0,.032),Vector3(.841,.719,.025))
		for i in 5:
			var x := -.248+(i%3)*.242
			var y := .152-floorf(i/3.)*.307
			m.push_at(Vector3(x,y,.054+i*.001),Vector3(0,0,sin(i+serial)*8.))
			m.box("pbr_paper_offwhite@aged",Vector3.ZERO,Vector3(.201,.273,.004))
			m.box(RED if i==1 else IRON,Vector3(-.019,.079,.004),Vector3(.117,.027,.003))
			for j in 5:
				m.box(IRON,Vector3(-.01,.031-j*.023,.004),Vector3(.139-j*.008,.004,.002))
			m.cyl(GALV,Vector3(0,.112,.01),.01,.012,8,Vector3.BACK)
			m.pop()
		m.pop()
	if family=="trade" or home:
		# Private hanging and retail fascia carry distinct finishes.
		var canvas := "pbr_fabric_olive@weathered" if serial%2 else "pbr_fabric_grey@dirty"
		for s: float in SIDES:
			var cx := a*.58*s
			var w := a*(.414 if home else .627)
			var reach := 0.
			for wing: Dictionary in layout.bays:
				if wing.side==s:
					cx = wing.x
					w = wing.width-.58
					reach = wing.depth
			m.push_at(Vector3(0,0,reach))
			m.cyl(OAK,Vector3(cx,2.407,b-.276),.027,w+.389,10,Vector3.RIGHT)
			for j in 9:
				var x := cx+s*(w*.5+.044-j*.061)
				var length := 1.31+sin(j*3.41+serial)*.034 if home else .324
				m.box(canvas,Vector3(x,2.395-length*.5,b-.287-.042*sin(j*1.9)),Vector3(.082,length,.068),.011)
			m.pop()
	if home:
		var rug: String = ["pbr_fabric_blue@weathered","pbr_fabric_red@aged",
				"pbr_fabric_olive@weathered","pbr_fabric_tan@dirty"][(serial+int(layout.site))%4]
		var yarn := "pbr_fabric_red@aged" if rug=="pbr_fabric_tan@dirty" else "pbr_fabric_white@dirty"
		var centre := Vector3.ZERO
		for row: Array in layout.furniture:
			if row[0]=="coffee_table":
				centre = Vector3(row[1],.006,row[2])
		m.box(rug,centre,Vector3(2.37,.01,2.819),.006)
		for s: float in SIDES:
			for i in 2+serial%3:
				var offset := Vector3(0,.006,s*(1.326-i*.084))
				m.box(yarn,centre+offset,Vector3(2.355,.005,.043 if i==1 else .017))
	if family=="hall":
		for s: float in SIDES:
			for t: float in SIDES:
				var z := b*.51*t
				m.box(WHITE,Vector3(s*5.72,h-.134,z),Vector3(1.31,.091,.331),.008)
	# Bounce from the front window is only visible inside the room.
	_bounce(Vector3(-1.717,2.17,b*.43),minf(6.1,b*.96))
	if home:
		_bounce(Vector3(-a*.55,2.13,-b+1.08),4.6)
		_bounce(Vector3(a*.61,2.21,-b+1.02),4.4)

func _bay_on(side: float) -> bool:
	for wing: Dictionary in layout.bays:
		if wing.side==side:
			return true
	return false

# The original painted serial remains legible near the door. Reserve a
# receiving placard for actual merchandise deliveries and storage.
func _service_bay() -> void:
	var plate := Vector3(-1.963,2.668,-b+.202)
	m.box(WHITE,plate,Vector3(.639,.367,.054),.009)
	stencil(plate+Vector3.BACK*.031,"%02d" % (serial+1),.189,"3c4340")
	if tenant in ["stores","shed"]:
		var sign_pos := Vector3(0,2.674,-b+.205)
		m.box(trim,sign_pos,Vector3(1.614,.364,.059),.008)
		stencil(sign_pos+Vector3.BACK*.034,"RECEIVING",.143)
	# Protected cable loop, surface conduit and work light at the lintel.
	var feed := Vector3(1.22,3.234,-b+.315)
	m.cyl(GALV,feed+Vector3.UP*(h-3.234)*.5,.024,h-3.234,12)
	m.cyl(GALV,feed-Vector3.RIGHT*.61,.024,1.22,12,Vector3.RIGHT)
	m.box(IRON,feed,Vector3(.213,.176,.121),.012)
	for y in [3.47,h-.319]:
		m.box(GALV,Vector3(1.22,y,-b+.302),Vector3(.106,.047,.096),.006)
	m.box(IRON,Vector3(0,3.196,-b+.283),Vector3(1.209,.149,.257),.012)
	m.box(WHITE,Vector3(0,3.117,-b+.316),Vector3(1.103,.071,.156),.012)

func _extension(wing: Dictionary) -> void:
	var w: float = wing.width
	var d: float = wing.depth
	m.push_at(Vector3(wing.x,0,b))
	panel(FLOOR,Vector3(0,-.015,d*.5),Vector3(w+.058,.03,d+.052))
	m.box(LIME,Vector3(0,h-.031,d*.5),Vector3(w,.062,d))
	for s: float in SIDES:
		m.box(BLOCK,Vector3(s*w*.5,h*.5,d),Vector3(.291,h,.292),.006)
		m.box(trim,Vector3(s*(w*.5-.041),h-.215,d+.162),Vector3(.113,.407,.085),.005)
	if tenant=="adobe" or family=="trade":
		# Stepped coping. Adobe vigas support a short sun screen. Retail
		# returns carry a metal canopy with a folded valance and tie rods.
		var rise := (.82 if wing.side<0 else .36) if home else .53
		panel(GREY,Vector3(0,h+.067,d*.5),Vector3(w+.29,.164,d+.29))
		m.box(BLOCK,Vector3(0,h+rise*.5,d),Vector3(w+.28,rise,.28),.018)
		m.box(trim,Vector3(0,h+rise,d),Vector3(w+.37,.082,.364),.014)
		for s: float in SIDES:
			m.box(BLOCK,Vector3(w*.5*s,h+rise*.5,d*.5),Vector3(.28,rise,d-.28))
			m.box(trim,Vector3(w*.5*s,h+rise,d*.5),Vector3(.342,.072,d-.294),.009)
		if home and (layout.bays.size()==1 or wing.side*global_basis.x.x<0):
			_ramada(wing)
		elif home:
			for j in 6:
				var x := (j-2.5)*(w-.34)/5.
				m.cyl(OAK,Vector3(x,h-.188,d+.421),.082,1.04,14,Vector3.BACK)
			for j in 9:
				m.box(PINE,Vector3(0,h-.084,d+.216+j*.082),Vector3(w+.166,.044,.059),.004)
		elif tenant!="cafe":
			var length := 1.16
			for s: float in SIDES:
				var anchor := Vector3(s*(w*.5-.21),3.487,d+.172)
				m.box(GALV,anchor,Vector3(.108,.169,.055),.006)
				m.tube(IRON,anchor,anchor+Vector3(0,-.838,1.037),.018)
			var canvas := tenant in ["cafe","barber","pharmacy"]
			for j in 11:
				var x := (j-5.)*(w+.368)/11.
				var color := WHITE if canvas and j%2==1 else trim
				m.box(color,Vector3(x,2.87,d+.68),Vector3((w+.368)/11.,.049,length),0,Vector3(19,0,0))
				m.box(color,Vector3(x,2.588,d+1.219),Vector3((w+.368)/11.,.198,.04),.002)
			m.box(IRON,Vector3(0,2.671,d+1.18),Vector3(w+.385,.066,.08),.004)
	else:
		var half := w*.5+.281
		var rise := half*(.31 if tenant=="ranch" else .47)
		m.push_at(Vector3(0,h,d))
		var infill := PackedVector2Array([Vector2(-half,-.03),Vector2(half,-.03),Vector2(0,rise)])
		m.extrude(GABLE,infill,.219)
		# Carry the cross-gable back under the main roof at the valley.
		var tuck := (rise+.2)*(b+.45)/(.23*b) if tenant=="ranch" else .76
		var span := d+tuck+.36
		m.push_at(Vector3(0,0,-d-.14))
		m.extrude(GABLE,infill,.152)
		m.pop()
		m.box(trim,Vector3(0,rise+.16,.36-span*.5),Vector3(.197,.069,span+.032),.012)
		for s: float in SIDES:
			var angle := -s*rad_to_deg(atan2(rise,half))
			var width := Vector2(half,rise).length()+.033
			var at := Vector3(s*half*.5,rise*.5+.075,.36-span*.5)
			m.box(GREY,at,Vector3(width,.153,span),0,Vector3(0,0,angle))
			solid(at,Vector3(width,.153,span),Vector3(0,0,angle))
			m.box(trim,Vector3(s*half*.5,rise*.5,.36),Vector3(width,.212,.084),.004,Vector3(0,0,angle))
		m.box(trim,Vector3(0,.036,.15),Vector3(w+.46,.137,.103),.006)
		for j in 4:
			m.box(IRON,Vector3(0,.167+j*.063,.121),Vector3(.669-j*.069,.039,.075),.004,Vector3(22,0,0))
		m.pop()
	m.pop()

func _arch(half: float, crown: float, depth: float) -> void:
	# Spandrel with a continuous semicircular intrados and radial trim.
	var profile := PackedVector2Array([Vector2(-half,crown),Vector2(half,crown)])
	for j in 29:
		var theta := PI*j/28.
		profile.append(Vector2(cos(theta),sin(theta))*half)
	m.extrude(BLOCK,profile,depth)
	for j in 17:
		var theta := PI*(j+.5)/17.
		var at := Vector3(cos(theta)*(half+.083),sin(theta)*(half+.083),depth*.5+.047)
		m.box(CONCRETE,at,Vector3(.171,(half+.08)*.18,.114),.005,Vector3(0,0,rad_to_deg(theta)))

func _chapel() -> void:
	# Open bell gable over the narthex. Stone returns carry its load to
	# the porch foundation, leaving the existing front and rear aisle open.
	var top := roof_height+.47
	m.push_at(Vector3(0,0,b+1.46))
	for s: float in SIDES:
		panel(BLOCK,Vector3(s*1.88,1.49,0),Vector3(.74,3.04,2.58),.018)
		m.box(CONCRETE,Vector3(s*1.88,.221,0),Vector3(.883,.524,2.697),.016)
		m.box(trim,Vector3(s*1.88,2.973,0),Vector3(.877,.155,2.739),.009)
		m.box(BLOCK,Vector3(s*1.88,3.862,0),Vector3(.74,1.72,2.58))
	m.push_at(Vector3(0,3.008,0))
	_arch(1.51,1.716,2.57)
	m.pop()
	solid(Vector3(0,4.535,0),Vector3(3.08,.35,2.57))
	panel(BLOCK,Vector3(0,(top+4.72)*.5,0),Vector3(4.5,top-4.72,2.58))
	for y in [4.76,top-.194]:
		m.box(CONCRETE,Vector3(0,y,0),Vector3(4.82,.197,2.903),.014)
		m.box(trim,Vector3(0,y+.125,0),Vector3(4.93,.069,2.99),.009)
	# Recessed circular louvre, iron cross and a cast bronze bell.
	var dial := Vector3(0,6.69,1.317)
	m.cyl(CONCRETE,dial,.968,.183,40,Vector3.BACK)
	m.cyl(IRON,dial+Vector3.BACK*.092,.806,.071,40,Vector3.BACK)
	for j in range(-5,6):
		var y := j*.133
		m.box(OAK,dial+Vector3(0,y,.152),Vector3(2*sqrt(.59-y*y),.067,.126),.004,Vector3(28,0,0))
	m.box(trim,Vector3(0,5.317,1.316),Vector3(3.69,.505,.102),.008)
	stencil(Vector3(0,5.318,1.375),layout.sign,.228)
	m.push_at(Vector3(0,top,0))
	for s: float in SIDES:
		panel(BLOCK,Vector3(1.14*s,.761,0),Vector3(.52,1.522,1.092),.012)
		m.box(CONCRETE,Vector3(1.14*s,1.489,0),Vector3(.63,.107,1.23),.011)
	m.push_at(Vector3.UP*1.52)
	_arch(.88,1.084,1.092)
	m.pop()
	for s: float in SIDES:
		m.box(BLOCK,Vector3(1.14*s,2.06,0),Vector3(.52,1.088,1.092))
	solid(Vector3(0,2.49,0),Vector3(2.8,.21,1.08))
	m.box(CONCRETE,Vector3(0,2.644,0),Vector3(3.12,.157,1.371),.013)
	m.box(IRON,Vector3(0,3.382,0),Vector3(.121,1.413,.118),.007)
	m.box(IRON,Vector3(0,3.623,0),Vector3(.936,.117,.125),.007)
	m.cyl(OAK,Vector3.UP*1.39,.091,1.97,14,Vector3.RIGHT)
	var bronze := "pbr_steel_brass@aged"
	m.tube(bronze,Vector3.UP*.56,Vector3.UP*.75,.493,.33,24)
	m.tube(bronze,Vector3.UP*.75,Vector3.UP*1.24,.33,.217,24)
	m.cyl(IRON,Vector3.UP*1.296,.101,.16,12)
	m.sphere(IRON,Vector3.UP*.493,Vector3.ONE*.104)
	m.pop()
	m.pop()
	# Exposed sanctuary trusses, pendant lights and the chancel screens.
	for j in 5:
		var z := (j-2)*b*.36
		m.box(OAK,Vector3(0,h-.196,z),Vector3(2*a-.24,.29,.214),.008)
		for side: float in SIDES:
			m.tube(OAK,Vector3(side*(a-.22),h-1.31,z),Vector3(side*(a-2.326),h-.272,z),.105)
			var at := Vector3(side*3.23,h-1.63,z)
			m.cyl(IRON,at+Vector3.UP*.77,.018,1.393,10)
			m.cyl("light_warm" if j%2==0 else WHITE,at,.177,.412,16)
			if j%2==0:
				light(at-Vector3.UP*.32,1.29,6.04,"ffda9f")
				var bulb := get_child(-1) as OmniLight3D
				bulb.shadow_enabled = false
				bulb.distance_fade_begin = 24.
			m.cyl(OAK,at+Vector3.UP*.222,.207,.063,16)
			m.cyl(OAK,at-Vector3.UP*.213,.187,.052,16)
	for s: float in SIDES:
		var at := Vector3(s*3.82,2.271,-b+.214)
		m.box(OAK,at+Vector3(0,2.236,.06),Vector3(2.548,.105,.239),.009)
		m.box(OAK,at+Vector3(0,-1.167,.067),Vector3(2.494,.081,.274),.007)
		m.box(OAK,at,Vector3(2.33,4.451,.085))
		for j in 9:
			m.box(PINE,at+Vector3((j-4)*.24,0,.055),Vector3(.215,4.346,.038),.004)
		m.box(WHITE,at+Vector3(0,.536,.112),Vector3(.164,2.442,.089),.007)
		m.box(WHITE,at+Vector3(0,1.05,.113),Vector3(1.345,.15,.094),.007)

func _works() -> void:
	if not _motor_bay():
		_sliding_hardware()
	if not _is_machine_shop():
		_roof_extract()
	if family=="hangar" or tenant in ["motors","repair","garage","plant","salvage"]:
		_hoist()

func _sliding_hardware() -> void:
	# Stacked sliding leaves, bearing rollers, hoist track and roof extract.
	var gap: Array = layout.walls[0][6][0]
	var head: float = gap[3]
	var width: float = gap[1]
	for s: float in SIDES:
		for i in 4:
			var x: float = s*(width*.5+.49+i*(a-width*.5-.59)/4.)
			m.box(GALV,Vector3(x,head*.5,b+.404),Vector3(.067,head,.12),.006)
			m.cyl(IRON,Vector3(x,head+.05,b+.479),.116,.083,14,Vector3.BACK)
		var at := Vector3(s*width*.366,head+.69,b+.45)
		m.box(IRON,at,Vector3(.719,.11,.579),.007,Vector3(18,0,0))
		m.box(WHITE,at-Vector3.UP*.066,Vector3(.591,.034,.396),.002,Vector3(18,0,0))

func _roof_extract() -> void:
	var length := b*1.71
	var y := roof_height+.457
	var span := minf(2.38,a*.18)
	m.box(IRON,Vector3(0,y-.37,0),Vector3(2*span,.74,length))
	for s: float in SIDES:
		var offset := Vector3(s*span,y,0)
		for j in 6:
			m.box(GALV,offset+Vector3(0,-.057+j*.099,0),Vector3(.131,.039,length),.003,Vector3(0,0,-s*31))
		for j in ceili(length/2.48):
			m.box(trim,offset+Vector3(0,-.1,-length*.5+.21+2.48*j),Vector3(.162,1.27,.134))
	panel(GREY,Vector3(0,y+.531,0),Vector3(span*2+.78,.137,length+.51))

func _hoist() -> void:
	for s: float in SIDES:
		var at := Vector3(a*.28*s,h-.61,0)
		m.box(OCHRE,at,Vector3(.091,.426,b*1.85))
		for face: float in SIDES:
			m.box(OCHRE,at+Vector3.UP*.198*face,Vector3(.284,.046,b*1.85),.004)
	var bridge := Vector3(0,h-.98,-b*.41)
	m.box(OCHRE,bridge,Vector3(a*.62,.41,.46),.012)
	m.box(IRON,bridge+Vector3(a*.186,-.266,0),Vector3(.727,.381,.652),.021)
