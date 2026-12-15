// Name tables: used by data resources, the inspector and traces.
#include "types.h"
#include "utility.h"

#include <cstring>

namespace scav {

const char *const MOD_NAMES[MOD_COUNT] = {
		"bravery",
		"aggression",
		"caution",
		"discipline",
		"curiosity",
		"greed",
		"persistence",
		"loyalty",
		"independence",
		"self_preservation",
		"accuracy",
		"reaction_speed",
		"weapon_proficiency",
		"combat_judgment",
		"visual_awareness",
		"hearing",
		"memory",
		"resourcefulness",
		"medical_proficiency",
		"endurance",
};

const char *const PSY_NAMES[PSY_COUNT] = {"fear", "stress", "confidence", "morale", "suspicion", "desperation", "fatigue"};
const char *const PSYEVENT_NAMES[(int)PsyEvent::COUNT] = {"injured", "ally_died", "ally_injured", "under_fire", "enemy_spotted", "enemy_downed", "objective_done", "loot_found", "leader_lost", "env_danger", "near_miss", "disturbance"};
const char *const BAND_NAMES[BAND_COUNT] = {"composed", "uneasy", "stressed", "panicked", "breaking"};
const char *const EVIDENCE_NAMES[(int)Evidence::COUNT] = {"none", "glimpse", "seen", "heard", "gunshot", "shot_at", "communicated", "body"};
const char *const ALERT_NAMES[(int)Alert::COUNT] = {"unaware", "suspicious", "investigating", "detected", "engaged", "contact_lost", "disengaged"};
const char *const REP_NAMES[(int)Rep::COUNT] = {"dormant", "abstract", "activating", "physical", "deactivating", "dead"};
const char *const TIER_NAMES[(int)Tier::COUNT] = {"combat", "near", "far_physical", "abstract", "dormant"};
const char *const CURVE_NAMES[(int)Curve::COUNT] = {"linear", "inverse", "square", "sqrt", "step", "bell", "sigmoid"};
const char *const FAMILY_NAMES[(int)Family::COUNT] = {"routine", "alert", "combat", "survival", "panic"};

const char *const ACTION_NAMES[A_COUNT] = {
		"idle",
		"patrol",
		"travel",
		"rest",
		"loot_container",
		"loot_body",
		"check_gear",
		"eat_drink",
		"treat_injury",
		"seek_shelter",
		"observe",
		"investigate",
		"search",
		"regroup",
		"assist_ally",
		"engage",
		"suppress",
		"take_cover",
		"flank",
		"reload",
		"switch_weapon",
		"withdraw",
		"hide",
		"panic_freeze",
		"panic_flee",
		"panic_reckless",
		"hesitate",
};

const char *const REJECT_NAMES[(int)Reject::COUNT] = {
		"",
		"no weapon",
		"no ammunition",
		"magazine full",
		"no compatible reserve",
		"no target in sight",
		"no recent contact",
		"no known threat",
		"nothing to investigate",
		"no medical supplies",
		"not injured",
		"no food or water",
		"not hungry or thirsty",
		"no reachable container",
		"no inventory space",
		"no body nearby",
		"not in a group",
		"not separated",
		"no injured ally nearby",
		"no shelter known",
		"already sheltered",
		"not panicked",
		"not stressed",
		"no destination",
		"no route",
		"not tired",
		"no usable alternative weapon",
		"threat present",
		"physical only",
		"cooling down",
};

static const char *const INPUT_NAMES_TAIL[] = {
		"s.panic",
		"n.health",
		"n.injured",
		"n.bleeding",
		"n.legs",
		"n.hunger",
		"n.thirst",
		"n.needs",
		"n.cold",
		"n.mag",
		"n.mag_missing",
		"n.mag_empty",
		"n.reserve",
		"n.dry",
		"n.meds",
		"n.food",
		"n.space",
		"n.weapon_cond",
		"n.better_weapon",
		"t.known",
		"t.confidence",
		"t.visible",
		"t.near",
		"t.danger",
		"t.under_fire",
		"t.hit_recent",
		"t.contact_lost",
		"t.lead",
		"t.busy",
		"g.in_group",
		"g.leader",
		"g.allies_near",
		"g.allies_engaging",
		"g.ally_down",
		"g.separation",
		"g.ally_died",
		"g.morale",
		"g.obj_move",
		"g.obj_resupply",
		"g.obj_shelter",
		"g.obj_patrol",
		"g.obj_protect",
		"g.obj_inspect",
		"g.obj_respond",
		"g.alone",
		"e.dark",
		"e.fog",
		"e.indoor",
		"e.exposed",
		"e.shelter_near",
		"e.loot_near",
		"e.body_near",
		"e.danger",
		"a.current",
		"a.time",
		"one",
};
static_assert(sizeof(INPUT_NAMES_TAIL) / sizeof(INPUT_NAMES_TAIL[0]) == IN_COUNT - IN_PANIC, "input name table out of step with Input");

const char *input_name(int i) {
	static std::string buf[IN_COUNT];
	if (i < 0 || i >= IN_COUNT) return "?";
	if (buf[i].empty()) {
		if (i < MOD_COUNT) {
			buf[i] = std::string("p.") + MOD_NAMES[i];
		} else if (i < IN_PANIC) {
			buf[i] = std::string("s.") + PSY_NAMES[i - IN_PSY];
		} else {
			buf[i] = INPUT_NAMES_TAIL[i - IN_PANIC];
		}
	}
	return buf[i].c_str();
}

int input_from_name(const std::string &name) {
	for (int i = 0; i < IN_COUNT; i++) {
		if (name == input_name(i)) return i;
	}
	return -1;
}

int action_from_name(const std::string &name) {
	for (int i = 0; i < A_COUNT; i++) {
		if (name == ACTION_NAMES[i]) return i;
	}
	return -1;
}

} // namespace scav
