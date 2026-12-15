// WorldSimulator: the offscreen world. Abstract scavs walk the region graph's navmesh paths,
// get hungry, cold and bleed, loot (through ActionRunner), fight other groups and die with
// persistent consequences: a body with its inventory where it fell, ammunition really spent,
// supplies really taken. Nothing here is visible; the rules are coarse on purpose and are
// documented in Documentation/development/ScavAI/ARCHITECTURE.md.
#include "sim.h"

#include <algorithm>
#include <cmath>

namespace scav {

namespace {

float move_mult(const ScavRecord &r) {
	float m = 1.0f - 0.45f * r.inj.legs - 0.15f * r.psych.v[FATIGUE] * 0.01f;
	m *= 0.9f + 0.2f * r.pers.n(ENDURANCE);
	return clampf(m, 0.3f, 1.2f);
}

float action_speed(const ScavRecord &r) {
	switch (r.action.id) {
		case A_PANIC_FLEE: return 2.6f;
		case A_WITHDRAW: return 2.0f;
		case A_REGROUP: return 1.4f;
		case A_SEEK_SHELTER: return 1.2f;
		case A_PATROL: return 0.6f;
		default: return 1.0f;
	}
}

// Members of a group taking part in an encounter.
void participants(SimState &s, const Group &g, uint32_t enc, std::vector<ScavRecord *> &out) {
	out.clear();
	for (Id m : g.members) {
		ScavRecord *r = s.rec(m);
		if (r && r->alive && r->encounter == enc) out.push_back(r);
	}
}

bool all_abstract(const SimState &s, const Group &g, int *living) {
	*living = 0;
	for (Id m : g.members) {
		const ScavRecord *r = s.rec(m);
		if (!r || !r->alive) continue;
		(*living)++;
		if (r->rep != Rep::ABSTRACT || r->encounter != NO_INDEX) return false;
	}
	return *living > 0;
}

} // namespace

void WorldSimulator::step(SimState &s, ScavRecord &r, float dt, RegionGraph &graph) {
	if (!r.alive || r.rep != Rep::ABSTRACT || dt <= 0.0f) return;
	if (r.encounter != NO_INDEX) {
		r.vel = Vec3();
		r.exertion = 2;
		return; // holding ground in a fight
	}
	if (r.link == NO_INDEX && !r.route.empty()) {
		uint32_t next = r.route.front();
		uint32_t li = graph.link_between(s, r.region, next);
		if (li == NO_INDEX || s.links[li].blocked) {
			r.route.clear();
		} else {
			r.link = li;
			r.link_m = 0.0f;
			r.link_forward = s.links[li].a == r.region;
		}
	}
	r.exertion = 0;
	r.vel = Vec3();
	if (r.link != NO_INDEX) {
		const Link &l = s.links[r.link];
		float speed = s.cfg.world.walk_speed * move_mult(r) * action_speed(r);
		float m = std::min(l.length, r.link_m + speed * dt);
		Vec3 p = graph.point_on_link(s, r.link, m, r.link_forward);
		// Visibility-safe movement: an abstract scav may not walk unseen into the player's close
		// view. It waits; the representation manager gives it a body once that can happen
		// without popping in, or it moves on when the player looks away.
		bool hold = false;
		if (const Actor *pl = s.player != NONE ? s.actor(s.player) : nullptr) {
			if (s.world && p.dist(pl->pos) < s.cfg.lod.deactivate_m && s.rays_left > 0) {
				s.rays_left--;
				s.metrics.rays++;
				hold = s.world->player_could_see(p);
			}
		}
		r.hold_abstract = hold;
		if (!hold) {
			r.vel = (p - r.pos) * (1.0f / dt);
			r.pos = p;
			r.link_m = m;
			r.exertion = speed > 2.0f ? 2 : 1;
			if (m >= l.length - 1e-3f) {
				r.region = r.route.empty() ? (r.link_forward ? l.b : l.a) : r.route.front();
				if (!r.route.empty()) r.route.erase(r.route.begin());
				r.link = NO_INDEX;
				r.link_m = 0.0f;
			}
		}
		if (Actor *a = s.actor(r.id)) {
			a->pos = r.pos;
			a->vel = r.vel;
		}
	}
	const Region *rg = s.region(r.region);
	r.indoor = rg && (rg->indoor || rg->shelter) && r.link == NO_INDEX && r.pos.flat_dist(rg->center) <= rg->radius;
	r.ambient_c = s.ambient_c + (r.indoor ? s.cfg.world.shelter_warm_c : 0.0f);
}

void WorldSimulator::body_needs(SimState &s, ScavRecord &r, float dt) {
	if (!r.alive || dt <= 0.0f) return;
	const WorldSimConfig &w = s.cfg.world;
	float endurance = r.pers.n(ENDURANCE);
	float burn = (1.0f + 0.6f * r.exertion) * lerpf(1.2f, 0.8f, endurance);
	r.hunger = clamp01(r.hunger + dt / std::max(1.0f, w.hunger_s) * burn);
	r.thirst = clamp01(r.thirst + dt / std::max(1.0f, w.thirst_s) * burn * (r.exertion == 2 ? 1.3f : 1.0f));
	// Physical bodies report indoor state through body_state; the ambient comes from the zone.
	if (r.rep != Rep::ABSTRACT) r.ambient_c = s.ambient_c + (r.indoor ? w.shelter_warm_c : 0.0f);
	float below = w.cold_c - r.ambient_c;
	if (below > 0.0f) {
		float gain = below / 3000.0f * lerpf(1.25f, 0.75f, endurance) * (r.exertion > 0 ? 0.8f : 1.0f);
		r.cold = clamp01(r.cold + gain * dt);
	} else {
		float warm = (r.indoor ? 0.012f : 0.004f) * (1.0f - below / 10.0f);
		r.cold = std::max(0.0f, r.cold - warm * dt);
	}
	float hp0 = r.hp;
	if (r.inj.bleed > 0.0f) {
		r.hp -= r.inj.bleed * w.bleed_hp_s * dt;
		// Light bleeding clots on its own; heavy bleeding does not stop without a bandage.
		if (r.inj.bleed < 0.35f) r.inj.bleed = std::max(0.0f, r.inj.bleed - dt * 0.004f * (0.5f + endurance));
	}
	if (r.hunger >= 1.0f) r.hp -= 0.03f * dt;
	if (r.thirst >= 1.0f) r.hp -= 0.05f * dt;
	if (r.cold >= 0.9f) r.hp -= 0.4f * (r.cold - 0.85f) * dt;
	// Fed, warm and not bleeding, a body slowly recovers part of what it lost.
	bool rested = r.hunger < 0.7f && r.thirst < 0.7f && r.inj.bleed <= 0.0f && r.cold < 0.5f;
	float cap = r.max_hp * (1.0f - 0.25f * r.inj.torso);
	if (rested && r.hp < cap) r.hp = std::min(cap, r.hp + 0.012f * (0.6f + 0.8f * endurance) * dt);
	r.hp = std::max(0.0f, std::min(r.hp, r.max_hp));
	if (r.rep == Rep::PHYSICAL && r.hp != hp0 && (std::fabs(r.hp - r.hp_pushed) >= 1.0f || r.hp <= 0.0f)) {
		Request &q = s.request(Req::APPLY_HEALTH, r.id);
		q.gen = r.generation;
		q.f0 = r.hp;
		r.hp_pushed = r.hp;
	}
}

// ------------------------------------------------------------------ encounters

void WorldSimulator::start_encounter(SimState &s, uint32_t ga, uint32_t gb, const Vec3 &pos, Sim &sim) {
	Encounter e;
	e.index = (uint32_t)s.encounters.size();
	e.group_a = ga;
	e.group_b = gb;
	e.pos = pos;
	e.region = sim.graph.nearest(s, pos);
	e.start = s.now;
	e.next_round = s.now + s.cfg.world.encounter_round_s * 0.5;
	e.active = true;
	s.encounters.push_back(e);
	s.metrics.encounters++;
	const uint32_t sides[2] = {ga, gb};
	for (int k = 0; k < 2; k++) {
		Group &mine = s.groups[sides[k]];
		Group &theirs = s.groups[sides[1 - k]];
		for (Id m : mine.members) {
			ScavRecord *r = s.rec(m);
			if (!r || !r->alive) continue;
			r->encounter = e.index;
			r->route.clear();
			r->link = NO_INDEX;
			if (r->action.status == ActStatus::RUNNING) sim.runner.cancel(s, *r, "encounter");
			psych_event(r->psych, r->pers, PsyEvent::ENEMY_SPOTTED, 1.0f, s.cfg.psych);
			for (Id o : theirs.members) {
				ScavRecord *t = s.rec(o);
				if (t && t->alive) r->mem.seen(t->id, t->pos, 0.8f, s.now);
			}
			r->alert = Alert::ENGAGED;
			r->alert_since = s.now;
			r->last_visual_t = s.now;
		}
	}
	if (Region *rg = s.region(e.region)) rg->danger = std::min(1.0f, rg->danger + 0.3f);
	TraceEntry t;
	t.t = s.now;
	t.scav = s.groups[ga].leader;
	t.kind = 1;
	t.text = "encounter " + s.groups[ga].key + " vs " + s.groups[gb].key;
	s.push_trace(t);
}

void WorldSimulator::end_encounter(SimState &s, Encounter &e, const char *why) {
	if (!e.active) return;
	e.active = false;
	e.ended = s.now;
	const uint32_t sides[2] = {e.group_a, e.group_b};
	for (uint32_t gi : sides) {
		if (gi >= s.groups.size()) continue;
		for (Id m : s.groups[gi].members) {
			ScavRecord *r = s.rec(m);
			if (!r || r->encounter != e.index) continue;
			r->encounter = NO_INDEX;
			r->urgent = true;
			r->alert = Alert::CONTACT_LOST;
			r->alert_since = s.now;
		}
	}
	TraceEntry t;
	t.t = s.now;
	t.kind = 1;
	t.text = std::string("encounter ended: ") + why;
	s.push_trace(t);
}

void WorldSimulator::resolve_round(SimState &s, Encounter &e, Sim &sim) {
	if (e.group_a >= s.groups.size() || e.group_b >= s.groups.size()) {
		end_encounter(s, e, "group gone");
		return;
	}
	std::vector<ScavRecord *> side[2];
	participants(s, s.groups[e.group_a], e.index, side[0]);
	participants(s, s.groups[e.group_b], e.index, side[1]);
	if (side[0].empty() || side[1].empty()) {
		end_encounter(s, e, side[0].empty() && side[1].empty() ? "both sides gone" : "one side gone");
		return;
	}
	// A body anywhere in the fight means the physical simulation now owns it.
	for (int k = 0; k < 2; k++) {
		for (ScavRecord *r : side[k]) {
			if (r->rep != Rep::ABSTRACT) {
				end_encounter(s, e, "a participant became physical");
				return;
			}
		}
	}
	if (s.now - e.start > s.cfg.world.encounter_max_s) {
		end_encounter(s, e, "fight petered out");
		return;
	}
	e.rounds++;
	Rng rng(hash_combine(s.raid_seed, hash_combine(e.index, (uint64_t)e.rounds)), 311);
	bool shots = false;
	for (int k = 0; k < 2; k++) {
		std::vector<ScavRecord *> &mine = side[k];
		std::vector<ScavRecord *> &theirs = side[1 - k];
		for (ScavRecord *x : mine) {
			if (!x->alive || x->encounter != e.index) continue;
			if (theirs.empty()) break;
			float panic = panic_level(x->psych, x->pers, s.cfg.psych);
			float health = x->hp / std::max(x->max_hp, 1.0f);
			// Breaking, or hurt and self-preserving: run. Panic never surrenders.
			bool run = panic > 0.45f || (health < 0.35f && rng.chance(0.3f + 0.5f * x->pers.n(SELF_PRESERVATION)));
			bool dry = x->sup.mag <= 0 && x->sup.reserve <= 0;
			if (dry && rng.chance(0.4f + 0.4f * x->pers.n(SELF_PRESERVATION))) run = true;
			if (run) {
				x->encounter = NO_INDEX;
				// Away from the fight along the graph.
				const Region *here = s.region(x->region);
				uint32_t best = NO_INDEX;
				float best_d = -1.0f;
				if (here) {
					for (uint32_t li : here->links) {
						const Link &l = s.links[li];
						if (l.blocked) continue;
						uint32_t o = l.a == here->id ? l.b : l.a;
						float d = s.regions[o].center.dist(e.pos);
						if (d > best_d) {
							best_d = d;
							best = o;
						}
					}
				}
				sim.runner.start(s, *x, panic > 0.45f ? A_PANIC_FLEE : A_WITHDRAW, sim.utility, sim.groups, sim.inventory, sim.graph);
				x->route.clear();
				if (best != NO_INDEX) x->route.push_back(best);
				continue;
			}
			if (x->sup.mag <= 0) {
				if (x->sup.reserve > 0) {
					int n = std::min(x->sup.reserve, std::max(1, x->sup.mag_cap));
					x->sup.mag = n;
					x->sup.reserve -= n;
					Request &q = s.request(Req::RELOAD, x->id);
					q.gen = x->generation;
				}
				continue;
			}
			// Fire a round's worth at one opponent.
			ScavRecord *t = theirs[rng.range_i(0, (int)theirs.size() - 1)];
			int burst = x->sup.weapon_auto ? rng.range_i(3, 8) : rng.range_i(1, 3);
			int rounds = std::min(x->sup.mag, burst);
			x->sup.mag -= rounds;
			x->last_fire_t = s.now;
			Request &spent = s.request(Req::AMMO_SPENT, x->id);
			spent.gen = x->generation;
			spent.i0 = rounds;
			shots = true;
			float skill = 0.5f * x->pers.n(ACCURACY) + 0.3f * x->pers.n(WEAPON_PROFICIENCY) + 0.2f * x->pers.n(COMBAT_JUDGMENT);
			float nerves = 1.0f - 0.4f * x->psych.v[STRESS] * 0.01f - 0.2f * x->psych.v[FATIGUE] * 0.01f;
			float cover = t->indoor ? 0.45f : 0.2f + 0.3f * t->pers.n(COMBAT_JUDGMENT);
			float per_round = 0.045f * lerpf(0.5f, 1.5f, skill) * nerves * (1.0f - cover);
			float p_hit = clamp01(1.0f - std::pow(1.0f - clamp01(per_round), (float)rounds));
			psych_event(t->psych, t->pers, PsyEvent::UNDER_FIRE, 1.0f, s.cfg.psych);
			t->last_fire_t = s.now;
			if (rng.chance(p_hit)) {
				float r = rng.randf();
				int zone = r < 0.1f ? 1 : (r < 0.3f ? 2 : 0);
				float armor = zone == 1 ? t->sup.helmet : (zone == 0 ? t->sup.armor : 0.0f);
				float dmg = x->sup.weapon_damage * rng.range(0.6f, 1.3f) * (1.0f - 0.55f * armor) * (zone == 1 ? 2.5f : 1.0f);
				Vec3 dir = (t->pos - x->pos).normalized();
				sim.perception.damaged(s, *t, dmg, zone, x->id, dir, true);
				if (t->hp <= 0.0f) {
					sim.registry.kill(s, *t, x->id, true);
					s.metrics.abstract_deaths++;
					psych_event(x->psych, x->pers, PsyEvent::ENEMY_DOWNED, 1.0f, s.cfg.psych);
					if (Group *tg = s.group_of(*t)) {
						if (tg->leader == t->id) sim.groups.elect(s, *tg);
					}
					theirs.erase(std::remove(theirs.begin(), theirs.end(), t), theirs.end());
				}
			} else {
				psych_event(t->psych, t->pers, PsyEvent::NEAR_MISS, 1.0f, s.cfg.psych);
			}
		}
	}
	// Everyone on one side ran or fell: the fight is over now, not at the next round.
	int left[2] = {0, 0};
	for (int k = 0; k < 2; k++)
		for (ScavRecord *r : side[k]) left[k] += (r->alive && r->encounter == e.index) ? 1 : 0;
	if (shots) {
		// The fight is heard: the world layer turns this into a stimulus (infected, physical
		// scavs) and distant gunfire for the player.
		Request &q = s.request(Req::SOUND);
		q.pos = e.pos;
		q.f0 = 300.0f;
		q.i0 = 0;
		q.key = side[0].empty() ? 0 : side[0][0]->id;
	}
	e.next_round = s.now + s.cfg.world.encounter_round_s;
	if (left[0] == 0 || left[1] == 0) end_encounter(s, e, left[0] == 0 && left[1] == 0 ? "both sides broke" : "one side broke or fell");
}

void WorldSimulator::encounters(SimState &s, Sim &sim) {
	for (Encounter &e : s.encounters) {
		if (e.active && s.now >= e.next_round) resolve_round(s, e, sim);
	}
	if (s.now < s.next_encounter) return;
	float dt = 1.0f;
	s.next_encounter = s.now + dt;
	for (Region &rg : s.regions) rg.danger *= std::exp(-dt / 180.0f);
	// Hostile groups that are both wholly offscreen and close enough to run into each other.
	size_t n = s.groups.size();
	std::vector<uint32_t> free;
	std::vector<Vec3> centre;
	for (size_t i = 0; i < n; i++) {
		int living = 0;
		if (s.groups[i].dissolved || !all_abstract(s, s.groups[i], &living)) continue;
		free.push_back((uint32_t)i);
		centre.push_back(sim.groups.centroid(s, s.groups[i], NONE));
	}
	const float reach = 60.0f;
	std::vector<uint8_t> busy(free.size(), 0);
	for (size_t i = 0; i < free.size(); i++) {
		for (size_t j = i + 1; j < free.size() && !busy[i]; j++) {
			if (busy[j]) continue;
			const Group &a = s.groups[free[i]], &b = s.groups[free[j]];
			if (s.relation(a.faction, b.faction) >= 0) continue;
			// After a fight the same two groups need time apart before another one.
			bool recent = false;
			for (const Encounter &old : s.encounters) {
				bool pair = (old.group_a == free[i] && old.group_b == free[j]) || (old.group_a == free[j] && old.group_b == free[i]);
				if (pair && (old.active || s.now - old.ended < 45.0)) recent = true;
			}
			if (recent) continue;
			float d = centre[i].dist(centre[j]);
			if (d > reach) continue;
			// Closer and noisier groups meet sooner; the roll is seeded by time and pair.
			float p = s.cfg.world.encounter_rate * dt * (1.0f - d / reach) * 2.0f;
			Rng rng(hash_combine(s.raid_seed, hash_combine(hash_combine(free[i], free[j]), (uint64_t)s.now)), 313);
			if (rng.chance(clamp01(p))) {
				start_encounter(s, free[i], free[j], Vec3::lerp(centre[i], centre[j], 0.5f), sim);
				busy[i] = busy[j] = 1;
			}
		}
	}
}

// ------------------------------------------------------------------ arrivals

void WorldSimulator::arrivals(SimState &s, Sim &sim) {
	const WorldSimConfig &w = s.cfg.world;
	if (w.arrivals_max <= 0 || s.arrivals >= w.arrivals_max || s.now < w.arrival_start_s) return;
	if (s.now < s.next_arrival_check) return;
	s.next_arrival_check = s.now + 15.0;
	if (s.next_arrival <= 0.0) {
		s.next_arrival = s.now + w.arrival_cooldown_s * s.rng.range(0.25f, 1.0f);
		return;
	}
	if (s.now < s.next_arrival) return;
	const Actor *pl = s.player != NONE ? s.actor(s.player) : nullptr;
	std::vector<uint32_t> spots;
	for (const Region &rg : s.regions) {
		if (!rg.insertion) continue;
		if (pl && rg.center.dist(pl->pos) < w.arrival_min_player_m) continue;
		spots.push_back(rg.id);
	}
	s.next_arrival = s.now + w.arrival_cooldown_s * s.rng.range(0.75f, 1.5f);
	if (spots.empty()) return;
	uint32_t at = spots[s.rng.range_i(0, (int)spots.size() - 1)];
	const Region &rg = s.regions[at];
	int size = s.rng.range_i(1, 3);
	std::string key = "arrival_" + std::to_string(s.arrivals + 1);
	for (int i = 0; i < size; i++) {
		SpawnDesc d;
		float a = s.rng.range(0.0f, 6.2831853f);
		d.pos = rg.center + Vec3(std::cos(a), 0, std::sin(a)) * (1.5f + 1.5f * i);
		d.pos.y = rg.center.y;
		d.yaw = s.rng.range(-3.14159f, 3.14159f);
		d.squad_key = key;
		d.arrival = true;
		Id id = sim.spawn(d);
		Request &q = s.request(Req::ARRIVAL, id);
		q.pos = d.pos;
	}
	s.arrivals++;
	TraceEntry e;
	e.t = s.now;
	e.kind = 1;
	e.text = key + " entered at " + rg.name;
	s.push_trace(e);
}

} // namespace scav
