extends "res://scripts/ui/carte.gd"
## Carte de l'habillage Sobre : le monde sur toute la fenetre, un volet a droite (biome vise, reperes, raccourcis, biomes decouverts).
## Souris : glisser, molette, clic gauche pose un repere, clic droit l'enleve. Clavier : ZQSD, + et -, Entree et Suppr sur une couleur.
const So := preload("res://scripts/ui/sobre.gd")
const HAUT := 78.0
const VOLET := Rect2(1216, 100, 320, 776)
const INCONNU := Color(.05, .055, .052, .62)
static var _garde := 1.6 ## zoom de la derniere fois
static var _ou := {} ## biome -> endroit connu le plus proche
static var _ou_graine := 0
var _dessus: Control ## reperes et personnages, par-dessus le terrain
var _volet: Control
var _dist: Label
var _boutons: HFlowContainer
var _boutons_cle := ""
var _rep := []
var _bio: Liste
var _nb: Label
var _vide: Label
var _tri: Array = [] ## biomes, le dernier decouvert en premier
var _filtre := ""
var _a_voir: Array = [] ## tuiles explorees ou chercher les biomes
var _trouve := false
var _clavier := false ## le viseur du centre se montre quand on se sert du clavier
var _souris := Vector2.INF
var _tic := 0.0
var _vol: Tween

## Longue liste : seules les lignes visibles sont dessinees.
class Liste extends Control:
	signal choisie(id: int)
	signal visee ## la ligne survolee ou en main a change
	const H := 32.0
	var l: Array = [] ## {id, n, d}
	var i := -1
	var _s := -1
	func _ready() -> void:
		focus_mode = FOCUS_ALL
		mouse_default_cursor_shape = CURSOR_POINTING_HAND
		get_parent().get_v_scroll_bar().value_changed.connect(func(_v): queue_redraw())
		focus_entered.connect(func(): i = clampi(i, 0, l.size() - 1); _voir())
		focus_exited.connect(func(): queue_redraw(); visee.emit())
		mouse_exited.connect(func(): _s = -1; queue_redraw(); visee.emit())
	func cible() -> Dictionary:
		var k := _s if _s >= 0 else i if has_focus() else -1
		return l[k] if k >= 0 and k < l.size() else {}
	func remplir(a: Array) -> void:
		l = a
		i = -1
		_s = -1
		custom_minimum_size.y = l.size() * H
		focus_mode = FOCUS_ALL if l else FOCUS_NONE
		get_parent().scroll_vertical = 0
		queue_redraw()
	func _voir() -> void:
		var d: ScrollContainer = get_parent()
		if i >= 0:
			d.scroll_vertical = clampi(d.scroll_vertical, int((i + 1) * H - d.size.y), int(i * H))
		queue_redraw()
		visee.emit()
	func _draw() -> void:
		var d: ScrollContainer = get_parent()
		var ci := get_canvas_item()
		var a := maxi(0, int(d.scroll_vertical / H))
		for k in range(a, mini(l.size(), a + int(d.size.y / H) + 2)):
			var r := Rect2(0, k * H, size.x, H)
			var on := k == _s or (k == i and has_focus())
			if on:
				So.pave(ci, r, So.CHOISI)
			if k == i and has_focus(true):
				So.pave(ci, r.grow(-1), Color(0, 0, 0, 0), So.COIN, 2)
			var w := So.ecrit(ci, Vector2(size.x - 8, r.position.y + 6), l[k].d, 17, So.DOUX, 2) if l[k].d != "" else 0.0
			So.ecrit(ci, Vector2(8, r.position.y + 6), So.court(l[k].n, 17, size.x - 26 - w), 17, So.ENCRE)
	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseMotion:
			var k := int(e.position.y / H)
			k = k if k < l.size() else -1
			if k != _s:
				_s = k
				queue_redraw()
				visee.emit()
		elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			var k := int(e.position.y / H)
			if k < l.size():
				i = k
				grab_focus(true)
				choisie.emit(l[k].id)
			accept_event()
		elif e.is_action_pressed("ui_accept") and i >= 0:
			choisie.emit(l[i].id)
			accept_event()
		else:
			for d in [["ui_down", 1], ["ui_up", -1], ["ui_page_down", 8], ["ui_page_up", -8]]:
				if e.is_action_pressed(d[0], true) and (i + d[1] >= 0 and i + d[1] < l.size() or absi(d[1]) > 1):
					i = clampi(i + d[1], 0, l.size() - 1)
					_voir()
					accept_event()

func _regler() -> void:
	nom = "carte"
	titre = "Carte"
	plein_cadre = true
func _construire() -> void:
	if graine != Game.seed_:
		tuiles.clear()
		graine = Game.seed_
	if _ou_graine != Game.seed_:
		_ou.clear()
		_ou_graine = Game.seed_
	_centre = _moi()
	_ech = _garde
	_vue = poser(W.toile(Vector2.ZERO, _dessine), Rect2(0, HAUT, 1600, 900 - HAUT))
	_vue.mouse_filter = MOUSE_FILTER_STOP
	_vue.clip_contents = true
	_vue.gui_input.connect(_entree)
	_vue.mouse_exited.connect(func(): _souris = Vector2.INF; _sous())
	_dessus = W.toile(Vector2.ZERO, _dessine_dessus)
	_dessus.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_dessus.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_vue.add_child(_dessus)
	_volet = W.toile(VOLET.size, func(t: Control): So.pave(t.get_canvas_item(), Rect2(Vector2.ZERO, t.size), Color(So.PETITE, .92)))
	poser(_volet, VOLET)
	_volet.mouse_filter = MOUSE_FILTER_STOP
	var v := W.vb(14)
	v.position = Vector2(20, 18)
	v.size = VOLET.size - Vector2(40, 36)
	_volet.add_child(v)
	_inf = W.para("", 21)
	_inf.add_theme_font_override("font", So.police(600))
	_inf.add_theme_constant_override("line_spacing", -2)
	_inf.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_inf.custom_minimum_size = Vector2(280, 54)
	_dist = W.txt("", 17, "doux")
	var u := W.vb(2)
	u.add_child(_inf)
	u.add_child(_dist)
	v.add_child(u)
	v.add_child(_trait())
	var rc := W.hb(0)
	for i in COULEURS.size():
		var b := Button.new()
		b.theme_type_variation = "Plat"
		b.custom_minimum_size = Vector2(46, 38)
		b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		b.draw.connect(_dessine_couleur.bind(b, i))
		b.pressed.connect(_couleur.bind(i))
		b.gui_input.connect(_touche_couleur.bind(i, b))
		b.mouse_entered.connect(func(): bulle(b, [["Repère", 18, "encre"], ["Clic gauche sur la carte : poser", 17, "doux"], ["Clic droit : enlever", 17, "doux"]]))
		b.mouse_exited.connect(func(): bulle_non(b))
		b.focus_entered.connect(func(): if b.has_focus(true): bulle(b, [["Repère", 18, "encre"], ["Entrée : poser au centre", 17, "doux"], ["Suppr : enlever", 17, "doux"], ["%s : déplacer la carte" % "".join(["avancer", "gauche", "reculer", "droite"].map(Settings.key_name)), 17, "doux"]]); _clavier = true; _sous(); _dessus.queue_redraw())
		b.focus_exited.connect(func(): bulle_non(b))
		rc.add_child(b)
		_rep.append(b)
	v.add_child(rc)
	v.add_child(_trait())
	_boutons = HFlowContainer.new()
	for e in ["h_separation", "v_separation"]:
		_boutons.add_theme_constant_override(e, 8)
	v.add_child(_boutons)
	v.add_child(_trait())
	var h := W.hb(8)
	h.add_child(W.txt("Biomes", 21, "encre", true))
	h.add_child(W.esp())
	_nb = W.txt("", 17, "doux")
	h.add_child(_nb)
	v.add_child(h)
	v.add_child(W.champ("", "Chercher", func(t): _filtre = W.sans_accent(t.strip_edges()); _lister(), 280))
	var d := ScrollContainer.new()
	d.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	d.focus_mode = FOCUS_NONE
	v.add_child(W.plein(d))
	_bio = Liste.new()
	_bio.size_flags_horizontal = SIZE_EXPAND_FILL
	d.add_child(_bio)
	_bio.choisie.connect(_vers_biome)
	_bio.visee.connect(_sous)
	var pl := d.get_v_scroll_bar()
	for e in ["grabber", "grabber_highlight", "grabber_pressed"]: # reste facile a attraper avec des centaines de lignes
		var st: StyleBox = theme.get_stylebox(e, "VScrollBar").duplicate()
		st.content_margin_top = 16
		st.content_margin_bottom = 16
		pl.add_theme_stylebox_override(e, st)
	_vide = W.para("", 17, "doux")
	v.add_child(_vide)
	v.move_child(_vide, d.get_index())
	_a_voir = hud.explore.keys()
	var ici := Vector2i((_moi() / 64.0).floor())
	_a_voir.sort_custom(func(m, n): return (m - ici).length_squared() > (n - ici).length_squared()) # les plus proches a la fin : pop_back
	_ou.clear()
	_raccourcis()
	_boutons.get_child(0).grab_focus.call_deferred(true)
func _trait() -> Control:
	return W.toile(Vector2(10, 1), func(t: Control): So.trait_h(t.get_canvas_item(), Vector2.ZERO, t.size.x))
func _placer() -> void: ## la carte deborde du repere 1600 x 900 jusqu'aux bords de la fenetre
	super()
	if _vue and _red > 0:
		var a := -(cadre.position + cadre.pivot_offset * (1 - _red)) / _red # le cadre est reduit autour de son centre
		var b := a + size / _red
		_vue.custom_minimum_size = Vector2.ZERO
		_vue.position = Vector2(a.x, HAUT)
		_vue.size = b - _vue.position
		_vue.queue_redraw()
		_dessus.queue_redraw()
func _suivre() -> void: ## l'info-bulle se pose sur la carte, sans cacher le volet
	super()
	if _bulle.visible and _volet.is_ancestor_of(_de):
		_bulle.position.x = roundf(_volet.global_position.x - global_position.x - _bulle.size.x - 12)
func maj() -> void:
	if Game.player == null or _bio == null:
		return
	var b: Dictionary = Game.player.biomes
	if _tri.size() != b.size() or _tri.is_empty():
		_tri = b.keys()
		_tri.reverse()
		_nb.text = "%s sur %s" % [W.nb(b.size()), W.nb(Game.world.biome_count())]
		_lister()
	_sous()
func _lister() -> void:
	var l := []
	var o := _moi()
	for id in _tri:
		var n := str(Game.player.biomes[id])
		if _filtre == "" or _filtre in W.sans_accent(n):
			l.append({"id": id, "n": n, "d": _metres(_ou[id].distance_to(o)) if _ou.has(id) else ""})
	_bio.remplir(l)
	_vide.visible = l.is_empty()
	_vide.text = "Explore le monde pour remplir cette liste." if _tri.is_empty() else "Aucun biome de ce nom."
static func _metres(d: float) -> String:
	return "%d m" % (roundi(d / 10) * 10) if d < 1000 else W.dec(d / 1000.0) + " km"

# ------------------------------------------------------------------ reperage : le milieu utile est a gauche du volet
func _milieu() -> Vector2:
	return Vector2((VOLET.position.x - _vue.position.x) * .5, _vue.size.y * .5)
func _px(m: Vector2) -> Vector2:
	return _milieu() + (m - _centre) * _ech
func _monde(p: Vector2) -> Vector2:
	return _centre + (p - _milieu()) / _ech
func _zoom(f: float, p: Vector2) -> void:
	var m := _monde(p)
	_ech = clampf(_ech * f, .08, 6.0)
	_garde = _ech
	_centre = m - (p - _milieu()) / _ech
	_arreter()
	_bouger()
func _bouger() -> void:
	_vue.queue_redraw()
	_dessus.queue_redraw()
	_sous()
func _arreter() -> void:
	if _vol and _vol.is_running():
		_vol.kill()
func _aller(m: Vector2) -> void:
	_arreter()
	_vol = create_tween()
	_vol.tween_method(func(v: Vector2): _centre = v; _bouger(), _centre, m, .25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
func _sous() -> void: ## biome vise par la souris, par le viseur du clavier, ou celui ou l'on est
	if _dist == null or Game.player == null:
		return
	var moi := _moi()
	var v := _bio.cible()
	if v:
		_inf.text = v.n
		_dist.text = "à %s d'ici" % v.d if v.d != "" else "Découvert"
		return
	var m := _monde(_souris) if _souris != Vector2.INF else _centre if _clavier else moi
	_inf.text = Game.world.biome_at(m.x, m.y).get("n", "?") if hud.vu(m) else "Terre inconnue"
	_dist.text = "à %s d'ici" % _metres(m.distance_to(moi)) if m.distance_to(moi) > 5 else "Tu es ici"

# ------------------------------------------------------------------ actions
func _repere(m: Vector2) -> void:
	hud.reperes.append({"x": m.x, "z": m.y, "c": COULEURS[_coul]})
	Sfx.play("clic")
	_dessus.queue_redraw()
func _enlever(p: Vector2, loin := 22.0) -> void:
	var best := -1
	for i in hud.reperes.size():
		var q := _px(Vector2(hud.reperes[i].x, hud.reperes[i].z)).distance_to(p)
		if q < loin:
			loin = q
			best = i
	if best >= 0:
		hud.reperes.remove_at(best)
		Sfx.play("clic", 0, .7)
		_dessus.queue_redraw()
func _entree(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and e.pressed:
			_zoom(1.25 if e.button_index == MOUSE_BUTTON_WHEEL_UP else .8, e.position)
		elif e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				_prise = e.position
				_bouge = false
				_arreter()
			else:
				if not _bouge and _prise != Vector2.INF:
					_repere(_monde(e.position))
				_prise = Vector2.INF
				_vue.mouse_default_cursor_shape = CURSOR_ARROW
		elif e.button_index == MOUSE_BUTTON_RIGHT and e.pressed:
			_enlever(e.position)
		_vue.accept_event()
	elif e is InputEventMouseMotion:
		if _clavier:
			_clavier = false
			_dessus.queue_redraw()
		_souris = e.position
		if _prise != Vector2.INF and (_bouge or e.position.distance_to(_prise) > 6):
			_bouge = true
			_vue.mouse_default_cursor_shape = CURSOR_DRAG
			_centre -= e.relative / _ech
			_bouger()
		_sous()
func _couleur(i: int) -> void: ## au clavier, valider pose aussitot le repere au centre
	_coul = i
	for b in _rep:
		b.queue_redraw()
	if _clavier and _rep[i].has_focus(true) and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_repere(_centre)
	else:
		Sfx.play("clic", -6)
func _touche_couleur(e: InputEvent, i: int, b: Button) -> void:
	if e is InputEventMouseButton and e.pressed:
		_clavier = false
	elif e is InputEventKey and e.pressed and e.keycode in [KEY_DELETE, KEY_BACKSPACE]:
		_enlever(_milieu(), 40)
		b.accept_event()
	elif e.is_action_pressed("ui_accept"):
		_clavier = true
		_couleur(i)
		b.accept_event()
func _vers_biome(id: int) -> void:
	if _ou.has(id):
		Sfx.play("clic", -6)
		_aller(_ou[id])
	else:
		Sfx.play("clic", -6, .6)
func _raccourcis() -> void: ## moi, maison, sac perdu, amis : refaits seulement quand la liste change
	var l := [["Moi", "", _moi]]
	for q in hud.points():
		var n: String = {"maison": "Maison", "butin": "Sac perdu"}.get(q.ic, q.get("n", ""))
		if n != "":
			var ic: String = q.ic
			l.append([n, ic, func(): for x in hud.points(): if x.ic == ic: return x.p; return _centre])
	var ps: Dictionary = Game.players_root.positions()
	for id in Net.players:
		if id != Net.me() and ps.has(id):
			l.append([str(Net.players[id].nom), "", func(): var a: Dictionary = Game.players_root.positions(); return Vector2(a[id].x, a[id].z) if a.has(id) else _centre])
	for f in B.miennes().filter(func(q): return B.distance(q) > 60.0).slice(0, 3): # celles que j'ai laissees quelque part
		l.append([f.nom, "patte", func(): return Vector2(B.pos(f).x, B.pos(f).z)])
	var cle := str(l.map(func(e): return e[0]))
	if cle == _boutons_cle:
		return
	_boutons_cle = cle
	W.vider(_boutons)
	for e in l:
		var b := W.btn(So.court(e[0], 17, 200, 600), func(): _aller(e[2].call()), e[1], "", 16)
		b.add_theme_constant_override("icon_max_width", 18)
		_boutons.add_child(b)
func _unhandled_key_input(e: InputEvent) -> void:
	if e.is_pressed() and e is InputEventKey:
		if e.keycode in [KEY_KP_ADD, KEY_PLUS, KEY_EQUAL]:
			_zoom(1.25, _milieu())
		elif e.keycode in [KEY_KP_SUBTRACT, KEY_MINUS]:
			_zoom(.8, _milieu())
		else:
			return
		_clavier = true
		_souris = Vector2.INF
		_sous()
		get_viewport().set_input_as_handled()

# ------------------------------------------------------------------ travail etale sur les images
func _process(dt: float) -> void:
	_suivre()
	if Game.player == null or _dessus == null:
		return
	_t += dt
	if not get_viewport().gui_get_focus_owner() is LineEdit:
		var d := Input.get_vector("gauche", "droite", "avancer", "reculer")
		if d != Vector2.ZERO:
			_arreter()
			_clavier = true
			_souris = Vector2.INF
			_centre += d * 900 * dt / _ech
			_bouger()
	var t0 := Time.get_ticks_usec()
	if _file:
		while _file and Time.get_ticks_usec() - t0 < 5000:
			_tuile(_file.pop_front())
		_vue.queue_redraw()
	elif _a_voir:
		while _a_voir and Time.get_ticks_usec() - t0 < 3000:
			var k: Vector2i = _a_voir.pop_back()
			for x in 3:
				for y in 3:
					var m := Vector2(k) * 64 + Vector2(x, y) * 21.3 + Vector2(10.7, 10.7)
					var id: int = Game.world.biome_at(m.x, m.y).id
					if not _ou.has(id):
						_ou[id] = m
						_trouve = true
	_tic -= dt
	if _tic <= 0: # les amis bougent pendant que la carte est ouverte
		_tic = .2
		_dessus.queue_redraw()
		_raccourcis()
		if _trouve:
			_trouve = false
			var o := _moi()
			for e in _bio.l:
				if e.d == "" and _ou.has(e.id):
					e.d = _metres(_ou[e.id].distance_to(o))
			_bio.queue_redraw()

# ------------------------------------------------------------------ dessin
func _dessine_couleur(b: Button, i: int) -> void:
	var o := b.size * .5
	if i == _coul:
		Peau.disque(b.get_canvas_item(), o, 15, So.ENCRE)
		Peau.disque(b.get_canvas_item(), o, 12.5, Color("#1b1e1c"))
	Peau.disque(b.get_canvas_item(), o, 9.5, Color(COULEURS[i]))
func _dessine(t: Control) -> void:
	var ci := t.get_canvas_item()
	var z := t.size
	t.texture_filter = TEXTURE_FILTER_NEAREST if _ech >= .22 else TEXTURE_FILTER_LINEAR_WITH_MIPMAPS # de pres, la carte montre ses propres voxels
	Peau.rect(ci, Rect2(Vector2.ZERO, z), INCONNU)
	var o := _monde(Vector2.ZERO)
	var pas := 64.0
	while pas * _ech < 90:
		pas *= 2
	var x := ceilf(o.x / pas) * pas
	while (x - o.x) * _ech < z.x:
		Peau.rect(ci, Rect2(roundf((x - o.x) * _ech), 0, 1, z.y), Color(So.ENCRE, .04))
		x += pas
	var y := ceilf(o.y / pas) * pas
	while (y - o.y) * _ech < z.y:
		Peau.rect(ci, Rect2(0, roundf((y - o.y) * _ech), z.x, 1), Color(So.ENCRE, .04))
		y += pas
	var a := Vector2i((o / 64.0).floor())
	var b := Vector2i((_monde(z) / 64.0).floor())
	_file.clear()
	var s := 64.0 * _ech
	var vu: Array[Vector2i] = []
	var large := b - a
	if (large.x + 1) * (large.y + 1) < hud.explore.size():
		for i in range(a.x, b.x + 1):
			for j in range(a.y, b.y + 1):
				if hud.explore.has(Vector2i(i, j)):
					vu.append(Vector2i(i, j))
	else:
		for k: Vector2i in hud.explore:
			if k.x >= a.x and k.y >= a.y and k.x <= b.x and k.y <= b.y:
				vu.append(k)
	for k in vu:
		var p := _px(Vector2(k) * 64.0).floor()
		var r := Rect2(p, _px(Vector2(k + Vector2i.ONE) * 64.0).floor() - p) # bords communs : aucune couture
		if tuiles.has(k):
			Peau.image(ci, tuiles[k], r, Color(.9, .9, .88))
		else:
			Peau.rect(ci, r, Color(So.ENCRE, .05))
			_file.append(k)
	var f := clampf(s * .3, 3, 26) # la terre connue se perd dans l'ombre
	for k in vu:
		var p := _px(Vector2(k) * 64.0).floor()
		var q := _px(Vector2(k + Vector2i.ONE) * 64.0).floor()
		for c in [[Vector2i.LEFT, p, Vector2(p.x, q.y), Vector2(f, 0)], [Vector2i.RIGHT, Vector2(q.x, p.y), q, Vector2(-f, 0)], [Vector2i.UP, p, Vector2(q.x, p.y), Vector2(0, f)], [Vector2i.DOWN, Vector2(p.x, q.y), q, Vector2(0, -f)]]:
			if not hud.explore.has(k + c[0]):
				var n := Color(.06, .066, .063, .8)
				RenderingServer.canvas_item_add_polygon(ci, PackedVector2Array([c[1], c[2], c[2] + c[3], c[1] + c[3]]), PackedColorArray([n, n, Color(n, 0), Color(n, 0)]))
	if _file.size() > 1:
		var m := Vector2i((_centre / 64.0).floor())
		_file.sort_custom(func(u, v): return (u - m).length_squared() < (v - m).length_squared())
func _tuile(k: Vector2i) -> void: ## comme l'originale, avec des versions reduites pour la vue de loin
	if tuiles.has(k):
		return
	var im := Image.create(T, T, false, Image.FORMAT_RGB8)
	var pas := 64.0 / T
	for y in T:
		for x in T:
			im.set_pixel(x, y, Game.world.map_color(k.x * 64 + (x + .5) * pas, k.y * 64 + (y + .5) * pas))
	im.generate_mipmaps()
	tuiles[k] = ImageTexture.create_from_image(im)
func _dessine_dessus(t: Control) -> void:
	var ci := t.get_canvas_item()
	var z := t.size
	for r in hud.reperes:
		var p := _px(Vector2(r.x, r.z))
		Peau.disque(ci, p, 10.5, Color(.06, .066, .063, .9))
		Peau.disque(ci, p, 7.5, Color(r.c))
	for q in hud.points():
		_point(ci, _px(q.p), q.ic, So.ENCRE, q.get("n", ""))
	for e in B.sur_carte(_px):
		_point(ci, e[0], "patte", So.DANGER if e[2] else So.DOUX, "")
		So.ecrit(ci, e[0] + Vector2(0, 17 + e[3]), e[1], 17, So.ENCRE, 1, 600, true)
	var ps: Dictionary = Game.players_root.positions()
	for id in Net.players:
		if id != Net.me() and ps.has(id):
			var p := _px(Vector2(ps[id].x, ps[id].z))
			Peau.disque(ci, p, 9.5, Color(.06, .066, .063, .9))
			Peau.disque(ci, p, 6.5, So.ENCRE)
			So.ecrit(ci, p + Vector2(0, 11), str(Net.players[id].nom), 17, So.ENCRE, 1, 600, true)
	var f := PackedVector2Array()
	for v in [Vector2(0, -15), Vector2(10, 11), Vector2(0, 5.5), Vector2(-10, 11)]:
		f.append(_px(_moi()) + v.rotated(-Game.player.yaw))
	Peau.tracer(ci, f, Color(.06, .066, .063, .9), 5.0)
	Peau.remplir(ci, f, So.ENCRE)
	if _clavier:
		var c := _milieu().round()
		for k in [[Rect2(-11, -1.5, 22, 3), Color(0, 0, 0, .6)], [Rect2(-1.5, -11, 3, 22), Color(0, 0, 0, .6)], [Rect2(-10, -.5, 20, 1), So.ENCRE], [Rect2(-.5, -10, 1, 20), So.ENCRE]]:
			Peau.rect(ci, Rect2(k[0].position + c, k[0].size), k[1])
	var l := 50.0 # echelle
	while l * _ech < 90:
		l *= 2
	var g := Vector2(64 - _vue.position.x, z.y - 36)
	Peau.rect(ci, Rect2(g - Vector2(1, 1), Vector2(l * _ech + 2, 5)), Color(0, 0, 0, .5))
	Peau.rect(ci, Rect2(g, Vector2(l * _ech, 3)), So.ENCRE)
	So.ecrit(ci, g + Vector2(0, -26), "%d m" % l if l < 1000 else W.dec(l / 1000.0) + " km", 17, So.ENCRE, 0, 600, true)
func _point(ci: RID, p: Vector2, ic: String, c: Color, n: String) -> void:
	Peau.disque(ci, p, 16, Color(.06, .066, .063, .9))
	So.picto(ci, ic, Rect2(p - Vector2(10, 10), Vector2(20, 20)), c)
	if n != "":
		So.ecrit(ci, p + Vector2(0, 17), n, 17, So.ENCRE, 1, 600, true)
