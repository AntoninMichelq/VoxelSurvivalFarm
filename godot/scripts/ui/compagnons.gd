extends "res://scripts/ui/fenetre.gd"
## Compagnons, ecran commun aux habillages illustres : la liste a gauche, la bete choisie a droite. Le Sobre a le sien.
const B := preload("res://scripts/ui/betes.gd")
const Etapes := preload("res://scripts/ui/sobre_compagnons.gd")
const ORDRES := ["suivre", "rester", "garder", "libre"]
static var choisi := 0
var _ids := []
var _lignes := {} ## cid -> bouton
var _liste: VBoxContainer
var _corps: HBoxContainer
var _sans: Control
var _haut: Control
var _nom: LineEdit
var _ordres := {}
var _repas: HBoxContainer
var _repas_n := ""
var _monter: Button
var _selle: Button
var _lacher: Button
var _mot: Label
var _compte: Label
var _mot_t := 0.0
var _sur_t := 0.0 ## « Vraiment ? » attend une seconde pression
var _t := 0.0
var _change := false
func _regler() -> void:
	nom = "compagnons"
	titre = "Compagnons"
	icone = "patte"
	taille = Vector2(1360, 780)
func _construire() -> void:
	_compte = W.txt("", 18, "titre")
	tete.add_child(_compte)
	tete.move_child(_compte, 3)
	_corps = W.hb(20)
	corps.add_child(W.plein(_corps))
	_liste = W.vb(6)
	var s := W.defile(_liste)
	s.size_flags_horizontal = SIZE_FILL
	s.custom_minimum_size.x = 420
	_corps.add_child(s)
	var v := W.vb(10)
	_corps.add_child(W.plein(W.carte(v)))
	_haut = W.toile(Vector2(780, 260), _dessine_haut)
	v.add_child(_haut)
	_nom = W.champ("", "Son nom", func(_x): pass, 380)
	_nom.max_length = 20
	_nom.position = Vector2(190, 4)
	_nom.size = Vector2(380, 44)
	_nom.text_submitted.connect(func(x: String):
		if x.strip_edges() != "": B.D().nommer(choisi, x)
		_ordres[ORDRES[0]].grab_focus())
	_haut.mouse_filter = MOUSE_FILTER_PASS
	_haut.add_child(_nom)
	v.add_child(W.txt("Ordre", 17, "doux"))
	var h := W.hb(8)
	v.add_child(h)
	for o in ORDRES:
		var b := W.btn(B.D().ORDRES[o] if B.D() else o, func(): _suite(B.ordonner([fiche()], o)), B.PICTOS[o], "Onglet")
		b.toggle_mode = true
		_ordres[o] = b
		h.add_child(b)
	v.add_child(W.txt("Nourrir et soigner", 17, "doux"))
	_repas = W.hb(6)
	v.add_child(_repas)
	_mot = W.para("", 17, "doux")
	_mot.custom_minimum_size.y = 26
	v.add_child(_mot)
	v.add_child(W.esp())
	h = W.hb(10)
	v.add_child(h)
	_monter = W.btn("Monter", _en_selle, "fleche", "", 20)
	_selle = W.btn("Poser la selle", func(): _suite(B.seller(fiche())), "", "", 20)
	_lacher = W.btn("Relâcher", _relacher, "", "", 20)
	for b in [_monter, _selle, _lacher]:
		b.custom_minimum_size.x = 190
		h.add_child(b)
	_sans = W.vb(20)
	_sans.add_child(W.txt("Aucun compagnon pour l'instant", 28, "accent", true))
	_sans.add_child(W.para("Toutes les espèces s'apprivoisent. Une fois à toi, une bête te suit, se bat à tes côtés ou garde ta maison. Les plus grandes se montent.", 19))
	for e in Etapes.etapes():
		var l := W.hb(18)
		l.add_child(W.img_objet(e[0], 72))
		var c := W.vb(2)
		c.add_child(W.txt(e[1], 22, "encre", true))
		c.add_child(W.para(e[2], 18))
		l.add_child(W.plein(c, true, false))
		_sans.add_child(l)
	h = W.hb(12)
	h.add_child(W.btn("Compétences de dressage", func(): hud.ouvrir("competences", {"id": "d_confiance"}), "arbre"))
	_sans.add_child(h)
	corps.add_child(W.plein(_sans))
	if B.D():
		B.D().change.connect(func(_c): _change = true)
	choisi = int(args.get("cid", choisi))
	_ranger()
	if _lignes.has(choisi):
		premier_focus(_lignes[choisi])
func fiche() -> Dictionary: return B.D().fiches.get(choisi, {}) if B.D() else {}
func _ranger() -> void:
	var l := B.miennes().map(func(f): return f.cid)
	var a := _ids.filter(func(c): return c in l) + l.filter(func(c): return not c in _ids)
	if a != _ids:
		_ids = a
		W.vider(_liste)
		_lignes.clear()
		for cid in _ids:
			var b := W.btn("", choisir.bind(cid), "", "Onglet")
			b.toggle_mode = true
			b.custom_minimum_size = Vector2(394, 76)
			b.focus_entered.connect(choisir.bind(cid))
			var t := W.toile(Vector2(394, 76), _dessine_ligne.bind(cid))
			b.add_child(t)
			_liste.add_child(b)
			_lignes[cid] = b
	if not choisi in _ids:
		choisi = _ids[0] if _ids else 0
	_corps.visible = not _ids.is_empty()
	_sans.visible = _ids.is_empty()
	choisir(choisi)
func choisir(cid: int) -> void:
	choisi = cid
	for c in _lignes:
		_lignes[c].set_pressed_no_signal(c == cid)
	var f := fiche()
	if f.is_empty():
		return
	if not _nom.has_focus():
		_nom.text = f.nom
	if f.kind != _repas_n:
		_repas_n = f.kind
		W.vider(_repas)
		for id in B.aliments(f.kind) + B.D().SOINS.keys():
			_repas.add_child(_bouchee(id, id == B.def(f.kind).prefere))
	_maj_vivant()
func _bouchee(id: String, aime: bool) -> Button:
	var b := W.btn("", func(): _suite(B.nourrir(fiche(), id)))
	b.custom_minimum_size = Vector2(76, 84)
	b.add_child(W.toile(Vector2(76, 84), func(t: Control):
		var ci := t.get_canvas_item()
		var n := B.compte(id)
		W.objet(ci, id, Rect2(12, 6, 52, 52), 1.0 if n > 0 else .35)
		if aime: Peau.icone(ci, "vie", Rect2(54, 6, 16, 16), Peau.col("accent"))
		Peau.texte(ci, Vector2(38, 76), W.nb(n), 17, b.get_theme_color("font_color"), 1)))
	var f := func(): bulle(b, [[Data.item_name(id), 20, "accent"], [B.apport(fiche(), id), 17, "encre"], ["Son préféré, compte double" if aime else "", 17, "encre"], ["Dans le sac : %s" % W.nb(B.compte(id)), 17, "doux"]].filter(func(e): return e[0] != ""))
	for s in [b.mouse_entered, b.focus_entered]: s.connect(f)
	for s in [b.mouse_exited, b.focus_exited]: s.connect(func(): bulle_non(b))
	return b
func maj() -> void:
	if Game.player and _liste:
		_ranger()
func _process(dt: float) -> void:
	super(dt)
	_t -= dt
	_mot_t -= dt
	_sur_t -= dt
	if _change:
		_change = false
		_ranger()
	if _t <= 0:
		_t = .2
		_maj_vivant()
func _maj_vivant() -> void:
	var f := fiche()
	if f.is_empty():
		return
	_compte.text = "%d sur %d dans la troupe" % [B.D().actifs(B.D().nom_de(Net.me())), B.D().max_actifs()]
	for o in _ordres:
		_ordres[o].set_pressed_no_signal(f.ordre == o)
		_ordres[o].disabled = f.terre > 0.0
	var m := B.monture(f.kind) != ""
	var moi: bool = Game.player.mount == f.cid
	_monter.visible = m
	_selle.visible = m
	_monter.text = "Descendre" if moi else "Monter"
	_monter.disabled = not moi and B.pourquoi_pas_monter(f) != ""
	_selle.text = "Poser la selle" if f.selle == "" else "Retirer la selle"
	_selle.disabled = B.pourquoi_pas_seller(f) != ""
	_lacher.text = "Vraiment ?" if _sur_t > 0 else "Relâcher"
	_lacher.disabled = f.cav != 0
	if _mot_t <= 0:
		var s := B.pourquoi_pas_seller(f) if f.selle == "" and m else ""
		var r := B.pourquoi_pas_nourrir(f)
		_mot.text = r + "." if r != "" else s + "." if s != "" else "Le cœur marque son aliment préféré."
	_haut.queue_redraw()
	for b in _lignes.values() + _repas.get_children():
		b.get_child(0).queue_redraw()
func _suite(r: String) -> void:
	if r != "":
		_mot.text = r + "."
		_mot_t = 5.0
	_maj_vivant()
func _en_selle() -> void:
	var r := B.monter(fiche())
	if r == "": fermer()
	else: _suite(r)
func _relacher() -> void:
	if _sur_t > 0:
		_sur_t = 0
		B.D().relacher(choisi)
		return
	_sur_t = 3.0
	_maj_vivant()
func _dessine_ligne(t: Control, cid: int) -> void:
	var f: Dictionary = B.D().fiches.get(cid, {})
	if f.is_empty():
		return
	var ci := t.get_canvas_item()
	var b: Button = _lignes[cid]
	var c: Color = b.get_theme_color("font_pressed_color" if b.button_pressed else "font_color")
	Peau.image(ci, B.portrait(f.kind), Rect2(8, 8, 60, 60))
	Peau.texte(ci, Vector2(384, 28), B.ou(f), 17, c, 2)
	Peau.texte(ci, Vector2(78, 28), _court(f.nom, 20, 230), 20, c, 0)
	Peau.texte(ci, Vector2(78, 50), _court(B.etat(f), 17, 210), 17, c if f.terre <= 0 else Color("#ffb3a6") if c.get_luminance() > .5 else Peau.col("mal"))
	Peau.texte(ci, Vector2(384, 50), "Niveau %d" % f.niv, 17, c, 2)
	Peau.jauge(ci, Rect2(78, 58, 200, 9), B.vie(f), Peau.col("vie"))
	Peau.jauge(ci, Rect2(290, 58, 94, 9), f.faim / 100.0, Peau.col("faim"))
static func _court(t: String, z: float, w: float) -> String:
	if Peau.largeur(t, z) <= w: return t
	while t.length() > 1 and Peau.largeur(t + "…", z) > w: t = t.left(-1)
	return t + "…"
func _dessine_haut(t: Control) -> void:
	var f := fiche()
	if f.is_empty():
		return
	var ci := t.get_canvas_item()
	var d := B.def(f.kind)
	var e := Peau.col("encre")
	var q := Peau.col("doux")
	Peau.image(ci, B.portrait(f.kind), Rect2(0, 0, 170, 170))
	Peau.texte(ci, Vector2(190, 78), "%s, niveau %d" % [B.espece(f), f.niv], 20, e)
	var ou := B.ou(f)
	Peau.texte(ci, Vector2(190, 104), B.etat(f) if f.cav else "%s, %s" % [B.etat(f), "au loin" if ou == "loin" else "à " + ou], 18, Peau.col("mal") if f.terre > 0 else q)
	var x := B.xp_max(f)
	var y := 134.0
	for l in [["Vie", B.vie(f), "%s sur %s" % [W.nb(ceili(f.hp)), W.nb(roundi(B.D().max_hp(f)))], "vie"], ["Faim", f.faim / 100.0, W.pc(f.faim / 100.0), "faim"],
			["Expérience", 1.0 if f.niv >= B.D().NIV_MAX else f.xp / x if x > 0 else 0.0, "Maximum" if f.niv >= B.D().NIV_MAX else "%s sur %s" % [W.nb(int(f.xp)), W.nb(int(x))] if x > 0 else W.nb(int(f.xp)), "accent"]]:
		Peau.texte(ci, Vector2(190, y), l[0], 17, q)
		Peau.jauge(ci, Rect2(300, y - 12, 290, 12), l[1], Peau.col(l[3]))
		Peau.texte(ci, Vector2(604, y), l[2], 17, e)
		y += 26
	y = 218
	var k := 0
	for l in [["Dégâts", str(roundi(B.D().degats(f)))], ["Vitesse", "%s m/s" % W.dec(B.vitesse(f))], ["Danger", "%d sur 5" % B.danger(f.kind)],
			["Monture", B.monture(f.kind) if B.monture(f.kind) != "" else "Trop petite"], ["Selle", "Posée" if f.selle != "" else Data.item_name(d.get("selle", ""))] if d.has("selle") else ["Pour toi", B.talent(f.kind)]]:
		var o := Vector2([0, 200, 430][k % 3], y + 26 * (k / 3))
		Peau.texte(ci, o, l[0], 17, q)
		Peau.texte(ci, o + Vector2(Peau.largeur(l[0], 17) + 12, 0), l[1], 17, e)
		k += 1
