class_name StormWind
extends AudioStreamPlayer
## The storm's wind, generated in code: one seamless loop of low rumble under high hiss, played
## louder and higher as the storm strengthens, with an occasional gust on top. During the forecast it
## is a faint, low, distant wind. Pauses with the tree. Gust timing uses the look-only generator.
##
## Implements: design/gdd/dust-storms.md (Visual/Audio: Audio), story 013.

## Keys the `storm.wind` block must carry.
const KEYS: Array[String] = ["rate", "loop_seconds", "crossfade_seconds", "rumble_cut", "hiss_cut", "rumble_mix", "rumble_gain",
	"silent_db", "forecast_db", "storm_db", "pitch", "forecast_pitch", "gust_db", "gust_interval", "gust_seconds"]
## Peak sample of the generated loop before the volume, so rumble and hiss never clip.
const LOOP_PEAK := 0.9
## Seed of the noise in the loop (audio only).
const NOISE_SEED := 3

var _cfg: Dictionary
var _rng: RandomNumberGenerator
var _forecast: float = 0.0
var _strength: float = 0.0
var _gust_in: float = 0.0
var _gust_age: float = -1.0


## `cfg` is the `storm.wind` block; `visual_rng` times the gusts.
func setup(cfg: Dictionary, visual_rng: RandomNumberGenerator) -> void:
	_cfg = cfg
	_rng = visual_rng
	stream = _make_loop(cfg)
	volume_db = cfg["silent_db"]
	_gust_in = _rng.randf_range(cfg["gust_interval"][0], cfg["gust_interval"][1])


## Sets what is blowing: `forecast` 0..1 is the distant wind building before the storm, `strength`
## 0..1 the storm itself. Both 0 silences it.
func set_wind(forecast: float, strength: float) -> void:
	_forecast = forecast
	_strength = strength
	_apply()
	var audible := forecast > 0.0 or strength > 0.0
	if audible and not playing:
		play()
	elif not audible and playing:
		stop()


func _process(delta: float) -> void:
	if not playing:
		return
	if _gust_age >= 0.0:
		_gust_age += delta
		if _gust_age >= float(_cfg["gust_seconds"]):
			_gust_age = -1.0
			_gust_in = _rng.randf_range(_cfg["gust_interval"][0], _cfg["gust_interval"][1])
	else:
		_gust_in -= delta
		if _gust_in <= 0.0 and _strength > 0.0:
			_gust_age = 0.0
	_apply()


func _apply() -> void:
	var silent: float = _cfg["silent_db"]
	var pitch: Array = _cfg["pitch"]
	var db := lerpf(silent, _cfg["forecast_db"], _forecast)
	db = lerpf(db, _cfg["storm_db"], _strength)
	if _gust_age >= 0.0:
		db += float(_cfg["gust_db"]) * sin(PI * _gust_age / float(_cfg["gust_seconds"])) * _strength
	volume_db = db
	pitch_scale = lerpf(float(_cfg["forecast_pitch"]), lerpf(pitch[0], pitch[1], _strength), _strength)


## A seamless loop: low-passed noise (rumble) mixed with high-passed noise (hiss), crossfaded at its seam.
static func _make_loop(cfg: Dictionary) -> AudioStreamWAV:
	var rate := int(cfg["rate"])
	var count := int(rate * float(cfg["loop_seconds"]))
	var fade := int(rate * float(cfg["crossfade_seconds"]))
	var noise := RandomNumberGenerator.new()
	noise.seed = NOISE_SEED
	var raw := PackedFloat32Array()
	raw.resize(count + fade)
	var rumble := 0.0
	var hiss_low := 0.0
	var peak := 0.0
	for i in count + fade:
		var white := noise.randf_range(-1.0, 1.0)
		rumble += (white - rumble) * float(cfg["rumble_cut"])
		hiss_low += (white - hiss_low) * float(cfg["hiss_cut"])
		raw[i] = rumble * float(cfg["rumble_gain"]) * float(cfg["rumble_mix"]) + (white - hiss_low) * (1.0 - float(cfg["rumble_mix"]))
		peak = maxf(peak, absf(raw[i]))
	var gain := LOOP_PEAK / maxf(peak, 0.001)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		var sample := raw[i]
		if i < fade:
			var t := float(i) / fade
			sample = raw[i] * sqrt(t) + raw[count + i] * sqrt(1.0 - t)
		data.encode_s16(i * 2, int(clampf(sample * gain, -1.0, 1.0) * 32000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = count
	return wav
