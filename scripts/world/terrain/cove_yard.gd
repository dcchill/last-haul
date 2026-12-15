extends "res://scripts/world/terrain/cove_building.gd"
## Datum is finished floor. Keep approach clear at x=0 on each apron.
func place(ground: DemTerrain, label: String, p: Vector2, half: Vector2, turns: int, shared: Dictionary) -> void:
	terrain = ground
	materials = shared
	title = label
	name = title
	cube.size = Vector3.ONE
	rng.seed = title.hash()
	position = Vector3(p.x,terrain.height_at(p.x,p.y)+0.10,p.y)
	rotation.y = turns*PI/2
	w = half.x
	d = half.y

## Tube axis follows the endpoints. A few cylinder profiles feed the per-finish
## SurfaceTools, including tapered ducting, ferrules, bolts and dressed log ends.
var cylinders := {}

func tube(key: String,a: Vector3,b: Vector3,r: float,tip := -1.0,sides := 12) -> void:
	var ratio := tip/r if tip >= 0 else 1.0
	var profile := Vector2(sides,ratio)
	if not cylinders.has(profile):
		var cylinder := CylinderMesh.new()
		cylinder.radial_segments = sides
		cylinder.rings = 0
		cylinder.top_radius = ratio
		cylinder.bottom_radius = 1
		cylinder.height = 1
		cylinders[profile] = cylinder
	emit(key,cylinders[profile],(a+b)*0.5,Vector3(r,a.distance_to(b),r),Basis(Quaternion(Vector3.UP,(b-a).normalized())))

func conduit(key: String,pts: Array,r: float) -> void:
	for i in range(1,pts.size()):
		tube(key,pts[i-1],pts[i],r,-1,8)

func ring(key: String,center: Vector3,r: float,wire: float) -> void:
	var pts := []
	for i in 21:
		var a := TAU*i/20
		pts.append(center+Vector3(cos(a),sin(a),0)*r)
	conduit(key,pts,wire)

func slab(key := "stone") -> void:
	box("basalt",0,-0.32,0,w*2,0.46,d*2,true)
	box(key,0,-0.045,0,w*2,0.09,d*2,true)

func plaque(text: String,x: float,y: float,z: float,width: float,height: float,key := "green") -> void:
	box("zinc",x,y,z,width,height,0.043)
	box(key,x,y,z+0.026,width-0.043,height-0.043,0.013)
	lettering(text,y,z+0.038,width-0.16,x)
	for s in [-1,1]:
		var a := Vector3(x+s*(width*0.5-0.052),y,z+0.032)
		tube("iron",a,a+Vector3.BACK*0.009,0.013,-1,6)

func strip_light(x: float,y: float,z: float,shade: Color,power := 1.65) -> void:
	box("iron",x,y,z,1.4,0.105,0.19)
	box("bulb",x,y-0.073,z,1.24,0.052,0.154)
	for s in [-1,1]:
		box("zinc",x+s*0.63,y-0.07,z,0.031,0.081,0.2)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(x,y-0.26,z)
	lamp.light_color = shade
	lamp.omni_range = 6.3
	lamp.omni_attenuation = 1.56
	lamp.light_energy = power
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 26
	lamp.distance_fade_length = 14
	add_child(lamp)

func bench(x: float,z: float) -> void:
	solid("wood",Vector3(x,0.45,z),Vector3(2.42,0.9,0.81))
	for s in [-1,1]:
		for t in [-1,1]:
			box("iron",x+s*1.08,0.42,z+t*0.32,0.063,0.84,0.063)
		box("slate",x+s*0.78,0.67,z,0.58,0.34,0.68)
		for k in 2:
			box("green",x+s*0.78,0.58+k*0.165,z+0.354,0.56,0.148,0.034)
			box("zinc",x+s*0.78,0.603+k*0.165,z+0.396,0.18,0.034,0.056)
	box("aged",x,0.86,z,2.45,0.08,0.83)
	box("zinc",x,0.848,z+0.42,2.45,0.054,0.018)
	box("tar",x,0.945,z-0.381,2.45,0.09,0.051)

func task_lamp(x: float,z: float) -> void:
	var base := Vector3(x,0.904,z)
	tube("green",base,base+Vector3.UP*0.054,0.142,0.126,20)
	var pivot := base+Vector3(0,0.48,-0.118)
	var neck := base+Vector3(0.28,0.69,0.027)
	for s in [-1,1]:
		var offset := Vector3(0.021*s,0,0)
		conduit("zinc",[base+offset,pivot+offset,neck+offset],0.011)
	tube("iron",pivot-Vector3.RIGHT*0.05,pivot+Vector3.RIGHT*0.05,0.031)
	tube("green",neck-Vector3.UP*0.126,neck,0.164,0.045,24)
	tube("bulb",neck-Vector3.UP*0.14,neck-Vector3.UP*0.126,0.124,-1,24)
	var lamp := OmniLight3D.new()
	lamp.position = neck-Vector3.UP*0.22
	lamp.light_color = Color("ffcb87")
	lamp.light_energy = 0.58
	lamp.omni_range = 2.25
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 17
	lamp.distance_fade_length = 8
	add_child(lamp)
	conduit("rubber",[base,base+Vector3(-0.07,0.014,0.12),base+Vector3(-0.25,0.018,0.22),base+Vector3(-0.33,0,0.68),base+Vector3(-0.38,-0.77,0.82)],0.008)

func padlock_wheel(x: float,y: float,z: float) -> void:
	var p := Vector3(x,y,z)
	tube("zinc",p,p+Vector3.BACK*0.16,0.048)
	ring("oxide",p+Vector3.BACK*0.14,0.25,0.023)
	for i in 3:
		var a := TAU*i/3
		tube("oxide",p+Vector3.BACK*0.14,p+Vector3(cos(a)*0.25,sin(a)*0.25,0.14),0.016)

func bollard(x: float,z: float) -> void:
	var p := Vector3(x,land(x,z),z)
	tube("iron",p-Vector3.UP*0.12,p+Vector3.UP*0.09,0.155)
	tube("gold",p,p+Vector3.UP*1.11,0.09)
	for offset in [0.11,0.78,0.97]:
		tube("rust" if offset<0.5 else "rubber",p+Vector3.UP*offset,p+Vector3.UP*(offset+0.08),0.094)
	solid("metal",p+Vector3.UP*0.53,Vector3(0.18,1.1,0.18))

func slats(x: float,y: float,z: float,width: float,height: float) -> void:
	box("iron",x,y,z,width,height,0.06)
	var n := ceili(height/0.097)
	for i in n:
		box("zinc",x,y-height/2+(i+0.5)*height/n,z+0.055,width-0.064,0.026,0.099,false,Basis(Vector3.RIGHT,0.58))

func end_wall(key: String,z: float,h: float,opening: float,head: float,depth := 0.2) -> void:
	for s in [-1,1]:
		box(key,s*(w+opening)*0.5,h/2,z,w-opening,h,depth,true)
		box("iron",s*opening,head*0.5,z,0.108,head,depth+0.09)
	box(key,0,(head+h)*0.5,z,opening*2,h-head,depth,true)
	box("iron",0,head,z,opening*2+0.24,0.126,depth+0.09)

func build_site() -> void:
	pass
