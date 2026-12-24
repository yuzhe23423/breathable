extends RefCounted
## The steel plate that closes the gap where the cut corners of roof slabs meet. Its middle stands on the corner of the grid; y 0 is
## the floor of the room under it, as for the slabs.

const Kit := preload("res://tools/machine-models/machine_kit.gd")
const Roof := preload("res://tools/machine-models/machines/roof.gd")
const Stuff := MachineSkins.Stuff

## How far it reaches into the slabs round it, how far its underside hangs under theirs, and how high and wide its flat top is.
const INTO := 0.010
const HANGS := 0.004
const TOP := Roof.RIM + 0.046
const FLAT := 0.150


static func build(kit: Kit) -> void:
	kit.neat = true
	kit.use(Stuff.COATED, Roof.RIB, 0.70, 0.46)
	kit.clean(0.30)
	var plan := Kit.ngon(4, Roof.CUT + INTO, 0.0)
	var under := Kit.ngon(4, Roof.CUT - 0.004, 0.0)
	kit.tiers([under, plan, plan, Kit.ngon(4, FLAT, 0.0)], [Roof.LOW - HANGS, Roof.LOW - HANGS + 0.010, Roof.RIM, TOP], 3, 0.006, 0.0)
	for k in 4:
		var a := Kit.ngon(4, FLAT, 0.0)[k]
		var b := Kit.ngon(4, FLAT, 0.0)[(k + 1) % 4]
		var from := Vector3(a.x, TOP, a.y)
		kit.scuff(from, from.lerp(Vector3(b.x, TOP, b.y), kit.rand(0.2, 0.8)), Vector3(a.x + b.x, 0.3, a.y + b.y), kit.rand(0.8, 1.05), kit.rand(0.008, 0.014))
		kit.stain_along(Vector3(plan[k].x, Roof.RIM, plan[k].y), Vector3(plan[(k + 1) % 4].x, Roof.RIM, plan[(k + 1) % 4].y), 0.045, 0.75)
	kit.use(Stuff.BRUSHED, Color("b2afab"), 0.12, 0.50)
	kit.clean(0.45)
	kit.bolt(Vector3(0.0, TOP, 0.0), Vector3.UP, 0.022, 0.7)
	kit.stain(Vector3(0.0, TOP, 0.0), 0.085, 0.65)
