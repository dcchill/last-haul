extends "res://scripts/world/terrain/cove_yard.gd"
## The survey has a wadeable channel between the log landing and east sheds.
## Deck, approaches, bearings and wheels' running boards share one profile.
func build_site() -> void:
	town = true
	var points := [Vector2(-16,land(-16,0)+0.035),Vector2(-10,0),Vector2(10,0),Vector2(20,land(20,0)+0.045)]
	for i in 3:
		var a: Vector2 = points[i]
		var b: Vector2 = points[i+1]
		var rot := Basis(Vector3.BACK,(b-a).angle())
		var len := a.distance_to(b)
		var p := Vector3(a.x,a.y,0)+rot.x*len*0.5
		var n := ceili(len/0.28)
		for j in n:
			var at := p+rot.x*(len*((j+0.5)/n-0.5))
			emit("aged" if j%7 else "oak",cube,at-rot.y*0.096,Vector3(len/n-0.008,0.18,5.31),rot)
		solid("wood",p-rot.y*0.12,Vector3(len,0.25,5.31),rot)
		for s in [-1,1]:
			emit("rust",cube,p+Vector3.BACK*2.03*s-rot.y*0.39,Vector3(len,0.46,0.26),rot)
			# Girder flange, tyre strips and through-bolted curb.
			emit("iron",cube,p+Vector3.BACK*2.03*s-rot.y*0.591,Vector3(len,0.058,0.432),rot)
			emit("tar",cube,p+Vector3.BACK*2.42*s+rot.y*0.09,Vector3(len,0.19,0.26),rot)
			emit("board",cube,p+Vector3.BACK*1.08*s+rot.y*0.012,Vector3(len,0.03,0.68),rot)
			for h in [0.53,1.04]:
				emit("aged",cube,p+Vector3.BACK*2.42*s+rot.y*h,Vector3(len,0.14,0.12),rot)
			solid("wood",p+Vector3.BACK*2.42*s+rot.y*0.52,Vector3(len,1.07,0.21),rot)
		var bays := ceili(len/2.8)
		for j in range(bays+int(i==2)):
			var at := p+rot.x*(len*(float(j)/bays-0.5))
			for s in [-1,1]:
				var center: Vector3 = at+Vector3.BACK*2.52*s
				emit("tar",cube,center+Vector3.UP*0.46,Vector3(0.19,1.54,0.16),Basis.IDENTITY)
				emit("gold",cube,center+Vector3.UP*1.14,Vector3(0.2,0.11,0.17),Basis.IDENTITY)
				emit("zinc",cube,center+Vector3.UP*1.229,Vector3(0.217,0.034,0.191),rot)
				box("iron",center.x,center.y+0.126,center.z,0.202,0.207,0.181)
				beam("iron",center+Vector3.UP*0.31,center+Vector3(0,-0.518,-s*0.503),0.096,0.117)
				for h in [0.53,1.04]:
					tube("zinc",center+Vector3(0,h,-0.18),center+Vector3(0,h,0.18),0.032,-1,6)
	for x in [-10,10]:
		box("stone",x,-1.06,0,1.06,1.27,5.85,true)
	for x in [-4.35,4.35]:
		for z in [-2,2]:
			tube("tar",Vector3(x,-2,z),Vector3(x,-0.38,z),0.31)
			solid("wood",Vector3(x,-1,z),Vector3(0.56,1.4,0.56))
		box("aged",x,-0.65,0,0.48,0.32,5.42)
	terrain.reserve_plot(Rect2(626,408,40,8))
	for s in [-1,1]:
		for i in 20:
			var x: float = position.x+s*rng.randf_range(7.6,11.4)
			var z := position.z+rng.randf_range(-26,25)
			if absf(z-position.z)>4:
				terrain.add_regrowth(Vector2(x,z),5 if i%3 else 1,rng.randf_range(0.51,1.8),i*2.4)

func gate() -> void:
	# The through roads continue behind the washout closure.
	for s in [-1,1]:
		box("aged",s*3.23,0.36,0,0.24,2.26,0.26,true)
		for y in [0.62,1.19]:
			box("oxide",s*1.66,y,0,3.27,0.19,0.138,true)
			box("iron",s*3.211,y,0.084,0.224,0.218,0.064)
			tube("zinc",Vector3(s*3.211,y,0.112),Vector3(s*3.211,y,0.138),0.033,-1,6)
			for i in 5:
				box("enamel",s*(0.27+i*0.67),y,0.08,0.32,0.18,0.024)
	plaque("ROAD CLOSED",0,1.21,0.11,2.55,0.56,"oxide")

func landing() -> void:
	# Open-sided drying shed east of the stream.
	for s in [-1,1]:
		for i in 5:
			var x := -14+i*7
			box("aged",x,2,6*s,0.23,4.4,0.24,true)
			for t in [-1,1]:
				if absf(x+t)<14.1:
					beam("oak",Vector3(x,3.01,6*s),Vector3(x+t*1.3,4.02,6*s),0.14,0.16)
			beam("tar",Vector3(x,4,6*s),Vector3(x,5.72,0),0.22,0.19)
		box("aged",0,3.982,6*s,28.23,0.221,0.2)
		box("tin",0,4.86,3.17*s,30,0.14,6.86,false,Basis(Vector3.RIGHT,s*0.274))
		for stack in 4:
			var x := -10.5+stack*7
			var height := rng.randf_range(1.16,2.68)
			for k in 9:
				for j in 8:
					box("oak" if (k+j)%3 else "board",x+0.026*sin(k+j*9),height*(k+0.5)/9-0.1,3.81*s+0.289*(j-3.5),6.14,height/9-0.021,0.282)
				for t in [-1,1]:
					box("tar",x+2.1*t,height*k/9-0.1,3.81*s,0.126,0.022,2.31)
			solid("wood",Vector3(x,height/2-0.1,3.81*s),Vector3(6.18,height,2.33))
	prop("pallet_stack",-10.3,-0.1,-8.67)
	prop("pickup_truck",9.81,-0.1,9.3,PI*0.4)
