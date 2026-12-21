#include "drifter_grid.h"
#include <godot_cpp/core/class_db.hpp>
#include <algorithm>
#include <cmath>

using namespace godot;

void DrifterGrid::_bind_methods() {
	ClassDB::bind_method(D_METHOD("classify", "positions", "groups", "lod", "combat", "observers", "tick", "now", "distance"), &DrifterGrid::classify);
	ClassDB::bind_method(D_METHOD("reset_surface"), &DrifterGrid::reset_surface);
	ClassDB::bind_method(D_METHOD("add_surface", "mesh", "transform", "begin", "limit"), &DrifterGrid::add_surface, DEFVAL(0), DEFVAL(-1));
	ClassDB::bind_method(D_METHOD("walkable", "point", "height"), &DrifterGrid::walkable);
	ClassDB::bind_method(D_METHOD("set_sample_limit", "limit"), &DrifterGrid::set_sample_limit);
	ClassDB::bind_method(D_METHOD("flock", "positions", "pulses", "groups", "due"), &DrifterGrid::flock);
	ClassDB::bind_method(D_METHOD("sync", "positions", "groups", "size"), &DrifterGrid::sync);
	ClassDB::bind_method(D_METHOD("contacts", "positions", "groups", "begin", "end", "radius"), &DrifterGrid::contacts);
	ClassDB::bind_method(D_METHOD("steering", "slot", "positions", "groups", "waypoint", "center", "cohesion", "sway"), &DrifterGrid::steering);
}

void DrifterGrid::set_sample_limit(int limit) {
	cap = std::clamp(limit, 0, 16);
}

static uint64_t cell_key(int64_t x, int64_t z) {
	return (uint64_t(uint32_t(x)) << 32) | uint32_t(z);
}

// First element counts deferred abstract records. Every materialized
// body and every imminent interaction stays in the main-thread pass.
PackedInt32Array DrifterGrid::classify(const PackedVector3Array &positions, const PackedInt32Array &groups,
		const PackedByteArray &lod, const PackedFloat32Array &combat, const PackedVector3Array &observers,
		int tick, double now, double distance) const {
	PackedInt32Array result;
	const int n = int(positions.size());
	ERR_FAIL_COND_V(groups.size() != n || lod.size() != n || combat.size() != n, result);
	result.resize(n + 1);
	auto *data = result.ptrw();
	int size = 1, deferred = 0;
	for (int i = 0; i < n; ++i) {
		if (!groups[i]) continue;
		bool visit = lod[i] > 0 || (i + tick) % 4 == 0 || combat[i] > now;
		for (int k = 0; k < observers.size() && !visit; ++k)
			visit = positions[i].distance_squared_to(observers[k]) <= distance * distance;
		if (visit) data[size++] = i;
		else ++deferred;
	}
	data[0] = deferred;
	result.resize(size);
	return result;
}

// Static navigation revision, indexed independently of the live crowd.
// A vertical projection must land inside a baked polygon at the right
// elevation. This avoids a whole-map nearest-point query per remote step.
constexpr float tile_width = 5.f;

void DrifterGrid::reset_surface() {
	tiles.clear();
	triangles.clear();
}

void DrifterGrid::add_surface(const Ref<NavigationMesh> &mesh, Transform3D transform, int begin, int limit) {
	ERR_FAIL_COND(mesh.is_null());
	const auto vertices = mesh->get_vertices();
	const int count = mesh->get_polygon_count();
	ERR_FAIL_COND(begin < 0 || begin > count);
	const int end = limit < 0 ? count : begin + std::min(count - begin, limit);
	for (int n = begin; n < end; ++n) {
		const auto poly = mesh->get_polygon(n);
		// Godot bakes convex navigation polygons.
		for (int j = 2; j < poly.size(); ++j) {
			ERR_FAIL_INDEX(poly[0], vertices.size());
			ERR_FAIL_INDEX(poly[j - 1], vertices.size());
			ERR_FAIL_INDEX(poly[j], vertices.size());
			const Vector3 a = transform.xform(vertices[poly[0]]);
			const Vector3 b = transform.xform(vertices[poly[j - 1]]);
			const Vector3 c = transform.xform(vertices[poly[j]]);
			const Vector3 ab = b - a, ac = c - a;
			const float det = ab.x * ac.z - ab.z * ac.x;
			if (std::abs(det) < 1e-7f) continue;
			const auto low = a.min(b).min(c) / tile_width;
			const auto high = a.max(b).max(c) / tile_width;
			const uint32_t id = uint32_t(triangles.size());
			triangles.push_back({a, ab, ac, 1.f / det});
			for (int x = int(std::floor(low.x)); x <= int(std::floor(high.x)); ++x)
				for (int z = int(std::floor(low.z)); z <= int(std::floor(high.z)); ++z)
					tiles[cell_key(x, z)].push_back(id);
		}
	}
}

bool DrifterGrid::walkable(Vector3 point, double height) const {
	const auto tile = tiles.find(cell_key(std::floor(point.x / tile_width), std::floor(point.z / tile_width)));
	if (tile == tiles.end()) return false;
	for (uint32_t id : tile->second) {
		const auto &t = triangles[id];
		const auto d = point - t.a;
		const float u = (d.x * t.ac.z - d.z * t.ac.x) * t.inv_det;
		const float v = (t.ab.x * d.z - t.ab.z * d.x) * t.inv_det;
		if (u >= -1e-5f && v >= -1e-5f && u + v <= 1.00001f &&
				std::abs(d.y - u * t.ab.y - v * t.ac.y) <= height)
			return true;
	}
	return false;
}

int DrifterGrid::sync(const PackedVector3Array &positions, const PackedInt32Array &groups, double size) {
	ERR_FAIL_COND_V(positions.size() != groups.size() || size <= 0, 0);
	const size_t count = positions.size();
	if (count < slots.size() || size != cell_size) {
		cells.clear();
		slots.clear();
	}
	cell_size = size;
	++epoch;
	slots.resize(count);
	const Vector3 *p = positions.ptr();
	const int32_t *g = groups.ptr();
	for (int32_t i = 0; i < count; ++i) {
		Slot &slot = slots[i];
		if (!slot.live && !g[i]) continue;
		const uint64_t key = cell_key(std::floor(p[i].x / size), std::floor(p[i].z / size));
		if (slot.live && g[i] && slot.key == key) continue;
		if (slot.live) {
			auto old = cells.find(slot.key);
			auto &ids = old->second;
			ids.erase(std::lower_bound(ids.begin(), ids.end(), i));
			if (ids.empty()) cells.erase(old);
		}
		slot = { key, g[i] != 0 };
		if (slot.live) {
			// Keep the same accumulation and contact order as a fresh index.
			auto &ids = cells[key];
			ids.insert(std::lower_bound(ids.begin(), ids.end(), i), i);
		}
	}
	return int(cells.size());
}

template <typename Visitor>
void DrifterGrid::neighbors(int i, const Vector3 &point, Visitor visit) const {
	const int64_t cx = std::floor(point.x / cell_size);
	const int64_t cz = std::floor(point.z / cell_size);
	for (int x = -1; x <= 1; ++x) {
		for (int z = -1; z <= 1; ++z) {
			auto it = cells.find(cell_key(cx + x, cz + z));
			if (it == cells.end()) continue;
			const auto &ids = it->second;
			if (!cap || ids.size() <= size_t(cap)) {
				for (int32_t j : ids) visit(j);
			} else {
				// Rotate even in a stationary pile. Sample across the sorted IDs.
				const size_t start = (uint32_t(i) * 17u + epoch) % ids.size();
				for (int k = 0; k < cap; ++k)
					visit(ids[(start + k * ids.size() / cap) % ids.size()]);
			}
		}
	}
}

// Two vectors per due slot. Social influence is applied only after a main-thread
// visibility check on the representative. No node access or per-neighbor calls.
PackedVector3Array DrifterGrid::flock(const PackedVector3Array &positions, const PackedFloat32Array &pulses,
		const PackedInt32Array &groups, const PackedInt32Array &due) const {
	PackedVector3Array output;
	ERR_FAIL_COND_V(!cap || positions.size() != slots.size() || groups.size() != positions.size() ||
			pulses.size() != positions.size(), output);
	output.resize(due.size() * 2);
	auto *out = output.ptrw();
	const auto *p = positions.ptr();
	const auto *g = groups.ptr();
	const auto *signal = pulses.ptr();
	for (int n = 0; n < due.size(); ++n) {
		const int i = due[n];
		ERR_FAIL_INDEX_V(i, positions.size(), PackedVector3Array());
		Vector3 away;
		int scanned = 0, count = 0, peer = -1;
		float best = -1e9f;
		neighbors(i, p[i], [&](int j) {
			++scanned;
			if (j == i || !g[j]) return;
			const Vector3 diff = p[i] - p[j];
			const float d = diff.length_squared();
			if (d > 6.25f || std::abs(diff.y) > .85f) return;
			++count;
			if (d < .0001f) away.x += i > j ? 1 : -1;
			else if (d < 1.44f) away += diff * (1.2f / std::sqrt(d) - 1.f);
			const float score = signal[j] * 10.f - d;
			if (score > best) {
				peer = j;
				best = score;
			}
		});
		away.y = 0;
		*out++ = away.limit_length(1.5f);
		*out++ = Vector3(peer, count, scanned);
	}
	return output;
}

PackedInt32Array DrifterGrid::contacts(const PackedVector3Array &positions, const PackedInt32Array &groups,
		int begin, int end, double radius) const {
	PackedInt32Array pairs;
	ERR_FAIL_COND_V(positions.size() != slots.size() || groups.size() != positions.size() ||
			begin < 0 || end > positions.size() || radius > cell_size, pairs);
	const Vector3 *p = positions.ptr();
	const int32_t *g = groups.ptr();
	for (int i = begin; i < end; ++i) {
		if (!g[i]) continue;
		neighbors(i, p[i], [&](int j) {
			if (j <= i || !g[j] || g[i] == g[j]) return;
			if (std::abs(p[i].y - p[j].y) > 1.1 || p[i].distance_squared_to(p[j]) > radius * radius) return;
			pairs.push_back(i);
			pairs.push_back(j);
		});
	}
	return pairs;
}

Vector3 DrifterGrid::steering(int i, const PackedVector3Array &positions, const PackedInt32Array &groups,
		Vector3 waypoint, Vector3 center, double cohesion, double sway) const {
	ERR_FAIL_COND_V(positions.size() != slots.size() || groups.size() != positions.size() ||
			i < 0 || i >= positions.size(), Vector3());
	const Vector3 *p = positions.ptr();
	const int32_t *g = groups.ptr();
	Vector3 away;
	neighbors(i, p[i], [&](int j) {
		if (j == i || !g[j]) return;
		const Vector3 diff = p[i] - p[j];
		const double d = diff.length_squared();
		if (d >= 1.44) return;
		if (d < .0001) away.x += i > j ? 1 : -1;
		else away += diff * (1.2 / std::sqrt(d) - 1.0);
	});
	away.y = 0;
	Vector3 seek = waypoint - p[i];
	Vector3 pull = center - p[i];
	seek.y = pull.y = 0;
	seek = seek.limit_length(1);
	if (pull.length_squared() > 36) seek += pull.normalized() * cohesion;
	return seek.rotated(Vector3(0, 1, 0), sway) + away.limit_length(1.5) * 1.3;
}
