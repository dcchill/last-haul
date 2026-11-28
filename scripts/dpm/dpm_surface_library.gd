class_name DPMSurfaceLibrary
extends Resource
## The surface profiles, looked up by the collider's "surface" meta.

const PATH := "res://data/dpm/surfaces.tres"

@export var surfaces: Array[DPMSurface] = []
@export var fallback_id := "concrete"

var _by_id: Dictionary = {}
static var _shared: DPMSurfaceLibrary

static func shared() -> DPMSurfaceLibrary:
	if _shared == null:
		_shared = load(PATH) as DPMSurfaceLibrary
		if _shared == null:
			push_error("DPM: missing %s" % PATH)
			_shared = DPMSurfaceLibrary.new()
			_shared.surfaces.append(DPMSurface.new())
	return _shared

func lookup(id: String) -> DPMSurface:
	if _by_id.is_empty():
		for s in surfaces:
			_by_id[s.id] = s
	return _by_id.get(id, _by_id.get(fallback_id, surfaces[0]))
