extends Node3D
## The printed directory is deliberately redacted. Restricted areas need a visit.
var building: Node3D
var entry := 0
var rooms := []

func mount(block: Node3D, floor_number: int, accessible: Array, at: Vector3) -> void:
	building = block
	entry = floor_number
	rooms = accessible
	position = at
	block.add_child(self)
	Interactables.box_area(self,Vector3(.85,.88,.107))
	if DisplayServer.get_name()=="headless":
		return
	var k := MeshKit.new()
	k.box("metal_galv",Vector3.ZERO,Vector3(.845,.878,.046),.018)
	k.box("steel_dark",Vector3(0,0,.027),Vector3(.81,.843,.013))
	k.box("paint_orange",Vector3(0,.33,.039),Vector3(.79,.153,.01))
	for side in [-1,1]:
		k.box("steel_dark",Vector3(side*.35,-.5,0),Vector3(.022,.169,.068))
		k.box("metal_galv",Vector3(side*.35,-.571,.049),Vector3(.066,.02,.2))
	var plan := preload("res://scripts/world/whiteout/structure.gd").new(self)
	var d: Dictionary = block.decks[entry]
	var title := str(block.code)+"   /   "+(str(block.level) if block.level!="" else "L%d" % (entry+1))
	plan.label_at(title,Vector3(0,.338,.052),0,.095,17)
	var scale_factor := minf(.707/block.footprint.size.x,.47/block.footprint.size.y)
	var extent: Vector2 = block.footprint.size*scale_factor
	for dir in [-1,1]:
		k.box("metal_galv",Vector3(0,-.021+extent.y*dir*.5,.042),Vector3(extent.x,.005,.006))
		k.box("metal_galv",Vector3(extent.x*dir*.5,-.021,.042),Vector3(.005,extent.y,.006))
	k.box("paint_orange",Vector3(0,-.021,.041),Vector3(.02,extent.y,.006))
	for idx in rooms:
		var r: Array = d.rooms[idx]
		var center := Vector3((r[1]+r[3])*.5*scale_factor,-.021-(r[2]+r[4])*.5*scale_factor,.041)
		var size := Vector3(maxf(.003,(r[3]-r[1])*scale_factor-.004),maxf(.003,(r[4]-r[2])*scale_factor-.004),.005)
		k.box("metal_galv",center,size)
		if size.x>.06 and size.y>.044:
			plan.label_at("%02d" % (idx+1),center+Vector3.BACK*.007,0,.029,6)
	plan.label_at("BOREALIS    /    DIRECTORY",Vector3(0,-.343,.05),0,.044,10)
	var mi := k.build_instance(false)
	mi.visibility_range_end = 23
	add_child(mi)

func get_prompt(_p) -> String:
	return "Copy "+str(building.code)+" directory to FIELD OS"

func get_interact_time(_p) -> float:
	return 1.2

func interact(_p) -> void:
	var survey = building.get_parent().survey
	var id: String = survey.id_for(building,entry)
	var plan: Dictionary = survey.chart.plans.get_or_add(id,survey.descriptor(building,entry))
	var part: Dictionary = plan.surveyed.get_or_add(str(building.code),{"rooms":[],"links":[]})
	for idx in rooms:
		if idx not in part.rooms:
			part.rooms.append(idx)
	Profile.tablet.guide["Directories / "+building.code+" / "+plan.title] = "Public rooms copied. Restricted rooms omitted."
	Sfx.play_at("extract_beep",global_position,-14,5)
	if Game.raid:
		Game.raid.notify("Directory copied to FIELD OS","info")
