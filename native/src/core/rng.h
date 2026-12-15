#pragma once
// Deterministic random numbers. Every stream is derived from the raid seed and a stable
// purpose key, so adding a draw in one place never shifts another (repeatable personalities,
// replayable decisions).
#include "types.h"

namespace scav {

// PCG32 (O'Neill), small and statistically sound.
class Rng {
	uint64_t state_ = 0x853c49e6748fea9bull;
	uint64_t inc_ = 0xda3e39cb94b95bdbull;

public:
	Rng() = default;
	explicit Rng(uint64_t seed, uint64_t stream = 54) { reseed(seed, stream); }
	void reseed(uint64_t seed, uint64_t stream = 54) {
		state_ = 0;
		inc_ = (mix64(stream) << 1u) | 1u;
		next_u32();
		// Seed and stream both move the start state: PCG streams that share a start state are
		// correlated, which would correlate the personality modifiers.
		state_ += hash_combine(seed, stream);
		next_u32();
	}
	uint32_t next_u32() {
		uint64_t old = state_;
		state_ = old * 6364136223846793005ull + inc_;
		uint32_t xorshifted = (uint32_t)(((old >> 18u) ^ old) >> 27u);
		uint32_t rot = (uint32_t)(old >> 59u);
		return (xorshifted >> rot) | (xorshifted << ((32u - rot) & 31u));
	}
	// [0, 1)
	double next_double() { return (next_u32() >> 5) * (1.0 / 134217728.0); }
	float randf() { return (float)((next_u32() >> 8) * (1.0 / 16777216.0)); }
	float range(float lo, float hi) { return lo + (hi - lo) * randf(); }
	int range_i(int lo, int hi_inclusive) {
		if (hi_inclusive <= lo) return lo;
		uint32_t span = (uint32_t)(hi_inclusive - lo + 1);
		return lo + (int)(next_u32() % span);
	}
	bool chance(float p) { return randf() < p; }
	// Standard normal (Box-Muller).
	float normal() {
		double u1 = 1.0 - (next_u32() + 0.5) / 4294967296.0;
		double u2 = (next_u32() + 0.5) / 4294967296.0;
		return (float)(std::sqrt(-2.0 * std::log(u1)) * std::cos(6.283185307179586 * u2));
	}
	// Gamma(shape, 1) by Marsaglia-Tsang. shape > 0.
	double gamma(double shape) {
		if (shape < 1.0) {
			double u = (next_u32() + 0.5) / 4294967296.0;
			return gamma(1.0 + shape) * std::pow(u, 1.0 / shape);
		}
		double d = shape - 1.0 / 3.0;
		double c = 1.0 / std::sqrt(9.0 * d);
		for (;;) {
			double x, v;
			do {
				x = normal();
				v = 1.0 + c * x;
			} while (v <= 0.0);
			v = v * v * v;
			double u = (next_u32() + 0.5) / 4294967296.0;
			if (u < 1.0 - 0.0331 * x * x * x * x) return d * v;
			if (std::log(u) < 0.5 * x * x + d * (1.0 - v + std::log(v))) return d * v;
		}
	}
	// Beta(a, b) on (0, 1): bounded, so no artificial spikes at the ends.
	double beta(double a, double b) {
		double x = gamma(a);
		double y = gamma(b);
		return x / (x + y);
	}
};

// A uniform value in [-1, 1] that is stable for a key: used for bounded variation that
// must not change frame to frame.
inline float stable_noise(uint64_t a, uint64_t b, uint64_t c) {
	uint64_t h = hash_combine(hash_combine(a, b), c);
	return (float)((h >> 11) * (1.0 / 9007199254740992.0)) * 2.0f - 1.0f;
}

} // namespace scav
