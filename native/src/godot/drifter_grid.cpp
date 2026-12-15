#include "drifter_grid.h"
#include <godot_cpp/core/class_db.hpp>
#include <algorithm>
#include <cmath>

using namespace godot;

void DrifterGrid::_bind_methods() {
	ClassDB::bind_method(D_METHOD("sync", "positions", "groups", "size"), &DrifterGrid::sync);
	ClassDB::bind_method(D_METHOD("contacts", "positions", "groups", "begin", "end", "radius"), &DrifterGrid::contacts);
	ClassDB::bind_method(D_METHOD("steering", "slot", "positions", "groups", "waypoint", "center", "cohesion", "sway"), &DrifterGrid::steering);
}

static uint64_t cell_key(int64_t x, int64_t z) {
	return (uint64_t(uint32_t(x)) << 32) | uint32_t(z);
}

int DrifterGrid::sync(const PackedVector3Array &positions, const PackedInt32Array &groups, double size) {
	ERR_FAIL_COND_V(positions.size() != groups.size() || size <= 0, 0);
	const size_t count = positions.size();
	if (count < slots.size() || size != cell_size) {
		cells.clear();
		slots.clear();
	}
	cell_size = size;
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
void DrifterGrid::neighbors(const Vector3 &point, Visitor visit) const {
	const int64_t cx = std::floor(point.x / cell_size);
	const int64_t cz = std::floor(point.z / cell_size);
	for (int x = -1; x <= 1; ++x) {
		for (int z = -1; z <= 1; ++z) {
			auto it = cells.find(cell_key(cx + x, cz + z));
			if (it == cells.end()) continue;
			for (int32_t j : it->second) visit(j);
		}
	}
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
		neighbors(p[i], [&](int j) {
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
	neighbors(p[i], [&](int j) {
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
