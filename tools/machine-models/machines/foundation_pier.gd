extends RefCounted
## The concrete pier that fills the gap where the cut corners of floor tiles meet, and carries a wall's post at a corner. Where the
## ground drops away under the floor more of them stand below it. Its middle stands on the corner of the grid; y 0 is the floor.

const Kit := preload("res://tools/machine-models/machine_kit.gd")
const Foundation := preload("res://tools/machine-models/machines/foundation.gd")
const Stuff := MachineSkins.Stuff

## How far it reaches into the tiles round it, so that no light shows between them.
const INTO := 0.020


static func build(kit: Kit) -> void:
	kit.neat = true
	kit.use(Stuff.CONCRETE, Foundation.CONCRETE, 0.80, 0.46)
	kit.clean(0.22)
	kit.grain = 1.6
	var plan := Kit.ngon(4, Foundation.CUT + INTO, 0.0)
	var brow := Foundation.STONE - Foundation.EDGE.y
	kit.tiers([plan, plan, Kit.inset(plan, Foundation.EDGE.x)], [Foundation.DEEP, brow, Foundation.STONE], 1, 0.010, 0.0)
	Foundation.close(kit, plan)
	kit.grain = 1.0
	for k in 4:
		var a := plan[k]
		var b := plan[(k + 1) % 4]
		var out := Vector3(a.x + b.x, 0.0, a.y + b.y).normalized()
		for n in 2:
			var at := a.lerp(b, kit.rand(0.15, 0.85))
			var spot := Vector3(at.x, brow, at.y)
			kit.rub(spot, spot + Vector3(0.0, kit.rand(-0.03, 0.02), 0.0), out + Vector3.UP, kit.rand(0.018, 0.036), kit.rand(0.9, 1.2))
		var corner := Vector3(a.x, brow, a.y)
		kit.rub(corner, corner + Vector3.DOWN * kit.rand(0.05, 0.5), corner + Vector3.UP * 0.3, kit.rand(0.020, 0.040), kit.rand(0.9, 1.25))
	kit.stain(Vector3(kit.rand(-0.05, 0.05), Foundation.STONE, kit.rand(-0.05, 0.05)), 0.20, 0.55)
