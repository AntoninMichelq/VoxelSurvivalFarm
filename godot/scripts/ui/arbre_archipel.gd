extends "res://scripts/ui/fenetre.gd"
## Arbre de competences de l'habillage Archipel : des iles reliees par des ponts autour du grand arbre ; le dressage a son propre archipel.
const A := preload("res://scripts/ui/archipel.gd")
const Competences := preload("res://scripts/ui/competences.gd")
## objet voxel pose sur chaque ile (images grises des iles verrouillees : ui_assets/archipel/gris)
const OBJET := {"s_robuste": "coeur", "s_endurant": "corde", "s_estomac": "viande_cuite", "s_peche": "canne", "s_froid": "manteau", "s_leger": "plume", "s_radeau": "radeau", "s_plongee": "masque_plongee", "s_course": "jambieres_cuir", "s_regen": "bandage", "s_plane": "cape_plumes", "s_alchimie": "elixir",
	"c_force": "gourdin_croc", "c_cuir": "plastron_cuir", "c_arc": "arc", "c_os": "plastron_os", "c_crit": "croc", "c_viseur": "fleche", "c_butin": "griffe", "c_brute": "epee_fer", "c_arba": "arbalete", "c_ecaille": "plastron_ecaille", "c_vampire": "viande_crue", "c_alpha": "coeur_alpha",
	"f_base": "houe_pierre", "f_cuisine": "cuisine", "f_epouv": "epouvantail", "f_compost": "composteur", "f_dodo": "nichoir", "f_eau": "puits", "f_vite": "graine_ble", "f_chef": "tarte", "f_arroseur": "arroseur", "f_marchand": "comptoir", "f_serre": "serre",
	"b_bois": "mur_bois", "b_recolte": "hache_pierre", "b_piege": "pieux", "b_metal": "fourneau", "b_pierre": "mur_pierre", "b_solide": "pioche_cuivre", "b_fer": "enclume", "b_renfort": "lingot_fer", "b_rapide": "etabli", "b_baliste": "baliste", "b_cristal": "cristal",
	"d_confiance": "baies", "d_dompteur": "bola", "d_sommeil": "fleche_sommeil", "d_meute": "sifflet", "d_selle": "selle", "d_crocs": "croc", "d_mer": "selle_mer", "d_grande": "selle_grande", "d_cuir": "cuir", "d_soin": "bandage", "d_vol": "selle_vol", "d_galop": "ration_verte"}
## branche -> cote (x, y) du moyeu
const COTES := {"ferme": Vector2(-1, -1), "survie": Vector2(1, -1), "chasse": Vector2(-1, 1), "artisanat": Vector2(1, 1)}
const MOYEUX := [Vector2(660, 468), Vector2(196, 468)] ## le grand arbre des quatre branches, puis celui du dressage
const RANGS := {"d_soin": [0, 2], "d_mer": [0, 3]} ## rangee, profondeur : aucun pont n'en croise un autre
static var choisi := ""
static var _dernier := ["s_robuste", "d_confiance"] ## par archipel
var _pg := -1 ## archipel montre
var _nav: Button
var _ponts: Control ## ponts et moyeu : redessines seulement quand un etat change
var _iles: Control
var _noms: Control
var _eclat: Control
var _haut: Control
var _corps: VBoxContainer
var _b: Button
var _n := {}
var _t := 0.0
var _eclats: Array = []
var _c := {} ## centre de chaque ile
var _ordre: Array = []
var _fond_t: Control
var _pas := {} ## branche -> ecart entre deux colonnes
var _anim := {} ## competence -> instant de l'apprentissage
func _regler() -> void:
	nom = "competences"
	plein_cadre = true
	sans_cadre = true
	voile = 0
	coin_onglets = Vector2(852, 36)
func _fond(t: Control) -> void:
	_fond_t = t
	A.ciel(t.get_canvas_item(), t.size, _t)
func _construire() -> void:
	for id in Data.skills:
		_c[id] = _place(id)
	_ponts = poser(W.toile(Vector2(1600, 900), _dessine), Rect2(0, 0, 1600, 900))
	_iles = poser(W.toile(Vector2(1600, 900), _dessine_iles), Rect2(0, 0, 1600, 900))
	_noms = poser(W.toile(Vector2(1600, 900), _dessine_noms), Rect2(0, 0, 1600, 900))
	_eclat = poser(W.toile(Vector2(1600, 900), _dessine_eclats), Rect2(0, 0, 1600, 900))
	_haut = poser(W.toile(Vector2(1600, 900), _planches), Rect2(0, 0, 1600, 900))
	_nav = poser(A.bouton(W.btn("Dressage", func(): _choisir(_dernier[1 - _pg])), 26), Rect2(1012, 846, 270, 44)) as Button
	_ordre = _par_hauteur()
	for id in _ordre:
		var b := Button.new()
		b.flat = true
		for e in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
			b.add_theme_stylebox_override(e, StyleBoxEmpty.new())
		b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		b.pressed.connect(_choisir.bind(id))
		b.focus_entered.connect(_choisir.bind(id))
		b.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed and e.double_click: _apprendre())
		poser(b, Rect2(_c[id] + Vector2(-52, -46), Vector2(104, 98)))
		_n[id] = b
	_corps = W.vb(5)
	poser(_corps, Rect2(1332, 288, 216, 400))
	_b = poser(A.bouton(W.btn("Débloquer", _apprendre), 30, "Rouge"), Rect2(1332, 690, 220, 56)) as Button
	poser(A.bouton(W.btn("Retour au jeu", fermer), 26), Rect2(1312, 802, 266, 54))
	_choisir(args.get("id", choisi if choisi != "" else "s_robuste"))
## Les competences partent du moyeu : la profondeur de l'arbre donne la distance, la colonne donne la rangee.
func _place(id: String) -> Vector2:
	var s: Dictionary = Data.skills[id]
	if s.b == "dressage": # trois rangees qui partent toutes vers la droite
		var c: Array = RANGS.get(id, s.pos)
		_pas[s.b] = 140.0
		return Vector2(424 + c[1] * 238, 236 + c[0] * 226 + 34 * (int(c[1]) % 2))
	var MOYEU: Vector2 = MOYEUX[0]
	var u: Vector2 = COTES[s.b]
	var prof := 0
	for e in Data.skills.values():
		if e.b == s.b:
			prof = maxi(prof, int(e.pos[1]))
	var pas := 402.0 / prof
	_pas[s.b] = pas
	var x: float = 180.0 + s.pos[1] * pas
	var rang := int(s.pos[0]) # la rangee du milieu file droit, les deux autres s'ecartent
	var y := 58.0 + (2 - rang if u.y < 0 else rang) * 112.0
	if u.y < 0: # la premiere colonne en haut
		y = 64.0 + (2 - rang) * 112.0
	y += [0.0, 30.0 * u.y][int(s.pos[1]) % 2] # en quinconce : les noms voisins ne se touchent pas
	return Vector2(MOYEU.x + u.x * x, MOYEU.y + u.y * y).round()
func premier_choix() -> Control:
	return _n[choisi]
func _page(id: String) -> int: return int(Data.skills[id].b == "dressage")
func _choisir(id: String) -> void:
	choisi = id
	_dernier[_page(id)] = id
	if _page(id) != _pg:
		_voyage(_page(id))
	_maj_detail()
func _voyage(pg: int) -> void: ## d'un archipel a l'autre
	var de := _pg
	_pg = pg
	_eclats.clear()
	for id in _n:
		_n[id].visible = _page(id) == pg
	_nav.text = "Autres branches" if pg else "Dressage"
	if de < 0:
		return
	for c in [_ponts, _iles, _noms]:
		c.position.x = 260.0 if pg else -260.0
		c.modulate.a = 0.0
		var tw := create_tween().set_parallel()
		tw.tween_property(c, "position:x", 0.0, .35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(c, "modulate:a", 1.0, .2)
func _etat(id: String) -> int: ## 2 acquis, 1 a debloquer, 0 verrouille
	var p := Game.player
	var s: Dictionary = Data.skills[id]
	if p.skills.get(id, 0) > 0:
		return 2
	return 1 if p.level >= int(s.lv) and s.req.all(func(x): return p.skills.get(x, 0) > 0) else 0
func _maj_detail() -> void:
	if _corps == null or Game.player == null:
		return
	var p := Game.player
	var s: Dictionary = Data.skills[choisi]
	var rg: int = p.skills.get(choisi, 0)
	W.vider(_corps)
	var tz := A.tient(s.n, 40, 216)
	var ti := W.para(s.n, 30)
	ti.add_theme_font_override("font", Peau.police(true))
	ti.add_theme_font_size_override("font_size", roundi(maxf(tz, 30)))
	ti.add_theme_constant_override("line_spacing", -6)
	_corps.add_child(ti)
	_lab("%s, rang %d sur %d" % [W.BRANCHES[s.b][0], rg, int(s.max)], 15)
	_corps.add_child(W.toile(Vector2(10, 2), Callable()))
	_lab(s.d, 17)
	for k in s.fx:
		if rg > 0:
			_lab("Maintenant : " + Competences._effet(k, s.fx[k] * rg), 15, "doux")
		if rg < int(s.max):
			_lab(("Au rang %d : " % (rg + 1) if s.max > 1 else "Gain : ") + Competences._effet(k, s.fx[k] * (rg + 1)), 15, "bien")
	var u := Data.recipes.filter(func(r): return r.skill == choisi)
	if u:
		_lab("Recettes", 22, "encre", true)
		var g := HFlowContainer.new()
		g.add_theme_constant_override("h_separation", 2)
		g.add_theme_constant_override("v_separation", 0)
		_corps.add_child(g)
		var z := 42.0 if u.size() <= 5 else 35.0
		for r in u:
			var t := W.toile(Vector2(z, z), func(c: Control): A.objet(c.get_canvas_item(), r.out, Rect2(0, 0, z, z)))
			t.mouse_filter = MOUSE_FILTER_STOP
			t.mouse_entered.connect(func(): bulle(t, W.infos(r.out)))
			t.mouse_exited.connect(func(): bulle_non(t))
			g.add_child(t)
	if rg < int(s.max):
		var l: Array = s.req.map(func(r): return [Data.skills[r].n, p.skills.get(r, 0) > 0, "acquis", "à acquérir"])
		if int(s.lv) > 1:
			l.append(["Niveau %d" % int(s.lv), p.level >= int(s.lv), "atteint", "bientôt"])
		if l:
			_lab("Il te faut", 24, "encre", true)
		for e in l:
			_corps.add_child(W.toile(Vector2(216, 28), func(t: Control):
				var ci := t.get_canvas_item(); A.cube_(ci, Rect2(0, 5, 22, 22), "vert" if e[1] else "rouge", 4)
				if e[1]: A.coche(ci, Vector2(4, 10))
				else: A.croix(ci, Vector2(5, 10), Color.WHITE)
				var w := A.ecrit(ci, Vector2(28, 6), e[0], 17, A.BRUN, 0, false)
				if w < 108: A.ecrit(ci, Vector2(216, 6), e[2] if e[1] else e[3], 16, A.BRUN if e[1] else Color("#b02a1c"), 2, false)))
	_b.text = "Rang maximum" if rg >= int(s.max) else "Débloquer" if rg == 0 else "Rang suivant"
	_b.disabled = not p.can_learn(choisi)
	for c in [_haut, _ponts, _noms]:
		c.queue_redraw()
func _lab(t: String, z: int, c := "encre", titre_ := false) -> void:
	var l := W.para(t, z, c)
	if titre_:
		l.add_theme_font_override("font", Peau.police(true))
	l.add_theme_font_size_override("font_size", maxi(17, z))
	_corps.add_child(l)
func _apprendre() -> void:
	if not Game.player.learn(choisi):
		Sfx.play("clic", -6, .6)
		return
	for i in 30:
		_eclats.append([_c[choisi], Vector2.from_angle(randf() * TAU) * randf_range(60, 240), randf_range(.5, 1.0), 4.0 * randi_range(1, 2)])
	_anim[choisi] = _t
	maj()
func maj() -> void:
	_maj_detail()
func _process(dt: float) -> void:
	super(dt)
	_t += dt
	for e in _eclats:
		e[0] += e[1] * dt
		e[1] *= 1 - 3 * dt
		e[1].y += 260 * dt
		e[2] -= dt
	_eclats = _eclats.filter(func(e): return e[2] > 0)
	_iles.queue_redraw()
	if _fond_t:
		_fond_t.queue_redraw()

# ------------------------------------------------------------------ dessin
func _pont(ci: RID, a: Vector2, b: Vector2, on: bool) -> void:
	var l := a.distance_to(b)
	var u := (b - a) / l
	var v := u.orthogonal() * (5.0 if absf(u.x) > absf(u.y) else 6.0)
	var o := func(t: float) -> Vector2: return a.lerp(b, t) + Vector2(0, sin(t * PI) * l * .06)
	if not on: # quelques pierres suspendues
		var n := int(l / 19)
		for j in range(1, n):
			var q: Vector2 = o.call(j / float(n))
			A._poly(ci, Color("#b4bdcc"), [q + Vector2(-6, 0), q + Vector2(0, -4), q + Vector2(6, 0), q + Vector2(0, 4)])
			A._poly(ci, Color("#7f8aa0"), [q + Vector2(-6, 0), q + Vector2(0, 4), q + Vector2(6, 0), q + Vector2(5, 4), q + Vector2(0, 8), q + Vector2(-5, 4)])
		return
	var n := int(l / 6)
	for j in n + 1:
		var q: Vector2 = o.call(j / float(n))
		Peau.ligne(ci, q - v + Vector2(0, 2), q + v + Vector2(0, 2), Color("#5d3d25"), 5.0)
		Peau.ligne(ci, q - v, q + v, Color("#c98a47") if j % 2 else Color("#a8743f"), 4.0)
	for c in [-1.0, 1.0]:
		var p := PackedVector2Array()
		for j in 13:
			p.append(o.call(j / 12.0) + v * c * 1.2 + Vector2(0, -8))
		for j in range(0, n + 1, 4):
			var q: Vector2 = o.call(j / float(n)) + v * c * 1.2
			Peau.ligne(ci, q, q + Vector2(0, -9), Color("#6b4a2c"), 2.5)
		RenderingServer.canvas_item_add_polyline(ci, p, PackedColorArray([Color("#f1dcae")]), 2.4, true)
func _dessine(t: Control) -> void:
	var ci := t.get_canvas_item()
	var p := Game.player
	if p == null:
		return
	var moyeu: Vector2 = MOYEUX[_pg]
	for id in Data.skills:
		var s: Dictionary = Data.skills[id]
		if s.req.is_empty() and _page(id) == _pg:
			var c: Vector2 = _c[id]
			var d := c - moyeu
			_pont(ci, moyeu + Vector2(signf(d.x) * 62, clampf(d.y * .16, -26, 34)), c, _etat(id) > 0)
	for id in _ordre:
		for r in Data.skills[id].req if _page(id) == _pg else []:
			_pont(ci, _c[r], _c[id], _etat(id) > 0)
	Peau.image(ci, A.tx("ile_moyeu"), Rect2(moyeu - Vector2(120, 222), Vector2(240, 320)))
func _par_hauteur() -> Array: ## du fond vers l'avant
	var l := Data.skills.keys()
	l.sort_custom(func(a, b): return _c[a].y < _c[b].y)
	return l
func _dessine_iles(t: Control) -> void:
	if Game.player == null:
		return
	for id in _ordre:
		if _page(id) == _pg: _ile(t.get_canvas_item(), id, Game.player)
func _dessine_noms(t: Control) -> void:
	if Game.player == null:
		return
	for id in _ordre:
		if _page(id) == _pg: _etiquette(t.get_canvas_item(), id, Game.player)
func _dessine_eclats(t: Control) -> void:
	var ci := t.get_canvas_item()
	for e in _eclats:
		Peau.rect(ci, Rect2(e[0] - Vector2(e[3], e[3]) * .5, Vector2(e[3], e[3])), Color(A.JAUNE, minf(1, e[2] * 2)))
func _ile(ci: RID, id: String, p: Node) -> void:
	var s: Dictionary = Data.skills[id]
	var e := _etat(id)
	var c: Vector2 = _c[id] + Vector2(0, sin(_t * .9 + _c[id].x) * 1.5)
	var sur: bool = _n.has(id) and _n[id].is_hovered()
	if _anim.has(id):
		c.y -= 22 * maxf(0, sin(minf(1, (_t - _anim[id]) * 2) * PI))
	var t := "ile_verrou" if e == 0 else "ile_%s_%s" % [s.b, "acquis" if e == 2 and not p.can_learn(id) else "dispo"]
	var m := Color(1.12, 1.12, 1.12) if sur or id == choisi else Color.WHITE
	Peau.image(ci, A.tx(t), Rect2(c - Vector2(70, 34), Vector2(140, 98.7)), m)
	var o: String = OBJET.get(id, "")
	var gris: Texture2D = A.fine("res://ui_assets/archipel/gris/%s.png" % o) if e == 0 else null
	var z := 58.0
	A._poly(ci, Color(0, 0, 0, .16), [c + Vector2(-20, 0), c + Vector2(4, -11), c + Vector2(28, 0), c + Vector2(4, 11)])
	var q0 := Rect2(c - Vector2(z * .5, z * .80), Vector2(z, z))
	if gris: Peau.image(ci, gris, q0, m)
	elif o == "coeur": Peau.image(ci, A.tx("jauge_vie"), q0, m)
	else: A.objet(ci, o, q0, .55 if e == 0 else 1.0)
	if id == choisi: # la fleche rouge
		var f := (c + Vector2(-12, -78 + 4 * sin(_t * 4))).round()
		for q in [[7, 0, 11, 14], [0, 14, 25, 4], [4, 18, 17, 4], [8, 22, 9, 4], [11, 26, 3, 3]]:
			Peau.rect(ci, Rect2(f + Vector2(q[0] + 3, q[1] - 2), Vector2(q[2], q[3])), Color("#8f2419"))
		for q in [[7, 0, 11, 14], [0, 14, 25, 4], [4, 18, 17, 4], [8, 22, 9, 4], [11, 26, 3, 3]]:
			Peau.rect(ci, Rect2(f + Vector2(q[0], q[1]), Vector2(q[2], q[3])), Color("#c93a2b"))
func _etiquette(ci: RID, id: String, p: Node) -> void:
	var s: Dictionary = Data.skills[id]
	var e := _etat(id)
	var rg: int = p.skills.get(id, 0)
	var ti: String = s.n + (" %d/%d" % [rg, int(s.max)] if s.max > 1 and rg > 0 else "")
	var z := A.tient(ti, 17, 2 * absf(_pas[s.b]) - 62)
	var w := A.larg(ti, z) + 32
	var r := Rect2((_c[id] + Vector2(-w * .5, 34)).round(), Vector2(w, 23))
	var c := Color.WHITE
	if e == 0:
		A.ardoise(ci, r)
		A.cadenas(ci, r.position + Vector2(8, 4))
		c = A.BRUN
	elif id == choisi:
		A.planche(ci, r, "rouge", 6)
		if rg >= int(s.max):
			A.coche(ci, r.position + Vector2(7, 6))
		else:
			A.plus(ci, r.position + Vector2(6, 4), A.JAUNE)
	elif e == 2 and rg >= int(s.max) or e == 2 and not p.can_learn(id):
		A.planche(ci, r, "vert", 6)
		A.coche(ci, r.position + Vector2(7, 6))
	else:
		A.planche(ci, r, "jaune", 6)
		A.plus(ci, r.position + Vector2(6, 4), Color("#c93a2b"))
		c = A.BRUN
	A.ecrit(ci, r.position + Vector2(26, 3 + (17 - z) * .5), ti, z, c)
func _planches(t: Control) -> void:
	var ci := t.get_canvas_item()
	var p := Game.player
	A.panneau(ci, Rect2(24, 28, 470, 54), true)
	A.ecrit(ci, Vector2(44, 43), "Arbre de progression", 25)
	A.ecrit(ci, Vector2(268, 44), "Niveau %d" % p.level, 23, A.JAUNE)
	A.ecrit(ci, Vector2(484, 47), "%d / %d" % [p.xp, p.xp_need()], 17, A.CREME, 2, false)
	A.planche(ci, Rect2(520, 26, 246, 56), "jaune", 12)
	A.ecrit(ci, Vector2(536, 32), "%d point%s" % [p.points, "s" if p.points > 1 else ""], 30, A.BRUN)
	A.ecrit(ci, Vector2(536, 60), "à dépenser", 15, A.BRUN, 0, false)
	for j in mini(3, p.points):
		A.cube_(ci, Rect2(652 + j * 34, 44, 24, 24), "orange", 8)
	for b in (COTES if _pg == 0 else {"dressage": Vector2.ZERO}): # l'ecriteau de chaque branche, pres du moyeu
		var n := 0
		var tot := 0
		for id in Data.skills:
			if Data.skills[id].b == b:
				tot += 1
				n += int(p.skills.get(id, 0) > 0)
		var u: Vector2 = COTES.get(b, Vector2.ZERO)
		var r := Rect2(MOYEUX[0].x + (-116 if u.x < 0 else 6), 112 if u.y < 0 else 752, 110, 50) if _pg == 0 else Rect2(MOYEUX[1].x - 62, 176, 124, 50)
		A.planche(ci, r, "brun", 9)
		A.ecrit(ci, Vector2(r.get_center().x, r.position.y + 4), W.BRANCHES[b][0], 25, Color.WHITE, 1)
		A.ecrit(ci, Vector2(r.get_center().x, r.position.y + 29), "%d sur %d" % [n, tot], 15, A.CREME, 1, false)
	var x := 474.0 # legende
	for e in [["vert", "Acquis"], ["jaune", "À débloquer"], ["gris", "Verrouillé"]]:
		A.cube_(ci, Rect2(x, 850, 26, 26), e[0], 6)
		match e[0]:
			"vert":
				A.coche(ci, Vector2(x + 6, 857))
			"jaune":
				A.plus(ci, Vector2(x + 5, 855), Color("#c93a2b"))
			_:
				A.cadenas(ci, Vector2(x + 8, 856))
		x += 42 + A.ecrit(ci, Vector2(x + 38, 853), e[1], 21, A.BRUN) + 26
	# volet de la competence choisie
	A.panneau(ci, Rect2(1312, 120, 256, 646))
	var s: Dictionary = Data.skills[choisi]
	var r := Rect2(1332, 144, 216, 132)
	Peau.rect(ci, r, Color("#7a4520"))
	Peau.remplir(ci, PackedVector2Array([r.position + Vector2(4, 4), Vector2(r.end.x, r.position.y + 4), r.end, Vector2(r.position.x + 4, r.end.y)]), Color("#3f9fdc"), "", Color("#a9dbf2"))
	var e := _etat(choisi)
	var im := A.tx("ile_verrou" if e == 0 else "ile_%s_%s" % [s.b, "acquis" if e == 2 and not p.can_learn(choisi) else "dispo"])
	var k := im.get_size().x / 208.0
	RenderingServer.canvas_item_add_texture_rect_region(ci, Rect2(1336, 172, 212, 104), im.get_rid(), Rect2(0, 0, 208 * k * 1.0, 102 * k))
	var o: String = OBJET.get(choisi, "")
	if o == "coeur": Peau.image(ci, A.tx("jauge_vie"), Rect2(1390, 142, 102, 102))
	else: A.objet(ci, o, Rect2(1390, 142, 102, 102))
	if int(s.cost) > 0 and p.skills.get(choisi, 0) < int(s.max):
		A.cube_(ci, Rect2(1332, 664, 18, 18), "orange", 5)
		var q := int(s.cost) - int(p.points)
		var ph := "Coûte %d point%s sur %d" % [int(s.cost), "s" if s.cost > 1 else "", p.points] if q <= 0 else "Coûte %d point%s" % [int(s.cost), "s" if s.cost > 1 else ""] if e == 0 else "Il te manque %d point%s" % [q, "s" if q > 1 else ""]
		A.ecrit(ci, Vector2(1364, 663), ph, 17, A.BRUN if q <= 0 or e == 0 else Color("#b02a1c"), 0, false)
