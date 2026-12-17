class_name FrameTimeLog
extends Node
## Development aid: measures frame times over a window and prints one line, `FRAME_LOG <label> frames=<n>
## avg_ms=<a> p99_ms=<p> max_ms=<m>`, so performance criteria can be checked from a run's log.

var _label: String
var _from: float
var _until: float
var _clock := 0.0
var _times := PackedFloat32Array()
var _last_usec := 0


## Logs the frames between `from` and `from + seconds` seconds after this node enters the tree, under `label`.
func setup(label: String, from: float, seconds: float) -> void:
	_label = label
	_from = from
	_until = from + seconds


func _process(delta: float) -> void:
	_clock += delta
	var now := Time.get_ticks_usec()
	var spent := (now - _last_usec) / 1000.0
	_last_usec = now
	if _clock < _from:
		return
	if _clock <= _until:
		_times.append(spent)
		return
	var sorted := _times.duplicate()
	sorted.sort()
	var total := 0.0
	for t in sorted:
		total += t
	var count := maxi(sorted.size(), 1)
	print("FRAME_LOG %s frames=%d avg_ms=%.2f p99_ms=%.2f max_ms=%.2f" % [_label, sorted.size(), total / count,
		sorted[mini(int(sorted.size() * 0.99), sorted.size() - 1)] if not sorted.is_empty() else 0.0,
		sorted[sorted.size() - 1] if not sorted.is_empty() else 0.0])
	queue_free()
