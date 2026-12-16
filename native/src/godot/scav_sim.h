#pragma once
// ScavSim: the Godot face of the native scav simulation (scav::Sim). One instance per raid,
// owned by the GDScript ScavDirector. Everything crossing this boundary is plain data:
// dictionaries for configuration, spawns and inspection; arrays of dictionaries for the
// command and request queues. The core never sees an engine object; the world queries it
// needs (rays, the player's view) are answered here from the physics space and the camera.
#include "core/sim.h"

#include <godot_cpp/classes/camera3d.hpp>
#include <godot_cpp/classes/physics_direct_space_state3d.hpp>
#include <godot_cpp/classes/physics_ray_query_parameters3d.hpp>
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/classes/world3d.hpp>
#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>
#include <godot_cpp/variant/packed_string_array.hpp>
#include <godot_cpp/variant/packed_vector3_array.hpp>

namespace godot {

// Answers the core's world queries with the physics space and the player's camera.
class GodotWorld : public scav::WorldInterface {
public:
	PhysicsDirectSpaceState3D *space = nullptr;
	Camera3D *camera = nullptr;
	std::vector<Camera3D *> observers;
	Ref<PhysicsRayQueryParameters3D> query;
	uint32_t mask = 1 | (1 << 6); // world and doors: what blocks sight
	float view_range = 160.0f;
	int rays = 0;
	bool ray_clear(const scav::Vec3 &from, const scav::Vec3 &to, uint64_t exclude_a, uint64_t exclude_b) override;
	bool player_could_see(const scav::Vec3 &pos) override;
};

class ScavSim : public RefCounted {
	GDCLASS(ScavSim, RefCounted)

	scav::Sim sim_;
	GodotWorld world_;

protected:
	static void _bind_methods();

public:
	ScavSim();

	String version() const;

	// Configuration (scav_sim_config.cpp).
	Dictionary default_config() const;
	PackedStringArray configure(const Dictionary &config);
	Dictionary current_config() const;
	static Dictionary config_to_dict(const scav::SimConfig &c);
	static scav::SimConfig config_from_dict(const Dictionary &d, PackedStringArray &issues);

	// Raid and world.
	void begin(int64_t seed);
	int64_t add_region(const Dictionary &region);
	int64_t add_link(int64_t a, int64_t b, const PackedVector3Array &path);
	PackedStringArray finish_regions();
	int64_t add_loot_target(const Vector3 &pos, double value, int64_t items, bool locked, bool body, int64_t body_of);
	void update_loot_target(int64_t id, double value, int64_t items, bool in_use, bool exists);
	void set_redline_alert(bool hostile);
	void provoke_redline(int64_t id);
	bool offer_objective(int64_t id, int64_t region, const String &kind, double duration);
	void set_environment(bool dark, bool fog, double ambient_c);
	void set_frame_ms(double ms);
	void set_sight_mask(int64_t mask);
	int64_t faction_index(const String &name);
	String faction_name(int64_t index) const;
	int64_t relation(const String &a, const String &b) const;

	// Population.
	int64_t spawn(const Dictionary &desc);
	int64_t add_actor(int64_t kind, const String &faction, int64_t body);
	void set_actor(int64_t id, const Vector3 &pos, const Vector3 &vel, double visibility, bool alive, bool busy, bool crouched);
	void remove_actor(int64_t id);

	// Bodies.
	void bind_body(int64_t scav, int64_t gen, int64_t body);
	bool body_state(int64_t scav, int64_t gen, const Vector3 &pos, const Vector3 &vel, double yaw, bool crouched, bool indoor);
	bool body_event(int64_t scav, int64_t gen, int64_t seq, int64_t event, const Vector3 &pos, const Vector3 &aux, int64_t i0, double f0);
	bool body_damaged(int64_t scav, int64_t gen, double amount, int64_t zone, int64_t attacker, const Vector3 &dir, bool attacker_seen);
	bool body_died(int64_t scav, int64_t gen, int64_t killer);
	void retire(int64_t scav);
	void retire_all();

	// Inventory.
	void set_supplies(int64_t scav, const Dictionary &supplies);
	void item_effect(int64_t scav, int64_t kind, double heal, bool stop_bleed, double energy, double hydration);
	void loot_result(int64_t scav, int64_t target, int64_t moved, double value);
	void corpse_created(int64_t scav, int64_t target);
	PackedFloat32Array evaluate_items(int64_t scav, const PackedFloat32Array &features) const;

	// Stimuli.
	void sound(const Vector3 &pos, double radius, int64_t kind, int64_t source, bool hostile_act);
	void communicate(const String &squad_key, int64_t actor, const Vector3 &pos, double age);
	Array group_intel(const String &squad_key) const;

	// Frame.
	void tick(double now, double dt, Object *camera);
	void tick_squad(double now, double dt, const Array &cameras);
	Array drain_commands();
	Array drain_requests();

	// Record access for the world layer.
	int64_t record_count() const;
	int64_t living_count() const;
	bool is_alive(int64_t scav) const;
	int64_t generation(int64_t scav) const;
	String rep_name(int64_t scav) const;
	Vector3 record_position(int64_t scav) const;
	double record_health(int64_t scav) const;
	String squad_of(int64_t scav) const;
	String faction_of(int64_t scav) const;
	String coat_of(int64_t scav) const;
	String label_of(int64_t scav) const;
	Dictionary personality(int64_t scav) const;
	Dictionary capability(int64_t scav, bool moving) const;

	// Inspection and debugging (scav_sim_debug.cpp).
	Array list_records() const;
	Dictionary inspect(int64_t scav) const;
	Array score_breakdown(int64_t scav, int64_t action) const;
	Array list_groups() const;
	Dictionary region_graph() const;
	Dictionary metrics() const;
	Array trace(int64_t scav, int64_t max_entries) const;
	void set_inspected(int64_t scav);
	void set_frozen(bool frozen);
	void set_trace_enabled(bool on);
	void force_representation(int64_t scav, bool physical);
	PackedStringArray names(const String &table) const;

	scav::Sim &core() { return sim_; }
};

// Conversions shared by the binding files.
inline scav::Vec3 to_core(const Vector3 &v) { return scav::Vec3((float)v.x, (float)v.y, (float)v.z); }
inline Vector3 to_godot(const scav::Vec3 &v) { return Vector3(v.x, v.y, v.z); }
inline std::string to_std(const String &s) { return std::string(s.utf8().get_data()); }

} // namespace godot
