extends RefCounted
## Petits modeles voxel construits par code (bras, sac, bouchon de peche, armures portees).
## l : liste de [centre, taille, couleur, code?] ; le shader commun dessine le grain des voxels de cote vs.
static func build(l: Array, vs := .025) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b in l:
		var c: Vector3 = b[0]; var h: Vector3 = b[1] * .5
		var col: Color = (b[2] if b[2] is Color else Color(b[2])).srgb_to_linear()
		var code: float = b[3] if b.size() > 3 else 0.0
		for ax in 3:
			for sg: float in [1.0, -1.0]:
				var n := Vector3.ZERO; n[ax] = sg
				var u := Vector3.ZERO; u[(ax + 1) % 3] = 1.0
				var v := Vector3.ZERO; v[(ax + 2) % 3] = sg
				var shade := 1.0 if n.y > -.5 else .8
				for k: Vector2 in [Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1)]:
					st.set_normal(n); st.set_uv(Vector2(vs, code)); st.set_color(Color(col.r * shade, col.g * shade, col.b * shade))
					st.add_vertex(c + n * h + u * h * k.x + v * h * k.y)
	return st.commit()
static func node(l: Array, vs := .025) -> MeshInstance3D:
	var m := MeshInstance3D.new(); m.mesh = build(l, vs); m.material_override = Models.mat
	return m
