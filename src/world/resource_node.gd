class_name ResourceNode
extends Deposit
## A large glacier-ice node in a mountain region (Erebus or Phlegra Montes): a glowing blue ice exposure breaking out of a debris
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


## A low dust mound (the apron lip) with a curved wall of tilted, glowing ice slabs breaking out
## of its back half, each banded with darker layers and capped by a dust crust, and loose ice
## blocks fallen in front of the face.
func _build_scarp(cfg: Dictionary, rng: RandomNumberGenerator) -> void:
	var radius := float(cfg["dome_radius"])
	var height := float(cfg["dome_height"])
	var sink := float(cfg["sink"])
	var glow := float(cfg["glow"])
	var dust := Color(cfg["apron_color"])
	_add_mesh(_jagged(_slab(radius, radius * 0.7, height * 0.5, 9), rng, radius * 0.05), dust, 0.0,
		Vector3.UP * (height * 0.25 - sink), Vector3.ZERO, 0.95)
	var slabs := 5
	for i in slabs:
		var angle := ((i + 0.5) / slabs - 0.5) * PI * 0.9 + rng.randf_range(-0.08, 0.08)
		var slab := BoxMesh.new()
		slab.size = Vector3(radius * rng.randf_range(0.4, 0.55), height * rng.randf_range(0.8, 1.25), radius * rng.randf_range(0.3, 0.42))
		var at := Vector3(sin(angle), 0.0, -cos(angle)) * radius * 0.42 + Vector3.UP * (slab.size.y * 0.5 - sink + height * 0.2)
		var tilt := Vector3(-rng.randf_range(0.05, 0.25), -angle, rng.randf_range(-0.12, 0.12))
		_add_mesh(_jagged(slab, rng, radius * 0.03), color.lerp(Color.WHITE, rng.randf_range(0.05, 0.3)),
			glow * rng.randf_range(0.7, 1.0), at, tilt, 0.2)
		for band in [-0.2, 0.15]:
			var layer := BoxMesh.new()
			layer.size = Vector3(slab.size.x * 1.04, slab.size.y * rng.randf_range(0.05, 0.09), slab.size.z * 1.04)
			_add_mesh(layer, color.darkened(0.35), glow * 0.35, _on_part(at, tilt, Vector3.UP * slab.size.y * band), tilt, 0.4)
		var crust := BoxMesh.new()
		crust.size = Vector3(slab.size.x * 1.12, height * 0.09, slab.size.z * 1.2)
		_add_mesh(_jagged(crust, rng, radius * 0.02), dust.darkened(0.25), 0.0,
			_on_part(at, tilt, Vector3.UP * slab.size.y * 0.5), tilt, 0.95)
	for i in int(cfg["shards"]):
		var block := BoxMesh.new()
		var size := rng.randf_range(0.35, 0.7)
		block.size = Vector3(size, size * rng.randf_range(0.6, 1.0), size * rng.randf_range(0.7, 1.1))
		var at := Vector2(rng.randf_range(-0.6, 0.6), rng.randf_range(0.05, 0.6)) * radius
		_add_mesh(_jagged(block, rng, size * 0.08), color.lerp(Color.WHITE, rng.randf_range(0.15, 0.4)), glow * 0.6,
			Vector3(at.x, height * 0.45 - sink + size * 0.3, at.y), Vector3(rng.randf() * 0.6, rng.randf() * TAU, rng.randf() * 0.6), 0.2)
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = cfg["light_energy"]
	light.omni_range = cfg["light_range"]
	light.position = Vector3(0.0, height + 0.5, radius * 0.3)
	add_child(light)
