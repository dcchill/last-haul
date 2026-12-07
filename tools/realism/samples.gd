class_name RealismSamples
extends RefCounted
## The four existing assets rematerialed for validation test V4: a prop, a weapon, a human
## and an infected. pair() returns the model as the game builds it today and the same model
## with adapted meshes. Review and test use only; no game asset or builder is changed.

const KINDS := ["prop", "weapon", "human", "infected"]
const PATHS := {
	"prop": "res://assets/props/filing_cabinet.glb",
	"weapon": "res://assets/weapons/ak47/ak47.glb",
	"human": "res://assets/scavs/collector.glb",
	"infected": "res://assets/infected/runner/runner.glb",
}
## The swatches the runner's faces sample, in the source file.
const PALETTE := "res://assets/infected/runner/runner_lp3_runner_f3200_palette.png"

## Source mesh -> adapted mesh for the same model. Built from the imported file before any
## game builder replaces materials on the shared resources.
static var _cache: Dictionary = {}

static func adapted(kind: String) -> Dictionary:
	if _cache.has(kind):
		return _cache[kind]
	var out := {}
	var uvs := RealismAdapt.read_uvs(kind)
	var material := RealismAdapt.material(kind)
	var root: Node = (load(PATHS[kind]) as PackedScene).instantiate()
	for mi: MeshInstance3D in meshes_of(root):
		var mesh := RealismAdapt.atlas(mi.mesh, uvs.get(String(mi.name), PackedVector2Array()), material)
		if mesh != null:
			out[mi.mesh] = mesh
	root.free()
	_cache[kind] = out
	return out

## Every mesh instance of a model, the root included.
static func meshes_of(root: Node) -> Array:
	var out: Array = root.find_children("*", "MeshInstance3D", true, false)
	if root is MeshInstance3D:
		out.push_front(root)
	return out.filter(func(mi): return mi.mesh != null)

## [today's model, rematerialed model], both standing on y = 0 at the origin.
static func pair(kind: String) -> Array:
	var swap := adapted(kind)
	var out: Array = []
	for after in [false, true]:
		var node: Node3D
		match kind:
			"prop":
				if after:
					node = (load(PATHS.prop) as PackedScene).instantiate()
				else:
					var mk := MeshKit.new()
					PropModels.draw("filing_cabinet", false, mk)
					node = mk.build_instance()
			"weapon":
				node = WeaponModels.build("ak47")
			"human":
				node = ScavModel.create("collector")
			"infected":
				node = InfectedModels.build("runner")
		if after:
			for mi: MeshInstance3D in meshes_of(node):
				if swap.has(mi.mesh):
					mi.mesh = swap[mi.mesh]
					mi.material_override = null
					for s in mi.mesh.get_surface_count():
						mi.set_surface_override_material(s, null)
		out.append(node)
	return out
