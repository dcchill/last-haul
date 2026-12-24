// GroupManager: preassigned groups of 1-5 with shared objectives. Members keep their own
// personalities and decisions; the group supplies an objective, a leader and attributed intel.
#include "sim.h"

#include <algorithm>
#include <cmath>

namespace scav {

uint32_t GroupManager::ensure(SimState &s, const std::string &key, int faction) {
	auto it = s.group_by_key.find(key);
	if (it != s.group_by_key.end()) return it->second;
	Group g;
	g.index = (uint32_t)s.groups.size();
	g.key = key;
	g.faction = faction;
	g.formed = s.now;
	g.next_objective = s.now + 0.5;
	s.groups.push_back(g);
	s.group_by_key[key] = g.index;
	return g.index;
}

void GroupManager::join(SimState &s, uint32_t gi, ScavRecord &r) {
	Group &g = s.groups[gi];
	r.group = gi;
	r.left_group = false;
	if (std::find(g.members.begin(), g.members.end(), r.id) == g.members.end()) g.members.push_back(r.id);
	elect(s, g);
}

void GroupManager::leave(SimState &s, ScavRecord &r, bool permanent) {
	// A temporary separation keeps membership; only a permanent one changes the group.
	if (!permanent || r.group >= s.groups.size()) return;
	uint32_t old_i = r.group;
	std::string old_key = s.groups[old_i].key;
	bool was_leader = s.groups[old_i].leader == r.id;
	std::vector<Id> &m = s.groups[old_i].members;
	m.erase(std::remove(m.begin(), m.end(), r.id), m.end());
	// The deserter goes on alone, as a group of one with the same faction. ensure() may grow
	// s.groups, so no Group reference is held across it.
	uint32_t solo = ensure(s, old_key + "/" + std::to_string(r.id), r.faction);
	Group &sg = s.groups[solo];
	sg.members.push_back(r.id);
	sg.leader = r.id;
	sg.leader_since = s.now;
	r.group = solo;
	r.left_group = false;
	r.dest_region = NO_INDEX;
	if (was_leader) {
		Group &old = s.groups[old_i];
		old.leader = NONE;
		elect(s, old);
	}
	TraceEntry e;
	e.t = s.now;
	e.scav = r.id;
	e.kind = 3;
	e.text = "left " + old_key + " for good";
	s.push_trace(e);
}

float GroupManager::leader_score(const SimState &s, const ScavRecord &r) const {
	const float *w = s.cfg.groups.leader_w;
	float total = w[0] + w[1] + w[2] + w[3] + w[4];
	if (total <= 0.0f) total = 1.0f;
	float v = w[0] * r.pers.n(DISCIPLINE) + w[1] * r.pers.n(COMBAT_JUDGMENT) + w[2] * r.pers.n(BRAVERY) + w[3] * r.pers.n(LOYALTY) + w[4] * r.pers.n(INDEPENDENCE);
	v = 100.0f * v / total;
	// A badly hurt or broken member is not followed.
	float health = r.hp / std::max(r.max_hp, 1.0f);
	if (health < 0.4f) v *= 0.7f;
	if (r.psych.band >= BREAKING) v *= 0.6f;
	return v;
}

void GroupManager::elect(SimState &s, Group &g) {
	Id best = NONE;
	float best_v = -1.0f;
	for (Id m : g.members) {
		const ScavRecord *r = s.rec(m);
		if (!r || !r->alive || r->left_group) continue;
		float v = leader_score(s, *r);
		if (m == g.leader) v += s.cfg.groups.incumbent_bonus;
		// Stable tie-break: the lower id.
		if (v > best_v + 1e-4f || (std::fabs(v - best_v) <= 1e-4f && m < best)) {
			best_v = v;
			best = m;
		}
	}
	if (best != g.leader) {
		Id old = g.leader;
		g.leader = best;
		g.leader_since = s.now;
		g.elections++;
		const ScavRecord *o = s.rec(old);
		if (o && !o->alive) {
			for (Id m : g.members) {
				ScavRecord *r = s.rec(m);
				if (r && r->alive) psych_event(r->psych, r->pers, PsyEvent::LEADER_LOST, 1.0f, s.cfg.psych);
			}
		}
		TraceEntry e;
		e.t = s.now;
		e.scav = best;
		e.kind = 3;
		e.text = "leads " + g.key;
		s.push_trace(e);
	}
}

int GroupManager::living_members(const SimState &s, const Group &g) const {
	int n = 0;
	for (Id m : g.members) {
		const ScavRecord *r = s.rec(m);
		if (r && r->alive && !r->left_group) n++;
	}
	return n;
}

Vec3 GroupManager::centroid(const SimState &s, const Group &g, Id exclude) const {
	Vec3 c;
	int n = 0;
	for (Id m : g.members) {
		const ScavRecord *r = s.rec(m);
		if (!r || !r->alive || r->left_group || m == exclude) continue;
		c = c + r->pos;
		n++;
	}
	return n > 0 ? c * (1.0f / n) : Vec3();
}

void GroupManager::share(SimState &s, ScavRecord &from, int record_index) {
	Group *g = s.group_of(from);
	const ThreatRecord *t = from.mem.get(record_index);
	if (!g || !t) return;
	ThreatRecord copy = *t;
	copy.source = Source::ALLY;
	copy.informant = from.id;
	g->report(copy);
}

void GroupManager::update(SimState &s, Group &g, const RegionGraph &graph, const InventoryEvaluator &inv) {
	(void)inv;
	if (g.dissolved) return;
	int living = living_members(s, g);
	if (living == 0) {
		g.dissolved = true;
		return;
	}
	const ScavRecord *lead = s.rec(g.leader);
	if (!lead || !lead->alive || lead->left_group) elect(s, g);
	lead = s.rec(g.leader);
	if (!lead) return;
	g.intel.decay(1.0f, 0.5f, s.cfg.perception, s.now);
	// Dispatch the frozen report first. A later observation can only replace it
	// once that observation has also completed the radio delay.
	constexpr double delay = 0.6;
	ThreatMemory ready;
	for (int i = g.pending.count - 1; i >= 0; --i) {
		const ThreatRecord &t = g.pending.r[i];
		if (s.now - t.time < delay) continue;
		ready.assign(t);
		g.pending.remove(i);
	}
	for (int i = 0; i < g.intel.count; ++i) {
		const ThreatRecord &t = g.intel.r[i];
		if (s.now - t.time >= delay) ready.assign(t);
		else g.queue_report(t);
	}
	for (Id m : g.members) {
		ScavRecord *r = s.rec(m);
		if (!r || !r->alive || r->left_group) continue;
		for (int i = 0; i < ready.count; i++) {
			const ThreatRecord &t = ready.r[i];
			if (t.informant == r->id) continue;
			int j = r->mem.match(t.target, t.pos, t.uncertainty + 4.0f);
			double before = j >= 0 ? r->mem.r[j].time : -1e9;
			int k = r->mem.communicated(t, t.informant, s.now);
			if (k >= 0 && r->mem.r[k].source == Source::ALLY && r->mem.r[k].time > before) {
				r->pending_event = true;
				if (t.target != NONE && t.confidence > 0.5f) r->urgent = true;
			}
		}
	}
	// Collective state.
	float morale = 0.0f, hunger = 0.0f, ammo = 0.0f, injury = 0.0f, cold = 0.0f, fear = 0.0f;
	Vec3 c;
	for (Id m : g.members) {
		const ScavRecord *r = s.rec(m);
		if (!r || !r->alive || r->left_group) continue;
		morale += r->psych.v[MORALE];
		hunger += std::max(r->hunger, r->thirst);
		float mag = r->sup.mag_cap > 0 ? clamp01((float)(r->sup.mag + r->sup.reserve) / (3.0f * r->sup.mag_cap)) : 0.0f;
		ammo += mag;
		injury += 1.0f - r->hp / std::max(r->max_hp, 1.0f);
		cold += r->indoor ? 0.0f : r->cold;
		fear += r->psych.v[FEAR] * 0.01f;
		c = c + r->pos;
	}
	float n = (float)living;
	morale /= n;
	hunger /= n;
	ammo /= n;
	injury /= n;
	cold /= n;
	fear /= n;
	c = c * (1.0f / n);
	g.morale = morale;
	// Permanent separation: a member far from the others for a long time, who never cared much
	// for them, goes their own way.
	for (Id m : g.members) {
		ScavRecord *r = s.rec(m);
		if (!r || !r->alive || r->left_group || living < 2) continue;
		float d = r->pos.dist(centroid(s, g, r->id));
		if (d > s.cfg.groups.separation_m && r->pers.n(LOYALTY) < 0.4f && r->pers.n(INDEPENDENCE) > 0.6f) {
			if (s.now - r->action.started > s.cfg.groups.abandon_s && r->action.id != A_REGROUP) {
				leave(s, *r, true);
				return; // membership changed; next pass carries on
			}
		}
	}
	// Objective: is the current one finished or stale?
	bool done = false;
	if (g.obj.type != ObjType::NONE && g.obj.region != NO_INDEX) {
		const Region *dest = s.region(g.obj.region);
		if (dest) {
			bool all_there = true;
			for (Id m : g.members) {
				const ScavRecord *r = s.rec(m);
				if (!r || !r->alive || r->left_group) continue;
				if (r->pos.flat_dist(dest->center) > std::max(10.0f, dest->radius)) all_there = false;
			}
			if (all_there && (g.obj.type == ObjType::TRAVEL || g.obj.type == ObjType::SHELTER || g.obj.type == ObjType::INSPECT)) done = true;
		}
	}
	if (done) {
		for (Id m : g.members) {
			ScavRecord *r = s.rec(m);
			if (r && r->alive) psych_event(r->psych, r->pers, PsyEvent::OBJECTIVE_DONE, 1.0f, s.cfg.psych);
		}
	}
	bool intel_threat = false, intel_lead = false;
	uint32_t intel_region = NO_INDEX;
	for (int i = 0; i < g.intel.count; i++) {
		const ThreatRecord &t = g.intel.r[i];
		if (t.confidence > 0.5f && (t.identified() || t.target != NONE)) {
			intel_threat = true;
			intel_region = graph.nearest(s, t.pos);
		} else if (t.confidence > 0.25f && !intel_threat) {
			intel_lead = true;
			intel_region = graph.nearest(s, t.pos);
		}
	}
	// Members' own memory of gunfire counts as a lead for the group too.
	if (!intel_threat && !intel_lead) {
		for (Id m : g.members) {
			const ScavRecord *r = s.rec(m);
			if (!r || !r->alive) continue;
			for (int i = 0; i < r->mem.count; i++) {
				const ThreatRecord &t = r->mem.r[i];
				if (t.evidence == Evidence::GUNSHOT && t.confidence > 0.35f && !t.investigated) {
					intel_lead = true;
					intel_region = graph.nearest(s, t.pos);
				}
			}
		}
	}
	if (!done && s.now < g.next_objective && !(intel_threat && g.obj.type != ObjType::RESPOND)) return;
	// Choose: every objective scored from collective needs, the leader's temperament and place.
	const ScavRecord &L = *lead;
	uint32_t here = graph.nearest(s, c);
	struct Opt {
		ObjType t;
		float score;
		uint32_t region;
		const char *why;
	};
	Opt opts[9];
	int no = 0;
	if (s.now < g.opportunity_until && s.region(here) && s.region(g.opportunity) &&
			s.region(here)->component == s.region(g.opportunity)->component) {
		const bool assigned = L.faction == s.cfg.factions.index("redline");
		float value = assigned ? 1.25f - injury * .55f : .34f + .24f * L.pers.n(GREED)
				+ .23f * L.pers.n(CURIOSITY) + .15f * ammo - .42f * fear - .38f * injury;
		if (g.opportunity_type == ObjType::SHELTER) value += injury + .45f * fear;
		opts[no++] = {g.opportunity_type, value, g.opportunity, assigned ? "regional assignment" : "regional opportunity"};
	}
	if (intel_threat) opts[no++] = {ObjType::RESPOND, 0.45f + 0.3f * L.pers.n(AGGRESSION) + 0.15f * morale * 0.01f - 0.35f * fear - 0.2f * injury, intel_region, "a teammate reported a hostile"};
	if (intel_lead) opts[no++] = {ObjType::INSPECT, 0.3f + 0.35f * L.pers.n(CURIOSITY) + 0.1f * L.pers.n(AGGRESSION) - 0.25f * fear - 0.15f * L.pers.n(CAUTION), intel_region, "something worth checking"};
	// Resupply: the most attractive reachable region with loot, discounted by distance and danger.
	uint32_t loot_region = NO_INDEX;
	float loot_best = 0.0f;
	for (const Region &rg : s.regions) {
		if (rg.loot <= 0.0f || rg.component != (s.region(here) ? s.region(here)->component : -1)) continue;
		float d = rg.center.dist(c);
		float v = clamp01(std::log10(1.0f + rg.loot) / 4.0f) * clamp01(1.2f - d / 600.0f) * (1.0f - 0.7f * clamp01(rg.danger));
		if (v > loot_best) {
			loot_best = v;
			loot_region = rg.id;
		}
	}
	if (loot_region != NO_INDEX) opts[no++] = {ObjType::RESUPPLY, 0.15f + 0.35f * (1.0f - ammo) + 0.25f * hunger + 0.25f * L.pers.n(GREED) + 0.3f * loot_best, loot_region, "supplies are running low"};
	// Shelter when cold or at night.
	uint32_t shelter = NO_INDEX;
	float sh_best = 1e9f;
	for (const Region &rg : s.regions) {
		if (!(rg.shelter || rg.indoor)) continue;
		float d = rg.center.dist(c);
		if (d < sh_best) {
			sh_best = d;
			shelter = rg.id;
		}
	}
	if (shelter != NO_INDEX) opts[no++] = {ObjType::SHELTER, 0.65f * cold + 0.1f * (s.dark ? 1.0f : 0.0f) + 0.1f * L.pers.n(CAUTION), shelter, "it is cold"};
	// Travel somewhere new: a POI weighted by loot, not too far.
	uint32_t trip = NO_INDEX;
	float trip_best = -1.0f;
	for (const Region &rg : s.regions) {
		if (rg.id == here || rg.component != (s.region(here) ? s.region(here)->component : -1)) continue;
		float d = rg.center.dist(c);
		if (d < 40.0f || d > 500.0f) continue;
		float v = stable_noise(hash_combine(s.raid_seed, g.index), rg.id, (uint64_t)(s.now / 120.0)) * 0.3f + (rg.kind == RegionKind::OUTDOOR || rg.kind == RegionKind::TRAIL ? 0.0f : 0.3f) - d / 1500.0f - 0.5f * rg.danger;
		if (v > trip_best) {
			trip_best = v;
			trip = rg.id;
		}
	}
	if (trip != NO_INDEX) opts[no++] = {ObjType::TRAVEL, 0.22f + 0.2f * L.pers.n(CURIOSITY) + 0.1f * L.pers.n(INDEPENDENCE) - 0.2f * injury - 0.1f * fear, trip, "moving on"};
	opts[no++] = {ObjType::PATROL, 0.22f + 0.2f * L.pers.n(DISCIPLINE) + 0.05f * L.pers.n(PERSISTENCE), here, "watching home ground"};
	opts[no++] = {ObjType::PROTECT, 0.12f + 0.25f * L.pers.n(CAUTION) + 0.4f * injury + 0.2f * fear, here, "holding while hurt"};
	// Do not drop the current objective for a marginally better one.
	int pick = 0;
	float best = -1.0f;
	for (int i = 0; i < no; i++) {
		float v = opts[i].score + stable_noise(hash_combine(s.raid_seed, g.index), (uint64_t)opts[i].t, (uint64_t)(s.now / 30.0)) * 0.04f;
		if (!done && opts[i].t == g.obj.type) v += 0.1f;
		if (v > best) {
			best = v;
			pick = i;
		}
	}
	ObjType prev = g.obj.type;
	g.obj.type = opts[pick].t;
	g.obj.region = opts[pick].region;
	if (const Region *rg = s.region(g.obj.region)) g.obj.pos = rg->center;
	g.obj.since = (prev == g.obj.type && !done) ? g.obj.since : s.now;
	g.obj.score = best;
	g.obj.reason = opts[pick].why;
	// A leader with persistence sticks with a plan longer.
	g.next_objective = s.now + s.cfg.groups.objective_s * (6.0f + 10.0f * L.pers.n(PERSISTENCE));
	if (s.now < g.opportunity_until) g.next_objective = std::min(g.next_objective, g.opportunity_until);
	if (prev != g.obj.type) {
		TraceEntry e;
		e.t = s.now;
		e.scav = g.leader;
		e.kind = 3;
		e.text = g.key + " objective " + OBJ_NAMES[(int)g.obj.type] + ": " + g.obj.reason;
		s.push_trace(e);
	}
}

} // namespace scav
