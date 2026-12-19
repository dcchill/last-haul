extends RefCounted
## One listener mix. Each zone keeps its own emitters and announcement queue.
## Leave the player's hearing effects and the shared bus configuration alone.
const BEDS := {
	"A":"hum", "B":"buzz", "C":"fridge", "D":"generator", "E":"buzz", "F":"fridge",
	"G":"hum", "H":"generator", "B1":"drip", "B2":"fridge", "B3":"generator",
}
var beds := {}
var next := 0.0
var next_pa := 29.0
var next_rattle := 11.0
var next_shiver := 9.0
var queue := ["evacuate","lockdown","urgent"]
var index := 0
var counted := {}
var announced := 0

func setup(zone: Zone) -> void:
	for key in ["wind","drone"]:
		for node in zone.get_children():
			if node is AudioStreamPlayer and node.stream in Sfx.variants(key+"_loop"):
				beds[key] = node
	for key in BEDS.values():
		if key == "drip" and zone.area_ambience_enabled:
			continue
		if not beds.has(key):
			var loop := Sfx.make_loop(key+"_loop",-65)
			zone.add_child(loop)
			beds[key] = loop

func tick(raid: Raid, left: float) -> void:
	var now := raid.elapsed
	if now < next or left<=0 or raid.player.dead:
		return
	next = now+.24
	var survey = raid.zone.survey
	var b: Node3D = survey.room_block
	var inside := b!=null
	var sector := str(b.level) if b and b.level!="" else (str(b.code).left(1) if b else "")
	var enabled: bool = inside and not sector in raid.zone.conditions.facility.disabled
	var severity := raid.thermal.state.severity if raid.thermal else 0.0
	var noise := str(BEDS.get(sector,"")) if enabled else ""
	var p := raid.player.global_position
	for key in beds:
		var bed: AudioStreamPlayer = beds[key]
		var target := -64.0
		if key=="wind":
			target = -57 if survey.below else ((-35 if inside else -14)+severity*2.7)
			bed.pitch_scale = .87+.087*severity
		elif key=="drone":
			target = -36 if not survey.below else -29
		elif key==noise:
			target = -16 if sector in ["D","H"] else -23
			bed.pitch_scale = .78 if sector in ["B3","H","F"] else 1.04
		elif key=="drip" and sector in ["D","H"]:
			target = -28
		elif key=="hum" and sector=="B3":
			target = -18
		bed.volume_db = lerpf(bed.volume_db,target+Sfx.gain_db(key+"_loop"),.26)
	var th := raid.player.thermal
	if th and th.body.shiver>.28 and now>next_shiver:
		next_shiver = now+lerpf(18,7,th.body.shiver)
		Sfx.play("zip",-27,.12)
		Sfx.play("breath_heavy",-21+4*th.body.shiver,.09)
	if now>next_rattle and (inside or severity>2):
		next_rattle = now+47-severity*6+int(now)%19
		var sound := Sfx.play_at("impact_metal",p+Vector3(-5,3,4),-24,18,.08)
		if sound:
			sound.pitch_scale *= .45
	if not inside or now<next_pa:
		return
	var message := ""
	for event in [30,300,600,1200,1800,2400]:
		if left<=event and left>event-7 and not counted.has(event):
			counted[event] = true
			message = "last" if event==30 else str(int(event/60))
			break
	if message=="":
		if left<45 or not enabled:
			return
		message = queue[index%queue.size()]
		index += 1
	# Ceiling horns at the cross passages. Quiet behind a return wall.
	var local: Vector3 = b.to_local(p)
	var speaker: Vector3 = b.to_global(Vector3(0,survey.deck_base+2.68,clampf(snappedf(local.z,10),-b.footprint.size.y*.5+1,b.footprint.size.y*.5-1)))
	var pa := Sfx.play_at("wo_pa_"+message,speaker,0.0,39,0)
	if pa:
		var ray := PhysicsRayQueryParameters3D.create(p+Vector3.UP*1.6,speaker,1)
		if not b.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
			pa.attenuation_filter_cutoff_hz = 1800
			pa.volume_db -= 5
	announced += 1
	next_pa = now + 88 + int(now)%32
	for event in [30,300,600,1200,1800,2400]:
		if left>event+10:
			next_pa = minf(next_pa,now+left-event)
