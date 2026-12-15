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
	var trace := PackedVector2Array()
	var offset := 0.0 if Game.settings.ui_reduce_motion else x
	for i in range(0,int(inner.size.x),2):
		var u := fposmod(i+offset,88.0)
		var wave := 0.16*exp(-pow((u-11)/3,2))-0.23*exp(-pow((u-24)/2,2))+exp(-pow((u-28)/2,2))-0.6*exp(-pow((u-32)/2,2))+0.28*exp(-pow((u-48)/6,2))
		trace.append(Vector2(inner.position.x+i,inner.get_center().y-wave*inner.size.y*0.49))
	if trace.size()>1:
		ci.draw_polyline(trace,Color(COLORS[state],0.15),5.0,true)
		ci.draw_polyline(trace,COLORS[state],1.7,true)
