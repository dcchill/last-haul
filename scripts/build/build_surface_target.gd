class_name BuildSurfaceTarget
extends Node3D
## The interaction point for a finish job on a wall, floor or ceiling. It appears while a job
## runs and offers the finalize step when the work is ready.

var world: BuildWorld
var job_id := ""

func job() -> Dictionary:
	return world.service.st().surface_jobs.get(job_id, {})

func get_prompt(_player: Player) -> String:
	var j := job()
	if j.is_empty():
		return ""
	var f := BuildDefs.finish(String(j.finish))
	var s := BuildDefs.surface(String(j.surface))
	if j.phase == "ready":
		return "[F] Work complete: apply %s to the %s" % [String(f.name).to_lower(), String(s.name).to_lower()]
	return "%s on the %s: %s left" % [f.name, String(s.name).to_lower(), BuildDefs.duration_text(world.service.progress(j).remaining)]

func interact(_player: Player) -> void:
	var j := job()
	if not j.is_empty() and j.phase == "ready":
		world.finalize_finish(job_id)
