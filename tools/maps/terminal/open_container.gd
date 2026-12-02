extends RefCounted
## A walk-in 20 ft container with both doors swung out, the same size as the closed
## shipping_container prop so it can stand in its place under a stack.
## Local frame: long axis on Z, doors at +Z, floor at y 0 (the yard's own ground).

const W := 2.44
const H := 2.6
const D := 6.06
const PAINTS := ["metal_red", "rust", "metal_olive", "metal_blue", "metal_grey"]
## [hinge side, swing from closed in degrees]
const LEAVES := [[-1.0, 104.0], [1.0, 96.0]]
const LEAF_W := 1.1

## What goes in one: [prop, label, loot table].
const CARGO := [
	["crate", "Cargo Crate", "crate"], ["metal_crate", "Sealed Crate", "crate"], ["crate", "Freight Crate", "crate"],
	["boxes", "Boxed Goods", "scrap_bin"], ["food_box", "Ration Pallet", "food_supply"], ["electronics_case", "Electronics Case", "electronics_case"],
	["crate_mil", "Military Crate", "military_crate"], ["weapon_case", "Weapon Case", "weapon_crate"],
]
## How often each of the above turns up.
const CARGO_WEIGHT := [5, 4, 4, 3, 3, 2, 2, 1]
const LOOSE := ["loose_ammo", "loose_med", "loose_tech", "loose_ammo", "loose_valuable"]

static func draw(mk: MeshKit, paint: String) -> void:
	mk.box("plywood", Vector3(0, 0.018, 0), Vector3(W - 0.16, 0.036, D - 0.16))
	mk.box(paint, Vector3(0, H - 0.04, 0), Vector3(W - 0.1, 0.06, D - 0.1), 0.012)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			mk.box("rust", Vector3(sx * (W * 0.5 - 0.07), H * 0.5, sz * (D * 0.5 - 0.07)), Vector3(0.14, H, 0.14), 0.02)
		for y: float in [0.07, H - 0.07]:
			mk.box("rust", Vector3(sx * (W * 0.5 - 0.05), y, 0), Vector3(0.09, 0.14, D - 0.2), 0.012)
		mk.box(paint, Vector3(sx * (W * 0.5 - 0.06), H * 0.5, 0), Vector3(0.03, H - 0.22, D - 0.24))
		for i in 14:
			var z := -D * 0.5 + 0.34 + i * (D - 0.68) / 13.0
			mk.box(paint, Vector3(sx * (W * 0.5 - 0.032), H * 0.5, z), Vector3(0.03, H - 0.28, 0.2), 0.012)
	for sz: float in [-1.0, 1.0]:
		mk.box("rust", Vector3(0, H - 0.07, sz * (D * 0.5 - 0.05)), Vector3(W - 0.2, 0.14, 0.09), 0.012)
	mk.box("rust", Vector3(0, 0.07, -D * 0.5 + 0.05), Vector3(W - 0.2, 0.14, 0.09), 0.012)
	mk.box(paint, Vector3(0, H * 0.5, -D * 0.5 + 0.06), Vector3(W - 0.24, H - 0.22, 0.04))
	for leaf: Array in LEAVES:
		var xf := leaf_xf(leaf)
		mk.push(xf)
		mk.box(paint, Vector3.ZERO, Vector3(LEAF_W, H - 0.26, 0.05), 0.012)
		for x: float in [-0.28, 0.28]:
			mk.box("steel_dark", Vector3(x, 0, 0.043), Vector3(0.028, H - 0.44, 0.028))
			mk.box("steel_dark", Vector3(x, 0, -0.043), Vector3(0.028, H - 0.44, 0.028))
		mk.pop()

## A door leaf's frame: centred on the leaf, its width along local X.
static func leaf_xf(leaf: Array) -> Transform3D:
	var side: float = leaf[0]
	var a := deg_to_rad(float(leaf[1]))
	var along := Vector3(-side * cos(a), 0, sin(a))
	var hinge := Vector3(side * (W * 0.5 - 0.07), H * 0.5, D * 0.5 - 0.04)
	return Transform3D(Basis(along, Vector3.UP, along.cross(Vector3.UP)), hinge + along * (LEAF_W * 0.5 + 0.04))

## Collision boxes as [transform, size].
static func boxes() -> Array:
	var out: Array = [
		[Transform3D(Basis.IDENTITY, Vector3(0, H - 0.05, 0)), Vector3(W, 0.1, D)],
		[Transform3D(Basis.IDENTITY, Vector3(0, H * 0.5, -D * 0.5 + 0.07)), Vector3(W, H, 0.14)],
	]
	for sx: float in [-1.0, 1.0]:
		out.append([Transform3D(Basis.IDENTITY, Vector3(sx * (W * 0.5 - 0.06), H * 0.5, 0)), Vector3(0.12, H, D)])
	for leaf: Array in LEAVES:
		out.append([leaf_xf(leaf), Vector3(LEAF_W, H - 0.26, 0.07)])
	return out

static func pick(rng: RandomNumberGenerator) -> Array:
	var total := 0
	for w: int in CARGO_WEIGHT:
		total += w
	var roll := rng.randi() % total
	for i in CARGO.size():
		roll -= int(CARGO_WEIGHT[i])
		if roll < 0:
			return CARGO[i]
	return CARGO[0]
