class_name Grass extends Node3D
## Touffes d'herbe autour du joueur, par carres de 8 m, 2 niveaux de detail. Chaque touffe epouse la pente.
const S := 8.0
var gen: WorldGen; var jobs: Jobs; var mat := ShaderMaterial.new(); var bare := {} ## cases de 1 m sans herbe
var radius := 40.0; var dens := 5.0; var near := 13.0
var _t := {}; var _p := Vector2(1e9, 0); var _m: Array[Mesh] = []; var _pool: Array = []; var _stamp := 0; var _ph := FastNoiseLite.new()
class Patch:
	var k: Vector2i; var mi: MultiMeshInstance3D; var busy := false; var dirty := false; var stamp := 0; var n := 0
func setup(g: WorldGen, j: Jobs, pal: Texture2D, bruit: Texture2D) -> void:
	gen = g; jobs = j; mat.shader = load("res://shaders/herbe.gdshader"); mat.set_shader_parameter("pal", pal); mat.set_shader_parameter("bruit", bruit)
	_m = [_tuft(6, 3, .05, .40), _tuft(4, 1, .075, .36)]; _ph.seed = 5; _ph.frequency = .11
static func _tuft(blades: int, seg: int, w: float, hh: float) -> ArrayMesh: ## brins souples, larges au pied et pointus
	var v := PackedVector3Array(); var nn := PackedVector3Array(); var ix := PackedInt32Array(); var r := RandomNumberGenerator.new(); r.seed = 4
	for i in blades:
		var a := i * 2.4; var d := .02 + .07 * sqrt(float(i) / blades); var p := Vector3(cos(a) * d, 0, sin(a) * d); var h := hh * (1.0 - .45 * i / blades) * r.randf_range(.9, 1.1)
		var n := Vector3(cos(a), 0, sin(a)); var x := Vector3(-n.z, 0, n.x); var pli := n * h * (.22 + .75 * i / blades); var o := v.size()
		for s in seg:
			var u := float(s) / seg; var q := p + pli * u * u + Vector3(0, h * u, 0); var l := w * (.62 + 1.1 * u - 1.35 * u * u)
			v.append_array([q - x * l, q + x * l]); nn.append_array([(n - x * .5).normalized(), (n + x * .5).normalized()])
			if s: ix.append_array([o + s * 2 - 2, o + s * 2 - 1, o + s * 2 + 1, o + s * 2 - 2, o + s * 2 + 1, o + s * 2])
		v.append(p + pli + Vector3(0, h, 0)); nn.append(n); ix.append_array([o + seg * 2 - 2, o + seg * 2 - 1, o + seg * 2])
	var ar := []; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX] = v; ar[Mesh.ARRAY_NORMAL] = nn; ar[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar); return m
func configure(q: int) -> void:
	radius = [0.0, 22.0, 38.0, 56.0][q]; dens = [0.0, 2.2, 3.8, 5.6][q]; near = [0.0, 6.0, 12.0, 20.0][q]; mat.set_shader_parameter("portee", radius)
	for t: Patch in _t.values():
		if t.busy: t.dirty = true
		else: _build(t)
	_p = Vector2(1e9, 0)
func update(c: Vector3) -> void:
	var p := Vector2(c.x, c.z)
	if p.distance_to(_p) < 2.0: return
	_p = p; _stamp += 1
	if radius > 0:
		var r := ceili(radius / S); var o := Vector2i(floori(p.x / S), floori(p.y / S))
		for j in range(-r, r + 1):
			for i in range(-r, r + 1):
				var k := Vector2i(o.x + i, o.y + j); var d := (Vector2(k) + Vector2(.5, .5)) * S - p; var l := d.length() - S * .7
				if l > radius: continue
				var t: Patch = _t.get(k)
				if t == null: t = Patch.new(); t.k = k; _t[k] = t; _build(t)
				t.stamp = _stamp
				if t.mi and t.n: _lod(t, l)
	for k in _t.keys():
		var t: Patch = _t[k]
		if t.stamp != _stamp and not t.busy: _t.erase(k); if t.mi: t.mi.visible = false; _pool.append(t.mi)
func _lod(t: Patch, l: float) -> void:
	var m := _m[0] if l < near else _m[1]
	if t.mi.multimesh.mesh != m: t.mi.multimesh.mesh = m
	t.mi.multimesh.visible_instance_count = int(t.n * clampf(1.25 - l / radius, .3, 1.0))
func _build(t: Patch) -> void:
	t.busy = true; t.dirty = false; var k := t.k; var b := {}
	for j in 8: for i in 8: var c := Vector2i(k.x * 8 + i, k.y * 8 + j); if bare.has(c): b[c] = true
	jobs.add(_make.bind(k, dens, b, gen.edits.has(k)), _done.bind(t), (Vector2(k) * S - _p).length() + 8.0, func() -> bool: return t.stamp < _stamp - 2)
func _make(k: Vector2i, d: float, no: Dictionary, ed: bool) -> Array:
	var o := PackedFloat32Array(); var n := int(S * S * d); var r := RandomNumberGenerator.new(); r.seed = hash([k, gen.seed_]); var x0 := k.x * S; var z0 := k.y * S; var lo := 1e9; var hi := -1e9; var c := 0
	for i in n:
		var u := r.randf() * S; var v := r.randf() * S; var q := r.randf(); var a := r.randf() * TAU; var sc := r.randf_range(.75, 1.3); var j := r.randf_range(-4, 4)
		var x := x0 + u; var z := z0 + v; var b: Biomes.Biome = gen.bio.list[gen.info(x + j, z - j).id]
		if b.grass <= 0.01 or q > b.grass * (.55 + .9 * (_ph.get_noise_2d(x, z) * .5 + .5) * 1.1): continue
		if no and no.has(Vector2i(floori(x), floori(z))): continue
		var h := gen.height(x, z)
		if h < 1.35 + q or h > b.snow - 3.0 + q * 6.0: continue
		var px := (gen.height(x + .3, z) - h) / .3; var pz := (gen.height(x, z + .3) - h) / .3
		if absf(px) + absf(pz) > 1.05: continue
		if ed and absf(gen.natural(x, z) - h) > .06: continue
		h -= .02; var cc := cos(a) * sc; var ss := sin(a) * sc
		o.append_array([cc, 0.0, ss, u, px * cc - pz * ss, sc, px * ss + pz * cc, h, -ss, 0.0, cc, v, 1.0, 1.0, 1.0, 1.0, float(b.id), q / maxf(b.grass, .01), b.grass_h * (.7 + .5 * _ph.get_noise_2d(x * .4 + 90.0, z * .4) + .3) * r.randf_range(.7, 1.15) * .8, 0.0]); c += 1; lo = minf(lo, h); hi = maxf(hi, h)
	return [o, c, lo, hi]
func _done(r: Variant, t: Patch) -> void:
	t.busy = false
	if _t.get(t.k) != t: return
	if r == null: # trop loin avant d'etre calculee
		_t.erase(t.k)
		if t.mi: t.mi.visible = false; _pool.append(t.mi)
		return
	t.n = r[1]
	if t.dirty: _build(t)
	if t.n == 0:
		if t.mi: t.mi.visible = false
		return
	if t.mi == null:
		if _pool: t.mi = _pool.pop_back()
		else: t.mi = MultiMeshInstance3D.new(); t.mi.material_override = mat; t.mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(t.mi)
	var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_colors = true; m.use_custom_data = true; m.instance_count = t.n; m.buffer = r[0]; m.mesh = _m[1]; t.mi.multimesh = m; t.mi.position = Vector3(t.k.x * S, 0, t.k.y * S); t.mi.visible = true
	t.mi.custom_aabb = AABB(Vector3(-.5, r[2] - .3, -.5), Vector3(S + 1, r[3] - r[2] + 2, S + 1)); _lod(t, ((Vector2(t.k) + Vector2(.5, .5)) * S - _p).length() - S * .7)
func dirty(x: float, z: float, r: float) -> void:
	for j in range(floori((z - r) / S), floori((z + r) / S) + 1):
		for i in range(floori((x - r) / S), floori((x + r) / S) + 1):
			var t: Patch = _t.get(Vector2i(i, j))
			if t and t.busy: t.dirty = true
			elif t: _build(t)
