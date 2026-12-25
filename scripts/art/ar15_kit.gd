extends RefCounted
## The owner's local animation reference. Nothing under .animation-local is
## imported by the editor or included in an exported game.
const DIR := "res://.animation-local/fps-ar15/"
const MODEL := DIR + "rifle.scn"
const MOTION := DIR + "motion.res"
const ID := "rifle_ar15"

static var _cached: PackedScene

static func installed() -> bool:
	return OS.has_feature("editor") and FileAccess.file_exists(MODEL) and FileAccess.file_exists(MOTION)

static func build() -> Node3D:
	if not _cached:
		_cached = load(MODEL)
	var gun := _cached.instantiate() as Node3D
	for mesh in gun.find_children("*","MeshInstance3D",true,false):
		preload("res://scripts/art/equipment_surface.gd").apply(mesh)
	return gun

## A fixed local loadout with the established carbine ammunition and tuning.
## No modular sockets or new supply tables are implied by the reference mesh.
static func definition(carbine: Dictionary) -> Dictionary:
	var item := carbine.duplicate(true)
	item.merge({"name":"AR-15 Carbine","short":"AR-15","desc":"A two-tone carbine with a windowed magazine and an offset reflex sight. The sight and furniture are fixed."},true)
	var w: Dictionary = item.weapon
	for key in ["platform","slots","factory","separated_factory"]:
		w.erase(key)
	w.merge({"model":"ar15_local","pose":"rifle_mcx","rpm":720,"reload":2.75,"reload_empty":3.35},true)
	return item
