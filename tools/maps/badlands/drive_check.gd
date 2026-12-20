extends Node3D
## Drive the delivered road mesh. Each driver uses normal vehicle input,
## with the centreline ahead as a target. Never teleport a moving vehicle.
const Land := preload("res://scripts/world/badlands/river_bend.gd")
const RUNS := [["Transfer road",8.,312.],["Intake road",276.,480.],["Medical row",70.,252.],
	["Flight service",67.,274.],["Freight bridge",12.,345.],["Inspection turn",6.,133.],
	["Canyon highway",1029.,1300.],["Quarry grade",18.,279.],
	["Juniper drive",6.,395.],["Mesa circle",10.,354.],["Schoolhouse lane",4.,111.],
	["Cider street",7.,142.],["Packinghouse lane",5.,162.],["Cottonwood road",7.,321.],
	["School court",3.,72.],["Officers row",6.,284.],["South quarters",9.,260.]]

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/terrain/river_bend.json"))
	var land := Land.new()
	add_child(land)
	land.build(Land.Delivery.new(plan.chunks),Rect2(),plan)
	land.enable_collision()
	var drivers := []
	var eyes := PackedVector3Array()
	for run: Array in RUNS:
		var guide := Curve3D.new()
		guide.bake_interval = .66
		for p: Array in plan.roads[run[0]].centreline_xyz:
			guide.add_point(Vector3(p[0],p[1]+.15,p[2]))
		var car := Vehicle.create("suv_utility")
		var from := guide.sample_baked(run[1])
		add_child(car)
		car.position = from+Vector3.UP*.21
		car.look_at(guide.sample_baked(run[1]+5.)+Vector3.UP*.21)
		car.input = VehicleInput.new()
		car.drive.engine_running = true
		drivers.append({"car":car,"guide":guide,"road":run[0],"end":run[2],"gap":0.,"peak":0.,"air":0,"done":false,"at":run[1]})
		eyes.append(from)
	land.focus_group(eyes)
	for i in 45:
		await get_tree().physics_frame
	for tick in 3200:
		var complete := true
		for i in drivers.size():
			var d: Dictionary = drivers[i]
			if d.done:
				continue
			complete = false
			var car: Vehicle = d.car
			var guide: Curve3D = d.guide
			var here := guide.get_closest_offset(car.position)
			d.at = here
			eyes[i] = car.position
			d.gap = maxf(d.gap,car.position.distance_to(guide.sample_baked(here)))
			d.peak = maxf(d.peak,car.speed_kmh())
			if car.drive.grounded_count()==0:
				d.air += 1
			if here>=d.end or d.gap>3.:
				d.done = true
				car.freeze = true
				continue
			var target := car.to_local(guide.sample_baked(here+7.5))
			var turn := atan2(target.x,-target.z)
			car.input.steer = clampf(turn*(2.35+.014*car.speed_kmh()),-1.,1.)
			car.input.throttle = clampf((37.-car.speed_kmh())*.149,-.4,1.)
		if complete:
			break
		if tick%40==0:
			land.focus_group(eyes)
		await get_tree().physics_frame
	var errors := 0
	for d: Dictionary in drivers:
		print("DRIVE ",d.road," reached %.1f / %.1f m  peak %.1f km/h  max deviation %.2f m  airborne frames %d" % [d.at,d.end,d.peak,d.gap,d.air])
		if d.at<d.end or d.air or d.gap>2.4:
			errors += 1
	print("Driving errors ",errors)
	get_tree().quit(1 if errors else 0)
