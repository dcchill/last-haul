extends "city_climate.gd"
## Rain cover is a roof test. Wind and heat still blend at walls and doors.
## The supports live with the building, independent of furniture streaming.
const FALL_LAYER := 1 << 18
var covers := 0


func cover(session: Raid) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var fx := session.player.thermal.get_node("ThermalFx") as ThermalFx
	# Cold air makes the short breath puffs visible against dark brick. Fade
	# their corners locally while the thermal system still controls opacity.
	var breath := fx._breath.draw_pass_1 as QuadMesh
	var falloff := GradientTexture2D.new()
	falloff.gradient = Gradient.new()
	falloff.gradient.offsets = PackedFloat32Array([0.,.4,.76,1.])
	falloff.gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,.63),Color(1,1,1,.1),Color.TRANSPARENT])
	falloff.fill = GradientTexture2D.FILL_RADIAL
	falloff.fill_from = Vector2(.5,.5)
	falloff.fill_to = Vector2(1.,.5)
	(breath.material as StandardMaterial3D).albedo_texture = falloff
	for emitter: GPUParticles3D in [fx._rain,fx._snow]:
		emitter.layers |= FALL_LAYER
		var material := emitter.process_material as ParticleProcessMaterial
		material.collision_mode = ParticleProcessMaterial.COLLISION_HIDE_ON_CONTACT
	for row: Dictionary in session.get("buildings").values():
		var host: Node3D = row.host
		for box: AABB in session.zone.lots[row.plan.id].shelter:
			var blocker := GPUParticlesCollisionBox3D.new()
			blocker.position = box.get_center()
			blocker.size = box.size + Vector3(.25,.0,.25)
			blocker.cull_mask = FALL_LAYER
			host.add_child(blocker)
			covers += 1


func sample(p: Vector3, s: ThermalSample) -> void:
	super(p,s)
	if not s.volume and not _lintel(p):
		return
	s.shelter = 1.
	s.rain = 0.
	s.snow = 0.


## Room air stops at each finish face. Cover continues over narrow doorway
## thresholds and through the open stair wells, within the surveyed outline.
func _lintel(p: Vector3) -> bool:
	for chamber in _cells.get(_cell_of(p),_no_cell):
		if not chamber is Chamber:
			continue
		if chamber.local.grow(.125).has_point(chamber.inverse * p) \
				and Geometry2D.is_point_in_polygon(Vector2(p.x,p.z),chamber.footprint):
			return true
	return false
