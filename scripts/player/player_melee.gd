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
## The instant strike has been used since the last hit taken.
var _countered := false

func _ready() -> void:
	name = "Melee"

func damage() -> float:
	return BASE_DAMAGE * player.helix.mod("melee_damage_mult")

## Stamina one strike costs this survivor.
func cost() -> float:
	return STAMINA * player.character.mod("melee_stamina_mult")

## Just after being hit, a trained fighter's next strike is ready at once.
func countering() -> bool:
	var window := player.character.mod("counter_window")
	var since := Time.get_ticks_msec() / 1000.0 - player.condition.last_hit_time
	return window > 0.0 and not _countered and player.condition.last_hit_time > 0.0 and since <= window

## Starts a strike. Returns false when it can't be thrown right now.
func request() -> bool:
	var ready := _cd <= 0.0 or countering()
	for slot in player.helix.slots:
		if slot.active_t>0 and HelixDB.family(slot.family).region=="arms" and slot.family!="bone_spikes":
			return false
	if not Coop.authority() or player.helix.combat.route!="" or not ready or player.safe_mode or player.dead or player.condition.using_item() or player.carrying_bulky() or player.swimming():
		return false
	if player.weapons.state == "reloading":
		return false
	if player.stamina < cost() * 0.5:
		player.condition.notice.emit("Too winded to strike", "info")
		return false
	_countered = _cd > 0.0
	_cd = COOLDOWN * player.character.mod("melee_cooldown_mult")
	_pending = WINDUP
	player._spend_stamina(cost())
	player.thermal.add_exertion(900.0)
	player.helix.hostility = 8.0
	player.weapons.melee_motion()
	Sfx.play("swipe", -8.0, 0.1)
	return true

func _physics_process(dt: float) -> void:
	_cd = maxf(0.0, _cd - dt)
	if _cd <= 0.0:
		_countered = false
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
	var foe := actor as Infected
	var attacking := foe != null and foe.state in [Infected.S.ATTACK, Infected.S.CHARGE]
	var alive := foe != null and foe.state != Infected.S.DEAD
	var res: Dictionary = actor.apply_hit(info, best)
	if alive:
		if player.helix.is_active("bone_spikes"):
			player.helix.credit("bone_spikes")
		_learn(foe, attacking, res.get("killed", false))
		if not res.get("killed", false):
			foe.unbalance(player.character.mod("melee_stagger"))
			if attacking and player.character.flag("grapple"):
				foe.break_attack()
	if "velocity" in actor and not res.get("killed", false):
		actor.velocity += Vector3(look.x, 0.0, look.z).normalized() * SHOVE * sqrt(player.helix.mod("melee_damage_mult")) * player.character.mod("melee_shove_mult")
	Sfx.play_at("impact_armor" if info.blocked_by_armor else "impact_flesh", best.global_position, -2.0, 25.0)
	Stimuli.emit(best.global_position, 8.0, "impact", player)
	struck.emit("kill" if res.get("killed", false) else ("armor" if info.blocked_by_armor else "hit"))
	return actor

func _learn(foe: Infected, attacking: bool, killed: bool) -> void:
	var id := str(foe.get_instance_id())
	player.character.award("melee_hit", {"source": id})
	if attacking:
		player.character.award("melee_defend", {"source": id})
	if killed:
		player.character.award("melee_kill", {"source": id})

func _clear_path(from: Vector3, to: Vector3) -> bool:
	var rq := PhysicsRayQueryParameters3D.create(from, to, 1)
	rq.exclude = [player.get_rid()]
	return player.get_world_3d().direct_space_state.intersect_ray(rq).is_empty()
