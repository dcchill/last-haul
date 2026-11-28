class_name PlayerMelee
extends Node
## Close-quarters strike with the weapon stock or a fist. It's quick, costs stamina,
## shoves the target, and is weak unless HELIX Overdrive is driving the muscles.
## Hits resolve against the same hitboxes and armor as ballistic damage. Brute frontal
## plating shrugs off a strike just as it does a low-penetration round.

signal struck(kind: String)

const BASE_DAMAGE := 20.0
const REACH := 1.25
const RADIUS := 0.5
const COOLDOWN := 0.85
const WINDUP := 0.12
const STAMINA := 12.0
const SHOVE := 2.2

var player: Player
var _cd := 0.0
var _pending := -1.0

func _ready() -> void:
	name = "Melee"

func damage() -> float:
	return BASE_DAMAGE * player.helix.mod("melee_damage_mult")

## Starts a strike. Returns false when it can't be thrown right now.
func request() -> bool:
	if _cd > 0.0 or player.dead or player.condition.using_item() or player.carrying_bulky():
		return false
	if player.weapons.state == "reloading":
		return false
	if player.stamina < STAMINA * 0.5:
		player.condition.notice.emit("Too winded to strike", "info")
		return false
	_cd = COOLDOWN
	_pending = WINDUP
	player._spend_stamina(STAMINA)
	player.thermal.add_exertion(900.0)
	player.weapons.melee_motion()
	Sfx.play("swipe", -8.0, 0.1)
	return true

func _physics_process(dt: float) -> void:
	_cd = maxf(0.0, _cd - dt)
	if _pending > 0.0:
		_pending -= dt
		if _pending <= 0.0:
			resolve()

## Resolves the strike immediately (also used by tests). Returns the struck actor or null.
func resolve() -> Node:
	_pending = -1.0
	var eye := player.eye_pos()
	var look := player.look_dir()
	var space := player.get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = RADIUS
	q.shape = sphere
	q.transform = Transform3D(Basis(), eye + look * REACH)
	q.collision_mask = 1 << 3
	q.collide_with_areas = true
	q.collide_with_bodies = false
	var best: Hitbox = null
	var best_d := 999.0
	for r in space.intersect_shape(q, 24):
		var hb := r.collider as Hitbox
		if hb == null or hb.actor == null or not is_instance_valid(hb.actor) or hb.actor == player or not hb.actor.has_method("apply_hit"):
			continue
		var d := eye.distance_to(hb.global_position)
		if d < best_d and _clear_path(eye, hb.global_position):
			best = hb
			best_d = d
	if best == null:
		return null
	var info := DamageInfo.melee(damage(), best.global_position, look, player)
	info.zone = best.zone
	info.weapon_id = "melee"
	var actor: Node = best.actor
	var res: Dictionary = actor.apply_hit(info, best)
	if "velocity" in actor and not res.get("killed", false):
		actor.velocity += Vector3(look.x, 0.0, look.z).normalized() * SHOVE * sqrt(player.helix.mod("melee_damage_mult"))
	Sfx.play_at("impact_armor" if info.blocked_by_armor else "impact_flesh", best.global_position, -2.0, 25.0)
	Stimuli.emit(best.global_position, 8.0, "impact", player)
	struck.emit("kill" if res.get("killed", false) else ("armor" if info.blocked_by_armor else "hit"))
	return actor

func _clear_path(from: Vector3, to: Vector3) -> bool:
	var rq := PhysicsRayQueryParameters3D.create(from, to, 1)
	rq.exclude = [player.get_rid()]
	return player.get_world_3d().direct_space_state.intersect_ray(rq).is_empty()
