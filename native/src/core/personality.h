#pragma once
// PersonalityGenerator: seeded, independent modifier generation. No archetypes, templates,
// gear-based scaling or forced correlations: each modifier has its own random stream derived
// from the raid seed and the scav id, so the same raid and id always give the same person.
#include "config.h"
#include "rng.h"
#include "types.h"

namespace scav {

uint64_t personality_seed(uint64_t raid_seed, Id scav_id);
Personality generate_personality(uint64_t raid_seed, Id scav_id, const PersonalityConfig &cfg);

// Derived capabilities. These are not extra modifiers; they read the 20 modifiers plus
// circumstances so that skills stay continuous and bounded.
struct Capability {
	float aim_sigma_deg; // angular aim error (one standard deviation)
	float reaction_s; // latency from identification to the first aimed shot
	float recoil_control; // 0..1, share of weapon recoil absorbed between shots
	float head_share; // share of aimed shots that go for the head
	float vision_mult; // multiplies vision range and identification speed
	float hearing_mult;
	float move_mult; // speed multiplier from legs and fatigue
	float burst_pause_s; // between bursts
};

struct CapabilityInputs {
	float stress = 0.0f; // 0..1
	float fear = 0.0f;
	float confidence = 0.5f;
	float fatigue = 0.0f;
	float head_injury = 0.0f, torso_injury = 0.0f, leg_injury = 0.0f;
	bool moving = false;
};

Capability derive_capability(const Personality &p, const CapabilityInputs &in);

} // namespace scav
