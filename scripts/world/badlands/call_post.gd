extends RefCounted
## Badlands fit for the shared extraction point. Keep the original trigger,
## departure radius, map record, and non-blocking vehicle approach.
const STEEL := "pbr_steel_galvanised@aged"
const GREEN := "pbr_metal_painted_olive@aged"
const CHARCOAL := "pbr_metal_painted_black@weathered"
const BLUE := "pbr_metal_painted_blue@aged"
const YELLOW := "pbr_metal_painted_yellow@damaged"
const RED := "pbr_metal_painted_red@aged"

static func fit(zone: Zone, station: ExtractionPoint, number: int, approach: Vector3) -> void:
	# Zone.extraction builds the radio stand and the ground marking last.
	var post := station.get_child(-2) as MeshInstance3D
	var ring := station.get_child(-1) as MeshInstance3D
	post.name = "CallPost"
	ring.name = "ZoneMark"
	ring.material_override = Mats.get_mat(YELLOW)
	ring.visibility_range_end = 55
	post.rotation.y = atan2(approach.x, approach.z)
	post.visibility_range_end = 210
	post.visibility_range_end_margin = 20
	station.light.light_energy = .26
	station.light.position = post.basis * Vector3(0, 1.43, .25)
	# A two-sided, folded enamel board on the battery cabinet. Its wider
	# variant marks vehicle departures, with the mode printed on both faces.
	var width := 2.02 if station.vehicle_ok else 1.55
	var paint := GREEN
	match station.extract_id:
		"return_ellis_fan", "wash_gate", "relay_spur": paint = BLUE
		"return_ellis_basin", "north_freight": paint = RED
		"haul_gate", "return_ellis_ridge": paint = CHARCOAL
	var m := MeshKit.new()
	m.box("pbr_concrete@dirty", Vector3(0, .025, 0), Vector3(.73, .21, .57), .018)
	m.box(paint, Vector3(0, .51, 0), Vector3(.55, .76, .39), .012)
	m.box(CHARCOAL, Vector3(0, .51, .196), Vector3(.49, .665, .012), .004)
	m.box(paint, Vector3(0, .51, .204), Vector3(.475, .65, .014), .004)
	m.box(STEEL, Vector3(0, .9, 0), Vector3(.61, .032, .46), .006)
	m.box(STEEL, Vector3(.177, .55, .231), Vector3(.025, .11, .044), .004)
	for i in 5:
		m.box(CHARCOAL, Vector3(-.02, .268 + i*.031, .217), Vector3(.31, .014, .014), .004)
	for s: float in [-1.0, 1.0]:
		var x := s * .238
		m.box(STEEL, Vector3(x, 1.29, -.235), Vector3(.045, 2.31, .07), .003)
		m.box(STEEL, Vector3(x, .144, -.235), Vector3(.092, .028, .1), .003)
		m.box(YELLOW, Vector3(x, 1.58, -.198), Vector3(.044, .155, .006))
		m.tube(STEEL, Vector3(x, 1.76, -.235), Vector3(s*(width*.5-.1), 2.26, -.235), .017, .017, 10)
	# Back-to-back faces leave the post tops and braces inside the folded edge.
	m.box(paint, Vector3(0, 2.57, -.235), Vector3(width, .64, .092), .012)
	m.box(STEEL, Vector3(0, 2.89, -.235), Vector3(width+.024, .025, .135), .005)
	m.box(YELLOW, Vector3(0, 2.282, -.235), Vector3(width-.03, .038, .1), .004)
	match station.extract_id:
		"return_ellis_apron", "return_ellis_ridge", "return_ellis_basin":
			# County and military assembly points have a deep sun visor.
			m.box(paint, Vector3(0, 2.915, .025), Vector3(width+.16, .032, .72), .006, Vector3(-6,0,0))
			m.box(STEEL, Vector3(0, 2.966, .38), Vector3(width+.16, .068, .03), .004)
			for s: float in [-1.0,1.0]:
				var x := s*(width*.5-.04)
				m.tube(STEEL, Vector3(x,2.56,-.19), Vector3(x,2.935,.34), .013, .013, 8)
		"return_ellis_fan", "wash_gate", "relay_spur":
			# Maintenance crews clamp the long whip to the rear rail.
			var x := width*.5-.17
			m.tube(STEEL, Vector3(x,2.32,-.323), Vector3(x,3.21,-.323), .03, .025, 10)
			m.cyl(CHARCOAL, Vector3(x,3.24,-.323), .047, .12, 12)
			m.tube(STEEL, Vector3(x,3.29,-.323), Vector3(x,4.51,-.323), .015, .007, 8)
			for y: float in [2.41,2.81]:
				m.box(STEEL, Vector3(x,y,-.316), Vector3(.14,.046,.09), .004)
		_:
			# Detachable clearance markers on both haul road call boxes.
			for s: float in [-1.0,1.0]:
				var x := s*(width*.5+.076)
				m.box(CHARCOAL, Vector3(x,2.57,-.235), Vector3(.154,.98,.087), .009)
				for y: float in [2.26,2.57,2.88]:
					m.box(YELLOW, Vector3(x,y,-.235), Vector3(.15,.155,.095), .004)
	for side: float in [-1.0, 1.0]:
		var face := -.235 + side*.046
		for x: float in [-1.0, 1.0]:
			for y: float in [2.35, 2.81]:
				m.cyl(STEEL, Vector3(x*(width*.5-.045), y, face), .015, .018, 8, Vector3.BACK)
		var mode := "FOOT + VEHICLE" if station.vehicle_ok else "FOOT ONLY"
		_print(post, side, "EXTRACT  %02d" % number, 2.757, .174, width-.17)
		_print(post, side, station.display_name.to_upper(), 2.553, .151, width-.17)
		_print(post, side, mode, 2.387, .092, width-.17)
	post.mesh = m.build()
	zone.place(post, "field_radio", Vector3(0, .916, .047), 0.0, false)

static func _print(post: Node3D, side: float, words: String, y: float, em: float, span: float) -> void:
	var ink := Label3D.new()
	ink.text = words
	ink.font_size = 80
	var width := ThemeDB.fallback_font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, ink.font_size).x
	ink.pixel_size = minf(em / ink.font_size, span / width)
	ink.modulate = Color("f5efd8")
	ink.shaded = true
	ink.double_sided = false
	ink.outline_size = 0
	ink.position = Vector3(0, y, -.235 + side*.051)
	ink.rotation.y = PI if side < 0 else 0.0
	ink.visibility_range_end = 105
	post.add_child(ink)
