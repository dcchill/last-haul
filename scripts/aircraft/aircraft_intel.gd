class_name AircraftIntel
extends RefCounted
## What FIELD OS can say about aircraft: only what the player has seen or heard. Their own
## aircraft as they last saw it (aboard or close by), what Redline said on its net, the areas
## it declared closed, whether a flight out is possible from here, and the recovery jobs for
## aircraft left in the field. Never the hidden disturbance levels.

## Sections of [title, lines] for the Operations page. Empty when there is nothing to say.
static func sections(raid: Raid) -> Array:
	var out: Array = []
	var ops := AircraftOps.of(raid)
	if ops != null:
		var own: Array[String] = []
		for uid in ops.last_seen:
			var s: Dictionary = ops.last_seen[uid]
			var ago := maxf(raid.elapsed - float(s.t), 0.0)
			var when := "now" if ago < 2.0 else "%d min ago" % maxi(1, roundi(ago / 60.0))
			if bool(s.destroyed):
				own.append("%s   /   destroyed, seen %s" % [s.name, when])
				continue
			own.append("%s   /   %s (%d%%), seen %s" % [s.name, s.stage, roundi(float(s.health) * 100.0), when])
			own.append("Fuel %.0f of %.0f L   /   %d item%s in the hold" % [float(s.fuel_l), float(s.capacity_l), int(s.cargo), "" if int(s.cargo) == 1 else "s"])
			if not bool(s.aboard):
				own.append("Last known position   /   %s" % ops.airspace.place_name(s.pos))
		if not own.is_empty():
			out.append(["AIRCRAFT", own])
		var a := ops._piloted()
		var cfg := ops.fly_out_cfg()
		if not cfg.is_empty() and (a != null or not ops.last_seen.is_empty()):
			var line := "Flight out   /   climb above %d m and leave over the edge of the area with %d L of fuel" % [int(cfg.get("min_agl", 80.0)), int(cfg.get("min_fuel_l", 8.0))]
			if a != null:
				var why := ops.fly_out_blocker(a)
				line = "Flight out   /   %s" % ("available" if why == "" else why)
			out.append(["EXTRACTION BY AIR", [line]])
		var sky := ops.airspace
		if sky != null:
			var closed: Array[String] = []
			for r in sky.restrictions:
				var left := float(r.until) - sky.now()
				closed.append("%s, %d m radius   /   %s" % [r.place, int(r.radius), "closed, %d min left" % ceili(left / 60.0) if left > 0.0 else "lapsed"])
			if not closed.is_empty():
				out.append(["KNOWN RESTRICTIONS", closed])
			var heard: Array[String] = []
			for i in range(sky.intercepts.size() - 1, -1, -1):
				var m: Dictionary = sky.intercepts[i]
				heard.append("%s   %s" % [_clock(float(m.t)), m.text])
			if not heard.is_empty():
				out.append(["INTERCEPTED TRANSMISSIONS", heard])
	for job: Dictionary in AircraftHangar.objectives(Profile):
		out.append([String(job.title).to_upper(), job.lines])
	return out

static func _clock(t: float) -> String:
	return "+%02d:%02d" % [int(t / 60.0), int(t) % 60]
