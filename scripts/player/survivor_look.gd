class_name SurvivorLook
extends RefCounted
## One active model. Legacy cosmetic IDs remain valid in stored profiles.
const OUTFITS := [
	{"id": "soldier", "name": "Field clothes", "blurb": "Black T-shirt, tactical gloves, cargo trousers and lace-up boots."},
]
const HEADS := [
	{"id": "buzzcut", "name": "Buzz cut", "blurb": "Close-cropped hair and stubble."},
]
const LEGACY_OUTFITS := ["scavenger", "ranger", "operator", "shadow", "winter", "civilian", "tee", "raglan", "pullover"]
const LEGACY_HEADS := ["beanie", "hood", "cap", "helmet", "balaclava", "bare"]

static func default_look() -> Dictionary:
	return {"outfit": OUTFITS[0].id, "head": HEADS[0].id}

## Returns a valid look from saved data. Missing or unknown parts fall back to the default.
static func sanitize(raw: Variant) -> Dictionary:
	var look := default_look()
	if raw is Dictionary:
		var outfit := String(raw.get("outfit", ""))
		var head := String(raw.get("head", ""))
		if outfit in LEGACY_OUTFITS or _index(OUTFITS, outfit) >= 0:
			look.outfit = outfit
		if head in LEGACY_HEADS or _index(HEADS, head) >= 0:
			look.head = head
	return look

## The id `step` places away from `id`, wrapping around the list.
static func cycle(options: Array, id: String, step: int) -> String:
	var i := maxi(_index(options, id), 0)
	return options[posmod(i + step, options.size())].id

static func entry(options: Array, id: String) -> Dictionary:
	return options[maxi(_index(options, id), 0)]

static func _index(options: Array, id: String) -> int:
	for i in options.size():
		if options[i].id == id:
			return i
	return -1
