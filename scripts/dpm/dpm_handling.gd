class_name DPMHandling
extends RefCounted
## Turns data/handling.json, a weapon's stats and the player's settings into the numbers DPMFreeAim runs on.
## Nothing here knows an item by id: classes come from weapon.handling_class, the model, or weight.

const PATH := "res://data/handling.json"
static var _data: Dictionary = {}

static func data() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return _data

static func weapon_class(wdef: Dictionary, kg: float) -> String:
	var d := data()
	if wdef.has("handling_class") and d.classes.has(wdef.handling_class):
		return String(wdef.handling_class)
	var m := String(wdef.get("model", ""))
	if d.models.has(m):
		return String(d.models[m])
	for row in d.weight_fallback:
		if kg <= float(row[0]):
			return String(row[1])
	return "ar"

## Preset values multiplied by the player's own sliders. Settings only scale presentation and aim feel;
## they never touch the weapon's damage, spread or recoil numbers.
static func prefs(settings: Dictionary) -> Dictionary:
	var d := data()
	var name := String(settings.get("aim_preset", "hybrid"))
	var p: Dictionary = d.presets.get(name, d.presets.hybrid)
	var centered := bool(settings.get("aim_centered", false))
	return {
		"free": 0.0 if centered else float(p.free) * float(settings.get("aim_free_intensity", 1.0)),
		"ads_free": 0.0 if centered else float(p.ads_free) * float(settings.get("aim_free_intensity", 1.0)),
		"inertia": float(p.inertia) * float(settings.get("aim_inertia", 1.0)),
		"camera": float(p.camera) * float(settings.get("aim_camera", 1.0)),
		"roll": float(p.roll) * float(settings.get("aim_roll", 1.0)),
		"procedural": float(settings.get("aim_procedural", 1.0)),
		"low_ready_delay": float(p.low_ready_delay),
	}

## Spring and boundary numbers for one weapon. `ads` is 0..1; `mods` carries gameplay modifiers
## (freq_mult, free_mult) which are capped here so stacked penalties cannot make aim uncontrollable.
static func profile(wdef: Dictionary, kg: float, ads: float, pref: Dictionary, mods := {}) -> Dictionary:
	var d := data()
	var cls: Dictionary = d.classes[weapon_class(wdef, kg)]
	var sp: Dictionary = d.spring
	var caps: Dictionary = d.modifier_caps
	var ergo := clampf(float(wdef.get("handling", 1.0)), 0.6, 1.6)
	# Heavier than the reference swings slower; the data frequency is for a reference-weight weapon.
	var f := float(cls.freq) * pow(float(d.reference_kg) / maxf(0.5, kg), float(sp.get("weight_exponent", 0.5))) * sqrt(ergo)
	f *= lerpf(1.0, float(sp.ads_freq_mult), ads)
	f /= sqrt(maxf(0.3, float(pref.inertia)))
	f *= clampf(float(mods.get("freq_mult", 1.0)), caps.freq_min, caps.freq_max)
	var free := Vector2(lerpf(float(cls.free_h), float(cls.ads_h), ads), lerpf(float(cls.free_v), float(cls.ads_v), ads))
	var scale := lerpf(float(pref.free), float(pref.ads_free), ads)
	scale *= clampf(float(mods.get("free_mult", 1.0)), caps.free_min, caps.free_max)
	return {
		"class": weapon_class(wdef, kg),
		"freq": clampf(f, sp.freq_min, sp.freq_max),
		"damping": clampf(float(cls.damping), sp.damping_min, sp.damping_max),
		"drag": float(cls.get("drag", 0.4)) * clampf(float(pref.inertia), 0.0, 2.0) * (1.0 - 0.6 * ads),
		"max_dev": float(cls.get("max_dev", 8.0)),
		"limit": (free * scale).max(Vector2(0.01, 0.01)),
		"free_scale": scale,
	}
