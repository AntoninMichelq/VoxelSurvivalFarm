class_name WorldGen extends RefCounted
## Relief et climat, 100 % deterministes par graine. Utilisable depuis n'importe quel fil.
## Le climat est calcule sur un treillis mondial de 8 m (blocs de 8x8 noeuds + marge) puis lisse par spline quadratique.
const U := 8.0 ## pas du treillis
const BN := 8 ## noeuds par bloc
const BW := BN + 2
const CELL := 220.0 ## taille moyenne d'un biome
const BLEND := 30.0
const NONE := -9999.0
class Cell:
	var x: float; var z: float; var b: Biomes.Biome; var d: Dictionary; var sea: bool
class Block:
	var a: PackedVector4Array; var b: PackedVector4Array; var c: PackedVector4Array ## parametres de relief par noeud
	var bio: PackedVector4Array ## biome A, biome B, poids de B, humidite
	var info: Array[Dictionary]
	var used := 0
var seed_: int
var bio: Biomes
var _blocks := {}; var _cells := {}; var _mx := Mutex.new()
var _main := OS.get_main_thread_id(); var _lk := Vector2i(1 << 30, 0); var _lb: Block ## dernier bloc lu, reserve au fil principal
## tuile 8 m -> PackedFloat32Array 33x33 hauteurs absolues (pas 0,25 m), NONE = naturel. Remplace en entier par le fil principal ; les autres fils lisent sous _mx
var edits := {}: set = _set_edits
func _set_edits(v: Dictionary) -> void: _mx.lock(); edits = v; _mx.unlock()
var _nc := FastNoiseLite.new(); var _nt := FastNoiseLite.new(); var _nh := FastNoiseLite.new(); var _nw := FastNoiseLite.new()
var _nx := FastNoiseLite.new(); var _nl := FastNoiseLite.new(); var _nr := FastNoiseLite.new(); var _nk := FastNoiseLite.new()
var _nb := FastNoiseLite.new(); var _ng := FastNoiseLite.new(); var _nv := FastNoiseLite.new(); var _np := FastNoiseLite.new(); var _nd := FastNoiseLite.new()
func _init(s: int, table: Biomes) -> void:
	seed_ = s; bio = table; var i := 0
	for e in [[_nc, 1300.0, 4], [_nt, 2100.0, 2], [_nh, 1600.0, 2], [_nw, 950.0, 2], [_nx, 130.0, 2], [_nl, 180.0, 3], [_nr, 820.0, 3], [_nk, 300.0, 2], [_nb, 27.0, 4], [_ng, 170.0, 4], [_nv, 210.0, 3], [_np, 46.0, 1], [_nd, 60.0, 2]]:
		var n: FastNoiseLite = e[0]; i += 1
		n.seed = hash([s, i]) & 0x7fffffff; n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH; n.frequency = 1.0 / e[1]
		n.fractal_type = FastNoiseLite.FRACTAL_FBM if e[2] > 1 else FastNoiseLite.FRACTAL_NONE; n.fractal_octaves = e[2]
	_ng.fractal_type = FastNoiseLite.FRACTAL_RIDGED; _nb.fractal_gain = .52
	_np.noise_type = FastNoiseLite.TYPE_CELLULAR; _np.cellular_return_type = FastNoiseLite.RETURN_DISTANCE; _np.cellular_distance_function = FastNoiseLite.DISTANCE_EUCLIDEAN
static func h01(a: int, b: int, c: int) -> float:
	var n := (a * 374761393 + b * 668265263 + c * 1274126177) & 0xffffffff
	n = ((n ^ (n >> 13)) * 1274126177) & 0xffffffff
	n = ((n ^ (n >> 15)) * 2246822519) & 0xffffffff
	return float((n ^ (n >> 16)) & 0xffffff) / 16777216.0
## altitude continentale en metres ; la zone de depart est toujours une terre bordee d'eau
func continent(x: float, z: float) -> float:
	var c := _nc.get_noise_2d(x, z) * 1.35 + .19
	var d := sqrt(x * x + z * z)
	if d < 900.0:
		var k := smoothstep(900.0, 250.0, d); c = lerpf(c, .10 + _nc.get_noise_2d(x * 3.1 + 900.0, z * 3.1) * .42, k)
	if c < -.34: return lerpf(-20.0, -44.0, minf((-.34 - c) * 2.2, 1.0))
	if c < -.1: return lerpf(-9.0, -20.0, (-.1 - c) / .24)
	if c < 0.0: return c * 90.0
	if c < .1: return c * 34.0
	if c < .5: return 3.4 + (c - .1) * 26.0
	return 13.8 + (c - .5) * 34.0
func cell(cx: int, cz: int) -> Cell: ## appeler sous _mx
	var k := Vector2i(cx, cz); var o: Cell = _cells.get(k)
	if o: return o
	o = Cell.new(); var s := seed_ & 0xffff
	o.x = (cx + .14 + .72 * h01(cx, cz, s + 1)) * CELL; o.z = (cz + .14 + .72 * h01(cx, cz, s + 2)) * CELL
	var d := sqrt(o.x * o.x + o.z * o.z); var e := continent(o.x, o.z)
	var t := clampf(_nt.get_noise_2d(o.x, o.z) * .95 + .5 + (h01(cx, cz, s + 3) - .5) * .1, 0, 1); var h := clampf(_nh.get_noise_2d(o.x, o.z) * .95 + .5 + (h01(cx, cz, s + 4) - .5) * .12, 0, 1)
	var w := _nw.get_noise_2d(o.x, o.z) + (h01(cx, cz, s + 5) - .5) * .22
	var near := smoothstep(750.0, 200.0, d); t = lerpf(t, .5, near); h = lerpf(h, .5, near)
	o.sea = e < -5.0
	var rare := 3 if o.sea else (1 if w > .3 and d > 420.0 else (2 if w < -.31 and d > 700.0 else 0))
	var best := ""; var bc := 9.0; var i := 0
	for f in Biomes.F:
		i += 1
		if f[4] != rare: continue
		var q: float = absf(f[2] - t) * 1.25 + absf(f[3] - h) + h01(cx * 31 + i, cz, s + 6) * (.34 if rare else .2)
		if d < 330.0 and not o.sea: q = 0.0 if f[0] == ("prairie" if h01(cx, cz, s + 9) < .5 else "foret") else 5.0
		if q < bc: bc = q; best = f[0]
	var vs: Array = bio.fams[best]; var row: Array = vs[int(h01(cx, cz, s + 7) * vs.size())]
	o.b = row[int(h01(cx, cz, s + 8) * row.size())]
	if d < 330.0 and not o.sea: o.b = vs[int(h01(cx, cz, s + 7) * 3)][int(h01(cx, cz, s + 8) * 2)]
	o.d = {"id": o.b.id, "n": o.b.n, "clim": o.b.clim, "temp": o.b.temp, "danger": clampi(o.b.danger + int(d / 1100.0), 0, 5) if d > 420.0 else 0, "col": o.b.col[0] if not o.sea else o.b.water, "fertile": o.b.fertile, "fam": o.b.fam}
	_cells[k] = o
	return o
func block(k: Vector2i) -> Block:
	_mx.lock(); var r: Block = _blocks.get(k); _mx.unlock()
	if r: return r
	r = _make(k); _mx.lock()
	if _blocks.has(k): r = _blocks[k]
	else: _blocks[k] = r
	_mx.unlock()
	return r
func has_block(k: Vector2i) -> bool: _mx.lock(); var r := _blocks.has(k); _mx.unlock(); return r
func trim(p: Vector3, r: float) -> void: ## oublie les blocs lointains
	_mx.lock()
	if _blocks.size() > 2600:
		var c := Vector2(p.x, p.z) / (U * BN); var m := r / (U * BN) + 4.0
		for k in _blocks.keys(): if Vector2(k).distance_to(c) > m: _blocks.erase(k)
		if _cells.size() > 4000: _cells.clear()
	_mx.unlock()
static func key(x: float, z: float) -> Vector2i: return Vector2i(floori((x / U + .5) / BN), floori((z / U + .5) / BN))
func _make(k: Vector2i) -> Block:
	var r := Block.new(); var nn := BW * BW
	r.a.resize(nn); r.b.resize(nn); r.c.resize(nn); r.bio.resize(nn); r.info.resize(nn)
	var x0 := (k.x * BN - 1) * U; var z0 := (k.y * BN - 1) * U
	var cx0 := floori((x0 - 60.0) / CELL) - 1; var cz0 := floori((z0 - 60.0) / CELL) - 1
	var cw := floori((x0 + BW * U + 60.0) / CELL) + 2 - cx0; var ch := floori((z0 + BW * U + 60.0) / CELL) + 2 - cz0
	var cs: Array[Cell] = []; _mx.lock()
	for j in ch: for i in cw: cs.append(cell(cx0 + i, cz0 + j))
	_mx.unlock()
	var nc := cs.size(); var px := PackedFloat32Array(); var pz := PackedFloat32Array(); var ds := PackedFloat32Array(); ds.resize(nc)
	for c in cs: px.append(c.x); pz.append(c.z)
	var id := 0
	for j in BW:
		var z := z0 + j * U
		for i in BW:
			var x := x0 + i * U
			var wx := x + _nx.get_noise_2d(x, z) * 62.0; var wz := z + _nx.get_noise_2d(x + 5000.0, z - 3000.0) * 62.0
			var m := 1e12; var bi := 0
			for q in nc:
				var ex := px[q] - wx; var ez := pz[q] - wz; var e := ex * ex + ez * ez; ds[q] = e
				if e < m: m = e; bi = q
			var dm := sqrt(m); var lim := (dm + BLEND) * (dm + BLEND)
			var c0 := cs[bi]; var ws := 1.0; var p1 := c0.b.p1; var p2 := c0.b.p2; var p3 := c0.b.p3; var sea := 1.0 if c0.sea else 0.0; var w2 := 0.0; var b2 := bi
			for q in nc:
				if q == bi or ds[q] >= lim: continue
				var w := 1.0 - (sqrt(ds[q]) - dm) / BLEND; w *= w
				var c := cs[q]; p1 += c.b.p1 * w; p2 += c.b.p2 * w; p3 += c.b.p3 * w; ws += w
				if c.sea: sea += w
				if w > w2: w2 = w; b2 = q
			p1 /= ws; p2 /= ws; p3 /= ws; sea /= ws
			var e := continent(x, z); var hl := _nl.get_noise_2d(x, z) * 1.5
			var coast := smoothstep(-1.0, 8.0, e); var h: float
			var land := p1.x + p1.y * (hl * .5 + .42)
			if e < 0.0:
				h = e + sea * (p1.x + p1.y * hl) * smoothstep(0.0, -9.0, e)
				if sea > .3: h = minf(h, 5.0)
			else: h = e + coast * land * (1.0 - sea)
			if p3.z > .01: h = lerpf(h, -.7 + p1.y * hl * .8, p3.z * smoothstep(-3.0, 2.0, e))
			# distance approchee a la riviere ou au lac le plus proche
			var rv := absf(_nr.get_noise_2d(wx, wz)) * 410.0; var lk := (.52 - _nk.get_noise_2d(x, z)) * 190.0
			rv = minf(rv + p3.w * 26.0, maxf(lk, 0.0) + p3.w * 40.0)
			if e < -2.0: rv = 999.0
			var sk := maxf(coast, sea) # les grands reliefs s'effacent sur la cote
			r.a[id] = Vector4(h, rv, p1.z, p1.w * coast * (1.0 - sea)); r.b[id] = Vector4(p2.x * sk, p2.y, p2.z * coast, p2.w * sk); r.c[id] = Vector4(p3.x * sk, p3.y, sea, p3.w)
			r.bio[id] = Vector4(c0.b.id, cs[b2].b.id, w2 / (1.0 + w2) if b2 != bi else 0.0, rv); r.info[id] = c0.d
			id += 1
	return r
## Forme finale a partir des parametres lisses.
func shape(x: float, z: float, a: Vector4, b: Vector4, c: Vector4) -> float:
	var h := a.x; var n := _nb.get_noise_2d(x, z); h += a.z * n * 1.5
	if a.w > .3:
		var r := _ng.get_noise_2d(x, z) * .5 + .5; h += a.w * r * r * r
	if b.z > .1:
		var u := (x * .8 + z * .6 + _nd.get_noise_2d(x, z) * 26.0) / 37.0; u -= floorf(u)
		var s := u / .72 if u < .72 else (1.0 - u) / .28
		h += b.z * s * s * (3.0 - 2.0 * s) * (.65 + .5 * _nd.get_noise_2d(z * .4, x * .4))
	if b.w > .3:
		var v := absf(_nv.get_noise_2d(x, z)); var w := c.y
		if v < w:
			var s := smoothstep(w, w * .55, v); h = maxf(h - b.w * s, minf(h, 1.4 + n))
	if c.x > .3:
		var p := (_np.get_noise_2d(x, z) + 1.0) * 1.0 + n * .1 # 0 au centre d'une cellule
		if p < .44:
			var hh := c.x * (.55 + .6 * absf(_nd.get_noise_2d(x * .05, z * .05) * 2.0)); h += hh * smoothstep(.44, .27, p)
	if b.x > .03:
		var st := b.y; var t := (h + n * .7) / st; var f := floorf(t); var r := t - f
		var q := f + (0.0 if r < .74 else (r - .74) / .26) + r * .1
		h = lerpf(h, q * st, minf(b.x * 1.1, 1.0))
	if a.y < 52.0 and h > -2.4:
		var s := clampf((a.y + n * 3.0 - 5.0) / 44.0, 0, 1); s = s * s * (3.0 - 2.0 * s)
		h = lerpf(-2.6 + n * .5, h, s)
	return h
## hauteur naturelle (sans les creusages)
func natural(x: float, z: float) -> float:
	var u := x / U; var v := z / U; var iu := floori(u + .5); var iv := floori(v + .5)
	var k := Vector2i(floori(float(iu) / BN), floori(float(iv) / BN)); var r: Block
	if OS.get_thread_caller_id() != _main: r = block(k)
	else:
		if k != _lk or _lb == null: _lb = block(k); _lk = k
		r = _lb
	var tx := u - iu; var tz := v - iv; var i := (iv - k.y * BN) * BW + iu - k.x * BN
	var x0 := .5 * (.5 - tx) * (.5 - tx); var x1 := .75 - tx * tx; var x2 := .5 * (.5 + tx) * (.5 + tx)
	var z0 := .5 * (.5 - tz) * (.5 - tz); var z1 := .75 - tz * tz; var z2 := .5 * (.5 + tz) * (.5 + tz)
	var a := r.a; var b := r.b; var c := r.c; var j := i + BW; var l := j + BW
	return shape(x, z,
		(a[i] * x0 + a[i + 1] * x1 + a[i + 2] * x2) * z0 + (a[j] * x0 + a[j + 1] * x1 + a[j + 2] * x2) * z1 + (a[l] * x0 + a[l + 1] * x1 + a[l + 2] * x2) * z2,
		(b[i] * x0 + b[i + 1] * x1 + b[i + 2] * x2) * z0 + (b[j] * x0 + b[j + 1] * x1 + b[j + 2] * x2) * z1 + (b[l] * x0 + b[l + 1] * x1 + b[l + 2] * x2) * z2,
		(c[i] * x0 + c[i + 1] * x1 + c[i + 2] * x2) * z0 + (c[j] * x0 + c[j + 1] * x1 + c[j + 2] * x2) * z1 + (c[l] * x0 + c[l + 1] * x1 + c[l + 2] * x2) * z2)
func height(x: float, z: float, n := NAN) -> float: ## n = hauteur naturelle si deja connue
	var ed: Dictionary
	if OS.get_thread_caller_id() == _main: ed = edits
	else: _mx.lock(); ed = edits; _mx.unlock()
	var e = null if ed.is_empty() else ed.get(Vector2i(floori(x / 8.0), floori(z / 8.0)))
	if e == null: return natural(x, z) if is_nan(n) else n
	return _edited(e, x, z, n)
## hauteur creusee : bilineaire sur un pas de 0,25 m ; n = hauteur naturelle si deja connue
func _edited(e: PackedFloat32Array, x: float, z: float, n: float) -> float:
	var u := fposmod(x, 8.0) * 4.0; var v := fposmod(z, 8.0) * 4.0; var i := mini(int(u), 31); var j := mini(int(v), 31); var o := j * 33 + i
	var a := e[o]; var b := e[o + 1]; var c := e[o + 33]; var d := e[o + 34]
	if a <= NONE and b <= NONE and c <= NONE and d <= NONE: return natural(x, z) if is_nan(n) else n
	if a <= NONE or b <= NONE or c <= NONE or d <= NONE:
		if is_nan(n): n = natural(x, z)
		if a <= NONE: a = n
		if b <= NONE: b = n
		if c <= NONE: c = n
		if d <= NONE: d = n
	u -= i; v -= j
	return lerpf(lerpf(a, b, u), lerpf(c, d, u), v)
func info(x: float, z: float) -> Dictionary:
	var iu := floori(x / U + .5); var iv := floori(z / U + .5); var k := Vector2i(floori(float(iu) / BN), floori(float(iv) / BN))
	var r: Block
	if OS.get_thread_caller_id() != _main: r = block(k)
	else:
		if k != _lk or _lb == null: _lb = block(k); _lk = k
		r = _lb
	return r.info[(iv - k.y * BN + 1) * BW + iu - k.x * BN + 1]
## Grille n x n d'echantillons au centre de cellules cs, marge de 2 cellules. ed : creusages (copie). Rend [RG32F hauteur + profondeur creusee, min, max]
func grid(ox: float, oz: float, cs: float, n: int, ed: Dictionary) -> Array:
	var out := PackedFloat32Array(); out.resize(n * n * 2); var lo := 1e9; var hi := -1e9
	var sx := ox - 1.5 * cs; var sz := oz - 1.5 * cs
	var i0 := floori(sx / U + .5) - 1; var i1 := floori((sx + (n - 1) * cs) / U + .5) + 1; var w := i1 - i0 + 1
	var ra := PackedVector4Array(); var rb := PackedVector4Array(); var rc := PackedVector4Array(); ra.resize(w); rb.resize(w); rc.resize(w)
	var ix := PackedInt32Array(); var wa := PackedFloat32Array(); var wb := PackedFloat32Array(); var wc := PackedFloat32Array()
	for i in n:
		var u := (sx + i * cs) / U; var iu := floori(u + .5); var t := u - iu
		ix.append(iu - 1 - i0); wa.append(.5 * (.5 - t) * (.5 - t)); wb.append(.75 - t * t); wc.append(.5 * (.5 + t) * (.5 + t))
	var o := 0
	for j in n:
		var z := sz + j * cs; var v := z / U; var iv := floori(v + .5); var t := v - iv
		var z0 := .5 * (.5 - t) * (.5 - t); var z1 := .75 - t * t; var z2 := .5 * (.5 + t) * (.5 + t)
		var kz := floori(float(iv) / BN); var row := (iv - kz * BN) * BW; var bl: Block; var kx := 1 << 30
		for i in w:
			var gi := i0 + i; var q := floori(float(gi) / BN); if i == w - 1 and gi - q * BN == 0 and w > 1: q = kx # derniere colonne : marge du bloc precedent
			if q != kx: kx = q; bl = block(Vector2i(q, kz))
			var p := row + gi - kx * BN + 1; var p1 := p + BW; var p2 := p1 + BW
			ra[i] = bl.a[p] * z0 + bl.a[p1] * z1 + bl.a[p2] * z2; rb[i] = bl.b[p] * z0 + bl.b[p1] * z1 + bl.b[p2] * z2; rc[i] = bl.c[p] * z0 + bl.c[p1] * z1 + bl.c[p2] * z2
		for i in n:
			var c := ix[i]; var x := sx + i * cs; var a0 := wa[i]; var a1 := wb[i]; var a2 := wc[i]
			var h := shape(x, z, ra[c] * a0 + ra[c + 1] * a1 + ra[c + 2] * a2, rb[c] * a0 + rb[c + 1] * a1 + rb[c + 2] * a2, rc[c] * a0 + rc[c + 1] * a1 + rc[c + 2] * a2)
			out[o] = h; o += 2
			if h < lo: lo = h
			if h > hi: hi = h
	for k: Vector2i in ed: # creusages : seules les cellules touchees sont refaites
		var e: PackedFloat32Array = ed[k]
		var a := maxi(0, ceili((k.x * 8.0 - sx) / cs)); var b := mini(n - 1, ceili((k.x * 8.0 + 8.0 - sx) / cs) - 1); var c := maxi(0, ceili((k.y * 8.0 - sz) / cs)); var d := mini(n - 1, ceili((k.y * 8.0 + 8.0 - sz) / cs) - 1)
		for j in range(c, d + 1):
			for i in range(a, b + 1):
				var p := (j * n + i) * 2; var h := out[p]; var g := _edited(e, sx + i * cs, sz + j * cs, h)
				if g != h: out[p] = g; out[p + 1] = h - g if absf(h - g) > .01 else .011; lo = minf(lo, g); hi = maxf(hi, g)
	return [out, lo, hi]
## biomes sur les noeuds du treillis couvrant une tuile : RGBAF (A, B, poids, riviere)
func bio_grid(ox: float, oz: float, size: float) -> Array:
	var i0 := floori(ox / U); var j0 := floori(oz / U); var n := int(size / U) + 2; var out := PackedVector4Array(); out.resize(n * n)
	for j in n:
		var kz := floori(float(j0 + j) / BN); var kx := 1 << 30; var bl: Block
		for i in n:
			var q := floori(float(i0 + i) / BN)
			if q != kx: kx = q; bl = block(Vector2i(q, kz))
			out[j * n + i] = bl.bio[(j0 + j - kz * BN + 1) * BW + i0 + i - kx * BN + 1]
	return [out.to_byte_array(), n]
