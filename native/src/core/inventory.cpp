// InventoryEvaluator: what a scav wants from what it finds. The world layer owns the real item
// stacks; it describes each candidate item with a feature vector and moves items best-first in
// the order these scores give, while they fit. Personality shapes the wants (greed for value,
// resourcefulness for noticing what is useful, medical proficiency for knowing medicine).
#include "inventory.h"
#include "sim.h"

#include <algorithm>
#include <cmath>

namespace scav {

float InventoryEvaluator::desirability(const SimState &s, const ScavRecord &r, const float *f) const {
	(void)s;
	const Supplies &sp = r.sup;
	int kind = (int)f[F_KIND];
	float value = std::max(0.0f, f[F_VALUE]);
	float cells = std::max(1.0f, f[F_CELLS]);
	float greed = r.pers.n(GREED);
	float resource = r.pers.n(RESOURCEFULNESS);
	float medical = r.pers.n(MEDICAL_PROFICIENCY);
	float health = r.hp / std::max(r.max_hp, 1.0f);
	// How much the item is worth to sell, as a want: everyone takes a little, the greedy more.
	float worth = clamp01(std::log10(1.0f + value) / 4.5f) * (0.15f + 0.6f * greed);
	float use = 0.0f;
	switch (kind) {
	case IK_WEAPON: {
		float score = f[F_WEAPON_SCORE];
		bool has_ammo = f[F_COMPATIBLE] > 0.5f;
		if (!sp.has_weapon) use = 0.75f + 0.25f * (has_ammo ? 1.0f : 0.0f);
		else if (score > sp.weapon_score * 1.1f + 0.03f) use = 0.35f + 0.45f * clamp01((score - sp.weapon_score) * 2.0f) + (has_ammo ? 0.15f : -0.2f);
		else if (score > sp.alt_weapon_score) use = 0.12f + 0.1f * resource; // a spare
		use *= 0.6f + 0.4f * f[F_CONDITION];
		break;
	}
	case IK_AMMO: {
		if (f[F_COMPATIBLE] > 0.5f) {
			float carried = sp.mag_cap > 0 ? (float)sp.reserve / (4.0f * sp.mag_cap) : 1.0f;
			use = 0.3f + 0.65f * (1.0f - clamp01(carried));
		} else {
			use = 0.04f + 0.08f * resource; // trade goods
		}
		break;
	}
	case IK_MED: {
		float want = sp.meds == 0 ? 0.45f : 0.2f / sp.meds;
		use = 0.2f + want + 0.35f * (1.0f - health) + 0.1f * medical;
		break;
	}
	case IK_BANDAGE: {
		float want = sp.bandages == 0 ? 0.4f : 0.15f / sp.bandages;
		use = 0.2f + want + 0.4f * r.inj.bleed + 0.1f * medical;
		break;
	}
	case IK_FOOD: use = 0.15f + (sp.food == 0 ? 0.3f : 0.1f / sp.food) + 0.45f * r.hunger; break;
	case IK_WATER: use = 0.15f + (sp.water == 0 ? 0.3f : 0.1f / sp.water) + 0.45f * r.thirst; break;
	case IK_ARMOR: use = f[F_ARMOR] > sp.armor + 0.05f ? 0.4f + 0.5f * (f[F_ARMOR] - sp.armor) : 0.03f; break;
	case IK_HELMET: use = f[F_ARMOR] > sp.helmet + 0.05f ? 0.35f + 0.5f * (f[F_ARMOR] - sp.helmet) : 0.03f; break;
	case IK_VALUABLE: use = 0.0f; break;
	default: use = 0.02f + 0.06f * resource; break;
	}
	// Resourceful scavs see the use in more things; careless ones grab what shines.
	use *= 0.75f + 0.5f * resource;
	float v = clamp01(use) + worth;
	// Room matters: bulky items lose out when space is short.
	float free = (float)std::max(0, sp.free_cells);
	if (kind != IK_WEAPON && kind != IK_ARMOR && kind != IK_HELMET) {
		if (cells > free) return 0.0f;
		float tight = 1.0f - clamp01(free / std::max(1.0f, (float)sp.total_cells));
		v *= 1.0f - 0.5f * tight * clamp01(cells / 6.0f);
	}
	return clamp01(v);
}

float InventoryEvaluator::target_appeal(const SimState &s, const ScavRecord &r, const LootTarget &t) const {
	(void)s;
	if (!t.exists || t.items <= 0) return 0.0f;
	float space = r.sup.total_cells > 0 ? clamp01((float)r.sup.free_cells / r.sup.total_cells) : 0.0f;
	if (space <= 0.02f) return 0.0f;
	float value = clamp01(std::log10(1.0f + t.value) / 4.0f);
	float greed = r.pers.n(GREED);
	float need = 0.0f;
	if (r.sup.mag_cap > 0) need = std::max(need, 1.0f - clamp01((float)(r.sup.mag + r.sup.reserve) / (3.0f * r.sup.mag_cap)));
	if (!r.sup.has_weapon) need = 1.0f;
	need = std::max(need, std::max(r.hunger, r.thirst) * 0.7f);
	if (r.sup.meds == 0) need = std::max(need, 0.4f);
	// A body is more likely to hold a weapon and ammunition; a container more likely food.
	float body = t.body ? 0.15f + 0.25f * need : 0.0f;
	float v = 0.25f + 0.35f * value * (0.4f + 0.6f * greed) + 0.3f * need + body;
	return clamp01(v * (0.4f + 0.6f * space));
}

} // namespace scav
