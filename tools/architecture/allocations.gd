extends Node
## Replay each live table with the native packer. The next random draw, the
## stacks, their quantities and nested contents must survive redistribution.
const Loot := preload("res://scripts/world/environmental_loot.gd")
const River := preload("res://scripts/world/badlands/river_raid.gd")
var failed := 0
var total := 0
var surfaces := 0
var cases := 0

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	Profile.save_path = "user://allocation_%d.json"%OS.get_process_id()
	Profile.new_profile()
	var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/terrain/river_bend.json"))
	var buildings: Dictionary = plan.buildings.duplicate()
	buildings.merge(plan.blocks)
	var z := Zone.new()
	z.rng = RandomNumberGenerator.new()
	var reference := RandomNumberGenerator.new()
	for key: String in buildings:
		if key in ["shade","custody"]:
			continue
		var p: Dictionary = buildings[key]
		var table: String = p.get("stock",River.SERVICES.get(key,River.Ledger.TABLES[int(p.site)]))
		for seed_ in range(1,33):
			z.conditions = {"seed":seed_}
			z.rng.seed = hash([seed_,key])
			reference.seed = z.rng.seed
			z.rare_loot_mult = [1.,1.2,.85,1.5][seed_%4]
			var old := LootContainer.new()
			old.setup(p.name,table,reference,z.rare_loot_mult)
			var expected := []
			for item: ItemStack in old.grid.stacks():
				expected.append(JSON.stringify(item.to_dict()))
			expected.sort()
			old.free()
			var fixture := Node3D.new()
			fixture.name = key
			Loot.install(z,fixture,p,table)
			Loot.install(z,fixture,p,table)
			var actual := []
			var ids := {}
			for child in fixture.get_children():
				if child is LooseItem:
					surfaces += 1
				for s: ItemStack in ([child.stack] if child is LooseItem else child.grid.stacks()):
					if ids.has(s.uid):
						failed += 1
					ids[s.uid] = true
					actual.append(JSON.stringify(s.to_dict()))
			actual.sort()
			if expected!=actual or z.rng.state!=reference.state:
				if failed<12:
					print("BUDGET ",key," ",table," seed ",seed_," expected ",expected.size()," actual ",actual.size())
				failed += 1
			total += actual.size()
			cases += 1
			fixture.free()
			z.containers.clear()
	z.free()
	print("ALLOCATIONS ",cases," rolled ",total," loose ",surfaces," failures ",failed)
	get_tree().quit(1 if failed else 0)
