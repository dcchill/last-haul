#pragma once
// Shared value types for the scav AI core. The core has no engine dependency: the Godot
// layer (src/godot) adapts it, and tests/ links it into a plain console program.
#include <cmath>
#include <cstdint>
#include <string>

namespace scav {

using Id = uint32_t; // Stable entity id. 0 is "none". Scav ids are 1..N; other actors are >= ACTOR_BASE.
constexpr Id NONE = 0;
constexpr Id ACTOR_BASE = 1000000;

struct Vec3 {
	float x = 0.0f, y = 0.0f, z = 0.0f;
	Vec3() = default;
	Vec3(float x_, float y_, float z_) : x(x_), y(y_), z(z_) {}
	Vec3 operator+(const Vec3 &o) const { return {x + o.x, y + o.y, z + o.z}; }
	Vec3 operator-(const Vec3 &o) const { return {x - o.x, y - o.y, z - o.z}; }
	Vec3 operator*(float s) const { return {x * s, y * s, z * s}; }
	float dot(const Vec3 &o) const { return x * o.x + y * o.y + z * o.z; }
	float length() const { return std::sqrt(x * x + y * y + z * z); }
	float length_sq() const { return x * x + y * y + z * z; }
	float flat_dist(const Vec3 &o) const { return std::sqrt((x - o.x) * (x - o.x) + (z - o.z) * (z - o.z)); }
	float dist(const Vec3 &o) const { return (*this - o).length(); }
	Vec3 flat() const { return {x, 0.0f, z}; }
	Vec3 normalized() const {
		float l = length();
		return l > 1e-6f ? Vec3(x / l, y / l, z / l) : Vec3(0, 0, 0);
	}
	static Vec3 lerp(const Vec3 &a, const Vec3 &b, float t) { return a + (b - a) * t; }
};

inline float clamp01(float v) { return v < 0.0f ? 0.0f : (v > 1.0f ? 1.0f : v); }
inline float clampf(float v, float lo, float hi) { return v < lo ? lo : (v > hi ? hi : v); }
inline float lerpf(float a, float b, float t) { return a + (b - a) * t; }
inline float move_toward(float v, float target, float step) {
	if (v < target) return v + step > target ? target : v + step;
	return v - step < target ? target : v - step;
}

// ------------------------------------------------------------------ personality

// The 20 persistent modifiers, each 0..100. Order is part of the save/trace format.
enum Mod : uint8_t {
	BRAVERY,
	AGGRESSION,
	CAUTION,
	DISCIPLINE,
	CURIOSITY,
	GREED,
	PERSISTENCE,
	LOYALTY,
	INDEPENDENCE,
	SELF_PRESERVATION,
	ACCURACY,
	REACTION_SPEED,
	WEAPON_PROFICIENCY,
	COMBAT_JUDGMENT,
	VISUAL_AWARENESS,
	HEARING,
	MEMORY,
	RESOURCEFULNESS,
	MEDICAL_PROFICIENCY,
	ENDURANCE,
	MOD_COUNT
};
extern const char *const MOD_NAMES[MOD_COUNT];

struct Personality {
	float v[MOD_COUNT] = {};
	// Normalised 0..1.
	float n(Mod m) const { return v[m] * 0.01f; }
};

// ------------------------------------------------------------------ psychology

enum Psy : uint8_t { FEAR, STRESS, CONFIDENCE, MORALE, SUSPICION, DESPERATION, FATIGUE, PSY_COUNT };
extern const char *const PSY_NAMES[PSY_COUNT];

enum StressBand : uint8_t { COMPOSED, UNEASY, STRESSED, PANICKED, BREAKING, BAND_COUNT };
extern const char *const BAND_NAMES[BAND_COUNT];

enum class PsyEvent : uint8_t {
	INJURED, // magnitude: share of max health lost
	ALLY_DIED,
	ALLY_INJURED,
	UNDER_FIRE,
	ENEMY_SPOTTED,
	ENEMY_DOWNED, // a hostile this scav fought went down
	OBJECTIVE_DONE,
	LOOT_FOUND,
	LEADER_LOST,
	ENV_DANGER, // a hazard right here (cold, fire, infected horde)
	NEAR_MISS,
	DISTURBANCE, // an unexplained sound or sight
	COUNT
};

extern const char *const PSYEVENT_NAMES[(int)PsyEvent::COUNT];

// ------------------------------------------------------------------ perception

enum class Evidence : uint8_t { NONE, GLIMPSE, SEEN, HEARD, GUNSHOT, SHOT_AT, COMMUNICATED, BODY, COUNT };
extern const char *const EVIDENCE_NAMES[(int)Evidence::COUNT];

// How this scav came to know a fact.
enum class Source : uint8_t { SELF, ALLY };

enum class Alert : uint8_t { UNAWARE, SUSPICIOUS, INVESTIGATING, DETECTED, ENGAGED, CONTACT_LOST, DISENGAGED, COUNT };
extern const char *const ALERT_NAMES[(int)Alert::COUNT];

// ------------------------------------------------------------------ representation and scheduling

enum class Rep : uint8_t { DORMANT, ABSTRACT, ACTIVATING, PHYSICAL, DEACTIVATING, DEAD, COUNT };
extern const char *const REP_NAMES[(int)Rep::COUNT];

enum class Tier : uint8_t { COMBAT, NEAR, FAR_PHYSICAL, ABSTRACT, DORMANT, COUNT };
extern const char *const TIER_NAMES[(int)Tier::COUNT];

enum class ActorKind : uint8_t { PLAYER, SCAV, INFECTED, BOSS, OTHER };

// What the physical body is standing as.
enum class Stance : uint8_t { STAND, CROUCH };

// ------------------------------------------------------------------ hashing

inline uint64_t mix64(uint64_t z) {
	z += 0x9E3779B97F4A7C15ull;
	z = (z ^ (z >> 30)) * 0xBF58476D1CE4E5B9ull;
	z = (z ^ (z >> 27)) * 0x94D049BB133111EBull;
	return z ^ (z >> 31);
}
inline uint64_t hash_combine(uint64_t a, uint64_t b) { return mix64(a ^ mix64(b + 0x632BE59BD9B4E019ull)); }
inline uint32_t hash_str(const std::string &s) {
	uint32_t h = 2166136261u;
	for (unsigned char c : s) {
		h ^= c;
		h *= 16777619u;
	}
	return h;
}

} // namespace scav
