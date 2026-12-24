// Sim facade, SimState helpers and the ScavRegistry.
#include "sim.h"

#include <algorithm>
#include <cmath>

namespace scav {

const char *const CMD_NAMES[(int)Cmd::COUNT] = {"move", "stop", "face", "attack", "suppress", "cease_fire", "reload", "switch_weapon", "find_cover", "hold_cover", "interact", "use_item", "stance", "look_around", "freeze", "bark", "cancel"};
const char *const REQ_NAMES[(int)Req::COUNT] = {"activate", "deactivate", "loot_transfer", "consume", "corpse", "sound", "ammo_spent", "arrival", "apply_health", "reload", "equip_best"};
const char *const OBJ_NAMES[(int)ObjType::COUNT] = {"none", "resupply", "travel", "shelter", "patrol", "protect", "inspect", "respond"};
const char *const REGION_KIND_NAMES[(int)RegionKind::COUNT] = {"outdoor", "building", "camp", "poi", "trail", "shelter"};

// ------------------------------------------------------------------ SimState

int8_t SimState::relation(int fa, int fb) const {
	if (fa == FACTION_PLAYER || fb == FACTION_PLAYER) {
		if (fa == fb) return 1;
		int other = fa == FACTION_PLAYER ? fb : fa;
		if (!redline_alert && other >= 0 && other == cfg.factions.index("redline")) return 0;
		return -1;
	}
	return cfg.factions.get(fa, fb);
}

bool SimState::hostile(const ScavRecord &r, const Actor &a) const {
	if (!a.alive || a.id == r.id) return false;
	if (a.provoked_redline && a.kind == ActorKind::PLAYER && r.faction >= 0 && r.faction == cfg.factions.index("redline")) return true;
	return relation(r.faction, a.faction) < 0;
}

float SimState::player_distance(const Vec3 &point) const {
	float best = 1e9f;
	for (Id id : players) {
		auto it = actors.find(id);
		if (it != actors.end() && it->second.alive && it->second.present) {
			best = std::min(best, point.dist(it->second.pos));
		}
	}
	return best;
}

void SimState::push_trace(TraceEntry e) {
	if (!trace_on) return;
	trace.push_back(std::move(e));
	while (trace.size() > trace_cap) trace.pop_front();
}

Command &SimState::command(ScavRecord &r, Cmd type) {
	Command c;
	c.scav = r.id;
	c.gen = r.generation;
	c.seq = ++cmd_seq;
	c.type = type;
	r.action.cmd_seq = c.seq;
	if (r.action.first_seq == 0) r.action.first_seq = c.seq;
	if (type == Cmd::MOVE) r.action.move_seq = c.seq;
	commands.push_back(c);
	metrics.commands++;
	return commands.back();
}

Request &SimState::request(Req type, Id scav) {
	Request q;
	q.type = type;
	q.scav = scav;
	if (const ScavRecord *r = rec(scav)) q.gen = r->generation;
	requests.push_back(q);
	metrics.requests++;
	return requests.back();
}

void Metrics::push_tick(double ms) {
	if (window.size() < 600) {
		window.push_back((float)ms);
	} else {
		window[window_pos] = (float)ms;
		window_pos = (window_pos + 1) % window.size();
	}
}

// ------------------------------------------------------------------ registry

Id ScavRegistry::create(SimState &s, const SpawnDesc &d) {
	ScavRecord r;
	r.id = (Id)s.records.size() + 1;
	r.seed = personality_seed(s.raid_seed, r.id);
	r.pers = generate_personality(s.raid_seed, r.id, s.cfg.personality);
	r.psych = initial_psych(r.pers);
	int f = s.cfg.factions.index(d.faction);
	if (f < 0) f = s.cfg.factions.add(d.faction); // unknown factions are hostile to everyone else
	r.faction = f;
	r.squad_key = d.squad_key;
	r.coat = d.coat;
	r.label = d.label;
	r.pos = d.pos;
	r.home = d.pos;
	r.yaw = d.yaw;
	r.patrol = d.patrol;
	r.max_hp = d.max_hp > 1.0f ? d.max_hp : 100.0f;
	r.hp = r.max_hp;
	r.rep = Rep::ABSTRACT;
	r.tier = Tier::ABSTRACT;
	r.rep_since = s.now;
	r.last_psych = s.now;
	r.last_decide = s.now;
	r.action.id = A_IDLE;
	r.action.status = ActStatus::SUCCESS;
	// Start most people a little hungry or thirsty, independently, so needs do not all peak at once.
	Rng roll(r.seed, 77);
	r.hunger = roll.range(0.05f, 0.45f);
	r.thirst = roll.range(0.05f, 0.45f);
	r.psych.v[FATIGUE] = roll.range(0.0f, 30.0f);
	// Stagger the first decision and perception so a population never thinks in unison.
	r.next_decide = s.now + roll.range(0.0f, 1.0f);
	r.next_perceive = s.now + roll.range(0.0f, 0.3f);
	r.next_abstract = r.next_decide;
	s.records.push_back(r);
	Actor a;
	a.id = r.id;
	a.kind = ActorKind::SCAV;
	a.faction = f;
	a.pos = d.pos;
	a.present = false;
	s.actors[a.id] = a;
	return r.id;
}

void ScavRegistry::kill(SimState &s, ScavRecord &r, Id killer, bool abstract_death) {
	if (!r.alive) return;
	r.alive = false;
	r.killer = killer;
	r.died_t = s.now;
	r.hp = 0.0f;
	r.generation++;
	Rep was = r.rep;
	r.rep = Rep::DEAD;
	r.tier = Tier::DORMANT;
	r.rep_since = s.now;
	r.action.status = ActStatus::CANCELLED;
	if (Actor *a = s.actor(r.id)) {
		a->alive = false;
	}
	// Free anything it had claimed.
	s.reservations.erase(std::remove_if(s.reservations.begin(), s.reservations.end(), [&](const Reservation &v) { return v.holder == r.id; }), s.reservations.end());
	r.reserved = 0;
	// Everyone forgets the dead as a live threat.
	s.forget_actor(r.id);
	// Allies close enough to know react now; others find out from the body.
	if (Group *g = s.group_of(r)) {
		for (Id m : g->members) {
			ScavRecord *o = s.rec(m);
			if (!o || !o->alive || o->id == r.id) continue;
			if (o->pos.dist(r.pos) < 60.0f) {
				psych_event(o->psych, o->pers, PsyEvent::ALLY_DIED, 1.0f, s.cfg.psych);
				o->ally_died_t = s.now;
				o->urgent = true;
			}
		}
	}
	// A body that dies in the data-only simulation must still exist in the world, with what
	// it carried, where it fell.
	if (abstract_death || was != Rep::PHYSICAL) {
		Request &q = s.request(Req::CORPSE, r.id);
		q.gen = r.generation;
		q.pos = r.pos;
		q.f0 = r.yaw;
	}
	TraceEntry e;
	e.t = s.now;
	e.scav = r.id;
	e.kind = 1;
	e.text = abstract_death ? "died offscreen" : "died";
	s.push_trace(e);
}

size_t ScavRegistry::living(const SimState &s) const {
	size_t n = 0;
	for (const ScavRecord &r : s.records)
		if (r.alive) n++;
	return n;
}

// ------------------------------------------------------------------ facade

std::vector<std::string> Sim::configure(const SimConfig &in) {
	std::vector<std::string> issues;
	SimConfig c = in;
	if (c.personality.concentration < 1.0f) {
		issues.push_back("personality.concentration below 1 makes extremes common; clamped to 1");
		c.personality.concentration = 1.0f;
	}
	for (int i = 1; i < 4; i++) {
		if (c.psych.thresholds[i] <= c.psych.thresholds[i - 1]) {
			issues.push_back("psych.thresholds must rise; reset to defaults");
			float d[4] = {25, 50, 75, 90};
			for (int k = 0; k < 4; k++) c.psych.thresholds[k] = d[k];
			break;
		}
	}
	for (int t = 0; t < (int)Tier::COUNT; t++) {
		if (c.scheduler.decide_max[t] < c.scheduler.decide_min[t]) {
			issues.push_back(std::string("scheduler cadence range inverted for ") + TIER_NAMES[t]);
			std::swap(c.scheduler.decide_min[t], c.scheduler.decide_max[t]);
		}
	}
	if (c.scheduler.budget_ms <= 0.0f) {
		issues.push_back("scheduler.budget_ms must be positive; set to 1");
		c.scheduler.budget_ms = 1.0f;
	}
	if (c.lod.deactivate_m <= c.lod.activate_m) {
		issues.push_back("lod.deactivate_m must exceed lod.activate_m for hysteresis; widened");
		c.lod.deactivate_m = c.lod.activate_m + 25.0f;
	}
	if (c.groups.max_size < 1 || c.groups.max_size > 5) {
		issues.push_back("groups.max_size must be 1..5; clamped");
		c.groups.max_size = std::max(1, std::min(5, c.groups.max_size));
	}
	size_t n = c.factions.names.size();
	if (c.factions.rel.size() != n * n) {
		issues.push_back("faction table is not square; reset");
		c.factions = FactionTable();
	}
	for (int a = 0; a < A_COUNT; a++) {
		ActionDef &d = c.actions[a];
		if (!std::isfinite(d.base)) d.base = 0.0f;
		for (Consideration &k : d.cons) {
			if (k.input >= IN_COUNT) {
				issues.push_back(std::string("action ") + ACTION_NAMES[a] + " reads an unknown input; dropped");
				k.weight = 0.0f;
				k.input = IN_ONE;
			}
			if (!std::isfinite(k.weight)) k.weight = 0.0f;
		}
		if (d.commit_s < 0.0f) d.commit_s = 0.0f;
		if (d.max_s < d.commit_s) d.max_s = d.commit_s + 1.0f;
	}
	st.cfg = c;
	st.metrics.budget_ms = c.scheduler.budget_ms;
	st.trace_on = c.debug;
	return issues;
}

void Sim::begin(uint64_t raid_seed) {
	SimConfig keep = st.cfg;
	st = SimState();
	st.cfg = keep;
	st.raid_seed = raid_seed;
	st.rng.reseed(raid_seed, 9);
	st.metrics.budget_ms = keep.scheduler.budget_ms;
	st.trace_on = keep.debug;
	st.next_arrival = keep.world.arrival_start_s;
}

uint32_t Sim::add_region(const Region &in) {
	Region r = in;
	r.id = (uint32_t)st.regions.size();
	r.links.clear();
	r.loot_targets.clear();
	r.component = -1;
	st.regions.push_back(r);
	return r.id;
}

uint32_t Sim::add_link(uint32_t a, uint32_t b, const std::vector<Vec3> &path) {
	if (a >= st.regions.size() || b >= st.regions.size() || a == b) return NO_INDEX;
	uint32_t existing = graph.link_between(st, a, b);
	if (existing != NO_INDEX) return existing;
	Link l;
	l.a = a;
	l.b = b;
	l.path = path;
	float len = 0.0f;
	for (size_t i = 1; i < path.size(); i++) len += path[i].dist(path[i - 1]);
	l.length = len > 0.0f ? len : st.regions[a].center.dist(st.regions[b].center);
	uint32_t li = (uint32_t)st.links.size();
	st.links.push_back(l);
	st.regions[a].links.push_back(li);
	st.regions[b].links.push_back(li);
	return li;
}

std::vector<std::string> Sim::finish_regions() {
	std::vector<std::string> issues = graph.validate(st);
	for (ScavRecord &r : st.records) r.region = graph.nearest(st, r.pos);
	for (LootTarget &t : st.loot) t.region = graph.nearest(st, t.pos);
	return issues;
}

Id Sim::spawn(const SpawnDesc &d) {
	Id id = registry.create(st, d);
	ScavRecord &r = *st.rec(id);
	r.region = graph.nearest(st, r.pos);
	r.home_region = r.region;
	if (Region *g = st.region(r.region)) r.indoor = g->indoor;
	std::string key = d.squad_key.empty() ? "solo_" + std::to_string(id) : d.squad_key;
	// Preassigned groups are 1-5 strong; a larger authored squad is split into fire teams.
	uint32_t gi = groups.ensure(st, key, r.faction);
	int part = 2;
	while ((int)st.groups[gi].members.size() >= st.cfg.groups.max_size) {
		gi = groups.ensure(st, key + "#" + std::to_string(part++), r.faction);
	}
	groups.join(st, gi, r);
	scheduler.schedule(st, r, false);
	if (d.arrival) st.metrics.arrivals++;
	return id;
}

Id Sim::add_actor(ActorKind kind, int faction, uint64_t body) {
	Actor a;
	a.id = st.next_actor++;
	a.kind = kind;
	a.faction = kind == ActorKind::PLAYER ? FACTION_PLAYER : faction;
	a.body = body;
	st.actors[a.id] = a;
	if (kind == ActorKind::PLAYER) st.players.push_back(a.id);
	return a.id;
}

void SimState::forget_actor(Id id) {
	for (Group &g : groups) {
		g.intel.drop_actor(id);
		g.pending.drop_actor(id);
	}
	for (ScavRecord &r : records) {
		if (r.alive) r.mem.drop_actor(id);
		if (r.visual_target == id) r.visual_target = NONE;
		if (r.seen_attacker == id) r.seen_attacker = NONE;
		if (r.action.target == id) r.urgent = true;
	}
}

void Sim::remove_actor(Id id) {
	if (id < ACTOR_BASE) return; // scav actors live as long as their records
	st.forget_actor(id);
	st.actors.erase(id);
	st.players.erase(std::remove(st.players.begin(), st.players.end(), id), st.players.end());
}

void Sim::bind_body(Id scav, uint32_t gen, uint64_t body) {
	ScavRecord *r = st.rec(scav);
	if (!r || r->generation != gen || r->rep != Rep::ACTIVATING) {
		st.metrics.stale_reports++;
		return;
	}
	if (body == 0) {
		// The world could not place a body: stay abstract and try again later.
		r->generation++;
		r->rep = Rep::ABSTRACT;
		r->rep_since = st.now;
		return;
	}
	if (Actor *a = st.actor(scav)) {
		a->body = body;
		a->present = true;
		a->pos = r->pos;
	}
	reps.on_bound(st, *r);
	runner.start(st, *r, r->action.id, utility, groups, inventory, graph);
	scheduler.schedule(st, *r, true);
}

bool Sim::body_state(Id scav, uint32_t gen, const Vec3 &pos, const Vec3 &vel, float yaw, bool crouched) {
	ScavRecord *r = st.rec(scav);
	if (!r || r->generation != gen || r->rep != Rep::PHYSICAL) {
		st.metrics.stale_reports++;
		return false;
	}
	r->pos = pos;
	r->vel = vel;
	r->yaw = yaw;
	r->stance = crouched ? Stance::CROUCH : Stance::STAND;
	float speed = Vec3(vel.x, 0, vel.z).length();
	r->exertion = speed > 3.4f ? 2 : (speed > 0.3f ? 1 : 0);
	if (r->action.id == A_ENGAGE || r->action.id == A_SUPPRESS) r->exertion = 2;
	if (Actor *a = st.actor(scav)) {
		a->pos = pos;
		a->vel = vel;
		a->crouched = crouched;
	}
	return true;
}

bool Sim::body_event(Id scav, uint32_t gen, uint32_t seq, BodyEvent e, const Vec3 &pos, const Vec3 &aux, int i0, float f0) {
	ScavRecord *r = st.rec(scav);
	if (!r || r->generation != gen || r->rep != Rep::PHYSICAL) {
		st.metrics.stale_reports++;
		return false;
	}
	runner.on_event(st, *r, seq, e, pos, aux, i0, f0, utility);
	return true;
}

bool Sim::body_damaged(Id scav, uint32_t gen, float amount, int zone, Id attacker, const Vec3 &dir, bool attacker_seen) {
	ScavRecord *r = st.rec(scav);
	if (!r || r->generation != gen || !r->alive) {
		st.metrics.stale_reports++;
		return false;
	}
	perception.damaged(st, *r, amount, zone, attacker, dir, attacker_seen);
	scheduler.schedule(st, *r, true);
	return true;
}

bool Sim::body_died(Id scav, uint32_t gen, Id killer) {
	ScavRecord *r = st.rec(scav);
	if (!r || r->generation != gen || !r->alive) {
		st.metrics.stale_reports++;
		return false;
	}
	registry.kill(st, *r, killer, false);
	if (Group *g = st.group_of(*r)) {
		if (g->leader == r->id) groups.elect(st, *g);
	}
	// The hostile that killed it may be credited by the scavs who saw it happen.
	if (killer != NONE) {
		for (ScavRecord &o : st.records) {
			if (o.alive && o.id != r->id && o.visual_target == killer) {
				psych_event(o.psych, o.pers, PsyEvent::NEAR_MISS, 1.0f, st.cfg.psych);
			}
		}
	}
	return true;
}

void Sim::release_done(Id scav, uint32_t gen) {
	(void)scav;
	(void)gen;
}

void Sim::set_supplies(Id scav, const Supplies &sup) {
	ScavRecord *r = st.rec(scav);
	if (!r) return;
	bool changed = r->sup.version != sup.version || r->sup.mag != sup.mag || r->sup.reserve != sup.reserve || r->sup.free_cells != sup.free_cells;
	uint32_t v = r->sup.version;
	r->sup = sup;
	r->sup.version = v + (changed ? 1 : 0);
	if (changed) utility.invalidate(*r, 1);
}

void Sim::item_effect(Id scav, int kind, float heal, bool stop_bleed, float energy, float hydration) {
	ScavRecord *r = st.rec(scav);
	if (!r || !r->alive) return;
	float skill = 0.7f + 0.6f * r->pers.n(MEDICAL_PROFICIENCY);
	if (heal > 0.0f) r->hp = std::min(r->max_hp, r->hp + heal * skill);
	if (stop_bleed) r->inj.bleed = std::max(0.0f, r->inj.bleed - 0.8f * skill);
	if (kind == 0 || kind == 1) {
		// Treatment eases injuries a little; it does not undo them.
		r->inj.torso = std::max(0.0f, r->inj.torso - 0.1f * skill);
		r->inj.legs = std::max(0.0f, r->inj.legs - 0.1f * skill);
	}
	if (energy > 0.0f) r->hunger = std::max(0.0f, r->hunger - energy / 100.0f);
	if (hydration > 0.0f) r->thirst = std::max(0.0f, r->thirst - hydration / 100.0f);
	if (hydration < 0.0f) r->thirst = std::min(1.0f, r->thirst - hydration / 100.0f);
	if (r->rep == Rep::PHYSICAL && heal > 0.0f) {
		Request &q = st.request(Req::APPLY_HEALTH, r->id);
		q.f0 = r->hp;
	}
}

void Sim::loot_result(Id scav, uint32_t target, int moved, float value) {
	ScavRecord *r = st.rec(scav);
	if (LootTarget *t = st.loot_target(target)) t->searched_t = st.now;
	if (!r || !r->alive) return;
	if (moved > 0) psych_event(r->psych, r->pers, PsyEvent::LOOT_FOUND, 1.0f, st.cfg.psych);
	if ((r->action.id == A_LOOT_CONTAINER || r->action.id == A_LOOT_BODY) && r->action.key == target) {
		r->action.counter = moved;
		runner.finish(st, *r, ActStatus::SUCCESS, utility);
		r->done_until[r->action.id] = st.now + 4.0;
	}
	(void)value;
}

void Sim::retire(Id scav) {
	ScavRecord *r = st.rec(scav);
	if (!r || !r->alive) return;
	r->alive = false;
	r->hp = 0.0f;
	r->died_t = st.now;
	r->generation++;
	r->rep = Rep::DEAD;
	r->tier = Tier::DORMANT;
	r->rep_since = st.now;
	r->action.status = ActStatus::CANCELLED;
	r->encounter = NO_INDEX;
	if (Actor *a = st.actor(r->id)) {
		a->alive = false;
		a->present = false;
	}
	st.reservations.erase(std::remove_if(st.reservations.begin(), st.reservations.end(), [&](const Reservation &v) { return v.holder == r->id; }), st.reservations.end());
	r->reserved = 0;
	st.forget_actor(r->id);
	if (Group *g = st.group_of(*r)) {
		if (g->leader == r->id) {
			// No LEADER_LOST: the record is gone from play, not dead.
			g->leader = NONE;
			groups.elect(st, *g);
		}
	}
	TraceEntry e;
	e.t = st.now;
	e.scav = r->id;
	e.kind = 1;
	e.text = "retired";
	st.push_trace(e);
}

void Sim::retire_all() {
	for (ScavRecord &r : st.records) retire(r.id);
	st.arrivals = 1 << 30;
}

void Sim::corpse_created(Id scav, uint32_t target) {
	if (ScavRecord *r = st.rec(scav)) r->corpse = target;
}

uint32_t Sim::add_loot_target(const Vec3 &pos, float value, int items, bool locked, bool body, Id body_of) {
	LootTarget t;
	t.id = (uint32_t)st.loot.size() + 1;
	t.pos = pos;
	t.value = value;
	t.items = items;
	t.locked = locked;
	t.body = body;
	t.body_of = body_of;
	t.region = graph.nearest(st, pos);
	st.loot.push_back(t);
	if (Region *g = st.region(t.region)) {
		g->loot_targets.push_back(t.id);
		if (!body) g->loot += value;
	}
	return t.id;
}

void Sim::update_loot_target(uint32_t id, float value, int items, bool in_use, bool exists) {
	LootTarget *t = st.loot_target(id);
	if (!t) return;
	if (Region *g = st.region(t->region)) {
		if (!t->body) g->loot = std::max(0.0f, g->loot - t->value + (exists ? value : 0.0f));
	}
	t->value = value;
	t->items = items;
	t->in_use = in_use;
	t->exists = exists;
}

void Sim::sound(const Vec3 &pos, float radius, int kind, Id source, bool hostile_act) {
	perception.hear(st, pos, radius, kind, source, hostile_act);
}

void Sim::communicate(const std::string &squad_key, Id actor, const Vec3 &pos, double age) {
	auto it = st.group_by_key.find(squad_key);
	if (it == st.group_by_key.end()) return;
	// A late external call must not reintroduce a removed identity. Anonymous
	// objectives still convey a place to investigate.
	const Actor *source = st.actor(actor);
	if (!source || !source->alive) actor = NONE;
	Group &g = st.groups[it->second];
	ThreatRecord t;
	t.target = actor;
	t.candidate = actor;
	t.ident = 1.0f;
	t.pos = pos;
	t.time = st.now - age;
	t.confidence = 0.9f;
	t.uncertainty = 3.0f;
	t.threat = 0.9f;
	t.evidence = Evidence::COMMUNICATED;
	t.source = Source::ALLY;
	t.informant = NONE;
	t.last_visual = t.time;
	// Stored verbatim; members receive it through the usual delayed, attributed delivery.
	g.report(t);
}

void Sim::tick(double now, float dt, WorldInterface &world_if) {
	auto t0 = std::chrono::steady_clock::now();
	st.now = now;
	st.world = &world_if;
	st.rays_left = st.cfg.perception.ray_budget;
	st.metrics.frames++;
	// Expired reservations go first so nothing waits on a claim that has lapsed.
	st.reservations.erase(std::remove_if(st.reservations.begin(), st.reservations.end(), [&](const Reservation &v) { return v.until < now; }), st.reservations.end());

	auto lod0 = std::chrono::steady_clock::now();
	reps.update(st, *this);
	st.metrics.lod_ms = std::chrono::duration<double, std::milli>(std::chrono::steady_clock::now() - lod0).count();

	scheduler.run(st, *this, st.metrics.budget_ms);

	auto g0 = std::chrono::steady_clock::now();
	if (now >= st.next_group) {
		st.next_group = now + 1.0;
		// By index: a permanent departure creates a group and may grow the vector.
		size_t n = st.groups.size();
		for (size_t i = 0; i < n; i++) groups.update(st, st.groups[i], graph, inventory);
	}
	st.metrics.group_ms = std::chrono::duration<double, std::milli>(std::chrono::steady_clock::now() - g0).count();

	auto w0 = std::chrono::steady_clock::now();
	world.encounters(st, *this);
	world.arrivals(st, *this);
	st.metrics.world_ms = std::chrono::duration<double, std::milli>(std::chrono::steady_clock::now() - w0).count();

	scheduler.adapt(st);
	(void)dt;
	double ms = std::chrono::duration<double, std::milli>(std::chrono::steady_clock::now() - t0).count();
	st.metrics.tick_ms = ms;
	if (ms > st.metrics.tick_ms_max) st.metrics.tick_ms_max = ms;
	st.metrics.push_tick(ms);
	st.world = nullptr;
}

} // namespace scav
