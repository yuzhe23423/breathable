class_name Sites
extends RefCounted
## Travel numbers with no scene access, so they can be tested on plain data: the great-circle distance between two
## sites on a spherical Mars, the fuel a hop costs and the game hours the flight takes. Every constant is passed in
## by the caller (the `travel` block of tuning.json).
##
## Implements: design/gdd/mars-travel.md (rule 1 positions, rules 10-11, Formulas), story 043.

## Keys this class adds to the `travel` tuning block (story 041's `Hopper.CFG_KEYS` hold the rest).
const CFG_KEYS := ["mars_radius_km", "base_fuel", "km_per_fuel", "hours_per_1000_km", "sites", "home_site"]
## Keys of each entry in `travel.sites`.
const SITE_KEYS: Array[String] = ["id", "label", "lat", "lon"]


## Great-circle distance in km between `a` and `b` ({lat, lon} in degrees, lat north positive, lon east 0..360)
## on a sphere of `radius_km`. Uses the haversine form, which stays accurate for very short and very long arcs.
static func distance_km(a: Dictionary, b: Dictionary, radius_km: float) -> float:
	var lat_a := deg_to_rad(float(a["lat"]))
	var lat_b := deg_to_rad(float(b["lat"]))
	var half_dlat := (lat_b - lat_a) * 0.5
	var half_dlon := deg_to_rad(float(b["lon"]) - float(a["lon"])) * 0.5
	var h := sin(half_dlat) * sin(half_dlat) + cos(lat_a) * cos(lat_b) * sin(half_dlon) * sin(half_dlon)
	return 2.0 * radius_km * asin(sqrt(clampf(h, 0.0, 1.0)))


## Fuel for a hop of `distance` km: `base_fuel` plus one unit per started `km_per_fuel` km.
static func hop_fuel(distance: float, base_fuel: int, km_per_fuel: float) -> int:
	return base_fuel + ceili(distance / km_per_fuel)


## Game hours a flight of `distance` km advances the clock: `hours_per_1000_km` per 1000 km.
static func flight_hours(distance: float, hours_per_1000_km: float) -> float:
	return distance / 1000.0 * hours_per_1000_km


## The entry of `sites` (an array of {id, label, lat, lon}) whose id is `id`, or an empty dictionary.
static func find(sites: Array, id: String) -> Dictionary:
	for site: Dictionary in sites:
		if site["id"] == id:
			return site
	return {}
