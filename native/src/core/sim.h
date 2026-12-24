#pragma once
// The scav simulation. SimState holds every entity; the modules below operate on it:
//   ScavRegistry          ids, records, lifecycle and indices
//   Scheduler             priorities, budgets, staggering, deadlines (scheduler.cpp)
//   PerceptionManager     candidate filtering, bounded visibility checks, evidence (perception.cpp)
//   UtilityEvaluator      context, feasibility, scores, commitment, failure memory (utility.cpp)
//   ActionRunner          hierarchical execution, cancellation, progress (actions.cpp)
//   GroupManager          membership, leadership, objectives, shared intel (groups.cpp)
//   InventoryEvaluator    equipment and supply desirability (inventory.cpp)
//   RegionGraph           authored and generated regions and links (regions.cpp)
//   WorldSimulator        data-only travel, routines, encounters, arrivals (world_sim.cpp)
//   RepresentationManager physical activation and LOD transitions (representation.cpp)
//   Metrics / Trace       profiling, bounded decision and event traces (metrics.cpp)
// Personality and psychology are value modules (personality.cpp, psychology.cpp).
#include "config.h"
#include "personality.h"
#include "record.h"
#include "rng.h"

#include <chrono>
#include <deque>
#include <string>
#include <unordered_map>
#include <vector>

namespace scav {

// ------------------------------------------------------------------ outputs

// Commands to a physical body. The body runs the motor work (paths, facing, firing cadence,
// stance, doors) every frame and reports BodyEvents.
enum class Cmd : uint8_t {
	MOVE, // pos goal; f0 speed multiplier; f1 arrive tolerance; i0 stance; aux face point (or 0,0,0)
	STOP,
	FACE, // pos
	ATTACK, // target; pos fallback aim; f0 sigma deg; f1 reaction s; f2 burst; f3 pause; f4 head share; f5 recoil control
	SUPPRESS, // pos aim point; same f values
	CEASE_FIRE,
	RELOAD,
	SWITCH_WEAPON,
	FIND_COVER, // pos threat; i0 0 cover, 1 hide; f0 search radius
	HOLD_COVER, // pos spot; aux peek; i0 kind; target; f0 sigma; f1 reaction; f2 burst; f3 pause; f4 head share; f5 peek scale
	INTERACT, // key loot target; pos where; f0 seconds
	USE_ITEM, // i0 kind (0 heal, 1 bandage, 2 food, 3 water); f0 seconds
	STANCE, // i0 stance
	LOOK_AROUND, // f0 seconds
	FREEZE, // f0 seconds
	BARK, // i0 kind (0 push, 1 alert, 2 contact, 3 regroup, 4 panic, 5 man down)
	CANCEL,
	COUNT
};
extern const char *const CMD_NAMES[(int)Cmd::COUNT];

struct Command {
	Id scav = NONE;
	uint32_t gen = 0;
	uint32_t seq = 0;
	Cmd type = Cmd::STOP;
	Vec3 pos, aux;
	Id target = NONE;
	uint32_t key = 0;
	float f[6] = {};
	int i0 = 0;
};

// Requests to the world layer, which owns engine objects and item stacks.
enum class Req : uint8_t {
	ACTIVATE, // create a body for scav at pos (yaw f0)
	DEACTIVATE, // release the body of scav
	LOOT_TRANSFER, // move real items from loot target key into scav's inventory (i0 most items)
	CONSUME, // use one item of kind i0 from scav's inventory
	CORPSE, // materialise scav's body with its remaining inventory at pos
	SOUND, // a sound at pos: i0 0 gunshot burst; f0 radius; key the scav making it
	AMMO_SPENT, // remove i0 rounds from scav's inventory (abstract firing)
	ARRIVAL, // a new scav record was created by limited arrivals: build its inventory
	APPLY_HEALTH, // push hp f0 to the body (bleeding is simulated here)
	RELOAD, // abstract reload: move compatible rounds into the weapon
	EQUIP_BEST, // abstract weapon change: equip the best usable carried weapon
	COUNT
};
extern const char *const REQ_NAMES[(int)Req::COUNT];

struct Request {
	Req type = Req::SOUND;
	Id scav = NONE;
	uint32_t gen = 0;
	Vec3 pos;
	uint32_t key = 0;
	int i0 = 0;
	float f0 = 0.0f, f1 = 0.0f;
};

// Engine queries the core may make. The Godot layer implements these with the physics space
// and the camera; tests implement them with boxes.
struct WorldInterface {
	virtual ~WorldInterface() = default;
	// True when nothing in the world blocks a ray from `from` to `to` (bodies excluded).
	virtual bool ray_clear(const Vec3 &from, const Vec3 &to, uint64_t exclude_a, uint64_t exclude_b) = 0;
	// Whether the player could see a person standing at pos (camera frustum, range and occlusion).
	virtual bool player_could_see(const Vec3 &pos) = 0;
};

// ------------------------------------------------------------------ spawn

struct SpawnDesc {
	Vec3 pos;
	float yaw = 0.0f;
	std::string squad_key; // scavs sharing a key form one preassigned group (split above max size)
	std::string faction = "scavenger";
	std::string coat;
	std::string label;
	std::vector<Vec3> patrol;
	float max_hp = 100.0f;
	bool arrival = false;
};

// ------------------------------------------------------------------ metrics

struct TierMetrics {
	uint32_t decisions = 0, perceptions = 0, deferred = 0, starved = 0;
	double latency_sum = 0.0, latency_max = 0.0; // seconds from due to run
};

struct Metrics {
	double tick_ms = 0.0, tick_ms_max = 0.0;
	double perceive_ms = 0.0, decide_ms = 0.0, group_ms = 0.0, world_ms = 0.0, lod_ms = 0.0;
	double budget_ms = 1.0;
	uint32_t rays = 0, rays_denied = 0;
	uint32_t commands = 0, requests = 0;
	uint32_t frames = 0;
	TierMetrics tiers[(int)Tier::COUNT];
	uint32_t activations = 0, deactivations = 0, deferred_activations = 0, forced_activations = 0, failed_binds = 0;
	uint32_t encounters = 0, abstract_deaths = 0, arrivals = 0;
	uint32_t stale_reports = 0;
	uint32_t frame_deferred = 0; // due items left for a later frame, this frame
	uint32_t frame_items = 0;
	// Rolling window of tick times (ms) for percentile reports.
	std::vector<float> window;
	size_t window_pos = 0;
	void push_tick(double ms);
};

struct TraceEntry {
	double t = 0.0;
	Id scav = NONE;
	uint8_t kind = 0; // 0 decision, 1 abstract event, 2 representation, 3 group
	uint8_t a = 0, b = 0; // decision: chosen, previous
	float score = 0.0f;
	uint32_t context_hash = 0; // hash of the input vector, for replay checks
	std::string text;
};

// ------------------------------------------------------------------ state

struct Encounter {
	uint32_t index = 0;
	uint32_t group_a = NO_INDEX, group_b = NO_INDEX;
	uint32_t region = NO_INDEX;
	Vec3 pos;
	double start = 0.0, next_round = 0.0, ended = -1e9;
	int rounds = 0;
	bool active = false;
	bool suspended = false;
};

struct SimState {
	SimConfig cfg;
	uint64_t raid_seed = 1;
	bool redline_alert = false;
	double now = 0.0;
	Rng rng; // for sim-wide rolls; per-scav rolls derive their own streams
	std::vector<ScavRecord> records; // index = id - 1
	std::vector<Group> groups;
	std::unordered_map<std::string, uint32_t> group_by_key;
	std::unordered_map<Id, Actor> actors; // keyed by actor id (scav ids included)
	std::vector<Id> players;
	float player_distance(const Vec3 &point) const;
	Id next_actor = ACTOR_BASE;
	std::vector<Region> regions;
	std::vector<Link> links;
	std::vector<LootTarget> loot; // index = id - 1
	std::vector<Reservation> reservations;
	std::vector<Encounter> encounters;
	std::vector<Command> commands;
	std::vector<Request> requests;
	uint32_t cmd_seq = 0;
	Metrics metrics;
	std::deque<TraceEntry> trace;
	bool trace_on = true;
	size_t trace_cap = 4096;
	Id inspected = NONE;
	WorldInterface *world = nullptr;
	int rays_left = 0;
	// Environment, set by the Godot layer.
	bool dark = false, fog = false;
	float ambient_c = 15.0f;
	// Periodic passes.
	double next_group = 0.0, next_lod = 0.0, next_encounter = 0.0, next_arrival_check = 0.0;
	// Arrivals.
	int arrivals = 0;
	double next_arrival = 0.0;
	bool frozen = false; // debug: stop decisions
	double frame_ms = 0.0; // the engine's last frame time, for the adaptive budget

	ScavRecord *rec(Id id) { return (id >= 1 && id <= records.size()) ? &records[id - 1] : nullptr; }
	const ScavRecord *rec(Id id) const { return (id >= 1 && id <= records.size()) ? &records[id - 1] : nullptr; }
	void forget_actor(Id id);
	Actor *actor(Id id) {
		auto it = actors.find(id);
		return it == actors.end() ? nullptr : &it->second;
	}
	Group *group_of(const ScavRecord &r) { return r.group < groups.size() ? &groups[r.group] : nullptr; }
	LootTarget *loot_target(uint32_t id) { return (id >= 1 && id <= loot.size()) ? &loot[id - 1] : nullptr; }
	Region *region(uint32_t id) { return id < regions.size() ? &regions[id] : nullptr; }
	// Faction relationship: -1 hostile, 0 neutral, 1 friendly. The player is hostile to all scavs.
	int8_t relation(int fa, int fb) const;
	bool hostile(const ScavRecord &r, const Actor &a) const;
	void push_trace(TraceEntry e);
	Command &command(ScavRecord &r, Cmd type);
	Request &request(Req type, Id scav = NONE);
};

// Reservation key spaces.
constexpr uint32_t KEY_LOOT = 0x10000000u;
constexpr uint32_t KEY_ALLY = 0x20000000u;
constexpr uint32_t KEY_COVER = 0x40000000u;

Family cfg_family(const SimState &s, int action);

// ------------------------------------------------------------------ modules

class ScavRegistry {
public:
	Id create(SimState &s, const SpawnDesc &d);
	void kill(SimState &s, ScavRecord &r, Id killer, bool abstract_death);
	size_t living(const SimState &s) const;
};

class InventoryEvaluator {
public:
	// Desirability of an item for this scav, 0..1. features: see inventory.cpp.
	float desirability(const SimState &s, const ScavRecord &r, const float *features) const;
	// A rough desire for a loot target's contents, for choosing where to go.
	float target_appeal(const SimState &s, const ScavRecord &r, const LootTarget &t) const;
};

class RegionGraph {
public:
	uint32_t nearest(const SimState &s, const Vec3 &p) const;
	// Shortest route (region ids, excluding start) by link length; empty when unreachable.
	std::vector<uint32_t> route(const SimState &s, uint32_t from, uint32_t to) const;
	uint32_t link_between(const SimState &s, uint32_t a, uint32_t b) const;
	// Recomputes connected components and returns validation problems (one per line).
	std::vector<std::string> validate(SimState &s) const;
	Vec3 point_on_link(const SimState &s, uint32_t link, float metres, bool forward) const;
};

class GroupManager {
public:
	uint32_t ensure(SimState &s, const std::string &key, int faction);
	void join(SimState &s, uint32_t group, ScavRecord &r);
	void leave(SimState &s, ScavRecord &r, bool permanent);
	float leader_score(const SimState &s, const ScavRecord &r) const;
	void elect(SimState &s, Group &g);
	void update(SimState &s, Group &g, const RegionGraph &graph, const InventoryEvaluator &inv);
	void share(SimState &s, ScavRecord &from, int record_index);
	int living_members(const SimState &s, const Group &g) const;
	Vec3 centroid(const SimState &s, const Group &g, Id exclude) const;
};

class PerceptionManager {
public:
	void perceive(SimState &s, ScavRecord &r, float dt);
	void hear(SimState &s, const Vec3 &pos, float radius, int kind, Id source, bool hostile_act);
	void damaged(SimState &s, ScavRecord &r, float amount, int zone, Id attacker, const Vec3 &dir, bool attacker_seen);
	bool can_see(SimState &s, ScavRecord &r, Actor &a, float *out_centre, float *out_dist, bool &deferred);
};

class UtilityEvaluator {
public:
	void build_context(SimState &s, ScavRecord &r, GroupManager &groups, InventoryEvaluator &inv) const;
	Reject feasible(const SimState &s, const ScavRecord &r, int action) const;
	// Scores every action into r.scores and returns the selection (or the current action).
	int select(SimState &s, ScavRecord &r) const;
	float score_action(const SimState &s, const ScavRecord &r, int action, Contribution *out, int *n_out) const;
	void remember_failure(SimState &s, ScavRecord &r, int action, uint32_t key, uint8_t reason) const;
	void invalidate(ScavRecord &r, uint32_t constraint) const;
};

class ActionRunner {
public:
	void start(SimState &s, ScavRecord &r, int action, UtilityEvaluator &u, GroupManager &g, InventoryEvaluator &inv, RegionGraph &graph);
	void update(SimState &s, ScavRecord &r, UtilityEvaluator &u, GroupManager &g, InventoryEvaluator &inv, RegionGraph &graph);
	void cancel(SimState &s, ScavRecord &r, const char *why);
	void finish(SimState &s, ScavRecord &r, ActStatus status, UtilityEvaluator &u, uint8_t reason = 0);
	void on_event(SimState &s, ScavRecord &r, uint32_t seq, BodyEvent e, const Vec3 &pos, const Vec3 &aux, int i0, float f0, UtilityEvaluator &u);
	bool reserve(SimState &s, uint32_t key, Id holder, float seconds);
	void release(SimState &s, ScavRecord &r);
	bool reserved_by_other(const SimState &s, uint32_t key, Id holder) const;
};

class WorldSimulator {
public:
	// Data-only movement along the region graph for an abstract record.
	void step(SimState &s, ScavRecord &r, float dt, RegionGraph &graph);
	// Abstract fights between hostile groups that are both offscreen.
	void encounters(SimState &s, class Sim &sim);
	// Limited arrivals of new scavs through insertion regions.
	void arrivals(SimState &s, class Sim &sim);
	// Hunger, thirst, cold, bleeding and their effect on health, for every representation.
	void body_needs(SimState &s, ScavRecord &r, float dt);

private:
	void start_encounter(SimState &s, uint32_t ga, uint32_t gb, const Vec3 &pos, class Sim &sim);
	void resolve_round(SimState &s, Encounter &e, class Sim &sim);
	void end_encounter(SimState &s, Encounter &e, const char *why);
};

class RepresentationManager {
public:
	void update(SimState &s, class Sim &sim);
	bool must_stay_physical(const SimState &s, const ScavRecord &r, float player_d) const;
	void on_bound(SimState &s, ScavRecord &r);
	void release(SimState &s, ScavRecord &r, class Sim &sim, const char *why);
	Tier tier_for(const SimState &s, const ScavRecord &r, float player_d) const;
};

class Scheduler {
public:
	// soon: an event needs a decision (and perception) as early as the budget allows.
	void schedule(SimState &s, ScavRecord &r, bool soon);
	// Runs due work in priority order inside the budget. Returns milliseconds spent.
	double run(SimState &s, class Sim &sim, double budget_ms);
	void adapt(SimState &s);

private:
	struct Work {
		float pri;
		Id id;
		uint8_t kind; // 0 perceive, 1 decide (abstract records also step)
		double due;
	};
	std::vector<Work> work_;
};

// ------------------------------------------------------------------ facade

class Sim {
public:
	SimState st;
	ScavRegistry registry;
	Scheduler scheduler;
	PerceptionManager perception;
	UtilityEvaluator utility;
	ActionRunner runner;
	GroupManager groups;
	InventoryEvaluator inventory;
	RegionGraph graph;
	WorldSimulator world;
	RepresentationManager reps;

	std::vector<std::string> configure(const SimConfig &cfg);
	// Starts a raid: clears every entity and keeps the configuration. Build the region graph
	// (add_region, add_link, finish_regions) before spawning.
	void begin(uint64_t raid_seed);
	uint32_t add_region(const Region &r);
	uint32_t add_link(uint32_t a, uint32_t b, const std::vector<Vec3> &path);
	std::vector<std::string> finish_regions();
	Id spawn(const SpawnDesc &d);

	// Actors (player, infected, bosses). Scav actors are created with their records.
	Id add_actor(ActorKind kind, int faction, uint64_t body);
	void remove_actor(Id id);

	// Physical bodies.
	void bind_body(Id scav, uint32_t gen, uint64_t body);
	bool body_state(Id scav, uint32_t gen, const Vec3 &pos, const Vec3 &vel, float yaw, bool crouched);
	bool body_event(Id scav, uint32_t gen, uint32_t seq, BodyEvent e, const Vec3 &pos, const Vec3 &aux, int i0, float f0);
	bool body_damaged(Id scav, uint32_t gen, float amount, int zone, Id attacker, const Vec3 &dir, bool attacker_seen);
	bool body_died(Id scav, uint32_t gen, Id killer);
	void release_done(Id scav, uint32_t gen);
	// Takes a record out of play without a death: no corpse, no grief, no kill credit. For a
	// body removed by something outside the simulation (a test harness clearing the map).
	void retire(Id scav);
	// Retires every record and stops arrivals for the rest of the raid.
	void retire_all();

	void set_supplies(Id scav, const Supplies &sup);
	void item_effect(Id scav, int kind, float heal, bool stop_bleed, float energy, float hydration);
	void loot_result(Id scav, uint32_t target, int moved, float value);
	void corpse_created(Id scav, uint32_t target);
	uint32_t add_loot_target(const Vec3 &pos, float value, int items, bool locked, bool body, Id body_of);
	void update_loot_target(uint32_t id, float value, int items, bool in_use, bool exists);

	void sound(const Vec3 &pos, float radius, int kind, Id source, bool hostile_act);
	// A boss or other outside source sharing a sighting with a squad.
	void communicate(const std::string &squad_key, Id actor, const Vec3 &pos, double age);

	void tick(double now, float dt, WorldInterface &world);

	// Decision step for one scav (perception is separate). Public for the scheduler and tests.
	void decide(ScavRecord &r);
	void perceive(ScavRecord &r, float dt) { perception.perceive(st, r, dt); }
	void abstract_step(ScavRecord &r, float dt) { world.step(st, r, dt, graph); }
};

} // namespace scav
