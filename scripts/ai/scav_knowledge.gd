class_name ScavKnowledge
extends RefCounted
## What one scav believes about a target. Pure data: no scene access, and all randomness
## comes in as a RandomNumberGenerator, so a host can own the simulation later.
## A firm sighting is never overwritten by a vaguer sound or a squad radio call.

enum Source { SEEN, HEARD, SHARED, SHOT }

## A sighting this fresh is kept against vaguer facts.
const SEEN_GUARD_S := 2.0

var has_contact := false
## Last known feet position.
var position := Vector3.ZERO
## Seconds since the fact was recorded.
var age := 0.0
var source := Source.HEARD
## How far off the position might be, in metres.
var uncertainty := 0.0
## Which actor the fact is about; null for a sound.
var actor: Node3D = null

func seen(actor_: Node3D, pos: Vector3) -> void:
	_record(actor_, pos, Source.SEEN, 0.0)

## A sound places the source roughly, with an error that grows with distance and is
## never zero, so the scav always has to search a little.
func heard(pos: Vector3, distance: float, rng: RandomNumberGenerator) -> void:
	if _fresh_seen():
		return
	var err := maxf(0.8, 0.1 * distance)
	var ang := rng.randf_range(0.0, TAU)
	var mag := maxf(0.8, err * rng.randf_range(0.7, 1.0))
	var off := Vector3(cos(ang), 0.0, sin(ang)) * mag
	_record(null, pos + off, Source.HEARD, err)

## Being shot gives a rough direction, not a position: a point somewhere along it.
func shot_from(pos: Vector3, dir: Vector3, rng: RandomNumberGenerator) -> void:
	if _fresh_seen():
		return
	var flat := Vector3(dir.x, 0.0, dir.z)
	if flat.length() < 0.01:
		flat = Vector3.FORWARD
	var dist := rng.randf_range(8.0, 22.0)
	_record(null, pos + flat.normalized() * dist, Source.SHOT, 6.0)

## A squadmate's stored position, with how old the sighting behind it was.
func shared(actor_: Node3D, pos: Vector3, age_: float) -> void:
	if _fresh_seen():
		return
	_record(actor_, pos, Source.SHARED, 1.0)
	age = age_

func tick(dt: float) -> void:
	if has_contact:
		age += dt

func forget() -> void:
	has_contact = false
	position = Vector3.ZERO
	age = 0.0
	uncertainty = 0.0
	actor = null

func _fresh_seen() -> bool:
	return has_contact and source == Source.SEEN and age < SEEN_GUARD_S

func _record(actor_: Node3D, pos: Vector3, src: int, unc: float) -> void:
	has_contact = true
	actor = actor_
	position = pos
	source = src
	uncertainty = unc
	age = 0.0