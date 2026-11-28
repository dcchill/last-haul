extends RefCounted
## Thermal foundation: data, exchange math, climate, zone blending and fixed step.

var t

func _world(climate: Dictionary, rooms: Array = []) -> ThermalWorld:
	var w := ThermalWorld.new()
	w.setup({"climate": climate}, rooms)
	return w

func _cold() -> Dictionary:
	var c := ThermalDB.neutral_climate()
	c.base_c = -15.0
	c.interior_offset = 6.0
	return c

func _room(box: AABB, kind := "") -> Dictionary:
	return {"aabb": box, "kind": kind, "building": "B", "ruin": false}

func test_data_valid() -> void:
	ThermalDB.override({})
	t.eq(ThermalDB.validate(), [], "thermal.json validates")

func test_relax_is_step_independent() -> void:
	var one := Thermal.relax(30.0, 0.0, 100.0, 60.0)
	var many := 30.0
	for i in 240:
		many = Thermal.relax(many, 0.0, 100.0, 0.25)
	t.check(absf(one - many) < 0.001, "one large step equals many small steps")
	t.check(Thermal.relax(30.0, 0.0, 100.0, 1.0e6) < 0.001, "stable at huge dt, reaches equilibrium")

func test_objects_respond_by_mass() -> void:
	var rifle := Thermal.object_tau(ThermalDB.object_profile("steel_rifle"))
	var slab := Thermal.object_tau(ThermalDB.object_profile("concrete"))
	t.check(rifle < slab, "a rifle changes temperature faster than concrete")
	t.check(Thermal.object_tau(ThermalDB.object_profile("steel_rifle"), 10.0) < rifle, "wind speeds exchange")
	t.check(Thermal.object_tau(ThermalDB.object_profile("steel_rifle"), 0.0, 2.0) > rifle, "insulation slows exchange")

func test_climate_seeded_and_separate() -> void:
	t.eq(Climate.roll(7, "day"), Climate.roll(7, "day"), "climate is deterministic per raid")
	var ids := {}
	for n in range(1, 80):
		ids[Climate.roll(n, "day").id] = true
	t.check(ids.size() >= 4, "raids see a range of climates")

func test_temperature_follows_time() -> void:
	var c := ThermalDB.neutral_climate()
	c.swing_c = 6.0
	c.start_hour = 3.0
	var a := Climate.State.new()
	var b := Climate.State.new()
	Climate.sample(c, 0.0, a)
	Climate.sample(c, 12.0 * 3600.0 / ThermalDB.num("clock_rate"), b)
	t.check(b.ambient_c > a.ambient_c + 10.0, "afternoon is warmer than the small hours")

func test_snow_vs_rain() -> void:
	var c := _cold()
	c.precip = "snow"
	c.precip_rate = 1.0
	c.front_len = 5000.0
	var s := Climate.State.new()
	Climate.sample(c, 1000.0, s)
	t.check(s.snow > 0.9 and s.rain < 0.01, "precipitation falls as snow below freezing")
	c.base_c = 10.0
	Climate.sample(c, 1000.0, s)
	t.check(s.rain > 0.9 and s.snow < 0.01, "and as rain above it")

func test_building_protects() -> void:
	var w := _world(_cold(), [_room(AABB(Vector3(0, 0, 0), Vector3(10, 3.4, 10)))])
	var out := ThermalSample.new()
	var inn := ThermalSample.new()
	w.state.wind = 10.0
	w.sample(Vector3(-20, 1, 5), out)
	w.sample(Vector3(5, 1, 5), inn)
	t.check(inn.air_c > out.air_c + 3.0, "indoors is warmer than a freezing outdoors (%.1f vs %.1f)" % [inn.air_c, out.air_c])
	t.check(inn.wind < out.wind * 0.2, "walls stop the wind")
	t.check(inn.volume != null and out.volume == null, "indoor point resolves to a volume")

func test_blend_has_no_jumps() -> void:
	var w := _world(_cold(), [_room(AABB(Vector3(0, 0, 0), Vector3(12, 3.4, 12)))])
	var s := ThermalSample.new()
	var prev := INF
	var worst := 0.0
	for i in 400:
		w.sample(Vector3(-4.0 + i * 0.025, 1.0, 6.0), s)
		if prev != INF:
			worst = maxf(worst, absf(s.air_c - prev))
		prev = s.air_c
	t.check(worst < 0.5, "crossing a threshold changes air smoothly (max step %.3f)" % worst)

func test_room_overrides_shell() -> void:
	var w := _world(_cold(), [_room(AABB(Vector3(0, 0, 0), Vector3(10, 3.4, 10)), "cold"), _room(AABB(Vector3(20, 0, 0), Vector3(10, 3.4, 10)))])
	var cold := w.innermost(Vector3(5, 1, 5))
	t.eq(cold.kind, "cold", "specific room wins over its building shell")
	t.eq(w.innermost(Vector3(15, 1, 5)).kind, "building", "the gap between rooms is the shell")

func test_door_leak_changes_target() -> void:
	var v := ThermalVolume.new(AABB(Vector3.ZERO, Vector3(5, 3, 5)), "room")
	var st := Climate.State.new()
	st.ambient_c = -15.0
	st.mass_c = -9.0
	var closed := v.target_c(st)
	v.open_doors = 2
	t.check(v.target_c(st) < closed, "open doors pull a room toward outside air")

func test_sources_and_walls() -> void:
	var w := _world(_cold(), [_room(AABB(Vector3(0, 0, 0), Vector3(10, 3.4, 10))), _room(AABB(Vector3(10, 0, 0), Vector3(10, 3.4, 10)))])
	var s := ThermalSource.new()
	s.position = Vector3(8, 1, 5)
	s.delta_c = 20.0
	s.radius = 8.0
	w.add_source_at(s)
	var same := ThermalSample.new()
	var other := ThermalSample.new()
	w.sample(Vector3(6, 1, 5), same)
	w.sample(Vector3(11, 1, 5), other)
	t.check(same.source_c > 0.0, "a source warms its own room")
	t.check(other.source_c < same.source_c, "a wall attenuates it")
	s.running = false
	w.sample(Vector3(6, 1, 5), same)
	t.eq(same.source_c, 0.0, "a stopped source emits nothing")
	s.free()
	w.free()

func test_fixed_step_ignores_frame_rate() -> void:
	var a := _world(_cold(), [_room(AABB(Vector3.ZERO, Vector3(8, 3.4, 8)))])
	var b := _world(_cold(), [_room(AABB(Vector3.ZERO, Vector3(8, 3.4, 8)))])
	for i in 600:
		a._physics_process(1.0 / 60.0)
	for i in 300:
		b._physics_process(1.0 / 30.0)
	t.check(absf(a.sim_time - b.sim_time) <= a.step_dt, "sim clock matches at 60 and 30 fps")
	t.check(absf(a.volumes[0].air_c - b.volumes[0].air_c) < 0.05, "and so does the simulated air")
	a.free()
	b.free()

func test_neutral_raids_ignore_rolled_climate() -> void:
	var c := {"climate": Climate.roll(3, "day")}
	var w := ThermalWorld.new()
	w.setup(c, [], true)
	t.eq(w.climate.id, "neutral", "test raids stay neutral")
	w.free()
	c["climate_forced"] = true
	var f := ThermalWorld.new()
	f.setup(c, [], true)
	t.check(f.climate.id != "neutral", "unless a test forces the climate")
	f.free()

func test_raid_registers_buildings() -> void:
	var r := Raid.new()
	r.headless_test = true
	r.setup(Raid.roll_conditions(1, []))
	Engine.get_main_loop().root.add_child(r)
	if not r.started:
		await r.ready_to_play
	t.check(r.thermal != null, "raid owns a thermal world")
	t.check(r.thermal.volumes.size() > 50, "rooms became volumes (%d)" % r.thermal.volumes.size())
	var doors := 0
	for d in r.get_tree().get_nodes_in_group("doors"):
		if d.toggled.get_connections().size() > 0:
			doors += 1
	t.check(doors > 20, "doors are linked to rooms (%d)" % doors)
	r.queue_free()
	await Engine.get_main_loop().process_frame


func test_heat_shimmer_thresholds() -> void:
	t.eq(ThermalFx.shimmer_strength(37.0, 0.0), 0.0, "37 C outdoors has no shimmer")
	t.eq(ThermalFx.shimmer_strength(43.0, 0.0), 0.0, "the hottest heatwave air has no shimmer")
	t.eq(ThermalFx.shimmer_strength(37.0, 1.0 / 3.0), 0.0, "no shimmer until past Overheating")
	t.check(ThermalFx.shimmer_strength(55.0, 0.0) > 0.3, "a serious heat source shimmers")
	t.check(ThermalFx.shimmer_strength(37.0, 1.0) > 0.7, "critical heatstroke shimmers")