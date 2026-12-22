extends Node
## Scripted real scenes with a disposable save. Skip travel and protect the
## camera operator. Use the original focus ray, tablet, beacon and settlement.
const Hub := preload("res://scripts/world/bunker_hub.gd")
const Career := preload("res://scripts/campaign/career.gd")
const OUT := "res://Documentation/Replayability/"
var errors := 0
var views := false
var tablet
var owner_scene
var checks := 0
var extended := "full" in OS.get_cmdline_user_args()

func _ready() -> void:
	Profile.save_path = "user://campaign_route_%d.json" % OS.get_process_id()
	Profile.new_profile()
	views = DisplayServer.get_name()!="headless"
	if "posting" in OS.get_cmdline_user_args():
		posting.call_deferred()
	else:
		run.call_deferred()

func posting() -> void:
	owner_scene = preload("res://scripts/ui/character_creator.gd").new()
	add_child(owner_scene)
	await get_tree().create_timer(.65).timeout
	owner_scene._buttons["jcc:West"].pressed.emit()
	await capture("posting")
	check(owner_scene.command=="West" and owner_scene._buttons["jcc:West"].button_pressed,"choose posting")
	check(Profile.career.command=="","unconfirmed selection stays local")
	await release_scene()
	Profile.career.standing.Central = 35
	Profile.career.standing.JCC = 14
	await hub()
	Profile.health = Profile.max_health()-30.0
	var wallet := Profile.currency
	owner_scene.open_service("Medical")
	owner_scene.services.tabs.current_tab = 2
	await get_tree().create_timer(.65).timeout
	await capture("relief")
	for button in owner_scene.services.medical_box.find_children("*","Button",true,false):
		if button.text.begins_with("Treat wounds to full"):
			check(button.text.contains(UITheme.money(162)),"regional rate quoted")
			button.pressed.emit()
			break
	check(Profile.currency==wallet-162 and Profile.health==Profile.max_health(),"real treatment and discount")
	await release_scene()
	check(Profile.load_save() and Profile.currency==wallet-162,"treatment persisted")
	print("POSTING ",checks," checks, ",errors," failures")
	Profile.delete_save()
	get_tree().quit(int(errors>0))

func check(ok: bool, note: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		push_error("ROUTE FAIL "+note)

func capture(id: String) -> void:
	if not views: return
	for frame in 18:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var pixels := get_viewport().get_texture().get_image()
	check(pixels.save_jpg(OUT+id+".jpg",0.94)==OK,id)

func open_operations() -> void:
	tablet = owner_scene.inventory_ui
	check(tablet.open("Operations"),"open Operations")
	await get_tree().create_timer(1.4).timeout

func press(label: String, last := false) -> void:
	var buttons: Array = tablet.shell.page.find_children("*","Button",true,false)
	if last: buttons.reverse()
	for b in buttons:
		if b.text==label:
			b.pressed.emit()
			await get_tree().process_frame
			await get_tree().process_frame
			return
	check(false,"button "+label)

func read_at(site: String) -> void:
	var parent: Node3D = owner_scene.zone if owner_scene is Raid else owner_scene.bunker
	var target: Node3D = parent.get_node("FieldRecords/Evidence_"+site)
	var p: Player = owner_scene.player
	p.set_physics_process(false)
	p.view.set_third_person(false)
	await get_tree().physics_frame
	for distance in [1.6,1.15,1.9]:
		for side in [Vector3.BACK,Vector3.RIGHT,Vector3.LEFT,Vector3.FORWARD]:
			p.global_position = target.to_global(side*distance)
			p.reset_physics_interpolation()
			for h: float in [.72,.36,1.05]:
				var at := target.global_position+Vector3.UP*h
				var facing := p.eye_pos().direction_to(at)
				p._yaw = atan2(-facing.x,-facing.z)
				p._pitch = asin(facing.y)
				p.rotation.y = p._yaw
				p.head.rotation.x = p._pitch
				p.camera.look_at(at)
				p._update_interaction(.1,false)
				if p.focus!=target: continue
				if site=="visitor" and Profile.raid_counter==1:
					await capture("visitor")
				Input.action_press("interact")
				await get_tree().physics_frame
				p._update_interaction(5,true)
				Input.action_release("interact")
				check(owner_scene.inventory_ui.is_open,"opened "+site)
				check(target.record_id in Profile.tablet.evidence,"copy "+site)
				if site=="visitor" and Profile.raid_counter==1:
					await get_tree().create_timer(1.2).timeout
					await capture("copy")
				owner_scene.inventory_ui._set_open(false)
				await get_tree().create_timer(.55).timeout
				return
	check(false,"in reach "+site)

func release_scene() -> void:
	owner_scene.queue_free()
	await get_tree().process_frame
	await get_tree().physics_frame

func hub() -> void:
	owner_scene = Hub.new()
	add_child(owner_scene)
	await get_tree().create_timer(.55).timeout

func run() -> void:
	await hub()
	await read_at("operations")
	if extended: await read_at("garage")
	await open_operations()
	await press("Intel")
	await press("East   /   Rowan")
	await press("Confirm   /   East   /   Rowan")
	check(Profile.career.command=="East","legacy posting")
	await press("Dispatch")
	await capture("dispatch")
	await press("Accept order")
	check(Profile.career.order=="count","first order")
	await press("Pin to projects")
	await press("Projects")
	await press("Bunker")
	var row := "Upgrade   /   "+String(BuildDefs.buildable("field_case").name)
	await press(row)
	await press("Pin to projects")
	await press("Pinned")
	await press("Field Case")
	await capture("projects")
	check(Profile.career.pins.has("upgrade/field_case"),"construction linked")
	await release_scene()
	await trip("everglades",["visitor","marina","headquarters"] if extended else ["visitor","marina"])
	check(Profile.career.jobs==1 and Profile.currency==1905,"settled one dispatch")
	await trip("badlands",["bl_ellis","bl_mercy","bl_haven"] if extended else ["bl_ellis"])
	check(Career.Story.ready(Profile,"signal"),"two verified stops")
	await hub()
	await open_operations()
	await press("Journal")
	await press("The count card   /   Draft")
	await capture("letter")
	await press("Send by courier")
	await press("Confirm   /   Send by courier")
	check(Profile.career.letters.get("sal")=="posted","letter posted")
	await press("Inquiries")
	await capture("inquiry")
	await press("Require a signed dispatch")
	await press("Confirm   /   Require a signed dispatch")
	check(Profile.career.decisions.get("signal")=="West","case filed")
	await press("Intel")
	await capture("intel")
	await press("Dispatch")
	await press("Accept order")
	check(Profile.career.order=="clinic","specific resupply after diversion")
	await release_scene()
	check(Profile.load_save(),"reload order")
	var dressings := Profile.loadout.count_item("med_bandage")
	await trip("everglades",["visitor"])
	check(Profile.career.jobs==2 and Profile.currency==2075,"second order")
	check(Profile.loadout.count_item("med_bandage")==dressings-1,"agreed handover")
	check(Profile.career.regions.everglades.pressure==0,"return freight")
	await hub()
	await open_operations()
	await press("Journal")
	await capture("journal")
	await press("The count card   /   Reply")
	await capture("reply")
	check(Profile.career.letters.get("sal")=="answered","letter came back")
	await press("Intel")
	await capture("return")
	if extended:
		await final_operation()
	await release_scene()
	print("CAMPAIGN ROUTE ",checks," checks, ",errors," failures")
	Profile.delete_save()
	get_tree().quit(int(errors>0))

func final_operation() -> void:
	await press("Dispatch")
	await press("Whiteout   /   The second car")
	await press("Accept order")
	check(Profile.career.order=="freight","mountain dispatch")
	await release_scene()
	await trip("whiteout",["cable","plant","research"])
	check(Profile.career.jobs==3,"filed mountain dispatch")
	await hub()
	await open_operations()
	await press("Inquiries")
	for id in ["lifeline","property","human"]:
		var entry: Dictionary = Career.Story.CASES[id]
		check(Career.Story.ready(Profile,id),"copies and surveys "+id)
		await press(entry.title)
		await press(entry.choices[0][1])
		await press("Confirm   /   "+entry.choices[0][1])
		check(Profile.career.decisions.has(id),"file "+id)
	await press("One Nation")
	await capture("choice")
	await press("Take this route",true)
	await press("Confirm   /   Take this route")
	check(Profile.career.operation=="free","civilian path")
	await capture("leg")
	await release_scene()
	await trip("whiteout",["housing"])
	check(Profile.career.stage==1,"first separate leg")
	await trip("everglades",["visitor"])
	check(Profile.career.stage==2,"second separate leg")
	await hub()
	await open_operations()
	await press("Inquiries")
	await press("One Nation")
	await press("Sign final order")
	await press("Confirm   /   Sign final order")
	await capture("ending")
	await release_scene()
	check(Profile.load_save() and Profile.career.ending=="free","signed primary outcome")
	await hub()
	await open_operations()
	await press("Dispatch")
	await capture("civilian")
	var offers := Career.Orders.offers(Profile)
	check(not offers.is_empty() and "clinic" not in offers and "pay" not in offers and Profile.career.jobs==3 and Profile.stats.extracts==6,"continued play")

func trip(zone: String, desks: Array) -> void:
	var no := Profile.begin_raid(zone)
	var r := Raid.new()
	var cond := Raid.roll_conditions(no,Profile.discoveries,zone)
	r.setup(cond)
	owner_scene = r
	var start := Time.get_ticks_msec()
	add_child(r)
	while not r.started and Time.get_ticks_msec()-start<240000:
		await get_tree().process_frame
	check(r.started and r.world_events!=null, "director "+zone)
	if not r.started:
		get_tree().quit(1)
		return
	print("ROUTE ",no," ",zone," seed ",cond.seed," load ms ",Time.get_ticks_msec()-start)
	r.player.condition.god_mode = true
	await get_tree().create_timer(.85).timeout
	await open_operations()
	if no==1: await capture("deployment")
	if no==3:
		check(r.world_events.reports.region.pressure==1,"director applied previous report")
		await capture("revisit")
	tablet._set_open(false)
	await get_tree().create_timer(.6).timeout
	for site in desks:
		await read_at(site)
	for exit: ExtractionPoint in r.zone.extractions:
		if exit.state!="available": continue
		r.player.global_position = exit.zone_pos()
		exit.interact(r.player)
		check(exit.state=="calling","beacon")
		while not r.finished and exit.state=="calling":
			exit._process(.25)
		break
	check(r.finished and Profile.last_result.get("outcome")=="extracted","return")
	print("ROUTE RETURN ",Profile.last_result.get("visited_desks",[])," ",Profile.last_result.get("dispatch","")," ",Profile.career.regions)
	await release_scene()
	check(Profile.load_save() and Profile.career.last==no,"saved serial")
	var before := Profile.currency
	Profile.apply_raid_result({"admission":no,"outcome":"extracted","conditions":cond})
	check(Profile.currency==before and Profile.stats.extracts==no,"replay rejected")
