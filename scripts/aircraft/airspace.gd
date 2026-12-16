class_name Airspace
extends Node3D
## How the factions on the ground respond to aircraft they hear. Redline is the only faction
## with an air-defence doctrine today; the model is per post, not per map, so flying is never
## punished in itself. Each Redline post (Redline records grouped by `post_cell_m`) keeps a
## disturbance level fed by aircraft noise it can hear: lingering, landing, and above all
## shooting nearby raise it; it decays once the noise stops. A post moves through six states:
##
##   0 quiet         nothing heard worth reporting
##   1 noticed       rotor noise reported on their net (an intercept the player can read)
##   2 tracking      the post's members are sent to look at where it was heard
##   3 warned        the airspace around the post is declared closed, with a radio warning
##   4 engaging      the aircraft stayed inside a closed area after a warning: Redline is
##                   hostile to the player (the raid-wide alert the rest of the game uses)
##   5 interdiction  a rare call for an existing Redline air operation, once per raid at most
##
## Nothing is spawned because the player flies: every response needs a post that heard
## sustained or violent activity, and interdiction draws on the world-events budget. The level
## is never shown; FIELD OS shows only what was intercepted and which areas were declared.
## Tuning is in data/aircraft.json `airspace`.

const STATES := ["quiet", "noticed", "tracking", "warned", "engaging", "interdiction"]
const SURVEY_S := 2.0

var raid: Raid
## Post key -> {"key", "pos", "members": [record ids], "level", "state", "quiet_t", "warned"}.
var posts: Dictionary = {}
## Intercepted Redline traffic, newest last: {"t", "text"}.
var intercepts: Array = []
## Declared no-fly areas: {"pos", "radius", "until", "place"}. Kept after expiry as history.
var restrictions: Array = []
var interdictions := 0
var radio_sent := 0
var _survey_t := 0.0
var _radio_ready := 0.0
var _rng := RandomNumberGenerator.new()

static func cfg() -> Dictionary:
	return AircraftDB.section("airspace")

func begin(raid_: Raid) -> void:
	raid = raid_
	name = "Airspace"
	_rng.seed = hash("airspace-%d" % int(raid.conditions.get("seed", 1)))
	_survey()
	Stimuli.register(self)

func _exit_tree() -> void:
	Stimuli.unregister(self)

func now() -> float:
	return raid.elapsed if raid != null else 0.0

# ------------------------------------------------------------------ hearing

func hearing_mult() -> float:
	return 1.0e9

func on_stimulus(pos: Vector3, rad: float, kind: String, source: Node, _distance: float) -> void:
	if raid == null or raid.finished:
		return
	var weights: Dictionary = cfg().get("weights", {})
	if not weights.has(kind):
		return
	var a := _aircraft_of(source)
	if a == null or not _players(a):
		return
	var listen := minf(rad, float(cfg().get("listen_m", 900.0)))
	for post: Dictionary in posts.values():
		var d := Vector2(post.pos.x - pos.x, post.pos.z - pos.z).length()
		if d > listen:
			continue
		var add := float(weights[kind]) * sqrt(1.0 - d / maxf(listen, 1.0))
		post.level = minf(float(post.level) + add, float(cfg().get("max_level", 80.0)))
		post.quiet_t = 0.0
		post.heard_at = pos
		_advance(post, a)

## Shots fired from an aircraft count as gunshots; a rotor is "aircraft_<state>".
static func _aircraft_of(source: Node) -> Aircraft:
	if source is Aircraft:
		return source
	if source != null and is_instance_valid(source):
		var a = source.get("aircraft")
		if a is Aircraft:
			return a
	return null

func _players(a: Aircraft) -> bool:
	return is_instance_valid(a) and a.faction != Redline.FACTION and not a.has_meta("operation") and (a.faction == "player" or a.pilot() == raid.player)

# ------------------------------------------------------------------ posts

func _physics_process(dt: float) -> void:
	if raid == null or not raid.started or raid.finished:
		return
	_survey_t -= dt
	if _survey_t <= 0.0:
		_survey_t = SURVEY_S
		_survey()
	var c := cfg()
	for post: Dictionary in posts.values():
		post.quiet_t = float(post.quiet_t) + dt
		if post.quiet_t > float(c.get("decay_delay_s", 20.0)):
			post.level = maxf(0.0, float(post.level) - float(c.get("decay_per_s", 0.12)) * dt)
		_settle(post)

## Groups living Redline records into posts. A post that loses all members is dropped.
func _survey() -> void:
	if raid == null or raid.scav_director == null or raid.scav_director.sim == null:
		return
	var cell := float(cfg().get("post_cell_m", 220.0))
	var seen := {}
	for rec in raid.scav_director.sim.list_records():
		if not rec.alive or String(rec.faction) != Redline.FACTION:
			continue
		var p: Vector3 = rec.pos
		var key := "%d:%d" % [floori(p.x / cell), floori(p.z / cell)]
		if not seen.has(key):
			seen[key] = {"sum": Vector3.ZERO, "members": []}
		seen[key].sum += p
		seen[key].members.append(int(rec.id))
	for key in posts.keys():
		if not seen.has(key):
			posts.erase(key)
	for key in seen:
		var s: Dictionary = seen[key]
		var pos: Vector3 = s.sum / float(s.members.size())
		if not posts.has(key):
			posts[key] = {"key": key, "pos": pos, "members": s.members, "level": 0.0, "state": 0, "quiet_t": 999.0, "warned": false, "heard_at": pos}
		else:
			posts[key].pos = pos
			posts[key].members = s.members

func state_for(level: float) -> int:
	var t: Array = cfg().get("thresholds", [0, 4, 10, 20, 34, 52])
	var s := 0
	for i in range(1, mini(t.size(), STATES.size())):
		if level >= float(t[i]):
			s = i
	return s

## Rising: each new state does its thing once. Engaging needs the warning first and the
## aircraft inside a declared area; interdiction needs engaging first.
func _advance(post: Dictionary, a: Aircraft) -> void:
	var want := state_for(float(post.level))
	while int(post.state) < want:
		var next := int(post.state) + 1
		if next == 4 and not (post.warned and _inside_restriction(a.global_position)):
			return
		if next == 5 and int(post.state) < 4:
			return
		post.state = next
		_enter(post, next, a)

## Falling back is slower than rising (hysteresis), and a post never forgets a warning it gave.
func _settle(post: Dictionary) -> void:
	var t: Array = cfg().get("thresholds", [0, 4, 10, 20, 34, 52])
	var s := int(post.state)
	while s > 0 and float(post.level) < float(t[s]) * float(cfg().get("fall_fraction", 0.6)):
		s -= 1
	post.state = s

func _enter(post: Dictionary, s: int, a: Aircraft) -> void:
	var place := place_name(post.heard_at)
	var lines: Dictionary = cfg().get("intercepts", {})
	match s:
		1:
			_intercept(String(lines.get("noticed", "Rotor noise near %s.")) % place)
		2:
			_intercept(String(lines.get("tracking", "Team moving to check %s.")) % place)
			_send_to_look(post)
		3:
			post.warned = true
			var r := float(cfg().get("restriction_m", 650.0))
			restrictions.append({"pos": post.pos, "radius": r, "until": now() + float(cfg().get("restriction_s", 600.0)), "place": place_name(post.pos)})
			_intercept(String(lines.get("warned", "Airspace over %s closed. Turn back.")) % place_name(post.pos))
			_radio("warn")
		4:
			_intercept(String(lines.get("engaging", "Aircraft ignored the warning over %s. Weapons free.")) % place_name(post.pos))
			_radio("last")
			if not raid.redline_alert:
				raid.redline_alert = true
				if raid.scav_director != null:
					raid.scav_director.sim.set_redline_alert(true)
		5:
			_interdict(post, a)

func _send_to_look(post: Dictionary) -> void:
	var d := raid.scav_director
	if d == null or d.graph == null or d.graph.regions.is_empty():
		return
	var i: int = d.graph._nearest(post.heard_at)
	if i < 0:
		return
	var region := int(d.graph.regions[i].id)
	var n := 0
	for id in post.members:
		if n >= int(cfg().get("trackers", 2)):
			break
		d.sim.offer_objective(id, region, "inspect", float(cfg().get("track_s", 90.0)))
		n += 1

func _interdict(post: Dictionary, a: Aircraft) -> void:
	var c: Dictionary = cfg().get("interdiction", {})
	if interdictions >= int(c.get("max_per_raid", 1)) or now() < float(c.get("min_raid_s", 240.0)):
		return
	if _rng.randf() >= float(c.get("chance", 0.5)):
		return
	var ev = raid.world_events
	if ev == null or not ev.has_method("start"):
		return
	var region := -1
	if not ev.locations.is_empty():
		region = int(ev.nearest(a.global_position).id)
	for id in c.get("events", ["overwatch", "recon"]):
		var result: String = ev.start(String(id), region, true)
		if result.begins_with("started"):
			interdictions += 1
			_intercept(String(cfg().get("intercepts", {}).get("interdiction", "Air support requested over %s.")) % place_name(post.pos))
			_radio("inbound")
			return

# ------------------------------------------------------------------ what the player learns

func _intercept(text: String) -> void:
	intercepts.append({"t": now(), "text": text})
	var keep := int(cfg().get("intercept_keep", 8))
	while intercepts.size() > keep:
		intercepts.pop_front()

## Uncommon by design: a cooldown, a chance and the receiver's own spacing all apply.
func _radio(id: String) -> void:
	if raid.headless_test or now() < _radio_ready:
		return
	if _rng.randf() >= float(cfg().get("radio_chance", 0.7)):
		return
	var rx = raid.receiver()
	if rx != null and rx.request("rl_" + id, self):
		radio_sent += 1
		_radio_ready = now() + float(cfg().get("radio_cooldown_s", 150.0))

func _inside_restriction(at: Vector3) -> bool:
	for r in active_restrictions():
		if Vector2(at.x - r.pos.x, at.z - r.pos.z).length() <= float(r.radius):
			return true
	return false

func active_restrictions() -> Array:
	var out := []
	for r in restrictions:
		if float(r.until) > now():
			out.append(r)
	return out

## The nearest named place on the map, or a grid reference.
func place_name(at: Vector3) -> String:
	var best := ""
	var best_d := INF
	var md: Dictionary = raid.zone.map_data if raid != null and raid.zone != null else {}
	for p in md.get("pois", []):
		var pos: Vector2 = p.get("pos", Vector2.ZERO)
		var d := pos.distance_to(Vector2(at.x, at.z))
		if d < best_d:
			best_d = d
			best = String(p.get("name", ""))
	if best != "" and best_d < 600.0:
		return best
	return "grid %03d-%03d" % [posmod(int(at.x / 100.0), 1000), posmod(int(-at.z / 100.0), 1000)]

## Developer view: every post with its hidden level.
func debug_text() -> String:
	var lines := PackedStringArray(["airspace: %d posts, %d intercepts, %d restrictions (%d active), %d interdictions, %d radio" % [posts.size(), intercepts.size(), restrictions.size(), active_restrictions().size(), interdictions, radio_sent]])
	for post: Dictionary in posts.values():
		lines.append("  %s %s level %.1f %s members %d quiet %.0fs%s" % [post.key, place_name(post.pos), float(post.level), STATES[int(post.state)], (post.members as Array).size(), float(post.quiet_t), " warned" if post.warned else ""])
	return "\n".join(lines)
