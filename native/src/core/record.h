#pragma once
// The authoritative scav record and the other entities the simulation owns. A scav is this
// record; a physical Godot body is an optional representation of it that reports back.
#include "config.h"
#include "psychology.h"
#include "threat_memory.h"
#include "types.h"
#include "utility.h"

#include <string>
#include <vector>

namespace scav {

constexpr uint32_t NO_INDEX = 0xFFFFFFFFu;

struct Injuries {
	float head = 0.0f, torso = 0.0f, legs = 0.0f; // severity 0..1
	float bleed = 0.0f; // 0..1, health lost at bleed_hp_s per second at 1
};

// What the scav is carrying, summarised from its real inventory by the Godot layer. The items
// themselves (ItemStacks) stay in the inventory store; this is what decisions read.
struct Supplies {
	bool has_weapon = false;
	bool weapon_auto = true;
	int mag = 0, mag_cap = 0;
	int reserve = 0; // compatible rounds outside the weapon
	int meds = 0; // items that restore health
	int bandages = 0; // items that stop bleeding
	int food = 0, water = 0;
	int free_cells = 0, total_cells = 1;
	int value = 0;
	float weapon_cond = 1.0f;
	float weapon_damage = 40.0f;
	float weapon_rpm = 600.0f;
	float weapon_score = 0.0f;
	float alt_weapon_score = 0.0f; // best usable carried alternative, 0 when none
	float armor = 0.0f; // 0..1 torso protection
	float helmet = 0.0f;
	uint32_t version = 0;
};

enum class ActStatus : uint8_t { RUNNING, SUCCESS, FAILURE, CANCELLED };

struct ActionState {
	uint8_t id = A_IDLE;
	uint8_t phase = 0;
	ActStatus status = ActStatus::SUCCESS;
	double started = 0.0;
	double commit_until = 0.0;
	double phase_t = 0.0; // when the current phase began
	uint32_t key = 0; // the thing acted on: container, body, region, actor
	Id target = NONE;
	Vec3 goal;
	Vec3 aux; // second point: a cover peek position, a face direction
	float dur = 0.0f; // planned length of a timed phase
	int kind = 0; // action-specific: item kind, cover kind, flank side
	float score = 0.0f;
	int counter = 0;
	uint32_t cmd_seq = 0; // the last command issued for this action
	uint32_t first_seq = 0; // the first command this action issued: older reports are stale
	uint32_t move_seq = 0; // the last MOVE: arrivals answer only that one
	uint8_t fail_reason = 0;
};

// Event codes a physical body reports. Every report carries the record generation it was
// issued for, so a stale report from a released body can never touch a newer representation.
enum class BodyEvent : uint8_t {
	ARRIVED,
	PATH_FAILED,
	STUCK,
	COVER_FOUND,
	COVER_NONE,
	RELOAD_DONE,
	RELOAD_INTERRUPTED,
	ITEM_USED,
	ITEM_FAILED,
	INTERACT_DONE,
	INTERACT_FAILED,
	SHOT_FIRED,
	WEAPON_SWITCHED,
	DOOR_BLOCKED,
	COUNT
};

struct ScavRecord {
	Id id = NONE;
	uint32_t generation = 0; // bumped on every representation change
	uint64_t seed = 0;
	Rep rep = Rep::ABSTRACT;
	Tier tier = Tier::ABSTRACT;
	bool alive = true;
	double rep_since = 0.0;

	Personality pers;
	Psych psych;

	int faction = 0;
	uint32_t group = NO_INDEX;
	std::string squad_key;
	std::string coat; // uniform the body wears (map content, not behaviour)
	std::string label;

	// Where it is. Abstract positions always lie on the navmesh (region centres and link paths).
	Vec3 pos;
	Vec3 vel;
	float yaw = 0.0f;
	Stance stance = Stance::STAND;
	uint32_t region = NO_INDEX;
	uint32_t home_region = NO_INDEX;
	Vec3 home;
	std::vector<Vec3> patrol;
	int patrol_i = 0;
	// Abstract travel along the region graph.
	std::vector<uint32_t> route; // region ids still to reach
	uint32_t link = NO_INDEX;
	float link_m = 0.0f; // metres travelled along the current link
	bool link_forward = true;

	// Body.
	float hp = 100.0f, max_hp = 100.0f;
	float hp_pushed = 100.0f; // last health sent to the body (bleeding is simulated here)
	Injuries inj;
	float hunger = 0.1f, thirst = 0.1f, cold = 0.0f; // 0..1
	float ambient_c = 15.0f;
	bool indoor = false;
	Supplies sup;

	// Knowledge.
	ThreatMemory mem;
	Alert alert = Alert::UNAWARE;
	double alert_since = 0.0;
	double last_hit_t = -1e9, last_fire_t = -1e9, last_visual_t = -1e9, ally_died_t = -1e9, spotted_t = -1e9;
	Id visual_target = NONE; // hostile identified and in sight at the last perception step
	Id seen_attacker = NONE; // only set by a personally witnessed hit
	double last_response_t = -1e9;
	Vec3 alert_point;
	bool turn_to_alert = false;
	float visual_centre = 0.0f;

	// Decisions.
	ActionState action;
	ScoreLine scores[A_COUNT];
	float inputs[IN_COUNT] = {};
	Failure fails[8];
	int fail_count = 0;
	double done_until[A_COUNT] = {};
	double last_decide = 0.0;
	double last_psych = 0.0;
	uint32_t decisions = 0;

	// Scheduling.
	double next_decide = 0.0;
	double next_perceive = 0.0;
	bool sight_deferred = false;
	double next_abstract = 0.0;
	double last_perceive = 0.0;
	double last_abstract = 0.0;
	double due_decide = -1.0; // when the pending decision first became due, for latency metrics
	float cadence = 1.0f;
	bool urgent = false;
	bool pending_event = false;
	uint32_t deferred = 0;
	float decide_us = 0.0f;

	// Candidates found while building the context, so the chosen action acts on the same thing
	// it was scored on.
	uint32_t cand_loot = 0;
	uint32_t cand_body = 0;
	uint32_t cand_shelter = NO_INDEX;
	Id cand_ally = NONE;
	int cand_lead = -1; // threat memory index worth investigating
	uint32_t dest_region = NO_INDEX; // personal destination when not following the group
	bool hold_abstract = false; // abstract movement paused because the next step is in the player's view
	int exertion = 0; // 0 still, 1 walking, 2 running or fighting (from the body or the action)

	// Lifecycle.
	Id killer = NONE;
	double died_t = 0.0;
	uint32_t corpse = 0; // loot target id of the body once dead
	uint32_t encounter = NO_INDEX;
	uint32_t reserved = 0; // reservation key held, 0 for none
	double hesitate_until = 0.0;
	bool left_group = false;
};

enum class ObjType : uint8_t { NONE, RESUPPLY, TRAVEL, SHELTER, PATROL, PROTECT, INSPECT, RESPOND, COUNT };
extern const char *const OBJ_NAMES[(int)ObjType::COUNT];

struct Objective {
	ObjType type = ObjType::NONE;
	uint32_t region = NO_INDEX;
	Vec3 pos;
	double since = 0.0;
	double until = 0.0;
	float score = 0.0f;
	std::string reason;
};

struct Group {
	uint32_t index = 0;
	std::string key;
	int faction = 0;
	std::vector<Id> members; // living and dead, in join order; never more than max_size alive
	Id leader = NONE;
	double leader_since = 0.0;
	int elections = 0;
	Objective obj;
	double next_objective = 0.0;
	// An opportunity from the raid director competes with ordinary objectives.
	uint32_t opportunity = NO_INDEX;
	double opportunity_until = 0.0;
	ObjType opportunity_type = ObjType::INSPECT;
	float morale = 60.0f;
	// Attributed group knowledge: what members reported, when, and who said it.
	ThreatMemory intel;
	// Keep the first in-flight observation independent of the latest objective intel.
	ThreatMemory pending;
	double formed = 0.0;
	bool dissolved = false;

	void queue_report(const ThreatRecord &t) {
		int i = pending.match(t.target != NONE ? t.target : t.candidate, t.pos, t.uncertainty + 2.0f);
		if (i < 0) pending.assign(t);
	}
	void report(const ThreatRecord &t) {
		queue_report(t);
		intel.assign(t);
	}
};

enum class RegionKind : uint8_t { OUTDOOR, BUILDING, CAMP, POI, TRAIL, SHELTER, COUNT };
extern const char *const REGION_KIND_NAMES[(int)RegionKind::COUNT];

struct Link {
	uint32_t a = 0, b = 0;
	float length = 0.0f;
	std::vector<Vec3> path; // navmesh path from a to b
	bool blocked = false;
};

struct Region {
	uint32_t id = 0;
	std::string name;
	Vec3 center;
	float radius = 20.0f;
	RegionKind kind = RegionKind::OUTDOOR;
	bool indoor = false;
	bool shelter = false;
	bool insertion = false; // limited arrivals may enter here
	bool authored = false;
	float loot = 0.0f; // estimated remaining value of searchable containers
	float danger = 0.0f; // known hazards: infected, recent fights
	float temp_c = 15.0f;
	std::vector<uint32_t> links;
	std::vector<uint32_t> loot_targets;
	int component = -1;
};

// A searchable container or a body. Bodies are created when a scav dies and persist.
struct LootTarget {
	uint32_t id = 0;
	bool body = false;
	Id body_of = NONE;
	Vec3 pos;
	uint32_t region = NO_INDEX;
	float value = 0.0f;
	int items = 0;
	bool locked = false;
	bool in_use = false; // a player (or anything outside the AI) is handling it
	double searched_t = -1e9;
	bool exists = true;
};

struct Reservation {
	uint32_t key = 0;
	Id holder = NONE;
	double until = 0.0;
};

// Every perceivable actor: the player, infected, bosses, and the scavs themselves.
struct Actor {
	Id id = NONE;
	ActorKind kind = ActorKind::OTHER;
	int faction = -1; // -2 = player
	Vec3 pos;
	Vec3 vel;
	float eye_h = 1.55f;
	float visibility = 1.0f; // stance, movement, light and traits; 1 is a standing walker
	bool alive = true;
	bool busy = false; // reloading, healing, looting, in a menu
	bool crouched = false;
	uint64_t body = 0; // physics object id to exclude from rays
	bool present = true; // has a body in the world
	bool provoked_redline = false;
};

constexpr int FACTION_PLAYER = -2;

} // namespace scav
