// ScavSim inspection: what the live inspector, overlays, sandbox and tests read. All of it is
// computed on request from the records; nothing here runs during an ordinary frame.
#include "scav_sim.h"

#include <algorithm>
#include <cmath>

using namespace godot;
using namespace scav;

namespace {

Dictionary threat_dict(const ThreatRecord &t, double now) {
	Dictionary d;
	d["target"] = (int64_t)t.target;
	d["candidate"] = (int64_t)t.candidate;
	d["pos"] = to_godot(t.pos);
	d["age"] = now - t.time;
	d["since_visual"] = t.last_visual > -1e8 ? now - t.last_visual : -1.0;
	d["confidence"] = t.confidence;
	d["uncertainty"] = t.uncertainty;
	d["threat"] = t.threat;
	d["ident"] = t.ident;
	d["identified"] = t.identified();
	d["evidence"] = EVIDENCE_NAMES[(int)t.evidence];
	d["source"] = t.source == Source::SELF ? "self" : "ally";
	d["informant"] = (int64_t)t.informant;
	d["investigated"] = t.investigated;
	return d;
}

} // namespace

Array ScavSim::list_records() const {
	Array out;
	const SimState &s = sim_.st;
	for (const ScavRecord &r : s.records) {
		Dictionary d;
		d["id"] = (int64_t)r.id;
		d["gen"] = (int64_t)r.generation;
		d["pos"] = to_godot(r.pos);
		d["yaw"] = r.yaw;
		d["alive"] = r.alive;
		d["rep"] = REP_NAMES[(int)r.rep];
		d["tier"] = TIER_NAMES[(int)r.tier];
		d["action"] = ACTION_NAMES[r.action.id];
		d["running"] = r.action.status == ActStatus::RUNNING;
		d["alert"] = ALERT_NAMES[(int)r.alert];
		d["band"] = BAND_NAMES[r.psych.band];
		d["group"] = r.group < s.groups.size() ? String::utf8(s.groups[r.group].key.c_str()) : String();
		d["leader"] = r.group < s.groups.size() && s.groups[r.group].leader == r.id;
		d["faction"] = faction_name(r.faction);
		d["label"] = String::utf8(r.label.c_str());
		d["hp"] = r.hp;
		d["goal"] = to_godot(r.action.goal);
		d["visual_target"] = (int64_t)r.visual_target;
		d["encounter"] = r.encounter != NO_INDEX;
		d["hold"] = r.hold_abstract;
		int p = r.mem.primary();
		d["threat_pos"] = p >= 0 ? to_godot(r.mem.r[p].pos) : Vector3();
		d["threat_conf"] = p >= 0 ? r.mem.r[p].confidence : 0.0f;
		d["threat_unc"] = p >= 0 ? r.mem.r[p].uncertainty : 0.0f;
		out.push_back(d);
	}
	return out;
}

Dictionary ScavSim::inspect(int64_t id) const {
	Dictionary d;
	const SimState &s = sim_.st;
	const ScavRecord *rp = s.rec((Id)id);
	if (!rp) return d;
	const ScavRecord &r = *rp;
	d["id"] = (int64_t)r.id;
	d["seed"] = (int64_t)r.seed;
	d["gen"] = (int64_t)r.generation;
	d["alive"] = r.alive;
	d["rep"] = REP_NAMES[(int)r.rep];
	d["tier"] = TIER_NAMES[(int)r.tier];
	d["rep_age"] = s.now - r.rep_since;
	d["faction"] = faction_name(r.faction);
	d["label"] = String::utf8(r.label.c_str());
	d["coat"] = String::utf8(r.coat.c_str());
	d["pos"] = to_godot(r.pos);
	d["region"] = r.region < s.regions.size() ? String::utf8(s.regions[r.region].name.c_str()) : String();
	d["indoor"] = r.indoor;
	Array route;
	for (uint32_t g : r.route) route.push_back(String::utf8(s.regions[g].name.c_str()));
	d["route"] = route;
	d["personality"] = personality(id);
	Dictionary psy;
	for (int k = 0; k < PSY_COUNT; k++) psy[PSY_NAMES[k]] = r.psych.v[k];
	d["psych"] = psy;
	d["band"] = BAND_NAMES[r.psych.band];
	d["panic"] = panic_level(r.psych, r.pers, s.cfg.psych);
	Dictionary body;
	body["hp"] = r.hp;
	body["max_hp"] = r.max_hp;
	body["head"] = r.inj.head;
	body["torso"] = r.inj.torso;
	body["legs"] = r.inj.legs;
	body["bleed"] = r.inj.bleed;
	body["hunger"] = r.hunger;
	body["thirst"] = r.thirst;
	body["cold"] = r.cold;
	body["ambient_c"] = r.ambient_c;
	d["body"] = body;
	Dictionary sup;
	sup["has_weapon"] = r.sup.has_weapon;
	sup["mag"] = r.sup.mag;
	sup["mag_cap"] = r.sup.mag_cap;
	sup["reserve"] = r.sup.reserve;
	sup["meds"] = r.sup.meds;
	sup["bandages"] = r.sup.bandages;
	sup["food"] = r.sup.food;
	sup["water"] = r.sup.water;
	sup["free_cells"] = r.sup.free_cells;
	sup["total_cells"] = r.sup.total_cells;
	sup["value"] = r.sup.value;
	sup["weapon_score"] = r.sup.weapon_score;
	sup["alt_weapon_score"] = r.sup.alt_weapon_score;
	d["supplies"] = sup;
	d["alert"] = ALERT_NAMES[(int)r.alert];
	d["alert_age"] = s.now - r.alert_since;
	Array mem;
	for (int k = 0; k < r.mem.count; k++) mem.push_back(threat_dict(r.mem.r[k], s.now));
	d["memory"] = mem;
	d["primary"] = r.mem.primary();
	d["visual_target"] = (int64_t)r.visual_target;
	Dictionary act;
	act["name"] = ACTION_NAMES[r.action.id];
	act["family"] = FAMILY_NAMES[(int)cfg_family(s, r.action.id)];
	act["phase"] = r.action.phase;
	act["status"] = r.action.status == ActStatus::RUNNING ? "running" : (r.action.status == ActStatus::SUCCESS ? "success" : (r.action.status == ActStatus::FAILURE ? "failure" : "cancelled"));
	act["age"] = s.now - r.action.started;
	act["committed_for"] = std::max(0.0, r.action.commit_until - s.now);
	act["goal"] = to_godot(r.action.goal);
	act["target"] = (int64_t)r.action.target;
	act["key"] = (int64_t)r.action.key;
	act["score"] = r.action.score;
	d["action"] = act;
	Array scores;
	for (int a = 0; a < A_COUNT; a++) {
		const ScoreLine &l = r.scores[a];
		Dictionary sd;
		sd["action"] = ACTION_NAMES[a];
		sd["family"] = FAMILY_NAMES[(int)cfg_family(s, a)];
		sd["feasible"] = l.feasible;
		sd["reject"] = REJECT_NAMES[(int)l.reject];
		sd["raw"] = l.raw;
		sd["variation"] = l.variation;
		sd["penalty"] = l.penalty;
		sd["score"] = l.score;
		scores.push_back(sd);
	}
	d["scores"] = scores;
	Array fails;
	for (int k = 0; k < r.fail_count; k++) {
		const Failure &f = r.fails[k];
		if (f.until < s.now) continue;
		Dictionary fd;
		fd["action"] = ACTION_NAMES[f.action];
		fd["reason"] = REJECT_NAMES[std::min<int>(f.reason, (int)Reject::COUNT - 1)];
		fd["key"] = (int64_t)f.key;
		fd["remaining"] = f.until - s.now;
		fd["penalty"] = f.penalty;
		fails.push_back(fd);
	}
	d["failures"] = fails;
	Dictionary inputs;
	for (int k = 0; k < IN_COUNT; k++) inputs[input_name(k)] = r.inputs[k];
	d["inputs"] = inputs;
	if (r.group < s.groups.size()) {
		const Group &g = s.groups[r.group];
		Dictionary gd;
		gd["key"] = String::utf8(g.key.c_str());
		gd["leader"] = (int64_t)g.leader;
		gd["is_leader"] = g.leader == r.id;
		gd["objective"] = OBJ_NAMES[(int)g.obj.type];
		gd["objective_reason"] = String::utf8(g.obj.reason.c_str());
		gd["objective_region"] = g.obj.region < s.regions.size() ? String::utf8(s.regions[g.obj.region].name.c_str()) : String();
		gd["morale"] = g.morale;
		gd["members"] = sim_.groups.living_members(s, g);
		gd["leader_score"] = sim_.groups.leader_score(s, r);
		d["group"] = gd;
	}
	Dictionary sched;
	sched["next_decide_in"] = r.next_decide - s.now;
	sched["cadence"] = r.cadence;
	sched["decisions"] = (int64_t)r.decisions;
	sched["decide_us"] = r.decide_us;
	sched["deferred"] = (int64_t)r.deferred;
	d["schedule"] = sched;
	return d;
}

Array ScavSim::score_breakdown(int64_t id, int64_t action) const {
	Array out;
	const ScavRecord *r = sim_.st.rec((Id)id);
	if (!r || action < 0 || action >= A_COUNT) return out;
	Contribution parts[64];
	int n = 0;
	sim_.utility.score_action(sim_.st, *r, (int)action, parts, &n);
	Dictionary base;
	base["input"] = "base";
	base["value"] = sim_.st.cfg.actions[action].base;
	out.push_back(base);
	for (int k = 0; k < n && k < 64; k++) {
		Dictionary d;
		d["input"] = input_name(parts[k].input);
		d["x"] = r->inputs[parts[k].input];
		d["value"] = parts[k].value;
		out.push_back(d);
	}
	return out;
}

Array ScavSim::list_groups() const {
	Array out;
	const SimState &s = sim_.st;
	for (const Group &g : s.groups) {
		Dictionary d;
		d["key"] = String::utf8(g.key.c_str());
		d["faction"] = faction_name(g.faction);
		d["leader"] = (int64_t)g.leader;
		d["living"] = sim_.groups.living_members(s, g);
		Array members;
		for (Id m : g.members) members.push_back((int64_t)m);
		d["members"] = members;
		d["objective"] = OBJ_NAMES[(int)g.obj.type];
		d["reason"] = String::utf8(g.obj.reason.c_str());
		d["objective_pos"] = to_godot(g.obj.pos);
		d["morale"] = g.morale;
		d["elections"] = g.elections;
		d["intel"] = g.intel.count;
		d["dissolved"] = g.dissolved;
		out.push_back(d);
	}
	return out;
}

Dictionary ScavSim::region_graph() const {
	Dictionary out;
	const SimState &s = sim_.st;
	Array regions;
	for (const Region &g : s.regions) {
		Dictionary d;
		d["id"] = (int64_t)g.id;
		d["name"] = String::utf8(g.name.c_str());
		d["center"] = to_godot(g.center);
		d["radius"] = g.radius;
		d["kind"] = REGION_KIND_NAMES[(int)g.kind];
		d["indoor"] = g.indoor;
		d["shelter"] = g.shelter;
		d["insertion"] = g.insertion;
		d["authored"] = g.authored;
		d["loot"] = g.loot;
		d["danger"] = g.danger;
		d["component"] = g.component;
		d["links"] = (int64_t)g.links.size();
		regions.push_back(d);
	}
	out["regions"] = regions;
	Array links;
	for (const Link &l : s.links) {
		Dictionary d;
		d["a"] = (int64_t)l.a;
		d["b"] = (int64_t)l.b;
		d["length"] = l.length;
		d["blocked"] = l.blocked;
		PackedVector3Array path;
		for (const Vec3 &p : l.path) path.push_back(to_godot(p));
		d["path"] = path;
		links.push_back(d);
	}
	out["links"] = links;
	Array loot;
	for (const LootTarget &t : s.loot) {
		Dictionary d;
		d["id"] = (int64_t)t.id;
		d["pos"] = to_godot(t.pos);
		d["body"] = t.body;
		d["value"] = t.value;
		d["items"] = t.items;
		d["exists"] = t.exists;
		d["region"] = (int64_t)t.region;
		loot.push_back(d);
	}
	out["loot"] = loot;
	return out;
}

Dictionary ScavSim::metrics() const {
	const Metrics &m = sim_.st.metrics;
	Dictionary d;
	d["tick_ms"] = m.tick_ms;
	d["tick_ms_max"] = m.tick_ms_max;
	d["perceive_ms"] = m.perceive_ms;
	d["decide_ms"] = m.decide_ms;
	d["group_ms"] = m.group_ms;
	d["world_ms"] = m.world_ms;
	d["lod_ms"] = m.lod_ms;
	d["budget_ms"] = m.budget_ms;
	d["rays"] = (int64_t)m.rays;
	d["rays_denied"] = (int64_t)m.rays_denied;
	d["commands"] = (int64_t)m.commands;
	d["requests"] = (int64_t)m.requests;
	d["frames"] = (int64_t)m.frames;
	d["activations"] = (int64_t)m.activations;
	d["deactivations"] = (int64_t)m.deactivations;
	d["deferred_activations"] = (int64_t)m.deferred_activations;
	d["forced_activations"] = (int64_t)m.forced_activations;
	d["failed_binds"] = (int64_t)m.failed_binds;
	d["encounters"] = (int64_t)m.encounters;
	d["abstract_deaths"] = (int64_t)m.abstract_deaths;
	d["arrivals"] = (int64_t)m.arrivals;
	d["stale_reports"] = (int64_t)m.stale_reports;
	d["frame_deferred"] = (int64_t)m.frame_deferred;
	d["frame_items"] = (int64_t)m.frame_items;
	Dictionary tiers;
	for (int t = 0; t < (int)Tier::COUNT; t++) {
		const TierMetrics &tm = m.tiers[t];
		Dictionary td;
		td["decisions"] = (int64_t)tm.decisions;
		td["perceptions"] = (int64_t)tm.perceptions;
		td["deferred"] = (int64_t)tm.deferred;
		td["starved"] = (int64_t)tm.starved;
		uint32_t n = tm.decisions + tm.perceptions;
		td["latency_avg"] = n > 0 ? tm.latency_sum / n : 0.0;
		td["latency_max"] = tm.latency_max;
		tiers[TIER_NAMES[t]] = td;
	}
	d["tiers"] = tiers;
	std::vector<float> w = m.window;
	if (!w.empty()) {
		std::sort(w.begin(), w.end());
		auto pct = [&](double p) { return (double)w[std::min(w.size() - 1, (size_t)(p * (w.size() - 1) + 0.5))]; };
		d["window_median_ms"] = pct(0.5);
		d["window_p95_ms"] = pct(0.95);
		d["window_p99_ms"] = pct(0.99);
		d["window_max_ms"] = (double)w.back();
		d["window_n"] = (int64_t)w.size();
	}
	Dictionary reps, tier_counts;
	for (int k = 0; k < (int)Rep::COUNT; k++) reps[REP_NAMES[k]] = 0;
	for (int k = 0; k < (int)Tier::COUNT; k++) tier_counts[TIER_NAMES[k]] = 0;
	for (const ScavRecord &r : sim_.st.records) {
		reps[REP_NAMES[(int)r.rep]] = (int64_t)reps[REP_NAMES[(int)r.rep]] + 1;
		if (r.alive) tier_counts[TIER_NAMES[(int)r.tier]] = (int64_t)tier_counts[TIER_NAMES[(int)r.tier]] + 1;
	}
	d["reps"] = reps;
	d["tier_counts"] = tier_counts;
	d["living"] = living_count();
	d["records"] = record_count();
	d["now"] = sim_.st.now;
	return d;
}

Array ScavSim::trace(int64_t id, int64_t max_entries) const {
	Array out;
	const auto &t = sim_.st.trace;
	int64_t n = 0;
	for (auto it = t.rbegin(); it != t.rend() && n < max_entries; ++it) {
		if (id != 0 && it->scav != (Id)id) continue;
		Dictionary d;
		d["t"] = it->t;
		d["scav"] = (int64_t)it->scav;
		d["kind"] = it->kind == 0 ? "decision" : (it->kind == 1 ? "event" : (it->kind == 2 ? "representation" : "group"));
		d["text"] = String::utf8(it->text.c_str());
		d["score"] = it->score;
		d["context"] = (int64_t)it->context_hash;
		out.push_back(d);
		n++;
	}
	return out;
}

void ScavSim::set_inspected(int64_t id) { sim_.st.inspected = (Id)id; }
void ScavSim::set_frozen(bool frozen) { sim_.st.frozen = frozen; }
void ScavSim::set_trace_enabled(bool on) { sim_.st.trace_on = on; }

void ScavSim::force_representation(int64_t id, bool physical) {
	ScavRecord *r = sim_.st.rec((Id)id);
	if (!r || !r->alive) return;
	if (physical && r->rep == Rep::ABSTRACT) {
		r->generation++;
		r->rep = Rep::ACTIVATING;
		r->rep_since = sim_.st.now;
		Request &q = sim_.st.request(Req::ACTIVATE, r->id);
		q.gen = r->generation;
		q.pos = r->pos;
		q.f0 = r->yaw;
	} else if (!physical && r->rep == Rep::PHYSICAL) {
		sim_.reps.release(sim_.st, *r, sim_, "forced");
	}
}

PackedStringArray ScavSim::names(const String &table) const {
	PackedStringArray out;
	std::string t = to_std(table);
	auto fill = [&](const char *const *v, int n) {
		for (int i = 0; i < n; i++) out.push_back(v[i]);
	};
	if (t == "modifiers") fill(MOD_NAMES, MOD_COUNT);
	else if (t == "psych") fill(PSY_NAMES, PSY_COUNT);
	else if (t == "bands") fill(BAND_NAMES, BAND_COUNT);
	else if (t == "actions") fill(ACTION_NAMES, A_COUNT);
	else if (t == "commands") fill(CMD_NAMES, (int)Cmd::COUNT);
	else if (t == "requests") fill(REQ_NAMES, (int)Req::COUNT);
	else if (t == "alerts") fill(ALERT_NAMES, (int)Alert::COUNT);
	else if (t == "reps") fill(REP_NAMES, (int)Rep::COUNT);
	else if (t == "tiers") fill(TIER_NAMES, (int)Tier::COUNT);
	else if (t == "rejects") fill(REJECT_NAMES, (int)Reject::COUNT);
	else if (t == "curves") fill(CURVE_NAMES, (int)Curve::COUNT);
	else if (t == "objectives") fill(OBJ_NAMES, (int)ObjType::COUNT);
	else if (t == "region_kinds") fill(REGION_KIND_NAMES, (int)RegionKind::COUNT);
	else if (t == "events") fill(PSYEVENT_NAMES, (int)PsyEvent::COUNT);
	else if (t == "inputs") {
		for (int i = 0; i < IN_COUNT; i++) out.push_back(input_name(i));
	}
	return out;
}
