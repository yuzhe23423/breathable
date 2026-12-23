class_name RockPatches
extends RefCounted
## Rocks strewn over a wide stretch of ground, gathered by patch of ground, by size and by shape, so far patches of small
## rocks can be left out and the rest are drawn in a few calls. Worker threads can each fill their own and join them
## afterwards, and `rows` is what the disk keeps.
##
## Usage:
##   var rocks := RockPatches.new()
##   rocks.add(form, 0.6, gen.randi(), tint, dust, foot)
##   RockPatches.stand(self, rocks.rows())

## Metres a side of the patches of ground whose rocks are drawn together.
const PATCH := 44.0
## The shapes used in one patch for each size of rock.
const PATCH_SHAPES := 2
## A rock up to `ACROSS` metres takes the shapes of `SHAPES` and is drawn out to `SEEN` metres (0: always).
const ACROSS: Array[float] = [0.38, 0.9, INF]
const SHAPES: Array[RockShapes.Size] = [RockShapes.Size.STONE, RockShapes.Size.ROCK, RockShapes.Size.BOULDER]
const SEEN: Array[float] = [80.0, 190.0, 0.0]
## How far off (metres) a rock of each class still casts a shadow (0: none, INF: always).
const CASTS: Array[float] = [0.0, 80.0, INF]

## By (patch x, patch z, size class, shape), placed from the patch's middle.
var _heaps: Dictionary[Vector4i, RockRows] = {}


## Adds a rock `across` metres wide standing at `form` (the site's local map); `pick` (any number) says which shape. The
## rest is as for `RockRows.add`.
func add(form: Transform3D, across: float, pick: int, tint: Color, dust: Color, foot: float) -> void:
	var kind := 0
	while across > ACROSS[kind]:
		kind += 1
	var patch := Vector2i(floori(form.origin.x / PATCH), floori(form.origin.z / PATCH))
	var shape := posmod(patch.x * 5 + patch.y * 3 + posmod(pick, PATCH_SHAPES), RockShapes.VARIANTS)
	var place := Vector4i(patch.x, patch.y, kind, shape)
	if not _heaps.has(place):
		_heaps[place] = RockRows.new()
	_heaps[place].add(Transform3D(form.basis, form.origin - _middle(place)), tint, dust, foot)


## Takes over every rock of `other`.
func join(other: RockPatches) -> void:
	for place in other._heaps:
		if _heaps.has(place):
			_heaps[place].data.append_array(other._heaps[place].data)
		else:
			_heaps[place] = other._heaps[place]


## Every rock as plain [(patch x, patch z, size class, shape), numbers] pairs.
func rows() -> Array:
	var out := []
	for place in _heaps:
		out.append([place, _heaps[place].data])
	return out


## Stands the rocks of `kept` (from `rows`) under `parent`.
static func stand(parent: Node3D, kept: Array) -> void:
	for entry: Array in kept:
		var place: Vector4i = entry[0]
		var heap := RockRows.new()
		heap.data = entry[1]
		var node := heap.node(RockShapes.shape(SHAPES[place.z], place.w), Surfaces.rock())
		node.position = _middle(place)
		node.visibility_range_end = SEEN[place.z]
		if CASTS[place.z] < INF:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(node)
		if CASTS[place.z] > 0.0 and CASTS[place.z] < INF:
			node.add_child(_shadow_of(node, CASTS[place.z]))


# The same rocks as `node`, there only to cast their shadows out to `reach` metres. It goes under `node`, so what moves or
# wraps the rocks takes their shadows along.
static func _shadow_of(node: MultiMeshInstance3D, reach: float) -> MultiMeshInstance3D:
	var twin := MultiMeshInstance3D.new()
	twin.multimesh = node.multimesh
	twin.material_override = node.material_override
	twin.lod_bias = node.lod_bias
	twin.visibility_range_end = reach
	twin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	return twin


static func _middle(place: Vector4i) -> Vector3:
	return Vector3((place.x + 0.5) * PATCH, 0.0, (place.y + 0.5) * PATCH)
