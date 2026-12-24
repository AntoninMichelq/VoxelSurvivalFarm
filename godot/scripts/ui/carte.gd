extends "res://scripts/ui/fenetre.gd"
## Carte du monde : ce qui a ete explore, biomes decouverts, reperes poses au clic. L'exploration est gardee par hud.gd.
const B := preload("res://scripts/ui/betes.gd")
const T := 16 ## pixels par tuile ; une tuile = 64 m
static var tuiles := {} ## Vector2i -> ImageTexture ; graine propre a la partie
static var graine := 0
const COULEURS := ["#e2452c", "#f2a33a", "#4fb0ff", "#7fc24a", "#c77dff", "#ffffff"]
var _vue: Control
var _centre := Vector2.ZERO
var _ech := 1.0
var _prise := Vector2.INF
var _bouge := false
var _file: Array = []
var _liste: VBoxContainer
var _inf: Label
var _coul := 0
var _t := 0.0
func _regler() -> void:
	nom = "carte"
	titre = "Carte"
	icone = "carte"
	taille = Vector2(1500, 810)
func _construire() -> void:
	if graine != Game.seed_:
		tuiles.clear()
		graine = Game.seed_
	_centre = _moi()
	var h := W.hb(18)
	corps.add_child(W.plein(h))
	_vue = W.toile(Vector2(400, 300), _dessine)
	_vue.mouse_filter = MOUSE_FILTER_STOP
	_vue.clip_contents = true
	_vue.focus_mode = FOCUS_ALL
	_vue.gui_input.connect(_entree)
	h.add_child(W.plein(_vue))
	var d := W.vb(10)
	d.custom_minimum_size.x = 292
	h.add_child(d)
	_inf = W.txt("", 17)
	_inf.custom_minimum_size.y = 52
	d.add_child(W.carte(_inf, "Sous le curseur", "oeil"))
	var rc := W.hb(6)
	for i in COULEURS.size():
		var b := W.btn("", func(): _coul = i; for x in rc.get_children(): x.queue_redraw(), "", "Plat")
		b.custom_minimum_size = Vector2(36, 34)
		b.draw.connect(func(): Peau.disque(b.get_canvas_item(), b.size * .5, 15 if _coul == i else 11, Peau.col("encre")); Peau.disque(b.get_canvas_item(), b.size * .5, 12 if _coul == i else 9, Color(COULEURS[i])))
		rc.add_child(b)
	var rv := W.vb(6)
	rv.add_child(rc)
	rv.add_child(W.para("Clic gauche : poser un repère. Clic droit : l'enlever. Glisser : déplacer. Molette : zoom.", 14, "doux"))
	d.add_child(W.carte(rv, "Repères", "drapeau"))
	_liste = W.vb(2)
	d.add_child(W.plein(W.carte(W.defile(_liste), "Biomes découverts : %d" % Game.player.biomes.size(), "feuille")))
	d.add_child(W.btn("Revenir sur moi", func(): _centre = _moi(); _vue.queue_redraw(), "loupe"))
	var noms: Array = Game.player.biomes.values()
	noms.reverse()
	for n in noms:
		_liste.add_child(W.txt(str(n), 16))
	if noms.is_empty():
		_liste.add_child(W.para("Explore le monde pour remplir cette liste.", 15, "doux"))
func _moi() -> Vector2:
	var q: Vector3 = Game.player.global_position
	return Vector2(q.x, q.z)
func _px(m: Vector2) -> Vector2:
	return _vue.size * .5 + (m - _centre) * _ech
func _monde(p: Vector2) -> Vector2:
	return _centre + (p - _vue.size * .5) / _ech
func _entree(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and e.pressed:
			_zoom(1.25 if e.button_index == MOUSE_BUTTON_WHEEL_UP else .8, e.position)
		elif e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				_prise = e.position
				_bouge = false
			else:
				if not _bouge and _prise != Vector2.INF:
					var m := _monde(e.position)
					hud.reperes.append({"x": m.x, "z": m.y, "c": COULEURS[_coul]})
					Sfx.play("clic")
				_prise = Vector2.INF
		elif e.button_index == MOUSE_BUTTON_RIGHT and e.pressed:
			var best := -1
			var bd := 22.0
			for i in hud.reperes.size():
				var q := _px(Vector2(hud.reperes[i].x, hud.reperes[i].z)).distance_to(e.position)
				if q < bd:
					bd = q
					best = i
			if best >= 0:
				hud.reperes.remove_at(best)
				Sfx.play("clic", 0, .7)
	elif e is InputEventMouseMotion:
		if _prise != Vector2.INF and (_bouge or e.position.distance_to(_prise) > 6):
			_bouge = true
			_centre -= e.relative / _ech
		var m := _monde(e.position)
		_inf.text = "%s\n%d m d'ici" % [Game.world.biome_at(m.x, m.y).get("n", "?") if hud.vu(m) else "Terre inconnue", roundi(m.distance_to(_moi()))]
	elif e is InputEventKey and e.pressed:
		var d := Vector2(int(e.keycode == KEY_RIGHT) - int(e.keycode == KEY_LEFT), int(e.keycode == KEY_DOWN) - int(e.keycode == KEY_UP))
		if d:
			_centre += d * 60 / _ech
			accept_event()
		if e.keycode in [KEY_KP_ADD, KEY_PLUS, KEY_EQUAL]:
			_zoom(1.25, _vue.size * .5)
		elif e.keycode in [KEY_KP_SUBTRACT, KEY_MINUS]:
			_zoom(.8, _vue.size * .5)
	_vue.queue_redraw()
func _zoom(f: float, p: Vector2) -> void:
	var m := _monde(p)
	_ech = clampf(_ech * f, .08, 4.0)
	_centre = m - (p - _vue.size * .5) / _ech
func _process(dt: float) -> void:
	super(dt)
	_t += dt
	var t0 := Time.get_ticks_usec()
	while _file and Time.get_ticks_usec() - t0 < 5000:
		_tuile(_file.pop_front())
	_vue.queue_redraw()
func _tuile(k: Vector2i) -> void:
	if tuiles.has(k):
		return
	var im := Image.create(T, T, false, Image.FORMAT_RGB8)
	var w := Game.world
	var pas := 64.0 / T
	for y in T:
		for x in T:
			var c: Color = w.map_color(k.x * 64 + (x + .5) * pas, k.y * 64 + (y + .5) * pas)
			im.set_pixel(x, y, c)
	tuiles[k] = ImageTexture.create_from_image(im)
func _dessine(t: Control) -> void:
	var ci := t.get_canvas_item()
	var z := t.size
	var sombre: bool = Peau.col("encre").get_luminance() > .5
	var fond: Color = {"archipel": Color("#7cc4e0"), "cyanotype": Color("#cfe0ee"), "balise": Color("#a9b665"), "lignes": Color("#e6eaed"), "sachets": Color("#e9edfa")}.get(Peau.s.id, Peau.col("voile").lightened(.08) if sombre else Color("#d9c79c"))
	Peau.rect(ci, Rect2(Vector2.ZERO, z), fond)
	var pas := 64.0 # quadrillage de l'inconnu
	while pas * _ech < 46:
		pas *= 2
	var o := _monde(Vector2.ZERO)
	var x := ceilf(o.x / pas) * pas
	while (x - o.x) * _ech < z.x:
		Peau.ligne(ci, Vector2((x - o.x) * _ech, 0), Vector2((x - o.x) * _ech, z.y), Peau.col("doux", .18), 1.0)
		x += pas
	var y := ceilf(o.y / pas) * pas
	while (y - o.y) * _ech < z.y:
		Peau.ligne(ci, Vector2(0, (y - o.y) * _ech), Vector2(z.x, (y - o.y) * _ech), Peau.col("doux", .18), 1.0)
		y += pas
	var a := Vector2i((o / 64.0).floor())
	var b := Vector2i((_monde(z) / 64.0).floor())
	_file = _file.filter(func(k): return not tuiles.has(k))
	var att := {}
	for k in _file:
		att[k] = true
	for k: Vector2i in hud.explore:
		if k.x < a.x or k.y < a.y or k.x > b.x or k.y > b.y:
			continue
		if tuiles.has(k):
			var p := _px(Vector2(k) * 64.0)
			var s := 64.0 * _ech
			Peau.image(ci, tuiles[k], Rect2(p.floor(), Vector2(ceilf(s) + 1, ceilf(s) + 1)))
		elif not att.has(k):
			_file.append(k)
	if _file.size() > 1:
		var m := Vector2i((_centre / 64.0).floor())
		_file.sort_custom(func(u, v): return (u - m).length_squared() < (v - m).length_squared())
	if Peau.s.id == "balise":
		Peau.image(ci, Peau.tex("lcd"), Rect2(Vector2.ZERO, z), Color(1, 1, 1, .28), true)
	elif Peau.s.id == "cyanotype":
		Peau.rect(ci, Rect2(Vector2.ZERO, z), Color(.05, .25, .6, .22))
	for q in hud.points():
		_point(ci, _px(q.p), q.ic, q.c, q.get("n", ""))
	for r in hud.reperes:
		_point(ci, _px(Vector2(r.x, r.z)), "drapeau", Color(r.c), "")
	for e in B.sur_carte(_px):
		_point(ci, e[0], "patte", Peau.col("mal" if e[2] else "encre") if sombre or e[2] else Color.WHITE, "")
		Peau.texte(ci, e[0] + Vector2(0, 31 + e[3]), e[1], 15, Color.WHITE, 1, false, 6)
	for id in Net.players:
		if id != Net.me():
			var ps: Dictionary = Game.players_root.positions()
			if ps.has(id):
				_point(ci, _px(Vector2(ps[id].x, ps[id].z)), "groupe", Peau.col("bien"), Net.players[id].nom)
	var me := _px(_moi())
	var an: float = -Game.player.yaw
	var f := PackedVector2Array()
	for v in [Vector2(0, -15), Vector2(10, 11), Vector2(0, 5), Vector2(-10, 11)]:
		f.append(me + v.rotated(an))
	Peau.tracer(ci, Peau.rond(me, 13 + 7 * fposmod(_t, 1.0)), Color(1, 1, 1, .8 * (1 - fposmod(_t, 1.0))), 2.0)
	Peau.remplir(ci, f, Peau.col("accent"))
	Peau.tracer(ci, f, Color.WHITE, 2.0)
	var l := 50.0 # echelle
	while l * _ech < 90:
		l *= 2
	Peau.rect(ci, Rect2(14, z.y - 40, l * _ech + 20, 30), Peau.col("voile" if sombre else "sur", .75))
	Peau.ligne(ci, Vector2(24, z.y - 18), Vector2(24 + l * _ech, z.y - 18), Peau.col("encre"), 3.0)
	Peau.texte(ci, Vector2(24 + l * _ech * .5, z.y - 22), "%d m" % l, 14, Peau.col("encre"), 1)
	Peau.tracer(ci, PackedVector2Array([Vector2.ONE, Vector2(z.x - 1, 1), z - Vector2.ONE, Vector2(1, z.y - 1)]), Peau.col("encre", .7), 2.5)
func _point(ci: RID, p: Vector2, ic: String, c: Color, n: String) -> void:
	if not Rect2(Vector2(-20, -20), _vue.size + Vector2(40, 40)).has_point(p):
		return
	Peau.disque(ci, p, 14, Color(0, 0, 0, .7))
	Peau.tracer(ci, Peau.rond(p, 14, 20), c, 2.0)
	Peau.icone(ci, ic, Rect2(p - Vector2(9, 9), Vector2(18, 18)), c)
	if n != "":
		Peau.texte(ci, p + Vector2(0, 31), n, 15, Color.WHITE, 1, false, 6)
