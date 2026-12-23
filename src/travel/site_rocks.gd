class_name SiteRocks
extends Node3D
## Loose boulders strewn over a preset site's ground (`SiteTerrain.boulder_spots`), like the dark rocks round Kodiak
## in Perseverance's view of Jezero: broken rock in the shared shapes, each copy scaled, turned, squashed a little and sunk
## part-way into the ground, tinted round the block's `color` with the site's dust on top. Scenery only: no collision,
## never mined.
##
## Implements: design/gdd/mars-travel.md (Site Looks).
##
## Usage:
##   var rocks := SiteRocks.new()
##   add_child(rocks)
##   rocks.setup(spots, terrain, preset["terrain"]["boulders"], visual_seed)

## How far each rock sits sunk into the ground, as a fraction of its height.
const SINK := 0.34
## How much a rock is squashed top to bottom (the smallest height-to-width ratio), and how far its colour varies.
const FLATTEN := 0.62
const SHADE := 0.12
## How far a rock leans over, in radians.
const LEAN := 0.22

## Each rock's transform in the site's local map, before `frame` places it.
var local_transforms: Array[Transform3D] = []


## Places one rock per spot (x, z, size, yaw) on `terrain`, coloured from `cfg["color"]`; `rock_seed` fixes each
## rock's shape, squash and shade; `frame` (the site's) places them on the planet.
func setup(spots: Array[Vector4], terrain: Terrain, cfg: Dictionary, rock_seed: int,
		frame: SiteFrame = SiteFrame.flat()) -> void:
	var gen := RandomNumberGenerator.new()
	gen.seed = rock_seed
	var rocks := RockPatches.new()
	var base := Color(cfg["color"])
	for s in spots:
		var tall := s.z * gen.randf_range(FLATTEN, 1.0)
		var lean := Basis(Vector3.RIGHT.rotated(Vector3.UP, gen.randf() * TAU), gen.randf() * LEAN)
		var form := lean * Basis(Vector3.UP, s.w) * Basis.from_scale(Vector3(s.z, tall, s.z * gen.randf_range(0.75, 1.0)))
		var ground := terrain.height_at(s.x, s.y)
		# The shapes reach a little under half their size below their middle.
		var lift := tall * (0.42 - SINK)
		var place := Transform3D(form, Vector3(s.x, ground + lift, s.y))
		local_transforms.append(place)
		var shade := gen.randf_range(-SHADE, SHADE)
		var tint := base.lightened(shade) if shade > 0.0 else base.darkened(-shade)
		rocks.add(place, s.z, gen.randi(), tint, terrain.face_look(place.origin, 1.0, 0.0)[0] as Color, -lift)
	RockPatches.stand(self, rocks.rows())
	if frame.on_planet:
		for part in get_children():
			frame.wrap_multimesh(part as MultiMeshInstance3D)
