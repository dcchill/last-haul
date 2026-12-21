#pragma once

#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/classes/navigation_mesh.hpp>
#include <godot_cpp/variant/packed_int32_array.hpp>
#include <godot_cpp/variant/packed_byte_array.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>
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
	struct Triangle {
		Vector3 a, ab, ac;
		float inv_det;
	};
	std::vector<Triangle> triangles;
	std::unordered_map<uint64_t, std::vector<uint32_t>> tiles;
	double cell_size = 2.5;
	int cap = 0;
	uint32_t epoch = 0;

	template <typename Visitor>
	void neighbors(int i, const Vector3 &point, Visitor visit) const;

protected:
	static void _bind_methods();

public:
	PackedInt32Array classify(const PackedVector3Array &positions, const PackedInt32Array &groups,
			const PackedByteArray &lod, const PackedFloat32Array &combat, const PackedVector3Array &observers,
			int tick, double now, double distance) const;
	void reset_surface();
	void add_surface(const Ref<NavigationMesh> &mesh, Transform3D transform, int begin = 0, int limit = -1);
	bool walkable(Vector3 point, double height) const;
	void set_sample_limit(int limit);
	PackedVector3Array flock(const PackedVector3Array &positions, const PackedFloat32Array &pulses,
			const PackedInt32Array &groups, const PackedInt32Array &due) const;
	int sync(const PackedVector3Array &positions, const PackedInt32Array &groups, double size);
	PackedInt32Array contacts(const PackedVector3Array &positions, const PackedInt32Array &groups,
			int begin, int end, double radius) const;
	Vector3 steering(int i, const PackedVector3Array &positions, const PackedInt32Array &groups,
			Vector3 waypoint, Vector3 center, double cohesion, double sway) const;
};

} // namespace godot
