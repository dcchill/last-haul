@tool
class_name ModFixture
extends RefCounted
## Wall fixtures: signs lettered from data, ventilation grilles, cable trays and
## emergency equipment. Wall pieces have their back at z = 0 and their origin on the
## bottom edge; `mount` in the data is the height to hang that edge at. Parameters in
## docs/modular_props.md.

## 3 x 5 letters, one octal digit per row from the top (4 left, 2 middle, 1 right).
const FONT := {
	"A": "25755", "B": "65656", "C": "34443", "D": "65556", "E": "74647", "F": "74644", "G": "34553", "H": "55755",
	"I": "72227", "J": "11152", "K": "55655", "L": "44447", "M": "57755", "N": "65555", "O": "25552", "P": "65644",
	"Q": "25563", "R": "65655", "S": "34216", "T": "72222", "U": "55557", "V": "55522", "W": "55775", "X": "55255",
	"Y": "55222", "Z": "71247", "0": "75557", "1": "26227", "2": "61247", "3": "61216", "4": "55711", "5": "74616",
	"6": "34757", "7": "71222", "8": "75757", "9": "75716", "-": "00700", ".": "00002", "/": "11244", " ": "00000",
}

static func build(k: ModKit) -> void:
	match k.s("type", "sign"):
		"sign": _sign(k)
		"grille": _grille(k)
		"tray": _tray(k)
		"extinguisher": _extinguisher(k)
		"fire_station": _fire_station(k)
		"hose_reel": _hose_reel(k)
		"eyewash": _eyewash(k)
		"callpoint": _callpoint(k)
		var other: push_error("ModFixture: unknown type %s" % other)

# ------------------------------------------------------------------ lettering

## Pixel size at which `lines` fit a w x h area.
static func _fit(lines: Array, w: float, h: float) -> float:
	var longest := 1
	for line: String in lines:
		longest = maxi(longest, line.length())
	return minf(w / (longest * 4 - 1), h / (lines.size() * 7 - 2))

## Letters `lines` centred on `c`, facing +Z. A share `lost` of the strokes is gone.
static func text(k: ModKit, mat: String, lines: Array, c: Vector3, w: float, h: float, lost := 0.0) -> void:
	if lines.is_empty():
		return
	var px := _fit(lines, w, h)
	var top := c.y + px * (lines.size() * 7 - 2) * 0.5
	for j in lines.size():
		var line := String(lines[j]).to_upper()
		var x := c.x - px * (line.length() * 4 - 1) * 0.5
		for i in line.length():
			var glyph: String = FONT.get(line[i], "00000")
			for row in 5:
				var bits := glyph.substr(row, 1).to_int()
				var from := -1
				for bit in 4:
					var on := bit < 3 and (bits & (4 >> bit)) != 0
					if on and from < 0:
						from = bit
					elif not on and from >= 0:
						if k.rng.randf() >= lost:
							var x0 := x + (i * 4 + from) * px
							var x1 := x + (i * 4 + bit) * px
							var y1 := top - (j * 7 + row) * px
							k.mk.quad(mat, Vector3(x0, y1 - px, c.z), Vector3(x1, y1 - px, c.z), Vector3(x1, y1, c.z), Vector3(x0, y1, c.z), Vector3.BACK)
						from = -1

static func _arrow(k: ModKit, mat: String, c: Vector3, size: float, dir: float) -> void:
	var s := size * 0.5
	k.mk.poly(mat, [c + Vector3(dir * s, 0, 0), c + Vector3(0, s * 0.8, 0), c + Vector3(0, -s * 0.8, 0)], Vector3.BACK)
	k.mk.quad(mat, c + Vector3(-dir * s, -s * 0.26, 0), c + Vector3(0, -s * 0.26, 0), c + Vector3(0, s * 0.26, 0), c + Vector3(-dir * s, s * 0.26, 0), Vector3.BACK)

# ------------------------------------------------------------------ condition marks

## Growth creeping across a wall piece from one lower corner.
static func _creep(k: ModKit, w: float, h: float, z: float) -> void:
	if k.condition != "contaminated":
		return
	var side := -1.0 if k.rng.randf() < 0.5 else 1.0
	var size := clampf(minf(w, h) * 0.09, 0.012, 0.045)
	for i in 11:
		var t := pow(i / 11.0, 1.4)
		var r := size * lerpf(1.2, 0.45, t)
		var at := Vector3(side * (w * 0.5 - r - t * w * 0.5 * k.rng.randf()), r + t * maxf(h - r * 2.0, 0.0) * k.rng.randf(), z + r * 0.2)
		k.mk.sphere("growth" if i % 3 else "vegetation_dark", at, Vector3(r, r * 0.8, r * 0.5), 0)
		if i % 4 == 1:
			k.mk.sphere("bio_glow", at + Vector3(0, 0, r * 0.55), Vector3.ONE * r * 0.22, 0)

## Corner rust and a few blemishes on a flat face, kept small so lettering stays legible.
static func _blemish(k: ModKit, w: float, h: float, z: float) -> void:
	if k.condition == "clean":
		return
	var mat: String = {"worn": "rust", "damaged": "scorch", "abandoned": "stain", "contaminated": "vegetation_dark"}[k.condition]
	var r := clampf(minf(w, h) * 0.07, 0.006, 0.035)
	var spots := [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(0.3, -1), Vector2(1, 0.2)]
	var n: int = {"worn": 3, "damaged": 4, "abandoned": 5, "contaminated": 4}[k.condition]
	for i in n:
		var p: Vector2 = spots[i]
		k.blotch(mat, Vector3(p.x * (w * 0.5 - r * 1.6), h * 0.5 + p.y * (h * 0.5 - r * 1.6), z + 0.0014 + i * 0.0011), Vector3.BACK, r * k.rng.randf_range(0.7, 1.3))

# ------------------------------------------------------------------ signs

static func _sign(k: ModKit) -> void:
	var w := k.f("w", 0.6)
	var h := k.f("h", 0.4)
	var lit := k.s("style", "plate") == "lightbox"
	var d := 0.09 if lit else 0.014
	var plate := k.s("plate_mat", "metal_white")
	var ink := k.s("ink", "warning_stripe")
	var lines: Array = k.p.get("lines", [])
	var broken := k.condition == "damaged"
	if broken:
		# Hanging from one screw: swung about the middle, lifted so it stays above the origin.
		var tilt := deg_to_rad(11.0)
		var low := h * 0.5 * cos(tilt) + w * 0.5 * sin(tilt)
		k.mk.push_at(Vector3(0, low, 0), Vector3(0, 0, -11.0))
		k.mk.push_at(Vector3(0, -h * 0.5, 0))
	k.box(plate, Vector3(0, h * 0.5, d * 0.5), Vector3(w, h, d), 0.004)
	var z := d + ModKit.LIFT
	if lit:
		k.span("steel_dark", Vector3(-w * 0.5 + 0.015, 0.015, d), Vector3(w * 0.5 - 0.015, h - 0.015, d + 0.002))
		ink = k.s("ink", "light_green")
		z = d + 0.0045
	var header := k.s("header", "")
	var body_top := h - 0.03
	if header != "":
		var hh := h * 0.28
		k.span(k.s("header_mat", "paint_red"), Vector3(-w * 0.5 + 0.015, h - 0.015 - hh, d), Vector3(w * 0.5 - 0.015, h - 0.015, d + 0.002))
		text(k, "paint_white", [header], Vector3(0, h - 0.015 - hh * 0.5, d + 0.0045), w * 0.84, hh * 0.64)
		body_top = h - 0.02 - hh
	var symbol := k.s("symbol", "none")
	var left := -w * 0.5 + 0.035
	var right := w * 0.5 - 0.035
	var mid_y := (body_top + 0.03) * 0.5
	var room := body_top - 0.03
	if symbol in ["hazard", "bio", "cross"]:
		var size := minf(room * 0.8, w * 0.24)
		k.mark(symbol, Vector3(left + size * 0.6, mid_y, d), size)
		left += size * 1.4
	elif symbol in ["arrow_left", "arrow_right"]:
		var size := minf(room * 0.55, w * 0.18)
		var dir := -1.0 if symbol == "arrow_left" else 1.0
		var x := left + size * 0.5 if dir < 0.0 else right - size * 0.5
		_arrow(k, ink, Vector3(x, mid_y, z), size, dir)
		if dir < 0.0:
			left += size * 1.3
		else:
			right -= size * 1.3
	text(k, ink, lines, Vector3((left + right) * 0.5, mid_y, z), right - left, room * 0.86, 0.22 if broken else (0.05 if k.condition == "worn" else 0.0))
	for x in [-w * 0.5 + 0.016, w * 0.5 - 0.016]:
		for y in [0.016, h - 0.016]:
			if not (broken and (x > 0.0 or y < h * 0.5)):
				k.mk.cyl("steel", Vector3(x, y, d + 0.003), 0.006, 0.005, 6, Vector3.BACK)
	_blemish(k, w, h, d + 0.004)
	if broken:
		k.mk.pop()
		k.mk.pop()
	_creep(k, w, h, d)
	if k.condition == "abandoned":
		# A notice taped over one corner.
		k.box("paper", Vector3(w * 0.22, h * 0.34, d + 0.0105), Vector3(minf(w * 0.34, 0.2), minf(h * 0.5, 0.26), 0.002), 0.0, Vector3(0, 0, -7))

# ------------------------------------------------------------------ ventilation

static func _grille(k: ModKit) -> void:
	var w := k.f("w", 0.6)
	var h := k.f("h", 0.4)
	var d := k.f("d", 0.045)
	var style := k.s("style", "louvre")
	var mat := k.s("mat", "metal_white")
	var rim := 0.035
	if style == "hood":
		# A boxed duct end standing out from the wall; the grille closes its mouth.
		for x in [-1.0, 1.0]:
			k.span("metal_galv", Vector3(minf(x * w * 0.5, x * (w * 0.5 - 0.02)), 0, 0), Vector3(maxf(x * w * 0.5, x * (w * 0.5 - 0.02)), h, d - 0.025), 0.004)
		for y in [0.0, h - 0.02]:
			k.span("metal_galv", Vector3(-w * 0.5 + 0.022, y, 0), Vector3(w * 0.5 - 0.022, y + 0.02, d - 0.025))
		k.col(Vector3(0, h * 0.5, d * 0.5), Vector3(w, h, d))
	k.span("scorch", Vector3(-w * 0.5 + 0.02, 0.02, 0.002), Vector3(w * 0.5 - 0.02, h - 0.02, 0.006))
	var gone := k.condition == "abandoned"
	var loose := k.condition == "damaged"
	if gone:
		# The cover is off: two screws and the bare duct.
		for x in [-w * 0.5 + 0.018, w * 0.5 - 0.018]:
			k.mk.cyl("steel", Vector3(x, h - 0.018, 0.012), 0.007, 0.014, 6, Vector3.BACK)
		for y in [rim * 0.4, h - rim * 0.4]:
			k.box(mat, Vector3(0, y, 0.012), Vector3(w, rim * 0.8, 0.012))
	else:
		if loose:
			# Sprung at the top: hanging forward off its lower edge.
			k.mk.push_at(Vector3(0, 0.012, d - 0.01), Vector3(27, 0, 0))
			k.mk.push_at(Vector3(0, -0.012, -(d - 0.01)))
		var z := d - 0.01
		for y in [rim * 0.5, h - rim * 0.5]:
			k.box(mat, Vector3(0, y, z), Vector3(w, rim, 0.02), 0.004)
		for x in [-1.0, 1.0]:
			k.box(mat, Vector3(x * (w - rim) * 0.5, h * 0.5, z), Vector3(rim, h - rim * 2.0, 0.02), 0.004)
		var inner_w := w - rim * 2.0
		var inner_h := h - rim * 2.0
		match style:
			"mesh":
				for i in range(1, int(inner_w / 0.045)):
					k.box(mat, Vector3(-inner_w * 0.5 + i * inner_w / int(inner_w / 0.045), h * 0.5, z), Vector3(0.007, inner_h, 0.006))
				for i in range(1, int(inner_h / 0.045)):
					k.box(mat, Vector3(0, rim + i * inner_h / int(inner_h / 0.045), z + 0.006), Vector3(inner_w, 0.007, 0.006))
			_:
				var n := maxi(int(inner_h / 0.05), 3)
				for i in n:
					if loose and i % 3 == 1:
						continue
					k.box(mat, Vector3(0, rim + inner_h * (i + 0.5) / n, z), Vector3(inner_w, inner_h / n * 0.62, 0.006), 0.0, Vector3(32, 0, 0))
		k.weather(Vector3(0, rim * 0.5, d + 0.001), Vector3.BACK, Vector2(w * 0.45, rim * 0.9))
		if loose:
			k.mk.pop()
			k.mk.pop()
	if k.condition in ["worn", "abandoned", "damaged"]:
		for i in 4:
			var r := minf(w, h) * 0.07
			k.blotch("stain", Vector3(k.rng.randf_range(-w * 0.35, w * 0.35), r * 2.0 + i * 0.012, 0.0068 + i * 0.0009), Vector3.BACK, r, 2.0)
	if k.condition == "contaminated":
		# Whatever is in the ducts is coming out.
		for i in 16:
			var r := minf(w, h) * k.rng.randf_range(0.05, 0.11)
			var at := Vector3(k.rng.randf_range(-w * 0.32, w * 0.32), r + pow(k.rng.randf(), 1.8) * (h * 0.7 - r), d - 0.012 + k.rng.randf() * 0.015)
			k.mk.sphere("growth" if i % 4 else "vegetation_dark", at, Vector3(r, r * 0.85, r * 0.55), 0)
			if i % 5 == 2:
				k.mk.sphere("bio_glow", at + Vector3(0, 0, r * 0.6), Vector3.ONE * r * 0.22, 0)

# ------------------------------------------------------------------ cable trays

## A 2 m length that tiles end to end, or a floor-to-ceiling riser (`vertical`).
static func _tray(k: ModKit) -> void:
	var vertical := k.f("vertical", 0.0) > 0.0
	var length := k.f("h", 3.0) if vertical else k.f("w", 2.0)
	var width := k.f("w", 0.35) if vertical else k.f("h", 0.16)
	var d := k.f("d", 0.24)
	var style := k.s("style", "ladder")
	var mat := k.s("mat", "metal_galv")
	# Drawn along +X with the tray's width up +Y; a riser is the same, stood on end.
	if vertical:
		k.mk.push_at(Vector3(width * 0.5, length * 0.5, 0), Vector3(0, 0, 90))
	else:
		k.mk.push_at(Vector3.ZERO)
	var broken := k.condition == "damaged"
	var half := length * 0.5
	for x in [-half + 0.2, 0.0, half - 0.2]:
		k.span("steel_dark", Vector3(x - 0.015, width * 0.5 - 0.03, 0), Vector3(x + 0.015, width * 0.5 + 0.03, 0.03))
	var sections := [[-half, 0.0, false], [0.0, half, broken and not vertical]]
	for part: Array in sections:
		var x0: float = part[0]
		var x1: float = part[1]
		var sag: bool = part[2]
		if sag:
			# The outer half has torn off its bracket and droops from the joint.
			k.mk.push_at(Vector3(x0, 0, 0), Vector3(0, 0, -9))
			k.mk.push_at(Vector3(-x0, 0, 0))
		match style:
			"trunking":
				k.span(mat, Vector3(x0, 0.002, 0.03), Vector3(x1 - 0.003, width - 0.002, minf(d, 0.11)), 0.006)
				if k.condition in ["clean", "worn"] or (k.condition == "contaminated" and x0 < 0.0):
					k.span(k.s("lid_mat", "metal_grey"), Vector3(x0 + 0.004, 0.012, minf(d, 0.11) + 0.002), Vector3(x1 - 0.007, width - 0.012, minf(d, 0.11) + 0.012), 0.003)
				else:
					# Cover off: the wiring shows.
					for i in 5:
						var y := width * (0.18 + i * 0.16)
						k.mk.tube(["rubber", "plastic_blue", "rubber", "plastic_yellow", "plastic_red"][i], Vector3(x0 + 0.01, y, minf(d, 0.11) + 0.008), Vector3(x1 - 0.01, y + k.rng.randf_range(-0.02, 0.02), minf(d, 0.11) + 0.008), 0.008, 0.008, 5)
			_:
				for y in [0.008, width - 0.008]:
					if style == "wire":
						for z in [0.06, d - 0.008]:
							k.mk.tube(mat, Vector3(x0, y, z), Vector3(x1 - 0.003, y, z), 0.006, 0.006, 4)
					else:
						k.span(mat, Vector3(x0, y - 0.008, 0.032), Vector3(x1 - 0.003, y + 0.008, d), 0.003)
				var step := 0.09 if style == "wire" else 0.25
				var n := int((x1 - x0) / step)
				for i in n:
					var x := x0 + (x1 - x0) * (i + 0.5) / n
					k.box(mat, Vector3(x, width * 0.5, 0.044), Vector3(0.008 if style == "wire" else 0.035, width - 0.018, 0.008))
				var colors := ["rubber", "rubber", "plastic_blue", "plastic_grey", "plastic_yellow", "rubber"]
				var count := int(k.f("cables", 5))
				for i in count:
					if k.condition == "abandoned" and i % 2 == 1:
						continue
					var y := 0.028 + (width - 0.056) * (i + 0.5) / count
					var r := minf((width - 0.05) / count * 0.42, 0.016) * (1.0 if i % 3 else 0.75)
					var z := 0.05 + r + (i % 2) * 0.006
					var wob := k.rng.randf_range(-0.012, 0.012)
					var m := Vector3((x0 + x1) * 0.5, y + wob, z)
					k.mk.tube(colors[i % colors.size()], Vector3(x0 + 0.004, y, z), m, r, r, 5, false)
					k.mk.tube(colors[i % colors.size()], m, Vector3(x1 - 0.006, y, z), r, r, 5, false)
		if sag:
			k.mk.pop()
			k.mk.pop()
	if k.condition in ["damaged", "abandoned"]:
		# Cut cables hanging out of the run.
		for i in 3:
			var x := -half * 0.45 + i * half * 0.34
			var drop := k.rng.randf_range(0.12, 0.34)
			var a := Vector3(x, width * 0.35, d - 0.03)
			var b := a + Vector3(drop * 0.25, -drop * 0.8, 0.03)
			if vertical:
				a = Vector3(x, width * 0.5, d - 0.03)
				b = a + Vector3(-drop * 0.8, -drop * 0.25, 0.03)
			k.mk.tube("rubber" if i != 1 else "plastic_red", a, b, 0.009, 0.009, 5)
			k.mk.tube("brass", b, b + (b - a).normalized() * 0.02, 0.004, 0.002, 4)
	for i in 3:
		k.weather(Vector3(-half + length * (i + 0.5) / 3.0, width - 0.008, d + 0.001), Vector3.BACK, Vector2(length * 0.15, 0.035))
	k.mk.pop()
	var w_box := width if vertical else length
	var h_box := length if vertical else width
	if k.condition == "contaminated":
		_creep(k, w_box, h_box, d - 0.04)

# ------------------------------------------------------------------ fire and emergency

static func _extinguisher(k: ModKit) -> void:
	var w := k.f("w", 0.24)
	var h := k.f("h", 0.62)
	var co2 := k.s("agent", "powder") == "co2"
	k.span("steel_dark", Vector3(-0.04, h * 0.18, 0), Vector3(0.04, h * 0.82, 0.014))
	k.span("steel_dark", Vector3(-0.07, h * 0.04, 0), Vector3(0.07, h * 0.04 + 0.016, 0.1))
	# Taken from the bracket on an abandoned floor; the plate behind stays.
	k.box("paint_red", Vector3(0, h - 0.07, 0.006), Vector3(w * 0.85, 0.12, 0.01))
	ModFixture.text(k, "paint_white", ["CO2" if co2 else "FIRE"], Vector3(0, h - 0.07, 0.0135), w * 0.68, 0.075)
	if k.condition != "abandoned":
		k.extinguisher(Vector3(0, h * 0.04 + 0.018, 0.1), h * 0.72, co2, k.condition == "damaged")
		k.box("steel_dark", Vector3(0, h * 0.5, 0.098), Vector3(0.17, 0.018, 0.17), 0.004)
	k.col(Vector3(0, h * 0.42, 0.09), Vector3(w, h * 0.76, 0.18))
	_blemish(k, w * 0.85, h, 0.0145)
	_creep(k, w, h, 0.015)

static func _fire_station(k: ModKit) -> void:
	var w := k.f("w", 0.7)
	var h := k.f("h", 1.4)
	var d := k.f("d", 0.34)
	k.span("steel_dark", Vector3(-w * 0.5, 0, -d * 0.5), Vector3(w * 0.5, 0.045, d * 0.5), 0.008)
	k.box("metal_red", Vector3(0, h * 0.5, -d * 0.5 + 0.03), Vector3(0.07, h - 0.05, 0.04), 0.006)
	k.box("paint_red", Vector3(0, h - 0.13, -d * 0.5 + 0.062), Vector3(w * 0.9, 0.26, 0.016), 0.004)
	ModFixture.text(k, "paint_white", ["FIRE", "POINT"], Vector3(0, h - 0.13, -d * 0.5 + 0.0725), w * 0.72, 0.19)
	var fallen := k.condition in ["damaged", "abandoned"]
	k.extinguisher(Vector3(-w * 0.22, 0.047, 0.01), 0.58, false, k.condition == "damaged")
	if not fallen:
		k.extinguisher(Vector3(w * 0.22, 0.047, 0.01), 0.52, true, false)
	elif k.condition == "damaged":
		k.mk.tube("metal_black", Vector3(w * 0.05, 0.12, d * 0.5 + 0.12), Vector3(w * 0.52, 0.12, d * 0.5 + 0.2), 0.075, 0.075, 10)
	k.col(Vector3(0, 0.35, 0), Vector3(w, 0.7, d))
	k.col(Vector3(0, h * 0.75, -d * 0.5 + 0.04), Vector3(w * 0.9, h * 0.5, 0.08))
	k.ground_dressing(w, d)

static func _hose_reel(k: ModKit) -> void:
	var w := k.f("w", 0.7)
	var h := k.f("h", 0.75)
	var r := minf(w, h - 0.06) * 0.46
	var c := Vector3(0, h * 0.5, 0)
	k.span("metal_red", Vector3(-w * 0.5, h * 0.5 - 0.05, 0), Vector3(w * 0.5, h * 0.5 + 0.05, 0.025), 0.006)
	k.mk.cyl("metal_red", c + Vector3(0, 0, 0.035), r, 0.016, 18, Vector3.BACK)
	var slack := k.condition in ["damaged", "abandoned"]
	var turns := 2 if slack else 4
	for t in turns:
		var radius := r * (0.88 - t * 0.17)
		var z := 0.065 + (t % 2) * 0.012
		for i in 18:
			var a := TAU * i / 18.0
			var b := TAU * (i + 1) / 18.0
			k.mk.tube("canvas" if k.s("hose", "") == "canvas" else "rubber", c + Vector3(cos(a) * radius, sin(a) * radius, z), c + Vector3(cos(b) * radius, sin(b) * radius, z), 0.022, 0.022, 5, false)
	for i in 3:
		k.box("metal_red", c + Vector3(0, 0, 0.1 + i * 0.001), Vector3(r * 1.9, 0.035, 0.008), 0.0, Vector3(0, 0, i * 60.0 + 14.0))
	k.mk.cyl("brass", c + Vector3(0, 0, 0.12), 0.05, 0.04, 10, Vector3.BACK)
	var from := c + Vector3(r * 0.86, 0, 0.07)
	var to := Vector3(r * 0.95, 0.04 if slack else h * 0.2, 0.09)
	k.mk.tube("rubber", from, to, 0.022, 0.022, 6)
	k.mk.tube("brass", to, to + Vector3(0, -0.035, 0.07), 0.026, 0.012, 8)
	if slack:
		for i in 5:
			k.mk.tube("rubber", Vector3(r * 0.95 - i * r * 0.4, 0.03 + (i % 2) * 0.03, 0.1), Vector3(r * 0.95 - (i + 1) * r * 0.4, 0.03 + ((i + 1) % 2) * 0.03, 0.12), 0.022, 0.022, 5)
	k.col(Vector3(0, h * 0.5, 0.07), Vector3(w, h, 0.14))
	k.weather(Vector3(-w * 0.34, h * 0.5, 0.027), Vector3.BACK, Vector2(w * 0.13, 0.045))
	_blemish(k, w * 0.7, h, 0.127)
	_creep(k, w, h, 0.1)

static func _eyewash(k: ModKit) -> void:
	var w := k.f("w", 0.5)
	var h := k.f("h", 0.72)
	var dry := k.condition in ["damaged", "abandoned"]
	k.span("plastic_green", Vector3(-w * 0.47, h - 0.2, 0), Vector3(w * 0.47, h, 0.016), 0.004)
	text(k, "paint_white", ["EYE", "WASH"], Vector3(0, h - 0.1, 0.0195), w * 0.72, 0.15)
	k.mk.tube("metal_galv", Vector3(0, h * 0.62, 0.035), Vector3(0, 0.02, 0.035), 0.018, 0.018, 8)
	k.mk.tube("metal_galv", Vector3(0, 0.26, 0.035), Vector3(0, 0.26, 0.2), 0.018, 0.018, 8)
	# A shallow bowl: a floor and a rim.
	k.mk.tube("metal_yellow", Vector3(0, 0.27, 0.22), Vector3(0, 0.33, 0.22), 0.09, w * 0.36, 14)
	k.mk.cyl("puddle" if not dry else "rust", Vector3(0, 0.3335, 0.22), w * 0.31, 0.003, 14)
	for x in [-0.06, 0.06]:
		var tip := Vector3(x, 0.405, 0.22)
		k.mk.tube("metal_galv", Vector3(x, 0.335, 0.22), tip, 0.012, 0.012, 6)
		if not (k.condition == "damaged" and x > 0.0):
			k.mk.cyl("plastic_green", tip + Vector3(0, 0.014, 0), 0.026, 0.026, 8)
	k.box("plastic_yellow", Vector3(w * 0.43, 0.33, 0.22), Vector3(0.035, 0.09, 0.12), 0.01, Vector3(0, 0, -25.0 if dry else 0.0))
	k.col(Vector3(0, 0.33, 0.2), Vector3(w, 0.12, 0.38))
	_blemish(k, w * 0.68, h, 0.021)
	_creep(k, w * 0.8, h * 0.5, 0.05)

static func _callpoint(k: ModKit) -> void:
	var w := k.f("w", 0.12)
	var h := k.f("h", 0.12)
	var d := 0.05
	k.box("medical_red", Vector3(0, h * 0.5, d * 0.5), Vector3(w, h, d), 0.008)
	if k.condition == "damaged":
		k.box("steel_dark", Vector3(0, h * 0.42, d + 0.002), Vector3(w * 0.66, h * 0.52, 0.003))
		for i in 3:
			k.box("glass", Vector3(-w * 0.2 + i * w * 0.2, h * 0.24, d + 0.005 + i * 0.001), Vector3(w * 0.14, h * 0.1, 0.002), 0.0, Vector3(0, 0, i * 40.0))
	else:
		k.box("paper", Vector3(0, h * 0.42, d + 0.002), Vector3(w * 0.66, h * 0.52, 0.003))
		k.mk.cyl("warning_stripe", Vector3(0, h * 0.42, d + 0.0058), w * 0.1, 0.004, 8, Vector3.BACK)
	text(k, "paint_white", ["FIRE"], Vector3(0, h * 0.84, d + 0.003), w * 0.7, h * 0.17)
	_blemish(k, w, h, d + 0.006)
	_creep(k, w, h, d)
