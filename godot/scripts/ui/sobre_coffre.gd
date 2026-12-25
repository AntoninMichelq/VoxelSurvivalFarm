extends "res://scripts/ui/sobre_sac.gd"
## Coffre, tonneau, etagere, armoire ou sac de butin (args.id) dans l'habillage Sobre : le contenu a gauche, le sac a droite.
## Toutes les operations passent par l'hote (structures.chest_store / chest_take).
const XC := 64.0
const XS := 912.0
var id := 0
var butin := false ## on y prend, on n'y range rien
var _tout: Button
var _prend: Button
var _moitie: Button
var _range: Button
var _depose: Button
var _demi: Button
var _mot := ["", "", 0.0] ## ce qui vient d'etre refuse : colonne, phrase, temps restant
var _vise := {} ## pile demandee au coffre pour une case precise du sac
func _regler() -> void:
	nom = "coffre"
	titre = "Coffre"
	plein_cadre = true
func _construire() -> void:
	id = args.get("id", 0)
	var s := Game.structures
	if s.structures.has(id):
		butin = s.structures[id].b == "butin"
		tete.get_child(0).text = s.def(s.structures[id].b).n
	_toile_textes()
	var n: int = s.chest(id).size()
	var col := colonnes(n)
	for i in n:
		une_case(i, Rect2(XC + i % col * 70, 168 + i / col * 70, 64, 64), "coffre", func(): return pile("coffre", i))
	sac(XS)
	lien("Trier", func(): Game.player.inv.sort(), XS + 624 - So.larg("36 cases sur 36", 19) - 28, 124)
	if not butin:
		lien("Trier", func(): Game.structures.chest_sort(id), XC + 624 - So.larg("40 cases sur 40", 19) - 28, 124)
	_tout = bouton("Tout prendre", _tout_prendre, Rect2(XC, 788, 304, 48), "Fort")
	_prend = bouton("Prendre", _bouger.bind(false), Rect2(XC + 320, 788, 144, 48))
	_moitie = bouton("La moitié", _bouger.bind(true), Rect2(XC + 480, 788, 144, 48))
	_range = bouton("Ranger les objets semblables", _ranger, Rect2(XS, 788, 304, 48), "Fort")
	_depose = bouton("Déposer", _bouger.bind(false), Rect2(XS + 320, 788, 144, 48))
	_demi = bouton("La moitié", _bouger.bind(true), Rect2(XS + 480, 788, 144, 48))
	for b in [_range, _depose, _demi]:
		b.visible = not butin
	s.chest_changed.connect(func(i): if i == id: maj())
	s.removed.connect(func(i): if i == id and is_inside_tree(): fermer())
	for i in n:
		if _vu_src == "":
			choisir("coffre", i)
static func colonnes(n: int) -> int: ## 8 et 24 et 40 : rangees de huit ; 12 : deux rangees de six
	return 8 if n % 8 == 0 else 6 if n % 6 == 0 else 8
func pile(source: String, ref: Variant) -> Variant:
	if source != "coffre":
		return super(source, ref)
	var l: Array = Game.structures.chest(id)
	return l[ref] if ref < l.size() else null

# ------------------------------------------------------------------ deplacements
## Combien d'objets d'une pile entrent dans des cases ; le resultat est retenu dans `cases_` pour compter plusieurs piles a la suite.
static func _entre(s: Dictionary, cases_: Array) -> int:
	var m := Game.player.inv.stack(s.id) as int
	var n := int(s.n)
	for i in cases_.size():
		var o = cases_[i]
		if n > 0 and o != null and o.n < m and Game.player.inv.mergeable(o, s):
			var k := mini(m - int(o.n), n)
			cases_[i] = {"id": o.id, "n": o.n + k}
			n -= k
	for i in cases_.size():
		if n > 0 and cases_[i] == null:
			var c := s.duplicate(true)
			c.n = mini(m, n)
			cases_[i] = c
			n -= c.n
	return int(s.n) - n
func _dire(colonne: String, t: String) -> void:
	_mot = [colonne, t, 4.0]
	Sfx.play("refuser", -2)
	_dessin.queue_redraw()
func prendre(i: int, n := 999) -> void: ## ne sort du coffre que ce qui tient dans le sac
	var s = pile("coffre", i)
	if s == null:
		return
	var c: Dictionary = s.duplicate(true)
	c.n = mini(n, s.n)
	n = _entre(c, Game.player.inv.slots.duplicate())
	if n <= 0:
		_dire("coffre", "Ton sac est plein.")
		return
	Sfx.play("ramasser"); Game.structures.chest_take(id, i, n)
func ranger(ref: Variant, n := -1, vers := -1) -> void:
	if butin or Game.player.inv.at(ref) == null:
		return
	var s: Dictionary = Game.player.inv.at(ref).duplicate(true)
	s.n = s.n if n < 0 else mini(n, s.n)
	n = _entre(s, Game.structures.chest(id).duplicate())
	if n <= 0:
		_dire("inv", "Il n'y a plus de place ici.")
		return
	Sfx.play("deposer"); Game.structures.chest_store(id, Game.player.inv.take(ref, n), vers)
func deposer(d: Dictionary, c: Control) -> void:
	if d.src == "inv" and c.src == "coffre":
		ranger(d.ref, -1, c.ref)
	elif d.src == "coffre" and c.src == "inv":
		_vers_case(d.ref, c.ref)
	elif d.src == "coffre" and c.src == "coffre":
		if not butin:
			Game.structures.chest_move(id, d.ref, c.ref)
			choisir("coffre", c.ref)
	elif d.src == "inv":
		super(d, c)
func _vers_case(i: int, ref: Variant) -> void: ## l'hote rend la pile dans la premiere place : on la met ensuite ou elle etait demandee
	var s = pile("coffre", i)
	if s == null:
		return
	if Game.player.inv.at(ref) == null:
		_vise = {"id": s.id, "ref": ref, "avant": Game.player.inv.slots.duplicate(), "t": 2.0}
	prendre(i)
	_viser()
func _viser() -> void:
	if _vise.is_empty():
		return
	var sl: Array = Game.player.inv.slots
	for i in sl.size():
		if sl[i] != null and sl[i].id == _vise.id and not _vise.avant.any(func(o): return is_same(o, sl[i])):
			var ref: Variant = _vise.ref
			_vise = {}
			if Game.player.inv.at(ref) == null:
				Game.player.inv.move(i, ref)
			choisir("inv", ref if Game.player.inv.at(ref) != null else i)
			return
func rapide(c: Control) -> void:
	if c.contenu() == null:
		return
	if c.src == "coffre":
		prendre(c.ref)
	elif butin:
		super(c)
	else:
		ranger(c.ref)
func utiliser(c: Control) -> void:
	rapide(c)
func diviser(c: Control) -> void:
	var s = c.contenu()
	if s == null:
		return
	if c.src == "coffre":
		prendre(c.ref, ceili(s.n * .5))
	elif butin:
		super(c)
	else:
		ranger(c.ref, ceili(s.n * .5))
func vers_barre(c: Control, i: int) -> void:
	if c.src == "coffre" and c.contenu() != null and (_sous_souris() == c or _sous_souris() == null):
		_vers_case(c.ref, i)
	else:
		super(c, i)
func _bouger(moitie: bool) -> void: ## boutons sous l'objet choisi
	if _vu_s == null:
		return
	var n: int = ceili(_vu_s.n * .5) if moitie else int(_vu_s.n)
	if _vu_src == "coffre":
		prendre(_vu_ref, n)
	else:
		ranger(_vu_ref, n)
func _tout_prendre() -> void:
	var sim: Array = Game.player.inv.slots.duplicate()
	var reste := false
	var l: Array = Game.structures.chest(id).duplicate(true)
	for i in l.size():
		if l[i] != null:
			var n := _entre(l[i], sim)
			reste = reste or n < l[i].n
			if n > 0:
				Sfx.play("ramasser"); Game.structures.chest_take(id, i, n)
	if reste:
		_dire("coffre", "Ton sac est plein, le reste est toujours ici.")
func _semblables() -> Array: ## cases du sac dont le coffre contient deja l'objet
	var ids := {}
	for e in Game.structures.chest(id):
		if e != null:
			ids[e.id] = true
	return range(9, 36).filter(func(i): var s = Game.player.inv.at(i); return s != null and ids.has(s.id))
func _ranger() -> void:
	var sim: Array = Game.structures.chest(id).duplicate(true)
	var reste := false
	for i in _semblables():
		var s: Dictionary = Game.player.inv.at(i)
		var n := _entre(s, sim)
		reste = reste or n < s.n
		if n > 0:
			Sfx.play("deposer"); Game.structures.chest_store(id, Game.player.inv.take(i, n))
	if reste:
		_dire("inv", "Il n'y a plus de place ici.")

# ------------------------------------------------------------------ rafraichissement
func maj() -> void:
	_viser()
	suivre_choix()
	maj_cases()
	maj_fiche()
func maj_fiche() -> void:
	if _demi == null:
		return
	var l: Array = Game.structures.chest(id)
	_tout.disabled = l.all(func(e): return e == null)
	_range.disabled = _semblables().is_empty()
	for e in [["coffre", _prend, _moitie], ["inv", _depose, _demi]]:
		e[1].disabled = _vu_src != e[0]
		e[2].disabled = _vu_src != e[0] or _vu_s.n < 2
	_dessin.queue_redraw()
func _process(dt: float) -> void:
	super(dt)
	var s: Dictionary = Game.structures.structures.get(id, {}) if Game.structures else {}
	if not s.is_empty() and Game.player and s.pos.distance_to(Game.player.global_position) > 9:
		fermer()
	if _mot[2] > 0:
		_mot[2] -= dt
		if _mot[2] <= 0:
			_dessin.queue_redraw()
	if not _vise.is_empty():
		_vise.t -= dt
		if _vise.t <= 0:
			_vise = {}
func _textes(t: Control) -> void:
	var ci := t.get_canvas_item()
	var l: Array = Game.structures.chest(id)
	So.ecrit(ci, Vector2(XC, 120), "Contenu", 24, So.ENCRE, 0, 600)
	So.ecrit(ci, Vector2(XC + 624, 124), cases(l.size() - l.count(null), l.size()), 19, So.DOUX, 2)
	So.trait_v(ci, Vector2(800, 124), 712)
	texte_sac(ci, XS, "Ton sac")
	if _vu_s != null:
		var x := XC if _vu_src == "coffre" else XS
		So.trait_h(ci, Vector2(x, 524), 624)
		fiche(ci, x, _vu_s)
	if l.count(null) == l.size() and _vu_src != "coffre":
		So.ecrit(ci, Vector2(XC, 560), "Rien à l'intérieur.", 19, So.DOUX)
	if _mot[2] > 0:
		So.ecrit(ci, Vector2(XC if _mot[0] == "coffre" else XS, 744), _mot[1], 19, So.DANGER)
