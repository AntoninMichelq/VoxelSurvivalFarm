extends "res://scripts/ui/sobre_ecran.gd"
## Compagnons de l'habillage Sobre : la liste a gauche, la bete choisie au milieu, ses chiffres et ses actions a droite.
const B := preload("res://scripts/ui/betes.gd")
const MX := 548.0 ## colonne du milieu
const ML := 612.0
const FX := 1200.0
const FL := 336.0
const ORDRES := ["suivre", "rester", "garder", "libre"]
static var choisi := 0
var _ids := [] ## cid dans l'ordre d'affichage, garde tant que l'ecran est ouvert
var _lignes := {} ## cid -> bouton
var _liste: VBoxContainer
var _defil: ScrollContainer
var _plein_: Control ## tout ce qui decrit une bete
var _sans: Control ## explication quand il n'y en a aucune
var _milieu: Control
var _droite: Control
var _photo: Control
var _ordres := {}
var _nom_b: Button
var _champ: LineEdit
var _repas: Control
var _repas_n := ""
var _monter: Button
var _selle: Button
var _lacher: Button
var _mot := "" ## pourquoi la derniere demande n'est pas partie
var _mot_la := "" ## ou l'ecrire : ordre, repas ou selle
var _mot_t := 0.0
var _t := 0.0
var _change := false

## Un aliment ou un soin : son image et combien il en reste dans le sac.
class Bouchee extends Control:
	var ecran: Control
	var id := ""
	var aime := false
	var _s := false
	func _ready() -> void:
		focus_mode = FOCUS_ALL
		mouse_default_cursor_shape = CURSOR_POINTING_HAND
		mouse_entered.connect(func(): _s = true; ecran.dire_bouchee(self); queue_redraw())
		mouse_exited.connect(func(): _s = false; ecran.bulle_non(self); queue_redraw())
		focus_entered.connect(func(): ecran.dire_bouchee(self); queue_redraw())
		focus_exited.connect(func(): ecran.bulle_non(self); queue_redraw())
	func _draw() -> void:
		var ci := get_canvas_item()
		var n := B.compte(id)
		var r := Rect2(Vector2.ZERO, Vector2(size.x, size.x))
		So.pave(ci, r, So.CHOISI if _s and n > 0 else So.CASE, So.COIN, 2 if has_focus(true) else 0)
		So.image(ci, id, r.grow(-8), 1.0 if n > 0 else .3)
		if aime:
			So.picto(ci, "vie", Rect2(r.end.x - 21, 5, 16, 16), Color(So.ENCRE, 1.0 if n > 0 else .5))
		So.ecrit(ci, Vector2(size.x * .5, size.x + 4), W.nb(n), 18, So.ENCRE if n > 0 else So.DOUX, 1, 600)
	func _gui_input(e: InputEvent) -> void:
		if (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT) or e.is_action_pressed("ui_accept"):
			accept_event()
			grab_focus(e is InputEventMouseButton)
			ecran.donner(id)

func _regler() -> void:
	super()
	nom = "compagnons"
	titre = "Compagnons"
func _construire() -> void:
	scene.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_plein_ = _calque()
	_sans = _calque()
	_mettre(_plein_, W.toile(Vector2(420, 40), _dessine_tete), Rect2(64, 116, 420, 40))
	_liste = W.vb(4)
	_defil = W.defile(_liste)
	_liste.get_parent().add_theme_constant_override("margin_top", 0)
	_mettre(_plein_, _defil, Rect2(60, 160, 436, 676))
	_milieu = _mettre(_plein_, W.toile(Vector2(ML, 740), _dessine_milieu), Rect2(MX, 104, ML, 740))
	_droite = _mettre(_plein_, W.toile(Vector2(FL, 500), _dessine_droite), Rect2(FX, 104, FL, 500))
	_photo = _mettre(_plein_, W.toile(Vector2(148, 148), func(t: Control): Peau.image(t.get_canvas_item(), B.portrait(fiche().get("kind", "")), Rect2(Vector2.ZERO, t.size))), Rect2(MX - 6, 112, 148, 148))
	_nom_b = W.btn("Renommer", _renommer, "", "Plat")
	_mettre(_plein_, _nom_b, Rect2(MX + ML - 112, 116, 112, 40))
	for i in ORDRES.size():
		var o: String = ORDRES[i]
		var b := El.btn(B.D().ORDRES[o] if B.D() else o, _ordonner.bind(o))
		b.toggle_mode = true
		b.pressed.connect(_maj_boutons)
		_ordres[o] = _mettre(_plein_, b, Rect2(MX + i * 155, 464, 147, 48))
	_repas = Control.new()
	_repas.mouse_filter = MOUSE_FILTER_IGNORE
	_mettre(_plein_, _repas, Rect2(MX, 580, ML, 100))
	_lacher = _mettre(_plein_, El.btn("Relâcher", _relacher), Rect2(FX, 788, FL, 48)) as Button
	_selle = _mettre(_plein_, El.btn("Poser la selle", func(): _suite("selle", B.seller(fiche()))), Rect2(FX, 732, FL, 48)) as Button
	_monter = _mettre(_plein_, El.btn("Monter", _en_selle, true), Rect2(FX, 676, FL, 48)) as Button
	_expliquer()
	if B.D():
		B.D().change.connect(func(_c): _change = true)
	choisi = int(args.get("cid", choisi))
	_ranger()
	var b: Control = _lignes.get(choisi)
	if b:
		premier_focus(b)
		_voir.call_deferred(b)
func _voir(b: Control) -> void:
	await get_tree().process_frame
	if is_instance_valid(b):
		_defil.ensure_control_visible(b)
func _calque() -> Control:
	var c := Control.new()
	c.mouse_filter = MOUSE_FILTER_IGNORE
	return poser(c, Rect2(0, 0, 1600, 900))
static func _mettre(p: Control, c: Control, r: Rect2) -> Control:
	p.add_child(c)
	c.position = r.position
	c.custom_minimum_size = r.size
	c.size = r.size
	return c
func fiche() -> Dictionary: return B.D().fiches.get(choisi, {}) if B.D() else {}

# ------------------------------------------------------------------ liste
func _ranger() -> void: ## l'ordre ne bouge pas sous la souris : seules les nouvelles s'ajoutent
	var l := B.miennes().map(func(f): return f.cid)
	var a := _ids.filter(func(c): return c in l) + l.filter(func(c): return not c in _ids)
	if a != _ids or _lignes.is_empty():
		_ids = a
		W.vider(_liste)
		_lignes.clear()
		for cid in _ids:
			var b := Button.new()
			b.theme_type_variation = "Ligne"
			b.toggle_mode = true
			b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
			b.custom_minimum_size = Vector2(416, 72)
			b.draw.connect(_dessine_ligne.bind(b, cid))
			b.focus_entered.connect(choisir.bind(cid))
			b.pressed.connect(func(): Sfx.play("clic", -6); choisir(cid))
			_liste.add_child(b)
			_lignes[cid] = b
	if not choisi in _ids:
		choisi = _ids[0] if _ids else 0
		if _ids and is_inside_tree() and get_viewport().gui_get_focus_owner() == null:
			premier_focus(_lignes[choisi])
	_plein_.visible = not _ids.is_empty()
	_sans.visible = _ids.is_empty()
	choisir(choisi)
func choisir(cid: int) -> void:
	if cid != choisi:
		_mot_la = ""
		_fin_nom()
	choisi = cid
	for c in _lignes:
		_lignes[c].set_pressed_no_signal(c == cid)
	_maj_repas()
	_maj_boutons()
func maj() -> void:
	if _plein_ == null or Game.player == null:
		return
	_ranger()
func _process(dt: float) -> void:
	super(dt)
	_t -= dt
	_mot_t -= dt
	if _change:
		_change = false
		_ranger()
		_t = 0
	if _t <= 0: # la vie et la distance vivent pendant qu'on regarde
		_t = .2
		if _mot_t <= 0:
			_mot_la = ""
		_maj_boutons()
func _dessine_tete(t: Control) -> void:
	var ci := t.get_canvas_item()
	So.ecrit(ci, Vector2(8, 4), "%d compagnon%s" % [_ids.size(), "s" if _ids.size() > 1 else ""], 24, So.ENCRE, 0, 600)
	So.ecrit(ci, Vector2(410, 9), "%d sur %d dans la troupe" % [B.D().actifs(B.D().nom_de(Net.me())), B.D().max_actifs()], 18, So.DOUX, 2)
func _dessine_ligne(b: Button, cid: int) -> void:
	var f: Dictionary = B.D().fiches.get(cid, {})
	if f.is_empty():
		return
	var ci := b.get_canvas_item()
	var ko: bool = f.terre > 0.0
	Peau.image(ci, B.portrait(f.kind), Rect2(6, 6, 60, 60), Color(1, 1, 1, .5 if ko else 1.0))
	var ou := B.ou(f)
	var w := So.ecrit(ci, Vector2(404, 13), ou, 18, So.DOUX, 2)
	So.ecrit(ci, Vector2(78, 11), So.court(f.nom, 20, 318 - w, 600), 20, So.ENCRE, 0, 600)
	var n := So.ecrit(ci, Vector2(404, 40), "Niveau %d" % f.niv, 17, So.DOUX, 2)
	So.ecrit(ci, Vector2(78, 36), So.court(B.etat(f) if ko or f.nom == B.def(f.kind).n else B.espece(f), 17, 316 - n), 17, So.DANGER if ko else So.DOUX)
	So.jauge(ci, Rect2(78, 61, 150, 4), B.vie(f), So.DANGER if B.vie(f) < .35 else So.ENCRE)
	So.jauge(ci, Rect2(238, 61, 80, 4), f.faim / 100.0, So.DANGER if f.faim < 15 else So.DOUX)

# ------------------------------------------------------------------ fiche
func _dessine_milieu(t: Control) -> void:
	var ci := t.get_canvas_item()
	So.trait_v(ci, Vector2(-32, 12), 720)
	So.trait_v(ci, Vector2(FX - MX - 32, 12), 720)
	var f := fiche()
	if f.is_empty():
		return
	if _champ == null:
		So.ecrit(ci, Vector2(164, 12), So.court(f.nom, 32, ML - 164 - 128, 600), 32, So.ENCRE, 0, 600)
	So.ecrit(ci, Vector2(164, 62), "%s, niveau %d" % [B.espece(f), f.niv], 20, So.DOUX)
	var e := B.etat(f)
	var ou := B.ou(f)
	So.ecrit(ci, Vector2(164, 94), e if f.cav else "%s, %s" % [e, "au loin" if ou == "loin" else "à " + ou], 20, So.DANGER if f.terre > 0 else So.ENCRE)
	var m: float = B.D().max_hp(f)
	var x := B.xp_max(f)
	var y := 180.0
	for l in [["Vie", B.vie(f), "%s sur %s" % [W.nb(ceili(f.hp)), W.nb(roundi(m))], B.vie(f) < .35], ["Faim", f.faim / 100.0, W.pc(f.faim / 100.0), f.faim < 15.0],
			["Expérience", 1.0 if f.niv >= B.D().NIV_MAX else f.xp / x if x > 0 else 0.0, "Niveau maximum" if f.niv >= B.D().NIV_MAX else "%s sur %s" % [W.nb(int(f.xp)), W.nb(int(x))] if x > 0 else W.nb(int(f.xp)), false]]:
		So.ecrit(ci, Vector2(0, y), l[0], 19, So.DOUX)
		So.jauge(ci, Rect2(124, y + 9, ML - 124 - 170, 6), l[1], So.DANGER if l[3] else So.ENCRE)
		So.ecrit(ci, Vector2(ML, y), l[2], 19, So.DANGER if l[3] else So.ENCRE, 2, 600)
		y += 42
	So.ecrit(ci, Vector2(0, 328), "Ordre", 18, So.DOUX)
	So.ecrit(ci, Vector2(0, 444), "Nourrir et soigner", 18, So.DOUX)
	var r := B.pourquoi_pas_nourrir(f)
	var s := _mot if _mot_la == "repas" else r + "." if r != "" else "Son préféré est marqué d'un cœur et compte double."
	So.ecrit(ci, Vector2(0, 582), So.court(s, 18, ML), 18, So.ENCRE if _mot_la == "repas" else So.DOUX)
	if _mot_la == "ordre":
		So.ecrit(ci, Vector2(ML, 328), So.court(_mot, 18, ML - 70), 18, So.ENCRE, 2)
func _dessine_droite(t: Control) -> void:
	var ci := t.get_canvas_item()
	var f := fiche()
	if f.is_empty():
		return
	var d := B.def(f.kind)
	var y := 16.0
	var l := [["Dégâts", str(roundi(B.D().degats(f)))], ["Vitesse", "%s m/s" % W.dec(B.vitesse(f))], ["Régime", B.regime(f.kind)], ["Danger", "%d sur 5" % B.danger(f.kind)]]
	if B.monture(f.kind) != "":
		l.append(["Monture", B.monture(f.kind)])
		l.append(["Selle", "Posée" if f.selle != "" else Data.item_name(d.selle)])
	else:
		l.append(["Monture", "Trop petite"])
		if B.talent(f.kind) != "":
			l.append(["Pour toi", B.talent(f.kind)])
	for e in l:
		var w := So.ecrit(ci, Vector2(0, y), e[0], 19, So.DOUX)
		So.ecrit(ci, Vector2(FL, y), So.court(e[1], 19, FL - w - 12, 600), 19, So.ENCRE, 2, 600)
		So.trait_h(ci, Vector2(0, y + 33), FL)
		y += 44
	if B.talent(f.kind) != "":
		So.ecrit(ci, Vector2(0, y + 4), "Tant qu'elle te suit.", 18, So.DOUX)
	elif B.monture(f.kind) != "" and _raison() != "":
		So.ecrit(ci, Vector2(0, y + 4), So.court(_raison() + ".", 18, FL), 18, So.DOUX)
func _raison() -> String: ## ce qui empeche de monter
	var f := fiche()
	var s := B.pourquoi_pas_seller(f) if f.selle == "" else ""
	return "" if Game.player.mount == f.cid else s if s != "" else B.pourquoi_pas_monter(f)
func _maj_boutons() -> void:
	var f := fiche()
	if not f.is_empty():
		for o in _ordres:
			var b: Button = _ordres[o]
			b.set_pressed_no_signal(f.ordre == o)
			b.disabled = f.terre > 0.0
		var m := B.monture(f.kind) != ""
		var moi: bool = Game.player.mount == f.cid
		_monter.visible = m
		_selle.visible = m
		_monter.text = "Descendre" if moi else "Monter"
		_monter.disabled = not moi and B.pourquoi_pas_monter(f) != ""
		_selle.text = "Poser la selle" if f.selle == "" else "Retirer la selle"
		_selle.disabled = B.pourquoi_pas_seller(f) != ""
		_lacher.disabled = f.cav != 0
		for b in [_monter, _selle, _lacher]:
			b.mouse_default_cursor_shape = CURSOR_ARROW if b.disabled else CURSOR_POINTING_HAND
	for c in _plein_.get_children():
		c.queue_redraw()
	for c in _lignes.values() + _repas.get_children():
		c.queue_redraw()
func _maj_repas() -> void: ## refait seulement quand l'espece change : le clavier garde sa place
	var f := fiche()
	if f.is_empty() or f.kind == _repas_n:
		return
	_repas_n = f.kind
	W.vider(_repas)
	var i := 0
	for id in B.aliments(f.kind) + B.D().SOINS.keys():
		var b := Bouchee.new()
		b.ecran = self
		b.id = id
		b.aime = id == B.def(f.kind).prefere
		b.custom_minimum_size = Vector2(68, 94)
		b.size = b.custom_minimum_size
		b.position = Vector2(i * 77, 0)
		_repas.add_child(b)
		i += 1
func dire_bouchee(b: Bouchee) -> void:
	var f := fiche()
	if f.is_empty():
		return
	var l := [[Data.item_name(b.id), 22, "accent"], [B.apport(f, b.id), 17, "encre"]]
	if b.aime:
		l.append(["Son préféré", 17, "encre"])
	l.append(["Dans le sac : %s" % W.nb(B.compte(b.id)), 17, "doux"])
	bulle(b, l)

# ------------------------------------------------------------------ actions
func _suite(la: String, r: String) -> void: ## r : pourquoi ce n'est pas possible
	_mot_la = la if r != "" else ""
	_mot = r + "."
	_mot_t = 5.0
	if r != "":
		Sfx.play("clic", -6, .6)
	_maj_boutons()
func _ordonner(o: String) -> void: _suite("ordre", B.ordonner([fiche()], o) if fiche() else "")
func donner(id: String) -> void: _suite("repas", B.nourrir(fiche(), id))
func _en_selle() -> void:
	var r := B.monter(fiche())
	if r == "":
		fermer()
	else:
		_suite("selle", r)
func _relacher() -> void:
	var f := fiche()
	demander("Relâcher %s ?" % f.nom, "Elle redevient sauvage%s et ne reviendra pas." % (", te rend sa selle" if f.selle != "" else ""), "Annuler", "Relâcher", func():
		B.D().relacher(f.cid)
		premier_focus.call_deferred(_lignes.get(choisi)))
func _renommer() -> void:
	var f := fiche()
	if f.is_empty() or _champ:
		return
	_attend = "nom"
	_champ = El.champ(f.nom, "Son nom", 20)
	_mettre(_plein_, _champ, Rect2(MX + 156, 110, ML - 156, 48))
	_nom_b.visible = false
	_champ.text_submitted.connect(func(t: String):
		if t.strip_edges() != "":
			B.D().nommer(f.cid, t)
		_fin_nom()
		_nom_b.grab_focus())
	_champ.focus_exited.connect(func(): if _champ: _champ.text_submitted.emit(_champ.text))
	_champ.grab_focus()
	_champ.select_all()
	_maj_boutons()
func _fin_nom() -> void:
	if _champ == null:
		return
	var c := _champ
	_champ = null
	c.queue_free()
	_nom_b.visible = true
	set_deferred("_attend", "")
	_maj_boutons()
func _input(e: InputEvent) -> void:
	super(e)
	if _champ and e.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_fin_nom()
		_nom_b.grab_focus()

# ------------------------------------------------------------------ aucune bete : comment faire
func _expliquer() -> void:
	_mettre(_sans, El.txt("Aucun compagnon pour l'instant", 32, So.ENCRE, 600), Rect2(64, 124, 900, 40))
	_mettre(_sans, El.para("Toutes les espèces s'apprivoisent. Une fois à toi, une bête te suit, se bat à tes côtés ou garde ta maison. Les plus grandes se montent.", 860, 20), Rect2(64, 176, 860, 60))
	var i := 0
	for e in etapes():
		var x := 64.0 + i * 500
		var im: String = e[0]
		_mettre(_sans, W.toile(Vector2(104, 104), func(t: Control): So.image(t.get_canvas_item(), im, Rect2(Vector2.ZERO, t.size))), Rect2(x - 6, 290, 104, 104))
		_mettre(_sans, El.txt(e[1], 24, So.ENCRE, 600), Rect2(x, 414, 440, 30))
		_mettre(_sans, El.para(e[2], 430, 20), Rect2(x, 452, 430, 140))
		i += 1
	_mettre(_sans, El.btn("Voir le bestiaire", func(): hud.ouvrir("journal", {"page": "bestiaire"})), Rect2(64, 640, 260, 48))
	_mettre(_sans, El.btn("Compétences de dressage", func(): hud.ouvrir("competences", {"id": "d_confiance"})), Rect2(340, 640, 300, 48))
static func etapes() -> Array:
	var k := Settings.key_name("interagir")
	return [["baies", "Approche-la", "Une bête qui ne mord pas se laisse approcher si tu marches lentement ou accroupi, sa nourriture en main."],
		["bola", "Ou retiens-la", "Les autres te dévoreraient. Une bola ou un piège les retient un moment. Des flèches soporifiques endorment même les plus grandes."],
		["viande_crue", "Nourris-la", "Regarde-la, un aliment qu'elle aime en main, et appuie sur %s. Recommence jusqu'à ce qu'elle te fasse confiance." % k]]
