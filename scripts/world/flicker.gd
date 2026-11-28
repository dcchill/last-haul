class_name Flicker
extends Node
## A failing fluorescent: the parent light mostly holds steady, then stutters
## through a short burst of dips. Strength follows Game.settings.flicker
## (0 = steady, an accessibility setting per the Art Direction Bible).

var _light: Light3D
var _base := 1.0
var _wait := 0.0
var _burst := 0.0
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_light = get_parent() as Light3D
	if _light == null:
		queue_free()
		return
	_base = _light.light_energy
	_rng.seed = hash(_light.position)
	_wait = _rng.randf_range(0.5, 6.0)

func _process(dt: float) -> void:
	var amt := clampf(float(Game.settings.get("flicker", 1.0)), 0.0, 1.0)
	if amt <= 0.0 or not _light.is_visible_in_tree():
		_light.light_energy = _base
		return
	if _burst > 0.0:
		_burst -= dt
		var on := _rng.randf() > 0.45
		_light.light_energy = _base * (1.0 if on else lerpf(1.0, 0.08, amt))
		if _burst <= 0.0:
			_light.light_energy = _base
			_wait = _rng.randf_range(2.0, 9.0)
	else:
		_wait -= dt
		if _wait <= 0.0:
			_burst = _rng.randf_range(0.15, 0.9)
