extends RefCounted
## Sample all external closed leaves and glazing, including the panel centre
## seam. One hit on some other wall or a neighboring property cannot pass.
const NORMAL := {"front":Vector3.BACK,"west":Vector3.LEFT,"east":Vector3.RIGHT,"rear":Vector3.FORWARD}


static func audit(raid: Raid, buildings: Dictionary) -> bool:
	var world := raid.get_world_3d().direct_space_state
	var failed := {}
	var stats := {}
	for row: Dictionary in buildings.values():
		var host: Node3D = row.host
		var count := 0
		var rays := 0
		for o: Dictionary in row.plan.openings:
			if o.a != "exterior" or o.state not in ["sealed","glazed","conditional","operable"]:
				continue
			var normal: Vector3
			if o.wall == "bow":
				normal = Vector3.BACK.rotated(Vector3.UP,deg_to_rad(o.angle))
			else:
				normal = NORMAL[o.wall]
			var tangent := Vector3.UP.cross(normal)
			var center := Vector3(o.at[0],o.at[1],o.at[2])
			count += 1
			for u: float in [-.37,0.,.37]:
				for v: float in [.14,.5,.86]:
					var pos: Vector3 = center+tangent*(o.width*u)+Vector3.UP*(o.height*v)
					var from := host.to_global(pos+normal*.42)
					var to := host.to_global(pos-normal*.42)
					for sign_ in [1,-1]:
						var ray := PhysicsRayQueryParameters3D.create(from if sign_>0 else to,
							to if sign_>0 else from, DPMEnv.WORLD_AND_DOORS)
						ray.hit_from_inside = true
						var hit := world.intersect_ray(ray)
						rays += 1
						if hit.is_empty() or not host.is_ancestor_of(hit.collider):
							var name: String = row.plan.id + "/" + o.id
							if not failed.has(name):
								failed[name] = []
							failed[name].append([u,v,sign_])
		stats[row.plan.id] = {"openings":count,"rays":rays}
	print("CITY barriers ",JSON.stringify({"coverage":stats,"failed":failed}))
	return failed.is_empty()
