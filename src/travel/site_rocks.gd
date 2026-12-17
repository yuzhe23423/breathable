class_name SiteRocks
extends MultiMeshInstance3D
## Loose boulders strewn over a preset site's ground (`SiteTerrain.boulder_spots`), like the dark rocks round Kodiak
## in Perseverance's view of Jezero: one low-poly rock shape, each copy scaled, turned, squashed a little and sunk
## part-way into the ground, tinted round the block's `color`. Scenery only: no collision, never mined.
##
## Implements: design/gdd/mars-travel.md (Site Looks).
##
## Usage:
##   var rocks := SiteRocks.new()
##   add_child(rocks)
##   rocks.setup(spots, terrain, preset["terrain"]["boulders"], visual_seed)

## How far each rock sits sunk into the ground, as a fraction of its size.
const SINK := 0.12
## How much a rock is squashed top to bottom (the smallest height-to-width ratio), and how far its colour varies.
const FLATTEN := 0.55
const SHADE := 0.12
## How far each corner of the rock shape is pushed in or out (a fraction of its radius).
const JAGGED := 0.28


## Each rock's transform in the site's local map, before `frame` places it.
var local_transforms: Array[Transform3D] = []


## Places one rock per spot (x, z, size, yaw) on `terrain`, coloured from `cfg["color"]`; `rock_seed` fixes the
## rock shape and the per-rock squash and shade; `frame` (the site's) places them on the planet.
func setup(spots: Array[Vector4], terrain: Terrain, cfg: Dictionary, rock_seed: int,
		frame: SiteFrame = SiteFrame.flat()) -> void:
	var gen := RandomNumberGenerator.new()
	gen.seed = rock_seed
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _rock_mesh(gen)
	mm.instance_count = spots.size()
	var base := Color(cfg["color"])
	for i in spots.size():
		var s := spots[i]
		var squash := gen.randf_range(FLATTEN, 1.0)
		var basis := Basis(Vector3.UP, s.w).scaled(Vector3(s.z, s.z * squash, s.z * gen.randf_range(0.75, 1.0)))
		var ground := terrain.height_at(s.x, s.y)
		local_transforms.append(Transform3D(basis, Vector3(s.x, ground - SINK * s.z * squash, s.y)))
		var shade := gen.randf_range(-SHADE, SHADE)
		mm.set_instance_color(i, base.lightened(shade) if shade > 0.0 else base.darkened(-shade))
	multimesh = mm
	frame.place_multimesh(self, local_transforms)
	var look := StandardMaterial3D.new()
	look.vertex_color_use_as_albedo = true
	look.roughness = 0.95
	material_override = look


## A unit-sized jagged rock: an icosahedron with each corner pushed in or out, flat-shaded.
static func _rock_mesh(gen: RandomNumberGenerator) -> ArrayMesh:
	var t := (1.0 + sqrt(5.0)) * 0.5
	var corners: Array[Vector3] = [Vector3(-1, t, 0), Vector3(1, t, 0), Vector3(-1, -t, 0), Vector3(1, -t, 0),
		Vector3(0, -1, t), Vector3(0, 1, t), Vector3(0, -1, -t), Vector3(0, 1, -t),
		Vector3(t, 0, -1), Vector3(t, 0, 1), Vector3(-t, 0, -1), Vector3(-t, 0, 1)]
	for i in corners.size():
		corners[i] = corners[i].normalized() * 0.5 * (1.0 + gen.randf_range(-JAGGED, JAGGED))
	var faces := [[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4], [11, 10, 2],
		[10, 7, 6], [7, 1, 8], [3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9], [4, 9, 5], [2, 4, 11],
		[6, 2, 10], [8, 6, 7], [9, 8, 1]]
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	for f: Array in faces:
		var a: Vector3 = corners[f[0]]
		var b: Vector3 = corners[f[1]]
		var c: Vector3 = corners[f[2]]
		var n := (c - a).cross(b - a).normalized()
		if n.dot(a + b + c) < 0.0:
			n = -n
			var swap := b
			b = c
			c = swap
		verts.append_array([a, b, c])
		normals.append_array([n, n, n])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
