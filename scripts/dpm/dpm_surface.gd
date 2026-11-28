class_name DPMSurface
extends Resource
## How one ground material affects movement. Colliders name theirs with the existing
## "surface" meta, which ballistics also reads.

@export var id := "concrete"
## Scales braking and turning grip.
@export var friction := 1.0
## Scales acceleration.
@export var traction := 1.0
## Scales slide deceleration. Lower slides further.
@export var slide_drag := 1.0
## Scales the impact speed felt on landing. Lower is softer.
@export var landing_hardness := 1.0
## Scales the audible radius of movement.
@export var noise := 1.0
## Suffix of the recorded step_<sound> Sfx group.
@export var sound := "concrete"
