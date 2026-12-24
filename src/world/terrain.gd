class_name Terrain
extends RefCounted
## Hand-made crater height field set in rolling highlands: pad under the pod, ice basin, mesa
## with a ramp on its south side, and a low, broken rim whose crest wanders in radius and height,
## stretches into an oval like Arcadia's old degraded craters, opens in gaps and carries a few short rock outcrops
## (`world.rim_shape`). The ground carries Arcadia Planitia's ground-ice marks seen in HiRISE images: crowded
## shallow scalloped pits (`world.scallops`), large raised polygon cells parted by shallow troughs and a faint net of
## smaller thermal-contraction cracks (`world.polygons`), all kept off the ground round the pod. Outside it the ground
## rolls on as fractal, domain-warped highlands (`world.highlands`) out to one soft boundary round the
## whole map, where it rises gently and the player is held (`world.boundary`). Each region
## (`world.regions`: Erebus Montes to the north, Phlegra Montes to the west, Amazonis Planitia to the
## south) blends into the highlands at about their height by a soft weight whose outline is lobed by
## low-frequency noise, so the crater and every region connect across open ground. The same function
## feeds the mesh and the player's feet, so what you see is what you stand on. In a mountains region
## rock massifs stand near its edge, each with its own shape
## (knob, ridge or mesa, axis, roundness and asymmetric flanks, noise-broken outline), each ringed by
## a lobate debris apron that follows its outline: a broad, gently sloping, flow-lined dust skirt that
## ends in a low scarp where the glacier ice beneath shows as a white-blue band. Exposed ice faces
## carry it in the vertex colour's alpha (1 - frost) for the ground shader's thaw. A `plains` region
## (`kind`) has none of that: its ground is overlapping dark basalt lava lobes (the `plains` block)
## ending in low lobate flow fronts, each with a shallow hollow at its foot, under thin ochre dust
## drifts. How deep a face sits in a hollow goes in UV.x, for the ground shader's wet hollows and moss.
##
## Implements: design/game-brief.md (Features 1, Look and references),
## design/gdd/expansion.md (Core Rules 1, 2, 9, 10 and 11), stories 014, 015, 020, 021 and 022.

const COLOR_OCHRE := Color("c98a4b")
const COLOR_RUST := Color("b4573a")
const COLOR_CLIFF := Color("8a4430")
const COLOR_BASIN := Color("a5876f")
const COLOR_PAD := Color("94694a")
## Metres below the ground round it at which a spot reads 1 in CUSTOM3's blue, and how much one side alone may add.
const LOW_SPAN := 1.0
const LOW_SIDE := 0.8
## Metres beside the mesa's ramp over which its wall goes from whole to broken, and how many buttresses stand round it.
const RAMP_CLEAR := 4.0
const MESA_NOSES := 7.0
## How exposed ice is written into the mesh, whose points stand too far apart to draw its thin bands: 0.5 at a band's edge
## and 1 this many metres inside it, falling to 0 as far outside; the shader finds the edge again between the points. The
## noise that opens gaps in a band counts for this many metres from its lowest to its highest.
const ICE_SOFT := 10.0
const ICE_GAP_SPAN := 7.0
## The ground meshes' vertex format: CUSTOM3 holds four bytes, each 0..1 in the shader.
const GROUND_FORMAT := Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM3_SHIFT
## Columns of ground cells drawn together.
const STRIP := 12
## The up part of the normal a standing rock's colour is taken for.
const ROCK_UP := 0.3
## A spot is a wall's foot where the ground beside it stands this much (metres) higher.
const FOOT_RISE := 1.2
## Tiles a side of one shadow block, and the most tiles in one piece of the ground's mesh.
const SHADOW_TILES := 4
const LONGEST_RUN := 4
## The scripts whose code decides the ground's meshes.
const BAKED_BY: Array[String] = ["res://src/world/terrain.gd", "res://src/travel/site_terrain.gd",
	"res://src/look/cliff_carver.gd", "res://src/look/ground_shadow.gd"]


## What the worker threads make of one ground piece: its mesh arrays, those of its carved rock (one per tile that has
## any) and its share of each shadow block.
class GroundPiece:
	var ground: Array = []
	var rocks: Array[Dictionary] = []
	var shadows: Dictionary[Vector2i, GroundShadow] = {}
	var feet := PackedVector3Array()


## When false, the ground does not rise toward the mesh edge (`boundary.rise_*`): on the planet the site's ground
## fades into the real ground instead (ADR-0002 decision 3). Set before any thread reads the ground.
var edge_rise := true

## Names what is kept on disk of this ground.
var id := "home"
# The worker task that gets the ground's meshes ready (-1: none), and what it made (`prepare_ground`).
var _task := -1
var _made: Dictionary = {}

## Spots at the foot of the tall steep faces, as (x, z, the way out from the wall as an angle); filled by `add_ground`.
var feet := PackedVector3Array()

## The `world` block this ground was made from.
var _world: Dictionary
var _noise := FastNoiseLite.new()
var _color_noise := FastNoiseLite.new()
## Fractal, domain-warped landform noise: the highlands, the regions' swells and their lobed outlines.
var _land_noise := FastNoiseLite.new()
var _cell: float
var _rim_start: float
var _rim_end: float
var _rim_height: float
var _pad_radius: float
var _pad_blend: float
var _basin: Dictionary
var _mesa: Dictionary
var _scallops: Dictionary
var _polygons: Dictionary
var _polygon_noise := FastNoiseLite.new()
var _polygon_cells := FastNoiseLite.new()
var _scallop_salt := 0.0
var _rim: Dictionary
var _highlands: Dictionary
var _boundary: Dictionary
## One entry per `world.regions` block: `cfg` (the block), `cap` (centre), `dir` (pod-to-centre
## unit vector, its pass direction), `seed` (a noise offset of its own), `plains` (true for a `plains`
## kind), `ice` (its look block: `ice` for mountains, `plains` for plains) and `colors` (that block's
## colours parsed).
var _regions: Array[Dictionary] = []
## The `world.surface` block: the colour and shading pass laid over every face (`_finish_color`).
var _surface: Dictionary
var _surface_umber: Color
var _surface_dust: Color
## Side of the square tiles the ground is cut into (`world.boundary.tile`), how many tiles a side,
## and which are built at `cell` (1) or at `coarse_cell` (0), row by row.
var _tile: float
var _tiles := 0
var _fine_tiles := PackedByteArray()
## The `world.stones` block: how stony each kind of ground is (`stoniness_at`).
var _stones: Dictionary
var _carver: CliffCarver


func _init(world_cfg: Dictionary) -> void:
	_world = world_cfg
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.frequency = 1.0
	_noise.seed = int(world_cfg["terrain_seed"])
	_color_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_color_noise.frequency = 1.0
	_color_noise.seed = int(world_cfg["terrain_seed"]) + 1
	_cell = world_cfg["cell"]
	_rim_start = world_cfg["rim_start"]
	_rim_end = world_cfg["rim_end"]
	_rim_height = world_cfg["rim_height"]
	_pad_radius = world_cfg["pad_radius"]
	_pad_blend = world_cfg["pad_blend"]
	_basin = world_cfg["basin"]
	_mesa = world_cfg["mesa"]
	_scallops = world_cfg["scallops"]
	_polygons = world_cfg["polygons"]
	_polygon_noise.noise_type = FastNoiseLite.TYPE_CELLULAR
	_polygon_noise.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	_polygon_noise.fractal_type = FastNoiseLite.FRACTAL_NONE
	_polygon_noise.frequency = float(_polygons["frequency"])
	_polygon_noise.seed = int(world_cfg["terrain_seed"]) + 3
	_polygon_cells.noise_type = FastNoiseLite.TYPE_CELLULAR
	_polygon_cells.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	_polygon_cells.fractal_type = FastNoiseLite.FRACTAL_NONE
	_polygon_cells.frequency = float(_polygons["cell_frequency"])
	_polygon_cells.seed = int(world_cfg["terrain_seed"]) + 4
	_scallop_salt = float(int(world_cfg["terrain_seed"]) + 5)
	_rim = world_cfg["rim_shape"]
	_highlands = world_cfg["highlands"]
	_boundary = world_cfg["boundary"]
	_land_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_land_noise.seed = int(world_cfg["terrain_seed"]) + 2
	_land_noise.frequency = _highlands["frequency"]
	_land_noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	_land_noise.fractal_octaves = int(_highlands["octaves"])
	_land_noise.domain_warp_enabled = true
	_land_noise.domain_warp_type = FastNoiseLite.DOMAIN_WARP_SIMPLEX
	_land_noise.domain_warp_amplitude = _highlands["warp"]
	_land_noise.domain_warp_frequency = _highlands["warp_frequency"]
	_land_noise.domain_warp_fractal_type = FastNoiseLite.DOMAIN_WARP_FRACTAL_NONE
	for cfg: Dictionary in world_cfg["regions"]:
		var cap := Vector2(cfg["cap_x"], cfg["cap_z"])
		var plains: bool = cfg["kind"] == "plains"
		var look: Dictionary = cfg["plains"] if plains else cfg["ice"]
		var colors: Dictionary[String, Color] = {}
		for key: String in look["colors"]:
			colors[key] = Color(look["colors"][key])
		_regions.append({"cfg": cfg, "cap": cap, "dir": cap.normalized(),
			"seed": 173.0 * (_regions.size() + 1), "plains": plains, "ice": look, "colors": colors})
	_surface = world_cfg["surface"]
	_surface_umber = Color(_surface["colors"]["umber"])
	_surface_dust = Color(_surface["colors"]["dust"])
	_stones = world_cfg["stones"]
	_carver = CliffCarver.new(world_cfg["cliffs"], int(world_cfg["terrain_seed"]), 1.0, true)
	_tile = _boundary["tile"]
	_mark_fine_tiles()


## Ground height in metres at world position (x, z).
func height_at(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var r := p.length()
	var bumps := 1.6 * _noise.get_noise_2d(x * 0.028 + 3.0, z * 0.028 - 7.0) \
		+ 0.6 * _noise.get_noise_2d(x * 0.09, z * 0.09) \
		+ 0.2 * _noise.get_noise_2d(x * 0.27, z * 0.27)
	var land := _land_noise.get_noise_2d(x, z) if r > _rim_start else 0.0
	var h := bumps
	if r > _rim_start:
		var outer := float(_highlands["height"]) + float(_highlands["amplitude"]) * land
		if r >= _rim_end + float(_rim["radius_wobble"]) + float(_highlands["fall"]):
			h += outer
		else:
			var rim := _rim_at(p, r)
			var crest := _rim_end + rim.x
			h += lerpf(rim.y, outer, smoothstep(crest, crest + float(_highlands["fall"]), r)) \
				* smoothstep(_rim_start + rim.x, crest, r)
			h += _outcrop_at(p, absf(r - crest)) * rim.z
	var bd := Vector2(x - float(_basin["x"]), z - float(_basin["z"])).length()
	h -= float(_basin["depth"]) * (1.0 - smoothstep(_basin["flat_radius"], _basin["radius"], bd))
	h += _polygon_relief(x, z) - _scallop_at(x, z)
	h = lerpf(0.0, h, smoothstep(_pad_radius, _pad_radius + _pad_blend, r))
	for region in _regions:
		h = _region_height(region, p, h, bumps, land, r)
	var rise := float(_boundary["rise_height"]) * smoothstep(_boundary["rise_start"], _boundary["mesh_half"], r) \
		if edge_rise else 0.0
	return h + _mesa_height(x, z) + rise


## True when the ground position `p` (x, z) lies inside the crater, short of the rim crest in its direction.
func inside_rim(p: Vector2) -> bool:
	var r := p.length()
	return r < _rim_end + _rim_at(p, r).x


## How far the rim opens in the direction of `p`: 0 where it stands whole, up to 1 on a full gap's floor.
func rim_open_at(p: Vector2) -> float:
	return 1.0 - _rim_at(p, p.length()).z


## Blend weight (0..1) of region `index` (in `world.regions` order) at the ground position `p`.
func region_weight_at(index: int, p: Vector2) -> float:
	return _region_weight(_regions[index], p, p.length())


## How stony the ground may be at `p` (x, z), 0 (none) to 1 (as many as the stone field's picture holds), before the zone
## map thins them (`LookTextures.stony_at`): the `world.stones` value of the crater floor, the highlands or the region
## there, fewer in the ice basin and none on the pod's pad. Safe on worker threads.
func stoniness_at(p: Vector2) -> float:
	var r := p.length()
	if r <= _pad_radius:
		return 0.0
	var stones := lerpf(float(_stones["crater"]), float(_stones["highlands"]), smoothstep(_rim_start, _rim_end, r))
	if r > _rim_end:
		for region in _regions:
			var weight := _region_weight(region, p, r)
			if weight > 0.0:
				stones = lerpf(stones, float(_stones["plains" if region["plains"] else "mountains"]), weight)
	var bd := p.distance_to(Vector2(float(_basin["x"]), float(_basin["z"])))
	stones = lerpf(float(_stones["basin"]), stones, smoothstep(float(_basin["flat_radius"]), float(_basin["radius"]), bd))
	return stones * smoothstep(_pad_radius, _pad_radius + _pad_blend, r)


## Radius in metres of the play area round the landing zone (on the planet, where the site's ground starts fading
## into the real ground).
func play_radius() -> float:
	return float(_boundary["radius"])


## The look of the ground face centred on the local point `p` (its height in y), whose normal's up component is `up`
## and which sits `relief` metres below the ground `relief_reach` round it, as the site's own mesh gives it:
## [sRGB colour with alpha 1 - frost, hollow depth 0..1]. Safe on worker threads.
func face_look(p: Vector3, up: float, relief: float) -> Array:
	return _face_color(p, up, relief)


## How far the ground at height `h` lies below four spots round it, 0..1 (1 is `LOW_SPAN` metres). What one side adds is
## capped, so the foot of a wall is no hollow.
static func lowness(h: float, a: float, b: float, c: float, d: float) -> float:
	var sum := minf(a - h, LOW_SIDE) + minf(b - h, LOW_SIDE) + minf(c - h, LOW_SIDE) + minf(d - h, LOW_SIDE)
	return clampf(sum * 0.25 / LOW_SPAN, 0.0, 1.0)


## How far (metres) the ground round a face is measured for its relief (`color_at`): `surface.relief_reach` plus half
## a cell, as the mesh measures it.
func relief_reach() -> float:
	return float(_surface["relief_reach"]) + _cell * 0.5


## Nearest point to `at` inside the play area: the disc of `world.boundary.radius` round the pod.
## Nothing inside it holds the player back but the ground itself.
func clamp_to_play_area(at: Vector2) -> Vector2:
	return at.limit_length(_boundary["radius"])


## How deep (x, z) sits in a lava-flow hollow of a plains region: 0 outside one (and off every
## plains region), up to 1 at the bottom of the moat at a flow front's foot, faded by the region's
## blend weight.
func hollow_at(x: float, z: float) -> float:
	var p := Vector2(x, z)
	for region in _regions:
		var cfg: Dictionary = region["cfg"]
		if region["plains"] and p.distance_to(region["cap"]) < float(cfg["cap_radius"]) + float(cfg["cap_blend"]) + float(cfg["cap_warp"]):
			var weight := _region_weight(region, p, p.length())
			if weight > 0.0:
				return _flow_at(region, p).y * weight
	return 0.0


## Ground pieces the mesh is built from, each a dictionary of `rect` (x, z, width, depth), `cell` (its
## lattice spacing) and `tiles` (its tile row, first column and the column past its last). The square
## out to `world.boundary.mesh_half` is cut into tiles of `tile`, and each row into runs of tiles built
## at `cell` (the crater square of `fine_half` and every tile touching a region's disc, so the regions'
## massifs and ice edges are as fine as the crater) or at `coarse_cell` (the rest). A run is `LONGEST_RUN` tiles at
## most, so little of the ground is drawn beside the view.
func mesh_pieces() -> Array[Dictionary]:
	var outer: float = _boundary["mesh_half"]
	var pieces: Array[Dictionary] = []
	for tz in _tiles:
		var start := 0
		for tx in range(1, _tiles + 1):
			if tx < _tiles and tx - start < LONGEST_RUN and _is_fine(tx, tz) == _is_fine(start, tz):
				continue
			var cell: float = _cell if _is_fine(start, tz) else float(_boundary["coarse_cell"])
			pieces.append({"rect": Rect2(-outer + start * _tile, -outer + tz * _tile, (tx - start) * _tile, _tile),
				"cell": cell, "tiles": Vector3i(tz, start, tx)})
			start = tx
	return pieces


## Builds the whole ground and adds it to `parent`, drawn with `material`: a smooth mesh per piece (`mesh_pieces`), the
## carved rock of its steep parts per tile, and coarse, slightly sunken copies of the ground in big blocks that only cast
## its shadows (drawing the ground itself again for every shadow would cost more than the picture). Gets the meshes ready
## first, or waits for them, if `prepare_ground` was not called long enough before.
func add_ground(parent: Node3D, material: Material) -> void:
	finish_ground()
	if _made.is_empty():
		_make_ground()
	_stand(parent, material, _made)
	_made = {}


## Starts getting the ground's meshes ready on the worker threads: read from disk or, the first time, worked out, which
## takes seconds, and kept on disk under this ground's `id` (`BakeCache`). Whoever calls it keeps the ground at least
## until `ground_ready` or `finish_ground`.
func prepare_ground() -> void:
	if _task < 0 and _made.is_empty():
		_task = WorkerThreadPool.add_task(_make_ground, true, "ground of " + id)


## Whether `add_ground` would not have to wait.
func ground_ready() -> bool:
	return not _made.is_empty() or (_task >= 0 and WorkerThreadPool.is_task_completed(_task))


## Waits for what `prepare_ground` started.
func finish_ground() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


func _make_ground() -> void:
	var made_for := bake_key([], [])
	var baked: Variant = BakeCache.fetch("ground-" + id, made_for)
	if baked == null:
		baked = _bake_ground()
		BakeCache.store("ground-" + id, made_for, baked)
	_made = baked


# Adds what `_bake_ground` made to `parent`, drawn with `material`.
func _stand(parent: Node3D, material: Material, baked: Dictionary) -> void:
	feet = baked["feet"]
	for arrays: Array in baked["ground"]:
		_add_mesh(parent, arrays, material, GROUND_FORMAT).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for rock: Dictionary in baked["rock"]:
		_add_mesh(parent, rock["arrays"], material, GROUND_FORMAT, rock["far"])
	for arrays: Array in baked["shadow"]:
		_add_mesh(parent, arrays, material).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY


## The key under which something worked out from this ground is kept (`BakeCache`): it changes with the ground's
## settings and code, with the plain values `extra` and with the scripts at `code_paths`.
func bake_key(extra: Array, code_paths: Array[String]) -> String:
	return BakeCache.key(_bake_parts() + extra, BAKED_BY + code_paths)


## Everything the ground's meshes depend on besides the code.
func _bake_parts() -> Array:
	return [_world, edge_rise]


## The mesh arrays of the whole ground, as lists `ground`, `rock` and `shadow`, and its `feet`.
func _bake_ground() -> Dictionary:
	var pieces := mesh_pieces()
	var made: Array[GroundPiece] = []
	for piece in pieces:
		made.append(GroundPiece.new())
	BakeCache.for_each(pieces.size(), _fill_piece.bind(pieces, made))
	var baked := {"ground": [], "rock": [], "shadow": []}
	var at_feet := PackedVector3Array()
	var blocks: Dictionary[Vector2i, GroundShadow] = {}
	for one in made:
		if not one.ground.is_empty():
			baked["ground"].append(one.ground)
		baked["rock"].append_array(one.rocks)
		at_feet.append_array(one.feet)
		for key in one.shadows:
			if blocks.has(key):
				blocks[key].append(one.shadows[key])
			else:
				blocks[key] = one.shadows[key]
	for key in blocks:
		baked["shadow"].append(blocks[key].arrays())
	baked["feet"] = at_feet
	return baked


# Adds `arrays` as a mesh; `far` holds the plainer triangles for far away, by how far off they may look (metres).
func _add_mesh(parent: Node3D, arrays: Array, material: Material, format := 0, far := {}) -> MeshInstance3D:
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], far, format)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	parent.add_child(node)
	return node


func _fill_piece(index: int, pieces: Array[Dictionary], made: Array[GroundPiece]) -> void:
	_build_piece(pieces[index], made[index])


## Cuts the square out to `mesh_half` into tiles and marks those built at `cell`: inside the crater
## square of `fine_half`, or touching a region's disc with its blend and warp.
func _mark_fine_tiles() -> void:
	var outer: float = _boundary["mesh_half"]
	var fine: float = _boundary["fine_half"]
	var crater := Rect2(-fine, -fine, fine * 2.0, fine * 2.0)
	_tiles = roundi(outer * 2.0 / _tile)
	_fine_tiles.resize(_tiles * _tiles)
	for tz in _tiles:
		for tx in _tiles:
			var rect := Rect2(-outer + tx * _tile, -outer + tz * _tile, _tile, _tile)
			var on := crater.encloses(rect)
			for region in _regions:
				var cfg: Dictionary = region["cfg"]
				var cap: Vector2 = region["cap"]
				var reach := float(cfg["cap_radius"]) + float(cfg["cap_blend"]) + float(cfg["cap_warp"])
				on = on or cap.clamp(rect.position, rect.end).distance_to(cap) < reach
			_fine_tiles[tz * _tiles + tx] = 1 if on else 0


func _is_fine(tx: int, tz: int) -> bool:
	return tx >= 0 and tz >= 0 and tx < _tiles and tz < _tiles and _fine_tiles[tz * _tiles + tx] == 1


## How many of `piece`'s cells make one `coarse_cell` (1: every piece is as fine as its neighbours, so no edge needs
## the coarser one's shape).
func _coarseness(piece: Dictionary) -> int:
	return roundi(float(_boundary["coarse_cell"]) / float(piece["cell"]))


## Fills `made` with `piece`'s ground: a mesh with one vertex per lattice point, its normal and colour (`_face_color`)
## those of the ground there and its hollow depth in UV.x; the carved rock of its steep triangles (`CliffCarver`), tile
## by tile; and its share of the shadow blocks. CUSTOM3 carries how stony the ground is (`stoniness_at`), how open to the
## sky, and how far it lies below the ground round it (1 is `LOW_SPAN`).
func _build_piece(piece: Dictionary, made: GroundPiece) -> void:
	var rect: Rect2 = piece["rect"]
	var cell: float = piece["cell"]
	var cells := Vector2i(roundi(rect.size.x / cell), roundi(rect.size.y / cell))
	var w := cells.x + 1
	var rows := cells.y + 1
	var reach := maxi(1, roundi(float(_surface["relief_reach"]) / cell))
	var wide := w + 2 * reach
	var ground := PackedFloat32Array()
	ground.resize(wide * (rows + 2 * reach))
	for j in rows + 2 * reach:
		for i in wide:
			ground[j * wide + i] = height_at(rect.position.x + (i - reach) * cell, rect.position.y + (j - reach) * cell)
	var count := w * rows
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	# Each point's colour as standing rock; `colors` holds it lying flat where there is any rock.
	var rocks := PackedColorArray()
	var wets := PackedFloat32Array()
	var stones := PackedFloat32Array()
	var lows := PackedFloat32Array()
	var rocky := PackedFloat32Array()
	verts.resize(count)
	normals.resize(count)
	colors.resize(count)
	rocks.resize(count)
	wets.resize(count)
	stones.resize(count)
	lows.resize(count)
	rocky.resize(count)
	var corner := reach * wide + reach
	var v := 0
	for j in rows:
		for i in w:
			var b := (j + reach) * wide + i + reach
			var p := Vector3(rect.position.x + i * cell, ground[b], rect.position.y + j * cell)
			var normal := Vector3(ground[b - 1] - ground[b + 1], 2.0 * cell, ground[b - wide] - ground[b + wide]).normalized()
			var around := (ground[b - corner] + ground[b - corner + 2 * reach] + ground[b + corner - 2 * reach] + ground[b + corner]) * 0.25
			rocky[v] = CliffCarver.rockiness(normal.y)
			var look := _face_color(p, normal.y if rocky[v] <= 0.0 else 1.0, around - p.y)
			verts[v] = p
			normals[v] = normal
			colors[v] = look[0]
			rocks[v] = colors[v] if rocky[v] <= 0.0 else _face_color(p, ROCK_UP, 0.0)[0]
			wets[v] = look[1]
			stones[v] = stoniness_at(Vector2(p.x, p.z))
			lows[v] = lowness(p.y, ground[b - corner], ground[b - corner + 2 * reach], ground[b + corner - 2 * reach], ground[b + corner])
			v += 1
	var k := _coarseness(piece)
	if k > 1:
		_match_coarse(piece, k, verts, normals, colors, rocks, wets, stones, lows, rocky)
	for at in range(0, count):
		if rocky[at] > 0.0 or at % w == 0 or at % w == w - 1 or at < w or at >= count - w:
			continue
		# The wall stands on the side where the ground jumps up.
		var climb := Vector2(verts[at + 1].y - verts[at - 1].y, verts[at + w].y - verts[at - w].y)
		for beside: int in [at + 1, at - 1, at + w, at - w]:
			if rocky[beside] > 0.5 and verts[beside].y - verts[at].y > FOOT_RISE:
				made.feet.append(Vector3(verts[at].x, verts[at].z, (-climb).angle()))
				break
	var tiles: Vector3i = piece["tiles"]
	@warning_ignore("integer_division")
	var per := cells.x / (tiles.z - tiles.y)
	var index := PackedInt32Array()
	var steep: Array[PackedInt32Array] = []
	for t in tiles.z - tiles.y:
		steep.append(PackedInt32Array())
	# Strips of a few columns, so the graphics card reuses most of the points it has just worked out.
	for left in range(0, cells.x, STRIP):
		for j in cells.y:
			for i in range(left, mini(left + STRIP, cells.x)):
				var a := j * w + i
				var c := a + w
				@warning_ignore("integer_division")
				var rock := steep[i / per]
				if (i + j) % 2 == 0:
					_add_face(a, a + 1, c + 1, rocky, index, rock)
					_add_face(a, c + 1, c, rocky, index, rock)
				else:
					_add_face(a, a + 1, c, rocky, index, rock)
					_add_face(a + 1, c + 1, c, rocky, index, rock)
	var uvs := PackedVector2Array()
	var extras := PackedByteArray()
	uvs.resize(count)
	extras.resize(count * 4)
	for n in count:
		uvs[n] = Vector2(wets[n], 0.0)
		extras[n * 4] = roundi(stones[n] * 255.0)
		extras[n * 4 + 1] = 255
		extras[n * 4 + 2] = roundi(lows[n] * 255.0)
	# A piece that is all rock has no smooth ground.
	if not index.is_empty():
		made.ground = _mesh_arrays(verts, normals, colors, uvs, extras)
		made.ground[Mesh.ARRAY_INDEX] = index
	for t in steep.size():
		if not steep[t].is_empty():
			var tile := Rect2(rect.position.x + t * per * cell, rect.position.y, per * cell, rect.size.y)
			var rock := CliffCarver.Carved.new()
			_carver.carve(steep[t], verts, normals, colors, rocks, wets, rocky, height_at, tile, rock)
			made.rocks.append(_rock_mesh(rock))
		var block := Vector2i(floori(float(tiles.y + t) / SHADOW_TILES), floori(float(tiles.x) / SHADOW_TILES))
		if not made.shadows.has(block):
			made.shadows[block] = GroundShadow.new()
		if steep[t].is_empty():
			made.shadows[block].add(ground, wide, Vector2i(t * per + reach, reach), Vector2i(per, cells.y),
				Vector3(rect.position.x + t * per * cell, 0.0, rect.position.y), cell)
		else:
			made.shadows[block].add_beside_rock(verts, rocky, w, t * per, Vector2i(per, cells.y))


# What `_add_mesh` needs for `rock`: its `arrays`, and the triangles of its `far` shapes.
func _rock_mesh(rock: CliffCarver.Carved) -> Dictionary:
	var count := rock.verts.size()
	var uvs := PackedVector2Array()
	var extras := PackedByteArray()
	uvs.resize(count)
	extras.resize(count * 4)
	for n in count:
		uvs[n] = Vector2(rock.wets[n], 0.0)
		extras[n * 4 + 1] = roundi(rock.opens[n] * 255.0)
	var arrays := _mesh_arrays(rock.verts, rock.normals, rock.colors, uvs, extras)
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(range(rock.ends[0]))
	var far: Dictionary[float, PackedInt32Array] = {}
	for k in CliffCarver.FAR.size():
		far[CliffCarver.FAR[k].y * _carver.size()] = PackedInt32Array(range(rock.ends[k], rock.ends[k + 1]))
	return {"arrays": arrays, "far": far}


func _mesh_arrays(verts: PackedVector3Array, normals: PackedVector3Array, colors: PackedColorArray, uvs: PackedVector2Array,
		extras: PackedByteArray) -> Array:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_CUSTOM3] = extras
	return arrays


## Adds the triangle (`a`, `b`, `c`) to `steep` when any of its corners is rock, else to `index`.
func _add_face(a: int, b: int, c: int, rocky: PackedFloat32Array, index: PackedInt32Array, steep: PackedInt32Array) -> void:
	var to := index if rocky[a] + rocky[b] + rocky[c] <= 0.0 else steep
	to.append(a)
	to.append(b)
	to.append(c)


## Gives `piece`'s edge points that touch a coarser piece (or the mesh's edge) that piece's shape and look: at its own
## lattice points, `k` cells apart, the slope and relief it measures there; between them, the straight line.
func _match_coarse(piece: Dictionary, k: int, verts: PackedVector3Array, normals: PackedVector3Array, colors: PackedColorArray,
		rocks: PackedColorArray, wets: PackedFloat32Array, stones: PackedFloat32Array, lows: PackedFloat32Array,
		rocky: PackedFloat32Array) -> void:
	var rect: Rect2 = piece["rect"]
	var cell: float = piece["cell"]
	var w := roundi(rect.size.x / cell) + 1
	var rows := roundi(rect.size.y / cell) + 1
	var tiles: Vector3i = piece["tiles"]
	var per := roundi(_tile / cell)
	var coarse := cell * k
	var far := maxi(1, roundi(float(_surface["relief_reach"]) / coarse)) * coarse
	var between := PackedInt32Array()
	for j in rows:
		for i in w:
			if i > 0 and i < w - 1 and j > 0 and j < rows - 1:
				continue
			var gx := tiles.y * per + i
			var gz := tiles.x * per + j
			var left := floori((gx - 1.0) / per)
			var right := floori(float(gx) / per)
			var upper := floori((gz - 1.0) / per)
			var lower := floori(float(gz) / per)
			if _is_fine(left, upper) and _is_fine(right, upper) and _is_fine(left, lower) and _is_fine(right, lower):
				continue
			var v := j * w + i
			if gx % k != 0:
				between.append_array(PackedInt32Array([v, 1, gx % k]))
			elif gz % k != 0:
				between.append_array(PackedInt32Array([v, w, gz % k]))
			else:
				var p := verts[v]
				var normal := Vector3(height_at(p.x - coarse, p.z) - height_at(p.x + coarse, p.z), 2.0 * coarse,
					height_at(p.x, p.z - coarse) - height_at(p.x, p.z + coarse)).normalized()
				var sides := Vector4(height_at(p.x - far, p.z - far), height_at(p.x + far, p.z - far), height_at(p.x - far, p.z + far),
					height_at(p.x + far, p.z + far))
				var around := (sides.x + sides.y + sides.z + sides.w) * 0.25
				rocky[v] = CliffCarver.rockiness(normal.y)
				var look := _face_color(p, normal.y if rocky[v] <= 0.0 else 1.0, around - p.y)
				normals[v] = normal
				colors[v] = look[0]
				rocks[v] = colors[v] if rocky[v] <= 0.0 else _face_color(p, ROCK_UP, 0.0)[0]
				wets[v] = look[1]
				lows[v] = lowness(p.y, sides.x, sides.y, sides.z, sides.w)
	for n in range(0, between.size(), 3):
		var v := between[n]
		var a := v - between[n + 1] * between[n + 2]
		var b := a + between[n + 1] * k
		var t := float(between[n + 2]) / k
		verts[v] = verts[a].lerp(verts[b], t)
		normals[v] = normals[a].lerp(normals[b], t).normalized()
		colors[v] = colors[a].lerp(colors[b], t)
		rocks[v] = rocks[a].lerp(rocks[b], t)
		wets[v] = lerpf(wets[a], wets[b], t)
		stones[v] = lerpf(stones[a], stones[b], t)
		lows[v] = lerpf(lows[a], lows[b], t)
		rocky[v] = lerpf(rocky[a], rocky[b], t)


## The rim crest in the direction of `p` (`r` its distance from the pod): x how far past
## `rim_end` the crest sits (0 to `radius_wobble`), y the crest height, lowered through each of
## `gaps` (an angle, half-width and depth, its edges softened over `gap_shoulder_deg` and wandering by
## up to `gap_jitter_deg`), z how much of the rim stands there (1 clear of every gap, 0 in a full gap).
func _rim_at(p: Vector2, r: float) -> Vector3:
	var dir := p / maxf(r, 0.001)
	var k: float = _rim["frequency"]
	var shift := float(_rim["radius_wobble"]) * (0.5 + 0.5 * _noise.get_noise_2d(dir.x * k + 61.0, dir.y * k - 17.0)) \
		+ _rim_end * float(_rim["elongation"]) * cos(2.0 * (atan2(dir.y, dir.x) - deg_to_rad(float(_rim["axis_deg"]))))
	var height := _rim_height * (1.0 + float(_rim["height_wobble"]) * _noise.get_noise_2d(dir.x * k - 37.0, dir.y * k + 93.0))
	var angle := rad_to_deg(atan2(dir.y, dir.x)) + float(_rim["gap_jitter_deg"]) * _noise.get_noise_2d(dir.x * k * 2.0 + 7.0, dir.y * k * 2.0 - 29.0)
	var stands := 1.0
	for gap: Dictionary in _rim["gaps"]:
		var off := absf(wrapf(angle - float(gap["deg"]), -180.0, 180.0))
		var half: float = gap["half_width_deg"]
		var open := 1.0 - smoothstep(half, half + float(_rim["gap_shoulder_deg"]), off)
		stands = minf(stands, 1.0 - float(gap["depth"]) * open)
	return Vector3(shift, height * stands, stands)


## How deep the scalloped pits sink the ground at (x, z) (`world.scallops`): shallow hollows where ground ice has
## sublimed, as on Arcadia and Utopia Planitia in HiRISE images. Each is a rounded pit `depth` m deep, `radius_min` to
## `radius_max` m across north-south and `stretch` times that east-west, set at a random spot in about `density` of
## the cells of a `spacing` m grid; where pits overlap they merge into one hollow. Like the real ones each is lopsided:
## its south edge (the pole-facing scarp) drops over the outer `steep` of its radius, its north edge slopes in over
## the outer `gentle` of it; its floor is knobbly with hummocks up to `floor_hummocks` m high and shaded `floor_shade`
## toward umber. Kept off the ground marks' clear areas
## (`_ice_marks_at`).
func _scallop_at(x: float, z: float) -> float:
	var spacing := float(_scallops["spacing"])
	var home := Vector2i(floori(x / spacing), floori(z / spacing))
	var deepest := 0.0
	for j in range(-1, 2):
		for i in range(-1, 2):
			var cell := home + Vector2i(i, j)
			if _scallop_hash(cell, 1.0) >= float(_scallops["density"]):
				continue
			var centre := (Vector2(cell) + Vector2(_scallop_hash(cell, 2.0), _scallop_hash(cell, 3.0))) * spacing
			var radius := lerpf(float(_scallops["radius_min"]), float(_scallops["radius_max"]), _scallop_hash(cell, 4.0))
			var d := Vector2(x, z) - centre
			var q := Vector2(d.x / (radius * float(_scallops["stretch"])), d.y / radius).length()
			var edge := lerpf(float(_scallops["gentle"]), float(_scallops["steep"]), smoothstep(-0.3, 0.3, d.y / radius))
			deepest = maxf(deepest, 1.0 - smoothstep(1.0 - edge, 1.0, q))
	var hummocks := float(_scallops["floor_hummocks"]) * smoothstep(0.5, 1.0, deepest) \
		* (_noise.get_noise_2d(x * 0.12 + 40.0, z * 0.12 - 70.0) * 0.5 + 0.5)
	return (float(_scallops["depth"]) * deepest - hummocks) * _ice_marks_at(x, z)


## A steady 0..1 value for scallop grid cell `cell`, a different one for each `salt`.
func _scallop_hash(cell: Vector2i, salt: float) -> float:
	return fposmod(sin(cell.x * 127.1 + cell.y * 311.7 + salt * 74.7 + _scallop_salt * 0.173) * 43758.5453, 1.0)


## How strongly the ground-ice marks (scallops, polygon cells) show at (x, z): 0 within `scallops.clear_radius` of
## the pod (its building ground), in the ice basin and on the mesa and its ramp, easing up to 1 past them.
func _ice_marks_at(x: float, z: float) -> float:
	var near := float(_scallops["clear_radius"])
	var clear := smoothstep(near, near + float(_scallops["clear_blend"]), Vector2(x, z).length())
	clear *= smoothstep(float(_basin["radius"]), float(_basin["radius"]) + 10.0,
		Vector2(x - float(_basin["x"]), z - float(_basin["z"])).length())
	var mesa_reach := float(_mesa["radius"]) + float(_mesa["ramp_length"])
	return clear * smoothstep(mesa_reach, mesa_reach + 10.0, Vector2(x - float(_mesa["x"]), z - float(_mesa["z"])).length())


## How far (m) (x, z) lies from the nearest edge of the large polygon cells (`world.polygons.cell_frequency`).
## The cellular noise's second-minus-first distance grows about twice its frequency per metre away from an edge.
func _cell_edge_distance(x: float, z: float) -> float:
	return (_polygon_cells.get_noise_2d(x, z) + 1.0) / (2.0 * float(_polygons["cell_frequency"]))


## How high (m) the large polygon cells stand at (x, z): flat-topped cells `cell_height` up, dropping into a
## trough along every edge over `trough_width` m each side, like the high-centred polygons of icy Arcadia ground.
func _polygon_relief(x: float, z: float) -> float:
	return float(_polygons["cell_height"]) * smoothstep(0.0, float(_polygons["trough_width"]), _cell_edge_distance(x, z)) \
		* _ice_marks_at(x, z)


## Height of the short rock outcrops along the rim at `p`, `from_crest` metres in or out from the
## crest: where noise climbs past `outcrop_threshold` the ground steps up by `outcrop_height` over
## `outcrop_sharpness`, fading out `outcrop_reach` metres from the crest.
func _outcrop_at(p: Vector2, from_crest: float) -> float:
	var reach: float = _rim["outcrop_reach"]
	if from_crest >= reach:
		return 0.0
	var f: float = _rim["outcrop_frequency"]
	var threshold: float = _rim["outcrop_threshold"]
	var n := _noise.get_noise_2d(p.x * f + 211.0, p.y * f - 157.0)
	return float(_rim["outcrop_height"]) * smoothstep(threshold, threshold + float(_rim["outcrop_sharpness"]), n) \
		* (1.0 - smoothstep(reach * 0.4, reach, from_crest))


## How much of the region's ground and look applies at `p` (0..1): full within `cap_radius` less
## `cap_blend_in`, fading out over `cap_blend` with the edge pushed out up to `cap_warp` by
## low-frequency noise so the outline is lobed, and none inside the rim crest (`r` is `p`'s distance
## from the pod).
func _region_weight(region: Dictionary, p: Vector2, r: float) -> float:
	var cfg: Dictionary = region["cfg"]
	var radius: float = cfg["cap_radius"]
	var blend: float = cfg["cap_blend"]
	var warp: float = cfg["cap_warp"]
	var d := p.distance_to(region["cap"])
	if d >= radius + blend + warp or r <= _rim_end:
		return 0.0
	var clear := 1.0
	if r < _rim_end + float(_rim["radius_wobble"]) + float(_rim["region_clear"]):
		var crest := _rim_end + _rim_at(p, r).x
		if r <= crest:
			return 0.0
		clear = smoothstep(crest, crest + float(_rim["region_clear"]), r)
	var salt: float = region["seed"]
	var lobes := 0.5 + 0.5 * clampf(_noise.get_noise_2d(p.x * 0.013 + salt, p.y * 0.013 - salt) \
		+ 0.4 * _noise.get_noise_2d(p.x * 0.035 - salt, p.y * 0.035 + salt), -1.0, 1.0)
	var weight := 1.0 - smoothstep(radius - float(cfg["cap_blend_in"]), radius + blend, d - warp * lobes)
	return weight * clear


## Lays the region's ground over `h` by its blend weight (rolling ground at about the highlands'
## height, so it carries on into them), then adds its massifs and aprons or its lava lobes at full
## height from half weight inward.
func _region_height(region: Dictionary, p: Vector2, h: float, bumps: float, land: float, r: float) -> float:
	var weight := _region_weight(region, p, r)
	if weight <= 0.0:
		return h
	var cfg: Dictionary = region["cfg"]
	var ground := float(cfg["cap_height"]) + float(cfg["cap_swell"]) * land + bumps * float(cfg["cap_relief"])
	var relief_h := _flow_at(region, p).x if region["plains"] else _ice_height(region, p)
	return lerpf(h, ground, weight) + relief_h * minf(weight * 2.0, 1.0)


## Lava sheets at `p` on a plains region: x their height over the region's ground (`flow_layers`
## sheets of `front_height`, stacked along the contours of two overlapping warped noise fields so
## the lobes overlap and every edge is a lobate flow front), y how deep `p` sits in the hollow at a
## front's foot (0..1), z 1 on a front's face.
func _flow_at(region: Dictionary, p: Vector2) -> Vector3:
	var plains: Dictionary = region["ice"]
	var f: float = plains["lobe_frequency"]
	var warp: float = plains["lobe_warp"]
	var q := p + warp * Vector2(_noise.get_noise_2d(p.x * f * 2.3 - 51.0, p.y * f * 2.3 + 17.0),
		_noise.get_noise_2d(p.x * f * 2.3 + 29.0, p.y * f * 2.3 - 83.0))
	var sheet := _noise.get_noise_2d(q.x * f + 113.0, q.y * f - 71.0)
	var over := _noise.get_noise_2d(q.x * f * 1.7 - 211.0, q.y * f * 1.7 + 47.0) + float(plains["lobe_overlap"]) - 1.0
	var level := (maxf(sheet, over) * 0.5 + 0.5) * int(plains["flow_layers"])
	var t := level - floorf(level)
	var front: float = plains["front_width"]
	var half_hollow := float(plains["hollow_width"]) * 0.5
	var hollow := 1.0 - smoothstep(0.0, half_hollow, absf(t - (1.0 - front - half_hollow)))
	var h := float(plains["front_height"]) * (floorf(level) + smoothstep(1.0 - front, 1.0, t)) - float(plains["hollow_depth"]) * hollow
	return Vector3(h, hollow, 1.0 if t > 1.0 - front else 0.0)


## Where `p` sits among the region's massifs: x is its apron coordinate (0 at a massif's foot, 1 at
## the apron's scarp edge, the edge warped by noise at two scales so the aprons are lobate and uneven;
## the nearest apron wins), y the smallest massif outline metric (under 1 inside a massif's
## footprint), z the tallest massif's height there.
func _apron_at(region: Dictionary, p: Vector2) -> Vector3:
	var ice: Dictionary = region["ice"]
	var s := INF
	var e_min := INF
	var top := 0.0
	var reach: float = ice["apron_reach"]
	var cull := _scarp_end(ice) * reach + float(ice["apron_warp"]) + float(ice["apron_sprawl"])
	for cliff: Dictionary in ice["cliffs"]:
		var at := Vector2(cliff["x"], cliff["z"])
		var foot := (float(cliff["length"]) + float(cliff["width"])) * 0.25
		var axis := Vector2.from_angle(deg_to_rad(float(cliff["angle"])))
		var local := p - at
		var bare := Vector2(local.dot(axis) / (float(cliff["length"]) * 0.5), axis.cross(local) / (float(cliff["width"]) * 0.5)).length()
		if (bare - 1.0) * foot > cull:
			continue
		var m := _massif_metric(ice, p, cliff)
		e_min = minf(e_min, m.x)
		var near := (m.x - 1.0) * foot + float(ice["apron_warp"]) * _noise.get_noise_2d(p.x * 0.05 + at.x, p.y * 0.05 + at.y)
		if (near - float(ice["apron_sprawl"])) / reach < minf(s, _scarp_end(ice)):
			near += float(ice["apron_sprawl"]) * _noise.get_noise_2d(p.x * 0.016 - at.y, p.y * 0.016 + at.x)
		s = minf(s, near / reach)
		if m.x < 1.0:
			top = maxf(top, _massif_height(ice, p, cliff, m))
	return Vector3(clampf(s, 0.0, 100.0), e_min, top)


## Apron coordinate where the scarp face meets the region's ground.
func _scarp_end(ice: Dictionary) -> float:
	return 1.0 + float(ice["scarp_width"]) / float(ice["apron_reach"])


## Height the region adds over its ground: debris aprons falling gently from each massif's foot with
## flow ridges following its outline, the low scarp at each apron's edge, and the massifs themselves.
func _ice_height(region: Dictionary, p: Vector2) -> float:
	var ice: Dictionary = region["ice"]
	var at := _apron_at(region, p)
	var s := at.x
	var lip: float = ice["scarp_height"]
	var h := lip * (1.0 - smoothstep(1.0, _scarp_end(ice), s))
	if s < 1.0:
		h += (float(ice["apron_height"]) - lip) * pow(1.0 - s, 1.5)
		h += float(ice["flow_height"]) * (0.5 - 0.5 * cos(s * int(ice["flow_count"]) * TAU))
	return h + at.z


## Outline metric of `p` against a massif: x is 1 on its noise-broken footprint edge (an ellipse
## `length` long along the `angle` axis and `width` wide, shrunk in places by `outline_noise`, so it
## never reaches past `length` / 2), y and z its coordinates along and across the axis (1 at the
## ellipse edge).
func _massif_metric(ice: Dictionary, p: Vector2, cliff: Dictionary) -> Vector3:
	var at := Vector2(cliff["x"], cliff["z"])
	var axis := Vector2.from_angle(deg_to_rad(float(cliff["angle"])))
	var local := p - at
	var u := local.dot(axis) / (float(cliff["length"]) * 0.5)
	var v := axis.cross(local) / (float(cliff["width"]) * 0.5)
	var f: float = ice["outline_frequency"]
	var ragged := float(ice["outline_noise"]) * (0.5 + 0.5 * _noise.get_noise_2d(p.x * f + at.x, p.y * f - at.y))
	return Vector3(Vector2(u, v).length() + ragged, u, v)


## A massif's height at `p` (`m` its outline metric there) by `shape`: a `knob` between a cone and a
## dome by `roundness`, a `ridge` with a long crest dipping towards its ends, or a flat-topped `mesa`
## whose edge softens with `roundness`; `skew` steepens one flank and fills out the other, and noise
## knobs break up its slopes.
func _massif_height(ice: Dictionary, p: Vector2, cliff: Dictionary, m: Vector3) -> float:
	var t := clampf(1.0 - m.x, 0.0, 1.0)
	var roundness: float = cliff["roundness"]
	var knob_frequency: float = ice["knob_frequency"]
	var knobs := _noise.get_noise_2d(p.x * knob_frequency + float(cliff["x"]), p.y * knob_frequency - float(cliff["z"]))
	var rise: float
	match String(cliff["shape"]):
		"mesa":
			rise = smoothstep(0.0, lerpf(0.12, 0.4, roundness), t)
			knobs *= 0.25
		"ridge":
			var crest := clampf(1.0 - sqrt(m.z * m.z + pow(absf(m.y), 4.0)), 0.0, 1.0)
			rise = lerpf(crest, 1.0 - (1.0 - crest) * (1.0 - crest), roundness) \
				* smoothstep(0.0, 0.2, t) * (1.0 - 0.3 * m.y * m.y)
		_:
			rise = lerpf(t, sqrt(1.0 - (1.0 - t) * (1.0 - t)), roundness)
	rise = pow(rise, clampf(1.0 + float(cliff["skew"]) * m.z, 0.35, 2.0))
	return float(cliff["height"]) * rise * (1.0 + float(ice["knob_height"]) * knobs)


## The mesa's height at (x, z): a wall broken into buttresses and alcoves over a slope of its own rubble, and the ramp up
## its south side.
func _mesa_height(x: float, z: float) -> float:
	var lx := x - float(_mesa["x"])
	var lz := z - float(_mesa["z"])
	var r: float = _mesa["radius"]
	var top: float = _mesa["height"]
	var hw: float = _mesa["ramp_half_width"]
	var ragged: float = _mesa["ragged"]
	var reach: float = _mesa["rubble_reach"]
	var away := Vector2(lx, lz).length()
	var m := 0.0
	if away < r + ragged + reach:
		# The outline depends on the direction alone, so the wall never folds over itself: 1 on a buttress's nose, 0 deep in
		# an alcove, with smaller ribs between. It stands whole where the ramp meets it.
		var way := atan2(lz, lx)
		var nose := 1.0 - absf(sin(MESA_NOSES * 0.5 * way + 1.5 * sin(way + 0.6) + 0.6 * sin(3.0 * way + 2.2)))
		nose *= 0.70 + 0.30 * sin(2.0 * way + 0.4)
		var ribs := 0.2 * sin(9.0 * way + 2.0) + 0.1 * sin(17.0 * way)
		var broken := smoothstep(hw, hw + RAMP_CLEAR, absf(lx)) if lz > 0.0 else 1.0
		var wall := away - r - ragged * broken * (0.75 * nose - 0.35 + ribs)
		m = top * (1.0 - smoothstep(-1.2, 1.3, wall))
		if wall < reach:
			# More rubble has come down in the alcoves.
			var heap := float(_mesa["rubble"]) * (1.15 - 0.5 * nose)
			m = maxf(m, heap * pow(clampf(1.0 - wall / reach, 0.0, 1.0), 1.4))
	if lz > 0.0 and absf(lx) < hw + 0.6:
		var slope := 1.0 - clampf((lz - r + 1.0) / float(_mesa["ramp_length"]), 0.0, 1.0)
		m = maxf(m, top * slope * (1.0 - smoothstep(hw - 0.9, hw + 0.6, absf(lx))))
	return m


## A face's colour (alpha 1 - frost) and hollow depth, as [Color, float]: the crater's rust and ochre
## under low-frequency umber and dust patches (milder past the rim by `macro_outside`), the basin, pad and cliffs, a region's look where one
## applies, then the surface pass (`_finish_color`; `relief` is how far the face sits below the ground
## round it, in metres).
func _face_color(p: Vector3, up: float, relief: float) -> Array:
	var tint := _color_noise.get_noise_2d(p.x * 0.35, p.z * 0.35) * 0.5 + 0.5
	var coarse := _color_noise.get_noise_2d(p.x * 0.03, p.z * 0.03) * 0.5 + 0.5
	var c := COLOR_OCHRE.lerp(COLOR_RUST, clampf(coarse * 0.9 + tint * 0.3 - 0.15, 0.0, 1.0))
	c = c.lightened(tint * 0.08 - 0.04)
	var mf: float = _surface["macro_frequency"]
	var amount := float(_surface["macro_amount"]) * lerpf(1.0, float(_surface["macro_outside"]),
		smoothstep(_rim_end, _rim_end + float(_highlands["fall"]), Vector2(p.x, p.z).length()))
	var macro := _color_noise.get_noise_2d(p.x * mf + 41.0, p.z * mf - 23.0)
	c = c.lerp(_surface_umber, amount * maxf(macro, 0.0)).lerp(_surface_dust, amount * maxf(-macro, 0.0))
	var bd := Vector2(p.x - float(_basin["x"]), p.z - float(_basin["z"])).length()
	c = c.lerp(COLOR_BASIN, 0.6 * (1.0 - smoothstep(6.0, float(_basin["radius"]) * 0.8, bd)))
	c = c.lerp(COLOR_PAD, 1.0 - smoothstep(_pad_radius - 2.0, _pad_radius + 4.0, Vector2(p.x, p.z).length()))
	c = c.lerp(COLOR_CLIFF, 1.0 - smoothstep(0.55, 0.85, up))
	var crack := _polygon_noise.get_noise_2d(p.x, p.z) * 0.5 + 0.5
	var width := float(_polygons["width"])
	c = c.lerp(_surface_umber, float(_polygons["strength"]) * (1.0 - smoothstep(width * 0.5, width, crack)))
	var trough := 1.0 - smoothstep(0.0, float(_polygons["trough_width"]), _cell_edge_distance(p.x, p.z))
	var marks := _ice_marks_at(p.x, p.z)
	c = c.lerp(_surface_dust, 0.5 * float(_polygons["trough_strength"]) * (1.0 - trough) * marks)
	c = c.lerp(_surface_umber.darkened(0.25), float(_polygons["trough_strength"]) * trough * marks)
	var sunk := _scallop_at(p.x, p.z) / float(_scallops["depth"])
	c = c.lerp(_surface_umber, float(_scallops["floor_shade"]) * sunk)
	var scarp := 4.0 * sunk * (1.0 - sunk) * (1.0 - smoothstep(0.97, 0.995, up))
	var bed := sin(p.y / float(_scallops["layer_height"]) * TAU) * 0.5 + 0.5
	c = c.lerp(_surface_dust.lerp(_surface_umber, bed), float(_scallops["layer_strength"]) * scarp)
	var flat := Vector2(p.x, p.z)
	var r := flat.length()
	var hollow := 0.0
	if r > _rim_end:
		for region in _regions:
			var cfg: Dictionary = region["cfg"]
			if flat.distance_to(region["cap"]) >= float(cfg["cap_radius"]) + float(cfg["cap_blend"]) + float(cfg["cap_warp"]):
				continue
			var weight := _region_weight(region, flat, r)
			if weight > 0.0:
				var on_cap := clampf(weight + float(cfg["cap_dither"]) * (coarse - 0.5) * 4.0 * weight * (1.0 - weight), 0.0, 1.0)
				if region["plains"]:
					var flow := _flow_at(region, flat)
					hollow = flow.y * weight
					c = _plains_color(region, flat, flow, c, tint, coarse, on_cap)
				else:
					c = _region_color(region, flat, c, tint, coarse, up, on_cap)
				break
	return [_finish_color(c, p, up, relief), hollow]


## The surface pass over the face colour `c`: lighter dust settled on flat ground and in hollows,
## steep faces darkened, and a small shade jitter from point to point.
## Alpha (1 - frost) is kept.
func _finish_color(c: Color, p: Vector3, up: float, relief: float) -> Color:
	var flat := smoothstep(float(_surface["flat_up"]), 1.0, up)
	var settled := clampf(flat * float(_surface["flat_dust"]) + maxf(relief, 0.0) * float(_surface["hollow_dust"]),
		0.0, float(_surface["dust_max"]))
	var out := c.lerp(_surface_dust, settled)
	out = out.darkened(float(_surface["steep_dark"]) * (1.0 - smoothstep(float(_surface["steep_from"]), float(_surface["steep_to"]), up)))
	var jitter := float(_surface["jitter"]) * (fposmod(sin(p.x * 12.9898 + p.z * 78.233) * 43758.5453, 1.0) * 2.0 - 1.0)
	out = out.lightened(jitter) if jitter > 0.0 else out.darkened(-jitter)
	out.a = c.a
	return out


## The region's look over the crater colour `c`: dust and flow furrows on the aprons, its rock on the
## massifs and steep faces, and the ice band at each scarp, broken into segments where noise falls
## under `band_gaps` (marked in alpha, see `ICE_SOFT`; the shader gives it its colour).
func _region_color(region: Dictionary, flat: Vector2, c: Color, tint: float, coarse: float, up: float, on_cap: float) -> Color:
	var ice: Dictionary = region["ice"]
	var colors: Dictionary[String, Color] = region["colors"]
	var at := _apron_at(region, flat)
	var s := at.x
	var ridge := 0.5 - 0.5 * cos(s * int(ice["flow_count"]) * TAU)
	var look: Color = colors["furrow"].lerp(colors["dust"], ridge if s < 1.0 else 0.75 + 0.25 * coarse)
	look = look.lightened(tint * 0.06 - 0.03)
	var steep := 1.0 - smoothstep(0.55, 0.85, up)
	var gap := _color_noise.get_noise_2d(flat.x * 0.07 + 17.0, flat.y * 0.07 - 5.0) * 0.5 + 0.5
	var inside := minf(s - 1.0 + float(ice["ice_band"]) * (0.5 + tint), _scarp_end(ice) - s) * float(ice["apron_reach"])
	inside = minf(inside, (gap - float(ice["band_gaps"])) * ICE_GAP_SPAN)
	var band := clampf(0.5 + 0.5 * inside / ICE_SOFT, 0.0, 1.0) if at.y > 1.0 else 0.0
	var massif := 1.0 - smoothstep(0.9, 1.1, at.y)
	var rock: Color = colors["rock"].lerp(colors["rock_light"], clampf(coarse * 1.4 - 0.2 + tint * 0.3, 0.0, 1.0))
	look = look.lerp(rock, maxf(massif, steep if inside < 0.0 else 0.0))
	return Color(c.lerp(look, on_cap), 1.0 - band * on_cap)


## A plains region's look over the crater colour `c`: dark basalt, grey-brown to bluish-black, darker
## on the flow-front faces, under thin ochre dust drifts streaked by the wind that gather in the hollows
## (`flow` is `_flow_at` there).
func _plains_color(region: Dictionary, flat: Vector2, flow: Vector3, c: Color, tint: float, coarse: float, on_cap: float) -> Color:
	var plains: Dictionary = region["ice"]
	var colors: Dictionary[String, Color] = region["colors"]
	var look: Color = colors["basalt"].lerp(colors["basalt_light"], clampf(coarse * 1.2 - 0.1, 0.0, 1.0))
	look = look.lerp(colors["basalt_blue"], clampf(tint * 1.4 - 0.5, 0.0, 1.0))
	look = look.lerp(colors["front"], flow.z)
	var df: float = plains["dust_frequency"]
	var drift := _color_noise.get_noise_2d(flat.x * df, flat.y * df * float(plains["dust_stretch"])) * 0.5 + 0.5
	var threshold: float = plains["dust_threshold"]
	var dust := smoothstep(threshold, threshold + 0.08, drift + flow.y * float(plains["hollow_dust"]))
	look = look.lerp(colors["dust"], dust * float(plains["dust_amount"]) * (1.0 - flow.z))
	look = look.lightened(tint * 0.05 - 0.025)
	return Color(c.lerp(look, on_cap), 1.0)
