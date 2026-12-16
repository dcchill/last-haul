#include "threat_memory.h"

namespace scav {

// A firm sighting this fresh is kept against vaguer evidence.
static constexpr double SEEN_GUARD_S = 2.0;

int ThreatMemory::match(Id actor, const Vec3 &pos, float radius) const {
	int best = -1;
	float best_d = 1e9f;
	for (int i = 0; i < count; i++) {
		const ThreatRecord &t = r[i];
		if (actor != NONE && (t.target == actor || t.candidate == actor)) return i;
		// Two nearby actors cannot borrow each other's identification progress.
		if (actor != NONE && (t.target != NONE || t.candidate != NONE)) continue;
		float d = t.pos.flat_dist(pos);
		if (d <= radius + t.uncertainty && d < best_d) {
			best = i;
			best_d = d;
		}
	}
	return best;
}

int ThreatMemory::primary() const {
	int best = -1;
	float best_s = -1.0f;
	for (int i = 0; i < count; i++) {
		const ThreatRecord &t = r[i];
		float s = t.confidence * (0.4f + 0.6f * t.threat) + (t.identified() ? 0.3f : 0.0f);
		if (s > best_s) {
			best_s = s;
			best = i;
		}
	}
	return best;
}

int ThreatMemory::slot() {
	if (count < CAP) {
		r[count] = ThreatRecord();
		return count++;
	}
	int worst = 0;
	for (int i = 1; i < count; i++) {
		if (r[i].confidence < r[worst].confidence) worst = i;
	}
	r[worst] = ThreatRecord();
	return worst;
}

int ThreatMemory::seen(Id actor, const Vec3 &pos, float threat, double now) {
	int i = match(actor, pos, 3.0f);
	if (i < 0) i = slot();
	ThreatRecord &t = r[i];
	t.target = actor;
	t.candidate = actor;
	t.pos = pos;
	t.time = now;
	t.last_visual = now;
	t.confidence = 1.0f;
	t.uncertainty = 0.4f;
	t.threat = threat > t.threat ? threat : lerpf(t.threat, threat, 0.3f);
	t.ident = 1.0f;
	t.evidence = Evidence::SEEN;
	t.source = Source::SELF;
	t.informant = NONE;
	t.investigated = false;
	return i;
}

int ThreatMemory::glimpse(Id actor, const Vec3 &pos, float ident, double now) {
	int i = match(actor, pos, 4.0f);
	if (i < 0) i = slot();
	ThreatRecord &t = r[i];
	t.candidate = actor;
	if (t.ident < ident) t.ident = ident;
	if (!(t.identified() && now - t.last_visual < SEEN_GUARD_S)) {
		t.pos = pos;
		t.time = now;
		t.uncertainty = 2.0f;
	}
	float c = 0.25f + 0.5f * ident;
	if (t.confidence < c) t.confidence = c;
	if (t.evidence == Evidence::NONE || t.evidence == Evidence::HEARD) t.evidence = Evidence::GLIMPSE;
	t.source = Source::SELF;
	t.investigated = false;
	return i;
}

int ThreatMemory::heard(const Vec3 &true_pos, float distance, float hearing, bool gunshot, Id actor, Rng &rng, double now) {
	// A sound places its source roughly; the error grows with distance and is never zero.
	float err = (0.8f > 0.1f * distance ? 0.8f : 0.1f * distance) * lerpf(1.4f, 0.7f, clamp01(hearing));
	float ang = rng.range(0.0f, 6.2831853f);
	float mag = err * rng.range(0.6f, 1.0f);
	Vec3 guess = true_pos + Vec3(std::cos(ang) * mag, 0.0f, std::sin(ang) * mag);
	int i = match(gunshot ? actor : NONE, guess, err + 3.0f);
	if (i >= 0) {
		ThreatRecord &t = r[i];
		if (t.identified() && now - t.last_visual < SEEN_GUARD_S) {
			return i;
		}
		t.pos = guess;
		t.time = now;
		t.uncertainty = err;
		float c = gunshot ? 0.7f : 0.4f;
		if (t.confidence < c) t.confidence = c;
		if (gunshot) t.threat = t.threat > 0.7f ? t.threat : 0.7f;
		t.investigated = false;
		return i;
	}
	i = slot();
	ThreatRecord &t = r[i];
	t.pos = guess;
	t.time = now;
	t.uncertainty = err;
	t.confidence = gunshot ? 0.7f : 0.4f;
	t.threat = gunshot ? 0.7f : 0.25f;
	t.evidence = gunshot ? Evidence::GUNSHOT : Evidence::HEARD;
	// A gunshot is a hostile act, but who fired is not known: never identified by sound.
	t.candidate = gunshot ? actor : NONE;
	t.source = Source::SELF;
	return i;
}

int ThreatMemory::shot_at(const Vec3 &victim_pos, const Vec3 &dir_to_shooter, Rng &rng, double now) {
	Vec3 flat = dir_to_shooter.flat().normalized();
	if (flat.length_sq() < 0.01f) flat = Vec3(0, 0, -1);
	float dist = rng.range(8.0f, 22.0f);
	Vec3 guess = victim_pos + flat * dist;
	int i = match(NONE, guess, 8.0f);
	if (i >= 0 && r[i].identified() && now - r[i].last_visual < SEEN_GUARD_S) return i;
	if (i < 0) i = slot();
	ThreatRecord &t = r[i];
	t.pos = guess;
	t.time = now;
	t.uncertainty = 6.0f;
	t.confidence = t.confidence > 0.8f ? t.confidence : 0.8f;
	t.threat = 0.9f;
	t.evidence = Evidence::SHOT_AT;
	t.source = Source::SELF;
	t.investigated = false;
	return i;
}

int ThreatMemory::communicated(const ThreatRecord &theirs, Id informant, double now) {
	int i = match(theirs.target, theirs.pos, theirs.uncertainty + 4.0f);
	if (i >= 0) {
		ThreatRecord &t = r[i];
		// Our own fresher knowledge wins over a radio call, and a report already heard is not
		// news (repeat delivery must not reset "investigated").
		if (t.time >= theirs.time) return i;
		if (t.identified() && now - t.last_visual < SEEN_GUARD_S) return i;
	} else {
		i = slot();
	}
	ThreatRecord &t = r[i];
	t.pos = theirs.pos;
	t.time = theirs.time;
	t.uncertainty = theirs.uncertainty + 2.0f;
	t.confidence = theirs.confidence * 0.8f;
	t.threat = theirs.threat;
	// A teammate can say who it is, but the scav has not seen it: it may search, not aim.
	t.target = theirs.identified() ? theirs.target : NONE;
	t.candidate = theirs.candidate;
	t.ident = theirs.identified() ? 0.6f : 0.0f;
	t.evidence = Evidence::COMMUNICATED;
	t.source = Source::ALLY;
	t.informant = informant;
	t.investigated = false;
	return i;
}

int ThreatMemory::body(const Vec3 &pos, double now) {
	int i = match(NONE, pos, 6.0f);
	if (i < 0) i = slot();
	ThreatRecord &t = r[i];
	if (t.evidence == Evidence::NONE) {
		t.pos = pos;
		t.time = now;
		t.uncertainty = 15.0f;
		t.confidence = 0.35f;
		t.threat = 0.5f;
		t.evidence = Evidence::BODY;
		t.source = Source::SELF;
	}
	return i;
}

int ThreatMemory::assign(const ThreatRecord &rec) {
	int i = match(rec.target != NONE ? rec.target : rec.candidate, rec.pos, rec.uncertainty + 2.0f);
	if (i >= 0 && r[i].time > rec.time) return i;
	if (i < 0) i = slot();
	r[i] = rec;
	return i;
}

void ThreatMemory::decay(float dt, float memory, const PerceptionConfig &cfg, double now) {
	float rate = cfg.memory_decay * (1.6f - clamp01(memory));
	for (int i = count - 1; i >= 0; i--) {
		ThreatRecord &t = r[i];
		bool seen_now = now - t.last_visual < 0.35;
		if (!seen_now) {
			t.confidence -= rate * dt;
			t.uncertainty += (t.identified() ? cfg.uncertainty_growth : cfg.uncertainty_growth * 0.4f) * dt;
			if (t.uncertainty > 60.0f) t.uncertainty = 60.0f;
		}
		if (t.confidence < cfg.expire_confidence) remove(i);
	}
}

void ThreatMemory::remove(int i) {
	if (i < 0 || i >= count) return;
	for (int k = i; k < count - 1; k++) r[k] = r[k + 1];
	count--;
}

void ThreatMemory::drop_actor(Id actor) {
	for (int i = count - 1; i >= 0; i--) {
		if (r[i].target == actor || r[i].candidate == actor) {
			// Keep the place (bodies and fights leave traces) but lose the identity.
			if (r[i].target == actor) r[i].target = NONE;
			if (r[i].candidate == actor) r[i].candidate = NONE;
			r[i].ident = 0.0f;
			r[i].confidence *= 0.5f;
			if (r[i].confidence < 0.1f) remove(i);
		}
	}
}

} // namespace scav
