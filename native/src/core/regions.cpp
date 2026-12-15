// RegionGraph: the coarse world map that abstract scavs live on. Regions are authored from the
// map profile (buildings, camps, points of interest) and generated from the navmesh to fill the
// gaps; links carry real navmesh paths, so an abstract position is always somewhere a body can
// stand. The Godot layer builds the graph; this module queries and validates it.
#include "sim.h"

#include <algorithm>
#include <cmath>
#include <queue>
#include <unordered_set>

namespace scav {

uint32_t RegionGraph::nearest(const SimState &s, const Vec3 &p) const {
	uint32_t best = NO_INDEX;
	float best_d = 1e30f;
	for (const Region &r : s.regions) {
		// Inside a region's radius counts as in it; among overlapping ones the smaller wins.
		float d = r.center.flat_dist(p);
		float score = d <= r.radius ? d / std::max(r.radius, 1.0f) - 1.0f : d - r.radius;
		if (score < best_d) {
			best_d = score;
			best = r.id;
		}
	}
	return best;
}

std::vector<uint32_t> RegionGraph::route(const SimState &s, uint32_t from, uint32_t to) const {
	std::vector<uint32_t> out;
	size_t n = s.regions.size();
	if (from >= n || to >= n || from == to) return out;
	if (s.regions[from].component != s.regions[to].component && s.regions[from].component >= 0) return out;
	std::vector<float> dist(n, 1e30f);
	std::vector<uint32_t> prev(n, NO_INDEX);
	typedef std::pair<float, uint32_t> QE;
	std::priority_queue<QE, std::vector<QE>, std::greater<QE>> q;
	dist[from] = 0.0f;
	q.push({0.0f, from});
	while (!q.empty()) {
		QE e = q.top();
		q.pop();
		if (e.first > dist[e.second]) continue;
		if (e.second == to) break;
		for (uint32_t li : s.regions[e.second].links) {
			const Link &l = s.links[li];
			if (l.blocked) continue;
			uint32_t o = l.a == e.second ? l.b : l.a;
			// Known danger makes a region costlier to cross, so routes bend around fights.
			float w = l.length * (1.0f + 2.0f * s.regions[o].danger);
			float nd = e.first + w;
			if (nd < dist[o]) {
				dist[o] = nd;
				prev[o] = e.second;
				q.push({nd, o});
			}
		}
	}
	if (prev[to] == NO_INDEX) return out;
	for (uint32_t c = to; c != from; c = prev[c]) out.push_back(c);
	std::reverse(out.begin(), out.end());
	return out;
}

uint32_t RegionGraph::link_between(const SimState &s, uint32_t a, uint32_t b) const {
	if (a >= s.regions.size()) return NO_INDEX;
	for (uint32_t li : s.regions[a].links) {
		const Link &l = s.links[li];
		if ((l.a == a && l.b == b) || (l.a == b && l.b == a)) return li;
	}
	return NO_INDEX;
}

Vec3 RegionGraph::point_on_link(const SimState &s, uint32_t li, float metres, bool forward) const {
	if (li >= s.links.size()) return Vec3();
	const Link &l = s.links[li];
	const std::vector<Vec3> &p = l.path;
	if (p.empty()) {
		const Vec3 &a = s.regions[l.a].center, &b = s.regions[l.b].center;
		float t = l.length > 0.0f ? clamp01(metres / l.length) : 1.0f;
		return forward ? Vec3::lerp(a, b, t) : Vec3::lerp(b, a, t);
	}
	float left = std::max(0.0f, metres);
	size_t n = p.size();
	for (size_t k = 0; k + 1 < n; k++) {
		const Vec3 &u = forward ? p[k] : p[n - 1 - k];
		const Vec3 &v = forward ? p[k + 1] : p[n - 2 - k];
		float seg = u.dist(v);
		if (left <= seg) return seg > 1e-4f ? Vec3::lerp(u, v, left / seg) : v;
		left -= seg;
	}
	return forward ? p.back() : p.front();
}

std::vector<std::string> RegionGraph::validate(SimState &s) const {
	std::vector<std::string> issues;
	size_t n = s.regions.size();
	if (n == 0) {
		issues.push_back("no regions");
		return issues;
	}
	std::unordered_set<std::string> names;
	for (size_t i = 0; i < n; i++) {
		Region &r = s.regions[i];
		if (r.id != i) issues.push_back("region " + r.name + " has id " + std::to_string(r.id) + " at index " + std::to_string(i));
		if (!names.insert(r.name).second) issues.push_back("duplicate region name " + r.name);
		if (!(r.radius > 0.0f)) issues.push_back("region " + r.name + " has no radius");
		if (r.links.empty() && n > 1) issues.push_back("region " + r.name + " has no links");
		r.component = -1;
	}
	for (size_t li = 0; li < s.links.size(); li++) {
		const Link &l = s.links[li];
		if (l.a >= n || l.b >= n || l.a == l.b) {
			issues.push_back("link " + std::to_string(li) + " joins invalid regions");
			continue;
		}
		if (!(l.length > 0.0f)) issues.push_back("link " + s.regions[l.a].name + " - " + s.regions[l.b].name + " has no length");
		if (l.path.size() < 2) issues.push_back("link " + s.regions[l.a].name + " - " + s.regions[l.b].name + " has no navmesh path");
		bool in_a = std::find(s.regions[l.a].links.begin(), s.regions[l.a].links.end(), (uint32_t)li) != s.regions[l.a].links.end();
		bool in_b = std::find(s.regions[l.b].links.begin(), s.regions[l.b].links.end(), (uint32_t)li) != s.regions[l.b].links.end();
		if (!in_a || !in_b) issues.push_back("link " + std::to_string(li) + " is not listed by both regions");
	}
	// Connected components over unblocked links.
	int comp = 0;
	std::vector<int> sizes;
	for (size_t i = 0; i < n; i++) {
		if (s.regions[i].component >= 0) continue;
		int size = 0;
		std::vector<uint32_t> stack = {(uint32_t)i};
		s.regions[i].component = comp;
		while (!stack.empty()) {
			uint32_t c = stack.back();
			stack.pop_back();
			size++;
			for (uint32_t li : s.regions[c].links) {
				if (li >= s.links.size()) continue;
				const Link &l = s.links[li];
				if (l.blocked || l.a >= n || l.b >= n) continue;
				uint32_t o = l.a == c ? l.b : l.a;
				if (s.regions[o].component < 0) {
					s.regions[o].component = comp;
					stack.push_back(o);
				}
			}
		}
		sizes.push_back(size);
		comp++;
	}
	if (comp > 1) {
		int main = (int)(std::max_element(sizes.begin(), sizes.end()) - sizes.begin());
		for (size_t i = 0; i < n; i++) {
			if (s.regions[i].component != main) issues.push_back("region " + s.regions[i].name + " is cut off from the main graph");
		}
	}
	bool insertion = false;
	for (const Region &r : s.regions) insertion = insertion || r.insertion;
	if (!insertion) issues.push_back("no insertion region: limited arrivals are disabled");
	return issues;
}

} // namespace scav
