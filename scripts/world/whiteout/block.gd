@tool
extends MapBuilding
## Each building has an individual room schedule and a common structural grid.
const Structure := preload("res://scripts/world/whiteout/structure.gd")

@export var code := ""
var decks: Array
var level := ""
var scenery: Node3D
var fittings: Node3D
signal sector_loaded(scenery_node: Node3D)
signal sector_unloading(scenery_node: Node3D)

func emit(zone: Zone) -> void:
	super.emit(zone)
	decks = zone.plans[code]
	level = decks[0].get("level","")
	var builder := Structure.new(self)
	builder.buried = level != ""
	builder.visual = builder.visual and not builder.buried
	_construct(builder)
	if builder.buried:
		zone.sectors.append(self)

func load_visuals() -> void:
	if scenery or DisplayServer.get_name()=="headless":
		return
	scenery = Node3D.new()
	scenery.name = "Sector"
	add_child(scenery)
	var builder := Structure.new(scenery)
	builder.buried = true
	builder.collision = false
	_construct(builder)
	sector_loaded.emit(scenery)

func unload_visuals() -> void:
	if scenery:
		sector_unloading.emit(scenery)
		scenery.queue_free()
		scenery = null

func _construct(builder: Structure) -> void:
	var height := 0.0
	for deck in decks:
		height = deck.y+deck.h
		builder.slab(footprint,deck.y,deck.cuts)
		for line in deck.walls:
			builder.wall(deck,line)
		for spec in deck.stairs:
			builder.stair(deck.y,spec)
		for cut in deck.guard:
			builder.balcony(deck.y,cut)
		for riser in deck.get("risers",[]):
			builder.riser(riser,deck.h,deck.has("station"))
		if deck.has("landing") and level == "":
			builder.stair_head(deck.landing)
		if deck.has("elevator"):
			builder.lift_enclosure(level)
	builder.slab(footprint,height,decks[-1].get("roof",[]))
	builder.dress(code,footprint,height)
	preload("res://scripts/world/whiteout/services.gd").new().fit(builder,self)
	builder.finish()
