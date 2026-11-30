@tool
class_name MapRecord
extends MapPiece
## A readable record (see RecordNote.RECORDS).

@export var record_id := "":
	set(v):
		record_id = v
		update_configuration_warnings()
@export_enum("paper", "terminal", "board") var model := "paper":
	set(v):
		model = v
		refresh()

func _preview() -> Node3D:
	if model == "terminal":
		return prop_preview("terminal")
	return marker(Color(1.0, 0.95, 0.7), Vector3(1.2, 0.8, 0.03) if model == "board" else Vector3(0.22, 0.02, 0.3))

func emit(zone: Zone) -> void:
	zone.record_at(host(zone), host_xform(zone), record_id, model)

func _get_configuration_warnings() -> PackedStringArray:
	return [] if RecordNote.RECORDS.has(record_id) else PackedStringArray(["Unknown record: %s" % record_id])
