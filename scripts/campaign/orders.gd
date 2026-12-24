extends RefCounted
## A dispatch is a promise to do specific work at an existing desk. Returning
## to a desk counts, even if its documents were copied on an earlier trip.
const Evidence := preload("res://scripts/lore/evidence.gd")
const FieldTag := preload("res://scripts/wildlife/field_tag.gd")
const ZONES := ["everglades", "badlands", "whiteout"]
const SITES := {
	"visitor": ["everglades", "EDEN visitor center", "Central", "qw_tour_card"],
	"marina": ["everglades", "Marina", "East", "qw_boatbook"],
	"conservatory": ["everglades", "Conservatory", "East", "qw_census"],
	"headquarters": ["everglades", "EDEN headquarters", "East", "qw_seizure"],
	"bl_ellis": ["badlands", "Ellis AFB", "West", "qw_ellis_orders"],
	"bl_mercy": ["badlands", "Mercy Springs", "Central", "qw_mercy_driver"],
	"bl_sunfield": ["badlands", "Sunfield", "West", "qw_sunfield_trip"],
	"bl_boneyard": ["badlands", "The Boneyard", "West", "qw_boneyard_parts"],
	"bl_haven": ["badlands", "Camp Haven", "Central", "qw_haven_tags"],
	"cable": ["whiteout", "Cable office", "West", "qw_blankets"],
	"housing": ["whiteout", "Staff housing", "Central", "qw_wages"],
	"plant": ["whiteout", "Powerhouse", "West", "qw_pump"],
	"research": ["whiteout", "C02 research", "West", "qw_receipt"]
}
# Keyed templates, with the actual fee, required desk and surrendered stores.
# Extra assignments never displace the standing requests. A proof request
# leaves physical custody with the player and the local Ellis dispatcher.
const WORK := {
	"field_tissue": {"site":"conservatory","extra":true,"title":"Back on the survey","fee":235,"proof":"bio_wildlife","brief":"The last survey card went in with the palm tags. Check the conservatory records and bring back tissue from an animal showing the first signs of HELIX.","reply":"Good thing you checked the date. Someone filed the same count two weeks running."},
	"wolf_sample": {"site":"research","extra":true,"title":"The wolf tag","fee":400,"proof":"bio_wildlife_apex","brief":"We need the C02 receipt for the winter study. While you're up there, the lab is looking for a sample from that lone gray wolf. Only take it if you can get back down.","reply":"The desk wants the receipt. The lab just needs a copy of your field tag. Keep the sample."},
	"crossing": {"site":"headquarters","extra":true,"trusted":true,"title":"A clean crossing","fee":380,"second":"marina","quiet":true,"brief":"East will lend us two boats if the shore party can travel without firing. Check the release schedule against the launch book.","reply":"The man at the pier asked if we could fit one more stretcher. We took the seats out."},
	"rounds": {"site":"bl_mercy","extra":true,"trusted":true,"title":"House calls","fee":355,"second":"bl_haven","item":"med_bandage","brief":"Compare the driver’s list with the Haven tags. Central can spare a nurse for the houses along the road if you can cover her dressings.","reply":"She took the early bus. First stop is the little house by the bridge."},
	"sealed": {"site":"bl_boneyard","extra":true,"trusted":true,"title":"Hold for collection","fee":390,"second":"bl_ellis","proof":"bl_west_orders","brief":"West needs someone who can read the order without breaking the seal on the parts case. Compare the hold slip with the duty copy at Ellis headquarters.","reply":"The seal stays. They can take the other crates off the truck."},
	"empty_seat": {"site":"bl_haven","extra":true,"civilian":true,"title":"The spare seat","fee":365,"vehicle":true,"brief":"The ward has room for one more. Check the intake tags and see if you can still get a vehicle through the gate.","reply":"We have a driver. She wants to know if they can bring the dog."},
	"carbon": {"site":"bl_ellis","extra":true,"title":"Across the fold","fee":270,"proof":"bl_west_orders","brief":"The type cut through the carbon. Compare the posted order with the duty copy from the headquarters courier crate. We need the hour on the fold.","reply":"The second time belongs to the ambulance. Your copy stays with you."},
	"night_shift": {"site":"housing","extra":true,"title":"A man off the clock","fee":330,"second":"plant","brief":"The valley office claims the night shift went home. Match the payroll to the pump log before somebody docks their pay.","reply":"The pump ran all night. Four names back on the sheet."},
	"dry_run": {"site":"marina","extra":true,"title":"Last mile by road","fee":395,"vehicle":true,"brief":"The launch stops at the rental pier. Check the landing book, then get a vehicle out by road. We need to know the drive is still possible.","reply":"The driver took the spare belts off the launch. We're going to try a road connection."},
	"count": {"site":"visitor", "title":"Last school trip", "fee":105, "brief":"The school sent us a head count. Check who was supposed to collect the kids.", "reply":"One of the parents still has her half of the card. We'll take it from here."},
	"boats": {"site":"marina", "title":"One-way rentals", "fee":130, "brief":"Check the rental log. We're still charging a family for a boat somebody else took.", "reply":"Crossed out the late fees. They can keep the deposit."},
	"palms": {"site":"conservatory", "title":"Bench four", "fee":185, "brief":"Bring the lab a sealed sample and the bench record. Keep the tag dry.", "item":"bio_samples", "reply":"There were two lots on that bench. Good thing you got the number."},
	"clinic": {"site":"visitor", "title":"Triage overflow", "fee":170, "brief":"Check the visitor desk for intake instructions. Leave a dressing with the return crew.", "item":"med_bandage", "reply":"Dressing went on a hand. He's back on the launch."},
	"tanker": {"site":"bl_ellis", "title":"Keep a lane open", "fee":140, "brief":"Check the tower orders before we send another load of water.", "reply":"Got the lane number. The tanker can turn there."},
	"names": {"site":"bl_mercy", "title":"The driver’s copy", "fee":130, "brief":"Family services has a list of arrivals. Check what the driver counted at departure.", "reply":"We'll call the houses again. Some of the first names match."},
	"power": {"site":"bl_sunfield", "title":"One live meter", "fee":395, "brief":"Read the trip sheet and bring back a circuit board for the line crew.", "item":"elec_board", "reply":"The meter held under load. We can run the pump tonight."},
	"strip": {"site":"bl_boneyard", "title":"Parts drawer six", "fee":180, "brief":"Check the salvage hold. Bring fittings for the crew that has to seal the cases again.", "item":"mat_hardware", "count":3, "reply":"All six corners hold now. The lid still needs a man sitting on it."},
	"coach": {"site":"bl_haven", "title":"Linen cart", "fee":225, "brief":"Check the ward tags and bring two dressings out for the ambulance detail.", "item":"med_bandage", "count":2, "reply":"Both packs went with the night driver."},
	"freight": {"site":"cable", "title":"The second car", "fee":160, "brief":"Check the stubs for the bedding delivery. I need to know which half went up.", "reply":"Flour and bearings. I'll leave the bedrolls on the request."},
	"pay": {"site":"housing", "title":"Cold duty", "fee":185, "brief":"Copy the housing payroll before they close out the winter supplement.", "reply":"They left the night watch off again. I've sent it back."},
	"bearings": {"site":"plant", "title":"Lower line", "fee":240, "brief":"Check the service account. Bring fittings for the valley pump.", "item":"mat_hardware", "count":3, "reply":"The tank's filling. Tell the crew downstairs to get some sleep."},
	"quiet": {"site":"headquarters", "title":"Without a shot", "fee":245, "brief":"Check the transfer schedule. We need to know whether a runner can do it without firing.", "quiet":true, "reply":"We'll try it with a smaller escort."},
	"lab": {"site":"research", "title":"Winter subjects", "fee":310, "brief":"Check who signed for the performance charts. Leave the interview names off your copy.", "quiet":true, "reply":"Received just the cover sheet. That's all we asked for."}
}
const FIRST := {"everglades":"count","badlands":"names","whiteout":"freight"}
const RELIEF := {"everglades":"clinic","badlands":"power","whiteout":"bearings"}

static func eligible(id: String) -> bool:
	if not WORK.has(id):
		return false
	var spec: Array = SITES[WORK[id].site]
	var row := Evidence.record(spec[3])
	if not Raid.is_zone_active(spec[0]) or row.get("site")!=WORK[id].site or row.get("zone")!=spec[0]:
		return false
	if WORK[id].has("second"):
		var second: Array = SITES[WORK[id].second]
		var other := Evidence.record(second[3])
		if other.get("site")!=WORK[id].second or other.get("zone")!=spec[0]:
			return false
	for key in ["item","proof"]:
		if WORK[id].has(key) and ItemDB.get_def(WORK[id][key]).is_empty():
			return false
	return true

static func offers(p) -> Array:
	var c: Dictionary = p.career
	if c.order != "":
		return [c.order]
	var out := []
	var special := []
	for zone: String in ZONES:
		var region: Dictionary = c.regions.get(zone,{})
		var cycle := int(region.get("jobs",0))
		var options := []
		for id: String in WORK:
			var job: Dictionary = WORK[id]
			if SITES[job.site][0]!=zone or not eligible(id):
				continue
			if int(c.cooldown.get(id,-1)) > p.raid_counter:
				continue
			if job.get("extra",false):
				if job.get("civilian",false) and c.ending not in ["free","fracture"]:
					continue
				if job.get("trusted",false):
					var side: String = SITES[job.site][2]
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
	var spec: Array = SITES[job.site]
	var desks := String(spec[1])
	if job.has("second"):
		desks += " and "+SITES[job.second][1]
	var lines := ["Inspect the field records at %s and extract from %s on the same trip." % [desks,Raid.zone_short_name(spec[0])]]
	if job.has("proof"):
		if ItemDB.has_tag(job.proof,"wildlife"):
			lines.append("Deploy solo to collect wildlife specimens.")
		lines.append("Extract with %s found on this trip. Keep the original." % ItemDB.display_name(job.proof))
	if job.get("vehicle",false):
		lines.append("Bring a vehicle home to your garage through a road exit. Deploy solo or as host.")
	if job.get("quiet",false):
		lines.append("Fire no shots this deployment.")
	if job.has("item"):
		lines.append("%s   /   Hand over %d at extraction. Carrying %d. Any source." % [ItemDB.display_name(job.item),job.get("count",1),p.loadout.count_item(job.item)])
	return "\n".join(lines)

static func met(job: Dictionary, result: Dictionary, p) -> bool:
	if result.outcome!="extracted" or result.conditions.zone!=SITES[job.site][0] or job.site not in result.get("visited_desks",[]):
		return false
	if job.get("quiet",false) and int(result.get("shots",-1))!=0:
		return false
	if job.has("second") and job.second not in result.visited_desks:
		return false
	if job.get("vehicle",false) and VehicleGarage.find(p,result.get("vehicle_kept",""))<0:
		return false
	if job.has("proof"):
		if ItemDB.has_tag(job.proof,"wildlife"):
			# Match the extraction manifest, including samples packed in nested bags.
			if not p.loadout.all_stacks_flat().any(func(s):
				return s.id==job.proof and s.found_in_raid and FieldTag.current(s.id,s.tag,p.career.ticket)):
				return false
		elif not p.loadout.find_stack(func(s): return s.id==job.proof and s.found_in_raid):
			return false
	return not job.has("item") or p.loadout.count_item(job.item)>=int(job.get("count",1))

static func hand_over(job: Dictionary, p) -> void:
	if job.has("item"):
		p.loadout.take_item(job.item,int(job.get("count",1)))

static func problems() -> Array:
	var errors := []
	for id: String in WORK:
		if not eligible(id) or WORK[id].fee<=0 or WORK[id].fee>400:
			errors.append(id)
	return errors
