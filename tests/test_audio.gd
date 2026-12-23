extends RefCounted
## Sound library: every cue resolves to recorded clips that load, loops loop,
## every clip is credited, and every cue the game asks for exists.

var t

const LOOPS := ["wind_loop", "hum_loop", "buzz_loop", "drone_loop", "rain_loop", "fire_loop", "generator_loop", "fridge_loop", "drip_loop"]
## Cue names built at runtime ("shot_" + sound, "step_" + surface).
const DYNAMIC := ["shot_pistol", "shot_smg", "shot_rifle", "shot_carbine", "shot_meridian", "shot_ak", "shot_lmg",
	"shot_shotgun", "step_concrete", "step_grass", "step_metal", "step_wood"]

func test_meridian_playback() -> void:
	var clips := Sfx.variants("shot_meridian")
	t.check(clips.size() >= 3, "Meridian has multiple recorded takes")
	for clip in clips:
		t.check(clip is AudioStreamWAV and not clip.stereo and clip.loop_mode == AudioStreamWAV.LOOP_DISABLED,
			"each shot is a spatializable mono one-shot")
	Profile.new_profile()
	var arena := DPMArena.new()
	t.add_child(arena)
	var gun := ItemStack.create("rifle_meridian")
	gun.rounds = 2
	arena.player.loadout.slots.primary = gun
	var w := arena.player.weapons
	var first := Sfx.get_child_count()
	w._set_weapon("secondary")
	w.request_slot("primary")
	w.state_t = w.SWAP_TIME
	w._handle_states(0.0)
	t.check(Sfx.get_child_count() > first and Sfx.get_child(-1).stream in Sfx.variants("weapon_raise"),
		"switching to the Meridian plays the shared raise cue")
	w.state = "idle"
	var last: AudioStream
	for third in [false, true]:
		arena.player.view.set_third_person(third)
		var count := Sfx.get_child_count()
		w._fire()
		t.eq(Sfx.get_child_count(), count + 1, "one shot voice per local firing event")
		if Sfx.get_child_count() > count:
			var shot := Sfx.get_child(count) as AudioStreamPlayer
			t.check(shot and shot.stream in clips and shot.bus == "SFX", "both player cameras use the Meridian cue")
			t.check(shot and shot.stream != last, "avoid immediate repeats")
			last = shot.stream if shot else null
	w._fire_cd = 0.0
	w._semi_ready = true
	w._try_fire()
	t.check(Sfx.get_child(-1).stream in Sfx.variants("dry_fire"), "empty carbine clicks without a report")
	t.check(arena.player.loadout.add_auto(ItemStack.create(gun.ammo_type, 30)), "reserve ammunition")
	var before_reload := Sfx.get_child_count()
	w.start_reload()
	w.state_t = w.reload_total()
	w._process_reload()
	var cues := ["mag_out", "mag_in", "bolt"]
	t.eq(Sfx.get_child_count() - before_reload, cues.size(), "empty reload plays three cues")
	for i in mini(cues.size(), Sfx.get_child_count() - before_reload):
		t.check(Sfx.get_child(before_reload + i).stream in Sfx.variants(cues[i]), "plays " + cues[i])
	var preview := preload("res://scripts/gunsmith/view.gd").new()
	arena.add_child(preview)
	preview.rails.attach(preview)
	arena.add_child(preview.rails)
	preview.inspect(gun)
	preview.range_mode(true)
	preview.present(gun, "", false, 1)
	preview._fire()
	t.check(Sfx.get_child(-1).stream in clips and Sfx.get_child(-1).volume_db < Sfx.gain_db("shot_meridian"),
		"the gunsmith range plays a quieter Meridian shot")
	for voice in Sfx.get_children().slice(first):
		voice.free()
	arena.free()

func test_meridian_spatial_shot() -> void:
	var previous := Sfx.world_root
	var world := Node3D.new()
	t.add_child(world)
	Sfx.world_root = world
	var raid := Raid.new()
	var agent := ScavAgent.new()
	agent.setup_agent(null, raid, 1, 1, ScavInventory.roll(7, "rifle_meridian"), Vector3.FORWARD * 25, 0, "scavenger", "", "")
	world.add_child(agent)
	agent._attack_point = Vector3.ZERO
	agent._shoot(false)
	var shot := world.get_child(-1) as AudioStreamPlayer3D
	t.check(shot and shot.stream in Sfx.variants("shot_meridian"), "NPC shot uses the same recorded set")
	if shot:
		t.check(shot.bus == "SFX" and shot.global_position.is_equal_approx(agent.eye_pos()), "world shot follows NPC position and bus")
		t.check(is_equal_approx(shot.max_distance, 80.0 * Sfx.hearing) and is_equal_approx(shot.unit_size, 6.0 * Sfx.hearing),
			"audible range follows survivor hearing")
		t.check(shot.attenuation_filter_db < 0.0, "high frequencies attenuate with distance")
	Sfx.world_root = previous
	world.free()
	raid.free()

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

func test_ambience_tracks_load_and_loop() -> void:
	t.check(AudioServer.get_bus_index("Ambience") >= 0, "Ambience bus exists")
	var credits := FileAccess.get_file_as_string("res://audio/ambience/CREDITS.md")
	t.check(not credits.is_empty(), "ambience credits exist")
	for key in AmbienceManager.TRACKS.keys():
		var track_name := String(key)
		var stream: AudioStream = AmbienceManager._stream_for_track(track_name)
		t.check(stream != null, "%s ambience loads" % track_name)
		var path: String = AmbienceManager.TRACKS[track_name]
		t.check(credits.contains("`%s`" % path.get_file()), "%s ambience is credited" % track_name)
		if stream == null:
			continue
		t.check(stream.get_length() > 0.0, "%s ambience has audio" % track_name)
		if stream is AudioStreamOggVorbis or stream is AudioStreamMP3:
			t.check(stream.loop, "%s ambience loops" % track_name)
		elif stream is AudioStreamWAV:
			t.check(stream.loop_mode != AudioStreamWAV.LOOP_DISABLED, "%s ambience loops" % track_name)

func test_forest_wind_volume_is_reduced() -> void:
	for player in AmbienceManager._players:
		player.stop()
	AmbienceManager.play_ambience("forest_wind", 0.05)
	await t.get_tree().create_timer(0.1).timeout
	var wind_player: AudioStreamPlayer
	for player in AmbienceManager._players:
		if player.get_meta("track_name", "") == "forest_wind":
			wind_player = player
			break
	t.check(wind_player != null, "forest wind starts")
	if wind_player == null:
		return
	t.check(wind_player.volume_db <= -15.0, "forest wind plays quieter than standard ambience")
	wind_player.stop()

func test_active_maps_have_ambience_tracks() -> void:
	for zone_id in Raid.active_zone_ids():
		var track := Raid.ambience_track_for({"zone": zone_id})
		t.check(AmbienceManager.TRACKS.has(track), "%s has ambience" % zone_id)
	t.eq(ZoneWoodlands.ambience_for_forest_cover(0.9), "forest_wind",
		"dense Woodlands forest uses tree wind")
	t.eq(ZoneWoodlands.ambience_for_forest_cover(0.5, "forest_wind"), "forest_wind",
		"forest wind holds through the canopy edge")
	t.eq(ZoneWoodlands.ambience_for_forest_cover(0.2, "forest_wind"), "birds",
		"open Woodlands ground uses birds")
	t.eq(ZoneEverglades.ambience_for_district("depot"), "machinery",
		"the depot uses machinery ambience")
	t.eq(ZoneEverglades.ambience_for_district("coast"), "wind",
		"the coast uses wind ambience")
	t.eq(ZoneEverglades.ambience_for_district("swamp"), "birds",
		"the swamp uses birds")
	t.eq(Raid.ambience_track_for({"zone": "everglades", "climate": {"precip": "rain"}}), "rain",
		"rainy Everglades uses rain ambience")
	t.eq(Raid.ambience_track_for({"zone": "woodlands"}), "forest_wind",
		"Woodlands uses forest wind ambience")
	t.eq(Raid.ambience_track_for({"zone": "perimeter"}), "",
		"frozen maps remain unchanged")

func test_area_ambience_replaces_legacy_wind_bed() -> void:
	var active_zone := ZoneOutdoor.new()
	active_zone.area_ambience_enabled = true
	active_zone._add_ambience_loops()
	t.check(not _has_zone_loop(active_zone, "wind_loop"),
		"area ambience does not start the legacy global wind")
	t.check(not _has_zone_loop(active_zone, "drone_loop"),
		"area ambience does not start the shared drone bed")
	active_zone.free()

	var frozen_zone := ZoneOutdoor.new()
	frozen_zone._add_ambience_loops()
	t.check(_has_zone_loop(frozen_zone, "wind_loop"),
		"maps without area ambience retain the legacy wind")
	t.check(_has_zone_loop(frozen_zone, "drone_loop"),
		"maps without area ambience retain the shared drone bed")
	frozen_zone.free()

func test_area_ambience_suppresses_flood_drips() -> void:
	var active_zone := Zone.new()
	active_zone.area_ambience_enabled = true
	t.check(not ThermalMachines.flood_drips_enabled(active_zone),
		"flooded water does not add a competing drip loop on active maps")
	active_zone.free()

	var frozen_zone := Zone.new()
	t.check(ThermalMachines.flood_drips_enabled(frozen_zone),
		"maps without area ambience retain localized flood drips")
	frozen_zone.free()

	var whiteout_zone := Zone.new()
	whiteout_zone.area_ambience_enabled = true
	var acoustics = preload("res://scripts/world/whiteout/acoustics.gd").new()
	acoustics.setup(whiteout_zone)
	t.check(not acoustics.beds.has("drip"),
		"Whiteout does not add a competing drip bed on active maps")
	whiteout_zone.free()

func _has_zone_loop(zone: ZoneOutdoor, cue: String) -> bool:
	var cue_streams: Array = Sfx.variants(cue)
	for child in zone.get_children():
		if child is AudioStreamPlayer and child.stream in cue_streams:
			return true
	return false

func test_stop_ambience_stops_players() -> void:
	AmbienceManager.play_ambience("birds", 0.0)
	AmbienceManager.stop_ambience(0.0)
	for player in AmbienceManager._players:
		t.check(not player.is_playing(), "ambience stops when leaving a map")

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
