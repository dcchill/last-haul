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
