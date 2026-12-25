extends Node3D
## Harnachement des montures et collier des compagnons, chez tout le monde : suit les fiches de Game.dressage.
## Formes et places : data/harnais.json et data/sieges.json (tools/sieges.py). Les maillages se preparent hors du fil principal.
const TISSUS: Array[String] = ["d8452f", "2f7fd0", "f0a81e", "3f9a4a", "8a4fc0", "e8e2d2", "1fa5a0", "e0609a", "3a4a5a", "a5642c"] ## un maitre, une couleur
const VU := 75.0; const VU_COL := 42.0; const VU_RENES := 26.0 ## distances d'affichage, pour une bete de 2 m
static var _places := {}; static var _donnees := {}; static var _mailles := {}; static var _file := {}; static var _mats := {}; static var _cuir: StandardMaterial3D; static var _sangle: CapsuleMesh; static var _lie := 0
var c: Creature; var selle := ""; var maitre := ""; var _sel: MeshInstance3D; var _col: MeshInstance3D; var _renes: MultiMeshInstance3D; var _anneau: Node3D; var _pt := Vector3.ZERO; var _t := 0.0; var _pres := false; var _vu: Array = [] ## niveau, a terre, selle, cavalier
# ------------------------------------------------------------------ lecture
static func _place(k: String) -> Dictionary:
	if _places.is_empty(): var d: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/sieges.json")); _places = d if d is Dictionary else {"": {}}
	return _places.get(k, {})
## Posture du cavalier sur cette espece : cuisse vers l'avant, ecart, genou (radians) ; ZERO si elle ne se monte pas.
static func posture(k: String) -> Vector3:
	var j: Array = _place(k).get("j", []); return Vector3(j[0], j[1], j[2]) if j else Vector3.ZERO
## Couleur du tissu d'un maitre : la meme chez tous les joueurs, differente pour chacun tant qu'il y en a assez.
static func couleur(nom: String) -> Color:
	var pris := {}; var l := {}
	if Game.dressage: for cid in Game.dressage.fiches: l[Game.dressage.fiches[cid].maitre] = mini(cid, l.get(Game.dressage.fiches[cid].maitre, cid))
	var noms := l.keys(); noms.sort_custom(func(a: String, b: String) -> bool: return l[a] < l[b])
	if not nom in noms: noms.append(nom)
	for n: String in noms:
		var i := absi(n.hash()) % TISSUS.size()
		for q in TISSUS.size(): if pris.has(i): i = (i + 1) % TISSUS.size()
		pris[i] = true
		if n == nom: return Color(TISSUS[i])
	return Color(TISSUS[0])
# ------------------------------------------------------------------ suivi des fiches
## Appele par chaque creature qui apparait : une seule ecoute pour toutes.
static func suit(x: Creature) -> void:
	var d: Node = Game.dressage
	if d == null: return
	if _lie != d.get_instance_id(): _lie = d.get_instance_id(); d.change.connect(_change); d.tree_exiting.connect(_vide.bind(_lie))
	var f: Dictionary = d.fiche_de(x.id)
	if f: _regle(x, f)
static func _vide(d: int) -> void: ## fin de partie : rien ne reste en memoire
	if _lie == d: _mailles.clear(); _mats.clear(); _cuir = null; _sangle = null
static func _change(cid: int) -> void:
	var d: Node = Game.dressage
	if d == null or Game.creatures == null: return
	for h: Node in d.get_tree().get_nodes_in_group("harnais"): if not is_instance_valid(h.c) or d.fiche_de(h.c.id).is_empty(): h.ote()
	for f: Dictionary in (d.fiches.values() if cid == 0 or not d.fiches.has(cid) else [d.fiches[cid]]):
		var x: Creature = Game.creatures.list.get(f.id) if f.id else null
		if x and not x.dead: _regle(x, f)
static func _regle(x: Creature, f: Dictionary) -> void:
	var b: Node3D = x.rig._body if x.rig else null
	if b == null: return
	var h: Node = b.get_node_or_null("Harnais")
	if h == null: h = new(); h.name = "Harnais"; h.c = x; h.add_to_group("harnais"); b.add_child(h)
	h.vit(f); h.met(f.get("selle", ""), f.maitre)
# ------------------------------------------------------------------ ce que porte une bete
func ote() -> void:
	remove_from_group("harnais"); name = "Ote"
	if is_instance_valid(_col): _col.queue_free()
	queue_free()
func vit(f: Dictionary) -> void: ## ce qui vient de changer s'entend et se voit
	var v := [f.niv, f.terre > 0.0, f.get("selle", ""), f.get("cav", 0)]
	if _vu:
		if v[0] > _vu[0] and c.mgr: c.mgr.fx.niveau(c)
		if v[1] and not _vu[1]: Sfx.at("bete_terre", c.position, clampf(c.height * 2.0 - 5.0, -5.0, 4.0), clampf(1.25 - c.height * .08, .75, 1.2))
		if v[2] != _vu[2]: Sfx.at("selle", c.position + Vector3(0, c.height * .8, 0), 0.0 if v[2] else -5.0)
		if v[3] and not _vu[3] and v[3] != Net.me(): Sfx.at("monter", c.position + Vector3(0, c.height * .8, 0))
	_vu = v
func met(s: String, m: String) -> void:
	var neuf := s != selle; selle = s; maitre = m
	if not _mailles.has(c.kind): _demande(c.kind); return
	var t := _tissu(couleur(m)); var q: Dictionary = _mailles[c.kind]; var k := maxf(c.height * .5, .35)
	if _col == null and q.has("col"):
		var p: Node3D = c.parts.get(q.piece, c.rig._body); _col = _pose(q.col, p, VU_COL * k); _col.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if _col: _col.material_override = t
	if neuf or (_sel == null and s != ""):
		if _sel: _sel.queue_free(); _sel = null
		if _renes: _renes.queue_free(); _renes = null
		if s != "" and q.has("selle"): _sel = _pose(q.selle, self, VU * maxf(k, .8)); _attelle()
	if _sel: _sel.material_override = t
	set_process(_renes != null)
func _pose(m: Mesh, p: Node3D, vu: float) -> MeshInstance3D:
	var i := MeshInstance3D.new(); i.mesh = m; i.visibility_range_end = vu; i.visibility_range_end_margin = vu * .06; p.add_child(i); return i
static func _tissu(col: Color) -> ShaderMaterial: ## matiere commune, un exemplaire par couleur de maitre
	if not _mats.has(col):
		var m: ShaderMaterial = Models.mat.duplicate(); var s := Shader.new(); s.code = Models.mat.shader.code.replace("instance uniform", "uniform"); m.shader = _mats.values()[0].shader if _mats else s
		m.set_shader_parameter("teinte", col); _mats[col] = m
	return _mats[col]
# ------------------------------------------------------------------ renes : du collier aux mains du cavalier, sinon au pommeau
func _attelle() -> void:
	var s := _place(c.kind); var r: Array = s.get("r", [])
	if r.is_empty() or s.f == "genoux" or not c.parts.has(r[0]): return
	if _sangle == null:
		_sangle = CapsuleMesh.new(); _sangle.radius = .5; _sangle.height = 1.6; _sangle.radial_segments = 8; _sangle.rings = 2; _cuir = StandardMaterial3D.new(); _cuir.albedo_color = Color("5a3822"); _cuir.roughness = .9; _sangle.material = _cuir
	_anneau = c.parts[r[0]]; _pt = Vector3(r[1], r[2], r[3])
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = _sangle; mm.instance_count = 6
	_renes = MultiMeshInstance3D.new(); _renes.multimesh = mm; _renes.top_level = true; _renes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _renes.visible = false; add_child(_renes)
func _ready() -> void: set_process(_renes != null)
func _process(dt: float) -> void:
	if _renes == null: return
	_t -= dt; var cam := get_viewport().get_camera_3d()
	if _t <= 0.0: _t = .25; _pres = cam != null and cam.global_position.distance_to(global_position) < VU_RENES and is_visible_in_tree()
	_renes.visible = _pres and not c.dead
	if not _renes.visible: return
	var s := _place(c.kind); var o := Vector3(s.p[0], s.p[1], s.p[2]); var g := global_transform; var f: Dictionary = Game.dressage.fiche_de(c.id) if Game.dressage else {}
	var main: Vector3 = {"nacelle": Vector3(.24, -.09, -.70), "siege": Vector3(.09, .12, -.33)}.get(s.f, Vector3(.035, .15, -.235))
	if f.get("cav", 0) and cam and cam.global_position.distance_to(g * (o + Vector3(0, .6, 0))) > .9: main = Vector3(.19, .27, -.43)
	var e := g.basis.get_scale().x
	for i in 2:
		var k := i * 2.0 - 1.0; var a := _anneau.global_transform * Vector3(_pt.x * k, _pt.y, _pt.z); var b := g * (o + Vector3(main.x * k, main.y, main.z)); var l := a.distance_to(b); var bas := Vector3.DOWN * l * .10; var q := a
		for j in 3:
			var u := (j + 1) / 3.0; var n := a.lerp(b, u) + bas * 4.0 * u * (1.0 - u); var v := n - q
			var bs := Basis.looking_at(v, Vector3.UP if absf(v.normalized().y) < .98 else Vector3.BACK) if v.length() > .001 else Basis()
			_renes.multimesh.set_instance_transform(i * 3 + j, Transform3D(bs * Basis(Vector3(.018 * e, 0, 0), Vector3(0, 0, v.length() * .68), Vector3(0, -.034 * e, 0)), (q + n) * .5)); q = n
# ------------------------------------------------------------------ maillages
static func _demande(k: String) -> void:
	if _file.has(k): return
	_file[k] = true; WorkerThreadPool.add_task(_prepare.bind(k))
static var _verrou := Mutex.new()
static func _prepare(k: String) -> void: ## hors du fil principal
	_verrou.lock()
	if _donnees.is_empty(): var d: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/harnais.json")); _donnees = d if d is Dictionary else {"": {}}
	var e: Dictionary = _donnees.get(k, {}); _verrou.unlock(); var r := {}
	for n in e: r[n] = _decode(e[n])
	if e.has("col"): r.piece = e.col.p
	_pret.call_deferred(k, r)
static func _pret(k: String, r: Dictionary) -> void:
	for n: String in ["col", "selle"]:
		if r.has(n): var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, r[n]); r[n] = m
	_mailles[k] = r; _file.erase(k)
	if Game.dressage: for h: Node in Game.dressage.get_tree().get_nodes_in_group("harnais"): if is_instance_valid(h.c) and h.c.kind == k: h.met(h.selle, h.maitre)
## Triangles indexes, un champ apres l'autre (voir sieges.py, coder) : palette, position 12 bits, normale octaedrique, couleur, ombre, indices 16 bits en ecarts.
static func _decode(e: Dictionary) -> Array:
	var n := int(e.n); var nc := int(e.c); var ni := int(e.i); var d := Marshalls.base64_to_raw(e.d).decompress(nc * 4 + n * 10 + ni * 2, FileAccess.COMPRESSION_DEFLATE); var o := Vector3(e.o[0], e.o[1], e.o[2]); var t := float(e.t); var b := nc * 4
	var P := PackedVector3Array(); var N := PackedVector3Array(); var C := PackedColorArray(); var U := PackedVector2Array(); var I := PackedInt32Array(); P.resize(n); N.resize(n); C.resize(n); U.resize(n); I.resize(ni)
	for i in n:
		var j := b + i; P[i] = o + Vector3(d[j] * 256 + d[j + n * 3], d[j + n] * 256 + d[j + n * 4], d[j + n * 2] * 256 + d[j + n * 5]) * t
		var x := (d[j + n * 6] - 128) / 124.0; var y := (d[j + n * 7] - 128) / 124.0; var z := 1.0 - absf(x) - absf(y); var r := maxf(-z, 0.0); N[i] = Vector3(x - r if x >= 0.0 else x + r, y - r if y >= 0.0 else y + r, z).normalized()
		var k := d[j + n * 8] * 4; var s := d[j + n * 9] / 65025.0; C[i] = Color(d[k] * s, d[k + 1] * s, d[k + 2] * s).srgb_to_linear(); U[i] = Vector2(0, d[k + 3] * .5)
	var q := b + n * 10; var v := 0
	for i in ni: v = (v + d[q + i] * 256 + d[q + ni + i]) & 65535; I[i + [0, 1, -1][i % 3]] = v # sens horaire
	var r := []; r.resize(Mesh.ARRAY_MAX); r[Mesh.ARRAY_VERTEX] = P; r[Mesh.ARRAY_NORMAL] = N; r[Mesh.ARRAY_COLOR] = C; r[Mesh.ARRAY_TEX_UV] = U; r[Mesh.ARRAY_INDEX] = I; return r
