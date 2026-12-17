class_name PlanetWalker
extends RefCounted
## Moves the player's body on the spherical Mars (ADR-0002 decision 6): up is away from the planet's centre, the body
## floats (`MOTION_MODE_FLOATING`) and finds the ground itself by a ray along its down, keeping `clearance` metres
## clear so a rising slope never pins it, and climbs any facet whose slope is within `max_slope`. If the ground's
## collision is ever missing under it, the analytic ground (`PlanetGround.height`) catches it (counted in `rescues`).
## A free-flight mode (development and, later, the hopper) moves along the view without gravity or collision.
##
## Implements: design/gdd/walkable-planet.md (rule 1), docs/architecture/adr-0002-spherical-world.md (decision 6),
## story 053.

const _GROUND_PROBE_ABOVE := 0.5
const _GROUND_PROBE_BELOW := 0.95
const _RESCUE_DEPTH := 1.5
const _RESCUE_LIFT := 1.2

## Unit vector the body faces, kept along the ground (tangent to the sphere).
var forward := Vector3.FORWARD
## True while in free flight.
var flying := false
## True while standing on the ground.
var grounded := false
## Speed along the local up (m/s): jumps, the jetpack and gravity act on it.
var vertical_speed := 0.0
## Times the analytic ground caught the body under missing collision.
var rescues := 0
## Optional check `func(at: Vector3) -> bool` that the ground under `at` has its collision yet; until it does, the
## body stands still on the analytic ground (arriving, or right after start-up while the tiles stream in).
var ground_ready := Callable()

var _ground: PlanetGround
var _radius: float
var _clearance: float
var _max_slope: float
var _fly_min: float
var _fly_max: float
var _fly_per_metre: float
var _tangent := Vector3.ZERO


## Walker over `ground` with the tuning `planet` block `cfg` (radius, walk_clearance, max_slope, fly_speed_min,
## fly_speed_max, fly_speed_per_metre).
func _init(ground: PlanetGround, cfg: Dictionary) -> void:
	_ground = ground
	_radius = float(cfg["radius"])
	_clearance = float(cfg["walk_clearance"])
	_max_slope = float(cfg["max_slope"])
	_fly_min = float(cfg["fly_speed_min"])
	_fly_max = float(cfg["fly_speed_max"])
	_fly_per_metre = float(cfg["fly_speed_per_metre"])


## Readies `body` for the sphere (capsule of `radius` and `height` with its base at the body's origin, floating
## motion) and stands it on the ground in direction `at`, facing as near `heading` as the ground allows.
func enter(body: CharacterBody3D, at: Vector3, heading: Vector3, radius: float, height: float) -> void:
	var capsule := CapsuleShape3D.new()
	capsule.radius = radius
	capsule.height = height
	var shape := CollisionShape3D.new()
	shape.shape = capsule
	shape.position = Vector3(0.0, height * 0.5, 0.0)
	body.add_child(shape)
	body.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	body.wall_min_slide_angle = 0.0
	body.safe_margin = 0.02
	place(body, at, heading)


## Stands `body` on the ground in direction `at`, facing as near `heading` as the ground allows.
func place(body: CharacterBody3D, at: Vector3, heading: Vector3) -> void:
	var d := at.normalized()
	body.global_position = d * (_radius + _ground.height(d) + _clearance)
	forward = heading
	vertical_speed = 0.0
	_tangent = Vector3.ZERO
	grounded = false
	orient(body)


## Turns the body by `radians` about its up (positive turns left).
func turn(body: CharacterBody3D, radians: float) -> void:
	forward = forward.rotated(body.global_position.normalized(), radians)
	orient(body)


## Stands the body upright at its position, facing `forward` along the ground.
func orient(body: CharacterBody3D) -> void:
	var up := body.global_position.normalized()
	body.global_basis = PlanetFrame.upright(body.global_position, forward)
	forward = -body.global_basis.z
	body.up_direction = up


## Compass heading in degrees (0 north, 90 east) of the way the body faces.
func heading_deg(body: CharacterBody3D) -> float:
	var ll := PlanetFrame.lat_lon(body.global_position)
	var north := PlanetFrame.north_of(ll.x, ll.y)
	var east := PlanetFrame.east_of(ll.y)
	return fposmod(rad_to_deg(atan2(forward.dot(east), forward.dot(north))), 360.0)


## Height of the body's feet above the analytic ground (metres).
func altitude(body: CharacterBody3D) -> float:
	var p := body.global_position
	return p.length() - _radius - _ground.height(p)


## One physics step of `delta` seconds: `input` is the move input (x right, y back, as `Input.get_vector`), `speed`
## the target ground speed, `accel` how fast the ground speed changes, `gravity` the pull toward the centre (m/s²),
## `look_pitch` the head's pitch (flight follows the view), `lift` the flight up/down input. Returns the downward
## speed on landing this step, else 0.
func step(body: CharacterBody3D, delta: float, input: Vector2, speed: float, accel: float, gravity: float,
		look_pitch: float, lift: float) -> float:
	orient(body)
	var up := body.global_position.normalized()
	var right := forward.cross(up)
	if flying:
		var fly_speed := clampf(maxf(altitude(body), 1.0) * _fly_per_metre, _fly_min, _fly_max)
		var look := (forward * cos(look_pitch) + up * sin(look_pitch)).normalized()
		body.global_position += (look * -input.y + right * input.x + up * lift) * fly_speed * delta
		grounded = false
		vertical_speed = 0.0
		return 0.0
	if ground_ready.is_valid() and not ground_ready.call(body.global_position):
		body.global_position = up * (_radius + _ground.height(up) + _clearance)
		body.velocity = Vector3.ZERO
		_tangent = Vector3.ZERO
		vertical_speed = 0.0
		grounded = true
		return 0.0
	var wish := (forward * -input.y + right * input.x).limit_length(1.0) * speed
	_tangent = _tangent.move_toward(wish, accel * delta)
	if grounded:
		vertical_speed = maxf(vertical_speed, 0.0)
	else:
		vertical_speed -= gravity * delta
	body.velocity = _tangent + up * vertical_speed
	body.move_and_slide()
	return _settle(body, delta)


## Starts a jump of `speed` m/s along the local up when standing.
func jump(speed: float) -> void:
	if grounded:
		vertical_speed = speed
		grounded = false


func _settle(body: CharacterBody3D, delta: float) -> float:
	var up := body.global_position.normalized()
	var was_grounded := grounded
	var falling := vertical_speed
	grounded = false
	if vertical_speed <= 0.01:
		var from := body.global_position + up * _GROUND_PROBE_ABOVE
		var query := PhysicsRayQueryParameters3D.create(from, body.global_position - up * _GROUND_PROBE_BELOW)
		query.exclude = [body.get_rid()]
		var hit := body.get_world_3d().direct_space_state.intersect_ray(query)
		if not hit.is_empty() and Vector3(hit["normal"]).dot(up) >= cos(atan(_max_slope)):
			grounded = true
			body.global_position = Vector3(hit["position"]) + up * _clearance
			vertical_speed = 0.0
	var ground_r := _radius + _ground.height(body.global_position)
	if body.global_position.length() < ground_r - _RESCUE_DEPTH:
		rescues += 1
		body.global_position = up * (ground_r + _RESCUE_LIFT)
		vertical_speed = 0.0
		_tangent = Vector3.ZERO
	if grounded:
		return -falling if not was_grounded and falling < 0.0 else 0.0
	return 0.0
