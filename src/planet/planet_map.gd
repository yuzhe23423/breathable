class_name PlanetMap
extends RefCounted
## What the map knows of the whole planet (ADR-0002 decision 10, story 060): an equirectangular image of the real
## ground (each biome's palette colour, lighter on high ground and hill-shaded, from `PlanetGround`), a fog image of
## the same grid cleared round every point the player has stood, and the path walked as latitude/longitude points.
## Longitude runs east 0..360 across the image from its left edge, latitude 90..-90 down it.
##
## Data only (no scene), so it is unit-testable; `PlanetMapView` draws it.
##
## Implements: design/gdd/walkable-planet.md (rule 10), docs/architecture/adr-0002-spherical-world.md (decision 10),
## story 060.

## Keys the `map.planet` tuning block must carry.
const KEYS: Array[String] = ["view_key", "width", "height", "reveal_m", "path_step_m", "spin_deg_per_s", "tilt_deg",
	"relief_shade", "hillshade", "fog_color", "path_color", "site_color", "here_color", "night_shade", "titles",
	"legend"]

## The ground image (RGB8, `width` × `height`).
var ground: Image
## The fog image (LA8, white: alpha 1 where unexplored, 0 where seen), so drawing it tinted gives the fog colour.
var fog: Image
## Every point walked, as (lat, lon) in degrees, one per `path_step_m` metres.
var path: PackedVector2Array = []

var _cfg: Dictionary
var _radius: float
var _last := Vector2.INF
var _revealed := false


## A map of a planet of `planet_radius` metres with the `map.planet` block `cfg`; fog everywhere and no ground image
## until `bake` (or `bake_async`) has run.
func _init(cfg: Dictionary, planet_radius: float) -> void:
	_cfg = cfg
	_radius = planet_radius
	fog = Image.create(int(cfg["width"]), int(cfg["height"]), false, Image.FORMAT_LA8)
	fog.fill(Color(1.0, 1.0, 1.0, 1.0))


## Builds the ground image from `ground_of` (the planet's ground) and the tuning `planet` block `planet_cfg` (its
## biome palette). Reads the ground only, so it may run on a worker thread.
func bake(ground_of: PlanetGround, planet_cfg: Dictionary) -> void:
	var width := int(_cfg["width"])
	var height := int(_cfg["height"])
	var palette: Dictionary = planet_cfg["palette"]
	var relief := float(_cfg["relief_shade"])
	var hill := float(_cfg["hillshade"])
	var image := Image.create(width, height, false, Image.FORMAT_RGB8)
	var heights := PackedFloat32Array()
	heights.resize(width * height)
	for j in height:
		for i in width:
			heights[j * width + i] = ground_of.real_height(PlanetFrame.dir(_lat_of(j, height), _lon_of(i, width)))
	var cell := TAU * _radius / width
	for j in height:
		for i in width:
			var h := heights[j * width + i]
			# Slope toward the north-west (the light's side) from the neighbours east and south, in rise per metre.
			var east := heights[j * width + (i + 1) % width] - h
			var south := heights[mini(j + 1, height - 1) * width + i] - h
			var lit := clampf(-(east + south) / cell * hill, -1.0, 1.0)
			var biome := String(ground_of.biome_at(PlanetFrame.dir(_lat_of(j, height), _lon_of(i, width))))
			var color := Color(String(palette.get(biome, palette["dust_plains"])))
			color = color.lightened(clampf(h * relief, 0.0, 1.0)) if h > 0.0 else color.darkened(clampf(-h * relief, 0.0, 1.0))
			color = color.lightened(lit) if lit > 0.0 else color.darkened(-lit)
			image.set_pixel(i, j, color)
	ground = image


## Records that the player stands at direction `d`: clears the fog `reveal_m` metres round it and adds a path point
## once `path_step_m` metres from the last. True when anything changed.
func walk(d: Vector3) -> bool:
	if _revealed:
		_revealed = false
		return true
	var ll := PlanetFrame.lat_lon(d)
	if _last.is_finite() and PlanetFrame.dir(_last.x, _last.y).angle_to(d) * _radius < float(_cfg["path_step_m"]):
		return false
	_last = ll
	path.append(ll)
	_clear_round(d)
	return true


## Clears the fog everywhere (evidence aid: shows the whole ground image). `walk` reports the change once.
func reveal_all() -> void:
	fog.fill(Color(1.0, 1.0, 1.0, 0.0))
	_revealed = true


## True when the fog at `lat`, `lon` (degrees) has been cleared.
func seen(lat: float, lon: float) -> bool:
	var p := pixel_of(lat, lon)
	return fog.get_pixel(p.x, p.y).a < 0.5


## The image pixel holding `lat`, `lon` (degrees).
func pixel_of(lat: float, lon: float) -> Vector2i:
	var width := int(_cfg["width"])
	var height := int(_cfg["height"])
	return Vector2i(clampi(floori(fposmod(lon, 360.0) / 360.0 * width), 0, width - 1),
		clampi(floori((90.0 - lat) / 180.0 * height), 0, height - 1))


func _clear_round(d: Vector3) -> void:
	var width := int(_cfg["width"])
	var height := int(_cfg["height"])
	var reach := float(_cfg["reveal_m"]) / _radius
	var centre := pixel_of(PlanetFrame.lat_lon(d).x, PlanetFrame.lat_lon(d).y)
	fog.set_pixel(centre.x, centre.y, Color(1.0, 1.0, 1.0, 0.0))
	var rows := ceili(rad_to_deg(reach) / 180.0 * height) + 1
	for j in range(maxi(centre.y - rows, 0), mini(centre.y + rows, height - 1) + 1):
		for i in width:
			if PlanetFrame.dir(_lat_of(j, height), _lon_of(i, width)).angle_to(d) <= reach:
				fog.set_pixel(i, j, Color(1.0, 1.0, 1.0, 0.0))


static func _lat_of(j: int, height: int) -> float:
	return 90.0 - (j + 0.5) * 180.0 / height


static func _lon_of(i: int, width: int) -> float:
	return (i + 0.5) * 360.0 / width
