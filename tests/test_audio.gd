extends RefCounted
## Sound library: every cue resolves to recorded clips that load, loops loop,
## every clip is credited, and every cue the game asks for exists.

var t

const LOOPS := ["wind_loop", "hum_loop", "buzz_loop", "drone_loop", "rain_loop", "fire_loop", "generator_loop", "fridge_loop", "drip_loop"]
## Cue names built at runtime ("shot_" + sound, "step_" + surface).
const DYNAMIC := ["shot_pistol", "shot_smg", "shot_rifle", "shot_carbine", "shot_ak", "shot_lmg",
	"shot_shotgun", "step_concrete", "step_grass", "step_metal", "step_wood"]

func test_every_cue_loads() -> void:
	var names: Array = Sfx.cue_names()
	t.check(names.size() >= 60, "manifest lists the cue library (got %d)" % names.size())
	for cue in names:
		var list: Array = Sfx.variants(cue)
		t.check(not list.is_empty(), "cue %s has loadable clips" % cue)
		for s in list:
			t.check(s is AudioStream and s.get_length() > 0.0, "cue %s clip has audio" % cue)

func test_loops_loop() -> void:
	for cue in LOOPS:
		var s: AudioStream = Sfx.stream(cue)
		t.check(s != null, "loop cue %s exists" % cue)
		if s is AudioStreamOggVorbis or s is AudioStreamMP3:
			t.check(s.loop, "%s loops" % cue)
		elif s is AudioStreamWAV:
			t.check(s.loop_mode != AudioStreamWAV.LOOP_DISABLED, "%s loops" % cue)

func test_unknown_cue_is_silent() -> void:
	t.check(Sfx.stream("no_such_cue") == null, "unknown cue returns no stream")
	t.check(Sfx.play("no_such_cue") == null, "unknown cue plays nothing")

func test_every_clip_credited() -> void:
	var credits := FileAccess.get_file_as_string("res://assets/audio/CREDITS.md")
	t.check(credits.length() > 0, "CREDITS.md exists")
	for cue in Sfx.cue_names():
		for path in Sfx._cues[cue].files:
			var rel := String(path).trim_prefix("res://assets/audio/")
			t.check(credits.contains("| %s |" % rel), "%s is credited" % rel)

func test_game_cues_exist() -> void:
	var re := RegEx.new()
	re.compile("Sfx\\.(?:play_at|play|ui|make_loop_3d|make_loop)\\(\"([a-z0-9_]+)\"")
	var used := {}
	for path in _scripts("res://scripts"):
		for m in re.search_all(FileAccess.get_file_as_string(path)):
			var cue := m.get_string(1)
			if not cue.ends_with("_"):  # prefix of a runtime-built name, covered by DYNAMIC
				used[cue] = path
	for cue in DYNAMIC:
		used[cue] = "dynamic"
	for cue in ["infected_death", "runner_shriek", "runner_breath", "runner_pain", "stalker_click",
			"stalker_hiss", "stalker_lunge", "brute_roar", "brute_grunt", "impact_concrete",
			"impact_metal", "impact_wood", "impact_flesh", "impact_armor", "bolt", "pump"]:
		used[cue] = "data"
	t.check(used.size() > 40, "found the game's cue references (got %d)" % used.size())
	for cue in used:
		t.check(Sfx.has_cue(cue), "cue %s used by %s is in the manifest" % [cue, used[cue]])

func _scripts(dir: String) -> Array:
	var out: Array = []
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		out += _scripts(dir.path_join(d))
	return out
