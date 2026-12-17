extends GdUnitTestSuite
## Story 044: SiteManager keeps home's SiteWorld as the same detached node across a round trip and carries the
## hopper (tank fuel and cargo hold) to the landing spot.

const TUNING_PATH := "res://src/data/tuning.json"
const FLAT_RADIUS := 120.0
const HOLD_IRON := 6
const TANK_FUEL := 25

var _tuning: Dictionary


func before_test() -> void:
	_tuning = JSON.parse_string(FileAccess.get_file_as_string(TUNING_PATH))


func _site(id: String) -> SiteWorld:
	var site: SiteWorld = auto_free(SiteWorld.new())
	site.site_id = id
	site.terrain = FlatTerrain.new(_tuning["world"], FLAT_RADIUS)
	site.machines = Machines.new(_tuning["recipes"]["list"], float(_tuning["placement"]["grid"]))
	var materials: Array = _tuning["deposits"]["types"].keys() + _tuning["items"].keys()
	site.storage = Storage.new(_tuning["storage"], materials)
	site.storage.use_hold(_tuning["travel"])
	site.machines.machine_added.connect(site.storage.on_machine_added)
	site.machines.machine_removed.connect(site.storage.on_machine_removed)
	return site


func _world() -> Array:
	var root: Node3D = auto_free(Node3D.new())
	add_child(root)
	var home := _site("arcadia")
	root.add_child(home)
	var marker := Node3D.new()
	marker.name = "PlacedMarker"
	home.add_child(marker)
	var flat := _site("testflat")
	var sites: SiteManager = auto_free(SiteManager.new())
	root.add_child(sites)
	sites.setup(home, root, null, _tuning["travel"])
	sites.add_site(flat)
	return [root, home, flat, sites]


func test_round_trip_keeps_home_node_and_children() -> void:
	var world := _world()
	var home: SiteWorld = world[1]
	var sites: SiteManager = world[3]
	var children := home.get_child_count()
	sites.travel("testflat")
	assert_bool(home.is_inside_tree()).is_false()
	assert_object(sites.current()).is_same(world[2])
	assert_array(sites.away()).contains_exactly([home])
	sites.travel("arcadia")
	assert_object(sites.current()).is_same(home)
	assert_bool(home.is_inside_tree()).is_true()
	assert_int(home.get_child_count()).is_equal(children)
	assert_object(home.get_node_or_null("PlacedMarker")).is_not_null()
	assert_bool((world[2] as SiteWorld).is_inside_tree()).is_false()


func test_hopper_tank_and_hold_travel_and_nothing_else() -> void:
	var world := _world()
	var home: SiteWorld = world[1]
	var flat: SiteWorld = world[2]
	var travel: Dictionary = _tuning["travel"]
	home.machines.add(travel["pad_recipe"], 30.0, 30.0)
	var crate := home.machines.add(_tuning["storage"]["crate_recipe"], -20.0, 10.0)
	var hopper := home.machines.add(travel["hopper_recipe"], 30.0, 30.0)
	Hopper.pour(hopper, TANK_FUEL, travel)
	var hold := home.storage.unit_of(hopper)
	hold["box"].add("iron", HOLD_IRON)
	(world[3] as SiteManager).travel("testflat")
	assert_bool(flat.machines.list.any(func(e: Dictionary) -> bool: return is_same(e, hopper))).is_true()
	assert_bool(home.machines.list.any(func(e: Dictionary) -> bool: return is_same(e, hopper))).is_false()
	assert_int(Hopper.tank_of(hopper)).is_equal(mini(TANK_FUEL, int(travel["tank"])))
	assert_object(flat.storage.unit_of(hopper)).is_same(hold)
	assert_int(int(hold["box"].totals.get("iron", 0))).is_equal(HOLD_IRON)
	assert_bool(home.machines.list.any(func(e: Dictionary) -> bool: return is_same(e, crate))).is_true()
	assert_object(home.storage.unit_of(crate)).is_not_null()
	assert_float(Vector2(hopper["x"], hopper["z"]).distance_to(flat.landing_zone)).is_equal(0.0)


func test_lands_on_pad_else_nearest_clear_spot_within_reach() -> void:
	var world := _world()
	var flat: SiteWorld = world[2]
	var sites: SiteManager = world[3]
	var travel: Dictionary = _tuning["travel"]
	flat.machines.add(_tuning["storage"]["crate_recipe"], flat.landing_zone.x, flat.landing_zone.y)
	var spot := sites.landing_spot(flat)
	assert_bool(spot.is_equal_approx(flat.landing_zone)).is_false()
	assert_float(spot.distance_to(flat.landing_zone)).is_less_equal(float(travel["landing_search"]))
	assert_bool(sites.is_clear(flat, spot)).is_true()
	var pad := flat.machines.add(travel["pad_recipe"], 50.0, -40.0)
	assert_bool(sites.landing_spot(flat).is_equal_approx(Vector2(pad["x"], pad["z"]))).is_true()
