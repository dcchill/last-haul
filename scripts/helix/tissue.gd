extends MeshInstance3D
## Deform one reusable surface in the survivor's solved body frame.
const FIBRE := Color("742f36")
const KERATIN := Color("a99776")
const SCUTE := Color("503940")
var surface := ImmediateMesh.new()
var tissue := ShaderMaterial.new()
var tint := Color.WHITE
var last_key := 0
var overlays := {}
var sides := 9
const Tendril := preload("res://scripts/helix/tendril.gd")
var tendril: Tendril

func _ready() -> void:
	name = "HelixTissue"
	mesh = surface
	tissue.shader = preload("res://shaders/helix_fibre.gdshader")
	material_override = tissue
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	visibility_range_end = 48

func pigment(p: Player, skin: SurvivorModel) -> void:
	var key := hash([p.survivor.adaptations,p.helix.is_active("dermal_camouflage")])
	if key!=last_key:
		last_key = key
		tint = Color("846067")
		for id in p.survivor.adaptations:
			tint = tint.lerp(HelixDB.family_color(id),.18)
		if p.helix.is_active("dermal_camouflage"):
			tint = Color("514d3b") if p.low_light() else Color("857963")
	if skin==null:
		return
	var targets := [skin.body_mesh]
	if p.weapons and p.weapons.arms:
		targets.append(p.weapons.arms.rig.get_node("Arms"))
	for obj: MeshInstance3D in targets:
		if not obj or (p.survivor.adaptations.is_empty() and not overlays.has(obj)):
			continue
		if not overlays.has(obj):
			var mat := obj.get_active_material(0) as StandardMaterial3D
			if not mat or not mat.albedo_texture:
				continue
			var overlay := ShaderMaterial.new()
			overlay.shader = preload("res://shaders/helix_skin.gdshader")
			overlay.set_shader_parameter("atlas",mat.albedo_texture)
			obj.material_overlay = overlay
			overlays[obj] = overlay
		var blend := .38 if p.helix.is_active("dermal_camouflage") else minf(.12,.025*p.survivor.adaptations.size())
		overlays[obj].set_shader_parameter("pigment",Color(tint,blend))

func pose(body: PlayerBody) -> void:
	var p := body.player
	var hx := p.helix
	pigment(p,body.skin)
	if not visible and not hx.any_active() and hx.combat.missiles.is_empty():
		return
	if tendril:
		tendril.hide()
	surface.clear_surfaces()
	visible = false
	var cam := get_viewport().get_camera_3d()
	if not cam or cam.global_position.distance_squared_to(body.global_position)>2304:
		return
	sides = 6 if cam.global_position.distance_squared_to(body.global_position)>100 else 10
	var j := body.joints
	var wrist: Vector3 = j.wrist_r
	var aim := body.global_basis.inverse()*p.look_dir()
	var eye := body.to_local(p.eye_pos())
	var side := body.global_basis.inverse()*p.global_basis.x
	var up := Vector3.UP
	for s in hx.slots:
		if s.active_t<=0:
			continue
		var t: float = s.duration-s.active_t
		var grow := smoothstep(.04,.24,t)*smoothstep(0,.18,s.active_t)
		if grow<.01:
			continue
		match s.family:
			"tendril_lash","tendril_grapple":
				var lash: bool = s.family=="tendril_lash"
				# Pass through each combat sector at windup + n * 50 ms.
				var sweep := clampf((t-float(s.def.get("windup",0))-.1)/.25,-.5,.5)
				var yaw := deg_to_rad(float(s.def.get("arc",0)))*sweep
				var stretch := smoothstep(.11,.31,t)*smoothstep(.04,.38,s.active_t)
				var end := eye+aim.rotated(up,yaw)*float(s.def.reach)
				if not lash and is_instance_valid(hx.combat.anchor):
					end = body.to_local(hx.combat.anchor.landing(true))
				var tip := wrist.lerp(end,stretch)
				if stretch>.02:
					var stop := hx.combat.ray(p,body.to_global(wrist),body.to_global(tip))
					if not stop.is_empty():
						tip = body.to_local(stop.position)
				if not tendril:
					tendril = Tendril.new()
					add_child(tendril)
				tendril.extend(j.elbow_r,wrist,tip,t,grow,lash,sides>6)
			"bone_spikes","bio_spike","predator_form","wall_grip":
				if s.family=="bone_spikes" and hx.is_active("predator_form"): continue
				for arm in [1,-1] if s.family in ["predator_form","wall_grip"] else [1]:
					var hand: Vector3 = wrist if arm==1 else j.wrist_l
					var elbow: Vector3 = j.elbow_r if arm==1 else j.elbow_l
					var dorsal: Vector3 = (up+side*arm*.45).normalized()
					strand(elbow.lerp(hand,.14),hand+aim*.056,dorsal*.032,grow*.058,FIBRE,.84)
					for i in 4:
						var root: Vector3 = hand.lerp(elbow,.18*i)+dorsal*.032
						var point: Vector3 = root+(aim*(.345-.045*i)+side*arm*(.038+.033*i)+up*(.065+.014*i))*grow
						strand(root.lerp(elbow,.19),root.lerp(point,.32),dorsal*.016,grow*.038,FIBRE,.54)
						strand(root,point,up*.028,grow*.029,KERATIN,.015)
				if s.family=="predator_form":
					for i in 6:
						var root: Vector3 = j.neck+side*(i-2.5)*.081
						strand(root,root+(up*(.13+.025*i)-aim*.16)*grow,side*.045,.062*grow,SCUTE,.12)
			"bulwark":
				var middle := eye+aim*.50-up*.29
				strand(j.wrist_l,middle,side*.03,.084*grow,FIBRE,.65)
				var integrity := clampf(float(s.shield)/s.def.shield,0,1)
				var vertical := side.cross(aim).normalized()
				# Dense basal membrane under overlapping transverse lamellae.
				for i in range(-6,7):
					var y := i*.055*grow
					var width := sqrt(maxf(0,1-pow(y/(grow*.39),2)))*.34*grow
					var root := middle+vertical*y-aim*.042*absf(i/6.0)
					var col := SCUTE.lightened(.025*((i+6)%4))
					var split := integrity<.55 and i%3==0
					var bow := aim*.06-vertical*.037
					strand(root-side*width,root+side*width,bow,.083*grow,col,.94)
					if split:
						strand(root-side*width*.5-aim*.067,root+side*width*.4-aim*.076,bow,.012*grow,FIBRE,.35)
				for i in [-1,1]:
					strand(middle-up*.32,middle+side*i*.14+vertical*.28,-aim*.14+side*i*.07,.048*grow,SCUTE.lightened(.07),.55)
			"reinforcement":
				if s.def.has("plates") and s.shield>0:
					var chest: Basis = j.torso
					var depth := .157 if p.loadout.slots.get("armor") else .086
					for i in 5:
						# Leave a pocket for the stock on the firing shoulder.
						var root: Vector3 = j.neck+chest*Vector3(0,-.10-.069*i,-depth)
						var a := root+chest*Vector3(-.176,.025,.029)
						var b := root+chest*Vector3(.085+.019*i,-.01,.043)
						strand(a,b,chest*Vector3(0,-.032,-.067),.057*grow,SCUTE.lightened(.022*i),.73)
					for i in 3:
						var pivot: Vector3 = j.neck+chest*Vector3(-.18,-.05-i*.036,0)
						strand(pivot+chest.z*.08,pivot-chest.z*.095,-chest.x*.058,.058*grow,SCUTE,.66)
			"seismic_slam","corrosive_expulsion":
				var origin := wrist if s.family=="seismic_slam" else eye+aim*.23-up*.13
				var pulse := sin(PI*clampf((t-float(s.def.windup))/.36,0,1))
				if pulse>.01:
					for i in 7:
						var dir := aim.rotated(up,(i-3)*.12)
						if s.family=="seismic_slam":
							dir = Vector3.FORWARD.rotated(up,i*.9)
							origin = Vector3.UP*.03
						strand(origin,origin+dir*pulse*1.6,up*(.08+.02*i),.014*pulse,FIBRE if s.family=="corrosive_expulsion" else KERATIN,.1)
		if not Coop.authority() and s.family=="bio_spike":
			for i in int(s.def.count):
				var distance := (t-float(s.def.windup)-.17*i)*55
				if distance<=0 or distance>s.def.reach:
					continue
				var tip := eye+aim*distance
				if hx.combat.ray(p,body.to_global(eye),body.to_global(tip)).is_empty():
					strand(tip,tip-aim*.25,Vector3.ZERO,.016,KERATIN,.3)
	for shot in hx.combat.missiles:
		strand(body.to_local(shot.pos),body.to_local(shot.pos-shot.dir*.25),Vector3.ZERO,.016,KERATIN,.3)
	if visible:
		surface.surface_end()
	if tendril and tendril.visible:
		visible = true

func strand(a: Vector3,b: Vector3,bend: Vector3,width: float,color: Color,taper: float) -> void:
	if a.distance_squared_to(b)<.00001:
		return
	if not visible:
		surface.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		visible = true
	var axis := a.direction_to(b)
	var right := axis.cross(Vector3.UP if absf(axis.y)<.96 else Vector3.RIGHT).normalized()
	var front := right.cross(axis)
	var previous := PackedVector3Array()
	var normals := PackedVector3Array()
	var rings := 12 if sides>6 else 6
	for k in rings+1:
		var u := float(k)/rings
		var center := a.lerp(b,u)+bend*sin(PI*u)
		if (b-a).length_squared()>2:
			center += (right*cos(11*u)+front*sin(11*u))*.028*sin(PI*u)
		var radius := width*lerpf(1,taper,u)*pow(maxf(0,sin(PI*u)),.32)
		var row := PackedVector3Array()
		var nr := PackedVector3Array()
		for i in sides:
			var angle := i*TAU/sides+u*.72
			var normal := right*cos(angle)+front*sin(angle)
			row.append(center+normal*radius*(1+.085*cos(angle*4+u*9)+.046*sin(31*u)))
			nr.append(normal)
		if k>0:
			for i in sides:
				var n := (i+1)%sides
				surface.surface_set_color(color.darkened(.085*(i%3)))
				vertex(previous[i],normals[i])
				vertex(row[i],nr[i])
				vertex(row[n],nr[n])
				vertex(previous[i],normals[i])
				vertex(row[n],nr[n])
				vertex(previous[n],normals[n])
		previous = row
		normals = nr

func vertex(pos: Vector3,normal: Vector3) -> void:
	surface.surface_set_normal(normal)
	surface.surface_add_vertex(pos)
