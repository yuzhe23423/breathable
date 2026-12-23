class_name HullBuilder
extends RefCounted
## Gathers the parts of a built thing (plain boxes, cylinders, rings and balls, each with a place and a colour) into one
## softened mesh, so a machine of forty parts is drawn in one go. A part's colour decides its finish: dark neutral greys
## are bare metal, the solar blue is cells, the sky blue is mirror, the pane blue is window glass, wide pale parts are
## riveted sheets, and the rest is paint. All of it is drawn by the one worn-surface material, `Surfaces.hull()`.
##
## Implements: design/game-brief.md (Look and references).
##
## Usage:
##   var hull := HullBuilder.new()
##   hull.add(box_mesh, Transform3D(Basis(), Vector3.UP), Color("e8e4dc"))
##   add_child(hull.node())

## Colours that stand for a finish of their own: solar cells, mirror glass and dark window panes.
const CELLS := Color("2f5fb0")
const MIRROR := Color("9cc4ec")
const PANE := Color("2c4a5a")
## The strongest glow a part can carry; the shader multiplies by the same number.
const GLOW_MOST := 4.0
## Greys with less colour than this and darker than this are bare metal.
const METAL_SATURATION := 0.16
const METAL_VALUE := 0.45
## A part whose middle side is longer than this many metres is made of sheets, seams and all.
const SHEET_SIDE := 0.7
## The pattern share that means solar cells rather than sheet seams (spatial_env_hull.gdshader reads both from one number).
const PATTERN_CELLS := 1.0
const PATTERN_SHEETS := 0.5
const PATTERN_FAINT_SHEETS := 0.22
## Each part's wear is read from its own place: this many whole repeats of the seam picture along, so seams stay put.
const SEAM_REPEAT := 2.4
const WEAR_PLACES := 17

var _verts := PackedVector3Array()
var _normals := PackedVector3Array()
var _uvs := PackedVector2Array()
var _colors := PackedColorArray()
var _finish := PackedInt32Array()
var _index := PackedInt32Array()
var _parts := 0


## Adds `mesh` at `place` in `color` (sRGB), glowing by `glow`; `double_sided` for a skin seen from both sides. Returns
## the builder, so adds chain.
func add(mesh: Mesh, place: Transform3D, color: Color, glow := 0.0, double_sided := false) -> HullBuilder:
	var shape := PartShapes.of(mesh)
	var size := (shape.size * place.basis.get_scale()).abs()
	_append(shape, place, color, finish_of(color, size, glow), false)
	if double_sided:
		_append(shape, place, color, finish_of(color, size, glow), true)
	return self


## True until a part is added.
func is_empty() -> bool:
	return _index.is_empty()


## Everything added so far as one mesh.
func mesh() -> ArrayMesh:
	var made := ArrayMesh.new()
	if is_empty():
		return made
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _verts
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_TEX_UV] = _uvs
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_CUSTOM0] = _finish.to_byte_array()
	arrays[Mesh.ARRAY_INDEX] = _index
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {},
		Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return made


## Everything added so far as a node wearing `Surfaces.hull()`.
func node() -> MeshInstance3D:
	var made := MeshInstance3D.new()
	made.mesh = mesh()
	made.material_override = Surfaces.hull()
	return made


## The finish of a part `size` metres big in `color`, as the shader reads it: how much bare metal, its pattern (sheet
## seams or solar cells), its glow and its roughness, each 0..1.
static func finish_of(color: Color, size: Vector3, glow: float) -> Color:
	var sides: Array[float] = [size.x, size.y, size.z]
	sides.sort()
	var wide := sides[1] > SHEET_SIDE
	if color.is_equal_approx(CELLS):
		return Color(0.0, PATTERN_CELLS, 0.0, 0.16)
	if color.is_equal_approx(MIRROR):
		return Color(1.0, 0.0, 0.0, 0.07)
	if color.is_equal_approx(PANE):
		return Color(0.0, 0.0, 0.0, 0.05)
	if glow > 0.0:
		return Color(0.0, 0.0, minf(glow / GLOW_MOST, 1.0), 0.35)
	if color.s < METAL_SATURATION and color.v < METAL_VALUE:
		return Color(0.6, PATTERN_FAINT_SHEETS if wide else 0.0, 0.0, 0.46)
	if not wide:
		return Color(0.0, 0.0, 0.0, 0.52)
	return Color(0.0, PATTERN_SHEETS if color.s < 0.15 and color.v > 0.75 else PATTERN_FAINT_SHEETS, 0.0, 0.52)


func _append(shape: PartShapes.Shape, place: Transform3D, color: Color, finish: Color, inside_out: bool) -> void:
	var base := _verts.size()
	var count := shape.verts.size()
	# The engine stores normals by direction alone, so their length does not matter.
	var turn := place.basis.inverse().transposed() * (-1.0 if inside_out else 1.0)
	_verts.append_array(place * shape.verts)
	_normals.append_array(Transform3D(turn, Vector3.ZERO) * shape.normals)
	_uvs.append_array(Transform2D(0.0, Vector2(SEAM_REPEAT * (_parts % WEAR_PLACES), SEAM_REPEAT * (_parts / WEAR_PLACES)))
		* shape.uvs)
	var faces := PackedColorArray()
	faces.resize(shape.faces)
	faces.fill(Color(color, 1.0))
	var edges := PackedColorArray()
	edges.resize(count - shape.faces)
	edges.fill(Color(color, 0.0))
	_colors.append_array(faces)
	_colors.append_array(edges)
	var marks := PackedInt32Array()
	marks.resize(count)
	marks.fill(finish.to_abgr32())
	_finish.append_array(marks)
	var flip := (place.basis.determinant() < 0.0) != inside_out
	var into := _index.size()
	_index.resize(into + shape.index.size())
	for i in range(0, shape.index.size(), 3):
		_index[into + i] = base + shape.index[i]
		_index[into + i + 1] = base + shape.index[i + (2 if flip else 1)]
		_index[into + i + 2] = base + shape.index[i + (1 if flip else 2)]
	_parts += 1
