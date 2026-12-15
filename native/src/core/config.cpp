#include "config.h"

namespace scav {

int FactionTable::index(const std::string &n) const {
	for (size_t i = 0; i < names.size(); i++) {
		if (names[i] == n) return (int)i;
	}
	return -1;
}

int8_t FactionTable::get(int a, int b) const {
	int n = (int)names.size();
	if (a < 0 || b < 0 || a >= n || b >= n) return -1;
	return rel[(size_t)a * n + b];
}

void FactionTable::set(int a, int b, int8_t v) {
	int n = (int)names.size();
	if (a < 0 || b < 0 || a >= n || b >= n) return;
	rel[(size_t)a * n + b] = v;
	rel[(size_t)b * n + a] = v;
}

int FactionTable::add(const std::string &n) {
	int existing = index(n);
	if (existing >= 0) return existing;
	int old = (int)names.size();
	std::vector<int8_t> grown((size_t)(old + 1) * (old + 1), -1);
	for (int a = 0; a < old; a++) {
		for (int b = 0; b < old; b++) {
			grown[(size_t)a * (old + 1) + b] = rel[(size_t)a * old + b];
		}
	}
	grown[(size_t)old * (old + 1) + old] = 1;
	names.push_back(n);
	rel.swap(grown);
	return old;
}

namespace {

constexpr uint16_t P(Mod m) { return (uint16_t)m; }
constexpr uint16_t S(Psy p) { return (uint16_t)(IN_PSY + p); }

Consideration C(uint16_t in, float w, Curve c = Curve::LINEAR, float a = 0.5f, float b = 0.1f) {
	Consideration k;
	k.input = in;
	k.weight = w;
	k.curve = c;
	k.a = a;
	k.b = b;
	return k;
}

ActionDef D(Family f, float base, std::vector<Consideration> cons, float commit, float max_s, bool abstract_ok = false) {
	ActionDef d;
	d.family = f;
	d.base = base;
	d.cons = std::move(cons);
	d.commit_s = commit;
	d.max_s = max_s;
	d.abstract_ok = abstract_ok;
	return d;
}

} // namespace

void default_actions(ActionDef a[A_COUNT]) {
	using F = Family;
	// ---- routine
	a[A_IDLE] = D(F::ROUTINE, 0.08f, {}, 2.0f, 8.0f, true);
	a[A_PATROL] = D(F::ROUTINE, 0.18f, {C(IN_G_OBJ_PATROL, 0.25f), C(P(DISCIPLINE), 0.08f), C(P(PERSISTENCE), 0.05f), C(S(FATIGUE), -0.15f), C(IN_T_KNOWN, -0.4f), C(IN_T_LEAD, -0.15f)}, 6.0f, 90.0f, true);
	a[A_TRAVEL] = D(F::ROUTINE, 0.12f, {C(IN_G_OBJ_MOVE, 0.45f), C(P(PERSISTENCE), 0.06f), C(S(FATIGUE), -0.15f), C(IN_T_KNOWN, -0.35f), C(IN_INJURED, -0.15f), C(IN_T_LEAD, -0.1f)}, 8.0f, 300.0f, true);
	a[A_REST] = D(F::ROUTINE, 0.0f, {C(S(FATIGUE), 0.55f, Curve::SIGMOID, 0.5f, 8.0f), C(IN_E_INDOOR, 0.08f), C(P(ENDURANCE), 0.08f, Curve::INVERSE), C(IN_T_KNOWN, -0.5f), C(S(SUSPICION), -0.2f), C(IN_G_OBJ_MOVE, -0.15f)}, 10.0f, 40.0f, true);
	a[A_REST].done_cooldown_s = 30.0f;
	a[A_LOOT_CONTAINER] = D(F::ROUTINE, 0.08f, {C(IN_E_LOOT_NEAR, 0.4f), C(P(GREED), 0.22f), C(P(RESOURCEFULNESS), 0.12f), C(IN_G_OBJ_RESUPPLY, 0.2f), C(IN_SPACE, 0.05f, Curve::SQRT), C(IN_T_DANGER, -0.35f), C(IN_T_VISIBLE, -0.25f), C(P(SELF_PRESERVATION), 0.08f, Curve::INVERSE)}, 6.0f, 60.0f, true);
	a[A_LOOT_CONTAINER].fail_cooldown_s = 20.0f;
	a[A_LOOT_BODY] = D(F::ROUTINE, 0.06f, {C(IN_E_BODY_NEAR, 0.45f), C(P(GREED), 0.2f), C(P(CURIOSITY), 0.08f), C(P(RESOURCEFULNESS), 0.1f), C(IN_T_DANGER, -0.4f), C(IN_T_VISIBLE, -0.3f), C(P(SELF_PRESERVATION), 0.06f, Curve::INVERSE)}, 6.0f, 45.0f, true);
	a[A_LOOT_BODY].fail_cooldown_s = 20.0f;
	a[A_CHECK_GEAR] = D(F::ROUTINE, 0.06f, {C(P(DISCIPLINE), 0.1f), C(P(RESOURCEFULNESS), 0.08f), C(IN_BETTER_WEAPON, 0.3f), C(IN_MAG_MISSING, 0.1f), C(IN_T_KNOWN, -0.45f), C(IN_G_OBJ_MOVE, -0.1f)}, 4.0f, 12.0f, true);
	a[A_CHECK_GEAR].done_cooldown_s = 90.0f;
	a[A_EAT_DRINK] = D(F::SURVIVAL, 0.0f, {C(IN_NEEDS, 0.7f, Curve::SIGMOID, 0.55f, 10.0f), C(IN_T_KNOWN, -0.45f), C(IN_T_DANGER, -0.2f)}, 4.0f, 15.0f, true);
	a[A_EAT_DRINK].done_cooldown_s = 20.0f;
	a[A_TREAT_INJURY] = D(F::SURVIVAL, 0.05f, {C(IN_BLEEDING, 0.55f), C(IN_INJURED, 0.35f), C(P(MEDICAL_PROFICIENCY), 0.1f), C(P(SELF_PRESERVATION), 0.08f), C(IN_T_VISIBLE, -0.35f), C(IN_T_NEAR, -0.1f), C(IN_T_UNDER_FIRE, -0.2f)}, 3.0f, 20.0f, true);
	a[A_TREAT_INJURY].emergency = true;
	a[A_TREAT_INJURY].done_cooldown_s = 4.0f;
	a[A_SEEK_SHELTER] = D(F::SURVIVAL, 0.0f, {C(IN_E_EXPOSED, 0.6f), C(IN_G_OBJ_SHELTER, 0.25f), C(S(FATIGUE), 0.05f), C(P(CAUTION), 0.05f), C(IN_E_DARK, 0.08f), C(IN_T_KNOWN, -0.35f)}, 10.0f, 180.0f, true);
	a[A_SEEK_SHELTER].fail_cooldown_s = 30.0f;
	a[A_OBSERVE] = D(F::ROUTINE, 0.05f, {C(S(SUSPICION), 0.35f), C(P(CAUTION), 0.12f), C(P(VISUAL_AWARENESS), 0.08f), C(IN_T_LEAD, 0.15f), C(IN_T_VISIBLE, -0.3f), C(IN_G_OBJ_MOVE, -0.08f)}, 3.0f, 8.0f);
	a[A_OBSERVE].done_cooldown_s = 12.0f;
	// ---- alert
	a[A_INVESTIGATE] = D(F::ALERT, 0.08f, {C(IN_T_LEAD, 0.42f), C(P(CURIOSITY), 0.22f), C(S(SUSPICION), 0.12f), C(P(AGGRESSION), 0.06f), C(P(CAUTION), -0.12f), C(S(FEAR), -0.25f), C(IN_G_OBJ_INSPECT, 0.15f), C(IN_T_VISIBLE, -0.4f)}, 5.0f, 60.0f, true);
	a[A_INVESTIGATE].fail_cooldown_s = 15.0f;
	a[A_SEARCH] = D(F::ALERT, 0.12f, {C(IN_T_CONTACT_LOST, 0.35f), C(P(PERSISTENCE), 0.15f), C(P(AGGRESSION), 0.1f), C(IN_T_CONFIDENCE, 0.1f), C(S(FEAR), -0.25f), C(P(CAUTION), -0.1f), C(IN_INJURED, -0.15f), C(IN_G_OBJ_RESPOND, 0.1f)}, 6.0f, 45.0f);
	a[A_SEARCH].fail_cooldown_s = 20.0f;
	a[A_REGROUP] = D(F::ALERT, 0.0f, {C(IN_G_SEPARATION, 0.45f, Curve::SIGMOID, 0.5f, 8.0f), C(P(LOYALTY), 0.2f), C(P(INDEPENDENCE), -0.2f), C(S(FEAR), 0.15f), C(IN_T_KNOWN, 0.08f)}, 6.0f, 120.0f, true);
	a[A_REGROUP].fail_cooldown_s = 25.0f;
	a[A_ASSIST_ALLY] = D(F::ALERT, 0.05f, {C(IN_G_ALLY_DOWN, 0.5f), C(P(LOYALTY), 0.25f), C(P(BRAVERY), 0.08f), C(P(MEDICAL_PROFICIENCY), 0.08f), C(S(FEAR), -0.22f), C(P(SELF_PRESERVATION), -0.15f), C(IN_T_VISIBLE, -0.08f)}, 6.0f, 40.0f);
	a[A_ASSIST_ALLY].fail_cooldown_s = 20.0f;
	// ---- combat
	a[A_ENGAGE] = D(F::COMBAT, 0.30f, {C(P(AGGRESSION), 0.22f), C(S(CONFIDENCE), 0.12f), C(IN_T_NEAR, 0.15f), C(IN_T_UNDER_FIRE, 0.12f), C(P(BRAVERY), 0.08f), C(IN_T_BUSY, 0.1f), C(IN_G_ALLIES_ENGAGING, 0.05f), C(S(FEAR), -0.32f), C(IN_INJURED, -0.12f), C(P(CAUTION), -0.06f)}, 1.2f, 30.0f);
	a[A_SUPPRESS] = D(F::COMBAT, 0.08f, {C(P(COMBAT_JUDGMENT), 0.15f), C(IN_T_UNDER_FIRE, 0.12f), C(IN_G_ALLIES_ENGAGING, 0.12f), C(P(AGGRESSION), 0.06f), C(P(DISCIPLINE), 0.05f), C(IN_T_CONFIDENCE, 0.1f), C(S(FEAR), -0.15f)}, 2.0f, 6.0f);
	a[A_SUPPRESS].done_cooldown_s = 4.0f;
	a[A_TAKE_COVER] = D(F::COMBAT, 0.16f, {C(P(CAUTION), 0.2f), C(IN_T_UNDER_FIRE, 0.2f), C(IN_INJURED, 0.15f), C(P(COMBAT_JUDGMENT), 0.1f), C(P(SELF_PRESERVATION), 0.1f), C(S(FEAR), 0.12f), C(IN_T_VISIBLE, 0.06f), C(P(AGGRESSION), -0.12f), C(IN_MAG_EMPTY, 0.1f)}, 4.0f, 30.0f);
	a[A_TAKE_COVER].fail_cooldown_s = 6.0f;
	a[A_FLANK] = D(F::COMBAT, 0.0f, {C(P(AGGRESSION), 0.18f), C(P(COMBAT_JUDGMENT), 0.2f), C(IN_G_ALLIES_ENGAGING, 0.2f), C(P(INDEPENDENCE), 0.06f), C(IN_T_CONFIDENCE, 0.06f), C(S(FEAR), -0.25f), C(IN_INJURED, -0.2f), C(P(CAUTION), -0.12f), C(IN_T_NEAR, -0.1f)}, 6.0f, 25.0f);
	a[A_FLANK].fail_cooldown_s = 15.0f;
	a[A_RELOAD] = D(F::COMBAT, 0.0f, {C(IN_MAG_MISSING, 0.35f, Curve::SQUARE), C(IN_MAG_EMPTY, 0.55f), C(P(DISCIPLINE), 0.06f), C(IN_T_VISIBLE, -0.12f)}, 0.5f, 8.0f, true);
	a[A_RELOAD].emergency = true;
	a[A_RELOAD].fail_cooldown_s = 3.0f;
	a[A_SWITCH_WEAPON] = D(F::COMBAT, 0.05f, {C(IN_DRY, 0.6f), C(IN_BETTER_WEAPON, 0.3f), C(IN_T_VISIBLE, -0.1f)}, 1.0f, 4.0f, true);
	a[A_SWITCH_WEAPON].done_cooldown_s = 10.0f;
	a[A_WITHDRAW] = D(F::SURVIVAL, 0.0f, {C(S(FEAR), 0.38f), C(IN_INJURED, 0.25f), C(P(SELF_PRESERVATION), 0.18f), C(IN_DRY, 0.3f), C(IN_G_ALLY_DIED, 0.1f), C(P(BRAVERY), -0.18f), C(P(AGGRESSION), -0.1f), C(IN_G_ALLIES_ENGAGING, -0.08f), C(IN_T_DANGER, 0.06f)}, 5.0f, 30.0f, true);
	a[A_WITHDRAW].fail_cooldown_s = 10.0f;
	a[A_HIDE] = D(F::SURVIVAL, 0.0f, {C(P(CAUTION), 0.22f), C(S(FEAR), 0.2f), C(P(SELF_PRESERVATION), 0.15f), C(IN_INJURED, 0.12f), C(IN_DRY, 0.08f), C(P(AGGRESSION), -0.2f), C(IN_T_VISIBLE, -0.1f), C(IN_T_CONTACT_LOST, 0.08f)}, 6.0f, 40.0f);
	a[A_HIDE].fail_cooldown_s = 10.0f;
	// ---- panic: only candidates at the panic threshold
	a[A_PANIC_FREEZE] = D(F::PANIC, 0.28f, {C(IN_PANIC, 0.3f), C(P(BRAVERY), 0.18f, Curve::INVERSE), C(P(DISCIPLINE), 0.08f, Curve::INVERSE), C(P(SELF_PRESERVATION), -0.1f), C(P(AGGRESSION), -0.08f)}, 1.5f, 5.0f);
	a[A_PANIC_FREEZE].emergency = true;
	a[A_PANIC_FREEZE].done_cooldown_s = 6.0f;
	a[A_PANIC_FLEE] = D(F::PANIC, 0.28f, {C(IN_PANIC, 0.3f), C(P(SELF_PRESERVATION), 0.2f), C(S(FEAR), 0.1f), C(P(LOYALTY), -0.06f), C(P(AGGRESSION), -0.06f)}, 3.0f, 12.0f, true);
	a[A_PANIC_FLEE].emergency = true;
	a[A_PANIC_FLEE].done_cooldown_s = 4.0f;
	a[A_PANIC_RECKLESS] = D(F::PANIC, 0.22f, {C(IN_PANIC, 0.3f), C(P(AGGRESSION), 0.22f), C(P(CAUTION), 0.12f, Curve::INVERSE), C(P(SELF_PRESERVATION), 0.1f, Curve::INVERSE), C(S(FEAR), -0.1f)}, 2.5f, 8.0f);
	a[A_PANIC_RECKLESS].emergency = true;
	a[A_PANIC_RECKLESS].done_cooldown_s = 8.0f;
	a[A_HESITATE] = D(F::PANIC, 0.05f, {C(S(CONFIDENCE), 0.3f, Curve::INVERSE), C(P(DISCIPLINE), 0.12f, Curve::INVERSE), C(S(STRESS), 0.15f), C(P(CAUTION), 0.05f), C(P(AGGRESSION), -0.08f)}, 0.8f, 2.0f);
	a[A_HESITATE].done_cooldown_s = 6.0f;
}

SimConfig default_config() {
	SimConfig c;
	default_actions(c.actions);
	return c;
}

} // namespace scav
