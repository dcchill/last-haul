#include "personality.h"

namespace scav {

uint64_t personality_seed(uint64_t raid_seed, Id scav_id) {
	return hash_combine(hash_combine(raid_seed, 0x5CA7u), scav_id);
}

Personality generate_personality(uint64_t raid_seed, Id scav_id, const PersonalityConfig &cfg) {
	Personality p;
	double c = cfg.concentration < 1.0f ? 1.0 : cfg.concentration;
	uint64_t base = personality_seed(raid_seed, scav_id);
	for (int m = 0; m < MOD_COUNT; m++) {
		// One stream per modifier: generating, reordering or adding a modifier never shifts another.
		Rng r(base, 1000 + m);
		p.v[m] = (float)(100.0 * r.beta(c, c));
	}
	return p;
}

Capability derive_capability(const Personality &p, const CapabilityInputs &in) {
	Capability c;
	float acc = p.n(ACCURACY);
	float prof = p.n(WEAPON_PROFICIENCY);
	float react = p.n(REACTION_SPEED);
	float judge = p.n(COMBAT_JUDGMENT);
	float disc = p.n(DISCIPLINE);
	// Skill: a calibrated base of 1.4 degrees for an average shooter, 0.75x to 1.6x by skill.
	float skill = clamp01(acc * 0.65f + prof * 0.35f);
	float sigma = 1.4f * lerpf(1.6f, 0.75f, skill);
	// Psychological and physical penalties, continuous and bounded.
	float shaken = clamp01(in.stress * (1.0f - 0.5f * disc) + in.fear * 0.4f);
	sigma *= 1.0f + 0.7f * shaken * shaken;
	sigma *= 1.0f + 0.35f * (1.0f - in.confidence) * (1.0f - disc);
	sigma *= 1.0f + 0.45f * in.fatigue * (1.0f - 0.5f * p.n(ENDURANCE));
	sigma *= 1.0f + 0.8f * in.head_injury + 0.35f * in.torso_injury;
	if (in.moving) sigma *= 1.0f + 0.6f * (1.0f - 0.5f * prof);
	c.aim_sigma_deg = clampf(sigma, 0.6f, 6.0f);
	float latency = lerpf(1.05f, 0.25f, react);
	latency *= 1.0f + 0.5f * shaken + 0.3f * in.head_injury;
	c.reaction_s = clampf(latency, 0.18f, 2.2f);
	c.recoil_control = clampf(0.25f + 0.6f * prof - 0.2f * in.fatigue - 0.25f * in.torso_injury, 0.05f, 0.9f);
	c.head_share = clampf(0.03f + 0.10f * acc * judge, 0.02f, 0.14f);
	c.vision_mult = clampf(lerpf(0.8f, 1.2f, p.n(VISUAL_AWARENESS)) * (1.0f - 0.25f * in.head_injury), 0.5f, 1.3f);
	c.hearing_mult = clampf(lerpf(0.75f, 1.3f, p.n(HEARING)) * (1.0f - 0.3f * in.head_injury), 0.4f, 1.4f);
	c.move_mult = clampf(1.0f - 0.45f * in.leg_injury - 0.15f * in.fatigue * (1.0f - 0.5f * p.n(ENDURANCE)), 0.45f, 1.0f);
	c.burst_pause_s = clampf(lerpf(1.3f, 0.6f, disc * 0.5f + judge * 0.5f) * (1.0f + 0.4f * shaken), 0.4f, 2.0f);
	return c;
}

} // namespace scav
