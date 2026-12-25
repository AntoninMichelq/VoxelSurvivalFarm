extends "res://scripts/ui/fenetre.gd"
## Reglages : image, son, commandes, jeu et choix de l'habillage. Utilisable depuis le menu et en pleine partie.
static var page := "Habillage"
const PAGES := [["Habillage", "pinceau"], ["Image", "ecran"], ["Son", "son"], ["Jeu", "main"], ["Touches", "clavier"]]
var _zone: Control
var _attend := ""
var _btn: Button
var _note: Label
func _regler() -> void:
	nom = "reglages"
	titre = "Réglages"
	icone = "roue"
	taille = Vector2(1240, 760)
func _construire() -> void:
	var h := W.hb(22)
	corps.add_child(W.plein(h))
	var g := W.vb(8)
	g.custom_minimum_size.x = 190
	h.add_child(g)
	var gr := ButtonGroup.new()
	for p in PAGES:
		var b := W.btn(p[0], func(): page = p[0]; _attend = ""; _page(), p[1], "Onglet")
		b.toggle_mode = true
		b.button_group = gr
		b.button_pressed = page == p[0]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		g.add_child(b)
		if page == p[0]:
			premier_focus(b)
	_zone = W.vb(0)
	h.add_child(W.plein(_zone))
	_page()
func _page() -> void:
	W.vider(_zone)
	var v := W.vb(14)
	_zone.add_child(W.defile(v))
	var s := Settings.v
	var pc := func(x): return "%d %%" % roundi(x * 100)
	match page:
		"Habillage":
			var g := GridContainer.new()
			g.columns = 2
			g.add_theme_constant_override("h_separation", 14)
			g.add_theme_constant_override("v_separation", 14)
			v.add_child(g)
			for k in Peau.PEAUX.size():
				if not Peau.PEAUX[k].id in ["archipel", "sobre"]: # les anciens essais ne sont plus proposes
					continue
				var b := Button.new()
				b.flat = true
				for e in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
					b.add_theme_stylebox_override(e, StyleBoxEmpty.new())
				b.custom_minimum_size = Vector2(440, 142)
				b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
				b.size_flags_horizontal = SIZE_EXPAND_FILL
				b.draw.connect(_apercu.bind(b, k))
				b.pressed.connect(func(): Sfx.play("valider"); if k != Peau.i: Peau.choisir(k))
				b.mouse_entered.connect(b.queue_redraw)
				b.mouse_exited.connect(b.queue_redraw)
				g.add_child(b)
		"Image":
			v.add_child(W.ligne("Qualité", W.choix(["Auto", "Basse", "Moyenne", "Haute", "Ultra"], 0 if s.auto else int(s.qualite) + 1, func(i): s.auto = i == 0; Settings.put("qualite", i - 1 if i > 0 else int(s.qualite))), "Auto : l'image s'allège toute seule si le jeu ralentit"))
			v.add_child(W.ligne("Résolution du monde", W.glissiere(.5, 1.0, .05, s.echelle, pc, func(x): Settings.put("echelle", x)), "Baisse-la si le jeu rame : l'interface reste nette"))
			v.add_child(W.ligne("Distance de vue", W.glissiere(.5, 1.6, .1, s.distance, pc, func(x): Settings.put("distance", x))))
			v.add_child(W.ligne("Ombres", W.bascule(s.ombres, func(x): Settings.put("ombres", x))))
			v.add_child(W.ligne("Champ de vision", W.glissiere(60, 110, 1, s.fov, func(x): return "%d°" % int(x), func(x): Settings.put("fov", int(x)))))
			v.add_child(W.ligne("Plein écran", W.bascule(s.plein_ecran, func(x): Settings.put("plein_ecran", x))))
			v.add_child(W.ligne("Synchronisation verticale", W.bascule(s.vsync, func(x): Settings.put("vsync", x)), "Évite les images déchirées"))
			v.add_child(W.ligne("Taille de l'interface", W.choix(["80 %", "90 %", "100 %", "110 %", "120 %", "130 %", "140 %"], roundi((s.interface - .8) * 10), func(i): Settings.put("interface", .8 + i * .1), 110)))
		"Son":
			for e in [["Volume général", "volume"], ["Musique", "musique"], ["Effets", "effets"], ["Ambiance", "ambiance"]]:
				v.add_child(W.ligne(e[0], W.glissiere(0, 1, .05, s.get(e[1], 1.0), pc, func(x): Settings.put(e[1], x))))
		"Jeu":
			v.add_child(W.ligne("Ton nom", W.champ(s.nom, "Survivant", func(t): Settings.put("nom", t.strip_edges().left(20) if t.strip_edges() != "" else "Survivant")), "Visible par les autres joueurs"))
			v.add_child(W.ligne("Sensibilité de la souris", W.glissiere(.05, 1.0, .01, s.sensibilite, func(x): return W.dec(x, 2), func(x): Settings.put("sensibilite", x))))
			v.add_child(W.ligne("Inverser l'axe vertical", W.bascule(s.inverser_y, func(x): Settings.put("inverser_y", x))))
			v.add_child(W.ligne("Difficulté", W.choix(W.DIFFICULTES.map(func(e): return e[0]), int(s.difficulte), func(i): Settings.put("difficulte", i), 150), "S'applique à la partie que tu joues ou que tu héberges"))
			v.add_child(W.ligne("Affichage discret", W.bascule(s.get("discret", true), func(x): Settings.put("discret", x)), "Le niveau, l'objectif et les chiffres n'apparaissent que quand ils servent"))
			v.add_child(W.ligne("Afficher le viseur", W.bascule(s.get("viseur", true), func(x): Settings.put("viseur", x))))
		"Touches":
			_note = W.para("Clique sur une touche, puis appuie sur la nouvelle. Échap annule.", 17, "doux")
			v.add_child(_note)
			var g := GridContainer.new()
			g.columns = 2
			g.add_theme_constant_override("h_separation", 30)
			g.add_theme_constant_override("v_separation", 8)
			v.add_child(g)
			for a in Settings.KEYS:
				var b := W.btn(Settings.key_name(a), func(): pass, "", "", 16)
				b.custom_minimum_size.x = 142
				b.pressed.connect(_ecoute.bind(a, b))
				g.add_child(W.plein(W.ligne(Settings.KEYS[a][0], b), true, false))
			v.add_child(W.btn("Rétablir les touches d'origine", func(): Settings.touches_origine(); _page.call_deferred(), "croix"))
func _ecoute(a: String, b: Button) -> void:
	if _btn and is_instance_valid(_btn) and _attend != "":
		_btn.text = Settings.key_name(_attend)
	_attend = a
	_btn = b
	b.text = "Appuie…"
func _input(e: InputEvent) -> void:
	if _attend == "":
		return
	var code := 0
	if e is InputEventKey and e.pressed and not e.echo:
		code = e.physical_keycode
		if code == KEY_ESCAPE:
			code = Settings.code_of(_attend)
	elif e is InputEventMouseButton and e.pressed and not e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		code = -e.button_index
		var vise := get_viewport().gui_get_hovered_control()
		if code == -MOUSE_BUTTON_LEFT and vise is Button and vise != _btn: # il a change d'avis : le clic va au bouton vise
			_btn.text = Settings.key_name(_attend)
			_attend = ""
			return
	if code == 0:
		return
	get_viewport().set_input_as_handled()
	if Settings.attribuer(_attend, code) == "!":
		_btn.text = Settings.key_name(_attend)
		_note.text = "Touche réservée : 1 à 9 pour les raccourcis, Entrée pour discuter à plusieurs."
	else:
		_page.call_deferred()
	_attend = ""
## Apercu : chaque vignette est dessinee avec son propre habillage.
func _apercu(b: Button, k: int) -> void:
	var g := Peau.i
	var ci := b.get_canvas_item()
	Peau.i = k
	Peau.s = Peau.PEAUX[k]
	var z := b.size
	var r := Rect2(8, 8, z.x - 16, z.y - 18)
	Peau.boite(ci, r, "hud")
	for j in 2:
		Peau.graine = j
		Peau.boite(ci, Rect2(32 + j * 66, 32, 56, 56), "case", 2 - 2 * j)
		Peau.devant(ci, Rect2(32 + j * 66, 32, 56, 56), 2 - 2 * j)
	Peau.jauge(ci, Rect2(34, 100, 118, 13), .7, Peau.col("vie"))
	var f := Peau.police_fenetre()
	var tz := Peau.px(24, true) if not Peau.s.has("fen") else roundi(26 * Peau.s.fen)
	f.draw_string(ci, Vector2(178, 52), Peau.s.n, HORIZONTAL_ALIGNMENT_LEFT, -1, tz, Peau.col("hud"))
	var l := ""
	var y := 82.0 if Peau.s.id == "cyanotype" else 76.0
	for m in Peau.s.d.split(" "):
		if Peau.largeur(l + " " + m, 14.5) > z.x - 214:
			Peau.texte(ci, Vector2(178, y), l, 14.5, Peau.col("hud", .9))
			y += 18
			l = m
		else:
			l = (l + " " + m).strip_edges()
	Peau.texte(ci, Vector2(178, y), l, 14.5, Peau.col("hud", .9))
	Peau.i = g
	Peau.s = Peau.PEAUX[g]
	if k == g:
		Peau.disque(ci, Vector2(z.x - 30, 30), 17, Peau.col("sur"))
		Peau.disque(ci, Vector2(z.x - 30, 30), 15, Peau.col("bien"))
		Peau.icone(ci, "coche", Rect2(z.x - 39, 21, 18, 18), Peau.col("sur"))
	if b.has_focus() or b.is_hovered() or k == g:
		Peau.tracer(ci, PackedVector2Array([Vector2(2, 2), Vector2(z.x - 2, 2), Vector2(z.x - 2, z.y - 3), Vector2(2, z.y - 3)]), Peau.col("accent2", 1.0 if k == g else .6), 3.0)
