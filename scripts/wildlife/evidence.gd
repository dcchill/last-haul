extends Node3D
## Interact-only child of a settled carcass. The raid owns claims so that
## replacing a visual or retrying a death callback cannot yield another item.
const CLAIMS := &"wildlife_harvests"
const FieldTag := preload("res://scripts/wildlife/field_tag.gd")

var raid: Raid
var source: String
var species_id: String
var stage: int
var item: String

static func attach(body: Node3D, owner_raid: Raid, encounter_id: String, species: String, level: int, apex: bool) -> Node3D:
	if not is_instance_valid(body) or not is_instance_valid(owner_raid) or not Coop.authority():
		return null
	var zone: String = owner_raid.conditions.get("zone","")
	if zone not in ["badlands","everglades","whiteout"] or owner_raid.finished:
		return null
	if level < 1 or level >= FieldTag.STAGES.size() or not FieldTag.SPECIES.has(species) or encounter_id.is_empty():
		return null
	if apex and (species != "wolf" or level != 3 or zone != "whiteout"):
		return null
	if owner_raid.get_meta(CLAIMS,{}).has(encounter_id) or body.has_node("WildlifeEvidence"):
		return null
	var sample := new()
	sample.name = "WildlifeEvidence"
	sample.raid = owner_raid
	sample.source = encounter_id
	sample.species_id = species
	sample.stage = level
	sample.item = "bio_wildlife" if level == 1 else "bio_wildlife_advanced"
	if apex:
		sample.item = "bio_wildlife_apex"
	body.add_child(sample)
	var length := 1.5 if species in ["deer","wolf"] else 1.1
	Interactables.add_trigger_box(sample, Vector3(.85,.58,length), Vector3.UP*.26)
	return sample

func get_prompt(p: Player) -> String:
	if not is_instance_valid(raid) or raid.finished or not is_instance_valid(p) or raid.player != p or p.dead or p.down or not Coop.authority():
		return ""
	if raid.get_meta(CLAIMS,{}).has(source):
		return ""
	var c := CharacterProgression.of(p)
	var animal: String = FieldTag.SPECIES[species_id]
	if c.flag("specimen_insight") or c.knows("biology"):
		return "Harvest %s (%s)" % [ItemDB.display_name(item),animal]
	return "Harvest specimen (%s)" % animal

func get_interact_time(p: Player) -> float:
	return 3.0 * CharacterProgression.of(p).mod("harvest_time_mult")

func on_hold_start(p: Player) -> void:
	Sfx.play_at("rummage",global_position,-4.0,15.0)
	Stimuli.emit(global_position,3.0 * p.character.mod("handling_noise_mult"),"interaction",p)

func interact(p: Player) -> void:
	if get_prompt(p).is_empty():
		return
	var sample := ItemStack.create(item)
	# A scav can mark a brought-in item as found again. Dispatch checks
	# the solo deployment ticket. Raid numbers can repeat across survivors.
	sample.tag = FieldTag.make(Profile.career.ticket,species_id,stage)
	sample.custom_name = FieldTag.label(item,sample.tag)
	sample.found_in_raid = true
	# Reserve before add_auto emits inventory signals. These single items
	# cannot partially merge. Failed transfers leave the sample on the body.
	var claims: Dictionary = raid.get_meta(CLAIMS,{})
	claims[source] = true
	raid.set_meta(CLAIMS,claims)
	if not p.loadout.add_auto(sample):
		claims.erase(source)
		raid.notify("No room. The specimen is still on the carcass.","warn")
		return
	raid.on_item_picked(sample,p)
	p.character.award("harvest",{"source":"wildlife/"+source})
	raid.notify("Recovered %s" % sample.custom_name,"good")
	queue_free()
