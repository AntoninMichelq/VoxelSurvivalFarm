extends RefCounted
## Petits modeles arrondis construits par code (bras, sac, bouchon de peche, armures portees).
## l : liste de [centre, taille, couleur, code?] : chaque piece est un coussin aux aretes rondes.
const D := 4 ## carreaux par cote de face
static func build(l: Array, _vs := .025) -> ArrayMesh:
	var v := PackedVector3Array(); var nn := PackedVector3Array(); var cc := PackedColorArray(); var uu := PackedVector2Array(); var ix := PackedInt32Array()
	for b in l:
		var c: Vector3 = b[0]; var h: Vector3 = b[1] * .5; var r := minf(h.x, minf(h.y, h.z)); r = minf(r, maxf(r * .72, .012))
		var col: Color = (b[2] if b[2] is Color else Color(b[2])).srgb_to_linear(); var u := Vector2(0, b[3] if b.size() > 3 else 0.0); var k := h - Vector3.ONE * r
		for f in 6:
			var ax := f >> 1; var sg := 1.0 if f & 1 else -1.0; var o := v.size()
			for j in D + 1:
				for i in D + 1:
					var q := Vector3.ZERO; q[ax] = sg; q[(ax + 1) % 3] = tan((i * 2.0 / D - 1.0) * PI / 4); q[(ax + 2) % 3] = tan((j * 2.0 / D - 1.0) * PI / 4); var n := q.normalized()
					v.append(c + Vector3(signf(q.x) * k.x * minf(absf(q.x) * 1.0001, 1.0), signf(q.y) * k.y * minf(absf(q.y), 1.0), signf(q.z) * k.z * minf(absf(q.z), 1.0)) + n * r); nn.append(n); uu.append(u)
					var om := .84 + .16 * (n.y * .5 + .5); cc.append(Color(col.r * om, col.g * om, col.b * om))
			for j in D:
				for i in D:
					var a := o + j * (D + 1) + i
					ix.append_array([a, a + D + 1, a + 1, a + 1, a + D + 1, a + D + 2] if sg > 0 else [a, a + 1, a + D + 1, a + 1, a + D + 2, a + D + 1])
	var ar := []; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX] = v; ar[Mesh.ARRAY_NORMAL] = nn; ar[Mesh.ARRAY_COLOR] = cc; ar[Mesh.ARRAY_TEX_UV] = uu; ar[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar); return m
static func node(l: Array, vs := .025) -> MeshInstance3D:
	var m := MeshInstance3D.new(); m.mesh = build(l, vs); m.material_override = Models.mat
	return m
