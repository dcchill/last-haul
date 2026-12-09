class_name BuildThumbs
extends Node
## Renders furniture thumbnails from the real models, once each, through one reusable
## SubViewport with its own world and neutral studio light. Results are cached by look
## (definition + variant, or material key), so reopening the catalog costs nothing, and new
## furniture gets its thumbnail the first time it is asked for. Jobs run one at a time; nothing
## renders continuously.

signal rendered(key: String)

const SIZE := 192
const YAW := deg_to_rad(38.0)
const PITCH := deg_to_rad(24.0)
const FOV := 32.0

## key -> ImageTexture. Lives for the session; bounded by definitions x variants.
static var cache: Dictionary = {}

var _vp: SubViewport
var _pivot: Node3D
var _cam: Camera3D
var _queue: Array = []
var _queued: Dictionary = {}
var _running := false

static func key_for(def_id: String, variant: String) -> String:
	return "f|%s|%s" % [def_id, variant]

static func material_key(mat_key: String) -> String:
	return "m|" + mat_key

## The cached thumbnail, or null (and it is queued) when it has not been rendered yet.
func furniture(def_id: String, variant := "") -> Texture2D:
	var def := BuildDefs.buildable(def_id)
	if def.is_empty():
		return null
	var v := variant if BuildDefs.variants(def).has(variant) else BuildDefs.default_variant(def)
	var k := key_for(def_id, v)
	if cache.has(k):
		return cache[k]
	_enqueue(k, {"kind": "furniture", "def": def_id, "variant": v})
	return null

func material(mat_key: String) -> Texture2D:
	var k := material_key(mat_key)
	if cache.has(k):
		return cache[k]
	_enqueue(k, {"kind": "material", "mat": mat_key})
	return null

func _enqueue(k: String, job: Dictionary) -> void:
	if _queued.has(k):
		return
	_queued[k] = true
	job["key"] = k
	_queue.append(job)
	if not _running:
		_run.call_deferred()

## True when rendering is impossible (headless runs use a dummy renderer).
static func unavailable() -> bool:
	return DisplayServer.get_name() == "headless"

func pending() -> int:
	return _queue.size() + (1 if _running else 0)

func _run() -> void:
	if _running:
		return
	_running = true
	while not _queue.is_empty():
		var job: Dictionary = _queue.pop_front()
		if unavailable() or not is_inside_tree():
			_queued.erase(job.key)
			continue
		await _render(job)
		_queued.erase(job.key)
	_running = false
	_free_stage()

func _render(job: Dictionary) -> void:
	_ensure_stage()
	for c in _pivot.get_children():
		c.queue_free()
	var model: Node3D
	if job.kind == "furniture":
		model = make_model(String(job.def), String(job.variant))
	else:
		model = _material_slab(String(job.mat))
	if model == null:
		return
	_pivot.add_child(model)
	var box := tree_aabb(model)
	_cam.global_transform = frame(box, FOV, YAW, PITCH, 1.0)
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := _vp.get_texture().get_image()
	if img != null and not img.is_empty():
		cache[job.key] = ImageTexture.create_from_image(img)
		rendered.emit(String(job.key))

func _ensure_stage() -> void:
	if _vp != null:
		return
	_vp = SubViewport.new()
	_vp.size = Vector2i(SIZE, SIZE)
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	_vp.msaa_3d = Viewport.MSAA_DISABLED
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_vp.audio_listener_enable_3d = false
	_vp.physics_object_picking = false
	add_child(_vp)
	var parts := make_stage(_vp, FOV)
	_pivot = parts.pivot
	_cam = parts.cam

func _free_stage() -> void:
	if _vp != null:
		_vp.queue_free()
		_vp = null
		_pivot = null
		_cam = null

# ------------------------------------------------------------------ shared studio

## Neutral studio in a viewport's own world. Returns {pivot, cam}.
static func make_stage(vp: SubViewport, fov: float) -> Dictionary:
	var root := Node3D.new()
	vp.add_child(root)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.66, 0.67, 0.69)
	env.ambient_light_energy = 0.85
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-42, -40, 0)
	key.light_energy = 1.25
	key.light_color = Color(1.0, 0.97, 0.92)
	root.add_child(key)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-15, 140, 0)
	fill.light_energy = 0.4
	fill.light_color = Color(0.82, 0.88, 1.0)
	root.add_child(fill)
	var pivot := Node3D.new()
	root.add_child(pivot)
	var cam := Camera3D.new()
	cam.fov = fov
	cam.near = 0.02
	cam.far = 60.0
	root.add_child(cam)
	cam.current = true
	return {"pivot": pivot, "cam": cam}

## A model node for a look, built from the real mesh and the real variant materials.
static func make_model(def_id: String, variant: String) -> Node3D:
	var def := BuildDefs.buildable(def_id)
	if def.is_empty():
		return null
	var mi := MeshInstance3D.new()
	mi.mesh = BuildModels.for_def(def).mesh
	apply_variant(mi, def_id, variant)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

static func apply_variant(mi: MeshInstance3D, def_id: String, variant: String) -> void:
	var mats := BuildModels.variant_materials(def_id, variant)
	for s in mats.size():
		mi.set_surface_override_material(s, mats[s])

static func _material_slab(mat_key: String) -> Node3D:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(1.0, 1.0, 0.08)
	mi.mesh = box
	mi.material_override = Mats.still(mat_key)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

## World-space AABB of every mesh under a node.
static func tree_aabb(n: Node3D) -> AABB:
	var out := AABB()
	var first := true
	var stack: Array = [[n, Transform3D.IDENTITY]]
	while not stack.is_empty():
		var e: Array = stack.pop_back()
		var node: Node = e[0]
		var xf: Transform3D = e[1]
		if node is Node3D:
			xf = xf * (node as Node3D).transform
		if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
			var b: AABB = xf * (node as MeshInstance3D).mesh.get_aabb()
			out = b if first else out.merge(b)
			first = false
		for ch in node.get_children():
			stack.append([ch, xf])
	return out

## Camera transform that frames a box at a three-quarter angle. zoom < 1 moves closer.
static func frame(box: AABB, fov: float, yaw: float, pitch: float, zoom: float) -> Transform3D:
	var c := box.get_center()
	var dir := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
	var basis := Basis.looking_at(-dir, Vector3.UP)
	var ex := 0.0
	var ey := 0.0
	var ez := 0.0
	for i in 8:
		var corner := box.position + box.size * Vector3(i & 1, (i >> 1) & 1, (i >> 2) & 1)
		var rel := corner - c
		ex = maxf(ex, absf(rel.dot(basis.x)))
		ey = maxf(ey, absf(rel.dot(basis.y)))
		ez = maxf(ez, absf(rel.dot(basis.z)))
	var half := tan(deg_to_rad(fov) * 0.5)
	var dist := (maxf(ex, ey) / half + ez) * 1.12 * zoom
	return Transform3D(basis, c + dir * maxf(dist, 0.3))
