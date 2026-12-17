class_name PlanetSun
extends RefCounted
## The one sun of the spherical Mars (ADR-0002 decision 7). The planet turns once a sol; the sun's latitude (its
## declination) swings ±`axial_tilt_deg` over a year of `year_sols`, so the poles get polar day and polar night. The
## game clock is home's local time: at home's noon the sun stands over home's longitude, and every other place keeps
## its own local time by longitude.
##
## Pure: no scene, no state beyond its settings, so it is unit-testable.
##
## Implements: design/gdd/walkable-planet.md (rule 6), docs/architecture/adr-0002-spherical-world.md (decision 7),
## story 058.

const HOURS := 24.0

var _tilt: float
var _year_sols: float
var _season_start: float
var _home_lon: float


## A sun with the tuning `planet` keys in `cfg` (`axial_tilt_deg`; `year_sols`; `season_start`, how far through the
## Mars year sol 1 begins, 0 = northern spring equinox, 0.25 = northern midsummer), keeping time at longitude
## `home_lon` (degrees east).
func _init(cfg: Dictionary, home_lon: float) -> void:
	_tilt = float(cfg["axial_tilt_deg"])
	_year_sols = float(cfg["year_sols"])
	_season_start = float(cfg["season_start"])
	_home_lon = home_lon


## The sun's latitude in degrees at `time_of_day` (0..1, home's clock) on sol `sol` (sol 1 is the first).
func declination_deg(sol: int, time_of_day: float) -> float:
	return _tilt * sin(TAU * ((sol - 1 + time_of_day) / _year_sols + _season_start))


## Unit direction from the planet's centre toward the sun at `time_of_day` on sol `sol`: over the point whose local
## time is noon.
func sun_dir(sol: int, time_of_day: float) -> Vector3:
	return PlanetFrame.dir(declination_deg(sol, time_of_day), _home_lon + (0.5 - time_of_day) * 360.0)


## Local time of day (0..1, 0 midnight) at direction `d` when home's clock reads `time_of_day`.
func local_time(d: Vector3, time_of_day: float) -> float:
	return fposmod(time_of_day + (PlanetFrame.lat_lon(d).y - _home_lon) / 360.0, 1.0)


## Local hour (0..24) at direction `d` when home's clock reads `time_of_day`.
func local_hour(d: Vector3, time_of_day: float) -> float:
	return local_time(d, time_of_day) * HOURS


## The sun's height above the horizon, in degrees, at direction `d` at `time_of_day` on sol `sol`.
func elevation_deg(d: Vector3, sol: int, time_of_day: float) -> float:
	return rad_to_deg(asin(clampf(sun_dir(sol, time_of_day).dot(d.normalized()), -1.0, 1.0)))
