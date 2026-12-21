extends Control
## Only created in debug builds. F3+F8 toggles this panel alongside scav debug.
const Pop := preload("res://scripts/ai/drifters/population.gd")
const SIZE := Vector2(430,442)
const CENTER := Vector2(215,310)
var director: Node
var enabled := false
var was_debugging := false
var timer := 0.0
var origin := Vector3.ZERO
var scale_map := 1.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()

func _unhandled_key_input(event: InputEvent) -> void:
	if not director.raid.debug_ai or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_F8:
			enabled = not enabled
		KEY_F9:
			director.frozen = not director.frozen
		KEY_F10:
			director.step = true
		KEY_F11:
			director.forced = (director.forced+2)%5-1
		KEY_F12:
			var player: Player = director.raid.player
			Stimuli.emit(player.global_position-player.camera.global_basis.z*16,65,"gunshot",player)
		_:
			return
	get_viewport().set_input_as_handled()

func _process(dt: float) -> void:
	visible = enabled and director.raid.debug_ai
	if was_debugging and not director.raid.debug_ai:
		director.frozen = false
		director.forced = -1
	was_debugging = director.raid.debug_ai
	if not visible:
		return
	timer -= dt
	if timer<=0:
		position = Vector2(get_viewport_rect().size.x-SIZE.x-14,64)
		timer = .2
		queue_redraw()

func screen(point: Vector3) -> Vector2:
	var d := point-origin
	return CENTER+Vector2(d.x,d.z).limit_length(121.0/scale_map)*scale_map

func _draw() -> void:
	var p: Pop = director.pop
	var metrics: Dictionary = director.metrics()
	origin = director.raid.player.global_position
	draw_rect(Rect2(Vector2.ZERO,SIZE),Color(0,.03,.04,.87))
	var lines := [
		"DRIFTERS   %d alive / %d dead   %d groups   %s"%[p.id.size()-p.dead,p.dead,p.groups.size(),"OK" if metrics.conserved else "LOSS"],
		"LOD %s  forced %d    pool %d / %d"%[metrics.lod,director.forced,metrics.bodies,metrics.pool],
		"%d / %d us   queue %d   paths %d   cells %d"%[metrics.recent_us,metrics.budget,metrics.backlog,metrics.pending,metrics.grid],
		"F9 freeze %s   F10 step   F11 tier   F12 sound"%str(director.frozen)]
	var closest: Pop.Horde
	for g: Pop.Horde in p.groups.values():
		if not closest or g.center.distance_squared_to(origin)<closest.center.distance_squared_to(origin):
			closest = g
		draw_circle(screen(g.center),clampf(g.extent,2,18),Color(.6,.8,.45,.6),false,1)
		for sub in g.clusters.values():
			draw_circle(screen(p.pos[sub[0]]),2,Color.ORANGE)
	if closest:
		var g: Pop.Horde = closest
		lines.append("#%d  n%d  %s  target %s  %.2f"%[g.id,g.members.size(),Pop.Mode.keys()[g.mode],g.target,g.confidence])
		lines.append("goal %s  recall %s"%[g.goal.round(),g.last_seen.round()])
		var prev := screen(g.center)
		for i in range(g.cursor,g.route.size()):
			var next := screen(g.route[i])
			draw_line(prev,next,Color.SKY_BLUE,1.5)
			prev = next
		if g.goal.is_finite():
			draw_line(prev,screen(g.goal),Color.SKY_BLUE)
		if g.last_seen.is_finite():
			draw_circle(screen(g.last_seen),4,Color.RED)
	for e in director.encounters.recent:
		if p.now-e.at<4:
			draw_circle(screen(e.point),minf(e.radius,90),Color(.9,.6,.3,.35),false)
	if not director.encounters.recent.is_empty():
		var last: Dictionary = director.encounters.recent.back()
		lines.append("%s  %.0fm  source %s"%[last.kind,last.radius,last.source])
	if p.swarm:
		lines.append("scans %d   peak %d   skipped %d   cache %d"%[metrics.neighbor_scans,metrics.peak_per_slot,metrics.social_skipped,metrics.paths_cached])
		lines.append("signals %d   relays %d   blocked %d   nav %d"%[metrics.event_depth,metrics.relay_count,metrics.blocked,director.routes.iteration])
		lines.append("poses reused %d   sweeps %d   paths %d"%[metrics.pose_hits,metrics.sweeps,metrics.paths])
		var colors := [Color.GRAY,Color.SKY_BLUE,Color.YELLOW,Color.ORANGE_RED]
		var nearest := -1
		var distance := INF
		for i in p.id.size():
			if not p.group[i]:
				continue
			var d := p.pos[i].distance_squared_to(origin)
			if d>140*140:
				continue
			if d<distance:
				nearest = i
				distance = d
			var point := screen(p.pos[i])
			draw_circle(point,2,colors[p.lod[i]])
			draw_line(point,screen(p.pos[i]+p.vel[i]*3),Color.WHITE)
		if nearest>=0:
			var i := nearest
			lines.append("#%d group %d   density %d   cue %.2f   %.1fs"%[i,p.group[i],p.swarm.density[i],p.swarm.confidence(i,p.now),maxf(0,p.swarm.until[i]-p.now)])
			if p.swarm.aware(i,p.now):
				draw_line(screen(p.pos[i]),screen(p.swarm.cue[i]),Color.MAGENTA)
		for lane: Dictionary in director.routes.flow.values():
			for cell: Vector3i in lane:
				var start := Vector3(cell)*Vector3(2.5,1.5,2.5)
				draw_line(screen(start),screen(start+(lane[cell]-start).normalized()*5),Color.GREEN)
	draw_circle(CENTER,3,Color.WHITE)
	for i in lines.size():
		draw_string(ThemeDB.fallback_font,Vector2(10,17+16*i),lines[i],HORIZONTAL_ALIGNMENT_LEFT,385,13,Color.WHITE)
