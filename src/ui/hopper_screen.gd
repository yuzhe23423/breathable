class_name HopperScreen
extends TransferScreen
## The hopper screen: the transfer screen on the hopper's cargo hold, with the methalox tank (a gauge that is also a
## drop target) and the FLY button above the hold grid. Click and Shift-click move stacks between the backpack and
## the hold as on the transfer screen. Right-click pours that stack into the tank (Shift-right-click every stack of
## it), as much as fits, and clicking the tank pours all methalox from the backpack, then from the hold. Right-clicking
## a heavy tank fits it (`Hopper.fit_heavy`), raising the tank to `tank_heavy`, once. Any other item is refused with
## `tank_only_message`, shown on the gauge itself (the HUD's message line sits behind the panel); tank fuel never
## comes back out. FLY hands the hold to `on_fly` (the globe); without one it is drawn
## disabled. Display and input only; `Hopper` owns the tank rule and `Storage` the moves.
##
## Implements: design/gdd/mars-travel.md (rule 7).

const LABEL_LINE := 24.0
const GAUGE_HEIGHT := 18.0
const BUTTON_HEIGHT := 30.0
const BAND_GAP := 8.0
const DISABLED_FILL := Color(1.0, 1.0, 1.0, 0.05)
const DISABLED_EDGE := Color(0.66, 0.61, 0.56, 0.45)

## Called with the hold unit when FLY is clicked; FLY is drawn disabled while it is unset.
var on_fly: Callable

var _cfg: Dictionary = {}
var _over_tank := false
var _over_fly := false
var _notice: String = ""
var _notice_left: float = 0.0
var _notice_good := false


## Takes the `travel` tuning block (tank size, fuel item, the screen's texts and messages).
func use_travel(cfg: Dictionary) -> void:
	_cfg = cfg


## Pours the stack at `at` ((side, slot): side 0 the backpack, 1 the hold) into the tank, or every stack of that
## material on that side when `every`, as much as fits. A non-fuel item or a full tank shows its message. Returns
## how much went in.
func pour_slot(at: Vector2i, every: bool) -> int:
	if at.x < 0:
		return 0
	var from := _backpack if at.x == 0 else _box()
	var type: String = from.slots[at.y]["type"]
	if type == "":
		return 0
	if type == _cfg["heavy_tank_item"]:
		fit_heavy(from)
		return 0
	if not Hopper.tank_takes(type, _cfg):
		_refuse(_cfg["tank_only_message"])
		return 0
	var taken := Hopper.pour(unit["entry"], from.count(type) if every else int(from.slots[at.y]["count"]), _cfg)
	if taken == 0:
		_refuse(_cfg["tank_full_message"])
	elif every:
		from.remove(type, taken)
	else:
		from.remove_at(at.y, taken)
	return taken


## Pours all the fuel item from the backpack, then from the hold, into the tank, as much as fits; with none to pour
## it shows the fuel-only message, with a full tank the tank-full one. Returns how much went in.
func pour_all() -> int:
	var fuel: String = _cfg["fuel_item"]
	if _backpack.count(fuel) + _box().count(fuel) == 0:
		_refuse(_cfg["tank_only_message"])
		return 0
	var taken := 0
	for from: Backpack in [_backpack, _box()]:
		taken += from.remove(fuel, Hopper.pour(unit["entry"], from.count(fuel), _cfg))
	if taken == 0:
		_refuse(_cfg["tank_full_message"])
	return taken


## Fits a heavy tank from `from` (the backpack or the hold) and says so on the gauge, or that one is already fitted.
## Returns true when it was fitted.
func fit_heavy(from: Backpack) -> bool:
	if not Hopper.fit_heavy(unit["entry"], from, _cfg):
		_refuse(_cfg["heavy_already_message"])
		return false
	_refuse(_cfg["heavy_fitted_format"] % Hopper.tank_max(unit["entry"], _cfg), true)
	return true


# Shows `text` over the tank gauge for `PlayerHud.MESSAGE_SECONDS`, in green when `good`, else in red.
func _refuse(text: String, good: bool = false) -> void:
	_notice = text
	_notice_good = good
	_notice_left = PlayerHud.MESSAGE_SECONDS


func _process(delta: float) -> void:
	_notice_left = maxf(_notice_left - delta, 0.0)
	super._process(delta)


func _store_top() -> float:
	return LABEL_LINE + GAUGE_HEIGHT + BAND_GAP + BUTTON_HEIGHT + 2.0 * BAND_GAP


func _footer() -> String:
	return _cfg["hold_footer_text"]


func _gauge_rect() -> Rect2:
	var x := _store_x()
	return Rect2(x, _rect.position.y + _header() + LABEL_LINE, _rect.end.x - PAD - x, GAUGE_HEIGHT)


# The tank's click target: its level line and gauge.
func _tank_rect() -> Rect2:
	var gauge := _gauge_rect()
	return Rect2(gauge.position.x, gauge.position.y - LABEL_LINE, gauge.size.x, gauge.size.y + LABEL_LINE)


func _fly_rect() -> Rect2:
	var gauge := _gauge_rect()
	return Rect2(gauge.position.x, gauge.end.y + BAND_GAP, gauge.size.x, BUTTON_HEIGHT)


func _unhandled_input(event: InputEvent) -> void:
	if not is_open:
		return
	if event is InputEventMouseMotion:
		_over_tank = _tank_rect().has_point(event.position)
		_over_fly = _fly_rect().has_point(event.position)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT \
			and _tank_rect().has_point(event.position):
		pour_all()
		get_viewport().set_input_as_handled()
		return
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT \
			and _fly_rect().has_point(event.position) and on_fly.is_valid():
		get_viewport().set_input_as_handled()
		on_fly.call(unit)
		return
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		pour_slot(_slot_at(event.position), event.shift_pressed)
		get_viewport().set_input_as_handled()
		return
	super._unhandled_input(event)


func _draw() -> void:
	super._draw()
	if not is_open:
		return
	var font := ThemeDB.fallback_font
	var gauge := _gauge_rect()
	var tank := Hopper.tank_of(unit["entry"])
	var tank_max := Hopper.tank_max(unit["entry"], _cfg)
	PlayerHud.draw_label(self, font, Vector2(gauge.position.x, gauge.position.y - 7.0),
		PlayerHud.fit_text(font, _cfg["tank_format"] % [tank, tank_max], gauge.size.x, NAME_SIZE), PlayerHud.INK, NAME_SIZE)
	draw_rect(gauge, BAR_BACK)
	draw_rect(Rect2(gauge.position, Vector2(gauge.size.x * clampf(float(tank) / maxi(tank_max, 1), 0.0, 1.0),
		gauge.size.y)), _colors.get(_cfg["fuel_item"], PlayerHud.INK))
	if _over_tank:
		draw_rect(gauge, PlayerHud.MARKER_COLOR, false, 2.0)
	else:
		draw_rect(gauge, RULE, false, 1.0)
	if _notice_left > 0.0:
		draw_rect(gauge, PANEL)
		var tone := PlayerHud.CODE_GREEN if _notice_good else PlayerHud.REFUSE_RED
		draw_rect(gauge, tone, false, 2.0)
		PlayerHud.draw_label(self, font, Vector2(gauge.position.x, gauge.end.y - 3.0),
			PlayerHud.fit_text(font, _notice, gauge.size.x - 8.0, SMALL_SIZE), tone, SMALL_SIZE,
			HORIZONTAL_ALIGNMENT_CENTER, gauge.size.x)
	var fly := _fly_rect()
	var active := on_fly.is_valid()
	draw_rect(fly, SELECT_FILL if active else DISABLED_FILL)
	draw_rect(fly, (PlayerHud.MARKER_COLOR if _over_fly else RULE) if active else DISABLED_EDGE, false,
		2.0 if active and _over_fly else 1.0)
	PlayerHud.draw_label(self, font, Vector2(fly.position.x, fly.end.y - 9.0),
		PlayerHud.fit_text(font, _cfg["fly_text"], fly.size.x - 8.0, SMALL_SIZE + 1), PlayerHud.INK if active else GREY,
		SMALL_SIZE + 1,
		HORIZONTAL_ALIGNMENT_CENTER, fly.size.x)
	if _over_tank and _hover.x < 0:
		PlayerHud.draw_label(self, font, Vector2(gauge.position.x, _rect.end.y - FOOTER_HEIGHT - 6.0),
			PlayerHud.fit_text(font, _cfg["tank_hint_text"], _rect.end.x - PAD - gauge.position.x, SMALL_SIZE),
			PlayerHud.INK, SMALL_SIZE)
