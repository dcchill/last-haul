extends RefCounted
## Public operating notes only. Never resolve undiscovered stations, jobs, items or map data.
static func entries() -> Dictionary:
	var controls := []
	for group in Game.REMAPPABLE:
		controls.append(group[0].to_upper())
		for item in group[1]:
			controls.append("%s    /    %s" % [item[1],Game.binding_label(item[0],true)])
		controls.append("")
	var field := []
	for id in preload("res://scripts/field_os/store.gd").BINDINGS:
		field.append("%s    /    %s" % [Game.action_title(id),Game.binding_label(id)])
	return {
		"Manual / Controls": "FIELD OS\n"+"\n".join(field)+"\n\n"+"\n".join(controls),
		"Manual / Bunker services": "Construction   /   %s\nCatalog   /   %s\nManage   /   %s\n\nA packed purchase still needs placing. Inspect a project for its remaining work. Manage a finished piece to see its services and upgrades.\n\nStash access travels with the tablet inside the bunker. Furniture and workshops require physical access. Vendors settle sales at the counter." % [Game.key_hint("build_toggle"),Game.key_hint("build_catalog"),Game.key_hint("build_manage")],
		"Manual / Cargo and packing": "A grid measures space. A weight limit applies to the contents of nested bags too. Open a bag from its context menu to give it a separate tab.\n\nDrag to place · %s to rotate\nShift-drag · half a stack\nCtrl-drag · one unit\nCtrl-click · transfer or equip\nRight click · item actions\n\nLeaving reach ends a container session. Hold %s for quick use and release in the center to cancel." % [Game.key_hint("rotate_item"),Game.key_hint("field_quick")],
		"Manual / Arms and magazines": "The chambering determines ammunition compatibility. A detachable magazine occupies a mount. Empty the weapon before changing the magazine. Removing a mount may also release its dependent parts.\n\nModify lists parts and fitting requirements. Field work takes time and makes noise. The bunker gunsmith handles workshop orders.\n\n%s · inspect weapon\n%s · cycle ammunition for next reload\n%s · reload or clear stoppage" % [Game.key_hint("inspect_weapon"),Game.key_hint("cycle_ammo"),Game.key_hint("reload")],
		"Manual / Exposure and injuries": "Medical shows regional damage separately from blood loss and general health. A kit affects all eligible regions. A lasting impairment can set a floor on recovery. The body drawing selects a region for examination.\n\nEnergy, hydration and exertion affect endurance. Damp layers lose insulation. Core condition and ambient temperature are separate readings. A pulse reading is an estimate.",
		"Manual / HELIX": "Infection and suppression are separate readings. A dormant pathway may lack sufficient infection or be suppressed. Activation can increase infection. Recovery time belongs to the ability.\n\nThe HELIX application shows current activity and history. Procedures require bunker access.",
		"Manual / Navigation and extraction": "A stale fix shows the last reading. A charted site does not guarantee departure. Site status comes from observation. On a floor plan, notes belong to that floor.\n\nAt a working beacon, hold %s to signal. Stay inside the zone through the countdown. Leaving cancels the call. Vehicle exits also check the vehicle and engine." % Game.key_hint("interact"),
		"Manual / Motors and flight": "Road vehicles   /   %s ignition · %s lights · %s change seat. Inspect components at their service points. Fuel, charge and damage affect starting.\n\nAircraft   /   %s engine · %s climb · %s descend. In simple controls, holding climb can start the engine. Lift depends on rotor speed. Classic controls use collective, cyclic and pedals. Land before getting out.\n\nCamera   /   %s" % [Game.key_hint("vehicle_ignition"),Game.key_hint("vehicle_lights"),Game.key_hint("vehicle_seat_next"),Game.key_hint("aircraft_engine"),Game.key_hint("aircraft_climb"),Game.key_hint("aircraft_descend"),Game.key_hint("view_toggle")],
		"Manual / Network and trade": "A facility link reaches local devices. An uplink carries outside traffic. Permissions, power and range still apply. Interrupted transfers keep reserved storage.\n\nA completed personal computer supplies bunker network access. Intelligence files remain vulnerable after extraction until synchronized at the computer. deCay orders, parcels and collection have separate states."
	}
