#[compute]
#version 450

layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;
layout(constant_id = 0) const int PASS = 0;

layout(set = 0, binding = 0, rgba16f) uniform image2D scene;
layout(set = 0, binding = 1) uniform sampler2D depth_tex;
layout(set = 0, binding = 2) uniform sampler2D normal_tex;
layout(set = 0, binding = 3, rgba16f) uniform image2D tensor_tex;
layout(set = 0, binding = 4, rgba16f) uniform image2D filtered_tex;
layout(set = 0, binding = 5, r8) uniform writeonly image2D dither_mask;

layout(push_constant, std430) uniform Parameters {
	vec4 inverse_projection; // z and w columns, evaluated at center for view-space Z.
	vec4 layout_params; // filter divisor, sectors, radius cap, reference focal-length scale
	vec4 painter; // blend, anisotropy, variance weighting, radius scale
	vec4 protection; // edges, low light, distance, viewmodel
	vec4 rejection; // depth, normal, reconstruction, minimum feature size
	vec4 review; // debug mode, split, optic availability, display-only flag
} p;

const ivec2 AXIS[4] = ivec2[4](ivec2(1, 0), ivec2(-1, 0), ivec2(0, 1), ivec2(0, -1));
const vec3 LUMA = vec3(0.2126, 0.7152, 0.0722);
const vec2 RING[16] = vec2[16](
	vec2(1, 0), vec2(0.924, 0.383), vec2(0.707, 0.707), vec2(0.383, 0.924),
	vec2(0, 1), vec2(-0.383, 0.924), vec2(-0.707, 0.707), vec2(-0.924, 0.383),
	vec2(-1, 0), vec2(-0.924, -0.383), vec2(-0.707, -0.707), vec2(-0.383, -0.924),
	vec2(0, -1), vec2(0.383, -0.924), vec2(0.707, -0.707), vec2(0.924, -0.383));

ivec2 bounded(ivec2 pos) {
	return clamp(pos, ivec2(0), imageSize(scene) - 1);
}

float view_distance(ivec2 pos) {
	float z = texelFetch(depth_tex, bounded(pos), 0).r;
	if (z <= 0.0000001) {
		return 0.0;
	}
	vec4 inv = p.inverse_projection;
	return abs((z * inv.x + inv.y) / (z * inv.z + inv.w));
}

vec3 view_normal(ivec2 pos) {
	// Forward+ stores an encoded XYZ normal. Roughness is independent.
	return normalize(texelFetch(normal_tex, bounded(pos), 0).xyz * 2.0 - 1.0);
}

float sector_position(vec2 offset, int sectors) {
	// Interpolate adjacent octants without a transcendental operation per tap.
	vec2 a = abs(offset);
	float octant = a.x >= a.y ? a.y / a.x : 2.0 - a.x / a.y;
	octant = offset.x < 0.0 ? 4.0 - octant : octant;
	octant = offset.y < 0.0 ? 8.0 - octant : octant;
	return octant * (float(sectors) / 8.0);
}

float luminance(ivec2 pos) {
	return sqrt(max(dot(imageLoad(scene, bounded(pos)).rgb, LUMA), 0.0));
}

float depth_delta(float a, float b) {
	return abs(a - b) / max(min(a, b), 0.5);
}

float depth_match(float a, float b) {
	float threshold = mix(0.14, 0.022, p.rejection.x);
	return 1.0 - smoothstep(threshold * 0.35, threshold, depth_delta(a, b));
}

float normal_match(vec3 a, vec3 b) {
	float threshold = mix(0.6, 0.16, p.rejection.y);
	return 1.0 - smoothstep(threshold * 0.35, threshold, 1.0 - dot(a, b));
}

float distance_weight(float z) {
	float equivalent = z / p.layout_params.w;
	// At 75 m, retain the original even when the distance slider is reduced.
	return (1.0 - p.protection.z * smoothstep(8.0, 65.0, equivalent))
		* (1.0 - smoothstep(55.0, 75.0, max(z, equivalent))) * step(0.0001, z);
}

float light_weight(vec3 rgb) {
	float luma = max(dot(rgb, LUMA), 0.0);
	float protected_luma = smoothstep(0.018, 0.095, luma) * (1.0 - smoothstep(1.10, 2.50, luma));
	return mix(1.0, protected_luma, p.protection.y);
}

float near_weight(float z) {
	return smoothstep(0.8, 1.35, z) * p.review.z
		* mix(1.0 - p.protection.w, 1.0, smoothstep(1.35, 1.8, z));
}

float filter_radius(float z) {
	float equivalent = z / p.layout_params.w;
	float reference = 4.0 - smoothstep(8.0, 16.0, equivalent)
		- smoothstep(23.0, 32.0, equivalent) - smoothstep(47.0, 58.0, equivalent);
	float scaled = reference * float(imageSize(scene).y) / 1080.0 / p.layout_params.x;
	float floor_radius = mix(1.75, 1.0, smoothstep(8.0, 30.0, equivalent));
	return min(p.layout_params.z, max(floor_radius, scaled * p.painter.w));
}

ivec2 native_pos(ivec2 texel, int stride) {
	return bounded(texel * stride + stride / 2);
}

void structure_tensor(ivec2 id) {
	ivec2 pos = native_pos(id, 2);
	vec3 tensor = vec3(0.0);
	float peak = 0.0;
	for (int i = 0; i < 4; ++i) {
		ivec2 q = pos + ivec2(i % 2 - 1, i / 2 - 1);
		float dx = luminance(q + ivec2(1, 0)) - luminance(q - ivec2(1, 0));
		float dy = luminance(q + ivec2(0, 1)) - luminance(q - ivec2(0, 1));
		tensor += vec3(dx * dx, dx * dy, dy * dy);
		peak = max(peak, length(vec2(dx, dy)));
	}
	vec2 orientation = vec2(tensor.x - tensor.z, 2.0 * tensor.y);
	float coherence = length(orientation) / max(tensor.x + tensor.z, 0.00001);
	float theta = dot(orientation, orientation) > 0.000000001
		? 0.5 * atan(orientation.y, orientation.x) : 0.0;
	imageStore(tensor_tex, id, vec4(-sin(theta), cos(theta), coherence, peak));
}

void kuwahara(ivec2 id) {
	int stride = int(p.layout_params.x);
	ivec2 pos = native_pos(id, stride);
	vec3 center = imageLoad(scene, pos).rgb;
	float z = view_distance(pos);
	if (distance_weight(z) * light_weight(center) * near_weight(z) < 0.015) {
		imageStore(filtered_tex, id, vec4(center, 0.0));
		return;
	}

	vec3 n = view_normal(pos);
	vec4 structure = imageLoad(tensor_tex, pos / 2);
	vec2 tangent = structure.xy;
	vec2 across = vec2(-tangent.y, tangent.x);
	float elongation = 1.0 + 0.65 * p.painter.y * structure.z;
	float close_range = 1.0 - smoothstep(10.0, 28.0, z / p.layout_params.w);
	float stroke = smoothstep(0.75, 1.0, p.painter.y) * structure.z * close_range;
	float tangent_reach = elongation + 2.0 * stroke;
	float radius = filter_radius(z);
	int footprint = int(ceil(min(p.layout_params.z, radius * elongation)));
	int sectors = int(p.layout_params.y);
	vec4 sums[8];
	vec2 moments[8];
	float center_luma = sqrt(max(dot(center, LUMA), 0.0));
	for (int s = 0; s < sectors; s++) {
		sums[s] = vec4(center * 0.27, 0.27);
		moments[s] = vec2(center_luma, center_luma * center_luma) * 0.27;
	}
	// Above a 5×5 window, keep a dense inner ring and cap the outer gather at 16 taps.
	int width = 2 * footprint + 1;
	bool sparse = footprint > 2;
	int count = sparse ? 24 : width * width;
	for (int tap = 0; tap < count; tap++) {
		vec2 offset;
		if (sparse) {
			float outer = min(float(footprint), max(2.0, radius * 0.86));
			if (tap < 8) {
				offset = round(RING[2 * tap]);
			} else {
				vec2 direction = RING[tap - 8];
				// Stretch the outer ring along the surface direction within the same tap budget.
				vec2 wide = tangent * direction.x * tangent_reach + across * direction.y / elongation;
				offset = round(mix(direction, wide, min(1.0, 3.0 * stroke)) * outer);
			}
			if (tap >= 8 && max(abs(offset.x), abs(offset.y)) <= 1.0) {
				continue;
			}
		} else {
			offset = vec2(tap % width, tap / width) - float(footprint);
		}
		if (dot(offset, offset) == 0.0) {
			continue;
		}
		vec2 ellipse = vec2(dot(offset, tangent) / tangent_reach, dot(offset, across) * elongation) / radius;
		float r2 = dot(ellipse, ellipse);
		if (r2 > 1.05) {
			continue;
		}
		ivec2 q = pos + ivec2(offset) * stride;
		if (any(notEqual(q, bounded(q)))) {
			continue;
		}
		float w = depth_match(z, view_distance(q));
		if (w <= 0.01) {
			continue;
		}
		w *= normal_match(n, view_normal(q));
		if (w <= 0.01) {
			continue;
		}
		vec3 rgb = imageLoad(scene, q).rgb;
		float l = sqrt(max(dot(rgb, LUMA), 0.0));
		w *= 1.0 - 0.65 * min(r2, 1.0);
		// Overlapping sectors avoid a discontinuity at angular sector boundaries.
		float sector = sector_position(ellipse, sectors);
		int first = int(floor(sector)) % sectors;
		int second = (first + 1) % sectors;
		vec4 color = vec4(rgb, 1.0) * w;
		vec2 metric = vec2(l, l * l) * w;
		sums[first] += color * (1.0 - fract(sector));
		sums[second] += color * fract(sector);
		moments[first] += metric * (1.0 - fract(sector));
		moments[second] += metric * fract(sector);
	}
	vec3 result = vec3(0.0);
	float total = 0.0;
	for (int s = 0; s < sectors; s++) {
		float samples = sums[s].a;
		vec2 m = moments[s] / samples;
		float variance = max(0.0, m.y - m.x * m.x);
		float support = smoothstep(0.27, 1.45, samples);
		float w = support / (1.0 + variance * mix(250.0, 10000.0, p.painter.z));
		result += (sums[s].rgb / samples) * w;
		total += w;
	}
	imageStore(filtered_tex, id, vec4(total > 0.0001 ? result / total : center, 1.0));
}

void reconstruct(ivec2 id) {
	int debug = int(p.review.x);
	if ((p.review.y > 0.0 && float(id.x) < p.review.y * float(imageSize(scene).x)) || debug == 1) {
		imageStore(dither_mask, id, vec4(0.0));
		return;
	}

	vec4 original = imageLoad(scene, id);
	float z = view_distance(id);
	float dist = distance_weight(z);
	float light = light_weight(original.rgb);
	float near = near_weight(z);
	if (debug < 4 && dist * light * near < 0.012) {
		imageStore(dither_mask, id, vec4(0.0));
		return;
	}
	vec3 n = view_normal(id);
	float depth_edge = 0.0;
	float normal_edge = 0.0;
	int reach = max(1, int(round(p.rejection.w * float(imageSize(scene).y) / 1080.0)));
	for (int i = 0; i < 4; i++) {
		ivec2 q = id + AXIS[i] * reach;
		depth_edge = max(depth_edge, 1.0 - depth_match(z, view_distance(q)));
		normal_edge = max(normal_edge, 1.0 - normal_match(n, view_normal(q)));
	}
	vec4 structure = imageLoad(tensor_tex, id / 2);
	float luma_edge = smoothstep(0.045, 0.22, structure.w);
	float edge = max(depth_edge, max(normal_edge, 0.60 * luma_edge));
	float surface = dist * light * near * (1.0 - p.protection.x * edge);
	// Hard rejection at disocclusions. Soft luminance protection leaves texture to simplify.
	surface *= 1.0 - smoothstep(0.72, 1.0, depth_edge);
	imageStore(dither_mask, id, vec4(surface * (1.0 - 0.75 * luma_edge)));

	bool apply_filter = debug != 3 && (debug == 2 || surface > 0.012) && p.review.w < 0.5;
	float total = 0.0;
	vec3 rebuilt = vec3(0.0);
	if (apply_filter || debug == 11) {
		int stride = int(p.layout_params.x);
		vec2 grid = (vec2(id) - float(stride / 2)) / float(stride);
		vec2 f = fract(grid);
		int taps = stride == 1 ? 1 : 4;
		for (int i = 0; i < taps; i++) {
			ivec2 step_xy = ivec2(i % 2, i / 2);
			ivec2 q = clamp(ivec2(floor(grid)) + step_xy, ivec2(0), imageSize(filtered_tex) - 1);
			vec2 b = mix(1.0 - f, f, vec2(step_xy));
			vec4 candidate = imageLoad(filtered_tex, q);
			ivec2 sample_pos = native_pos(q, stride);
			float w = b.x * b.y * candidate.a * depth_match(z, view_distance(sample_pos))
				* normal_match(n, view_normal(sample_pos));
			rebuilt += candidate.rgb * w;
			total += w;
		}
	}

	vec3 output_rgb = original.rgb;
	if (apply_filter && total > 0.0001) {
		float blend = surface * min(1.0, 1.8 * total) * 0.75 * p.painter.x * p.rejection.z;
		output_rgb = mix(original.rgb, rebuilt / total, blend);
	}
	if (debug == 4) {
		vec2 tangent = structure.xy;
		vec2 orientation = vec2(tangent.x * tangent.x - tangent.y * tangent.y, 2.0 * tangent.x * tangent.y);
		output_rgb = vec3(0.5 + 0.5 * orientation, structure.z);
	} else if (debug > 4) {
		float values[7] = float[7](depth_edge, normal_edge, 1.0 - light, 1.0 - dist,
			1.0 - surface, filter_radius(z) / max(p.layout_params.z, 1.0), total);
		output_rgb = vec3(values[debug - 5]);
	}
	imageStore(scene, id, vec4(output_rgb, original.a));
}

void main() {
	ivec2 id = ivec2(gl_GlobalInvocationID.xy);
	if (PASS == 0 && all(lessThan(id, imageSize(tensor_tex)))) {
		structure_tensor(id);
	} else if (PASS == 1 && all(lessThan(id, imageSize(filtered_tex)))) {
		kuwahara(id);
	} else if (PASS == 2 && all(lessThan(id, imageSize(scene)))) {
		reconstruct(id);
	}
}
