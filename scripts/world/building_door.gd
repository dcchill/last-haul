extends Door
## Persisted configuration for native authored buildings; interaction remains Door's.
@export var opening_width := 1.15
@export var opening_height := 2.04
@export var finish := "pbr_wood_oak"

func _ready() -> void:
	setup(opening_width,opening_height,"wood")
	PbrRemat.apply(self,"aged")
	for mesh: MeshInstance3D in find_children("*","MeshInstance3D",true,false):
		for i in mesh.mesh.get_surface_count():
			if mesh.mesh.surface_get_name(i) in ["wood","wood_dark"]:
				mesh.set_surface_override_material(i,Mats.still(finish))
