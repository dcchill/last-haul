extends Node
const Pop := preload("res://scripts/ai/drifters/population.gd")
const Routes := preload("res://scripts/ai/drifters/routes.gd")
var failures := 0
var settings: Dictionary

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",label)
	else:
		print("CHECK ",label)

func make(count: int, native: bool, packed := false) -> Pop:
	var p := Pop.new(89,50,native)
	p.configure(settings)
	for i in count:
		var point := Vector3.ZERO if packed else Vector3(i*1.4,0,0)
		p.add(p.new_group(),point,0)
	p.finish()
	return p

func _ready() -> void:
	settings = JSON.parse_string(FileAccess.get_file_as_string("res://data/drifters.json")).tuning.ehis
	var test_native: bool = ClassDB.class_exists(&"DrifterGrid") and ClassDB.instantiate(&"DrifterGrid").has_method(&"flock")
	if "--require-native" in OS.get_cmdline_user_args():
		check(test_native,"updated native extension")
	var reference: Pop
	var expected := PackedInt32Array()
	for native in [false,true]:
		if native and not test_native:
			continue
		var p := make(2000,native,true)
		if native:
			p.pos[0] = Vector3.RIGHT*200
			p.pos[1] = Vector3.RIGHT*201
			p.pos[2] = Vector3.RIGHT*202
			p.combat[1] = 1
			p.lod[2] = 1
			var views := PackedVector3Array([Vector3.ZERO])
			var near: PackedInt32Array = p.native_grid.classify(p.pos,p.group,p.lod,p.combat,views,1,0,72)
			check(near[0]==1 and near[1]==1 and near[2]==2,"cull only deferred remote records")
			views.append(Vector3.RIGHT*201)
			near = p.native_grid.classify(p.pos,p.group,p.lod,p.combat,views,1,0,72)
			check(near[0]==0 and near[1]==0,"second observer activates nearest slot")
			p.pos.fill(Vector3.ZERO)
			var mesh := NavigationMesh.new()
			mesh.vertices = PackedVector3Array([Vector3.ZERO,Vector3.RIGHT*7,Vector3.BACK*7])
			mesh.add_polygon(PackedInt32Array([0,1,2]))
			var at := Vector3(-4,3,-8)
			p.native_grid.add_surface(mesh,Transform3D(Basis(),at))
			check(p.native_grid.walkable(at+Vector3(1,.1,1),.35),"translated navigation tile")
			check(not p.native_grid.walkable(at+Vector3(1,2,1),.35) and not p.native_grid.walkable(at+Vector3(5,0,5),.35),"reject wrong floor and outside polygon")
			p.native_grid.reset_surface()
			check(not p.native_grid.walkable(at,.35),"stale navigation surface removed")
		var s := p.swarm
		for i in p.id.size():
			s.due.append(i)
		s.update(p,Callable())
		check(s.peak_scan<=settings.cell_samples and s.scans<=2000*settings.cell_samples,"2000 coincident slots bounded "+str(native))
		var pairs := p._contact_pairs(0,2000)
		check(pairs.size()<=4000*settings.cell_samples,"contacts bounded")
		if reference:
			check(reference.swarm.social==s.social and expected==pairs,"native and script dense sampling agree")
		reference = p
		expected = pairs
		p.contacts(Callable())
		check(p.merges<=8 and p.conserved(),"bounded unions preserve all slots")
		p = make(2,native)
		p.contacts(Callable())
		p.pos[1] = Vector3(30,0,0)
		p.reindex()
		p.now = 5
		check(not p._fragment(p.groups[1]),"transient separation holds membership")
		p.now = 10
		check(p._fragment(p.groups[1]) and p.groups.size()==2 and p.conserved(),"sustained gap splits without loss")
		p = make(7,native)
		s = p.swarm
		var goal := Vector3(10,0,4)
		var g := p.signal_at(p.groups[1],goal,1,86,0)
		check(g.goal!=goal and s.cue[0]==goal and s.source[1]==0,"only the witness knows the exact target")
		check(not s.relay(p,1,0),"reaction delay")
		p.now = .5
		s.due = PackedInt32Array([0,1])
		s.update(p,func(_a,_b): return false)
		check(s.until[1]==0,"closed wall blocks relay")
		p.pos[1].y = 2
		check(not s.relay(p,1,0),"stacked floors")
		p.pos[1].y = 0
		for i in range(1,5):
			check(s.relay(p,i,i-1) and not s.aware(i,p.now) and s.source[i]==0 and s.cue[i]!=goal and s.strength[i]<s.strength[i-1],"delayed approximate hop "+str(i))
			p.now += .65
		check(not s.relay(p,5,4) and not s.relay(p,0,1),"hop and feedback limits")
		p.now = 17
		check(not s.aware(4,p.now) and not s.relay(p,5,4),"original deadline survives relays")
		var uid := p.id[2]
		check(p.kill(2,1) and not p.kill(2,1) and p.slots[uid]==2 and p.conserved(),"tombstone identity")
		s.traversed(p,0,Vector3(-3,0,0))
		check(s.fields.size()==1,"valid traversal leaves a trace")
		s.invalidate(5)
		check(s.fields.is_empty(),"navigation revision clears traces")
		var routes := Routes.new()
		var job := Routes.Request.new()
		job.gid = g.id
		job.version = g.generation
		job.submitted = p.now
		job.task = 8
		job.revision = 1
		routes.iteration = 2
		check(not routes._valid(job,p),"stale worker result")
		job.revision = 2
		p.now += 5
		check(not routes._valid(job,p),"old query expires")
		g.corridor_key = "test"
		g.route = PackedVector3Array([Vector3.ZERO,goal])
		routes.remember("test",g.route,p)
		g.redirect(Vector3(-100,0,0))
		check(g.route.is_empty() and routes.cache.test.path.size()==2,"redirect cannot clear a cached corridor")
		routes.invalidate(g)
		check(routes.cache.is_empty(),"obstruction retires corridor")
	print("SWARM failures ",failures)
	get_tree().quit(1 if failures else 0)
