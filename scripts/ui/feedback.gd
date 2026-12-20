extends RefCounted
## A short, bounded duplicate filter per display. Severity changes always get through.
var recent := {}

func accept(message: String, severity: String, now := Time.get_ticks_msec()) -> bool:
	if message.strip_edges().is_empty():
		return false
	var key := severity + "|" + message
	if now < recent.get(key,0):
		return false
	if recent.size() >= 48:
		recent.erase(recent.keys()[0])
	recent[key] = now + (5500 if severity == "danger" else 2500)
	return true
