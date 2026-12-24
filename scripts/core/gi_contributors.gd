@tool
extends RefCounted

## Resolve at creation or in the editor audit. Keep static structure and
## intentional GI exclusions intact. Rigid bodies include vehicles and aircraft.
static func moving_root(p: Node) -> Node:
	while p:
		if p is CharacterBody3D or p is RigidBody3D or p is AnimatableBody3D or p is PhysicalBone3D \
				or p is Camera3D or p is Skeleton3D or p is Door or p is LooseItem or p is Ballistics \
				or p is GPUParticles3D or p is CPUParticles3D or p is Explosion or p is AircraftRocket:
			return p
		p = p.get_parent()
	return null
