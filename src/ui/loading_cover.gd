class_name LoadingCover
extends RefCounted
## What the window shows while the crater gets itself ready, which takes half a minute on a first start: Mars from space, the
## game's name where the title will stand and, under it, a line that fills as the work goes on. The scene tree stands still
## meanwhile, so the cover draws itself and answers the window system by hand, at every step and while the main thread waits
## for the workers (`BakeCache.while_waiting`). Without a window it does nothing.
##
## Implements: design/game-brief.md (Look and references).
##
## Usage:
##   var cover := LoadingCover.new(get_viewport(), tuning, texts)
##   cover.step(0.6)            # the work that starts now is done when 0.6 of all is
##   cover.lift(get_tree())     # all done: fades it out

## The canvas layer it draws on, above all of the game's.
const LAYER := 128
## The shortest time between two drawings, in milliseconds, and how long it takes to fade at the end, in seconds.
const PAUSE_MS := 40
const FADE := 0.9
## The globe: its radius as a share of the window's height, and the place it first faces (longitude, latitude).
const GLOBE_SIZE := 0.42
const FACED := Vector2(196.0, 14.0)

var _viewport: Viewport
var _texts: Dictionary
var _spin := 0.0
var _mars: MarsGlobe
var _canvas := RID()
var _globe := RID()
var _front := RID()
var _done := 0.0
var _step_end := 0.0
var _first_ms := 0
var _last_ms := -PAUSE_MS


## `tuning` is the whole tuning file (its `planet` and `travel` blocks set the globe), `texts` the parsed ending.json.
func _init(viewport: Viewport, tuning: Dictionary, texts: Dictionary) -> void:
	if DisplayServer.get_name() == "headless":
		return
	_viewport = viewport
	_texts = texts
	_spin = float(tuning["travel"]["globe_spin_deg_s"])
	_mars = MarsGlobe.new(tuning["planet"], tuning["travel"])
	_canvas = RenderingServer.canvas_create()
	RenderingServer.viewport_attach_canvas(viewport.get_viewport_rid(), _canvas)
	RenderingServer.viewport_set_canvas_stacking(viewport.get_viewport_rid(), _canvas, LAYER, 0)
	_globe = RenderingServer.canvas_item_create()
	_front = RenderingServer.canvas_item_create()
	for item: RID in [_globe, _front]:
		RenderingServer.canvas_item_set_parent(item, _canvas)
	RenderingServer.canvas_item_set_material(_globe, _mars.material.get_rid())
	_first_ms = Time.get_ticks_msec()
	BakeCache.while_waiting = _wait_on


## The work so far is done; what starts now will be when `share` (0..1) of all is.
func step(share: float) -> void:
	_done = _step_end
	_step_end = share
	_draw(_done)


## Everything is ready: lets go of the workers' waits and fades the cover out over the game.
func lift(tree: SceneTree) -> void:
	if _mars == null:
		return
	BakeCache.while_waiting = Callable()
	_draw(1.0)
	fade_out(tree, _fade_to, _free_all)


## Calls `show_at` with an opacity that falls from 1 to 0 over `FADE` seconds, then `after`; also while the tree is paused,
## as it is under the title.
static func fade_out(tree: SceneTree, show_at: Callable, after: Callable) -> void:
	var fade := tree.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	fade.tween_method(show_at, 1.0, 0.0, FADE)
	fade.tween_callback(after)


# Called while the main thread waits for the workers, `part` (0..1) of whose work is done.
func _wait_on(part: float) -> void:
	if Time.get_ticks_msec() - _last_ms >= PAUSE_MS:
		_draw(lerpf(_done, _step_end, part))


func _draw(share: float) -> void:
	if _mars == null:
		return
	_last_ms = Time.get_ticks_msec()
	DisplayServer.force_process_and_drop_events()
	var area := Rect2(Vector2.ZERO, _viewport.get_visible_rect().size)
	var turned := FACED.x - _spin * (_last_ms - _first_ms) / 1000.0
	_mars.show_in(area, Vector2(area.size.x * 0.5, area.size.y * 0.5), area.size.y * GLOBE_SIZE, turned, FACED.y)
	RenderingServer.canvas_item_clear(_globe)
	RenderingServer.canvas_item_add_rect(_globe, area, Color.WHITE)
	RenderingServer.canvas_item_clear(_front)
	Title.draw_name(_front, area.size, _texts["title"], share)
	RenderingServer.force_draw()


func _fade_to(alpha: float) -> void:
	for item: RID in [_globe, _front]:
		RenderingServer.canvas_item_set_modulate(item, Color(1.0, 1.0, 1.0, alpha))


func _free_all() -> void:
	_let_go(_mars, [_globe, _front, _canvas])
	_mars = null


# The game was closed before the cover had faded out. An object that is going can no longer call its own methods.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _mars != null:
		LoadingCover._let_go(_mars, [_globe, _front, _canvas])


static func _let_go(mars: MarsGlobe, items: Array[RID]) -> void:
	for item in items:
		RenderingServer.free_rid(item)
	mars.free()
