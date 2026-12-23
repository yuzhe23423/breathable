class_name RenderSize
extends Node
## Draws the 3D picture with a steady number of pixels whatever the size of the window, and scales it up to fill it: a
## large or high-density screen costs little more to draw, while text and menus keep the window's full sharpness. Where
## the graphics card falls behind for a while it draws fewer pixels, and goes back to all of them once there is time to
## spare. Far shapes give way to their plainer stand-ins by the pixels drawn, not by the window's.
##
## Implements: design/game-brief.md (Look and references).
##
## Usage:
##   add_child(RenderSize.new(tuning["view"]))

## Keys of the tuning `view` block: the most pixels the 3D picture may have, the smallest share of the window's width and
## height it is drawn at, by how many drawn pixels a plainer stand-in may differ from the shape it replaces, the time one
## picture may take the graphics card (milliseconds), and the smallest share of `pixels` it may fall to.
const KEYS: Array[String] = ["pixels", "least_scale", "shape_error", "gpu_ms", "least_share"]
## Pictures timed before each decision; their middle value counts, so one slow picture changes nothing.
const TIMED := 45
## The share changes by these much at a time. It grows only when a picture takes less than `SPARE` of the time it may, so
## it does not swing back and forth.
const DROP := Vector2(0.85, 0.95)
const GROW := 1.08
const SPARE := 0.8

var _pixels: float
var _least_scale: float
var _shape_error: float
var _gpu_ms: float
var _least_share: float
var _share := 1.0
var _times := PackedFloat32Array()


func _init(cfg: Dictionary) -> void:
	_pixels = cfg["pixels"]
	_least_scale = cfg["least_scale"]
	_shape_error = cfg["shape_error"]
	_gpu_ms = cfg["gpu_ms"]
	_least_share = cfg["least_share"]


func _ready() -> void:
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	get_window().size_changed.connect(_fit)
	_fit()


func _process(_delta: float) -> void:
	_times.append(RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()))
	if _times.size() < TIMED:
		return
	_times.sort()
	@warning_ignore("integer_division")
	var share := next_share(_share, _times[TIMED / 2], _gpu_ms, _least_share)
	_times.clear()
	if share != _share:
		_share = share
		_fit()


func _fit() -> void:
	var view := get_viewport()
	view.scaling_3d_scale = scale_for(get_window().size, _pixels * _share, _least_scale)
	view.mesh_lod_threshold = _shape_error / view.scaling_3d_scale


## The share of `window`'s width and height the 3D picture is drawn at so it has at most `pixels` pixels, never below
## `least` nor above 1 (a minimised window has no pixels at all).
static func scale_for(window: Vector2i, pixels: float, least: float) -> float:
	var all := float(window.x) * float(window.y)
	return clampf(sqrt(pixels / all), least, 1.0) if all > 0.0 else 1.0


## The share of the pixels to draw next when pictures drawn with `share` of them took `taken` ms of the `allowed`, never
## below `least` nor above 1. A graphics card that cannot be timed reports 0, which changes nothing.
static func next_share(share: float, taken: float, allowed: float, least: float) -> float:
	if taken <= 0.0:
		return share
	if taken > allowed:
		return maxf(share * clampf(allowed / taken, DROP.x, DROP.y), least)
	if taken < allowed * SPARE:
		return minf(share * GROW, 1.0)
	return share
