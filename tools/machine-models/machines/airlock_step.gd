extends RefCounted
## The concrete an airlock's beam and bolts stand on where its other side has no floor: a slab along the outside of the base, reaching
## as deep as the floor tile behind it. Its middle is that of the airlock, z points out of the base, y 0 is the floor.

const Kit := preload("res://tools/machine-models/machine_kit.gd")
const Foundation := preload("res://tools/machine-models/machines/foundation.gd")
const Airlock := preload("res://tools/machine-models/machines/airlock.gd")
const Stuff := MachineSkins.Stuff

const HALF_LONG := 1.830
const OUT := 0.640
## How far it reaches in under the floor tile, and what its corners and its upper edge take off.
const IN := 0.030
const CUT := 0.120
const EDGE := Vector2(0.045, 0.050)
const TOP := Airlock.FOOT - 0.001


static func build(kit: Kit) -> void:
	kit.neat = true
	kit.use(Stuff.CONCRETE, Foundation.CONCRETE, 0.80, 0.46)
	kit.clean(0.22)
	kit.grain = 1.6
	var plan := PackedVector2Array([Vector2(-HALF_LONG + CUT, OUT), Vector2(HALF_LONG - CUT, OUT), Vector2(HALF_LONG, OUT - CUT), Vector2(HALF_LONG, -IN), Vector2(-HALF_LONG, -IN), Vector2(-HALF_LONG, OUT - CUT)])
	var brow := TOP - EDGE.y
	kit.tiers([plan, plan, Kit.inset(plan, EDGE.x)], [Foundation.DEEP, brow, TOP], 1, 0.012, 0.0)
	Foundation.close(kit, plan)
	kit.grain = 1.0
	for k: int in [0, 1, 2, 5]:
		var a := plan[k]
		var b := plan[(k + 1) % 6]
		var out := Vector3(a.x + b.x, 0.0, (a.y + b.y) * 2.0).normalized()
		var from := Vector3(a.x, brow, a.y)
		for n in maxi(1, roundi(a.distance_to(b) * 1.8)):
			var at := a.lerp(b, kit.rand(0.0, 1.0))
			var spot := Vector3(at.x, brow, at.y)
			kit.rub(spot, spot + Vector3(kit.rand(-0.03, 0.03), kit.rand(-0.03, 0.02), 0.0), out + Vector3.UP * 0.7, kit.rand(0.020, 0.048), kit.rand(0.9, 1.25))
		kit.rub(from, from + Vector3.DOWN * kit.rand(0.0, 0.05), Vector3(a.x, 0.4, a.y * 2.0), kit.rand(0.050, 0.085), 1.35)
	# rust off the bolts and the beam
	for side: float in [-1.0, 1.0]:
		var at := Vector3(Airlock.BOLT_AT.x * side, TOP, Airlock.BOLT_AT.y)
		kit.stain(at, 0.26, 0.85)
		kit.drip(at + Vector3(0.0, 0.0, 0.18), at + Vector3(0.0, 0.0, 0.18), 0.4, 0.09, 0.55)
	kit.stain_along(Vector3(-1.7, TOP, Airlock.BEAM.y), Vector3(1.7, TOP, Airlock.BEAM.y), 0.090, 0.70)
