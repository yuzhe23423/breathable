class_name ItemIcons
extends Node
## Picture renders for the menus: every machine (its real `MachineModels` model), every material (a small
## version of its `Deposit` model, or a code-built canister, plate, panel or block for the made items) and
## every equipment piece, each drawn once in a 3/4 view by an offscreen SubViewport with its own World3D
## (transparent background, a key and a fill light) and kept as an ImageTexture. One render is made per
## frame from `setup` on, so the menus never wait on a render; until an id's render exists, `draw_icon`
## draws a diamond in its colour. Headless runs skip rendering and always draw the diamonds.
##
## Implements: design/game-brief.md (Features item 32).

## Emitted once every render is made.
signal finished

## Direction from a model's centre to the camera: front-right and above.
const VIEW_DIR := Vector3(1.0, 0.8, 1.35)
## Framing margin around a model's projected bounds.
const FRAME_MARGIN := 1.08
const COUNT_GAP := 3.0
const ENTRY_GAP := 7.0
const LINE_HEIGHT := 18.0
const STEEL := Color("a3adb8")
const TAN := Color("c4a46a")
const BADGE := Color(0.05, 0.03, 0.02, 0.78)

## Milliseconds spent on the main thread reading renders back, summed over every frame.
var render_msec: float = 0.0
## Most milliseconds spent reading back in one frame.
var worst_frame_msec: float = 0.0
## Frames the renders were spread over.
var render_frames: int = 0
## True once every render is made (never in headless runs).
var is_done: bool = false

var _textures: Dictionary[String, Texture2D] = {}
var _colors: Dictionary = {}
var _types: Dictionary = {}
var _queue: Array[String] = []
var _viewport: SubViewport
var _stage: Node3D
var _camera: Camera3D


## Takes the material table (deposit types and items, each with a `color`), every id to render (machines,
## materials, equipment) and the render size in pixels, and starts rendering one id per frame.
func setup(types: Dictionary, ids: Array[String], size: int) -> void:
	_types = types
	for type: String in types:
		_colors[type] = Color(types[type]["color"])
	_queue = ids.duplicate()
	if DisplayServer.get_name() == "headless":
		return
	_viewport = SubViewport.new()
	_viewport.size = Vector2i(size, size)
	_viewport.own_world_3d = true
	_viewport.transparent_bg = true
	_viewport.msaa_3d = Viewport.MSAA_4X
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_viewport)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.58, 0.55)
	env.ambient_light_energy = 0.55
	var world := WorldEnvironment.new()
	world.environment = env
	_viewport.add_child(world)
	var key := DirectionalLight3D.new()
	key.light_energy = 1.25
	key.rotation_degrees = Vector3(-50.0, 35.0, 0.0)
	_viewport.add_child(key)
	var fill := DirectionalLight3D.new()
	fill.light_energy = 0.35
	fill.light_color = Color("ffd2b0")
	fill.rotation_degrees = Vector3(-15.0, -140.0, 0.0)
	_viewport.add_child(fill)
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.current = true
	_viewport.add_child(_camera)
	_stage = Node3D.new()
	_viewport.add_child(_stage)
	_render_all()


## The render of `id`, or null before it is made (or in headless runs).
func texture_of(id: String) -> Texture2D:
	return _textures.get(id)


## Draws `id`'s render fitted in `rect`, or a diamond in its colour while there is none.
func draw_icon(canvas: CanvasItem, id: String, rect: Rect2, tint: Color = Color.WHITE) -> void:
	var tex := texture_of(id)
	if tex != null:
		canvas.draw_texture_rect(tex, rect, false, tint)
		return
	var color: Color = _colors.get(id, PlayerHud.MARKER_COLOR)
	PlayerHud.draw_diamond(canvas, rect.get_center(), minf(rect.size.x, rect.size.y) * 0.3, color * tint)


## Width of one cost entry (icon and count) at `icon` px and `font_size`.
func entry_width(font: Font, count: int, icon: float, font_size: int) -> float:
	return icon + COUNT_GAP + font.get_string_size(str(count), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x


## Splits `cost` into lines of materials that each fit in `width` (see `draw_cost`).
func cost_lines(font: Font, cost: Dictionary, width: float, icon: float, font_size: int) -> Array:
	var lines: Array = []
	var line: Array[String] = []
	var used := 0.0
	for material: String in cost:
		var w := entry_width(font, int(cost[material]), icon, font_size)
		if not line.is_empty() and used + w > width:
			lines.append(line)
			line = []
			used = 0.0
		line.append(material)
		used += w + ENTRY_GAP
	if not line.is_empty():
		lines.append(line)
	return lines


## Draws `cost` as material icons with counts, centred on `center_x` from baseline `y`, wrapping to `width`.
## Materials in `short` are drawn in `bad`; the rest in `ink`. Returns the number of lines drawn.
func draw_cost(canvas: CanvasItem, font: Font, center_x: float, y: float, width: float, cost: Dictionary,
		short: Dictionary, icon: float, font_size: int, ink: Color, bad: Color, tint: Color = Color.WHITE) -> int:
	var lines := cost_lines(font, cost, width, icon, font_size)
	for j in lines.size():
		var total := -ENTRY_GAP
		for material: String in lines[j]:
			total += entry_width(font, int(cost[material]), icon, font_size) + ENTRY_GAP
		var x := center_x - total * 0.5
		var base := y + j * LINE_HEIGHT
		for material: String in lines[j]:
			var count := int(cost[material])
			draw_icon(canvas, material, Rect2(x, base - icon + 3.0, icon, icon), tint)
			PlayerHud.draw_label(canvas, font, Vector2(x + icon + COUNT_GAP, base), str(count),
				bad if short.has(material) else ink, font_size)
			x += entry_width(font, count, icon, font_size) + ENTRY_GAP
	return lines.size()


## Draws a count badge at the bottom-right corner of `rect`.
static func draw_badge(canvas: CanvasItem, font: Font, rect: Rect2, text: String, color: Color, font_size: int) -> void:
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + 8.0
	var box := Rect2(rect.end.x - w - 3.0, rect.end.y - font_size - 9.0, w, font_size + 4.0)
	canvas.draw_rect(box, BADGE)
	canvas.draw_string(font, Vector2(box.position.x + 4.0, box.end.y - 4.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1,
		font_size, color)


## Draws a green tick with its top-left at `at`, `size` px across.
static func draw_tick(canvas: CanvasItem, at: Vector2, size: float, color: Color) -> void:
	canvas.draw_polyline(PackedVector2Array([at + Vector2(0.0, size * 0.55), at + Vector2(size * 0.38, size * 0.9),
		at + Vector2(size, size * 0.1)]), color, 2.5, true)


func _render_all() -> void:
	var start := Time.get_ticks_msec()
	for id in _queue:
		var model := _build(id)
		if model == null:
			continue
		_stage.add_child(model)
		_frame(model)
		_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		var t0 := Time.get_ticks_usec()
		var image := _viewport.get_texture().get_image()
		image.generate_mipmaps()
		_textures[id] = ImageTexture.create_from_image(image)
		var spent := (Time.get_ticks_usec() - t0) / 1000.0
		render_msec += spent
		worst_frame_msec = maxf(worst_frame_msec, spent)
		render_frames += 1
		_stage.remove_child(model)
		model.free()
	is_done = true
	print("ItemIcons: %d renders over %d frames, %.0f ms wall, %.1f ms read-back total, worst frame %.1f ms" % [
		_textures.size(), render_frames, Time.get_ticks_msec() - start, render_msec, worst_frame_msec])
	finished.emit()


## Points the orthographic camera at `model` from `VIEW_DIR`, fitted to its projected bounds.
func _frame(model: Node3D) -> void:
	var found: Array = [null]
	_bounds(model, Transform3D.IDENTITY, found)
	var box: AABB = found[0] if found[0] != null else AABB(Vector3(-0.5, 0.0, -0.5), Vector3.ONE)
	var center := box.get_center()
	var dir := VIEW_DIR.normalized()
	var dist := box.size.length() + 2.0
	var basis := Basis.looking_at(-dir, Vector3.UP)
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for i in 8:
		var p := box.get_endpoint(i) - center
		var q := Vector2(p.dot(basis.x), p.dot(basis.y))
		lo = lo.min(q)
		hi = hi.max(q)
	var mid := (lo + hi) * 0.5
	_camera.transform = Transform3D(basis, center + dir * dist + basis.x * mid.x + basis.y * mid.y)
	_camera.size = maxf(hi.x - lo.x, hi.y - lo.y) * FRAME_MARGIN
	_camera.near = 0.05
	_camera.far = dist * 3.0


func _bounds(node: Node, parent: Transform3D, found: Array) -> void:
	var xform := parent
	if node is Node3D:
		xform = parent * (node as Node3D).transform
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		var box: AABB = xform * (node as MeshInstance3D).mesh.get_aabb()
		found[0] = box if found[0] == null else (found[0] as AABB).merge(box)
	for child in node.get_children():
		_bounds(child, xform, found)


func _build(id: String) -> Node3D:
	if _types.has(id) and _types[id].has("units"):
		return _deposit_chunk(id)
	var root := Node3D.new()
	match id:
		"suit_figure":
			var suit := Color("e8e4dc")
			var helmet := SphereMesh.new()
			helmet.radius = 0.22
			helmet.height = 0.44
			for x: float in [-0.13, 0.13]:
				_part(root, _box(Vector3(0.2, 0.14, 0.32)), MachineModels.DARK, Vector3(x, 0.07, 0.04))
				_part(root, _cyl(0.1, 0.1, 0.8), suit, Vector3(x, 0.54, 0.0))
			_part(root, _box(Vector3(0.5, 0.14, 0.3)), MachineModels.GREY, Vector3(0.0, 0.98, 0.0))
			_part(root, _box(Vector3(0.52, 0.6, 0.32)), suit, Vector3(0.0, 1.32, 0.0))
			_part(root, _box(Vector3(0.28, 0.16, 0.04)), MachineModels.ORANGE, Vector3(0.0, 1.4, 0.17))
			_part(root, _box(Vector3(0.42, 0.52, 0.2)), MachineModels.GREY, Vector3(0.0, 1.32, -0.25))
			for x: float in [-0.35, 0.35]:
				_part(root, _cyl(0.08, 0.08, 0.66), suit, Vector3(x, 1.27, 0.0), Vector3(0.0, 0.0, signf(x) * 0.15))
				_part(root, _box(Vector3(0.13, 0.13, 0.13)), MachineModels.DARK, Vector3(x * 1.12, 0.9, 0.0))
			_part(root, _cyl(0.14, 0.16, 0.08), MachineModels.GREY, Vector3(0.0, 1.64, 0.0))
			_part(root, helmet, suit, Vector3(0.0, 1.82, 0.0))
			_part(root, _box(Vector3(0.3, 0.15, 0.1)), Color("c9a040"), Vector3(0.0, 1.84, 0.17))
		"methalox":
			_part(root, _cyl(0.34, 0.34, 1.0), Color("e8e4dc"), Vector3(0.0, 0.5, 0.0))
			_part(root, _cyl(0.35, 0.35, 0.34), _colors[id], Vector3(0.0, 0.55, 0.0))
			_part(root, _cyl(0.24, 0.3, 0.12), MachineModels.GREY, Vector3(0.0, 1.06, 0.0))
			_part(root, _cyl(0.08, 0.08, 0.16), MachineModels.ORANGE, Vector3(0.0, 1.18, 0.0))
			_part(root, _cyl(0.36, 0.36, 0.08), MachineModels.DARK, Vector3(0.0, 0.04, 0.0))
		"iron_plate":
			_part(root, _box(Vector3(1.2, 0.12, 0.8)), _colors[id], Vector3(0.0, 0.06, 0.0))
			_part(root, _box(Vector3(1.2, 0.12, 0.8)), _colors[id].darkened(0.15), Vector3(0.05, 0.18, -0.04),
				Vector3(0.0, 0.25, 0.0))
			for x: float in [-0.45, 0.45]:
				_part(root, _box(Vector3(0.08, 0.04, 0.08)), MachineModels.DARK, Vector3(x + 0.05, 0.26, -0.04))
		"glass_panel":
			var tilt := Vector3(deg_to_rad(-20.0), 0.0, 0.0)
			var holder := Node3D.new()
			holder.rotation = tilt
			root.add_child(holder)
			_part(holder, _box(Vector3(1.0, 0.7, 0.05)), _colors[id], Vector3(0.0, 0.42, 0.0), Vector3.ZERO, 0.55)
			for at: Vector3 in [Vector3(0.0, 0.07, 0.0), Vector3(0.0, 0.77, 0.0)]:
				_part(holder, _box(Vector3(1.1, 0.07, 0.08)), MachineModels.WHITE, at)
			for x: float in [-0.53, 0.53]:
				_part(holder, _box(Vector3(0.07, 0.77, 0.08)), MachineModels.WHITE, Vector3(x, 0.42, 0.0))
		"sulfur_concrete":
			_part(root, _box(Vector3(0.95, 0.5, 0.6)), _colors[id], Vector3(0.0, 0.25, 0.0))
			for at: Vector3 in [Vector3(0.25, 0.5, 0.1), Vector3(-0.2, 0.36, 0.3), Vector3(0.48, 0.2, -0.1)]:
				_part(root, _box(Vector3(0.12, 0.12, 0.12)), MachineModels.SULFUR, at, Vector3(0.4, 0.7, 0.2))
		"boots":
			for x: float in [-0.25, 0.25]:
				_part(root, _box(Vector3(0.3, 0.18, 0.62)), MachineModels.DARK, Vector3(x, 0.09, 0.08))
				_part(root, _box(Vector3(0.3, 0.55, 0.32)), MachineModels.WHITE, Vector3(x, 0.45, -0.07))
				_part(root, _box(Vector3(0.32, 0.08, 0.34)), MachineModels.ORANGE, Vector3(x, 0.5, -0.07))
		"tank":
			_part(root, _cyl(0.3, 0.3, 1.1), MachineModels.WHITE, Vector3(0.0, 0.55, 0.0))
			_part(root, _cyl(0.31, 0.31, 0.2), MachineModels.CYAN, Vector3(0.0, 0.7, 0.0))
			_part(root, _cyl(0.1, 0.1, 0.16), MachineModels.GREY, Vector3(0.0, 1.18, 0.0))
		"jetpack":
			_part(root, _box(Vector3(0.9, 0.9, 0.16)), MachineModels.ORANGE, Vector3(0.0, 0.6, -0.2))
			for x: float in [-0.24, 0.24]:
				_part(root, _cyl(0.17, 0.17, 0.9), MachineModels.WHITE, Vector3(x, 0.6, 0.02))
				_part(root, _cyl(0.1, 0.16, 0.16), MachineModels.DARK, Vector3(x, 0.08, 0.02))
		"rack":
			for x: float in [-0.4, 0.4]:
				_part(root, _box(Vector3(0.08, 1.1, 0.08)), MachineModels.DARK, Vector3(x, 0.55, 0.0))
			for y: float in [0.2, 0.6, 1.0]:
				_part(root, _box(Vector3(0.9, 0.07, 0.4)), MachineModels.GREY, Vector3(0.0, y, 0.0))
			_part(root, _box(Vector3(0.35, 0.3, 0.3)), MachineModels.ORANGE, Vector3(-0.15, 0.4, 0.0))
		_:
			root.free()
			return MachineModels.build(id)
	return root


## The material's deposit model (`Deposit.setup` with a fixed seed), lifted out of the deposit so it never
## joins the "deposits" group or the game world.
func _deposit_chunk(id: String) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id)
	var deposit := Deposit.new()
	deposit.setup(id, _types[id], rng)
	var body := deposit.get_child(0) as Node3D
	deposit.remove_child(body)
	deposit.free()
	return body


func _part(parent: Node3D, mesh: Mesh, color: Color, at: Vector3, tilt: Vector3 = Vector3.ZERO,
		alpha: float = 1.0) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color, alpha)
	mat.roughness = 0.7
	if alpha < 1.0:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.metallic_specular = 0.9
		mat.roughness = 0.15
	var node := MeshInstance3D.new()
	node.mesh = FlatMesh.flatten(mesh)
	node.material_override = mat
	node.position = at
	node.rotation = tilt
	parent.add_child(node)


func _box(size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh


func _cyl(top: float, bottom: float, height: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = 8
	mesh.rings = 1
	return mesh
