extends Node3D
## A staged night shift inside the actual room. No BuildState or save mutations.
const DESIGN := preload("res://scripts/ui/instruments.gd")
const EYE := Vector3(1.24,5.33,27.94)
const LOOK := Vector3(3.1,5.07,24.73)
const TARGETS := {
	"Continue to Bunker":[Vector3(2.09,5.28,27.01),Vector3(3.72,4.99,24.56)],
	"New Game":[Vector3(2.54,5.38,27.2),Vector3(4.67,4.94,24.54)],
	"Settings":[Vector3(2.78,5.28,26.6),Vector3(3.9,5.12,24.61)],
	"Credits":[Vector3(1.6,5.32,27.54),Vector3(3.24,5.12,24.7)],
	"Quit":[Vector3(2.1,5.2,27.35),Vector3(5.47,4.98,24.77)]
}
var cam := Camera3D.new()
var move:Tween
var tone:AudioStreamPlayer

func _ready() -> void:
	add_child(preload("res://assets/ui/quarters.scn").instantiate())
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("91a9b9")
	env.ambient_light_energy = 0.24
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.glow_enabled = true
	env.ssao_enabled = true
	we.environment = env
	add_child(we)
	# The local coordinates are the bunker build coordinates, floor at 4 m.
	_piece("steel_locker",Vector3(5.52,4,24.65))
	_piece("metal_cabinet",Vector3(2.58,4,24.63))
	_piece("wooden_table",Vector3(4,4,24.72))
	_piece("desk_lamp",Vector3(3.46,4.765,24.57))
	_piece("personal_computer",Vector3(4.03,4.765,24.67),-0.17)
	_piece("wall_shelf",Vector3(4,5.77,24.16))
	_piece("wooden_crate",Vector3(5.16,4,25.63),-0.24)
	_piece("rug",Vector3(4.02,4.01,26))
	_piece("mattress_bed",Vector3(1.05,4.01,26.4))
	Props.place(self,"tool_box",Vector3(4.57,4.765,24.58),-7)
	Props.place(self,"food_box",Vector3(4.14,5.83,24.27),9)
	Props.place(self,"bedroll",Vector3(2.35,4,25.55),-18)
	# Loose work orders, bindings and a pencil on the handled side of the desk.
	var mk := MeshKit.new()
	for i in 4:
		mk.box("paper",Vector3(3.57+i*0.015,4.767+i*0.003,24.89),Vector3(0.22,0.002,0.31))
	mk.tube("wood",Vector3(3.58,4.782,24.88),Vector3(3.71,4.782,24.95),0.005,0.005,8)
	for i in 7:
		mk.box("steel_dark",Vector3(3.61,4.778,24.79+i*0.012),Vector3(0.14 if i%3 else 0.09,0.001,0.003))
	add_child(mk.build_instance())
	var lcd := Label3D.new()
	lcd.font=DESIGN.FACE
	lcd.text = "FIELD OS\n______________\n"+("LOCAL RECORD" if Profile.has_save() else "NO RECORD")
	lcd.font_size=40
	lcd.pixel_size=0.00087
	lcd.outline_size=0
	lcd.modulate=Color("12332c")
	lcd.rotation.y=-0.17
	lcd.position=Vector3(4.03,4.765,24.67)+lcd.basis*Vector3(-0.05,0.31,-0.055)
	add_child(lcd)
	_light(Vector3(3.5,5.05,24.68),Color("ffbe7f"),2.4,3.6,true)
	_light(Vector3(4.0,5.14,24.97),Color("9fe9da"),0.32,0.96,false)
	_light(Vector3(6.92,6.15,26.3),Color("94bdda"),3.4,5.8,true)
	add_child(cam)
	cam.fov=43
	cam.look_at_from_position(EYE,LOOK)
	cam.make_current()
	tone = AudioStreamPlayer.new()
	tone.bus = &"Ambience"
	tone.stream = preload("res://assets/ui/type/quarters.wav")
	tone.volume_db = -16
	add_child(tone)
	tone.finished.connect(tone.play)
	tone.play()
	# The room is still between selections. Repaint on resize or camera motion.
	get_viewport().size_changed.connect(_still)
	_still.call_deferred()

func _still() -> void:
	if not move or not move.is_running():
		(get_viewport() as SubViewport).render_target_update_mode=SubViewport.UPDATE_ONCE

func _piece(id:String, at:Vector3, yaw:=0.0) -> void:
	var piece := MeshInstance3D.new()
	piece.mesh=BuildModels.for_def(BuildDefs.buildable(id)).mesh
	piece.position=at
	piece.rotation.y=yaw
	add_child(piece)

func _light(at:Vector3, tint:Color, energy:float, radius:float, shadows:bool) -> void:
	var light := OmniLight3D.new()
	light.position=at
	light.light_color=tint
	light.light_energy=energy
	light.omni_range=radius
	light.shadow_enabled=shadows
	add_child(light)

func focus(id:String) -> void:
	if move:
		move.kill()
	var points:Array=TARGETS.get(id,[EYE,LOOK])
	if Game.settings.ui_reduce_motion:
		cam.look_at_from_position(EYE,LOOK)
		_still()
		return
	var goal := Transform3D(Basis.IDENTITY,points[0]).looking_at(points[1])
	(get_viewport() as SubViewport).render_target_update_mode=SubViewport.UPDATE_ALWAYS
	move=create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	move.tween_property(cam,"transform",goal,0.62)
	move.tween_property(tone,"volume_db",-19.0 if id=="Settings" else -16.0,0.35)
	move.finished.connect(_still.call_deferred)
