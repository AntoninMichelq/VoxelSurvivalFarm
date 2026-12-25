extends "res://scripts/ui/fenetre.gd"
## Arbre de l'habillage Sobre : une branche a la fois, la fiche de la competence choisie a droite. Mesures : maquette arbre.jpg (1600 x 900).
const So := preload("res://scripts/ui/sobre.gd")
const Competences := preload("res://scripts/ui/competences.gd")
## objet montre pour chaque competence
const OBJET := {"s_robuste": "coeur", "s_endurant": "corde", "s_estomac": "viande_cuite", "s_peche": "canne", "s_froid": "manteau", "s_leger": "plume", "s_radeau": "radeau", "s_plongee": "masque_plongee", "s_course": "jambieres_cuir", "s_regen": "bandage", "s_plane": "cape_plumes", "s_alchimie": "elixir",
	"c_force": "gourdin_croc", "c_cuir": "plastron_cuir", "c_arc": "arc", "c_os": "plastron_os", "c_crit": "croc", "c_viseur": "fleche", "c_butin": "griffe", "c_brute": "epee_fer", "c_arba": "arbalete", "c_ecaille": "plastron_ecaille", "c_vampire": "viande_crue", "c_alpha": "coeur_alpha",
	"f_base": "houe_pierre", "f_cuisine": "cuisine", "f_epouv": "epouvantail", "f_compost": "composteur", "f_dodo": "nichoir", "f_eau": "puits", "f_vite": "graine_ble", "f_chef": "tarte", "f_arroseur": "arroseur", "f_marchand": "comptoir", "f_serre": "serre",
	"b_bois": "mur_bois", "b_recolte": "hache_pierre", "b_piege": "pieux", "b_metal": "fourneau", "b_pierre": "mur_pierre", "b_solide": "pioche_cuivre", "b_fer": "enclume", "b_renfort": "lingot_fer", "b_rapide": "etabli", "b_baliste": "baliste", "b_cristal": "cristal",
	"d_confiance": "baies", "d_dompteur": "bola", "d_sommeil": "fleche_sommeil", "d_meute": "sifflet", "d_selle": "selle", "d_crocs": "croc", "d_mer": "selle_mer", "d_grande": "selle_grande", "d_cuir": "cuir", "d_soin": "bandage", "d_vol": "selle_vol", "d_galop": "ration_verte"}
const BRANCHES := ["ferme", "survie", "chasse", "artisanat", "dressage"]
## Dans la survie et le dressage, chaque suite garde sa colonne : aucun trait n'en croise un autre.
const PLACES := {"s_estomac": [0, 0], "s_peche": [0, 1], "s_plongee": [0, 2], "s_alchimie": [0, 3], "s_robuste": [1, 0], "s_froid": [1, 1], "s_radeau": [1, 2], "s_regen": [1, 3], "s_endurant": [2, 0], "s_leger": [2, 1], "s_course": [2, 2], "s_plane": [2, 3], "d_soin": [0, 2], "d_mer": [0, 3]}
const COIN := Vector2(356, 124)
const PAS := Vector2(264, 148)
const N := 64.0
const FX := 1200.0 ## fiche
const FL := 336.0
enum {VERROU, OUVERT, ACHAT, ACQUIS} ## ouvert : tout est rempli sauf les points
static var choisi := ""
static var _dernier := {} ## branche -> derniere competence choisie
var _br := ""
var _survol := ""
var _lignes := {} ## branche -> bouton de la liste
var _n := {} ## competence -> bouton
var _ic := {} ## competence -> icone
var _fond_a: Control
var _noeuds: Control
var _fiche: Control
var _objets: Control
var _b: Button
var _eclat := {} ## competence -> avancee de 0 a 1 de la transition d'achat
var _y_objets := 0.0
var _gris := ShaderMaterial.new()

## Objet debloque : image et nom, ou image seule ; l'info-bulle dit le reste.
class Objet extends Control:
	var fen: Control
	var id := ""
	var nomme := false
	var en_plus: Array = [] ## lignes ajoutees a l'info-bulle
	var _s := false
	func _ready() -> void:
		focus_mode = FOCUS_ALL
		mouse_entered.connect(func(): _s = true; _montrer())
		mouse_exited.connect(func(): _s = false; queue_redraw(); fen.bulle_non(self))
		focus_entered.connect(_montrer)
		focus_exited.connect(func(): queue_redraw(); fen.bulle_non(self))
	func _montrer() -> void:
		queue_redraw()
		fen.bulle(self, W.infos(id) + en_plus)
	func _draw() -> void:
		var ci := get_canvas_item()
		if _s or has_focus():
			So.pave(ci, Rect2(Vector2.ZERO, size), So.CASE)
		if has_focus(true):
			So.pave(ci, Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0), So.COIN, 2)
		var z := size.y
		So.image(ci, id, Rect2(3, 3, z - 6, z - 6))
		if nomme:
			So.ecrit(ci, Vector2(z + 8, (z - 19 * 1.2) * .5), So.court(Data.item_name(id), 19, size.x - z - 12, 600), 19, So.ENCRE, 0, 600)

func _regler() -> void:
	nom = "competences"
	titre = "Compétences"
	plein_cadre = true
func _construire() -> void:
	scene.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_gris.shader = preload("res://scripts/ui/sobre_icone.gdshader")
	for i in BRANCHES.size():
		var b: String = BRANCHES[i]
		var l := Button.new()
		l.theme_type_variation = "Ligne"
		l.toggle_mode = true
		l.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		l.draw.connect(_dessine_ligne.bind(l, b))
		l.focus_entered.connect(_montrer.bind(b))
		l.pressed.connect(func(): Sfx.play("onglet"); _montrer(b))
		l.gui_input.connect(_touche_ligne)
		_lignes[b] = poser(l, Rect2(64, 128 + i * 56, 220, 48))
	poser(W.toile(Vector2(300, 110), _dessine_points), Rect2(80, 760, 260, 100))
	_fond_a = poser(W.toile(Vector2(1600, 900), _dessine), Rect2(0, 0, 1600, 900))
	_noeuds = Control.new()
	_noeuds.mouse_filter = MOUSE_FILTER_IGNORE
	poser(_noeuds, Rect2(0, 0, 1600, 900))
	_fiche = poser(W.toile(Vector2(FL, 712), _dessine_fiche), Rect2(FX, 124, FL, 712))
	_objets = Control.new()
	_objets.mouse_filter = MOUSE_FILTER_IGNORE
	poser(_objets, Rect2(FX, 0, FL, 10))
	_b = W.btn("Débloquer", _apprendre, "", "Fort")
	poser(_b, Rect2(FX, 788, FL, 48))
	_b.gui_input.connect(func(e): if e.is_action_pressed("ui_left", true): _b.accept_event(); _n[choisi].grab_focus())
	var id: String = args.get("id", choisi)
	if not Data.skills.has(id):
		id = _premier("ferme")
	_choisir(id)
	premier_focus(_n[id])

# ------------------------------------------------------------------ etats
func _etat(id: String) -> int:
	var p := Game.player
	var s: Dictionary = Data.skills[id]
	if p.skills.get(id, 0) > 0:
		return ACQUIS
	if p.level < int(s.lv) or not s.req.all(func(r): return p.skills.get(r, 0) > 0):
		return VERROU
	return ACHAT if p.can_learn(id) else OUVERT
func _ids(b: String) -> Array:
	return Data.skills.keys().filter(func(id): return Data.skills[id].b == b)
func _place(id: String) -> Vector2: ## colonne, rang
	var c: Array = PLACES.get(id, Data.skills[id].pos)
	return Vector2(c[0], c[1])
func _xy(id: String) -> Vector2:
	return COIN + _place(id) * PAS
func _premier(b: String) -> String: ## ce qu'on peut acheter, sinon le haut de la branche
	var l := _ids(b)
	l.sort_custom(func(u, v): var p := _place(u); var q := _place(v); return p.y < q.y or (p.y == q.y and p.x < q.x))
	for e in [ACHAT, OUVERT]:
		for id in l:
			if _etat(id) == e:
				return id
	return l[0]

# ------------------------------------------------------------------ choix
func _montrer(b: String) -> void: ## change de branche
	for x in _lignes:
		_lignes[x].set_pressed_no_signal(x == b)
		_lignes[x].queue_redraw()
	if b == _br:
		return
	_br = b
	_survol = ""
	_eclat.clear()
	W.vider(_noeuds)
	_n.clear()
	_ic.clear()
	for id in _ids(b):
		var o := _xy(id)
		var t: Control = W.toile(Vector2(52, 52), _dessine_icone.bind(id))
		t.position = o + Vector2(6, 6)
		t.size = Vector2(52, 52)
		_noeuds.add_child(t)
		_ic[id] = t
		var k := Button.new()
		k.flat = true
		for e in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
			k.add_theme_stylebox_override(e, StyleBoxEmpty.new())
		k.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		k.position = o - Vector2(6, 6)
		k.size = Vector2(250, 76)
		k.focus_entered.connect(_choisir.bind(id))
		k.gui_input.connect(_touche.bind(id, k))
		k.mouse_entered.connect(func(): _survol = id; _fond_a.queue_redraw())
		k.mouse_exited.connect(func(): if _survol == id: _survol = ""; _fond_a.queue_redraw())
		_noeuds.add_child(k)
		_n[id] = k
	if not choisi in _n:
		_choisir(_dernier.get(b, _premier(b)))
	for c in [_fond_a, _noeuds]:
		c.modulate.a = 0
		create_tween().tween_property(c, "modulate:a", 1.0, .14)
	_maj_etats()
func _choisir(id: String) -> void:
	choisi = id
	_dernier[Data.skills[id].b] = id
	_montrer(Data.skills[id].b)
	_maj_fiche()
	_fond_a.queue_redraw()
func _touche(e: InputEvent, id: String, k: Button) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed:
		if e.double_click:
			_apprendre()
		elif id != choisi:
			Sfx.play("clic")
		k.grab_focus(true)
		_choisir(id)
		k.accept_event()
		return
	if e.is_action_pressed("ui_accept"):
		_apprendre()
		k.accept_event()
		return
	for d in [["ui_left", Vector2.LEFT], ["ui_right", Vector2.RIGHT], ["ui_up", Vector2.UP], ["ui_down", Vector2.DOWN]]:
		if e.is_action_pressed(d[0], true):
			k.accept_event()
			var v := _voisin(id, d[1])
			if v != "":
				_n[v].grab_focus()
			elif d[1] == Vector2.LEFT:
				_lignes[_br].grab_focus()
			elif d[1] == Vector2.RIGHT:
				_b.grab_focus()
			return
func _voisin(id: String, d: Vector2) -> String: ## la case la plus proche dans cette direction
	var o := _place(id)
	var mieux := ""
	var m := 1e9
	for x in _n:
		var q := _place(x) - o
		var loin := q.dot(d)
		var cote := absf(q.dot(d.orthogonal()))
		if loin < .5 or (d.y == 0 and cote > 0):
			continue
		if loin * 10 + cote < m:
			m = loin * 10 + cote
			mieux = x
	return mieux
func _touche_ligne(e: InputEvent) -> void:
	if e.is_action_pressed("ui_right", true) or e.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_n[choisi].grab_focus()

# ------------------------------------------------------------------ achat
func _apprendre() -> void:
	var avant := {}
	for id in _n:
		avant[id] = _etat(id)
	if not Game.player.learn(choisi):
		Sfx.play("refuser")
		return
	maj()
	_n[choisi].grab_focus()
	for id in _n: # la case se remplit, puis les traits descendent vers ce qui vient de s'ouvrir
		if id == choisi or (avant[id] == VERROU and _etat(id) != VERROU):
			_eclat[id] = 0.0
			create_tween().tween_method(func(v: float): _eclat[id] = v; _fond_a.queue_redraw(), 0.0, 1.0, .4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).finished.connect(func(): _eclat.erase(id); _fond_a.queue_redraw())
func maj() -> void:
	if Game.player == null or _b == null:
		return
	_maj_etats()
	_maj_fiche()
	for c in scene.get_children():
		c.queue_redraw()
	for b in _lignes:
		_lignes[b].queue_redraw()
func _maj_etats() -> void:
	for id in _ic:
		_ic[id].material = _gris if _etat(id) == VERROU else null
		_ic[id].queue_redraw()
	_fond_a.queue_redraw()

# ------------------------------------------------------------------ dessin : liste et arbre
func _dessine_ligne(l: Button, b: String) -> void:
	var ids := _ids(b)
	var ici := b == _br
	var ci := l.get_canvas_item()
	So.ecrit(ci, Vector2(16, 12), W.BRANCHES[b][0], 21, So.ENCRE if ici or l.is_hovered() else So.DOUX, 0, 600 if ici else 500)
	So.ecrit(ci, Vector2(206, 13), "%d sur %d" % [ids.filter(func(id): return Game.player.skills.get(id, 0) > 0).size(), ids.size()], 18, So.DOUX, 2)
func _dessine_points(t: Control) -> void:
	var ci := t.get_canvas_item()
	var n: int = Game.player.points
	var w := So.ecrit(ci, Vector2(0, 12), str(n), 44, So.AMBRE if n > 0 else So.DOUX, 0, 700)
	So.ecrit(ci, Vector2(w + 8, 30), "point%s à dépenser" % ("s" if n > 1 else ""), 20)
	So.ecrit(ci, Vector2(0, 68), "Niveau %d" % Game.player.level, 18, So.DOUX)
## Coupe un nom long en deux lignes de longueurs proches.
static func _couper(t: String) -> Array:
	var m := t.split(" ")
	if So.larg(t, 20, 600) <= 150 or m.size() < 2:
		return [t]
	var mieux := []
	var best := 1e9
	for i in range(1, m.size()):
		var a := " ".join(m.slice(0, i))
		var b := " ".join(m.slice(i))
		var w := maxf(So.larg(a, 20, 600), So.larg(b, 20, 600))
		if w < best:
			best = w
			mieux = [a, b]
	return mieux
func _dessine_icone(t: Control, id: String) -> void:
	_objet(t.get_canvas_item(), id, Rect2(Vector2.ZERO, t.size))
static func _objet(ci: RID, id: String, r: Rect2) -> void:
	var o: String = OBJET.get(id, "")
	if o == "coeur":
		Peau.icone(ci, "vie", r.grow(-r.size.x * .08), Color("#f0503f"))
	else:
		So.image(ci, o, r)
func _trajet(de: String, vers: String) -> PackedVector2Array:
	var a := _xy(de) + Vector2(N * .5, N)
	var b := _xy(vers) + Vector2(N * .5, 0)
	var y := a.y + (PAS.y - N) * .5
	if absf(a.x - b.x) < 1 and _place(vers).y - _place(de).y < 1.5:
		return PackedVector2Array([a, b])
	if _place(vers).y - _place(de).y < 1.5:
		return PackedVector2Array([a, Vector2(a.x, y), Vector2(b.x, y), b])
	var x := COIN.x + (maxf(_place(de).x, _place(vers).x) + float(_place(de).x == _place(vers).x)) * PAS.x - 22 # contourne les cases placees entre les deux
	var z := b.y - (PAS.y - N) * .5
	return PackedVector2Array([a, Vector2(a.x, y), Vector2(x, y), Vector2(x, z), Vector2(b.x, z), b])
static func _debut(p: PackedVector2Array, f: float) -> PackedVector2Array: ## le debut d'un trajet, f de 0 a 1
	var tot := 0.0
	for i in range(1, p.size()):
		tot += p[i - 1].distance_to(p[i])
	var reste := tot * f
	var r := PackedVector2Array([p[0]])
	for i in range(1, p.size()):
		var d := p[i - 1].distance_to(p[i])
		if d >= reste:
			r.append(p[i - 1].lerp(p[i], reste / maxf(d, .01)))
			break
		r.append(p[i])
		reste -= d
	return r
func _dessine(t: Control) -> void:
	var ci := t.get_canvas_item()
	So.trait_v(ci, Vector2(FX - 32, 124), 712)
	for passe in 2: # les traits atteints par-dessus
		for id in _n:
			var f: float = _eclat.get(id, 1.0) if id != choisi else 1.0
			var on := _etat(id) != VERROU
			for r in Data.skills[id].req:
				var p := _trajet(r, id)
				if passe == 0 and (not on or f < 1):
					_fil(ci, p, Color(.416, .427, .404, .6))
				elif passe == 1 and on and f > 0:
					_fil(ci, _debut(p, f) if f < 1 else p, Color(So.ENCRE, .7))
	for id in _n:
		var o := _xy(id)
		var s: Dictionary = Data.skills[id]
		var rg: int = Game.player.skills.get(id, 0)
		var e := _etat(id)
		var r := Rect2(o, Vector2(N, N))
		var f: float = _eclat.get(id, 1.0)
		var c: Color = [Color("#222423"), Color("#2b2d2b"), Color("#2b2d2b"), Color("#4a4d49")][e]
		if id == choisi and f < 1 and e == ACQUIS:
			c = Color("#2b2d2b").lerp(c, f)
			So.pave(ci, r.grow(6 + 10 * f), Color(0, 0, 0, 0), 10, 2, Color(So.ENCRE, .5 * (1 - f)))
		if id == _survol and id != choisi:
			c = c.lightened(.08)
		So.pave(ci, r, c, So.COIN, 2 if e == ACHAT else 0, Color(So.AMBRE, f))
		if id == choisi:
			So.pave(ci, r.grow(6), Color(0, 0, 0, 0), 10, 2)
		var l := _couper(s.n)
		var y := o.y + (-3 if l.size() > 1 else 8)
		for i in l.size():
			So.ecrit(ci, Vector2(o.x + N + 14, y - 1 + i * 22), l[i], 20, So.DOUX if e == VERROU else So.ENCRE, 0, 600)
		So.ecrit(ci, Vector2(o.x + N + 14, o.y + (44 if l.size() > 1 else 35)), _sous(id, e, rg), 17, So.AMBRE if e == ACHAT else So.DOUX)
static func _fil(ci: RID, p: PackedVector2Array, c: Color) -> void:
	RenderingServer.canvas_item_add_polyline(ci, p, PackedColorArray([c]), So.fil(2))
static func _points(n: int) -> String:
	return "%d point%s" % [n, "s" if n > 1 else ""]
func _sous(id: String, e: int, rg: int) -> String:
	var s: Dictionary = Data.skills[id]
	if e == ACQUIS:
		return "Acquis" if int(s.max) == 1 else "Rang %d sur %d" % [rg, int(s.max)]
	if e != VERROU:
		return _points(int(s.cost))
	if Game.player.level < int(s.lv):
		return "Niveau %d" % int(s.lv)
	for r in s.req:
		if Game.player.skills.get(r, 0) < 1:
			var a: String = "Après " + Data.skills[r].n
			return a if So.larg(a, 17) <= 160 else "Après " + Data.skills[r].n.replace("-", " ").get_slice(" ", 0)
	return ""

# ------------------------------------------------------------------ fiche
static func _phrase(id: String) -> String: ## effet, puis usage de ce qui est debloque quand il n'y a qu'une construction
	var t: String = Data.skills[id].d.trim_suffix(".") + "."
	var l := _debloque(id)
	if l.size() == 1 and Data.builds.has(l[0]) and Data.skills[id].fx.is_empty():
		var u := W.usage(Data.builds[l[0]])
		if u != "" and not ":" in t:
			t += " " + u.trim_suffix(".") + "."
	return t
static func _debloque(id: String) -> Array: ## recettes, puis constructions
	var l := []
	for r in Data.recipes:
		if r.skill == id and not r.out in l:
			l.append(r.out)
	for b in Data.builds:
		if Data.builds[b].get("sk", "") == id and not b in l:
			l.append(b)
	return l
static func _habiller(t: String, z: float, w: float, g := 500) -> Array: ## retour a la ligne
	var l := [""]
	for m in t.replace(" %", "\u00a0%").split(" "): # un pourcentage ne se coupe pas
		var u: String = m if l[-1] == "" else l[-1] + " " + m
		if l[-1] != "" and So.larg(u, z, g) > w:
			l.append(m)
		else:
			l[-1] = u
	return l
## Lignes du tableau : [nom, valeur, manque]
func _rangs() -> Array:
	var p := Game.player
	var s: Dictionary = Data.skills[choisi]
	var rg: int = p.skills.get(choisi, 0)
	var l := []
	if int(s.max) > 1:
		l.append(["Rang", "%d sur %d" % [rg, int(s.max)], false])
		for k in s.fx:
			if rg > 0:
				l.append(["Maintenant", Competences._effet(k, s.fx[k] * rg), false])
			if rg < int(s.max):
				l.append(["Au rang %d" % (rg + 1), Competences._effet(k, s.fx[k] * (rg + 1)), false])
	if rg < int(s.max):
		l.append(["Prix", _points(int(s.cost)), p.points < int(s.cost)])
	if rg == 0:
		l.append(["Niveau demandé", str(int(s.lv)), p.level < int(s.lv)])
		for r in s.req:
			l.append(["Avant", Data.skills[r].n, p.skills.get(r, 0) < 1])
	return l
func _maj_fiche() -> void:
	if _b == null or Game.player == null:
		return
	var s: Dictionary = Data.skills[choisi]
	var rg: int = Game.player.skills.get(choisi, 0)
	_b.text = "Débloquer" if rg == 0 else "Passer au rang %d" % (rg + 1) if rg < int(s.max) else "Acquis" if int(s.max) == 1 else "Rang maximum"
	_b.disabled = not Game.player.can_learn(choisi)
	_b.mouse_default_cursor_shape = CURSOR_ARROW if _b.disabled else CURSOR_POINTING_HAND
	_fiche.queue_redraw()
	W.vider(_objets)
	var l := _debloque(choisi)
	if l.is_empty():
		return
	var y := _haut_tableau() + _rangs().size() * 44 + 40 # sous « Debloque »
	var h := 772 - y
	_objets.position.y = y
	if l.size() <= 4 and l.size() * 46 <= h: # peu de choses : avec leur nom
		for i in l.size():
			_poser_objet(l[i], Rect2(-6, i * 46, FL + 6, 46), true)
		return
	var z := 32.0
	for c in [6, 7, 8, 9]:
		z = floorf((FL - (c - 1) * 4) / c)
		if ceilf(l.size() / float(c)) * (z + 4) - 4 <= h or c == 9:
			for i in l.size():
				_poser_objet(l[i], Rect2((i % c) * (z + 4), floorf(i / float(c)) * (z + 4), z, z), false)
			break
func _poser_objet(id: String, r: Rect2, nomme: bool) -> void:
	var o := Objet.new()
	o.fen = self
	o.id = id
	o.nomme = nomme
	o.position = r.position
	o.size = r.size
	_objets.add_child(o)
func _haut_tableau() -> float:
	return 284 + _couper(Data.skills[choisi].n).size() * 35.2 + 18 + _habiller(_phrase(choisi), 20, FL).size() * 28 + 42
func _dessine_fiche(t: Control) -> void:
	var ci := t.get_canvas_item()
	RenderingServer.canvas_item_add_set_transform(ci, Transform2D(0, Vector2(0, -124))) # y de la maquette
	_objet(ci, choisi, Rect2(-8, 124, 136, 136))
	var y := 284.0
	for l in _couper(Data.skills[choisi].n):
		So.ecrit(ci, Vector2(0, y - 1.6), l, 32, So.ENCRE, 0, 600)
		y += 35.2
	y += 18
	for l in _habiller(_phrase(choisi), 20, FL):
		So.ecrit(ci, Vector2(0, y + 2), l, 20, So.DOUX)
		y += 28
	y = _haut_tableau()
	for r in _rangs():
		var w := So.ecrit(ci, Vector2(0, y), r[0], 19, So.DOUX)
		So.ecrit(ci, Vector2(FL, y), So.court(r[1], 19, FL - w - 12, 600), 19, So.DANGER if r[2] else So.ENCRE, 2, 600)
		So.trait_h(ci, Vector2(0, y + 33), FL)
		y += 44
	if not _debloque(choisi).is_empty():
		So.ecrit(ci, Vector2(0, y + 8), "Débloque", 18, So.DOUX)
