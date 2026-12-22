extends "res://scripts/world/terrain/cove_yard.gd"
## A cast-in-place cut-and-cover vault. The earthen cap continues down to
## the surrounding hillside and uses the same triangles for foot traffic.
func build_site() -> void:
	slab()
	_berm()
	box("stone",0,3.58,0,12.6,0.52,18.3,true)
	box("basalt",0,1.68,-8.8,12,3.36,0.4,true)
	for s in [-1,1]:
		box("stone",s*5.82,1.68,0,0.36,3.36,18,true)
		box("basalt",s*5.52,2.97,0,0.75,0.75,18,false,Basis(Vector3.BACK,PI/4))
		for i in 6:
			var z := -7.6+i*3
			box("basalt",s*5.61,1.62,z,0.12,3.24,0.14)
			tube("oxide" if s==1 else "zinc",Vector3(s*4.88,2.93,z-1.5),Vector3(s*4.88,2.93,z+1.5),0.12)
			tube("iron",Vector3(s*4.88,2.93,z),Vector3(s*4.88,2.93,z+0.09),0.165)
			box("iron",s*4.88,3.16,z,0.073,0.38,0.08)
		# Flared wing walls, caps and rain seams.
		var rot := Basis(Vector3.UP,s*0.52)
		for i in 4:
			var center := Vector3(5.8*s,0,8.8)+rot.z*(i*1.72+0.86)
			var top := 3.77-i*0.89
			emit("stone",cube,center+Vector3.UP*(top-1)*0.5,Vector3(0.55,top+1,1.71),rot)
			solid("concrete",center+Vector3.UP*(top-1)*0.5,Vector3(0.55,top+1,1.71),rot)
			emit("basalt",cube,center+Vector3.UP*top,Vector3(0.67,0.15,1.75),rot)
		for x in [1.85,5.24]:
			box("basalt",s*x,1.93,9.15,0.56,4.02,0.84,true)
		slats(s*3.55,2.63,9.25,1.75,0.69)
		for i in 7:
			var len := rng.randf_range(0.16,1.4)
			box("basalt",s*(2.76+i*0.21),2.3-len/2,9.206,rng.randf_range(0.02,0.09),len,0.015)
		bollard(s*2.46,11.76)
	end_wall("stone",8.94,3.98,1.51,2.65,0.52)
	box("basalt",0,4.03,9.32,12.66,0.26,1.71,true)
	box("iron",0,3.72,9.63,5.4,0.24,1.95,true)
	plaque("EIDOLON    /    TRANSFER",-0.03,3.18,9.34,3.12,0.49,"slate")
	strip_light(0,3.51,10.2,Color("ffe2b2"),2.3)
	# Captured sliding slab parked against its guide. Wear is concentrated on
	# the track, dog recesses, wheel and stainless kick plate.
	box("iron",0,2.72,9.68,7.46,0.135,0.16)
	box("slate",3.46,1.29,9.78,3.18,2.58,0.34,true)
	for i in 4:
		box("green",2.29+0.78*i,1.29,9.97,0.69,2.15,0.045)
	for y in [0.21,2.32]:
		box("zinc",3.46,y,10,3.24,0.16,0.078)
		for x in [2.05,2.36,4.52,4.84]:
			tube("iron",Vector3(x,y,10.04),Vector3(x,y,10.065),0.043,-1,6)
	padlock_wheel(2.58,1.32,10)
	for y in [0.488,2.099]:
		box("iron",3.48,y,10.018,3.114,0.096,0.088)
		for x in [2.051,3.441,4.842]:
			tube("zinc",Vector3(x,y,10.054),Vector3(x,y,10.092),0.039,-1,6)
	fitting("sitework","isolator",Vector3(5.585,1.172,2.98),Basis(Vector3.UP,-PI/2))
	for z in [2.884,3.076]:
		tube("zinc",Vector3(5.55,0.109,z),Vector3(5.55,1.16,z),0.025)
	for x in [2.3,4.65]:
		tube("iron",Vector3(x,2.66,9.62),Vector3(x,2.66,9.94),0.14)
		box("rust",x,2.54,9.98,0.18,0.48,0.08)
	# A short baffle breaks the view through to the clean side. Both ends pass.
	box("basalt",0,1.63,1.2,5.25,3.26,0.3,true)
	for x in [-3.6,3.6]:
		box("iron",x,3.19,0,0.38,0.19,17.5)
		for z in [-5,3.6]:
			strip_light(x,3.03,z,Color("d1e8ee"),2.8)
	strip_light(0,3.1,6.32,Color("ffd5a1"))
	near = true
	bench(-0.72,1.95)
	task_lamp(-1.03,1.83)
	prop("chair",-0.54,0,3.16,PI-0.41)
	prop("+curled_floor_mat",0,0.005,7.09,0.07,false)
	prop("+damaged_drain_grate",-3.8,0.005,1.31,0,false)
	for s in [-1,1]:
		box("green",s*5.618,0.51,0,0.047,0.95,17.21)
		box("oxide",s*5.592,1.05,0,0.034,0.088,17.21)
		box("iron",s*5.51,0.11,0,0.18,0.22,17.28)
		box("iron",s*2.51,1.64,1.37,0.13,3.23,0.07)
	plaque("TRANSFER   01",1.6,2.06,1.39,1.42,0.34)
	_panel(-0.6,1.77,1.35,1.8,1.03)
	prop("+portable_radio",-1.52,0.90,1.98,0.25,false)
	prop("+specimen_bag_tray",-0.34,0.90,1.98,-0.07,false)
	prop("+chipped_ceramic_mug",0.27,0.90,2.1,0,false)
	prop("+torn_shipping_envelope",0.67,0.014,3.27,0.17,false)
	prop("+filter_cartridge_rack",-4.82,0,-5.64,PI/2)
	prop("+filter_cartridge_rack",-4.82,0,-2.6,PI/2)
	prop("+steel_locker",4.93,0,4.61,-PI/2)
	prop("+steel_locker_damaged",4.93,0,6.2,-PI/2)
	prop("rack_pallet",2.7,0,-7.55)
	prop("+spill_pallet",-0.6,0,-6.91)
	prop("electrical_box",-4.81,0,6.04,PI/2)
	for i in 3:
		var x := -3.45+i*1.04
		fitting("sitework","scrubber",Vector3(x,0,-7.74))
		tube("iron",Vector3(x,2.486,-7.74),Vector3(x,2.57,-7.74),0.138)
		tube("iron",Vector3(x,2.846,-7.74),Vector3(x,2.997,-7.74),0.097)
		solid("metal",Vector3(x,1.22,-7.74),Vector3(0.84,2.44,0.84))
		conduit("oxide",[Vector3(x,2.4,-7.74),Vector3(x,2.92,-7.74),Vector3(-4.88,2.92,-7.74)],0.068)
	near = false
	for x in [-3.8,-2.5]:
		tube("rust",Vector3(x,4,-5),Vector3(x,6.48,-5),0.32)
		tube("iron",Vector3(x,6.34,-5),Vector3(x,6.86,-5),0.54)
		tube("zinc",Vector3(x,6.86,-5),Vector3(x,7.01,-5),0.62,0.14)
		solid("metal",Vector3(x,5.76,-5),Vector3(0.7,2.33,0.7))

func _berm() -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(terrain.earthwork_material())
	var rows := []
	var cover := RandomNumberGenerator.new()
	cover.seed = 829725
	for j in 27:
		var row := PackedVector3Array()
		for i in 35:
			var x := (i-17)*1.18
			var z := 8.75-j*1.14
			var t := maxf(absf(x)-6,-z-9)
			var fill := 4.04+maxf(0,6.2-absf(x))*0.17+0.19*sin(x*1.3+z*0.53)
			if j==0:
				fill = minf(fill,lerpf(4.121,3.667,smoothstep(4.,5.89,absf(x))))
			row.append(Vector3(x,lerpf(fill,land(x,z)-0.55,smoothstep(0,12,t)),z))
		rows.append(row)
		if j==0:
			_wing_fill(surface,row)
			continue
		for i in 34:
			for v in [rows[j-1][i],row[i],rows[j-1][i+1],rows[j-1][i+1],row[i],row[i+1]]:
				var world: Vector3 = transform*v
				surface.set_color(Color(terrain.forest_at(world.x,world.z),0.,0.))
				surface.add_vertex(v)
			# Sample the same pair of triangles as the walk surface. Leave the
			# access apron, vent collars, inspection track and wall uncovered.
			if j<=2 or j>=26 or absf(row[i].x)>18.:
				continue
			for k in 6:
				var u := cover.randf()
				var v := cover.randf()
				var a: Vector3 = rows[j-1][i]
				var b := row[i]
				var c: Vector3 = rows[j-1][i+1]
				if u+v>1.:
					a = row[i+1]
					u = 1.-u
					v = 1.-v
				var at := a+(b-a)*u+(c-a)*v
				if at.y<land(at.x,at.z)+.025 or (absf(at.z+5.)<1.46 and absf(at.x+3.15)<2.36):
					continue
				var drift := sin(at.x*.69+at.z*.39)+cos(at.z*.94-at.x*.18)+.54*sin(at.x*1.86+at.z)
				var stone := drift<-.76
				if cover.randf()>(.41 if stone else .69+.29*drift):
					continue
				var id := "tuft"+str(k%3)
				var spread := cover.randf_range(.99,2.06)*(.9+.22*drift)
				if stone:
					id = "scree"
					spread = cover.randf_range(.047,.24)
				elif k==2 and drift>.4:
					id = "fern1"
					spread *= .77
				elif k==4 and drift>1.16 and at.y<3.88:
					id = "edge_brush"
					spread *= .47
				var normal := (c-a).cross(b-a).normalized()
				if normal.y<0.:
					normal = -normal
				planting(id,at.x,at.y-.026,at.z,k*2.72+j*.49,spread,normal)
	surface.index()
	surface.generate_normals()
	var earth := MeshInstance3D.new()
	earth.mesh = surface.commit()
	add_child(earth)
	earth.create_trimesh_collision()
	earth.get_child(0).set_meta("surface","grass")
	DistanceFade.settle(earth,360,40)
	terrain.reserve_plot(Rect2(position.x-20,position.z-21,40,30))

# Match the edge of the first row exactly, then follow the flare of each
# retaining wall. Bury the toe below the survey. The open apron stays clear.
func _wing_fill(surface: SurfaceTool, crest: PackedVector3Array) -> void:
	for side in [-1,1]:
		var last := PackedVector3Array()
		for j in 9:
			var t := float(j)/8.
			var row := PackedVector3Array()
			for i in 13:
				var start := crest[17+side*(5+i)]
				var x: float = start.x+side*3.37*t*(1.-i/12.)
				var z := start.z+6.066*t
				var y := lerpf(start.y,land(x,z)-.36,t)
				y += sin(t*PI)*minf(1.,i*.36)*(.29+.19*sin(.92*x+.68*z))
				var p := Vector3(x,y,z)
				row.append(p)
				if not i or not j:
					continue
				var left := i-1 if side>0 else i
				var right := i if side>0 else i-1
				for v in [row[left],last[left],row[right],row[right],last[left],last[right]]:
					var world: Vector3 = transform*v
					surface.set_color(Color(terrain.forest_at(world.x,world.z),0.,0.))
					surface.add_vertex(v)
				if p.y-land(x,z)>.12 and sin(x*1.12+z*.78)>-.42:
					var normal := (row[right]-row[left]).cross(last[i]-p).normalized()
					planting("fern2" if i%3==0 else "tuft2",x,y-.027,z,2.26*i,1.19+.34*cos(i*j),normal)
			last = row
