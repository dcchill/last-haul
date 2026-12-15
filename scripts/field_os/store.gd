extends RefCounted
## JSON-only tablet ownership. No nodes, tasks, source handles or live permissions.
const APPS := ["Inventory", "Navigation", "Operations", "Medical", "HELIX", "Intelligence",
	"Network", "Field Guide", "Messages", "Hardware", "deCay", "Settings"]
const BINDINGS := {"tablet": KEY_F5, "tablet_close": KEY_ESCAPE, "inventory": KEY_TAB,
	"map": KEY_M, "field_medical": KEY_F1, "field_operations": KEY_F2, "field_quick": KEY_4}
const READER_SIZES := [22, 26, 30, 36, 42]
const DEFAULTS := {"brightness": 1.0, "theme": 0, "wall": 0, "case": 0, "audio": true,
	"critical": true, "heading": false, "keys": {}, "last": "Home", "reader_size": 1,
	"pins": ["Inventory", "Navigation", "Medical", "Messages"], "apps": APPS}

static func restore(saved = null) -> Dictionary:
	var d := {"version": 1, "owned": true, "prefs": DEFAULTS.duplicate(true), "modules": {},
		"software": [], "licenses": [], "files": {}, "sold": [], "maps": {}, "guide": {},
		"mail": [], "alerts": [], "samples": [], "tracked": "", "events": [], "evidence": []}
	if saved is Dictionary:
		for k in d:
			if k in ["version", "owned", "prefs"]:
				continue
			if typeof(saved.get(k)) == typeof(d[k]):
				d[k] = saved[k].duplicate(true) if d[k] is Array or d[k] is Dictionary else saved[k]
		if saved.get("prefs") is Dictionary:
			for k in DEFAULTS:
				var value = saved.prefs.get(k)
				if typeof(value) == typeof(DEFAULTS[k]) or (value is float and DEFAULTS[k] is int):
					d.prefs[k] = value
	for k in ["pins", "apps"]:
		var valid := []
		for app in d.prefs[k]:
			if app in APPS and app not in valid:
				valid.append(app)
		if k == "apps":
			for app in APPS:
				if app not in valid:
					valid.append(app)
		d.prefs[k] = valid.slice(0, 5) if k == "pins" else valid
	if d.prefs.last not in APPS:
		d.prefs.last = "Home"
	for k in ["theme", "wall", "case"]:
		d.prefs[k] = clampi(int(d.prefs[k]), 0, 2)
	d.prefs.reader_size = clampi(int(d.prefs.reader_size), 0, READER_SIZES.size()-1)
	d.prefs.brightness = clampf(d.prefs.brightness, 0.35, 1.3)
	return d

static func settle(d: Dictionary, success: bool) -> void:
	for id in d.files.keys():
		var f: Dictionary = d.files[id]
		if f.get("persistent", false) and f.type == "credential":
			continue
		if not success and (f.state != "archive" or f.type == "credential"):
			d.files.erase(id)
		elif success and f.state == "local":
			f.state = "recovered"

static func bind_keys(prefs: Dictionary) -> void:
	for action in BINDINGS:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		InputMap.action_erase_events(action)
		var key := InputEventKey.new()
		key.physical_keycode = int(prefs.keys.get(action, BINDINGS[action]))
		InputMap.action_add_event(action, key)
		if action == "inventory" and not prefs.keys.has(action):
			var alt := InputEventKey.new()
			alt.physical_keycode = KEY_I
			InputMap.action_add_event(action, alt)
