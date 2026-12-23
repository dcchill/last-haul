class_name AROptic
extends RefCounted
## Onboard state belongs to the attachment. The held weapon drives tick().
## Inventory, previews and world drops never run their own clocks.

const SENTINEL := "part_ar_sentinel"
const SPECTRE := "part_ar_spectre"
const BASIC := 0
const RECOGNITION := 1
const SCAN := 2
const LOW_CHARGE := 0.1
const SENSOR_LIMIT := 0.25
const SCAN_LIMIT := 0.5
const PROCESSOR := "salvage_photonic_processor"
const CONTROLS := ["power", "mode", "reticle", "color", "brighter", "dimmer", "auto", "labels"]
const COLORS := [Color("ff4831"), Color("87f58a"), Color("ffbd54"), Color("f0f3ee")]
const LIMITS := {"mode":RECOGNITION, "reticle":2, "color":3, "brightness":8}

static func is_ar(id: String) -> bool:
	return id == SENTINEL or id == SPECTRE

static func fitted(weapon: ItemStack) -> ItemStack:
	var part: ItemStack = weapon.parts.get("optic") if weapon else null
	return part if part and is_ar(part.id) else null

## Save only stable preferences. A scan always needs a manual selection.
## Use the same whitelist on save, restoration and co-op admission.
static func settings(record: Variant = null) -> Dictionary:
	var safe := {"mode":RECOGNITION, "reticle":0, "color":0, "brightness":5,
		"auto":true, "power":true, "labels":true}
	if record is Dictionary:
		for key in ["power", "labels", "auto"]:
			if record.get(key) is bool:
				safe[key] = record[key]
		for key in LIMITS:
			var n = record.get(key)
			if (n is int or n is float) and n >= (1 if key == "brightness" else 0) and n <= LIMITS[key] and n == int(n):
				safe[key] = int(n)
	return safe

static func valid_settings(record: Variant) -> bool:
	if not record is Dictionary:
		return false
	var expected := settings(record)
	if record.size() != expected.size():
		return false
	# JSON numbers arrive as floats. Dictionary equality is type-strict.
	for key in expected:
		var value = record.get(key)
		if key in LIMITS:
			if not (value is int or value is float):
				return false
		elif not value is bool:
			return false
		if value != expected[key]:
			return false
	return true

static func powered(part: ItemStack) -> bool:
	return part != null and is_ar(part.id) and part.ar.power and part.battery > 0.0 and part.optic > 0.0

static func low_battery(part: ItemStack) -> bool:
	return part.battery <= LOW_CHARGE

static func _limit(part: ItemStack) -> int:
	if part.id == SPECTRE and part.optic >= SCAN_LIMIT:
		return SCAN
	return RECOGNITION if part.optic >= SENSOR_LIMIT else BASIC

static func mode(part: ItemStack) -> int:
	if not powered(part) or part.ar_boot > 0.0:
		return BASIC
	return clampi(part.ar.mode, BASIC, _limit(part))

static func intensity(part: ItemStack, ambient: float) -> float:
	if not powered(part):
		return 0.0
	var setting := clampf(ambient, 0.0, 1.0) if part.ar.auto else (float(part.ar.brightness) - 1.0) / 7.0
	return lerpf(0.36, 1.0, setting)

static func tint(part: ItemStack) -> Color:
	return COLORS[part.ar.color]

static func stow(part: ItemStack) -> void:
	if part and is_ar(part.id):
		if part.ar.mode == SCAN:
			part.ar.mode = RECOGNITION
		part.ar_boot = 0.0

## Quiet layers from the credited click, relay and interface recordings.
## These are local device sounds. No feedback is triggered by a return.
static func _cue(event: String) -> void:
	match event:
		"button":
			Sfx.play("ui_click", -19.0, 0.05)
			return
		"fault":
			Sfx.play("ui_error", -23.0, 0.0)
			return
		"mode":
			Sfx.play("ui_hover", -21.0, 0.0)
			return
		"scan", "on":
			Sfx.play("relay_click", -25.0, 0.03)
	var chirp := Sfx.play("extract_beep", -16.0, 0.0)
	if chirp:
		chirp.pitch_scale = {"on":1.25, "off":0.76, "low":0.94, "scan":1.64}[event]

static func press(part: ItemStack, action: String, local := true) -> void:
	if not part or not is_ar(part.id) or action not in CONTROLS:
		return
	if local:
		_cue("button")
		if Coop.phase == "active" and not Coop.authority() and Coop.world:
			Coop.world.optic_input(part, action)
	if action == "power":
		stow(part)
		if part.battery <= 0.0 or part.optic <= 0.0:
			part.ar.power = false
			if local:
				_cue("fault")
			return
		part.ar.power = not part.ar.power
		if part.ar.power:
			part.ar_boot = 0.45 if part.id == SENTINEL else 0.62
		if local:
			_cue("on" if part.ar.power else "off")
		return
	if not powered(part) or part.ar_boot > 0.0:
		return
	match action:
		"mode":
			var limit := _limit(part)
			part.ar.mode = (mode(part) + 1) % (limit + 1)
			if local:
				_cue("fault" if limit == BASIC else ("scan" if part.ar.mode == SCAN else "mode"))
		"reticle":
			part.ar.reticle = (part.ar.reticle + 1) % 3
		"color":
			part.ar.color = (part.ar.color + 1) % COLORS.size()
		"brighter", "dimmer":
			part.ar.auto = false
			part.ar.brightness = clampi(part.ar.brightness + (1 if action == "brighter" else -1), 1, 8)
		"auto":
			part.ar.auto = not part.ar.auto
		"labels":
			part.ar.labels = not part.ar.labels

## Real seconds in the player's hands. The climate clock is accelerated.
static func tick(part: ItemStack, dt: float, local := true) -> void:
	if not powered(part) or dt <= 0.0:
		return
	part.ar_boot = maxf(0.0, part.ar_boot - dt)
	var seconds := 28800.0 if part.id == SENTINEL else 21600.0
	match mode(part):
		BASIC:
			seconds *= 2.0
		SCAN:
			seconds = 2700.0
	var drain := (1.0 + maxf(0.0, 0.75 - part.optic)) * dt / seconds
	var before := part.battery
	# Collapse tiny floating-point remainders at the rated cutoff.
	part.battery = 0.0 if before - drain < 1.0e-9 else before - drain
	if part.battery <= 0.0:
		part.ar.power = false
		stow(part)
		if local:
			_cue("off")
	elif local and before > LOW_CHARGE and low_battery(part):
		_cue("low")

static func _wear(part: ItemStack, amount: float, local: bool) -> void:
	if not part or not is_ar(part.id) or amount <= 0.0:
		return
	var active := powered(part)
	var previous := _limit(part)
	part.optic = maxf(0.0, part.optic - amount)
	if part.optic <= 0.0:
		part.ar.power = false
		stow(part)
	elif _limit(part) < previous:
		part.ar.mode = mini(part.ar.mode, _limit(part))
	else:
		return
	if active and local:
		_cue("fault")

static func on_shot(part: ItemStack, local := true) -> void:
	_wear(part, 0.00014, local)

static func on_holder_hurt(part: ItemStack, damage: float, fall := false, local := true) -> void:
	_wear(part, damage * (0.0036 if fall else 0.0018), local)

static func _service_price(remaining: float, rate: int) -> int:
	# Decimal fractions like a 70% pack can leave a tiny positive
	# remainder right on a whole-scrip boundary.
	return ceili((1.0 - remaining) * rate - 1.0e-9)

static func recharge_price(part: ItemStack) -> int:
	return _service_price(part.battery, 1500 if part.id == SPECTRE else 350)

static func repair_price(part: ItemStack) -> int:
	if part.optic >= 1.0:
		return 0
	if part.id == SPECTRE:
		return maxi(5700, _service_price(part.optic, 57000))
	return maxi(950, _service_price(part.optic, 11000))

static func needs_processor(part: ItemStack) -> bool:
	return part.id == SPECTRE and part.optic < SCAN_LIMIT

static func percent(value: float) -> String:
	# Do not quote a repair for a "100%" unit or round up across a
	# sensor cutoff. Keep ordinary whole percentages elsewhere.
	var n := roundi(100.0 * value)
	if n == 0 and value > 0.0:
		return "<1%"
	if n in [25, 50, 75, 100] and value < n * 0.01:
		return "<%d%%" % n
	return "%d%%" % n

static func status(part: ItemStack) -> String:
	var tag: String = ["Basic", "Recognition", "Scan"][mode(part)] if powered(part) else "Off"
	return "%s · Battery %s · Condition %s" % [tag, percent(part.battery), percent(part.optic)]

static func supply_blocked(weapon: ItemStack, kind: String) -> bool:
	return kind in ["battery", "optic_repair"] and fitted(weapon) != null

const WORKBENCH_HINT := "This optic needs the workbench in your quarters."
