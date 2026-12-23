class_name ResourceNode
extends Deposit
## A large glacier-ice node in a mountain region (Erebus or Phlegra Montes): layered blue ice breaking out of a debris
## apron (a broken scarp face) that never runs out. Mined
## by hand it frees one unit per `seconds_per_unit` of held mining. It is a `Deposit` (so the
## mining ray, body collision and respawn spacing treat it like one) and is also in the
## `resource_nodes` group, where machines that must stand on a node (the Sabatier plant) find it.
##
## Implements: design/gdd/expansion.md (Core Rules 4 and 9).

## Keys the `deposits.nodes` tuning block must hold.
const KEYS := ["type", "label", "counts", "seconds_per_unit", "place_radius", "min_spacing", "clearance", "tries",
	"dome_radius", "dome_height", "sink", "pick_radius", "collide_radius", "center_height", "color", "apron_color", "glow",
	"light_energy", "light_range", "shards", "captions"]
const GROUND_SAMPLES := 8
## The ice wall is this many blocks, in the boulder shapes that are stacks of beds.
const SLABS := 6
const BEDDED: Array[int] = [2, 5]
## The dust heap's mesh, rings by sides.
const HEAP_RINGS := 10
const HEAP_SIDES := 30
## The tuning `glow` was set for unlit ice; sunlit ice needs this share of it.
const GLOW_SHARE := 0.06

## True once a machine stands on this node; the placement that puts it there sets it.
var occupied: bool = false
## Footprint radius of the dome on the ground.
var dome_radius: float

var _seconds_per_unit: float
var _progress: float = 0.0


## Every node in the site `scope` stands in (`SiteWorld.of`), or in the whole tree when it stands in none.
static func all_in(scope: Node) -> Array[ResourceNode]:
	var nodes: Array[ResourceNode] = []
	for node in SiteWorld.group_in(SiteWorld.of(scope), scope, &"resource_nodes"):
		nodes.append(node as ResourceNode)
	return nodes


## The node of `scope`'s site (`all_in`) whose centre is nearest `at` (ground x, z) and within `within` metres, or
## null. With `free_only`, occupied nodes are skipped.
static func nearest(scope: Node, at: Vector2, within: float, free_only: bool = false) -> ResourceNode:
	var best: ResourceNode = null
	var best_distance := within
	for node in all_in(scope):
		if free_only and node.occupied:
			continue
		var distance := SiteFrame.feet_of(node).distance_to(at)
		if distance <= best_distance:
			best = node
			best_distance = distance
	return best


## Up to `count` node spots in `region` (a `world.regions` entry), drawn from the gameplay generator
## `rng`: uniform in a disc of `place_radius` round the region centre, `min_spacing` apart, and
## `clearance` beyond each dome's edge from every massif, every deposit area in the region and its
## pass mouth. A node that finds no spot in `tries` draws is left out.
static func pick_spots(cfg: Dictionary, region: Dictionary, count: int, areas: Array, rng: RandomNumberGenerator) -> Array[Vector2]:
	var cap := Vector2(region["cap_x"], region["cap_z"])
	var reach := float(cfg["dome_radius"]) + float(cfg["clearance"])
	var keep_out: Array[Vector3] = []
	for cliff: Dictionary in region["ice"]["cliffs"]:
		keep_out.append(Vector3(cliff["x"], cliff["z"], float(cliff["length"]) * 0.5 + reach))
	for area: Dictionary in areas:
		if Vector2(area["x"], area["z"]).distance_to(cap) <= float(region["cap_radius"]):
			keep_out.append(Vector3(area["x"], area["z"], float(area["radius"]) + reach))
	var mouth := cap.normalized() * float(region["pass_end"])
	keep_out.append(Vector3(mouth.x, mouth.y, float(region["pass_half_width"]) + reach))
	var spots: Array[Vector2] = []
	for n in count:
		for i in int(cfg["tries"]):
			var spot := cap + Vector2.from_angle(rng.randf() * TAU) * float(cfg["place_radius"]) * sqrt(rng.randf())
			if _is_clear(spot, keep_out, spots, float(cfg["min_spacing"])):
				spots.append(spot)
				break
	return spots


## Lowest ground under the dome's rim and centre, so the dome never floats on a slope.
static func ground_height(terrain: Terrain, at: Vector2, radius: float) -> float:
	var low := terrain.height_at(at.x, at.y)
	for i in GROUND_SAMPLES:
		var rim := at + Vector2.from_angle(TAU * i / GROUND_SAMPLES) * radius
		low = minf(low, terrain.height_at(rim.x, rim.y))
	return low


static func _is_clear(spot: Vector2, keep_out: Array[Vector3], spots: Array[Vector2], spacing: float) -> bool:
	for zone in keep_out:
		if spot.distance_to(Vector2(zone.x, zone.y)) < zone.z:
			return false
	for other in spots:
		if spot.distance_to(other) < spacing:
			return false
	return true


## Configures the node from the `deposits.nodes` block and its material's `deposits.types` entry,
## and builds the dome. `visual_rng` only shapes the look.
func setup_node(cfg: Dictionary, type_cfg: Dictionary, visual_rng: RandomNumberGenerator) -> void:
	type = cfg["type"]
	units = int(type_cfg["units"])
	_max_units = units
	pick_radius = cfg["pick_radius"]
	collide_radius = cfg["collide_radius"]
	_center_height = cfg["center_height"]
	color = Color(cfg["color"])
	dome_radius = cfg["dome_radius"]
	_seconds_per_unit = cfg["seconds_per_unit"]
	add_to_group(&"deposits")
	add_to_group(&"resource_nodes")
	add_child(_body)
	_build_scarp(cfg, visual_rng)
	rotation.y = visual_rng.randf() * TAU


## Banks `seconds` of mining; frees a unit each time the bank reaches `seconds_per_unit`. Progress
## stays on the node between strokes, so stopping and coming back loses nothing.
func strike(seconds: float) -> bool:
	_progress += seconds
	if _progress < _seconds_per_unit:
		return false
	_progress -= _seconds_per_unit
	_body.scale = Vector3.ONE * (1.0 + (PUNCH_SCALE - 1.0) * 0.4)
	create_tween().tween_property(_body, "scale", Vector3.ONE, PUNCH_TIME)
	return true


## A node never runs out.
func chip() -> bool:
	return false


## A low heap of fallen dust (the apron lip) with a curved wall of old ice breaking out of its back half: tilted, layered
## blocks, dusty on top, darker where dust froze into the ice, and loose blocks fallen in front of the face.
func _build_scarp(cfg: Dictionary, rng: RandomNumberGenerator) -> void:
	var radius := float(cfg["dome_radius"])
	var height := float(cfg["dome_height"])
	var sink := float(cfg["sink"])
	var dust := Color(cfg["apron_color"])
	var soil := Surfaces.mineral({&"tint": dust, &"rough": 0.95, &"dust": 1.0, &"tile": 1.6})
	_add_block(_heap(radius, height * 0.62, rng), soil, Transform3D(Basis(), Vector3.DOWN * sink))
	for i in SLABS:
		var angle := ((i + 0.5) / SLABS - 0.5) * PI * 0.9 + rng.randf_range(-0.08, 0.08)
		var size := Vector3(radius * rng.randf_range(0.5, 0.7), height * rng.randf_range(0.95, 1.4), radius * rng.randf_range(0.36, 0.5))
		var at := Vector3(sin(angle), 0.0, -cos(angle)) * radius * 0.42 + Vector3.UP * (size.y * 0.42 - sink + height * 0.2)
		var lean := Basis.from_euler(Vector3(-rng.randf_range(0.05, 0.25), -angle, rng.randf_range(-0.12, 0.12)))
		_add_block(RockShapes.shape(RockShapes.Size.BOULDER, BEDDED[i % BEDDED.size()]),
			_ice(color.lerp(Color.WHITE, rng.randf_range(0.05, 0.3)), float(cfg["glow"]), 0.55),
			Transform3D(lean * Basis.from_scale(size), at))
		# The next bed down, dirtier, shows under the first.
		_add_block(RockShapes.shape(RockShapes.Size.BOULDER, BEDDED[(i + 1) % BEDDED.size()]), _ice(color.darkened(0.4).lerp(dust, 0.45), 0.0, 0.8),
			Transform3D(lean * Basis(Vector3.UP, 0.5) * Basis.from_scale(size * Vector3(1.1, 0.45, 1.15)), at + Vector3.DOWN * size.y * 0.32))
	for i in int(cfg["shards"]) * 2:
		var big := rng.randf()
		var size := lerpf(0.2, 0.75, big * big)
		var at := Vector2(rng.randf_range(-0.75, 0.75), rng.randf_range(0.0, 0.8)) * radius
		var turn := Basis.from_euler(Vector3(rng.randf() * 0.6, rng.randf() * TAU, rng.randf() * 0.6))
		_add_block(RockShapes.shape(RockShapes.Size.ROCK, i), _ice(color.lerp(Color.WHITE, rng.randf_range(0.15, 0.4)), float(cfg["glow"]), 0.4),
			Transform3D(turn * Basis.from_scale(Vector3(size, size * rng.randf_range(0.6, 0.9), size * rng.randf_range(0.7, 1.1))),
			Vector3(at.x, _heap_height(at.length() / radius) * height * 0.62 - sink + size * 0.22, at.y)))
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = cfg["light_energy"]
	light.omni_range = cfg["light_range"]
	light.position = Vector3(0.0, height + 0.5, radius * 0.3)
	add_child(light)


# Old ice of colour `tint`: light sinks into it, `dirt` says how much dust lies on it.
func _ice(tint: Color, glow: float, dirt: float) -> ShaderMaterial:
	return Surfaces.mineral({&"tint": tint, &"rough": 0.3, &"grain": 0.45, &"through": 0.5, &"glow": glow * GLOW_SHARE,
		&"dust": dirt, &"tile": 1.8})


func _add_block(mesh: Mesh, material: Material, place: Transform3D) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.transform = place
	_body.add_child(node)


# How high the heap stands at `out` (0 its middle, 1 its rim), as a share of its height.
func _heap_height(out: float) -> float:
	return 0.5 + 0.5 * cos(PI * clampf(out, 0.0, 1.0))


# A heap of dust `radius` metres to its rim and `height` high, its slopes uneven; its rim dips under the ground.
func _heap(radius: float, height: float, rng: RandomNumberGenerator) -> ArrayMesh:
	var noise := FastNoiseLite.new()
	noise.seed = rng.randi()
	noise.frequency = 0.55
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring in HEAP_RINGS + 1:
		for side in HEAP_SIDES + 1:
			var out := float(ring) / HEAP_RINGS
			var way := Vector2.from_angle(TAU * side / HEAP_SIDES) * radius * out
			var uneven := noise.get_noise_2dv(way)
			var at := way * (1.0 + uneven * 0.2 * out)
			tool.set_color(Color.WHITE)
			tool.add_vertex(Vector3(at.x, height * _heap_height(out) * (1.0 + uneven * 0.35) - 0.25 * out * out, at.y))
	for ring in HEAP_RINGS:
		for side in HEAP_SIDES:
			var a := ring * (HEAP_SIDES + 1) + side
			var b := a + HEAP_SIDES + 1
			for corner: int in [a, b, a + 1, a + 1, b, b + 1]:
				tool.add_index(corner)
	tool.generate_normals()
	return tool.commit()
