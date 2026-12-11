extends CanvasLayer
## In-raid inventory overlay (Tab). The world keeps running while it is open.

var mode := "raid"
var panel: InventoryPanel
var bg: ColorRect
## What the other grid belongs to; walking away from it closes the screen.
var container: Node3D = null
var is_open := false

func _ready() -> void:
	layer = 20
	bg = UITheme.backdrop(0.9)
	add_child(bg)
	panel = InventoryPanel.new()
	add_child(panel)
	panel.player = Game.raid.player
	panel.setup(Profile.loadout, "raid")
	_set_open(false)

func open_with_container(c: LootContainer) -> void:
	open_grid(c.grid, c.label, c)

func open_grid(grid: InvGrid, title: String, anchor: Node3D) -> void:
	container = anchor
	panel.set_other(grid, title)
	_set_open(true)
	Sfx.ui("zip", -8.0)

func _set_open(on: bool) -> void:
	if on and Game.raid and Game.raid.hud:
		Game.raid.hud.map_open = false
	is_open = on
	bg.visible = on
	panel.visible = on
	var p: Player = Game.raid.player if Game.raid else null
	if p:
		p.ui_open = on
	if not on:
		container = null
		panel.drag = {}
		if is_instance_valid(panel.mod_panel):
			panel.mod_panel.close()
		if panel.other_grid != null:
			panel.set_other(null, "")
	Game.set_mouse_captured(not on)

func _unhandled_input(event: InputEvent) -> void:
	if Game.raid == null or Game.raid.finished or Game.raid.player == null or Game.raid.player.dead:
		return
	if event.is_action_pressed("inventory") or (is_open and event.is_action_pressed("pause")):
		if not panel.dragging():
			_set_open(not is_open)
			if is_open:
				panel.rebuild()
		get_viewport().set_input_as_handled()

func _process(_dt: float) -> void:
	if not is_open:
		return
	var p: Player = Game.raid.player
	if p == null or p.dead:
		_set_open(false)
		return
	# Walking away from a container closes it.
	if container != null and is_instance_valid(container) and p.global_position.distance_to(container.global_position) > 3.2:
		_set_open(false)
