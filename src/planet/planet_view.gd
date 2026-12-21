class_name PlanetView
extends Node3D
## Shows the spherical Mars round the player: owns the ground tiles, puts the planet sky on the world's environment,
## and every frame turns the sky to the local up, fades it to black above the atmosphere, thins the fog above
## `fog_full_height` in step with height (so the haze over the ground seen stays about the same) and tells the tiles
## whether the player is flying (ADR-0002 decisions 4, 7, 10).
##
## Implements: design/gdd/walkable-planet.md (rules 1, 9), story 053.

const SKY_SHADER := preload("res://src/planet/sky_env_planet.gdshader")

## Keys of the tuning `planet` block the planet needs.
const REQUIRED_KEYS: Array[String] = ["radius", "morph_seconds", "site_view_radius", "upload_budget_ms", "refine_move_ratio", "relief", "mars_radius_m", "elevation_path", "elevation_width",
	"elevation_height", "biomes_path", "tile_grid", "max_level", "split_k", "uploads_per_frame", "bodies_per_frame",
	"max_in_flight", "cache_limit", "skirt_fraction", "normal_soften", "slope_shade", "height_shade", "color_path", "color_width", "color_height", "color_tint", "site_edge_ragged", "site_edge_noise_m", "site_color_match", "site_color_match_from",
	"walk_clearance", "max_slope", "fly_speed_min", "fly_speed_max", "fly_speed_per_metre", "fly_key", "camera_far",
	"space_fade_from", "space_height", "fog_full_height", "space_ambient", "biome_labels", "blend", "home_extra_levels", "site_margin", "active_radius", "switch_margin",
	"axial_tilt_deg", "year_sols", "season_start"]

## Starts the next crater on the planet whatever `planet.enabled` says (tests and tools; the crater reads it once and
## resets it).
static var force_planet := false

## The ground tiles (child).
var tiles: PlanetTiles

var _player: Player
var _env: Environment
var _sky := ShaderMaterial.new()
var _fog_density: float
var _ambient_energy: float
var _space_ambient: float
var _biome_labels: Dictionary
var _space_from: float
var _space_to: float
var _fog_full_height: float
var _volumetric: bool
var _radius: float


## Builds the tiles over `ground` with the tuning `planet` block `cfg`, refined round `player`'s camera, and replaces
## `env`'s sky with the planet sky (fog no longer tints the sky).
func setup(ground: PlanetGround, cfg: Dictionary, player: Player, env: Environment) -> void:
	_player = player
	_radius = float(cfg["radius"])
	_space_from = float(cfg["space_fade_from"])
	_space_to = float(cfg["space_height"])
	_fog_full_height = float(cfg["fog_full_height"])
	_space_ambient = float(cfg["space_ambient"])
	_biome_labels = cfg["biome_labels"]
	tiles = PlanetTiles.new()
	tiles.name = "PlanetTiles"
	add_child(tiles)
	tiles.setup(ground, cfg)
	tiles.camera = player.get_camera()
	player.planet.ground_ready = tiles.has_ground_body
	_sky.shader = SKY_SHADER
	use_env(env)


## Draws the planet sky in `env` (the current site's) and thins its fog and ambient light with height from now on.
func use_env(env: Environment) -> void:
	if _env != null:
		_env.fog_density = _fog_density
		_env.ambient_light_energy = _ambient_energy
		_env.volumetric_fog_enabled = _volumetric
	_env = env
	env.sky.sky_material = _sky
	env.fog_sky_affect = 0.0
	_fog_density = env.fog_density
	_ambient_energy = env.ambient_light_energy
	_volumetric = env.volumetric_fog_enabled


## Keys of `REQUIRED_KEYS` that `cfg` lacks.
static func missing_keys(cfg: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for key in REQUIRED_KEYS:
		if not cfg.has(key):
			out.append(key)
	return out


func _process(_delta: float) -> void:
	if _player == null or _player.planet == null:
		return
	# Whichever camera draws (the player's, or the hop's riding camera) sets the sky's up, the height into space and
	# where the tiles refine.
	var view := get_viewport().get_camera_3d()
	var own := view == null or view == _player.get_camera()
	if own:
		view = _player.get_camera()
	var camera := view.global_position
	var up := camera.normalized()
	var height := _player.planet.altitude(_player) if own \
		else camera.length() - _radius - tiles._ground.height(camera)
	var space := smoothstep(_space_from, _space_to, height)
	_sky.set_shader_parameter(&"up_dir", up)
	_sky.set_shader_parameter(&"in_space", space)
	var altitude := maxf(height, 0.0)
	_env.fog_density = _fog_density * minf(1.0, _fog_full_height / maxf(altitude, 0.001)) * (1.0 - space)
	# The site's sky script sets the fog's sky tint whenever daylight or a storm changes; the planet sky draws its
	# own haze, and a tinted sky would hide space behind brown. Above the atmosphere no fog hangs round the camera.
	_env.fog_sky_affect = 0.0
	_env.volumetric_fog_enabled = _volumetric and space < 1.0
	# The site's ambient light stands for its own sky; from space only sunlight lights the planet, so its night
	# side goes dark.
	_env.ambient_light_energy = _ambient_energy * lerpf(1.0, _space_ambient, space)
	tiles.camera = view
	tiles.flying = _player.planet.flying or not own
	_player.hud.biome_line = String(_biome_labels.get(String(tiles._ground.biome_at(camera)), ""))
