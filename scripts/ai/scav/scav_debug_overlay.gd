extends CanvasLayer
## The scav AI's live debugging view, shown with the AI debug toggle (F3). Debug builds and
## the editor only; it reads the native simulation's inspection API and changes nothing.
##
##   F4  next page: summary and profiling, inspected scav, utility scores, groups
##   F6  inspect the scav nearest the crosshair; again to follow the crosshair automatically
##   F7  show or hide the region graph
##
## In the world: every scav's primary threat estimate (a line to where it believes the threat
## is, coloured by confidence, with a ring of its uncertainty), abstract records as blue
## posts with a line to where they are travelling, and optionally the region graph.

const PAGES := ["summary", "inspect", "scores", "groups"]
const REFRESH_S := 0.2
const ALERT_COLORS := {"unaware": Color(0.5, 0.8, 0.5), "suspicious": Color(0.95, 0.85, 0.35), "investigating": Color(1.0, 0.65, 0.2), "detected": Color(1.0, 0.4, 0.2), "engaged": Color(1.0, 0.15, 0.15), "contact_lost": Color(0.8, 0.45, 0.9), "disengaged": Color(0.6, 0.6, 0.75)}

var director: ScavDirector
var page := 0
var inspected := -1
var locked := false
var show_graph := false

var _panel: Control
var _lines: Array[String] = []
var _mesh: ImmediateMesh
var _mesh_node: MeshInstance3D
var _t := 0.0
var _actions: PackedStringArray

func _ready() -> void:
	layer = 50
	_panel = Control.new()
	_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.draw.connect(_draw_panel)
	add_child(_panel)
	_mesh = ImmediateMesh.new()
	_mesh_node = MeshInstance3D.new()
	_mesh_node.mesh = _mesh
	_mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.no_depth_test = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mesh_node.material_override = mat
	director.add_child(_mesh_node)
	_actions = director.sim.names("actions")

func _exit_tree() -> void:
	if is_instance_valid(_mesh_node):
		_mesh_node.queue_free()

func _input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	match (event as InputEventKey).keycode:
		KEY_F4:
			page = (page + 1) % PAGES.size()
		KEY_F6:
			if locked:
				locked = false
			else:
				inspected = _at_crosshair()
				locked = inspected >= 0
				director.sim.set_inspected(inspected)
		KEY_F7:
			show_graph = not show_graph
		_:
			return
	_t = 0.0

func _process(dt: float) -> void:
	_mesh_node.visible = visible
	if not visible or director.sim == null:
		return
	_t -= dt
	if _t > 0.0:
		return
	_t = REFRESH_S
	if not locked:
		var near := _at_crosshair()
		if near != inspected:
			inspected = near
			director.sim.set_inspected(inspected)
	var records: Array = director.sim.list_records()
	_draw_world(records)
	_lines.clear()
	match PAGES[page]:
		"summary": _summary(records)
		"inspect": _inspect()
		"scores": _scores()
		"groups": _groups()
	_panel.queue_redraw()

# ------------------------------------------------------------------ pages

func _summary(records: Array) -> void:
	var m: Dictionary = director.sim.metrics()
	var reps: Dictionary = m.get("reps", {})
	var tiers: Dictionary = m.get("tiers", {})
	_lines.append("SCAV AI  %s   [F4 page  F6 inspect  F7 regions]" % director.sim.version())
	_lines.append("records %d  living %d   reps %s" % [records.size(), int(m.get("living", 0)), _compact(reps)])
	_lines.append("tiers %s" % _compact(tiers))
	_lines.append("native tick %.3f ms  (window median %.3f  max %.2f, n %d)  budget %.2f ms" % [float(m.get("tick_ms", 0)), float(m.get("window_median_ms", 0)), float(m.get("window_max_ms", 0)), int(m.get("window_n", 0)), float(m.get("budget_ms", 0))])
	_lines.append("  perceive %.3f  decide %.3f  groups %.3f  world %.3f  lod %.3f ms" % [float(m.get("perceive_ms", 0)), float(m.get("decide_ms", 0)), float(m.get("group_ms", 0)), float(m.get("world_ms", 0)), float(m.get("lod_ms", 0))])
	_lines.append("director frame %.3f ms (native %.3f)   rays %d (denied %d)" % [director.last_ms, director.last_tick_ms, int(m.get("rays", 0)), int(m.get("rays_denied", 0))])
	_lines.append("decisions %d  perceptions %d  deferred %d  starved %d  latency avg %.2f max %.2f s" % [int(m.get("decisions", 0)), int(m.get("perceptions", 0)), int(m.get("deferred", 0)), int(m.get("starved", 0)), float(m.get("latency_avg", 0)), float(m.get("latency_max", 0))])
	_lines.append("activations %d  deactivations %d  forced %d  deferred %d  failed binds %d" % [int(m.get("activations", 0)), int(m.get("deactivations", 0)), int(m.get("forced_activations", 0)), int(m.get("deferred_activations", 0)), int(m.get("failed_binds", 0))])
	_lines.append("encounters %d  abstract deaths %d  arrivals %d  stale reports %d" % [int(m.get("encounters", 0)), int(m.get("abstract_deaths", 0)), int(m.get("arrivals", 0)), int(m.get("stale_reports", 0))])
	_lines.append("world: %s" % _compact(director.stats))
	_lines.append("regions %d  links %d  graph built in %d ms  issues %d" % [director.graph.regions.size(), director.graph.links.size(), director.graph.build_ms, director.graph.issues.size()])

func _inspect() -> void:
	if inspected < 0:
		_lines.append("No scav inspected: look at one and press F6.")
		return
	var d: Dictionary = director.sim.inspect(inspected)
	if d.is_empty():
		return
	var act: Dictionary = d.action
	var body: Dictionary = d.body
	var sup: Dictionary = d.supplies
	var g: Dictionary = d.get("group", {})
	_lines.append("#%d %s  %s  %s/%s  gen %d%s" % [int(d.id), String(d.faction), String(d.label), String(d.rep), String(d.tier), int(d.gen), "  LOCKED" if locked else ""])
	_lines.append("action %s (%s) phase %d  %s  age %.1fs  committed %.1fs  score %.2f" % [String(act.name), String(act.family), int(act.phase), String(act.status), float(act.age), float(act.committed_for), float(act.score)])
	_lines.append("alert %s (%.0fs)   band %s   panic %.2f   region %s%s" % [String(d.alert), float(d.alert_age), String(d.band), float(d.panic), String(d.region), " indoor" if d.indoor else ""])
	if not g.is_empty():
		_lines.append("group %s  %s  objective %s (%s) -> %s  morale %.0f  members %d" % [String(g.key), "LEADER" if g.is_leader else "led by #%d" % int(g.leader), String(g.objective), String(g.objective_reason), String(g.objective_region), float(g.morale), int(g.members)])
	_lines.append("hp %.0f/%.0f  bleed %.2f  inj h%.2f t%.2f l%.2f  hunger %.2f thirst %.2f cold %.2f (%.0f°C)" % [float(body.hp), float(body.max_hp), float(body.bleed), float(body.head), float(body.torso), float(body.legs), float(body.hunger), float(body.thirst), float(body.cold), float(body.ambient_c)])
	_lines.append("mag %d/%d +%d  meds %d band %d food %d water %d  cells %d/%d  value %d  weapon %.2f alt %.2f" % [int(sup.mag), int(sup.mag_cap), int(sup.reserve), int(sup.meds), int(sup.bandages), int(sup.food), int(sup.water), int(sup.free_cells), int(sup.total_cells), int(sup.value), float(sup.weapon_score), float(sup.alt_weapon_score)])
	var psych: Dictionary = d.psych
	var ps: Array = []
	for k in psych:
		ps.append("%s %.0f" % [k, float(psych[k])])
	_lines.append("psych " + "  ".join(ps))
	var pers: Dictionary = d.personality
	var row: Array = []
	for k in pers:
		row.append("%s %.0f" % [String(k).substr(0, 10), float(pers[k])])
		if row.size() == 5:
			_lines.append("  " + "  ".join(row))
			row.clear()
	if not row.is_empty():
		_lines.append("  " + "  ".join(row))
	for t in d.memory:
		_lines.append("threat %s #%d  conf %.2f  unc %.1fm  age %.1fs  ident %.2f  %s via %s" % ["ID" if t.identified else "??", int(t.target if int(t.target) != 0 else t.candidate), float(t.confidence), float(t.uncertainty), float(t.age), float(t.ident), String(t.evidence), String(t.source)])
	for f in d.get("failures", []):
		_lines.append("failed %s (%s) %.0fs left" % [String(f.action), String(f.reason), float(f.remaining)])
	for e in director.sim.trace(inspected, 8):
		_lines.append("%7.1f  %s" % [float(e.t), String(e.text)])

func _scores() -> void:
	if inspected < 0:
		_lines.append("No scav inspected: look at one and press F6.")
		return
	var d: Dictionary = director.sim.inspect(inspected)
	if d.is_empty():
		return
	var scores: Array = d.scores
	scores.sort_custom(func(a, b): return (1 if a.feasible else 0) * 10.0 + float(a.score) > (1 if b.feasible else 0) * 10.0 + float(b.score))
	_lines.append("#%d utility  (current %s)" % [inspected, String(d.action.name)])
	for i in mini(scores.size(), 14):
		var s: Dictionary = scores[i]
		if s.feasible:
			_lines.append("%-16s %-8s %.3f  raw %.3f  var %+.3f  pen %.3f" % [String(s.action), String(s.family), float(s.score), float(s.raw), float(s.variation), float(s.penalty)])
		else:
			_lines.append("%-16s %-8s  --    %s" % [String(s.action), String(s.family), String(s.reject)])
	var idx := _actions.find(String(d.action.name))
	if idx >= 0:
		_lines.append("why %s:" % String(d.action.name))
		for c in director.sim.score_breakdown(inspected, idx):
			_lines.append("  %-22s %s %+.3f" % [String(c.input), "x %.2f" % float(c.x) if c.has("x") else "      ", float(c.value)])

func _groups() -> void:
	for g in director.sim.list_groups():
		if g.dissolved:
			continue
		_lines.append("%-14s %-10s living %d  leader #%d  %s (%s)  morale %.0f  intel %d  elections %d" % [String(g.key), String(g.faction), int(g.living), int(g.leader), String(g.objective), String(g.reason), float(g.morale), int(g.intel), int(g.elections)])

# ------------------------------------------------------------------ drawing

func _draw_panel() -> void:
	if _lines.is_empty():
		return
	var h := 16.0
	var w := 0.0
	for l in _lines:
		w = maxf(w, UITheme.text_width(l, 14))
	_panel.draw_rect(Rect2(8, 8, w + 16, _lines.size() * h + 12), Color(0, 0, 0, 0.72))
	for i in _lines.size():
		UITheme.draw_text(_panel, Vector2(16, 14 + i * h), _lines[i], UITheme.TEXT, 14)

func _draw_world(records: Array) -> void:
	_mesh.clear_surfaces()
	_mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	var any := false
	for r in records:
		if not r.alive:
			continue
		any = true
		var pos: Vector3 = r.pos
		var col: Color = ALERT_COLORS.get(String(r.alert), Color.WHITE)
		if String(r.rep) == "abstract" or String(r.rep) == "dormant":
			_line(pos, pos + Vector3.UP * 3.0, Color(0.35, 0.6, 1.0, 0.9))
			var goal: Vector3 = r.goal
			if goal != Vector3.ZERO:
				_line(pos + Vector3.UP * 0.3, goal + Vector3.UP * 0.3, Color(0.35, 0.6, 1.0, 0.35))
		else:
			_line(pos + Vector3.UP * 2.0, pos + Vector3.UP * 2.6, col)
			if r.leader:
				_ring(pos + Vector3.UP * 2.6, 0.25, col)
		if float(r.threat_conf) > 0.0:
			var tp: Vector3 = r.threat_pos
			var c := Color(1.0, 1.0 - float(r.threat_conf), 0.1, 0.4 + 0.6 * float(r.threat_conf))
			_line(pos + Vector3.UP * 1.6, tp + Vector3.UP * 1.0, c)
			_ring(tp + Vector3.UP * 0.1, maxf(0.3, float(r.threat_unc)), c)
		if int(r.id) == inspected:
			_ring(pos + Vector3.UP * 0.05, 0.9, Color.WHITE)
	if show_graph:
		any = true
		var g: Dictionary = director.sim.region_graph()
		for reg in g.regions:
			var c := Color(0.4, 0.9, 0.6, 0.5) if not reg.indoor else Color(0.9, 0.7, 0.4, 0.5)
			if reg.insertion:
				c = Color(0.9, 0.4, 0.9, 0.7)
			_ring((reg.center as Vector3) + Vector3.UP * 0.2, float(reg.radius), c)
		for l in g.links:
			var path: PackedVector3Array = l.path
			for i in range(1, path.size()):
				_line(path[i - 1] + Vector3.UP * 0.3, path[i] + Vector3.UP * 0.3, Color(0.4, 0.9, 0.6, 0.25) if not l.blocked else Color(1, 0.2, 0.2, 0.6))
	if not any:
		_line(Vector3.ZERO, Vector3.ZERO, Color.TRANSPARENT)
	_mesh.surface_end()

func _line(a: Vector3, b: Vector3, c: Color) -> void:
	_mesh.surface_set_color(c)
	_mesh.surface_add_vertex(a)
	_mesh.surface_set_color(c)
	_mesh.surface_add_vertex(b)

func _ring(center: Vector3, radius: float, c: Color) -> void:
	var n := 20
	for i in n:
		var a0 := TAU * i / n
		var a1 := TAU * (i + 1) / n
		_line(center + Vector3(cos(a0), 0, sin(a0)) * radius, center + Vector3(cos(a1), 0, sin(a1)) * radius, c)

# ------------------------------------------------------------------ helpers

## The living physical scav nearest the screen centre, or -1.
func _at_crosshair() -> int:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return -1
	var centre := get_viewport().get_visible_rect().size * 0.5
	var best := -1
	var best_d := 140.0
	for id in director.agents:
		var a: ScavAgent = director.agents[id]
		if not is_instance_valid(a) or a.state == Scavenger.S.DEAD:
			continue
		var p := a.global_position + Vector3.UP * 1.2
		if cam.is_position_behind(p) or cam.global_position.distance_to(p) > 120.0:
			continue
		var d := cam.unproject_position(p).distance_to(centre)
		if d < best_d:
			best_d = d
			best = id
	return best

static func _compact(d: Dictionary) -> String:
	var parts: Array = []
	for k in d:
		parts.append("%s %s" % [k, str(d[k])])
	return "  ".join(parts)
