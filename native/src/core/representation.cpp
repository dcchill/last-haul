// RepresentationManager: when a scav has a body. Activation and release use distance,
// visibility, combat and relevance, with hysteresis (separate distances, minimum residency,
// calm time) so nothing flickers, whole groups change together, and the player never watches a
// body appear or vanish. The record stays authoritative throughout; a transition only changes
// which simulation advances it.
#include "sim.h"

#include <algorithm>
#include <cmath>

namespace scav {

namespace {

bool combat_now(const SimState &s, const ScavRecord &r) {
	if (r.alert == Alert::ENGAGED || r.alert == Alert::DETECTED) return true;
	if (cfg_family(s, r.action.id) == Family::COMBAT && r.action.status == ActStatus::RUNNING) return true;
	return s.now - r.last_fire_t < 10.0 || s.now - r.last_hit_t < 10.0 || s.now - r.last_visual_t < 6.0;
}

float player_dist(const SimState &s, const ScavRecord &r) {
	if (s.player == NONE) return 1e9f;
	auto it = s.actors.find(s.player);
	if (it == s.actors.end() || !it->second.alive) return 1e9f;
	return r.pos.dist(it->second.pos);
}

bool visible_to_player(SimState &s, const Vec3 &p) {
	if (!s.world) return false;
	if (s.rays_left <= 0) return true; // unknown counts as seen: defer
	s.rays_left--;
	s.metrics.rays++;
	return s.world->player_could_see(p);
}

} // namespace

Tier RepresentationManager::tier_for(const SimState &s, const ScavRecord &r, float player_d) const {
	if (!r.alive) return Tier::DORMANT;
	if (r.rep != Rep::PHYSICAL) return Tier::ABSTRACT;
	if (combat_now(s, r)) return Tier::COMBAT;
	if (player_d < s.cfg.lod.near_m) return Tier::NEAR;
	return Tier::FAR_PHYSICAL;
}

bool RepresentationManager::must_stay_physical(const SimState &s, const ScavRecord &r, float player_d) const {
	const LodConfig &c = s.cfg.lod;
	if (player_d < c.deactivate_m) return true;
	if (s.now - r.rep_since < c.min_residency_s) return true;
	// An engaged scav stays physical much further out, until things calm down.
	double calm = std::min(std::min(s.now - r.last_fire_t, s.now - r.last_hit_t), s.now - r.last_visual_t);
	if (calm < c.calm_s && player_d < c.combat_keep_m) return true;
	if (combat_now(s, r) && player_d < c.combat_keep_m) return true;
	return false;
}

void RepresentationManager::on_bound(SimState &s, ScavRecord &r) {
	r.rep = Rep::PHYSICAL;
	r.rep_since = s.now;
	r.route.clear();
	r.link = NO_INDEX;
	r.link_m = 0.0f;
	r.hold_abstract = false;
	r.hp_pushed = r.hp;
	r.tier = Tier::FAR_PHYSICAL;
	// Perception starts now; the abstract schedule does not carry over.
	r.next_perceive = s.now;
	r.last_perceive = s.now;
	s.metrics.activations++;
	// The body starts with the record's health; bleeding and needs continue from here.
	Request &q = s.request(Req::APPLY_HEALTH, r.id);
	q.gen = r.generation;
	q.f0 = r.hp;
}

void RepresentationManager::release(SimState &s, ScavRecord &r, Sim &sim, const char *why) {
	if (r.rep != Rep::PHYSICAL && r.rep != Rep::ACTIVATING) return;
	bool was_physical = r.rep == Rep::PHYSICAL;
	Request &q = s.request(Req::DEACTIVATE, r.id);
	q.gen = r.generation; // the generation the body was created for
	q.pos = r.pos;
	r.generation++;
	r.rep = Rep::ABSTRACT;
	r.tier = Tier::ABSTRACT;
	r.rep_since = s.now;
	r.stance = Stance::STAND;
	r.vel = Vec3();
	r.visual_target = NONE;
	r.region = sim.graph.nearest(s, r.pos);
	r.route.clear();
	r.link = NO_INDEX;
	r.last_abstract = s.now;
	if (Actor *a = s.actor(r.id)) {
		a->present = false;
		a->body = 0;
	}
	if (was_physical) s.metrics.deactivations++;
	// Carry on with the same intent where the data-only simulation can, else choose afresh.
	if (r.action.status == ActStatus::RUNNING) {
		if (s.cfg.actions[r.action.id].abstract_ok) sim.runner.start(s, r, r.action.id, sim.utility, sim.groups, sim.inventory, sim.graph);
		else sim.runner.cancel(s, r, "released");
	}
	r.urgent = true;
	TraceEntry e;
	e.t = s.now;
	e.scav = r.id;
	e.kind = 2;
	e.text = std::string("abstract: ") + why;
	s.push_trace(e);
}

void RepresentationManager::update(SimState &s, Sim &sim) {
	const LodConfig &c = s.cfg.lod;
	// Tiers every frame (cheap): they drive the scheduler's cadences.
	for (ScavRecord &r : s.records) {
		if (!r.alive) continue;
		r.tier = tier_for(s, r, player_dist(s, r));
		if (r.rep == Rep::ACTIVATING && s.now - r.rep_since > c.bind_timeout_s) {
			// The world never bound a body: back to abstract, try again later.
			r.generation++;
			r.rep = Rep::ABSTRACT;
			r.rep_since = s.now;
			s.metrics.failed_binds++;
		}
	}
	if (s.now < s.next_lod) return;
	s.next_lod = s.now + c.interval_s;

	// Per group: does anyone need a body, and may everyone physical let go of theirs?
	size_t ng = s.groups.size();
	std::vector<uint8_t> group_active(ng, 0), group_can_release(ng, 1);
	for (const ScavRecord &r : s.records) {
		if (!r.alive || r.group >= ng) continue;
		float d = player_dist(s, r);
		if (r.rep == Rep::PHYSICAL || r.rep == Rep::ACTIVATING) {
			group_active[r.group] = 1;
			if (r.rep == Rep::ACTIVATING || must_stay_physical(s, r, d)) group_can_release[r.group] = 0;
		} else if (d < c.activate_m) {
			group_active[r.group] = 1;
		}
	}

	// Candidates for activation, nearest first.
	struct Cand {
		float d;
		Id id;
	};
	std::vector<Cand> want;
	for (ScavRecord &r : s.records) {
		if (!r.alive || r.rep != Rep::ABSTRACT) continue;
		float d = player_dist(s, r);
		bool near = d < c.activate_m;
		// Group coherence: once one member has a body, members within the release distance get
		// one too, so a group is never split between the two simulations.
		bool with_group = r.group < ng && group_active[r.group] && d < c.deactivate_m;
		if (near || with_group) want.push_back({d, r.id});
	}
	std::sort(want.begin(), want.end(), [](const Cand &a, const Cand &b) { return a.d < b.d || (a.d == b.d && a.id < b.id); });
	int budget = c.max_activations;
	for (const Cand &k : want) {
		ScavRecord *r = s.rec(k.id);
		if (budget <= 0) {
			s.metrics.deferred_activations++;
			r->deferred++;
			continue;
		}
		bool seen = visible_to_player(s, r->pos + Vec3(0, 1.0f, 0));
		if (seen && k.d >= c.force_m) {
			s.metrics.deferred_activations++;
			r->deferred++;
			continue;
		}
		if (seen) s.metrics.forced_activations++;
		// An abstract fight in progress ends here: the physical simulation takes it over with
		// the memory both sides already have.
		r->generation++;
		r->rep = Rep::ACTIVATING;
		r->rep_since = s.now;
		r->deferred = 0;
		Request &q = s.request(Req::ACTIVATE, r->id);
		q.gen = r->generation;
		q.pos = r->pos;
		q.f0 = r->yaw;
		budget--;
		TraceEntry e;
		e.t = s.now;
		e.scav = r->id;
		e.kind = 2;
		e.text = "activating at " + std::to_string((int)k.d) + " m";
		s.push_trace(e);
	}

	// Release: far, calm, out of sight, past residency, and the whole group with it.
	for (ScavRecord &r : s.records) {
		if (!r.alive || r.rep != Rep::PHYSICAL) continue;
		if (r.group < ng && !group_can_release[r.group]) continue;
		float d = player_dist(s, r);
		if (must_stay_physical(s, r, d)) continue;
		if (visible_to_player(s, r.pos + Vec3(0, 1.0f, 0))) continue;
		release(s, r, sim, "far and calm");
	}
}

} // namespace scav
