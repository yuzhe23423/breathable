# PROTOTYPE - NOT FOR PRODUCTION
# Question: can a 5 km spherical Mars built from the real MOLA map be walked all the way round at 60 fps?
# Date: 2026-12-16
extends CharacterBody3D

const GRAVITY := 3.71
const WALK := 5.0
const SPRINT := 1.6
const JUMP := 3.4

var planet
var camera: Camera3D
var forward := Vector3.FORWARD
var pitch := 0.0
var flying := false
var auto_walk := false
var settled := false
var rescues := 0
var grounded := false


func _ready() -> void:
	var shape := CapsuleShape3D.new()
	shape.radius = 0.4
	shape.height = 1.8
	var cs := CollisionShape3D.new()
	cs.shape = shape
	add_child(cs)
	camera = Camera3D.new()
	camera.position = Vector3(0, 0.75, 0)
	camera.near = 0.05
	camera.far = 40000.0
	camera.fov = 70.0
	add_child(camera)
	floor_max_angle = atan(0.917)
	motion_mode = MOTION_MODE_FLOATING
	wall_min_slide_angle = 0.0
	safe_margin = 0.02


func place(d: Vector3, heading: Vector3, lift: float = 1.2) -> void:
	d = d.normalized()
	global_position = planet.surface_point(d) + d * lift
	forward = (heading - d * heading.dot(d)).normalized()
	velocity = Vector3.ZERO
	settled = false
	_orient()


func place_free(pos: Vector3, look_at_point: Vector3) -> void:
	flying = true
	global_position = pos
	var up := pos.normalized()
	var to := (look_at_point - pos).normalized()
	forward = (to - up * to.dot(up)).normalized()
	if forward.length() < 0.5:
		forward = Planet_north(up)
	pitch = asin(clampf(to.dot(up), -1.0, 1.0))
	_orient()


func Planet_north(up: Vector3) -> Vector3:
	var n := Vector3.UP - up * up.y
	return n.normalized() if n.length() > 1e-4 else Vector3.FORWARD


func _orient() -> void:
	var up := global_position.normalized()
	forward = (forward - up * forward.dot(up)).normalized()
	global_basis = Basis(forward.cross(up), up, -forward)
	camera.rotation = Vector3(pitch, 0, 0)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var up := global_position.normalized()
		forward = forward.rotated(up, -event.relative.x * 0.003)
		pitch = clampf(pitch - event.relative.y * 0.003, -1.5, 1.5)
	if event is InputEventKey and event.pressed and event.keycode == KEY_F:
		flying = not flying
	if event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func altitude() -> float:
	var d := global_position.normalized()
	return global_position.length() - planet.radius - planet.height(d)


func _physics_process(delta: float) -> void:
	var up := global_position.normalized()
	_orient()
	var f := 0.0
	var r := 0.0
	if Input.is_key_pressed(KEY_W) or auto_walk:
		f += 1.0
	if Input.is_key_pressed(KEY_S):
		f -= 1.0
	if Input.is_key_pressed(KEY_D):
		r += 1.0
	if Input.is_key_pressed(KEY_A):
		r -= 1.0
	var right := forward.cross(up)
	if flying:
		var speed := clampf(maxf(altitude(), 1.0) * 0.8, 10.0, 4000.0)
		var look := (forward * cos(pitch) + up * sin(pitch)).normalized()
		var lift := 0.0
		if Input.is_key_pressed(KEY_SPACE):
			lift += 1.0
		if Input.is_key_pressed(KEY_C):
			lift -= 1.0
		global_position += (look * f + right * r + up * lift) * speed * delta
		velocity = Vector3.ZERO
		return
	if not settled:
		var q := PhysicsRayQueryParameters3D.create(global_position, global_position - up * 4.0)
		if get_world_3d().direct_space_state.intersect_ray(q).is_empty():
			return
		settled = true
	var speed := WALK * (SPRINT if Input.is_key_pressed(KEY_SHIFT) or auto_walk else 1.0)
	var wish := (forward * f + right * r)
	if wish.length() > 1.0:
		wish = wish.normalized()
	var vertical := velocity.dot(up)
	if grounded:
		vertical = JUMP if Input.is_key_pressed(KEY_SPACE) else 0.0
	else:
		vertical -= GRAVITY * delta
	velocity = wish * speed + up * vertical
	var before := global_position
	move_and_slide()
	if auto_walk and (global_position - before).length() < 0.02 and Engine.get_physics_frames() % 20 == 0:
		var hits := []
		for i in get_slide_collision_count():
			var c := get_slide_collision(i)
			var rel := c.get_position() - global_position
			hits.append("n.up %.2f n.fw %.2f at dn %.2f fw %.2f" % [c.get_normal().dot(up), c.get_normal().dot(forward), rel.dot(up), rel.dot(forward)])
		print("DIAG stuck grounded=%s vert=%.2f hits=%s" % [grounded, vertical, hits])
	up = global_position.normalized()
	grounded = false
	if velocity.dot(up) <= 0.01:
		var q := PhysicsRayQueryParameters3D.create(global_position, global_position - up * 1.45)
		q.exclude = [get_rid()]
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty() and hit["normal"].dot(up) >= cos(floor_max_angle):
			grounded = true
			global_position = hit["position"] + up * 0.96
			velocity -= up * velocity.dot(up)
	var ground: float = planet.radius + planet.height(global_position.normalized())
	if global_position.length() < ground - 1.5:
		rescues += 1
		global_position = global_position.normalized() * (ground + 1.2)
		velocity = Vector3.ZERO
		settled = false
