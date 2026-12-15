extends RefCounted
## B03. East-facing visibility range and service platform on the downhill side.
const Structure := preload("res://scripts/world/whiteout/structure.gd")
const POST := Vector3(2,2.05,-15.7)
const STAIR := Vector3(2,-.12,-8.45)
const TOP := Vector3(2,2.05,-13)
const EDGE := Vector3(0,2.05,-16.65)
const STOPS := [Vector3(-1,2.05,-15),Vector3(4.75,2.05,-16.3),
	Vector3(0,0,-4.55),Vector3(0,0,3.4),Vector3(-6,0,-8.2),Vector3(7.6,0,-8.2)]
var block: Node3D
var drop: NavigationLink3D
var outcome := "pending"
var boss: Scavenger

func build(zone: Zone) -> void:
	block = zone.get_node("B03")
	var k := Structure.new(block)
	var centre := Vector3(2,1.96,-15.25)
	k.box(k.exterior,"metal_grey",centre,Vector3(8.6,.18,4.5))
	k.flight(STAIR,TOP,2.25,true)
	k._walk_link(STAIR+Vector3(0,.16,.44),TOP+Vector3(0,.16,-.64))
	for x in [-2.25,6.25]:
		k.guard(Vector3(x,2.05,-17.45),Vector3(x,2.05,-13.06))
	for pair in [[-2.25,.88],[3.12,6.25]]:
		k.guard(Vector3(pair[0],2.05,-13.06),Vector3(pair[1],2.05,-13.06))
	for pair in [[-2.25,-.98],[.98,6.25]]:
		k.guard(Vector3(pair[0],2.05,-17.45),Vector3(pair[1],2.05,-17.45))
	# The clear gap is the hoist gate. No ordinary path can choose this descent.
	drop = NavigationLink3D.new()
	drop.name = "HoistDescent"
	drop.navigation_layers = 2
	drop.bidirectional = false
	drop.start_position = EDGE+Vector3.UP*.14
	var foot := block.to_global(Vector3(0,0,-19.7))
	foot.y = zone.terrain.height_at(foot.x,foot.z)+.14
	drop.end_position = block.to_local(foot)
	block.add_child(drop)
	for z in [-13.32,-17.18]:
		for x in [-1.94,5.94]:
			var top := Vector3(x,1.9,z)
			var world := block.to_global(top)
			var h: float = world.y-zone.terrain.height_at(world.x,world.z)+.23
			k.box(k.exterior,"steel_dark",top-Vector3.UP*h*.5,Vector3(.22,h,.22))
			k.box(k.exterior,"concrete_panel",top-Vector3.UP*(h-.22),Vector3(.66,.56,.66))
			if k.visual:
				k.intermediate.box("metal_galv",top-Vector3.UP*(h-.51),Vector3(.44,.04,.44),.006)
				for sign_x in [-1,1]:
					k.detail.cyl("steel_dark",top+Vector3(.16*sign_x,-h+.55,.16),.026,.07,6)
				k.intermediate.tube("metal_galv",top-Vector3.UP*1.71,top+Vector3(signf(2-x)*1.94,-.1,0),.067)
	if k.visual:
		_instruments(k)
	k.finish()

func _instruments(k: Structure) -> void:
	var m := k.intermediate
	for i in 11:
		m.box("steel_dark",Vector3(-2.24+i*.846,1.78,-15.25),Vector3(.11,.19,4.5))
	for i in 9:
		k.detail.box("paint_orange",Vector3(-.86+i*.22,2.054,-17.31),Vector3(.107,.008,.27),0,Vector3(0,28,0))
	var p := Vector3(5.85,2.05,-15)
	k.solid(p+Vector3.UP*.7,Vector3(.54,1.4,.5),Vector3.ZERO,"metal")
	m.cyl("metal_galv",p+Vector3.UP*1.55,.062,3.1,16)
	m.cyl("steel_dark",p+Vector3.UP*.05,.22,.1,12)
	m.box("metal_white",p+Vector3.UP,Vector3(.56,.72,.48),.04)
	m.box("metal_blue",p+Vector3(-.29,1,0),Vector3(.04,.64,.4),.014)
	m.box("paint_orange",p+Vector3(-.315,1.2,0),Vector3(.016,.12,.42))
	k.label_at("B03  /  VIS",p+Vector3(-.327,1.2,0),-PI*.5,.062,16)
	for i in 7:
		k.detail.box("steel_dark",p+Vector3(-.316,.81+i*.029,.035),Vector3(.027,.013,.2),.003)
	for side in [-1,1]:
		k.detail.cyl("brass",p+Vector3(-.327,1.025,.15*side),.026,.036,8,Vector3.RIGHT)
		m.tube("metal_galv",p+Vector3.UP*2.35,p+Vector3(0,2.35,.69*side),.043)
		m.cyl("metal_white",p+Vector3(0,2.35,.69*side),.127,.43,20,Vector3.RIGHT)
		m.cyl("rubber",p+Vector3(-.19,2.35,.69*side),.11,.087,20,Vector3.RIGHT)
		m.cyl("glass_blue",p+Vector3(-.235,2.35,.69*side),.092,.016,20,Vector3.RIGHT)
		k.detail.tube("rubber",p+Vector3(.18,2.31,.69*side),p+Vector3(.08,1.85,0),.015)
		k.detail.tube("rubber",p+Vector3(.08,1.85,0),p+Vector3(.08,1.33,.12*side),.015)
	m.box("metal_blue",Vector3(-.65,1.8,-13.01),Vector3(2.74,.48,.074),.015)
	k.label_at("EIDOLON    /    B03    RANGE",Vector3(-.65,1.8,-12.962),0,.154,60)

func deploy(raid: Raid) -> void:
	if outcome != "pending":
		return
	outcome = "active"
	var map := raid.get_world_3d().navigation_map
	var points := []
	for p in STOPS:
		var at := block.to_global(p)
		var snapped := raid.routes.closest(map,at)
		if at.distance_to(snapped) < .85:
			points.append(snapped)
	var start := block.to_global(POST)
	boss = load("res://scripts/ai/overseer.gd").new()
	boss.name = "Overseer"
	boss.setup(raid,{"pos":start,"patrol":points},"rifle_parallax",hash([raid.conditions.seed,"B03"]))
	raid.add_child(boss)
	raid.scavengers.append(boss)

func finish(result: String) -> void:
	if outcome == "active":
		outcome = result
		boss = null
