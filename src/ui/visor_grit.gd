class_name VisorGrit
extends Control
## Faint grit specks that gather along the inner edge of the visor while a dust storm blows and
## wipe away when it clears. Each speck has a fixed place and a threshold; the more `amount`, the
## more of them show. Placement uses the look-only generator. Redraws only when the amount or the
## view size changes.
##
## Implements: design/gdd/dust-storms.md (Visual/Audio: Visor), story 013.

## Keys the `storm.grit` block must carry.
const KEYS: Array[String] = ["count", "reach_px", "size_px", "alpha", "color"]

var _cfg: Dictionary
var _color: Color
var _amount: float = 0.0
## One entry per speck: {t: place along the ring 0..1, depth: 0..1 inward, size, alpha, threshold}.
var _specks: Array[Dictionary] = []


## `cfg` is the `storm.grit` block; `visual_rng` places the specks.
func setup(cfg: Dictionary, visual_rng: RandomNumberGenerator) -> void:
	_cfg = cfg
	_color = Color(cfg["color"])
	for i in int(cfg["count"]):
		_specks.append({
			"t": visual_rng.randf(),
			"depth": visual_rng.randf() * visual_rng.randf(),
			"size": visual_rng.randf_range(cfg["size_px"][0], cfg["size_px"][1]),
			"alpha": visual_rng.randf_range(cfg["alpha"][0], cfg["alpha"][1]),
			"threshold": float(i) / float(cfg["count"])})
	resized.connect(queue_redraw)


## Shows the specks whose threshold is under `amount` (0 none, 1 all).
func set_amount(amount: float) -> void:
	if is_equal_approx(amount, _amount):
		return
	_amount = amount
	queue_redraw()


func _draw() -> void:
	if _amount <= 0.0:
		return
	var ring := VisorFrame.ring_points(size)
	var centre := size * 0.5
	for speck: Dictionary in _specks:
		if speck["threshold"] >= _amount:
			continue
		var along: float = speck["t"] * ring.size()
		var index := int(along) % ring.size()
		var edge := ring[index].lerp(ring[(index + 1) % ring.size()], along - floorf(along))
		var inward := (centre - edge).normalized()
		var at: Vector2 = edge + inward * float(_cfg["reach_px"]) * speck["depth"]
		draw_circle(at, speck["size"], Color(_color, speck["alpha"]))
