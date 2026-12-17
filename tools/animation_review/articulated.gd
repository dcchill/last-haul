extends "res://tools/animation_review/review.gd"

# Travel limits are viewmodel offsets in metres. Validate against the assembled
# meshes, including attachment variants, before enabling a profile.
const PROFILES = {
	"rifle_m4_carbine": ["handle", 0.055, true],
	"rifle_ak47": ["handle", 0.055, true],
	"smg_hornet": ["handle", 0.055, true],
	"pistol_p9": ["slide", 0.035, false],
	"shotgun_farmhand": ["pump", 0.11, false],
}
var folder: String
var camera: Camera3D
var gun: Node3D
var hands := PlayerWeapons.ViewHands.new()

func xyz(v: Vector3) -> Array:
	return [v.x,v.y,v.z]

func write_file(name: String, data) -> void:
	var file := FileAccess.open(folder+"/"+name,FileAccess.WRITE)
	file.store_string(JSON.stringify(data,"",true,true))
	file.close()

func describe(stack) -> Dictionary:
	var settings: Array = PROFILES[stack.id]
	var info := {"item":stack.id,"kind":settings[0],"travel":settings[1],
		"hip":xyz(PlayerWeapons.HIP_POS),"build":WeaponParts.signature(stack),
		"anchors":{},"bounds":{},"rest":{},"missing":[],"trigger":false}
	for label in ["GripL","GripR","Sight","Muzzle"]:
		var anchor := gun.get_node_or_null(label) as Node3D
		if anchor:
			info.anchors[label] = xyz(anchor.position)
		else:
			info.missing.append(label)
	for label in ["Action","Mag","Trigger"]:
		var node := gun.get_node_or_null(label) as Node3D
		var corners := PackedVector3Array()
		if node:
			info.rest[label] = xyz(node.position)
			for child in node.find_children("*","MeshInstance3D",true,false):
				if not child.mesh or not child.visible:
					continue
				var box: AABB = child.get_aabb()
				for j in 8:
					corners.append(gun.to_local(child.to_global(box.get_endpoint(j))))
		if corners.is_empty():
			if label != "Trigger" or settings[2]:
				info.missing.append(label)
			continue
		var bounds := AABB(corners[0],Vector3.ZERO)
		for p in corners:
			bounds = bounds.expand(p)
		info.bounds[label] = [xyz(bounds.position),xyz(bounds.end)]
		if label == "Trigger":
			info.trigger = true
	return info

func _ready():
	var args := OS.get_cmdline_user_args()
	folder = args[0]
	setup_stage(args)
	camera = get_viewport().get_camera_3d()
	if args[1] == "audit":
		var profiles := {}
		for item in PROFILES:
			var stack := ItemStack.create(item)
			gun = WeaponModels.build_stack(stack,item != "rifle_ak47")
			add_child(gun)
			profiles[item] = describe(stack)
			gun.free()
		write_file("profiles.json",profiles)
	else:
		await render_job(args[1])
	get_tree().quit()

func render_job(_item: String):
	pass
