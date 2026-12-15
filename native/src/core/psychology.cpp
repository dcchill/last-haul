#include "psychology.h"

namespace scav {

float psych_baseline(const Personality &p, Psy which) {
	float skill = (p.n(ACCURACY) + p.n(WEAPON_PROFICIENCY) + p.n(COMBAT_JUDGMENT)) / 3.0f;
	switch (which) {
		case FEAR: return 4.0f + 10.0f * (1.0f - p.n(BRAVERY));
		case STRESS: return 6.0f + 9.0f * (1.0f - p.n(DISCIPLINE));
		case CONFIDENCE: return 35.0f + 30.0f * (0.4f * p.n(BRAVERY) + 0.6f * skill);
		case MORALE: return 55.0f + 15.0f * (0.5f * p.n(LOYALTY) + 0.5f * p.n(DISCIPLINE));
		default: return 0.0f;
	}
}

Psych initial_psych(const Personality &p) {
	Psych s;
	for (int i = 0; i < PSY_COUNT; i++) s.v[i] = psych_baseline(p, (Psy)i);
	return s;
}

static void add(Psych &s, Psy which, float amount) {
	s.v[which] = clampf(s.v[which] + amount, 0.0f, 100.0f);
}

void psych_event(Psych &s, const Personality &p, PsyEvent e, float m, const PsychConfig &cfg) {
	float I = cfg.impulse[(int)e];
	float brave = p.n(BRAVERY), disc = p.n(DISCIPLINE), loyal = p.n(LOYALTY);
	switch (e) {
		case PsyEvent::INJURED:
			add(s, FEAR, I * m * (1.3f - brave));
			add(s, STRESS, I * m * (1.2f - 0.6f * disc) * 0.8f);
			add(s, CONFIDENCE, -I * m * 0.4f);
			add(s, MORALE, -I * m * 0.2f);
			break;
		case PsyEvent::ALLY_DIED:
			add(s, FEAR, I * (1.2f - brave) * 0.8f);
			add(s, STRESS, I * (1.2f - 0.5f * disc) * 0.6f);
			add(s, MORALE, -I * (0.5f + 0.8f * loyal) * 0.8f);
			add(s, CONFIDENCE, -I * 0.3f);
			break;
		case PsyEvent::ALLY_INJURED:
			add(s, STRESS, I * 0.5f * (0.5f + loyal));
			add(s, FEAR, I * 0.3f * (1.0f - brave));
			break;
		case PsyEvent::UNDER_FIRE:
			add(s, FEAR, I * (1.2f - brave) * m);
			add(s, STRESS, I * (1.1f - 0.6f * disc) * m);
			break;
		case PsyEvent::ENEMY_SPOTTED:
			add(s, STRESS, I * (1.0f - 0.5f * disc) * 0.8f);
			add(s, FEAR, I * 0.5f * (1.0f - brave));
			s.v[SUSPICION] = s.v[SUSPICION] < 60.0f ? 60.0f : s.v[SUSPICION];
			break;
		case PsyEvent::ENEMY_DOWNED:
			add(s, CONFIDENCE, I);
			add(s, FEAR, -I * 0.6f);
			add(s, STRESS, -I * 0.4f);
			add(s, MORALE, I * 0.5f);
			break;
		case PsyEvent::OBJECTIVE_DONE:
			add(s, MORALE, I);
			add(s, STRESS, -I * 0.5f);
			add(s, CONFIDENCE, I * 0.3f);
			break;
		case PsyEvent::LOOT_FOUND:
			add(s, MORALE, I * (0.5f + p.n(GREED)));
			add(s, DESPERATION, -I);
			break;
		case PsyEvent::LEADER_LOST:
			add(s, MORALE, -I * (0.5f + 0.5f * loyal));
			add(s, STRESS, I * 0.6f * (1.0f - 0.5f * disc));
			break;
		case PsyEvent::ENV_DANGER:
			add(s, STRESS, I * m);
			add(s, FEAR, I * m * 0.5f * (1.0f - brave));
			break;
		case PsyEvent::NEAR_MISS:
			add(s, FEAR, I * (1.1f - brave));
			add(s, STRESS, I * 0.6f);
			break;
		case PsyEvent::DISTURBANCE:
			add(s, SUSPICION, I * m * (0.6f + 0.4f * p.n(CURIOSITY) + 0.4f * p.n(CAUTION)));
			break;
		default: break;
	}
}

float band_threshold(const Personality &p, int band, const PsychConfig &cfg) {
	if (band <= 0) return 0.0f;
	if (band > 4) band = 4;
	// Steadier people reach each band later; the spread is a few points, not a class.
	float shift = (p.n(DISCIPLINE) - 0.5f) * 8.0f + (p.n(BRAVERY) - 0.5f) * 6.0f;
	return clampf(cfg.thresholds[band - 1] + shift, 5.0f, 98.0f);
}

float panic_level(const Psych &s, const Personality &p, const PsychConfig &cfg) {
	if (s.band < PANICKED) return 0.0f;
	float t = band_threshold(p, PANICKED, cfg);
	return clamp01((s.v[STRESS] - t) / (100.0f - t) * 0.8f + 0.2f);
}

static void toward(Psych &s, Psy which, float target, float rate, float dt) {
	s.v[which] = clampf(move_toward(s.v[which], target, rate * dt), 0.0f, 100.0f);
}

void psych_update(Psych &s, const Personality &p, float dt, const PsychContext &ctx, const PsychConfig &cfg, double now) {
	if (dt <= 0.0f) return;
	float brave = p.n(BRAVERY), disc = p.n(DISCIPLINE), endure = p.n(ENDURANCE);
	float danger = ctx.threat ? 0.35f : 1.0f;
	// Fear settles toward its baseline, slowly while a threat is around.
	float fear_base = psych_baseline(p, FEAR);
	toward(s, FEAR, fear_base, cfg.recovery[FEAR] * (0.6f + 0.8f * brave) * danger, dt);
	// Fear above baseline feeds stress; isolation in danger adds to it.
	float excess = s.v[FEAR] - fear_base;
	if (excess > 0.0f) add(s, STRESS, excess * 0.04f * (1.0f - 0.5f * disc) * dt);
	if (ctx.threat && ctx.alone) add(s, STRESS, cfg.isolation * (1.0f - p.n(INDEPENDENCE) * 0.7f) * dt * 10.0f);
	if (ctx.cold > 0.3f) add(s, STRESS, (ctx.cold - 0.3f) * 0.2f * dt);
	toward(s, STRESS, psych_baseline(p, STRESS), cfg.recovery[STRESS] * (0.6f + 0.8f * disc) * (ctx.threat ? 0.4f : 1.0f), dt);
	// Confidence follows health; morale follows supplies.
	float conf_target = psych_baseline(p, CONFIDENCE) * (0.55f + 0.45f * ctx.health);
	toward(s, CONFIDENCE, conf_target, cfg.recovery[CONFIDENCE], dt);
	float morale_target = psych_baseline(p, MORALE) * (1.0f - 0.35f * ctx.scarcity);
	toward(s, MORALE, morale_target, cfg.recovery[MORALE], dt);
	// Suspicion fades as nothing more happens; persistent people hold on longer.
	toward(s, SUSPICION, 0.0f, cfg.recovery[SUSPICION] * (1.2f - 0.5f * p.n(PERSISTENCE)) * (ctx.threat ? 0.2f : 1.0f), dt);
	// Desperation tracks hardship.
	float hardship = clamp01(0.5f * ctx.scarcity + 0.35f * (1.0f - ctx.health) + 0.3f * ctx.cold);
	float desp_target = 100.0f * hardship * (1.0f - 0.3f * disc);
	float desp_rate = s.v[DESPERATION] < desp_target ? 0.5f : cfg.recovery[DESPERATION];
	toward(s, DESPERATION, desp_target, desp_rate, dt);
	// Fatigue: exertion builds it, rest recovers it. Endurance governs both.
	if (ctx.resting || ctx.exertion == 0) {
		float rate = (ctx.resting ? cfg.fatigue_rest : cfg.fatigue_rest * 0.3f) * (0.6f + 0.8f * endure);
		add(s, FATIGUE, -rate * dt);
	} else {
		float rate = (ctx.exertion >= 2 ? cfg.fatigue_exert : cfg.fatigue_walk) * (1.3f - endure);
		add(s, FATIGUE, rate * dt);
	}
	// Stress band with personality thresholds and hysteresis: rise at once, fall only once
	// clearly below the threshold.
	int target = COMPOSED;
	for (int b = BREAKING; b >= UNEASY; b--) {
		if (s.v[STRESS] >= band_threshold(p, b, cfg)) {
			target = b;
			break;
		}
	}
	if (target > s.band) {
		s.band = (uint8_t)target;
		s.band_since = now;
	} else if (target < s.band) {
		if (s.v[STRESS] < band_threshold(p, s.band, cfg) - cfg.hysteresis) {
			s.band = (uint8_t)(s.band - 1);
			s.band_since = now;
		}
	}
}

} // namespace scav
