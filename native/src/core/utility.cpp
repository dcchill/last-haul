// UtilityEvaluator. The context is built only from what the scav may know: its own body and
// supplies, its threat memory, its group's attributed intel, its region. Actor positions are
// never read here, so an unseen player cannot leak into a decision.
#include "sim.h"

#include <algorithm>
#include <cmath>

namespace scav {

float apply_curve(Curve c, float x, float a, float b) {
	x = clamp01(x);
	switch (c) {
		case Curve::LINEAR: return x;
		case Curve::INVERSE: return 1.0f - x;
		case Curve::SQUARE: return x * x;
		case Curve::SQRT: return std::sqrt(x);
		case Curve::STEP: return x >= a ? 1.0f : 0.0f;
		case Curve::BELL: {
			float w = b > 0.01f ? b : 0.01f;
			float z = (x - a) / w;
			return std::exp(-0.5f * z * z);
		}
		case Curve::SIGMOID: {
			float k = b > 0.01f ? b : 0.01f;
			return 1.0f / (1.0f + std::exp(-k * (x - a)));
		}
		default: return x;
	}
}

namespace {

bool threat_known(const ScavRecord &r) {
	int p = r.mem.primary();
	if (p < 0) return false;
	const ThreatRecord &t = r.mem.r[p];
	return t.confidence > 0.25f && (t.identified() || t.target != NONE || t.threat >= 0.6f);
}

// The record a search would follow: a hostile known by identity (seen, or named by a teammate)
// that is not in sight now.
int search_record(const ScavRecord &r) {
	int best = -1;
	float best_c = 0.15f;
	for (int i = 0; i < r.mem.count; i++) {
		const ThreatRecord &t = r.mem.r[i];
		if ((t.identified() || t.target != NONE || t.evidence == Evidence::SHOT_AT || t.evidence == Evidence::GUNSHOT) && t.confidence > best_c && !t.investigated) {
			best_c = t.confidence;
			best = i;
		}
	}
	return best;
}

int lead_record(const ScavRecord &r) {
	int best = -1;
	float best_c = 0.12f;
	for (int i = 0; i < r.mem.count; i++) {
		const ThreatRecord &t = r.mem.r[i];
		if (!t.identified() && !t.investigated && t.confidence > best_c) {
			best_c = t.confidence;
			best = i;
		}
	}
	return best;
}

float failure_penalty(const SimState &s, const ScavRecord &r, int action, uint32_t key) {
	float p = 0.0f;
	for (int i = 0; i < r.fail_count; i++) {
		const Failure &f = r.fails[i];
		if (f.action == action && f.until > s.now && (key == 0 || f.key == 0 || f.key == key)) p = std::max(p, f.penalty);
	}
	return p;
}

bool failed_key(const SimState &s, const ScavRecord &r, int action, uint32_t key) {
	for (int i = 0; i < r.fail_count; i++) {
		const Failure &f = r.fails[i];
		if (f.action == action && f.key == key && f.until > s.now) return true;
	}
	return false;
}

} // namespace

void UtilityEvaluator::build_context(SimState &s, ScavRecord &r, GroupManager &groups, InventoryEvaluator &inv) const {
	float *in = r.inputs;
	for (int m = 0; m < MOD_COUNT; m++) in[m] = r.pers.n((Mod)m);
	for (int p = 0; p < PSY_COUNT; p++) in[IN_PSY + p] = r.psych.v[p] * 0.01f;
	in[IN_PANIC] = panic_level(r.psych, r.pers, s.cfg.psych);
	float health = clamp01(r.hp / std::max(r.max_hp, 1.0f));
	in[IN_HEALTH] = health;
	in[IN_INJURED] = 1.0f - health;
	in[IN_BLEEDING] = r.inj.bleed;
	in[IN_LEGS] = r.inj.legs;
	in[IN_HUNGER] = r.hunger;
	in[IN_THIRST] = r.thirst;
	in[IN_NEEDS] = std::max(r.hunger, r.thirst);
	in[IN_COLD] = r.cold;
	const Supplies &sp = r.sup;
	float mag = sp.mag_cap > 0 ? (float)sp.mag / sp.mag_cap : 0.0f;
	in[IN_MAG] = sp.has_weapon ? mag : 0.0f;
	in[IN_MAG_MISSING] = sp.has_weapon ? 1.0f - mag : 0.0f;
	in[IN_MAG_EMPTY] = sp.has_weapon && sp.mag == 0 ? 1.0f : 0.0f;
	in[IN_RESERVE] = sp.mag_cap > 0 ? clamp01((float)sp.reserve / (3.0f * sp.mag_cap)) : 0.0f;
	in[IN_DRY] = (!sp.has_weapon || (sp.mag == 0 && sp.reserve == 0)) ? 1.0f : 0.0f;
	in[IN_MEDS] = sp.meds + sp.bandages > 0 ? 1.0f : 0.0f;
	in[IN_FOOD] = sp.food + sp.water > 0 ? 1.0f : 0.0f;
	in[IN_SPACE] = sp.total_cells > 0 ? clamp01((float)sp.free_cells / sp.total_cells) : 0.0f;
	in[IN_WEAPON_COND] = sp.weapon_cond;
	in[IN_BETTER_WEAPON] = (sp.alt_weapon_score > 0.0f && (sp.alt_weapon_score > sp.weapon_score * 1.15f || in[IN_DRY] > 0.5f)) ? 1.0f : 0.0f;

	// Threat: from memory only.
	int p = r.mem.primary();
	const ThreatRecord *pt = r.mem.get(p);
	bool known = threat_known(r);
	in[IN_T_KNOWN] = known ? 1.0f : 0.0f;
	in[IN_T_CONFIDENCE] = pt ? pt->confidence : 0.0f;
	in[IN_T_VISIBLE] = r.visual_target != NONE ? 1.0f : 0.0f;
	float tdist = pt ? r.pos.dist(pt->pos) : 99.0f;
	in[IN_T_NEAR] = known ? clamp01(1.0f - tdist / 60.0f) : 0.0f;
	float fire_age = (float)(s.now - r.last_fire_t);
	in[IN_T_UNDER_FIRE] = fire_age < 4.0f ? 1.0f - fire_age / 4.0f : 0.0f;
	float hit_age = (float)(s.now - r.last_hit_t);
	in[IN_T_HIT_RECENT] = hit_age < 6.0f ? 1.0f - hit_age / 6.0f : 0.0f;
	in[IN_T_DANGER] = known ? clamp01(pt->threat * pt->confidence * (0.5f + 0.5f * in[IN_T_NEAR]) + 0.3f * in[IN_T_UNDER_FIRE]) : 0.3f * in[IN_T_UNDER_FIRE];
	float since_visual = (float)(s.now - r.last_visual_t);
	int sr = search_record(r);
	in[IN_T_CONTACT_LOST] = (sr >= 0 && r.visual_target == NONE && since_visual > s.cfg.perception.contact_s) ? clamp01(0.5f + (since_visual - s.cfg.perception.contact_s) / 10.0f) * r.mem.r[sr].confidence : 0.0f;
	r.cand_lead = lead_record(r);
	in[IN_T_LEAD] = r.cand_lead >= 0 ? r.mem.r[r.cand_lead].confidence : 0.0f;
	in[IN_T_BUSY] = 0.0f;
	if (r.visual_target != NONE) {
		// What the scav sees right now is fair to read: it is looking at it.
		if (Actor *a = s.actor(r.visual_target)) in[IN_T_BUSY] = a->busy ? 1.0f : 0.0f;
	}

	// Group.
	Group *g = s.group_of(r);
	int others = 0, near = 0, engaging = 0;
	float ally_down = 0.0f;
	r.cand_ally = NONE;
	bool alone = true;
	if (g && !r.left_group) {
		for (Id m : g->members) {
			const ScavRecord *o = s.rec(m);
			if (!o || !o->alive || o->id == r.id || o->left_group) continue;
			others++;
			float d = o->pos.dist(r.pos);
			if (d < 25.0f) near++;
			if (d < 40.0f) alone = false;
			if (cfg_family(s, o->action.id) == Family::COMBAT && s.now - o->last_visual_t < 5.0) engaging++;
			float hurt = std::max(o->inj.bleed, 1.0f - o->hp / std::max(o->max_hp, 1.0f));
			if (hurt > 0.35f && d < s.cfg.groups.assist_m) {
				float sev = clamp01(hurt * (1.0f - d / s.cfg.groups.assist_m * 0.5f));
				if (sev > ally_down) {
					ally_down = sev;
					r.cand_ally = o->id;
				}
			}
		}
	}
	in[IN_G_IN_GROUP] = others > 0 ? 1.0f : 0.0f;
	in[IN_G_LEADER] = g && g->leader == r.id && others > 0 ? 1.0f : 0.0f;
	in[IN_G_ALLIES_NEAR] = clamp01(near / 3.0f);
	in[IN_G_ALLIES_ENGAGING] = others > 0 ? clamp01((float)engaging / others) : 0.0f;
	in[IN_G_ALLY_DOWN] = ally_down;
	float sep = 0.0f;
	if (others > 0 && g) {
		Vec3 c = groups.centroid(s, *g, r.id);
		float d = c.dist(r.pos);
		sep = clamp01((d - s.cfg.groups.regroup_m) / std::max(1.0f, s.cfg.groups.separation_m - s.cfg.groups.regroup_m));
	}
	in[IN_G_SEPARATION] = sep;
	float died_age = (float)(s.now - r.ally_died_t);
	in[IN_G_ALLY_DIED] = died_age < 20.0f ? 1.0f - died_age / 20.0f : 0.0f;
	in[IN_G_MORALE] = g ? g->morale * 0.01f : r.psych.v[MORALE] * 0.01f;
	float adherence = clamp01(0.35f + 0.35f * r.pers.n(LOYALTY) + 0.3f * (1.0f - r.pers.n(INDEPENDENCE)) + (in[IN_G_LEADER] > 0.5f ? 0.2f : 0.0f));
	if (r.left_group) adherence = 0.0f;
	ObjType ot = g ? g->obj.type : ObjType::NONE;
	bool must_move = false;
	if (g && g->obj.region != NO_INDEX && (ot == ObjType::TRAVEL || ot == ObjType::RESUPPLY || ot == ObjType::SHELTER || ot == ObjType::INSPECT || ot == ObjType::RESPOND)) {
		const Region *dest = s.region(g->obj.region);
		must_move = dest && r.pos.flat_dist(dest->center) > std::max(8.0f, dest->radius * 0.6f);
	}
	in[IN_G_OBJ_MOVE] = must_move ? adherence : 0.0f;
	in[IN_G_OBJ_RESUPPLY] = ot == ObjType::RESUPPLY ? adherence : 0.0f;
	in[IN_G_OBJ_SHELTER] = ot == ObjType::SHELTER ? adherence : 0.0f;
	in[IN_G_OBJ_PATROL] = ot == ObjType::PATROL ? adherence : 0.0f;
	in[IN_G_OBJ_PROTECT] = ot == ObjType::PROTECT ? adherence : 0.0f;
	in[IN_G_OBJ_INSPECT] = ot == ObjType::INSPECT ? adherence : 0.0f;
	in[IN_G_OBJ_RESPOND] = ot == ObjType::RESPOND ? adherence : 0.0f;
	in[IN_G_ALONE] = alone ? 1.0f : 0.0f;

	// Environment.
	in[IN_E_DARK] = s.dark ? 1.0f : 0.0f;
	in[IN_E_FOG] = s.fog ? 1.0f : 0.0f;
	in[IN_E_INDOOR] = r.indoor ? 1.0f : 0.0f;
	in[IN_E_EXPOSED] = r.indoor ? 0.0f : r.cold;
	// Shelter: the nearest sheltered region, if any, by straight distance.
	r.cand_shelter = NO_INDEX;
	float best_sh = 1e9f;
	for (const Region &rg : s.regions) {
		if (!rg.shelter && !rg.indoor) continue;
		float d = rg.center.dist(r.pos);
		if (d < best_sh && d < 220.0f) {
			best_sh = d;
			r.cand_shelter = rg.id;
		}
	}
	in[IN_E_SHELTER_NEAR] = r.cand_shelter != NO_INDEX ? clamp01(1.0f - best_sh / 220.0f) : 0.0f;
	// Loot and bodies: the current region and its neighbours, unreserved and not known to fail.
	r.cand_loot = 0;
	r.cand_body = 0;
	float best_loot = 0.0f, best_body = 0.0f;
	auto consider_region = [&](const Region *rg) {
		if (!rg) return;
		for (uint32_t id : rg->loot_targets) {
			LootTarget *t = s.loot_target(id);
			if (!t || !t->exists || t->in_use || t->items <= 0) continue;
			if (s.now - t->searched_t < 600.0 && !t->body) continue;
			if (t->body && t->body_of == r.id) continue;
			if (t->body && s.now - t->searched_t < 120.0) continue;
			int act = t->body ? A_LOOT_BODY : A_LOOT_CONTAINER;
			if (failed_key(s, r, act, id)) continue;
			bool mine = r.action.key == id && (r.action.id == A_LOOT_CONTAINER || r.action.id == A_LOOT_BODY);
			if (!mine) {
				bool taken = false;
				for (const Reservation &v : s.reservations)
					if (v.key == (KEY_LOOT | id) && v.holder != r.id) taken = true;
				if (taken) continue;
			}
			float d = t->pos.dist(r.pos);
			float appeal = inv.target_appeal(s, r, *t) * clamp01(1.2f - d / 90.0f);
			if (t->body) {
				if (appeal > best_body) {
					best_body = appeal;
					r.cand_body = id;
				}
			} else if (appeal > best_loot) {
				best_loot = appeal;
				r.cand_loot = id;
			}
		}
	};
	const Region *here = s.region(r.region);
	consider_region(here);
	if (here) {
		for (uint32_t li : here->links) {
			const Link &l = s.links[li];
			consider_region(s.region(l.a == r.region ? l.b : l.a));
		}
	}
	in[IN_E_LOOT_NEAR] = best_loot;
	in[IN_E_BODY_NEAR] = best_body;
	in[IN_E_DANGER] = here ? clamp01(here->danger) : 0.0f;
	in[IN_A_CURRENT] = 0.0f;
	in[IN_A_TIME] = clamp01((float)(s.now - r.action.started) / 30.0f);
	in[IN_ONE] = 1.0f;
}

Family cfg_family(const SimState &s, int action) {
	if (action < 0 || action >= A_COUNT) return Family::ROUTINE;
	return s.cfg.actions[action].family;
}

Reject UtilityEvaluator::feasible(const SimState &s, const ScavRecord &r, int a) const {
	const ActionDef &d = s.cfg.actions[a];
	bool physical = r.rep == Rep::PHYSICAL;
	if (!physical && !d.abstract_ok) return Reject::ABSTRACT_ONLY_PHYSICAL;
	if (r.done_until[a] > s.now && r.action.id != a) return Reject::COOLDOWN;
	const Supplies &sp = r.sup;
	const float *in = r.inputs;
	bool known = in[IN_T_KNOWN] > 0.5f;
	if (physical && (r.visual_target != NONE || in[IN_T_UNDER_FIRE] > 0.0f || r.turn_to_alert)) {
		if (d.family == Family::ROUTINE || a == A_EAT_DRINK || a == A_SEEK_SHELTER)
			return Reject::THREAT_PRESENT;
		if (r.visual_target != NONE && d.family == Family::ALERT) return Reject::THREAT_PRESENT;
	}
	switch (a) {
		case A_IDLE: return Reject::NONE;
		case A_PATROL:
			if (r.patrol.empty() && r.home_region == NO_INDEX) return Reject::NO_DESTINATION;
			return Reject::NONE;
		case A_TRAVEL:
			if (in[IN_G_OBJ_MOVE] <= 0.0f && r.dest_region == NO_INDEX) return Reject::NO_DESTINATION;
			return Reject::NONE;
		case A_REST:
			if (in[IN_PSY + FATIGUE] < 0.25f) return Reject::NOT_TIRED;
			if (known) return Reject::THREAT_PRESENT;
			return Reject::NONE;
		case A_LOOT_CONTAINER:
			if (r.cand_loot == 0) return Reject::NO_CONTAINER;
			if (sp.free_cells <= 0) return Reject::NO_SPACE;
			return Reject::NONE;
		case A_LOOT_BODY:
			if (r.cand_body == 0) return Reject::NO_BODY;
			if (sp.free_cells <= 0) return Reject::NO_SPACE;
			return Reject::NONE;
		case A_CHECK_GEAR:
			if (r.visual_target != NONE) return Reject::THREAT_PRESENT;
			return Reject::NONE;
		case A_EAT_DRINK:
			if (sp.food + sp.water <= 0) return Reject::NO_FOOD;
			if (in[IN_NEEDS] < 0.3f) return Reject::NOT_HUNGRY;
			if ((r.hunger >= r.thirst && sp.food <= 0 && r.thirst < 0.3f) || (r.thirst > r.hunger && sp.water <= 0 && r.hunger < 0.3f)) return Reject::NO_FOOD;
			return Reject::NONE;
		case A_TREAT_INJURY: {
			bool bleeding = r.inj.bleed > 0.05f;
			bool hurt = r.hp < r.max_hp * 0.9f;
			if (!bleeding && !hurt) return Reject::NOT_INJURED;
			if (bleeding && sp.bandages + sp.meds > 0) return Reject::NONE;
			if (hurt && sp.meds > 0) return Reject::NONE;
			return Reject::NO_MEDS;
		}
		case A_SEEK_SHELTER:
			if (r.indoor) return Reject::ALREADY_SHELTERED;
			if (r.cand_shelter == NO_INDEX) return Reject::NO_SHELTER;
			return Reject::NONE;
		case A_OBSERVE: return Reject::NONE;
		case A_INVESTIGATE:
			if (r.cand_lead < 0) return Reject::NO_LEAD;
			return Reject::NONE;
		case A_SEARCH:
			if (search_record(r) < 0 || r.visual_target != NONE) return Reject::NO_CONTACT;
			return Reject::NONE;
		case A_REGROUP:
			if (in[IN_G_IN_GROUP] < 0.5f) return Reject::NOT_IN_GROUP;
			if (in[IN_G_SEPARATION] < 0.05f) return Reject::NOT_SEPARATED;
			return Reject::NONE;
		case A_ASSIST_ALLY:
			if (r.cand_ally == NONE) return Reject::NO_INJURED_ALLY;
			return Reject::NONE;
		case A_ENGAGE:
			if (!sp.has_weapon) return Reject::NO_WEAPON;
			if (sp.mag <= 0) return Reject::NO_AMMO;
			if (r.visual_target == NONE) return Reject::NO_TARGET_IN_SIGHT;
			return Reject::NONE;
		case A_SUPPRESS: {
			if (!sp.has_weapon) return Reject::NO_WEAPON;
			if (sp.mag <= 1) return Reject::NO_AMMO;
			int p = r.mem.primary();
			const ThreatRecord *t = r.mem.get(p);
			if (r.visual_target != NONE || !t || !t->identified() || s.now - t->last_visual > 5.0 || t->confidence < 0.4f) return Reject::NO_CONTACT;
			return Reject::NONE;
		}
		case A_TAKE_COVER:
		case A_WITHDRAW:
		case A_HIDE:
			if (!known && in[IN_T_UNDER_FIRE] <= 0.0f) return Reject::NO_THREAT;
			return Reject::NONE;
		case A_FLANK:
			if (!sp.has_weapon) return Reject::NO_WEAPON;
			if (!known) return Reject::NO_THREAT;
			return Reject::NONE;
		case A_RELOAD:
			if (!sp.has_weapon) return Reject::NO_WEAPON;
			if (sp.mag >= sp.mag_cap) return Reject::MAG_FULL;
			if (sp.reserve <= 0) return Reject::NO_RESERVE;
			return Reject::NONE;
		case A_SWITCH_WEAPON:
			if (in[IN_BETTER_WEAPON] < 0.5f) return Reject::NO_ALT_WEAPON;
			return Reject::NONE;
		case A_PANIC_FREEZE:
		case A_PANIC_FLEE:
		case A_PANIC_RECKLESS:
			if (r.psych.band < PANICKED) return Reject::NOT_PANICKED;
			if (!known && in[IN_T_UNDER_FIRE] <= 0.0f && in[IN_T_HIT_RECENT] <= 0.0f) return Reject::NO_THREAT;
			if (a == A_PANIC_RECKLESS && (!sp.has_weapon || sp.mag <= 0)) return Reject::NO_AMMO;
			return Reject::NONE;
		case A_HESITATE:
			if (r.psych.band < STRESSED) return Reject::NOT_STRESSED;
			if (r.visual_target == NONE) return Reject::NO_TARGET_IN_SIGHT;
			return Reject::NONE;
		default: return Reject::NONE;
	}
}

float UtilityEvaluator::score_action(const SimState &s, const ScavRecord &r, int a, Contribution *out, int *n_out) const {
	const ActionDef &d = s.cfg.actions[a];
	float sum = d.base;
	int n = 0;
	for (const Consideration &k : d.cons) {
		float v = k.weight * apply_curve(k.curve, r.inputs[k.input], k.a, k.b);
		sum += v;
		if (out && n < 16) out[n++] = {k.input, v};
	}
	if (n_out) *n_out = n;
	return clamp01(sum);
}

int UtilityEvaluator::select(SimState &s, ScavRecord &r) const {
	const UtilityConfig &uc = s.cfg.utility;
	uint64_t window = (uint64_t)std::floor(s.now / std::max(0.1f, uc.window_s));
	int cur = (r.action.status == ActStatus::RUNNING) ? r.action.id : -1;
	int best = A_IDLE;
	float best_score = -1.0f;
	for (int a = 0; a < A_COUNT; a++) {
		ScoreLine &line = r.scores[a];
		line = ScoreLine();
		line.reject = feasible(s, r, a);
		if (line.reject != Reject::NONE) continue;
		line.feasible = true;
		line.raw = score_action(s, r, a, nullptr, nullptr);
		line.variation = stable_noise(r.seed, (uint64_t)a, window) * uc.variation;
		uint32_t key = 0;
		if (a == A_LOOT_CONTAINER) key = r.cand_loot;
		if (a == A_LOOT_BODY) key = r.cand_body;
		line.penalty = failure_penalty(s, r, a, key);
		line.score = clamp01(line.raw + line.variation) * (1.0f - line.penalty);
		if (line.score > best_score) {
			best_score = line.score;
			best = a;
		}
	}
	if (cur >= 0 && r.scores[cur].feasible && best != cur) {
		bool committed = s.now < r.action.commit_until && !r.urgent;
		float margin = committed ? uc.commit_margin : uc.switch_margin;
		if (r.urgent) margin = uc.switch_margin * 0.5f;
		const ActionDef &bd = s.cfg.actions[best];
		const ActionDef &cd = s.cfg.actions[cur];
		bool emergency = bd.emergency && r.scores[best].score >= uc.emergency_threshold && cd.interrupt == Interrupt::ANY;
		if (!(r.scores[best].score > r.scores[cur].score + margin || emergency)) best = cur;
	}
	// A fit, armed scav gets a chance to respond before changing tactics.
	// Keep a running flank or cover approach that already permits a response.
	if (r.rep == Rep::PHYSICAL && r.scores[A_ENGAGE].feasible && r.psych.band < PANICKED &&
			r.inputs[IN_HEALTH] >= 0.5f && s.now - r.last_hit_t <= 2.0 && r.last_response_t < r.last_hit_t) {
		bool moving_to_fight = cur == A_FLANK || (cur == A_TAKE_COVER && r.action.phase < 2);
		best = moving_to_fight && r.scores[cur].feasible ? cur : A_ENGAGE;
	}
	// Keep the current engagement across a missed scan. The motor still
	// requires its own clear view and cannot acquire a new target this way.
	if (cur == A_ENGAGE && r.visual_target == NONE && s.now - r.last_visual_t < 0.35 &&
			r.sup.mag > 0 && r.psych.band < PANICKED && r.inputs[IN_HEALTH] >= 0.5f) {
		const Actor *target = s.actor(r.action.target);
		if (target && target->present && s.hostile(r, *target)) best = cur;
	}
	r.urgent = false;
	return best;
}

void UtilityEvaluator::remember_failure(SimState &s, ScavRecord &r, int action, uint32_t key, uint8_t reason) const {
	const ActionDef &d = s.cfg.actions[action];
	// Better memory holds the lesson longer.
	double hold = d.fail_cooldown_s * (0.7f + 0.6f * r.pers.n(MEMORY));
	int slot = -1;
	for (int i = 0; i < r.fail_count; i++) {
		if (r.fails[i].action == action && r.fails[i].key == key) slot = i;
	}
	if (slot < 0) {
		if (r.fail_count < 8) {
			slot = r.fail_count++;
		} else {
			slot = 0;
			for (int i = 1; i < 8; i++)
				if (r.fails[i].until < r.fails[slot].until) slot = i;
		}
	}
	Failure &f = r.fails[slot];
	bool repeat = f.action == action && f.key == key && f.until > s.now && f.penalty > 0.0f;
	// Repeated failure of the same thing hurts more, up to a cap.
	f.penalty = repeat ? std::min(0.9f, f.penalty + 0.2f) : d.fail_penalty;
	f.action = (uint8_t)action;
	f.key = key;
	f.reason = reason;
	f.until = s.now + hold;
	f.context = r.sup.version;
}

void UtilityEvaluator::invalidate(ScavRecord &r, uint32_t constraint) const {
	// 1: inventory changed, 2: new evidence, 3: world access changed (doors, paths).
	for (int i = r.fail_count - 1; i >= 0; i--) {
		int a = r.fails[i].action;
		bool drop = false;
		if (constraint == 1) drop = a == A_RELOAD || a == A_SWITCH_WEAPON || a == A_EAT_DRINK || a == A_TREAT_INJURY || ((a == A_LOOT_CONTAINER || a == A_LOOT_BODY) && r.fails[i].reason == (uint8_t)Reject::NO_SPACE);
		if (constraint == 2) drop = a == A_INVESTIGATE || a == A_SEARCH;
		if (constraint == 3) drop = a == A_TRAVEL || a == A_REGROUP || a == A_SEEK_SHELTER || a == A_FLANK || a == A_ASSIST_ALLY;
		if (drop) {
			r.fails[i] = r.fails[r.fail_count - 1];
			r.fail_count--;
		}
	}
}

} // namespace scav
