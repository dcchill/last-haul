class_name CharacterProgression
extends RefCounted
## One survivor's identity and growth: background, traits, skills, perks and study. The profile
## owns the persistent one and each Player holds a reference to its own, so every survivor in a
## future co-op raid has separate progression. Nothing here is shared or global.
##
## Gameplay asks mod() / flag() for a combined value and award() to report an action. It never
## checks for a trait, perk or background by name to decide an effect.

signal xp_gained(skill: String, amount: float)
signal leveled(skill: String, level: int)
signal changed

var background_id := ""
var traits: Array = []
## Choices some traits carry: {"old_injury": "leg_l"}.
var trait_params: Dictionary = {}
var skills: Dictionary = {}
## {skill: {"2": perk, ...}}. See PerkManager.
var perk_slots: Dictionary = {}
## Choices some perks carry: {"specialist": "rifle"}.
var perk_params: Dictionary = {}
var biography := ""
## Learning: {"read": [book ids], "credit": volumes readable before the next deployment}.
var study: Dictionary = {}
## Anti-farming record since the last deployment. See SkillProgression.claim().
var ledger: Dictionary = {}
## One-time XP targets already credited in this survivor's life.
var once: Array = []

## A neutral survivor answers every query with the default and can't gain anything.
var neutral := false

var _conditions: Dictionary = {}
var _cond_key := ""
var _cache: Dictionary = {}
var _thrift: Dictionary = {}

static var _nobody: CharacterProgression = null

func _init() -> void:
	reset()

func reset() -> void:
	background_id = ""
	traits = []
	trait_params = {}
	skills = SkillProgression.new_state()
	perk_slots = {}
	perk_params = {}
	biography = ""
	study = {"read": [], "credit": 1.0}
	ledger = SkillProgression.new_ledger()
	once = []
	_thrift = {}
	clear_conditions()
	_refresh()

## The progression of whoever is acting. Actors without one (null, stubs) get a neutral
## survivor, so world objects can always ask.
static func of(actor: Variant) -> CharacterProgression:
	if actor is Object and is_instance_valid(actor):
		var c: Variant = actor.get("character")
		if c is CharacterProgression:
			return c
	if _nobody == null:
		_nobody = CharacterProgression.new()
		_nobody.neutral = true
	return _nobody

func _refresh() -> void:
	_cache.clear()

# ------------------------------------------------------------------ queries

## Combined value of one effect key right now.
func mod(key: String) -> float:
	if neutral:
		return SkillEffects.default_value(key)
	var table: Dictionary = _cache.get(_cond_key, {})
	if not table.has(key):
		table[key] = SkillEffects.combine(_sources(), key)
		_cache[_cond_key] = table
	return table[key]

## Whether a capability key is present.
func flag(key: String) -> bool:
	return mod(key) > 0.0

func has_trait(id: String) -> bool:
	return id in traits

func has_perk(id: String) -> bool:
	return perk_rank(id) > 0

func perk_rank(id: String) -> int:
	return PerkManager.rank(perk_slots, id)

func skill_level(id: String) -> int:
	return SkillProgression.level(skills, id)

## What this survivor recognizes from their old life or training.
func knows(tag: String) -> bool:
	if tag in BackgroundDB.entry(background_id).get("knows", []):
		return true
	return traits.any(func(id): return tag in TraitDB.entry(id).get("knows", []))

## Injury severity a region can't heal below: {region: floor}.
func injury_floors() -> Dictionary:
	var out := {}
	for id in traits:
		var d := TraitDB.entry(id)
		if d.has("injury_floor"):
			out[String(trait_params.get(id, TraitDB.REGIONS[0]))] = float(d.injury_floor)
	return out

func recorded() -> bool:
	return background_id != ""

func _applies(when: String) -> bool:
	return when == "" or bool(_conditions.get(when, false))

## Every effect block active now, by source type.
func _sources() -> Dictionary:
	var out := {"skill": [], "trait": [], "perk": []}
	for id in skills:
		out.skill.append(SkillDB.effects_at(id, skill_level(id)))
	for id in traits:
		var d := TraitDB.entry(id)
		if _applies(String(d.get("when", ""))):
			out["trait"].append(d.get("effects", {}))
	for id in PerkManager.owned(perk_slots):
		if _applies(String(PerkDB.entry(id).get("when", ""))):
			out.perk.append(PerkDB.effects(id, perk_rank(id)))
	return out

## Situations effects may depend on, such as dusk or carrying little. Set by the raid tracker.
func set_condition(id: String, on: bool) -> void:
	if neutral or bool(_conditions.get(id, false)) == on:
		return
	_conditions[id] = on
	var active := _conditions.keys().filter(func(k): return _conditions[k])
	active.sort()
	_cond_key = ",".join(active)

func condition(id: String) -> bool:
	return bool(_conditions.get(id, false))

func clear_conditions() -> void:
	_conditions = {}
	_cond_key = ""

# ------------------------------------------------------------------ experience

## Reports an action. Returns the XP actually earned, 0 when it earned nothing.
## ctx: source (what was acted on), scale (how much was achieved, default 1).
func award(event_id: String, ctx: Dictionary = {}) -> float:
	if neutral:
		return 0.0
	var skill := String(SkillDB.event(event_id).get("skill", ""))
	if not skills.has(skill) or skill_level(skill) >= SkillDB.max_level():
		return 0.0
	var pay := SkillProgression.claim(ledger, event_id, String(ctx.get("source", "")), float(ctx.get("scale", 1.0)), condition("under_pressure"), once)
	return add_xp(skill, pay * xp_mult(skill))

## Adds XP directly. Returns the amount that counted.
func add_xp(skill: String, amount: float) -> float:
	if neutral or not skills.has(skill) or not is_finite(amount) or amount <= 0.0:
		return 0.0
	var before := SkillProgression.total(skills, skill)
	var reached := SkillProgression.add(skills, skill, amount)
	var got := SkillProgression.total(skills, skill) - before
	if got <= 0.0:
		return 0.0
	ledger["gained"][skill] = float(ledger["gained"].get(skill, 0.0)) + got
	xp_gained.emit(skill, got)
	if not reached.is_empty():
		_refresh()
	for lv in reached:
		leveled.emit(skill, lv)
	return got

## Learning multiplier for a skill at its present level, from volumes read. Capped.
func xp_mult(skill: String) -> float:
	var m := 1.0
	if book_covers(skill, skill_level(skill)):
		m *= float(SkillDB.books().get("xp_mult", 1.0))
	return clampf(m, 0.1, SkillDB.num("xp_mult_cap", 3.0))

func book_covers(skill: String, level: int) -> bool:
	var vols := SkillDB.volumes()
	for i in vols.size():
		if level >= int(vols[i].min) and level <= int(vols[i].max) and SkillDB.book_id(skill, i + 1) in study.get("read", []):
			return true
	return false

## A new deployment: the anti-farming record starts over and there has been time to read.
func begin_raid() -> void:
	ledger = SkillProgression.new_ledger()
	study["credit"] = minf(float(study.get("credit", 0.0)) + float(SkillDB.books().get("read_per_raid", 1.0)) * mod("read_rate"), maxf(1.0, mod("read_rate")))
	clear_conditions()

# ------------------------------------------------------------------ identity

## Applies a background and traits to a new survivor, with their starting experience.
func apply_identity(background: String, chosen: Array, params: Dictionary = {}) -> void:
	background_id = background if BackgroundDB.has(background) else ""
	traits = TraitManager.sanitize(chosen)
	trait_params = TraitManager.sanitize_params(params, traits)
	for s in BackgroundDB.entry(background_id).get("xp", {}):
		SkillProgression.grant_start(skills, s, float(BackgroundDB.entry(background_id).xp[s]))
	for id in traits:
		for s in TraitDB.entry(id).get("xp", {}):
			SkillProgression.grant_start(skills, s, float(TraitDB.entry(id).xp[s]))
	biography = Biography.generate(background_id, traits, trait_params)
	study["credit"] = maxf(1.0, SkillEffects.combine(_sources(), "read_rate"))
	_refresh()
	changed.emit()

## Starting changes to a new survivor's infection and injuries. Only for a brand new profile.
func apply_start_state(infection: Dictionary, injuries: Dictionary) -> void:
	for id in traits:
		var inf: Dictionary = TraitDB.entry(id).get("infection", {})
		for k in inf:
			if infection.has(k):
				infection[k] = clampf(float(infection[k]) + float(inf[k]), 0.0, 100.0)
	var floors := injury_floors()
	for r in floors:
		injuries[r] = maxf(float(injuries.get(r, 0.0)), float(floors[r]))

## Skill levels a selection would start with, for the creator's review step.
static func preview(background: String, chosen: Array) -> Dictionary:
	var c := CharacterProgression.new()
	c.apply_identity(background, chosen)
	return c.skills

# ------------------------------------------------------------------ perks and study

## Whether this use of a supply leaves it unspent. Builds up by `share` each use instead of
## rolling, so a 20% saving is exactly every fifth use.
func thrift(kind: String, share: float) -> bool:
	if neutral or share <= 0.0:
		return false
	var have := float(_thrift.get(kind, 0.0)) + share
	_thrift[kind] = have - 1.0 if have >= 0.9999 else have
	return have >= 0.9999

func open_perk_choices() -> int:
	return PerkManager.open_count(perk_slots, skills)

## Takes a perk at a milestone. Returns "" on success.
func choose_perk(skill: String, milestone: int, id: String, param := "") -> String:
	var why := PerkManager.choose(perk_slots, perk_params, skills, skill, milestone, id, param)
	if why == "":
		_refresh()
		changed.emit()
	return why

## Why a volume can't be read now. Empty means it can.
func read_blocker(book_id: String) -> String:
	var b: Dictionary = ItemDB.get_def(book_id).get("book", {})
	if b.is_empty():
		return "Nothing to learn from this."
	if book_id in study.get("read", []):
		return "You have already read this."
	var skill := String(b.skill)
	if skill_level(skill) < int(b.min):
		return "Too advanced. Needs %s %d." % [SkillDB.skill_name(skill), int(b.min)]
	if skill_level(skill) > int(b.max):
		return "You already know all of this."
	if float(study.get("credit", 0.0)) < 1.0:
		return "No time to read another before you next deploy."
	return ""

## Reads a volume. Returns "" on success.
func read_book(book_id: String) -> String:
	var why := read_blocker(book_id)
	if why == "":
		study["credit"] = float(study.credit) - 1.0
		study["read"].append(book_id)
		changed.emit()
	return why

# ------------------------------------------------------------------ persistence

func to_dict() -> Dictionary:
	return {
		"background": background_id,
		"traits": traits.duplicate(),
		"trait_params": trait_params.duplicate(),
		"skills": skills.duplicate(true),
		"perks": perk_slots.duplicate(true),
		"perk_params": perk_params.duplicate(),
		"biography": biography,
		"study": study.duplicate(true),
		"ledger": ledger.duplicate(true),
		"once": once.duplicate(),
	}

## Loads saved data. Anything unknown, unavailable or illegal is dropped rather than trusted.
func from_dict(raw: Variant) -> void:
	reset()
	if not raw is Dictionary:
		return
	var d: Dictionary = raw
	var bg := SkillProgression.text(d.get("background"))
	background_id = bg if BackgroundDB.has(bg) else ""
	traits = TraitManager.sanitize(d.get("traits", []))
	trait_params = TraitManager.sanitize_params(d.get("trait_params", {}), traits)
	skills = SkillProgression.sanitize(d.get("skills", {}))
	var p := PerkManager.sanitize(d.get("perks", {}), d.get("perk_params", {}), skills)
	perk_slots = p.slots
	perk_params = p.params
	biography = SkillProgression.text(d.get("biography"))
	var st: Variant = d.get("study", {})
	if st is Dictionary:
		study["read"] = []
		if st.get("read") is Array:
			for b in st.read:
				var book := SkillProgression.text(b)
				if ItemDB.has(book) and book not in study["read"]:
					study["read"].append(book)
		study["credit"] = clampf(SkillProgression._number(st.get("credit", 1.0)), 0.0, 2.0)
	ledger = SkillProgression.sanitize_ledger(d.get("ledger", {}))
	if d.get("once") is Array:
		once = d.once.map(func(k): return SkillProgression.text(k)).filter(func(k): return k != "")
	_refresh()
