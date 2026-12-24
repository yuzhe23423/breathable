class_name SiteWorld
extends Node3D
## One landing site's world: terrain, deposits, the pod or wreck, sky and sun, base pieces, machines, storage and
## the per-site systems that run them. Only the current site's SiteWorld is in the scene tree; `SiteManager`
## detaches the others with `remove_child` and keeps them in memory, so a site is found exactly as it was left.
## A detached SiteWorld does not process, take input or answer group queries.
##
## Usage:
##   var site := SiteWorld.new()
##   site.site_id = "testflat"
##   site.build(preset, tuning)   # a preset site; home is filled in by the crater root instead
##   add_child(site)

## The `travel.sites` id (or `travel.test_site.id`) this world belongs to.
var site_id: String = ""
## Gameplay generator for this site; seeded from its preset so each site's layout is fixed by its own seed.
var rng := RandomNumberGenerator.new()
## Look-only generator for this site.
var visual_rng := RandomNumberGenerator.new()
## How far (m) a loose boulder keeps off a deposit, and the offset from `visual_seed` that seeds the boulders.
const ROCK_CLEAR := 3.0
const ROCK_SEED_OFFSET := 7001
## How much ground (m) things claim from the loose stones: past the pod's wall, round a wreck and a deposit, and as a share
## of a machine's and a base piece's width.
const CLAIM_POD := 0.4
const CLAIM_WRECK := 3.4
const CLAIM_DEPOSIT := 1.1
const CLAIM_MACHINE := 0.62
const CLAIM_PIECE := 0.72
var terrain: Terrain
## How this site's local map sits in the world: flat (the same) unless it is wrapped onto the planet (ADR-0002).
var frame := SiteFrame.flat()
## The home drop pod, or null at a site without one.
var pod: DropPod
## The earlier unit's crashed pod at a preset site, or null (home and the debug flat site).
var wreck: Wreck
var env: Environment
## The node that shows `env`; on the planet, where every site is in the tree, only the current site keeps it in.
var world_env: WorldEnvironment
var sky_material: ShaderMaterial
var sun: DirectionalLight3D
var ground_material: ShaderMaterial
var water: MeshInstance3D
## The terraform look of this site's sky, sun, ground and water.
var look: WorldLook
var storm: DustStorm
var placement: Placement
var base: BasePieces
var power_grid: PowerGrid
var producers: Producers
var bioreactors: Bioreactors
var growables: Growables
var paint: TerrainPaint
var respawn: DepositRespawn
var late_respawn: DepositRespawn
## The deposit the HUD's first marker points at, or null.
var marker_target: Node3D
var marker_label: String = ""
## Resource nodes the HUD marks.
var node_targets: Array[Node3D] = []
## Placed machines and pads of this site (the player works on the current site's).
var machines: Machines
## Storage units of this site (pod locker, crates, station lockers, the hopper's hold).
var storage: Storage
## Ground point (x, z) where a hopper lands on a first visit.
var landing_zone: Vector2 = Vector2.ZERO
## Scenery growth settings handed to machine nodes built without a `Placement`.
var growth: Dictionary = {}
## Added to the planet terraform % for this site's look (negative at a cold site); preset `temperature_offset`.
var temperature_offset: float = 0.0
## Warmth drain multiplier here (preset `warmth_drain_mult`; 1 at home).
var warmth_mult: float = 1.0
## Solar output multiplier here (preset `solar_mult`; 1 at home).
var solar_mult: float = 1.0
## `travel.storm_modes` key of this site's storms (preset `storm`).
var storm_mode: String = "normal"
## `SiteManager.clock` time the player left this site, or -1 while it is current or its away time is settled.
var left_at: float = -1.0


## Builds a preset site under this node: a site with a `terrain` block (`travel.presets`) gets that `SiteTerrain`,
## its deposits scattered from its `deposits` areas (`SitePresets.scatter`), its climate (`SitePresets.climate_of`)
## and the HUD marker on its first `unique` deposit; the debug flat site gets flat ground of `radius`, its own copy of the template sky and sun,
## a terraform look, empty machines and storage, and `deposits` ({type: count}) scattered `deposit_min`..`deposit_max`
## metres around the landing zone from this site's own generator. Never touches the global random functions.
##
## Usage:
##   site.build({"seed": 44, "visual_seed": 45, "radius": 120.0, "landing": Vector2.ZERO, "ground_color": "b07a4c",
##       "deposits": {"ice": 3}, "deposit_min": 14.0, "deposit_max": 40.0, "world": ..., "deposit_types": ...,
##       "env": home_env, "sun": home_sun, "ground_shader": shader, "look": [terraform, light, day, storm],
##       "recipes": [...], "grid": 1.0, "storage": {...}, "materials": [...], "travel": {...}, "growth": {...}})
##
## `made_ahead` is the site's ground when `ground_of` made it ahead of time; null: made here.
func build(preset: Dictionary, made_ahead: SiteTerrain = null) -> void:
	rng.seed = int(preset["seed"])
	visual_rng.seed = int(preset["visual_seed"])
	landing_zone = preset["landing"]
	growth = preset["growth"]
	temperature_offset = float(preset.get("temperature_offset", 0.0))
	var climate := SitePresets.climate_of(preset)
	warmth_mult = climate["warmth_mult"]
	solar_mult = climate["solar_mult"]
	storm_mode = climate["storm"]
	ground_material = ShaderMaterial.new()
	ground_material.shader = preset["ground_shader"]
	var planet: Dictionary = preset.get("planet", {})
	if not planet.is_empty():
		# On the spherical Mars the planet's tiles draw this ground; the frame places everything on it.
		frame = planet["frame"]
		terrain = planet["terrain"]
		ground_material = planet["material"]
		# The draw that seeds the terrain's noise (`terrain_seed`), so deposits scatter as on the flat site.
		rng.randi()
	elif preset.has("terrain"):
		# The draw that seeds the ground (`ground_of`).
		rng.randi()
		terrain = made_ahead if made_ahead != null else ground_of(preset, site_id)
		Surfaces.dress_ground(ground_material)
		terrain.add_ground(self, ground_material)
	else:
		var radius := float(preset["radius"])
		terrain = FlatTerrain.new(preset["world"], radius)
		var plane := PlaneMesh.new()
		plane.size = Vector2.ONE * 2.0 * radius
		var ground_look := StandardMaterial3D.new()
		ground_look.albedo_color = Color(preset["ground_color"])
		var ground := MeshInstance3D.new()
		ground.mesh = plane
		ground.material_override = ground_look
		add_child(ground)
	env = (preset["env"] as Environment).duplicate(true)
	sky_material = env.sky.sky_material
	world_env = WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)
	if terrain is SiteTerrain and not frame.on_planet:
		var backdrop := SiteBackdrop.new()
		add_child(backdrop)
		backdrop.setup((terrain as SiteTerrain).backdrop, preset["terrain"])
	sun = (preset["sun"] as DirectionalLight3D).duplicate()
	add_child(sun)
	water = MeshInstance3D.new()
	water.visible = false
	add_child(water)
	frame.wrap(water)
	var look_cfg: Array = preset["look"]
	look = WorldLook.new()
	look.setup(look_cfg[0], look_cfg[1], look_cfg[2], look_cfg[3], env, sky_material, sun, ground_material, water)
	machines = Machines.new(preset["recipes"], float(preset["grid"]))
	storage = Storage.new(preset["storage"], preset["materials"])
	storage.use_hold(preset["travel"])
	machines.machine_added.connect(storage.on_machine_added)
	machines.machine_removed.connect(storage.on_machine_removed)
	if preset["deposits"] is Array:
		var taken: Array[Vector2] = []
		for spot: Dictionary in SitePresets.scatter(rng, preset["deposits"], landing_zone, float(preset["landing_clear"]),
				float(preset["deposit_spacing"]), float(preset["radius"]), int(preset["scatter_tries"])):
			var placed := _add_deposit(spot["type"], spot["at"], preset["deposit_types"][spot["type"]])
			taken.append(spot["at"])
			if marker_target == null and SitePresets.uniques_of(preset).has(spot["type"]):
				marker_target = placed
				marker_label = preset["deposit_types"][spot["type"]]["label"]
		_add_rocks(preset, taken)
		return
	for type: String in preset["deposits"]:
		for i in int(preset["deposits"][type]):
			var at := landing_zone + Vector2.from_angle(rng.randf() * TAU) \
				* rng.randf_range(float(preset["deposit_min"]), float(preset["deposit_max"]))
			_add_deposit(type, at, preset["deposit_types"][type])


## The ground of the preset site `id`, as `build` makes it from `preset`: the seed of its noise is the first draw of the
## site's generator.
static func ground_of(preset: Dictionary, id: String) -> SiteTerrain:
	var draws := RandomNumberGenerator.new()
	draws.seed = int(preset["seed"])
	var ground := SiteTerrain.new(preset["world"], preset["terrain"], preset["landing"], draws.randi())
	ground.id = id
	return ground


## Stands real stones where the ground's picture paints them (`StoneField`), kept off everything built or standing here.
## Call it once `terrain`, `machines` and `base` are set.
func stand_stones() -> void:
	var stones := StoneField.new()
	add_child(stones)
	stones.setup(terrain, frame, claimed_ground)
	var refresh := func(entry: Dictionary) -> void:
		stones.refresh(Vector2(entry["x"], entry["z"]), machines.size_of(entry["id"]))
	machines.machine_added.connect(refresh)
	machines.machine_removed.connect(refresh)
	var refresh_piece := func(entry: Dictionary) -> void:
		stones.refresh(Vector2(entry["x"], entry["z"]), base.grid)
	base.piece_added.connect(refresh_piece)
	base.piece_removed.connect(refresh_piece)


## The circles (x, z, radius) in or near `area` of this site's map that something stands on: the pod, the wreck, deposits,
## resource nodes, machines and base pieces.
func claimed_ground(area: Rect2) -> Array[Vector3]:
	var claims: Array[Vector3] = []
	for child in get_children():
		var reach := 0.0
		if child is DropPod:
			reach = (child as DropPod).get_radius() + CLAIM_POD
		elif child is Wreck:
			reach = CLAIM_WRECK
		elif child is Deposit or child is ResourceNode:
			reach = CLAIM_DEPOSIT
		if reach > 0.0:
			var at := SiteFrame.feet_of(child)
			claims.append(Vector3(at.x, at.y, reach))
	for entry: Dictionary in machines.list:
		claims.append(Vector3(entry["x"], entry["z"], machines.size_of(entry["id"]) * CLAIM_MACHINE))
	for entry: Dictionary in base.list:
		claims.append(Vector3(entry["x"], entry["z"], base.grid * CLAIM_PIECE))
	return claims.filter(func(c: Vector3) -> bool: return area.grow(c.z).has_point(Vector2(c.x, c.y)))


## Shows this site's sky and sun when `on` (it is the current site) and hides them otherwise, so with every site in the
## tree one environment and one sun hold.
func show_as_current(on: bool) -> void:
	if world_env != null and world_env.is_inside_tree() != on:
		if on:
			add_child(world_env)
		else:
			remove_child(world_env)
	if sun != null and not on:
		sun.visible = false


func _notification(what: int) -> void:
	# A site that is not current holds its environment node out of the tree (`show_as_current`); free it with the
	# site.
	if what == NOTIFICATION_PREDELETE and world_env != null and world_env.get_parent() == null:
		world_env.free()


## The nodes of `group` inside this site.
func in_group(group: StringName) -> Array[Node]:
	return get_tree().get_nodes_in_group(group).filter(func(node: Node) -> bool: return is_ancestor_of(node))


## The site `node` stands in (its nearest `SiteWorld` ancestor, or itself), or null.
static func of(node: Node) -> SiteWorld:
	var at := node
	while at != null and not at is SiteWorld:
		at = at.get_parent()
	return at as SiteWorld


## The nodes of `group` in `site`, or in the whole tree of `scope` when `site` is null (a node in no site).
static func group_in(site: SiteWorld, scope: Node, group: StringName) -> Array[Node]:
	return site.in_group(group) if site != null else scope.get_tree().get_nodes_in_group(group)


## The noise seed `build` gives a preset site's `SiteTerrain`: the first draw of the site's generator seeded with
## `preset_seed` (`build` draws it from `rng` itself, then goes on to scatter the deposits from the same generator).
## Tests and tools use this to look at the ground exactly as the game builds it.
static func terrain_seed(preset_seed: int) -> int:
	var gen := RandomNumberGenerator.new()
	gen.seed = preset_seed
	return gen.randi()


## Strews the site's loose boulders (its terrain block's optional `boulders`) over the ground, keeping
## `ROCK_CLEAR` m off every deposit in `taken`; their own generator comes from `visual_seed`, so the deposits'
## places and looks never change.
func _add_rocks(preset: Dictionary, taken: Array[Vector2]) -> void:
	if not (terrain is SiteTerrain and preset["terrain"].has("boulders")):
		return
	var spots: Array[Vector4] = []
	for s in (terrain as SiteTerrain).boulder_spots(int(preset["visual_seed"]) + ROCK_SEED_OFFSET):
		if taken.all(func(at: Vector2) -> bool: return at.distance_to(Vector2(s.x, s.y)) >= ROCK_CLEAR):
			spots.append(s)
	var rocks := SiteRocks.new()
	add_child(rocks)
	rocks.setup(spots, terrain, preset["terrain"]["boulders"], int(preset["visual_seed"]) + ROCK_SEED_OFFSET + 1, frame)


func _add_deposit(type: String, at: Vector2, cfg: Dictionary) -> Deposit:
	var deposit := Deposit.new()
	deposit.position = Vector3(at.x, terrain.height_at(at.x, at.y), at.y)
	add_child(deposit)
	deposit.setup(type, cfg, visual_rng)
	frame.wrap(deposit)
	return deposit


## Adds the node of placed machine `entry` (already in `machines.list`): through `placement` when the site has
## one, else directly under this node.
func show_machine(entry: Dictionary) -> void:
	if placement != null:
		placement.add_machine_node(entry)
		return
	var machine := Machine.new()
	add_child(machine)
	var footing := BakedMachines.footing(entry["id"], Vector2(entry["x"], entry["z"]), terrain)
	machine.setup(entry, footing.x, growth, 0.0, footing.y)
	frame.wrap(machine)


## Frees the node of machine `entry`, wherever `show_machine` or `Placement` put it.
func hide_machine(entry: Dictionary) -> void:
	var holders: Array[Node] = [self]
	if placement != null:
		holders.append(placement)
	for holder in holders:
		for child: Node in holder.get_children():
			if child is Machine and is_same(child.entry, entry):
				holder.remove_child(child)
				child.queue_free()
