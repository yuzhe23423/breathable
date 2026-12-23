extends SceneTree
## Joins pictures side by side into one sheet, the slices of a texture array:
## godot --headless --path . --script tools/look-textures/pack_sheet.gd -- out.png first.png second.png ...


func _init() -> void:
	var paths := OS.get_cmdline_user_args()
	var slices: Array[Image] = []
	for path in paths.slice(1):
		var picture := Image.load_from_file(path)
		picture.convert(Image.FORMAT_RGBA8)
		slices.append(picture)
	var side := slices[0].get_width()
	var sheet := Image.create(side * slices.size(), side, false, Image.FORMAT_RGBA8)
	for i in slices.size():
		sheet.blit_rect(slices[i], Rect2i(0, 0, side, side), Vector2i(i * side, 0))
	quit(sheet.save_png(paths[0]))
