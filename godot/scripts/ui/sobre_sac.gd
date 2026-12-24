extends "res://scripts/ui/fenetre.gd"
## Socle des ecrans Sobre du sac, du coffre et du comptoir : grille du sac, objet choisi, lignes de liste, phrases qui decrivent un objet.
const So := preload("res://scripts/ui/sobre.gd")
const CaseSobre := preload("res://scripts/ui/sobre_case.gd")
const ARMES := ["spear", "sword", "bow"]
const GESTES := {"whistle": "Donne tes ordres aux compagnons, même de loin.", "bola": "Se lance : retient un moment une bête petite ou moyenne.", "axe": "Abat les arbres.", "pick": "Brise les roches et les filons.", "spear": "Tient l'ennemi à distance.", "hoe": "Laboure la terre.", "sword": "Rapide au corps à corps.", "shovel": "Creuse et remblaie le sol.", "can": "Arrose les cultures.", "bow": "Tire des flèches.", "rod": "Se lance dans l'eau.", "torch": "Éclaire, mais se voit de loin la nuit."}
const PORTE := {"casque": "Se porte sur la tête.", "plastron": "Se porte sur le torse.", "jambieres": "Se porte sur les jambes.", "cape": "Se porte sur le dos."}
const CLIMATS := {"tempere": "aime les climats tempérés", "chaud": "aime la chaleur", "froid": "supporte le froid", "tout": "pousse partout"}
var _vu_src := "" ## objet choisi : d'ou il vient, quelle case, et la pile elle-meme pour la suivre quand elle bouge
var _vu_ref: Variant = null
var _vu_s: Variant = null
var _dessin: Control ## tous les textes fixes de l'ecran
func _toile_textes() -> void:
	_dessin = poser(W.toile(Vector2(1600, 900), _textes), Rect2(0, 0, 1600, 900))
func _textes(_t: Control) -> void:
	pass

# ------------------------------------------------------------------ elements poses au pixel
## Bouton fait d'un simple texte. al : 0, x est le bord gauche ; 2, x est le bord droit.
func lien(t: String, f: Callable, x: float, y: float, al := 2, z := 19) -> Button:
	var b := W.btn(t, f, "", "Plat")
	b.add_theme_font_size_override("font_size", z)
	b.add_theme_color_override("font_color", So.DOUX)
	b.add_theme_color_override("font_focus_color", So.DOUX)
	for e in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		b.add_theme_stylebox_override(e, StyleBoxEmpty.new())
	b.alignment = HORIZONTAL_ALIGNMENT_RIGHT if al == 2 else HORIZONTAL_ALIGNMENT_LEFT
	b.set_meta("pos", [x, y - 1, al, z])
	poser(b, Rect2(x, y, 10, z * 1.2))
	nommer(b, t)
	return b
func nommer(b: Button, t: String) -> void:
	var q: Array = b.get_meta("pos")
	b.text = t
	var w: float = ceilf(So.larg(t, q[3])) + 2
	b.custom_minimum_size.x = w
	b.size.x = w
	b.position = Vector2(q[0] - w * q[2] * .5, q[1])
func bouton(t: String, f: Callable, r: Rect2, var_ := "") -> Button:
	var b := W.btn(t, f, "", var_)
	b.clip_text = true
	poser(b, r)
	return b
## Liste qui defile ; les rangees gardent la largeur de r, l'ascenseur se met dans la marge.
func liste(r: Rect2, ecart := 6) -> VBoxContainer:
	var s := ScrollContainer.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.follow_focus = true
	var v := W.vb(ecart)
	v.custom_minimum_size.x = r.size.x
	v.size_flags_horizontal = SIZE_SHRINK_BEGIN
	s.add_child(W.marge(v, 4, 4, 4, 4))
	poser(s, r.grow_individual(4, 4, 18, 4))
	v.set_meta("defile", s)
	return v
## Rangee d'une liste : f.call(controle) la dessine, choix.call() quand on la prend, a la souris ou au clavier.
func rangee(v: Control, f: Callable, choix: Callable, h := 64.0) -> Button:
	var b := Button.new()
	b.theme_type_variation = "Ligne"
	b.custom_minimum_size = Vector2(0, h)
	b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	b.pressed.connect(func(): Sfx.play("clic", -8); choix.call())
	b.focus_entered.connect(choix)
	v.add_child(b)
	var t := W.toile(Vector2.ZERO, f)
	t.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	b.add_child(t)
	return b
static func entree(e: InputEvent) -> bool: ## Entree sur une rangee : l'action principale, sans repetition
	return e is InputEventKey and e.is_action_pressed("ui_accept")
## Paragraphe coupe aux mots ; renvoie le nombre de lignes. bas : p est le haut de la derniere ligne.
static func para(ci: RID, p: Vector2, t: String, z: float, w: float, c: Color, pas := 27.0, lignes := 3, bas := false) -> int:
	var l := couper(t, z, w)
	if l.size() > lignes:
		l[lignes - 1] = So.court(" ".join(l.slice(lignes - 1)), z, w)
		l.resize(lignes)
	for i in l.size():
		So.ecrit(ci, p + Vector2(0, pas * (i - (l.size() - 1 if bas else 0))), l[i], z, c)
	return l.size()
static func couper(t: String, z: float, w: float) -> Array:
	var l := []
	var k := ""
	for m in t.split(" ", false):
		if k != "" and So.larg(k + " " + m, z) > w:
			l.append(k)
			k = m
		else:
			k = m if k == "" else k + " " + m
	if k != "":
		l.append(k)
	return l
static func pieces(n: int) -> String:
	return "%s\u00a0pièce%s" % [W.nb(n), "s" if n > 1 else ""]
static func enumere(l: Array) -> String: ## a, b et c
	return l[0] if l.size() == 1 else "" if l.is_empty() else ", ".join(l.slice(0, -1)) + " et " + l[-1]

# ------------------------------------------------------------------ cases et objet choisi
func une_case(ref: Variant, r: Rect2, source := "inv", l := Callable()) -> Control:
	var c = CaseSobre.new()
	c.fen = self
	c.ref = ref
	c.src = source
	c.lire = l if l.is_valid() else func(): return Game.player.inv.at(ref) if Game.player else null
	c.actif = func(): return est_vu(source, ref)
	c.focus_entered.connect(func(): choisir_case(c))
	poser(c, r)
	_cases.append(c)
	return c
## Sac 9 x 3 puis raccourcis, coin haut gauche du sac en (x, 168).
func sac(x: float) -> void:
	for i in 27:
		une_case(9 + i, Rect2(x + i % 9 * 70, 168 + i / 9 * 70, 64, 64))
	for i in 9:
		une_case(i, Rect2(x + i * 70, 420, 64, 64))
func texte_sac(ci: RID, x: float, t: String) -> void:
	So.ecrit(ci, Vector2(x, 120), t, 24, So.ENCRE, 0, 600)
	So.ecrit(ci, Vector2(x + 624, 124), cases(36 - Game.player.inv.slots.count(null), 36), 19, So.DOUX, 2)
	So.ecrit(ci, Vector2(x, 390), "Raccourcis", 18, So.DOUX)
static func cases(n: int, sur: int) -> String:
	return "%d case%s sur %d" % [n, "s" if n > 1 else "", sur]
func pile(source: String, _ref: Variant) -> Variant:
	return Game.player.inv.at(_ref) if source == "inv" else null
func est_vu(source: String, ref: Variant) -> bool:
	return _vu_src == source and typeof(_vu_ref) == typeof(ref) and _vu_ref == ref
func choisir_case(c: Control) -> void:
	if c.contenu() != null:
		choisir(c.src, c.ref)
func choisir(source: String, ref: Variant) -> void:
	_vu_src = source
	_vu_ref = ref
	_vu_s = pile(source, ref) if source != "" else null
	if _vu_s == null:
		_vu_src = ""
		_vu_ref = null
	for c in _cases:
		c.queue_redraw()
	if _bulle and _de is Case and est_vu(_de.src, _de.ref):
		bulle_non(_de)
	maj_fiche()
func maj_fiche() -> void: ## l'objet choisi a change
	pass
func places() -> Array: ## toutes les cases ou une pile peut se trouver
	var l := []
	for c in _cases:
		l.append([c.src, c.ref])
	return l
## La pile choisie a pu changer de case (tri, glisser, touche 1 a 9) : on la suit.
func suivre_choix() -> void:
	if _vu_src == "":
		return
	var s = pile(_vu_src, _vu_ref)
	if s != null and (is_same(s, _vu_s) or s.id == _vu_s.id):
		choisir(_vu_src, _vu_ref)
		return
	for q in places():
		if _vu_s != null and is_same(pile(q[0], q[1]), _vu_s):
			choisir(q[0], q[1])
			return
	choisir("", null)
func bulle(de: Control, l: Array) -> void: ## l'objet choisi est deja decrit en bas
	if de is Case and est_vu(de.src, de.ref):
		bulle_non(de)
		return
	super(de, l.map(func(e): return [e[0], maxf(16.1, e[1]), e[2]])) # rien sous 17 px
func _sous_souris() -> Control:
	var h := get_viewport().gui_get_hovered_control()
	return h if h is Case and h.fen == self else null
func deposer(d: Dictionary, c: Control) -> void:
	super(d, c)
	if d.src == "inv" and c.src == "inv":
		choisir(c.src, c.ref)
## La case sous la souris passe avant celle qui a le clavier.
func vers_barre(c: Control, i: int) -> void:
	var h := _sous_souris()
	if h == null or h == c or h.contenu() == null:
		super(c, i)
func jeter(c: Control) -> void:
	var h := _sous_souris()
	super(h if h and h.contenu() != null else c)
func _unhandled_input(e: InputEvent) -> void:
	if not e.is_pressed():
		return
	if get_viewport().gui_get_focus_owner() == null:
		for a in ["ui_left", "ui_right", "ui_up", "ui_down", "ui_accept"]:
			if e.is_action_pressed(a):
				premier_choix().grab_focus()
				get_viewport().set_input_as_handled()
				return
	var h := _sous_souris()
	if h and h.contenu() != null and e.is_action_pressed("jeter"):
		jeter(h)
		get_viewport().set_input_as_handled()
func premier_choix() -> Control: ## ou commence le clavier
	for c in _cases:
		if est_vu(c.src, c.ref):
			return c
	return _cases[0]
func _hors(p: Vector2) -> bool: ## dans la marge, hors des colonnes
	return not Rect2(44, 100, 1512, 756).has_point(scene.get_global_transform().affine_inverse() * (get_global_transform() * p))
func _can_drop_data(p: Vector2, d: Variant) -> bool: ## lacher un objet dans la marge le jette
	return hud != null and d is Dictionary and d.get("src", "") == "inv" and _hors(p)
## Raison pour laquelle l'objet ne peut pas servir maintenant, vide sinon.
static func empeche(ref: Variant, s: Dictionary) -> String:
	var p := Game.player
	var it: Dictionary = Data.items[s.id]
	if ref is String:
		return "Ton sac est plein." if p.inv.slots.find(null) < 0 else ""
	match it.k:
		"drink":
			if int(s.get("data", {}).get("eau", 0)) <= 0:
				return "Elle est vide. Remplis-la à l'eau douce."
			return "Tu n'as pas soif." if p.thirst > 97 else ""
		"food":
			return "" if p.nourrit(it) else "Tu n'as plus faim."
		"heal":
			return "Tu es en pleine forme." if p.hp >= p.max_hp else ""
	return ""

# ------------------------------------------------------------------ phrases
## Ce qu'est un objet et ce qu'il fait, une phrase ou deux par ligne. s : la pile (usure, eau), ou rien pour une recette.
static func detail(id: String, s: Variant = null) -> Array:
	var it: Dictionary = Data.items.get(id, {})
	if it.is_empty():
		return []
	var l := []
	var eau := int(s.get("data", {}).get("eau", 0)) if s is Dictionary and s.get("data") is Dictionary else 0
	match it.k:
		"drink":
			l.append("Boisson. " + ("Contient %d gorgées d'eau douce." % int(it.cap) if s == null else "Vide, à remplir à l'eau douce." if eau <= 0 else "Encore %d gorgée%s sur %d." % [eau, "s" if eau > 1 else "", int(it.cap)]))
		"food", "heal":
			var e := []
			for k in [["f", "faim"], ["w", "soif"], ["h", "vie"]]:
				if int(it.get(k[0], 0)) != 0 and not (k[0] == "h" and it.h < 0):
					e.append("%s %s%d" % [k[1], "+" if it[k[0]] > 0 else "−", absi(int(it[k[0]]))])
			l.append(("Nourriture. " if it.k == "food" else "Soin. ") + (", ".join(e).left(1).to_upper() + ", ".join(e).substr(1) + "." if e else ""))
			if int(it.get("h", 0)) < 0:
				l.append("À cuire avant de manger.")
			if it.has("buff"):
				l.append("%s pendant %s." % [W.BONUS.get(it.buff[0], [it.buff[0]])[0], W.duree(it.buff[1]).trim_suffix(" 00")])
		"tool":
			l.append(("Arme. " if it.tool in ARMES else "Outil. ") + ("Lourd au corps à corps." if it.tool == "sword" and it.spd > .6 else GESTES.get(it.tool, "")))
			if it.tool in ARMES + ["axe", "pick"]:
				var v := 1.0 / maxf(.01, float(it.spd) + (.35 if id == "arc" else 0.0)) ## l'arc : encocher, puis tendre
				l.append("Dégâts %d, %s coup%s par seconde." % [int(it.dmg), W.dec(v), "s" if v >= 2 else ""])
			if it.has("cap"):
				l.append("Eau : %d sur %d." % [eau, int(it.cap)] if s != null else "Contient %d doses d'eau." % int(it.cap))
		"armor":
			l.append("Équipement. " + (PORTE.get(it.slot, "") if not it.has("breath") else "Se porte sur le visage, à la place d'une cape."))
			var e := []
			if it.get("def_", 0):
				e.append("Protection %s\u00a0%%" % W.dec(it.def_ * 100))
			if it.get("warm", 0):
				e.append(("chaleur" if e else "Chaleur") + " %s\u00a0%%" % W.dec(it.warm * 100))
			if e:
				l.append(", ".join(e) + ".")
			if it.get("glide", false):
				l.append("Permet de planer : maintiens %s en l'air." % Settings.key_name("sauter"))
			if it.has("breath"):
				l.append("Tu tiens %d fois plus longtemps sous l'eau." % int(it.breath))
		"seed":
			var c: Dictionary = Data.crops.get(it.crop, {})
			if c:
				l.append("Graines. Mûrit en %d jours, donne %d à %d." % [int(c.days), int(c.yield_[0]), int(c.yield_[1])])
				l.append("Cette plante %s%s." % [CLIMATS.get(c.clim, "pousse partout"), " et repousse après la récolte" if c.regrow else ""])
				if Game.player and Game.player.level < int(c.level):
					l.append("Niveau %d requis pour la planter." % int(c.level))
		"build":
			var b: Dictionary = Data.builds.get(id, {})
			var u := W.usage(b) if b else ""
			l.append("Construction. " + (u + "." if u != "" else ""))
			if b:
				l.append("Solidité %d." % int(b.hp))
		"ammo":
			l.append("Munition. " + ("Pour l'arc, l'arbalète et la baliste." if id == "fleche" else "Endort peu à peu la bête touchée." if it.has("torp") else "Dégâts %+d." % int(it.get("dmg", 0))))
			if it.has("torp"):
				l.append("Sommeil +%d. Il en faut %d pour un vélociraptor, %d pour un tyrannosaure." % [int(it.torp), int(Data.creatures.velociraptor.torp), int(Data.creatures.tyrannosaure.torp)])
		_:
			l.append(W.dressage(id) if W.dressage(id) != "" else "Matériau. " + _sert(id))
	if s is Dictionary and s.has("dur"):
		l.append("Solidité : %d sur %d." % [ceili(s.dur), int(it.dur)])
	return l
static func _sert(id: String) -> String: ## a quoi sert une matiere
	var l := []
	for r in Data.recipes:
		if r["in"].has(id):
			l.append(String(Data.item_name(r.out)).to_lower())
	var bat := Data.builds.values().any(func(b): return b.get("cout", {}).has(id))
	if l.is_empty():
		return "Sert à construire." if bat else "À répandre sur une parcelle labourée : la culture pousse plus vite." if id == "compost" else "À vendre au comptoir."
	return "Sert à faire : %s%s" % [", ".join(l.slice(0, 3)), "…" if l.size() > 3 or bat else "."]
static func valeur(id: String) -> String:
	var v := int(Data.items.get(id, {}).get("v", 0))
	return "Valeur : %s" % pieces(v) if v > 0 else ""
## Fiche de l'objet choisi : grande image, nom, phrases. o : coin haut gauche de la colonne, sous le trait.
func fiche(ci: RID, x: float, s: Dictionary, w := 624.0) -> void:
	So.image(ci, s.id, Rect2(x - 4, 548, 120, 120))
	So.ecrit(ci, Vector2(x + 136, 560), So.court(Data.item_name(s.id), 28, w - 136, 600), 28, So.ENCRE, 0, 600)
	var y := 598.0
	for t in detail(s.id, s) + [valeur(s.id)]:
		if t != "":
			y += 28 * para(ci, Vector2(x + 136, y), t, 19, w - 136, So.DOUX, 28, 2)
