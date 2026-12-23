class_name LookTextures
extends RefCounted
## The baked pictures the world's surfaces are drawn with, each loaded once: the ground's surfaces as two texture
## arrays (colour with height, normal with occlusion; one slice per `Ground` entry), the wide noise that breaks up their
## tiling, the zone map that says where stones and dust drifts lie, and the wear and panel seams of built things.
## `stony_at` reads the zone map on the processor exactly as `mars_ground.gdshaderinc` reads it on the graphics card, so
## real stones stand where the ground's picture shows them. All are made by the programs in `tools/look-textures/`.
##
## Implements: design/game-brief.md (Look and references).

## Slices of the ground's texture arrays, in order.
enum Ground { REGOLITH, GRAVEL, SAND, STRATA, STONE, FIELD, MOSS }

const GROUND_ALBEDO := "res://assets/textures/ground/env_ground_albedo_height.png"
const GROUND_NORMAL := "res://assets/textures/ground/env_ground_normal_occlusion.png"
const ZONES := "res://assets/textures/ground/env_ground_zones.png"
const NOISE := "res://assets/textures/ground/env_noise.png"
const HULL_WEAR := "res://assets/textures/surface/hull_wear.png"
const HULL_PANELS := "res://assets/textures/surface/hull_panels.png"

## Metres one repeat of the zone map covers in its first and second reading, the second reading's turn and shift, and
## how the two combine. mars_ground.gdshaderinc carries the same numbers.
const ZONE_TILE := 83.0
const ZONE_TILE_B := 31.0
const ZONE_TURN_X := Vector2(0.79, 0.61)
const ZONE_TURN_Y := Vector2(-0.61, 0.79)
const ZONE_SHIFT := 0.37
const ZONE_BASE := 0.45
const ZONE_GAIN := 1.1

static var _kept: Dictionary[String, Texture] = {}
static var _zones := PackedByteArray()
static var _zone_side := 0


## The texture at `path`, loaded the first time it is asked for.
static func get_texture(path: String) -> Texture:
	if not _kept.has(path):
		_kept[path] = load(path) as Texture
	return _kept[path]


## Reads the zone map into memory for `stony_at`. Call it on the main thread before any other thread asks.
static func prepare_zones() -> void:
	if _zone_side > 0:
		return
	var image := (get_texture(ZONES) as Texture2D).get_image()
	image.convert(Image.FORMAT_RGBA8)
	_zones = image.get_data()
	_zone_side = image.get_width()


## How strewn with stones open ground is at the local point `p` (0 bare dust .. 1 as many as the stone picture holds).
## Safe on worker threads once `prepare_zones` has run.
static func stony_at(p: Vector2) -> float:
	var turned := Vector2(ZONE_TURN_X.x * p.x + ZONE_TURN_Y.x * p.y, ZONE_TURN_X.y * p.x + ZONE_TURN_Y.y * p.y)
	var first := _zone_red(p / ZONE_TILE)
	var second := _zone_red(turned / ZONE_TILE_B + Vector2(ZONE_SHIFT, ZONE_SHIFT))
	return clampf(first * (ZONE_BASE + ZONE_GAIN * second), 0.0, 1.0)


# The zone map's red channel at `uv`, repeated and smoothed between its pixels as the graphics card does.
static func _zone_red(uv: Vector2) -> float:
	var side := _zone_side
	var x := (uv.x - floorf(uv.x)) * side - 0.5
	var y := (uv.y - floorf(uv.y)) * side - 0.5
	var x0 := floori(x)
	var y0 := floori(y)
	var fx := x - x0
	var fy := y - y0
	var left := posmod(x0, side)
	var right := posmod(x0 + 1, side)
	var upper := posmod(y0, side) * side
	var lower := posmod(y0 + 1, side) * side
	var top := lerpf(float(_zones[(upper + left) * 4]), float(_zones[(upper + right) * 4]), fx)
	var bottom := lerpf(float(_zones[(lower + left) * 4]), float(_zones[(lower + right) * 4]), fx)
	return lerpf(top, bottom, fy) / 255.0
