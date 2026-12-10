extends Control
## One expression stage of one HELIX family. A kit item box for induced mutations, a
## stepped pixel disc for adaptations. The state is derived from the profile, never set by hand.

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
		Sfx.ui("ui_click")
		picked.emit(fid, tier)

func _draw() -> void:
	var rim: Color = [UITheme.LINE.darkened(0.25), UITheme.WARN, UITheme.BIO, UITheme.GOOD][state]
	var fill: Color = [UITheme.PANEL, UITheme.WARN.darkened(0.82), UITheme.BIO.darkened(0.74), UITheme.GOOD.darkened(0.66)][state]
	var ink: Color = [UITheme.DIM.darkened(0.3), UITheme.WARN, UITheme.BIO, Color.WHITE][state]
	if adverse:
		rim = UITheme.DANGER
		fill = UITheme.DANGER.darkened(0.7)
	var c := size * 0.5
	if HelixDB.is_passive(fid):
		_disc(c, 26.0, UITheme.ACCENT if selected else UITheme.SHADOW)
		_disc(c, 24.0 if not selected else 22.0, rim)
		_disc(c, 22.0 if state != State.ACTIVE and not selected else 20.0, fill)
		if _hover:
			_disc(c, 20.0, Color(1, 1, 1, 0.08))
	else:
		# The kit's own box art: red rim for the selection, green for what is in use.
		var box := "selected" if selected else ("equipped" if state == State.ACTIVE and not adverse else "")
		draw_style_box(UITheme.slot_box(box), Rect2(Vector2.ZERO, size))
		var inner := Rect2(Vector2.ZERO, size).grow(-6.0)
		draw_rect(inner, fill)
		if state != State.DORMANT:
			draw_rect(inner.grow(-1.0), rim, false, 2.0)
		if _hover:
			draw_rect(inner, Color(1, 1, 1, 0.08))
	var icon := Icons.icon(fid)
	if icon != null:
		draw_texture_rect(icon, Rect2(c - Vector2(12, 21), Vector2(24, 24)), false, ink)
	UITheme.draw_text(self, Vector2(0, 46), HelixController._roman(tier), ink, UITheme.BODY, HORIZONTAL_ALIGNMENT_CENTER, size.x)

## A filled circle built from 2 px rows, so it sits on the same grid as the kit art.
func _disc(c: Vector2, r: float, col: Color) -> void:
	var y := -r
	while y < r:
		var mid := y + 1.0
		var half := roundf(sqrt(maxf(r * r - mid * mid, 0.0)) / 2.0) * 2.0
		draw_rect(Rect2(c.x - half, c.y + y, half * 2.0, 2.0), col)
		y += 2.0
