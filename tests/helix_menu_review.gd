extends Node
## Render the bunker screen with an isolated, mixed career via tests/screenshot.tscn.
func capture(label: String) -> void:
	for i in 5:
		await RenderingServer.frame_post_draw
	var out := OS.get_environment("LH_MENU_REVIEW")
	var path := (out if out!="" else "user://").path_join(label+".jpg")
	print("Menu capture ",label," ",get_viewport().get_texture().get_image().save_jpg(path,.95))

func screenshot_setup() -> void:
	Profile.save_path = "user://helix_menu_review_%d.json"%OS.get_process_id()
	Profile.new_profile()
	Profile.genome.points = 6
	Profile.genome.lab = true
	Profile.genome.knowledge = ["Motor","Offensive","Eidolon"]
	Profile.genome.levels = {"overdrive":2,"tendril_lash":4,"recovery":1,"enhanced_reflexes":1,"improved_endurance":1,"bone_spikes":1}
	Profile.genome.evolutions.tendril_lash = "Wide Sweep"
	Profile.genome.passives = ["improved_endurance"]
	Profile.adaptations = Profile.genome.levels.keys()
	Profile.helix_loadout[0].family = "overdrive"
	Profile.helix_loadout[1].family = "tendril_lash"
	Profile.infection.severity = 45
	Profile.injuries.arm_l = .41
	var screen := preload("res://scripts/ui/helix/helix_screen.gd").new()
	add_child(screen)
	var menu = screen.assay
	menu.pick("overdrive")
	await capture("upgrade")
	menu.confirm("learn","overdrive","2","Upgrade to level 3   ·   3 AP")
	await capture("confirm")
	menu.show_view("Effects")
	await capture("effects")
	menu.pick("tendril_lash")
	await capture("pathways")
	menu.show_view("Evolutions")
	await capture("evolutions")
	menu.pick("predator_form")
	await capture("locked")
	menu.pick("improved_endurance")
	await capture("passive")
	for page in ["Loadout","Laboratory","Inspection"]:
		menu.open(page)
		await capture(page.to_lower())
	menu.select_slot(-1)
	await capture("passives")
	Profile.new_profile()
	menu.pick("overdrive")
	await capture("start")
	menu.open("Laboratory")
	await capture("install")
	Profile.delete_save()
