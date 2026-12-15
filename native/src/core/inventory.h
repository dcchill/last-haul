#pragma once
// Item feature layout shared by the core and the Godot layer (ScavSim.evaluate_items).
namespace scav {

enum ItemKind { IK_WEAPON, IK_AMMO, IK_MED, IK_BANDAGE, IK_FOOD, IK_WATER, IK_ARMOR, IK_HELMET, IK_VALUABLE, IK_OTHER, IK_COUNT };

enum ItemFeature {
	F_KIND, // ItemKind
	F_VALUE, // trader value of the whole stack
	F_CELLS, // grid cells it occupies
	F_COMPATIBLE, // ammo fits the carried weapon; for a weapon, the scav carries ammo for it
	F_WEAPON_SCORE, // weapon_score() of a weapon (the world layer computes it the same way for all)
	F_ARMOR, // protection 0..1 of armour or a helmet
	F_CONDITION, // durability 0..1
	F_COUNT_
};

} // namespace scav
