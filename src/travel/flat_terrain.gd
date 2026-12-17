class_name FlatTerrain
extends Terrain
## Level ground at height 0 inside a circle of `radius` metres, for a plain test site. Answers the same queries
## as `Terrain`, so the player, the map and machine nodes work on it unchanged.
##
## Usage:
##   var ground := FlatTerrain.new(tuning["world"], 120.0)
##   ground.height_at(5.0, -3.0)   # 0.0

var _radius: float


func _init(world_cfg: Dictionary, radius: float) -> void:
	super(world_cfg)
	_radius = radius


func height_at(_x: float, _z: float) -> float:
	return 0.0


func inside_rim(_p: Vector2) -> bool:
	return false


func rim_open_at(_p: Vector2) -> float:
	return 1.0


func region_weight_at(_index: int, _p: Vector2) -> float:
	return 0.0


func clamp_to_play_area(at: Vector2) -> Vector2:
	return at.limit_length(_radius)


func hollow_at(_x: float, _z: float) -> float:
	return 0.0
