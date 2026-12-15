// ScavSim configuration: every tunable of scav::SimConfig as a nested Dictionary, the format
// the data resources (data/scav_ai/*.tres via ScavAIConfig) produce. Unknown keys are reported,
// never silently ignored; missing keys keep the factory value.
#include "scav_sim.h"

#include <cmath>

using namespace godot;
using namespace scav;

namespace {

struct Reader {
	PackedStringArray &issues;
	String where;
	void unknown(const Dictionary &d, const char *const *known, int n) {
		Array keys = d.keys();
		for (int64_t i = 0; i < keys.size(); i++) {
			String k = keys[i];
			bool ok = false;
			for (int j = 0; j < n && !ok; j++) ok = k == known[j];
			if (!ok) issues.push_back(where + ": unknown key '" + k + "'");
		}
	}
	void f(const Dictionary &d, const char *key, float &out) {
		if (!d.has(key)) return;
		Variant v = d[key];
		if (v.get_type() != Variant::FLOAT && v.get_type() != Variant::INT) {
			issues.push_back(where + "." + key + " must be a number");
			return;
		}
		double x = v;
		if (!std::isfinite(x)) {
			issues.push_back(where + "." + key + " is not finite");
			return;
		}
		out = (float)x;
	}
	void i(const Dictionary &d, const char *key, int &out) {
		if (!d.has(key)) return;
		Variant v = d[key];
		if (v.get_type() != Variant::FLOAT && v.get_type() != Variant::INT) {
			issues.push_back(where + "." + key + " must be a number");
			return;
		}
		out = (int)(int64_t)v;
	}
	void b(const Dictionary &d, const char *key, bool &out) {
		if (d.has(key)) out = (bool)d[key];
	}
	// A per-name table: {name: value} for each of n names.
	void table(const Dictionary &d, const char *key, float *out, const char *const *names, int n) {
		if (!d.has(key)) return;
		Dictionary t = d[key];
		for (int k = 0; k < n; k++) f(t, names[k], out[k]);
		String saved = where;
		where = where + "." + key;
		unknown(t, names, n);
		where = saved;
	}
};

template <typename T>
Dictionary table_dict(const T *v, const char *const *names, int n) {
	Dictionary d;
	for (int k = 0; k < n; k++) d[names[k]] = v[k];
	return d;
}

int name_index(const String &s, const char *const *names, int n) {
	std::string k = to_std(s);
	for (int i = 0; i < n; i++)
		if (k == names[i]) return i;
	return -1;
}

const char *const SECTIONS[] = {"schema", "personality", "psych", "perception", "scheduler", "lod", "utility", "groups", "world", "factions", "actions", "debug"};
const char *const K_PERS[] = {"concentration"};
const char *const K_PSYCH[] = {"thresholds", "hysteresis", "recovery", "impulse", "fatigue_exert", "fatigue_walk", "fatigue_rest", "isolation"};
const char *const K_PERC[] = {"vision_range", "fov_half_deg", "peripheral_m", "visual_rate", "glimpse", "hearing_scale", "contact_s", "memory_decay", "uncertainty_growth", "expire_confidence", "max_candidates", "ray_budget", "dark_mult", "fog_mult"};
const char *const K_SCHED[] = {"decide_min", "decide_max", "perceive", "budget_ms", "budget_floor_ms", "budget_ceiling_ms", "adaptive", "abstract_catchup_s", "starve_factor"};
const char *const K_LOD[] = {"activate_m", "deactivate_m", "near_m", "combat_keep_m", "min_residency_s", "calm_s", "interval_s", "max_activations", "force_m", "bind_timeout_s"};
const char *const K_UTIL[] = {"variation", "window_s", "switch_margin", "commit_margin", "emergency_threshold", "discipline_commit"};
const char *const K_GROUP[] = {"leader_weights", "incumbent_bonus", "regroup_m", "separation_m", "objective_s", "abandon_s", "assist_m", "max_size"};
const char *const K_LEADER[] = {"discipline", "combat_judgment", "bravery", "loyalty", "independence"};
const char *const K_WORLD[] = {"walk_speed", "encounter_rate", "encounter_round_s", "encounter_max_s", "loot_s", "hunger_s", "thirst_s", "cold_c", "bleed_hp_s", "shelter_warm_c", "arrivals_max", "arrival_cooldown_s", "arrival_min_player_m", "arrival_start_s"};
const char *const K_FACTION[] = {"names", "relations"};
const char *const K_ACTION[] = {"family", "base", "considerations", "commit_s", "max_s", "fail_cooldown_s", "fail_penalty", "done_cooldown_s", "interrupt", "emergency", "abstract_ok"};
const char *const K_CONS[] = {"input", "curve", "a", "b", "weight"};
const char *const BAND_KEYS[] = {"uneasy", "stressed", "panicked", "breaking"};
const char *const INTERRUPT_NAMES[] = {"any", "emergency_only"};

#define N(arr) (int)(sizeof(arr) / sizeof(arr[0]))

} // namespace

Dictionary ScavSim::config_to_dict(const SimConfig &c) {
	Dictionary out;
	out["schema"] = c.schema;
	out["debug"] = c.debug;
	{
		Dictionary d;
		d["concentration"] = c.personality.concentration;
		out["personality"] = d;
	}
	{
		Dictionary d;
		d["thresholds"] = table_dict(c.psych.thresholds, BAND_KEYS, 4);
		d["hysteresis"] = c.psych.hysteresis;
		d["recovery"] = table_dict(c.psych.recovery, PSY_NAMES, PSY_COUNT);
		d["impulse"] = table_dict(c.psych.impulse, PSYEVENT_NAMES, (int)PsyEvent::COUNT);
		d["fatigue_exert"] = c.psych.fatigue_exert;
		d["fatigue_walk"] = c.psych.fatigue_walk;
		d["fatigue_rest"] = c.psych.fatigue_rest;
		d["isolation"] = c.psych.isolation;
		out["psych"] = d;
	}
	{
		const PerceptionConfig &p = c.perception;
		Dictionary d;
		d["vision_range"] = p.vision_range;
		d["fov_half_deg"] = p.fov_half_deg;
		d["peripheral_m"] = p.peripheral_m;
		d["visual_rate"] = p.visual_rate;
		d["glimpse"] = p.glimpse;
		d["hearing_scale"] = p.hearing_scale;
		d["contact_s"] = p.contact_s;
		d["memory_decay"] = p.memory_decay;
		d["uncertainty_growth"] = p.uncertainty_growth;
		d["expire_confidence"] = p.expire_confidence;
		d["max_candidates"] = p.max_candidates;
		d["ray_budget"] = p.ray_budget;
		d["dark_mult"] = p.dark_mult;
		d["fog_mult"] = p.fog_mult;
		out["perception"] = d;
	}
	{
		const SchedulerConfig &s = c.scheduler;
		Dictionary d;
		d["decide_min"] = table_dict(s.decide_min, TIER_NAMES, (int)Tier::COUNT);
		d["decide_max"] = table_dict(s.decide_max, TIER_NAMES, (int)Tier::COUNT);
		d["perceive"] = table_dict(s.perceive, TIER_NAMES, (int)Tier::COUNT);
		d["budget_ms"] = s.budget_ms;
		d["budget_floor_ms"] = s.budget_floor_ms;
		d["budget_ceiling_ms"] = s.budget_ceiling_ms;
		d["adaptive"] = s.adaptive;
		d["abstract_catchup_s"] = s.abstract_catchup_s;
		d["starve_factor"] = s.starve_factor;
		out["scheduler"] = d;
	}
	{
		const LodConfig &l = c.lod;
		Dictionary d;
		d["activate_m"] = l.activate_m;
		d["deactivate_m"] = l.deactivate_m;
		d["near_m"] = l.near_m;
		d["combat_keep_m"] = l.combat_keep_m;
		d["min_residency_s"] = l.min_residency_s;
		d["calm_s"] = l.calm_s;
		d["interval_s"] = l.interval_s;
		d["max_activations"] = l.max_activations;
		d["force_m"] = l.force_m;
		d["bind_timeout_s"] = l.bind_timeout_s;
		out["lod"] = d;
	}
	{
		const UtilityConfig &u = c.utility;
		Dictionary d;
		d["variation"] = u.variation;
		d["window_s"] = u.window_s;
		d["switch_margin"] = u.switch_margin;
		d["commit_margin"] = u.commit_margin;
		d["emergency_threshold"] = u.emergency_threshold;
		d["discipline_commit"] = u.discipline_commit;
		out["utility"] = d;
	}
	{
		const GroupConfig &g = c.groups;
		Dictionary d;
		d["leader_weights"] = table_dict(g.leader_w, K_LEADER, 5);
		d["incumbent_bonus"] = g.incumbent_bonus;
		d["regroup_m"] = g.regroup_m;
		d["separation_m"] = g.separation_m;
		d["objective_s"] = g.objective_s;
		d["abandon_s"] = g.abandon_s;
		d["assist_m"] = g.assist_m;
		d["max_size"] = g.max_size;
		out["groups"] = d;
	}
	{
		const WorldSimConfig &w = c.world;
		Dictionary d;
		d["walk_speed"] = w.walk_speed;
		d["encounter_rate"] = w.encounter_rate;
		d["encounter_round_s"] = w.encounter_round_s;
		d["encounter_max_s"] = w.encounter_max_s;
		d["loot_s"] = w.loot_s;
		d["hunger_s"] = w.hunger_s;
		d["thirst_s"] = w.thirst_s;
		d["cold_c"] = w.cold_c;
		d["bleed_hp_s"] = w.bleed_hp_s;
		d["shelter_warm_c"] = w.shelter_warm_c;
		d["arrivals_max"] = w.arrivals_max;
		d["arrival_cooldown_s"] = w.arrival_cooldown_s;
		d["arrival_min_player_m"] = w.arrival_min_player_m;
		d["arrival_start_s"] = w.arrival_start_s;
		out["world"] = d;
	}
	{
		Dictionary d;
		PackedStringArray names;
		for (const std::string &n : c.factions.names) names.push_back(String::utf8(n.c_str()));
		d["names"] = names;
		Array rel;
		int n = (int)c.factions.names.size();
		for (int a = 0; a < n; a++) {
			Array row;
			for (int b = 0; b < n; b++) row.push_back((int64_t)c.factions.get(a, b));
			rel.push_back(row);
		}
		d["relations"] = rel;
		out["factions"] = d;
	}
	{
		Dictionary acts;
		for (int a = 0; a < A_COUNT; a++) {
			const ActionDef &ad = c.actions[a];
			Dictionary d;
			d["family"] = FAMILY_NAMES[(int)ad.family];
			d["base"] = ad.base;
			Array cons;
			for (const Consideration &k : ad.cons) {
				Dictionary cd;
				cd["input"] = input_name(k.input);
				cd["curve"] = CURVE_NAMES[(int)k.curve];
				cd["a"] = k.a;
				cd["b"] = k.b;
				cd["weight"] = k.weight;
				cons.push_back(cd);
			}
			d["considerations"] = cons;
			d["commit_s"] = ad.commit_s;
			d["max_s"] = ad.max_s;
			d["fail_cooldown_s"] = ad.fail_cooldown_s;
			d["fail_penalty"] = ad.fail_penalty;
			d["done_cooldown_s"] = ad.done_cooldown_s;
			d["interrupt"] = INTERRUPT_NAMES[(int)ad.interrupt];
			d["emergency"] = ad.emergency;
			d["abstract_ok"] = ad.abstract_ok;
			acts[ACTION_NAMES[a]] = d;
		}
		out["actions"] = acts;
	}
	return out;
}

SimConfig ScavSim::config_from_dict(const Dictionary &in, PackedStringArray &issues) {
	SimConfig c = scav::default_config();
	Reader r{issues, "config"};
	r.unknown(in, SECTIONS, N(SECTIONS));
	r.i(in, "schema", c.schema);
	if (c.schema != 1) issues.push_back("config.schema " + String::num_int64(c.schema) + " is not supported (expected 1)");
	r.b(in, "debug", c.debug);
	if (in.has("personality")) {
		Dictionary d = in["personality"];
		r.where = "personality";
		r.unknown(d, K_PERS, N(K_PERS));
		r.f(d, "concentration", c.personality.concentration);
	}
	if (in.has("psych")) {
		Dictionary d = in["psych"];
		r.where = "psych";
		r.unknown(d, K_PSYCH, N(K_PSYCH));
		r.table(d, "thresholds", c.psych.thresholds, BAND_KEYS, 4);
		r.f(d, "hysteresis", c.psych.hysteresis);
		r.table(d, "recovery", c.psych.recovery, PSY_NAMES, PSY_COUNT);
		r.table(d, "impulse", c.psych.impulse, PSYEVENT_NAMES, (int)PsyEvent::COUNT);
		r.f(d, "fatigue_exert", c.psych.fatigue_exert);
		r.f(d, "fatigue_walk", c.psych.fatigue_walk);
		r.f(d, "fatigue_rest", c.psych.fatigue_rest);
		r.f(d, "isolation", c.psych.isolation);
	}
	if (in.has("perception")) {
		Dictionary d = in["perception"];
		PerceptionConfig &p = c.perception;
		r.where = "perception";
		r.unknown(d, K_PERC, N(K_PERC));
		r.f(d, "vision_range", p.vision_range);
		r.f(d, "fov_half_deg", p.fov_half_deg);
		r.f(d, "peripheral_m", p.peripheral_m);
		r.f(d, "visual_rate", p.visual_rate);
		r.f(d, "glimpse", p.glimpse);
		r.f(d, "hearing_scale", p.hearing_scale);
		r.f(d, "contact_s", p.contact_s);
		r.f(d, "memory_decay", p.memory_decay);
		r.f(d, "uncertainty_growth", p.uncertainty_growth);
		r.f(d, "expire_confidence", p.expire_confidence);
		r.i(d, "max_candidates", p.max_candidates);
		r.i(d, "ray_budget", p.ray_budget);
		r.f(d, "dark_mult", p.dark_mult);
		r.f(d, "fog_mult", p.fog_mult);
	}
	if (in.has("scheduler")) {
		Dictionary d = in["scheduler"];
		SchedulerConfig &s = c.scheduler;
		r.where = "scheduler";
		r.unknown(d, K_SCHED, N(K_SCHED));
		r.table(d, "decide_min", s.decide_min, TIER_NAMES, (int)Tier::COUNT);
		r.table(d, "decide_max", s.decide_max, TIER_NAMES, (int)Tier::COUNT);
		r.table(d, "perceive", s.perceive, TIER_NAMES, (int)Tier::COUNT);
		r.f(d, "budget_ms", s.budget_ms);
		r.f(d, "budget_floor_ms", s.budget_floor_ms);
		r.f(d, "budget_ceiling_ms", s.budget_ceiling_ms);
		r.b(d, "adaptive", s.adaptive);
		r.f(d, "abstract_catchup_s", s.abstract_catchup_s);
		r.f(d, "starve_factor", s.starve_factor);
	}
	if (in.has("lod")) {
		Dictionary d = in["lod"];
		LodConfig &l = c.lod;
		r.where = "lod";
		r.unknown(d, K_LOD, N(K_LOD));
		r.f(d, "activate_m", l.activate_m);
		r.f(d, "deactivate_m", l.deactivate_m);
		r.f(d, "near_m", l.near_m);
		r.f(d, "combat_keep_m", l.combat_keep_m);
		r.f(d, "min_residency_s", l.min_residency_s);
		r.f(d, "calm_s", l.calm_s);
		r.f(d, "interval_s", l.interval_s);
		r.i(d, "max_activations", l.max_activations);
		r.f(d, "force_m", l.force_m);
		r.f(d, "bind_timeout_s", l.bind_timeout_s);
	}
	if (in.has("utility")) {
		Dictionary d = in["utility"];
		UtilityConfig &u = c.utility;
		r.where = "utility";
		r.unknown(d, K_UTIL, N(K_UTIL));
		r.f(d, "variation", u.variation);
		r.f(d, "window_s", u.window_s);
		r.f(d, "switch_margin", u.switch_margin);
		r.f(d, "commit_margin", u.commit_margin);
		r.f(d, "emergency_threshold", u.emergency_threshold);
		r.f(d, "discipline_commit", u.discipline_commit);
	}
	if (in.has("groups")) {
		Dictionary d = in["groups"];
		GroupConfig &g = c.groups;
		r.where = "groups";
		r.unknown(d, K_GROUP, N(K_GROUP));
		r.table(d, "leader_weights", g.leader_w, K_LEADER, 5);
		r.f(d, "incumbent_bonus", g.incumbent_bonus);
		r.f(d, "regroup_m", g.regroup_m);
		r.f(d, "separation_m", g.separation_m);
		r.f(d, "objective_s", g.objective_s);
		r.f(d, "abandon_s", g.abandon_s);
		r.f(d, "assist_m", g.assist_m);
		r.i(d, "max_size", g.max_size);
	}
	if (in.has("world")) {
		Dictionary d = in["world"];
		WorldSimConfig &w = c.world;
		r.where = "world";
		r.unknown(d, K_WORLD, N(K_WORLD));
		r.f(d, "walk_speed", w.walk_speed);
		r.f(d, "encounter_rate", w.encounter_rate);
		r.f(d, "encounter_round_s", w.encounter_round_s);
		r.f(d, "encounter_max_s", w.encounter_max_s);
		r.f(d, "loot_s", w.loot_s);
		r.f(d, "hunger_s", w.hunger_s);
		r.f(d, "thirst_s", w.thirst_s);
		r.f(d, "cold_c", w.cold_c);
		r.f(d, "bleed_hp_s", w.bleed_hp_s);
		r.f(d, "shelter_warm_c", w.shelter_warm_c);
		r.i(d, "arrivals_max", w.arrivals_max);
		r.f(d, "arrival_cooldown_s", w.arrival_cooldown_s);
		r.f(d, "arrival_min_player_m", w.arrival_min_player_m);
		r.f(d, "arrival_start_s", w.arrival_start_s);
	}
	if (in.has("factions")) {
		Dictionary d = in["factions"];
		r.where = "factions";
		r.unknown(d, K_FACTION, N(K_FACTION));
		PackedStringArray names = d.get("names", PackedStringArray());
		Array rel = d.get("relations", Array());
		FactionTable t;
		t.names.clear();
		for (int64_t k = 0; k < names.size(); k++) t.names.push_back(to_std(names[k]));
		size_t n = t.names.size();
		t.rel.assign(n * n, -1);
		bool square = rel.size() == (int64_t)n;
		for (int64_t a = 0; a < rel.size() && square; a++) {
			Array row = rel[a];
			if (row.size() != (int64_t)n) {
				square = false;
				break;
			}
			for (int64_t b = 0; b < (int64_t)n; b++) {
				int v = (int)(int64_t)row[b];
				t.rel[a * n + b] = (int8_t)(v < 0 ? -1 : (v > 0 ? 1 : 0));
			}
		}
		if (!square || n == 0) issues.push_back("factions.relations must be a square table matching factions.names; factory table kept");
		else {
			for (size_t a = 0; a < n; a++)
				for (size_t b = 0; b < n; b++)
					if (t.rel[a * n + b] != t.rel[b * n + a]) issues.push_back("factions.relations is not symmetric between " + String::utf8(t.names[a].c_str()) + " and " + String::utf8(t.names[b].c_str()));
			c.factions = t;
		}
	}
	if (in.has("actions")) {
		Dictionary acts = in["actions"];
		Array keys = acts.keys();
		for (int64_t k = 0; k < keys.size(); k++) {
			String name = keys[k];
			int a = action_from_name(to_std(name));
			if (a < 0) {
				issues.push_back("actions: unknown action '" + name + "'");
				continue;
			}
			Dictionary d = acts[name];
			ActionDef &ad = c.actions[a];
			r.where = "actions." + name;
			r.unknown(d, K_ACTION, N(K_ACTION));
			if (d.has("family")) {
				int fi = name_index(d["family"], FAMILY_NAMES, (int)Family::COUNT);
				if (fi < 0) issues.push_back(r.where + ".family is unknown");
				else ad.family = (Family)fi;
			}
			r.f(d, "base", ad.base);
			r.f(d, "commit_s", ad.commit_s);
			r.f(d, "max_s", ad.max_s);
			r.f(d, "fail_cooldown_s", ad.fail_cooldown_s);
			r.f(d, "fail_penalty", ad.fail_penalty);
			r.f(d, "done_cooldown_s", ad.done_cooldown_s);
			if (d.has("interrupt")) {
				int ii = name_index(d["interrupt"], INTERRUPT_NAMES, 2);
				if (ii < 0) issues.push_back(r.where + ".interrupt must be any or emergency_only");
				else ad.interrupt = (Interrupt)ii;
			}
			r.b(d, "emergency", ad.emergency);
			r.b(d, "abstract_ok", ad.abstract_ok);
			if (d.has("considerations")) {
				Array cons = d["considerations"];
				ad.cons.clear();
				for (int64_t j = 0; j < cons.size(); j++) {
					Dictionary cd = cons[j];
					String saved = r.where;
					r.where = saved + ".considerations[" + String::num_int64(j) + "]";
					r.unknown(cd, K_CONS, N(K_CONS));
					Consideration cs;
					int in_i = input_from_name(to_std(cd.get("input", "")));
					if (in_i < 0) {
						issues.push_back(r.where + ".input '" + String(cd.get("input", "")) + "' is unknown; dropped");
						r.where = saved;
						continue;
					}
					cs.input = (uint16_t)in_i;
					int cu = name_index(cd.get("curve", "linear"), CURVE_NAMES, (int)Curve::COUNT);
					if (cu < 0) issues.push_back(r.where + ".curve is unknown; linear used");
					cs.curve = cu < 0 ? Curve::LINEAR : (Curve)cu;
					r.f(cd, "a", cs.a);
					r.f(cd, "b", cs.b);
					r.f(cd, "weight", cs.weight);
					ad.cons.push_back(cs);
					r.where = saved;
				}
			}
		}
	}
	return c;
}

Dictionary ScavSim::default_config() const { return config_to_dict(scav::default_config()); }

Dictionary ScavSim::current_config() const { return config_to_dict(sim_.st.cfg); }

PackedStringArray ScavSim::configure(const Dictionary &config) {
	PackedStringArray issues;
	SimConfig c = config_from_dict(config, issues);
	std::vector<std::string> more = sim_.configure(c);
	for (const std::string &s : more) issues.push_back(String::utf8(s.c_str()));
	return issues;
}
