extends SceneTree
## Extract body-space gait curves once. NPCs never need a second skeleton or a mixer.
const A := preload("res://scripts/player/player_animator.gd")
const SAMPLES := 48

func _initialize() -> void:
	call_deferred("bake")

func bake() -> void:
	var anim := A.new()
	root.add_child(anim)
	anim.tree.active = false
	var player := anim._player
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	player.active = true
	var data := {}
	for id in A.STAND.keys()+A.CROUCH.keys():
		var samples := []
		player.play("travel/"+id)
		for n in SAMPLES:
			player.seek(float(n)/SAMPLES*player.current_animation_length,true)
			anim._read()
			var row := []
			for v: Vector3 in [anim.hip,anim.turn[A.HIPS].get_euler(),anim.turn[A.SPINE2].get_euler()]:
				for j in 3:
					row.append(snappedf(v[j],.00001))
			for leg in [A.THIGH_L,A.THIGH_R]:
				var ankle := A._flip(anim._skel.get_bone_global_pose(anim._bone[leg+2]).origin)
				row.append(snappedf(ankle.y,.00001))
				row.append(snappedf(anim.turn[leg+2].get_euler().x,.00001))
			samples.append(row)
		# Center each gait on its own mean. Stance drop belongs to the game.
		for axis in 3:
			var mean := 0.0
			for row in samples:
				mean += row[axis]/SAMPLES
			for row in samples:
				row[axis] = snappedf(row[axis]-mean,.00001)
		data[id] = samples
		print(id," ",samples[0]," ",samples[24])
	var out := FileAccess.open("res://data/human_gaits.json",FileAccess.WRITE)
	out.store_line(JSON.stringify(data))
	out.close()
	anim.free()
	quit()
