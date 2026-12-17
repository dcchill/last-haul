extends Node3D
## Isolated dev entry point: real controller, disposable profile, no raid/hub integration.

const BUNKER := "res://scenes/maps/bunker/bunker_greybox.tscn"
var player: Player
var bunker: Node3D

func _ready() -> void:
	Profile.save_path = "user://bunker_walkthrough_profile.json"
	Profile.new_profile()
	bunker = load(BUNKER).instantiate()
	add_child(bunker)
	player = Player.new()
	player.start_in_first_person = true
	player.setup(Profile.loadout, Profile.character)
	player.position = bunker.get_node("Markers/ArrivalAfterExtraction").position
	player.rotation.y = PI * 0.5
	add_child(player)
	if DisplayServer.get_name() != "headless":
		Game.set_mouse_captured(true)
	var layer := CanvasLayer.new()
	var hint := Label.new()
	hint.text = "BUNKER  |  WASD: walk   Mouse: look   Shift: sprint   Esc: release mouse"
	hint.position = Vector2(20, 16)
	layer.add_child(hint)
	add_child(layer)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		Game.set_mouse_captured(Input.mouse_mode != Input.MOUSE_MODE_CAPTURED)
