extends Node
## Measure admitted environmental stock with the project's ordinary
## packer. This tool never populates the survey or edits a player save.
const Budget := preload("scarcity_budget.gd")
const AREA := [1,2,13] # Mercy Springs, Orchard Exchange and Camp Haven
const TRIALS := 256
const MAP := "res://data/puas/richmond/"
const LOTS := "res://assets/puas/downtown/"
var _metrics := {}


func _ready() -> void:
	call_deferred("_run")


func _sample(row: Dictionary, seed_: int, multiplier := 1.) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var pool := LootContainer.new()
	pool.setup(row.id,row.table,rng,multiplier)
	var result := Budget.measure(pool.grid.stacks())
	pool.free()
	return result


func _record(cohort: String, offers: Dictionary, keys: Array) -> void:
	var series: Dictionary = _metrics.get_or_add(cohort,{})
	var sums := {"lots":0,"stocked":0,"stacks":0,"units":0,"value":0,"rare":0}
	for key: String in keys:
		for name: String in offers[key]:
			sums[name] = sums.get(name,0)+offers[key][name]
	for name: String in sums:
		series.get_or_add(name,[]).append(sums[name])


func _densest(rows: Dictionary) -> Array:
	var best := []
	for a: Dictionary in rows.values():
		var sites := []
		for b: Dictionary in rows.values():
			if a.at.distance_to(b.at)<=100.:
				sites.append(b.id)
		if sites.size()>best.size():
			best = sites
	return best


func _compare(cohort: String, rows: Dictionary) -> void:
	var local := _densest(rows)
	for raid_no in range(1,TRIALS+1):
		var offers := {}
		for key: String in rows:
			offers[key] = _sample(rows[key],hash([raid_no,key]))
		_record(cohort,offers,rows.keys())
		_record(cohort+" / 100 m",offers,local)


func _pressure(pilot: Dictionary) -> Dictionary:
	# Project the observed 14-source table mix onto the 140 proposed
	# candidate frontages. These rows are data, never spawned buildings.
	var schedule := Budget.register()
	var anchors := {}
	for s: Dictionary in load(MAP+"sites.json").data.sites:
		if s.osm_id in schedule and schedule[s.osm_id].access!="inaccessible":
			var wall: Array = s.front.wall_xyz
			anchors[s.osm_id] = Vector2(wall[0],wall[2])
	anchors.sort()
	var rows := {}
	var frequency := {}
	var site_keys := pilot.keys()
	site_keys.sort()
	for parcel: String in anchors:
		var base: Dictionary = pilot[site_keys[rows.size()%site_keys.size()]]
		rows[parcel] = {"parcel":parcel,"at":anchors[parcel],"id":parcel,
			"table":base.table,"access":schedule[parcel].access}
		frequency[parcel] = 0
	var policy := Budget.new()
	var rev := Budget.new()
	var reverse := rows.keys()
	reverse.reverse()
	var inverted := {}
	for key: String in reverse:
		inverted[key] = rows[key]
	var irregularities := 0
	if not policy.index(rows) or not rev.index(inverted) or not policy.allocate({},1,1).is_empty():
		return {"failed":1}
	var densest := _densest(rows)
	var min_districts := 1000
	var prior := []
	var neighbourhood_max := {"lots":0,"value":0,"rare":0}
	for serial in range(1,TRIALS+1):
		var offers := {}
		for key: String in rows:
			offers[key] = _sample(rows[key],hash([serial,key]))
		var receipt := policy.allocate(offers,1801,serial)
		if receipt.is_empty():
			return {"failed":1}
		if receipt != rev.allocate(offers,1801,serial) or receipt.selected==prior or receipt.checked>Budget.CITY.lots:
			irregularities += 1
		prior = receipt.selected
		var local := []
		var sums := {}
		var districts := {}
		var admitted := {}
		for key: String in receipt.selected:
			if admitted.has(key):
				irregularities += 1
			admitted[key] = true
			frequency[key] += 1
			districts[schedule[key].district] = true
			Budget._add(sums,offers[key])
			if key in densest:
				local.append(key)
		if sums!=receipt.total or not Budget._fits({},sums,Budget.CITY):
			irregularities += 1
		for id: String in rows:
			var totals := {}
			for key: String in receipt.selected:
				if rows[key].at.distance_to(rows[id].at)<=Budget.RADIUS_M:
					Budget._add(totals,offers[key])
			if totals!=receipt.nearby.get(id,{}) or not Budget._fits({},totals,Budget.NEIGHBOURHOOD):
				irregularities += 1
			for field: String in neighbourhood_max:
				neighbourhood_max[field] = maxi(neighbourhood_max[field],totals.get(field,0))
		min_districts = mini(min_districts,districts.size())
		_record("Proposed unbounded",offers,rows.keys())
		_record("Proposed limited",offers,receipt.selected)
		_record("Proposed unbounded / 100 m",offers,densest)
		_record("Proposed limited / 100 m",offers,local)
	return {"failed":irregularities,"trials":TRIALS,"sites":rows.size(),"sealed":schedule.size()-rows.size(),
		"min_districts":min_districts,"min_appearances":frequency.values().min(),
		"max_appearances":frequency.values().max(),"all_neighbourhood_max":neighbourhood_max}


func _run() -> void:
	var river: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/terrain/river_bend.json"))
	for district: int in AREA:
		var records := {}
		for key: String in river.blocks:
			var r: Dictionary = river.blocks[key]
			if r.site==district:
				records[key] = {"id":key,"table":r.stock,"at":Vector2(r.anchor[0],r.anchor[1])}
		_compare(river.sites[district][0],records)
	var pilot := {}
	var actual := {}
	for key: String in load(MAP+"stage.json").data.properties:
		var p: Dictionary = load(LOTS+key+".json").data
		if p.searches.is_empty():
			continue
		var at: Array = p.site.frontage.wall_xyz
		pilot[key] = {"id":key,"table":p.loot_table,"at":Vector2(at[0],at[2])}
		actual[key] = _sample(pilot[key],int(p.seed))
	_record("Pilot fixed",actual,pilot.keys())
	_compare("Pilot varying",pilot)
	var checks := _pressure(pilot)
	var report := {}
	for cohort: String in _metrics:
		var metrics := {}
		for field: String in _metrics[cohort]:
			var values: Array = _metrics[cohort][field]
			values.sort()
			var n := values.size()
			metrics[field] = {"mean":snappedf(float(values.reduce(func(a,b): return a+b))/n,.01),
				"median":values[n/2],"p95":values[ceili(.95*n)-1],"maximum":values[-1]}
		report[cohort] = metrics
	print("CITY scarcity ",JSON.stringify({"distributions":report,"checks":checks}))
	get_tree().quit(0 if checks.failed==0 else 1)
