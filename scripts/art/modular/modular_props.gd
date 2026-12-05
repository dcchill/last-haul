@tool
class_name ModularProps
extends RefCounted
## Prop families assembled from shared components. data/modular_props.json names each
## configuration; its key is a prop kind, usable anywhere a kind is (MapProp,
## MapContainer, Zone.prop_at). Variant ops add a condition and open the doors:
## "mod_cab_supply#damaged,open". See docs/modular_props.md.

const PATH := "res://data/modular_props.json"
const CONDITIONS := ["clean", "worn", "damaged", "abandoned", "contaminated"]
const FAMILIES := ["cabinet", "rack", "bench", "enclosure", "fixture", "chamber", "display", "campus", "machine"]

static var _data: Dictionary = {}

static func data() -> Dictionary:
	if _data.is_empty():
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if parsed is Dictionary:
			_data = parsed
		else:
			push_error("ModularProps: could not read %s" % PATH)
			return {"families": {}, "props": {}}
	return _data

static func has(kind: String) -> bool:
	return data().props.has(kind.get_slice("#", 0))

static func keys() -> Array:
	return data().props.keys()

## A configuration with its family defaults filled in.
static func def(key: String) -> Dictionary:
	var own: Dictionary = data().props[key.get_slice("#", 0)]
	var out: Dictionary = (data().families[own.family] as Dictionary).duplicate()
	out.merge(own, true)
	return out

## True when searching it can swing something open.
static func opens(kind: String) -> bool:
	if not has(kind):
		return false
	var d := def(kind)
	match String(d.family):
		"cabinet": return d.get("front", "door") != "open" or float(d.get("drawers", 0)) > 0.0
		"enclosure": return d.get("door", "none") != "none"
		"bench": return d.get("frame", "legs") in ["pedestal", "pedestals", "cupboard"]
		"chamber": return d.get("type", "appliance") in ["hood", "appliance", "cell", "waste"]
		"machine": return d.get("type", "") in ["microwave", "cooler"]
	return false

## Builds `key` into `mk`. Returns the ops this builder did not consume.
static func draw(key: String, ops: PackedStringArray, mk: MeshKit, cols: Array, info: Dictionary) -> PackedStringArray:
	var d := def(key)
	var condition := "clean"
	var open := false
	var rest := PackedStringArray()
	for op in ops:
		if op in CONDITIONS:
			condition = op
		elif op == "open":
			open = true
		else:
			rest.append(op)
	# Seeded without the ops, so opening a prop leaves its contents where they were.
	var k := ModKit.new(mk, cols, d, condition, open, key + ":" + condition)
	match String(d.family):
		"cabinet": ModCabinet.build(k)
		"rack": ModRack.build(k)
		"bench": ModBench.build(k)
		"enclosure": ModEnclosure.build(k)
		"fixture": ModFixture.build(k)
		"chamber": ModChamber.build(k)
		"display": ModDisplay.build(k)
		"campus": ModCampus.build(k)
		"machine": ModMachine.build(k)
		_: push_error("ModularProps: unknown family %s" % d.family)
	k.shade(float(d.get("h", 1.0)))
	k.fold()
	info.surface = String(d.get("surface", "metal"))
	info.pen = float(d.get("pen", 12.0))
	return rest
