extends RefCounted
## Only deployment attributes cross the preparation barrier. Never import
## stashes, the bunker, stats, currency, save paths, or garage ownership.
static func pack(profile: Node) -> Dictionary:
	return {"loadout": profile.loadout.to_dict(), "look": profile.look,
		"health": profile.health, "injuries": profile.injuries, "infection": profile.infection,
		"energy": profile.energy, "hydration": profile.hydration}

static func prepare(profile: Node) -> Dictionary:
	var plan := pack(profile)
	var stats: Dictionary = profile.character.to_dict()
	stats.erase("biography")
	stats.erase("ledger")
	plan["build"] = stats
	plan["helix"] = profile.helix_loadout.duplicate(true)
	var g: Dictionary = profile.genome
	var payload := {"passives":g.passives.duplicate(),"knowledge":g.knowledge.duplicate(),"levels":{},"evolutions":{},
		"instability":g.instability,"crisis":g.crisis,"uses":{}}
	for id in HelixProgression.equipped(profile):
		if id in profile.adaptations:
			payload.levels[id] = int(g.levels.get(id,1))
			payload.uses[id] = int(g.uses.get(id,0))
			if g.evolutions.has(id):
				payload.evolutions[id] = g.evolutions[id]
	plan["genome"] = payload
	if Coop.zone=="whiteout":
		plan["dispatch"] = preload("res://scripts/coop/intel.gd").dispatch(profile)
	return plan

static func deployment(data) -> bool:
	if not valid(data) or not data.get("build") is Dictionary or not data.get("helix") is Array or data.helix.size()!=HelixDB.slots():
		return false
	if data.has("dispatch") and (not data.dispatch is String or (data.dispatch!="" and not preload("res://scripts/world/whiteout/archive.gd").CASES.any(func(row): return row[0]==data.dispatch))):
		return false
	var seen := []
	for e in data.helix:
		if not e is Dictionary or not e.get("family") is String or not integer(e.get("cap"),1,HelixDB.max_tier()):
			return false
		if e.family!="":
			if e.family in seen or HelixDB.family(e.family).is_empty() or HelixDB.is_passive(e.family):
				return false
			seen.append(e.family)
	var g = data.get("genome")
	if not g is Dictionary or g.size()!=7 or not g.get("passives") is Array or not g.get("knowledge") is Array:
		return false
	if not number(g.get("instability"),0,100) or not number(g.get("crisis"),0,HelixDB.num("crisis_seconds")):
		return false
	if not g.get("levels") is Dictionary or not g.get("uses") is Dictionary or not g.get("evolutions") is Dictionary:
		return false
	var known := []
	for key in g.knowledge:
		if not key is String or not HelixDB.data().research.has(key) or key in known:
			return false
		known.append(key)
	for id in g.passives:
		if not id is String or not HelixDB.is_passive(id) or id in seen:
			return false
		seen.append(id)
	if HelixProgression.used(g)>HelixProgression.capacity(g) or g.levels.size()!=seen.size() or g.uses.size()!=seen.size():
		return false
	for id in seen:
		if not integer(g.levels.get(id),1,HelixDB.tier_count(id)) or not integer(g.uses.get(id),0,1000000) or HelixProgression.conflict(id,seen)!="":
			return false
		if g.levels[id]>=4 and "Eidolon" not in known:
			return false
	for id in g.evolutions:
		if id not in seen or not g.evolutions[id] is String or g.evolutions[id] not in HelixDB.family(id).evolutions:
			return false
		if not HelixDB.is_passive(id) and g.levels[id]<4:
			return false
	for key in data.build:
		if key not in ["background","traits","trait_params","skills","perks","perk_params","study","once"]:
			return false
	return data.build.get("once") is Array and data.build.once.size()<=512 and data.build.get("skills") is Dictionary

static func initialize(profile: Node, data: Dictionary) -> void:
	install(profile,data)
	profile.character.from_dict(data.build)
	profile.character.begin_raid()
	profile.adaptations = data.helix.map(func(e):return e.family).filter(func(id):return id!="")
	profile.adaptations.append_array(data.genome.passives)
	profile.genome.merge(data.genome.duplicate(true),true)
	profile.genome.points = 0
	profile.helix_loadout = HelixProgression.sanitize_loadout(data.helix,profile.adaptations)

static func growth(profile: Node) -> Dictionary:
	var state: Dictionary = profile.character.to_dict()
	return {"adaptation":{"uses":profile.genome.uses,"instability":profile.genome.instability,"crisis":profile.genome.crisis},"skills":state.skills,"once":state.once,"ledger":state.ledger}

static func apply_growth(profile: Node, updates: Dictionary) -> void:
	var state: Dictionary = profile.character.to_dict()
	for key in ["skills","once","ledger"]:
		if updates.has(key):
			state[key] = updates[key]
	profile.character.from_dict(state)
	var delta: Dictionary = updates.get("adaptation",{})
	if delta.has("uses"):
		profile.genome.instability = delta.instability
		profile.genome.crisis = delta.crisis
		for id in delta.uses:
			var count := int(delta.uses[id])
			if count==int(profile.genome.uses.get(id,0))+1 and id in profile.adaptations:
				profile.genome.uses[id] = count
				if count in [1,3,7,15]:
					HelixProgression.award(profile.genome,"use/%s/%d"%[id,count],1)

static func number(value, low: float, high: float) -> bool:
	return (value is float or value is int) and is_finite(value) and value >= low and value <= high

static func integer(value, low: int, high: int) -> bool:
	return number(value,low,high) and int(value) == value

static func grid(data, w: int, h: int, depth: int, sealed := false) -> bool:
	if not data is Dictionary or data.get("w") != w or data.get("h") != h or not data.get("entries") is Array or data.entries.size() > w*h or data.get("bulky",false) != false:
		return false
	var trial := InvGrid.new(w,h)
	trial.no_containers = sealed
	for entry in data.entries:
		if not entry is Dictionary or not integer(entry.get("x"),0,w-1) or not integer(entry.get("y"),0,h-1) or not entry.get("r") is bool or not item(entry.get("item"),depth):
			return false
		if not trial.place(ItemStack.from_dict(entry.item),Vector2i(entry.x,entry.y),entry.r):
			return false
	return true

static func item(data, depth: int) -> bool:
	if depth > 5 or not data is Dictionary or not data.get("id") is String or not ItemDB.has(data.id):
		return false
	var def := ItemDB.get_def(data.id)
	var weapon: Dictionary = def.get("weapon",{})
	var cap := int(weapon.get("mag",0)) + int(weapon.get("reload_style")=="mag")
	if not integer(data.get("count"),1,def.get("stack",1)) or not integer(data.get("rounds",0),0,cap):
		return false
	if data.has("ammo") and (weapon.is_empty() or data.ammo not in ItemDB.ammo_ids_for_caliber(weapon.caliber)):
		return false
	if data.get("rounds",0)>0 and not data.has("ammo"):
		return false
	if def.has("container") != data.has("contents") or weapon.has("slots") != data.has("parts"):
		return false
	if AROptic.is_ar(data.id) and not data.has_all(["ar","bat","optic"]):
		return false
	for key in data:
		match key:
			"count","rounds":
				continue
			"uses":
				if not def.has("medical") or not integer(data.uses,0,def.medical.get("uses",1)):
					return false
			"dur":
				if not number(data.dur,0,ItemStack.create(data.id).durability):
					return false
			"ar":
				if not AROptic.is_ar(data.id) or not AROptic.valid_settings(data.ar):
					return false
			"pot","wet","foul","lube_lv","bat","optic":
				if not number(data[key],0,1):
					return false
			"tc":
				if not number(data.tc,-273,5000):
					return false
			"market_id":
				# Provenance only. Ownership still comes from the host inventory.
				if not data[key] is String or data[key].length()>64 or data[key].is_empty():
					return false
			"service":
				const Log := preload("res://scripts/inventory/service_record.gd")
				if not data.has("market_id") or not Log.tracks(def) or not Log.valid(data.service):
					return false
			"id","ammo","finish","tag","lube","jam":
				if not data[key] is String or data[key].length() > 128:
					return false
			"contents":
				if not def.has("container") or not grid(data.contents,def.container.w,def.container.h,depth+1,def.container.get("thermal_case",false)):
					return false
			"modules":
				if not def.has("mounts") or not data.modules is Dictionary:
					return false
				for mount in data.modules:
					var module = data.modules[mount]
					if not mount is String or not item(module,depth+1) or not ItemStack.accepts_module(data.id,mount,module.id):
						return false
			"parts_version":
				if not data.has("parts") or not def.get("weapon", {}).has("separated_factory") or not integer(data[key], 1, WeaponParts.parts_version(data.id)):
					return false
			"rail_positions":
				if not data.has("parts") or not WeaponParts.Rails.well_formed(data[key]):
					return false
			"parts":
				if not def.has("weapon") or not data.parts is Dictionary or data.parts.size() > 32:
					return false
				for slot in data.parts:
					var part = data.parts[slot]
					if not item(part, depth+1) or ItemDB.get_def(part.id).get("part",{}).get("slot") != slot:
						return false
			"fir":
				if not data.fir is bool:
					return false
			_:
				return false
	if data.has("parts"):
		var built := ItemStack.from_dict(data)
		# A peer must supply the exact requested position. Save recovery may
		# move stale positions, so check the original wire data here.
		built.rail_positions = data.get("rail_positions",{})
		if WeaponParts.validate_build(built) != "":
			return false
	return true

static func valid(data) -> bool:
	if not data is Dictionary or not data.get("loadout") is Dictionary or not data.get("look") is Dictionary:
		return false
	for value in data.look.values():
		if not value is String:
			return false
	for key in ["health","energy","hydration"]:
		if not number(data.get(key),0,100):
			return false
	for key in ["injuries","infection"]:
		if not data.get(key) is Dictionary:
			return false
		for value in data[key].values():
			if not number(value,-10000,10000):
				return false
	var trial := Loadout.new()
	var pockets := trial.pockets
	if not grid(data.loadout.get("pockets"), pockets.width, pockets.height, 0):
		return false
	for key in data.loadout:
		if key != "pockets" and (not key in Loadout.SLOTS + ["hands"] or not item(data.loadout[key],0) or not trial.equip(key,ItemStack.from_dict(data.loadout[key]))):
			return false
	return true

static func install(profile: Node, data: Dictionary) -> void:
	profile.loadout = Loadout.from_dict(data.loadout)
	vitals(profile,data)

static func vitals(profile: Node, data: Dictionary) -> void:
	profile.look = SurvivorLook.sanitize(data.look)
	profile.injuries = LimbInjuries.sanitize(data.injuries)
	for key in profile.infection:
		profile.infection[key] = float(data.infection.get(key,profile.infection[key]))
	profile.health = minf(data.health,profile.max_health())
	profile.energy = data.energy
	profile.hydration = data.hydration
