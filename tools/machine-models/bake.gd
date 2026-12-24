extends SceneTree
## Builds machines from their scripts in `tools/machine-models/machines/` and saves what the game loads:
##   godot --headless --path . --script tools/machine-models/bake.gd -- <mask program> <work folder> <id>...
## For each id: `assets/models/machines/<id>.scn` (a mesh for each set of parts that moves together, with distant versions, and
## the plainer shape its shadow is drawn from) and `<id>_mask.png`. A machine whose script fails anywhere keeps the files it had.
## `bake.sh` compiles the mask program and runs this.

const Kit := preload("res://tools/machine-models/machine_kit.gd")
const Shade := preload("res://tools/machine-models/shade.gd")
const TO := "res://assets/models/machines"
const MASK_SIDE := 512
## Corners whose normals turn less than this many degrees merge, and more than that split, in the distant versions.
const MERGE_DEGREES := 40.0
const SPLIT_DEGREES := 60.0
## Fine rows give way to what stands in for them where their thinnest parts are drawn this many pixels wide.
const FINE_PIXELS := 1.2
## How the engine takes in a mask: data in all four channels, compressed on the card, with smaller versions.
const MASK_IMPORT := """[remap]

importer="texture"
type="CompressedTexture2D"

[params]

compress/mode=2
compress/high_quality=true
compress/normal_map=2
mipmaps/generate=true
process/fix_alpha_border=false
detect_3d/compress_to=0
"""
## Glass over something of its own shape, and what is drawn on faces: a coarser version of it would sink into that.
const WHOLE: Array[String] = ["lamp", "status", "glass", "tinted", "drawn"]


## Counts script errors: a part whose code fails is only left out of its machine, and the rest is built without it.
class Faults:
	extends Logger
	var count := 0

	func _log_error(_function: String, _file: String, _line: int, _code: String, _rationale: String, _editor_notify: bool,
			error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_SCRIPT:
			count += 1


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var failed := false
	for id in args.slice(2):
		failed = not _bake(id, args[0], args[1]) or failed
	quit(1 if failed else 0)


func _bake(id: String, program: String, work: String) -> bool:
	var began := Time.get_ticks_msec()
	var faults := Faults.new()
	OS.add_logger(faults)
	var maker := load("res://tools/machine-models/machines/%s.gd" % id) as GDScript
	var kit := Kit.new(id)
	maker.call("build", kit)
	var side := int(maker.get_script_constant_map().get("MASK_SIDE", MASK_SIDE))
	var made := Time.get_ticks_msec()
	var layout := kit.lay_out(side)
	var notes := work.path_join("%s.bin" % id)
	var mask := work.path_join("%s_mask.png" % id)
	kit.write_notes(notes, side, layout["uv2"])
	var said: Array = []
	if OS.execute(program, [notes, mask, OS.get_environment("RAYS") if OS.has_environment("RAYS") else "144", "1" if maker.get_script_constant_map().get("SUNK", false) else "0"], said, true) != 0:
		printerr("mask program failed: ", said)
		OS.remove_logger(faults)
		return false
	var root := _scene(kit, layout["uv2"])
	root.name = id.to_pascal_case()
	OS.remove_logger(faults)
	if faults.count > 0:
		printerr("%s: not saved, %d script errors" % [id, faults.count])
		root.free()
		return false
	var packed := PackedScene.new()
	packed.pack(root)
	var error := ResourceSaver.save(packed, TO.path_join("%s.scn" % id), ResourceSaver.FLAG_COMPRESS)
	if error == OK:
		var kept := TO.path_join("%s_mask.png" % id)
		error = DirAccess.copy_absolute(mask, ProjectSettings.globalize_path(kept))
		if not FileAccess.file_exists(kept + ".import"):
			FileAccess.open(kept + ".import", FileAccess.WRITE).store_string(MASK_IMPORT)
	print("KIT %s: %d triangles, %d sets, %.0f px/m, built %d ms, all %d ms; %s" % [id, kit.triangles(), kit.bodies.size(), layout["density"], made - began,
		Time.get_ticks_msec() - began, String(said[0]).strip_edges()])
	root.free()
	return error == OK


func _scene(kit: Kit, uv2: Array[PackedVector2Array]) -> Node3D:
	var root := Node3D.new()
	for k in kit.bodies.size():
		var b := kit.bodies[k]
		if b.index.is_empty():
			continue
		var node := MeshInstance3D.new()
		node.name = b.name.to_pascal_case()
		node.set_meta(BakedMachines.KIND_META, b.kind)
		node.mesh = _mesh(b, uv2[k])
		if b.kind == "skin":
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if b.rides != "":
			# It moves with the set it lies on.
			var under := root.get_node(b.rides.to_pascal_case() + "Pivot") as Node3D
			node.transform = under.transform.affine_inverse()
			under.add_child(node)
			node.owner = root
			continue
		if b.meta.is_empty():
			root.add_child(node)
			node.owner = root
			if k == 0:
				_add_shade(root, root, b)
			continue
		var pivot := Node3D.new()
		pivot.name = node.name + "Pivot"
		pivot.transform = b.pivot
		for key: StringName in b.meta:
			pivot.set_meta(key, b.meta[key])
		root.add_child(pivot)
		pivot.owner = root
		node.transform = b.pivot.affine_inverse()
		pivot.add_child(node)
		node.owner = root
		if b.throws:
			_add_shade(root, pivot, b)
	for l in kit.lamps:
		var lamp: Light3D
		if l.has("toward"):
			var beam := SpotLight3D.new()
			beam.basis = Basis.looking_at(l["toward"])
			beam.spot_range = l["range"]
			beam.spot_angle = l["degrees"]
			beam.spot_angle_attenuation = 0.5
			lamp = beam
		else:
			var bulb := OmniLight3D.new()
			bulb.omni_range = l["range"]
			if l["gleam"] >= 0.0:
				bulb.light_specular = l["gleam"]
			lamp = bulb
		lamp.name = "Lamp"
		lamp.position = l["at"]
		lamp.light_color = l["color"]
		lamp.light_energy = l["energy"]
		if l["inside"]:
			lamp.light_cull_mask &= ~BakedMachines.LAYER
		root.add_child(lamp, true)
		lamp.owner = root
	return root


# What stands still casts the machine's shadow; what turns mostly does so inside a housing, where no shadow is seen (`Kit.casts`).
func _add_shade(root: Node3D, holder: Node3D, b: Kit.Body) -> void:
	var node := MeshInstance3D.new()
	node.name = BakedMachines.SHADE
	node.set_meta(BakedMachines.KIND_META, "shade")
	node.mesh = Shade.of(b.verts, b.coarse())
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	node.transform = b.pivot.affine_inverse()
	holder.add_child(node)
	node.owner = root
	@warning_ignore("integer_division")
	print("KIT   shade: %d triangles" % ((node.mesh as ArrayMesh).surface_get_array_index_len(0) / 3))


func _mesh(b: Kit.Body, uv2: PackedVector2Array) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = b.verts
	arrays[Mesh.ARRAY_NORMAL] = b.normals
	arrays[Mesh.ARRAY_TEX_UV] = b.uvs
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	arrays[Mesh.ARRAY_COLOR] = b.colors
	arrays[Mesh.ARRAY_CUSTOM0] = b.finish
	if b.kind == "lantern":
		# Its shader reads no picture, so the texture coordinates carry where the bulb burns instead: x and z, then y.
		var plan := PackedVector2Array()
		var high := PackedVector2Array()
		for p in b.bulbs:
			plan.append(Vector2(p.x, p.z))
			high.append(Vector2(p.y, 0.0))
		arrays[Mesh.ARRAY_TEX_UV] = plan
		arrays[Mesh.ARRAY_TEX_UV2] = high
	if b.kind == "drawn":
		arrays[Mesh.ARRAY_TANGENT] = b.across
		arrays[Mesh.ARRAY_TEX_UV2] = b.extent
	var coarse := b.coarse()
	arrays[Mesh.ARRAY_INDEX] = coarse
	var format := Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	var full := ImporterMesh.new()
	full.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, null, b.name, format)
	if b.kind not in WHOLE:
		full.generate_lods(MERGE_DEGREES, SPLIT_DEGREES, [])
	var steps := PackedStringArray()
	for k in full.get_surface_lod_count(0):
		steps.append("%d@%.3f" % [full.get_surface_lod_indices(0, k).size() / 3, full.get_surface_lod_size(0, k)])
	print("KIT   %s: %d triangles, further off %s" % [b.name, b.index.size() / 3, ", ".join(steps)])
	if b.fine.is_empty():
		return full.get_mesh()
	var versions: Dictionary[float, PackedInt32Array] = {0.0: coarse}
	for k in full.get_surface_lod_count(0):
		versions[full.get_surface_lod_size(0, k)] = full.get_surface_lod_indices(0, k)
	var sizes: Array[float] = versions.keys()
	for f in b.fine:
		var swap := _swap_size(f)
		if swap not in sizes:
			sizes.append(swap)
	sizes.sort()
	var made: Dictionary[float, PackedInt32Array] = {}
	var plain := coarse
	for size in sizes:
		plain = versions.get(size, plain)
		made[size] = plain.duplicate()
		for f in b.fine:
			var close := size < _swap_size(f)
			made[size].append_array(b.index.slice(f["from"] if close else f["far"], f["far"] if close else f["to"]))
	arrays = full.get_surface_arrays(0)
	arrays[Mesh.ARRAY_INDEX] = made[0.0]
	made.erase(0.0)
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], made, format)
	mesh.surface_set_name(0, b.name)
	return mesh


# The size a version must have (what it may stray, in metres) for the engine to take it up where the fine row `f` gets too thin.
func _swap_size(f: Dictionary) -> float:
	return float(f["thin"]) / FINE_PIXELS / BakedMachines.LOD_BIAS
