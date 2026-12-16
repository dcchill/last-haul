// ActionRunner: how a chosen action is carried out. Utility picks *what*; this runs *how*,
// through the body's motor commands when physical and through timers and the region graph
// when abstract. Every exit path (success, failure, cancel, death, representation change)
// goes through finish(), which releases reservations and tells the body to stand down.
#include "sim.h"

#include <algorithm>
#include <cmath>
#include <cstring>

namespace scav {

namespace {

CapabilityInputs cap_in(const ScavRecord &r) {
	CapabilityInputs in;
	in.stress = r.psych.v[STRESS] * 0.01f;
	in.fear = r.psych.v[FEAR] * 0.01f;
	in.confidence = r.psych.v[CONFIDENCE] * 0.01f;
	in.fatigue = r.psych.v[FATIGUE] * 0.01f;
	in.head_injury = r.inj.head;
	in.torso_injury = r.inj.torso;
	in.leg_injury = r.inj.legs;
	return in;
}

bool physical(const ScavRecord &r) { return r.rep == Rep::PHYSICAL; }

const ThreatRecord *primary(const ScavRecord &r) {
	if (r.visual_target != NONE) {
		for (int i = 0; i < r.mem.count; ++i)
			if (r.mem.r[i].target == r.visual_target) return &r.mem.r[i];
	}
	return r.mem.get(r.mem.primary());
}

Vec3 threat_pos(const ScavRecord &r) {
	if (const ThreatRecord *t = primary(r)) return t->pos;
	return r.pos + Vec3(-std::sin(r.yaw), 0, -std::cos(r.yaw)) * 10.0f;
}

Rng action_rng(const SimState &s, const ScavRecord &r) {
	return Rng(hash_combine(r.seed, r.decisions * 2654435761ull + (uint64_t)r.action.id), 101);
}

void move(SimState &s, ScavRecord &r, const Vec3 &goal, float speed, float tol, Stance st = Stance::STAND) {
	Command &c = s.command(r, Cmd::MOVE);
	c.pos = goal;
	c.f[0] = speed;
	c.f[1] = tol;
	c.i0 = (int)st;
}

void phase(SimState &s, ScavRecord &r, uint8_t p) {
	r.action.phase = p;
	r.action.phase_t = s.now;
}

void fire_params(const ScavRecord &r, Command &c, float sigma_mult, bool moving) {
	CapabilityInputs in = cap_in(r);
	in.moving = moving;
	Capability cap = derive_capability(r.pers, in);
	c.f[0] = cap.aim_sigma_deg * sigma_mult;
	float hesitation = r.hesitate_until > 0.0 ? 0.4f : 0.0f;
	c.f[1] = cap.reaction_s + hesitation;
	int burst = 1;
	if (r.sup.weapon_auto) {
		// Discipline keeps bursts short; nerves and aggression stretch them.
		float b = 2.0f + 3.0f * (1.0f - r.pers.n(DISCIPLINE)) * 0.6f + 2.0f * r.pers.n(AGGRESSION) * 0.4f + 2.0f * r.psych.v[STRESS] * 0.01f;
		burst = (int)std::lround(clampf(b, 2.0f, 6.0f));
	}
	c.f[2] = (float)burst;
	c.f[3] = cap.burst_pause_s;
	c.f[4] = cap.head_share;
	c.f[5] = cap.recoil_control;
}

void attack(SimState &s, ScavRecord &r, Id target, bool moving, float sigma_mult = 1.0f) {
	r.action.target = target;
	Command &c = s.command(r, Cmd::ATTACK);
	c.target = target;
	c.pos = threat_pos(r) + Vec3(0, 1.3f, 0);
	c.i0 = moving ? 1 : 0;
	fire_params(r, c, sigma_mult, moving);
}

uint32_t pos_key(const Vec3 &p) {
	int x = (int)std::floor(p.x / 2.0f), z = (int)std::floor(p.z / 2.0f);
	return (uint32_t)(hash_combine((uint64_t)(int64_t)x, (uint64_t)(int64_t)z) & 0x0FFFFFFFu);
}

// A region the group objective or personal plan wants this scav to reach.
uint32_t travel_dest(const SimState &s, const ScavRecord &r) {
	if (r.inputs[IN_G_OBJ_MOVE] > 0.0f) {
		if (const Group *g = r.group < s.groups.size() ? &s.groups[r.group] : nullptr) return g->obj.region;
	}
	return r.dest_region;
}

// For physical travel: the next point to walk to toward a region.
Vec3 next_waypoint(SimState &s, ScavRecord &r, RegionGraph &graph, uint32_t dest, bool *at_dest) {
	*at_dest = false;
	const Region *d = s.region(dest);
	if (!d) {
		*at_dest = true;
		return r.pos;
	}
	if (r.region == dest || r.pos.flat_dist(d->center) < std::max(8.0f, d->radius * 0.6f)) {
		*at_dest = r.pos.flat_dist(d->center) < std::max(8.0f, d->radius * 0.6f);
		return d->center;
	}
	std::vector<uint32_t> route = graph.route(s, r.region, dest);
	if (route.empty()) return d->center; // the body's own pathing still tries
	const Region *next = s.region(route[0]);
	return next ? next->center : d->center;
}

// Away from the threat: prefers a point the threat cannot see, testing at most three rays.
Vec3 withdraw_goal(SimState &s, ScavRecord &r, float base_m, bool check_sight) {
	Vec3 threat = threat_pos(r);
	Vec3 away = (r.pos - threat).flat().normalized();
	if (away.length_sq() < 0.01f) away = Vec3(std::sin(r.yaw), 0, std::cos(r.yaw));
	Rng rng = action_rng(s, r);
	float side = rng.range(-0.5f, 0.5f);
	Vec3 best = r.pos + away * base_m;
	const float dists[3] = {base_m, base_m * 1.5f, base_m * 2.0f};
	for (int i = 0; i < 3; i++) {
		float c = std::cos(side), sn = std::sin(side);
		Vec3 dir(away.x * c - away.z * sn, 0, away.x * sn + away.z * c);
		Vec3 cand = r.pos + dir * dists[i];
		best = cand;
		if (!check_sight || !s.world || s.rays_left <= 0) break;
		s.rays_left--;
		s.metrics.rays++;
		if (!s.world->ray_clear(threat + Vec3(0, 1.5f, 0), cand + Vec3(0, 1.4f, 0), 0, 0)) break;
	}
	return best;
}

void set_abstract_route(SimState &s, ScavRecord &r, RegionGraph &graph, uint32_t dest) {
	r.route.clear();
	if (dest == NO_INDEX || dest == r.region) return;
	r.route = graph.route(s, r.region, dest);
}

} // namespace

// ------------------------------------------------------------------ reservations

bool ActionRunner::reserved_by_other(const SimState &s, uint32_t key, Id holder) const {
	for (const Reservation &v : s.reservations)
		if (v.key == key && v.holder != holder && v.until >= s.now) return true;
	return false;
}

bool ActionRunner::reserve(SimState &s, uint32_t key, Id holder, float seconds) {
	if (reserved_by_other(s, key, holder)) return false;
	for (Reservation &v : s.reservations) {
		if (v.key == key && v.holder == holder) {
			v.until = s.now + seconds;
			return true;
		}
	}
	s.reservations.push_back({key, holder, s.now + seconds});
	if (ScavRecord *r = s.rec(holder)) r->reserved = key;
	return true;
}

void ActionRunner::release(SimState &s, ScavRecord &r) {
	if (r.reserved == 0) return;
	s.reservations.erase(std::remove_if(s.reservations.begin(), s.reservations.end(), [&](const Reservation &v) { return v.holder == r.id; }), s.reservations.end());
	r.reserved = 0;
}

// ------------------------------------------------------------------ lifecycle

void ActionRunner::finish(SimState &s, ScavRecord &r, ActStatus status, UtilityEvaluator &u, uint8_t reason) {
	ActionState &a = r.action;
	if (a.status != ActStatus::RUNNING) return;
	a.status = status;
	a.fail_reason = reason;
	release(s, r);
	const ActionDef &d = s.cfg.actions[a.id];
	if (status == ActStatus::SUCCESS && d.done_cooldown_s > 0.0f) r.done_until[a.id] = s.now + d.done_cooldown_s;
	if (status == ActStatus::FAILURE) {
		u.remember_failure(s, r, a.id, a.key, reason);
	}
	if (status == ActStatus::SUCCESS && (a.id == A_TRAVEL || a.id == A_SEEK_SHELTER)) {
		psych_event(r.psych, r.pers, PsyEvent::OBJECTIVE_DONE, 0.5f, s.cfg.psych);
	}
	if (physical(r) && (status != ActStatus::SUCCESS || a.id == A_TAKE_COVER || a.id == A_HIDE ||
			a.id == A_ENGAGE || a.id == A_SUPPRESS || a.id == A_FLANK || a.id == A_WITHDRAW || a.id == A_PANIC_RECKLESS)) {
		s.command(r, Cmd::CANCEL);
	}
	r.pending_event = true;
	if (s.trace_on && (status == ActStatus::FAILURE || r.id == s.inspected)) {
		TraceEntry e;
		e.t = s.now;
		e.scav = r.id;
		e.kind = 0;
		e.a = a.id;
		e.text = std::string(ACTION_NAMES[a.id]) + (status == ActStatus::SUCCESS ? " done" : status == ActStatus::FAILURE ? " failed" : " cancelled");
		if (status == ActStatus::FAILURE && reason < (uint8_t)Reject::COUNT) e.text += std::string(": ") + REJECT_NAMES[reason];
		s.push_trace(e);
	}
}

void ActionRunner::cancel(SimState &s, ScavRecord &r, const char *why) {
	if (r.action.status != ActStatus::RUNNING) return;
	ActionState &a = r.action;
	a.status = ActStatus::CANCELLED;
	release(s, r);
	if (physical(r)) s.command(r, Cmd::CANCEL);
	(void)why;
}

void ActionRunner::start(SimState &s, ScavRecord &r, int act, UtilityEvaluator &u, GroupManager &groups, InventoryEvaluator &inv, RegionGraph &graph) {
	(void)inv;
	if (!r.alive) return;
	bool resume = r.action.status == ActStatus::RUNNING && r.action.id == act;
	ActionState prev = r.action;
	if (!resume && prev.status == ActStatus::RUNNING) cancel(s, r, "switch");
	ActionState &a = r.action;
	if (!resume) {
		a = ActionState();
		a.id = (uint8_t)act;
		a.started = s.now;
		const ActionDef &d = s.cfg.actions[act];
		float disc = r.pers.n(DISCIPLINE);
		a.commit_until = s.now + d.commit_s * (0.7f + s.cfg.utility.discipline_commit * disc);
		a.score = r.scores[act].score;
	} else if (physical(r)) {
		// A representation change: the same action continues in the new body.
		s.command(r, Cmd::CANCEL);
	}
	a.status = ActStatus::RUNNING;
	phase(s, r, 0);
	a.counter = 0;
	Rng rng = action_rng(s, r);
	const bool phys = physical(r);
	switch (act) {
		case A_IDLE:
			a.dur = rng.range(2.0f, 5.0f);
			if (phys) s.command(r, Cmd::STOP);
			break;
		case A_PATROL: {
			Vec3 goal = r.home;
			if (!r.patrol.empty()) {
				goal = r.patrol[r.patrol_i % r.patrol.size()];
			} else if (const Region *home = s.region(r.home_region)) {
				// Wander around home along the region's own paths, which lie on the navmesh.
				goal = home->center;
				if (!home->links.empty()) {
					uint32_t li = home->links[rng.range_i(0, (int)home->links.size() - 1)];
					const Link &l = s.links[li];
					float m = std::min(l.length * 0.5f, rng.range(8.0f, 30.0f));
					goal = graph.point_on_link(s, li, m, l.a == home->id);
				}
			}
			a.goal = goal;
			a.dur = rng.range(12.0f, 25.0f);
			if (phys) move(s, r, goal, 0.6f, 1.0f);
			break;
		}
		case A_TRAVEL:
		case A_SEEK_SHELTER: {
			uint32_t dest = act == A_SEEK_SHELTER ? r.cand_shelter : travel_dest(s, r);
			a.key = dest;
			if (dest == NO_INDEX) {
				finish(s, r, ActStatus::FAILURE, u, (uint8_t)Reject::NO_DESTINATION);
				return;
			}
			if (phys) {
				// Followers keep near a travelling leader instead of each finding their own way.
				Group *g = s.group_of(r);
				ScavRecord *lead = g ? s.rec(g->leader) : nullptr;
				if (act == A_TRAVEL && lead && lead->id != r.id && lead->alive && lead->pos.dist(r.pos) < 50.0f && lead->action.id == A_TRAVEL) {
					Vec3 back = (r.pos - lead->pos).flat().normalized();
					a.goal = lead->pos + back * 4.0f;
				} else {
					bool here = false;
					a.goal = next_waypoint(s, r, graph, dest, &here);
					if (here) {
						finish(s, r, ActStatus::SUCCESS, u);
						return;
					}
				}
				move(s, r, a.goal, act == A_SEEK_SHELTER ? 0.8f : 0.7f, 2.0f);
			} else {
				set_abstract_route(s, r, graph, dest);
				if (r.route.empty() && r.region != dest) {
					finish(s, r, ActStatus::FAILURE, u, (uint8_t)Reject::NO_ROUTE);
					return;
				}
			}
			break;
		}
		case A_REST:
			a.dur = rng.range(12.0f, 25.0f);
			if (phys) {
				s.command(r, Cmd::STOP);
				s.command(r, Cmd::STANCE).i0 = (int)Stance::CROUCH;
			}
			break;
		case A_LOOT_CONTAINER:
		case A_LOOT_BODY: {
			uint32_t id = act == A_LOOT_CONTAINER ? r.cand_loot : r.cand_body;
			if (resume) id = prev.key;
			a.key = id;
			LootTarget *t = s.loot_target(id);
			if (!t || !t->exists || t->in_use || !reserve(s, KEY_LOOT | id, r.id, 120.0f)) {
				finish(s, r, ActStatus::FAILURE, u, (uint8_t)(act == A_LOOT_BODY ? Reject::NO_BODY : Reject::NO_CONTAINER));
				return;
			}
			a.goal = t->pos;
			if (phys) {
				move(s, r, t->pos, 0.75f, 1.4f);
			} else {
				set_abstract_route(s, r, graph, t->region);
			}
			break;
		}
		case A_CHECK_GEAR:
			a.dur = rng.range(3.0f, 5.0f);
			if (phys) s.command(r, Cmd::STOP);
			break;
		case A_EAT_DRINK:
			a.kind = (r.thirst > r.hunger && r.sup.water > 0) || r.sup.food <= 0 ? 3 : 2;
			a.dur = 3.5f;
			if (phys) {
				s.command(r, Cmd::STOP);
				Command &c = s.command(r, Cmd::USE_ITEM);
				c.i0 = a.kind;
				c.f[0] = a.dur;
			}
			break;
		case A_TREAT_INJURY:
			a.kind = (r.inj.bleed > 0.05f && r.sup.bandages > 0) ? 1 : 0;
			a.dur = 3.0f * (1.3f - 0.5f * r.pers.n(MEDICAL_PROFICIENCY));
			if (phys) {
				s.command(r, Cmd::STOP);
				s.command(r, Cmd::STANCE).i0 = (int)Stance::CROUCH;
				Command &c = s.command(r, Cmd::USE_ITEM);
				c.i0 = a.kind;
				c.f[0] = a.dur;
			}
			break;
		case A_OBSERVE:
			a.dur = rng.range(3.0f, 6.0f) * (0.8f + 0.4f * r.pers.n(CAUTION));
			if (phys) {
				s.command(r, Cmd::STOP);
				s.command(r, Cmd::LOOK_AROUND).f[0] = a.dur;
			}
			break;
		case A_INVESTIGATE: {
			const ThreatRecord *t = r.mem.get(r.cand_lead);
			if (!t) {
				finish(s, r, ActStatus::SUCCESS, u);
				return;
			}
			a.goal = t->pos;
			a.key = pos_key(t->pos);
			if (phys) {
				bool sneak = r.pers.n(CAUTION) > 0.65f;
				move(s, r, a.goal, 0.65f + 0.25f * r.pers.n(AGGRESSION), 2.5f, sneak ? Stance::CROUCH : Stance::STAND);
			} else {
				set_abstract_route(s, r, graph, graph.nearest(s, a.goal));
			}
			break;
		}
		case A_SEARCH: {
			const ThreatRecord *t = primary(r);
			for (int i = 0; i < r.mem.count; i++) {
				const ThreatRecord &c = r.mem.r[i];
				if ((c.identified() || c.target != NONE) && !c.investigated) t = &c;
			}
			if (!t) {
				finish(s, r, ActStatus::SUCCESS, u);
				return;
			}
			a.goal = t->pos;
			a.target = t->target;
			if (phys) move(s, r, a.goal, 0.9f, 2.0f);
			break;
		}
		case A_REGROUP: {
			Group *g = s.group_of(r);
			if (!g) {
				finish(s, r, ActStatus::FAILURE, u, (uint8_t)Reject::NOT_IN_GROUP);
				return;
			}
			ScavRecord *lead = s.rec(g->leader);
			a.goal = (lead && lead->alive && lead->id != r.id) ? lead->pos : groups.centroid(s, *g, r.id);
			if (phys) {
				move(s, r, a.goal, 0.9f, s.cfg.groups.regroup_m * 0.5f);
			} else {
				set_abstract_route(s, r, graph, graph.nearest(s, a.goal));
			}
			break;
		}
		case A_ASSIST_ALLY: {
			ScavRecord *ally = s.rec(r.cand_ally);
			if (!ally || !ally->alive || !reserve(s, KEY_ALLY | ally->id, r.id, 40.0f)) {
				finish(s, r, ActStatus::FAILURE, u, (uint8_t)Reject::NO_INJURED_ALLY);
				return;
			}
			a.target = ally->id;
			a.goal = ally->pos;
			if (phys) move(s, r, ally->pos, 0.95f, 1.5f);
			break;
		}
		case A_ENGAGE:
			a.target = r.visual_target;
			if (phys) {
				const ThreatRecord *t = primary(r);
				float d = t ? t->pos.dist(r.pos) : 20.0f;
				s.command(r, Cmd::STOP);
				s.command(r, Cmd::STANCE).i0 = (int)(d > 18.0f && r.pers.n(CAUTION) > 0.55f ? Stance::CROUCH : Stance::STAND);
				attack(s, r, a.target, false);
				// A push is called out first, so the player can hear it coming.
				if (r.pers.n(AGGRESSION) > 0.7f && r.inputs[IN_T_NEAR] > 0.6f) s.command(r, Cmd::BARK).i0 = 0;
			}
			break;
		case A_SUPPRESS: {
			a.dur = rng.range(1.5f, 3.0f);
			if (phys) {
				Command &c = s.command(r, Cmd::SUPPRESS);
				c.pos = threat_pos(r) + Vec3(0, 1.2f, 0);
				fire_params(r, c, 1.0f, false);
				s.command(r, Cmd::STOP);
			}
			break;
		}
		case A_TAKE_COVER:
		case A_HIDE:
			a.kind = act == A_HIDE ? 1 : 0;
			if (phys) {
				Command &c = s.command(r, Cmd::FIND_COVER);
				c.pos = threat_pos(r);
				c.i0 = a.kind;
				c.f[0] = 11.0f;
				// Keep returning fire while looking, if the scav already has a target in sight.
				if (r.visual_target != NONE && act == A_TAKE_COVER && r.sup.mag > 0) attack(s, r, r.visual_target, true);
			}
			break;
		case A_FLANK: {
			Vec3 threat = threat_pos(r);
			Vec3 dir = (r.pos - threat).flat().normalized();
			if (dir.length_sq() < 0.01f) dir = Vec3(1, 0, 0);
			float side = stable_noise(r.seed, 17, (uint64_t)(s.now / 20.0)) < 0.0f ? -1.0f : 1.0f;
			float ang = side * rng.range(70.0f, 110.0f) * 0.0174533f;
			Vec3 rot(dir.x * std::cos(ang) - dir.z * std::sin(ang), 0, dir.x * std::sin(ang) + dir.z * std::cos(ang));
			a.goal = threat + rot * 12.0f;
			a.key = pos_key(a.goal);
			if (phys) {
				move(s, r, a.goal, 1.05f, 1.5f);
				if (r.visual_target != NONE && r.sup.mag > 0) attack(s, r, r.visual_target, true);
			}
			break;
		}
		case A_RELOAD:
			if (phys) {
				if (r.inputs[IN_T_KNOWN] > 0.5f && r.pers.n(CAUTION) > 0.4f) s.command(r, Cmd::STANCE).i0 = (int)Stance::CROUCH;
				s.command(r, Cmd::RELOAD);
			} else {
				s.request(Req::RELOAD, r.id);
				finish(s, r, ActStatus::SUCCESS, u);
				return;
			}
			break;
		case A_SWITCH_WEAPON:
			if (phys) {
				s.command(r, Cmd::SWITCH_WEAPON);
			} else {
				s.request(Req::EQUIP_BEST, r.id);
				finish(s, r, ActStatus::SUCCESS, u);
				return;
			}
			break;
		case A_WITHDRAW:
			if (phys) {
				a.goal = withdraw_goal(s, r, 12.0f, true);
				move(s, r, a.goal, 1.15f, 1.5f);
				if (r.visual_target != NONE && r.pers.n(BRAVERY) > 0.5f && r.sup.mag > 0) {
					attack(s, r, r.visual_target, true, 1.3f);
				} else {
					s.command(r, Cmd::CEASE_FIRE);
				}
			} else {
				// Abstract: fall back to the neighbouring region furthest from the threat.
				const Region *here = s.region(r.region);
				uint32_t best = NO_INDEX;
				float best_d = -1.0f;
				Vec3 threat = threat_pos(r);
				if (here) {
					for (uint32_t li : here->links) {
						const Link &l = s.links[li];
						uint32_t other = l.a == r.region ? l.b : l.a;
						const Region *o = s.region(other);
						if (!o || l.blocked) continue;
						float d = o->center.dist(threat);
						if (d > best_d) {
							best_d = d;
							best = other;
						}
					}
				}
				set_abstract_route(s, r, graph, best);
			}
			break;
		case A_PANIC_FREEZE:
			a.dur = rng.range(1.5f, 3.5f) * (1.3f - r.pers.n(DISCIPLINE) * 0.6f);
			if (phys) {
				s.command(r, Cmd::CEASE_FIRE);
				s.command(r, Cmd::FREEZE).f[0] = a.dur;
				s.command(r, Cmd::BARK).i0 = 4;
			}
			break;
		case A_PANIC_FLEE:
			a.dur = rng.range(4.0f, 8.0f);
			if (phys) {
				a.goal = withdraw_goal(s, r, 25.0f, false);
				s.command(r, Cmd::CEASE_FIRE);
				s.command(r, Cmd::STANCE).i0 = (int)Stance::STAND;
				move(s, r, a.goal, 1.25f, 2.0f);
				s.command(r, Cmd::BARK).i0 = 4;
			}
			// Someone who runs from their friends may not come back.
			if (Group *g = s.group_of(r)) {
				float p = (1.0f - r.pers.n(LOYALTY)) * r.pers.n(INDEPENDENCE) * 0.6f;
				if (groups.living_members(s, *g) > 1 && rng.chance(p)) groups.leave(s, r, true);
			}
			break;
		case A_PANIC_RECKLESS:
			a.dur = rng.range(3.0f, 5.0f);
			if (phys) {
				a.goal = threat_pos(r);
				s.command(r, Cmd::STANCE).i0 = (int)Stance::STAND;
				move(s, r, a.goal, 1.15f, 3.0f);
				if (r.visual_target != NONE) {
					attack(s, r, r.visual_target, true, 1.4f);
				} else {
					Command &c = s.command(r, Cmd::SUPPRESS);
					c.pos = a.goal + Vec3(0, 1.2f, 0);
					fire_params(r, c, 1.6f, true);
				}
				s.command(r, Cmd::BARK).i0 = 0;
			}
			break;
		case A_HESITATE:
			a.dur = rng.range(0.5f, 1.5f) * (1.4f - r.psych.v[CONFIDENCE] * 0.01f);
			r.hesitate_until = s.now + a.dur;
			if (phys) {
				s.command(r, Cmd::CEASE_FIRE);
				s.command(r, Cmd::STOP);
			}
			break;
		default: break;
	}
	if (s.trace_on && (r.id == s.inspected || !resume)) {
		TraceEntry e;
		e.t = s.now;
		e.scav = r.id;
		e.kind = 0;
		e.a = (uint8_t)act;
		e.b = prev.id;
		e.score = a.score;
		uint32_t h = 2166136261u;
		for (int i = 0; i < IN_COUNT; i++) {
			uint32_t bits;
			float v = r.inputs[i];
			std::memcpy(&bits, &v, 4);
			h = (h ^ bits) * 16777619u;
		}
		e.context_hash = h;
		e.text = resume ? std::string("resumed ") + ACTION_NAMES[act] : std::string(ACTION_NAMES[act]);
		s.push_trace(e);
	}
}

void ActionRunner::update(SimState &s, ScavRecord &r, UtilityEvaluator &u, GroupManager &groups, InventoryEvaluator &inv, RegionGraph &graph) {
	(void)inv;
	ActionState &a = r.action;
	if (a.status != ActStatus::RUNNING || !r.alive) return;
	const ActionDef &d = s.cfg.actions[a.id];
	double elapsed = s.now - a.started;
	double in_phase = s.now - a.phase_t;
	if (elapsed > d.max_s) {
		// Long-running routines simply end; anything with a goal that took too long failed.
		bool routine = a.id == A_IDLE || a.id == A_PATROL || a.id == A_REST || a.id == A_OBSERVE || a.id == A_TAKE_COVER || a.id == A_HIDE || a.id == A_ENGAGE;
		finish(s, r, routine ? ActStatus::SUCCESS : ActStatus::FAILURE, u, (uint8_t)Reject::NONE);
		return;
	}
	const bool phys = physical(r);
	switch (a.id) {
		case A_IDLE:
		case A_REST:
		case A_OBSERVE:
		case A_SUPPRESS:
		case A_PANIC_FREEZE:
		case A_HESITATE:
			if (in_phase >= a.dur || (a.id == A_REST && r.psych.v[FATIGUE] < 8.0f)) finish(s, r, ActStatus::SUCCESS, u);
			break;
		case A_PATROL:
			if (!phys) {
				if (in_phase > a.dur) {
					a.counter++;
					if (a.counter >= 3) {
						finish(s, r, ActStatus::SUCCESS, u);
					} else {
						// Abstract patrol legs move along the home region's own navmesh paths.
						r.pos = Vec3::lerp(r.home, a.goal, 0.5f + 0.5f * stable_noise(r.seed, a.counter, 3));
						phase(s, r, 0);
					}
				}
			} else if (a.phase == 1 && in_phase > 2.0) {
				phase(s, r, 0);
				if (!r.patrol.empty()) a.goal = r.patrol[r.patrol_i % r.patrol.size()];
				move(s, r, a.goal, 0.6f, 1.0f);
			}
			break;
		case A_TRAVEL:
		case A_SEEK_SHELTER: {
			uint32_t dest = a.key;
			if (a.id == A_SEEK_SHELTER && r.indoor) {
				finish(s, r, ActStatus::SUCCESS, u);
				break;
			}
			if (!phys) {
				if (r.route.empty() && r.link == NO_INDEX) finish(s, r, r.region == dest ? ActStatus::SUCCESS : ActStatus::FAILURE, u, (uint8_t)Reject::NO_ROUTE);
				break;
			}
			// The objective may have moved on; follow the current one.
			if (a.id == A_TRAVEL) {
				uint32_t now_dest = travel_dest(s, r);
				if (now_dest != NO_INDEX && now_dest != dest) {
					a.key = dest = now_dest;
				}
			}
			const Region *dr = s.region(dest);
			if (dr && r.pos.flat_dist(dr->center) < std::max(8.0f, dr->radius * 0.6f)) {
				finish(s, r, ActStatus::SUCCESS, u);
				break;
			}
			Group *g = s.group_of(r);
			ScavRecord *lead = g ? s.rec(g->leader) : nullptr;
			if (a.id == A_TRAVEL && lead && lead->id != r.id && lead->alive && lead->pos.dist(r.pos) < 50.0f && lead->action.id == A_TRAVEL) {
				Vec3 back = (r.pos - lead->pos).flat().normalized();
				Vec3 goal = lead->pos + back * 4.0f;
				if (goal.dist(a.goal) > 4.0f) {
					a.goal = goal;
					move(s, r, goal, 0.75f, 2.0f);
				}
			} else if (in_phase > 6.0 && r.vel.length_sq() < 0.04f) {
				bool here = false;
				a.goal = next_waypoint(s, r, graph, dest, &here);
				phase(s, r, 0);
				move(s, r, a.goal, a.id == A_SEEK_SHELTER ? 0.8f : 0.7f, 2.0f);
			}
			break;
		}
		case A_LOOT_CONTAINER:
		case A_LOOT_BODY: {
			LootTarget *t = s.loot_target(a.key);
			if (!t || !t->exists || (t->in_use && a.phase < 2)) {
				finish(s, r, ActStatus::FAILURE, u, (uint8_t)(a.id == A_LOOT_BODY ? Reject::NO_BODY : Reject::NO_CONTAINER));
				break;
			}
			reserve(s, KEY_LOOT | a.key, r.id, 60.0f);
			if (!phys) {
				if (a.phase == 0 && r.route.empty() && r.link == NO_INDEX) {
					if (r.region != t->region) {
						finish(s, r, ActStatus::FAILURE, u, (uint8_t)Reject::NO_ROUTE);
						break;
					}
					r.pos = t->pos;
					phase(s, r, 1);
					a.dur = s.cfg.world.loot_s * (1.2f - 0.4f * r.pers.n(RESOURCEFULNESS));
				} else if (a.phase == 1 && in_phase >= a.dur) {
					Request &q = s.request(Req::LOOT_TRANSFER, r.id);
					q.key = a.key;
					q.i0 = 3 + (int)(5.0f * r.pers.n(RESOURCEFULNESS) + 2.0f * r.pers.n(GREED));
					phase(s, r, 2);
				} else if (a.phase == 2 && in_phase > 10.0) {
					finish(s, r, ActStatus::FAILURE, u, (uint8_t)Reject::NO_CONTAINER);
				}
			} else if (a.phase == 2 && in_phase > 10.0) {
				finish(s, r, ActStatus::FAILURE, u, (uint8_t)Reject::NO_CONTAINER);
			}
			break;
		}
		case A_CHECK_GEAR:
			if (a.phase == 0 && in_phase >= a.dur) {
				if (r.inputs[IN_BETTER_WEAPON] > 0.5f) {
					if (phys) {
						s.command(r, Cmd::SWITCH_WEAPON);
						phase(s, r, 1);
					} else {
						s.request(Req::EQUIP_BEST, r.id);
						finish(s, r, ActStatus::SUCCESS, u);
					}
				} else if (r.sup.mag < r.sup.mag_cap && r.sup.reserve > 0) {
					if (phys) {
						s.command(r, Cmd::RELOAD);
						phase(s, r, 1);
					} else {
						s.request(Req::RELOAD, r.id);
						finish(s, r, ActStatus::SUCCESS, u);
					}
				} else {
					finish(s, r, ActStatus::SUCCESS, u);
				}
			} else if (a.phase == 1 && in_phase > 8.0) {
				finish(s, r, ActStatus::SUCCESS, u);
			}
			break;
		case A_EAT_DRINK:
		case A_TREAT_INJURY:
			if (!phys && in_phase >= a.dur) {
				s.request(Req::CONSUME, r.id).i0 = a.kind;
				finish(s, r, ActStatus::SUCCESS, u);
			} else if (phys && in_phase > a.dur + 6.0) {
				finish(s, r, ActStatus::FAILURE, u, (uint8_t)Reject::NO_MEDS);
			}
			break;
		case A_INVESTIGATE:
			if (!phys) {
				if (r.route.empty() && r.link == NO_INDEX) {
					for (int i = 0; i < r.mem.count; i++)
						if (r.mem.r[i].pos.dist(a.goal) < 6.0f) r.mem.r[i].investigated = true;
					finish(s, r, ActStatus::SUCCESS, u);
				}
			} else if (a.phase == 1 && in_phase > a.dur) {
				for (int i = 0; i < r.mem.count; i++) {
					ThreatRecord &t = r.mem.r[i];
					if (t.pos.dist(a.goal) < t.uncertainty + 6.0f) {
						t.investigated = true;
						t.confidence *= 0.6f;
					}
				}
				finish(s, r, ActStatus::SUCCESS, u);
			}
			break;
		case A_SEARCH:
			if (!phys) {
				finish(s, r, ActStatus::SUCCESS, u);
			} else if (a.phase == 1 && in_phase > 2.5) {
				a.counter++;
				if (a.counter > 2) {
					// Gave up: this lead is spent.
					for (int i = 0; i < r.mem.count; i++) {
						ThreatRecord &t = r.mem.r[i];
						if (t.target == a.target || t.pos.dist(a.goal) < 10.0f) {
							t.investigated = true;
							t.confidence *= 0.4f;
						}
					}
					finish(s, r, ActStatus::SUCCESS, u);
				} else {
					Rng rng = action_rng(s, r);
					float ang = rng.range(0.0f, 6.2831853f);
					const ThreatRecord *t = primary(r);
					float spread = t ? clampf(t->uncertainty, 3.0f, 8.0f) : 4.0f;
					a.goal = a.goal + Vec3(std::cos(ang), 0, std::sin(ang)) * rng.range(3.0f, spread);
					phase(s, r, 0);
					move(s, r, a.goal, 0.8f, 2.0f);
				}
			}
			break;
		case A_REGROUP: {
			Group *g = s.group_of(r);
			if (!g || r.inputs[IN_G_SEPARATION] < 0.02f) {
				finish(s, r, ActStatus::SUCCESS, u);
				break;
			}
			ScavRecord *lead = s.rec(g->leader);
			Vec3 goal = (lead && lead->alive && lead->id != r.id) ? lead->pos : groups.centroid(s, *g, r.id);
			if (phys) {
				if (r.pos.dist(goal) < s.cfg.groups.regroup_m * 0.6f) {
					finish(s, r, ActStatus::SUCCESS, u);
				} else if (goal.dist(a.goal) > 6.0f) {
					a.goal = goal;
					move(s, r, goal, 0.9f, s.cfg.groups.regroup_m * 0.5f);
				}
			} else if (r.route.empty() && r.link == NO_INDEX) {
				finish(s, r, ActStatus::SUCCESS, u);
			}
			break;
		}
		case A_ASSIST_ALLY: {
			ScavRecord *ally = s.rec(a.target);
			if (!ally || !ally->alive) {
				finish(s, r, ActStatus::SUCCESS, u);
				break;
			}
			if (phys && a.phase == 0 && ally->pos.dist(a.goal) > 3.0f) {
				a.goal = ally->pos;
				move(s, r, a.goal, 0.95f, 1.5f);
			}
			if (phys && a.phase == 2 && in_phase > a.dur) finish(s, r, ActStatus::SUCCESS, u);
			if (!phys) finish(s, r, ActStatus::SUCCESS, u);
			break;
		}
		case A_ENGAGE: {
			if (!phys) {
				finish(s, r, ActStatus::CANCELLED, u);
				break;
			}
			Actor *t = s.actor(a.target);
			if (!t || !t->alive) {
				if (t && !t->alive) psych_event(r.psych, r.pers, PsyEvent::ENEMY_DOWNED, 1.0f, s.cfg.psych);
				finish(s, r, ActStatus::SUCCESS, u);
				break;
			}
			if (r.visual_target != NONE && r.visual_target != a.target) {
				a.target = r.visual_target;
				attack(s, r, a.target, false);
			}
			if (r.visual_target == NONE && s.now - r.last_visual_t > 1.2) finish(s, r, ActStatus::SUCCESS, u);
			if (r.sup.mag <= 0) finish(s, r, ActStatus::SUCCESS, u);
			break;
		}
		case A_TAKE_COVER:
		case A_HIDE:
			if (!phys) {
				finish(s, r, ActStatus::CANCELLED, u);
				break;
			}
			if (a.id == A_TAKE_COVER && r.visual_target != NONE && a.target != r.visual_target && r.sup.mag > 0) {
				attack(s, r, r.visual_target, a.phase != 2);
			}
			// Give the body time for a full peek cycle, then release an unusable spot.
			if (a.id == A_TAKE_COVER && a.phase == 2 && in_phase > 6.0 && s.now - r.last_response_t > 6.0 && r.inputs[IN_T_KNOWN] > 0.5f) {
				finish(s, r, ActStatus::FAILURE, u, (uint8_t)Reject::NO_ROUTE);
				break;
			}
			// Holding: done once nothing hostile has been known for a while.
			if (a.phase == 2 && r.inputs[IN_T_KNOWN] < 0.5f && s.now - r.last_visual_t > 6.0) finish(s, r, ActStatus::SUCCESS, u);
			if (a.phase == 2 && a.id == A_HIDE && in_phase > 20.0) finish(s, r, ActStatus::SUCCESS, u);
			if (a.phase == 0 && in_phase > 4.0) finish(s, r, ActStatus::FAILURE, u, (uint8_t)Reject::NO_ROUTE);
			break;
		case A_FLANK:
			if (!phys) {
				finish(s, r, ActStatus::CANCELLED, u);
				break;
			}
			if (r.visual_target != NONE && r.sup.mag > 0 && a.target != r.visual_target) {
				attack(s, r, r.visual_target, true);
			}
			break;
		case A_RELOAD:
		case A_SWITCH_WEAPON:
			if (in_phase > 8.0) finish(s, r, ActStatus::FAILURE, u, (uint8_t)Reject::NO_RESERVE);
			break;
		case A_WITHDRAW:
			if (!phys) {
				if (r.route.empty() && r.link == NO_INDEX) finish(s, r, ActStatus::SUCCESS, u);
			}
			break;
		case A_PANIC_FLEE:
		case A_PANIC_RECKLESS:
			if (in_phase >= a.dur) finish(s, r, ActStatus::SUCCESS, u);
			break;
		default: break;
	}
}

void ActionRunner::on_event(SimState &s, ScavRecord &r, uint32_t seq, BodyEvent e, const Vec3 &pos, const Vec3 &aux, int i0, float f0, UtilityEvaluator &u) {
	ActionState &a = r.action;
	r.pending_event = true;
	// Informational reports apply whatever the body is doing.
	if (e == BodyEvent::SHOT_FIRED) {
		r.exertion = 2;
		if (r.visual_target != NONE && a.target == r.visual_target) r.last_response_t = s.now;
		return;
	}
	if (e == BodyEvent::DOOR_BLOCKED) {
		u.invalidate(r, 3);
		return;
	}
	if (a.status != ActStatus::RUNNING) return;
	// Reports must answer a command of the current action: anything older is stale. Movement
	// reports must answer the latest MOVE, since an action may re-route several times.
	if (seq != 0 && a.first_seq != 0 && seq < a.first_seq) return;
	bool movement = e == BodyEvent::ARRIVED || e == BodyEvent::PATH_FAILED || e == BodyEvent::STUCK;
	if (movement && seq != 0 && seq != a.move_seq) return;
	switch (e) {
		case BodyEvent::ARRIVED:
			switch (a.id) {
				case A_PATROL:
					a.counter++;
					r.patrol_i++;
					if (a.counter >= 3) {
						finish(s, r, ActStatus::SUCCESS, u);
					} else {
						phase(s, r, 1);
						s.command(r, Cmd::LOOK_AROUND).f[0] = 2.0f;
					}
					break;
				case A_TRAVEL:
				case A_SEEK_SHELTER: phase(s, r, 0); break; // update() picks the next waypoint
				case A_LOOT_CONTAINER:
				case A_LOOT_BODY:
					if (a.phase == 0) {
						LootTarget *t = s.loot_target(a.key);
						phase(s, r, 1);
						Command &c = s.command(r, Cmd::INTERACT);
						c.key = a.key;
						c.pos = a.goal;
						c.f[0] = (2.5f + (t ? t->items : 3) * 0.35f) * (1.3f - 0.5f * r.pers.n(RESOURCEFULNESS));
					}
					break;
				case A_INVESTIGATE:
					if (a.phase == 0) {
						phase(s, r, 1);
						a.dur = 3.0f + 2.0f * r.pers.n(CURIOSITY);
						s.command(r, Cmd::LOOK_AROUND).f[0] = a.dur;
					}
					break;
				case A_SEARCH:
					if (a.phase == 0) {
						phase(s, r, 1);
						s.command(r, Cmd::LOOK_AROUND).f[0] = 2.5f;
					}
					break;
				case A_REGROUP: finish(s, r, ActStatus::SUCCESS, u); break;
				case A_ASSIST_ALLY: {
					ScavRecord *ally = s.rec(a.target);
					if (a.phase == 0 && ally && ally->alive && ally->inj.bleed > 0.05f && r.sup.bandages + r.sup.meds > 0) {
						phase(s, r, 1);
						Command &c = s.command(r, Cmd::USE_ITEM);
						c.i0 = r.sup.bandages > 0 ? 1 : 0;
						c.key = ally->id;
						c.f[0] = 4.0f * (1.3f - 0.5f * r.pers.n(MEDICAL_PROFICIENCY));
						s.command(r, Cmd::STANCE).i0 = (int)Stance::CROUCH;
					} else if (a.phase == 0) {
						phase(s, r, 2);
						a.dur = 5.0f;
						s.command(r, Cmd::LOOK_AROUND).f[0] = a.dur;
					}
					break;
				}
				case A_TAKE_COVER:
				case A_HIDE:
					if (a.phase == 1) {
						phase(s, r, 2);
						Command &c = s.command(r, Cmd::HOLD_COVER);
						c.pos = a.goal;
						c.aux = a.aux;
						c.i0 = a.kind == 1 ? 2 : a.counter; // 0 low, 1 tall, 2 hide
						a.target = a.id == A_TAKE_COVER ? r.visual_target : NONE;
						c.target = a.target;
						fire_params(r, c, 1.0f, false);
						c.f[5] = 1.3f - 0.6f * r.pers.n(AGGRESSION);
						if (a.target == NONE && a.id == A_TAKE_COVER) s.command(r, Cmd::FACE).pos = threat_pos(r);
					}
					break;
				case A_FLANK:
				case A_WITHDRAW: finish(s, r, ActStatus::SUCCESS, u); break;
				case A_PANIC_FLEE: finish(s, r, ActStatus::SUCCESS, u); break;
				default: break;
			}
			break;
		case BodyEvent::PATH_FAILED:
		case BodyEvent::STUCK:
			finish(s, r, ActStatus::FAILURE, u, (uint8_t)Reject::NO_ROUTE);
			break;
		case BodyEvent::COVER_FOUND:
			if ((a.id == A_TAKE_COVER || a.id == A_HIDE) && a.phase == 0) {
				uint32_t k = KEY_COVER | pos_key(pos);
				if (!reserve(s, k, r.id, 30.0f)) {
					finish(s, r, ActStatus::FAILURE, u, (uint8_t)Reject::NO_ROUTE);
					break;
				}
				a.goal = pos;
				a.aux = aux;
				a.counter = i0; // cover kind from the finder
				phase(s, r, 1);
				move(s, r, pos, 1.1f, 0.6f);
				if (a.id == A_TAKE_COVER) s.commands.back().aux = threat_pos(r);
			}
			break;
		case BodyEvent::COVER_NONE:
			if (a.id == A_TAKE_COVER || a.id == A_HIDE) finish(s, r, ActStatus::FAILURE, u, (uint8_t)Reject::NO_ROUTE);
			break;
		case BodyEvent::RELOAD_DONE:
			if (a.id == A_RELOAD || a.id == A_CHECK_GEAR) finish(s, r, ActStatus::SUCCESS, u);
			break;
		case BodyEvent::RELOAD_INTERRUPTED:
			if (a.id == A_RELOAD) finish(s, r, ActStatus::FAILURE, u, (uint8_t)Reject::NO_RESERVE);
			break;
		case BodyEvent::WEAPON_SWITCHED:
			if (a.id == A_SWITCH_WEAPON || a.id == A_CHECK_GEAR) finish(s, r, ActStatus::SUCCESS, u);
			break;
		case BodyEvent::ITEM_USED:
			if (a.id == A_EAT_DRINK || a.id == A_TREAT_INJURY || a.id == A_ASSIST_ALLY) finish(s, r, ActStatus::SUCCESS, u);
			break;
		case BodyEvent::ITEM_FAILED:
			if (a.id == A_EAT_DRINK || a.id == A_TREAT_INJURY || a.id == A_ASSIST_ALLY) finish(s, r, ActStatus::FAILURE, u, (uint8_t)(a.id == A_EAT_DRINK ? Reject::NO_FOOD : Reject::NO_MEDS));
			break;
		case BodyEvent::INTERACT_DONE:
			if ((a.id == A_LOOT_CONTAINER || a.id == A_LOOT_BODY) && a.phase == 1) {
				Request &q = s.request(Req::LOOT_TRANSFER, r.id);
				q.key = a.key;
				q.i0 = 3 + (int)(5.0f * r.pers.n(RESOURCEFULNESS) + 2.0f * r.pers.n(GREED));
				phase(s, r, 2);
			}
			break;
		case BodyEvent::INTERACT_FAILED:
			if (a.id == A_LOOT_CONTAINER || a.id == A_LOOT_BODY) finish(s, r, ActStatus::FAILURE, u, (uint8_t)(a.id == A_LOOT_BODY ? Reject::NO_BODY : Reject::NO_CONTAINER));
			break;
		default: break;
	}
	(void)f0;
}

} // namespace scav
