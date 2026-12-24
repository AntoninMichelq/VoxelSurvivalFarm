extends "res://scripts/ui/sobre_sac.gd"
## Comptoir de l'habillage Sobre : trois colonnes de meme forme, vendre, acheter, commandes du jour (Game.structures.market).
const L := 448.0
const X := [64.0, 576.0, 1088.0]
const TITRES := ["Vendre", "Acheter", "Commandes du jour"]
var _d := {} ## market.shop()
var _l := [[], [], []] ## donnees des rangees de chaque colonne
var _pris := ["", "", ""] ## choix de chaque colonne : objet, article, numero de commande
var _r := [{}, {}, {}] ## rangees : clef -> bouton
var _v: Array[VBoxContainer] = []
var _b: Array[Button] = []
var _q: Array[Quantite] = []
var _t := 1.0
func _regler() -> void:
	nom = "comptoir"
	titre = "Comptoir"
	plein_cadre = true
func _construire() -> void:
	_toile_textes()
	for k in 3:
		_v.append(liste(Rect2(X[k], 168, L, 414)))
	for k in 2:
		var q := Quantite.new()
		q.mot = ["Tout", "Max"][k]
		poser(q, Rect2(X[k], 724, L, 48))
		q.change.connect(_maj_boutons)
		_q.append(q)
	_b.append(bouton("Vendre", _agir.bind(0), Rect2(X[0], 788, L, 48), "Fort"))
	_b.append(bouton("Acheter", _agir.bind(1), Rect2(X[1], 788, L, 48), "Fort"))
	_b.append(bouton("Livrer", _agir.bind(2), Rect2(X[2], 788, L, 48), "Fort"))
	Game.structures.market_changed.connect(maj)
	Game.structures.removed.connect(func(i): if i == args.get("id", 0) and is_inside_tree(): fermer()) # demoli pendant qu'on commerce
	_d = Game.structures.market.shop()
	_d.sell.sort_custom(func(a, b): return a.price * a.n > b.price * b.n)
	if _d.sell:
		_pris[0] = _d.sell[0].id
	for e in _d.buy:
		if _pris[1] == "" and e.ok:
			_pris[1] = e.id
	if _pris[1] == "" and _d.buy:
		_pris[1] = _d.buy[0].id
	_pris[2] = "0"
	for e in _d.orders:
		if not e.done and e.have >= e.n:
			_pris[2] = str(int(e.i))
			break
func premier_choix() -> Control:
	for k in 3:
		if _r[k].has(_pris[k]):
			return _r[k][_pris[k]]
	return _r[2].values()[0]

# ------------------------------------------------------------------ donnees
static func _clef(k: int, e: Dictionary) -> String:
	return str(int(e.i)) if k == 2 else e.id
func maj() -> void:
	if _dessin == null:
		return
	var sauf: Array = _l[0].map(func(e): return e.id)
	_d = Game.structures.market.shop()
	# l'ordre de la liste a vendre ne bouge pas pendant qu'on vend
	_d.sell.sort_custom(func(a, b):
		var x := sauf.find(a.id)
		var y := sauf.find(b.id)
		if x != y:
			return y < 0 or x >= 0 and x < y
		return a.price * a.n > b.price * b.n)
	_l = [_d.sell, _d.buy, _d.orders]
	for k in 3:
		var clefs: Array = _l[k].map(func(e): return _clef(k, e))
		if clefs != _r[k].keys():
			_rangees(k, clefs)
		for c in _r[k]:
			_r[k][c].get_child(0).queue_redraw()
	_maj_quantites()
func _rangees(k: int, clefs: Array) -> void:
	var foc := get_viewport().gui_get_focus_owner()
	var rang: int = _r[k].values().find(foc)
	W.vider(_v[k])
	_r[k] = {}
	for c in clefs:
		var b := rangee(_v[k], _peindre.bind(k, c), _choisir.bind(k, c))
		_r[k][c] = b
		b.gui_input.connect(_touche_rangee.bind(k, c))
		if Data.items.has(_article(k, c).id):
			b.mouse_entered.connect(func(): if _pris[k] != c: bulle(b, W.infos(_article(k, c).get("id", ""))))
			b.mouse_exited.connect(func(): bulle_non(b))
	if not _pris[k] in clefs:
		_pris[k] = ""
	if rang >= 0:
		(_r[k].values()[mini(rang, clefs.size() - 1)] if clefs else premier_choix()).grab_focus()
func _article(k: int, c: String) -> Dictionary:
	for e in _l[k]:
		if _clef(k, e) == c:
			return e
	return {}
func _choisir(k: int, c: String) -> void:
	if _pris[k] == c:
		return
	_pris[k] = c
	if _de == _r[k][c]:
		bulle_non(_de)
	if k < 2:
		_q[k].v = 1
	for x in _r[k]:
		_r[k][x].get_child(0).queue_redraw()
	_maj_quantites()
func _touche_rangee(e: InputEvent, k: int, c: String) -> void:
	if entree(e): # Entree : l'action ; gauche et droite passent d'une colonne a l'autre
		_choisir(k, c)
		_agir(k)
		_r[k][c].accept_event()
	elif k < 2 and e is InputEventKey and e.pressed and e.keycode in [KEY_KP_ADD, KEY_KP_SUBTRACT, KEY_PLUS, KEY_EQUAL, KEY_MINUS]:
		_q[k].bouger((1 if e.keycode in [KEY_KP_ADD, KEY_PLUS, KEY_EQUAL] else -1) * (10 if e.shift_pressed else 1))
		_r[k][c].accept_event()
func _maj_quantites() -> void:
	var a := _article(0, _pris[0])
	var b := _article(1, _pris[1])
	_q[0].maxi_ = a.get("n", 0)
	_q[1].maxi_ = 0 if not b.get("ok", false) else 1 if b.id == "dodo" else mini(b.left, Game.player.gold / b.price)
	for q in _q:
		q.caler()
	_maj_boutons()
func _maj_boutons() -> void:
	var a := _article(0, _pris[0])
	_b[0].disabled = a.is_empty()
	_b[0].text = "Vendre" if a.is_empty() else "Vendre pour %s" % pieces(a.price * _q[0].v)
	var b := _article(1, _pris[1])
	_b[1].disabled = not b.get("ok", false)
	_b[1].text = "Acheter" if _b[1].disabled else "Acheter pour %s" % pieces(b.price * _q[1].v)
	var c := _article(2, _pris[2])
	_b[2].disabled = c.is_empty() or c.done or c.have < c.n
	_b[2].text = "Livrée" if c.get("done", false) else "Livrer"
	_dessin.queue_redraw()
func _agir(k: int) -> void:
	var m = Game.structures.market
	var e := _article(k, _pris[k])
	if e.is_empty() or _b[k].disabled:
		return
	match k:
		0:
			m.sell(e.id, _q[0].v)
		1:
			m.buy(e.id, _q[1].v)
		2:
			m.deliver(int(e.i))
func _process(dt: float) -> void:
	super(dt)
	_t -= dt
	if _t <= 0: # le temps qui reste avant les nouveaux prix
		_t = 1.0
		_dessin.queue_redraw()

# ------------------------------------------------------------------ dessins
func _peindre(t: Control, k: int, c: String) -> void:
	var ci := t.get_canvas_item()
	var e := _article(k, c)
	if e.is_empty():
		return
	if _pris[k] == c:
		So.pave(ci, Rect2(Vector2.ZERO, t.size), So.CHOISI)
	var d := t.size.x - 12
	var ferme: bool = k == 1 and (e.left <= 0 or Game.player.level < e.level) or k == 2 and e.done
	var clair := So.DOUX if ferme else So.ENCRE
	if Data.icon(e.id):
		So.image(ci, e.id, Rect2(8, 6, 52, 52), .4 if ferme else 1.0)
	else:
		So.picto(ci, "patte", Rect2(18, 16, 32, 32), Color(So.ENCRE, .4 if ferme else 1.0))
	var haut := ""
	var bas := ""
	var bas_c := So.DOUX
	var droite := ""
	match k:
		0:
			haut = Data.item_name(e.id)
			bas = "%d dans ton sac" % e.n
			droite = pieces(e.price)
			var s := 1 if e.trend >= 1.12 else -1 if e.trend <= .88 else 0
			if s != 0: # une fleche et un mot, sans couleur
				var m := "prix haut" if s > 0 else "prix bas"
				var cc := So.ENCRE if s > 0 else So.DOUX
				var w := So.ecrit(ci, Vector2(d, 34), m, 17, cc, 2, 600 if s > 0 else 500)
				fleche(ci, Vector2(d - w - 14, 45), s, cc)
		1:
			haut = e.n
			bas = e.why if e.why != "" else "Reste %d" % e.left
			bas_c = So.DANGER if e.why.begins_with("Pas assez") else So.DOUX
			droite = pieces(e.price)
		2:
			haut = "%d × %s" % [e.n, Data.item_name(e.id)]
			bas = e.who
			droite = "Livrée" if e.done else "%d / %d" % [mini(e.have, e.n), e.n]
	var wd := So.ecrit(ci, Vector2(d, 9 if k == 0 and absf(e.trend - 1) >= .12 else 20), droite, 19, So.DANGER if k == 2 and not e.done and e.have < e.n else clair, 2, 600 if k == 2 else 500)
	So.ecrit(ci, Vector2(76, 9), So.court(haut, 20, d - wd - 88, 600), 20, clair, 0, 600)
	So.ecrit(ci, Vector2(76, 34), So.court(bas, 17, d - 76 - (110 if k == 0 else wd + 12)), 17, bas_c)
static func fleche(ci: RID, c: Vector2, sens: int, col: Color) -> void:
	RenderingServer.canvas_item_add_polygon(ci, PackedVector2Array([c + Vector2(-6, 4 * sens), c + Vector2(6, 4 * sens), c + Vector2(0, -5 * sens)]), PackedColorArray([col, col, col]))
func _textes(t: Control) -> void:
	if _d.is_empty():
		return
	var ci := t.get_canvas_item()
	var x: float = 64 + So.larg("Comptoir", 24, 600) + 40
	x += So.ecrit(ci, Vector2(x, 38), "Tu as ", 20, So.DOUX)
	x += So.ecrit(ci, Vector2(x, 38), pieces(Game.player.gold), 20, So.ENCRE, 0, 600) + 40
	So.ecrit(ci, Vector2(x, 38), "Nouveaux prix dans %s" % W.duree(maxf(0, 24.0 - Game.time) * Game.DAY_SECONDS / 24.0), 20, So.DOUX)
	for k in 3:
		So.ecrit(ci, Vector2(X[k], 120), TITRES[k], 24, So.ENCRE, 0, 600)
		if k:
			So.trait_v(ci, Vector2(X[k] - 33, 124), 712)
	if _l[0].is_empty():
		para(ci, Vector2(X[0], 180), "Rien à vendre dans ton sac. Rapporte des récoltes, de la viande ou des minerais.", 19, L, So.DOUX)
	var a := _article(0, _pris[0])
	if not a.is_empty():
		_bloc(ci, 0, Data.item_name(a.id), "%s l'unité. %s" % [pieces(a.price), "Le cours est haut aujourd'hui." if a.trend >= 1.12 else "Le cours est bas : attends demain si tu peux." if a.trend <= .88 else "En vendre beaucoup fait baisser son prix."])
	elif _l[0]:
		So.ecrit(ci, Vector2(X[0], 616), "Choisis ce que tu veux vendre.", 19, So.DOUX)
	var b := _article(1, _pris[1])
	if not b.is_empty():
		_bloc(ci, 1, b.n, b.desc + "." if b.desc != "" else " ".join(detail(b.id)), b.why + "." if b.why != "" else "")
	var c := _article(2, _pris[2])
	if not c.is_empty():
		var bo := []
		for q in c.bonus:
			bo.append("%d × %s" % [c.bonus[q], Data.item_name(q)])
		_bloc(ci, 2, c.who, "Offre %s." % enumere([pieces(c.gold), "%d xp" % c.xp] + bo), "Il manque %d × %s." % [c.n - c.have, Data.item_name(c.id)] if c.have < c.n and not c.done else "")
func _bloc(ci: RID, k: int, haut: String, bas: String, manque := "") -> void: ## le choix de la colonne, sous sa liste
	So.ecrit(ci, Vector2(X[k], 612), So.court(haut, 24, L, 600), 24, So.ENCRE, 0, 600)
	para(ci, Vector2(X[k], 648), bas, 19, L, So.DOUX, 27, 2)
	if manque != "":
		So.ecrit(ci, Vector2(X[k], 744), So.court(manque, 19, L), 19, So.DANGER)

# ------------------------------------------------------------------ choix d'une quantite
class Quantite extends Control:
	signal change
	var mot := "Tout"
	const H := 48.0
	const TENU := .4 ## secondes avant que la touche tenue repete
	var v := 1
	var maxi_ := 0
	var _moins: Button
	var _plus: Button
	var _tout: Button
	var _sens := 0
	var _t := 0.0
	func _ready() -> void:
		mouse_filter = MOUSE_FILTER_PASS
		_moins = _pas("−", -1, 0)
		_plus = _pas("+", 1, 156)
		_tout = W.btn(mot, func(): bouger(maxi_))
		add_child(_tout)
		_tout.position = Vector2(220, 0)
		_tout.size = Vector2(84, H)
	func _pas(t: String, s: int, x: float) -> Button:
		var b := W.btn(t, func(): pass, "", "", 22)
		add_child(b)
		b.position = Vector2(x, 0)
		b.size = Vector2(48, H)
		b.button_down.connect(func(): _sens = s; _t = TENU; bouger(s * (10 if Input.is_key_pressed(KEY_SHIFT) else 1)))
		b.button_up.connect(func(): _sens = 0)
		return b
	func _process(dt: float) -> void:
		if _sens == 0:
			return
		_t -= dt
		if _t <= 0:
			_t = .06
			bouger(_sens)
	func bouger(d: int) -> void:
		v += d
		caler()
		change.emit()
	func caler() -> void:
		v = clampi(v, 1, maxi(1, maxi_))
		visible = maxi_ > 0
		_moins.disabled = v <= 1
		_plus.disabled = v >= maxi_
		_tout.disabled = v >= maxi_
		if _moins.disabled and _sens < 0 or _plus.disabled and _sens > 0:
			_sens = 0
		queue_redraw()
	func _draw() -> void:
		So.ecrit(get_canvas_item(), Vector2(102, 11), str(v), 22, So.ENCRE, 1, 600)
	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			bouger(1 if e.button_index == MOUSE_BUTTON_WHEEL_UP else -1)
			accept_event()
