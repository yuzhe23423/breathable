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
## Radius, in metres, around an oxygen generator inside which oxygen refills.
var o2gen_radius: float
## Radius, in metres, around a heater inside which warmth refills.
var heater_radius: float
## Terraform stage (0-3); each stage shrinks the oxygen and warmth drains by `stage_relief`.
var stage: int = 0

var _o2_drain: float
var _o2_sprint_mult: float
var _o2_hungry_mult: float
var _o2_refill_hab: float
var _hunger_drain: float
var _o2_low_threshold: float
var _o2gen_refill: float
var _heater_refill: float
var _stage_relief: float


## Reads rates from the `needs` tuning block.
func _init(cfg: Dictionary) -> void:
	_o2_drain = cfg["o2_drain"]
	_o2_sprint_mult = cfg["o2_sprint_mult"]
	_o2_hungry_mult = cfg["o2_hungry_mult"]
	_o2_refill_hab = cfg["o2_refill_hab"]
	_hunger_drain = cfg["hunger_drain"]
	_o2_low_threshold = cfg["o2_low_threshold"]
	dispenser_range = cfg["dispenser_range"]
	_o2gen_refill = cfg["o2gen_refill"]
	o2gen_radius = cfg["o2gen_radius"]
	_heater_refill = cfg["heater_refill"]
	heater_radius = cfg["heater_radius"]
	_stage_relief = cfg["stage_relief"]


## Advances the needs by `delta` seconds. Oxygen refills inside the habitat and drains
## outdoors (faster when sprinting or when hunger is empty); hunger always drains.
## Inside an oxygen generator's field oxygen refills instead of draining; inside a heater's
## field warmth refills.
func update(delta: float, indoors: bool, sprinting: bool, in_o2_field: bool = false, in_heat_field: bool = false) -> void:
	if indoors:
		o2 += _o2_refill_hab * delta
	elif in_o2_field:
		o2 += _o2gen_refill * delta
	else:
		var rate := _o2_drain
		if sprinting:
			rate *= _o2_sprint_mult
		if hunger <= 0.0:
			rate *= _o2_hungry_mult
		o2 -= rate * drain_factor() * delta
	if in_heat_field:
		warmth += _heater_refill * delta
	hunger -= _hunger_drain * delta
	warmth = clampf(warmth, 0.0, MAX)
	o2 = clampf(o2, 0.0, MAX)
	hunger = clampf(hunger, 0.0, MAX)


## Multiplier on the oxygen and warmth drains at the current terraform stage. Refills are not scaled.
## The warmth drain (story 008) must multiply by this too.
func drain_factor() -> float:
	return 1.0 - _stage_relief * stage


## Refills hunger to full.
func refuel() -> void:
	hunger = MAX


## True while oxygen is under the low threshold (the HUD glitches its labels).
func is_o2_low() -> bool:
	return o2 < _o2_low_threshold
