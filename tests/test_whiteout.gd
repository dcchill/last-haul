extends RefCounted
## Lightweight data and integration contracts. The real DPM walk, rays,
## departures and multi-raid tests live in tools/maps/whiteout/review.tscn.
const Manifest := preload("res://scripts/world/whiteout/manifest.gd")
const Program := preload("res://scripts/world/whiteout/program.gd")
const CaseFile := preload("res://scripts/world/whiteout/archive.gd")
const Terrain := preload("res://scripts/world/whiteout/terrain.gd")
var t

func test_rolls_have_consistent_services_and_clock() -> void:
	var profiles := {}
	var seen := {}
	var ids := Manifest.insertion_ids()
	t.eq(ids.size(),20,"perimeter start count")
	var state := Climate.State.new()
	for i in 48:
		var c := Raid.roll_conditions(i,[],"whiteout")
		var again := Raid.roll_conditions(i,[],"whiteout")
		profiles[c.profile] = true
		t.eq(c.profile,again.profile,"reproducible profile")
		t.eq(c.climate.bands,again.climate.bands,"reproducible forecast")
		t.check(c.insertion in ids,"the start is authored")
		t.check(not c.cable or c.facility.cable>0,"cable service has power")
		t.check("D" not in c.facility.disabled,"essential plant remains online")
		t.eq(c.deadline,3000.0,"raid duration")
		for band in c.climate.bands:
			Climate.sample(c.climate,band[0],state)
			seen[roundi(state.severity)] = true
		Climate.sample(c.climate,3000,state)
		t.check(absf(fposmod(state.hour-c.climate.start_hour,24.0)-5)<.001,"five-hour day progression")
	t.eq(profiles.size(),4,"facility alternatives")
	t.eq(seen.size(),5,"climate alternatives")

func test_schedule_and_contents() -> void:
	var site: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Manifest.FILE))
	var plans: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/terrain/whiteout_plans.json"))
	t.eq(site.sites.size(),37,"building register including open plants")
	t.eq(Terrain.AREA,Rect2(-600,-600,1200,1200),"playable crop")
	for name in site.insertions:
		var loc: Array = site.insertions[name]
		var radius := maxf(absf(loc[0]),absf(loc[1]))
		t.check(radius>=450 and radius<560,name+" is at the playable perimeter")
	var zone := Raid.make_zone("whiteout")
	var count := 0
	var floors := 0
	var labels := {}
	for id in plans:
		var station := zone.get_node_or_null(id)
		t.check(station is MapBuilding,id+" has an independent building")
		var rooms := 0
		labels[id]=[]
		for deck in plans[id]:
			floors += 1
			for r in deck.rooms:
				var role := Program.purpose(id,r[0])
				t.check(Program.ROOMS.has(role) and r[3]>r[1] and r[4]>r[2],"valid room programme "+id+" "+r[0])
				labels[id].append(r[0])
				rooms+=1
		if station:
			t.eq(station.get_child_count(),rooms,id+" matches the floor schedule")
		count += rooms
	t.eq(floors,80,"deck register")
	t.eq(count,857,"room register")
	for task in CaseFile.CASES:
		t.check(task[3] in labels[task[2]] and RecordNote.RECORDS.has(task[0]),"record destination "+task[1])
	for access in ["employee","research","security","technical","executive"]:
		t.check(access in ItemStack.create("wo_"+access).def().borealis,"matching credential "+access)
	for cue in ["wo_step_wet","wo_step_dry","wo_glass","wo_pa_lockdown","wo_pa_last"]:
		t.check(Sfx.has_cue(cue),"station sound "+cue)
	zone.free()
