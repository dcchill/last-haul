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
	if sides == 12 or sides>12 and r>0.25:
		sides = maxi(sides,clampi(ceili(14.0+sqrt(r)*24),16,56))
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
	# Roll a continuous tube through the bend. A pair of capped cylinders
	# leaves a wedge of daylight on the outside of a right-angle elbow.
	var path: Array[Vector3] = [pts[0]]
	for i in range(1,pts.size()-1):
		var p: Vector3 = pts[i]
		var a: Vector3 = pts[i-1]-p
		var b: Vector3 = pts[i+1]-p
		var span := minf(minf(a.length(),b.length())*0.42,maxf(0.049,r*2.86))
		if span<0.001:
			continue
		var start := p+a.normalized()*span
		var end := p+b.normalized()*span
		var steps := 5 if a.normalized().dot(b.normalized())>-0.84 else 2
		for j in steps+1:
			path.append(start.bezier_interpolate(start.lerp(p,0.55),end.lerp(p,0.55),end,float(j)/steps))
	path.append(pts.back())
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 10 if r<0.025 else 16
	var axis := (path[1]-path[0]).normalized()
	var right := axis.cross(Vector3.FORWARD if absf(axis.z)<0.9 else Vector3.RIGHT).normalized()
	var length := 0.0
	for j in path.size():
		var tangent := (path[mini(j+1,path.size()-1)]-path[maxi(0,j-1)]).normalized()
		right = Basis(Quaternion(axis,tangent))*right
		axis = tangent
		if j>0:
			length += path[j].distance_to(path[j-1])
		for i in sides+1:
			var angle := TAU*i/sides
			var normal := right*cos(angle)+right.cross(axis)*sin(angle)
			mesh.set_normal(normal)
			mesh.set_uv(Vector2(r*angle,length))
			mesh.add_vertex(path[j]+normal*r)
			if i<sides and j<path.size()-1:
				for corner in [0,1,sides+1,sides+1,1,sides+2]:
					mesh.add_index(j*(sides+1)+i+corner)
	mesh.generate_tangents()
	emit(key,mesh.commit(),Vector3.ZERO,Vector3.ONE,Basis.IDENTITY)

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
	fitting("sitework","fluorescent",Vector3(x,y,z))
	for s in [-1,1]:
		tube("bulb",Vector3(x-0.613,y-0.058,z+s*0.057),Vector3(x+0.613,y-0.058,z+s*0.057),0.028)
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
	fitting("valley_props","shopbench",Vector3(x,0,z))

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
	tube("iron",p+Vector3.UP*1.102,p+Vector3.UP*1.132,0.093,0.074)
	for i in 4:
		var bolt := p+Vector3(0.129*cos(i*PI/2),0.086,0.129*sin(i*PI/2))
		tube("zinc",bolt,bolt+Vector3.UP*0.032,0.017,-1,6)
	for offset in [0.11,0.78,0.97]:
		tube("rust" if offset<0.5 else "rubber",p+Vector3.UP*offset,p+Vector3.UP*(offset+0.08),0.094)
	solid("metal",p+Vector3.UP*0.53,Vector3(0.18,1.1,0.18))

func slats(x: float,y: float,z: float,width: float,height: float) -> void:
	box("iron",x,y,z,width,height,0.06)
	for s in [-1,1]:
		box("slate",x+s*(width-0.031)/2,y,z+0.043,0.034,height+0.028,0.084)
		box("slate",x,y+s*height/2,z+0.048,width,0.032,0.097)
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
