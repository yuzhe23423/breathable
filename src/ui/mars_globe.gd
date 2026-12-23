class_name MarsGlobe
extends Control
## Mars seen from space, as a photograph would show it: the planet's real colours and relief (the grids of the tuning
## `planet` block) lit by the sun, haze along its edge and stars behind (`canvas_ui_mars_globe.gdshader`). It fills a
## rectangle and draws itself behind its parent, which puts its markers on top with `GlobeScreen.globe_point`.
##
## Implements: design/gdd/mars-travel.md (rules 9, 11), design/game-brief.md (Look and references).
##
## Usage:
##   var mars := MarsGlobe.new(tuning["planet"], tuning["travel"])
##   add_child(mars)
##   mars.show_in(panel_rect, panel_rect.get_center(), 300.0, 226.8, 18.4)

const SHADER := preload("res://src/ui/canvas_ui_mars_globe.gdshader")

# The planet's colour and height maps, read once and shared by every globe.
static var _colors: ImageTexture
static var _heights: ImageTexture

var _planet: Dictionary
var _look := ShaderMaterial.new()


## `planet` is the tuning `planet` block (`color_path`, `elevation_path`, the grids' sizes and `color_tint`), `travel` the
## `travel` block (`globe_sun`, `globe_brightness`, `globe_relief` and the `space` and `haze` colours).
func _init(planet: Dictionary, travel: Dictionary) -> void:
	_planet = planet
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	show_behind_parent = true
	visible = false
	var tint: Array = planet["color_tint"]
	var sun: Array = travel["globe_sun"]
	var colors: Dictionary = travel["globe_colors"]
	_look.shader = SHADER
	_look.set_shader_parameter(&"tint", Vector3(tint[0], tint[1], tint[2]))
	_look.set_shader_parameter(&"sun", Vector3(sun[0], sun[1], sun[2]).normalized())
	_look.set_shader_parameter(&"brightness", float(travel["globe_brightness"]))
	_look.set_shader_parameter(&"relief", float(travel["globe_relief"]))
	_look.set_shader_parameter(&"space_color", Color(colors["space"]))
	_look.set_shader_parameter(&"haze_color", Color(colors["haze"]))
	material = _look


## Shows the globe in `rect` of the parent, its centre at `centre` (the parent's pixels) and `radius` pixels big, facing
## longitude `lon0` and latitude `tilt` (degrees) to the viewer.
func show_in(rect: Rect2, centre: Vector2, radius: float, lon0: float, tilt: float) -> void:
	if _colors == null:
		_read_maps()
	_look.set_shader_parameter(&"colors", _colors)
	_look.set_shader_parameter(&"heights", _heights)
	position = rect.position
	size = rect.size
	_look.set_shader_parameter(&"area", rect.size)
	_look.set_shader_parameter(&"centre", centre - rect.position)
	_look.set_shader_parameter(&"radius", radius)
	_look.set_shader_parameter(&"to_planet", facing(lon0, tilt))
	visible = true


## Turns a way in the picture (x right, y up, z to the viewer) of a globe facing longitude `lon0` and latitude `tilt`
## (degrees) into the planet's own (x to 90 E, y to the north pole, z to 0 E): the inverse of `GlobeRules.view_of`.
static func facing(lon0: float, tilt: float) -> Basis:
	return Basis(Vector3.UP, deg_to_rad(lon0)) * Basis(Vector3.RIGHT, -deg_to_rad(tilt))


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color.WHITE)


func _read_maps() -> void:
	var colors := Image.create_from_data(int(_planet["color_width"]), int(_planet["color_height"]), false, Image.FORMAT_RGB8,
		FileAccess.get_file_as_bytes(_planet["color_path"]))
	colors.generate_mipmaps()
	_colors = ImageTexture.create_from_image(colors)
	_heights = ImageTexture.create_from_image(Image.create_from_data(int(_planet["elevation_width"]),
		int(_planet["elevation_height"]), false, Image.FORMAT_RG8, FileAccess.get_file_as_bytes(_planet["elevation_path"])))
