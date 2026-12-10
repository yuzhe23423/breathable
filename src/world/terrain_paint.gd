class_name TerrainPaint
extends Node
## Greens the ground in a patch around each placed greenhouse, seeder and nursery. A patch grows
## from nothing to its full radius over `grow_seconds`; the patch centres and radii go to the
## ground shader as a uniform array, repainted only every `repaint_seconds` while any patch is
## growing (and once when one is added), never per frame.
##
## Implements: design/game-brief.md (Features item 7), story 007.

## Size of the `patches` uniform array in ground.gdshader; patches past it are not painted.
const MAX_PATCHES := 32

## Age in seconds given to patches added while it is set (debug `--patch_age`).
var start_age: float = 0.0

var _cfg: Dictionary
var _ground: ShaderMaterial
var _spots := PackedVector2Array()
var _ages := PackedFloat32Array()
var _since: float = 0.0


## `cfg` is the `scenery.patches` tuning block; `ground` the crater ground material.
func setup(cfg: Dictionary, machines: Machines, ground: ShaderMaterial) -> void:
	_cfg = cfg
	_ground = ground
	_ground.set_shader_parameter("patch_strength", cfg["strength"])
	machines.machine_added.connect(_on_machine_added)
	machines.machine_removed.connect(_on_machine_removed)
	set_process(false)


func _on_machine_added(entry: Dictionary) -> void:
	if not _cfg["machines"].has(entry["id"]) or _spots.size() >= MAX_PATCHES:
		return
	_spots.append(Vector2(entry["x"], entry["z"]))
	_ages.append(start_age)
	_repaint()
	set_process(true)


func _on_machine_removed(entry: Dictionary) -> void:
	if not _cfg["machines"].has(entry["id"]):
		return
	var i := _spots.find(Vector2(entry["x"], entry["z"]))
	if i < 0:
		return
	_spots.remove_at(i)
	_ages.remove_at(i)
	_repaint()


func _process(delta: float) -> void:
	var growing := false
	for i in _ages.size():
		_ages[i] += delta
		growing = growing or _ages[i] < float(_cfg["grow_seconds"])
	_since += delta
	if _since >= float(_cfg["repaint_seconds"]) or not growing:
		_repaint()
	set_process(growing)


func _repaint() -> void:
	_since = 0.0
	var data := PackedVector4Array()
	data.resize(MAX_PATCHES)
	for i in _spots.size():
		# Radius follows the square root of age so the green area grows at a steady rate.
		var radius := float(_cfg["radius"]) * sqrt(clampf(_ages[i] / float(_cfg["grow_seconds"]), 0.0, 1.0))
		data[i] = Vector4(_spots[i].x, _spots[i].y, radius, 0.0)
	_ground.set_shader_parameter("patches", data)
	_ground.set_shader_parameter("patch_count", _spots.size())
