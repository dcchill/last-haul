#pragma once
// PsychologySystem: continuous temporary mental state. Events push values, elapsed time pulls
// them back toward a personality baseline. The base personality is read, never written.
#include "config.h"
#include "types.h"

namespace scav {

struct Psych {
	float v[PSY_COUNT] = {};
	uint8_t band = COMPOSED;
	double band_since = 0.0;
};

// What is going on around the scav right now, for the continuous pressures.
struct PsychContext {
	int exertion = 0; // 0 still, 1 walking, 2 running or fighting
	bool resting = false;
	bool threat = false; // a hostile is believed present
	bool alone = false; // no ally within reach
	float scarcity = 0.0f; // 0..1: ammunition, food, medicine running out
	float cold = 0.0f; // 0..1 cold stress
	float health = 1.0f;
};

float psych_baseline(const Personality &p, Psy which);
Psych initial_psych(const Personality &p);
void psych_event(Psych &s, const Personality &p, PsyEvent e, float magnitude, const PsychConfig &cfg);
void psych_update(Psych &s, const Personality &p, float dt, const PsychContext &ctx, const PsychConfig &cfg, double now);
// The personality-adjusted threshold for a band (1..4).
float band_threshold(const Personality &p, int band, const PsychConfig &cfg);
// 0 below the panic threshold, rising to 1 at the top of the scale.
float panic_level(const Psych &s, const Personality &p, const PsychConfig &cfg);

} // namespace scav
