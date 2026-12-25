class_name Terrain extends Node3D
## Anneaux de tuiles (arbre quaternaire) : 8 m a 0,2 m pres du joueur, jusqu'a 256 m a 6,4 m au loin.
const N := 40 ## cellules de 0,2 m pres du joueur
const TOP := 5 ## niveau racine
class Tile:
	var k: Vector3i; var ready := false; var busy := false; var dirty := false; var node: MeshInstance3D; var mat: ShaderMaterial; var th: ImageTexture; var tb: ImageTexture
	var lo := 0.0; var hi := 0.0; var dist := 0.0; var last := 0; var h: PackedFloat32Array
var gen: WorldGen; var jobs: Jobs; var shader: Shader; var pal: Texture2D; var bruit: Texture2D
var tiles := {}; var _pool: Array = []; var mesh: ArrayMesh
var radius := 700.0; var kdist := 1.0; var _c := Vector2(1e9, 1e9); var _want := {}; var _show := {}; var _stamp := 0; var _anc := {}; var _redo := false; var shadows := true; var vscale := 1.0
func _init() -> void: mesh = _template()
## Dessus + faces X et Z de chaque cellule, puis jupes sur les quatre bords.
static func _template() -> ArrayMesh:
	var v := PackedVector3Array(); var u := PackedVector2Array(); var w := PackedVector2Array(); var ix := PackedInt32Array(); var nn := PackedVector3Array()
	var quad := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3, cell: Vector2, k: float, la: float, lb: float, lc: float, ld: float) -> void:
		var o := v.size(); v.append_array([a, b, c, d]); for i in 4: u.append(cell); nn.append(Vector3.UP)
		w.append_array([Vector2(k, la), Vector2(k, lb), Vector2(k, lc), Vector2(k, ld)]); ix.append_array([o, o + 1, o + 2, o, o + 2, o + 3])
	for j in N:
		for i in N:
			var c := Vector2(i, j)
			quad.call(Vector3(i, 0, j), Vector3(i + 1, 0, j), Vector3(i + 1, 0, j + 1), Vector3(i, 0, j + 1), c, 0, 0, 0, 0, 0)
			quad.call(Vector3(i + 1, 0, j + 1), Vector3(i + 1, 0, j), Vector3(i + 1, 0, j), Vector3(i + 1, 0, j + 1), c, 1, 0, 0, 1, 1)
			quad.call(Vector3(i, 0, j + 1), Vector3(i + 1, 0, j + 1), Vector3(i + 1, 0, j + 1), Vector3(i, 0, j + 1), c, 2, 0, 0, 1, 1)
	for i in N:
		quad.call(Vector3(0, 0, i), Vector3(0, 0, i + 1), Vector3(0, 0, i + 1), Vector3(0, 0, i), Vector2(0, i), 3, 0, 0, 1, 1)
		quad.call(Vector3(N, 0, i + 1), Vector3(N, 0, i), Vector3(N, 0, i), Vector3(N, 0, i + 1), Vector2(N - 1, i), 4, 0, 0, 1, 1)
		quad.call(Vector3(i + 1, 0, 0), Vector3(i, 0, 0), Vector3(i, 0, 0), Vector3(i + 1, 0, 0), Vector2(i, 0), 5, 0, 0, 1, 1)
		quad.call(Vector3(i, 0, N), Vector3(i + 1, 0, N), Vector3(i + 1, 0, N), Vector3(i, 0, N), Vector2(i, N - 1), 6, 0, 0, 1, 1)
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = nn; a[Mesh.ARRAY_TEX_UV] = u; a[Mesh.ARRAY_TEX_UV2] = w; a[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); m.custom_aabb = AABB(Vector3.ZERO, Vector3(256, 100, 256))
	return m
static func size_of(l: int) -> float: return 8.0 * (1 << l)
## Tuiles voulues autour de c ; appele a chaque deplacement de 1,5 m
func update(c: Vector3, force := false) -> void:
	var p := Vector2(c.x, c.z)
	if not force and p.distance_to(_c) < 1.5 and not _redo: return
	_redo = false; _c = p; _stamp += 1; _want.clear()
	var s := size_of(TOP); var r := ceili(radius / s); var o := Vector2i(floori(p.x / s), floori(p.y / s))
	for j in range(-r, r + 1):
		for i in range(-r, r + 1): _split(Vector3i(o.x + i, o.y + j, TOP))
	for k: Vector3i in _want:
		var t: Tile = tiles.get(k)
		if t == null:
			t = Tile.new(); t.k = k; tiles[k] = t
		t.dist = _want[k]; t.last = _stamp
		if not t.ready and not t.busy: _request(t)
	_resolve()
func _dist(k: Vector3i) -> float: # distance de Tchebychev au carre de la tuile
	var s := size_of(k.z); return maxf(0.0, maxf(absf(_c.x - (k.x + .5) * s), absf(_c.y - (k.y + .5) * s)) - s * .5)
func _split(k: Vector3i) -> void:
	var d := _dist(k)
	if d > radius: return
	if k.z > 0 and d < size_of(k.z) * kdist:
		for j in 2: for i in 2: _split(Vector3i(k.x * 2 + i, k.y * 2 + j, k.z - 1))
	else: _want[k] = d
func _request(t: Tile) -> void:
	t.busy = true; t.dirty = false
	var s := size_of(t.k.z); var k := t.k; var ed := {}
	for e: Vector2i in gen.edits:
		if e.x * 8.0 < (k.x + 1) * s + 1.0 and e.x * 8.0 + 8.0 > k.x * s - 1.0 and e.y * 8.0 < (k.y + 1) * s + 1.0 and e.y * 8.0 + 8.0 > k.y * s - 1.0: ed[e] = gen.edits[e]
	jobs.add(_build.bind(k, ed), _done.bind(t), t.dist * (1.0 if t.k.z < 4 else .8), func() -> bool: return t.last < _stamp - 3 and not t.ready)
func _build(k: Vector3i, ed: Dictionary) -> Array:
	var s := size_of(k.z); var g := gen.grid(k.x * s, k.y * s, s / N, N + 4, ed); var b := gen.bio_grid(k.x * s, k.y * s, s)
	return [Image.create_from_data(N + 4, N + 4, false, Image.FORMAT_RGF, g[0].to_byte_array()), Image.create_from_data(b[1], b[1], false, Image.FORMAT_RGBAF, b[0]), g[1], g[2], g[0] if k.z <= 1 else PackedFloat32Array()]
func _done(r: Variant, t: Tile) -> void:
	t.busy = false
	if tiles.get(t.k) != t: return
	if r == null: # annule
		if not t.ready: tiles.erase(t.k)
		return
	if t.node == null: _node(t)
	if t.th.get_width() == N + 4: t.th.update(r[0])
	else: t.th.set_image(r[0])
	if t.tb.get_width() == r[1].get_width(): t.tb.update(r[1])
	else: t.tb.set_image(r[1])
	var s := size_of(t.k.z); var cs := s / N; t.lo = r[2]; t.hi = r[3]; t.h = r[4]
	t.node.custom_aabb = AABB(Vector3(0, t.lo - cs * 8, 0), Vector3(s, t.hi - t.lo + cs * 10, s))
	t.mat.set_shader_parameter("cs", cs); t.mat.set_shader_parameter("org", Vector2(t.k.x * s, t.k.y * s)); t.mat.set_shader_parameter("bn", float(r[1].get_width()))
	t.mat.set_shader_parameter("fin", t.k.z == 0); _fade(t)
	t.node.position = Vector3(t.k.x * s, 0, t.k.y * s); t.ready = true
	t.node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if _ombre(t) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if t.dirty: _request(t)
	_redo = true
func _fade(t: Tile) -> void:
	var f := size_of(t.k.z + 1) * kdist; t.mat.set_shader_parameter("fondu", Vector2(f * .72, f * .98) if t.k.z < TOP else Vector2(1e6, 2e6))
func _node(t: Tile) -> void:
	if _pool: var q: Array = _pool.pop_back(); t.node = q[0]; t.mat = q[1]; t.th = q[2]; t.tb = q[3]
	else:
		t.node = MeshInstance3D.new(); t.mat = ShaderMaterial.new(); t.mat.shader = shader; t.th = ImageTexture.new(); t.tb = ImageTexture.new()
		t.node.mesh = mesh; t.node.material_override = t.mat; t.mat.set_shader_parameter("haut", t.th); t.mat.set_shader_parameter("bio", t.tb); t.mat.set_shader_parameter("pal", pal); t.mat.set_shader_parameter("bruit", bruit); add_child(t.node)
	t.node.visible = false
	t.node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if _ombre(t) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
## Un sol presque plat ne porte d'ombre sur rien : seuls les reliefs passent dans la carte d'ombres.
func _ombre(t: Tile) -> bool: return shadows and t.k.z <= 3 and (not t.ready or t.hi - t.lo > [.9, 2.5, 7.0, 14.0][t.k.z])
func refresh() -> void: ## apres un tour de travaux
	if _redo: _redo = false; _resolve()
## Choisit ce qui est affiche : une tuile grossiere reste tant que ses filles ne sont pas toutes pretes, et inversement.
func _resolve() -> void:
	_anc.clear()
	for k: Vector3i in tiles:
		if not tiles[k].ready: continue
		var q := k
		while q.z < TOP:
			q = Vector3i(q.x >> 1, q.y >> 1, q.z + 1)
			if _anc.has(q): break
			_anc[q] = true
	var show := {}; var s := size_of(TOP); var r := ceili(radius / s) + 1; var o := Vector2i(floori(_c.x / s), floori(_c.y / s))
	for j in range(-r, r + 1):
		for i in range(-r, r + 1): _cover(Vector3i(o.x + i, o.y + j, TOP), show)
	for k in _show: if not show.has(k) and tiles.has(k) and tiles[k].node: tiles[k].node.visible = false
	for k in show: tiles[k].node.visible = true
	_show = show
	for k: Vector3i in tiles.keys():
		var t: Tile = tiles[k]
		if not _want.has(k) and not show.has(k) and not t.busy: _free(t)
func _cover(k: Vector3i, out: Dictionary) -> bool: # vrai si la zone est entierement couverte
	var t: Tile = tiles.get(k); var ok := t != null and t.ready
	if ok and _want.has(k): out[k] = true; return true
	if _anc.has(k): # des descendantes sont pretes
		var tmp := {}; var all := true
		for j in 2: for i in 2: if not _cover(Vector3i(k.x * 2 + i, k.y * 2 + j, k.z - 1), tmp): all = false
		if all or not ok: out.merge(tmp); return all
	if ok: out[k] = true; return true
	return _dist(k) > radius
func _free(t: Tile) -> void:
	tiles.erase(t.k)
	if t.node: t.node.visible = false; _pool.append([t.node, t.mat, t.th, t.tb]); t.node = null
func dirty(x: float, z: float, r: float) -> void: ## refait les tuiles touchees
	for k: Vector3i in tiles:
		var s := size_of(k.z); var t: Tile = tiles[k]
		if x + r + 1 < k.x * s or x - r - 1 > (k.x + 1) * s or z + r + 1 < k.y * s or z - r - 1 > (k.y + 1) * s: continue
		if t.busy: t.dirty = true
		elif t.ready: var d := t.dist; t.dist = -10.0 + k.z; _request(t); t.dist = d
func ready_at(x: float, z: float) -> bool:
	for l in 3: var s := size_of(l); if _show.has(Vector3i(floori(x / s), floori(z / s), l)): return true
	return false
func configure(r: float, k: float, sh: bool) -> void:
	radius = r; kdist = k; shadows = sh
	for t: Tile in tiles.values(): if t.node: _fade(t); t.node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if _ombre(t) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if _c.x < 1e8: update(Vector3(_c.x, 0, _c.y), true)
