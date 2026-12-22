extends RefCounted
## Display sockets have real dimensions. Worn and fitted equipment stays at 1:1 scale.
const SLOTS := {"tray":"Long tray", "left":"Left", "center":"Middle", "right":"Right"}
const CENTERS := {
	"tray": Vector3(0,.806,-.127),
	"left": Vector3(-.464,.806,.229),
	"center": Vector3(0,.806,.229),
	"right": Vector3(.464,.806,.229),
}
const SETS := [
	{"title":"Night shift", "items":["val_watch","elec_radio","med_kit"],
		"note":"Put the watch where I can see it from the cot. I keep turning over to check."},
	{"title":"Sunday best", "items":["salvage_souvenir_medal","salvage_pocket_watch","salvage_antique_camera"],
		"note":"There's film left in the camera. I'll need a room I can get completely dark."},
	{"title":"Final approach", "items":["salvage_altimeter","salvage_compass_instrument","salvage_emergency_locator_beacon"],
		"note":"Took the batteries out of the beacon. The last place I want a search party is here."},
	{"title":"Company property", "items":["salvage_employee_identification_card","salvage_research_notebook","salvage_eidolon_data_cartridge"],
		"note":"The card has a hole punched through the corner. Somebody went to work that morning knowing it was their last day."},
	{"title":"Back roads", "items":["salvage_camping_cup","salvage_handheld_compass","salvage_flashlight"],
		"note":"The cup still smells like instant coffee. I think I'll leave it like that."},
	{"title":"Field issue", "items":["jcc_r7","med_jcc_mk3","jcc_gpn14"],
		"note":"A radio, a first aid kit and a way to see in the dark. I'd have taken a second first aid kit."},
]
const EXTRA := ["val_shard","val_collector_id","elec_radio_encrypted","key_collector_armory","key_eidolon_cache","key_eidolon_security","key_eidolon_proto"]

static func eligible(stack: ItemStack) -> bool:
	if not stack or stack.count != 1 or stack.max_stack() != 1 or stack.contents != null:
		return false
	return known_type(stack.id)

static func known_type(id: String) -> bool:
	if not ItemDB.has(id):
		return false
	if ItemDB.get_def(id).has("weapon") or id in EXTRA:
		return true
	for group in SETS:
		if id in group.items:
			return true
	return false

static func limit(slot: String) -> Vector3:
	return Vector3(1.37,.45,.395) if slot == "tray" else Vector3(.438,.45,.225)

static func model(stack: ItemStack, slot: String) -> Node3D:
	if slot not in CENTERS or not eligible(stack):
		return null
	var node := ItemModels.build_stack(stack)
	if not node:
		return null
	var bounds := ItemModels.visual_bounds(node)
	if bounds.size.z > bounds.size.x:
		node.rotate_y(PI * .5)
		bounds = ItemModels.visual_bounds(node)
	var size := limit(slot)
	if not bounds.has_volume() or bounds.size.x > size.x or bounds.size.y > size.y or bounds.size.z > size.z:
		node.free()
		return null
	node.position += CENTERS[slot] - Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z)
	node.name = slot
	return node

## Only visible information goes to visitors. Never include item history, tag, UID or condition.
static func preview(s: ItemStack) -> Dictionary:
	var face := {"id":s.id}
	if s.def().has("weapon"):
		face.finish = s.finish
		face.parts_version = WeaponParts.parts_version(s.id)
		face.rail_positions = s.rail_positions.duplicate(true)
		face.parts = {}
		for key in s.parts:
			face.parts[key] = {"id":s.parts[key].id, "finish":s.parts[key].finish}
	return face

static func install(host: Node3D, owned: Dictionary, guest: Dictionary) -> void:
	for slot in SLOTS:
		var stack: ItemStack = owned.get(slot)
		if not stack and guest.get(slot) is Dictionary:
			stack = ItemStack.from_dict(guest[slot])
		if stack:
			var item := model(stack, slot)
			if item:
				for mesh: MeshInstance3D in item.find_children("*","MeshInstance3D",true,false):
					mesh.visibility_range_end = 13.0
					mesh.visibility_range_end_margin = 2.0
				host.add_child(item)
