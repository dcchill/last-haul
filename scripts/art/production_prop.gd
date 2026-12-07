@tool
extends Node3D
## Reusable dressing scene backed by the regular prop or kit registry.
## Map placement can use the same kind with MapProp, MapContainer or MapKit.

@export var catalog_id := ""
@export var category := ""
@export var asset_key := ""
@export var kit_asset := false
@export var variations: PackedStringArray
@export var solid := true
@export var wear := "aged"
@export var surface_swaps: Dictionary = {}
@export var loot_table := ""
@export var loot_label := ""

static var _folded_meshes := {}

func _ready() -> void:
	if asset_key.is_empty():
		return
	set_meta("catalog_id", catalog_id)
	set_meta("category", category)
	var asset: Node3D
	if kit_asset:
		asset = KitLib.instance(asset_key, {"wear": wear, "solid": solid})
		add_child(asset)
		var attachments: Dictionary = KitLib.entry(asset_key).get("attachments", {})
		for key: String in attachments:
			var marker := Marker3D.new()
			var at: Array = attachments[key]
			marker.name = key.capitalize().replace(" ", "")
			marker.position = Vector3(at[0], at[1], at[2])
			add_child(marker)
	else:
		asset = Props.place(self, asset_key, Vector3.ZERO, 0, solid)
		if surface_swaps.is_empty():
			PbrRemat.apply(asset, wear)
		else:
			# Fold the remapped legacy surfaces together so the smaller palette also saves draws.
			var instance := asset.get_child(0) as MeshInstance3D
			var cache_key := [asset_key, wear, surface_swaps]
			if not _folded_meshes.has(cache_key):
				var remap := PbrRemat.table(wear)
				for from_key: String in surface_swaps:
					remap[from_key] = KitLib.worn(surface_swaps[from_key], wear)
				var mesh := MeshKit.new()
				mesh.add_mesh(instance.mesh, Transform3D.IDENTITY, remap)
				_folded_meshes[cache_key] = mesh.build()
			instance.mesh = _folded_meshes[cache_key]
