class_name Hitbox
extends Area3D
## Damage zone attached to an actor's rig. Ballistic rays query layer 4 with
## collide_with_areas so hit location follows the animated body.

@export var zone := "torso"
@export var multiplier := 1.0
## Ballistic armor: rounds with penetration below this deal `armor_pass` of their damage.
@export var armor := 0.0
@export var armor_pass := 0.2
## Only armored when hit from the front hemisphere of the owner (dermal plating).
@export var armor_front_only := false
var actor: Node = null

static func make(owner_actor: Node, zone_: String, mult: float, shape: Shape3D, offset := Vector3.ZERO) -> Hitbox:
	var h := Hitbox.new()
	h.name = "Hitbox_" + zone_
	h.zone = zone_
	h.multiplier = mult
	h.actor = owner_actor
	h.collision_layer = 1 << 3
	h.collision_mask = 0
	h.monitoring = false
	h.monitorable = true
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position = offset
	h.add_child(cs)
	return h
