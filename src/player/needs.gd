class_name Needs
extends RefCounted
## The player's three needs (shown as oxygen, warmth and hunger). Pure state and rates;
## rates come from the `needs` block of tuning.json and the night drains from the `day` block.
## Values clamp to 0..MAX (oxygen to 0..`o2_max`); `Respawn` ends the unit when oxygen or warmth reaches 0.
##
## Implements: design/game-brief.md (Features 2, Challenge).

## Full value of every need, and the oxygen capacity before the bigger tank.
const MAX := 100.0

var o2: float = MAX
var warmth: float = MAX
var hunger: float = MAX
## Oxygen capacity; the bigger tank raises it. Warmth and hunger stay at `MAX`.
var o2_max: float = MAX
## Reach, in metres, of the nutrient dispenser.
var dispenser_range: float
## Radius, in metres, around an oxygen generator inside which oxygen refills.
var o2gen_radius: float
## Radius, in metres, around a heater inside which warmth refills.
var heater_radius: float
## Terraform stage (0-3); each stage shrinks the oxygen and warmth drains by `stage_relief`.
var stage: int = 0
## Night blend, 0 (day) to 1 (night), ramped over dusk and dawn; `DayNight` writes it. Warmth drains
## between its day and night rates by it, and the oxygen drain rises toward `o2_night_mult`.
var night: float = 0.0
## Storm blend, 0 (clear) to 1 (full storm); `DustStorm` writes it. Outdoor warmth drains up to
## `storm_warmth_mult` times faster by it.
var storm: float = 0.0
## Warmth drain multiplier at full storm (the storm size's `warmth_mult`, set by `DustStorm`).
var storm_warmth_mult: float = 1.0
## Warmth drain multiplier of the region the player stands in (a mountain region's wind-swept cold);
## each region's `NorthCap` writes it on the way in and out. Stacks with night and storm.
var region_warmth_mult: float = 1.0
## Warmth drain multiplier of the site the player is at (its preset `warmth_drain_mult`; 1 at home).
var site_warmth_mult: float = 1.0

var _o2_drain: float
var _o2_sprint_mult: float
var _o2_hungry_mult: float
var _o2_refill_pod: float
## Oxygen and warmth refill per second inside a sealed base room (`base.o2_refill`, `base.warmth_refill`).
var room_o2_refill: float = 0.0
var room_warmth_refill: float = 0.0
## Share of its life support the room the player stands in gets from its power grid (0..1); scales the room refills.
var room_share: float = 1.0
var _hunger_drain: float
var _o2_low_threshold: float
var _o2gen_refill: float
var _heater_refill: float
var _stage_relief: float
var _warmth_refill_pod: float
var _warmth_drain_day: float
var _warmth_drain_night: float
var _o2_night_mult: float


## Reads rates from the `needs` tuning block and the night drains from the `day` block.
func _init(cfg: Dictionary, day: Dictionary) -> void:
	_o2_drain = cfg["o2_drain"]
	_o2_sprint_mult = cfg["o2_sprint_mult"]
	_o2_hungry_mult = cfg["o2_hungry_mult"]
	_o2_refill_pod = cfg["o2_refill_pod"]
	_hunger_drain = cfg["hunger_drain"]
	_o2_low_threshold = cfg["o2_low_threshold"]
	dispenser_range = cfg["dispenser_range"]
	_o2gen_refill = cfg["o2gen_refill"]
	o2gen_radius = cfg["o2gen_radius"]
	_heater_refill = cfg["heater_refill"]
	heater_radius = cfg["heater_radius"]
	_stage_relief = cfg["stage_relief"]
	_warmth_refill_pod = cfg["warmth_refill_pod"]
	_warmth_drain_day = day["warmth_drain_day"]
	_warmth_drain_night = day["warmth_drain_night"]
	_o2_night_mult = day["o2_night_mult"]


## Advances the needs by `delta` seconds. Oxygen refills inside the pod and drains
## outdoors (faster when sprinting, at night or when hunger is empty); hunger always drains.
## Inside an oxygen generator's field oxygen refills instead of draining. Warmth refills inside
## the pod, a sealed base room (`in_room`, at the room rates) or a heater's field and otherwise drains, much faster at night and in a storm, and faster on the cap.
func update(delta: float, indoors: bool, sprinting: bool, in_o2_field: bool = false, in_heat_field: bool = false,
		in_room: bool = false) -> void:
	if indoors:
		o2 += _o2_refill_pod * delta
	elif in_room:
		o2 += room_o2_refill * room_share * delta
	elif in_o2_field:
		o2 += _o2gen_refill * delta
	else:
		var rate := _o2_drain
		if sprinting:
			rate *= _o2_sprint_mult
		if hunger <= 0.0:
			rate *= _o2_hungry_mult
		rate *= lerpf(1.0, _o2_night_mult, night)
		o2 -= rate * drain_factor() * delta
	if indoors:
		warmth += _warmth_refill_pod * delta
	elif in_room:
		warmth += room_warmth_refill * room_share * delta
	elif in_heat_field:
		warmth += _heater_refill * delta
	else:
		warmth -= lerpf(_warmth_drain_day, _warmth_drain_night, night) * lerpf(1.0, storm_warmth_mult, storm) * region_warmth_mult * site_warmth_mult \
			* drain_factor() * delta
	hunger -= _hunger_drain * delta
	warmth = clampf(warmth, 0.0, MAX)
	o2 = clampf(o2, 0.0, o2_max)
	hunger = clampf(hunger, 0.0, MAX)


## Multiplier on the oxygen and warmth drains at the current terraform stage. Refills are not scaled.
func drain_factor() -> float:
	return 1.0 - _stage_relief * stage


## Refills hunger to full.
func refuel() -> void:
	hunger = MAX


## Restores `amount` hunger (eating), capped at full.
func eat(amount: float) -> void:
	hunger = minf(hunger + amount, MAX)


## Refills every need to full (a fresh suit unit).
func refill() -> void:
	o2 = o2_max
	warmth = MAX
	hunger = MAX


## True while oxygen is under the low threshold (the HUD glitches its labels).
func is_o2_low() -> bool:
	return o2 < _o2_low_threshold
