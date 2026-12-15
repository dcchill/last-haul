extends RefCounted
## Opt-in, read-only presentation boundary. Owners filter by equipment, condition,
## rights, and visibility BEFORE publishing a snapshot. No discovery or simulation.
const CHANNELS := [&"wearable",&"watch",&"eyewear",&"equipment_display",&"navigation",&"highlight",&"contact",&"confirmation",&"device_condition"]

static func snapshot(providers:Dictionary, channel:StringName) -> Dictionary:
	if channel not in CHANNELS:
		return {}
	var source:Variant = providers.get("display")
	if not source is Object or not is_instance_valid(source) or not source.has_method("visible_snapshot"):
		return {}
	var packet:Variant = source.visible_snapshot(channel)
	if not packet is Dictionary or packet.get("visible",false)!=true:
		return {}
	return packet.duplicate(true)
