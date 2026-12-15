extends SceneTree
const Pop := preload("res://scripts/ai/drifters/population.gd")
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		printerr("FAIL ",message)
		failures += 1

func _initialize() -> void:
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
				p = Pop.new(89,50)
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
