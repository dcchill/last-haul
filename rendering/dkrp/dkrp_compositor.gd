extends CompositorEffect
## One effect per camera. Scene-owned render buffers stay with Godot.

const GPU_SHADER := preload("res://rendering/dkrp/shaders/dkrp.glsl")
const STAMPS := ["DKRP/tensor", "DKRP/kuwahara", "DKRP/reconstruction", "DKRP/end"]

var mask := Texture2DRD.new()
var _rd: RenderingDevice
var _shader: RID
var _sampler: RID
var _pipelines: Array[RID] = []
var _images: Array[RID] = []
var _retired_masks: Array[RID] = []
var _size := Vector2i.ZERO
var _divisor := 0
var _failed := false
var _lock := Mutex.new()
var _parameters := PackedFloat32Array()
var _timings: Dictionary
var _profile_gpu := false

func _init() -> void:
	effect_callback_type = EFFECT_CALLBACK_TYPE_PRE_TRANSPARENT
	access_resolved_color = true
	access_resolved_depth = true
	needs_normal_roughness = true
	enabled = false

func configure(profile: Resource, debug: int, split: float, optic: bool, profile_gpu: bool,
		kuwahara_strength: float, dither_strength: float) -> void:
	var preset: Vector3i = profile.preset()
	var blend: float = profile.kuwahara_blend * kuwahara_strength
	# Reconstruction diagnostics can still inspect the filter when its display blend is zero.
	var filter_on := debug != 3 and (blend > 0.0 or debug == 11)
	var active := filter_on or dither_strength > 0.0 or debug >= 4
	var params := PackedFloat32Array([0, 0, 0, 0, preset.x, preset.y, preset.z, 1,
		blend, profile.anisotropy_strength, profile.variance_weighting, profile.radius_scale,
		profile.edge_preservation, profile.low_light_protection, profile.distance_protection, profile.weapon_protection,
		profile.depth_rejection, profile.normal_rejection, profile.reconstruction_strength, profile.minimum_feature_size,
		debug, split, 1.0 - profile.optic_protection if optic else 1.0, float(not filter_on)])
	_lock.lock()
	_parameters = params
	_profile_gpu = profile_gpu
	_lock.unlock()
	enabled = profile.active() and active and debug != 1 and params[22] > 0.0 and supported()

func timings() -> Dictionary:
	_lock.lock()
	var sample := _timings.duplicate()
	_lock.unlock()
	return sample

static func supported() -> bool:
	return RenderingServer.get_current_rendering_method() == &"forward_plus" and RenderingServer.get_rendering_device() != null

func _prepare() -> bool:
	if _failed:
		return false
	if _shader.is_valid():
		return true
	_rd = RenderingServer.get_rendering_device()
	if _rd == null:
		return false
	var spirv: RDShaderSPIRV = GPU_SHADER.get_spirv()
	var error := spirv.get_stage_compile_error(RenderingDevice.SHADER_STAGE_COMPUTE)
	if not error.is_empty():
		push_error(error)
		_failed = true
		return false
	_shader = _rd.shader_create_from_spirv(spirv, "DKRP")
	if not _shader.is_valid():
		_failed = true
		return false
	for pass_index in 3:
		var spec := RDPipelineSpecializationConstant.new()
		spec.constant_id = 0
		spec.value = pass_index
		var pipeline := _rd.compute_pipeline_create(_shader, [spec])
		if not pipeline.is_valid():
			_failed = true
			return false
		_pipelines.append(pipeline)
	_sampler = _rd.sampler_create(RDSamplerState.new())
	_failed = not _sampler.is_valid()
	return not _failed

func _texture(size: Vector2i, format: RenderingDevice.DataFormat) -> RID:
	var desc := RDTextureFormat.new()
	desc.width = size.x
	desc.height = size.y
	desc.format = format
	desc.usage_bits = RenderingDevice.TEXTURE_USAGE_STORAGE_BIT | RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT
	return _rd.texture_create(desc, RDTextureView.new())

func _resize(size: Vector2i, divisor: int) -> bool:
	if size == _size and divisor == _divisor:
		return true
	var tensor_size := (size + Vector2i.ONE) / 2
	var filter_size := tensor_size if divisor == 2 else size
	var images: Array[RID] = [
		_texture(tensor_size, RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT),
		_texture(filter_size, RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT),
		_texture(size, RenderingDevice.DATA_FORMAT_R8_UNORM)]
	for rid in images:
		if not rid.is_valid():
			for allocated in images:
				if allocated.is_valid():
					_rd.free_rid(allocated)
			return false
	var retired := RID()
	if not _images.is_empty():
		_rd.free_rid(_images[0])
		_rd.free_rid(_images[1])
		retired = _images[2]
		_retired_masks.append(retired)
	# Replacing a texture referenced by canvas uniforms can invalidate the live draw list.
	_publish_mask.call_deferred(images[2], retired)
	_images = images
	_size = size
	_divisor = divisor
	return true

func _publish_mask(next: RID, retired: RID) -> void:
	mask.texture_rd_rid = next
	if retired.is_valid():
		RenderingServer.call_on_render_thread(func() -> void:
			_rd.free_rid(retired)
			_retired_masks.erase(retired))

func _render_callback(_type: int, data: RenderData) -> void:
	var buffers := data.get_render_scene_buffers() as RenderSceneBuffersRD
	if buffers == null or buffers.get_view_count() != 1 or not _prepare():
		return
	var size := buffers.get_internal_size()
	if size.x <= 0 or size.y <= 0:
		return
	var color := buffers.get_color_layer(0)
	var depth := buffers.get_depth_layer(0)
	var normal := buffers.get_texture_slice(&"forward_clustered", &"normal_roughness", 0, 0, 1, 1)
	if not color.is_valid() or not depth.is_valid() or not normal.is_valid():
		return
	_lock.lock()
	var params := _parameters.duplicate()
	var profile_gpu := _profile_gpu
	_lock.unlock()
	if params.size() != 24 or params[4] < 1.0 or params[22] <= 0.0:
		return
	var divisor := int(params[4])
	if not _resize(size, divisor):
		return
	var projection := data.get_render_scene_data().get_cam_projection()
	var inverse := projection.inverse()
	params[0] = inverse.z.z
	params[1] = inverse.w.z
	params[2] = inverse.z.w
	params[3] = inverse.w.w
	params[7] = clampf(absf(projection.y.y) / 1.428, 0.35, 3.0)
	var bindings: Array[RDUniform] = []
	var textures: Array[RID] = [color, depth, normal, _images[0], _images[1], _images[2]]
	for index in textures.size():
		var uniform := RDUniform.new()
		uniform.binding = index
		if index == 1 or index == 2:
			uniform.uniform_type = RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE
			uniform.add_id(_sampler)
		else:
			uniform.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE
		uniform.add_id(textures[index])
		bindings.append(uniform)
	var uniforms := UniformSetCacheRD.get_cache(_shader, 0, bindings)
	if not uniforms.is_valid():
		return
	var packed := params.to_byte_array()
	var half := (size + Vector2i.ONE) / 2
	var sizes := [half, half if divisor == 2 else size, size]
	for pass_index in sizes.size():
		if profile_gpu:
			_rd.capture_timestamp(STAMPS[pass_index])
		if pass_index == 1 and params[23] > 0.5:
			continue
		var groups: Vector2i = (sizes[pass_index] + Vector2i(7, 7)) / 8
		var commands := _rd.compute_list_begin()
		_rd.compute_list_bind_compute_pipeline(commands, _pipelines[pass_index])
		_rd.compute_list_bind_uniform_set(commands, uniforms, 0)
		_rd.compute_list_set_push_constant(commands, packed, packed.size())
		_rd.compute_list_dispatch(commands, groups.x, groups.y, 1)
		_rd.compute_list_end()
	if profile_gpu:
		_rd.capture_timestamp(STAMPS[-1])
		_read_timings()

func _read_timings() -> void:
	var timestamps := PackedInt64Array([0, 0, 0, 0])
	for i in _rd.get_captured_timestamps_count():
		var index := STAMPS.find(_rd.get_captured_timestamp_name(i))
		if index >= 0:
			timestamps[index] = _rd.get_captured_timestamp_gpu_time(i)
	if timestamps[0] == 0 or timestamps[-1] <= timestamps[0]:
		return
	_lock.lock()
	_timings = {"frame": _rd.get_captured_timestamps_frame(),
		"internal_width": _size.x, "internal_height": _size.y,
		"tensor_ms": (timestamps[1] - timestamps[0]) / 1e6,
		"kuwahara_ms": (timestamps[2] - timestamps[1]) / 1e6,
		"reconstruction_ms": (timestamps[3] - timestamps[2]) / 1e6,
		"total_ms": (timestamps[3] - timestamps[0]) / 1e6}
	_lock.unlock()

func _notification(what: int) -> void:
	if what != NOTIFICATION_PREDELETE or _rd == null:
		return
	var device := _rd
	var rids := _images.duplicate()
	rids.append_array(_retired_masks)
	rids.append_array(_pipelines)
	rids.append(_sampler)
	rids.append(_shader)
	RenderingServer.call_on_render_thread(func() -> void:
		for rid: RID in rids:
			if rid.is_valid():
				device.free_rid(rid))
