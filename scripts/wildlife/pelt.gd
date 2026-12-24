extends Node3D
## In-place skeletal clips drive the skin. The controller owns translation.
const COAT := preload("res://shaders/wildlife_coat.gdshader")
var player: AnimationPlayer
var rig: Skeleton3D
var neck: int
var head: int
var material: ShaderMaterial
var profile: Dictionary
var stage: Dictionary
var model: Node3D
var clock := 0.0
var elapsed := 0.0
var until_pose := 0.0
var last_wet := -1.0
var lean := 0.0
var base_neck := Quaternion.IDENTITY
var last_action := ""
var dying := false

func build(p: Dictionary, variant: Dictionary, apex: bool, phase: float) -> void:
	profile = p
	stage = variant
	clock = phase * TAU
	until_pose = phase*.1
	model = load("res://assets/wildlife/%s.glb" % p.model).instantiate()
	add_child(model)
	model.scale = Vector3.ONE * p.scale
	model.rotation.y = PI
	player = model.find_children("*","AnimationPlayer",true,false)[0]
	rig = model.find_children("*","Skeleton3D",true,false)[0]
	neck = rig.find_bone("neck2")
	head = rig.find_bone("head")
	base_neck = rig.get_bone_pose_rotation(neck)
	var skin: MeshInstance3D = model.find_children("*","MeshInstance3D",true,false)[0]
	var original: StandardMaterial3D = skin.mesh.surface_get_material(0)
	material = ShaderMaterial.new()
	material.shader = COAT
	material.set_shader_parameter("coat",original.albedo_texture)
	material.set_shader_parameter("nap",original.normal_texture)
	material.set_shader_parameter("finish",original.roughness_texture)
	material.set_shader_parameter("phase",phase)
	material.set_shader_parameter("tone",lerpf(.80,1.05,phase))
	material.set_shader_parameter("patch",variant.patch)
	material.set_shader_parameter("apex",apex)
	material.set_shader_parameter("shoulder", Vector3(0,p.height,p.length*.24)/p.scale)
	skin.material_override = material
	skin.visibility_range_end = preload("res://scripts/wildlife/habitat.gd").cfg.limits.show_m
	skin.visibility_range_end_margin = 16.
	skin.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for id in player.get_animation_list():
		if id in ["death","jump","RESET"]:
			continue
		var clip := player.get_animation(id)
		if clip.loop_mode == Animation.LOOP_NONE:
			clip.loop_mode = Animation.LOOP_LINEAR
	player.play("idle")
	player.seek(phase*player.get_animation("idle").length,true)
	base_neck = rig.get_bone_pose_rotation(neck)

func pose(dt: float, action: String, speed: float, normal: Vector3, distance: float, wet: float, progress: float) -> void:
	elapsed += dt
	# Keep motion and damage at physics rate. Spread distant skeleton work
	# over adjacent frames, taking a fresh pose immediately on a state change.
	var interval := .1 if distance>55 else .05 if distance>25 else 1./30. if distance>12 else 0.
	until_pose = minf(until_pose,interval)-dt
	if action == last_action and until_pose > .00001:
		return
	if until_pose<=.00001:
		until_pose = maxf(0.,until_pose)+interval
	last_action = action
	clock += elapsed
	if absf(wet-last_wet)>.005:
		material.set_shader_parameter("wet",wet)
		last_wet = wet
	var clip := "idle"
	var rate := 1.0
	if action == "dead":
		if player.has_animation("death"):
			clip = "death"
		else:
			# Roll about the ribs, settling the shoulder against the ground.
			var fall := smoothstep(.0,.8,progress)
			model.rotation.z = -fall*1.51
			var ribs := lerpf(profile.height,profile.width*.48,fall)
			model.position = Vector3(profile.height*sin(fall*1.51), ribs-profile.height*cos(fall*1.51),0)
			rate = 1.-fall
	elif speed > .16:
		clip = "run" if speed > float(profile.walk)*1.65 else "walk"
		rate = clampf(speed / float(profile[clip]),.46,1.65)
	elif action == "feed":
		clip = profile.forage
	elif action == "call" and player.has_animation("howl"):
		clip = "howl"
	if clip == "death" and dying and not player.is_playing():
		return
	dying = action == "dead"
	rig.set_bone_pose_rotation(neck,base_neck)
	if player.current_animation != clip:
		player.play(clip,.12)
	player.speed_scale = rate
	player.advance(elapsed)
	base_neck = rig.get_bone_pose_rotation(neck)
	# Undo the imported rest orientation so nod and cant use animal axes.
	var goal := float(stage.tilt)*(.8+.25*sin(clock*2.1))
	if action == "warn":
		goal += .32*progress
	elif action == "rush":
		goal += .34*cos(progress*PI)
	elif action in ["watch","stalk"]:
		goal += -.18 if action=="watch" else .16
	elif action == "hurt":
		goal -= .35
	lean = lerpf(lean,goal,1.-exp(-elapsed*13.))
	var axes := rig.get_bone_global_pose(neck).basis.orthonormalized().get_rotation_quaternion()
	var bend := Quaternion(Vector3.RIGHT,lean)*Quaternion(Vector3.FORWARD,stage.tilt)
	rig.set_bone_pose_rotation(neck,base_neck*axes.inverse()*bend*axes)
	quaternion = quaternion.slerp(Quaternion(Vector3.UP,normal),1.-exp(-elapsed*10.))
	elapsed = 0.


func head_center() -> Vector3:
	# The buck's head pivot is at the base of the antler, well above its eyes.
	var offset := Vector3(0,-.32,.18) if profile.model=="deer" else Vector3.ZERO
	return rig.to_global(rig.get_bone_global_pose(head) * offset)
