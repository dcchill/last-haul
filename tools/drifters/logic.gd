extends SceneTree
const Pop := preload("res://scripts/ai/drifters/population.gd")
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		printerr("FAIL ",message)
		failures += 1

func grid_checks() -> void:
	var accelerated := Pop.new(89,50)
	var fallback := Pop.new(89,50,false)
	print("Native DrifterGrid: ",accelerated.native_grid!=null)
	if "--require-native" in OS.get_cmdline_user_args():
		check(accelerated.native_grid!=null,"native grid registered")
	for p: Pop in [accelerated,fallback]:
		for point in [Vector3(-2.51,0,0),Vector3(-2.5,0,0),Vector3.ZERO,Vector3.ZERO,Vector3(0,2,0)]:
			p.add(p.new_group(),point,0)
		p.finish()
		check(p.grid_size==3,"negative cell boundary")
		check(p._contact_pairs(0,5)==PackedInt32Array([0,1,2,3]),"overlap and separate floors")
		p.pos[0] = Vector3(-.1,0,-.1)
		p.pos[1] = Vector3(.3,0,.1)
		p.kill(2,5)
		p.sync_grid()
		check(p.grid_size==2 and p._contact_pairs(0,5)==PackedInt32Array([0,1,0,3,1,3]),"crossing and tombstone")
		p.sealed = false
		p.add(p.new_group(),Vector3(9,0,0),0)
		p.finish()
		check(p.grid_size==3,"incremental growth")
	for i in [0,1,3,4,5]:
		var goal := Vector3(-10,0,3)
		accelerated.steer(i,goal,.15,1.12,3.65)
		fallback.steer(i,goal,.15,1.12,3.65)
		check(accelerated.vel[i].is_equal_approx(fallback.vel[i]),"steering agreement "+str(i))
	for p: Pop in [accelerated,fallback]:
		for frame in range(1,37):
			p.spatial_tick(frame,func(a,b):return a.x<=0 and b.x<=0)
		check(p.groups.size()==4 and p.group[0]==p.group[3] and p.conserved(),"sliced connectivity respects obstacles")
		for frame in range(37,73):
			p.spatial_tick(frame,Callable())
		check(p.groups.size()==3 and p.conserved(),"sliced connectivity retries")

func _initialize() -> void:
	grid_checks()
	var p := Pop.new(89,50)
	for i in 18:
		p.add(p.new_group(),Vector3(i*1.4,0,0),0)
	p.finish()
	check(p.conserved() and p.groups.size()==18,"singletons")
	p.contacts(func(a,b): return maxf(a.x,b.x)<12 or minf(a.x,b.x)>=12)
	check(p.groups.size()==2,"wall between chains")
	p.contacts(Callable())
	check(p.groups.size()==1 and p.conserved(),"transitive union")
	p.reindex()
	var g: Pop.Horde = p.groups[1]
	p.now = 5
	p.signal_at(g,Vector3(-4,0,0),1,17)
	p.signal_at(g,Vector3(24,0,0),1,18)
	check(p.groups.size()==2 and p.conserved(),"split by cluster")
	p.now = 30
	p.decay(g)
	check(g.target==0 and g.mode==Pop.Mode.MIGRATE,"forget")
	check(p.kill(0,5) and not p.kill(0,5) and p.dead==1 and p.conserved(),"idempotent casualty")
	check(p.add(g,Vector3.ZERO,0)==-1,"sealed")
	for count in [100,250,500,1000]:
		for active in {100:[10,50,100],250:[25,100,250],500:[50,150,300,500],1000:[50,150,300,500,1000]}[count]:
			for repeat in 2:
				p = Pop.new(89,50,"--fallback" not in OS.get_cmdline_user_args())
				for i in count:
					if i%25==0:
						g = p.new_group()
					p.add(g,Vector3(i%32,0,floori(i/32.0))*1.45,0)
				p.finish()
				var frames := PackedFloat64Array()
				var total := 0.0
				for tick in 360:
					var start := Time.get_ticks_usec()
					p.now += 1.0/60
					if tick%15 == 0:
						p.reindex()
						p.contacts(Callable())
					for i in count:
						var period := 3 if i<active else 60
						if (i+tick)%period==0:
							var goal := Vector3(34,0,31) if tick < 160 else Vector3(3,0,1)
							p.steer(i,goal,period/60.0,1.12,3.65)
							p.pos[i] += p.vel[i]*period/60.0
					if tick>=60:
						var ms := .001*(Time.get_ticks_usec()-start)
						total += ms
						frames.append(ms)
				frames.sort()
				check(p.conserved() and p.id.size()==count and p.dead==0,"conserved after reset/stress")
				print("LOGIC ",JSON.stringify([count,active,repeat,total/300,frames[149],frames[284],frames[296],frames[-1],p.groups.size(),p.dead]))
	print("logic failures ",failures)
	quit(1 if failures else 0)
