extends RefCounted
## Fabrique les noeuds des constructions : maillage, collisions, vantaux, fondation, toits, peinture. Tout est mis en cache par type.
## Collisions : couche 2 = solide, couche 5 (VISEE) = visee seulement (echelles, tapis, pieces murales et de plafond).
const VISEE := 16
const COULEURS := {"bois": Color(.36, .22, .11), "pierre": Color(.36, .35, .33), "brique": Color(.40, .16, .10), "fer": Color(.27, .29, .32)}
var s: Node3D
var mat_flash: ShaderMaterial; var mat_eteint: ShaderMaterial; var mat_vise: ShaderMaterial
var par_forme := {} ## forme -> {materiau: type}
var _formes := {} ## type -> Array[[Shape3D, Transform3D]]
var _multi := {} ## type -> le modele a plusieurs pieces
var _profil := {} ## type -> {axe, h:[...]}
var _fond := {} ## materiau -> Mesh
var _secours := {}; var _clarte := {}; var _trous := {}

func _init(parent: Node3D) -> void:
	s = parent
	mat_flash = Models.mat.duplicate(); mat_flash.set_shader_parameter("flash", 0.8)
	mat_eteint = ShaderMaterial.new(); mat_eteint.shader = Shader.new() # feu eteint : les flammes disparaissent, le bois noircit
	mat_eteint.shader.code = Models.mat.shader.code.replace("ALBEDO = ", "if (code > .75) discard;\n\tc *= .55;\n\tALBEDO = ")
	for b in Data.builds: if Data.builds[b].has("forme"): par_forme.get_or_add(Data.builds[b].forme, {})[Data.builds[b].mat] = b
func matiere(b: String) -> String: ## bois, pierre, brique ou fer, pour les couleurs, les sons et la resistance
	var d: Dictionary = s.def(b)
	if d.has("mat"): return d.mat
	var c: Dictionary = d.get("cout", {})
	if c.get("pierre", 0) > c.get("bois", 0) + c.get("planche", 0): return "pierre"
	return "fer" if c.get("lingot_fer", 0) + c.get("lingot_cuivre", 0) > 0 and not (c.has("bois") or c.has("planche")) else "bois"

func modele(b: String) -> String: return "build/coffre" if b == "butin" else "build/" + b

func plusieurs(b: String) -> bool:
	if not _multi.has(b):
		var n := 0; var sc := Models.scene(modele(b))
		if sc:
			var x := sc.instantiate(); n = x.find_children("*", "MeshInstance3D", true, false).size(); x.free()
		_multi[b] = n > 1
	return _multi[b]

func visuel(b: String) -> Node3D:
	var n: Node3D
	if not Models.has(modele(b)): n = _volume(b)
	elif plusieurs(b): n = Models.instance(modele(b))
	else:
		var mi := MeshInstance3D.new(); mi.mesh = Models.mesh(modele(b)); mi.material_override = Models.mat; n = Node3D.new(); n.add_child(mi)
	if b == "butin": n.scale = Vector3.ONE * 0.65
	if s.def(b).has("mange"): for q in ["garni", "comble"]: var g := n.find_child(q, true, false) as Node3D; if g: g.visible = false # se montrent selon le contenu
	var z2: Array = s.def(b).size; var gros: float = maxf(z2[0], maxf(z2[1], z2[2]))
	for m in n.find_children("*", "MeshInstance3D", true, false):
		m.visibility_range_end = 420.0 if gros >= 2.9 else 150.0; m.visibility_range_end_margin = 10.0
	n.name = "Modele"
	return n
## Modele pas encore dessine : volumes aux bonnes dimensions, ouvertures et vantaux compris.
func _volume(b: String) -> Node3D:
	var n := Node3D.new(); var col: Color = COULEURS[matiere(b)]
	for f in formes(b): _bloc(n, f, col)
	for v in _vantaux_secours(b):
		var p := Node3D.new(); p.name = v[0]; p.position = v[1]; n.add_child(p); _bloc(p, _boite(v[2], v[3]), col * .72)
	return n
func _bloc(n: Node3D, f: Array, col: Color) -> void:
	var mi := MeshInstance3D.new(); mi.material_override = Models.mat; n.add_child(mi)
	if f[0] is BoxShape3D:
		var z: Vector3 = f[0].size; var k := [z.snappedf(.01), col]
		if not _secours.has(k): _secours[k] = pave(z, col)
		mi.mesh = _secours[k]; mi.transform = f[1] * Transform3D(Basis(), Vector3(0, z.y * .5, 0))
	else:
		if not _secours.has(f[0]): _secours[f[0]] = _prisme(f[0].points, col)
		mi.mesh = _secours[f[0]]; mi.transform = f[1]
static func _prisme(q: PackedVector3Array, col: Color) -> Mesh: ## 8 points de _pente ou _dalle : a gauche haut/bas, a droite haut/bas, pour chaque bout
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var c := Vector3.ZERO
	for v in q: c += v / q.size()
	for f in [[0, 2, 6, 4], [1, 3, 7, 5], [0, 1, 3, 2], [4, 5, 7, 6], [0, 1, 5, 4], [2, 3, 7, 6]]:
		var a := q[f[0]]; var n := (q[f[1]] - a).cross(q[f[2]] - a).normalized(); var o: Array = f.duplicate()
		if n.dot((a + q[f[2]]) * .5 - c) < 0: n = -n
		else: o.reverse()
		for i in [0, 1, 2, 0, 2, 3]: st.set_normal(n); st.set_color(col); st.set_uv(Vector2.ZERO); st.add_vertex(q[o[i]])
	return st.commit()

func corps(st: Dictionary) -> Node3D:
	var d: Dictionary = s.def(st.b)
	var c: PhysicsBody3D = AnimatableBody3D.new() if d.get("raft", false) else StaticBody3D.new()
	c.collision_layer = 2; c.collision_mask = 0; c.set_meta("sid", st.id); c.position = st.pos; c.rotation.y = st.rot
	if st.g != 0 and st.c.w >= 10: return c # monte par toits()
	if c is AnimatableBody3D: c.sync_to_physics = false
	if d.snap in ["mural", "plafond", "echelle"] or d.get("plat", false): c.collision_layer = VISEE
	var v := visuel(st.b); c.add_child(v)
	for f in formes(st.b): _ajoute(c, f)
	if d.get("door", false):
		var l := []
		for p in _portes_de(v, d.get("double", false)):
			var pc := StaticBody3D.new(); pc.collision_layer = 2; pc.collision_mask = 0; pc.set_meta("sid", st.id); p.add_child(pc)
			var a := _aabb(p, Transform3D.IDENTITY)
			if d.get("double", false): var x := a.end.x if a.get_center().x > 0 else a.position.x; a = a.expand(Vector3(x + signf(x) * 0.06, a.get_center().y, a.get_center().z)) # les deux battants se joignent : aucun rayon ne passe entre eux
			var bs := BoxShape3D.new(); bs.size = a.size.max(Vector3.ONE * 0.12); _ajoute(pc, [bs, Transform3D(Basis(), a.get_center())])
			l.append([p, pc, _pivot(st.b, a.get_center())])
		c.set_meta("vantaux", l)
	if st.g != 0 and st.c.y == 0 and st.c.w == 0:
		var m := MeshInstance3D.new(); m.mesh = fondation(st.b); m.material_override = Models.mat; m.visibility_range_end = 420.0; c.add_child(m)
		_ajoute(c, _boite(Vector3(0, -0.95, 0), Vector3(2.98, 1.9, 2.98))) # pleine : rien ne se glisse sous le plancher au bord de l'eau
	peint(c, st)
	if s.def(st.b).get("ecrit", false): ecriteau(c, st)
	return c
func _portes_de(v: Node, double: bool) -> Array:
	var l := []
	for k in (["porte_g", "porte_d"] if double else ["porte"]):
		var p := v.find_child(k, true, false) as Node3D
		if p: l.append(p)
	if l.is_empty(): var p := v.find_child("porte*", true, false) as Node3D; if p: l.append(p)
	return l
## Rotation d'ouverture d'un vantail (vecteur d'Euler) d'apres la place de sa charniere : vers l'avant (-Z), la trappe vers le haut.
func _pivot(b: String, c: Vector3) -> Vector3:
	if s.def(b).snap == "floor":
		return Vector3(deg_to_rad(100) * (1.0 if c.z < 0 else -1.0), 0, 0) if absf(c.z) >= absf(c.x) else Vector3(0, 0, deg_to_rad(100) * (1.0 if c.x > 0 else -1.0))
	return Vector3(0, deg_to_rad(105) * (1.0 if c.x >= 0 else -1.0), 0)

func _ajoute(c: Node, f: Array) -> void:
	var cs := CollisionShape3D.new(); cs.shape = f[0]; cs.transform = f[1]; c.add_child(cs)

static func _boite(c: Vector3, z: Vector3, b := Basis()) -> Array:
	var bs := BoxShape3D.new(); bs.size = z; return [bs, Transform3D(b, c)]
static func _cadre(z: Vector3, o: Rect2) -> Array: ## mur perce : montants, linteau, allege
	var r := []; var x0 := -z.x / 2
	if o.position.x - x0 > 0.02: r.append(_boite(Vector3((x0 + o.position.x) / 2, z.y / 2, 0), Vector3(o.position.x - x0, z.y, z.z)))
	if -x0 - o.end.x > 0.02: r.append(_boite(Vector3((-x0 + o.end.x) / 2, z.y / 2, 0), Vector3(-x0 - o.end.x, z.y, z.z)))
	if z.y - o.end.y > 0.02: r.append(_boite(Vector3(o.get_center().x, (z.y + o.end.y) / 2, 0), Vector3(o.size.x, z.y - o.end.y, z.z)))
	return r
const TRAPPE := 1.2 ## cote de l'ouverture d'une trappe

func formes(b: String) -> Array:
	if _formes.has(b): return _formes[b]
	var r := []; var d: Dictionary = s.def(b); var z := Vector3(d.size[0], d.size[1], d.size[2])
	if d.snap == "floor" and d.get("door", false):
		var l := (z.x - TRAPPE) / 2
		for k in [-1.0, 1.0]: r.append(_boite(Vector3(k * (TRAPPE + l) / 2, z.y / 2, 0), Vector3(l, z.y, z.z))); r.append(_boite(Vector3(0, z.y / 2, k * (TRAPPE + l) / 2), Vector3(TRAPPE, z.y, l)))
	elif d.get("door", false) or d.has("trou"): r = _cadre(z, trou(b))
	elif b.begins_with("escalier") or d.snap == "roof": r = _pente(b, z)
	elif b == "serre": # entree cote -Z
		var ha := 2.05
		for k in [-1.0, 1.0]:
			r.append(_boite(Vector3(k * 2.92, ha / 2, 0), Vector3(0.16, ha, 6)))
			r.append(_boite(Vector3(k * 1.9, z.y / 2 - 0.35, -2.92), Vector3(2.2, z.y - 0.7, 0.16)))
			var q := PackedVector3Array()
			for zz in [-3.0, 3.0]: for x in [Vector2(k * 3.0, 2.0), Vector2(0, 3.25)]: for dy in [0.15, 0.0]: q.append(Vector3(x.x, x.y + dy, zz))
			var c := ConvexPolygonShape3D.new(); c.points = q; r.append([c, Transform3D.IDENTITY])
		r.append(_boite(Vector3(0, 1.4, 2.92), Vector3(6, 2.8, 0.16))); r.append(_boite(Vector3(0, 2.75, -2.92), Vector3(1.7, 0.75, 0.16)))
	elif b == "feu_camp": r.append(_boite(Vector3(0, 0.15, 0), Vector3(0.9, 0.3, 0.9)))
	elif d.snap == "free" and not d.get("plat", false) and not d.get("raft", false) and b != "butin" and b != "pieux" and Models.has(modele(b)): r = _tranches(b, z)
	else: r.append(_boite(Vector3(0, z.y / 2, 0), z))
	_formes[b] = r
	return r

## Boites serrees autour du modele : par tranche de hauteur, une par morceau (pied, poteau, plateau), prolongee tant que l'emprise ne change pas.
func _tranches(b: String, z: Vector3) -> Array:
	const P := 0.1
	var n: Node3D = Models.scene(modele(b)).instantiate(); var l := []; var cadre := Rect2(-z.x / 2, -z.z / 2, z.x, z.z)
	for i in ceili(z.y / P): l.append([])
	for m in ([n] if n is MeshInstance3D else []) + n.find_children("*", "MeshInstance3D", true, false):
		var t := Transform3D.IDENTITY; var q: Node = m
		while q != n and q is Node3D: t = q.transform * t; q = q.get_parent()
		var f: PackedVector3Array = t * m.mesh.get_faces()
		for i in range(0, f.size(), 3):
			var a := AABB(f[i], Vector3.ZERO).expand(f[i + 1]).expand(f[i + 2])
			for k in range(maxi(floori((a.position.y + 0.01) / P), 0), mini(ceili((a.end.y - 0.01) / P), l.size())): _morceau(l[k], _emprise(f, i, k * P, (k + 1) * P))
	n.free()
	var r := []; var piles := [] # piles : [emprise, bas, haut]
	for k in l.size():
		for e: Rect2 in l[k]:
			e = e.intersection(cadre)
			if e.size.x * e.size.y < 0.002: continue
			var pris := false
			for p in piles:
				var v: Vector2 = (p[0].position - e.position).abs().max((p[0].end - e.end).abs())
				if p[2] == k and not pris and maxf(v.x, v.y) < 0.13: p[0] = p[0].merge(e); p[2] = k + 1; pris = true
			if not pris: piles.append([e, k, k + 1])
	for p in piles:
		var c: Vector2 = p[0].get_center(); var u: Vector2 = p[0].size.max(Vector2.ONE * (0.12 if piles.size() > 4 else 0.24)); var y1 := minf(p[2] * P, z.y)
		r.append(_boite(Vector3(c.x, (p[1] * P + y1) / 2, c.y), Vector3(u.x, y1 - p[1] * P, u.y)))
	return r if r else [_boite(Vector3(0, z.y / 2, 0), z)]
static func _emprise(f: PackedVector3Array, i: int, y0: float, y1: float) -> Rect2: ## emprise au sol de la part d'un triangle entre deux hauteurs
	var r := Rect2(); var ok := false
	for k in 3:
		var a := f[i + k]; var b := f[i + (k + 1) % 3]
		for y in [clampf(a.y, y0, y1), clampf(b.y, y0, y1)]:
			var p := a if absf(b.y - a.y) < 1e-5 else a.lerp(b, clampf((y - a.y) / (b.y - a.y), 0, 1))
			if p.y < y0 - 1e-4 or p.y > y1 + 1e-4: continue
			var q := Vector2(p.x, p.z); r = r.expand(q) if ok else Rect2(q, Vector2.ZERO); ok = true
			if absf(b.y - a.y) < 1e-5: r = r.expand(Vector2(b.x, b.z))
	return r
static func _morceau(l: Array, e: Rect2) -> void: ## ajoute une emprise, fondue avec celles qu'elle touche
	var i := 0
	while i < l.size():
		if l[i].grow(0.02).intersects(e, true): e = e.merge(l[i]); l.remove_at(i); i = 0
		else: i += 1
	l.append(e)

## Ouverture d'un mur (x, y, largeur, hauteur) ; vide si le mur est plein. Le vantail du modele donne la porte.
func trou(b: String) -> Rect2:
	if _trous.has(b): return _trous[b]
	var d: Dictionary = s.def(b); var r := Rect2()
	if d.has("trou"): r = Rect2(-d.trou[0] * .5, 0, d.trou[0], d.trou[1])
	elif d.get("forme", "") == "fenetre": r = Rect2(-0.7, 0.85, 1.4, 1.35)
	elif d.get("door", false) and d.snap == "wall":
		var h: float = d.size[1]; var a := _defaut(b); var sc := Models.scene(modele(b))
		if sc:
			var n: Node3D = sc.instantiate(); var u := AABB()
			for p in _portes_de(n, d.get("double", false)):
				var t := Transform3D.IDENTITY; var q: Node = p
				while q != n and q is Node3D: t = q.transform * t; q = q.get_parent()
				var e := _aabb(p, t); u = u.merge(e) if u.size != Vector3.ZERO else e
			n.free()
			if u.size != Vector3.ZERO: a = Rect2(u.position.x, 0, u.size.x, u.end.y)
		var m := 1.45 if d.get("double", false) or d.get("chaine", false) else 1.3
		var x0 := clampf(a.position.x, -m, -0.45); var x1 := clampf(a.end.x, 0.45, m); var y1 := clampf(a.end.y, minf(2.1, h), minf(h, 2.95))
		r = Rect2(x0, 0, x1 - x0, h if h < 2.1 else y1)
	_trous[b] = r
	return r
func _defaut(b: String) -> Rect2:
	var d: Dictionary = s.def(b); var h: float = d.size[1]
	if d.get("double", false): return Rect2(-1.2, 0, 2.4, 2.7)
	return Rect2(-1.0, 0, 2.0, h - .1) if h < 2.1 else Rect2(-0.65, 0, 1.3, 2.25)
func _vantaux_secours(b: String) -> Array: ## [nom, charniere, centre, taille]
	var d: Dictionary = s.def(b)
	if not d.get("door", false): return []
	if d.snap == "floor": return [["porte", Vector3(0, .1, .6), Vector3(0, 0, -.6), Vector3(1.2, .12, 1.2)]]
	var o := _defaut(b); var y := o.size.y / 2; var e: float = d.size[2] * .5
	if d.get("double", false): return [["porte_g", Vector3(o.position.x, 0, 0), Vector3(o.size.x / 4, y, 0), Vector3(o.size.x / 2, o.size.y, e)], ["porte_d", Vector3(o.end.x, 0, 0), Vector3(-o.size.x / 4, y, 0), Vector3(o.size.x / 2, o.size.y, e)]]
	return [["porte", Vector3(o.position.x, 0, 0), Vector3(o.size.x / 2, y, 0), Vector3(o.size.x, o.size.y, e)]]

func _aabb(n: Node3D, t: Transform3D) -> AABB:
	var r := AABB(); var ok := false
	if n is MeshInstance3D and n.mesh: r = t * n.mesh.get_aabb(); ok = true
	for c in n.get_children():
		if c is Node3D and not c is CollisionObject3D:
			var a := _aabb(c, t * c.transform)
			if a.size != Vector3.ZERO: r = r.merge(a) if ok else a; ok = true
	return r

## Profil des hauteurs du modele le long de sa pente, en 6 tranches.
func profil(b: String) -> Dictionary:
	if _profil.has(b): return _profil[b]
	var N := 6; var d: Dictionary = s.def(b); var hz := []; var hx := []
	for i in N: hz.append(0.0); hx.append(0.0)
	if Models.has(modele(b)):
		var m := Models.mesh(modele(b))
		for su in m.get_surface_count():
			for v: Vector3 in m.surface_get_arrays(su)[Mesh.ARRAY_VERTEX]:
				if absf(v.x) > d.size[0] * 0.5 - 0.02 or absf(v.z) > d.size[2] * 0.5 - 0.02: continue
				var i := clampi(int((v.z / d.size[2] + 0.5) * N), 0, N - 1); hz[i] = maxf(hz[i], v.y)
				i = clampi(int((v.x / d.size[0] + 0.5) * N), 0, N - 1); hx[i] = maxf(hx[i], v.y)
	else: for i in N: var k := (i + 0.5) / N; hz[i] = d.size[1] * (1.0 - k if d.snap != "roof" else 1.0 - absf(k * 2.0 - 1.0)); hx[i] = d.size[1]
	var ez: float = hz.max() - hz.min() + absf(hz[0] - hz[-1]); var ex: float = hx.max() - hx.min() + absf(hx[0] - hx[-1]) # une vraie pente l'emporte sur un creux entre deux limons
	_profil[b] = {"axe": "z" if ez >= ex else "x", "h": hz if ez >= ex else hx}
	return _profil[b]

func _pente(b: String, z: Vector3) -> Array:
	var p := profil(b); var h: Array = p.h; var n := h.size(); var r := []; var L: float = z.z if p.axe == "z" else z.x; var W: float = z.x if p.axe == "z" else z.z
	var e := 0.22 if s.def(b).snap == "roof" else 0.3 if matiere(b) in ["bois", "fer"] else 0.8 # marches de pierre et de brique : pleines dessous
	# points de la ligne de crete : extrapoles aux bords
	var pts := PackedVector2Array(); var mono: bool = absf(h[0] - h[-1]) > z.y * 0.4
	if mono:
		var haut: float = z.y if b.begins_with("escalier") else maxf(h[0], h[-1]); var bas: float = 0.0 if b.begins_with("escalier") else minf(h[0], h[-1])
		pts = [Vector2(-L / 2, haut if h[0] > h[-1] else bas), Vector2(L / 2, bas if h[0] > h[-1] else haut)]
	else: pts = [Vector2(-L / 2, minf(h[0], h[-1])), Vector2(0, h.max()), Vector2(L / 2, minf(h[0], h[-1]))]
	for i in pts.size() - 1:
		var q := PackedVector3Array()
		for a: Vector2 in [pts[i], pts[i + 1]]: for w in [-W / 2, W / 2]: for dy in [0.0, -e]:
			var y: float = a.y + dy if e == 0.22 else maxf(a.y + dy, minf(a.y, 0.0))
			q.append(Vector3(w, y, a.x) if p.axe == "z" else Vector3(a.x, y, w))
		var c := ConvexPolygonShape3D.new(); c.points = q; r.append([c, Transform3D.IDENTITY])
	return r

## Direction locale (unitaire) vers le haut d'une piece en pente.
func sens_pente(b: String) -> Vector3:
	var p := profil(b); var k: float = -1.0 if p.h[0] > p.h[-1] else 1.0
	return Vector3(0, 0, k) if p.axe == "z" else Vector3(k, 0, 0)

func fondation(b: String) -> Mesh:
	var k := matiere(b)
	if not _fond.has(k): _fond[k] = Models.mesh("build/fondation_" + k) if Models.has("build/fondation_" + k) else pave(Vector3(2.98, 1.9, 2.98), {"bois": Color(.24, .21, .18), "pierre": Color(.30, .29, .27), "brique": Color(.29, .20, .16), "fer": Color(.22, .23, .25)}[k])
	return _fond[k]

## Pave uni dont le dessus est a y=0 : secours quand un modele manque.
static func pave(z: Vector3, col: Color) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces := [[Vector3.UP, Vector3.RIGHT, Vector3.BACK], [Vector3.RIGHT, Vector3.BACK, Vector3.UP], [Vector3.LEFT, Vector3.BACK, Vector3.UP], [Vector3.BACK, Vector3.RIGHT, Vector3.UP], [Vector3.FORWARD, Vector3.RIGHT, Vector3.UP], [Vector3.DOWN, Vector3.RIGHT, Vector3.BACK]]
	for f in faces:
		var c: Vector3 = f[0] * z * 0.5 - Vector3(0, z.y * 0.5, 0); var u: Vector3 = f[1] * z * 0.5; var v: Vector3 = f[2] * z * 0.5
		var q := [c - u - v, c + u - v, c + u + v, c - u + v]
		if f[1].cross(f[2]).dot(f[0]) > 0: q.reverse()
		for i in [0, 1, 2, 0, 2, 3]:
			st.set_normal(f[0]); st.set_color(col * (0.55 if q[i].y < -z.y * 0.5 else 1.0)); st.set_uv(Vector2.ZERO); st.add_vertex(q[i])
	return st.commit()

# ------------------------------------------------------------------ peinture
## Teinte d'une construction (data.t) : le nuanceau garde le relief et remplace la couleur, sans materiau en plus.
func peint(c: Node, st: Dictionary) -> void:
	var m := c.get_node_or_null("Modele")
	if m == null: return
	var i: int = st.data.get("t", 0); var l: Array = s.chantier.TEINTES; var v := Color(0, 0, 0, 0)
	if i > 0 and i < l.size(): var q: Color = (l[i][1] as Color).srgb_to_linear(); v = Color(q.r, q.g, q.b, 0.98)
	elif not c.has_meta("peint"): return
	c.set_meta("peint", true); var k := clarte(st.b)
	for x in m.find_children("*", "MeshInstance3D", true, false): x.set_instance_shader_parameter("peinture", v); x.set_instance_shader_parameter("clarte", k)
## Texte peint sur la planche d'un panneau : le corps s'adapte a la longueur.
func ecriteau(c: Node, st: Dictionary) -> void:
	var t := str(st.data.get("texte", "")); var l: Label3D = c.get_node_or_null("Texte")
	if t == "":
		if l: l.queue_free(); c.remove_child(l)
		return
	if l == null:
		l = Label3D.new(); l.name = "Texte"; l.position = Vector3(0, 1.075, -0.034); l.rotation.y = PI; l.pixel_size = 0.0022; l.width = 380.0; l.outline_size = 0; l.shaded = true; l.double_sided = false
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.modulate = Color(.13, .07, .03); l.visibility_range_end = 45.0; l.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS; l.font = load("res://fonts/archipel_titre.woff2"); c.add_child(l)
	l.text = t
	for z in [84, 68, 56, 46, 38, 32, 26, 22]:
		l.font_size = z; var q := l.font.get_multiline_string_size(t, HORIZONTAL_ALIGNMENT_CENTER, 380.0, z, -1, TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE)
		if q.y <= 190.0 and q.x <= 380.0: break
func clarte(b: String) -> float: ## luminance moyenne des faces visibles du modele (dessous exclu), pour que la peinture ait la meme couleur sur tous les materiaux
	if _clarte.has(b): return _clarte[b]
	var t := 0.0; var n := 0.0
	if Models.has(modele(b)):
		var m := Models.mesh(modele(b))
		for su in m.get_surface_count():
			var a := m.surface_get_arrays(su); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			if not a[Mesh.ARRAY_COLOR] is PackedColorArray: continue
			var co: PackedColorArray = a[Mesh.ARRAY_COLOR]; var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] is PackedInt32Array else PackedInt32Array(range(v.size()))
			for i in range(0, ix.size() - 2, 3):
				var f := (v[ix[i + 1]] - v[ix[i]]).cross(v[ix[i + 2]] - v[ix[i]]); var s_ := f.length()
				if f.y > .3 * s_: continue # Godot tourne dans l'autre sens : ce produit pointe vers l'interieur
				var q := co[ix[i]]; t += (q.r * .3 + q.g * .59 + q.b * .11) * s_; n += s_
	_clarte[b] = maxf(.02, t / n) if n > 0.0 else COULEURS[matiere(b)].get_luminance()
	return _clarte[b]

# ------------------------------------------------------------------ toits : des cases voisines dans le sens de la pente forment un seul grand toit
var _demis := {}; var _pignons := {} ## materiau -> [moitie avant, moitie arriere] ; [triangle, carre du dessous]
func _demi_toits(mt: String) -> Array: ## pans avant et arriere du modele : coiffes du faitage, puis nus (en plein pan)
	if _demis.has(mt): return _demis[mt]
	var l := []; var b: String = par_forme.toit[mt]
	if not Models.has(modele(b)):
		for k in [0, 1]: l.append(_prisme(_dalle(-1.5 * (1 - k), 0.0 if k == 0 else 1.5, 1.5 * k), COULEURS[mt] * 1.1))
		_demis[mt] = l + l; return _demis[mt]
	var n: Node3D = Models.scene(modele(b)).instantiate(); var f := n.find_child("faitage", true, false) as MeshInstance3D
	for coiffe in [true, false]:
		for cote in [-1.0, 1.0]:
			var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var plan := [Plane(Vector3(0, 0, -cote), 0.0)]
			_verse(st, Models.mesh(modele(b)), plan)
			if coiffe and f: _verse(st, f.mesh, plan)
			st.index(); l.append(st.commit())
	n.free(); _demis[mt] = l
	return l
## Verse un maillage dans st, taille sous chaque plan : normales, couleurs et codes suivent la coupe ; une face couchee sur un plan disparait.
static func _verse(st: SurfaceTool, m: Mesh, plans: Array, t := Transform3D.IDENTITY, tn := Basis.IDENTITY) -> void:
	for su in m.get_surface_count():
		var a := m.surface_get_arrays(su); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]; var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var co: PackedColorArray = a[Mesh.ARRAY_COLOR] if a[Mesh.ARRAY_COLOR] else PackedColorArray(); var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV] if a[Mesh.ARRAY_TEX_UV] else PackedVector2Array()
		for i in range(0, ix.size(), 3):
			var p := []
			for k in 3: var j := ix[i + k]; p.append([v[j], n[j], co[j] if co else Color.GRAY, uv[j] if uv else Vector2.ZERO])
			for pl: Plane in plans:
				p = _coupe(p, pl)
				if p.is_empty(): break
			for k in range(1, p.size() - 1):
				for e in [0, k, k + 1]: st.set_normal((tn * p[e][1]).normalized()); st.set_color(p[e][2]); st.set_uv(p[e][3]); st.add_vertex(t * p[e][0])
static func _coupe(p: Array, pl: Plane) -> Array: ## garde ce qui est sous le plan ; un sommet : [place, normale, couleur, uv]
	var d := []; var hors := 0; var sur := 0
	for q in p:
		var x := pl.distance_to(q[0]); d.append(x)
		if x > 1e-5: hors += 1
		elif x > -1e-5: sur += 1
	if hors + sur == p.size(): return []
	if hors == 0: return p
	var r := []
	for i in p.size():
		var j := (i + 1) % p.size()
		if d[i] <= 1e-5: r.append(p[i])
		if (d[i] > 1e-5 and d[j] < -1e-5) or (d[j] > 1e-5 and d[i] < -1e-5):
			var k: float = d[i] / (d[i] - d[j]); r.append([p[i][0].lerp(p[j][0], k), p[i][1].lerp(p[j][1], k), p[i][2].lerp(p[j][2], k), p[i][3].lerp(p[j][3], k)])
	return r
static func _dalle(z0: float, ya: float, yb: float) -> PackedVector3Array: ## demi-pan de toit, de z0 a z0 + 1,5
	var q := PackedVector3Array()
	for v in [Vector2(z0, ya), Vector2(z0 + 1.5, yb)]: for x in [-1.5, 1.5]: for dy in [0.08, -0.16]: q.append(Vector3(x, v.y + dy, v.x))
	return q
## Pignon taille dans le mur du meme materiau : triangle de z=-1,5 (bas) a z=0 (haut 1,5 m), et carre plein pour dessous.
func _pignon(mt: String) -> Array:
	if _pignons.has(mt): return _pignons[mt]
	var b: String = par_forme.mur[mt]; var l := []
	if Models.has(modele(b)):
		var fin: float = 0.16 / s.def(b).size[2]; var m := Models.mesh(modele(b))
		for plein in [false, true]: l.append(_taille(m, fin, plein))
	else:
		for plein in [false, true]:
			var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for i in 15: var lo := 1.5 if plein else 1.5 - i * 0.1; st.append_from(pave(Vector3(0.16, 0.1, lo), COULEURS[mt] * [1.0, 0.94, 0.6, 1.05, 0.98][i % 5]), 0, Transform3D(Basis(), Vector3(0, (i + 1) * 0.1, -lo / 2)))
			l.append(st.commit())
	_pignons[mt] = l
	return l
static func _taille(m: Mesh, fin: float, plein: bool) -> Mesh: ## moitie gauche du mur (x de -1,5 a 0, y de 0 a 1,5), tournee dans le plan z, coupee sous la pente
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pente := Plane(Vector3(0, 1, 0), 1.5) if plein else Plane(Vector3(-1, 1, 0).normalized(), 1.5 / sqrt(2.0))
	_verse(st, m, [Plane(Vector3(1, 0, 0), 0.0), pente], Transform3D(Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-fin, 0, 0)), Vector3.ZERO), Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0)))
	st.index(); return st.commit()
## Recompose tous les toits d'une grille apres une pose ou un retrait. Grille d'essai (plan) : g.rots donne les angles, g.noeuds les noeuds a remplir.
func toits(g: Dictionary) -> void:
	for c: Vector4i in g.cells:
		if c.w < 10: continue
		var p := coupe(g, c); var ax := _axe(g, c); var v: Variant = g.cells[c]; var b: String = v if v is String else s.structures[v].b
		var lat := Vector4i(ax.z, 0, -ax.x, 0) # -> cote +X local
		var sig := [p[0], p[1], not _pareil(g, c, lat, ax, p[0], p[1]), not _pareil(g, c, -lat, ax, p[0], p[1]), b]
		var n: Node3D = g.noeuds[c] if v is String else s.node(v)
		if n and n.get_meta("sig", []) != sig:
			n.set_meta("sig", sig); _compose(n, p[0], p[0] + p[1] + 1, sig[2], sig[3], matiere(b), not v is String)
			if not v is String: peint(n, s.structures[v])
func coupe(g: Dictionary, c: Vector4i) -> Array[int]: ## nombre de cases de toit avant et apres, dans le sens de la pente
	var ax := _axe(g, c); var j := 0; var k := 0
	while j < 5 and _toit(g, c - ax * (j + 1), ax): j += 1
	while k < 5 and _toit(g, c + ax * (k + 1), ax): k += 1
	return [j, k]
static func _pan(j: int, tot: int) -> Array: ## hauteurs de depart et de fin du j-ieme demi-pan
	var y := mini(j, tot * 2 - 1 - j) * 1.5
	return [y, y + 1.5] if j < tot else [y + 1.5, y]
## Hauteur locale du dessous d'un plancher ou d'un toit, au z local donne.
func dessous(st: Dictionary, z: float) -> float:
	if st.c.w < 10: return 0.0
	var p := coupe(s.grids[st.g], st.c); var h := 0 if z < 0 else 1; var y := _pan(p[0] * 2 + h, p[0] + p[1] + 1)
	return lerpf(y[0], y[1], clampf((z + 1.5 - h * 1.5) / 1.5, 0, 1)) - 0.16
func _axe(g: Dictionary, c: Vector4i) -> Vector4i: ## pas de grille vers +Z local
	var v: Vector3 = Basis(Vector3.UP, (g.rots[c] if g.has("rots") else s.structures[g.cells[c]].rot) - g.yaw).z * 2.0; return Vector4i(roundi(v.x), 0, roundi(v.z), 0)
func _toit(g: Dictionary, c: Vector4i, ax: Vector4i) -> bool:
	if not g.cells.has(c): return false
	var a := _axe(g, c); return a == ax or a == -ax
func _pareil(g: Dictionary, c: Vector4i, lat: Vector4i, ax: Vector4i, j: int, k: int) -> bool: ## le toit d'a cote a la meme coupe : pas de pignon entre les deux
	for i in range(-j, k + 1): if not _toit(g, c + lat + ax * i, ax): return false
	return not (_toit(g, c + lat - ax * (j + 1), ax) and j < 5) and not (_toit(g, c + lat + ax * (k + 1), ax) and k < 5)
func _compose(n: Node3D, i: int, tot: int, px: bool, mx: bool, mt: String, solide := true) -> void:
	for ch in n.get_children(): n.remove_child(ch); ch.queue_free()
	var m := Node3D.new(); m.name = "Modele"; n.add_child(m); var d := _demi_toits(mt); var pg := _pignon(mt)
	for h in 2:
		var j := i * 2 + h; var avant := j < tot; var y := mini(j, tot * 2 - 1 - j) * 1.5
		# la moitie avant du modele occupe z -1,5..0 ; la moitie arriere 0..1,5
		var dz := (0.0 if h == 0 else 1.5) if avant else (-1.5 if h == 0 else 0.0)
		_piece(m, d[(0 if avant else 1) + (0 if j == tot - 1 or j == tot else 2)], Transform3D(Basis(), Vector3(0, y, dz)))
		var z0 := -1.5 + h * 1.5; var yy := _pan(j, tot); var ya: float = yy[0]; var yb: float = yy[1]
		if solide: var c := ConvexPolygonShape3D.new(); c.points = _dalle(z0, ya, yb); _ajoute(n, [c, Transform3D.IDENTITY])
		for x in ([1.42] if px else []) + ([-1.42] if mx else []):
			var b := Basis() if avant else Basis(Vector3.UP, PI); var z1 := z0 + (1.5 if avant else 0.0)
			_piece(m, pg[0], Transform3D(b, Vector3(x, y, z1)))
			for e in int(y / 1.5 + 0.1): _piece(m, pg[1], Transform3D(b, Vector3(x, e * 1.5, z1)))
			if not solide: continue
			var pq := PackedVector3Array()
			for w in [-0.08, 0.08]: for v in [Vector2(0, z0), Vector2(0, z0 + 1.5), Vector2(ya, z0), Vector2(yb, z0 + 1.5)]: pq.append(Vector3(x + w, v.x, v.y))
			var pc := ConvexPolygonShape3D.new(); pc.points = pq; _ajoute(n, [pc, Transform3D.IDENTITY])
func _piece(m: Node3D, mesh: Mesh, t: Transform3D) -> void:
	var mi := MeshInstance3D.new(); mi.mesh = mesh; mi.transform = t; mi.material_override = Models.mat; mi.visibility_range_end = 420.0; m.add_child(mi)
