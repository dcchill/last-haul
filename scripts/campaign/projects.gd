extends RefCounted
## Only the short pin list is saved. Every detail resolves from the actual
## owner of the recipe, study, order, vehicle or personal collection.
const Case := preload("res://scripts/build/field_case.gd")
const Orders := preload("res://scripts/campaign/orders.gd")
const Story := preload("res://scripts/campaign/inquiries.gd")
const GROUPS := ["Bunker","Research","Fleet","Collections","Field work"]
const SOURCE := {
	"bio_samples":"Sealed lab and medical supplies",
	"bio_adrenal":"Infected specimens",
	"bio_plate":"Plated infected specimens",
	"bio_gland":"Sensory tissue from infected",
	"elec_board":"Electronics cases and workstations",
	"mat_hardware":"Tool cabinets and workshop stores",
	"med_bandage":"First aid supplies",
	"fuel_gasoline":"Fuel cans and vehicle supplies"
}
const NOTES := {
	"Motor":"The fibres kept pulling after I cut the current. Let the joint rest between trials.",
	"Sensory":"The cart only registered when the wheels turned. Try the same pass with the lights off.",
	"Structural":"The hard center split in two. Both edges bent back when I let go.",
	"Regenerative":"The cut closed. The scale still reads a pint short.",
	"Adaptive":"Cold hands first. Water loss caught up to the core on the second pass.",
	"Offensive":"Three bundles moved on the slide. I put the other two slides back in the tin.",
	"Eidolon":"Same case number on both sheets. Keep the sample tag with the protocol."
}

static func list_for(p, group: String) -> Dictionary:
	var options := {}
	match group:
		"Bunker":
			for id: String in BuildDefs.buildable_ids():
				var d := BuildDefs.buildable(id)
				if d.method!="upgrade_only":
					options["build/"+id] = d.name
				for u in d.get("upgrades",[]):
					options["upgrade/"+u.id] = "Upgrade   /   "+BuildDefs.buildable(u.target).name
		"Research":
			for key in HelixDB.data().research:
				options["study/"+key] = key+" study"
			for id in HelixDB.data().families:
				options["ability/"+id] = HelixDB.family_name(id)
		"Fleet":
			for rec in p.vehicles:
				options["vehicle/"+rec.uid] = VehicleGarage.name_of(rec)
			for rec in p.aircraft:
				options["air/"+rec.uid] = AircraftHangar.name_of(rec)
		"Collections":
			for group_def in Case.SETS:
				options["set/"+group_def.items[0]] = group_def.title
		"Field work":
			if Orders.WORK.has(p.career.order):
				options["order/"+p.career.order] = Orders.WORK[p.career.order].title
			for id in Story.CASES:
				if Story.known(p,id):
					options["case/"+id] = Story.CASES[id].title
	return options

static func _collection(id: String) -> Dictionary:
	for group in Case.SETS:
		if group.items[0]==id:
			return group
	return {}

static func requirements(p, key: String) -> Dictionary:
	var id := key.get_slice("/",1)
	match key.get_slice("/",0):
		"component":
			if not ItemDB.get_def(id).is_empty(): return {id:1}
		"build":
			if BuildDefs.has_buildable(id):
				var d := BuildDefs.buildable(id)
				return BuildDefs.cost(d,BuildDefs.default_variant(d))
		"upgrade": return BuildDefs.upgrade_def(id).get("cost",{})
		"study":
			var r: Dictionary = HelixDB.data().research.get(id,{})
			if not r.is_empty() and id not in p.genome.knowledge:
				return {r.item:1}
		"ability":
			if HelixDB.has_family(id) and id not in p.adaptations:
				return HelixDB.family(id).get("unlock",{}).get("items",{})
		"order":
			var job: Dictionary = Orders.WORK.get(id,{})
			if p.career.order==id and job.has("item"):
				return {job.item:job.get("count",1)}
			if p.career.order==id and job.has("proof"):
				return {job.proof:1}
		"set":
			var need := {}
			for item in _collection(id).get("items",[]):
				if not p.bunker.catalogued.has(item):
					need[item] = 1
			return need
		"vehicle":
			var rec := VehicleGarage.record(p,id)
			if not rec.is_empty():
				var cost := {}
				var state: Dictionary = rec.data.get("state",{})
				for slot in VehicleDB.get_def(rec.type).slots:
					if slot.item!="" and state.get("parts",{}).get(slot.id,{}).get("item","")=="":
						cost[slot.item] = int(cost.get(slot.item,0))+1
				if float(state.get("fuel",0))<VehicleState.LOW_FUEL_L:
					cost[VehicleGarage.FUEL_ITEM] = 1
				return cost
	return {}

static func use_for(p, item: String) -> String:
	var uses := []
	for key: String in p.career.pins:
		if requirements(p,key).has(item):
			uses.append(detail(p,key).title)
	return "" if uses.is_empty() else "Pinned   /   "+", ".join(uses)

static func detail(p, key: String) -> Dictionary:
	var id := key.get_slice("/",1)
	var kind := key.get_slice("/",0)
	var view := {"title":"No longer available","lines":[],"app":"","done":false}
	var lines: Array = view.lines
	var needed := requirements(p,key)
	var counts := BuildInventory.new(p).counts(needed.keys())
	match kind:
		"component":
			if needed.is_empty(): return view
			view.title = ItemDB.display_name(id)
			view.done = counts.get(id,0)>0
			lines.append("Loose stock in your pack, stash and bunker storage. Fitted parts and displays stay in place.")
			for source in BuildInventory.new(p).sources():
				var n: int = source.grid.count_of(id)
				if n>0: lines.append("%s   /   %d" % [source.label,n])
		"build","upgrade":
			var service := BuildService.new(p)
			var up := BuildDefs.upgrade_def(id) if kind=="upgrade" else {}
			var target := BuildDefs.buildable(up.get("target",id))
			if target.is_empty(): return view
			view.title = target.name
			lines.append(target.desc)
			var found := false
			var reason := ""
			for iid in p.bunker.instances:
				var inst: Dictionary = p.bunker.instances[iid]
				if inst.def==target.id:
					view.done = inst.phase=="completed"
					found = true
					reason = "Installed" if view.done else "Construction   /   "+inst.phase
					break
				if not up.is_empty() and inst.def==up.source:
					found = true
					var check := service.upgrade_check(iid,id)
					reason = "Upgrade at the installed piece." if check.ok else check.reason
					if inst.upgrade.get("id")==id:
						reason = "Upgrade   /   "+inst.upgrade.state
						needed = {}
						break
			if not found:
				if not up.is_empty():
					reason = "First install "+BuildDefs.buildable(up.source).name+"."
				else:
					var status := service.catalog_status(id)
					reason = "Ready to place" if status.status=="ready" else status.message
					if status.status=="owned": needed = {}
			lines.append(reason)
			if view.done: needed = {}
			if not view.done and target.get("commission",0)>0:
				lines.append("Commission   /   %d of %d scrip. Mechanic’s tool roll   /   %d of 1 required, kept after work." % [p.currency,target.commission,service.inv.count("tool_vehicle")])
			if not needed.is_empty():
				lines.append("Pack, stash and bunker storage   /   Trade or salvage. Default finish.")
		"study":
			if not HelixDB.data().research.has(id): return view
			view.title = id+" study"
			view.app = "HELIX"
			var r: Dictionary = HelixDB.data().research[id]
			view.done = id in p.genome.knowledge
			if view.done:
				lines.append(NOTES.get(id,r.text))
			else:
				lines.append("Analyze one specimen from the stash at the bunker lab.")
				if not p.genome.lab:
					lines.append("Lab conversion   /   %d of %d scrip" % [p.currency,HelixDB.data().lab_fee])
				if r.has("record") and not r.record.any(func(record): return p.has_discovery(record)):
					lines.append("Extract the HELIX dossier, EX-7 notes, Stalker log or Borealis custody receipt.")
				counts[r.item] = p.stash.count_of(r.item)
		"ability":
			if not HelixDB.has_family(id): return view
			view.title = HelixDB.family_name(id)
			view.app = "HELIX"
			var level := int(p.genome.levels.get(id,0))
			view.done = level>=HelixDB.tier_count(id)
			lines.append("%s   /   Level %d of %d" % [HelixDB.family(id).branch,level,HelixDB.tier_count(id)])
			if not view.done:
				lines.append("Adaptation points   /   %d of %d" % [p.genome.points,HelixDB.data().points[level]])
				for path in HelixProgression.required_research(id,level+1):
					lines.append(path+" study   /   "+("Filed" if path in p.genome.knowledge else "Needed"))
				if level==0:
					for req in HelixProgression.requirements(id,p):
						lines.append(("Met   /   " if req.met else "Need   /   ")+req.text+"  "+req.get("progress",""))
				var gate := HelixProgression.gate(p,id,level+1)
				if gate!="": lines.append(gate)
			if not HelixDB.family(id).evolutions.is_empty():
				lines.append("Evolution requires Eidolon research"+("." if HelixDB.is_passive(id) else " and level IV."))
			needed = {}
		"vehicle":
			var rec := VehicleGarage.record(p,id)
			if rec.is_empty(): return view
			view.title = VehicleGarage.name_of(rec)
			lines.append(VehicleGarage.summary(rec))
			if not VehicleGarage.service_ready(p):
				lines.append("Build a garage dispatch desk first.")
			lines.append("Overhaul   /   %d of %d scrip. Fit missing parts from your pack." % [p.currency,VehicleGarage.overhaul_cost(rec)])
			for part in needed:
				if part!=VehicleGarage.FUEL_ITEM:
					counts[part] = p.loadout.count_item(part)
		"air":
			var rec := AircraftHangar.record(p,id)
			if rec.is_empty(): return view
			view.title = AircraftHangar.name_of(rec)
			lines.append(AircraftHangar.summary(rec))
			if rec.status==AircraftHangar.STORED:
				lines.append("Repair   /   %d scrip     Fuel   /   %d scrip" % [AircraftHangar.repair_cost(rec),AircraftHangar.refuel_cost(rec)])
		"set":
			var group := _collection(id)
			if group.is_empty(): return view
			view.title = group.title
			view.done = needed.is_empty()
			lines.append("Catalogue each piece in a field case. Your notes stay with you after a sale.")
			for item in group.items:
				var status := "In storage or pack" if BuildInventory.new(p).count(item)>0 else "Absent"
				for slots in p.bunker.displays.values():
					if slots.values().any(func(s): return s.id==item):
						status = "Displayed"
				lines.append(ItemDB.display_name(item)+"   /   "+status+("   /   Filed" if p.bunker.catalogued.has(item) else ""))
			if view.done: lines.append(group.note)
			needed = {}
		"case":
			if not Story.CASES.has(id) or not Story.known(p,id): return view
			view.title = Story.CASES[id].title
			view.done = p.career.decisions.has(id)
			lines.append(Story.CASES[id].lead)
			lines.append("Filed with "+p.career.decisions[id] if view.done else Story.missing(p,id))
		"order":
			if p.career.order!=id or not Orders.WORK.has(id): return view
			view.title = Orders.WORK[id].title
			lines.append(Orders.terms(Orders.WORK[id],p))
			needed = {}
	for item in needed:
		lines.append("%s   /   %d of %d    ·    %s" % [ItemDB.display_name(item),counts.get(item,0),needed[item],SOURCE.get(item,"Salvage or trade")])
	return view
