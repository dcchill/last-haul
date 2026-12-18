extends Node
## Collision and trees never wait on a disk read. Only the understorey and
## small scree are streamed, with an extra ring for fast travel and camera cuts.
const FILE := "res://data/terrain/badlands_cells.gz"
const LOAD := 1130.0
const RETAIN := 1440.0
var index: Array
var habitat: Node
var resident := {}
var pending := {}
var last := Vector2.INF
var loaded := 0
var evicted := 0

class Parcel:
	var batches := []
	var task := -1

	func read(offset: int, length: int) -> void:
		var file := FileAccess.open(FILE,FileAccess.READ)
		file.seek(offset)
		var stream := StreamPeerBuffer.new()
		stream.data_array = file.get_buffer(length).decompress_dynamic(-1,FileAccess.COMPRESSION_GZIP)
		while stream.get_available_bytes():
			var kind := stream.get_u8()
			if not kind:
				break
			var bytes: PackedByteArray = stream.get_data(stream.get_u32())[1]
			batches.append([kind-1,bytes.to_float32_array()])

func focus(at: Vector3) -> void:
	var pos := Vector2(at.x,at.z)
	if last.distance_to(pos)<64:
		return
	last = pos
	for key: Vector2 in resident.keys():
		if pos.distance_to(key)>RETAIN:
			for node in resident[key]:
				node.queue_free()
			resident.erase(key)
			evicted += 1
	for row in index:
		var key := Vector2(row[0],row[1])
		if pos.distance_to(key)>LOAD or pending.has(key) or resident.has(key):
			continue
		var parcel := Parcel.new()
		pending[key] = parcel
		parcel.task = WorkerThreadPool.add_task(parcel.read.bind(row[2],row[3]))

func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam:
		focus(cam.global_position)
	var budget := 3
	for key: Vector2 in pending.keys():
		var parcel: Parcel = pending[key]
		if not WorkerThreadPool.is_task_completed(parcel.task):
			continue
		WorkerThreadPool.wait_for_task_completion(parcel.task)
		pending.erase(key)
		if last.distance_to(key)>RETAIN:
			continue
		var views := []
		for pair in parcel.batches:
			views.append(habitat.populate(pair[0],pair[1]))
		resident[key] = views
		loaded += 1
		budget -= 1
		if not budget:
			break

func _exit_tree() -> void:
	for parcel in pending.values():
		WorkerThreadPool.wait_for_task_completion(parcel.task)
	pending.clear()
