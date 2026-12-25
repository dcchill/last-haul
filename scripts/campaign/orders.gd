extends RefCounted
## A dispatch is a promise to do specific work at an existing desk. Returning
## to a desk counts, even if its documents were copied on an earlier trip.
const Catalog := preload("res://scripts/campaign/quest_catalog.gd")
const Evidence := preload("res://scripts/lore/evidence.gd")
const FieldTag := preload("res://scripts/wildlife/field_tag.gd")
const ZONES := ["everglades", "badlands", "whiteout"]
const SITES := Catalog.SITES
# Keyed templates, with the actual fee, required desk and surrendered stores.
# Extra assignments never displace the standing requests. A proof request
# leaves physical custody with the player and the local Ellis dispatcher.
static var WORK: Dictionary = Catalog.read_json(Catalog.DISPATCHES)
const FIRST := {"everglades":"count","badlands":"names","whiteout":"freight"}
const RELIEF := {"everglades":"clinic","badlands":"power","whiteout":"bearings"}

static func spec(job: Dictionary) -> Array:
	return Catalog.spec(job)

static func eligible_job(id: String, job: Dictionary) -> bool:
	return Raid.is_zone_active(spec(job)[0]) and Catalog.job_errors(id,job,WORK,ItemDB.items,SkillDB.data().get("skills",{}),Evidence.catalogue()).is_empty()

static func snapshot_eligible(id: String, job: Dictionary) -> bool:
	# Accepted availability is already settled. Later archival or gate changes
	# must not revoke the saved objective and reward agreement.
	var terms := job.duplicate()
	for field in ["requires_all","requires_any","case_gate","case_choice","ending_gate","record_gates","archived"]:
		terms.erase(field)
	return eligible_job(id,terms)

static func eligible(id: String) -> bool:
	return WORK.has(id) and eligible_job(id,WORK[id])

static func active(c: Dictionary, id := "") -> Dictionary:
	if id == "":
		id = c.order
	if id != c.order:
		return c.get("active_orders",{}).get(id,{})
	return c.get("order_snapshot",{}) if not c.get("order_snapshot",{}).is_empty() else WORK.get(c.order,{})

static func active_ids(c: Dictionary) -> Array:
	var ids: Array = c.get("active_orders",{}).keys()
	if c.order != "":
		ids.push_front(c.order)
	return ids

static func offers(p) -> Array:
	var c: Dictionary = p.career
	var out := active_ids(c)
	if c.order == "":
		out.append_array(legacy_offers(p))
	if out.size() >= 20 and active_ids(c).size() >= 20:
		return out
	for id: String in WORK:
		var job: Dictionary = WORK[id]
		if not job.get("studio",false) or job.get("archived",false) or id in out or not eligible(id):
			continue
		if c.completed.has(id) and not job.get("repeatable",false):
			continue
		if int(c.cooldown.get(id,-1)) > p.raid_counter or not Catalog.unlocked(job,c.completed,c.decisions,c.ending,p.tablet.evidence):
			continue
		if job.get("vehicle",false) and p.vehicles.is_empty():
			continue
		out.append(id)
	return out

static func legacy_offers(p) -> Array:
	var c: Dictionary = p.career
	var out := []
	var special := []
	for zone: String in ZONES:
		var region: Dictionary = c.regions.get(zone,{})
		var cycle := int(region.get("jobs",0))
		var options := []
		for id: String in WORK:
			var job: Dictionary = WORK[id]
			if job.get("studio",false) or spec(job)[0]!=zone or not eligible(id):
				continue
			if int(c.cooldown.get(id,-1)) > p.raid_counter:
				continue
			if job.get("extra",false):
				if job.get("civilian",false) and c.ending not in ["free","fracture"]:
					continue
				if job.get("trusted",false):
					var side: String = spec(job)[2]
					if c.ending=="free" or c.standing[side]<30 or c.standing.JCC<10:
						continue
				if c.jobs>0 and (not job.get("vehicle",false) or not p.vehicles.is_empty()):
					special.append(id)
				continue
			if job.get("quiet",false) and cycle < 1:
				continue
			options.append(id)
		if options.is_empty():
			continue
		var preferred: String = RELIEF[zone] if int(region.get("known",0))>0 else FIRST[zone]
		if preferred in options and (cycle==0 or int(region.get("known",0))>0):
			out.append(preferred)
		else:
			out.append(options[hash([zone,cycle,c.command,c.ending]) % options.size()])
	out.append_array(special)
	return out

static func terms(job: Dictionary, p) -> String:
	var region: Array = spec(job)
	var lines: Array[String] = []
	var desks: Array[String] = []
	for site in [job.get("site",""),job.get("second","")]:
		if site != "":
			desks.append(SITES[site][1])
	if not desks.is_empty():
		lines.append("Inspect the field records at %s and extract from %s on the same trip." % [" and ".join(desks),Raid.zone_short_name(region[0])])
	else:
		lines.append("Extract safely from %s." % Raid.zone_short_name(region[0]))
	if job.has("kill"):
		lines.append("Personally eliminate %d × %s on this trip." % [int(job.get("kill_count",1)),Catalog.ENEMIES[job.kill]])
	if job.has("proof"):
		if ItemDB.has_tag(job.proof,"wildlife"):
			lines.append("Deploy solo to collect wildlife specimens.")
		lines.append("Extract with %d × %s found on this trip. Keep the original." % [int(job.get("proof_count",1)),ItemDB.display_name(job.proof)])
	if job.get("vehicle",false):
		lines.append("Bring a vehicle home to your garage through a road exit. Deploy solo or as host.")
	if job.get("quiet",false):
		lines.append("Fire no shots this deployment.")
	if job.has("item"):
		lines.append("%s   /   Hand over %d at extraction. Carrying %d. %s." % [ItemDB.display_name(job.item),int(job.get("count",1)),supply_count(job,p),"Found this trip" if job.get("item_fir",false) else "Any source"])
	if job.has("xp_skill"):
		lines.append("Reward: %d %s XP." % [int(job.get("xp_amount",1)),SkillDB.skill_name(job.xp_skill)])
	if job.has("reward_item"):
		lines.append("Reward: %d × %s to stash. Leave room before departing." % [int(job.get("reward_count",1)),ItemDB.display_name(job.reward_item)])
	return "\n".join(lines)

static func supply_count(job: Dictionary, p) -> int:
	var count := 0
	for grid in p.loadout.carried_grids():
		for stack in grid.stacks():
			if stack.id == job.item and (not job.get("item_fir",false) or stack.found_in_raid):
				count += stack.count
	return count

static func met(job: Dictionary, result: Dictionary, p) -> bool:
	if result.get("outcome") != "extracted" or result.get("conditions",{}).get("zone") != spec(job)[0]:
		return false
	var facts := {"outcome":result.outcome,"zone":result.conditions.zone,
		"desks":result.get("visited_desks",[]),"shots":result.get("shots",-1),"kills":result.get("quest_kills",{}),
		"vehicle":job.get("vehicle",false) and VehicleGarage.find(p,result.get("vehicle_kept",""))>=0}
	# Most irrelevant returns can be rejected before traversing inventory, or
	# allocating a prospective reward. All conditions still use the shared evaluator.
	if not Catalog.blockers(job,facts,false).is_empty():
		return false
	if not (job.has("proof") or job.has("item") or job.has("reward_item")):
		return true
	if job.has("proof"):
		var count := 0
		var wildlife := ItemDB.has_tag(job.proof,"wildlife")
		var stacks: Array = p.loadout.all_stacks_flat() if wildlife or job.get("studio",false) else []
		if stacks.is_empty():
			for grid in p.loadout.carried_grids():
				stacks.append_array(grid.stacks())
		for stack in stacks:
			if stack.id != job.proof or not stack.found_in_raid:
				continue
			if wildlife and not FieldTag.current(stack.id,stack.tag,p.career.ticket):
				continue
			count += stack.count
		facts.proof = count
	if job.has("item"):
		facts.supplies = supply_count(job,p)
	if job.has("reward_item"):
		facts.reward_space = p.stash.can_fit(ItemStack.create(job.reward_item,int(job.get("reward_count",1))))
	return Catalog.blockers(job,facts).is_empty()

static func hand_over(job: Dictionary, p) -> void:
	if not job.has("item"):
		return
	if not job.get("item_fir",false):
		p.loadout.take_item(job.item,int(job.get("count",1)))
		return
	var remaining := int(job.get("count",1))
	for grid in p.loadout.carried_grids():
		for stack in grid.stacks():
			if remaining == 0:
				return
			if stack.id != job.item or not stack.found_in_raid:
				continue
			var take := mini(remaining,stack.count)
			stack.count -= take
			remaining -= take
			if stack.count == 0:
				grid.remove(stack)
			else:
				grid.changed.emit()

static func grant(job: Dictionary, p) -> void:
	if job.has("reward_item"):
		var stack := ItemStack.create(job.reward_item,int(job.get("reward_count",1)))
		preload("res://scripts/inventory/service_record.gd").received(stack,"issue")
		p.stash.add_auto(stack)
	if job.has("xp_skill"):
		p.character.add_xp(job.xp_skill,float(job.get("xp_amount",1)))

static func problems() -> Array:
	var errors := []
	for id: String in WORK:
		if not eligible(id) or WORK[id].fee<=0 or WORK[id].fee>400:
			errors.append(id)
	return errors
