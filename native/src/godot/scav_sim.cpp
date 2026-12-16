// ScavSim: binding, world queries and the per-frame boundary.
#include "scav_sim.h"

#include "core/inventory.h"

#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/utility_functions.hpp>

#include <algorithm>
#include <cmath>

using namespace godot;

// ------------------------------------------------------------------ world queries

bool GodotWorld::ray_clear(const scav::Vec3 &from, const scav::Vec3 &to, uint64_t, uint64_t) {
	if (!space || query.is_null()) return true;
	rays++;
	query->set_from(to_godot(from));
	query->set_to(to_godot(to));
	Dictionary hit = space->intersect_ray(query);
	return hit.is_empty();
}

bool GodotWorld::player_could_see(const scav::Vec3 &pos) {
	if (!camera) return false;
	Vector3 p = to_godot(pos);
	auto visible = [&](Camera3D *view) {
		Vector3 eye = view->get_global_position();
		return eye.distance_to(p) <= view_range && view->is_position_in_frustum(p) && ray_clear(to_core(eye), pos, 0, 0);
	};
	if (visible(camera)) return true;
	for (Camera3D *other : observers) {
		if (visible(other)) return true;
	}
	return false;
}

// ------------------------------------------------------------------ binding

ScavSim::ScavSim() {
	world_.query.instantiate();
	world_.query->set_collision_mask(world_.mask);
	world_.query->set_collide_with_areas(false);
	world_.query->set_hit_back_faces(false);
	sim_.configure(scav::default_config());
	sim_.begin(1);
}

void ScavSim::_bind_methods() {
	ClassDB::bind_method(D_METHOD("set_redline_alert", "hostile"), &ScavSim::set_redline_alert);
	ClassDB::bind_method(D_METHOD("provoke_redline", "id"), &ScavSim::provoke_redline);
	ClassDB::bind_method(D_METHOD("offer_objective", "id", "region", "kind", "duration"), &ScavSim::offer_objective);
	ClassDB::bind_method(D_METHOD("version"), &ScavSim::version);
	ClassDB::bind_method(D_METHOD("default_config"), &ScavSim::default_config);
	ClassDB::bind_method(D_METHOD("configure", "config"), &ScavSim::configure);
	ClassDB::bind_method(D_METHOD("current_config"), &ScavSim::current_config);

	ClassDB::bind_method(D_METHOD("begin", "seed"), &ScavSim::begin);
	ClassDB::bind_method(D_METHOD("add_region", "region"), &ScavSim::add_region);
	ClassDB::bind_method(D_METHOD("add_link", "a", "b", "path"), &ScavSim::add_link);
	ClassDB::bind_method(D_METHOD("finish_regions"), &ScavSim::finish_regions);
	ClassDB::bind_method(D_METHOD("add_loot_target", "pos", "value", "items", "locked", "body", "body_of"), &ScavSim::add_loot_target);
	ClassDB::bind_method(D_METHOD("update_loot_target", "id", "value", "items", "in_use", "exists"), &ScavSim::update_loot_target);
	ClassDB::bind_method(D_METHOD("set_environment", "dark", "fog", "ambient_c"), &ScavSim::set_environment);
	ClassDB::bind_method(D_METHOD("set_frame_ms", "ms"), &ScavSim::set_frame_ms);
	ClassDB::bind_method(D_METHOD("set_sight_mask", "mask"), &ScavSim::set_sight_mask);
	ClassDB::bind_method(D_METHOD("faction_index", "name"), &ScavSim::faction_index);
	ClassDB::bind_method(D_METHOD("faction_name", "index"), &ScavSim::faction_name);
	ClassDB::bind_method(D_METHOD("relation", "a", "b"), &ScavSim::relation);

	ClassDB::bind_method(D_METHOD("spawn", "desc"), &ScavSim::spawn);
	ClassDB::bind_method(D_METHOD("add_actor", "kind", "faction", "body"), &ScavSim::add_actor);
	ClassDB::bind_method(D_METHOD("set_actor", "id", "pos", "vel", "visibility", "alive", "busy", "crouched"), &ScavSim::set_actor);
	ClassDB::bind_method(D_METHOD("remove_actor", "id"), &ScavSim::remove_actor);

	ClassDB::bind_method(D_METHOD("bind_body", "scav", "gen", "body"), &ScavSim::bind_body);
	ClassDB::bind_method(D_METHOD("body_state", "scav", "gen", "pos", "vel", "yaw", "crouched", "indoor"), &ScavSim::body_state);
	ClassDB::bind_method(D_METHOD("body_event", "scav", "gen", "seq", "event", "pos", "aux", "i0", "f0"), &ScavSim::body_event);
	ClassDB::bind_method(D_METHOD("body_damaged", "scav", "gen", "amount", "zone", "attacker", "dir", "attacker_seen"), &ScavSim::body_damaged);
	ClassDB::bind_method(D_METHOD("body_died", "scav", "gen", "killer"), &ScavSim::body_died);
	ClassDB::bind_method(D_METHOD("retire", "scav"), &ScavSim::retire);
	ClassDB::bind_method(D_METHOD("retire_all"), &ScavSim::retire_all);

	ClassDB::bind_method(D_METHOD("set_supplies", "scav", "supplies"), &ScavSim::set_supplies);
	ClassDB::bind_method(D_METHOD("item_effect", "scav", "kind", "heal", "stop_bleed", "energy", "hydration"), &ScavSim::item_effect);
	ClassDB::bind_method(D_METHOD("loot_result", "scav", "target", "moved", "value"), &ScavSim::loot_result);
	ClassDB::bind_method(D_METHOD("corpse_created", "scav", "target"), &ScavSim::corpse_created);
	ClassDB::bind_method(D_METHOD("evaluate_items", "scav", "features"), &ScavSim::evaluate_items);

	ClassDB::bind_method(D_METHOD("sound", "pos", "radius", "kind", "source", "hostile_act"), &ScavSim::sound);
	ClassDB::bind_method(D_METHOD("communicate", "squad_key", "actor", "pos", "age"), &ScavSim::communicate);
	ClassDB::bind_method(D_METHOD("group_intel", "squad_key"), &ScavSim::group_intel);

	ClassDB::bind_method(D_METHOD("tick", "now", "dt", "camera"), &ScavSim::tick);
	ClassDB::bind_method(D_METHOD("tick_squad", "now", "dt", "cameras"), &ScavSim::tick_squad);
	ClassDB::bind_method(D_METHOD("drain_commands"), &ScavSim::drain_commands);
	ClassDB::bind_method(D_METHOD("drain_requests"), &ScavSim::drain_requests);

	ClassDB::bind_method(D_METHOD("record_count"), &ScavSim::record_count);
	ClassDB::bind_method(D_METHOD("living_count"), &ScavSim::living_count);
	ClassDB::bind_method(D_METHOD("is_alive", "scav"), &ScavSim::is_alive);
	ClassDB::bind_method(D_METHOD("generation", "scav"), &ScavSim::generation);
	ClassDB::bind_method(D_METHOD("rep_name", "scav"), &ScavSim::rep_name);
	ClassDB::bind_method(D_METHOD("record_position", "scav"), &ScavSim::record_position);
	ClassDB::bind_method(D_METHOD("record_health", "scav"), &ScavSim::record_health);
	ClassDB::bind_method(D_METHOD("squad_of", "scav"), &ScavSim::squad_of);
	ClassDB::bind_method(D_METHOD("faction_of", "scav"), &ScavSim::faction_of);
	ClassDB::bind_method(D_METHOD("coat_of", "scav"), &ScavSim::coat_of);
	ClassDB::bind_method(D_METHOD("label_of", "scav"), &ScavSim::label_of);
	ClassDB::bind_method(D_METHOD("personality", "scav"), &ScavSim::personality);
	ClassDB::bind_method(D_METHOD("capability", "scav", "moving"), &ScavSim::capability);

	ClassDB::bind_method(D_METHOD("list_records"), &ScavSim::list_records);
	ClassDB::bind_method(D_METHOD("inspect", "scav"), &ScavSim::inspect);
	ClassDB::bind_method(D_METHOD("score_breakdown", "scav", "action"), &ScavSim::score_breakdown);
	ClassDB::bind_method(D_METHOD("list_groups"), &ScavSim::list_groups);
	ClassDB::bind_method(D_METHOD("region_graph"), &ScavSim::region_graph);
	ClassDB::bind_method(D_METHOD("metrics"), &ScavSim::metrics);
	ClassDB::bind_method(D_METHOD("trace", "scav", "max_entries"), &ScavSim::trace);
	ClassDB::bind_method(D_METHOD("set_inspected", "scav"), &ScavSim::set_inspected);
	ClassDB::bind_method(D_METHOD("set_frozen", "frozen"), &ScavSim::set_frozen);
	ClassDB::bind_method(D_METHOD("set_trace_enabled", "on"), &ScavSim::set_trace_enabled);
	ClassDB::bind_method(D_METHOD("force_representation", "scav", "physical"), &ScavSim::force_representation);
	ClassDB::bind_method(D_METHOD("names", "table"), &ScavSim::names);
}

String ScavSim::version() const {
#ifdef SCAV_RELEASE
	return "lasthaul_scav 1.0 release";
#else
	return "lasthaul_scav 1.0 debug";
#endif
}

// ------------------------------------------------------------------ raid and world

void ScavSim::begin(int64_t seed) { sim_.begin((uint64_t)seed); }

static scav::RegionKind region_kind(const String &s) {
	std::string k = to_std(s);
	for (int i = 0; i < (int)scav::RegionKind::COUNT; i++)
		if (k == scav::REGION_KIND_NAMES[i]) return (scav::RegionKind)i;
	return scav::RegionKind::OUTDOOR;
}

int64_t ScavSim::add_region(const Dictionary &d) {
	scav::Region r;
	r.name = to_std(d.get("name", ""));
	r.center = to_core(d.get("center", Vector3()));
	r.radius = (float)(double)d.get("radius", 20.0);
	r.kind = region_kind(d.get("kind", "outdoor"));
	r.indoor = (bool)d.get("indoor", false);
	r.shelter = (bool)d.get("shelter", false);
	r.insertion = (bool)d.get("insertion", false);
	r.authored = (bool)d.get("authored", false);
	r.danger = (float)(double)d.get("danger", 0.0);
	r.temp_c = (float)(double)d.get("temp_c", 15.0);
	return (int64_t)sim_.add_region(r);
}

int64_t ScavSim::add_link(int64_t a, int64_t b, const PackedVector3Array &path) {
	std::vector<scav::Vec3> p;
	p.reserve(path.size());
	for (int64_t i = 0; i < path.size(); i++) p.push_back(to_core(path[i]));
	uint32_t li = sim_.add_link((uint32_t)a, (uint32_t)b, p);
	return li == scav::NO_INDEX ? -1 : (int64_t)li;
}

static PackedStringArray to_packed(const std::vector<std::string> &v) {
	PackedStringArray out;
	for (const std::string &s : v) out.push_back(String::utf8(s.c_str()));
	return out;
}

PackedStringArray ScavSim::finish_regions() { return to_packed(sim_.finish_regions()); }

int64_t ScavSim::add_loot_target(const Vector3 &pos, double value, int64_t items, bool locked, bool body, int64_t body_of) {
	return (int64_t)sim_.add_loot_target(to_core(pos), (float)value, (int)items, locked, body, (scav::Id)body_of);
}

void ScavSim::update_loot_target(int64_t id, double value, int64_t items, bool in_use, bool exists) {
	sim_.update_loot_target((uint32_t)id, (float)value, (int)items, in_use, exists);
}

void ScavSim::set_environment(bool dark, bool fog, double ambient_c) {
	sim_.st.dark = dark;
	sim_.st.fog = fog;
	sim_.st.ambient_c = (float)ambient_c;
}

void ScavSim::set_frame_ms(double ms) { sim_.st.frame_ms = ms; }

void ScavSim::set_sight_mask(int64_t mask) {
	world_.mask = (uint32_t)mask;
	world_.query->set_collision_mask((uint32_t)mask);
}

void ScavSim::set_redline_alert(bool hostile) {
	sim_.st.redline_alert = hostile;
}

void ScavSim::provoke_redline(int64_t id) {
	scav::Actor *a = sim_.st.actor((scav::Id)id);
	if (a && a->kind == scav::ActorKind::PLAYER) a->provoked_redline = true;
}

bool ScavSim::offer_objective(int64_t id, int64_t region, const String &kind, double duration) {
	auto &s = sim_.st;
	auto *r = s.rec(id);
	if (!r || !r->alive || r->group >= s.groups.size() || region < 0 || region >= (int64_t)s.regions.size()) return false;
	auto &g = s.groups[r->group];
	g.opportunity = (uint32_t)region;
	g.opportunity_until = s.now + duration;
	g.opportunity_type = kind == "shelter" ? scav::ObjType::SHELTER :
			kind == "resupply" ? scav::ObjType::RESUPPLY : scav::ObjType::INSPECT;
	g.next_objective = s.now;
	return true;
}

int64_t ScavSim::faction_index(const String &name) {
	std::string n = to_std(name);
	int i = sim_.st.cfg.factions.index(n);
	if (i < 0) i = sim_.st.cfg.factions.add(n);
	return i;
}

String ScavSim::faction_name(int64_t index) const {
	const auto &names = sim_.st.cfg.factions.names;
	if (index == scav::FACTION_PLAYER) return "player";
	return index >= 0 && index < (int64_t)names.size() ? String::utf8(names[index].c_str()) : String();
}

int64_t ScavSim::relation(const String &a, const String &b) const {
	int ia = a == "player" ? scav::FACTION_PLAYER : sim_.st.cfg.factions.index(to_std(a));
	int ib = b == "player" ? scav::FACTION_PLAYER : sim_.st.cfg.factions.index(to_std(b));
	if ((ia < 0 && ia != scav::FACTION_PLAYER) || (ib < 0 && ib != scav::FACTION_PLAYER)) return -1;
	return sim_.st.relation(ia, ib);
}

// ------------------------------------------------------------------ population

int64_t ScavSim::spawn(const Dictionary &d) {
	scav::SpawnDesc s;
	s.pos = to_core(d.get("pos", Vector3()));
	s.yaw = (float)(double)d.get("yaw", 0.0);
	s.squad_key = to_std(d.get("squad", ""));
	s.faction = to_std(d.get("faction", "scavenger"));
	s.coat = to_std(d.get("coat", ""));
	s.label = to_std(d.get("label", ""));
	s.max_hp = (float)(double)d.get("max_hp", 100.0);
	s.arrival = (bool)d.get("arrival", false);
	PackedVector3Array patrol = d.get("patrol", PackedVector3Array());
	for (int64_t i = 0; i < patrol.size(); i++) s.patrol.push_back(to_core(patrol[i]));
	return (int64_t)sim_.spawn(s);
}

int64_t ScavSim::add_actor(int64_t kind, const String &faction, int64_t body) {
	scav::ActorKind k = (scav::ActorKind)std::max<int64_t>(0, std::min<int64_t>(4, kind));
	int f = k == scav::ActorKind::PLAYER ? scav::FACTION_PLAYER : (int)faction_index(faction);
	return (int64_t)sim_.add_actor(k, f, (uint64_t)body);
}

void ScavSim::set_actor(int64_t id, const Vector3 &pos, const Vector3 &vel, double visibility, bool alive, bool busy, bool crouched) {
	scav::Actor *a = sim_.st.actor((scav::Id)id);
	if (!a) return;
	a->pos = to_core(pos);
	a->vel = to_core(vel);
	a->visibility = (float)visibility;
	a->alive = alive;
	a->busy = busy;
	a->crouched = crouched;
}

void ScavSim::remove_actor(int64_t id) { sim_.remove_actor((scav::Id)id); }

// ------------------------------------------------------------------ bodies

void ScavSim::bind_body(int64_t scav, int64_t gen, int64_t body) { sim_.bind_body((scav::Id)scav, (uint32_t)gen, (uint64_t)body); }

bool ScavSim::body_state(int64_t scav, int64_t gen, const Vector3 &pos, const Vector3 &vel, double yaw, bool crouched, bool indoor) {
	bool ok = sim_.body_state((scav::Id)scav, (uint32_t)gen, to_core(pos), to_core(vel), (float)yaw, crouched);
	if (ok) sim_.st.rec((scav::Id)scav)->indoor = indoor;
	return ok;
}

bool ScavSim::body_event(int64_t scav, int64_t gen, int64_t seq, int64_t event, const Vector3 &pos, const Vector3 &aux, int64_t i0, double f0) {
	if (event < 0 || event >= (int64_t)scav::BodyEvent::COUNT) return false;
	return sim_.body_event((scav::Id)scav, (uint32_t)gen, (uint32_t)seq, (scav::BodyEvent)event, to_core(pos), to_core(aux), (int)i0, (float)f0);
}

bool ScavSim::body_damaged(int64_t scav, int64_t gen, double amount, int64_t zone, int64_t attacker, const Vector3 &dir, bool attacker_seen) {
	return sim_.body_damaged((scav::Id)scav, (uint32_t)gen, (float)amount, (int)zone, (scav::Id)attacker, to_core(dir), attacker_seen);
}

bool ScavSim::body_died(int64_t scav, int64_t gen, int64_t killer) { return sim_.body_died((scav::Id)scav, (uint32_t)gen, (scav::Id)killer); }

void ScavSim::retire(int64_t scav) { sim_.retire((scav::Id)scav); }

void ScavSim::retire_all() { sim_.retire_all(); }

// ------------------------------------------------------------------ inventory

void ScavSim::set_supplies(int64_t scav, const Dictionary &d) {
	const scav::ScavRecord *r = sim_.st.rec((scav::Id)scav);
	if (!r) return;
	scav::Supplies s = r->sup;
	s.has_weapon = (bool)d.get("has_weapon", s.has_weapon);
	s.weapon_auto = (bool)d.get("weapon_auto", s.weapon_auto);
	s.mag = (int)(int64_t)d.get("mag", s.mag);
	s.mag_cap = (int)(int64_t)d.get("mag_cap", s.mag_cap);
	s.reserve = (int)(int64_t)d.get("reserve", s.reserve);
	s.meds = (int)(int64_t)d.get("meds", s.meds);
	s.bandages = (int)(int64_t)d.get("bandages", s.bandages);
	s.food = (int)(int64_t)d.get("food", s.food);
	s.water = (int)(int64_t)d.get("water", s.water);
	s.free_cells = (int)(int64_t)d.get("free_cells", s.free_cells);
	s.total_cells = (int)(int64_t)d.get("total_cells", s.total_cells);
	s.value = (int)(int64_t)d.get("value", s.value);
	s.weapon_cond = (float)(double)d.get("weapon_cond", s.weapon_cond);
	s.weapon_damage = (float)(double)d.get("weapon_damage", s.weapon_damage);
	s.weapon_rpm = (float)(double)d.get("weapon_rpm", s.weapon_rpm);
	s.weapon_score = (float)(double)d.get("weapon_score", s.weapon_score);
	s.alt_weapon_score = (float)(double)d.get("alt_weapon_score", s.alt_weapon_score);
	s.armor = (float)(double)d.get("armor", s.armor);
	s.helmet = (float)(double)d.get("helmet", s.helmet);
	sim_.set_supplies((scav::Id)scav, s);
}

void ScavSim::item_effect(int64_t scav, int64_t kind, double heal, bool stop_bleed, double energy, double hydration) {
	sim_.item_effect((scav::Id)scav, (int)kind, (float)heal, stop_bleed, (float)energy, (float)hydration);
}

void ScavSim::loot_result(int64_t scav, int64_t target, int64_t moved, double value) { sim_.loot_result((scav::Id)scav, (uint32_t)target, (int)moved, (float)value); }

void ScavSim::corpse_created(int64_t scav, int64_t target) { sim_.corpse_created((scav::Id)scav, (uint32_t)target); }

PackedFloat32Array ScavSim::evaluate_items(int64_t scav, const PackedFloat32Array &features) const {
	PackedFloat32Array out;
	const scav::ScavRecord *r = sim_.st.rec((scav::Id)scav);
	if (!r) return out;
	const int64_t n = features.size() / scav::F_COUNT_;
	out.resize(n);
	float f[scav::F_COUNT_];
	for (int64_t i = 0; i < n; i++) {
		for (int k = 0; k < scav::F_COUNT_; k++) f[k] = features[i * scav::F_COUNT_ + k];
		out.set(i, sim_.inventory.desirability(sim_.st, *r, f));
	}
	return out;
}

// ------------------------------------------------------------------ stimuli

void ScavSim::sound(const Vector3 &pos, double radius, int64_t kind, int64_t source, bool hostile_act) {
	sim_.sound(to_core(pos), (float)radius, (int)kind, (scav::Id)source, hostile_act);
}

void ScavSim::communicate(const String &squad_key, int64_t actor, const Vector3 &pos, double age) {
	sim_.communicate(to_std(squad_key), (scav::Id)actor, to_core(pos), age);
}

// What a group knows, for outside listeners (a boss reading its security squads' reports).
Array ScavSim::group_intel(const String &squad_key) const {
	Array out;
	auto it = sim_.st.group_by_key.find(to_std(squad_key));
	if (it == sim_.st.group_by_key.end()) return out;
	const scav::ThreatMemory &m = sim_.st.groups[it->second].intel;
	for (int i = 0; i < m.count; i++) {
		const scav::ThreatRecord &t = m.r[i];
		Dictionary d;
		d["actor"] = (int64_t)t.target;
		d["candidate"] = (int64_t)t.candidate;
		d["pos"] = to_godot(t.pos);
		d["confidence"] = t.confidence;
		d["identified"] = t.ident;
		d["time"] = t.time;
		d["last_visual"] = t.last_visual;
		d["evidence"] = (int64_t)t.evidence;
		d["source"] = (int64_t)t.source;
		d["informant"] = (int64_t)t.informant;
		out.push_back(d);
	}
	return out;
}

// ------------------------------------------------------------------ frame

void ScavSim::tick_squad(double now, double dt, const Array &cameras) {
	Camera3D *first = nullptr;
	for (int i = 0; i < cameras.size() && i < 6; ++i) {
		Object *object = cameras[i];
		Camera3D *view = Object::cast_to<Camera3D>(object);
		if (!view || !view->is_inside_tree()) continue;
		if (!first) first = view;
		else world_.observers.push_back(view);
	}
	tick(now, dt, first);
	world_.observers.clear();
}

void ScavSim::tick(double now, double dt, Object *camera_obj) {
	world_.camera = Object::cast_to<Camera3D>(camera_obj);
	world_.space = nullptr;
	if (world_.camera && world_.camera->is_inside_tree()) {
		Ref<World3D> w = world_.camera->get_world_3d();
		if (w.is_valid()) world_.space = w->get_direct_space_state();
	}
	world_.rays = 0;
	sim_.tick(now, (float)dt, world_);
	world_.camera = nullptr;
	world_.space = nullptr;
}

Array ScavSim::drain_commands() {
	Array out;
	for (const scav::Command &c : sim_.st.commands) {
		Dictionary d;
		d["scav"] = (int64_t)c.scav;
		d["gen"] = (int64_t)c.gen;
		d["seq"] = (int64_t)c.seq;
		d["type"] = (int64_t)c.type;
		d["pos"] = to_godot(c.pos);
		d["aux"] = to_godot(c.aux);
		d["target"] = (int64_t)c.target;
		d["key"] = (int64_t)c.key;
		PackedFloat32Array f;
		f.resize(6);
		for (int i = 0; i < 6; i++) f.set(i, c.f[i]);
		d["f"] = f;
		d["i0"] = (int64_t)c.i0;
		out.push_back(d);
	}
	sim_.st.commands.clear();
	return out;
}

Array ScavSim::drain_requests() {
	Array out;
	for (const scav::Request &q : sim_.st.requests) {
		Dictionary d;
		d["type"] = (int64_t)q.type;
		d["scav"] = (int64_t)q.scav;
		d["gen"] = (int64_t)q.gen;
		d["pos"] = to_godot(q.pos);
		d["key"] = (int64_t)q.key;
		d["i0"] = (int64_t)q.i0;
		d["f0"] = q.f0;
		d["f1"] = q.f1;
		out.push_back(d);
	}
	sim_.st.requests.clear();
	return out;
}

// ------------------------------------------------------------------ record access

int64_t ScavSim::record_count() const { return (int64_t)sim_.st.records.size(); }
int64_t ScavSim::living_count() const { return (int64_t)sim_.registry.living(sim_.st); }

bool ScavSim::is_alive(int64_t scav) const {
	const scav::ScavRecord *r = sim_.st.rec((scav::Id)scav);
	return r && r->alive;
}

int64_t ScavSim::generation(int64_t scav) const {
	const scav::ScavRecord *r = sim_.st.rec((scav::Id)scav);
	return r ? (int64_t)r->generation : -1;
}

String ScavSim::rep_name(int64_t scav) const {
	const scav::ScavRecord *r = sim_.st.rec((scav::Id)scav);
	return r ? String(scav::REP_NAMES[(int)r->rep]) : String();
}

Vector3 ScavSim::record_position(int64_t scav) const {
	const scav::ScavRecord *r = sim_.st.rec((scav::Id)scav);
	return r ? to_godot(r->pos) : Vector3();
}

double ScavSim::record_health(int64_t scav) const {
	const scav::ScavRecord *r = sim_.st.rec((scav::Id)scav);
	return r ? r->hp : 0.0;
}

String ScavSim::squad_of(int64_t scav) const {
	const scav::ScavRecord *r = sim_.st.rec((scav::Id)scav);
	if (!r || r->group >= sim_.st.groups.size()) return String();
	return String::utf8(sim_.st.groups[r->group].key.c_str());
}

String ScavSim::faction_of(int64_t scav) const {
	const scav::ScavRecord *r = sim_.st.rec((scav::Id)scav);
	return r ? faction_name(r->faction) : String();
}

String ScavSim::coat_of(int64_t scav) const {
	const scav::ScavRecord *r = sim_.st.rec((scav::Id)scav);
	return r ? String::utf8(r->coat.c_str()) : String();
}

String ScavSim::label_of(int64_t scav) const {
	const scav::ScavRecord *r = sim_.st.rec((scav::Id)scav);
	return r ? String::utf8(r->label.c_str()) : String();
}

Dictionary ScavSim::personality(int64_t scav) const {
	Dictionary d;
	const scav::ScavRecord *r = sim_.st.rec((scav::Id)scav);
	if (!r) return d;
	for (int m = 0; m < scav::MOD_COUNT; m++) d[scav::MOD_NAMES[m]] = r->pers.v[m];
	return d;
}

Dictionary ScavSim::capability(int64_t scav, bool moving) const {
	Dictionary d;
	const scav::ScavRecord *r = sim_.st.rec((scav::Id)scav);
	if (!r) return d;
	scav::CapabilityInputs in;
	in.stress = r->psych.v[scav::STRESS] * 0.01f;
	in.fear = r->psych.v[scav::FEAR] * 0.01f;
	in.confidence = r->psych.v[scav::CONFIDENCE] * 0.01f;
	in.fatigue = r->psych.v[scav::FATIGUE] * 0.01f;
	in.head_injury = r->inj.head;
	in.torso_injury = r->inj.torso;
	in.leg_injury = r->inj.legs;
	in.moving = moving;
	scav::Capability c = scav::derive_capability(r->pers, in);
	d["aim_sigma_deg"] = c.aim_sigma_deg;
	d["reaction_s"] = c.reaction_s;
	d["recoil_control"] = c.recoil_control;
	d["head_share"] = c.head_share;
	d["vision_mult"] = c.vision_mult;
	d["hearing_mult"] = c.hearing_mult;
	d["move_mult"] = c.move_mult;
	d["burst_pause_s"] = c.burst_pause_s;
	return d;
}
