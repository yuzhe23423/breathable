class_name RockRows
extends RefCounted
## Placed rocks that share one shape and one draw call, gathered as the raw rows a MultiMesh takes, so worker threads can
## fill them and the disk can keep them. Each rock carries its colour, the colour of the ground's dust round it and how
## far the ground lies below its middle (the rock shader banks dust against its foot).
##
## Usage:
##   var rows := RockRows.new()
##   rows.add(form, tint, dust, foot)
##   add_child(rows.node(RockShapes.shape(RockShapes.Size.STONE, 3), Surfaces.rock()))

## Numbers per rock: a transform by rows (12), a colour (4) and the custom data (4).
const WIDTH := 20

var data := PackedFloat32Array()


## Adds a rock standing at `form`, of colour `tint`, on ground of colour `dust` that lies `foot` metres above the
## rock's middle (below it when negative).
func add(form: Transform3D, tint: Color, dust: Color, foot: float) -> void:
	var b := form.basis
	var o := form.origin
	data.append_array(PackedFloat32Array([b.x.x, b.y.x, b.z.x, o.x, b.x.y, b.y.y, b.z.y, o.y, b.x.z, b.y.z, b.z.z, o.z,
		tint.r, tint.g, tint.b, 1.0, dust.r, dust.g, dust.b, foot]))


func size() -> int:
	@warning_ignore("integer_division")
	return data.size() / WIDTH


## The width in metres of the widest rock.
func widest() -> float:
	var most := 0.0
	for row in size():
		var at := row * WIDTH
		most = maxf(most, Vector3(data[at], data[at + 4], data[at + 8]).length())
	return most


## A node that draws every row as `mesh` with `material`. The shapes are 1 m across, and the engine measures how far off a
## plainer one will do without looking at each rock's size, so the node tells it that of the widest.
func node(mesh: Mesh, material: Material) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.use_custom_data = true
	many.mesh = mesh
	many.instance_count = size()
	many.buffer = data
	var out := MultiMeshInstance3D.new()
	out.multimesh = many
	out.material_override = material
	out.lod_bias = widest()
	return out
