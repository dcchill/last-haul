@tool
class_name PropVariants
extends RefCounted
## Geometry operations that turn a base prop into a variant. A variant kind is written
## "base#op,op", for example "hatchback#break,dent,rust". Results are cached by Props.

const MAX_VERTS := 90000
const GLASS := ["glass", "glass_dirty", "glass_blue"]
const EMISSIVE_OFF := ["light_panel", "light_cool", "light_office", "light_warm", "light_red", "light_green", "light_amber", "screen", "fire", "bio_glow"]
const METALS := ["metal_galv", "metal_olive", "metal_grey", "metal_blue", "metal_white", "metal_yellow", "metal_red", "metal_black", "police_blue", "steel", "steel_dark", "chrome"]
const LOOSE := ["glass", "glass_dirty", "glass_blue", "chrome", "rubber", "screen", "screen_off", "light_red", "light_amber", "light_green", "light_warm", "light_panel"]
const ALT_MATS := {"metal_blue": "metal_grey", "metal_red": "metal_olive", "metal_grey": "metal_blue", "metal_olive": "metal_grey", "plastic_blue": "plastic_grey", "plastic_white": "plastic_yellow", "wood": "wood_dark", "wood_dark": "wood", "fabric_olive": "fabric_tan", "fabric_tan": "fabric_grey", "canvas": "tarp"}

static func apply(ops: PackedStringArray, token: String, mk: MeshKit, cols: Array, _info: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(token)
	_flatten_cols(cols)
	for op in ops:
		match op:
			"dent": _dent(mk, cols, rng)
			"bend": _bend(mk, cols, rng)
			"tilt": _tilt(mk, cols, rng)
			"crush": _crush(mk, cols)
			"topple": _topple(mk, cols, rng)
			"break": _break(mk, cols, rng)
			"open":
				# Props with doors, lids or drawers were already drawn open (see Props.entry).
				if PropModels.opens(token.get_slice("#", 0)):
					rng.randi()
				else:
					_cut(mk, cols, 1, 1.0, 0.82, 0.0, rng)
			"rust": _patch(mk, METALS, "rust", 0.1, rng)
			"burn": _burn(mk, rng)
			"shatter": _remove(mk, GLASS)
			"strip": _remove(mk, LOOSE)
			"dark": _remap_all(mk, EMISSIVE_OFF, "screen_off")
			"blood": _splats(mk, "blood", 9, rng)
			"grow": _grow(mk, rng)
			"stack": _stack(mk, cols)
			"load": _load(mk, cols, rng)
			"small": _scale(mk, cols, Vector3.ONE * 0.76)
			"large": _scale(mk, cols, Vector3(1.24, 1.16, 1.24))
			"alt": _alt(mk, cols)
			_:
				if op.begins_with("mat_"):
					_remap_all(mk, mk._surfaces.keys(), op.substr(4))
				else:
					push_warning("PropVariants: unknown op %s" % op)
	_renormal(mk)

# ------------------------------------------------------------------ shared

static func bounds(mk: MeshKit) -> AABB:
	var lo := Vector3.INF
	var hi := -Vector3.INF
	for key in mk._surfaces:
		for p: Vector3 in mk._surfaces[key].v:
			lo = lo.min(p)
			hi = hi.max(p)
	return AABB() if lo == Vector3.INF else AABB(lo, hi - lo)

static func _flatten_cols(cols: Array) -> void:
	for i in cols.size():
		var c: Array = cols[i]
		if c.size() < 3:
			continue
		var b := Basis.from_euler(Vector3(c[2]) * (PI / 180.0))
		var half: Vector3 = Vector3(c[1]) * 0.5
		var ext := Vector3(absf(b.x.x) * half.x + absf(b.y.x) * half.y + absf(b.z.x) * half.z,
			absf(b.x.y) * half.x + absf(b.y.y) * half.y + absf(b.z.y) * half.z,
			absf(b.x.z) * half.x + absf(b.y.z) * half.y + absf(b.z.z) * half.z)
		cols[i] = [c[0], ext * 2.0]

static func _warp(mk: MeshKit, cols: Array, f: Callable) -> void:
	for key in mk._surfaces:
		var v: PackedVector3Array = mk._surfaces[key].v
		for i in v.size():
			v[i] = f.call(v[i])
		mk._surfaces[key].v = v
	for i in cols.size():
		var c: Vector3 = cols[i][0]
		var h: Vector3 = Vector3(cols[i][1]) * 0.5
		var lo := Vector3.INF
		var hi := -Vector3.INF
		for sx in [-1.0, 1.0]:
			for sy in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					var q: Vector3 = f.call(c + Vector3(sx * h.x, sy * h.y, sz * h.z))
					lo = lo.min(q)
					hi = hi.max(q)
		cols[i] = [(lo + hi) * 0.5, (hi - lo).max(Vector3.ONE * 0.02)]

## Splits long edges so that bends and dents have vertices to move. Shared edges split the same way.
static func _tess(mk: MeshKit, max_edge: float) -> void:
	for key in mk._surfaces:
		var src: PackedVector3Array = mk._surfaces[key].v
		var sc: PackedColorArray = mk._surfaces[key].c
		var tinted := not sc.is_empty()
		var out := PackedVector3Array()
		var oc := PackedColorArray()
		var i := 0
		while i + 2 < src.size():
			var todo: Array = [[src[i], src[i + 1], src[i + 2]] + ([sc[i], sc[i + 1], sc[i + 2]] if tinted else [Color.WHITE, Color.WHITE, Color.WHITE])]
			while not todo.is_empty():
				var t: Array = todo.pop_back()
				var a: Vector3 = t[0]
				var b: Vector3 = t[1]
				var c: Vector3 = t[2]
				var ka: Color = t[3]
				var kb: Color = t[4]
				var kc: Color = t[5]
				var ab := a.distance_squared_to(b)
				var bc := b.distance_squared_to(c)
				var ca := c.distance_squared_to(a)
				var longest := maxf(ab, maxf(bc, ca))
				if longest <= max_edge * max_edge or mk.vertex_count() + out.size() > MAX_VERTS:
					out.append(a); out.append(b); out.append(c)
					if tinted:
						oc.append(ka); oc.append(kb); oc.append(kc)
				elif longest == ab:
					var m := (a + b) * 0.5
					var km := ka.lerp(kb, 0.5)
					todo.append([a, m, c, ka, km, kc]); todo.append([m, b, c, km, kb, kc])
				elif longest == bc:
					var m := (b + c) * 0.5
					var km := kb.lerp(kc, 0.5)
					todo.append([a, b, m, ka, kb, km]); todo.append([a, m, c, ka, km, kc])
				else:
					var m := (c + a) * 0.5
					var km := kc.lerp(ka, 0.5)
					todo.append([a, b, m, ka, kb, km]); todo.append([m, b, c, km, kb, kc])
			i += 3
		mk._surfaces[key].v = out
		mk._surfaces[key].c = oc
		var n := PackedVector3Array()
		n.resize(out.size())
		mk._surfaces[key].n = n

static func _renormal(mk: MeshKit) -> void:
	for key in mk._surfaces:
		var v: PackedVector3Array = mk._surfaces[key].v
		var n := PackedVector3Array()
		n.resize(v.size())
		var i := 0
		while i + 2 < v.size():
			# Stored winding is a, c, b (see MeshKit._tri).
			var w := (v[i + 2] - v[i]).cross(v[i + 1] - v[i]).normalized()
			n[i] = w; n[i + 1] = w; n[i + 2] = w
			i += 3
		mk._surfaces[key].n = n

static func _ground(mk: MeshKit, cols: Array) -> void:
	var dy := -bounds(mk).position.y
	_warp(mk, cols, func(p: Vector3) -> Vector3: return p + Vector3(0, dy, 0))

static func _noise(rng: RandomNumberGenerator, freq: float) -> FastNoiseLite:
	var fn := FastNoiseLite.new()
	fn.seed = rng.randi()
	fn.frequency = freq
	return fn

# ------------------------------------------------------------------ shape

static func _dent(mk: MeshKit, cols: Array, rng: RandomNumberGenerator) -> void:
	var b := bounds(mk)
	var big := b.get_longest_axis_size()
	_tess(mk, clampf(big / 9.0, 0.08, 0.7))
	var fn := _noise(rng, 1.6 / maxf(big, 0.4))
	var amp := clampf(big * 0.018, 0.004, 0.07)
	var y0 := b.position.y
	var fade := maxf(b.size.y * 0.12, 0.02)
	var f := func(p: Vector3) -> Vector3:
		var k := clampf((p.y - y0) / fade, 0.0, 1.0)
		return p + Vector3(fn.get_noise_3d(p.x, p.y, p.z), fn.get_noise_3d(p.y, p.z, p.x) * 0.6, fn.get_noise_3d(p.z, p.x, p.y)) * amp * k
	for key in mk._surfaces:
		var v: PackedVector3Array = mk._surfaces[key].v
		for i in v.size():
			v[i] = f.call(v[i])
		mk._surfaces[key].v = v

static func _bend(mk: MeshKit, cols: Array, rng: RandomNumberGenerator) -> void:
	var b := bounds(mk)
	_tess(mk, clampf(b.get_longest_axis_size() / 12.0, 0.06, 0.5))
	var along_x := b.size.x >= b.size.z
	var lo := b.position.x if along_x else b.position.z
	var span := maxf(b.size.x if along_x else b.size.z, 0.05)
	var amt := minf(span * 0.16, 0.6) * (-1.0 if rng.randf() < 0.5 else 1.0)
	_warp(mk, cols, func(p: Vector3) -> Vector3:
		var t := ((p.x if along_x else p.z) - lo) / span
		var o := amt * (4.0 * (t - 0.5) * (t - 0.5))
		return p + (Vector3(0, 0, o) if along_x else Vector3(o, 0, 0)))

static func _tilt(mk: MeshKit, cols: Array, rng: RandomNumberGenerator) -> void:
	var deg := rng.randf_range(8.0, 14.0) * (-1.0 if rng.randf() < 0.5 else 1.0)
	var bs := Basis(Vector3.BACK, deg_to_rad(deg))
	_rotate(mk, cols, bs)
	_ground(mk, cols)

static func _rotate(mk: MeshKit, cols: Array, bs: Basis) -> void:
	_warp(mk, cols, func(p: Vector3) -> Vector3: return bs * p)

static func _crush(mk: MeshKit, cols: Array) -> void:
	var b := bounds(mk)
	_tess(mk, clampf(b.get_longest_axis_size() / 9.0, 0.06, 0.6))
	var y0 := b.position.y
	var h := maxf(b.size.y, 0.02)
	_warp(mk, cols, func(p: Vector3) -> Vector3:
		var t := clampf((p.y - y0) / h, 0.0, 1.0)
		return Vector3(p.x + t * t * h * 0.12, y0 + h * (t - 0.42 * t * t), p.z))

static func _topple(mk: MeshKit, cols: Array, rng: RandomNumberGenerator) -> void:
	var b := bounds(mk)
	var sgn := -1.0 if rng.randf() < 0.5 else 1.0
	var axis := Vector3.RIGHT if b.size.x >= b.size.z else Vector3.BACK
	_rotate(mk, cols, Basis(axis, deg_to_rad(88.0 * sgn)))
	_ground(mk, cols)

static func _scale(mk: MeshKit, cols: Array, s: Vector3) -> void:
	_warp(mk, cols, func(p: Vector3) -> Vector3: return p * s)

static func _alt(mk: MeshKit, cols: Array) -> void:
	_warp(mk, cols, func(p: Vector3) -> Vector3: return p * Vector3(1.13, 0.94, 1.06))
	for from in ALT_MATS:
		if mk._surfaces.has(from) and not mk._surfaces.has(ALT_MATS[from] + "__alt"):
			mk._surfaces[ALT_MATS[from] + "__alt"] = mk._surfaces[from]
			mk._surfaces.erase(from)
	for key in mk._surfaces.keys():
		if String(key).ends_with("__alt"):
			var target := String(key).trim_suffix("__alt")
			var s: Dictionary = mk._surf(target)
			var src: Dictionary = mk._surfaces[key]
			MeshKit.append(s, src.v, src.n, src.c)
			mk._surfaces.erase(key)

static func _break(mk: MeshKit, cols: Array, rng: RandomNumberGenerator) -> void:
	var b := bounds(mk)
	var axis := 0
	if b.size.z > b.size.x:
		axis = 2
	# Tall props lose their top, so a pole or post is never cut out from under the rest.
	if b.size.y > b.size[axis] * 0.75:
		axis = 1
	var sgn := 1.0 if axis == 1 or rng.randf() < 0.5 else -1.0
	_cut(mk, cols, axis, sgn, rng.randf_range(0.66, 0.8), 0.07, rng)

## Removes everything past a jagged plane and lines what is left with a dark inner shell.
static func _cut(mk: MeshKit, cols: Array, axis: int, sgn: float, frac: float, jag: float, rng: RandomNumberGenerator) -> void:
	var b := bounds(mk)
	_tess(mk, clampf(b.get_longest_axis_size() / 11.0, 0.05, 0.5))
	var size: float = maxf(b.size[axis], 0.02)
	var limit: float = b.position[axis] + size * frac if sgn > 0.0 else b.position[axis] + size * (1.0 - frac)
	var fn := _noise(rng, 5.0 / maxf(b.get_longest_axis_size(), 0.4))
	var inner := PackedVector3Array()
	for key in mk._surfaces.keys():
		var v: PackedVector3Array = mk._surfaces[key].v
		var shade: PackedColorArray = mk._surfaces[key].c
		var keep := PackedVector3Array()
		var keep_c := PackedColorArray()
		var i := 0
		while i + 2 < v.size():
			var c := (v[i] + v[i + 1] + v[i + 2]) / 3.0
			var cut_at: float = limit + fn.get_noise_3d(c.x, c.y, c.z) * size * jag * 2.0
			if (c[axis] - cut_at) * sgn <= 0.0:
				var p0 := v[i]
				var p1 := v[i + 1]
				var p2 := v[i + 2]
				# A clean cut (no jag) trims the rim to a straight edge.
				if jag <= 0.0:
					p0[axis] = minf(p0[axis], limit)
					p1[axis] = minf(p1[axis], limit)
					p2[axis] = minf(p2[axis], limit)
				keep.append(p0); keep.append(p1); keep.append(p2)
				if not shade.is_empty():
					keep_c.append(shade[i]); keep_c.append(shade[i + 1]); keep_c.append(shade[i + 2])
				var w := (p2 - p0).cross(p1 - p0).normalized() * 0.003
				inner.append(p0 - w); inner.append(p2 - w); inner.append(p1 - w)
			i += 3
		if keep.is_empty():
			mk._surfaces.erase(key)
		else:
			mk._surfaces[key].v = keep
			mk._surfaces[key].c = keep_c
			var n := PackedVector3Array()
			n.resize(keep.size())
			mk._surfaces[key].n = n
	var s := mk._surf("char")
	var inner_n := PackedVector3Array()
	inner_n.resize(inner.size())
	MeshKit.append(s, inner, inner_n)
	for i in range(cols.size() - 1, -1, -1):
		var c: Vector3 = cols[i][0]
		var e: Vector3 = cols[i][1]
		var lo: float = c[axis] - e[axis] * 0.5
		var hi: float = c[axis] + e[axis] * 0.5
		if sgn > 0.0:
			hi = minf(hi, limit)
		else:
			lo = maxf(lo, limit)
		if hi - lo < 0.02:
			cols.remove_at(i)
			continue
		c[axis] = (lo + hi) * 0.5
		e[axis] = hi - lo
		cols[i] = [c, e]

static func _stack(mk: MeshKit, cols: Array) -> void:
	var b := bounds(mk)
	var bs := Basis(Vector3.UP, deg_to_rad(9.0))
	var up := Vector3(0.03, b.size.y, -0.02)
	for key in mk._surfaces.keys():
		var v: PackedVector3Array = mk._surfaces[key].v
		var extra := PackedVector3Array()
		extra.resize(v.size())
		for i in v.size():
			extra[i] = bs * v[i] + up
		var s: Dictionary = mk._surfaces[key]
		MeshKit.append(s, extra, s.n.duplicate(), s.c.duplicate())
	for c in cols.duplicate():
		cols.append([bs * Vector3(c[0]) + up, Vector3(c[1]) * 1.04])

# ------------------------------------------------------------------ surface

static func _remove(mk: MeshKit, mats: Array) -> void:
	var total := mk.vertex_count()
	var gone := 0
	for m in mats:
		if mk._surfaces.has(m):
			gone += mk._surfaces[m].v.size()
	# Never strip a prop down to almost nothing when a listed material is its body.
	if gone * 2 > total:
		return
	for m in mats:
		mk._surfaces.erase(m)

static func _remap_all(mk: MeshKit, from: Array, to: String) -> void:
	for m in from:
		if m == to or not mk._surfaces.has(m):
			continue
		var s: Dictionary = mk._surf(to)
		MeshKit.append(s, mk._surfaces[m].v, mk._surfaces[m].n, mk._surfaces[m].c)
		mk._surfaces.erase(m)

## Moves patches of triangles to another material. Patches favour low, weather-exposed areas.
static func _patch(mk: MeshKit, from: Array, to: String, coverage: float, rng: RandomNumberGenerator) -> void:
	var b := bounds(mk)
	_tess(mk, clampf(b.get_longest_axis_size() / 22.0, 0.035, 0.22))
	var fn := _noise(rng, 3.4 / maxf(b.get_longest_axis_size(), 0.5))
	var target := mk._surf(to)
	for m in from:
		if m == to or not mk._surfaces.has(m):
			continue
		var v: PackedVector3Array = mk._surfaces[m].v
		var shade: PackedColorArray = mk._surfaces[m].c
		var keep := PackedVector3Array()
		var keep_c := PackedColorArray()
		var moved := PackedVector3Array()
		var moved_c := PackedColorArray()
		var i := 0
		while i + 2 < v.size():
			var c := (v[i] + v[i + 1] + v[i + 2]) / 3.0
			var low := 1.0 - clampf((c.y - b.position.y) / maxf(b.size.y, 0.05), 0.0, 1.0)
			if fn.get_noise_3d(c.x, c.y, c.z) + low * low * 0.34 > 0.56 - coverage:
				moved.append(v[i]); moved.append(v[i + 1]); moved.append(v[i + 2])
				if not shade.is_empty():
					moved_c.append(shade[i]); moved_c.append(shade[i + 1]); moved_c.append(shade[i + 2])
			else:
				keep.append(v[i]); keep.append(v[i + 1]); keep.append(v[i + 2])
				if not shade.is_empty():
					keep_c.append(shade[i]); keep_c.append(shade[i + 1]); keep_c.append(shade[i + 2])
			i += 3
		if keep.is_empty():
			mk._surfaces.erase(m)
		else:
			mk._surfaces[m].v = keep
			mk._surfaces[m].c = keep_c
			mk._surfaces[m].n.resize(keep.size())
		var moved_n := PackedVector3Array()
		moved_n.resize(moved.size())
		MeshKit.append(target, moved, moved_n, moved_c)

static func _burn(mk: MeshKit, rng: RandomNumberGenerator) -> void:
	_remove(mk, GLASS)
	_remap_all(mk, EMISSIVE_OFF, "char")
	_patch(mk, METALS, "rust", 0.12, rng)
	var everything: Array = mk._surfaces.keys().filter(func(k): return k != "rust" and k != "char")
	_remap_all(mk, everything, "char")

## Up-facing triangles, used to seat surface detail.
static func _up_points(mk: MeshKit, count: int, rng: RandomNumberGenerator) -> Array:
	var pts: Array = []
	for key in mk._surfaces:
		var v: PackedVector3Array = mk._surfaces[key].v
		var i := 0
		while i + 2 < v.size():
			var n := (v[i + 2] - v[i]).cross(v[i + 1] - v[i])
			if n.y > 0.0 and n.normalized().y > 0.6:
				pts.append((v[i] + v[i + 1] + v[i + 2]) / 3.0)
			i += 3
	var out: Array = []
	if pts.is_empty():
		return out
	for _k in count:
		out.append(pts[rng.randi() % pts.size()])
	return out

static func _splats(mk: MeshKit, mat: String, count: int, rng: RandomNumberGenerator) -> void:
	var big := bounds(mk).get_longest_axis_size()
	for p in _up_points(mk, count, rng):
		var r := clampf(big * rng.randf_range(0.03, 0.08), 0.03, 0.34)
		mk.sphere(mat, p + Vector3(0, 0.003, 0), Vector3(r, 0.006, r * rng.randf_range(0.55, 1.0)), 0)

static func _grow(mk: MeshKit, rng: RandomNumberGenerator) -> void:
	var big := bounds(mk).get_longest_axis_size()
	var n := clampi(int(big * 16.0), 10, 46)
	for p in _up_points(mk, n, rng):
		var r := clampf(big * rng.randf_range(0.02, 0.05), 0.03, 0.2)
		mk.sphere("vegetation" if rng.randf() < 0.6 else "vegetation_dark", p + Vector3(0, r * 0.2, 0), Vector3(r, r * 0.42, r * rng.randf_range(0.7, 1.0)), 0)

static func _load(mk: MeshKit, cols: Array, rng: RandomNumberGenerator) -> void:
	var b := bounds(mk)
	var top := b.position.y + b.size.y
	var w := clampf(b.size.x * 0.34, 0.08, 1.1)
	var d := clampf(b.size.z * 0.42, 0.08, 0.9)
	var h := clampf(minf(w, d) * 0.72, 0.06, 0.62)
	var c := b.get_center()
	c.y = top
	var mats := ["cardboard", "tarp", "fabric_tan", "plastic_grey"]
	var main: String = mats[rng.randi() % mats.size()]
	mk.box(main, c + Vector3(-w * 0.32, h * 0.5, 0), Vector3(w, h, d), minf(h * 0.08, 0.02), Vector3(0, rng.randf_range(-9, 9), 0))
	mk.box("cardboard", c + Vector3(w * 0.62, h * 0.32, d * 0.08), Vector3(w * 0.6, h * 0.64, d * 0.7), minf(h * 0.06, 0.015), Vector3(0, rng.randf_range(-16, 16), 0))
	mk.sphere("sandbag", c + Vector3(-w * 0.3, h * 1.1, 0), Vector3(w * 0.34, h * 0.2, d * 0.32), 1)
	cols.append([c + Vector3(w * 0.05, h * 0.5, 0), Vector3(w * 1.7, h, d)])
