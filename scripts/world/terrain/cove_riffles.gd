extends RefCounted
## Follow the three surveyed reaches in the existing hydrograph. Arrival at a
## graded road still cuts the ribbon in DemTerrain. Do not alter swimming maps.
const REACHES := [Vector2(-2702.1,1139.9),Vector2(-2762.1,841.1),Vector2(2355.4,2366)]
const BANDS := 10

static func build_reach(ground: DemTerrain,run: Array[Vector3],half: float) -> bool:
	var at := Vector2(run[0].x,run[0].z)
	var id := REACHES.find(at)
	if id < 0:
		return false
	var swift := id==2
	var centers := PackedVector3Array()
	for i in range(1,run.size()):
		var a := run[i-1]
		var b := run[i]
		var count := ceili(a.distance_to(b)/(0.42 if swift else 0.92))
		for j in count:
			var p := a.lerp(b,float(j)/count)
			# Interpolate the trough, smoothing small steps on the shallow ford.
			p.y = lerpf(p.y,ground.height_at(p.x,p.z)+ground.WATER_DEPTH,0.87 if swift else 0.32)
			centers.append(p)
	centers.append(run.back())
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var length := 0.0
	# The ford runs east to west. Scroll the texture downstream regardless
	# of the order of the polylines in the survey.
	var sign_flow := 1.0 if run[0].y > run.back().y else -1.0
	for i in centers.size():
		var p := centers[i]
		var prev := centers[maxi(0,i-1)]
		var next := centers[mini(centers.size()-1,i+1)]
		var axis := (next-prev).normalized()
		var cross_bank := Vector3(-axis.z,0,axis.x).normalized()
		var grade := absf(axis.y)
		length += p.distance_to(prev)
		var head := smoothstep(0,8,length)*smoothstep(0,8,p.distance_to(run.back()))
		var drop := 0.0
		if swift:
			# A series of exposed stone lips between the rolling upper and
			# lower channel. Keep the low end above the surveyed bed.
			var band := smoothstep(2194,2201,p.z)*(1.0-smoothstep(2238,2245,p.z))
			var step := fposmod(length*0.46+0.25*sin(length*0.4),1.0)
			drop = (step-smoothstep(0.68,0.95,step))*0.34*band
		var width := half*(1.0+head*(0.075*sin(length*0.74)+0.053*sin(length*1.53)))
		for j in BANDS+1:
			var lateral := j*2.0/BANDS-1.0
			var q := p+cross_bank*lateral*width
			var bed := ground.height_at(q.x,q.z)
			var edge := smoothstep(0.62,1.0,absf(lateral))
			q.y += (drop+ground.rain*0.059)*(1.0-edge)*head
			# Bury the last band, eliminating exposed vertical cuts. Across
			# steep banks avoid draping the free surface up the hillside.
			q.y = minf(q.y,bed+0.34+0.27*drop)
			q.y -= edge*0.38*head
			var depth := clampf((q.y-bed)/0.34,0,1)
			st.set_color(Color(depth,grade,edge,1))
			st.set_uv(Vector2(lateral*width,length*sign_flow))
			st.add_vertex(q)
			if i>0 and j>0:
				var k := i*(BANDS+1)+j
				for index in [k-BANDS-2,k,k-BANDS-1,k-BANDS-2,k-1,k]:
					st.add_index(index)
	st.generate_normals()
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.name = "Riffle_%d" % id
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = ground.WATER_RANGE
	var water := ShaderMaterial.new()
	water.shader = preload("res://shaders/cove_riffles.gdshader")
	water.set_shader_parameter("ripples",preload("res://assets/terrain/cove/woodlot/current.png"))
	water.set_shader_parameter("alluvium",preload("res://assets/terrain/cove/woodlot/gravel_stones_diffuse.jpg"))
	water.set_shader_parameter("rough_water",swift)
	water.set_shader_parameter("rain",ground.rain)
	ground.wet_materials.append(water)
	mi.material_override = water
	ground.add_child(mi)
	return true
