class_name Needs
extends RefCounted
## The player's three needs (shown as oxygen, warmth and hunger). Pure state and rates;
## rates come from the `needs` block of tuning.json. Values clamp to 0..MAX and nothing
## happens at zero yet (story 009); warmth does not drain yet (story 008).
##
## Implements: design/game-brief.md (Features 2, Challenge).

## Full value of every need.
const MAX := 100.0

var o2: float = MAX
var warmth: float = MAX
var hunger: float = MAX
## Reach, in metres, of the nutrient dispenser.
var dispenser_range: float

var _o2_drain: float
var _o2_sprint_mult: float
var _o2_hungry_mult: float
var _o2_refill_hab: float
var _hunger_drain: float
var _o2_low_threshold: float


## Reads rates from the `needs` tuning block.
func _init(cfg: Dictionary) -> void:
	_o2_drain = cfg["o2_drain"]
	_o2_sprint_mult = cfg["o2_sprint_mult"]
	_o2_hungry_mult = cfg["o2_hungry_mult"]
	_o2_refill_hab = cfg["o2_refill_hab"]
	_hunger_drain = cfg["hunger_drain"]
	_o2_low_threshold = cfg["o2_low_threshold"]
	dispenser_range = cfg["dispenser_range"]


## Advances the needs by `delta` seconds. Oxygen refills inside the habitat and drains
## outdoors (faster when sprinting or when hunger is empty); hunger always drains.
func update(delta: float, indoors: bool, sprinting: bool) -> void:
	if indoors:
		o2 += _o2_refill_hab * delta
	else:
		var rate := _o2_drain
		if sprinting:
			rate *= _o2_sprint_mult
		if hunger <= 0.0:
			rate *= _o2_hungry_mult
		o2 -= rate * delta
	hunger -= _hunger_drain * delta
	o2 = clampf(o2, 0.0, MAX)
	hunger = clampf(hunger, 0.0, MAX)


## Refills hunger to full.
func refuel() -> void:
	hunger = MAX


## True while oxygen is under the low threshold (the HUD glitches its labels).
func is_o2_low() -> bool:
	return o2 < _o2_low_threshold
