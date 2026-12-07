@tool
class_name MapRoom
extends MapPiece
## An indoor room. The origin is the middle of its floor. Sets the room's mood
## (ZoneGrade) and air space (ThermalWorld), and groups its furniture.

@export var size := Vector2(4, 4):
	set(v):
		size = v
		refresh()
## What the room is ("bedroom", "ward", "biolab"...). Picks the indoor mood.
@export var recipe := ""
## ZoneGrade mood while inside, when it differs from the one the recipe gives ("" for that one).
@export var mood := ""
## Whether the room is an air space of its own, and what kind.
@export var thermal := true
@export var thermal_kind := ""

func rect() -> Rect2:
	return Rect2(-size * 0.5, size)

func _preview() -> Node3D:
	return outline(size, Color(0.4, 0.8, 1.0))

func emit(zone: Zone) -> void:
	var xf := zone._rel_xform(self)
	var b := building()
	var label := String(b.name) if b != null else ""
	zone.interior_rooms.append({"xform": xf, "rect": rect(), "recipe": recipe, "mood": mood, "building": label})
	if thermal:
		zone.add_thermal_room(xf, rect(), thermal_kind, label, b != null and b.ruin)
