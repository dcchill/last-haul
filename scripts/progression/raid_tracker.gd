class_name RaidTracker
extends Node
## Watches one player during a raid on behalf of their progression. It sets the situations that
## conditional effects depend on, awards experience for things no single action reports (evading,
## covering ground, recovering from exposure), gathers what trained senses pick up, and keeps
## the experience feed and the mid-raid checkpoint. It only reads gameplay state.

const STEP := 0.2
const PRESSURE_HIT_S := 6.0
const PRESSURE_RANGE := 18.0
const SLIP_NEAR := 14.0
const SLIP_CLEAR := 22.0
const SPOT_RANGE := 40.0
const OBSERVE_RANGE := 25.0
const OBSERVE_S := 4.0
const GROUND_CELL := 8.0
## A sound is placed by ear for this long.
const CUE_S := 1.2
## Walls muffle: movement behind one is heard from this share of the distance.
const OCCLUDED := 0.45
const FEED_S := 1.6
## Sounds loud enough for a trained ear to place wherever they are heard.
const LOUD := ["gunshot", "scream", "roar", "door_bash", "machinery", "slam", "engine", "horn", "explosion"]
const HUNTING := [Infected.S.CHASE, Infected.S.ATTACK, Infected.S.CHARGE, Infected.S.STALK]
const CALM := [Infected.S.REST, Infected.S.IDLE, Infected.S.PATROL, Infected.S.RETURN]
const GLARE_HATS := ["cloth_sunhat"]

var player: Player
var character: CharacterProgression

## Sounds placed by ear: [{pos, strength, heavy, t}]. Drawn by the HUD.
var cues: Array = []
## Directions of infected watching the player, when they can feel it.
var watchers: Array = []
## The infected being looked at with a clear view, or null.
var looking_at: Infected = null
## Experience line waiting to be shown, and what is showing: [{text, t}].
var feed: Array = []

var _t := 0.0
var _seen: Dictionary = {}
var _observing: Infected = null
var _observe_t := 0.0
var _worst_exposure := 0
var _gains: Dictionary = {}
var _feed_t := 0.0
var _checkpoint_t := 0.0

func _ready() -> void:
	name = "Tracker"
	character.xp_gained.connect(_on_xp)
	character.leveled.connect(_on_level)
	Sfx.hearing = character.mod("hearing_range_mult")

func _exit_tree() -> void:
	character.xp_gained.disconnect(_on_xp)
	character.leveled.disconnect(_on_level)
	character.clear_conditions()
	Sfx.hearing = 1.0

func _physics_process(dt: float) -> void:
	if player.dead or player.safe_mode:
		return
	_t -= dt
	for c in cues:
		c.t -= dt
	cues = cues.filter(func(c): return c.t > 0.0)
	_update_feed(dt)
	if _t > 0.0:
		return
	_t = STEP
	update(STEP)

## One tracking step. Separate from the frame so tests can drive it.
func update(dt: float) -> void:
	if player.safe_mode:
		return
	_update_conditions()
	_update_ground()
	_update_exposure()
	_update_infected(dt)

# ------------------------------------------------------------------ situations

func _update_conditions() -> void:
	var dusk := Game.raid != null and String(Game.raid.conditions.get("time", "day")) == "dusk"
	character.set_condition("dusk", dusk)
	character.set_condition("glare", not dusk and outdoors() and not shaded())
	character.set_condition("light_load", player.carried_weight() < player.carry_comfort() * 0.5)
	character.set_condition("under_pressure", under_pressure())
	var held := player.weapons.stack.id if player.weapons != null and player.weapons.stack != null else ""
	character.set_condition("specialty", held != "" and PerkDB.family_of(held) == String(character.perk_params.get("specialist", "-")))

func outdoors() -> bool:
	var th := player.thermal
	return th != null and th.world != null and th.world.innermost(player.global_position + Vector3.UP) == null

## Wearing something with a brim.
func shaded() -> bool:
	var hat: ItemStack = player.loadout.slots.get("head") if player.loadout else null
	return hat != null and hat.id in GLARE_HATS

func under_pressure() -> bool:
	if Time.get_ticks_msec() / 1000.0 - player.condition.last_hit_time < PRESSURE_HIT_S and player.condition.last_hit_time > 0.0:
		return true
	for e in _infected():
		if e.state in HUNTING and e.target == player and e.flat_dist(player.global_position) < PRESSURE_RANGE:
			return true
	return false

func _infected() -> Array:
	if Game.raid == null:
		return []
	return Game.raid.infected.filter(func(e): return is_instance_valid(e) and e.state != Infected.S.DEAD)

# ------------------------------------------------------------------ experience

func _update_ground() -> void:
	var v := Vector2(player.velocity.x, player.velocity.z).length()
	if v < 0.5 or not player.dpm.state.grounded:
		return
	character.award("ground", {"source": cell()})

## The 8 m square the player is in, as an anti-farming key for movement.
func cell() -> String:
	var p := player.global_position / GROUND_CELL
	return "%d,%d,%d" % [floori(p.x), floori(p.y), floori(p.z)]

func _update_exposure() -> void:
	if player.thermal == null:
		return
	var lv := int(player.thermal.body.condition().level)
	_worst_exposure = maxi(_worst_exposure, lv)
	if lv == 0:
		if _worst_exposure >= 2:
			character.award("recover_exposure", {"scale": 0.5 * _worst_exposure})
		_worst_exposure = 0

func _update_infected(dt: float) -> void:
	watchers.clear()
	var pos := player.global_position
	var look := player.look_dir()
	var eye := player.eye_pos()
	var hear := character.mod("sound_cues")
	var feel := character.mod("watched_range")
	var best: Infected = null
	var best_dot := 0.95
	for e: Infected in _infected():
		var id := str(e.get_instance_id())
		var d := e.global_position.distance_to(pos)
		var s: Dictionary = _seen.get(id, {"hunted": false, "near": false, "spoiled": false})
		if e.target == player and e.state in HUNTING or (e.awareness >= 0.5 and e.state in [Infected.S.INVESTIGATE, Infected.S.SEARCH]):
			s.hunted = true
		elif s.hunted and e.state in CALM and not e.sees_target:
			s.hunted = false
			character.award("evade", {"source": id})
		if e.awareness >= 0.6 or e.sees_target:
			s.spoiled = s.near
		if d < SLIP_NEAR and e.state in CALM and e.awareness < 0.35 and not e.sleeping:
			s.near = true
		elif d > SLIP_CLEAR and s.near:
			if not s.spoiled:
				character.award("slip_past", {"source": id})
			s.near = false
			s.spoiled = false
		_seen[id] = s
		var to := e.global_position + Vector3.UP * e.height * 0.6 - eye
		var dot := look.dot(to.normalized())
		if d < SPOT_RANGE and dot > best_dot:
			best_dot = dot
			best = e
		if d <= maxf(hear, feel):
			var sig: Dictionary = e.sense_signature()
			if not sig.moving and not sig.vocal:
				continue
			var clear := e.line_of_sight(e.eye_pos(), eye)
			if d <= hear * (1.0 if clear else OCCLUDED):
				_cue(e.global_position, clampf(1.0 - d / hear, 0.2, 1.0), bool(sig.heavy))
			# Only something in plain sight of the player can be felt watching, and never from
			# the direction they are already looking.
			if feel > 0.0 and d <= feel and clear and e.sees_target and dot < 0.5:
				watchers.append((e.global_position - pos).normalized())
	_update_look(best, eye, dt)

func _update_look(e: Infected, eye: Vector3, dt: float) -> void:
	looking_at = e if e != null and e.line_of_sight(eye, e.global_position + Vector3.UP * e.height * 0.6) else null
	if looking_at == null or looking_at.state not in CALM:
		_observing = null
		return
	var id := str(looking_at.get_instance_id())
	if looking_at.awareness < 0.35:
		character.award("spot_threat", {"source": id})
	if looking_at.flat_dist(player.global_position) > OBSERVE_RANGE or looking_at.awareness >= 0.6:
		return
	if looking_at != _observing:
		_observing = looking_at
		_observe_t = 0.0
	_observe_t += dt
	if _observe_t >= OBSERVE_S:
		character.award("observe", {"source": looking_at.kind})

# ------------------------------------------------------------------ senses

## A world sound that reached the player (Stimuli, through Player.on_stimulus).
func heard(pos: Vector3, radius: float, kind: String, source: Node, d: float) -> void:
	if source == player:
		return
	var near := d <= character.mod("sound_cues")
	if character.flag("sound_cues") and (kind in LOUD or near):
		_cue(pos, clampf(1.0 - d / maxf(radius, 1.0), 0.2, 1.0), kind in ["roar", "slam"])

func _cue(pos: Vector3, strength: float, heavy: bool) -> void:
	var known := heavy and character.flag("cue_identify")
	for c in cues:
		if (c.pos as Vector3).distance_to(pos) < 2.5:
			c.pos = pos
			c.strength = strength
			c.heavy = known
			c.t = CUE_S
			return
	cues.append({"pos": pos, "strength": strength, "heavy": known, "t": CUE_S})

# ------------------------------------------------------------------ feedback

func _on_xp(skill: String, amount: float) -> void:
	_gains[skill] = float(_gains.get(skill, 0.0)) + amount

func _on_level(skill: String, level: int) -> void:
	var text := "%s %d" % [SkillDB.skill_name(skill), level]
	if level in SkillDB.milestones():
		text += ". A specialization is waiting in the settlement"
	if Game.raid != null:
		Game.raid.notify(text, "good")
	_checkpoint()

func _checkpoint() -> void:
	if player.character == Profile.character:
		Profile.checkpoint_character()

## Small gains are added up and shown together, so the feed never becomes a ticker.
func _update_feed(dt: float) -> void:
	for f in feed:
		f.t -= dt
	feed = feed.filter(func(f): return f.t > 0.0)
	_feed_t -= dt
	_checkpoint_t += dt
	if _checkpoint_t >= SkillDB.num("checkpoint_s", 60.0):
		_checkpoint_t = 0.0
		_checkpoint()
	if _feed_t > 0.0:
		return
	_feed_t = FEED_S
	for s in _gains.keys():
		if float(_gains[s]) >= 3.0:
			feed.push_front({"text": "+%d %s" % [int(_gains[s]), SkillDB.skill_name(s)], "t": 3.2})
			_gains.erase(s)
	if feed.size() > 4:
		feed.resize(4)
