extends RefCounted
## The sun and moon follow the raid clock.

var t

func test_sun_and_moon_cross_the_sky() -> void:
	var morning := DayCycle.light_direction(8.0)
	var noon := DayCycle.light_direction((DayCycle.SUNRISE + DayCycle.SUNSET) * 0.5)
	var evening := DayCycle.light_direction(18.0)
	t.check(morning.x > 0.0 and evening.x < 0.0, "the sun rises in the east and sets in the west")
	t.check(noon.z > 0.0 and noon.y > morning.y and noon.y > evening.y, "highest in the south at midday")
	for h in range(0, 24):
		t.check(DayCycle.light_direction(h).y > 0.0, "the lighting body is above the horizon at %d h" % h)
	t.check(DayCycle.sun_elevation(12.0) > 0.0 and DayCycle.sun_elevation(0.0) < 0.0, "night is below the horizon")
	t.check(DayCycle.sun_elevation(25.0) == DayCycle.sun_elevation(1.0), "hours wrap past midnight")

func test_sky_follows_the_hour() -> void:
	var noon := ZoneOutdoor.sky_look({}, 12.0)
	var night := ZoneOutdoor.sky_look({}, 0.0)
	t.check(night.sun_energy < noon.sun_energy, "moonlight is weaker than sunlight")
	t.eq(night.sun_disc_color, ZoneOutdoor.SKY_LOOKS.night.sun_disc_color, "the disc at night is the moon")
	var last: float = ZoneOutdoor.sky_look({}, 0.0).sun_energy
	var jump := 0.0
	for i in 240:
		var now: float = ZoneOutdoor.sky_look({}, i * 0.1).sun_energy
		jump = maxf(jump, absf(now - last))
		last = now
	t.check(jump < 0.15, "the light fades through sunrise and sunset instead of switching")

func test_badlands_raid_clock() -> void:
	for time in ["day", "dusk"]:
		var conditions := {"time": time}
		Raid.BADLANDS.prepare(conditions)
		t.eq(DayCycle.start_hour(conditions), conditions.climate.start_hour, "Badlands follows its %s climate" % time)
		conditions.climate.start_hour = 23.0
		t.eq(DayCycle.start_hour(conditions), 23.0, "Badlands honors a nighttime override")

func test_start_hour() -> void:
	t.eq(DayCycle.start_hour({"time": "day", "climate": {"id": "heatwave", "start_hour": 9.5}}), 9.5, "the climate's hour")
	t.check(DayCycle.lateness(DayCycle.start_hour({"time": "dusk"})) > 0.9, "a dusk raid with no climate starts at dusk")

func test_regional_front_and_recovery() -> void:
	var climate := ThermalDB.neutral_climate()
	climate.merge({"id":"shower","base_c":17.,"precip":"rain","precip_rate":.7,
		"front_start":20.,"front_len":600.,"wind":3.,"start_hour":10.},true)
	var conditions := {"climate":climate,"seed":47,"weather":"clear"}
	var saved := conditions.duplicate(true)
	var a := ZoneOutdoor.Regional.new(ZoneOutdoor.Regional.COVE,conditions)
	var b := ZoneOutdoor.Regional.new(ZoneOutdoor.Regional.COVE,conditions)
	var state := Climate.State.new()
	t.eq(a.wet,0.,"no advance wetting before the rain")
	var previous := a.cover
	for second in 800:
		Climate.sample(climate,second,state)
		a.sample(state,second)
		b.sample(state,second)
		t.check(a.wind==state.wind and a.cover==b.cover and a.wet==b.wet,"repeatable front")
		t.check(absf(previous-a.cover)<.045,"bounded cloud change")
		previous = a.cover
		if second==160:
			t.check(a.cover>.94 and a.wet>.6,"rain darkens ground and closes the cloud gaps")
	t.eq(a.wet,0.,"ground drains after the front")
	t.eq(conditions,saved,"rendering preserves raid conditions")
	var desert := ZoneOutdoor.Regional.new(ZoneOutdoor.Regional.BEND,{"weather":"fog"})
	t.check(desert.front and desert.storm>.8 and desert.wet==0.,"dust stays dry")
	t.check(a.profile.haze>desert.profile.haze and not a.front,"profiles are independent")
	var untouched := ZoneOutdoor.new()
	t.check(untouched.atmosphere==null,"no implicit opt-in")
	untouched.free()

func test_canyon_settings_reapply() -> void:
	var saved = Game.settings.get("shadows",2)
	var light := DirectionalLight3D.new()
	light.set_meta("basin_cascades",true)
	for level in 4:
		Game.settings.shadows = level
		Graphics.apply_sun(light)
		t.eq(light.directional_shadow_max_distance,[340.,780.,1650.,1900.][level],"basin range")
		light.remove_meta("basin_cascades")
		Graphics.apply_sun(light)
		t.eq(light.directional_shadow_max_distance,Graphics.SHADOWS[level][2],"ordinary shadow range")
		light.set_meta("basin_cascades",true)
	Game.settings.shadows = saved
	light.free()

func test_regional_handoff_and_contamination() -> void:
	var tree: SceneTree = t.get_tree()
	for region in [ZoneOutdoor.Regional.COVE,ZoneOutdoor.Regional.BEND,{}]:
		var zone := ZoneOutdoor.new()
		zone.conditions = {"weather":"clear" if region.is_empty() else "fog","time":"day"}
		if not region.is_empty():
			zone.atmosphere = ZoneOutdoor.Regional.new(region,zone.conditions)
		t.add_child(zone)
		zone._environment()
		t.eq(zone.find_children("*","WorldEnvironment",false,false).size(),1,"one environment")
		t.eq(zone.find_children("*","DirectionalLight3D",false,false).size(),1,"one key")
		t.eq(tree.get_nodes_in_group(Contamination.GROUP).size(),0,"ordinary air is safe")
		if region.is_empty():
			t.check(is_equal_approx(zone._env.fog_density,.008),"shared fog restored")
			t.check(zone._sky.shader == ZoneOutdoor.SKY_SHADER,"shared sky restored")
		else:
			var source := Contamination.new()
			zone.add_child(source)
			for clock in [6.49,6.5,6.51,12.,18.99,19.,19.01,23.]:
				zone.light_for_hour(clock)
				t.eq(Contamination.rate_at(tree,Vector3.UP),source.rate,"HELIX rate stays local")
				t.eq(Contamination.rate_at(tree,Vector3(10,1,0)),0.,"no hazard in mist or dust")
				if absf(DayCycle.sun_elevation(clock)) < .5:
					t.check(zone._sun.light_energy < .05,"light fades at the horizon")
			t.check(source.get_child(0) is CPUParticles3D,"hazard owns its motes")
		zone.free()
		t.eq(tree.get_nodes_in_group(Contamination.GROUP).size(),0,"no residual source")
