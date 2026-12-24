class_name RoomLamp
extends RefCounted
## The light that ceiling lamps give off. The pod's lamp casts shadows, so its light stays within the walls and falls out
## through the open hatch. The rooms of a base are lit without shadows, which many lamps could not afford: their light
## falls only on what `reach` marks as indoors, or it would shine through the walls onto the ground outside. A lamp in
## every roof piece would cost too much as well, so one stands in for the glowing panels of a whole share of a room.
##
## Implements: design/game-brief.md (Look and references).

## Keys of a `lamp` tuning block: its colour, its strength, and in metres how far it reaches and its height over the floor.
const KEYS: Array[String] = ["color", "energy", "range", "height"]
## The render layer of what stands indoors, and that of the room round it: floor, walls and roof.
const INDOORS := 1 << 2
const ROOM := 1 << 3
## A lamp lights a share of a room at most this many cells long and wide.
const SPAN := 3
## How fast the light fades on its way: less than a bare bulb's, as from panels all over the ceiling.
const DECAY := 0.8


## A lamp made from the `lamp` tuning block `cfg`, standing in for `panels` lit panels.
static func make(cfg: Dictionary, shadows: bool, panels := 1) -> OmniLight3D:
	var lamp := OmniLight3D.new()
	lamp.position.y = cfg["height"]
	lamp.light_color = Color(cfg["color"])
	lamp.light_energy = float(cfg["energy"]) * sqrt(panels)
	lamp.omni_range = cfg["range"]
	lamp.omni_attenuation = DECAY
	lamp.shadow_enabled = shadows
	if not shadows:
		lamp.light_cull_mask = INDOORS
	return lamp


## The `cells` of a room shared out between lamps: halved along their longer side until no share is wider than `SPAN`.
static func shares(cells: Array[Vector2i]) -> Array[Array]:
	if cells.is_empty():
		return []
	var box := Rect2i(cells[0], Vector2i.ONE)
	for cell in cells:
		box = box.merge(Rect2i(cell, Vector2i.ONE))
	var along := Vector2i.AXIS_X if box.size.x >= box.size.y else Vector2i.AXIS_Y
	if box.size[along] <= SPAN:
		return [cells]
	var middle := box.position[along] + box.size[along] / 2
	return shares(cells.filter(func(cell: Vector2i) -> bool: return cell[along] < middle)) \
		+ shares(cells.filter(func(cell: Vector2i) -> bool: return cell[along] >= middle))


## Lets the lamps without shadows light every part of `model`, which stands in a room or, with `is_room`, is a piece of one. The
## lights `model` carries stay within the walls as well: one that leaves machines out sits inside its own and falls on the
## room alone, any other on all that is in it.
static func reach(model: Node3D, is_room := false) -> void:
	for part: VisualInstance3D in model.find_children("*", "VisualInstance3D", true, false):
		var light := part as Light3D
		if light != null:
			light.light_cull_mask = INDOORS if light.light_cull_mask & BakedMachines.LAYER else ROOM
		part.layers |= (INDOORS | ROOM) if is_room else INDOORS
