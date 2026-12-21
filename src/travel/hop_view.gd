class_name HopView
extends Node3D
## The hop's coast seen on the spherical Mars: a copy of the hopper flies the great circle from the origin site to the
## target, `travel.hop_view_low_m` over the ground at each end and `travel.hop_view_peak_m` at mid-flight, so the
## planet shows as a globe below it at the top of the arc; a camera rides `travel.hop_view_tilt_deg` back from straight
## above it, `travel.hop_view_near_m` away at the ends and `travel.hop_view_far_m` at the top, aimed
## `travel.hop_view_aim_deg` below the hopper so the planet fills the lower frame. The real hopper on the pad is hidden
## while the copy flies.
##
## Implements: design/gdd/mars-travel.md (rule 11), docs/architecture/adr-0002-spherical-world.md (decision 10), the
## 2026-12-17 request to see the real planet and the hopper in flight.

## Keys of the `travel` block the view needs.
const KEYS: Array[String] = ["hop_view_peak_m", "hop_view_low_m", "hop_view_near_m", "hop_view_far_m",
	"hop_view_tilt_deg", "hop_view_aim_deg"]
## Share of the arc either side of a point used to find the direction of travel there.
const HEADING_STEP := 0.01

## The flying copy of the hopper.
var model: Node3D
## The camera that rides with it.
var camera: Camera3D
## True from `begin` until `end`.
var active := false

var _cfg: Dictionary
var _ground: PlanetGround
var _radius: float
var _hopper_nodes: Callable
var _from := Vector3.UP
var _to := Vector3.UP
var _was_current: Camera3D
var _hidden: Array[Node3D] = []


## Takes the `travel` tuning block, the planet's ground and radius (metres), the hopper's recipe id (its model) and
## `hopper_nodes`, which returns the real hopper's nodes in the current site (hidden while the copy flies).
func setup(cfg: Dictionary, ground: PlanetGround, radius: float, hopper_id: String, hopper_nodes: Callable) -> void:
	_cfg = cfg
	_ground = ground
	_radius = radius
	_hopper_nodes = hopper_nodes
	model = MachineModels.build(hopper_id)
	if model is HopperRig:
		(model as HopperRig).ground_effects = false
	model.visible = false
	add_child(model)
	camera = Camera3D.new()
	add_child(camera)


## Starts the view of a flight from direction `from` to direction `to` (from the planet's centre): shows the copy at
## the start of the arc, hides the real hopper and draws through the riding camera (with the lens of the camera that
## was drawing).
func begin(from: Vector3, to: Vector3) -> void:
	_from = from.normalized()
	_to = to.normalized()
	_was_current = get_viewport().get_camera_3d()
	if _was_current != null:
		camera.fov = _was_current.fov
		camera.near = _was_current.near
		camera.far = _was_current.far
	_hidden.clear()
	for node: Node3D in _hopper_nodes.call():
		if node.visible:
			node.visible = false
			_hidden.append(node)
	model.visible = true
	active = true
	show_at(0.0)
	camera.make_current()


## Puts the copy and the camera at `progress` (0 the start of the arc, 1 its end).
func show_at(progress: float) -> void:
	var f := clampf(progress, 0.0, 1.0)
	var arch := sin(PI * f)
	var d := _point(f)
	var forward := _point(minf(f + HEADING_STEP, 1.0)) - _point(maxf(f - HEADING_STEP, 0.0))
	forward = (forward - d * forward.dot(d)).normalized()
	var height := lerpf(float(_cfg["hop_view_low_m"]), float(_cfg["hop_view_peak_m"]), arch)
	var at := d * (_radius + _ground.height(d) + height)
	model.global_transform = Transform3D(Basis.looking_at(forward, d), at)
	var reach := lerpf(float(_cfg["hop_view_near_m"]), float(_cfg["hop_view_far_m"]), arch)
	var tilt := deg_to_rad(float(_cfg["hop_view_tilt_deg"]))
	camera.global_position = at + d * reach * cos(tilt) - forward * reach * sin(tilt)
	camera.look_at(at, forward)
	camera.rotate_object_local(Vector3.RIGHT, -deg_to_rad(float(_cfg["hop_view_aim_deg"])))


## Ends the view: hides the copy, shows the real hopper nodes it hid that still exist and draws through the camera
## that was drawing before.
func end() -> void:
	if not active:
		return
	active = false
	model.visible = false
	for node in _hidden:
		if is_instance_valid(node):
			node.visible = true
	_hidden.clear()
	if is_instance_valid(_was_current):
		_was_current.make_current()


func _point(f: float) -> Vector3:
	return _from.slerp(_to, f).normalized()
