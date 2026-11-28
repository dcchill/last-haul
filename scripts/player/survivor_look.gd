class_name SurvivorLook
extends RefCounted
## The player's chosen appearance: one outfit and one head from the survivor sheet.
## Purely cosmetic. Stored in Profile.look as {"outfit": id, "head": id}.

const OUTFITS := [
	{"id": "scavenger", "name": "Scavenger", "blurb": "Camo jacket, tan chest rig and a strip of red cloth.", "vest": true},
	{"id": "ranger", "name": "Ranger", "blurb": "Green field jacket, red scarf and a loaded rig.", "vest": true},
	{"id": "operator", "name": "Operator", "blurb": "Full camo under a black plate carrier.", "vest": true},
	{"id": "shadow", "name": "Shadow", "blurb": "Dark hooded jacket. Nothing that catches the light."},
	{"id": "winter", "name": "Whiteout", "blurb": "Winter camo parka with a plate carrier.", "vest": true},
	{"id": "civilian", "name": "Civilian", "blurb": "Plaid flannel and jeans, from before."},
]

const HEADS := [
	{"id": "beanie", "name": "Beanie", "blurb": "Knit beanie, sunglasses and face mask."},
	{"id": "hood", "name": "Hood", "blurb": "Hood up, glasses and face mask."},
	{"id": "cap", "name": "Cap and Headset", "blurb": "Worn cap, headset and sunglasses."},
	{"id": "helmet", "name": "Combat Helmet", "blurb": "Helmet, visor and face mask."},
	{"id": "balaclava", "name": "Balaclava", "blurb": "Dark hood over a balaclava."},
]

static func default_look() -> Dictionary:
	return {"outfit": OUTFITS[0].id, "head": HEADS[0].id}

## Returns a valid look from saved data. Missing or unknown parts fall back to the default.
static func sanitize(raw: Variant) -> Dictionary:
	var look := default_look()
	if raw is Dictionary:
		var outfit := String(raw.get("outfit", ""))
		var head := String(raw.get("head", ""))
		if _index(OUTFITS, outfit) >= 0:
			look.outfit = outfit
		if _index(HEADS, head) >= 0:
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
