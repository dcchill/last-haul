extends Area3D
## Runtime service target; architecture and baked map remain unchanged.

var title := ""
var activate: Callable

func _ready() -> void:
	collision_layer = 1 << 4
	collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.7, 1.8, 0.7)
	shape.shape = box
	shape.position.y = 1.0
	add_child(shape)
	var label := Label3D.new()
	label.text = title
	label.position.y = 2.1
	label.font_size = 32
	label.pixel_size = 0.0035
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(label)

func get_prompt(_player: Player) -> String:
	return "[F] " + title

func interact(_player: Player) -> void:
	activate.call()
