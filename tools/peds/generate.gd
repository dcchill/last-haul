extends Node
const Compiler = preload("res://addons/peds/compiler.gd")
const Bundle = preload("res://addons/peds/bundle.gd")
const Cases = preload("review.gd").CASES
const Settlements = preload("res://scripts/world/terrain/cove_settlements.gd")
const Valley = preload("res://scripts/world/terrain/cove_plan.gd")
const Structure = preload("res://scripts/world/whiteout/structure.gd")

func _ready() -> void:
	call_deferred("run")

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var success := true
	for arg in args:
		var cfg
		if arg in Cases:
			cfg = {"map":arg,"climate":"western_airbase" if arg=="terminal" else arg,
				"condition":"abandoned","select":Cases[arg][0],"seed":3117}
		else:
			cfg = JSON.parse_string(FileAccess.get_file_as_string(arg))
		if not cfg is Dictionary or not generate(cfg):
			printerr("PEDS failed ",arg)
			success = false
		else:
			print("PEDS completed ",arg)
	get_tree().quit(0 if success and not args.is_empty() else 1)

func generate(cfg: Dictionary) -> bool:
	if not cfg.get("map","custom") is String or not cfg.get("output","") is String or not cfg.get("action","bake") in ["discover","bake","validate","layer","rollback","redo"]:
		return false
	var id: String = cfg.get("map","custom")
	var target: String = cfg.get("output","res://temp/peds/"+id+".res")
	if not Bundle.allowed(target):
		printerr("Expected PEDS output directory")
		return false
	var old := Bundle.read(target)
	if cfg.get("action")=="validate":
		var errors := Bundle.validate(old)
		if not errors and not Bundle.matches_manifest(target):
			errors.append("Missing or stale manifest")
		print("PEDS validation ",target," ",errors)
		return errors.is_empty()
	if cfg.get("action")=="rollback":
		return Bundle.toggle(target,false)
	if cfg.get("action")=="redo":
		return Bundle.toggle(target,true)
	if cfg.get("action")=="layer":
		if not old or not old.has_meta("config") or not cfg.get("layer") is String or not cfg.has("value"):
			return false
		var update := cfg
		cfg = old.get_meta("config").duplicate(true)
		id = cfg.get("map","custom")
		var name_: String = update.layer
		if name_ in cfg.get("locked_layers",[]):
			printerr("Locked layer ",name_)
			return false
		cfg.only_layer = name_
		var layers: Dictionary = cfg.get("layers",{})
		layers[name_] = update.value
		cfg.layers = layers
	if not id in ["everglades","woodlands","whiteout","terminal","eidolon","perimeter"] and not cfg.has("scene"):
		printerr("Supply a scene for ",id)
		return false
	if not cfg.get("materials",{}) is Dictionary or not cfg.get("scene","") is String:
		return false
	cfg.merge({"climate":id if id in ["woodlands","whiteout","everglades","western_airbase"] else "woodlands",
		"condition":"abandoned","seed":3117})
	if not Compiler.valid(cfg):
		printerr("Invalid configuration ",cfg)
		return false
	var scene_path: String = cfg.get("scene",Raid.zone_scene_path(id))
	if not scene_path.begins_with("res://") or not scene_path.get_extension() in ["tscn","scn","glb","gltf"]:
		printerr("Expected a project scene ",scene_path)
		return false
	var scene := load(scene_path) as PackedScene
	if scene==null:
		return false
	var root := scene.instantiate()
	var filter: String = cfg.get("select","*")
	if cfg.get("action")=="discover":
		var paths := []
		for node in Compiler.discover(root):
			paths.append(str(root.get_path_to(node)))
		if id=="woodlands":
			paths.append("Station07")
			for site in Settlements.SITES:
				paths.append("Settlements/"+site[0])
			for site in Valley.SITES:
				paths.append("Valley/"+site[0])
		print("PEDS discovery ",id," ",paths)
		root.free()
		return true
	if id=="woodlands":
		var terrain = root.get_node("Terrain")
		terrain.load_data()
		var lots := Node3D.new()
		lots.name = "Settlements"
		root.add_child(lots)
		var finishes := {}
		for site in Settlements.SITES:
			if not site[0].matchn(filter) and not ("Settlements/"+site[0]).matchn(filter):
				continue
			var lot := Settlements.LOT.new()
			lot.set_meta("peds_vegetation",[])
			lots.add_child(lot)
			lot.construct(terrain,site,finishes)
		var valley := Node3D.new()
		valley.name = "Valley"
		root.add_child(valley)
		for site in Valley.SITES:
			if not site[0].matchn(filter) and not ("Valley/"+site[0]).matchn(filter):
				continue
			var p: Vector2 = site[1]
			terrain.grade_plot(Rect2(p-site[3],site[3]*2),terrain.height_at(p.x,p.y)+site[5],14)
			var lot = Valley.BUILDERS[site[0]].new()
			valley.add_child(lot)
			lot.place(terrain,site[0],p,site[2],site[4],finishes)
			lot.build_site()
			lot.flush()
		if "Station07".matchn(filter):
			var station := Compiler.Station.new()
			root.add_child(station)
			station.build(terrain)
	if id=="whiteout":
		root.plans = JSON.parse_string(FileAccess.get_file_as_string(root.PLANS))
		root.terrain = root.Terrain.new()
		root.terrain.name = "Terrain"
		root.add_child(root.terrain)
		root.terrain.build()
		root.conditions = {"facility":{"disabled":[]}}
		for block in Compiler.discover(root):
			if not "code" in block or not (str(block.name).matchn(filter) or str(root.get_path_to(block)).matchn(filter)):
				continue
			block.decks = root.plans[block.code]
			block.level = block.decks[0].get("level","")
			var builder := Structure.new(block)
			builder.buried = block.level!=""
			builder.collision = false
			builder.visual = true
			block._construct(builder)
	var compiler := Compiler.new()
	var start := Time.get_ticks_msec()
	var bundle := compiler.bake(root,cfg,old if old and old.get_meta("version",0)==Compiler.VERSION else null)
	var report := compiler.report
	root.free()
	print("PEDS ",id," ",Time.get_ticks_msec()-start,"ms ",report.hits," hits ",report.buildings.size()," buildings ",report.errors)
	if report.errors or report.buildings.is_empty():
		return false
	return Bundle.save(target,bundle,report)
