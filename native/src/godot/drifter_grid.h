#pragma once

#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/packed_int32_array.hpp>
#include <godot_cpp/variant/packed_vector3_array.hpp>
#include <unordered_map>
#include <vector>

namespace godot {

// One index per raid. Slots are stable, including tombstones. Never retain
// packed array references across calls (that would copy them on movement).
class DrifterGrid : public RefCounted {
	GDCLASS(DrifterGrid, RefCounted)

	struct Slot {
		uint64_t key = 0;
		bool live = false;
	};
	std::vector<Slot> slots;
	std::unordered_map<uint64_t, std::vector<int32_t>> cells;
	double cell_size = 2.5;

	template <typename Visitor>
	void neighbors(const Vector3 &point, Visitor visit) const;

protected:
	static void _bind_methods();

public:
	int sync(const PackedVector3Array &positions, const PackedInt32Array &groups, double size);
	PackedInt32Array contacts(const PackedVector3Array &positions, const PackedInt32Array &groups,
			int begin, int end, double radius) const;
	Vector3 steering(int i, const PackedVector3Array &positions, const PackedInt32Array &groups,
			Vector3 waypoint, Vector3 center, double cohesion, double sway) const;
};

} // namespace godot
