extends Node
## Godot headless content gate. The native editor uses the same validator.
const Catalog := preload("res://scripts/campaign/quest_catalog.gd")

func _ready() -> void:
	var data := {}
	for family in Catalog.FAMILIES:
		data[family] = Catalog.read_json(Catalog.FAMILIES[family])
	var errors := Catalog.validate(data,Catalog.items(),Catalog.skills(),Catalog.evidence())
	for issue in errors:
		printerr("%s / %s / %s" % issue)
	print("Quest catalogue: %d dispatches, %d inquiries, %d endings, %d letters. %d errors." % [
		data.Dispatch.size(),data.Inquiry.size(),data.Ending.size(),data.Letter.size(),errors.size()])
	get_tree().quit(int(not errors.is_empty()))
