extends RefCounted
## Additional on-site witnesses. This camera may crouch, never moves the player,
## and tries other angles if a solid lies between the camera and the subject.
var observations := {}
var current := ""
var camera: Camera3D
var zone: Node3D
var folder: String
const EYES := {
	"barrel":[-2162.93,223.383,275.71],
	"tackle_box":[-201.551,375.305,-2238.902],
	"dry_bag":[-202.22,375.391,-2238.374],
	"dry_grass_tufts":[-2436.21,248.24,-245.4],
	"folded_camp_chair":[-2126.62,280.51,2443.85],
	"used_bandage_wrapper":[2014.64,242.13,3.34],
	"truck_box":[2035.63,242.72,-4.85],
	"car_green":[3143.68,257.97,-572.84],
	"water_tank":[2005.38,242.79,-9.53],
	"gurney":[2013.31,242.624,-2.83],
	"iv_stand":[2012.68,242.7,-6.92],
	"flattened_grass_patch":[2010.19,242.125,20.45]}

func collect(review,world: Node3D,out: String) -> void:
	camera = review.camera
	zone = world
	folder = out
	if OS.get_cmdline_user_args().has("select") and FileAccess.file_exists(out.path_join("angles.json")):
		observations = JSON.parse_string(FileAccess.get_file_as_string(out.path_join("angles.json")))
	var todo := {}
	for path: String in review.instances:
		var bounds := AABB()
		for pair in review.samples[path]:
			var box: AABB = pair[1]*pair[0].get_aabb()
			bounds = bounds.merge(box) if bounds.has_surface() else box
		var instance: Array = review.instances[path][0]
		var lot: Node3D = instance[0]
		var origin: Transform3D = lot.global_transform*instance[1]
		if not todo.has(lot):
			todo[lot] = []
		todo[lot].append([path.get_file().get_basename(),origin,bounds])
	await woodland()
	for lot in todo:
		for row in todo[lot]:
			var name: String = row[0]
			var xf: Transform3D = row[1]
			var box: AABB = row[2]
			var focus := xf*box.get_center()
			var front := xf.basis.z
			var span := box.size[box.size.max_axis_index()]
			var offset := clampf(span*0.82+0.48,0.63,5.4)
			var base: float = lot.position.y
			if lot.name == &"Farmhouse" and focus.y-base>=2.94:
				base += 3.0
			elif absf((xf*box.position).y-base)>0.32:
				base = world.terrain.height_at(focus.x,focus.z)
			var elevation := base+(1.12 if span<0.83 and focus.y-base<0.9 else 1.63)
			var eye: Vector3
			var best := INF
			for angle in [0.44,-0.51,0.0,1.04,-1.18,1.92,-2.09,2.93]:
				var p := focus+front.rotated(Vector3.UP,angle)*offset
				p.y = elevation
				var hit := ray(p,focus)
				var error := 0.0
				if not hit.is_empty():
					var q: Vector3 = xf.affine_inverse()*hit.position
					error = q.distance_to(q.clamp(box.position,box.end))
				if not ray(p-Vector3.UP*0.54,p+Vector3.UP*0.26).is_empty():
					error += 2.0
				if error<best:
					best = error
					eye = p
				if best<0.05:
					break
			if EYES.has(name):
				var a: Array = EYES[name]
				eye = Vector3(a[0],a[1],a[2])
				best = -1.0 # hand-framed
			if name=="car_rust":
				eye = focus+Vector3(-3.2,0.94,3.17)
				best = -1.0 # hand-framed
			await witness(name,lot.name,eye,focus,best)
	var file := FileAccess.open(out.path_join("angles.json"),FileAccess.WRITE)
	file.store_string(JSON.stringify(observations))
	file.close()
	print("CLOSE ",observations.size())

func ray(a: Vector3,b: Vector3) -> Dictionary:
	var state := camera.get_world_3d().direct_space_state
	return state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b))

func woodland() -> void:
	# Use transforms already present on the insertion's streamed MultiMeshes.
	var seen := {}
	var plants = zone.terrain._plants
	var at := Vector3(-2908,426,-2068)
	for n in zone.terrain.find_children("*","MultiMeshInstance3D",true,false):
		var mm: MultiMesh = n.multimesh
		var group: int = plants.ground.find(mm.mesh)
		var name := "ground_"+str(group) if group>=0 else ""
		for i in plants.trees.size():
			if mm.mesh==plants.trees[i][0]:
				name = "tree_%d_0"%i
		if name.is_empty():
			continue
		for j in mm.instance_count:
			var p: Vector3 = n.global_transform*mm.get_instance_transform(j).origin
			if not seen.has(name) or at.distance_squared_to(p)<at.distance_squared_to(seen[name]):
				seen[name] = p
	for key: String in seen:
		var log := key.begins_with("tree")
		var focus: Vector3 = seen[key]+Vector3.UP*(1.13 if log else 0.22)
		var eye := focus+Vector3(0.92,0,1.25)*(1.71 if log else 0.94)
		eye.y = zone.terrain.height_at(eye.x,eye.z)+(1.62 if log else 1.03)
		await witness(key,"Forest",eye,focus,0)

func witness(key: String,lot: String,eye: Vector3,focus: Vector3,error: float) -> void:
	var args := OS.get_cmdline_user_args()
	if args.has("select") and not args.has(key):
		return
	camera.position = eye
	camera.look_at(focus)
	zone.grade.snap()
	for i in (58 if current!=lot else 13):
		await RenderingServer.frame_post_draw
	var img := camera.get_viewport().get_texture().get_image()
	img.save_jpg(folder.path_join(key+".jpg"),0.95)
	observations[key] = [lot,str(eye),str(focus),error]
	current = lot
	print("DETAIL ",key," ",lot," ",error)
