extends RefCounted
## The terrain bake owns exterior wall collision. Each fitted ground floor
## shares the building's frame, with the visible slab at local Y = .04.
const FLOOR := .04
const TRIM := "pbr_metal_painted_grey@aged"
const RAIL := "pbr_steel_galvanised@aged"
const HOMES := ["Cottage","Home","Duplex","Trailer"]
const BLINDS := ["pbr_fabric_tan@aged","pbr_fabric_tan@clean","pbr_fabric_tan@silvered","pbr_fabric_tan@rusted"]
const Finish := preload("res://scripts/world/badlands/finishes.gd")

func place(root: Node3D, unit: Array, plan: Dictionary) -> void:
	var site := int(unit[0])
	var role := String(unit[1])
	var w := float(unit[5]) - .88
	var d := float(unit[6]) - .88
	var h := float(plan.ceiling) - FLOOR
	var home := role in HOMES
	var active := site == 0
	var clinic: bool = plan.style in ["ward","screen","lab","cold"]
	var high := h > 5.0
	var hangar := role in ["Hangar","Maintenance"]
	var revised := bool(plan.get("revised",false))
	var wear := "aged" if active else ("dirty" if site in [9,10,12] else ("weathered" if site in [1,13] else "abandoned"))
	var building := MapBuilding.new()
	building.name = plan.id + " " + role
	building.set_meta("purpose",plan.purpose)
	building.transform = Transform3D(Basis(Vector3.UP,-deg_to_rad(unit[8])),Vector3(unit[2],unit[3]+FLOOR,unit[4]))
	root.add_child(building)
	var items := []
	var options := {"wear":wear,"lights":false}
	var loose := {"wear":wear,"lights":false,"solid":false}
	var dirty_desk := false
	for prop: Array in plan.fittings:
		var key := String(prop[0])
		var t := Transform3D(Basis(Vector3.UP,deg_to_rad(prop[3])),Vector3(prop[1],0,prop[2]))
		if KitLib.has(key):
			items.append([key,t,options])
		else:
			building.furnish(key,t,true,wear)
		if key=="office_desk" and role in ["Office","Weigh office"] and absf(prop[2]-.25)<.1:
			building.furnish("computer_workstation",t*_at(-.28,.788,-.047,4),false,wear)
			continue
		if key == "office_desk" and not dirty_desk and not (active and revised):
			# A single occupied desk per shift. Both pieces sit on the .7875 m top.
			items.append(["portable_radio",t*_at(-.71,.788,-.21,12),loose])
			items.append(["chipped_ceramic_mug",t*_at(.52,.788,.16,-28),loose])
			if not active:
				items.append(["papers_caught_against_obstacles",t*_at(.1,.001,.68,-11),loose])
			dirty_desk = true

	var finish := MeshKit.new()
	var plaster := "pbr_drywall_cream" if home or site in [0,7] else "pbr_drywall_white"
	if home and int(plan.id.substr(1))%3==0:
		plaster = "pbr_drywall_green"
	var wall := plaster + "@" + wear
	var skirt := "pbr_wood_dark@aged" if home else TRIM
	var paint := ("pbr_tile_teal" if clinic else ("pbr_drywall_green" if active else "pbr_drywall_grey")) + "@" + wear
	var ceiling := "pbr_drywall_cream@" + wear if home else "pbr_drywall_grey@" + wear
	if revised and not high and not home:
		ceiling = "pbr_drywall_white@aged" if active else "pbr_drywall_cream@dirty"
	if role=="Screening tent":
		ceiling = "pbr_fabric_tan@weathered"
		wall = "pbr_fabric_white@weathered"
		paint = "pbr_fabric_olive@dirty"
	var solid := StaticBody3D.new()
	solid.name = "Partitions"
	solid.set_meta("surface","wood" if home else "concrete")
	solid.set_meta("pen_resist",12.0 if home else 22.0)
	solid.set_meta("thickness",.14)
	var cols := []
	for r: Array in plan.walls:
		var center := Vector3(r[0],h*.5,r[1])
		var size := Vector3(r[2],h,r[3])
		finish.box(wall,center,size)
		var lip := Vector3(.018,0,.018)
		finish.box(skirt,Vector3(r[0],.075,r[1]),Vector3(size.x,.15,size.z)+lip)
		if not home:
			finish.box(paint,Vector3(r[0],.62,r[1]),Vector3(size.x,1.03,size.z)+lip*.5)
			finish.box(TRIM,Vector3(r[0],1.15,r[1]),Vector3(size.x,.055,size.z)+lip*2,.006)
		cols.append([center,size])
	if home:
		# Both leafless room openings are off the circulation spine.
		var z := (-2.2 if role=="Trailer" else -1.1)-1.8
		for side in [-1.0,1.0]:
			var center := Vector3(1.12*side,(h+2.14)*.5,z)
			var size := Vector3(.14,h-2.14,1.54)
			finish.box(wall,center,size)
			cols.append([center,size])
			for end in [-1.0,1.0]:
				finish.box(skirt,Vector3(center.x,1.07,z+end*.76),Vector3(.19,2.14,.08),.004)
			finish.box(skirt,Vector3(center.x,2.14,z),Vector3(.19,.09,1.62),.004)
			items.append(["kit_inst_switch_009",_at(side*1.047,1.04,z+.96,-side*90),loose])
		var bath_w := 3.64 if revised and role!="Trailer" else w*.5-1.19
		var bath_d := d*.5+z+1.73
		finish.box("pbr_tile_cream@dirty",Vector3(1.19+bath_w*.5,.003,(bath_d-d)*.5),Vector3(bath_w,.005,bath_d))
		if not revised:
			building.furnish("wall_clock",_at(-w*.21,2.06,z+1.875),false,wear)
		for prop: Array in plan.fittings:
			if prop[0] == "coffee_table":
				_rug(finish,_at(prop[1],.005,prop[2],prop[3]),role=="Trailer")
			if prop[0] == "nightstand" and not revised:
				items.append(["chipped_ceramic_mug",_at(prop[1],.565,prop[2],51),loose])
		if revised:
			preload("res://scripts/world/badlands/domestic.gd").new().place(building,finish,items,unit,plan,root.get_parent())
	if revised and active and plan.style not in ["ward","screen","lab","cold","store","diner","refuge"]:
		preload("res://scripts/world/badlands/duty.gd").new().place(building,finish,items,cols,unit,plan)
	if not cols.is_empty():
		Zone.add_boxes(solid,cols,Transform3D.IDENTITY)
		building.add_child(solid)
	else:
		solid.free()

	# Suspended finish and wall returns conceal the service void. At a
	# loading door the structure stays high, with pendants hung from rails.
	finish.box(ceiling,Vector3(0,h+.035,0),Vector3(w,.07,d))
	if not high:
		cols = [[Vector3(0,h+.035,0),Vector3(w,.07,d)]]
		var overhead := StaticBody3D.new()
		overhead.name = "Ceiling"
		overhead.set_meta("surface","metal")
		Zone.add_boxes(overhead,cols,Transform3D.IDENTITY)
		building.add_child(overhead)
	var gap := 1.55 if home else (29.0 if role in ["Hangar","Maintenance"] else (8.0 if unit[7]>=8 else 3.6))
	for face in 4:
		var end := face%2==0
		var extent := w if end else d
		var dist := d if end else w
		var cut := gap+.16 if end else 0.0
		finish.push_at(Vector3.ZERO,Vector3(0,90*face,0))
		for side in [-1.0,1.0]:
			var run := (extent-cut)*.5
			var mid: float = side*(extent+cut)*.25
			finish.box(skirt,Vector3(mid,.082,dist*.5-.016),Vector3(run,.164,.032))
			if not high:
				finish.box(wall,Vector3(mid,h*.5,dist*.5-.006),Vector3(run,h,.012))
				finish.box(skirt,Vector3(mid,h-.055,dist*.5-.028),Vector3(run,.11,.056))
				if not home:
					finish.box(paint,Vector3(mid,.612,dist*.5-.013),Vector3(run,1.03,.012))
					finish.box(TRIM,Vector3(mid,1.15,dist*.5-.031),Vector3(run,.055,.06),.005)
		finish.pop()
	if not high and role not in ["Control tower","Screening tent","Laundry","Parts","Dispensary"]:
		_shades(root.get_parent(),building,finish,unit,plan)
	if revised and not active:
		_daylight(root.get_parent(),building,finish,unit,h,d,home)
	if hangar:
		_flight_bay(building,finish,w,d,h,plan.id)
	if not home:
		var count := ceili(d/(5.5 if high else 2.4))
		for n in range(1,count):
			var z := (float(n)/count-.5)*d
			finish.box(TRIM,Vector3(0,h-.034,z),Vector3(w,.068,.049 if not high else .19))
			if high:
				finish.box(RAIL,Vector3(0,h-.17,z),Vector3(w,.26,.035))
				finish.box(TRIM,Vector3(0,h-.32,z),Vector3(w,.05,.19))
	var powered := active or site in [5,9,10]
	var light_fit := {"wear":wear,"lights":true,"solid":false}
	if home:
		# Daylight from the two exterior doors and one battery-backed task lamp.
		items.append(["kit_ind_light_caged_025",_at(-2.1,2.18,d*.5-.015,180),light_fit])
		items.append(["kit_inst_socket_009",_at(w*.5-.014,.32,.7,-90),loose])
	else:
		var y := h-2.1 if hangar else minf(h-.16,6.2)
		var runs := clampi(roundi(w/8.0),2,8)
		var lights := clampi(roundi(d/7.0),2,8)
		for col in runs:
			var x := w*((col+.5)/runs-.5)
			finish.box(RAIL,Vector3(x,y+.04,0),Vector3(.12,.08,d))
			for row in lights:
				var z := d*((row+.5)/lights-.5)
				finish.cyl(RAIL,Vector3(x,(h+y+.08)*.5,z),.019,h-y-.08,8)
				var lit := (powered and ((row+col)%2==0 or (active and not high))) or (col==0 and row==lights-1)
				if site==13 and row%3==0 and col%2==1:
					lit = true
				if lit:
					items.append(["kit_ind_light_batten_120",_at(x,y,z,90),loose])
					Finish.lamp(building,Vector3(x,y,z),clinic,high,(row+col)%3==0)
				else:
					finish.box(TRIM,Vector3(x,y-.03,z),Vector3(.18,.06,1.27),.008)
					finish.box("pbr_plastic_white@dirty",Vector3(x,y-.087,z),Vector3(.135,.055,1.21),.01)
		if role=="Headquarters":
			items.append(["kit_ind_light_caged_025",_at(-10,2.46,-d*.18+.14),light_fit])
			_notice(building,finish,Vector3(-20.95,2.1,-d*.18+.14),"WEST JCC    /    FLIGHT OPERATIONS","36    INBOUND      •      18    RELEASED")
			items.append(["electrical_panel",_at(-9.2,1.32,-d*.18+.10),loose])
			# Drop from the service tray to the back of the console bank.
			for x in [-9.35,-9.25,-9.15]:
				finish.cyl(RAIL,Vector3(x,(h+1.96)*.5,-d*.18+.14),.018,h-1.96,8)
			for x in [-6.0,-8.32,-10.64]:
				finish.box(TRIM,Vector3(x,.015,-1.72),Vector3(.12,.03,4.69),.005)
			finish.box(TRIM,Vector3(-8.32,.024,-4.0),Vector3(4.94,.052,.13),.008)
		if role in ["Field hospital","Evacuation ward","Clinic"]:
			items.append(["glove_dispenser",_at(-w*.31,1.36,-d*.18+.10),loose])
			items.append(["diagnostic_set",_at(-w*.24,1.41,-d*.18+.10),loose])
			_notice(building,finish,Vector3(-w*.31,2.32,-d*.18+.14),
				"HAVEN    /    EVACUATION" if site==13 else "TREATMENT    /    02","TRIAGE     •     WARD     •     TRANSPORT")
		if role in ["Intake","Lab"]:
			_notice(building,finish,Vector3(-w*.33,2.18,-d*.18+.14),"EIDOLON    /    SITE 09","INTAKE     •     SEALED TRANSFERS")
	if revised:
		Finish.service(building,finish,w,d,h,unit,plan)
		if not home:
			preload("res://scripts/world/badlands/plant.gd").place(building,finish,items,unit,plan)
		if site in [9,13] or plan.style in ["ward","screen","lab","cold","store","diner","refuge"]:
			preload("res://scripts/world/badlands/facility.gd").new().place(building,finish,items,unit,plan)
	var trim := finish.build_instance()
	for surface in trim.mesh.get_surface_count():
		var face := BLINDS.find(trim.mesh.surface_get_name(surface))
		if face>=0:
			var sector := posmod(roundi((face*90.0-unit[8])/30.0),12)
			trim.set_surface_override_material(surface,root.get_parent().shades[sector])
	trim.name = "Finish"
	trim.visibility_range_end = 128
	trim.visibility_range_end_margin = 12
	trim.set_instance_shader_parameter("floor_y",building.position.y)
	building.add_child(trim)
	building.add_kit(items,Transform3D.IDENTITY,building.position.y)
	building.finish()
	# Small homes have narrow openings and solid partitions. Fade furnishings
	# beyond the opposite row of houses. Keep the shell, blinds and walls
	# at their original range, including when looking through open doors.
	if home:
		var kit := building.get_node_or_null("FittingKit")
		if kit:
			MapKit.settle(kit,58.0)
	for child in building.get_children():
		if child is MeshInstance3D or child is MultiMeshInstance3D:
			child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			if home and (child.name == &"Interior" or String(child.name).begins_with("Textured_")):
				child.visibility_range_end = 58.0

func _flight_bay(host: Node3D, m: MeshKit, w: float, d: float, h: float, id: String) -> void:
	# Both doors roll up to 76% of the shell height. Truss chords and
	# luminaires are kept above that headroom, including in the lower bays.
	const STRIPE := "pbr_metal_painted_yellow@damaged"
	const KICK := "pbr_metal_painted_olive@aged"
	var bays := floori((d+.88)/5.85)
	var pitch := (d+.88)/bays
	var spacing := w/ceilf(w/3.0)
	var bottom := h-1.82
	for n in range(1,bays):
		var z := (n-bays*.5)*pitch
		m.box(TRIM,Vector3(0,bottom,z),Vector3(w,.17,.28))
		for j in ceili(w/3.0):
			var x := -w*.5+j*spacing
			var low := Vector3(x,bottom,z)
			var high := Vector3(x+spacing*.5,h-.08,z)
			m.tube(RAIL,low,high,.079,.079,6,false)
			m.tube(RAIL,high,low+Vector3.RIGHT*spacing,.079,.079,6,false)
	for side: float in [-1.0,1.0]:
		# Wheel guides, a service lane on either side and ladder stop marks.
		m.box(STRIPE,Vector3(side*4.36,.004,0),Vector3(.145,.007,d-.14))
		m.box(STRIPE,Vector3(side*(w*.5-3.2),.004,0),Vector3(.09,.007,d-.14))
		for z in [-9.0,0.0,9.0]:
			m.box(STRIPE,Vector3(side*3.68,.004,z),Vector3(1.21,.007,.16))
		var x := side*(w*.5-.023)
		m.box(KICK,Vector3(x,1.26,0),Vector3(.046,2.52,d))
		m.box(STRIPE,Vector3(x,2.59,0),Vector3(.049,.13,d))
		for y in [3.08,6.15,9.3]:
			m.box(RAIL,Vector3(x,y,0),Vector3(.2,.12,d))
		for n in bays:
			var z := (n+.5-bays*.5)*pitch
			# Fixed wired glass in the high strip over the workbenches.
			var p := Vector3(x,h-1.55,z)
			m.box(BLINDS[1 if side>0 else 3],p,Vector3(.072,.84,3.02))
			for s: float in [-1,1]:
				m.box(TRIM,p+Vector3.UP*.45*s,Vector3(.165,.065,3.14))
				for edge in [.5,1.54]:
					m.box(TRIM,p+Vector3.BACK*edge*s,Vector3(.117,.85,.059))
			if n>0:
				var rib := Vector3(x,h*.5,z-pitch*.5)
				m.box(TRIM,rib,Vector3(.095,h,.26))
				m.box(RAIL,rib+Vector3(-side*.034,1.6,0),Vector3(.33,h-3.2,.08))
				m.box(TRIM,rib+Vector3(-side*.19,1.6,0),Vector3(.04,h-3.2,.26))
		# One broad falloff per service line. Keep the centre parking lane open.
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(side*w*.25,h*.54,0)
		lamp.light_color = Color("ffeed7")
		lamp.omni_range = 25
		lamp.omni_attenuation = 1.16
		lamp.light_energy = 3.2
		lamp.distance_fade_enabled = true
		lamp.distance_fade_begin = 55
		lamp.distance_fade_length = 18
		host.add_child(lamp)
	_notice(host,m,Vector3(w*.34,3.5,-d*.5+.065),"ELLIS    /    BAY "+id.substr(2),"FOD CHECK     •     HOLD AT LINE")

func _rug(m: MeshKit, xf: Transform3D, small: bool) -> void:
	# A single bound runner under the coffee table, with a faded woven border.
	m.push(xf)
	var w := 1.78 if small else 2.65
	var d := 1.28 if small else 1.86
	m.box("pbr_fabric_red@weathered",Vector3.ZERO,Vector3(w,.008,d))
	for side in [-1,1]:
		m.box("pbr_fabric_grey@weathered",Vector3(side*(w*.5-.096),.005,0),Vector3(.066,.003,d-.12))
		m.box("pbr_fabric_grey@weathered",Vector3(0,.005,side*(d*.5-.093)),Vector3(w-.26,.003,.066))
	m.pop()

func _shades(zone: Node, host: Node3D, m: MeshKit, unit: Array, plan: Dictionary) -> void:
	var home := String(unit[1]) in HOMES
	var civic := int(unit[0]) in [1,2,7]
	var index := int(String(plan.id).substr(1))
	var half := .86 if home else (.97 if civic else 1.16)
	var frame := "pbr_wood_pine@weathered" if home else TRIM
	var fills := 0
	# Match the exterior centres, including boarded repairs. Keep the blind
	# in its reveal behind the furniture and leave the central doorway clear.
	for face in [1,3,0,2]:
		var end: bool = face%2==0
		var length := float(unit[5] if end else unit[6])
		var width := float(unit[6] if end else unit[5])
		var bays := floori(length/4.58)
		if home and end:
			bays = 3 if length<14 else 5
		var rot := Basis(Vector3.UP,face*PI*.5)
		var cut := (1.55 if home else (8.0 if unit[7]>=8 else 3.6)) if end else 0.0
		var filled := false
		for bay in bays:
			var x := ((bay+.5)/bays-.5)*length
			if (end and absf(x)<cut*.5+2.18) or (civic and (index+bay*7+face*3)%5==0):
				continue
			if face==0 and ((unit[1]=="Field hospital" and absf(x+10)<3.6) or (unit[1]=="Intake" and absf(x)<14)):
				continue
			var center := rot*Vector3(x,1.75,width*.5-.47)
			var clear := true
			for obj: Array in plan.fittings:
				if Vector2(center.x-obj[1],center.z-obj[2]).length_squared() < 1.74 and obj[0] not in ["bed_single","bed_double","nightstand","sofa","armchair","cot"]:
					clear = false
					break
			if not clear:
				continue
			m.push(Transform3D(rot,center))
			m.box(BLINDS[face],Vector3.ZERO,Vector3(half*2,1.21,.014))
			m.box(frame,Vector3(0,-.63,-.046),Vector3(half*2+.16,.066,.135),.004)
			m.box(frame,Vector3(0,.637,-.026),Vector3(half*2+.11,.093,.092),.004)
			for s in [-1,1]:
				m.box(frame,Vector3(s*half,0,-.026),Vector3(.047,1.2,.081))
			m.box(TRIM,Vector3(0,-.567,-.02),Vector3(half*2,.034,.04))
			m.box(TRIM,Vector3(half-.045,.196,-.048),Vector3(.009,.83,.009))
			m.cyl(frame,Vector3(half-.045,-.23,-.048),.016,.068,8)
			# The slats break direct light. The limited fill follows the sun.
			var tilt := 38.0+float((bay*19+index*5+face)%28)
			for slat in 18:
				m.box(frame,Vector3(0,-.512+slat*.06,-.033),Vector3(half*2,.008,.051),0,Vector3(tilt,0,0))
			for sign_x in [-1,1]:
				m.box(TRIM,Vector3(sign_x*half*.69,0,-.058),Vector3(.012,1.12,.008))
			m.pop()
			# Put one fill in the bedroom and one in the living space.
			if home and ((face==1 and center.z<0) or (face==0 and x<0)):
				continue
			var kitchen: bool = home and face==3 and absf(center.z)<1.5
			if kitchen or (not filled and fills < 4):
				var lamp := OmniLight3D.new()
				lamp.position = center-rot.z*.86
				lamp.set_meta("facing",host.basis*rot.z)
				lamp.light_size = .38
				lamp.shadow_enabled = home or fills==0
				lamp.distance_fade_shadow = 18
				lamp.omni_range = 6.8 if home else 9.0
				lamp.omni_attenuation = 1.04
				lamp.distance_fade_enabled = true
				lamp.distance_fade_begin = 28
				lamp.distance_fade_length = 12
				host.add_child(lamp)
				zone.window_lights.append(lamp)
				fills += 1
				filled = not kitchen

func _at(x: float,y: float,z: float,yaw := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP,deg_to_rad(yaw)),Vector3(x,y,z))

func _notice(host: Node3D, mesh: MeshKit, at: Vector3, heading: String, line: String) -> void:
	mesh.box(RAIL,at,Vector3(3.95,1.01,.075),.01)
	mesh.box("pbr_metal_painted_black@aged",at+Vector3.BACK*.042,Vector3(3.88,.94,.025))
	for n in 2:
		var label := Label3D.new()
		label.text = heading if n==0 else line
		label.position = at+Vector3(0,.17-.31*n,.06)
		label.font_size = 56
		label.pixel_size = .0038 if n==0 else .0027
		label.outline_size = 1
		label.modulate = Color("e2d3ab") if n==0 else Color("cab482")
		label.double_sided = false
		label.visibility_range_end = 36
		host.add_child(label)


# Daylight reflected through an open door reaches the slab first. High
# industrial windows are opaque diffusers like the ground-floor blinds.
func _daylight(zone: Node, host: Node3D, m: MeshKit, unit: Array, h: float, d: float, home: bool) -> void:
	for s: float in [-1,1]:
		var door := Vector3(0,1.95,s*(d*.5-1.68))
		_sun_patch(zone,host,door,Vector3.BACK*s,6.7 if home else 12.7,.64 if home else 1.31)
	if h<=5:
		return
	var w := float(unit[5])-.88
	var n := floori(float(unit[6])/5.85)
	for s: float in [-1,1]:
		var frame := Basis(Vector3.UP,s*PI*.5)
		for i in n:
			var z := ((i+.5)/n-.5)*float(unit[6])
			var p := Vector3(s*(w*.5-.042),unit[7]-1.66,z)
			m.push(Transform3D(frame,p))
			m.box(BLINDS[1 if s>0 else 3],Vector3.ZERO,Vector3(2.96,.78,.028))
			for a: float in [-1,1]:
				m.box(TRIM,Vector3(0,.422*a,-.018),Vector3(3.08,.069,.126),.007)
				m.box(TRIM,Vector3(a*1.503,0,-.018),Vector3(.065,.867,.127),.005)
				m.box(RAIL,Vector3(a*.493,0,-.029),Vector3(.041,.84,.084),.004)
			m.pop()
			if i%2==int(s>0):
				_sun_patch(zone,host,p-Vector3.RIGHT*s*1.48,Vector3.RIGHT*s,maxf(14.4,h*1.58),1.57)

func _sun_patch(zone: Node, host: Node3D, at: Vector3, normal: Vector3, reach: float, gain: float) -> void:
	var fill := OmniLight3D.new()
	fill.position = at
	fill.set_meta("facing",host.basis*normal)
	fill.set_meta("gain",gain)
	fill.omni_range = reach
	fill.omni_attenuation = .82
	fill.light_size = .67
	fill.shadow_enabled = true
	fill.distance_fade_enabled = true
	fill.distance_fade_begin = 50.0
	fill.distance_fade_length = 17.0
	fill.distance_fade_shadow = 35.0
	host.add_child(fill)
	zone.window_lights.append(fill)
