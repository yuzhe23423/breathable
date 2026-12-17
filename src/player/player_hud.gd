class_name PlayerHud
extends Control
## First-person overlay inside the visor: aim ticks, compass, need bars (labels glitch to
## green code text at low oxygen), heart rate, terraform and carried-materials panels,
## the interaction prompt and message, and the screen marker that points at a world
## target (the first ice outcrop). It only displays state; it owns none of it.
##
## Implements: design/game-brief.md (First minute, Look and references: the visor).

const MARGIN := 84.0
const INSET := 68.0
const TEXT_SIZE := 18
const INK := Color("fff1dc")
const SHADOW := Color(0.1, 0.05, 0.03, 0.8)
const PANEL := Color(0.08, 0.05, 0.04, 0.6)
const MARKER_COLOR := Color("ff9a3c")
const MARKER_SIZE := 11.0
const CODE_GREEN := Color("5dff7a")
const REFUSE_RED := Color("ff6a5a")
const BAR_BACK := Color(0.0, 0.0, 0.0, 0.6)
const NORMAL_LABELS: Array[String] = ["OXYGEN", "WARMTH", "HUNGER"]
const CODE_LABELS: Array[String] = ["PWR", "TEMP.CORE", "CELL"]
const BAR_COLORS: Array[Color] = [Color("7fe8ff"), Color("ff9a3c"), Color("e8d35a")]
const GLITCH_CHARS := "01#%$/\\<>_=*"
const GLITCH_STEP := 0.08
const GLITCH_CHANCE := 0.18
const GLITCH_SHIFT := 3.0
const ROW_HEIGHT := 30.0
const LABEL_WIDTH := 120.0
const BAR_WIDTH := 170.0
const BAR_HEIGHT := 14.0
const COMPASS_HALF_WIDTH := 170.0
const COMPASS_TOP := 44.0
const COMPASS_HEIGHT := 44.0
## Height of the compact vitals strip the full screens draw in their header.
const VITALS_ROW := 22.0
const VITALS_SIZE := 13
const VITALS_LABEL := 64.0
const VITALS_BAR := 8.0
const VITALS_GAP := 16.0
const COMPASS_SPAN_DEG := 60.0
const MESSAGE_SECONDS := 2.5
const BANNER_PAD := 14.0
const BANNER_ASCENT := 24.0
const LINE_HEIGHT := 22.0
## Materials always listed in the counts panel (ice, iron, rock, sulfur), carried or not.
const ALWAYS_COUNTS := 4
## Lowest the counts panel reaches, as a fraction of the screen height (clear of the needs panel).
const COUNTS_MAX_HEIGHT := 0.66
const MORE_FORMAT := "+%d more"
const CAPTION_HEIGHT := 22.0
const COMPASS_POINTER := 10.0
## Keys of tuning.json `hud`, the HUD layout (validated by the crater).
const LAYOUT_KEYS: Array[String] = ["visor_padding", "band_gap", "banner_max_width", "banner_max_lines",
	"message_y", "prompt_y", "placement_y", "toast_max_visible", "toast_max_width"]
const NIGHT_INK := Color("9fb7ff")
const SUN_YELLOW := Color("ffd27a")
const CLOCK_WIDTH := 180.0
const GLYPH_RADIUS := 7.0
const STORM_LINE_GAP := 6.0
const HOLD_BAR_HEIGHT := 4.0
## Narrowest free space right of an open menu panel that the prompt rows move into.
const MIN_SIDE_ROW_WIDTH := 240.0

## World node the marker points at; no marker is drawn once it is freed.
var marker_target: Node3D
## Text shown beside the marker distance.
var marker_label: String = ""
## The dropped cache; a second marker points at it while it is set and not freed.
var cache_target: Node3D
## Text shown beside the cache marker distance.
var cache_label: String = ""
## Resource nodes, one marker each while not freed.
var node_targets: Array[Node3D] = []
## Text shown beside each node marker distance.
var node_label: String = ""
## How many of the nearest resource nodes get a caption (label and distance); the rest show only the
## diamond, as does a node whose caption would overlap one already drawn.
var node_captions: int = 2
## Map pins, each [world node, caption]; every one gets a captioned marker in `pin_color`.
var pin_targets: Array = []
## Colour of the pin markers (`map.pin_color`).
var pin_color: Color = MARKER_COLOR
## Camera used to project the marker.
var camera: Camera3D
## The needs shown on the bars.
var needs: Needs
## Compass bearing in degrees, clockwise from north (-z).
var heading_deg: float = 0.0
## Terraform progress shown as a percentage; `Terraform` is its only writer.
var terraform_percent: float = 0.0
## Name of the current terraform stage, shown beside the percentage; `Terraform` writes it.
var terraform_stage_name: String = ""
## Shows the dispenser prompt (`refuel_text`) while true.
var refuel_prompt: bool = false
## The dispenser prompt text, from clues.json.
var refuel_text: String = ""
## Shows the "E  TERMINAL LOG" prompt while true.
var terminal_prompt: bool = false
## Prompt to open the storage at hand ("E  OPEN HABITAT LOCKER"); blank hides it. `Player` writes it.
var storage_prompt: String = ""
## Prompt to collect a machine's store ("E  COLLECT 3 METHALOX"); blank hides it. `PowerGrid` writes it.
var collect_prompt: String = ""
## The deconstruct hold prompt ("HOLD X  DECONSTRUCT HEATER"), or "" when not aiming at a built machine.
var deconstruct_prompt: String = ""
## How far the deconstruct hold has gone (0-1), drawn as a bar under its prompt; negative while not held.
var deconstruct_progress: float = -1.0
## Objective hint line under the compass; blank hides it. The build menu drives it.
var objective_hint: String = ""
## Shorter form of `objective_hint`, shown instead when the full one needs more than `banner_max_lines` lines.
var objective_hint_short: String = ""
## Base room line (SEALED or what is missing) while standing in a room; blank hides it.
var room_status: String = ""
## True when `room_status` reports a sealed room (green), false for something missing (red).
var room_sealed: bool = false
## Placement status line under the crosshair; blank hides it.
var placement_note: String = ""
## True when the placement note says the spot is valid (green), false for a reason (red).
var placement_ok: bool = false
## Screen rectangle of the open build menu, so the world marker keeps out of it.
var build_menu_rect: Rect2 = Rect2()
## Time of day, 0..1 from midnight, shown as a 24 h clock; `DayNight` writes it and the two below.
var time_of_day: float = 0.0
## Sol number shown beside the clock.
var sol: int = 1
## True between sunset and sunrise (moon glyph and blue text).
var is_night: bool = false
## Storm line under the clock ("STORM IN 0:45 · HEAVY"); blank hides it. `DustStorm` writes it through the crater.
var storm_line: String = ""
## The biome underfoot on the spherical Mars, shown under the clock; empty hides it (the flat sites).
var biome_line: String = ""
## True while the storm line is the active storm (red) rather than the forecast (orange).
var storm_line_alert: bool = false
## Power gauge line near a grid ("POWER 9.0 / 12.0 kW"); blank hides the gauge. `PowerGrid` writes it.
var power_line: String = ""
## Battery line under the power gauge ("BATTERY 45%" or "NO BATTERY").
var battery_line: String = ""
## Grid battery charge 0..1 drawn as a bar, or -1 with no battery.
var battery_fill: float = -1.0
## Message-band warning while the grid's life support is short ("POWER LOW"); blank hides it.
var power_alert: String = ""
## The toast stack, laid out in the free band under the objective banner; markers keep out of its notes.
var toasts: ToastStack
## Returns true while the player is under the pod dome or in a shelter; world markers are hidden then.
var sheltered: Callable

var _layout: Dictionary = {}
var _order: Array[String] = []
var _labels: Dictionary = {}
var _colors: Dictionary = {}
var _counts: Dictionary = {}
var _build_menu_open: bool = false
var _screen_open: bool = false
var _message: String = ""
var _message_left: float = 0.0
var _glitch_rng := RandomNumberGenerator.new()
var _glitch_clock: float = 0.0
var _glitch_text: Array[String] = ["", "", ""]
var _glitch_shift: Array[float] = [0.0, 0.0, 0.0]


## Takes the material table (deposit types and made items) so counts show each one's name and colour, and the
## layout values (tuning.json `hud`, keys `LAYOUT_KEYS`).
func setup(types: Dictionary, layout: Dictionary) -> void:
	_layout = layout
	for type: String in types:
		_order.append(type)
		_labels[type] = types[type]["label"]
		_colors[type] = Color(types[type]["color"])
		_counts[type] = 0


## The materials the counts list shows: the first `ALWAYS_COUNTS` (the crater's starting materials) and every
## other one carried.
func _shown_counts() -> Array[String]:
	var shown: Array[String] = []
	for i in _order.size():
		if i < ALWAYS_COUNTS or int(_counts[_order[i]]) > 0:
			shown.append(_order[i])
	return shown


## Updates one carried count.
func set_count(type: String, count: int) -> void:
	_counts[type] = count


## The carried-materials panel is hidden while the build menu is open.
func set_build_menu_open(open: bool) -> void:
	_build_menu_open = open


## A full screen (build, backpack, storage, fabricator) is open or closed. While one is open the counts list,
## needs, HR, terraform and clock panels, toasts and world markers hide (the screen shows `draw_vitals` instead);
## closing restores them.
func set_screen_open(open: bool) -> void:
	_screen_open = open
	_build_menu_open = open


## The space a full screen may fill: the visor's safe opening below the compass band, `max_fraction` of its
## width wide and centred.
func screen_area(max_fraction: float) -> Rect2:
	var safe := _safe_rect()
	var top := COMPASS_TOP + COMPASS_HEIGHT + COMPASS_POINTER + float(_layout["band_gap"])
	var width := safe.size.x * max_fraction
	return Rect2(safe.get_center().x - width * 0.5, top, width, maxf(safe.end.y - top, 0.0))


## A panel of `panel_size` centred in `area`, both ways (pixel-snapped).
static func place_screen(area: Rect2, panel_size: Vector2) -> Rect2:
	return Rect2((area.get_center() - panel_size * 0.5).floor(), panel_size)


## Draws the compact oxygen / warmth / hunger strip across `rect`: each need's label and a small bar in the needs
## panel's colours with its live value (the label turns green while oxygen is low).
func draw_vitals(canvas: CanvasItem, font: Font, rect: Rect2) -> void:
	var values: Array[float] = [0.0, 0.0, 0.0]
	var full: Array[float] = [Needs.MAX, Needs.MAX, Needs.MAX]
	var low := needs != null and needs.is_o2_low()
	if needs != null:
		values = [needs.o2, needs.warmth, needs.hunger]
		full[0] = needs.o2_max
	var cell := (rect.size.x + VITALS_GAP) / 3.0
	var mid := rect.get_center().y
	for i in 3:
		var x := rect.position.x + i * cell
		draw_label(canvas, font, Vector2(x, mid + 5.0), NORMAL_LABELS[i], CODE_GREEN if low and i == 0 else INK, VITALS_SIZE)
		var bar := Rect2(x + VITALS_LABEL, mid - VITALS_BAR * 0.5, maxf(cell - VITALS_GAP - VITALS_LABEL, 8.0), VITALS_BAR)
		canvas.draw_rect(bar, BAR_BACK)
		canvas.draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(values[i] / full[i], 0.0, 1.0), bar.size.y)),
			BAR_COLORS[i])
		canvas.draw_rect(bar, INK, false, 1.0)


## Shows `text` on screen for `seconds`.
func show_message(text: String, seconds: float = MESSAGE_SECONDS) -> void:
	_message = text
	_message_left = seconds


func _process(delta: float) -> void:
	_message_left = maxf(_message_left - delta, 0.0)
	_glitch_clock -= delta
	if _glitch_clock <= 0.0:
		_glitch_clock = GLITCH_STEP
		for i in CODE_LABELS.size():
			var text := ""
			for c in CODE_LABELS[i]:
				text += GLITCH_CHARS[_glitch_rng.randi() % GLITCH_CHARS.length()] if _glitch_rng.randf() < GLITCH_CHANCE else c
			_glitch_text[i] = text
			_glitch_shift[i] = _glitch_rng.randf_range(-GLITCH_SHIFT, GLITCH_SHIFT) if _glitch_rng.randf() < 0.4 else 0.0
	queue_redraw()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var center := size * 0.5
	for dir in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		draw_line(center + dir * 6.0, center + dir * 12.0, SHADOW, 4.0)
		draw_line(center + dir * 6.0, center + dir * 12.0, INK, 2.0)
	var panels: Array[Rect2] = [
		Rect2(size.x * 0.5 - COMPASS_HALF_WIDTH - 10.0, COMPASS_TOP, COMPASS_HALF_WIDTH * 2.0 + 20.0, COMPASS_HEIGHT),
		Rect2(INSET, size.y - INSET - 3.0 * ROW_HEIGHT - 16.0, 14.0 + LABEL_WIDTH + _o2_bar_width() + 14.0, 3.0 * ROW_HEIGHT + 16.0),
		Rect2(size.x - INSET - 310.0, MARGIN - 26.0, 310.0, 58.0),
		Rect2(size.x - INSET - 150.0, size.y - INSET - 34.0, 150.0, 34.0),
		Rect2(size.x - INSET - CLOCK_WIDTH, MARGIN + 40.0, CLOCK_WIDTH, 34.0)]
	_draw_compass(font, panels[0])
	if not _screen_open:
		_draw_needs(font, panels[1])
		_draw_terraform(font, panels[2])
		_draw_clock(font, panels[4])
		draw_rect(panels[3], PANEL)
		_text(font, panels[3].position + Vector2(14.0, 24.0), "HR -- bpm")
	var under_clock := panels[4]
	if biome_line != "" and not _screen_open:
		under_clock = _draw_line_panel(font, under_clock, biome_line, INK)
		panels.append(under_clock)
	if storm_line != "" and not _screen_open:
		under_clock = _draw_storm_line(font, under_clock)
		panels.append(under_clock)
	if power_line != "" and not _screen_open:
		panels.append(_draw_power(font, under_clock))
	if _build_menu_open:
		panels.append(build_menu_rect)
	else:
		var shown := _shown_counts()
		var room := maxi(int((size.y * COUNTS_MAX_HEIGHT - MARGIN) / 28.0), 1)
		var hidden := 0
		if shown.size() > room:
			hidden = shown.size() - room + 1
			shown.resize(room - 1)
		var rows := shown.size() + (1 if hidden > 0 else 0)
		var counts := Rect2(Vector2(MARGIN - 16.0, MARGIN - 26.0), Vector2(170.0, 28.0 * rows + 14.0))
		panels.append(counts)
		draw_rect(counts, PANEL)
		var y := MARGIN
		for type in shown:
			draw_diamond(self, Vector2(MARGIN, y - 6.0), 9.0, _colors[type])
			_text(font, Vector2(MARGIN + 18.0, y), "%s  %d" % [_labels[type], _counts[type]])
			y += 28.0
		if hidden > 0:
			_text(font, Vector2(MARGIN + 18.0, y), MORE_FORMAT % hidden)
	var gap: float = _layout["band_gap"]
	var safe := _safe_rect()
	var column := _top_column(panels, safe)
	var top := column.position.y
	if objective_hint != "" and not _build_menu_open:
		var hint := objective_hint
		var lines := int(_layout["banner_max_lines"])
		if objective_hint_short != "" and wrap_lines(font, hint, column.size.x - 2.0 * BANNER_PAD, TEXT_SIZE, lines + 1).size() > lines:
			hint = objective_hint_short
		var rect := _draw_banner(font, hint, Vector2(column.get_center().x, top + BANNER_ASCENT), column.size.x, MARKER_COLOR)
		panels.append(rect)
		top = rect.end.y + gap
	if toasts != null and _screen_open:
		toasts.layout(Rect2())
	elif toasts != null:
		panels.append_array(toasts.layout(Rect2(column.position.x, top, column.size.x, column.end.y - top)))
	var rows: Array = []
	if _message_left > 0.0:
		rows.append([_message, CODE_GREEN, _layout["message_y"]])
	if power_alert != "":
		rows.append([power_alert, REFUSE_RED, _layout["message_y"]])
	if room_status != "":
		rows.append([room_status, CODE_GREEN if room_sealed else REFUSE_RED, _layout["message_y"]])
	if refuel_prompt:
		rows.append([refuel_text, INK, _layout["prompt_y"]])
	if terminal_prompt:
		rows.append(["E  TERMINAL LOG", INK, _layout["prompt_y"]])
	elif storage_prompt != "":
		rows.append([storage_prompt, INK, _layout["prompt_y"]])
	elif collect_prompt != "":
		rows.append([collect_prompt, INK, _layout["prompt_y"]])
	if deconstruct_prompt != "":
		rows.append([deconstruct_prompt, INK, _layout["prompt_y"], deconstruct_progress])
	if placement_note != "":
		rows.append([placement_note, CODE_GREEN if placement_ok else REFUSE_RED, _layout["placement_y"]])
	var below := 0.0
	var row_width := minf(float(_layout["banner_max_width"]), safe.size.x)
	var row_x := center.x
	# An open menu panel on the left keeps the rows in the free space to its right when that space is wide enough.
	if _build_menu_open and build_menu_rect.size.x > 0.0 and safe.end.x - build_menu_rect.end.x - 2.0 * gap >= MIN_SIDE_ROW_WIDTH:
		row_width = minf(row_width, safe.end.x - build_menu_rect.end.x - 2.0 * gap)
		row_x = (build_menu_rect.end.x + safe.end.x) * 0.5
	for row: Array in rows:
		var baseline := maxf(size.y * float(row[2]), below + gap + BANNER_ASCENT)
		var rect := _draw_banner(font, row[0], Vector2(row_x, baseline), row_width, row[1])
		if row.size() > 3 and float(row[3]) >= 0.0:
			var track := Rect2(rect.position.x + BANNER_PAD, rect.end.y - HOLD_BAR_HEIGHT - 3.0,
				rect.size.x - 2.0 * BANNER_PAD, HOLD_BAR_HEIGHT)
			draw_rect(track, BAR_BACK)
			draw_rect(Rect2(track.position, Vector2(track.size.x * clampf(float(row[3]), 0.0, 1.0), track.size.y)), MARKER_COLOR)
		panels.append(rect)
		below = rect.end.y
	if camera != null and not _screen_open and not _is_sheltered():
		var markers: Array = [[marker_target, marker_label, false], [cache_target, cache_label, false]]
		var nodes := node_targets.filter(func(node: Node3D) -> bool: return is_instance_valid(node))
		var from := camera.global_position
		nodes.sort_custom(func(a: Node3D, b: Node3D) -> bool:
			return from.distance_squared_to(a.global_position) < from.distance_squared_to(b.global_position))
		for i in nodes.size():
			markers.append([nodes[i], node_label if i < node_captions else "", true])
		for pin: Array in pin_targets:
			markers.insert(0, [pin[0], pin[1], false, pin_color])
		var occupied: Array[Rect2] = []
		for marker: Array in markers:
			if is_instance_valid(marker[0]):
				_draw_marker(font, panels, safe, marker[0], marker[1], occupied, marker[2],
					marker[3] if marker.size() > 3 else MARKER_COLOR)


## The visor's inner opening shrunk by `visor_padding`: every HUD text and marker stays inside it.
func _safe_rect() -> Rect2:
	var pad: float = _layout["visor_padding"]
	return Rect2(VisorFrame.SIDE + pad, VisorFrame.TOP + pad,
		size.x - 2.0 * (VisorFrame.SIDE + pad), size.y - VisorFrame.TOP - VisorFrame.BOTTOM - 2.0 * pad)


## The free band below the compass, between the panels on the left and those on the right of the top half,
## down to the message row: the objective banner and the toasts stack in it.
func _top_column(panels: Array[Rect2], safe: Rect2) -> Rect2:
	var gap: float = _layout["band_gap"]
	var left := safe.position.x
	var right := safe.end.x
	for i in range(1, panels.size()):
		var panel := panels[i]
		if panel.position.y > size.y * 0.5 or panel.size == Vector2.ZERO:
			continue
		if panel.get_center().x < size.x * 0.5:
			left = maxf(left, panel.end.x + gap)
		else:
			right = minf(right, panel.position.x - gap)
	var top := panels[0].end.y + COMPASS_POINTER + gap
	var bottom := size.y * float(_layout["message_y"]) - BANNER_ASCENT - gap
	return Rect2(left, top, maxf(right - left, 0.0), maxf(bottom - top, 0.0))


func _is_sheltered() -> bool:
	return sheltered.is_valid() and sheltered.call()


func _draw_compass(font: Font, rect: Rect2) -> void:
	draw_rect(rect, PANEL)
	var cx := rect.get_center().x
	var step := 5.0
	for k in range(-14, 15):
		var bearing := (floorf(heading_deg / step) + k) * step
		var offset := bearing - heading_deg
		if absf(offset) > COMPASS_SPAN_DEG:
			continue
		var x := cx + offset / COMPASS_SPAN_DEG * COMPASS_HALF_WIDTH
		var wrapped := fposmod(bearing, 360.0)
		var long := is_zero_approx(fposmod(wrapped, 15.0))
		draw_line(Vector2(x, rect.position.y + 4.0), Vector2(x, rect.position.y + (16.0 if long else 10.0)), INK, 2.0)
		if is_zero_approx(fposmod(wrapped, 90.0)):
			var cardinal := "NESW"[int(wrapped / 90.0) % 4]
			_text(font, Vector2(x - 12.0, rect.end.y - 6.0), cardinal, INK, HORIZONTAL_ALIGNMENT_CENTER, 24.0)
	draw_colored_polygon(PackedVector2Array([
		Vector2(cx - 7.0, rect.end.y + 10.0), Vector2(cx + 7.0, rect.end.y + 10.0), Vector2(cx, rect.end.y + 1.0)]), MARKER_COLOR)


func _draw_needs(font: Font, rect: Rect2) -> void:
	draw_rect(rect, PANEL)
	var low := needs != null and needs.is_o2_low()
	var values: Array[float] = [0.0, 0.0, 0.0]
	var full: Array[float] = [Needs.MAX, Needs.MAX, Needs.MAX]
	if needs != null:
		values = [needs.o2, needs.warmth, needs.hunger]
		full[0] = needs.o2_max
	for i in 3:
		var baseline := rect.position.y + 28.0 + i * ROW_HEIGHT
		var x := rect.position.x + 14.0
		var label := NORMAL_LABELS[i]
		var color := INK
		if low:
			label = _glitch_text[i]
			color = CODE_GREEN
			x += _glitch_shift[i]
		_text(font, Vector2(x, baseline), label, color)
		var width := _o2_bar_width() if i == 0 else BAR_WIDTH
		var bar := Rect2(rect.position.x + 14.0 + LABEL_WIDTH, baseline - BAR_HEIGHT, width, BAR_HEIGHT)
		draw_rect(bar, BAR_BACK)
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * values[i] / full[i], bar.size.y)), BAR_COLORS[i])
		draw_rect(bar, INK, false, 1.5)


## Width of the oxygen bar: `BAR_WIDTH` per `Needs.MAX` of capacity, so a bigger tank draws a longer bar.
func _o2_bar_width() -> float:
	return BAR_WIDTH * (needs.o2_max if needs != null else Needs.MAX) / Needs.MAX


func _draw_terraform(font: Font, rect: Rect2) -> void:
	draw_rect(rect, PANEL)
	_text(font, rect.position + Vector2(14.0, 26.0), "TERRAFORM %d%%" % roundi(terraform_percent))
	_text(font, rect.position + Vector2(14.0, 26.0), terraform_stage_name, MARKER_COLOR,
		HORIZONTAL_ALIGNMENT_RIGHT, rect.size.x - 28.0)
	var bar := Rect2(rect.position + Vector2(14.0, 36.0), Vector2(rect.size.x - 28.0, 10.0))
	draw_rect(bar, BAR_BACK)
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(terraform_percent / 100.0, 0.0, 1.0), bar.size.y)), CODE_GREEN)
	draw_rect(bar, INK, false, 1.5)


func _draw_clock(font: Font, rect: Rect2) -> void:
	draw_rect(rect, PANEL)
	var at := rect.position + Vector2(14.0 + GLYPH_RADIUS, rect.size.y * 0.5)
	if is_night:
		var crescent := PackedVector2Array()
		for i in 13:
			var a := PI * 0.5 + PI * i / 12.0
			crescent.append(at + Vector2(cos(a), sin(a)) * GLYPH_RADIUS)
		for i in 13:
			var a := PI * 1.5 - PI * i / 12.0
			crescent.append(at + Vector2(cos(a) * GLYPH_RADIUS * 0.35, sin(a) * GLYPH_RADIUS))
		draw_colored_polygon(crescent, NIGHT_INK)
	else:
		draw_circle(at, GLYPH_RADIUS * 0.6, SUN_YELLOW)
		for i in 8:
			var dir := Vector2.from_angle(TAU * i / 8.0)
			draw_line(at + dir * GLYPH_RADIUS * 0.85, at + dir * GLYPH_RADIUS * 1.3, SUN_YELLOW, 2.0)
	var minutes := floori(time_of_day * 24.0 * 60.0)
	_text(font, rect.position + Vector2(24.0 + GLYPH_RADIUS * 2.0, 24.0),
		"SOL %d  %02d:%02d" % [sol, minutes / 60, minutes % 60], NIGHT_INK if is_night else INK)


## The storm panel under the panel `above`, same style, right-aligned and widened to fit its text.
func _draw_storm_line(font: Font, above: Rect2) -> Rect2:
	return _draw_line_panel(font, above, storm_line, REFUSE_RED if storm_line_alert else MARKER_COLOR)


## A one-line panel of `text` in `color` under the panel `above`, in the clock's style, right-aligned and widened to
## fit its text.
func _draw_line_panel(font: Font, above: Rect2, text: String, color: Color) -> Rect2:
	var width := maxf(CLOCK_WIDTH, font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, TEXT_SIZE).x + 28.0)
	var rect := Rect2(above.end.x - width, above.end.y + STORM_LINE_GAP, width, above.size.y)
	draw_rect(rect, PANEL)
	_text(font, rect.position + Vector2(14.0, 24.0), text, color)
	return rect


## The power gauge under the panel `above`, same style, right-aligned: supply / demand, then the battery line
## with its charge bar.
func _draw_power(font: Font, above: Rect2) -> Rect2:
	var bar_width := 56.0
	var width := maxf(CLOCK_WIDTH, maxf(font.get_string_size(power_line, HORIZONTAL_ALIGNMENT_LEFT, -1, TEXT_SIZE).x,
		font.get_string_size(battery_line, HORIZONTAL_ALIGNMENT_LEFT, -1, TEXT_SIZE).x + bar_width + 10.0) + 28.0)
	var rect := Rect2(above.end.x - width, above.end.y + STORM_LINE_GAP, width, 58.0)
	draw_rect(rect, PANEL)
	_text(font, rect.position + Vector2(14.0, 24.0), power_line, REFUSE_RED if power_alert != "" else INK)
	_text(font, rect.position + Vector2(14.0, 48.0), battery_line, MARKER_COLOR)
	if battery_fill >= 0.0:
		var bar := Rect2(rect.end.x - 14.0 - bar_width, rect.position.y + 37.0, bar_width, 10.0)
		draw_rect(bar, BAR_BACK)
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(battery_fill, 0.0, 1.0), bar.size.y)), CODE_GREEN)
		draw_rect(bar, INK, false, 1.5)
	return rect


# `at` is the centre of the first line's baseline; the text wraps to `banner_max_lines` lines within
# `max_width` (panel included), the last one cut with an ellipsis.
func _draw_banner(font: Font, text: String, at: Vector2, max_width: float, color: Color) -> Rect2:
	var lines := wrap_lines(font, text, max_width - 2.0 * BANNER_PAD, TEXT_SIZE, int(_layout["banner_max_lines"]))
	var width := 0.0
	for line in lines:
		width = maxf(width, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, TEXT_SIZE).x)
	var rect := Rect2(at.x - width * 0.5 - BANNER_PAD, at.y - BANNER_ASCENT, width + 2.0 * BANNER_PAD,
		36.0 + (lines.size() - 1) * LINE_HEIGHT)
	draw_rect(rect, PANEL)
	for i in lines.size():
		_text(font, Vector2(at.x - width * 0.5, at.y + i * LINE_HEIGHT), lines[i], color)
	return rect


# The marker keeps inside `safe` and out of `panels`; a target behind the camera pins to the side edge it
# lies towards, its diamond in `color`. `occupied` collects the diamonds and captions drawn so far: with `yields` a marker whose
# diamond would overlap one is skipped and an overlapping caption is dropped; otherwise the caption moves down.
func _draw_marker(font: Font, panels: Array[Rect2], safe: Rect2, target: Node3D, label: String,
		occupied: Array[Rect2], yields: bool, color: Color = MARKER_COLOR) -> void:
	var world := target.global_position + target.global_basis.y * 5.0
	var screen := camera.unproject_position(world)
	if camera.is_position_behind(world):
		var local := camera.global_transform.affine_inverse() * world
		screen = Vector2(safe.position.x if local.x < 0.0 else safe.end.x, size.y * 0.5)
	var meters := camera.global_position.distance_to(target.global_position)
	# An empty label draws the diamond alone.
	var text := "" if label == "" else "%s  %d m" % [label, roundi(meters)]
	var placed := _place_marker(font, panels, safe, screen, text)
	if placed.is_empty() and text != "":
		text = ""
		placed = _place_marker(font, panels, safe, screen, text)
	if placed.is_empty():
		return
	screen = placed[0]
	var diamond := Rect2(screen - Vector2(MARKER_SIZE, MARKER_SIZE), Vector2(MARKER_SIZE, MARKER_SIZE) * 2.0)
	if yields and occupied.any(func(other: Rect2) -> bool: return other.intersects(diamond)):
		return
	var half: float = placed[1]
	var box := Rect2(screen + Vector2(-half, MARKER_SIZE), Vector2(half * 2.0, CAPTION_HEIGHT))
	if text != "":
		var tries := 0 if yields else 3
		while occupied.any(func(other: Rect2) -> bool: return other.intersects(box)):
			box.position.y += CAPTION_HEIGHT
			tries -= 1
			if tries < 0 or box.end.y > safe.end.y or panels.any(func(panel: Rect2) -> bool: return panel.intersects(box)):
				text = ""
				break
	draw_diamond(self, screen, MARKER_SIZE, color)
	occupied.append(diamond)
	if text != "":
		occupied.append(box)
		_text(font, Vector2(box.position.x, box.end.y), text, INK, HORIZONTAL_ALIGNMENT_CENTER, half * 2.0)


# Clamps the marker (diamond plus the caption under it) into `safe` and slides it out of each panel it
# overlaps by the shortest way that stays inside; returns [position, caption half width], or [] when it
# still overlaps a panel.
func _place_marker(font: Font, panels: Array[Rect2], safe: Rect2, screen: Vector2, text: String) -> Array:
	var caption := 0.0 if text == "" else CAPTION_HEIGHT
	var half := MARKER_SIZE if text == "" else maxf(60.0, font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, TEXT_SIZE).x * 0.5 + 4.0)
	var low := safe.position + Vector2(half, MARKER_SIZE)
	var high := safe.end - Vector2(half, MARKER_SIZE + caption)
	if low.x > high.x or low.y > high.y:
		return []
	screen = screen.clamp(low, high)
	for pass_index in 3:
		var moved := false
		for panel in panels:
			var box := Rect2(screen + Vector2(-half, -MARKER_SIZE), Vector2(half * 2.0, MARKER_SIZE * 2.0 + caption))
			if not box.intersects(panel):
				continue
			var pushes: Array[Vector2] = [
				Vector2(panel.position.x - box.end.x, 0.0), Vector2(panel.end.x - box.position.x, 0.0),
				Vector2(0.0, panel.position.y - box.end.y), Vector2(0.0, panel.end.y - box.position.y)]
			pushes.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.length() < b.length())
			var best := pushes[0]
			for push in pushes:
				var moved_to := screen + push
				if moved_to.clamp(low, high).is_equal_approx(moved_to):
					best = push
					break
			screen = (screen + best).clamp(low, high)
			moved = true
		if not moved:
			return [screen, half]
	var last := Rect2(screen + Vector2(-half, -MARKER_SIZE), Vector2(half * 2.0, MARKER_SIZE * 2.0 + caption))
	if panels.any(func(panel: Rect2) -> bool: return panel.intersects(last)):
		return []
	return [screen, half]


func _text(font: Font, at: Vector2, text: String, color: Color = INK,
		align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0) -> void:
	draw_label(self, font, at, text, color, TEXT_SIZE, align, width)


## Draws shadow-outlined text on `canvas`; call it only from that canvas item's draw.
## `outline_alpha` scales the shadow outline's opacity (for fading text).
static func draw_label(canvas: CanvasItem, font: Font, at: Vector2, text: String, color: Color,
		font_size: int, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0,
		outline_alpha: float = 1.0) -> void:
	canvas.draw_string_outline(font, at, text, align, width, font_size, 4, Color(SHADOW, SHADOW.a * outline_alpha))
	canvas.draw_string(font, at, text, align, width, font_size, color)


## Draws the coloured diamond used for materials and the marker on `canvas`; call it only from that
## canvas item's draw.
static func draw_diamond(canvas: CanvasItem, at: Vector2, radius: float, color: Color) -> void:
	var points := PackedVector2Array([
		at + Vector2(0.0, -radius), at + Vector2(radius * 0.7, 0.0),
		at + Vector2(0.0, radius), at + Vector2(-radius * 0.7, 0.0)])
	canvas.draw_colored_polygon(points, color)
	canvas.draw_polyline(points + PackedVector2Array([points[0]]), SHADOW, 2.0)


## Splits `text` at spaces into lines no wider than `width` at `font_size`; past `max_lines` the last line is
## cut with an ellipsis, as is any single word too wide for a line.
static func wrap_lines(font: Font, text: String, width: float, font_size: int, max_lines: int) -> PackedStringArray:
	var lines := PackedStringArray()
	var line := ""
	for word in text.split(" ", false):
		var trial := word if line == "" else line + " " + word
		if line != "" and font.get_string_size(trial, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > width:
			lines.append(line)
			line = word
		else:
			line = trial
	if line != "":
		lines.append(line)
	if lines.size() > max_lines:
		var rest := lines[max_lines - 1] + " " + lines[max_lines]
		lines = lines.slice(0, max_lines)
		lines[max_lines - 1] = rest
	for i in lines.size():
		lines[i] = fit_text(font, lines[i], width, font_size)
	return lines


## `text` unchanged when it is no wider than `width` at `font_size`, else cut to fit with an ellipsis.
static func fit_text(font: Font, text: String, width: float, font_size: int) -> String:
	if font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x <= width:
		return text
	var cut := text
	while cut != "" and font.get_string_size(cut + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > width:
		cut = cut.left(-1)
	return cut.strip_edges() + "…"
