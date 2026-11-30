@tool
class_name MeshKitShapes
extends RefCounted
## Reusable 2D profiles for MeshKit.extrude.

static func ear() -> PackedVector2Array:
	return PackedVector2Array([Vector2(0, 0), Vector2(0.05, 0.03), Vector2(0.13, 0.1), Vector2(0.16, 0.16), Vector2(0.1, 0.13), Vector2(0.04, 0.09), Vector2(-0.01, 0.05)])

## Regular n-gon (for nuts, pipes seen end-on, signs).
static func ngon(n: int, r: float, phase := 0.0) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in n:
		var a := TAU * i / n + phase
		p.append(Vector2(cos(a), sin(a)) * r)
	return p

static func rect(w: float, h: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(-w / 2, -h / 2), Vector2(w / 2, -h / 2), Vector2(w / 2, h / 2), Vector2(-w / 2, h / 2)])
