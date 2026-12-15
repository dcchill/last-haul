extends "res://scripts/world/terrain/cove_yard.gd"

func build_site() -> void:
	# A local exchange rebuilt under a mono-pitch standing seam roof.
	slab()
	for s in [-1,1]:
		box("umber",s*(w-0.12),1.64,0,0.24,3.28,2*d,true)
		for i in 6:
			box("slate",s*w,3.25+i*0.06,-0.66*i,0.16,0.068,7.98-i*1.32)
		box("stone",s*w,0.19,0,0.39,0.38,d*2)
	box("umber",0,1.78,-3.86,2*w,3.56,0.28,true)
	end_wall("umber",3.87,3.27,0.92,2.4,0.26)
	box("slate",0,3.39,0,10.16,0.18,9.46,true,Basis(Vector3.RIGHT,0.049))
	for i in 17:
		box("zinc",i*0.61-4.88,3.49,0,0.036,0.065,9.46,false,Basis(Vector3.RIGHT,0.049))
	box("iron",0,3.13,4.69,10.24,0.19,0.2)
	for s in [-1,1]:
		slats(s*2.9,2.04,4,1.85,1.15)
		tube("zinc",Vector3(s*4.21,0,4.17),Vector3(s*4.21,3.07,4.17),0.084)
		bollard(s*1.92,5.23)
	plaque("MOUNTAIN   /   RELAY",0,2.81,4.14,2.92,0.42,"slate")
	box("green",-1.85,1.19,4.15,1.75,2.38,0.098,true)
	box("zinc",-2.45,1.11,4.24,0.038,0.29,0.093)
	box("zinc",-1.85,0.13,4.21,1.64,0.19,0.033)
	strip_light(0,3.02,4.46,Color("ffe5ba"))
	_mast(Vector3(-8,-0.1,-4))
	# Feeders supported all the way from tower to the building.
	for i in 4:
		var z := -2.7+i*0.158
		conduit("rubber",[Vector3(-7.14,12,z),Vector3(-7.14,3.29,z),Vector3(-6.86,3,z),Vector3(-4.41,3,z)],0.051)
	box("zinc",-5.84,2.88,-2.45,2.8,0.12,0.8)
	prop("generator",6.6,-0.1,-1.7,PI/2)
	prop("+cable_spool_unwound",6.46,-0.1,2.8)
	strip_light(0,3.16,0,Color("ffdaaa"),3.1)
	strip_light(-1.71,3.23,-1.7,Color("d0e6f2"),2.4)
	box("iron",-1.96,2.72,-3,3.98,0.117,0.49)
	for i in 8:
		var x := -3.52+i*0.43
		conduit("oxide" if i%2 else "rubber",[Vector3(x,2.16,-3.08),Vector3(x,2.52,-3.08),Vector3(x-0.1,2.72,-3.08)],0.036)
	for s in [-1,1]:
		box("basalt",s*4.19,0.21,0,0.14,0.42,7.52)
		box("zinc",s*4.19,2.42,0,0.12,0.129,7.52)
		for j in 3:
			tube("iron",Vector3(s*4.19,0.35,1.1+j*0.12),Vector3(s*4.19,2.42,1.1+j*0.12),0.032)
	near = true
	for i in 4:
		var x := -3.21+i*0.84
		solid("metal",Vector3(x,1.085,-3.12),Vector3(0.8,2.17,0.95))
		fitting("sitework","exchange",Vector3(x,0,-3.12))
		# Last two jacks carry cross-connects to the next bay. Dress the
		# returns below the row, with enough slack to pull the faceplate.
		for j in (i%3):
			var a := Vector3(x+0.016+j*0.056,1.87,-2.575)
			var b := Vector3(x+0.84-0.208+0.056*j,0.27,-2.575)
			var drop := Vector3(b.x-0.139,0.118+0.069*j,-2.388)
			for p in [a,b]:
				tube("zinc",p,p+Vector3.BACK*0.075,0.018)
			conduit("oxide" if i==1 else "rubber",[a,a+Vector3.BACK*0.15,
				Vector3(x+0.326+j*0.056,1.66,-2.341),drop,b+Vector3.BACK*0.109,b],0.011)
		if i==2:
			box("bulb",x+0.206,0.834,-2.581,0.018,0.016,0.015)
	bench(2.46,-3.1)
	_panel(2.46,1.81,-3.72,1.78,1.34)
	prop("+portable_radio",1.68,0.9,-3.09,0.1,false)
	prop("+coiled_extension_cord",2.88,0.9,-3.13,0,false)
	prop("+folded_camp_chair",3.96,0,0.7,PI/2)
	prop("+old_fuse_cartridge",2.11,0.9,-2.9,0.46,false)
	prop("+steel_locker",-3.78,0,2.3,PI/2)
	prop("+lockout_station",-4.16,1.1,0.2,PI/2,false)
	prop("+cable_spool_unwound",-3.27,0,-1.14,0.13)
	task_lamp(2.25,-3.26)
	prop("+tangled_wire_scraps",-2.76,0.01,-1.09,0,false)

func _mast(base: Vector3) -> void:
	# Four tapered legs, bolted splices and diagonals on each face.
	var corners := [Vector3(-1,0,-1),Vector3(1,0,-1),Vector3(1,0,1),Vector3(-1,0,1)]
	for i in 4:
		var foot: Vector3 = base+corners[i]*2
		var h := land(foot.x,foot.z)
		box("stone",foot.x,(h+0.36)*0.5-0.35,foot.z,1.14,1.06-h,1.14,true)
		box("rust",foot.x,0.38,foot.z,0.84,0.09,0.84)
		fitting("sitework","saddle",Vector3(foot.x,0.409,foot.z))
		for s in [-1,1]:
			beam("iron",Vector3(foot.x+0.333*s,0.412,foot.z),Vector3(foot.x,0.851,foot.z),0.042,0.086)
		for k in 11:
			var a := base+Vector3.UP*(0.5+3.6*k)
			var b := a+Vector3.UP*3.6
			var bottom := 2.0-k*0.135
			var top := bottom-0.135
			var leg: Vector3 = a+corners[i]*bottom
			var splice: Vector3 = b+corners[i]*top
			var end: Vector3 = b+corners[(i+1)%4]*top
			tube("oxide" if k%4<2 else "enamel",leg,splice,0.14,0.126)
			tube("iron",splice,end,0.064)
			tube("zinc",leg,end,0.052)
			tube("zinc",a+corners[(i+1)%4]*bottom,splice,0.052)
			tube("iron",leg,leg+Vector3.UP*0.14,0.192)
			if k==0:
				solid("metal",leg+Vector3.UP*1.8,Vector3(0.28,3.6,0.28))
				solid("metal",(leg+end)*0.5,Vector3(3.86,3.6,0.12),Basis(Vector3.UP,i*PI/2))
	for y in [14.8,29.2,40.0]:
		emit("iron",cube,base+Vector3.UP*y,Vector3(4.6,0.18,4.6),Basis.IDENTITY)
		for i in 4:
			var p: Vector3 = base+Vector3.UP*y+corners[i]*2.24
			tube("zinc",p,p+Vector3.UP,0.047)
			tube("zinc",p+Vector3.UP,base+Vector3.UP*(y+1)+corners[(i+1)%4]*2.24,0.034)
	for i in 3:
		var p := base+Vector3.UP*(11+i*9)
		var dir := Vector3(0.18,0.23,1).rotated(Vector3.UP,i*2.29).normalized()
		var face := p+dir*2.68
		tube("iron",p,face,0.18)
		fitting("sitework","arc",face,Basis(Quaternion(Vector3.BACK,dir)))
	for s in [-1,1]:
		emit("enamel",cube,base+Vector3(s,37,0),Vector3(0.39,3.66,0.3),Basis.IDENTITY)
	tube("zinc",base+Vector3.UP*40,base+Vector3.UP*45,0.108,0.04)
	tube("bulb",base+Vector3.UP*45,base+Vector3.UP*45.24,0.112)
