class_name LDTypes
extends RefCounted
## Core types, enums, constants, and styling utilities for Level Designer.

enum ToolMode {
	SELECT,
	ROOM,
	CORRIDOR,
	DOOR,
	WINDOW,
	ERASE,
}

enum OpeningType {
	DOOR = 0,
	DOUBLE_DOOR = 1,
	WINDOW = 2,
	ARCHWAY = 3,
	SERVICE_HATCH = 4,
}

enum RoomCategory {
	ENTRANCE,
	CORRIDOR,
	OFFICE,
	LABORATORY,
	MEDICAL,
	STORAGE,
	UTILITY,
	SECURITY,
	STAIRWELL,
	RESTROOM,
	SPECIAL,
}

const ROOM_COLORS: Dictionary = {
	"entrance": Color(0.2, 0.6, 0.86, 0.45),
	"corridor": Color(0.5, 0.5, 0.55, 0.35),
	"office": Color(0.3, 0.7, 0.45, 0.45),
	"meeting": Color(0.35, 0.65, 0.55, 0.45),
	"lab": Color(0.4, 0.45, 0.9, 0.45),
	"biolab": Color(0.55, 0.35, 0.85, 0.45),
	"medical": Color(0.85, 0.3, 0.35, 0.45),
	"storage": Color(0.8, 0.65, 0.25, 0.45),
	"armory": Color(0.85, 0.45, 0.2, 0.45),
	"utility": Color(0.7, 0.5, 0.2, 0.45),
	"server": Color(0.25, 0.75, 0.75, 0.45),
	"security": Color(0.85, 0.25, 0.25, 0.45),
	"stairwell": Color(0.75, 0.3, 0.75, 0.55),
	"restroom": Color(0.3, 0.55, 0.75, 0.4),
	"break": Color(0.5, 0.7, 0.35, 0.45),
	"default": Color(0.4, 0.45, 0.5, 0.45),
}

static func get_room_color(room_type: String) -> Color:
	var t: String = room_type.to_lower()
	if ROOM_COLORS.has(t):
		return ROOM_COLORS[t]
	return ROOM_COLORS["default"]

static func opening_type_name(type: OpeningType) -> String:
	match type:
		OpeningType.DOOR: return "Door"
		OpeningType.DOUBLE_DOOR: return "Double Door"
		OpeningType.WINDOW: return "Window"
		OpeningType.ARCHWAY: return "Archway"
		OpeningType.SERVICE_HATCH: return "Service Hatch"
		_: return "Opening"
