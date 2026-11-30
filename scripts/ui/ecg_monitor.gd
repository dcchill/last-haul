class_name EcgMonitor
extends Control
## Heart monitor: a scrolling trace that follows the survivor's condition.

const COLORS := {"fine": UITheme.GOOD, "caution": UITheme.WARN, "danger": UITheme.DANGER, "poison": UITheme.POISON}
const SPEED := {"fine": 34.0, "caution": 52.0, "danger": 78.0, "poison": 60.0}
const WORD := {"fine": "Fine", "caution": "Caution", "danger": "Danger", "poison": "Infected"}

var _x := 0.0

## "fine", "caution", "danger" or "poison" for the given vitals.
static func state_for(health: float, bleeding: bool, injured: bool, helix_critical: bool) -> String:
	if health < 35.0 or bleeding:
		return "danger"
	if helix_critical:
		return "poison"
	if health < 70.0 or injured:
		return "caution"
	return "fine"

## The current survivor's state. player is null in the settlement.
static func current(player: Player) -> String:
	var bleeding := player != null and player.condition.bleeding
	return state_for(Profile.health, bleeding, not LimbInjuries.summary(Profile.injuries).is_empty(), Infection.is_critical(Profile.infection))

func _init() -> void:
	custom_minimum_size = Vector2(0, 48)
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(dt: float) -> void:
	if not is_visible_in_tree():
		return
	var p: Player = Game.raid.player if Game.raid else null
	_x += dt * float(SPEED[current(p)])
	queue_redraw()

func _draw() -> void:
	var p: Player = Game.raid.player if Game.raid else null
	draw_on(self, Rect2(Vector2.ZERO, size), current(p), _x)

static func draw_on(ci: CanvasItem, r: Rect2, state: String, x: float) -> void:
	ci.draw_style_box(UITheme.stylebox("MonitorPanel"), r)
	var inner := r.grow(-8.0)
	var tex := UITheme.art("status/ecg_%s.png" % state)
	var tw := tex.get_width()
	var off := int(fposmod(x, tw) / UITheme.PX) * UITheme.PX
	var y := inner.position.y + roundf((inner.size.y - tex.get_height()) * 0.5 / UITheme.PX) * UITheme.PX
	var done := 0
	while done < int(inner.size.x):
		var sx := (off + done) % tw
		var w := mini(tw - sx, int(inner.size.x) - done)
		ci.draw_texture_rect_region(tex, Rect2(inner.position.x + done, y, w, tex.get_height()), Rect2(sx, 0, w, tex.get_height()))
		done += w
