@tool
class_name ArchGenExtrude
extends RefCounted
## Linear service runs along local +x: ventilation duct, cable tray, conduit bundle. The run
## hangs from a wall face at the ceiling line (mount "top", socket hang_top) or is mounted at
## a chosen height on the face (mount "mid", socket trim_mid). The body lies on +z, the room
## side. Parameters: profile (duct | tray | conduit), length, w, h, count, mount.

static func resolve(part: ArchPart) -> void:
	var p := part.params
	var L: float = p.length
	var h := _height(p)
	var w := _depth(p)
	part.size = Vector3(L, h, w)
	var top := str(p.mount) == "top"
	var kind := "hang_top" if top else "trim_mid"
	part.sockets["mount"] = ArchSocket.make("mount", kind, Vector3(L * 0.5, 0.0 if top else 0.0, 0), Vector3.FORWARD, L, h)

static func _height(p: Dictionary) -> float:
	match str(p.profile):
		"tray": return maxf(float(p.h), 0.05)
		"conduit": return float(p.h)
		_: return float(p.h)

static func _depth(p: Dictionary) -> float:
	match str(p.profile):
		"conduit": return float(p.h) * int(p.count) * 1.4
		_: return float(p.w)

static func build_mesh(part: ArchPart, buf: ArchMeshBuf) -> void:
	var p := part.params
	var L: float = p.length
	var h := _height(p)
	var w := _depth(p)
	var y0 := -h if str(p.mount) == "top" else 0.0
	match str(p.profile):
		"duct":
			buf.box("surface", Vector3(L * 0.5, y0 + h * 0.5, w * 0.5), Vector3(L, h, w))
			var n := maxi(1, floori(L / 1.2))
			for i in range(0, n + 1):
				var x := clampf(L * i / n, 0.03, L - 0.03)
				buf.box("detail", Vector3(x, y0 + h * 0.5, w * 0.5), Vector3(0.05, h + 0.05, w + 0.05), false)
		"tray":
			var th := 0.012
			var poly := PackedVector2Array([Vector2(0, y0), Vector2(w, y0), Vector2(w, y0 + h), Vector2(w - th, y0 + h), Vector2(w - th, y0 + th), Vector2(th, y0 + th), Vector2(th, y0 + h), Vector2(0, y0 + h)])
			buf.extrude_x("surface", poly, 0.0, L)
			for i in 3:
				var cz := w * (0.25 + 0.25 * i)
				buf.extrude_x("detail", ArchMeshBuf.ngon(Vector2(cz, y0 + th + 0.014), 0.014, 6), 0.0, L)
			var rungs := maxi(1, floori(L / 0.45))
			for i in range(rungs + 1):
				buf.box("trim", Vector3(clampf(L * i / rungs, 0.01, L - 0.01), y0 + th * 0.5, w * 0.5), Vector3(0.02, th, w), false)
		"conduit":
			var n := int(p.count)
			var dia := float(p.h)
			for i in n:
				var cz := dia * 0.7 + dia * 1.4 * i
				buf.extrude_x("surface", ArchMeshBuf.ngon(Vector2(cz, y0 + dia * 0.5), dia * 0.5, 8), 0.0, L)
			var clamps := maxi(1, floori(L / 0.6))
			for i in range(clamps + 1):
				buf.box("detail", Vector3(clampf(L * i / clamps, 0.03, L - 0.03), y0 + dia * 0.5, w * 0.5), Vector3(0.03, dia + 0.02, w), false)
