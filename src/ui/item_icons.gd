class_name ItemIcons
extends Node
## Picture renders for the menus: every machine (its real `MachineModels` model), every material (a small
## version of its `Deposit` model, or its `ItemModel` model), every equipment piece (`ItemModel`) and the
## suit figure, each drawn once in a 3/4 view by an offscreen SubViewport with its own World3D
## (transparent background, a key and a fill light) and kept as an ImageTexture. One render is made per
## frame from `setup` on and handed over by the graphics card a few frames later, so nothing waits on a render; until an
## id's render exists, `draw_icon` draws a diamond in its colour. Headless runs skip rendering and always draw the
## diamonds.
##
## Implements: design/game-brief.md (Features item 32).

## Emitted once every render is made.
signal finished

## Ids drawn far larger than an icon in some menu, and how many times the icons' size they are rendered at.
const LARGE: Array[String] = ["suit_figure"]
const LARGE_TIMES := 4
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
## Tier badge text colours, T0 to T4.
const TIER_COLORS: Array[Color] = [Color("c9beb2"), Color("8fd16a"), Color("6fc8ff"), Color("ffa24a"), Color("ff6ad5")]

## True once every render is made (never in headless runs).
var is_done: bool = false

var _textures: Dictionary[String, Texture2D] = {}
var _colors: Dictionary = {}
var _types: Dictionary = {}
var _queue: Array[String] = []
var _size: int
# Renders the graphics card has not handed over yet.
var _awaited := 0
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
	_size = size
	if DisplayServer.get_name() == "headless":
		return
	_viewport = SubViewport.new()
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


## Draws item `id`'s tier badge ("T0" to "T4", its `tier` in the material table) at the top-left corner of
## `rect`; draws nothing for ids without a tier (machines, equipment).
func draw_tier(canvas: CanvasItem, id: String, rect: Rect2) -> void:
	if not _types.has(id) or not _types[id].has("tier"):
		return
	var tier := clampi(int(_types[id]["tier"]), 0, TIER_COLORS.size() - 1)
	var font := ThemeDB.fallback_font
	var font_size := clampi(int(rect.size.y * 0.17), 10, 16)
	var text := "T%d" % tier
	var box := Rect2(rect.position + Vector2(2.0, 2.0),
		Vector2(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + 8.0, font_size + 4.0))
	canvas.draw_rect(box, BADGE)
	canvas.draw_string(font, Vector2(box.position.x + 4.0, box.end.y - 4.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1,
		font_size, TIER_COLORS[tier])


## Draws a green tick with its top-left at `at`, `size` px across.
static func draw_tick(canvas: CanvasItem, at: Vector2, size: float, color: Color) -> void:
	canvas.draw_polyline(PackedVector2Array([at + Vector2(0.0, size * 0.55), at + Vector2(size * 0.38, size * 0.9),
		at + Vector2(size, size * 0.1)]), color, 2.5, true)


func _render_all() -> void:
	for id in _queue:
		# A frame drawn by force while the game gets ready (`LoadingCover`) comes before new nodes are in their places.
		await get_tree().process_frame
		var model := _build(id)
		if model == null:
			continue
		_stage.add_child(model)
		_frame(model)
		_viewport.size = Vector2i.ONE * _size * (LARGE_TIMES if id in LARGE else 1)
		_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		_fetch(id)
		_stage.remove_child(model)
		model.free()
	while _awaited > 0:
		await get_tree().process_frame
	is_done = true
	finished.emit()


# Asks for the render of `id` just drawn.
func _fetch(id: String) -> void:
	_awaited += 1
	var device := RenderingServer.get_rendering_device()
	if device == null:
		_keep(_viewport.get_texture().get_image().get_data(), id, _viewport.size)
		return
	device.texture_get_data_async(RenderingServer.texture_get_rd_texture(_viewport.get_texture().get_rid()), 0,
		_keep.bind(id, _viewport.size))


func _keep(pixels: PackedByteArray, id: String, size: Vector2i) -> void:
	var image := Image.create_from_data(size.x, size.y, false, Image.FORMAT_RGBA8, pixels)
	image.generate_mipmaps()
	_textures[id] = ImageTexture.create_from_image(image)
	_awaited -= 1


## Points the orthographic camera at `model` from `VIEW_DIR`, fitted to its projected bounds.
func _frame(model: Node3D) -> void:
	var box := bounds_of(model)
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


## The box round every mesh of `model` that shows, or one of a metre where there is none.
static func bounds_of(model: Node3D) -> AABB:
	var boxes: Array[AABB] = []
	_add_bounds(model, Transform3D.IDENTITY, boxes)
	if boxes.is_empty():
		return AABB(Vector3(-0.5, 0.0, -0.5), Vector3.ONE)
	var all := boxes[0]
	for box in boxes:
		all = all.merge(box)
	return all


static func _add_bounds(node: Node, parent: Transform3D, boxes: Array[AABB]) -> void:
	var xform := parent
	if node is Node3D:
		if not (node as Node3D).visible:
			return
		xform = parent * (node as Node3D).transform
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		boxes.append(xform * (node as MeshInstance3D).mesh.get_aabb())
	for child in node.get_children():
		_add_bounds(child, xform, boxes)


func _build(id: String) -> Node3D:
	if _types.has(id) and _types[id].has("units"):
		return _deposit_chunk(id)
	if ItemModel.builds(id):
		return ItemModel.build(id, _colors.get(id, Color.WHITE))
	var root := HullBuilder.new()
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
		_:
			return MachineModels.build(id)
	return root.node()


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


func _part(hull: HullBuilder, mesh: Mesh, color: Color, at: Vector3, tilt: Vector3 = Vector3.ZERO) -> void:
	hull.add(mesh, Transform3D(Basis.from_euler(tilt), at), color)


func _box(size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh


func _cyl(top: float, bottom: float, height: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	return mesh
