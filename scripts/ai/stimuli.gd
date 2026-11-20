class_name Stimuli
extends RefCounted
## Bounded disturbance events (sound and other cues). Emitters publish a position
## and an audible radius; listeners within range are notified. There is no global
## noise meter: what an actor hears depends on distance, occlusion and its senses.

static var listeners: Array = []
## Recent events kept briefly for debugging and the sensory adaptation.
static var recent: Array = []

static func reset() -> void:
	listeners.clear()
	recent.clear()

static func register(n: Node) -> void:
	if n not in listeners:
		listeners.append(n)

static func unregister(n: Node) -> void:
	listeners.erase(n)

## kind: footstep, gunshot, impact, door, voice, machinery, interaction, cough, scream
static func emit(pos: Vector3, radius: float, kind: String, source: Node = null) -> void:
	recent.append({"pos": pos, "radius": radius, "kind": kind, "t": Time.get_ticks_msec(), "source": source})
	if recent.size() > 32:
		recent.pop_front()
	for l in listeners.duplicate():
		if not is_instance_valid(l):
			listeners.erase(l)
			continue
		if l == source:
			continue
		var d: float = l.global_position.distance_to(pos)
		if d <= radius * l.hearing_mult():
			l.on_stimulus(pos, radius, kind, source, d)
