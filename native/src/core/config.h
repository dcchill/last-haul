#pragma once
// Every tunable of the scav AI with its starting value. These are hypotheses to tune by
// profiling and play, not locked requirements. The Godot layer fills a SimConfig from the
// data resources (data/scav_ai/*.tres) and per-map overrides; the defaults here are the
// factory values the resources are generated from, and what the standalone tests use.
#include "types.h"
#include "utility.h"

#include <string>
#include <vector>

namespace scav {

struct PersonalityConfig {
	// Each modifier is 100 * Beta(c, c): centred on 50, bounded, extremes uncommon.
	// c = 3 gives a standard deviation of about 19 points and about 0.9% of values beyond
	// each of 10 and 90.
	float concentration = 3.0f;
};

struct PsychConfig {
	// Stress response bands: composed below [0], uneasy, stressed, panicked from [2],
	// breaking point from [3]. Interpreted with hysteresis.
	float thresholds[4] = {25.0f, 50.0f, 75.0f, 90.0f};
	float hysteresis = 6.0f;
	// Recovery toward baseline, points per second at average personality.
	float recovery[PSY_COUNT] = {1.2f, 0.9f, 0.5f, 0.25f, 0.8f, 0.15f, 0.0f};
	// Base impulse for each event before personality, in points.
	float impulse[(int)PsyEvent::COUNT] = {
			// INJURED (per full health), ALLY_DIED, ALLY_INJURED, UNDER_FIRE, ENEMY_SPOTTED,
			70.0f, 30.0f, 10.0f, 7.0f, 9.0f,
			// ENEMY_DOWNED, OBJECTIVE_DONE, LOOT_FOUND, LEADER_LOST, ENV_DANGER, NEAR_MISS, DISTURBANCE
			12.0f, 6.0f, 4.0f, 14.0f, 3.0f, 5.0f, 6.0f};
	// Fatigue per second of exertion (running, fighting) and recovered per second of rest.
	float fatigue_exert = 0.35f;
	float fatigue_walk = 0.05f;
	float fatigue_rest = 0.6f;
	// Isolation stress per second while alone in a hostile area.
	float isolation = 0.08f;
};

struct PerceptionConfig {
	float vision_range = 42.0f; // at average visual awareness, in clear daylight
	float fov_half_deg = 65.0f;
	float peripheral_m = 3.0f; // sensed all round within this distance
	float visual_rate = 1.6f; // identification per second at 12 m, centre of view
	float glimpse = 0.25f; // identification at which a sighting becomes evidence
	float hearing_scale = 1.0f;
	float contact_s = 3.5f; // without sight, contact counts as lost after this
	float memory_decay = 0.035f; // confidence per second at average memory
	float uncertainty_growth = 1.2f; // metres per second a lost target may have moved
	float expire_confidence = 0.05f;
	int max_candidates = 4; // visual candidates checked per perception step
	int ray_budget = 64; // visibility rays per frame for all scavs
	float dark_mult = 0.6f; // vision range in the dark
	float fog_mult = 0.55f; // vision range in fog
};

struct SchedulerConfig {
	// Decision cadence per tier (seconds), drawn per scav inside the range.
	float decide_min[(int)Tier::COUNT] = {0.10f, 0.20f, 1.0f, 5.0f, 0.0f};
	float decide_max[(int)Tier::COUNT] = {0.20f, 0.50f, 2.0f, 15.0f, 0.0f};
	// Perception cadence for physical tiers.
	float perceive[(int)Tier::COUNT] = {0.10f, 0.20f, 0.60f, 0.0f, 0.0f};
	float budget_ms = 1.0f; // adaptive work budget per frame
	float budget_floor_ms = 0.4f;
	float budget_ceiling_ms = 2.5f;
	bool adaptive = true;
	float abstract_catchup_s = 30.0f; // most simulated time one abstract step may cover
	float starve_factor = 3.0f; // overdue past this many cadences runs regardless of budget
};

struct LodConfig {
	float activate_m = 115.0f;
	float deactivate_m = 150.0f;
	float near_m = 45.0f; // physical scavs within this are the NEAR tier
	float combat_keep_m = 400.0f; // an engaged scav stays physical out to here
	float min_residency_s = 8.0f;
	float calm_s = 12.0f; // calm for this long before deactivation
	float interval_s = 0.5f;
	int max_activations = 2; // per LOD pass
	// Activation waits while the player could see the spot (no popping in); below this distance
	// it happens anyway, since an invisible scav that close would be worse. In-view abstract
	// movement holds, so this is rare; it is counted in Metrics::forced_activations.
	float force_m = 35.0f;
	float bind_timeout_s = 5.0f; // a body not bound by then counts as failed
};

struct UtilityConfig {
	float variation = 0.04f; // +/- score noise, stable per decision window
	float window_s = 2.5f;
	float switch_margin = 0.08f; // after commitment
	float commit_margin = 0.22f; // during commitment
	float emergency_threshold = 0.55f;
	float discipline_commit = 0.6f; // commitment stretches up to 1 + this with discipline
};

struct GroupConfig {
	// Leadership: discipline, combat judgment, bravery, loyalty, independence.
	float leader_w[5] = {30.0f, 30.0f, 20.0f, 10.0f, 10.0f};
	float incumbent_bonus = 4.0f;
	float regroup_m = 22.0f;
	float separation_m = 70.0f; // beyond this a member counts as fully separated
	float objective_s = 6.0f;
	float abandon_s = 40.0f; // separated this long, a disloyal member may leave for good
	float assist_m = 40.0f;
	int max_size = 5;
};

struct WorldSimConfig {
	float walk_speed = 1.25f; // abstract travel speed, metres per second
	float encounter_rate = 0.02f; // per second for two hostile groups sharing a region
	float encounter_round_s = 2.0f;
	float encounter_max_s = 90.0f;
	float loot_s = 25.0f; // simulated time to search a container
	float hunger_s = 2400.0f; // seconds from fed to starving
	float thirst_s = 1800.0f;
	float cold_c = 5.0f; // below this ambient temperature cold builds up
	float bleed_hp_s = 0.35f; // health per second at full bleeding
	float shelter_warm_c = 10.0f; // an indoor region is this much warmer than outside
	int arrivals_max = 4;
	float arrival_cooldown_s = 240.0f;
	float arrival_min_player_m = 180.0f;
	float arrival_start_s = 300.0f;
};

// Preassigned faction relationships: -1 hostile, 0 neutral, 1 friendly. The player is always
// hostile to every scav faction (enforced in code, not configurable).
struct FactionTable {
	std::vector<std::string> names = {"scavenger", "mercenary", "infected"};
	std::vector<int8_t> rel = {
			1, -1, -1, //
			-1, 1, -1, //
			-1, -1, 1};
	int index(const std::string &n) const;
	int8_t get(int a, int b) const;
	void set(int a, int b, int8_t v);
	int add(const std::string &n);
};

struct SimConfig {
	int schema = 1;
	PersonalityConfig personality;
	PsychConfig psych;
	PerceptionConfig perception;
	SchedulerConfig scheduler;
	LodConfig lod;
	UtilityConfig utility;
	GroupConfig groups;
	WorldSimConfig world;
	FactionTable factions;
	ActionDef actions[A_COUNT];
	bool debug = true; // score breakdowns and traces (gated off in release by the Godot layer)
};

// Fills the action table with the factory definitions.
void default_actions(ActionDef out[A_COUNT]);
SimConfig default_config();

} // namespace scav
