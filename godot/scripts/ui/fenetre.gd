extends Control
## Base de tous les panneaux : voile, cadre de l'habillage, titre, onglets, info-bulle, actions sur les cases.
const Peau := preload("res://scripts/ui/skin.gd")
const W := preload("res://scripts/ui/w.gd")
const Case := preload("res://scripts/ui/case.gd")
const ONGLETS := [["inventaire", "Sac et fabrication", "sac", "inventaire"], ["competences", "Compétences", "arbre", "competences"], ["carte", "Carte", "carte", "carte"], ["journal", "Objectifs", "parchemin", "journal"], ["carnet", "Tutoriel", "drapeau", "carnet"], ["compagnons", "Compagnons", "patte", "compagnons"], ["construire", "Construire", "marteau", "construire"]]
signal fermee
var hud: Node
var args := {}
var titre := ""
var icone := ""
var taille := Vector2(1420, 780)
var nom := ""
var voile := .55
var sans_cadre := false
var fermable := true
var plein_cadre := false ## ecran entier compose dans `scene`, 1600 x 900, agrandi d'un bloc (habillage Archipel)
var scene: Control
var coin_onglets := Vector2(24, 868)
var cadre: PanelContainer
var corps: VBoxContainer
var tete: HBoxContainer
var _tabs: BoxContainer
var _bulle: PanelContainer
var _de: Control
var _red := 1.0 ## reduction quand le contenu ne tient pas (petit ecran, grande interface)
var _cases: Array = []
func _init() -> void:
	_regler()
func _regler() -> void: ## titre, taille...
	pass
func _construire() -> void:
	pass
func maj() -> void: ## donnees changees
	pass
func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	theme = Peau.theme()
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	mouse_filter = MOUSE_FILTER_STOP
	process_mode = PROCESS_MODE_ALWAYS
	if Peau.s.id == "sobre":
		_ouvrir_sobre()
		return
	var fond := ColorRect.new()
	fond.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	fond.mouse_filter = MOUSE_FILTER_IGNORE
	if voile > 0:
		var m := ShaderMaterial.new()
		m.shader = preload("res://scripts/ui/voile.gdshader")
		m.set_shader_parameter("teinte", Peau.col("voile"))
		m.set_shader_parameter("force", voile)
		fond.material = m
		add_child(fond)
	if plein_cadre:
		texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		fond.queue_free()
		var t := W.toile(Vector2.ZERO, _fond)
		t.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		add_child(t)
	var m0: Array = Peau.s.mg if not plein_cadre else [0, 0, 0, 0]
	cadre = PanelContainer.new()
	cadre.add_theme_stylebox_override("panel", Peau.style("vide" if sans_cadre else "fenetre", 0, Vector4(m0[0], m0[1], m0[2], m0[3])))
	add_child(cadre)
	if plein_cadre:
		cadre.mouse_filter = MOUSE_FILTER_IGNORE
		scene = Control.new()
		scene.custom_minimum_size = Vector2(1600, 900)
		scene.mouse_filter = MOUSE_FILTER_IGNORE
		cadre.add_child(scene)
	corps = W.vb({"lignes": 26, "sachets": 16}.get(Peau.s.id, 12))
	if not plein_cadre:
		cadre.add_child(corps)
	else:
		tree_exiting.connect(corps.free)
	if titre != "":
		tete = W.hb(12)
		corps.add_child(tete)
		if icone != "":
			tete.add_child(W.img(icone, 32, "titre"))
		tete.add_child(W.enseigne(titre))
		tete.add_child(W.esp())
		if fermable:
			var x := W.btn("", fermer, "croix")
			x.tooltip_text = ""
			x.custom_minimum_size = Vector2(46, 42)
			x.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			tete.add_child(x)
	_construire()
	if ONGLETS.any(func(o): return o[0] == nom):
		_onglets()
	_finir()
func _finir() -> void:
	_bulle = PanelContainer.new()
	_bulle.add_theme_stylebox_override("panel", Peau.style("bulle", 0, Vector4(24, 22, 28, 18) if Peau.s.id == "archipel" else Vector4(16, 12, 16, 12)))
	_bulle.mouse_filter = MOUSE_FILTER_IGNORE
	_bulle.visible = false
	_bulle.z_index = 50
	add_child(_bulle)
	resized.connect(_caler)
	_caler()
	maj()
	modulate.a = 0
	var tw := create_tween().set_parallel()
	if Peau.s.id != "sobre": # le sobre apparait en fondu, sans rebond
		tw.tween_method(func(x: float): cadre.scale = Vector2.ONE * _red * x, .97, 1.0, .16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "modulate:a", 1.0, .12)

# --- habillage Sobre : jeu floute, onglets en haut, contenu dans le repere 1600 x 900
var petite := false ## petite fenetre au centre (pause, mort, saisie), a la taille de son contenu
var _x: Button
func _ouvrir_sobre() -> void:
	var So := Peau.So()
	if voile > 0:
		var fond := ColorRect.new()
		fond.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		fond.mouse_filter = MOUSE_FILTER_IGNORE
		var m := ShaderMaterial.new()
		m.shader = preload("res://scripts/ui/voile_sobre.gdshader")
		m.set_shader_parameter("force", .45 if petite else .86)
		fond.material = m
		add_child(fond)
	corps = W.vb(14)
	cadre = PanelContainer.new()
	add_child(cadre)
	if petite:
		plein_cadre = false
		cadre.add_theme_stylebox_override("panel", So.plat(So.PETITE, So.COIN, 0, So.ENCRE, Vector4(24, 24, 24, 24)))
		cadre.add_child(corps)
	else:
		var seul := plein_cadre # l'ecran pose lui-meme ses elements dans `scene`
		plein_cadre = true
		cadre.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		cadre.mouse_filter = MOUSE_FILTER_IGNORE
		scene = Control.new()
		scene.custom_minimum_size = Vector2(1600, 900)
		scene.mouse_filter = MOUSE_FILTER_IGNORE
		cadre.add_child(scene)
		var t := W.toile(Vector2(1600, 900), _tete_sobre)
		scene.add_child(t)
		if seul:
			tree_exiting.connect(corps.free)
		else:
			poser(corps, Rect2(64, 104, 1472, 732))
	var onglet: bool = ONGLETS.any(func(o): return o[0] == nom)
	if titre != "" and (petite or not onglet):
		tete = W.hb(12)
		tete.add_child(W.txt(titre, 24, "encre", true))
		tete.add_child(W.esp())
		if petite:
			corps.add_child(tete)
		else:
			poser(tete, Rect2(64, 32, 1200, 36))
	if not petite:
		if onglet:
			_onglets_sobre()
		if fermable:
			_x = W.btn("Fermer", fermer, "", "Plat")
			_x.focus_mode = FOCUS_NONE
			_x.add_theme_color_override("font_color", So.DOUX)
			poser(_x, Rect2(1536 - So.larg("Échap", 17, 600) - 24 - 86, 34, 80, 38))
	_construire()
	_finir()
func _tete_sobre(t: Control) -> void:
	var So := Peau.So()
	var ci := t.get_canvas_item()
	So.trait_h(ci, Vector2(64, 76), 1472)
	if fermable:
		var w: float = So.larg("Échap", 17, 600) + 16
		So.pave(ci, Rect2(1536 - w, 38, w, 30), Color(So.ENCRE, .12))
		So.ecrit(ci, Vector2(1536 - w * .5, 43), "Échap", 17, So.ENCRE, 1, 600)
func _onglets_sobre() -> void:
	var x := 64.0
	for o in ONGLETS:
		var t: String = {"inventaire": "Sac", "competences": "Arbre"}.get(o[0], o[1])
		var b := W.btn(t, func(): if o[0] != nom and hud: hud.ouvrir(o[0]), "", "Onglet")
		b.remove_theme_font_size_override("font_size")
		b.toggle_mode = true
		b.button_pressed = o[0] == nom
		b.focus_mode = FOCUS_NONE
		if o[0] == nom:
			b.add_theme_font_override("font", Peau.So().police(600))
		b.pressed.connect(func(): b.button_pressed = o[0] == nom)
		var w: float = Peau.So().larg(t, 22, 600 if o[0] == nom else 500)
		poser(b, Rect2(x, 36, w, 41))
		x += w + 40
## Les paragraphes ne connaissent leur hauteur qu'une fois leur largeur posee : on cale sur quelques images.
func _caler() -> void:
	_placer()
	for i in 3:
		await get_tree().process_frame
		if not is_inside_tree():
			return
		_placer()
func _fond(_t: Control) -> void: ## decor plein ecran
	pass
func poser(c: Control, r: Rect2) -> Control: ## place un controle dans la scene
	scene.add_child(c)
	c.position = r.position
	c.custom_minimum_size = r.size
	c.size = r.size
	return c
func _placer() -> void:
	var v := size
	if v.x < 10:
		return
	if plein_cadre:
		cadre.size = Vector2(1600, 900)
		cadre.pivot_offset = Vector2(800, 450)
		_red = minf(v.x / 1600, v.y / 900)
		if Peau.s.id == "sobre":
			Peau.So().reduit = _red
		cadre.scale = Vector2.ONE * _red
		cadre.position = (v - cadre.size) * .5
		return
	if Peau.s.id == "sobre": # petite fenetre : au centre, a la taille de son contenu
		var z0 := cadre.get_combined_minimum_size()
		cadre.size = z0
		_red = minf(1, minf((v.x - 40) / z0.x, (v.y - 40) / z0.y))
		cadre.pivot_offset = z0 * .5
		cadre.scale = Vector2.ONE * _red
		cadre.position = ((v - z0) * .5).round()
		return
	var cote: String = Peau.s.onglets if _tabs else ""
	var bord := cote in ["gauche", "droite"]
	var my := 78.0 if cote == "haut" else 30.0
	var libre := Vector2(v.x - (178.0 if bord else 40.0), v.y - my - 32)
	cadre.size = taille.min(libre)
	var z := cadre.size # le contenu impose parfois davantage
	_red = minf(1, minf(libre.x / z.x, libre.y / z.y))
	cadre.pivot_offset = z * .5
	cadre.scale = Vector2.ONE * _red
	var c := v * .5
	if cote == "haut":
		c.y = maxf(my + z.y * _red * .5, c.y + 18)
	var r := Rect2(c - z * _red * .5, z * _red)
	if _tabs: # le cadre glisse si ses onglets de cote sortent de l'ecran
		_tabs.reset_size()
		var w := _tabs.size.x
		if cote == "gauche" and r.position.x < w + 22:
			r.position.x = w + 22
		elif cote == "droite" and r.end.x > v.x - w - 16:
			r.position.x = v.x - w - 16 - r.size.x
	cadre.position = (r.get_center() - z * .5).round()
	match cote:
		"haut":
			_tabs.position = Vector2((v.x - _tabs.size.x) * .5, r.position.y - _tabs.size.y - 14)
		"gauche":
			_tabs.position = Vector2(r.position.x - _tabs.size.x - 14, r.position.y + 54)
		"droite":
			_tabs.position = Vector2(r.end.x + 6, r.position.y + 54)
func _planche(t: String, f: Callable, p: Vector2) -> Button: ## petit bouton de bois, sous les panneaux
	var b := W.btn(t, f, "", "Onglet")
	b.focus_mode = FOCUS_NONE
	b.add_theme_font_size_override("font_size", 19)
	for e in ["normal", "hover", "pressed", "hover_pressed"]:
		var st: StyleBox = theme.get_stylebox(e, "Onglet").duplicate()
		st.genre = "onglet"
		st.etat = {"normal": 0, "hover": 1}.get(e, 2)
		st.content_margin_top = 4
		st.content_margin_bottom = 0
		b.add_theme_stylebox_override(e, st)
	poser(b, Rect2(p, Vector2(Peau.A().larg(t, 19) + 30, 30)))
	b.clip_text = true
	return b
func _onglets() -> void:
	if plein_cadre: # petites planches dans un coin libre
		var x := coin_onglets.x
		for o in ONGLETS:
			var t: String = {"inventaire": "Sac", "competences": "Arbre"}.get(o[0], o[1])
			var b := _planche(t, func(): if o[0] != nom and hud: hud.ouvrir(o[0]), Vector2(x, coin_onglets.y))
			b.toggle_mode = true
			b.button_pressed = o[0] == nom
			b.pressed.connect(func(): b.button_pressed = o[0] == nom)
			x += b.size.x + 8
		return
	var haut: bool = Peau.s.onglets == "haut"
	_tabs = W.hb(8) if haut else W.vb(10)
	add_child(_tabs)
	for o in ONGLETS:
		var b := W.btn(o[1] if haut else "", func(): if o[0] != nom and hud: hud.ouvrir(o[0]), o[2], "Onglet", 17)
		b.toggle_mode = true
		b.button_pressed = o[0] == nom
		b.focus_mode = FOCUS_NONE
		if not haut:
			b.custom_minimum_size = Vector2(66, 60)
			b.add_theme_constant_override("icon_max_width", 32)
			b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			b.mouse_entered.connect(func(): bulle(b, [[o[1], 18, "encre"], ["Touche %s" % Settings.key_name(o[3]), 15, "doux"]]))
			b.mouse_exited.connect(func(): bulle_non(b))
		b.pressed.connect(func(): b.button_pressed = o[0] == nom)
		_tabs.add_child(b)
func fermer() -> void:
	if not fermable:
		return
	fermee.emit()
	if hud:
		hud.fermer()
func premier_focus(c: Control) -> void:
	if is_instance_valid(c):
		c.grab_focus.call_deferred()
## Ancienne interface au clavier seul : la premiere fleche (ou Entree) prend le focus. Le Sobre a ses propres regles.
func _unhandled_input(e: InputEvent) -> void:
	if Peau.s.id == "sobre" or not e.is_pressed() or get_viewport().gui_get_focus_owner() != null:
		return
	for a in ["ui_left", "ui_right", "ui_up", "ui_down", "ui_accept"]:
		if e.is_action_pressed(a):
			var c := premier_choix()
			if c:
				c.grab_focus()
				get_viewport().set_input_as_handled()
			return
func premier_choix() -> Control: ## ou commence le clavier
	if _cases:
		return _cases[0]
	for c: Control in corps.find_children("*", "Control", true, false):
		if c.focus_mode == FOCUS_ALL and c.is_visible_in_tree() and not (tete and tete.is_ancestor_of(c)) and not (c is BaseButton and c.disabled):
			return c
	return null

# --- info-bulle
func bulle(de: Control, l: Array) -> void:
	_de = de
	W.vider(_bulle)
	var v := W.vb(3)
	_bulle.add_child(v)
	for e in l:
		var t := W.txt(e[0], e[1], e[2], e[1] >= 20)
		v.add_child(t)
		if Peau.largeur(e[0], e[1], e[1] >= 20) > 330:
			t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			t.custom_minimum_size.x = 330
	_bulle.visible = true
	_bulle.reset_size()
	_suivre()
func bulle_non(de: Control) -> void:
	if _de == de:
		_bulle.visible = false
		_de = null
func _suivre() -> void:
	if not _bulle.visible or not is_instance_valid(_de):
		_bulle.visible = false
		return
	var z := _bulle.get_combined_minimum_size()
	_bulle.size = z
	var r := Rect2(_de.global_position - global_position, _de.size)
	var p := Vector2(r.end.x + 12, r.position.y)
	if r.size.x < 200 and r.has_point(get_local_mouse_position()):
		p = get_local_mouse_position() + Vector2(20, 14)
	if p.x + z.x > size.x - 8:
		p.x = (r.position.x if r.size.x >= 200 else p.x - 40) - z.x - 4
	_bulle.position = Vector2(clampf(p.x, 8, maxf(8, size.x - z.x - 8)), clampf(p.y, 8, maxf(8, size.y - z.y - 8))).round()
func _process(_dt: float) -> void:
	_suivre()

# --- cases du sac, communes au sac, au coffre et au comptoir
func case_inv(ref: Variant, z := 60.0) -> Control:
	var c = Case.creer(self, ref, func(): return Game.player.inv.at(ref) if Game.player else null, z)
	if ref is int and ref < 9:
		c.num = str(ref + 1)
	if ref is String:
		c.fantome = {"casque": "crane", "plastron": "bouclier", "jambieres": "patte", "cape": "feuille"}[ref]
	_cases.append(c)
	return c
func grille_sac(z := 60.0, avec_barre := true) -> Control:
	var v := W.vb(8)
	var g := GridContainer.new()
	g.columns = 9
	for e in ["h_separation", "v_separation"]:
		g.add_theme_constant_override(e, 6)
	for i in range(9, 36):
		g.add_child(case_inv(i, z))
	v.add_child(g)
	if avec_barre:
		v.add_child(_sep())
		v.add_child(_barre(z))
	return v
func _barre(z: float) -> Control:
	var b := W.hb(6)
	for i in 9:
		b.add_child(case_inv(i, z))
	return b
func _sep() -> Control:
	return W.toile(Vector2(10, 4), func(t: Control): Peau.ligne(t.get_canvas_item(), Vector2(0, 2), Vector2(t.size.x, 2), Peau.col("doux", .45), 1.5))
func maj_cases() -> void:
	for c in _cases:
		if is_instance_valid(c):
			c.maj()
func deposer(d: Dictionary, c: Control) -> void:
	if d.src == "inv" and c.src == "inv":
		if Game.player.inv.move(d.ref, c.ref):
			Sfx.play("deposer")
		else:
			Sfx.play("refuser", -2)
func rapide(c: Control) -> void: ## Maj-clic : equiper, ou passer du sac a la barre et inversement
	var p := Game.player
	var s = c.contenu()
	if s == null:
		return
	if c.ref is String or Data.items[s.id].k == "armor":
		p.equip(c.ref)
		return
	var de := range(0, 9) if c.ref >= 9 else range(9, 36)
	for i in de:
		var o = p.inv.at(i)
		if o != null and o.id == s.id and o.n < p.inv.stack(s.id) and p.inv.mergeable(s, o):
			p.inv.move(c.ref, i); Sfx.play("deposer")
			if p.inv.at(c.ref) == null:
				return
	for i in de:
		if p.inv.at(i) == null:
			p.inv.move(c.ref, i); Sfx.play("deposer")
			return
func diviser(c: Control) -> void:
	if c.src == "inv" and c.ref is int and not Game.player.inv.split(c.ref):
		if c.contenu() != null and c.contenu().n > 1: # sac plein : on voulait diviser, pas manger
			Sfx.play("refuser", -2)
		else:
			utiliser_droit(c)
func utiliser_droit(c: Control) -> void:
	var s = c.contenu()
	if s != null and Data.items[s.id].k in ["food", "drink", "heal", "armor"]:
		Game.player.use(c.ref)
func utiliser(c: Control) -> void:
	if c.src == "inv" and c.contenu() != null:
		Game.player.use(c.ref)
func vers_barre(c: Control, i: int) -> void:
	if c.src == "inv" and c.contenu() != null and not (c.ref is int and c.ref == i):
		Game.player.inv.move(c.ref, i)
func jeter(c: Control) -> void:
	if c.src == "inv":
		Game.player.drop(c.ref)
func _can_drop_data(p: Vector2, d: Variant) -> bool:
	return hud != null and d is Dictionary and d.get("src", "") == "inv" and not cadre.get_rect().has_point(p)
func _drop_data(_p: Vector2, d: Variant) -> void:
	Game.player.drop(d.ref)
