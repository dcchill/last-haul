extends Control
## Family glyph and selectable expression tier.

signal picked(fid: String, tier: int)

const Icons = preload("res://scripts/ui/helix_icons.gd")

enum State { DORMANT, AVAILABLE, EXPRESSED, ACTIVE }

const SIZE := Vector2(52, 52)

var fid := ""
var tier := 1
var state := State.DORMANT
var adverse := false
var selected := false:
	set(v):
		selected = v
		queue_redraw()
var _hover := false

## What this stage is right now. ACTIVE is the stage a slotted family would fire (or,
## for a passive one, is running); suppression holds it back to EXPRESSED.
static func state_of(family: String, stage: int, p) -> State:
	if family not in p.adaptations:
		return State.AVAILABLE if stage == 1 and HelixProgression.unlock_blocker(family, p) == "" else State.DORMANT
	var reach := Infection.tier(p.infection)
	if reach < stage:
		return State.DORMANT
	var slot := HelixProgression.slot_of(family, p.helix_loadout)
	if slot >= 0 and not Infection.adaptation_dampened(p.infection) and stage == mini(reach, int(p.helix_loadout[slot].cap)):
		return State.ACTIVE
	return State.EXPRESSED

func setup(family: String, stage: int) -> void:
	fid = family
	tier = stage
	custom_minimum_size = SIZE
	size = SIZE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tooltip_text = "%s %s: %s" % [HelixDB.family_name(fid), HelixController._roman(tier), String(HelixDB.tier_def(fid, tier).get("name", ""))]
	mouse_entered.connect(func():
		_hover = true
		queue_redraw())
	mouse_exited.connect(func():
		_hover = false
		queue_redraw())

func refresh(p) -> void:
	state = state_of(fid, tier, p)
	adverse = state == State.ACTIVE and Infection.is_critical(p.infection)
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		picked.emit(fid, tier)

func _draw() -> void:
	var rim: Color = [UITheme.LINE.darkened(0.25), UITheme.WARN, UITheme.BIO, UITheme.GOOD][state]
	var fill: Color = [UITheme.PANEL, UITheme.WARN.darkened(0.82), UITheme.BIO.darkened(0.74), UITheme.GOOD.darkened(0.66)][state]
	var ink: Color = [UITheme.DIM.darkened(0.3), UITheme.WARN, UITheme.BIO, Color.WHITE][state]
	if adverse:
		rim = UITheme.DANGER
		fill = UITheme.DANGER.darkened(0.7)
	var c := size * 0.5
	if selected or _hover:
		draw_circle(c,25,Color("e9dedb") if selected else Color("583649"))
		ink=Color("281e27") if selected else Color.WHITE
	else:
		draw_circle(c,22,Color(fill,0.53))
		if state!=State.DORMANT:
			draw_arc(c,23,-PI*0.5,PI*1.4,48,rim,2,true)
		else:
			ink=Color("a0a0aa")
	var icon := Icons.icon(fid)
	if icon:
		draw_texture_rect(icon,Rect2(c-Vector2(10,19),Vector2(20,20)),false,ink)
	draw_string(UITheme.Design.MONO,Vector2(0,43),HelixController._roman(tier),HORIZONTAL_ALIGNMENT_CENTER,size.x,14,ink)
