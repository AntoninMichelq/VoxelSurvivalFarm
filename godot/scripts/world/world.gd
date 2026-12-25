extends Node3D
## Monde : relief, ressources, eau, ciel, meteo. Facade publique decrite dans ARCHITECTURE.md.
signal biome_entered(b: Dictionary)
const REGROW := 72.0 ## heures de jeu avant repousse
var gen: WorldGen; var bio: Biomes; var jobs := Jobs.new(); var terrain := Terrain.new(); var flora := Flora.new(); var grass := Grass.new(); var sky := SkyRig.new()
var focus := Vector3(1e9, 0, 0) ## point d'observation impose (menu, captures) ; 1e9 = joueur, sinon depart
var _spawn := Vector3(1e9, 0, 0); var _biome := {}; var _bt := 0.0; var _bn := {}; var _wh := 3.0; var _fx: Array[CPUParticles3D] = []; var _fi := 0; var _falls: Array = []; var _bruit: ImageTexture; var _t := 0.0; var _alt := false
var cost := {"travaux": 0.0, "sol": 0.0, "flore": 0.0, "ciel": 0.0} ## microsecondes lissees par image
func _init() -> void:
	bio = Biomes.new(); gen = WorldGen.new(Game.seed_, bio)
func _ready() -> void:
	SkyRig.declare(); _bruit = _noise(); var pal := bio.palette()
	terrain.name = "Sol"; terrain.gen = gen; terrain.jobs = jobs; terrain.shader = load("res://shaders/terrain.gdshader"); terrain.pal = pal; terrain.bruit = _bruit; add_child(terrain)
	flora.name = "Flore"; flora.world = self; flora.gen = gen; flora.jobs = jobs; add_child(flora)
	grass.name = "Herbe"; add_child(grass); grass.setup(gen, jobs, pal, _bruit); sky.name = "Ciel"; add_child(sky); sky.setup(self, _bruit)
	for i in 14: _fx.append(_debris())
	Save.register("world", _save, _load)
	Net.register_op("harvest", _harvest_check, _harvest); Net.register_op("dig", _dig_check, _dig); Net.register_op("flatten", _flat_check, _flat); Net.register_op("regrow", func(_o, p): return p == 1, func(o): flora.regrow(o.ids))
	Settings.changed.connect(_configure); Game.hour_passed.connect(_hour); _configure()
func _exit_tree() -> void: jobs.flush()
var _cfg := []
func _configure() -> void: ## refait seulement si un reglage d'image du monde a change (pas a chaque pas du curseur de volume)
	var cf := [Settings.v.qualite, Settings.v.distance, Settings.v.ombres]
	if cf == _cfg: return
	_cfg = cf
	var q := clampi(int(Settings.v.qualite), 0, 3); var d := clampf(float(Settings.v.distance), .4, 1.6); var view: float = [280.0, 440.0, 660.0, 820.0][q] * d; var sh: bool = Settings.v.ombres
	terrain.configure(view, [.62, .9, 1.2, 1.6][q], sh and q > 0); flora.configure(q, d, sh); grass.configure(q); sky.configure(q, view, sh)
static func _noise() -> ImageTexture:
	var ch: Array[PackedByteArray] = []
	for i in 4:
		var n := FastNoiseLite.new(); n.seed = 40 + i; n.frequency = [.016, .034, .022, .05][i]; n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH; n.fractal_octaves = 4; ch.append(n.get_seamless_image(256, 256, false, false, .2, true).get_data())
	var o := PackedByteArray(); o.resize(262144)
	for i in 65536: var j := i * 4; o[j] = ch[0][i]; o[j + 1] = ch[1][i]; o[j + 2] = ch[2][i]; o[j + 3] = ch[3][i]
	return ImageTexture.create_from_image(Image.create_from_data(256, 256, false, Image.FORMAT_RGBA8, o))
func eye() -> Vector3: ## centre d'interet courant
	if focus.x < 1e8: return focus
	if Game.player and Game.player.is_inside_tree(): return Game.player.global_position
	return find_spawn()
func _process(dt: float) -> void:
	var p := eye(); var cam := get_viewport().get_camera_3d(); var c := cam.global_position if cam else p
	var t0 := Time.get_ticks_usec(); jobs.pump(2500 if terrain._show.size() > 40 else 12000); terrain.refresh(); var t1 := Time.get_ticks_usec(); _alt = not _alt
	if _alt: terrain.update(p)
	var t2 := Time.get_ticks_usec()
	if not _alt: flora.update(p, dt * 2.0); grass.update(p)
	var t3 := Time.get_ticks_usec()
	var b := biome_at(p.x, p.z); sky.step(dt, p, c, b, local_weather(p)); var t4 := Time.get_ticks_usec()
	for e in [["travaux", t1 - t0], ["sol", t2 - t1], ["flore", t3 - t2], ["ciel", t4 - t3]]: cost[e[0]] = lerpf(cost[e[0]], e[1], .03)
	_t += dt; if _t > 5.0: _t = 0.0; gen.trim(p, terrain.radius)
	if Game.player and focus.x > 1e8: # biome traverse : annonce apres une seconde sur place
		if b.id == _biome.get("id", -1): _bn = {}
		elif b.id == _bn.get("id", -1):
			_bt += dt
			if _bt > 1.0: _biome = b; _bn = {}; biome_entered.emit(b); Game.event.emit("biome", {"id": b.id, "n": b.n})
		else: _bn = b; _bt = 0.0
# --- lecture du monde
func height(x: float, z: float) -> float: return gen.height(x, z)
func normal(x: float, z: float) -> Vector3:
	var e := .35; return Vector3(gen.height(x - e, z) - gen.height(x + e, z), 2.0 * e, gen.height(x, z - e) - gen.height(x, z + e)).normalized()
func biome_at(x: float, z: float) -> Dictionary: return gen.info(x, z)
func biome_count() -> int: return bio.list.size()
func biome_name(id: int) -> String: return bio.list[id].n if id >= 0 and id < bio.list.size() else "?"
func water_level() -> float: return 0.0
func is_water(x: float, z: float) -> bool: return gen.height(x, z) < -.15
func is_ready_at(p: Vector3) -> bool: return terrain.ready_at(p.x, p.z)
func progress() -> float: ## chargement initial 0..1
	var n := terrain._want.size(); if n == 0: return 0.0
	var r := 0; for k in terrain._want: if terrain.tiles[k].ready: r += 1
	return float(r) / n
func temperature(p: Vector3) -> float:
	var t: float = biome_at(p.x, p.z).temp + 5.0 * cos((Game.time - 14.5) / 24.0 * TAU) - 1.0 - maxf(p.y - 15.0, 0.0) * .07
	t += {"pluie": -4.0, "orage": -5.0, "neige": -6.0, "brume": -2.0, "tempete_sable": 3.0, "cendres": 2.0}.get(local_weather(p), 0.0)
	if p.y < -.6: t = lerpf(t, 9.0, .6)
	return t
## meteo ressentie ici : la meteo globale s'adapte au climat local
func local_weather(p: Vector3, w := Game.weather, heure := Game.time) -> String:
	if w == "clair": return w
	var b := biome_at(p.x, p.z); var cold: bool = b.temp + 5.0 * cos((heure - 14.5) / 24.0 * TAU) < 1.5
	match w:
		"pluie", "orage":
			if b.clim == "volcan": return "cendres"
			if cold: return "neige"
			if b.clim == "sec": return "tempete_sable" if w == "orage" else "clair"
		"neige": if not cold: return {"sec": "brume", "volcan": "cendres"}.get(b.clim, "pluie")
		"tempete_sable": if b.clim != "sec" and b.fam != "savane": return "clair"
		"cendres": if b.clim != "volcan": return "brume"
	return w
func map_color(x: float, z: float) -> Color:
	var h := gen.height(x, z); var b: Biomes.Biome = bio.list[gen.info(x, z).id]
	if h < 0.0: return b.water.lerp(Color(.03, .10, .22), clampf(-h / 26.0, 0, .85)).lerp(Color(.55, .85, .82), clampf(1.0 + h / 1.6, 0, .55))
	var c: Color = b.col[6] if h < 1.2 else b.col[0]; var s := (gen.height(x + 3.0, z + 3.0) - h) / 4.2
	if absf(s) > 1.0: c = b.col[4]
	elif h > b.snow: c = b.col[8]
	elif b.tree_d > .1 and h >= 1.2: c = c.lerp(b.leaf.darkened(.25), minf(b.tree_d, .6))
	return (c * clampf(1.0 - s * .55, .55, 1.4)).clamp()
## Carte calculee en tache de fond : done(Image). span = largeur en metres
func map_image(x: float, z: float, span: float, px: int, done: Callable) -> void:
	jobs.add(func() -> Image:
		var im := Image.create_empty(px, px, false, Image.FORMAT_RGB8); var s := span / px
		for j in px: for i in px: im.set_pixel(i, j, map_color(x - span * .5 + (i + .5) * s, z - span * .5 + (j + .5) * s))
		return im, func(im): if im and done.is_valid(): done.call(im), 5.0)
func find_spawn() -> Vector3:
	if _spawn.x < 1e8: return _spawn
	var best := -1e9
	for i in 900:
		var a := i * 2.39996; var r := 9.0 * sqrt(float(i)); var x := cos(a) * r; var z := sin(a) * r; var h := gen.height(x, z)
		if h < 1.6 or h > 7.0: continue
		var b := gen.info(x, z)
		if b.clim == "mer" or b.danger > 0: continue
		var sl := absf(gen.height(x + 3, z) - h) + absf(gen.height(x, z + 3) - h) + absf(gen.height(x - 3, z) - h) + absf(gen.height(x, z - 3) - h); var eau := 0.0
		for q in 8: if gen.height(x + cos(q * .785) * 26.0, z + sin(q * .785) * 26.0) < -.3: eau += 1
		var v := -sl * 2.0 - r * .012 - absf(h - 2.6) + (3.0 if eau in [1.0, 2.0, 3.0] else 0.0)
		if v > best: best = v; _spawn = Vector3(x, h, z)
	if best < -1e8: _spawn = Vector3(0, maxf(gen.height(0, 0), 0), 0)
	if not flora.gen: return _spawn
	for i in 400: # hors des troncs et des rochers
		var q := _spawn + Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * sqrt(float(i)) * .7
		if gen.height(q.x, q.z) > 1.2 and flora.near(q.x, q.z, 2.0, true).is_empty(): _spawn = q; break
	_spawn.y = gen.height(_spawn.x, _spawn.z); return _spawn
func hit_info(id: int) -> Dictionary: return flora.info(id)
func resources_near(p: Vector3, r: float, solid := false) -> Array: return flora.near(p.x, p.z, r, solid)
func ray(from: Vector3, dir: Vector3, dist: float, surface := true) -> Dictionary: ## surface : l'eau arrete le regard
	dir = dir.normalized(); var hit := flora.ray(from, dir, dist) if dist < 80.0 else {}; var lim: float = hit.dist if hit else dist
	if surface and from.y > 0.0 and dir.y < -1e-4:
		var t := -from.y / dir.y
		if t < lim:
			var q := from + dir * t
			if gen.height(q.x, q.z) < 0.0: hit = {"pos": q, "normal": Vector3.UP, "kind": "eau", "id": 0, "res": "", "dist": t}; lim = t
	var t := 0.0; var pt := 0.0; var g := from.y - gen.height(from.x, from.z)
	if g < 0.0: return hit
	while t < lim:
		pt = t; t = minf(t + clampf(g * .45, .12, 6.0), lim); var q := from + dir * t; g = q.y - gen.height(q.x, q.z)
		if g < 0.0:
			var a := pt; var b := t
			for i in 7:
				var m := (a + b) * .5; q = from + dir * m
				if q.y < gen.height(q.x, q.z): b = m
				else: a = m
			q = from + dir * b; return {"pos": q, "normal": normal(q.x, q.z), "kind": "sol", "id": 0, "res": "", "dist": b}
		if t >= lim: break
	return hit
# --- recolte
func _harvest_check(o: Dictionary, peer: int) -> bool:
	var i := flora.info(int(o.get("id", 0)))
	if i.is_empty(): return false
	if Game.players_root and Game.players_root.has_method("positions"):
		var pp: Dictionary = Game.players_root.positions()
		if pp.has(peer) and Vector2(pp[peer].x - i.pos.x, pp[peer].z - i.pos.z).length() > 9.0 + i.r: return false
	var tool := str(o.get("tool", "")); var tier := int(o.get("tier", 0)); var pw := clampf(float(o.get("power", 0)), 0, 400)
	if pw <= 0: pw = 8.0
	var need: String = i.need
	if need != "main":
		if tier < i.tier and i.tier > 1: Net.event(peer, "tool_weak", {"n": i.n, "need": need, "tier": i.tier}); return false
		if tool != need: pw = minf(pw * .25, 3.0) if i.tier <= 0 else 0.0
		elif tier < i.tier: pw *= .5
		if pw <= 0: Net.event(peer, "tool_weak", {"n": i.n, "need": need, "tier": i.tier}); return false
	elif i.max <= 14: pw = maxf(pw, 7.0 if i.max > 2 else 99.0)
	var left: float = i.hp - pw; o["hp"] = left; o["dead"] = left <= 0.0
	o["due"] = Game.total_hours() + REGROW * randf_range(.85, 1.25) * (.6 if need == "main" else 1.0); o["a"] = randf() * TAU
	if o.dead: _loot(i, peer, clampf(float(o.get("bonus", 0)), 0, 2))
	return true
func _loot(i: Dictionary, peer: int, bonus: float) -> void:
	var e: Array = Flora.RES[i.res]; var g := {}; var k: float = (1.0 + bonus) * (clampf(i.scale, .7, 1.6) if i.max > 20 else 1.0)
	for it in e[4]:
		var r: Array = e[4][it]
		if r.size() > 2 and randf() > r[2] * (1.0 + bonus): continue
		var n := int(floorf(randi_range(r[0], r[1]) * (k if r.size() < 3 else 1.0) + randf() * .999 * (1.0 if bonus > 0 and r.size() < 3 else 0.0)))
		if r[0] > 0: n = maxi(n, r[0])
		if n > 0: g[it] = n
	if i.mat == "plante" and i.res in ["herbe", "herbe_haute", "fougere", "buisson", "fleur_rouge", "fleur_jaune"]:
		var f: String = biome_at(i.pos.x, i.pos.z).fam
		if Flora.SEEDS.has(f) and randf() < (.02 if f == "jungle" else .09): g[Flora.SEEDS[f]] = 1
	Net.give(peer, g, e[5])
func _harvest(o: Dictionary) -> void:
	var i := flora.info(int(o.id))
	if i.is_empty(): return
	var near: bool = i.pos.distance_to(eye()) < 90.0; var up := Vector3(0, minf(1.1, i.h * .5), 0)
	if not o.dead:
		flora.hp[int(o.id)] = o.hp
		if near: burst(i.pos + up, i.color, 7); Sfx.at({"bois": "coup_bois", "pierre": "coup_pierre"}.get(i.mat, "recolter"), i.pos + up)
		return
	flora.take(int(o.id), float(o.due))
	if not near: return
	var tree: bool = Models.has("trees/%s_lod0" % i.res) and i.h > 2.0 and i.mat == "bois"
	Sfx.at("arbre_tombe" if tree else ({"bois": "coup_bois", "pierre": "coup_pierre"}.get(i.mat, "recolter")), i.pos)
	if tree: _fall(i, float(o.a))
	else: burst(i.pos + up * .6, i.color, 26 if i.max > 20 else 10); if i.max > 20: burst(i.pos + up, i.color.darkened(.25), 22)
## l'arbre bascule, rebondit puis part en eclats et en poussiere
func _fall(i: Dictionary, a: float) -> void:
	var piv := Node3D.new(); add_child(piv); piv.position = i.pos; var mi := MeshInstance3D.new(); mi.mesh = Models.mesh("trees/%s_lod0" % i.res); mi.material_override = Models.mat; mi.set_instance_shader_parameter("teinte", i.tint.linear_to_srgb()); mi.basis = Basis(Vector3.UP, i.rot).scaled(Vector3.ONE * i.scale); piv.add_child(mi)
	var ax := Vector3(cos(a), 0, sin(a)); var dir := ax.cross(Vector3.UP).normalized() * -1.0; var end: Vector3 = i.pos + dir * i.h * .8; var ang := PI * .5 - clampf(atan2(height(end.x, end.z) - i.pos.y, i.h * .8), -.5, .5); var ax2 := Vector3.UP.cross(dir).normalized(); var tw := create_tween()
	tw.tween_method(func(v: float): piv.basis = Basis(ax2, v), 0.0, ang, clampf(sqrt(i.h) * .48, .7, 2.3)).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		var n := clampi(int(i.h * .7), 3, 9)
		for q in n: var p: Vector3 = i.pos + dir * i.h * (q + .6) / n; p.y = height(p.x, p.z) + .3; burst(p, i.color if q < n * .55 else i.tint.linear_to_srgb(), 16)
		Sfx.at("coup_bois", i.pos + dir * i.h * .6, 3.0, .6); Game.event.emit("tree_fell", {"pos": i.pos + dir * i.h * .5, "h": i.h}))
	tw.tween_method(func(v: float): piv.basis = Basis(ax2, v), ang, ang - .07, .12); tw.tween_method(func(v: float): piv.basis = Basis(ax2, v), ang - .07, ang, .14)
	tw.tween_interval(.35); tw.tween_property(mi, "scale", mi.scale * Vector3(.55, .02, .55), .25); tw.tween_callback(piv.queue_free)
# --- creusage
func creusable(x: float, z: float, d: float) -> bool: ## limites : 7 m sous le sol d'origine (d > 0), 7 m au-dessus (d < 0)
	var e := height(x, z) - gen.natural(x, z); return e >= -7.0 if d > 0 else e <= 7.0
func _dig_check(o: Dictionary, peer: int) -> bool:
	o["r"] = clampf(float(o.get("r", .6)), .25, 3.0); o["d"] = clampf(float(o.get("d", .25)), -1.0, 1.0); var x := float(o.x); var z := float(o.z); var h := height(x, z); var n := gen.natural(x, z)
	var pp: Dictionary = Game.players_root.positions() if Game.players_root and peer != Net.me() else {}
	if pp.has(peer) and Vector2(pp[peer].x - x, pp[peer].z - z).length() > 9.0: return false
	if not creusable(x, z, o.d): return false
	if o.d > 0:
		var b := biome_at(x, z); var dep := n - h; var k := "terre"; var nm := normal(x, z).y
		if dep > 1.4 or nm < .62: k = "pierre"
		elif h < 1.1 or b.clim == "sec": k = "sable"
		if k != "pierre" and (b.fam == "marais" or (h < .4 and gen.height(x + 4, z) < 1.5 and randf() < .45)): k = "argile"
		Net.give(peer, {k: maxi(1, roundi(o.r * o.r * 3.2 * o.d * 3.0))}, 1)
	return true
func _dig(o: Dictionary) -> void:
	var r: float = o.r; var x := float(o.x); var z := float(o.z); var h0 := height(x, z)
	_edit(x, z, r, func(px: float, pz: float, cur: float) -> float:
		var d := Vector2(px - x, pz - z).length()
		return cur - o.d * (1.0 - smoothstep(r * .55, r, d)) if d < r else NAN)
	if Vector3(x, h0, z).distance_to(eye()) < 60.0: burst(Vector3(x, h0 + .1, z), ground_color(x, z), 12); Sfx.at("creuser", Vector3(x, h0, z))
func ground_color(x: float, z: float) -> Color:
	var b: Biomes.Biome = bio.list[gen.info(x, z).id]; var dep := gen.natural(x, z) - height(x, z); return b.col[4] if dep > 1.4 else (b.col[6] if height(x, z) < 1.2 else b.col[3])
func _flat_check(o: Dictionary, _p: int) -> bool:
	o["r"] = clampf(float(o.get("r", 2.0)), .5, 12.0); o["h"] = float(o.get("h", snappedf(height(float(o.x), float(o.z)), .125))); return true
## aplanit un carre de demi-cote r, bord adouci sur 1 m
func _flat(o: Dictionary) -> void:
	var r: float = o.r; var x := float(o.x); var z := float(o.z); var h: float = o.h
	_edit(x, z, r + 1.0, func(px: float, pz: float, cur: float) -> float:
		var d := maxf(absf(px - x), absf(pz - z)); return h if d <= r else (lerpf(h, cur, d - r) if d < r + 1.0 else NAN))
func flatten(x: float, z: float, r: float) -> void: Net.op("flatten", {"x": x, "z": z, "r": r})
func _edit(x: float, z: float, r: float, f: Callable) -> void: ## f(x,z,hauteur) -> nouvelle hauteur ou NAN
	var i0 := ceili((x - r) * 4.0); var i1 := floori((x + r) * 4.0); var j0 := ceili((z - r) * 4.0); var j1 := floori((z + r) * 4.0); var w := []
	for j in range(j0, j1 + 1): for i in range(i0, i1 + 1):
		var px := i * .25; var pz := j * .25; var v: float = f.call(px, pz, height(px, pz))
		if not is_nan(v): w.append([i, j, v])
	var ch := {} # copie avant ecriture : les fils de travail gardent l'ancienne version
	for e in w:
		for tz in range(floori((e[1] - 1) / 32.0), floori(e[1] / 32.0) + 1):
			for tx in range(floori((e[0] - 1) / 32.0), floori(e[0] / 32.0) + 1):
				var k := Vector2i(tx, tz)
				if not ch.has(k):
					var a: PackedFloat32Array = gen.edits.get(k, PackedFloat32Array()).duplicate()
					if a.is_empty(): a.resize(1089); a.fill(WorldGen.NONE)
					ch[k] = a
				ch[k][(e[1] - tz * 32) * 33 + e[0] - tx * 32] = e[2]
	var av := flora.suit(x, z, r + .5, {}); var ne := gen.edits.duplicate(); ne.merge(ch, true); gen.edits = ne; flora.suit(x, z, r + .5, av)
	terrain.dirty(x, z, r); grass.dirty(x, z, r)
## retire l'herbe decorative sous une parcelle ou une construction (local, a rappeler au chargement)
func clear_grass(x: float, z: float, r: float) -> void:
	for j in range(floori(z - r), ceili(z + r)): for i in range(floori(x - r), ceili(x + r)): grass.bare[Vector2i(i, j)] = true
	grass.dirty(x, z, r + 1.0)
# --- effets
func _debris() -> CPUParticles3D:
	var p := CPUParticles3D.new(); p.emitting = false; p.one_shot = true; p.explosiveness = .95; p.lifetime = .95; p.amount = 16; p.local_coords = false; p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; p.emission_sphere_radius = .22; p.direction = Vector3.UP; p.spread = 75; p.initial_velocity_min = 1.4; p.initial_velocity_max = 4.4; p.gravity = Vector3(0, -13, 0); p.scale_amount_min = .5; p.scale_amount_max = 1.5; p.angular_velocity_max = 300.0; p.angle_max = 360.0; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var c := Curve.new(); c.add_point(Vector2(0, 1)); c.add_point(Vector2(.7, .9)); c.add_point(Vector2(1, 0)); p.scale_amount_curve = c
	p.mesh = Formes.etire(Formes.boule(), Vector3(.13, .17, .11)); p.material_override = Formes.doux(); var g := Gradient.new(); g.set_color(0, Color(.8, .8, .8)); g.set_color(1, Color(1.15, 1.15, 1.15)); p.color_initial_ramp = g; add_child(p)
	var q := CPUParticles3D.new(); q.emitting = false; q.one_shot = true; q.explosiveness = 1.0; q.lifetime = .75; q.amount = 5; q.local_coords = false; q.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; q.emission_sphere_radius = .16; q.direction = Vector3.UP; q.spread = 100; q.initial_velocity_min = .7; q.initial_velocity_max = 1.7; q.damping_min = 1.6; q.damping_max = 2.2; q.gravity = Vector3(0, .6, 0); q.scale_amount_min = .2; q.scale_amount_max = .4; q.angle_max = 360.0; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var e := Curve.new(); e.add_point(Vector2(0, .35)); e.add_point(Vector2(.3, 1)); e.add_point(Vector2(1, 0)); q.scale_amount_curve = e; q.mesh = Formes.bouffee(); q.material_override = Formes.doux(); p.add_child(q); return p
func burst(pos: Vector3, color: Color, n: int) -> void:
	if not pos.is_finite() or pos.distance_squared_to(eye()) > 8000.0: return
	var p := _fx[_fi]; _fi = (_fi + 1) % _fx.size(); p.global_position = pos; p.amount = clampi(int(n * (.5 if Settings.v.qualite == 0 else 1.0)), 2, 48); p.color = color.srgb_to_linear(); p.restart(); p.emitting = true
	var q: CPUParticles3D = p.get_child(0); q.amount = clampi(n / 4, 1, 8); q.color = color.lerp(Color(1, .98, .94), .6).srgb_to_linear(); q.restart(); q.emitting = true # la bouffee de poussiere
# --- temps qui passe (hote)
func _hour(_h: int) -> void:
	if not Net.is_host(): return
	var now := Game.total_hours(); var ids := []; var pp: Array = Game.players_root.positions().values() if Game.players_root and Game.players_root.has_method("positions") else []
	for id: int in flora.gone.keys():
		if flora.gone[id] > now: continue
		var c := Flora.cell_of(id); var q := (Vector2(c) + Vector2(.5, .5)) * Flora.S; var ok := true
		for p in pp: if Vector2(p.x, p.z).distance_to(q) < 26.0 and flora.gone[id] > now - 24.0: ok = false
		if not ok: continue
		var e := flora.absente(id)
		if e.is_empty(): ids.append(id); continue # le monde a change : rien a rendre
		for p in pp: if Vector2(p.x - e.pos.x, p.z - e.pos.z).length() < e.r + 3.0: ok = false
		if ok and not _occupe(e.pos, e.r): ids.append(id)
		else: flora.gone[id] = now + 12.0 # la place est prise : on reessaie plus tard
	if ids: Net.op("regrow", {"ids": ids})
	_wh -= 1.0
	if _wh <= 0: next_weather()
func _occupe(p: Vector3, r: float) -> bool: ## une construction ou un champ a pris la place
	var s := Game.structures; r += .4
	if s == null: return false
	for id in s.near(p, 7.0 + r):
		var st: Dictionary = s.structures[id]; var z: Array = s.def(st.b).size; var l := Basis(Vector3.UP, -st.rot) * (p - (st.pos as Vector3))
		if absf(l.x) < z[0] * .5 + r and absf(l.z) < z[2] * .5 + r: return true
	for x in range(floori(p.x - r), floori(p.x + r) + 1): for z in range(floori(p.z - r), floori(p.z + r) + 1): if s.ferme.plots.has(Vector2i(x, z)): return true
	return false
func next_weather() -> void: ## tirage selon le climat autour de l'hote
	var b := biome_at(eye().x, eye().z); var w := {"clair": 10.0, "pluie": 2.6, "orage": 1.0, "brume": 1.2}
	match b.clim:
		"froid": w = {"clair": 7.0, "neige": 5.0, "brume": 1.4}
		"humide": w = {"clair": 6.0, "pluie": 5.0, "orage": 2.0, "brume": 3.0}
		"chaud": w = {"clair": 8.0, "pluie": 3.0, "orage": 2.0}
		"sec": w = {"clair": 9.0, "tempete_sable": 3.5}
		"volcan": w = {"clair": 5.0, "cendres": 6.0}
		"mer": w = {"clair": 8.0, "pluie": 3.0, "orage": 2.0, "brume": 1.5}
	if Game.weather != "clair": w.clair *= 2.5
	if Game.total_hours() < 16.0: w = {"clair": 1.0} # premiere journee paisible
	var s := 0.0; for k in w: s += w[k]
	s *= randf()
	for k in w:
		s -= w[k]
		if s <= 0: Game.weather = k; break
	_wh = randf_range(3, 9) if Game.weather == "clair" else randf_range(2, 5)
	Game._sync = 0.0
# --- sauvegarde
func _save() -> Dictionary:
	var e := {}
	for k in gen.edits: e[k] = gen.edits[k].to_byte_array().compress(FileAccess.COMPRESSION_ZSTD)
	return {"e": e, "g": flora.gone.duplicate(), "hp": flora.hp.duplicate(), "wh": _wh}
func _load(d: Dictionary) -> void:
	var e := {}
	for k in d.get("e", {}): e[k] = d.e[k].decompress(1089 * 4, FileAccess.COMPRESSION_ZSTD).to_float32_array()
	gen.edits = e; flora.gone = d.get("g", {}); flora.hp = d.get("hp", {}); _wh = d.get("wh", 3.0)
