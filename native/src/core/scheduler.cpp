// Scheduler: one central, prioritised, budgeted queue for every scav's perception, decisions
// and abstract steps. Priority comes from tier (combat first), urgency (an event happened) and
// how overdue the work is; anything overdue past starve_factor cadences runs regardless of the
// budget, so a starved scav's latency stays bounded. The budget adapts to frame time and to
// how much work had to wait.
#include "sim.h"

#include <algorithm>
#include <chrono>
#include <cmath>

namespace scav {

namespace {

float decide_cadence(const SimState &s, const ScavRecord &r) {
	int t = (int)r.tier;
	float lo = s.cfg.scheduler.decide_min[t], hi = s.cfg.scheduler.decide_max[t];
	if (hi <= 0.0f) return 0.0f;
	// Stable per decision, so replays draw the same cadence.
	Rng rng(hash_combine(r.seed, r.decisions), 7);
	return rng.range(lo, std::max(lo, hi));
}

float perceive_cadence(const SimState &s, const ScavRecord &r) { return s.cfg.scheduler.perceive[(int)r.tier]; }

} // namespace

void Scheduler::schedule(SimState &s, ScavRecord &r, bool soon) {
	if (soon) {
		r.urgent = true;
		if (r.next_decide > s.now) r.next_decide = s.now;
		if (r.rep == Rep::PHYSICAL && r.next_perceive > s.now) r.next_perceive = s.now;
		return;
	}
	float c = decide_cadence(s, r);
	r.cadence = c;
	r.next_decide = s.now + c;
}

double Scheduler::run(SimState &s, Sim &sim, double budget_ms) {
	typedef std::chrono::steady_clock clock;
	auto t0 = clock::now();
	const SchedulerConfig &cfg = s.cfg.scheduler;
	work_.clear();
	for (const ScavRecord &r : s.records) {
		if (!r.alive || r.rep == Rep::DEAD || r.rep == Rep::DORMANT) continue;
		float tier = (float)(int)r.tier;
		if (r.rep == Rep::PHYSICAL) {
			float pc = perceive_cadence(s, r);
			if (pc > 0.0f && s.now >= r.next_perceive) {
				float late = (float)(s.now - r.next_perceive) / pc;
				if (r.sight_deferred) late += 1.0f;
				work_.push_back({tier * 10.0f - (r.urgent ? 5.0f : 0.0f) - std::min(late, 4.0f) - 0.5f, r.id, 0, r.next_perceive});
			}
		}
		bool due = s.now >= r.next_decide;
		// An event (body report, damage, a heard shot) asks for a decision before the cadence,
		// but no more than 20 times a second.
		bool event = (r.pending_event || r.urgent) && s.now - r.last_decide > 0.05;
		if (due || event) {
			float c = std::max(0.05f, r.cadence);
			double since = due ? r.next_decide : s.now;
			float late = (float)(s.now - since) / c;
			work_.push_back({tier * 10.0f - (r.urgent ? 5.0f : 0.0f) - std::min(late, 4.0f), r.id, 1, since});
		}
	}
	std::sort(work_.begin(), work_.end(), [](const Work &a, const Work &b) { return a.pri < b.pri || (a.pri == b.pri && (a.id < b.id || (a.id == b.id && a.kind < b.kind))); });
	double spent = 0.0, perceive_ms = 0.0, decide_ms = 0.0;
	uint32_t deferred = 0;
	for (const Work &w : work_) {
		ScavRecord *r = s.rec(w.id);
		if (!r || !r->alive) continue;
		TierMetrics &tm = s.metrics.tiers[(int)r->tier];
		float cad = w.kind == 0 ? perceive_cadence(s, *r) : std::max(0.05f, r->cadence);
		double late = s.now - w.due;
		bool starving = late > cfg.starve_factor * cad;
		bool must = starving || (r->urgent && r->tier == Tier::COMBAT);
		if (spent >= budget_ms && !must) {
			deferred++;
			tm.deferred++;
			continue; // still due next frame, with a higher priority for its lateness
		}
		if (starving) tm.starved++;
		auto a = clock::now();
		if (w.kind == 0) {
			float dt = (float)std::min(1.0, std::max(0.0, s.now - r->last_perceive));
			int rays_before = s.rays_left;
			sim.perceive(*r, dt);
			// A fully denied pass stays due and keeps its accumulated sensing time.
			if (!r->sight_deferred || s.rays_left < rays_before) {
				r->last_perceive = s.now;
				r->next_perceive = r->sight_deferred ? s.now : s.now + cad;
			}
			tm.perceptions++;
		} else {
			if (r->rep == Rep::ABSTRACT) {
				float dt = (float)std::min((double)cfg.abstract_catchup_s, std::max(0.0, s.now - r->last_abstract));
				sim.abstract_step(*r, dt);
				r->last_abstract = s.now;
			}
			sim.decide(*r);
			// decide() may have killed the scav; the record stays valid (records never move
			// during a run: spawning happens outside the scheduler).
			if (r->alive) schedule(s, *r, false);
			tm.decisions++;
		}
		double ms = std::chrono::duration<double, std::milli>(clock::now() - a).count();
		if (w.kind == 0) perceive_ms += ms;
		else {
			decide_ms += ms;
			r->decide_us = (float)(ms * 1000.0);
		}
		spent += ms;
		tm.latency_sum += late;
		if (late > tm.latency_max) tm.latency_max = late;
	}
	s.metrics.perceive_ms = perceive_ms;
	s.metrics.decide_ms = decide_ms;
	s.metrics.frame_deferred = deferred;
	s.metrics.frame_items = (uint32_t)work_.size();
	return std::chrono::duration<double, std::milli>(clock::now() - t0).count();
}

void Scheduler::adapt(SimState &s) {
	const SchedulerConfig &cfg = s.cfg.scheduler;
	double &b = s.metrics.budget_ms;
	if (!cfg.adaptive) {
		b = cfg.budget_ms;
		return;
	}
	if (s.frame_ms > 17.5) {
		// The frame is over: give time back.
		b = std::max((double)cfg.budget_floor_ms, b * 0.9);
	} else if (s.metrics.frame_deferred > 0) {
		// Work had to wait and the frame has room: take a little more.
		b = std::min((double)cfg.budget_ceiling_ms, b * 1.08);
	} else {
		b += (cfg.budget_ms - b) * 0.02;
	}
}

} // namespace scav
