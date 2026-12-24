// PerceptionManager: what a scav can actually notice. Hostility is a faction fact; knowing
// where a hostile is takes evidence. Sight is checked against the real geometry with a
// global ray budget; identification builds up over time; sounds and hits only give places.
#include "sim.h"

#include <algorithm>
#include <cmath>

namespace scav {

namespace {

bool recent_attacker(const SimState &s, const ScavRecord &r, Id id) {
	return id == r.seen_attacker && s.now - r.last_hit_t <= s.cfg.perception.contact_s;
}

void orient(ScavRecord &r, const Vec3 &pos) {
	if (r.rep != Rep::PHYSICAL || r.visual_target != NONE) return;
	r.alert_point = pos;
	r.turn_to_alert = true;
	r.urgent = true;
}

float scav_eye(const ScavRecord &r) { return r.stance == Stance::CROUCH ? 1.05f : 1.55f; }

float actor_threat(const Actor &a) {
	switch (a.kind) {
		case ActorKind::PLAYER: return 1.0f;
		case ActorKind::BOSS: return 1.0f;
		case ActorKind::SCAV: return 0.8f;
		case ActorKind::INFECTED: return 0.6f;
		default: return 0.5f;
	}
}

CapabilityInputs cap_inputs(const ScavRecord &r) {
	CapabilityInputs in;
	in.stress = r.psych.v[STRESS] * 0.01f;
	in.fear = r.psych.v[FEAR] * 0.01f;
	in.confidence = r.psych.v[CONFIDENCE] * 0.01f;
	in.fatigue = r.psych.v[FATIGUE] * 0.01f;
	in.head_injury = r.inj.head;
	in.torso_injury = r.inj.torso;
	in.leg_injury = r.inj.legs;
	in.moving = Vec3(r.vel.x, 0, r.vel.z).length() > 0.3f;
	return in;
}

} // namespace

bool PerceptionManager::can_see(SimState &s, ScavRecord &r, Actor &a, float *out_centre, float *out_dist, bool &deferred) {
	if (!s.world) return false;
	Actor *self = s.actor(r.id);
	Vec3 eye = r.pos + Vec3(0, scav_eye(r), 0);
	Vec3 head = a.pos + Vec3(0, a.eye_h, 0);
	Vec3 d = head - eye;
	float dist = d.length();
	if (out_dist) *out_dist = dist;
	Vec3 fwd(-std::sin(r.yaw), 0, -std::cos(r.yaw));
	Vec3 flat = d.flat().normalized();
	float cosang = clampf(fwd.dot(flat), -1.0f, 1.0f);
	float ang = std::acos(cosang) * 57.29578f;
	float fov = s.cfg.perception.fov_half_deg + (r.action.id == A_OBSERVE ? 30.0f : 0.0f);
	// Keep the director's confirmed hit in view until the body has time to turn.
	if (recent_attacker(s, r, a.id)) fov = std::max(fov, 75.0f);
	if (out_centre) *out_centre = clamp01(1.0f - ang / std::max(fov, 1.0f));
	if (dist > s.cfg.perception.peripheral_m && ang > fov) return false;
	uint64_t ex_a = self ? self->body : 0;
	if (s.rays_left <= 0) {
		s.metrics.rays_denied++;
		deferred = true;
		return false;
	}
	s.rays_left--;
	s.metrics.rays++;
	if (s.world->ray_clear(eye, head, ex_a, a.body)) return true;
	// A target ducking behind low cover can still show its chest, and the reverse.
	bool tracked = r.visual_target == a.id || (r.mem.primary() >= 0 && r.mem.r[r.mem.primary()].target == a.id);
	if (tracked && s.rays_left == 0) {
		s.metrics.rays_denied++;
		deferred = true;
		return false;
	}
	if (tracked) {
		s.rays_left--;
		s.metrics.rays++;
		Vec3 chest = a.pos + Vec3(0, a.crouched ? 0.6f : 0.95f, 0);
		return s.world->ray_clear(eye, chest, ex_a, a.body);
	}
	return false;
}

void PerceptionManager::perceive(SimState &s, ScavRecord &r, float dt) {
	if (!r.alive || r.rep != Rep::PHYSICAL) return;
	const PerceptionConfig &pc = s.cfg.perception;
	Capability cap = derive_capability(r.pers, cap_inputs(r));
	float range = pc.vision_range * cap.vision_mult * (s.dark ? pc.dark_mult : 1.0f) * (s.fog ? pc.fog_mult : 1.0f);
	if (r.action.id == A_OBSERVE) range *= 1.15f;
	Id previous_visual = r.visual_target;
	r.sight_deferred = false;
	bool previous_deferred = false;
	// Candidates: hostile actors in range, nearest first, the tracked one always included.
	struct Cand {
		Actor *a;
		float d;
		int priority;
	};
	auto preferred = [](const Cand &x, const Cand &y) {
		if (x.priority != y.priority) return x.priority > y.priority;
		return x.d == y.d ? x.a->id < y.a->id : x.d < y.d;
	};
	Cand cands[16];
	int n = 0;
	int prim = r.mem.primary();
	Id tracked_id = prim >= 0 ? r.mem.r[prim].target : NONE;
	for (auto &kv : s.actors) {
		Actor &a = kv.second;
		if (!a.present || !s.hostile(r, a)) continue;
		float d = a.pos.dist(r.pos);
		// A conspicuous target (flashlight, sprinting) is visible further; a hidden one less.
		float reach = range * clampf(0.6f + 0.4f * a.visibility, 0.5f, 1.6f);
		bool attacker = recent_attacker(s, r, a.id);
		if (d > (attacker ? std::max(reach, 120.0f) : reach)) continue;
		Cand candidate{&a, d, attacker ? 2 : int(a.id == previous_visual || a.id == tracked_id)};
		if (n < 16) {
			cands[n++] = candidate;
		} else {
			Cand &worst = *std::max_element(cands, cands + n, preferred);
			if (preferred(candidate, worst)) worst = candidate;
		}
	}
	std::sort(cands, cands + n, preferred);
	if (n > pc.max_candidates) n = pc.max_candidates;
	Id best = NONE;
	float best_score = -1.0f;
	for (int i = 0; i < n; i++) {
		Actor &a = *cands[i].a;
		float centre = 0.0f, dist = 0.0f;
		bool deferred = false;
		if (!can_see(s, r, a, &centre, &dist, deferred)) {
			if (deferred) {
				// Don't let a crowd of secondary candidates monopolize every frame.
				if (i == 0 || a.id == previous_visual) r.sight_deferred = true;
				if (a.id == previous_visual) previous_deferred = true;
			}
			continue;
		}
		int m = r.mem.match(a.id, a.pos, 2.0f);
		ThreatRecord *t = r.mem.get(m);
		bool known = t && t->target == a.id && t->identified() && t->confidence > 0.3f;
		if (known) {
			// Once identified and still remembered, a re-sighting is immediate.
			r.mem.seen(a.id, a.pos, actor_threat(a), s.now);
		} else {
			float rate = pc.visual_rate * (12.0f / std::max(dist, 1.5f)) * lerpf(0.5f, 1.0f, centre) * a.visibility * cap.vision_mult;
			if (s.dark) rate *= 0.7f;
			if (r.action.id == A_OBSERVE) rate *= 1.3f;
			if (s.now - r.last_fire_t < 4.0) rate *= 1.5f;
			// Busy minds notice less: stress narrows attention, suspicion sharpens it.
			rate *= 1.0f - 0.3f * r.psych.v[STRESS] * 0.01f + 0.3f * r.psych.v[SUSPICION] * 0.01f;
			float ident = (t ? t->ident : 0.0f) + rate * dt;
			if (ident >= 1.0f) {
				r.mem.seen(a.id, a.pos, actor_threat(a), s.now);
				r.spotted_t = s.now;
				psych_event(r.psych, r.pers, PsyEvent::ENEMY_SPOTTED, 1.0f, s.cfg.psych);
				r.urgent = true;
				if (Group *g = s.group_of(r)) (void)g;
			} else if (ident >= pc.glimpse) {
				r.mem.glimpse(a.id, a.pos, ident, s.now);
				psych_event(r.psych, r.pers, PsyEvent::DISTURBANCE, 0.3f * dt / 0.2f, s.cfg.psych);
			} else {
				// Too little to act on, but it accumulates on this same actor.
				int k = r.mem.glimpse(a.id, a.pos, ident, s.now);
				if (ThreatRecord *g = r.mem.get(k)) g->confidence = std::min(g->confidence, 0.2f);
			}
		}
		int k = r.mem.match(a.id, a.pos, 2.0f);
		ThreatRecord *now_t = r.mem.get(k);
		if (now_t && now_t->target == a.id && now_t->identified()) {
			float score = centre * 0.3f + (1.0f - dist / std::max(range, 1.0f)) * 0.7f + (a.id == previous_visual ? 0.2f : 0.0f);
			if (recent_attacker(s, r, a.id)) score = 2.0f;
			if (score > best_score) {
				best_score = score;
				best = a.id;
				r.visual_centre = centre;
			}
		}
	}
	// Partial identification of what is no longer seen fades.
	for (int i = 0; i < r.mem.count; i++) {
		ThreatRecord &t = r.mem.r[i];
		if (!t.identified() && s.now - t.time > 0.5) t.ident = std::max(0.0f, t.ident - 0.5f * dt);
	}
	// A missed budget slot is not fresh sight. Never refresh memory or radio
	// evidence here. The body independently checks LOS before firing.
	if (best == NONE && previous_deferred && s.now - r.last_visual_t < pc.contact_s) return;
	r.visual_target = best;
	if (best != NONE) {
		r.last_visual_t = s.now;
		// Tell the group what was seen (attributed; read after a short radio delay).
		int k = r.mem.match(best, s.actor(best)->pos, 1.0f);
		if (k >= 0) {
			if (Group *g = s.group_of(r)) {
				ThreatRecord copy = r.mem.r[k];
				copy.source = Source::ALLY;
				copy.informant = r.id;
				g->report(copy);
			}
		}
	} else if (previous_visual != NONE) {
		r.urgent = true; // contact just broke
	}
}

void PerceptionManager::hear(SimState &s, const Vec3 &pos, float radius, int kind, Id source, bool hostile_act) {
	const bool gunshot = kind == 0;
	Actor *src = s.actor(source);
	for (ScavRecord &r : s.records) {
		if (!r.alive || r.id == source || r.rep == Rep::DORMANT) continue;
		float hear_mult = lerpf(0.75f, 1.3f, r.pers.n(HEARING)) * (1.0f - 0.3f * r.inj.head);
		float reach = radius * s.cfg.perception.hearing_scale * hear_mult;
		float d = r.pos.dist(pos);
		if (d > reach) continue;
		float intensity = 1.0f - d / std::max(reach, 0.01f);
		if (r.rep == Rep::PHYSICAL && intensity < 0.6f) {
			// Walls muffle: an occluded sound carries about half as far.
			bool clear = false;
			if (s.world && s.rays_left > 0) {
				s.rays_left--;
				s.metrics.rays++;
				Actor *self = s.actor(r.id);
				clear = s.world->ray_clear(r.pos + Vec3(0, 1.55f, 0), pos + Vec3(0, 0.5f, 0), self ? self->body : 0, src ? src->body : 0);
			}
			if (!clear) intensity -= 0.5f;
		} else if (r.rep != Rep::PHYSICAL && r.indoor) {
			intensity -= 0.25f;
		}
		if (intensity <= 0.0f) continue;
		bool from_hostile = src ? s.hostile(r, *src) : hostile_act;
		bool from_friend = src && !from_hostile && s.relation(r.faction, src->faction) > 0;
		Rng rng(hash_combine(r.seed, (uint64_t)(s.now * 1000.0)), 31);
		if (from_hostile) {
			int heard = r.mem.heard(pos, d, r.pers.n(HEARING), gunshot, gunshot ? source : NONE, rng, s.now);
			psych_event(r.psych, r.pers, PsyEvent::DISTURBANCE, intensity, s.cfg.psych);
			if (gunshot) {
				// Fire close by is fire at you, near enough.
				if (d < 35.0f) {
					if (s.now - r.last_hit_t > 1.0) orient(r, r.mem.r[heard].pos);
					psych_event(r.psych, r.pers, PsyEvent::UNDER_FIRE, intensity, s.cfg.psych);
					r.last_fire_t = s.now;
				}
				r.urgent = r.urgent || intensity > 0.25f;
			}
			r.pending_event = true;
		} else if (gunshot && from_friend) {
			// A friend shooting means a fight nearby: a place worth checking, not a target.
			int k = r.mem.heard(pos, d, r.pers.n(HEARING), false, NONE, rng, s.now);
			if (ThreatRecord *t = r.mem.get(k)) {
				t->threat = std::max(t->threat, 0.5f);
				t->confidence = std::min(t->confidence, 0.45f);
			}
			psych_event(r.psych, r.pers, PsyEvent::DISTURBANCE, intensity * 0.6f, s.cfg.psych);
			r.pending_event = true;
		} else if (!src && kind != 1) {
			// An unexplained sound (a door, an impact) with no known maker.
			psych_event(r.psych, r.pers, PsyEvent::DISTURBANCE, intensity * 0.5f, s.cfg.psych);
			if (intensity > 0.4f) {
				int k = r.mem.heard(pos, d, r.pers.n(HEARING), false, NONE, rng, s.now);
				if (ThreatRecord *t = r.mem.get(k)) t->confidence = std::min(t->confidence, 0.3f);
			}
		}
	}
}

void PerceptionManager::damaged(SimState &s, ScavRecord &r, float amount, int zone, Id attacker, const Vec3 &dir, bool attacker_seen) {
	if (!r.alive) return;
	float share = amount / std::max(r.max_hp, 1.0f);
	r.hp = std::max(0.0f, r.hp - amount);
	r.hp_pushed = r.hp; // the body applied this damage itself
	// Zones: 0 torso, 1 head, 2 legs. Injuries are capability penalties, not a second health pool.
	switch (zone) {
		case 1:
			r.inj.head = clamp01(r.inj.head + share * 1.6f);
			r.inj.bleed = clamp01(r.inj.bleed + share * 0.5f);
			break;
		case 2:
			r.inj.legs = clamp01(r.inj.legs + share * 1.4f);
			r.inj.bleed = clamp01(r.inj.bleed + share * 0.6f);
			break;
		default:
			r.inj.torso = clamp01(r.inj.torso + share * 1.1f);
			r.inj.bleed = clamp01(r.inj.bleed + share * 0.8f);
			break;
	}
	r.last_hit_t = s.now;
	r.last_fire_t = s.now;
	r.urgent = true;
	psych_event(r.psych, r.pers, PsyEvent::INJURED, share, s.cfg.psych);
	Actor *att = s.actor(attacker);
	r.seen_attacker = NONE;
	int lead;
	if (att && attacker_seen && s.hostile(r, *att) && (att->present || r.rep != Rep::PHYSICAL)) {
		lead = r.mem.seen(attacker, att->pos, 1.0f, s.now);
		if (r.rep == Rep::PHYSICAL) {
			r.seen_attacker = r.visual_target = attacker;
			r.last_visual_t = s.now;
		}
	} else {
		Rng rng(hash_combine(r.seed, (uint64_t)(s.now * 1000.0)), 47);
		lead = r.mem.shot_at(r.pos, dir * -1.0f, rng, s.now);
		if (dir.flat().length_sq() > 0.0001f) orient(r, r.mem.r[lead].pos);
	}
	if (Group *g = s.group_of(r)) {
		const ThreatRecord &report = r.mem.r[lead];
		for (Id m : g->members) {
			ScavRecord *o = s.rec(m);
			if (!o || !o->alive || o->left_group || o->id == r.id || o->pos.dist(r.pos) >= 40.0f) continue;
			psych_event(o->psych, o->pers, PsyEvent::ALLY_INJURED, 1.0f, s.cfg.psych);
			if (r.rep != Rep::PHYSICAL || o->rep != Rep::PHYSICAL || o->visual_target != NONE) continue;
			if (!att || !s.hostile(r, *att) || !s.hostile(*o, *att)) continue;
			int k = o->mem.communicated(report, r.id, s.now);
			if (o->mem.r[k].source == Source::ALLY && s.now - o->last_hit_t > 1.0) {
				orient(*o, o->mem.r[k].pos);
				o->pending_event = true;
			}
		}
	}
}

} // namespace scav
