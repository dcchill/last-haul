extends RefCounted
const RECIPES := {
	"shop": ["checkout", "store_shelf", "display_case", "store_shelf", "water_cooler", "wall_clock"],
	"storeroom": ["shelf_metal", "boxes", "crate", "shelf_metal", "electrical_box"],
	"cellar": ["shelf_metal", "crate", "boxes", "barrel"],
	"office": ["desk", "filing_cabinet", "bookshelf", "trash_can", "wall_clock"],
	"bedroom": ["bed_single", "nightstand", "dresser", "wardrobe"],
	"kitchen": ["kitchen_counter", "fridge", "stove", "pantry_cabinet", "wall_clock"],
	"living_room": ["sofa", "bookshelf", "tv_stand", "armchair"],
	"bathroom": ["toilet", "bathroom_sink", "bathtub"],
	"workshop": ["workbench", "tool_chest", "shelf_metal", "tool_trolley"],
	"clinic": ["hospital_bed", "medical_cart", "pharma_fridge"],
	"hall": ["bench", "notice_board"],
	"landing": ["bench"],
}
const ALIASES := {"storage":"storeroom", "warehouse":"storeroom", "stockroom":"storeroom",
	"store":"shop", "retail":"shop", "garage":"workshop", "basement":"cellar",
	"living":"living_room", "lounge":"living_room", "hallway":"hall", "reception":"office", "infirmary":"clinic"}

static func floor_props() -> Array:
	var props := []
	for recipe: Array in RECIPES.values():
		for kind in recipe:
			if kind not in ["wall_clock","electrical_box"] and kind not in props: props.append(kind)
	props.sort()
	return props
