extends RefCounted
## Continuous curved and folded shapes for the exterior kit: pipes bent along a path, turned
## forms, half-round gutters, crimped roof sheets and cut lettering. Drawn into a MeshKit's
## surfaces with smooth normals, so a tank or a downpipe never reads as facets.

var mk: MeshKit
var rng := RandomNumberGenerator.new()

func _init(kit: MeshKit, stream: int) -> void:
	mk = kit
	rng.seed = stream

## Triangles with their own normals and colours, in the kit's current space.
func _emit(key: String, v: Array, n: Array, c: Array) -> void:
	var pv := PackedVector3Array()
	var pn := PackedVector3Array()
	var pc := PackedColorArray()
	for i in range(0, v.size(), 3):
		var flat: Vector3 = (v[i + 1] - v[i]).cross(v[i + 2] - v[i])
		if flat.length_squared() < 1e-14:
			continue
		# Godot's front faces run clockwise.
		var order := [i, i + 2, i + 1] if flat.dot(n[i] + n[i + 1] + n[i + 2]) > 0.0 else [i, i + 1, i + 2]
		for k: int in order:
			pv.append(mk.xform * (v[k] as Vector3))
			pn.append((mk.xform.basis * (n[k] as Vector3)).normalized())
			pc.append(c[k])
	MeshKit.append(mk._surf(key), pv, pn, pc)

func _quad(v: Array, n: Array, c: Array, p: Array, pn: Array, pc: Array) -> void:
	for k: int in [0, 1, 2, 0, 2, 3]:
		v.append(p[k])
		n.append(pn[k])
		c.append(pc[k])

## One flat quad with a colour at each corner.
func skin(key: String, p: Array, hint: Vector3, c: Array) -> void:
	var flat: Vector3 = (p[1] - p[0]).cross(p[2] - p[0]).normalized()
	if flat.dot(hint) < 0.0:
		flat = -flat
	var v := []
	var n := []
	var cols := []
	_quad(v, n, cols, p, [flat, flat, flat, flat], c if c.size() == 4 else [c[0], c[0], c[0], c[0]])
	_emit(key, v, n, cols)

## A round bar or pipe bent through `path`, mitred at each point. Corners in the path
## should already be rounded: see bend().
func sweep(key: String, path: Array, radius: float, sides := 10, caps := true, shade := 1.0) -> void:
	var rings := []
	var norms := []
	var dirs := []
	for i in path.size():
		var d: Vector3 = (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		dirs.append(d)
	var u: Vector3 = (dirs[0] as Vector3).cross(Vector3.UP if absf(dirs[0].y) < 0.9 else Vector3.RIGHT).normalized()
	for i in path.size():
		var d: Vector3 = dirs[i]
		u = (u - d * u.dot(d)).normalized()
		var w := d.cross(u)
		var ring := []
		var norm := []
		for k in sides:
			var off := u * cos(TAU * k / sides) + w * sin(TAU * k / sides)
			ring.append(path[i] + off * radius)
			norm.append(off)
		rings.append(ring)
		norms.append(norm)
	var v := []
	var n := []
	var c := []
	var col := Color(shade, shade, shade)
	for i in path.size() - 1:
		for k in sides:
			var j := (k + 1) % sides
			_quad(v, n, c, [rings[i][k], rings[i][j], rings[i + 1][j], rings[i + 1][k]],
				[norms[i][k], norms[i][j], norms[i + 1][j], norms[i + 1][k]], [col, col, col, col])
	if caps:
		for e in 2:
			var ring: Array = rings[0] if e == 0 else rings.back()
			var out: Vector3 = -dirs[0] if e == 0 else dirs.back()
			for k in range(1, sides - 1):
				for p: Vector3 in [ring[0], ring[k], ring[k + 1]]:
					v.append(p)
					n.append(out)
					c.append(col)
	_emit(key, v, n, c)

## `path` with every inner corner rounded to about `r`.
static func bend(path: Array, r: float, steps := 4) -> Array:
	var out := [path[0]]
	for i in range(1, path.size() - 1):
		var p: Vector3 = path[i]
		var a: Vector3 = p.move_toward(path[i - 1], minf(r, p.distance_to(path[i - 1]) * 0.49))
		var b: Vector3 = p.move_toward(path[i + 1], minf(r, p.distance_to(path[i + 1]) * 0.49))
		for k in steps + 1:
			var t := k / float(steps)
			out.append(a.lerp(p, t).lerp(p.lerp(b, t), t))
	out.append(path.back())
	return out

## A turned form about local Y under `xf`. `profile` runs [radius, height] from the bottom of
## the outside up; run it the other way to face inwards. Corners sharper than 40 degrees
## stay crisp.
func lathe(key: String, xf: Transform3D, profile: Array, sides := 20, shade := 1.0, arc := TAU) -> void:
	mk.push(xf)
	var v := []
	var n := []
	var c := []
	var col := Color(shade, shade, shade)
	var segs := []
	for i in profile.size() - 1:
		var d := Vector2(profile[i + 1][0] - profile[i][0], profile[i + 1][1] - profile[i][1]).normalized()
		segs.append(Vector2(d.y, -d.x))
	for i in segs.size():
		var here: Vector2 = segs[i]
		var n0 := here
		var n1 := here
		if i > 0 and here.dot(segs[i - 1]) > 0.766:
			n0 = (here + segs[i - 1]).normalized()
		if i < segs.size() - 1 and here.dot(segs[i + 1]) > 0.766:
			n1 = (here + segs[i + 1]).normalized()
		for k in sides:
			var a := arc * k / sides
			var b := arc * (k + 1) / sides
			var da := Vector3(cos(a), 0, sin(a))
			var db := Vector3(cos(b), 0, sin(b))
			var up := Vector3.UP
			var p0: Array = profile[i]
			var p1: Array = profile[i + 1]
			_quad(v, n, c, [da * p0[0] + up * p0[1], db * p0[0] + up * p0[1], db * p1[0] + up * p1[1], da * p1[0] + up * p1[1]],
				[da * n0.x + up * n0.y, db * n0.x + up * n0.y, db * n1.x + up * n1.y, da * n1.x + up * n1.y], [col, col, col, col])
	_emit(key, v, n, c)
	mk.pop()

## A half-round gutter from `a` to `b` (its rim line), open side up, with closed ends.
func gutter(key: String, a: Vector3, b: Vector3, r := 0.065, shade := 1.0) -> void:
	var x := (b - a).normalized()
	var z := x.cross(Vector3.UP).normalized()
	var steps := 8
	var v := []
	var n := []
	var c := []
	var outer := Color(shade, shade, shade)
	var inner := outer * 0.5
	inner.a = 1.0
	for k in steps:
		var off := []
		for j in 2:
			var t := PI * (k + j) / steps
			off.append(z * cos(t) - Vector3.UP * sin(t))
		_quad(v, n, c, [a + off[0] * r, b + off[0] * r, b + off[1] * r, a + off[1] * r], [off[0], off[0], off[1], off[1]], [outer, outer, outer, outer])
		var ri := r - 0.003
		_quad(v, n, c, [a + off[0] * ri, b + off[0] * ri, b + off[1] * ri, a + off[1] * ri], [-off[0], -off[0], -off[1], -off[1]], [inner, inner, inner, inner])
		for e in 2:
			var at := a if e == 0 else b
			var out := -x if e == 0 else x
			for p: Vector3 in [at, at + off[0] * r, at + off[1] * r]:
				v.append(p)
				n.append(out)
				c.append(outer)
	_emit(key, v, n, c)
	for side: float in [-1.0, 1.0]:
		# The rolled bead along each lip.
		sweep(key, [a + z * side * r, b + z * side * r], 0.006, 6, true, shade)

## One crimped roof sheet under `xf`: X across it, Y off the roof, Z up the slope. Covers
## [x0, x1] from `z0` to `z1`. The rib at x0 laps the sheet before it.
func sheet(key: String, xf: Transform3D, x0: float, x1: float, z0: float, z1: float, low: Color, high: Color, under := false) -> void:
	var w := x1 - x0
	var mid := (x0 + x1) * 0.5
	var pts := [[x0 - 0.052, 0.003], [x0 - 0.034, 0.003], [x0 - 0.014, 0.032], [x0 + 0.014, 0.032], [x0 + 0.034, 0.003],
		[mid - 0.032, 0.0], [mid - 0.012, 0.016], [mid + 0.012, 0.016], [mid + 0.032, 0.0], [x1 - 0.034, 0.0], [x1, 0.02]]
	if w < 0.3:
		pts = [[x0 - 0.034, 0.003], [x0 - 0.014, 0.032], [x0 + 0.014, 0.032], [x0 + 0.034, 0.003], [x1, 0.0]]
	mk.push(xf)
	var v := []
	var n := []
	var c := []
	for i in pts.size() - 1:
		var a := Vector3(pts[i][0], pts[i][1], 0)
		var b := Vector3(pts[i + 1][0], pts[i + 1][1], 0)
		# Ribs are shaded softer than they fold: at a distance a true crimp only sparkles.
		var up := Vector3(-(b.y - a.y) * 0.45, b.x - a.x, 0).normalized()
		var foot := Vector3(0, 0, z0)
		var head := Vector3(0, 0, z1)
		_quad(v, n, c, [a + foot, b + foot, b + head, a + head], [up, up, up, up], [low, low, high, high])
		if under:
			var t := Vector3(0, -0.002, 0)
			var dark := low * 0.62
			dark.a = 1.0
			_quad(v, n, c, [a + foot + t, b + foot + t, b + head + t, a + head + t], [-up, -up, -up, -up], [dark, dark, dark, dark])
		# The cut edge over the eave.
		var edge := low * 0.6
		edge.a = 1.0
		var drop := Vector3(0, -0.007, 0)
		_quad(v, n, c, [a + foot, b + foot, b + foot + drop, a + foot + drop], [Vector3.FORWARD, Vector3.FORWARD, Vector3.FORWARD, Vector3.FORWARD], [edge, edge, edge, edge])
	_emit(key, v, n, c)
	mk.pop()

## Cut letters `height` tall standing off the XY plane of `xf`, centred, one mesh each so they
## can sit a little off true. `slip` maps a letter's index to [degrees, drop].
func letters(key: String, xf: Transform3D, text: String, height: float, depth := 0.03, slip := {}, gap := 0.0) -> float:
	var font: Font = SystemFont.new()
	(font as SystemFont).font_names = PackedStringArray()
	font = ThemeDB.fallback_font
	var size := 64
	var px := height / (font.get_ascent(size) * 0.72)
	var x := 0.0
	var widths := []
	for ch in text:
		widths.append(font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x * px + gap)
		x += widths.back()
	var total := x
	x = -total * 0.5
	for i in text.length():
		var w: float = widths[i]
		if text[i] != " ":
			var tm := TextMesh.new()
			tm.font = font
			tm.font_size = size
			tm.pixel_size = px
			tm.depth = depth
			tm.curve_step = 2.0
			tm.text = text[i]
			tm.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			var tilt: Array = slip.get(i, [rng.randf_range(-0.8, 0.8), rng.randf_range(-0.004, 0.004)])
			var st := SurfaceTool.new()
			st.create_from(tm, 0)
			st.deindex()
			var flat := st.commit()
			flat.surface_set_name(0, key)
			mk.add_mesh(flat, xf * Transform3D(Basis(Vector3.BACK, deg_to_rad(tilt[0])), Vector3(x + w * 0.5, tilt[1], depth * 0.5)))
		x += w
	return total
