@tool
class_name ArchWallDetail
extends RefCounted
## Everything on a wall that is not its solid profile: surface styles (panel reveals, ribs,
## pilasters, plating), frames, mullions, door leaves, and seeded surface overlays (stains,
## cracks, patches, streaks). The overlays are the only seed-dependent geometry; the solid
## shape and its collision never depend on them.
##
## Slots written: surface, trim, glass, detail, accent, leaf and overlay_<kind>. Slots named
## detail and overlay_* are the fine geometry the builder puts in a distance-faded group.

const FRAME_W := 0.07
const FRAME_OUT := 0.015
const OVERLAY_OUT := 0.003

# ---------------------------------------------------------------- styles

## Style details over every full-height solid region of a flat wall.
static func styled(part: ArchPart, buf: ArchMeshBuf, regs: Array, ops: Array, h: float) -> void:
	var style: String = str(part.params.get("style", "plain"))
	if style == "plain":
		return
	var H: float = part.params.height
	var L: float = part.params.length
	var pitch: float = float(part.params.get("pitch", 0.0))
	for r in regs:
		if r[2] > 0.01 or r[3] < H - 0.01 or r[1] - r[0] < 0.4:
			continue
		var x0: float = r[0]
		var x1: float = r[1]
		for sgn in [1.0, -1.0]:
			var zf: float = sgn * h
			match style:
				"panelled":
					var pw := pitch if pitch > 0.0 else 1.2
					var n := maxi(1, roundi((x1 - x0) / pw))
					for i in range(1, n):
						var x := x0 + (x1 - x0) * i / n
						buf.box("detail", Vector3(x, H * 0.5, zf + sgn * 0.002), Vector3(0.025, H, 0.004), false)
					buf.box("detail", Vector3((x0 + x1) * 0.5, 0.1, zf + sgn * 0.004), Vector3(x1 - x0, 0.2, 0.008), false)
					buf.box("detail", Vector3((x0 + x1) * 0.5, 1.05, zf + sgn * 0.002), Vector3(x1 - x0, 0.03, 0.004), false)
				"ribbed":
					var rp := pitch if pitch > 0.0 else 0.3
					var n := maxi(1, floori((x1 - x0 - 0.1) / rp))
					for i in n:
						var x := x0 + 0.05 + rp * (i + 0.5)
						buf.box("detail", Vector3(x, H * 0.5, zf + sgn * 0.015), Vector3(rp * 0.4, H, 0.03), false)
				"pilastered":
					var pp := pitch if pitch > 0.0 else 2.4
					var n := maxi(1, floori((x1 - x0 - 0.5) / pp) + 1)
					for i in n:
						var x := x0 + 0.3 + (x1 - x0 - 0.6) * (i / float(maxi(1, n - 1))) if n > 1 else (x0 + x1) * 0.5
						buf.box("surface", Vector3(x, H * 0.5, zf + sgn * 0.05), Vector3(0.3, H, 0.1), false)
					buf.box("detail", Vector3((x0 + x1) * 0.5, 0.15, zf + sgn * 0.02), Vector3(x1 - x0, 0.3, 0.04), false)
				"plated":
					var pw := pitch if pitch > 0.0 else 1.2
					var n := maxi(1, roundi((x1 - x0) / pw))
					for i in range(1, n):
						var x := x0 + (x1 - x0) * i / n
						buf.box("detail", Vector3(x, H * 0.5, zf + sgn * 0.012), Vector3(0.1, H, 0.024), false)
						for by in [0.4, H * 0.5, H - 0.4]:
							buf.box("accent", Vector3(x, by, zf + sgn * 0.03), Vector3(0.05, 0.05, 0.012), false)
					buf.box("detail", Vector3((x0 + x1) * 0.5, 0.12, zf + sgn * 0.012), Vector3(x1 - x0, 0.24, 0.024), false)
					buf.box("detail", Vector3((x0 + x1) * 0.5, H - 0.12, zf + sgn * 0.012), Vector3(x1 - x0, 0.24, 0.024), false)

## Frame around an opening on both wall faces, standing proud of the wall plane. "heavy"
## is a deeper, wider steel frame (security and containment doors).
static func frame(buf: ArchMeshBuf, o: Dictionary, half_t: float) -> void:
	var heavy: bool = o.frame_style == "heavy"
	var fw := FRAME_W * (1.8 if heavy else 1.0)
	var fo := FRAME_OUT * (2.5 if heavy else 1.0)
	var slot := "accent" if heavy else "trim"
	var w: float = o.x1 - o.x0
	var jh: float = o.head - o.sill
	for sgn in [1.0, -1.0]:
		var zc: float = sgn * (half_t + fo * 0.5)
		var yc: float = (o.sill + o.head) * 0.5
		buf.box(slot, Vector3(o.x0 - fw * 0.5, yc, zc), Vector3(fw, jh, fo))
		buf.box(slot, Vector3(o.x1 + fw * 0.5, yc, zc), Vector3(fw, jh, fo))
		buf.box(slot, Vector3((o.x0 + o.x1) * 0.5, o.head + fw * 0.5, zc), Vector3(w + fw * 2.0, fw, fo))
		if o.sill > 0.0:
			buf.box(slot, Vector3((o.x0 + o.x1) * 0.5, o.sill - fw * 0.5, zc), Vector3(w + fw * 2.0, fw, fo))

static func mullions(buf: ArchMeshBuf, o: Dictionary) -> void:
	var n: int = o.mullions
	for i in range(1, n + 1):
		var x: float = lerpf(o.x0, o.x1, i / float(n + 1))
		buf.box("trim", Vector3(x, (o.sill + o.head) * 0.5, 0.0), Vector3(0.04, o.head - o.sill, 0.06))

# ---------------------------------------------------------------- door leaves

## A procedural leaf in the opening. Leaves have no collision: the doorway stays passable,
## so a leaf is drawn open (ajar), slid aside or rolled up.
static func leaf(part: ArchPart, buf: ArchMeshBuf, o: Dictionary, h: float) -> void:
	var w: float = o.x1 - o.x0
	var top: float = o.head - 0.02
	var bot: float = o.sill + 0.01
	match o.leaf_style:
		"swing":
			_swing(buf, o.x0, w, bot, top, 0.045, o.ajar, "leaf", false)
		"double":
			_swing(buf, o.x0, w * 0.5, bot, top, 0.045, o.ajar, "leaf", false)
			_swing(buf, o.x1, -w * 0.5, bot, top, 0.045, o.ajar, "leaf", false)
		"security":
			_swing(buf, o.x0, w, bot, top, 0.11, o.ajar, "leaf", false)
		"containment":
			_swing(buf, o.x0, w, bot, top, 0.14, o.ajar, "leaf", true)
		"sliding":
			var shift: float = w * clampf(o.open, 0.0, 1.0)
			var zc: float = h + 0.06
			buf.box("leaf", Vector3(o.x0 + w * 0.5 - shift, (bot + top) * 0.5, zc), Vector3(w, top - bot, 0.04))
			buf.box("trim", Vector3(o.x0 + w * 0.5 - shift * 0.5, top + 0.1, zc), Vector3(w * 2.0 - 0.0, 0.05, 0.08))
			buf.box("trim", Vector3(o.x0 + w * 0.5, bot - 0.005, zc), Vector3(w * 2.0, 0.015, 0.05))
		"roller":
			var open: float = clampf(o.open, 0.0, 1.0)
			var housing := 0.34
			buf.box("trim", Vector3(o.x0 + w * 0.5, o.head + housing * 0.5 - 0.02, h + 0.14), Vector3(w + 0.3, housing, 0.28))
			for sx in [o.x0 - 0.08, o.x1 + 0.08]:
				buf.box("trim", Vector3(sx, (o.head + o.sill) * 0.5, h + 0.05), Vector3(0.1, o.head - o.sill, 0.1))
			var drop: float = (top - bot) * (1.0 - open)
			if drop > 0.05:
				var slats := maxi(1, roundi(drop / 0.1))
				for i in slats:
					buf.box("leaf", Vector3(o.x0 + w * 0.5, top - (i + 0.5) * drop / slats, h + 0.05), Vector3(w, drop / slats - 0.012, 0.03), false)

static func _swing(buf: ArchMeshBuf, hinge_x: float, w: float, bot: float, top: float, th: float, ajar: float, slot: String, glazed: bool) -> void:
	var a := deg_to_rad(ajar)
	var sgn := 1.0 if w >= 0.0 else -1.0
	var d := Vector2(cos(a) * sgn, sin(a))
	var n := Vector2(-d.y, d.x) * sgn
	var hinge := Vector2(hinge_x, 0.0)
	var span := absf(w)
	var poly := PackedVector2Array([hinge + n * (th * 0.5), hinge + d * span + n * (th * 0.5), hinge + d * span - n * (th * 0.5), hinge - n * (th * 0.5)])
	buf.prism(slot, slot, poly, bot, top, true)
	var mid := hinge + d * span * 0.88
	buf.box_yaw("trim", Vector3(mid.x, (bot + top) * 0.46, mid.y), Vector3(0.1, 0.03, th + 0.06), -rad_to_deg(atan2(d.y, d.x)))
	if glazed:
		var c := hinge + d * span * 0.5
		var gy := top - 0.55
		for s2 in [1.0, -1.0]:
			var off: Vector2 = n * (th * 0.5 + 0.002) * s2
			var p0: Vector2 = c - d * 0.17 + off
			var p1: Vector2 = c + d * 0.17 + off
			buf.quad("glass", Vector3(p0.x, gy - 0.2, p0.y), Vector3(p1.x, gy - 0.2, p1.y), Vector3(p1.x, gy + 0.2, p1.y), Vector3(p0.x, gy + 0.2, p0.y), Vector3(n.x * s2, 0, n.y * s2))
		var strip := hinge + d * span * 0.5
		buf.box_yaw("accent", Vector3(strip.x, bot + 0.3, strip.y), Vector3(span * 0.9, 0.12, th + 0.012), -rad_to_deg(atan2(d.y, d.x)))

# ---------------------------------------------------------------- overlays

## Seeded surface overlays on flat wall faces: [x0, x1, y0, y1] rectangles on both sides.
## Which kinds and how many come from the part's finish row; the same wall with another
## finish is the same solid with other patches.
static func overlays(part: ArchPart, buf: ArchMeshBuf, rects: Array, half_t: float) -> void:
	var row := part.finish_row()
	var kinds: Array = row.get("overlays", [])
	if kinds.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([part.seed, "overlay", part.def.id])
	for r in rects:
		var area: float = (r[1] - r[0]) * (r[3] - r[2])
		if area < 0.5:
			continue
		for sgn in [1.0, -1.0]:
			for ov: Dictionary in kinds:
				var n := roundi(float(ov.get("count", 1)) * area / 6.0)
				if n == 0 and rng.randf() < float(ov.get("count", 1)) * area / 6.0:
					n = 1
				for i in n:
					_blob(buf, rng, String(ov.kind), r, sgn, half_t, i, ov)

static func _blob(buf: ArchMeshBuf, rng: RandomNumberGenerator, kind: String, r: Array, sgn: float, half_t: float, idx: int, ov: Dictionary) -> void:
	var slot := "overlay_" + kind
	var z: float = sgn * (half_t + OVERLAY_OUT + 0.0006 * (idx % 4))
	var n := Vector3(0, 0, sgn)
	var x0: float = r[0]
	var x1: float = r[1]
	var y0: float = r[2]
	var y1: float = r[3]
	match kind:
		"stain":
			var rx := rng.randf_range(0.2, 0.7)
			var ry := rng.randf_range(0.15, 0.5)
			var cx := rng.randf_range(x0 + rx, maxf(x0 + rx, x1 - rx))
			var cy: float = y1 - ry * rng.randf_range(0.0, 0.6) if rng.randf() < float(ov.get("high", 0.5)) else y0 + ry * rng.randf_range(0.0, 0.6) + 0.1
			cy = clampf(cy, y0 + 0.05, y1 - 0.05)
			var pts: Array = []
			for k in 9:
				var a := TAU * k / 9.0
				var j := rng.randf_range(0.7, 1.15)
				pts.append(Vector3(clampf(cx + cos(a) * rx * j, x0, x1), clampf(cy + sin(a) * ry * j, y0, y1), z))
			buf.fan(slot, Vector3(cx, cy, z), pts, n)
		"patch":
			var w := rng.randf_range(0.35, 0.9)
			var hh := rng.randf_range(0.3, 0.8)
			var cx := rng.randf_range(x0 + w * 0.5, maxf(x0 + w * 0.5, x1 - w * 0.5))
			var cy := rng.randf_range(y0 + hh * 0.5, maxf(y0 + hh * 0.5, y1 - hh * 0.5))
			buf.quad(slot, Vector3(cx - w * 0.5, cy - hh * 0.5, z), Vector3(cx + w * 0.5, cy - hh * 0.5, z), Vector3(cx + w * 0.5, cy + hh * 0.5, z), Vector3(cx - w * 0.5, cy + hh * 0.5, z), n)
		"crack":
			var x := rng.randf_range(x0 + 0.2, maxf(x0 + 0.2, x1 - 0.2))
			var y := rng.randf_range(y0 + (y1 - y0) * 0.5, y1 - 0.05)
			var segs := rng.randi_range(4, 8)
			var prev := Vector2(x, y)
			for k in segs:
				var nx := clampf(prev.x + rng.randf_range(-0.18, 0.18), x0 + 0.02, x1 - 0.02)
				var ny := prev.y - rng.randf_range(0.12, 0.32)
				if ny < y0 + 0.02:
					break
				var wd := 0.012 * (1.0 - k / float(segs + 1))
				buf.quad(slot, Vector3(prev.x - wd, prev.y, z), Vector3(prev.x + wd, prev.y, z), Vector3(nx + wd, ny, z), Vector3(nx - wd, ny, z), n)
				prev = Vector2(nx, ny)
		"streak":
			var w := rng.randf_range(0.06, 0.18)
			var hh := rng.randf_range(0.5, 1.6)
			var cx := rng.randf_range(x0 + w, maxf(x0 + w, x1 - w))
			var top := y1 - rng.randf_range(0.0, 0.1)
			buf.tri(slot, Vector3(cx - w * 0.5, top, z), Vector3(cx + w * 0.5, top, z), Vector3(cx, maxf(y0 + 0.02, top - hh), z), n)
