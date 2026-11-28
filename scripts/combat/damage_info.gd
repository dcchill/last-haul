class_name DamageInfo
extends RefCounted
## A single damage event. Shared by ballistic, melee and environmental damage so
## every receiver (player, infected, destructible) handles one shape of data.

enum Kind { BALLISTIC, MELEE, ENVIRONMENT }

var amount: float = 0.0
var penetration: float = 0.0
var kind: int = Kind.BALLISTIC
var zone: String = "torso"
## Body region for player injuries. Empty means work it out from point and direction.
var limb: String = ""
var point: Vector3 = Vector3.ZERO
var direction: Vector3 = Vector3.FORWARD
var source: Node = null
var weapon_id: String = ""
## Melee extras
var bleed_chance: float = 0.0
var exposure: float = 0.0
var knockback: float = 0.0
## Filled in by the receiver for feedback.
var blocked_by_armor := false
var lethal := false

static func ballistic(amount_: float, pen: float, point_: Vector3, dir: Vector3, src: Node, weapon: String = "") -> DamageInfo:
	var d := DamageInfo.new()
	d.amount = amount_
	d.penetration = pen
	d.kind = Kind.BALLISTIC
	d.point = point_
	d.direction = dir
	d.source = src
	d.weapon_id = weapon
	return d

static func melee(amount_: float, point_: Vector3, dir: Vector3, src: Node, bleed := 0.0, exposure_ := 0.0) -> DamageInfo:
	var d := DamageInfo.new()
	d.amount = amount_
	d.kind = Kind.MELEE
	d.point = point_
	d.direction = dir
	d.source = src
	d.bleed_chance = bleed
	d.exposure = exposure_
	return d
