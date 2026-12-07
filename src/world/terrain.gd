class_name Terrain
extends RefCounted
## Hand-made crater height field: pad under the habitat, ice basin, mesa with a ramp
## on its south side, and a steep rim. The same function feeds the mesh and the
## player's feet, so what you see is what you stand on.
##
## Implements: design/game-brief.md (Features 1, Look and references).

const COLOR_OCHRE := Color("c98a4b")
const COLOR_RUST := Color("b4573a")
const COLOR_CLIFF := Color("8a4430")
const COLOR_BASIN := Color("a8908a")
const COLOR_PAD := Color("9c8c84")

var _noise := FastNoiseLite.new()
var _color_noise := FastNoiseLite.new()
var _extent: float
var _cell: float
var _rim_start: float
var _rim_end: float
var _rim_height: float
var _pad_radius: float
var _pad_blend: float
var _basin: Dictionary
var _mesa: Dictionary


func _init(world_cfg: Dictionary) -> void:
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.frequency = 1.0
	_noise.seed = int(world_cfg["terrain_seed"])
	_color_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_color_noise.frequency = 1.0
	_color_noise.seed = int(world_cfg["terrain_seed"]) + 1
	_extent = world_cfg["extent"]
	_cell = world_cfg["cell"]
	_rim_start = world_cfg["rim_start"]
	_rim_end = world_cfg["rim_end"]
	_rim_height = world_cfg["rim_height"]
	_pad_radius = world_cfg["pad_radius"]
	_pad_blend = world_cfg["pad_blend"]
	_basin = world_cfg["basin"]
	_mesa = world_cfg["mesa"]


## Ground height in metres at world position (x, z).
func height_at(x: float, z: float) -> float:
	var r := Vector2(x, z).length()
	var h := 1.6 * _noise.get_noise_2d(x * 0.028 + 3.0, z * 0.028 - 7.0) \
		+ 0.6 * _noise.get_noise_2d(x * 0.09, z * 0.09) \
		+ 0.2 * _noise.get_noise_2d(x * 0.27, z * 0.27)
	h += _rim_height * smoothstep(_rim_start, _rim_end, r)
	var bd := Vector2(x - _basin["x"], z - _basin["z"]).length()
	h -= float(_basin["depth"]) * (1.0 - smoothstep(_basin["flat_radius"], _basin["radius"], bd))
	h = lerpf(0.0, h, smoothstep(_pad_radius, _pad_radius + _pad_blend, r))
	return h + _mesa_height(x, z)


## Builds the flat-shaded, vertex-coloured terrain mesh.
func build_mesh() -> ArrayMesh:
	var n := int(ceil(_extent * 2.0 / _cell))
	var heights := PackedFloat32Array()
	heights.resize((n + 1) * (n + 1))
	for j in n + 1:
		for i in n + 1:
			heights[j * (n + 1) + i] = height_at(-_extent + i * _cell, -_extent + j * _cell)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for j in n:
		for i in n:
			var x := -_extent + i * _cell
			var z := -_extent + j * _cell
			var p00 := Vector3(x, heights[j * (n + 1) + i], z)
			var p10 := Vector3(x + _cell, heights[j * (n + 1) + i + 1], z)
			var p01 := Vector3(x, heights[(j + 1) * (n + 1) + i], z + _cell)
			var p11 := Vector3(x + _cell, heights[(j + 1) * (n + 1) + i + 1], z + _cell)
			if (i + j) % 2 == 0:
				_add_tri(st, p00, p10, p11)
				_add_tri(st, p00, p11, p01)
			else:
				_add_tri(st, p00, p10, p01)
				_add_tri(st, p10, p11, p01)
	st.generate_normals()
	return st.commit()


func _mesa_height(x: float, z: float) -> float:
	var lx: float = x - _mesa["x"]
	var lz: float = z - _mesa["z"]
	var r: float = _mesa["radius"]
	var top: float = _mesa["height"]
	var m := top * (1.0 - smoothstep(r - 1.2, r + 1.3, Vector2(lx, lz).length()))
	var hw: float = _mesa["ramp_half_width"]
	if lz > 0.0 and absf(lx) < hw + 0.6:
		var slope := 1.0 - clampf((lz - r + 1.0) / float(_mesa["ramp_length"]), 0.0, 1.0)
		m = maxf(m, top * slope * (1.0 - smoothstep(hw - 0.9, hw + 0.6, absf(lx))))
	return m


func _add_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var normal := (b - a).cross(c - a).normalized()
	var center := (a + b + c) / 3.0
	st.set_color(_face_color(center, absf(normal.y)))
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)


func _face_color(p: Vector3, up: float) -> Color:
	var tint := _color_noise.get_noise_2d(p.x * 0.35, p.z * 0.35) * 0.5 + 0.5
	var coarse := _color_noise.get_noise_2d(p.x * 0.03, p.z * 0.03) * 0.5 + 0.5
	var c := COLOR_OCHRE.lerp(COLOR_RUST, clampf(coarse * 0.9 + tint * 0.3 - 0.15, 0.0, 1.0))
	c = c.lightened(tint * 0.08 - 0.04)
	var bd := Vector2(p.x - _basin["x"], p.z - _basin["z"]).length()
	c = c.lerp(COLOR_BASIN, 0.6 * (1.0 - smoothstep(6.0, float(_basin["radius"]) * 0.8, bd)))
	c = c.lerp(COLOR_PAD, 1.0 - smoothstep(_pad_radius - 2.0, _pad_radius + 4.0, Vector2(p.x, p.z).length()))
	return c.lerp(COLOR_CLIFF, 1.0 - smoothstep(0.55, 0.85, up))
