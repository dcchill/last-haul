extends RefCounted
## Woodlands West End only. The site bake owns transforms and collision.
const BODY := preload("res://shaders/cove_coachwork.gdshader")
const DUST := preload("res://assets/materials/shared/wear_mask.jpg")
const TINT := {"saloon":Color(.79,1.19,.92),"panel_van":Color("9d998f"),"crew":Color("913e36")}
var models := {}
var footprints := PackedVector4Array()
var street_entries := 0
var spill: Array[SpotLight3D] = []
var baseline := {}
var last_light := -1.


func load_kit() -> void:
	models.clear()
	footprints.clear()
	spill.clear()
	last_light = -1.
	var root: Node3D = load("res://assets/terrain/cove/deane/deane.glb").instantiate()
	for part: MeshInstance3D in root.find_children("*","MeshInstance3D",true,false):
		var key := str(part.name)
		var mesh: ArrayMesh = part.mesh.duplicate()
		mesh.resource_name = key
		models[key] = mesh
		if TINT.has(key):
			_paint(mesh,TINT[key])
	root.free()
	var red: ArrayMesh = models.saloon.duplicate()
	_paint(red,Color(1.75,.69,.5))
	models.oxide = red


func _paint(mesh: ArrayMesh, tint: Color) -> void:
	for i in mesh.get_surface_count():
		var source := mesh.surface_get_material(i)
		if source.resource_name=="plate":
			var plate: StandardMaterial3D = source.duplicate()
			plate.albedo_texture = preload("res://assets/terrain/cove/motor_print.png")
			plate.uv1_offset.x = .25 if tint.r>1. else 0.
			mesh.surface_set_material(i,plate)
		if source.resource_name!="coachwork":
			continue
		var paint: ShaderMaterial
		if source is ShaderMaterial:
			paint = source.duplicate()
		else:
			paint = ShaderMaterial.new()
			paint.resource_name = "coachwork"
			paint.shader = BODY
			paint.set_shader_parameter("deposits",DUST)
			if source.albedo_texture:
				paint.set_shader_parameter("finish",source.albedo_texture)
			if source.ao_texture:
				paint.set_shader_parameter("cavity",source.ao_texture)
		paint.set_shader_parameter("tint",tint if paint.get_shader_parameter("finish") or mesh.resource_name!="saloon" else tint*Color("39475f"))
		mesh.surface_set_material(i,paint)


# Intercept only the four surveyed positions. Leave the sealed Richmond
# installer intact, including its standard 160 mm collision radius.
func crossing(streets: Node3D, fittings: Array) -> Array:
	var others := []
	for row: Array in fittings:
		if row[0]!="signal" or absf(row[3]-98.7)>6. or absf(row[1]+2334.)>7.:
			others.append(row)
			continue
		var p := Vector3(row[1],row[2],row[3])
		var pole := StaticBody3D.new()
		pole.set_meta("surface","metal")
		pole.position = p+Vector3.UP*1.7
		var hit := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = .16
		shape.height = 3.53
		hit.shape = shape
		pole.add_child(hit)
		streets.add_child(pole)
		var head := MeshInstance3D.new()
		head.mesh = models.crossing
		head.transform = Transform3D(Basis(Vector3.UP,row[4]),p)
		head.visibility_range_end = 210.
		head.visibility_range_end_margin = 6.
		streets.add_child(head)
	return others


func street(streets: Node3D, infill: Node3D) -> void:
	for record: Array in infill.get_meta("deane").service:
		var item := MeshInstance3D.new()
		item.mesh = models[record[0]]
		item.transform = record[1]
		item.visibility_range_end = 245. if record[0] in ["line_post","transformer"] else 203.
		item.visibility_range_end_margin = 7.
		streets.add_child(item)
		if TINT.has(record[0]):
			_footprint(item)
	street_entries = footprints.size()


func frontage(host: Node3D) -> void:
	# The street stays resident while the shop unloads and streams back.
	footprints.resize(street_entries)
	spill.clear()
	last_light = -1.
	_daylight(host)
	_shopfront(host)
	# _frontage creates these direct children from the registered site plan.
	for part in host.get_children():
		if part is MeshInstance3D and part.mesh:
			match part.mesh.resource_name:
				"car_rust": part.mesh = models.oxide
				"delivery_van": part.mesh = models.panel_van
				_: continue
			_footprint(part)


func _footprint(item: MeshInstance3D) -> void:
	var pose := item.global_transform
	var bounds := item.mesh.get_aabb()
	var p := pose*bounds.get_center()
	var axis := pose.basis.z if bounds.size.z>bounds.size.x else pose.basis.x
	footprints.append(Vector4(p.x,p.z,axis.x,axis.z))
	footprints.append(Vector4(minf(bounds.size.x,bounds.size.z)*.43,maxf(bounds.size.z,bounds.size.x)*.48,0.,0.))


# Apertures in city_plan.compile_plan, in shop metres. The display on
# the eastern return beyond the checkout is boarded. Keep its throw out.
# The three high rear lights are behind blinds and face the service alley.
const OPENINGS := [
	[Vector3(-3.1,2.13,-.34),Vector3(.1,-.36,-1),6.1,1.05],
	[Vector3(3.74,2.16,-.34),Vector3(-.4,-.35,-1),8.65,1.38],
	[Vector3(6.84,2.14,-3.9),Vector3(-1,-.34,-.14),5.55,1.12],
	[Vector3(-5.25,2.21,-15.12),Vector3(0,-.48,1),4.65,.34],
	[Vector3(-1.12,2.21,-15.12),Vector3(0,-.48,1),4.65,.42],
	[Vector3(3.32,2.21,-15.12),Vector3(0,-.48,1),4.65,.37],
]
var shop_inverse: Transform3D
var adaptation := 0.


func _daylight(host: Node3D) -> void:
	shop_inverse = host.global_transform.affine_inverse()
	for opening: Array in OPENINGS:
		var light := SpotLight3D.new()
		light.position = opening[0]
		light.basis = Basis.looking_at(opening[1])
		light.spot_angle = 68. if opening[3]>1. else 41.
		light.spot_angle_attenuation = .88
		light.spot_attenuation = .72
		light.spot_range = opening[2]
		light.light_energy = 0.
		# These represent the diffuse sky through openings. Don't inject a
		# second bounce into SDFGI or produce bright specular point sources.
		light.light_bake_mode = Light3D.BAKE_DISABLED
		light.light_volumetric_fog_energy = 0.
		light.light_specular = 0.
		light.shadow_enabled = opening[2]>7.
		light.shadow_blur = 3.
		light.distance_fade_enabled = true
		light.distance_fade_begin = 23.
		light.distance_fade_shadow = 17.
		light.distance_fade_length = 9.
		host.add_child(light)
		spill.append(light)


# Only advance on a live presentation tick. A time-of-day resample or a
# graphics settings refresh must never count as another adaptation step.
func adapt(grade: ZoneGrade, camera: Camera3D, dt: float) -> void:
	var gain := 0.
	if not spill.is_empty() and is_instance_valid(spill[0]):
		var local := shop_inverse*camera.global_position
		if absf(local.x)<7. and local.y>0. and local.y<4.1 and local.z<0. and local.z>-15.3:
			var view := shop_inverse.basis*(-camera.global_basis.z)
			var depth := minf(-local.z,7.-local.x)
			var opening := maxf(view.z,view.x*.8)*(1.-smoothstep(5.,10.,-local.z))
			gain = smoothstep(0.,3.,depth)*(1.-grade.night)*(.34-.23*maxf(0.,opening))
	if gain==0. and adaptation==0.:
		return
	adaptation = move_toward(adaptation,gain,dt*(.58 if gain<adaptation else .22))
	grade.env.tonemap_exposure = grade.zone.atmosphere.profile.exposure*(1.+adaptation)


func bounce(grade: ZoneGrade, eye: Vector3, inside: float) -> void:
	var env := grade.env
	var air := grade.zone.atmosphere
	var nearby := 1.-smoothstep(22.,35.,eye.distance_to(Vector3(-2339.,227.,108.)))
	var day := (1.-grade.night)*(1.-.62*grade.late)*(1.-.24*air.cover)
	var energy := day*(.84 if env.sdfgi_enabled else 2.92)
	if not spill.is_empty() and is_instance_valid(spill[0]):
		if energy!=last_light:
			var sky := Color("e1edff").lerp(Color("fff4df"),.57*(1.-air.cover))
			for i in spill.size():
				spill[i].light_energy = energy*OPENINGS[i][3]
				spill[i].light_color = sky
			last_light = energy
	if nearby==0. and baseline.is_empty():
		return
	var sun := grade.zone._sun
	if baseline.is_empty():
		baseline = {"radius":env.ssao_radius,"intensity":env.ssao_intensity,"affect":env.ssao_light_affect,
			"bias":sun.shadow_bias,"normal":sun.shadow_normal_bias}
	var blend := nearby*(1.-grade.night)
	sun.shadow_bias = lerpf(baseline.bias,.044,blend)
	sun.shadow_normal_bias = lerpf(baseline.normal,1.12,blend)
	env.ambient_light_energy *= 1.-nearby*lerpf(.32*(1.-grade.night)*(1.-air.cover*.54),.61,inside)
	env.ambient_light_sky_contribution = lerpf(.78,1.,grade.night)-nearby*lerpf(.15,.56,inside)
	var sky := Color("a0b8cf").lerp(Color("bac3c9"),smoothstep(.03,1.,air.cover)).lerp(Color("43556d"),grade.night)
	env.ambient_light_color = sky.lerp(Color("ccd1d4"),blend)
	env.ssao_radius = baseline.radius-.15*blend
	env.ssao_intensity = baseline.intensity+.43*blend
	env.ssao_light_affect = baseline.affect+.12*blend
	if nearby==0.:
		baseline.clear()


const IRON := "pbr_steel_dark@aged"
const PINE := "pbr_metal_painted_green@aged"
const HEM := "pbr_fabric_tan@weathered"

# Continue the straight rail around the four facets of the curved display.
# Radial ribs carry the front valance. Stitch the gores to a bias binding.
func _edge(t: float, v: float) -> Vector3:
	var a := clampf(t,0.,1.)*PI*.5
	var point := Vector3(5.1,3.65,-2.1)+Vector3(sin(a),0,cos(a))*(2.18+v*1.02)
	point.x += minf(t,0.)*3.3
	point.y -= .643*pow(v,1.24)+.027*sin(PI*v)*absf(sin(PI*13.*t))
	return point


func _shopfront(host: Node3D) -> void:
	var m := MeshKit.new()
	for i in range(-10,13):
		var fabric := HEM if i%2 else "pbr_fabric_white@dirty"
		for k in 4:
			var t := (i+.25*k)/13.
			var u := t+.25/13.
			var normal := Vector3(sin(maxf(0.,t)*PI*.5),0,cos(maxf(0.,t)*PI*.5))
			for j in 5:
				var a := _edge(t,j*.2)
				var b := _edge(t,j*.2+.2)
				m.quad(fabric,a,b,_edge(u,j*.2+.2),_edge(u,j*.2),Vector3.UP)
				m.quad(fabric,a,b,_edge(u,j*.2+.2),_edge(u,j*.2),Vector3.DOWN)
				if k==0:
					m.tube(HEM,a,b,.005,.005,5,false)
			var f := _edge(t,1.)
			var g := _edge(u,1.)
			var h := f-Vector3.UP*(.155+.043*sin(k*PI*.25))
			var l := g-Vector3.UP*(.155+.043*sin((k+1)*PI*.25))
			m.quad(fabric,f,g,l,h,normal)
			m.quad(fabric,f,g,l,h,-normal)
			m.tube(HEM,h,l,.007,.007,6,false)
			m.tube(IRON,f-normal*.033-Vector3.UP*.031,g-normal*.033-Vector3.UP*.031,.021,.021,8,false)
		if i in [-10,-1,0,4,8,12]:
			var a := _edge(i/13.,0.)
			var b := _edge(i/13.,1.)-Vector3.UP*.033
			m.tube(IRON,a-Vector3.UP*.089,b,.018,.018,10)
			m.tube(IRON,a-Vector3.UP*.94,b,.016,.016,10)
			m.tube(IRON,a-Vector3.UP*.99,a,.028,.028,10)
	# Rebated sill caps, inner glazing stops and transom hinge barrels.
	for opening in [[-5.02,0.,3.10,0.],[-1.72,0.,3.12,0.],[3.76,0.,2.42,0.],
			[7.2,-3.89,3.32,90.],[7.2,-7.39,3.32,90.]]:
		m.push_at(Vector3(opening[0],0,opening[1]),Vector3(0,opening[3],0))
		var w: float = opening[2]-.16
		m.box(IRON,Vector3(0,.568,-.013),Vector3(w,.019,.231),.004,Vector3(4,0,0))
		m.box(PINE,Vector3(0,.55,.104),Vector3(w,.042,.019),.004)
		for y in [.599,2.518,2.709]:
			m.box(PINE,Vector3(0,y,-.129),Vector3(w,.041,.033),.006)
		for sign_x in [-1.,1.]:
			m.box(PINE,Vector3(sign_x*(w*.5-.019),1.55,-.112),Vector3(.033,1.953,.073),.005)
			m.cyl(IRON,Vector3(sign_x*w*.32,2.69,.013),.021,.139,12,Vector3.RIGHT)
		m.pop()
	var shade := m.build_instance()
	for i in shade.mesh.get_surface_count():
		var slot := (shade.mesh as ArrayMesh).surface_get_name(i)
		if "fabric" in slot:
			var cloth := shade.mesh.surface_get_material(i).duplicate() as ShaderMaterial
			if cloth:
				cloth.set_shader_parameter("tint",Color("8a4339" if slot==HEM else "c5b594"))
				shade.set_surface_override_material(i,cloth)
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	DistanceFade.settle(shade,129.,9.)
	host.add_child(shade)
