class_name GroundShadow
extends RefCounted
## One block of what casts the ground's shadows: a copy of the ground with far fewer points, each as low as the lowest
## ground round it and sunk a little more, so it never pokes through and shades the ground it stands for. Beside carved
## rock it is the ground's own mesh: a copy that shies away from every wall would let light in behind them. Filled on
## worker threads by `Terrain`, tile by tile.

## Metres between the stand-in's points.
const SPACING := 6.0
## Metres the stand-in lies under the lowest ground round each point.
const SINK := 0.06
## The two triangles of a cell of the ground's mesh, by whether its column and row add up to an even or an odd number.
const CELL_FACES := [
	[[Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1)], [Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]],
	[[Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1)], [Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]],
]

var _verts := PackedVector3Array()
var _index := PackedInt32Array()


## How many points past a tile `heights` must go on every side for `add`, when they lie `cell` metres apart.
static func margin(cell: float) -> int:
	return maxi(1, roundi(SPACING / cell) - 1)


## Adds `size` cells of the height grid `heights` (`wide` values a row) from grid point `first`, whose place is `at` and
## whose points lie `cell` metres apart. The grid must go on `margin` points past them on every side.
func add(heights: PackedFloat32Array, wide: int, first: Vector2i, size: Vector2i, at: Vector3, cell: float) -> void:
	var from := _verts.size()
	var step := maxi(1, roundi(SPACING / cell))
	var past := margin(cell)
	var columns := ceili(float(size.x) / step) + 1
	var rows := ceili(float(size.y) / step) + 1
	for j in rows:
		var y := mini(j * step, size.y)
		for i in columns:
			var x := mini(i * step, size.x)
			var low := INF
			for v in range(first.y + y - past, first.y + y + past + 1):
				for u in range(first.x + x - past, first.x + x + past + 1):
					low = minf(low, heights[v * wide + u])
			_verts.append(at + Vector3(x * cell, low - SINK, y * cell))
	for j in rows - 1:
		for i in columns - 1:
			var a := from + j * columns + i
			_index.append_array(PackedInt32Array([a, a + 1, a + columns + 1, a, a + columns + 1, a + columns]))


## Adds the smooth ground of a tile that has carved rock in it (the rock casts its own shadow): `size` cells of the piece
## whose points are `verts`, `across` a row, from column `left`. `rocky` says how much of each point is rock. It is sunk by
## `SINK` but where it meets the rock, so no light comes in between the two.
func add_beside_rock(verts: PackedVector3Array, rocky: PackedFloat32Array, across: int, left: int, size: Vector2i) -> void:
	var from := _verts.size()
	var columns := size.x + 1
	var sink := PackedFloat32Array()
	sink.resize(columns * (size.y + 1))
	sink.fill(SINK)
	for j in size.y:
		for i in size.x:
			for corners: Array in CELL_FACES[(left + i + j) % 2]:
				var rock := 0.0
				for corner: Vector2i in corners:
					rock += rocky[(j + corner.y) * across + left + i + corner.x]
				for corner: Vector2i in corners:
					var point := (j + corner.y) * columns + i + corner.x
					if rock <= 0.0:
						_index.append(from + point)
					else:
						sink[point] = 0.0
	for j in size.y + 1:
		for i in columns:
			_verts.append(verts[j * across + left + i] - Vector3(0.0, sink[j * columns + i], 0.0))


## Adds everything in `other` to this block.
func append(other: GroundShadow) -> void:
	var from := _verts.size()
	_verts.append_array(other._verts)
	var start := _index.size()
	_index.append_array(other._index)
	for k in range(start, _index.size()):
		_index[k] += from


## The block's mesh arrays.
func arrays() -> Array:
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = _verts
	out[Mesh.ARRAY_INDEX] = _index
	return out
