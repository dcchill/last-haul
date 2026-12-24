extends RefCounted
const SPRINT_BLEND := 0.31
## Stride phase comes from the player's feet. The carried mass and length
## determine how far the sight can sweep with both hands still attached.
# Yaw, horizontal tuck, stride amplitude, inspection cant, inspection pull-in.
const PROFILE := {
	"smg_hornet": [1.08, -0.103, 0.94, 1.12, 0.115],
	"smg_vektor_m45": [1.03, -0.110, 0.90, 0.98, 0.094],
	"pistol_p9": [0.65, -0.129, 1.0, 0.64, 0.135],
	"shotgun_farmhand": [1.13, -0.061, 0.82, 0.93, 0.065],
	"rifle_rem700": [1.15, -0.058, 0.76, 0.85, 0.054],
	"rifle_ak47": [1.11, -0.081, 0.89, 1.03, 0.085],
	"rifle_galil": [1.14, -0.072, 0.86, 1.00, 0.078],
	"rifle_m16_service": [1.135, -0.2092, 1.0, 1.08, 0.083],
	"rifle_mcx": [1.06, -0.108, 0.98, 1.13, 0.108],
	"rifle_parallax": [1.02, -0.044, 0.68, 0.83, 0.047],
	"launcher_rook": [0.78, 0.015, 0.54, 0.55, -0.036],
}
var id: String
var profile: Array

func _init(item_id: String) -> void:
	id = item_id
	profile = PROFILE[ItemDB.weapon(id).get("pose", id)]

# One lateral sweep and two unequal vertical beats per stride. Harmonics
# fitted to the observed front rail and pistol front sight in the 60 Hz takes.
func run(phase: float, swing := 1.0) -> Transform3D:
	var c := cos(phase)
	var s := sin(phase)
	var twice := sin(phase * 2.0)
	var lift := cos(phase * 2.0)
	var side := -c + 0.079 * s - 0.049 * lift
	var dip := twice + 0.17 * c + 0.12 * s - 0.087 * cos(4.0 * phase)
	var p := Vector3(profile[1], -0.192, -0.39)
	var r := Vector3(0.092, profile[0], 0.28)
	if id == "pistol_p9":
		side = -s - 0.15 * c + 0.115 * lift
		dip = lift - 0.35 * twice + 0.265 * s + 0.16 * cos(4.0 * phase)
		p += Vector3(0, -0.063, 0.018) + Vector3(0.0435 * side - 0.001 * c, -0.02 * dip + 0.005 * s, -0.002 * c) * swing
		r += Vector3(-0.23, 0, 0) + Vector3(-0.076 * dip, -0.12 * side, 0.09 * s) * swing
	else:
		var scale: float = profile[2]
		p += (Vector3(0, -0.037, -0.089) + Vector3(0.133 * side, -0.043 * dip, -0.004 * lift) * swing) * scale
		r += (Vector3(0.044, 0, 0) + Vector3(-0.085 * dip, -0.072 * side, 0.06 * s) * swing) * scale
		if id == "rifle_m16_service":
			# Correct the projected front rail for this longer assembly.
			var third := Vector2(cos(3.0 * phase), sin(3.0 * phase))
			p += Vector3(0, 0.0476, 0.049) + Vector3(0.0044 * c + 0.0021 * s + 0.0026 * twice - 0.0008 * lift,
				0.0033 * c + 0.0013 * lift - 0.0171 * twice, 0.0) * swing
			# Dampen the shortest beats to keep the steady carry under 2 m/s.
			p.x += (0.0016 * third.x - 0.0009 * third.y) * swing
			p.y += (0.0005 * third.x - 0.0011 * third.y + 0.0005 * cos(4.0 * phase) + 0.0012 * sin(4.0 * phase)) * swing
			r.x -= 0.206
		if id == "launcher_rook":
			p += Vector3(0.0, 0.043, -0.055)
			r.z *= 0.5
		else:
			r.z -= 0.31
	return Transform3D(Basis.from_euler(r), p)

func stride(phase: float, amount: float, sprint: float, hip: float, swing := 1.0) -> Transform3D:
	var walk := Transform3D.IDENTITY
	if amount > 0.0:
		var x := cos(phase) * amount
		var y := sin(phase * 2.0 - 0.7) * amount
		walk.origin = Vector3(0.012 * x, 0.004 * y, 0.002 * sin(phase) * amount)
		walk.basis = Basis.from_euler(Vector3(0.007 * y, -0.021 * x, 0.021 * x))
	if sprint > 0.0:
		var moving := run(phase, swing)
		moving.origin -= PlayerWeapons.HIP_POS
		walk = walk.interpolate_with(moving, sprint)
	return Transform3D.IDENTITY.interpolate_with(walk, hip)

func inspect(f: float) -> Array:
	# Present one face, pause, then roll back across the sight line before
	# the existing report cue. The player spring supplies the final settle.
	var rise := smoothstep(0.0, 0.184, f)
	var lower := smoothstep(0.748, 0.97, f)
	var flip := smoothstep(0.31, 0.607, f)
	var weight := rise * (1.0 - lower)
	var cant: float = profile[3]
	var pull: float = profile[4]
	var pistol := id == "pistol_p9"
	var p := Vector3(-0.025, 0.115, pull).lerp(Vector3(-0.106, 0.122, pull * 0.81), flip)
	var r := Vector3(0.38, 0.63, -cant).lerp(Vector3(0.34, 0.45, 0.53 * cant), flip)
	if pistol:
		p = Vector3(-0.066, 0.13, pull).lerp(Vector3(-0.142, 0.11, pull), flip)
		r = Vector3(0.38, 1.08, -cant).lerp(Vector3(0.49, -0.47, cant), flip)
	# Let the wrist lead the change of face. Keep a little motion through
	# each pause while the player reads the two sides.
	var roll := smoothstep(0.286, 0.577, f)
	r.z = lerpf(-cant, cant if pistol else 0.53 * cant, roll)
	var turn := 4.0 * flip * (1.0 - flip)
	p += Vector3(-0.02, -0.034, -0.025) * turn
	p.y += 0.005 * sin(f * TAU * 2.0)
	r.x -= 0.18 * turn
	r.y += 0.065 * sin(f * TAU)
	r.z += 0.035 * sin(f * TAU * 1.5)
	return [p * weight, r * weight]
