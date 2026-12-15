#pragma once
// Weighted additive utility scoring with feasibility gates, bounded seeded variation,
// commitment and failure memory. The scoring is data (ActionDef); which actions are possible
// at all is code (feasibility), because it depends on facts, not taste.
#include "types.h"

#include <string>
#include <vector>

namespace scav {

// Every value an action may score on, normalised 0..1. Built once per evaluation from what
// the scav is allowed to know (its own state, its memory, its group's attributed knowledge).
enum Input : uint16_t {
	// 0..19: the personality modifiers, in Mod order.
	IN_PSY = MOD_COUNT, // FEAR..FATIGUE follow in Psy order
	IN_PANIC = IN_PSY + PSY_COUNT, // 0 below the panic threshold, rising to 1 at breaking point
	IN_HEALTH,
	IN_INJURED, // 1 - health
	IN_BLEEDING,
	IN_LEGS, // leg injury severity
	IN_HUNGER,
	IN_THIRST,
	IN_NEEDS, // max(hunger, thirst)
	IN_COLD, // cold stress from the actual temperature
	IN_MAG, // loaded fraction of the current magazine
	IN_MAG_MISSING,
	IN_MAG_EMPTY,
	IN_RESERVE, // compatible reserve rounds, normalised to three magazines
	IN_DRY, // no loaded rounds and no compatible reserve
	IN_MEDS,
	IN_FOOD,
	IN_SPACE, // free inventory space
	IN_WEAPON_COND,
	IN_BETTER_WEAPON, // a better usable weapon is carried
	IN_T_KNOWN, // a hostile is believed present
	IN_T_CONFIDENCE,
	IN_T_VISIBLE, // a hostile is in sight right now
	IN_T_NEAR, // closeness of the believed hostile (1 at contact, 0 at 60 m)
	IN_T_DANGER, // perceived threat
	IN_T_UNDER_FIRE,
	IN_T_HIT_RECENT,
	IN_T_CONTACT_LOST, // known hostile, not seen for a while
	IN_T_LEAD, // unexplained evidence worth checking
	IN_T_BUSY, // the hostile in sight is reloading, healing or looting
	IN_G_IN_GROUP,
	IN_G_LEADER,
	IN_G_ALLIES_NEAR,
	IN_G_ALLIES_ENGAGING,
	IN_G_ALLY_DOWN, // an injured ally nearby
	IN_G_SEPARATION,
	IN_G_ALLY_DIED,
	IN_G_MORALE,
	IN_G_OBJ_MOVE, // the group objective needs this member to go somewhere (times adherence)
	IN_G_OBJ_RESUPPLY,
	IN_G_OBJ_SHELTER,
	IN_G_OBJ_PATROL,
	IN_G_OBJ_PROTECT,
	IN_G_OBJ_INSPECT,
	IN_G_OBJ_RESPOND,
	IN_G_ALONE,
	IN_E_DARK,
	IN_E_FOG,
	IN_E_INDOOR,
	IN_E_EXPOSED, // outdoors and cold
	IN_E_SHELTER_NEAR,
	IN_E_LOOT_NEAR,
	IN_E_BODY_NEAR,
	IN_E_DANGER, // the region's known danger
	IN_A_CURRENT, // 1 for the action now running
	IN_A_TIME, // time in the current action, 1 at 30 s
	IN_ONE,
	IN_COUNT
};
const char *input_name(int i);
int input_from_name(const std::string &name); // -1 when unknown

enum class Curve : uint8_t { LINEAR, INVERSE, SQUARE, SQRT, STEP, BELL, SIGMOID, COUNT };
extern const char *const CURVE_NAMES[(int)Curve::COUNT];
float apply_curve(Curve c, float x, float a, float b);

struct Consideration {
	uint16_t input = IN_ONE;
	Curve curve = Curve::LINEAR;
	float a = 0.5f, b = 0.1f;
	float weight = 0.0f;
};

enum class Family : uint8_t { ROUTINE, ALERT, COMBAT, SURVIVAL, PANIC, COUNT };
extern const char *const FAMILY_NAMES[(int)Family::COUNT];

// The action library. Order is part of the trace format.
enum ActionId : uint8_t {
	A_IDLE,
	A_PATROL,
	A_TRAVEL,
	A_REST,
	A_LOOT_CONTAINER,
	A_LOOT_BODY,
	A_CHECK_GEAR,
	A_EAT_DRINK,
	A_TREAT_INJURY,
	A_SEEK_SHELTER,
	A_OBSERVE,
	A_INVESTIGATE,
	A_SEARCH,
	A_REGROUP,
	A_ASSIST_ALLY,
	A_ENGAGE,
	A_SUPPRESS,
	A_TAKE_COVER,
	A_FLANK,
	A_RELOAD,
	A_SWITCH_WEAPON,
	A_WITHDRAW,
	A_HIDE,
	A_PANIC_FREEZE,
	A_PANIC_FLEE,
	A_PANIC_RECKLESS,
	A_HESITATE,
	A_COUNT
};
extern const char *const ACTION_NAMES[A_COUNT];
int action_from_name(const std::string &name);

enum class Interrupt : uint8_t { ANY, EMERGENCY_ONLY };

struct ActionDef {
	Family family = Family::ROUTINE;
	float base = 0.0f;
	std::vector<Consideration> cons;
	float commit_s = 2.0f; // minimum time before an ordinary switch
	float max_s = 30.0f; // timeout: the action fails if it runs longer
	float fail_cooldown_s = 8.0f;
	float fail_penalty = 0.5f; // score multiplier reduction while a failure is remembered
	float done_cooldown_s = 0.0f; // after success, before it scores again
	Interrupt interrupt = Interrupt::ANY;
	bool emergency = false; // may interrupt a committed action
	bool abstract_ok = false; // runs in the data-only simulation
};

// Why an action was not a candidate, for the inspector.
enum class Reject : uint8_t {
	NONE,
	NO_WEAPON,
	NO_AMMO,
	MAG_FULL,
	NO_RESERVE,
	NO_TARGET_IN_SIGHT,
	NO_CONTACT,
	NO_THREAT,
	NO_LEAD,
	NO_MEDS,
	NOT_INJURED,
	NO_FOOD,
	NOT_HUNGRY,
	NO_CONTAINER,
	NO_SPACE,
	NO_BODY,
	NOT_IN_GROUP,
	NOT_SEPARATED,
	NO_INJURED_ALLY,
	NO_SHELTER,
	ALREADY_SHELTERED,
	NOT_PANICKED,
	NOT_STRESSED,
	NO_DESTINATION,
	NO_ROUTE,
	NOT_TIRED,
	NO_ALT_WEAPON,
	THREAT_PRESENT,
	ABSTRACT_ONLY_PHYSICAL,
	COOLDOWN,
	COUNT
};
extern const char *const REJECT_NAMES[(int)Reject::COUNT];

struct Contribution {
	uint16_t input;
	float value; // weight * curve(x)
};

struct ScoreLine {
	float score = 0.0f; // final, after variation, penalty and commitment bonus
	float raw = 0.0f; // weighted sum, clamped
	float variation = 0.0f;
	float penalty = 0.0f;
	Reject reject = Reject::NONE;
	bool feasible = false;
};

// A remembered failure: lowers the action's score for a while, keyed so that "this container"
// failing does not block every container.
struct Failure {
	uint8_t action = 0;
	uint8_t reason = 0;
	uint32_t key = 0;
	double until = 0.0;
	float penalty = 0.0f;
	uint32_t context = 0; // the constraint version it was recorded under (see Sim::invalidate)
};

} // namespace scav
