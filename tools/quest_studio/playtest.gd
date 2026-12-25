extends Node
## Developer-only selected-contract launch. Always establishes an isolated save
## path before starting the real Main, and never publishes the provided draft.
const C := preload("res://scripts/campaign/career.gd")
const Catalog := C.Orders.Catalog

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if not OS.is_debug_build() or args.is_empty():
		get_tree().quit(1)
		return
	var request := Catalog.read_json(args[0])
	var nonce: String = request.get("nonce","")
	if nonce.length()!=16 or not nonce.is_valid_hex_number(false) or not request.get("job") is Dictionary:
		get_tree().quit(1)
		return
	var job: Dictionary = request.job.duplicate(true)
	var region := Catalog.spec(job)
	# Preserve objectives and rewards while using an explicitly already-eligible
	# playtest preset. The existing campaign handler performs actual acceptance.
	job.studio = true
	job.zone = region[0]
	job.command = region[2]
	job.erase("archived")
	var id := "studio_playtest_"+nonce
	var dependencies: Array = job.get("requires_all",[])+job.get("requires_any",[])
	# A draft may refer to another unpublished draft. The preset records those
	# prerequisite completions, then removes the unavailable definition links.
	job.requires_all = []
	job.requires_any = []
	C.Orders.WORK[id] = job
	var errors := Catalog.job_errors(id,job,C.Orders.WORK,ItemDB.items,SkillDB.data().get("skills",{}),C.Orders.Evidence.catalogue())
	if not errors.is_empty():
		printerr("Invalid isolated contract: ",errors)
		get_tree().quit(1)
		return
	Profile.save_path = "user://quest_studio_profile_"+nonce+".json"
	Profile.new_profile()
	for dependency in dependencies:
		Profile.career.completed[dependency] = 1
	if job.has("case_gate"):
		Profile.career.decisions[job.case_gate] = job.case_choice
	if job.has("ending_gate"):
		Profile.career.ending = job.ending_gate
	Profile.tablet.evidence.append_array(job.get("record_gates",[]))
	if job.get("vehicle",false):
		var model: String = VehicleDB.ids()[0]
		var state := VehicleState.new(VehicleDB.get_def(model))
		var uid := VehicleGarage.store(Profile,model,{"state":state.to_dict(),"cargo":InvGrid.new().to_dict()})
		Profile.selected_vehicle = uid
	var why := C.perform(Profile,"accept",id)
	if why != "":
		printerr("Isolated acceptance failed: ",why)
		Profile.delete_save()
		get_tree().quit(1)
		return
	print("QUEST STUDIO PLAYTEST ",job.title," / ",region[0]," / isolated profile ",Profile.save_path)
	if "--check-only" in args:
		Profile.delete_save()
		get_tree().quit(0)
		return
	var main := preload("res://scenes/main.tscn").instantiate()
	add_child(main)
	main.show_screen("hub")
	get_window().title = "Last Haul · Quest Studio isolated playtest"
