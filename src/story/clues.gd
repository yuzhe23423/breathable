class_name Clues
extends Node
## The hidden-robot clues: plain game state holding which of the five home clues and the earlier units' wreck
## plates (`add_ids`) the player has caught, each once. Watches the player, the pod's manifest plate and the respawn for the moments that
## count, and owns the clue texts (src/data/clues.json) shown at the dispenser and after a hard
## landing. It never says what the clues add up to; the ending (story 011) reads the count.
##
## Implements: design/game-brief.md (Hooks, Features 10).

## Emitted the first time a clue is caught.
signal clue_caught(id: String)

## Every home clue id, in no particular order.
const IDS: Array[String] = ["unit_number", "manifest", "refuel", "visor_glitch", "fall"]

## Caught clue ids (the value is always true).
var caught: Dictionary = {}

var _extra_ids: Array[String] = []

var _texts: Dictionary
var _player: Player
var _pod: DropPod
var _fall_speed: float
var _look_range: float
var _look_dot: float


## Reads the `clues` tuning block and the clue texts, hooks the player's refuel and landing and the
## respawn's next unit, and gives the HUD its dispenser prompt.
func setup(cfg: Dictionary, texts: Dictionary, player: Player, pod: DropPod, respawn: Respawn) -> void:
	_texts = texts
	_player = player
	_pod = pod
	_fall_speed = cfg["fall_speed"]
	_look_range = cfg["look_range"]
	_look_dot = cos(deg_to_rad(float(cfg["look_angle_deg"])))
	player.hud.refuel_text = texts["refuel_prompt"]
	player.refuelled.connect(_on_refuelled)
	player.landed.connect(_on_landed)
	respawn.unit_respawned.connect(func(_unit: int) -> void: catch("unit_number"))


## Records clue `id` as caught; a clue already caught is left as it is.
func catch(id: String) -> void:
	if caught.has(id):
		return
	caught[id] = true
	clue_caught.emit(id)


## How many clues have been caught.
func caught_count() -> int:
	return caught.size()


## Adds clue ids beyond the home ones (the wreck plates at the travel sites) to the total; known ids are skipped.
func add_ids(ids: Array[String]) -> void:
	for id in ids:
		if not IDS.has(id) and not _extra_ids.has(id):
			_extra_ids.append(id)


## How many clues there are.
func total() -> int:
	return IDS.size() + _extra_ids.size()


func _process(_delta: float) -> void:
	if not caught.has("visor_glitch") and _player.needs.is_o2_low():
		catch("visor_glitch")
	if not caught.has("manifest") and _sees_manifest():
		catch("manifest")


## True when the pod's manifest plate is within `look_range` of the eye and inside the look cone.
func _sees_manifest() -> bool:
	var camera := _player.get_camera()
	var aim := -camera.global_basis.z
	if not _pod.is_inside_tree():
		return false
	for plate: Vector3 in _pod.clue_positions():
		var to_plate := plate - camera.global_position
		if to_plate.length() <= _look_range and to_plate.normalized().dot(aim) >= _look_dot:
			return true
	return false


func _on_refuelled() -> void:
	_player.hud.show_message(_texts["refuel_message"])
	catch("refuel")


func _on_landed(speed: float) -> void:
	if speed < _fall_speed:
		return
	_player.hud.show_message(_texts["fall_format"] % speed)
	catch("fall")
