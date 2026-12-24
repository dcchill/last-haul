// Standalone tests for the engine-free scav AI core. Built with `core_tests=yes`:
//   python -m SCons -j16 target=template_debug core_tests=yes && build\core_tests.exe
// Exit code 0 when every check passes. A WorldInterface made of boxes stands in for physics.
#include "core/inventory.h"
#include "core/sim.h"

#include <algorithm>
#include <chrono>
#include <cmath>
#include <cstdio>
#include <cstring>
#include <cstdlib>
#include <functional>
#include <map>
#include <string>
#include <vector>

using namespace scav;

static int g_checks = 0, g_failed = 0;
static const char *g_test = "";

#define CHECK(cond, ...) \
	do { \
		g_checks++; \
		if (!(cond)) { \
			g_failed++; \
			std::printf("  FAIL [%s] %s:%d: ", g_test, __FILE__, __LINE__); \
			std::printf(__VA_ARGS__); \
			std::printf("\n"); \
		} \
	} while (0)

// ------------------------------------------------------------------ test world

struct Box {
	Vec3 lo, hi;
};

struct TestWorld : WorldInterface {
	std::vector<Box> walls;
	std::function<bool(const Vec3 &)> sees = [](const Vec3 &) { return false; };
	int rays = 0;
	bool ray_clear(const Vec3 &a, const Vec3 &b, uint64_t, uint64_t) override {
		rays++;
		Vec3 d = b - a;
		for (const Box &w : walls) {
			float t0 = 0.0f, t1 = 1.0f;
			bool hit = true;
			const float o[3] = {a.x, a.y, a.z}, v[3] = {d.x, d.y, d.z}, lo[3] = {w.lo.x, w.lo.y, w.lo.z}, hi[3] = {w.hi.x, w.hi.y, w.hi.z};
			for (int k = 0; k < 3 && hit; k++) {
				if (std::fabs(v[k]) < 1e-9f) {
					if (o[k] < lo[k] || o[k] > hi[k]) hit = false;
					continue;
				}
				float ta = (lo[k] - o[k]) / v[k], tb = (hi[k] - o[k]) / v[k];
				if (ta > tb) std::swap(ta, tb);
				t0 = std::max(t0, ta);
				t1 = std::min(t1, tb);
				if (t0 > t1) hit = false;
			}
			if (hit) return false;
		}
		return true;
	}
	bool player_could_see(const Vec3 &p) override { return sees(p); }
};

// A small map: a row of regions 60 m apart along x, linked in a chain, with straight paths.
static void build_chain(Sim &sim, int n, float spacing = 60.0f) {
	for (int i = 0; i < n; i++) {
		Region r;
		r.name = "r" + std::to_string(i);
		r.center = Vec3(i * spacing, 0, 0);
		r.radius = 20.0f;
		r.kind = i % 3 == 1 ? RegionKind::BUILDING : RegionKind::OUTDOOR;
		r.indoor = i % 3 == 1;
		r.insertion = i == n - 1;
		sim.add_region(r);
	}
	for (int i = 0; i + 1 < n; i++) {
		std::vector<Vec3> path;
		for (int k = 0; k <= 6; k++) path.push_back(Vec3(i * spacing + spacing * k / 6.0f, 0, 0));
		sim.add_link(i, i + 1, path);
	}
	sim.finish_regions();
}

static Sim *make_sim(uint64_t seed, int regions = 8) {
	Sim *sim = new Sim();
	sim->configure(default_config());
	sim->begin(seed);
	build_chain(*sim, regions);
	return sim;
}

static void run(Sim &sim, TestWorld &w, double seconds, double step = 0.1, double *t = nullptr) {
	static double clock_t0 = 0.0;
	double &now = t ? *t : clock_t0;
	int steps = (int)std::lround(seconds / step);
	for (int i = 0; i < steps; i++) {
		now += step;
		sim.tick(now, (float)step, w);
	}
}

// ------------------------------------------------------------------ tests

static void test_personality_determinism() {
	PersonalityConfig c;
	Personality a = generate_personality(1234, 7, c), b = generate_personality(1234, 7, c);
	bool same = std::memcmp(a.v, b.v, sizeof(a.v)) == 0;
	CHECK(same, "same raid seed and id must give the same personality");
	Personality d = generate_personality(1235, 7, c);
	CHECK(std::memcmp(a.v, d.v, sizeof(a.v)) != 0, "another raid seed must give another personality");
	for (int m = 0; m < MOD_COUNT; m++) CHECK(a.v[m] >= 0.0f && a.v[m] <= 100.0f, "modifier %s out of range: %f", MOD_NAMES[m], a.v[m]);
}

static void test_personality_distribution() {
	PersonalityConfig c;
	const int N = 20000;
	std::vector<std::vector<float>> v(MOD_COUNT, std::vector<float>(N));
	for (int i = 0; i < N; i++) {
		Personality p = generate_personality(99, (Id)(i + 1), c);
		for (int m = 0; m < MOD_COUNT; m++) v[m][i] = p.v[m];
	}
	double worst_corr = 0.0;
	for (int m = 0; m < MOD_COUNT; m++) {
		double mean = 0.0, var = 0.0;
		int low = 0, high = 0;
		int bins[20] = {};
		for (float x : v[m]) {
			mean += x;
			if (x < 10.0f) low++;
			if (x > 90.0f) high++;
			bins[std::min(19, (int)(x / 5.0f))]++;
		}
		mean /= N;
		for (float x : v[m]) var += (x - mean) * (x - mean);
		double sd = std::sqrt(var / N);
		CHECK(std::fabs(mean - 50.0) < 1.0, "%s mean %.2f should be about 50", MOD_NAMES[m], mean);
		CHECK(sd > 16.0 && sd < 22.0, "%s sd %.2f should be about 19", MOD_NAMES[m], sd);
		double pl = 100.0 * low / N, ph = 100.0 * high / N;
		CHECK(pl > 0.2 && pl < 2.5, "%s %.2f%% below 10 (extremes possible but uncommon)", MOD_NAMES[m], pl);
		CHECK(ph > 0.2 && ph < 2.5, "%s %.2f%% above 90", MOD_NAMES[m], ph);
		// No pile-up at the ends: the outermost bins hold less than their neighbours.
		CHECK(bins[0] < bins[1] && bins[19] < bins[18], "%s has a spike at an end", MOD_NAMES[m]);
		for (int k = m + 1; k < MOD_COUNT; k++) {
			double mk = 0.0;
			for (float x : v[k]) mk += x;
			mk /= N;
			double cov = 0.0, vk = 0.0;
			for (int i = 0; i < N; i++) {
				cov += (v[m][i] - mean) * (v[k][i] - mk);
				vk += (v[k][i] - mk) * (v[k][i] - mk);
			}
			double r = cov / std::sqrt(var * vk);
			worst_corr = std::max(worst_corr, std::fabs(r));
		}
	}
	CHECK(worst_corr < 0.035, "modifiers must be independent; worst |r| = %.4f", worst_corr);
	std::printf("    personality: N=%d, worst pairwise |r| = %.4f\n", N, worst_corr);
}

static void test_psychology() {
	PsychConfig cfg;
	Personality brave, timid;
	for (int m = 0; m < MOD_COUNT; m++) brave.v[m] = timid.v[m] = 50.0f;
	brave.v[BRAVERY] = 90.0f;
	timid.v[BRAVERY] = 10.0f;
	Personality brave_copy = brave;
	Psych a = initial_psych(brave), b = initial_psych(timid);
	float fa = a.v[FEAR], fb = b.v[FEAR];
	for (int i = 0; i < 4; i++) {
		psych_event(a, brave, PsyEvent::UNDER_FIRE, 1.0f, cfg);
		psych_event(b, timid, PsyEvent::UNDER_FIRE, 1.0f, cfg);
	}
	CHECK(b.v[FEAR] - fb > a.v[FEAR] - fa, "fire should frighten a timid scav more (%.1f vs %.1f)", b.v[FEAR] - fb, a.v[FEAR] - fa);
	CHECK(std::memcmp(brave.v, brave_copy.v, sizeof(brave.v)) == 0, "psychology must never write personality");
	// Recovery toward baseline.
	float peak = b.v[FEAR];
	PsychContext calm;
	for (int i = 0; i < 300; i++) psych_update(b, timid, 0.1f, calm, cfg, i * 0.1);
	CHECK(b.v[FEAR] < peak, "fear should recover when calm (%.1f -> %.1f)", peak, b.v[FEAR]);
	// Hysteresis: the band rises at the threshold and falls only below threshold - hysteresis.
	Personality avg;
	for (int m = 0; m < MOD_COUNT; m++) avg.v[m] = 50.0f;
	Psych p = initial_psych(avg);
	float t2 = band_threshold(avg, 2, cfg);
	p.v[STRESS] = t2 + 1.0f;
	PsychContext none;
	psych_update(p, avg, 0.0001f, none, cfg, 1.0);
	CHECK(p.band >= STRESSED, "stress above the threshold should raise the band (band %d)", p.band);
	p.v[STRESS] = t2 - cfg.hysteresis * 0.5f;
	psych_update(p, avg, 0.0001f, none, cfg, 2.0);
	CHECK(p.band >= STRESSED, "inside the hysteresis gap the band holds (band %d)", p.band);
	p.v[STRESS] = t2 - cfg.hysteresis - 2.0f;
	p.v[FEAR] = 0.0f;
	psych_update(p, avg, 0.0001f, none, cfg, 3.0);
	CHECK(p.band < STRESSED, "below the gap the band falls (band %d)", p.band);
}

static void test_threat_memory() {
	PerceptionConfig pc;
	ThreatMemory m;
	Rng rng(5, 1);
	int h = m.heard(Vec3(30, 0, 0), 30.0f, 0.5f, true, 1000001, rng, 1.0);
	CHECK(h >= 0 && !m.r[h].identified(), "a gunshot gives a place, never an identified target");
	CHECK(m.r[h].pos.dist(Vec3(30, 0, 0)) > 0.0f, "heard positions carry error");
	int s = m.seen(1000002, Vec3(10, 0, 0), 0.8f, 2.0);
	CHECK(s >= 0 && m.r[s].identified(), "seeing identifies");
	int nearby = m.glimpse(1000004, Vec3(10.2f, 0, 0), 0.2f, 2.0);
	CHECK(nearby != s && !m.r[nearby].identified(), "a nearby stranger cannot inherit identification");
	float c0 = m.r[s].confidence, u0 = m.r[s].uncertainty;
	for (int i = 0; i < 100; i++) m.decay(0.1f, 0.5f, pc, 2.0 + i * 0.1);
	int s2 = m.match(1000002, Vec3(10, 0, 0), 5.0f);
	CHECK(s2 >= 0, "a record survives ten seconds");
	if (s2 >= 0) {
		CHECK(m.r[s2].confidence < c0, "confidence decays while unseen");
		CHECK(m.r[s2].uncertainty > u0, "uncertainty grows while unseen");
	}
	for (int i = 0; i < 2000; i++) m.decay(0.1f, 0.5f, pc, 12.0 + i * 0.1);
	CHECK(m.count == 0, "stale records expire (%d left)", m.count);
	// Radio reports let a scav search, not aim.
	ThreatRecord theirs;
	theirs.target = 1000003;
	theirs.ident = 1.0f;
	theirs.pos = Vec3(5, 0, 5);
	theirs.confidence = 0.9f;
	theirs.time = 100.0;
	ThreatMemory mine;
	int k = mine.communicated(theirs, 2, 100.5);
	CHECK(k >= 0 && !mine.r[k].identified() && mine.r[k].source == Source::ALLY, "communicated intel is attributed and not aimable");
	mine.r[k].investigated = true;
	mine.communicated(theirs, 2, 101.0);
	CHECK(mine.r[k].investigated, "the same report again is not news");
}

static void test_leadership() {
	Sim *sim = make_sim(11);
	SpawnDesc d;
	d.squad_key = "alpha";
	Id ids[4];
	for (int i = 0; i < 4; i++) {
		d.pos = Vec3(i * 2.0f, 0, 0);
		ids[i] = sim->spawn(d);
	}
	Group &g = sim->st.groups[sim->st.rec(ids[0])->group];
	CHECK(g.members.size() == 4, "four members");
	// The leader has the best weighted score.
	Id best = NONE;
	float bv = -1.0f;
	for (Id m : g.members) {
		float v = sim->groups.leader_score(sim->st, *sim->st.rec(m));
		if (v > bv) bv = v, best = m;
	}
	// An incumbent keeps the post unless someone beats it by the incumbent bonus.
	float lv = sim->groups.leader_score(sim->st, *sim->st.rec(g.leader));
	CHECK(g.leader == best || lv + sim->st.cfg.groups.incumbent_bonus >= bv, "leader %u (%.1f) should be within the incumbent bonus of the best %u (%.1f)", g.leader, lv, best, bv);
	// Weights: discipline and judgment count three times loyalty.
	ScavRecord &a = *sim->st.rec(ids[0]);
	for (int k = 0; k < MOD_COUNT; k++) a.pers.v[k] = 50.0f;
	float base = sim->groups.leader_score(sim->st, a);
	a.pers.v[DISCIPLINE] = 60.0f;
	float with_disc = sim->groups.leader_score(sim->st, a);
	a.pers.v[DISCIPLINE] = 50.0f;
	a.pers.v[LOYALTY] = 60.0f;
	float with_loy = sim->groups.leader_score(sim->st, a);
	CHECK(std::fabs((with_disc - base) - 3.0f * (with_loy - base)) < 1e-3f, "discipline weight 30 vs loyalty 10");
	// Replacement when the leader dies.
	Id old = g.leader;
	sim->body_died(old, sim->st.rec(old)->generation, NONE);
	Group &g2 = sim->st.groups[sim->st.rec(ids[0])->group];
	CHECK(g2.leader != old && g2.leader != NONE, "a new leader replaces the dead one");
	CHECK(sim->st.rec(g2.leader)->alive, "the new leader is alive");
	// Groups above five split.
	for (int i = 0; i < 4; i++) sim->spawn(d);
	int big = 0;
	for (const Group &x : sim->st.groups) big = std::max(big, (int)x.members.size());
	CHECK(big <= 5, "no group above five (largest %d)", big);
	delete sim;
}

static void test_regions() {
	Sim *sim = make_sim(3, 6);
	std::vector<uint32_t> r = sim->graph.route(sim->st, 0, 5);
	CHECK(r.size() == 5 && r.back() == 5, "route along the chain (%d steps)", (int)r.size());
	Vec3 p = sim->graph.point_on_link(sim->st, 0, 30.0f, true);
	CHECK(std::fabs(p.x - 30.0f) < 0.01f, "point along a link follows its path (%.2f)", p.x);
	Vec3 q = sim->graph.point_on_link(sim->st, 0, 30.0f, false);
	CHECK(std::fabs(q.x - 30.0f) < 0.01f, "and backwards (%.2f)", q.x);
	// An island region is reported.
	Region island;
	island.name = "island";
	island.center = Vec3(0, 0, 900);
	sim->add_region(island);
	std::vector<std::string> issues = sim->finish_regions();
	bool found = false;
	for (auto &s : issues) found = found || s.find("island") != std::string::npos;
	CHECK(found, "a cut-off region must be reported");
	CHECK(sim->graph.route(sim->st, 0, 6).empty(), "no route to an island");
	delete sim;
}

static void test_reservations() {
	Sim *sim = make_sim(4);
	SpawnDesc d;
	d.pos = Vec3(0, 0, 0);
	Id a = sim->spawn(d);
	d.pos = Vec3(1, 0, 0);
	Id b = sim->spawn(d);
	CHECK(sim->runner.reserve(sim->st, KEY_LOOT | 7, a, 10.0f), "first claim succeeds");
	CHECK(!sim->runner.reserve(sim->st, KEY_LOOT | 7, b, 10.0f), "a second scav cannot claim the same container");
	CHECK(sim->runner.reserved_by_other(sim->st, KEY_LOOT | 7, b), "and sees it as taken");
	sim->body_died(a, sim->st.rec(a)->generation, NONE);
	CHECK(sim->runner.reserve(sim->st, KEY_LOOT | 7, b, 10.0f), "a dead scav's claims are released");
	delete sim;
}

static Sim *ready_sim(uint64_t seed, Id &scav) {
	Sim *sim = make_sim(seed);
	SpawnDesc d;
	d.pos = Vec3(0, 0, 0);
	scav = sim->spawn(d);
	ScavRecord &r = *sim->st.rec(scav);
	Supplies s;
	s.has_weapon = true;
	s.mag = 30;
	s.mag_cap = 30;
	s.reserve = 60;
	s.meds = 1;
	s.bandages = 1;
	s.food = 1;
	s.water = 1;
	s.free_cells = 20;
	s.total_cells = 40;
	s.weapon_score = 0.5f;
	sim->set_supplies(scav, s);
	sim->utility.build_context(sim->st, r, sim->groups, sim->inventory);
	return sim;
}

static void test_retaliation() {
	TestWorld world;
	for (int seed = 0; seed < 40; ++seed) {
		Id id;
		Sim *sim = ready_sim(200 + seed, id);
		auto &s = sim->st;
		auto &r = *s.rec(id);
		r.rep = Rep::PHYSICAL;
		Id attacker = sim->add_actor(ActorKind::PLAYER, FACTION_PLAYER, 42);
		s.actor(attacker)->pos = Vec3(0, 0, -15);
		if (seed % 2) {
			r.faction = s.cfg.factions.add("redline");
			CHECK(!s.hostile(r, *s.actor(attacker)), "unprovoked Redline remains neutral");
			s.actor(attacker)->provoked_redline = true;
			Id bystander = sim->add_actor(ActorKind::PLAYER, FACTION_PLAYER, 43);
			CHECK(!s.hostile(r, *s.actor(bystander)), "co-op bystander remains neutral");
		}
		r.cand_loot = sim->add_loot_target(Vec3(1, 0, 0), 80, 3, false, false, NONE);
		sim->runner.start(s, r, A_LOOT_CONTAINER, sim->utility, sim->groups, sim->inventory, sim->graph);
		CHECK(r.reserved != 0, "fixture has an active loot claim");
		s.commands.clear();
		sim->body_damaged(id, r.generation, 5, 0, attacker, Vec3(0, 0, 1), true);
		CHECK(r.visual_target == attacker, "confirmed hit is actionable before the next sight pass");
		sim->tick(0.02, 0.02f, world);
		CHECK(r.reserved == 0 && r.action.id == A_ENGAGE, "seed %d drops loot for its attacker", seed);
		sim->body_damaged(id, r.generation, 5, 0, attacker, Vec3(0, 0, 1), true);
		sim->tick(0.04, 0.02f, world);
		int attacks = 0;
		for (const Command &c : s.commands)
			if (c.type == Cmd::ATTACK && c.target == attacker) attacks++;
		CHECK(attacks == 1, "repeated hits do not restart the response");
		delete sim;
	}
}

static void test_radio_lifecycle() {
	Id observer;
	Sim *sim = ready_sim(311, observer);
	auto &s = sim->st;
	SpawnDesc d;
	d.squad_key = s.group_of(*s.rec(observer))->key;
	Id wing = sim->spawn(d);
	d.squad_key = "other";
	Id victim = sim->spawn(d);
	Id retired = sim->spawn(d);
	auto &r = *s.rec(observer);
	auto &g = *s.group_of(r);
	auto &mem = s.rec(wing)->mem;
	Id player = sim->add_actor(ActorKind::PLAYER, FACTION_PLAYER, 20);
	auto update = [&]() { sim->groups.update(s, g, sim->graph, sim->inventory); };
	for (int i = 0; i <= 50; ++i) {
		s.now = i * 0.2;
		sim->groups.share(s, r, r.mem.seen(player, Vec3(i, 0, -10), 1, s.now));
		if (i == 2) {
			update();
			CHECK(mem.count == 0, "radio delay respected");
		}
		if (i > 0 && i % 5 == 0) {
			update();
			CHECK(mem.count == 1 && mem.r[0].target == player && !mem.r[0].identified(), "sustained sight yields indirect evidence");
			CHECK(mem.r[0].time <= s.now - 0.6 && mem.r[0].time >= s.now - 1.01, "delivered observation has the right age");
			CHECK(mem.r[0].pos.x == i - 5, "a newer position cannot ride an older report");
		}
	}
	sim->groups.share(s, r, r.mem.seen(victim, Vec3(0,0,-20), 1, s.now));
	sim->groups.share(s, r, r.mem.seen(retired, Vec3(0,0,20), 1, s.now));
	sim->body_died(victim, s.rec(victim)->generation, NONE);
	sim->retire(retired);
	s.now += 1;
	update();
	CHECK(mem.r[0].target == player, "unrelated target survives cleanup");
	sim->remove_actor(player);
	sim->communicate(g.key, player, Vec3(0,0,-10), 0);
	s.now += 1;
	update();
	for (auto *records : {&mem, &g.intel, &g.pending, &r.mem}) {
		for (int i = 0; i < records->count; ++i)
			CHECK(!records->r[i].target && !records->r[i].candidate, "removed, dead and retired IDs stay forgotten");
	}
	delete sim;
}

static void test_deferred_sight() {
	Id id;
	Sim *sim = ready_sim(312, id);
	auto &s = sim->st;
	auto &r = *s.rec(id);
	r.rep = Rep::PHYSICAL;
	r.yaw = 0;
	TestWorld world;
	s.world = &world;
	Id player = sim->add_actor(ActorKind::PLAYER, FACTION_PLAYER, 20);
	Actor *p = s.actor(player);
	p->present = true;
	p->pos = Vec3(0,0,-10);
	r.mem.seen(player, p->pos, 1, s.now);
	s.rays_left = 2;
	sim->perceive(r, .2f);
	CHECK(r.visual_target == player, "initial sight");
	s.now += .2;
	p->pos.z = -12;
	s.rays_left = 0;
	sim->perceive(r, .2f);
	CHECK(r.sight_deferred && r.visual_target == player, "ray denial does not mean lost contact");
	CHECK(r.mem.r[0].pos.z == -10 && r.last_visual_t == 0, "no new evidence during deferral");
	world.walls.push_back({Vec3(-3,-1,-8), Vec3(3,4,-7)});
	s.rays_left = 2;
	sim->perceive(r, .2f);
	CHECK(!r.sight_deferred && r.visual_target == NONE, "real occlusion ends sight");
	delete sim;
}

static void test_sight_budget_retry() {
	Sim *sim = make_sim(319);
	auto &s = sim->st;
	TestWorld w;
	s.world = &w;
	Id player = sim->add_actor(ActorKind::PLAYER, FACTION_PLAYER, 20);
	s.actor(player)->pos = Vec3(0,0,-10);
	int budget = s.cfg.perception.ray_budget;
	for (int i = 0; i < budget + 2; ++i) {
		Id id = sim->spawn(SpawnDesc());
		auto &r = *s.rec(id);
		r.rep = Rep::PHYSICAL;
		r.tier = Tier::COMBAT;
		r.yaw = 0;
		r.next_perceive = 0.1;
		r.next_decide = 10;
		r.visual_target = player;
		r.last_visual_t = 0;
		r.mem.seen(player, s.actor(player)->pos, 1, 0);
	}
	s.now = 0.1;
	s.rays_left = budget;
	sim->scheduler.run(s, *sim, 1000);
	CHECK(s.metrics.rays_denied == 2, "budget exhausted for last two observers");
	CHECK(s.records.back().visual_target == player && s.records.back().last_visual_t == 0, "deferred contact is not refreshed");
	s.now += 0.016;
	s.rays_left = budget;
	sim->scheduler.run(s, *sim, 1000);
	CHECK(s.records.back().last_visual_t == s.now, "denied observers retry on the next frame");
	delete sim;
}

static void test_contact_evidence() {
	Id id;
	Sim *sim = ready_sim(311, id);
	auto &s = sim->st;
	SpawnDesc mate;
	mate.squad_key = s.group_of(*s.rec(id))->key;
	Id other = sim->spawn(mate);
	auto &r = *s.rec(id);
	auto &ally = *s.rec(other);
	r.rep = ally.rep = Rep::PHYSICAL;
	Id enemy = sim->add_actor(ActorKind::SCAV, s.cfg.factions.add("redline"), 20);
	s.actor(enemy)->pos = Vec3(0, 0, 16);
	TestWorld w;
	w.walls.push_back({Vec3(-3,-1,7), Vec3(3,4,8)});
	sim->body_damaged(id, r.generation, 5, 0, enemy, Vec3(0,0,-1), false);
	CHECK(r.turn_to_alert && r.alert_point.z > 0 && r.visual_target == NONE, "turn toward an unseen hit from behind");
	CHECK(ally.turn_to_alert && ally.visual_target == NONE && !ally.mem.r[0].identified(), "nearby teammate investigates without identification");
	r.yaw = 3.14159265f;
	sim->tick(0.1, 0.1f, w);
	CHECK(r.visual_target == NONE, "wall blocks identification");
	for (const Command &c : s.commands) CHECK(c.type != Cmd::ATTACK, "no direct attack through wall");
	w.walls.clear();
	sim->body_damaged(id, r.generation, 5, 0, enemy, Vec3(0,0,-1), true);
	sim->tick(0.2, 0.1f, w);
	CHECK(r.action.target == enemy && r.visual_target == enemy, "hostile NPC becomes target on sight");
	CHECK(ally.visual_target == NONE && !ally.mem.r[0].identified(), "squad report cannot give personal sight");
	// Start in the standing engagement, independent of any earlier cover choice.
	sim->runner.start(s, r, A_ENGAGE, sim->utility, sim->groups, sim->inventory, sim->graph);
	w.walls.push_back({Vec3(-3,-1,7), Vec3(3,4,8)});
	s.actor(enemy)->pos.x = 1.0f;
	s.commands.clear();
	sim->tick(0.36, 0.16f, w);
	CHECK(r.visual_target == NONE && r.action.id == A_ENGAGE, "brief occlusion keeps the engagement without sight");
	CHECK(r.mem.r[r.mem.primary()].pos.x == 0.0f, "movement behind the wall is unknown");
	sim->tick(0.8, 0.44f, w);
	CHECK(r.action.id != A_ENGAGE, "persistent occlusion ends direct engagement");
	for (const Command &c : s.commands) CHECK(c.type != Cmd::ATTACK, "no new direct attacks while hidden");
	sim->remove_actor(enemy);
	CHECK(r.visual_target == NONE, "removed attacker is forgotten");
	delete sim;
}

static void test_cover_contact() {
	Id id;
	Sim *sim = ready_sim(312, id);
	auto &s = sim->st;
	auto &r = *s.rec(id);
	r.rep = Rep::PHYSICAL;
	Id enemy = sim->add_actor(ActorKind::PLAYER, FACTION_PLAYER, 1);
	s.actor(enemy)->pos = Vec3(0,0,-12);
	sim->sound(s.actor(enemy)->pos, 60, 0, enemy, true);
	CHECK(r.turn_to_alert && r.visual_target == NONE && !r.mem.r[0].identified(), "sound only gives a direction");
	sim->runner.start(s, r, A_TAKE_COVER, sim->utility, sim->groups, sim->inventory, sim->graph);
	r.action.phase = 2;
	r.visual_target = enemy;
	r.mem.seen(enemy, s.actor(enemy)->pos, 1.0f, s.now);
	sim->utility.build_context(s, r, sim->groups, sim->inventory);
	s.commands.clear();
	for (int i = 0; i < 2; i++) sim->runner.update(s, r, sim->utility, sim->groups, sim->inventory, sim->graph);
	CHECK(s.commands.size() == 1 && s.commands.front().type == Cmd::ATTACK && s.commands.front().target == enemy, "a new target during cover is engaged once");
	s.now = 7.0;
	sim->runner.update(s, r, sim->utility, sim->groups, sim->inventory, sim->graph);
	CHECK(r.action.status == ActStatus::FAILURE && s.commands.back().type == Cmd::CANCEL, "abandon ineffective cover");
	delete sim;
}

static void test_attacker_priority() {
	Id id;
	Sim *sim = ready_sim(313, id);
	auto &s = sim->st;
	auto &r = *s.rec(id);
	r.rep = Rep::PHYSICAL;
	Id enemy = sim->add_actor(ActorKind::PLAYER, FACTION_PLAYER, 1);
	s.actor(enemy)->pos = Vec3(0, 0, -48);
	for (int i = 0; i < 20; ++i) {
		Id other = sim->add_actor(ActorKind::INFECTED, s.cfg.factions.index("infected"), 2+i);
		s.actor(other)->pos = Vec3(0, 0, -8-i);
	}
	sim->body_damaged(id, r.generation, 5, 0, enemy, Vec3(0,0,1), true);
	TestWorld world;
	sim->tick(0.02, 0.02f, world);
	CHECK(r.visual_target == enemy && r.action.target == enemy, "a witnessed attacker survives the candidate limit");
	CHECK(world.rays <= s.cfg.perception.ray_budget, "attacker priority respects the ray budget");
	delete sim;
}

static void test_unprovoked_sight() {
	Id id;
	Sim *sim = ready_sim(314, id);
	auto &s = sim->st;
	auto &r = *s.rec(id);
	r.rep = Rep::PHYSICAL;
	Id player = sim->add_actor(ActorKind::PLAYER, FACTION_PLAYER, 1);
	s.actor(player)->pos = Vec3(0, 0, -15);
	s.actor(player)->visibility = 0.6f;
	TestWorld world;
	sim->tick(0.1, 0.1f, world);
	CHECK(r.visual_target == NONE, "ordinary sight still requires identification");
	for (int i = 2; i <= 40; ++i) sim->tick(i * 0.1, 0.1f, world);
	bool engaged = false;
	for (const Command &c : s.commands)
		if (c.type == Cmd::ATTACK && c.target == player) engaged = true;
	CHECK(engaged, "scav engages a continuously visible player without a hit or noise");
	delete sim;
}

static void test_utility() {
	Id id;
	Sim *sim = ready_sim(21, id);
	ScavRecord &r = *sim->st.rec(id);
	CHECK(sim->utility.feasible(sim->st, r, A_RELOAD) != Reject::NONE, "a full magazine cannot be reloaded");
	CHECK(sim->utility.feasible(sim->st, r, A_TREAT_INJURY) != Reject::NONE, "an unhurt scav does not treat injuries");
	CHECK(sim->utility.feasible(sim->st, r, A_ENGAGE) != Reject::NONE, "no engagement without a target");
	CHECK(sim->utility.feasible(sim->st, r, A_IDLE) == Reject::NONE, "idling is always possible");
	// Abstract records may only choose abstract-capable actions.
	CHECK(sim->utility.feasible(sim->st, r, A_TAKE_COVER) == Reject::ABSTRACT_ONLY_PHYSICAL, "cover needs a body");
	// Scores stay in range and selection is deterministic for the same state.
	int a = sim->utility.select(sim->st, r);
	ScoreLine first[A_COUNT];
	std::memcpy(first, r.scores, sizeof(first));
	int b = sim->utility.select(sim->st, r);
	CHECK(a == b, "same state, same window: same choice");
	for (int k = 0; k < A_COUNT; k++) CHECK(r.scores[k].score >= 0.0f && r.scores[k].score <= 1.0f, "score in range");
	// Variation is bounded.
	for (int k = 0; k < A_COUNT; k++) CHECK(std::fabs(r.scores[k].variation) <= sim->st.cfg.utility.variation + 1e-6f, "variation bounded");
	// Commitment: a running action survives a marginally better alternative.
	sim->runner.start(sim->st, r, A_PATROL, sim->utility, sim->groups, sim->inventory, sim->graph);
	r.action.commit_until = sim->st.now + 100.0;
	r.urgent = false;
	int kept = sim->utility.select(sim->st, r);
	float best_other = 0.0f;
	for (int k = 0; k < A_COUNT; k++)
		if (k != A_PATROL && r.scores[k].feasible) best_other = std::max(best_other, r.scores[k].score);
	if (best_other < r.scores[A_PATROL].score + sim->st.cfg.utility.commit_margin) CHECK(kept == A_PATROL, "commitment holds the current action");
	// Failure memory lowers the score of what failed, more when it repeats, and is invalidated.
	sim->utility.remember_failure(sim->st, r, A_PATROL, 0, (uint8_t)Reject::NO_ROUTE);
	sim->utility.select(sim->st, r);
	float p1 = r.scores[A_PATROL].penalty;
	CHECK(p1 > 0.0f, "a failure penalises the action (%.2f)", p1);
	sim->utility.remember_failure(sim->st, r, A_PATROL, 0, (uint8_t)Reject::NO_ROUTE);
	sim->utility.select(sim->st, r);
	CHECK(r.scores[A_PATROL].penalty > p1, "repeated failure penalises more");
	sim->utility.remember_failure(sim->st, r, A_RELOAD, 0, (uint8_t)Reject::NO_RESERVE);
	int before = r.fail_count;
	sim->utility.invalidate(r, 1);
	CHECK(r.fail_count == before - 1, "an inventory change forgets reload failures");
	delete sim;
}

static void test_emergency_interrupt() {
	Id id;
	Sim *sim = ready_sim(22, id);
	ScavRecord &r = *sim->st.rec(id);
	r.rep = Rep::PHYSICAL;
	sim->runner.start(sim->st, r, A_PATROL, sim->utility, sim->groups, sim->inventory, sim->graph);
	r.action.commit_until = sim->st.now + 100.0;
	// Panic: fear and stress through the roof.
	r.psych.v[FEAR] = 100.0f;
	r.psych.v[STRESS] = 100.0f;
	r.psych.band = BREAKING;
	r.mem.seen(1000500, Vec3(8, 0, 0), 1.0f, sim->st.now);
	r.last_fire_t = sim->st.now;
	sim->utility.build_context(sim->st, r, sim->groups, sim->inventory);
	int pick = sim->utility.select(sim->st, r);
	CHECK(cfg_family(sim->st, pick) == Family::PANIC || pick != A_PATROL, "a breaking scav under fire drops its patrol (picked %s)", ACTION_NAMES[pick]);
	delete sim;
}

static void test_inventory_evaluator() {
	Id id;
	Sim *sim = ready_sim(23, id);
	ScavRecord &r = *sim->st.rec(id);
	float ammo[F_COUNT_] = {IK_AMMO, 50, 1, 1, 0, 0, 1};
	float wrong[F_COUNT_] = {IK_AMMO, 50, 1, 0, 0, 0, 1};
	CHECK(sim->inventory.desirability(sim->st, r, ammo) > sim->inventory.desirability(sim->st, r, wrong), "compatible ammunition beats the wrong calibre");
	r.sup.reserve = 0;
	float low = sim->inventory.desirability(sim->st, r, ammo);
	r.sup.reserve = 200;
	float high = sim->inventory.desirability(sim->st, r, ammo);
	CHECK(low > high, "ammunition matters more when short");
	float big[F_COUNT_] = {IK_OTHER, 1000, 30, 0, 0, 0, 1};
	r.sup.free_cells = 4;
	CHECK(sim->inventory.desirability(sim->st, r, big) == 0.0f, "what does not fit is not wanted");
	delete sim;
}

static void test_activation_and_stale_reports() {
	Sim *sim = make_sim(31);
	TestWorld w;
	double t = 0.0;
	Id player = sim->add_actor(ActorKind::PLAYER, FACTION_PLAYER, 1);
	sim->st.actors[player].pos = Vec3(400, 0, 0);
	SpawnDesc d;
	d.pos = Vec3(0, 0, 0);
	d.squad_key = "s";
	Id a = sim->spawn(d);
	run(*sim, w, 2.0, 0.1, &t);
	CHECK(sim->st.rec(a)->rep == Rep::ABSTRACT, "far scavs stay abstract");
	// Walk the player close, but in view of the spot: activation waits.
	sim->st.actors[player].pos = Vec3(60, 0, 0);
	w.sees = [](const Vec3 &) { return true; };
	run(*sim, w, 1.0, 0.1, &t);
	CHECK(sim->st.rec(a)->rep == Rep::ABSTRACT, "no materialising in the player's view at 60 m");
	CHECK(sim->st.metrics.deferred_activations > 0, "the deferral is counted");
	w.sees = [](const Vec3 &) { return false; };
	sim->st.requests.clear();
	run(*sim, w, 1.0, 0.1, &t);
	ScavRecord &r = *sim->st.rec(a);
	CHECK(r.rep == Rep::ACTIVATING, "activates once out of view (rep %s)", REP_NAMES[(int)r.rep]);
	bool asked = false;
	for (const Request &q : sim->st.requests) asked = asked || (q.type == Req::ACTIVATE && q.scav == a && q.gen == r.generation);
	CHECK(asked, "an ACTIVATE request carries the new generation");
	uint32_t gen = r.generation;
	sim->bind_body(a, gen - 1, 55);
	CHECK(r.rep == Rep::ACTIVATING, "a bind for an old generation is ignored");
	sim->bind_body(a, gen, 55);
	CHECK(r.rep == Rep::PHYSICAL, "binds with the right generation");
	CHECK(!sim->body_state(a, gen - 1, Vec3(), Vec3(), 0, false), "stale body reports are rejected");
	CHECK(sim->body_state(a, gen, Vec3(1, 0, 0), Vec3(), 0, false), "current reports are accepted");
	// Player leaves: released only after residency and calm, and not while seen.
	sim->st.actors[player].pos = Vec3(400, 0, 0);
	run(*sim, w, 2.0, 0.1, &t);
	CHECK(r.rep == Rep::PHYSICAL, "minimum residency holds the body");
	run(*sim, w, 15.0, 0.1, &t);
	CHECK(r.rep == Rep::ABSTRACT, "released when far and calm (rep %s)", REP_NAMES[(int)r.rep]);
	CHECK(r.generation > gen, "release bumps the generation");
	CHECK(!sim->body_event(a, gen, r.action.cmd_seq, BodyEvent::ARRIVED, Vec3(), Vec3(), 0, 0), "the old body's events are stale");
	delete sim;
}

static void test_group_activation_coherence() {
	Sim *sim = make_sim(32);
	TestWorld w;
	double t = 0.0;
	Id player = sim->add_actor(ActorKind::PLAYER, FACTION_PLAYER, 1);
	sim->st.actors[player].pos = Vec3(-100, 0, 0);
	SpawnDesc d;
	d.squad_key = "pair";
	d.pos = Vec3(0, 0, 0);
	Id a = sim->spawn(d);
	d.pos = Vec3(30, 0, 0);
	Id b = sim->spawn(d);
	sim->st.rec(a)->pos = Vec3(0, 0, 0);
	sim->st.rec(b)->pos = Vec3(30, 0, 0);
	sim->st.cfg.lod.activate_m = 110.0f; // a at 100 m is inside, b at 130 m is not
	run(*sim, w, 1.5, 0.1, &t);
	CHECK(sim->st.rec(a)->rep == Rep::ACTIVATING && sim->st.rec(b)->rep == Rep::ACTIVATING, "a group gets bodies together (a %s, b %s)", REP_NAMES[(int)sim->st.rec(a)->rep], REP_NAMES[(int)sim->st.rec(b)->rep]);
	delete sim;
}

static void test_offscreen_encounter() {
	Sim *sim = make_sim(41);
	sim->st.cfg.world.encounter_rate = 1.0f; // meet quickly for the test
	TestWorld w;
	double t = 0.0;
	SpawnDesc d;
	d.squad_key = "scavs";
	for (int i = 0; i < 2; i++) {
		d.pos = Vec3(i * 2.0f, 0, 0);
		sim->spawn(d);
	}
	d.squad_key = "mercs";
	d.faction = "mercenary";
	for (int i = 0; i < 2; i++) {
		d.pos = Vec3(5 + i * 2.0f, 0, 0);
		sim->spawn(d);
	}
	Supplies s;
	s.has_weapon = true;
	s.mag = 30;
	s.mag_cap = 30;
	s.reserve = 90;
	s.weapon_damage = 45.0f;
	s.free_cells = 10;
	s.total_cells = 20;
	for (ScavRecord &r : sim->st.records) sim->set_supplies(r.id, s);
	int spent = 0, corpses = 0, sounds = 0;
	for (int i = 0; i < 1800; i++) {
		t += 0.1;
		sim->tick(t, 0.1f, w);
		for (const Request &q : sim->st.requests) {
			if (q.type == Req::AMMO_SPENT) spent += q.i0;
			if (q.type == Req::CORPSE) corpses++;
			if (q.type == Req::SOUND) sounds++;
		}
		sim->st.requests.clear();
		sim->st.commands.clear();
	}
	int dead = 0;
	for (const ScavRecord &r : sim->st.records) dead += r.alive ? 0 : 1;
	if (std::getenv("SCAV_TRACE")) {
		for (const TraceEntry &e : sim->st.trace)
			if (e.kind == 1) std::printf("      %.1f %s\n", e.t, e.text.c_str());
	}
	CHECK(sim->st.metrics.encounters > 0, "hostile groups sharing a region meet");
	CHECK(spent > 0, "offscreen fights spend real ammunition (%d rounds)", spent);
	CHECK(sounds > 0, "offscreen fights are heard");
	CHECK(dead == corpses, "every offscreen death leaves a body (%d dead, %d corpses)", dead, corpses);
	std::printf("    encounter: %u encounters, %d rounds spent, %d dead\n", sim->st.metrics.encounters, spent, dead);
	delete sim;
}

static void test_needs_and_bleeding() {
	Sim *sim = make_sim(51);
	SpawnDesc d;
	Id a = sim->spawn(d);
	ScavRecord &r = *sim->st.rec(a);
	float h0 = r.hunger;
	sim->world.body_needs(sim->st, r, 600.0f);
	CHECK(r.hunger > h0, "hunger grows with time");
	r.inj.bleed = 1.0f;
	float hp = r.hp;
	sim->world.body_needs(sim->st, r, 10.0f);
	CHECK(r.hp < hp, "bleeding costs health");
	r.rep = Rep::PHYSICAL;
	sim->st.requests.clear();
	sim->world.body_needs(sim->st, r, 10.0f);
	bool pushed = false;
	for (const Request &q : sim->st.requests) pushed = pushed || q.type == Req::APPLY_HEALTH;
	CHECK(pushed, "a physical body is told about bleeding");
	delete sim;
}

static void test_cancellation() {
	Id id;
	Sim *sim = ready_sim(61, id);
	ScavRecord &r = *sim->st.rec(id);
	r.rep = Rep::PHYSICAL;
	r.generation = 3;
	sim->runner.start(sim->st, r, A_PATROL, sim->utility, sim->groups, sim->inventory, sim->graph);
	uint32_t key = KEY_LOOT | 9;
	sim->runner.reserve(sim->st, key, r.id, 30.0f);
	r.reserved = key;
	sim->st.commands.clear();
	sim->runner.cancel(sim->st, r, "test");
	CHECK(r.action.status == ActStatus::CANCELLED, "cancel stops the action");
	bool told = false;
	for (const Command &c : sim->st.commands) told = told || (c.type == Cmd::CANCEL && c.gen == r.generation);
	CHECK(told, "the body is told to stand down");
	CHECK(!sim->runner.reserved_by_other(sim->st, key, r.id + 1), "cancel releases reservations");
	delete sim;
}

static uint64_t state_hash(const Sim &sim) {
	uint64_t h = 1469598103934665603ull;
	auto mix = [&](const void *p, size_t n) {
		const unsigned char *c = (const unsigned char *)p;
		for (size_t i = 0; i < n; i++) h = (h ^ c[i]) * 1099511628211ull;
	};
	for (const ScavRecord &r : sim.st.records) {
		mix(&r.pos, sizeof(r.pos));
		mix(&r.action.id, 1);
		mix(r.psych.v, sizeof(r.psych.v));
		mix(&r.hp, sizeof(r.hp));
		mix(&r.region, sizeof(r.region));
		mix(&r.alive, 1);
	}
	return h;
}

static void test_simulation_determinism() {
	uint64_t hashes[2];
	for (int k = 0; k < 2; k++) {
		Sim *sim = make_sim(77);
		TestWorld w;
		w.walls.push_back({Vec3(100, 0, -5), Vec3(102, 4, 5)});
		Id player = sim->add_actor(ActorKind::PLAYER, FACTION_PLAYER, 1);
		sim->st.actors[player].pos = Vec3(50, 0, 30);
		SpawnDesc d;
		for (int i = 0; i < 12; i++) {
			d.squad_key = "g" + std::to_string(i / 3);
			d.faction = i < 6 ? "scavenger" : "mercenary";
			d.pos = Vec3(i * 30.0f, 0, 0);
			sim->spawn(d);
		}
		// Determinism is about state, not wall time: disable the budget so timing cannot reorder.
		sim->st.cfg.scheduler.adaptive = false;
		sim->st.cfg.scheduler.budget_ms = 1e6f;
		sim->st.metrics.budget_ms = 1e6;
		double t = 0.0;
		for (int i = 0; i < 1200; i++) {
			t += 1.0 / 30.0;
			sim->tick(t, 1.0f / 30.0f, w);
			sim->st.commands.clear();
			sim->st.requests.clear();
		}
		hashes[k] = state_hash(*sim);
		delete sim;
	}
	CHECK(hashes[0] == hashes[1], "the same seed and inputs reproduce the same state");
}

static void test_long_run_scheduler() {
	Sim *sim = make_sim(88, 30);
	TestWorld w;
	Id player = sim->add_actor(ActorKind::PLAYER, FACTION_PLAYER, 1);
	sim->st.actors[player].pos = Vec3(900, 0, 0);
	SpawnDesc d;
	for (int i = 0; i < 200; i++) {
		d.squad_key = "g" + std::to_string(i / 4);
		d.faction = (i / 4) % 3 == 0 ? "mercenary" : "scavenger";
		d.pos = Vec3((i % 30) * 60.0f, 0, 0);
		sim->spawn(d);
	}
	Supplies s;
	s.has_weapon = true;
	s.mag = 30;
	s.mag_cap = 30;
	s.reserve = 60;
	s.free_cells = 10;
	s.total_cells = 30;
	for (ScavRecord &r : sim->st.records) sim->set_supplies(r.id, s);
	double t = 0.0;
	std::vector<double> ticks;
	// Thirty simulated minutes at 30 ticks a second, player walking the chain.
	for (int i = 0; i < 30 * 60 * 30; i++) {
		t += 1.0 / 30.0;
		sim->st.actors[player].pos = Vec3(900.0f + 800.0f * std::sin((float)t / 200.0f), 0, 0);
		auto a = std::chrono::steady_clock::now();
		sim->tick(t, 1.0f / 30.0f, w);
		ticks.push_back(std::chrono::duration<double, std::milli>(std::chrono::steady_clock::now() - a).count());
		// Bind every requested body at once and release on request, like a perfect world layer.
		for (const Request &q : sim->st.requests) {
			if (q.type == Req::ACTIVATE) sim->bind_body(q.scav, q.gen, 1000 + q.scav);
		}
		sim->st.requests.clear();
		sim->st.commands.clear();
	}
	size_t alive = sim->registry.living(sim->st);
	double worst_latency = 0.0;
	for (int k = 0; k < (int)Tier::COUNT; k++) worst_latency = std::max(worst_latency, sim->st.metrics.tiers[k].latency_max);
	std::sort(ticks.begin(), ticks.end());
	double med = ticks[ticks.size() / 2], p99 = ticks[ticks.size() * 99 / 100], mx = ticks.back();
	std::printf("    long run: 200 records, %zu alive after 30 min; tick median %.3f ms, p99 %.3f ms, max %.3f ms; worst latency %.2f s; %u encounters, %u activations\n", alive, med, p99, mx, worst_latency, sim->st.metrics.encounters, sim->st.metrics.activations);
	for (const ScavRecord &r : sim->st.records) {
		CHECK(std::isfinite(r.pos.x) && std::isfinite(r.hp), "record %u state is finite", r.id);
		for (int k = 0; k < PSY_COUNT; k++) CHECK(r.psych.v[k] >= 0.0f && r.psych.v[k] <= 100.0f, "psychology in range");
		if (r.alive) CHECK(r.region < sim->st.regions.size(), "every living record is somewhere");
	}
	// Starvation bound: abstract decisions are at most 15 s apart, so nothing waits much longer.
	CHECK(worst_latency < 20.0, "no work starves (worst %.2f s)", worst_latency);
	delete sim;
}

static void test_config_validation() {
	Sim sim;
	SimConfig c = default_config();
	c.psych.thresholds[2] = 10.0f;
	c.lod.deactivate_m = 50.0f;
	c.groups.max_size = 9;
	std::vector<std::string> issues = sim.configure(c);
	CHECK(issues.size() >= 3, "bad values are reported (%d)", (int)issues.size());
	CHECK(sim.st.cfg.lod.deactivate_m > sim.st.cfg.lod.activate_m, "hysteresis restored");
	CHECK(sim.st.cfg.groups.max_size == 5, "group size clamped");
	CHECK(sim.configure(default_config()).empty(), "the factory configuration is valid");
}

static void test_squad_relevance() {
	Sim *sim = make_sim(17);
	SimState &s = sim->st;
	ScavRecord guard;
	guard.faction = s.cfg.factions.add("redline");
	Id near = sim->add_actor(ActorKind::PLAYER, FACTION_PLAYER, 1);
	Id far = sim->add_actor(ActorKind::PLAYER, FACTION_PLAYER, 2);
	s.actors[near].pos = Vec3(3, 0, 0);
	s.actors[far].pos = Vec3(310, 0, 0);
	CHECK(s.player_distance(Vec3()) == 3, "registration order does not hide near survivor");
	CHECK(s.player_distance(Vec3(311, 0, 0)) == 1, "second region stays active");
	s.actors[near].provoked_redline = true;
	CHECK(s.hostile(guard, s.actors[near]) && !s.hostile(guard, s.actors[far]), "provocation is individual");
	s.redline_alert = true;
	CHECK(s.hostile(guard, s.actors[far]), "faction alert extends hostility");
	s.actors[near].alive = false;
	CHECK(s.player_distance(Vec3()) == 310 && !s.hostile(guard, s.actors[near]), "inactive survivor excluded");
	sim->remove_actor(far);
	CHECK(s.player_distance(Vec3()) > 1e8f, "removed survivor excluded");
	delete sim;
}

int main() {
	struct T {
		const char *name;
		void (*fn)();
	} tests[] = {
			{"squad_relevance", test_squad_relevance},
			{"personality_determinism", test_personality_determinism},
			{"personality_distribution", test_personality_distribution},
			{"psychology", test_psychology},
			{"threat_memory", test_threat_memory},
			{"leadership", test_leadership},
			{"regions", test_regions},
			{"reservations", test_reservations},
			{"utility", test_utility},
			{"retaliation", test_retaliation},
			{"radio_lifecycle", test_radio_lifecycle},
			{"deferred_sight", test_deferred_sight},
			{"sight_budget_retry", test_sight_budget_retry},
			{"contact_evidence", test_contact_evidence},
			{"cover_contact", test_cover_contact},
			{"attacker_priority", test_attacker_priority},
			{"unprovoked_sight", test_unprovoked_sight},
			{"emergency_interrupt", test_emergency_interrupt},
			{"inventory_evaluator", test_inventory_evaluator},
			{"activation_and_stale_reports", test_activation_and_stale_reports},
			{"group_activation_coherence", test_group_activation_coherence},
			{"offscreen_encounter", test_offscreen_encounter},
			{"needs_and_bleeding", test_needs_and_bleeding},
			{"cancellation", test_cancellation},
			{"simulation_determinism", test_simulation_determinism},
			{"long_run_scheduler", test_long_run_scheduler},
			{"config_validation", test_config_validation},
	};
	for (const T &t : tests) {
		g_test = t.name;
		int before = g_failed;
		auto a = std::chrono::steady_clock::now();
		t.fn();
		double ms = std::chrono::duration<double, std::milli>(std::chrono::steady_clock::now() - a).count();
		std::printf("%s %s (%.0f ms)\n", g_failed == before ? "ok  " : "FAIL", t.name, ms);
	}
	std::printf("%d checks, %d failed\n", g_checks, g_failed);
	return g_failed == 0 ? 0 : 1;
}
