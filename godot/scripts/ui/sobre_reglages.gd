extends "res://scripts/ui/sobre_ecran.gd"
## Reglages : Image, Son, Jeu, Touches. Meme ecran depuis le menu et en pleine partie.
const Touches := preload("res://scripts/ui/sobre_touches.gd")
const PAGES := ["Image", "Son", "Jeu", "Touches"]
const HABILLAGES := [["sobre", "Sobre"], ["archipel", "Archipel voxel (ancienne interface)"]]
const CONSIGNE := "Clique sur une touche, puis appuie sur la nouvelle."
static var page := "Image"
var _zone: Control
var _btn: Button
var _note: Label
func _regler() -> void:
	super()
	nom = "reglages"
	titre = "Réglages"
func _construire() -> void:
	var gr := ButtonGroup.new()
	for i in PAGES.size():
		var p: String = PAGES[i]
		var b := El.entree(p, _aller.bind(p), gr, page == p)
		poser(b, Rect2(64, 124 + i * 56, 220, 48))
		if page == p:
			b.grab_focus.call_deferred(true)
	_page()
func _aller(p: String) -> void:
	page = p
	_attend = ""
	_page()
func _page() -> void:
	if is_instance_valid(_zone):
		_zone.queue_free()
	if page == "Touches":
		_touches()
		return
	var v := W.vb(4)
	_zone = defiler(v, Rect2(352, 114, 900, 730))
	var s := Settings.v
	var pc := func(x): return "%d %%" % roundi(x * 100)
	match page:
		"Image":
			v.add_child(El.reglage("Qualité", El.Choix.new(["Automatique", "Basse", "Moyenne", "Haute", "Ultra"], 0 if s.auto else int(s.qualite) + 1, func(i): s.auto = i == 0; Settings.put("qualite", i - 1 if i > 0 else int(s.qualite))), "Automatique : l'image s'allège seule si le jeu ralentit."))
			v.add_child(El.reglage("Résolution du monde", El.glissiere(.5, 1.0, .05, s.echelle, pc, func(x): Settings.put("echelle", x)), "Baisse-la si le jeu rame, les textes restent nets."))
			v.add_child(El.reglage("Distance de vue", El.glissiere(.5, 1.6, .1, s.distance, pc, func(x): Settings.put("distance", x))))
			v.add_child(El.reglage("Champ de vision", El.glissiere(60, 110, 1, s.fov, func(x): return "%d°" % int(x), func(x): Settings.put("fov", int(x)))))
			v.add_child(El.reglage("Ombres", El.Bascule.new(s.ombres, func(x): Settings.put("ombres", x))))
			v.add_child(El.reglage("Plein écran", El.Bascule.new(s.plein_ecran, func(x): Settings.put("plein_ecran", x))))
			v.add_child(El.reglage("Synchronisation verticale", El.Bascule.new(s.vsync, func(x): Settings.put("vsync", x)), "Évite les images déchirées."))
			var t := range(80, 150, 10)
			v.add_child(El.reglage("Taille de l'interface", El.Choix.new(t.map(func(x): return "%d %%" % x), t.find(roundi(s.interface * 10) * 10), func(i): Settings.put("interface", t[i] / 100.0)), "Barres et textes affichés pendant le jeu."))
			v.add_child(El.reglage("Interface", El.Choix.new(HABILLAGES.map(func(h): return h[1]), 0, _habiller, 380)))
		"Son":
			for e in [["Volume général", "volume"], ["Musique", "musique"], ["Effets", "effets"], ["Ambiance", "ambiance"]]:
				v.add_child(El.reglage(e[0], El.glissiere(0, 1, .05, s.get(e[1], 1.0), pc, func(x): Settings.put(e[1], x))))
		"Jeu":
			var n := El.champ(s.nom, "Survivant", 20, 300)
			n.text_changed.connect(func(t): Settings.put("nom", t.strip_edges() if t.strip_edges() != "" else "Survivant"))
			v.add_child(El.reglage("Ton nom", n, "Les autres joueurs le voient."))
			v.add_child(El.reglage("Sensibilité de la souris", El.glissiere(.05, 1.0, .01, s.sensibilite, func(x): return W.dec(x, 2), func(x): Settings.put("sensibilite", x))))
			v.add_child(El.reglage("Inverser la souris de haut en bas", El.Bascule.new(s.inverser_y, func(x): Settings.put("inverser_y", x))))
			if Net.is_host():
				v.add_child(El.reglage("Difficulté", El.Choix.new(W.DIFFICULTES.map(func(e): return e[0]), int(s.difficulte), func(i): Settings.put("difficulte", i)), "De la partie en cours, sinon de la prochaine."))
			v.add_child(El.reglage("Marque-page du tutoriel", El.Bascule.new(s.get("signet", true), func(x): Settings.put("signet", x)), "Sa touche reste active quand il est caché."))
			v.add_child(El.reglage("Conseils en jeu", El.Bascule.new(s.get("conseils", true), func(x): Settings.put("conseils", x)), "Une seule fois chacun, au bon moment."))
			v.add_child(El.reglage("Afficher le viseur", El.Bascule.new(s.get("viseur", true), func(x): Settings.put("viseur", x))))
func _habiller(i: int) -> void:
	for k in Peau.PEAUX.size():
		if Peau.PEAUX[k].id == HABILLAGES[i][0]:
			Peau.choisir.call_deferred(k)

# ------------------------------------------------------------------ touches
func _touches() -> void:
	_zone = Control.new()
	_zone.mouse_filter = MOUSE_FILTER_IGNORE
	poser(_zone, Rect2(0, 0, 1600, 900))
	var h := W.hb(44)
	var d := W.defile(h)
	h.get_parent().add_theme_constant_override("margin_top", 4)
	_zone.add_child(d)
	d.position = Vector2(352, 116)
	d.size = Vector2(1200, 652)
	for c in Touches.colonnes():
		var v := W.vb(0)
		h.add_child(W.plein(v, true, false))
		for g in c:
			if v.get_child_count():
				v.add_child(_vide(26))
			v.add_child(El.txt(g[0], 24, So.ENCRE, 600))
			v.add_child(_vide(8))
			for a in g[1]:
				var l := W.hb(10)
				l.custom_minimum_size.y = 48
				l.add_child(W.plein(El.txt(Touches.nom(a), 19, So.DOUX), true, false))
				l.get_child(0).size_flags_vertical = SIZE_SHRINK_CENTER
				var b := El.btn(Settings.key_name(a), func(): pass, false, 124)
				b.custom_minimum_size.y = 40
				b.size_flags_vertical = SIZE_SHRINK_CENTER
				b.set_meta("action", a)
				b.pressed.connect(_ecoute.bind(a, b))
				l.add_child(b)
				v.add_child(l)
				v.add_child(El.trait_())
	_note = El.txt(CONSIGNE, 19, So.DOUX)
	_zone.add_child(_note)
	_note.position = Vector2(356, 800)
	var o := El.btn("Rétablir les touches d'origine", func(): Settings.touches_origine(); _relire(); _note.text = "Touches d'origine rétablies.")
	_zone.add_child(o)
	o.position = Vector2(1256, 788)
	o.size = Vector2(280, 48)
func _relire() -> void:
	for b in _zone.find_children("*", "Button", true, false):
		if b.has_meta("action"):
			b.text = Settings.key_name(b.get_meta("action"))
func _ecoute(a: String, b: Button) -> void:
	_relire()
	_attend = a
	_btn = b
	b.text = "Appuie…"
	_note.text = "Appuie sur la touche pour « %s ». Échap annule." % Touches.nom(a)
func _input(e: InputEvent) -> void:
	super(e)
	if _attend == "" or _attend == "question":
		return
	var code := 0
	if e is InputEventKey and e.pressed and not e.echo:
		code = e.physical_keycode if e.physical_keycode else e.keycode
	elif e is InputEventMouseButton and e.pressed and not e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		code = -e.button_index
		var vise := get_viewport().gui_get_hovered_control()
		if code == -MOUSE_BUTTON_LEFT and vise is Button and vise != _btn: # il a change d'avis : le clic va au bouton vise
			_attend = ""
			_relire()
			_note.text = CONSIGNE
			return
	if code == 0:
		return
	get_viewport().set_input_as_handled()
	_note.text = CONSIGNE
	if code != KEY_ESCAPE:
		var autre := Settings.attribuer(_attend, code)
		if autre == "!":
			_note.text = "Touche réservée : 1 à 9 pour les raccourcis, Entrée pour discuter à plusieurs."
		elif autre != "": # echange : deux actions ne partagent jamais une touche
			_note.text = "Échangée avec « %s », maintenant sur %s." % [Touches.nom(autre), Settings.key_name(autre)]
	set_deferred("_attend", "")
	_relire()
