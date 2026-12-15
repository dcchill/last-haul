#pragma once
// ThreatMemory: what one scav believes about hostiles. Bounded, attributed, decaying.
// A record is only "identified" (carries a target the scav may aim at) once visual evidence
// has built up; sounds, hits and radio calls give places to look, never a live target.
#include "config.h"
#include "rng.h"
#include "types.h"

namespace scav {

struct ThreatRecord {
	Id target = NONE; // the actor this record is about once identified (ident >= 1)
	Id candidate = NONE; // the actor the evidence came from, for accumulation only
	Vec3 pos; // last known feet position
	double time = 0.0; // when the evidence behind pos was observed
	double last_visual = -1e9; // last time this scav actually saw it
	float confidence = 0.0f; // belief that a hostile is at or near pos
	float uncertainty = 0.0f; // metres
	float threat = 0.0f; // perceived danger 0..1
	float ident = 0.0f; // identification 0..1
	Evidence evidence = Evidence::NONE;
	Source source = Source::SELF;
	Id informant = NONE;
	bool investigated = false;

	bool identified() const { return ident >= 1.0f && target != NONE; }
};

class ThreatMemory {
public:
	static constexpr int CAP = 4;
	ThreatRecord r[CAP];
	int count = 0;

	// Index of the record best matching an actor or place, or -1.
	int match(Id actor, const Vec3 &pos, float radius) const;
	// The record that matters most right now, or -1.
	int primary() const;
	ThreatRecord *get(int i) { return (i >= 0 && i < count) ? &r[i] : nullptr; }
	const ThreatRecord *get(int i) const { return (i >= 0 && i < count) ? &r[i] : nullptr; }

	// Evidence entry points. They return the record index they touched.
	int seen(Id actor, const Vec3 &pos, float threat, double now);
	int glimpse(Id actor, const Vec3 &pos, float ident, double now);
	int heard(const Vec3 &true_pos, float distance, float hearing, bool gunshot, Id actor_if_gunshot, Rng &rng, double now);
	int shot_at(const Vec3 &victim_pos, const Vec3 &dir_to_shooter, Rng &rng, double now);
	int communicated(const ThreatRecord &theirs, Id informant, double now);
	int body(const Vec3 &pos, double now);
	// Stores a copy of a record as is (group intel keeps reports verbatim, with attribution).
	int assign(const ThreatRecord &rec);

	// Confidence decays and uncertainty grows while unseen; stale records expire.
	void decay(float dt, float memory, const PerceptionConfig &cfg, double now);
	void remove(int i);
	void clear() { count = 0; }
	// Forget a vanished or dead actor safely.
	void drop_actor(Id actor);

private:
	int slot();
};

} // namespace scav
