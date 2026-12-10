extends Control
## Host analysis scan. Cosmetic only: the picture follows the infection stage data
## (Infection.stage_index and is_critical) and changes nothing.

## Silhouette, right half, in a 100x300 space centred on x = 0. Mirrored for the left.
const HALF := [Vector2(0, 0), Vector2(13, 3), Vector2(19, 18), Vector2(17, 38), Vector2(10, 50), Vector2(11, 60),
	Vector2(32, 68), Vector2(44, 92), Vector2(54, 140), Vector2(65, 176), Vector2(55, 184), Vector2(43, 158),
	Vector2(30, 112), Vector2(24, 150), Vector2(29, 182), Vector2(22, 226), Vector2(18, 282), Vector2(26, 298),
	Vector2(8, 298), Vector2(9, 240), Vector2(0, 196)]
## Pathways from the core, and where abnormalities show once the infection is high.
const PATHS := [
	[Vector2(0, 80), Vector2(0, 34), Vector2(0, 16)],
	[Vector2(0, 80), Vector2(20, 78), Vector2(38, 100), Vector2(47, 140), Vector2(56, 174)],
	[Vector2(0, 80), Vector2(-20, 78), Vector2(-38, 100), Vector2(-47, 140), Vector2(-56, 174)],
	[Vector2(0, 80), Vector2(0, 150), Vector2(14, 200), Vector2(14, 286)],
	[Vector2(0, 80), Vector2(0, 150), Vector2(-14, 200), Vector2(-14, 286)],
]
const LESIONS := [Vector2(12, 92), Vector2(-16, 122), Vector2(-40, 104), Vector2(16, 214), Vector2(-13, 246), Vector2(8, 28)]

var stage := 0
var critical := false
var _t := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func show_infection(s: int, crit: bool) -> void:
	stage = s
	critical = crit
	set_process(stage >= 3)
	queue_redraw()

func _process(dt: float) -> void:
	_t += dt
	queue_redraw()

func _draw() -> void:
	var k := minf(size.y / 310.0, size.x / 150.0)
	var o := Vector2(size.x * 0.5, (size.y - 300.0 * k) * 0.5)
	var pulse := 0.5 + 0.5 * sin(_t * 2.4) if stage >= 3 else 0.0
	var mid := o + Vector2(0, 130.0 * k)
	var accent := UITheme.DANGER if critical else UITheme.BIO
	draw_arc(mid, 104.0 * k, 0.0, TAU, 64, Color(accent, 0.28), 2.0)
	for i in 36:
		draw_arc(mid, 122.0 * k, i * TAU / 36.0, i * TAU / 36.0 + TAU / 72.0, 4, Color(accent, 0.22), 2.0)
	var outline := PackedVector2Array()
	for p in HALF:
		outline.append(UITheme.snap(o + p * k))
	for i in range(HALF.size() - 2, -1, -1):
		outline.append(UITheme.snap(o + Vector2(-HALF[i].x, HALF[i].y) * k))
	draw_colored_polygon(outline.slice(0, -1), UITheme.BIO.darkened(0.78))
	draw_polyline(outline, Color(UITheme.BIO, 0.75), 2.0)
	for seg in [[Vector2(-30, 112), Vector2(0, 96)], [Vector2(0, 96), Vector2(30, 112)], [Vector2(-24, 150), Vector2(0, 160)], [Vector2(0, 160), Vector2(24, 150)]]:
		draw_line(o + seg[0] * k, o + seg[1] * k, Color(UITheme.BIO, 0.25), 2.0)
	# Moderate infection lights the pathways.
	var path_col := Color(UITheme.GOOD, 0.75) if stage >= 1 else Color(UITheme.BIO, 0.25)
	for path in PATHS:
		var line := PackedVector2Array()
		for p in path:
			line.append(o + p * k)
		draw_polyline(line, path_col, 4.0 if stage >= 2 else 2.0)
		if stage >= 1:
			draw_circle(line[line.size() - 1], 2.5, path_col)
	draw_circle(o + Vector2(0, 80) * k, 3.0 + pulse * 2.0, path_col)
	if stage >= 3:
		var col := UITheme.DANGER if critical else UITheme.WARN
		for i in LESIONS.size():
			var at: Vector2 = o + LESIONS[i] * k
			var r := (3.0 + float(i % 3)) * k * (0.85 + 0.3 * pulse)
			draw_circle(at, r * 2.0, Color(col, 0.14))
			draw_circle(at, r, Color(col, 0.65))
			draw_line(at, at + Vector2(7 if i % 2 else -7, 9) * k, Color(col, 0.5), 2.0)
