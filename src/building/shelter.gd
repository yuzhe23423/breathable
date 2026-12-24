class_name Shelter
extends RefCounted
## The outpost shelter as something to walk on and round, in its own plan (x, z; the door looks along +z): its round deck, the
## dome's wall with the doorway in it, what stands on the deck, and the steps before the door. Heights are over the shelter's
## foot. It stands on the highest ground under its deck (`BakedMachines.footing`), so on a slope the deck hangs over the
## lower ground on its legs and the steps show.
##
## Implements: design/game-brief.md (Features item 4; Look and references).

## Radius of the deck and the height of its top, which is also the floor inside.
const DECK_RADIUS := 4.28
const DECK_TOP := 0.14
## Half the width of the steps, how far they reach out from the deck, and how much they fall for each metre.
const STEPS_HALF_WIDTH := 0.75
const STEPS_LENGTH := 1.50
const STEPS_FALL := 0.235 / 0.30
## What stands on the deck: the middle of each (x, z) and its radius.
const ON_DECK: Array[Vector3] = [Vector3(3.117, 2.10, 0.62), Vector3(3.44, -1.20, 0.42), Vector3(2.46, -2.79, 0.12)]


## Height of the deck, or of the steps taken as one slope, over the shelter's foot at `spot`; -INF off both.
static func floor_at(spot: Vector2) -> float:
	if spot.length() <= DECK_RADIUS:
		return DECK_TOP
	if absf(spot.x) <= STEPS_HALF_WIDTH and spot.y > 0.0 and spot.y <= DECK_RADIUS + STEPS_LENGTH:
		return DECK_TOP - (spot.y - DECK_RADIUS) * STEPS_FALL
	return -INF


## Where a body of `radius` ends up that wants to go to `to` from `from` (both in the shelter's plan) with its feet `feet`
## metres over the shelter's foot: out of the dome's wall except through the doorway, out of what stands on the deck, and out of
## the deck's edge and the sides of the steps wherever they are more than `step` above the feet.
static func resolve(to: Vector2, from: Vector2, radius: float, feet: float, step: float) -> Vector2:
	if to.length() > DECK_RADIUS + STEPS_LENGTH + radius:
		return to
	var wall := MachineModels.SHELTER_RADIUS
	if absf(to.length() - wall) < radius and to.length() > 0.0001 \
			and not (to.y > 0.0 and absf(to.x) < MachineModels.SHELTER_DOOR_HALF_WIDTH - radius):
		to = to.normalized() * (wall - radius if from.length() < wall else wall + radius)
	for thing in ON_DECK:
		var off := to - Vector2(thing.x, thing.y)
		if off.length() < thing.z + radius and off.length() > 0.0001:
			to = Vector2(thing.x, thing.y) + off.normalized() * (thing.z + radius)
	var too_high := DECK_TOP - feet - step
	if too_high <= 0.0 or from.length() < DECK_RADIUS:
		return to
	if to.length() < DECK_RADIUS + radius:
		to = to.normalized() * (DECK_RADIUS + radius)
	# Whoever climbs the steps has them at their feet, so only what lies ahead of a body beside them is too high.
	var solid_to := DECK_RADIUS + minf(too_high / STEPS_FALL, STEPS_LENGTH)
	var nearest := Vector2(clampf(to.x, -STEPS_HALF_WIDTH, STEPS_HALF_WIDTH), clampf(to.y, DECK_RADIUS, solid_to))
	var off := to - nearest
	if off.length() < radius:
		if off.is_zero_approx():
			off = Vector2(-1.0 if from.x < 0.0 else 1.0, 0.0)
			nearest.x = off.x * STEPS_HALF_WIDTH
		to = nearest + off.normalized() * radius
	return to
