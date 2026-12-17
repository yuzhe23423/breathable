class_name PlanetMapView
extends Control
## The whole-planet views of the map screen (story 060), drawn from a `PlanetMap`: a globe that turns slowly by
## itself (its ground, fog and night side drawn by `canvas_ui_globe_map.gdshader`) and a flat equirectangular
## projection. Both show every globe site, the path walked and the player. Display only: it reads the map and the
## positions it is given and changes nothing.
##
## Implements: design/gdd/walkable-planet.md (rule 10), docs/architecture/adr-0002-spherical-world.md (decision 10),
## story 060.

enum View { SITE, GLOBE, FLAT }

const GLOBE_SHADER := preload("res://src/ui/canvas_ui_globe_map.gdshader")
const MARKER_PX := 5.0
const PLAYER_PX := 6.0
const LABEL_SIZE := 14
const PATH_WIDTH := 2.0
## How far in front of the limb a marker must be to show (view z), so markers do not sit on the edge.
const FRONT_MIN := 0.05

## Which view shows; `View.SITE` hides this control (the map screen draws its own site map).
var view: View = View.SITE
## The globe's facing longitude and tilt (degrees), as `GlobeRules.view_of` takes them.
var lon0: float = 0.0

var _map: PlanetMap
var _cfg: Dictionary
var _sites: Array
var _ground_texture: ImageTexture
var _fog_texture: ImageTexture
var _globe := ColorRect.new()
var _marks := Control.new()
var _material := ShaderMaterial.new()
var _player_ll := Vector2.ZERO


## Draws `map` with the `map.planet` block `cfg`; `sites` is `travel.sites` (id, label, lat, lon).
func setup(map: PlanetMap, cfg: Dictionary, sites: Array) -> void:
	_map = map
	_cfg = cfg
	_sites = sites
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_material.shader = GLOBE_SHADER
	_material.set_shader_parameter(&"tilt", float(cfg["tilt_deg"]))
	_material.set_shader_parameter(&"night_shade", float(cfg["night_shade"]))
	_material.set_shader_parameter(&"fog_color", Color(cfg["fog_color"]))
	_globe.material = _material
	_globe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_globe)
	_marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marks.draw.connect(_draw_globe_marks)
	add_child(_marks)
	_fog_texture = ImageTexture.create_from_image(map.fog)
	_material.set_shader_parameter(&"fog_map", _fog_texture)
	visible = false


## Shows `next` inside `rect` (the map screen's map area), facing the globe to the player when it opens.
func show_view(next: View, rect: Rect2) -> void:
	if next == View.GLOBE and view != View.GLOBE:
		lon0 = _player_ll.y
	view = next
	visible = next != View.SITE
	position = rect.position
	size = rect.size
	var side := minf(rect.size.x, rect.size.y)
	_globe.position = (rect.size - Vector2(side, side)) * 0.5
	_globe.size = Vector2(side, side)
	_marks.size = rect.size
	_globe.visible = next == View.GLOBE
	_marks.visible = next == View.GLOBE
	queue_redraw()
	_marks.queue_redraw()


## Follows the player at direction `player_dir` and the sub-solar point `sun_lat_lon` (degrees), turns the globe
## `delta` seconds on, and picks up new ground or fog images.
func refresh(player_dir: Vector3, sun_lat_lon: Vector2, delta: float, fog_changed: bool) -> void:
	_player_ll = PlanetFrame.lat_lon(player_dir)
	if _ground_texture == null and _map.ground != null:
		_ground_texture = ImageTexture.create_from_image(_map.ground)
		_material.set_shader_parameter(&"ground_map", _ground_texture)
	if fog_changed:
		_fog_texture.update(_map.fog)
	if not visible:
		return
	lon0 = fposmod(lon0 + float(_cfg["spin_deg_per_s"]) * delta, 360.0)
	_material.set_shader_parameter(&"lon0", lon0)
	_material.set_shader_parameter(&"sun_lat_lon", sun_lat_lon)
	queue_redraw()
	_marks.queue_redraw()


## Screen point (in this control) of `lat`, `lon` on the flat view.
func flat_point(lat: float, lon: float) -> Vector2:
	var rect := _flat_rect()
	return rect.position + Vector2(fposmod(lon, 360.0) / 360.0, (90.0 - lat) / 180.0) * rect.size


func _flat_rect() -> Rect2:
	var width := minf(size.x, size.y * 2.0)
	var box := Vector2(width, width * 0.5)
	return Rect2((size - box) * 0.5, box)


func _draw() -> void:
	if view != View.FLAT:
		return
	var rect := _flat_rect()
	if _ground_texture != null:
		draw_texture_rect(_ground_texture, rect, false)
	draw_texture_rect(_fog_texture, rect, false, Color(Color(_cfg["fog_color"]), 1.0))
	var path := PackedVector2Array()
	for ll in _map.path:
		path.append(flat_point(ll.x, ll.y))
	for i in range(1, path.size()):
		# A step across the 0/360 seam would draw a line across the whole map.
		if absf(path[i].x - path[i - 1].x) < rect.size.x * 0.5:
			draw_line(path[i - 1], path[i], Color(_cfg["path_color"]), PATH_WIDTH, true)
	for site: Dictionary in _sites:
		_draw_site(flat_point(float(site["lat"]), float(site["lon"])), String(site["label"]))
	draw_circle(flat_point(_player_ll.x, _player_ll.y), PLAYER_PX, Color(_cfg["here_color"]))


func _draw_globe_marks() -> void:
	var centre := _globe.position + _globe.size * 0.5
	var radius := _globe.size.x * 0.5
	var tilt := float(_cfg["tilt_deg"])
	var last := Vector3.INF
	for ll in _map.path:
		var p := GlobeScreen.globe_point(centre, radius, ll.x, ll.y, lon0, tilt)
		if p.z > FRONT_MIN and last.is_finite() and last.z > FRONT_MIN:
			_marks.draw_line(Vector2(last.x, last.y), Vector2(p.x, p.y), Color(_cfg["path_color"]), PATH_WIDTH, true)
		last = p
	for site: Dictionary in _sites:
		var p := GlobeScreen.globe_point(centre, radius, float(site["lat"]), float(site["lon"]), lon0, tilt)
		if p.z > FRONT_MIN:
			_draw_site(Vector2(p.x, p.y), String(site["label"]), _marks)
	var here := GlobeScreen.globe_point(centre, radius, _player_ll.x, _player_ll.y, lon0, tilt)
	if here.z > FRONT_MIN:
		_marks.draw_circle(Vector2(here.x, here.y), PLAYER_PX, Color(_cfg["here_color"]))


func _draw_site(at: Vector2, label: String, canvas: CanvasItem = self) -> void:
	canvas.draw_circle(at, MARKER_PX, Color(_cfg["site_color"]))
	canvas.draw_circle(at, MARKER_PX, PlayerHud.INK, false, 1.5, true)
	PlayerHud.draw_label(canvas, ThemeDB.fallback_font, at + Vector2(MARKER_PX + 3.0, 5.0), label, PlayerHud.INK,
		LABEL_SIZE)
