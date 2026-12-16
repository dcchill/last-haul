// Sim::decide: one decision step for one scav, the same for every representation.
//   1. elapsed time: psychology, memory decay, body needs (all from the record)
//   2. alert state from the threat memory
//   3. context snapshot, progress of the running action, utility selection, start or keep
#include "sim.h"

#include <algorithm>
#include <chrono>
#include <cmath>

namespace scav {

namespace {

void update_alert(SimState &s, ScavRecord &r) {
	Alert was = r.alert;
	Alert next = was;
	bool identified = false, lost = false, evidence = false;
	for (int i = 0; i < r.mem.count; i++) {
		const ThreatRecord &t = r.mem.r[i];
		if (t.identified() && t.confidence > 0.3f) {
			if (s.now - t.last_visual <= s.cfg.perception.contact_s) identified = true;
			else lost = true;
		} else if (t.confidence > 0.25f) {
			evidence = true;
		}
	}
	bool fighting = cfg_family(s, r.action.id) == Family::COMBAT && r.action.status == ActStatus::RUNNING;
	if (r.visual_target != NONE) next = fighting ? Alert::ENGAGED : Alert::DETECTED;
	else if (identified) next = fighting ? Alert::ENGAGED : Alert::DETECTED;
	else if (lost) next = Alert::CONTACT_LOST;
	else if (evidence) next = (r.action.id == A_INVESTIGATE || r.action.id == A_SEARCH) ? Alert::INVESTIGATING : Alert::SUSPICIOUS;
	else if (was == Alert::UNAWARE) next = Alert::UNAWARE;
	else if (was == Alert::DISENGAGED) next = s.now - r.alert_since > 20.0 ? Alert::UNAWARE : Alert::DISENGAGED;
	else next = Alert::DISENGAGED;
	if (next != was) {
		r.alert = next;
		r.alert_since = s.now;
		if (next == Alert::DETECTED || next == Alert::ENGAGED) r.spotted_t = s.now;
	}
}

PsychContext psych_context(const SimState &s, const ScavRecord &r) {
	PsychContext c;
	c.exertion = r.exertion;
	c.resting = r.action.id == A_REST && r.action.status == ActStatus::RUNNING;
	c.threat = r.alert == Alert::DETECTED || r.alert == Alert::ENGAGED || r.alert == Alert::CONTACT_LOST;
	c.alone = r.inputs[IN_G_ALONE] > 0.5f;
	float ammo = r.sup.mag_cap > 0 ? 1.0f - clamp01((float)(r.sup.mag + r.sup.reserve) / (2.0f * r.sup.mag_cap)) : (r.sup.has_weapon ? 0.0f : 1.0f);
	c.scarcity = std::max(ammo, 0.6f * std::max(r.hunger, r.thirst));
	if (r.sup.meds == 0 && r.hp < r.max_hp * 0.6f) c.scarcity = std::max(c.scarcity, 0.6f);
	c.cold = r.cold;
	c.health = r.hp / std::max(r.max_hp, 1.0f);
	(void)s;
	return c;
}

} // namespace

void Sim::decide(ScavRecord &r) {
	if (!r.alive) return;
	float dt = (float)std::max(0.0, st.now - r.last_psych);
	r.last_psych = st.now;
	if (dt > 0.0f) {
		psych_update(r.psych, r.pers, dt, psych_context(st, r), st.cfg.psych, st.now);
		r.mem.decay(dt, r.pers.n(MEMORY), st.cfg.perception, st.now);
		world.body_needs(st, r, dt);
	}
	if (r.hp <= 0.0f) {
		// Bled out, starved or froze. A physical body was told through APPLY_HEALTH.
		registry.kill(st, r, NONE, r.rep != Rep::PHYSICAL);
		if (r.rep != Rep::PHYSICAL) st.metrics.abstract_deaths++;
		if (Group *g = st.group_of(r)) {
			if (g->leader == r.id) groups.elect(st, *g);
		}
		return;
	}
	update_alert(st, r);
	r.pending_event = false;
	if (st.frozen) return;
	// While a body is being created the record waits for it.
	if (r.rep == Rep::ACTIVATING || r.rep == Rep::DEACTIVATING) return;
	// An abstract fight is resolved by the encounter rounds, not by individual actions.
	if (r.rep == Rep::ABSTRACT && r.encounter != NO_INDEX) return;
	utility.build_context(st, r, groups, inventory);
	runner.update(st, r, utility, groups, inventory, graph);
	if (!r.alive) return;
	// The hesitation window passes.
	if (r.hesitate_until > 0.0 && st.now > r.hesitate_until) r.hesitate_until = 0.0;
	int pick = utility.select(st, r);
	if (r.action.status != ActStatus::RUNNING || pick != r.action.id) runner.start(st, r, pick, utility, groups, inventory, graph);
	// Send the turn after any cancellation of the previous task. Only a rough
	// location is available until personal sight confirms the contact.
	if (r.turn_to_alert && r.visual_target == NONE && r.rep == Rep::PHYSICAL) {
		st.command(r, Cmd::FACE).pos = r.alert_point;
	}
	r.turn_to_alert = false;
	r.decisions++;
	r.last_decide = st.now;
}

} // namespace scav
