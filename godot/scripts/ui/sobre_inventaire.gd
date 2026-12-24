extends "res://scripts/ui/sobre_sac.gd"
## Sac et fabrication de l'habillage Sobre, d'apres la maquette inventaire.jpg. args.st : poste ouvert.
const Commun := preload("res://scripts/ui/inventaire.gd")
const EQUIP := [["casque", "Tête"], ["plastron", "Torse"], ["jambieres", "Jambes"], ["cape", "Dos"]]
const CATS := [["", "Tout"], ["outil", "Outils"], ["arme", "Armes"], ["armure", "Tenues"], ["repas", "Repas"], ["mat", "Matières"]]
const POSTES := [["*", "Tous les postes"], ["", "À la main"], ["feu", "Feu de camp"], ["etabli", "Établi"], ["fourneau", "Fourneau"], ["forge", "Forge"], ["cuisine", "Cuisine"]]
const CHEZ := {"feu": "au feu de camp", "etabli": "à l'établi", "fourneau": "au fourneau", "forge": "à la forge", "cuisine": "à la cuisine"}
const PRES := {"feu": "d'un feu de camp", "etabli": "d'un établi", "fourneau": "d'un fourneau", "forge": "d'une forge", "cuisine": "d'une cuisine"}
const MINI := 6 ## la liste courte montre au moins ces recettes
const X := 1048.0
const L := 488.0
static var tout_voir := false
static var cat := ""
static var poste := "*"
static var choisi := -1
var st := "" ## poste ouvert, tant que la liste lui est reservee
var tout := false
var _cherche := ""
var _ordre: Array = [] ## recettes montrees ; l'ordre ne bouge pas tant qu'on ne change pas de filtre
var _montre: Array = [] ## recettes dont les rangees existent
var _rang := {}
var _etats := {}
var _stock := {}
var _postes: Array = []
var _liste: VBoxContainer
var _tout_b: Button
var _filtres: Control
var _poste_b: Button
var _menu: PanelContainer
var _champ: LineEdit
var _agit: Button
var _divise: Button
var _jette: Button
var _fab: Button
var _fabs: Button
var _file: Array[Control] = []
var _t := 0.0
func _regler() -> void:
	nom = "inventaire"
	titre = "Sac"
	plein_cadre = true
func _construire() -> void:
	st = args.get("st", "")
	tout = tout_voir and st == ""
	if st != "":
		choisi = -1
	_toile_textes()
	for k in 4:
		une_case(EQUIP[k][0], Rect2(64, 168 + k * 80, 64, 64))
	sac(356)
	var n := So.larg("36 cases sur 36", 19)
	lien("Trier", func(): Game.player.inv.sort(), 980 - n - 28, 124)
	_agit = bouton("", _agir, Rect2(356, 788, 304, 48), "Fort")
	_divise = bouton("Diviser", func(): Game.player.inv.split(_vu_ref), Rect2(676, 788, 144, 48))
	_jette = bouton("Jeter", func(): Game.player.drop(_vu_ref), Rect2(836, 788, 144, 48))
	_jette.set_drag_forwarding(Callable(), func(_p, d): return d is Dictionary and d.get("src", "") == "inv", func(_p, d): Game.player.drop(d.ref))
	for k in 4:
		var c := EnCours.new()
		c.fen = self
		c.k = k
		_file.append(poser(c, Rect2(64 + k * 56, 784, 52, 52)))
	# fabriquer
	_tout_b = lien("Tout voir", _basculer, 1536, 124)
	_construire_filtres()
	_liste = liste(Rect2(X, 168, L, 414))
	_fab = bouton("Fabriquer", func(): _fabriquer(5 if Input.is_key_pressed(KEY_SHIFT) else 1), Rect2(X, 788, 328, 48), "Fort")
	_fab.mouse_entered.connect(func(): if choisi >= 0 and Game.player.known(Data.recipes[choisi]): bulle(_fab, [["Prêt en %s" % W.duree(Game.player.craft_time(choisi)), 18, "encre"], ["Avec Maj : cinq d'un coup", 17, "doux"]]))
	_fab.mouse_exited.connect(func(): bulle_non(_fab))
	_fabs = bouton("", func(): _fabriquer(_max(choisi)), Rect2(X + 344, 788, 144, 48))
	_liste_menu()
	choisir("inv", Game.player.slot)
	if _vu_src == "":
		for i in 36:
			if _vu_src == "":
				choisir("inv", i)
	_volet()

# ------------------------------------------------------------------ filtres de la liste entiere
func _construire_filtres() -> void:
	_filtres = poser(Control.new(), Rect2(X, 160, L, 80))
	_filtres.mouse_filter = MOUSE_FILTER_IGNORE
	_champ = W.champ("", "Chercher", func(t): _cherche = W.sans_accent(t).strip_edges(); _refaire(true), 288)
	_champ.clear_button_enabled = true
	_filtres.add_child(_champ)
	_champ.size = Vector2(288, 40)
	_poste_b = W.btn("", func(): _menu.visible = not _menu.visible)
	_poste_b.add_theme_font_override("font", So.police())
	_filtres.add_child(_poste_b)
	_poste_b.position = Vector2(300, 0)
	_poste_b.size = Vector2(188, 40)
	var g := ButtonGroup.new()
	var x := 0.0
	for k in CATS:
		var b := W.btn(k[1], func(): cat = k[0]; _refaire(true), "", "Onglet")
		b.add_theme_font_size_override("font_size", 19)
		b.toggle_mode = true
		b.button_group = g
		b.button_pressed = cat == k[0]
		var w: float = So.larg(k[1], 19)
		_filtres.add_child(b)
		b.position = Vector2(x, 45)
		b.size = Vector2(w, 33)
		x += w + 26
func _liste_menu() -> void:
	_menu = PanelContainer.new()
	_menu.add_theme_stylebox_override("panel", So.plat(Color(So.PETITE, .98), So.COIN, 0, So.ENCRE, Vector4(8, 8, 8, 8)))
	_menu.z_index = 20
	_menu.visible = false
	var v := W.vb(2)
	_menu.add_child(v)
	for k in POSTES:
		var b := W.btn(k[1], func(): poste = k[0]; _menu.hide(); _refaire(true); _poste_b.grab_focus(not _poste_b.has_focus(true)), "", "Ligne")
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		v.add_child(b)
	poser(_menu, Rect2(X + 260, 206, 228, 10))
	_menu.visibility_changed.connect(func():
		if not _menu.is_visible_in_tree():
			return
		for k in POSTES.size():
			var la: bool = POSTES[k][0] == poste
			v.get_child(k).add_theme_font_override("font", So.police(600 if la else 500))
			v.get_child(k).add_theme_color_override("font_color", So.ENCRE if la else So.DOUX)
			if la:
				v.get_child(k).grab_focus(not _poste_b.has_focus(true)))
func _input(e: InputEvent) -> void:
	if _menu == null or not _menu.visible or not e.is_pressed():
		return
	if e.is_action_pressed("pause"):
		_menu.hide()
		_poste_b.grab_focus()
		get_viewport().set_input_as_handled()
	elif e is InputEventMouseButton and not _menu.get_global_rect().has_point(e.position) and not _poste_b.get_global_rect().has_point(e.position):
		_menu.hide()
func _basculer() -> void:
	tout = not tout
	if st != "": # depuis un poste : « Tout voir » montre vraiment tout
		st = ""
		tout = true
		cat = ""
		poste = "*"
		(_filtres.get_child(2) as Button).button_pressed = true
	tout_voir = tout
	_volet()
func _volet() -> void:
	_filtres.visible = tout
	nommer(_tout_b, "Réduire" if tout else "Tout voir")
	var s: Control = _liste.get_meta("defile")
	s.position.y = 242 if tout else 164
	s.custom_minimum_size.y = 352 if tout else 422
	s.size.y = s.custom_minimum_size.y
	_refaire(true)

# ------------------------------------------------------------------ recettes
## Ce qui manque et ce qui est pret, calcule une fois pour toutes les rangees.
func _compter() -> void:
	var p := Game.player
	_stock.clear()
	for s in p.inv.slots:
		if s != null:
			_stock[s.id] = _stock.get(s.id, 0) + int(s.n)
	for i in Data.recipes.size():
		var r: Dictionary = Data.recipes[i]
		var part := 0.0
		for m in r["in"]:
			part += minf(1, float(_stock.get(m, 0)) / float(r["in"][m]))
		part /= r["in"].size()
		var su: bool = p.known(r)
		var la: bool = r.st == "" or r.st in p.stations()
		_etats[i] = {"su": su, "la": la, "part": part, "rang": 4 if not su else 3 if part < .5 else 2 if part < 1 else 0 if la else 1}
func _garde(i: int) -> bool:
	var r: Dictionary = Data.recipes[i]
	if Data.items[r.out].k == "build": # les constructions passent par le menu Construire
		return false
	if tout:
		return (poste == "*" or r.st == poste) and (cat == "" or Commun.categorie(r.out) == cat) and (_cherche == "" or W.sans_accent(Data.item_name(r.out)).contains(_cherche) or r.st != "" and W.sans_accent(W.POSTES[r.st]).contains(_cherche))
	if st != "":
		return r.st == st or st == "cuisine" and r.st == "feu"
	var e: Dictionary = _etats[i]
	return e.su and (e.part >= 1 or e.la and e.part >= .5)
func _avant(a: int, b: int) -> bool:
	var x: Dictionary = _etats[a]
	var y: Dictionary = _etats[b]
	return x.rang < y.rang if x.rang != y.rang else x.part > y.part if x.rang < 4 and x.part != y.part else a < b
func _refaire(trier: bool) -> void:
	_compter()
	var l: Array = range(Data.recipes.size()).filter(_garde)
	l.sort_custom(_avant)
	if not tout and st == "" and l.size() < MINI: # sac presque vide : les premieres choses a fabriquer
		var plus: Array = range(Data.recipes.size()).filter(func(i): return not i in l and _etats[i].su and _etats[i].la and Data.items[Data.recipes[i].out].k != "build")
		plus.sort_custom(_avant)
		l.append_array(plus.slice(0, MINI - l.size()))
	if trier:
		_ordre = l
	else:
		_ordre = _ordre.filter(func(i): return i in l or not tout)
		_ordre.append_array(l.filter(func(i): return not i in _ordre))
	if not choisi in _ordre:
		choisi = _ordre[0] if _ordre else -1
	_poste_b.text = POSTES[POSTES.find_custom(func(q): return q[0] == poste)][1]
	if _montre != _ordre:
		_rangees()
	if trier:
		_liste.get_meta("defile").scroll_vertical = 0
	for i in _rang:
		_rang[i].get_child(0).queue_redraw()
	_maj_recette()
func _rangees() -> void:
	var foc := get_viewport().gui_get_focus_owner()
	var tenue := -1
	for i in _rang:
		if _rang[i] == foc:
			tenue = i
	_montre = _ordre.duplicate()
	W.vider(_liste)
	_rang.clear()
	for i in _ordre:
		var b := rangee(_liste, _peindre.bind(i), _choisir.bind(i))
		_rang[i] = b
		b.gui_input.connect(_touche_rangee.bind(i))
		b.mouse_entered.connect(func(): if i != choisi: bulle(b, _ingredients(i)))
		b.mouse_exited.connect(func(): bulle_non(b))
	if tenue >= 0:
		(_rang[tenue] if _rang.has(tenue) else premier_choix()).grab_focus()
func _touche_rangee(e: InputEvent, i: int) -> void:
	if entree(e) or e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and e.double_click:
		_choisir(i)
		_principal()
		_rang[i].accept_event()
	elif e is InputEventKey and e.is_action_pressed("ui_right"):
		_fab.grab_focus()
		_rang[i].accept_event()
func _ingredients(i: int) -> Array: ## info-bulle d'une recette : le nom de chaque ingredient
	var r: Dictionary = Data.recipes[i]
	var l := [[Data.item_name(r.out), 20, "encre"]]
	for m in r["in"]:
		l.append(["%d × %s, tu en as %d" % [int(r["in"][m]), Data.item_name(m), _stock.get(m, 0)], 17, "encre" if _stock.get(m, 0) >= r["in"][m] else "mal"])
	return l
func _choisir(i: int) -> void:
	choisi = i
	if _de == _rang.get(i):
		bulle_non(_de)
	for k in _rang:
		_rang[k].get_child(0).queue_redraw()
	_maj_recette()
func _peindre(t: Control, i: int) -> void:
	var ci := t.get_canvas_item()
	var r: Dictionary = Data.recipes[i]
	var e: Dictionary = _etats[i]
	if i == choisi:
		So.pave(ci, Rect2(Vector2.ZERO, t.size), So.CHOISI)
	So.image(ci, r.out, Rect2(8, 6, 52, 52), 1.0 if e.su else .4)
	var ing: Array = r["in"].keys()
	var pas := 74.0 if ing.size() < 4 else 60.0
	var z := 34.0 if ing.size() < 4 else 28.0
	var x := t.size.x - 12
	for k in range(ing.size() - 1, -1, -1):
		var q := int(r["in"][ing[k]])
		x -= 28
		So.ecrit(ci, Vector2(x, 20), str(q), 19, So.DANGER if _stock.get(ing[k], 0) < q else So.ENCRE)
		x -= z + 2
		So.image(ci, ing[k], Rect2(x, 32 - z * .5, z, z), 1.0 if e.su else .5)
		x -= pas - z - 30
	var bas := "" # une seconde ligne seulement quand quelque chose empeche
	if not e.su:
		bas = "Compétence %s" % Data.skills[r.skill].n
	elif not e.la:
		bas = "Demande %s" % PRES[r.st].trim_prefix("d'")
	var w := x - 76
	So.ecrit(ci, Vector2(76, 20 if bas == "" else 9), So.court(Data.item_name(r.out), 20, w, 600), 20, So.ENCRE if e.su else So.DOUX, 0, 600)
	if bas != "":
		So.ecrit(ci, Vector2(76, 34), So.court(bas, 17, w), 17, So.DANGER if e.su else So.DOUX)
	var f: Array = Game.player.craft_queue
	if f and f[0].i == i:
		_avancee(ci, Rect2(10, 58, 48, 3), f[0])
static func _avancee(ci: RID, r: Rect2, q: Dictionary) -> void:
	Peau.rect(ci, r, Color(So.ENCRE, .22))
	Peau.rect(ci, Rect2(r.position, Vector2(r.size.x * clampf(1.0 - q.t / maxf(.01, q.total), 0, 1), r.size.y)), So.ENCRE)
func _max(i: int) -> int: ## combien de fois la recette, file comprise
	if i < 0:
		return 0
	var n: int = 40 - Game.player.craft_queue.size()
	for m in Data.recipes[i]["in"]:
		n = mini(n, Game.player.inv.count(m) / int(Data.recipes[i]["in"][m]))
	return maxi(0, n)
func _maj_recette() -> void:
	var p := Game.player
	var su: bool = choisi >= 0 and p.known(Data.recipes[choisi])
	_fab.visible = choisi >= 0
	_fab.text = "Fabriquer" if su or choisi < 0 else "Voir la compétence"
	_fab.disabled = su and p.craft_why(choisi) != ""
	var n := _max(choisi) if su and not _fab.disabled else 0
	_fabs.visible = n > 1
	_fabs.text = "Les %d" % (n * int(Data.recipes[choisi].q)) if n > 1 else ""
	_fab.custom_minimum_size.x = 328 if n > 1 else L
	_fab.size.x = _fab.custom_minimum_size.x
	if n <= 1 and _fabs.has_focus():
		_fab.grab_focus(not _fabs.has_focus(true))
	_dessin.queue_redraw()
func _principal() -> void: ## action de la rangee : fabriquer, ou aller voir la competence
	if choisi < 0:
		return
	if Game.player.known(Data.recipes[choisi]):
		_fabriquer(1)
	elif hud:
		hud.ouvrir("competences", {"id": Data.recipes[choisi].skill})
func _fabriquer(n: int) -> void:
	if choisi < 0:
		return
	if not Game.player.known(Data.recipes[choisi]):
		_principal()
		return
	n = clampi(n, 1, maxi(1, _max(choisi)))
	if Game.player.craft(choisi, n):
		_refaire(false)

# ------------------------------------------------------------------ objet choisi
func maj_fiche() -> void:
	if _agit == null:
		return
	var p := Game.player
	for b in [_agit, _divise, _jette]:
		b.visible = _vu_s != null
	if _vu_s != null:
		var it: Dictionary = Data.items[_vu_s.id]
		var porte: bool = _vu_ref is String
		_agit.text = "Retirer" if porte else {"food": "Manger", "drink": "Boire", "heal": "Se soigner", "armor": "Équiper", "build": "Poser", "tool": "Prendre en main", "seed": "Prendre en main"}.get(it.k, "Mettre en raccourci" if _vu_ref >= 9 else "Ranger dans le sac")
		_agit.disabled = empeche(_vu_ref, _vu_s) != "" or not it.k in ["food", "drink", "heal", "armor", "build", "tool", "seed"] and not _libre(_vu_ref)
		_divise.disabled = porte or _vu_s.n < 2 or p.inv.slots.find(null) < 0
	_dessin.queue_redraw()
func _libre(ref: Variant) -> bool: ## une place pour passer du sac aux raccourcis, ou l'inverse
	var s = Game.player.inv.at(ref)
	for i in range(0, 9) if ref >= 9 else range(9, 36):
		var o = Game.player.inv.at(i)
		if o == null or s != null and o.id == s.id and o.n < Game.player.inv.stack(s.id) and Game.player.inv.mergeable(s, o):
			return true
	return false
func _agir() -> void:
	var p := Game.player
	var s = p.inv.at(_vu_ref) if _vu_src != "" else null
	if s == null:
		return
	match Data.items[s.id].k:
		"food", "drink", "heal", "armor":
			p.use(_vu_ref)
		"tool", "seed", "build": # dans la main, et on retourne au jeu
			var k: int = _vu_ref
			if k >= 9:
				k = p.inv.slots.find(null)
				k = k if k >= 0 and k < 9 else p.slot
				p.inv.move(_vu_ref, k)
			p.select(k)
			if hud:
				hud.fermer()
		_:
			for c in _cases:
				if est_vu(c.src, c.ref):
					rapide(c)
					break

# ------------------------------------------------------------------ rafraichissement
func maj() -> void:
	suivre_choix()
	maj_cases()
	_refaire(false)
func _process(dt: float) -> void:
	super(dt)
	var p := Game.player
	if p == null:
		return
	_t -= dt
	if _t <= 0:
		_t = .25
		if p.stations() != _postes:
			_postes = p.stations().duplicate()
			_refaire(false)
		maj_fiche() # la faim et la soif avancent
	var g := groupes()
	for c in _file:
		c.visible = c.k < g.size()
		c.queue_redraw()
	if g and _rang.has(p.craft_queue[0].i):
		_rang[p.craft_queue[0].i].get_child(0).queue_redraw()
func groupes() -> Array: ## fabrications identiques qui se suivent : [recette, nombre, rang de la derniere]
	var l := []
	var q: Array = Game.player.craft_queue
	for k in q.size():
		if l and l[-1][0] == q[k].i:
			l[-1][1] += 1
			l[-1][2] = k
		else:
			l.append([q[k].i, 1, k])
	return l
class EnCours extends Control: ## une fabrication de la file ; la prendre l'annule
	var fen: Control
	var k := 0
	var _s := false
	func _ready() -> void:
		focus_mode = FOCUS_ALL
		visible = false
		mouse_default_cursor_shape = CURSOR_POINTING_HAND
		mouse_entered.connect(func(): _s = true; _dire())
		mouse_exited.connect(func(): _s = false; fen.bulle_non(self))
		focus_entered.connect(func(): if has_focus(true): _dire())
		focus_exited.connect(func(): fen.bulle_non(self))
		visibility_changed.connect(func(): if not visible: _s = false; fen.bulle_non(self))
	func _dire() -> void:
		var g: Array = fen.groupes()
		if k < g.size():
			fen.bulle(self, [[Data.item_name(Data.recipes[g[k][0]].out), 18, "encre"], ["Annuler rend les ingrédients", 17, "doux"]])
	func _draw() -> void:
		var g: Array = fen.groupes()
		if k >= g.size():
			return
		var ci := get_canvas_item()
		var r := Rect2(Vector2.ZERO, size)
		var vise := _s or has_focus(true)
		if k == 3 and g.size() > 4 and not vise:
			So.case_(ci, r, null)
			So.ecrit(ci, Vector2(26, 15), "+%d" % (g.size() - 3), 18, So.DOUX, 1, 600)
			return
		var d: Dictionary = Data.recipes[g[k][0]]
		So.case_(ci, r, {"id": d.out, "n": g[k][1] * int(d.q)}, 1 if vise else 0)
		if vise:
			So.pave(ci, r, Color(So.SOMBRE, .7))
			So.picto(ci, "croix", r.grow(-15))
		if k == 0:
			fen._avancee(ci, Rect2(6, 47, 40, 3), Game.player.craft_queue[0])
		if has_focus(true):
			Peau.boite(ci, r, "focus")
	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT or fen.entree(e):
			var g: Array = fen.groupes()
			if k < g.size():
				Sfx.play("clic", -6)
				Game.player.cancel_craft(g[k][2])
			accept_event()

# ------------------------------------------------------------------ textes
func _textes(t: Control) -> void:
	var ci := t.get_canvas_item()
	var p := Game.player
	So.ecrit(ci, Vector2(64, 120), "Équipement", 24, So.ENCRE, 0, 600)
	for k in 4:
		var s = p.inv.equip[EQUIP[k][0]]
		var n: String = Data.item_name(s.id) if s != null else "Rien"
		So.ecrit(ci, Vector2(144, 176 + k * 80), EQUIP[k][1], 17, So.DOUX)
		So.ecrit(ci, Vector2(144, 198 + k * 80), So.court(n, 19, 200, 600 if s != null else 500), 19, So.ENCRE if s != null else So.DOUX, 0, 600 if s != null else 500)
	var y := 524.0
	for e in _chiffres(p):
		So.ecrit(ci, Vector2(64, y), e[0], 19, So.DOUX)
		So.ecrit(ci, Vector2(284, y), e[1], 19, So.DANGER if e.size() > 2 else So.ENCRE, 2, 600)
		So.trait_h(ci, Vector2(64, y + 32), 220)
		y += 42
	var f: Array = p.craft_queue
	if f:
		var reste := 0.0
		for q in f:
			reste += q.t
		So.ecrit(ci, Vector2(64, 754), "En cours", 18, So.DOUX)
		So.ecrit(ci, Vector2(284, 754), W.duree(reste), 18, So.DOUX, 2)
	texte_sac(ci, 356, "Sac")
	So.trait_h(ci, Vector2(356, 524), 624)
	if _vu_s != null:
		fiche(ci, 356, _vu_s)
		So.ecrit(ci, Vector2(356, 744), empeche(_vu_ref, _vu_s), 19, So.DOUX)
	else:
		So.ecrit(ci, Vector2(356, 560), "Ton sac est vide. Ce que tu ramasses arrive ici." if p.inv.slots.count(null) == 36 else "Choisis un objet.", 19, So.DOUX)
	So.trait_v(ci, Vector2(1014, 124), 712)
	So.ecrit(ci, Vector2(X, 120), "Fabriquer" + (" " + CHEZ[st] if CHEZ.has(st) else ""), 24, So.ENCRE, 0, 600)
	if choisi < 0:
		So.ecrit(ci, Vector2(X, 280 if tout else 180), "Aucune recette ne correspond.", 19, So.DOUX)
		return
	var r: Dictionary = Data.recipes[choisi]
	So.ecrit(ci, Vector2(X, 612), Data.item_name(r.out) + (" ×%d" % int(r.q) if r.q > 1 else ""), 24, So.ENCRE, 0, 600)
	var etat := _etat()
	var bas := para(ci, Vector2(X, 744), etat[0], 19, L, etat[1], 27, 2, true)
	para(ci, Vector2(X, 648), " ".join(detail(r.out)), 19, L, So.DOUX, 27, 4 - bas)
func _etat() -> Array: ## la phrase au-dessus du bouton
	var p := Game.player
	var r: Dictionary = Data.recipes[choisi]
	if not p.known(r):
		return ["Il faut la compétence %s." % Data.skills[r.skill].n, So.DOUX]
	var l := []
	for m in r["in"]:
		var n: int = int(r["in"][m]) - p.inv.count(m)
		if n > 0:
			l.append("%d\u00a0×\u00a0%s" % [n, Data.item_name(m)])
	var t := "Il manque %s." % enumere(l) if l else ""
	if r.st != "" and not r.st in p.stations():
		t = "Approche-toi %s. " % PRES[r.st] + t
	if t != "":
		return [t.strip_edges(), So.DANGER]
	if p.craft_queue.size() >= 40:
		return ["La file de fabrication est pleine.", So.DANGER]
	return ["Assez pour en faire %d." % (_max(choisi) * int(r.q)), So.DOUX]
static func _chiffres(p: Node) -> Array:
	var l := [["Vie", "%d / %d" % [ceili(p.hp), roundi(p.max_hp)]], ["Protection", W.pc(p.armor())], ["Discrétion", W.pc(clampf(1.0 - p.stealth(), 0, 1))], ["Pièces", W.nb(p.gold)]]
	if p.hp < p.max_hp * .35:
		l[0].append(true)
	var b: Array = p.buffs.keys()
	if b.size() == 1:
		l.append([W.BONUS.get(b[0], [b[0]])[0], W.duree(p.buffs[b[0]])])
	elif b.size() > 1:
		l.append(["Bonus", "%d en cours" % b.size()])
	return l
