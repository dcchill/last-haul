@tool
class_name MapDoor
extends MapPiece
## A hinged door. The origin is the hinge at floor level; the door spans +X.

@export var width := 1.15:
	set(v):
		width = v
		refresh()
@export var height := 2.04:
	set(v):
		height = v
		refresh()
@export_enum("wood", "metal") var material := "wood":
	set(v):
		material = v
		refresh()
@export var open := false:
	set(v):
		open = v
		refresh()
## The id of the item that unlocks it. Empty for an ordinary door. A locked door starts shut.
@export var key_id := ""
## A kit leaf style (solid, glazed, security, airlock) in place of the code-built panel,
## at the `wear` level (KitLib); empty keeps the old panel.
@export var kit_leaf := ""
@export var wear := ""
## A wear level rematerials the code-built panel onto the PBR library; empty keeps its look.
@export var remat := ""

func _preview() -> Node3D:
	var mk := MeshKit.new()
	mk.box("wood" if material == "wood" else "metal_grey", Vector3(width * 0.5, height * 0.5, 0), Vector3(width - 0.02, height - 0.02, 0.045))
	var mi := mk.build_instance()
	if open:
		mi.rotation.y = deg_to_rad(95.0)
	return mi

func emit(zone: Zone) -> void:
	var d := Door.new()
	host(zone).add_child(d)
	d.transform = host_xform(zone).orthonormalized()
	d.setup(width, height, material, open and key_id == "")
	if key_id != "":
		d.lock_with(key_id)
	if kit_leaf != "":
		d.apply_kit_leaf(kit_leaf, {"wear": wear})
	elif remat != "":
		PbrRemat.apply(d, remat)
