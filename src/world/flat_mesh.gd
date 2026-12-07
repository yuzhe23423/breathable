class_name FlatMesh
extends RefCounted
## Helper for the low-poly look: one normal per face.


## Returns `mesh`'s triangles as a new mesh whose faces are shaded flat
## (smooth group -1 keeps generate_normals from averaging shared corners).
static func flatten(mesh: Mesh) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for vertex in mesh.get_faces():
		st.add_vertex(vertex)
	st.generate_normals()
	return st.commit()
