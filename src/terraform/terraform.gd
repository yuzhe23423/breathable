class_name Terraform
extends Node
## The terraform meter: the single source of truth for the planet's 0-100 progress. Every running placed machine
## at every site adds its own per-second rate (the current site's live, scaled by its storm; each away site's at the
## shares it was left with), shrunk as the meter nears 100. It owns the stage (0-3), announces
## stages, every milestone step and completion, pushes the world look when the percent has moved,
## and is the only writer of the HUD's terraform fields.
##
## Implements: design/game-brief.md (Features item 5, Look and references), story 005;
## design/gdd/mars-travel.md (rules 14 and 16), story 046.

## Emitted when the stage index (0-3) changes.
signal stage_changed(stage: int)
## Emitted for each milestone step (5, 10, ... 100) passed, in order.
signal milestone_reached(percent: int)
## Emitted once, the first time the meter reaches 100.
signal completed
## Emitted after the world look has been applied for `percent` (the meter moved past `look_epsilon`,
## a stage changed or `jump_to`).
signal look_applied(percent: float)

## Full meter.
const MAX := 100.0

## Terraform progress, 0..100.
var percent: float = 0.0
## Stage index 0-3 for `percent`.
var stage: int = 0
## Scale on what the placed machines add per second (1 normally, less in a dust storm; `DustStorm`
## writes it). The boost for placing a machine goes through `add` and is not scaled.
var machine_rate_mult: float = 1.0

var _cfg: Dictionary
var _machines: Machines
var _away: Array[Machines] = []
var _offset: float = 0.0
var _hud: PlayerHud
var _look: WorldLook
var _thresholds: Array
var _step: int
var _next_milestone: int
var _applied: float = -1.0
var _done: bool = false


## `cfg` is the `terraform` tuning block. The meter reads `machines`, writes `hud` and drives `look`.
func setup(cfg: Dictionary, machines: Machines, hud: PlayerHud, look: WorldLook) -> void:
	_cfg = cfg
	_machines = machines
	_hud = hud
	_look = look
	_thresholds = cfg["stage_thresholds"]
	_step = int(cfg["milestone_step"])
	_next_milestone = _step
	_publish(true)


## Display name of stage `index`.
## Applies the planet % to site `look` from now on (`SiteManager.site_changed`), at once, moved by the site's
## `temperature_offset` (`AwaySim.effective_percent`).
func set_look(look: WorldLook, temperature_offset: float = 0.0) -> void:
	_look = look
	_offset = temperature_offset
	_publish(true)


## Counts `current` (the site in the tree) live and the machines of every site in `away` at their frozen state.
func set_machines(current: Machines, away: Array[Machines]) -> void:
	_machines = current
	_away = away


func stage_name(index: int) -> String:
	return _cfg["stage_names"][index]


## Adds `amount` percent (clamped to 0..100) and fires any signals it passes.
func add(amount: float) -> void:
	_set_percent(percent + amount, true)


## Sets the meter to `value` and applies the look at once, firing no signals (debug and evidence).
func jump_to(value: float) -> void:
	_set_percent(value, false)
	_publish(true)


func _process(delta: float) -> void:
	var rates: Dictionary = _cfg["rates"]
	var scale := 1.0 - float(_cfg["resistance"]) * percent / MAX
	var gain := 0.0
	for entry: Dictionary in _machines.list:
		if entry.get("running", true):
			gain += float(rates[entry["id"]]) * float(entry.get("share", 1.0)) * Boosts.mult_of(entry)
	var away := 0.0
	for machines: Machines in _away:
		away += AwaySim.terraform_gain(AwaySim.machine_rates(machines.list, rates), 1.0)
	if gain > 0.0 or away > 0.0:
		_set_percent(percent + gain * scale * machine_rate_mult * delta + away * scale * delta, true)


func _set_percent(value: float, announce: bool) -> void:
	percent = clampf(value, 0.0, MAX)
	var new_stage := 0
	for threshold: float in _thresholds:
		if percent >= threshold:
			new_stage += 1
	if announce:
		var changed := new_stage != stage
		stage = new_stage
		_publish(changed or absf(percent - _applied) > float(_cfg["look_epsilon"]) or (percent >= MAX and _applied < MAX))
		if changed:
			stage_changed.emit(stage)
		while _next_milestone <= int(MAX) and percent >= _next_milestone:
			milestone_reached.emit(_next_milestone)
			_next_milestone += _step
		if percent >= MAX and not _done:
			_done = true
			completed.emit()
	else:
		stage = new_stage
		_next_milestone = (floori(percent / _step) + 1) * _step
		_done = percent >= MAX


func _publish(force: bool) -> void:
	_hud.terraform_percent = percent
	_hud.terraform_stage_name = stage_name(stage)
	if force:
		_applied = percent
		_look.apply(AwaySim.effective_percent(percent, _offset))
		look_applied.emit(percent)
