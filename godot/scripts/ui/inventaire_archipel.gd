extends "res://scripts/ui/inventaire.gd"
## Sac de l'habillage Archipel : chaque objet pose sur son ile, le fermier a gauche, l'objet choisi (ou les recettes) a droite.
const A := preload("res://scripts/ui/archipel.gd")
const OMBRE := Color("#1b7fa4")
const PLACES := {"casque": ["Tête", 20, 161], "plastron": ["Torse", 308, 231], "jambieres": ["Jambes", 20, 351], "cape": ["Dos", 308, 421]}
static var liste := false ## volet de droite : recettes ou objet choisi
var _vu_ref: Variant = null
var _dessin: Control
var _d_objet: Control
var _d_liste: Control
var _sig := ""
var _bf: Button
var _bx: Array[Button] = []
var _corps_objet: Control
var _temps := 0.0
var _redessine := 0.0 ## temps avant de repeindre les planches
var _toile_fond: Control
var _corps_f: Node3D ## le joueur en pied, avec ce qu'il porte
func _regler() -> void:
	nom = "inventaire"
	plein_cadre = true
	sans_cadre = true
	voile = 0
func _fond(t: Control) -> void:
	_toile_fond = t
	A.mer(t.get_canvas_item(), t.size, _temps)
func _construire() -> void:
	var p := Game.player
	var st: String = args.get("st", "")
	if st != "":
		cat = "tout"
		choisi = -1
		liste = true
	_dessin = poser(W.toile(Vector2(1600, 900), _planches), Rect2(0, 0, 1600, 900))
	poser(_fermier(), Rect2(86, 262, 240, 350))
	for k in PLACES:
		poser(_case(k, 84), Rect2(PLACES[k][1], PLACES[k][2] - 40, 84, 98))
	poser(_case(p.slot, 84), Rect2(20, 501, 84, 98))
	for i in 36: # quatre rangees en quinconce ; la barre rapide d'abord
		var y := i / 9
		var c := _case(i, 72)
		if i < 9:
			c.num = str(i + 1)
		poser(c, Rect2(438 + (i % 9) * 77 + (38 if y % 2 else 0), 116 + y * 106, 74, 92))
	poser(A.bouton(W.btn("Trier", func(): p.inv.sort()), 21), Rect2(1060, 40, 84, 38)).focus_mode = FOCUS_NONE
	_planche("Retour au jeu", fermer, Vector2(1570 - A.larg("Retour au jeu", 19) - 30, coin_onglets.y))
	# fabrication
	poser(A.bouton(W.btn("Fabriquer", _fabriquer.bind(1)), 30, "Rouge"), Rect2(916, 790, 212, 56))
	_bf = scene.get_child(-1)
	for j in 2:
		var b: Button = poser(A.bouton(W.btn("×5", func(): pass), 22), Rect2(776 + j * 64, 798, 58, 46))
		b.pressed.connect(func(): _fabriquer(int(b.get_meta("n", 1))))
		_bx.append(b)
	poser(A.bouton(W.btn("Toutes les recettes", func(): _volet(not liste)), 20), Rect2(948, 612, 180, 38))
	_corps_objet = Control.new()
	_corps_objet.mouse_filter = MOUSE_FILTER_IGNORE
	poser(_corps_objet, Rect2(0, 0, 1600, 900))
	_d_objet = _corps_objet
	_d_liste = _volet_recettes()
	_file = W.hb(8) # la file est dessinee par _planches ; ce conteneur ne sert qu'au parent
	add_child(_file)
	_file.visible = false
	_detail = W.vb()
	_file.add_child(_detail)
	_stats = W.vb()
	_file.add_child(_stats)
	var annule := Button.new()
	annule.flat = true
	annule.focus_mode = FOCUS_NONE
	annule.pressed.connect(func(): if p.craft_queue: p.cancel_craft(p.craft_queue.size() - 1))
	annule.mouse_entered.connect(func(): if p.craft_queue: bulle(annule, [["En cours de fabrication", 18, "encre"], ["Clic : annuler la dernière et récupérer les ressources", 15, "doux"]]))
	annule.mouse_exited.connect(func(): bulle_non(annule))
	poser(annule, Rect2(460, 788, 320, 56))
	_choisir_ref(p.slot if p.inv.slots[p.slot] != null else _premier())
	if _vu_ref == null:
		liste = true
	_volet(liste)
func _premier() -> Variant:
	for i in 36:
		if Game.player.inv.slots[i] != null:
			return i
	return null
func _case(ref: Variant, z: float) -> Control:
	var c = case_inv(ref, z)
	c.ombre = OMBRE
	c.actif = func(): return ref is int and typeof(_vu_ref) == typeof(ref) and _vu_ref == ref or ref is String and _vu_ref is String and _vu_ref == ref
	return c
func premier_choix() -> Control: ## la case choisie
	for c in _cases:
		if c.actif.call():
			return c
	return _cases[0]
func choisir_case(c: Control) -> void: ## clic simple
	if c.contenu() != null:
		_choisir_ref(c.ref)
		_volet(false)
func _choisir_ref(r: Variant) -> void:
	_vu_ref = r
	for c in _cases:
		c.queue_redraw()
	_maj_objet()
func _volet(l: bool) -> void:
	liste = l
	_d_liste.visible = l
	_d_objet.visible = not l
	_dessin.queue_redraw()
func _can_drop_data(_p: Vector2, d: Variant) -> bool: ## laisser tomber un objet dans l'eau le jette
	return hud != null and d is Dictionary and d.get("src", "") == "inv"

# ------------------------------------------------------------------ fermier
func _fermier() -> Control:
	var v: Control = _portrait()
	v.custom_minimum_size = Vector2(240, 350)
	var s: SubViewport = v.get_child(0) if v.get_child_count() else null
	if s:
		var c: Camera3D = s.get_children().filter(func(n): return n is Camera3D)[0]
		c.position = Vector3(1.6, 2.35, -3.6)
		c.look_at_from_position(c.position, Vector3(0, .93, 0))
		c.fov = 30
		for n in s.get_children():
			if n is WorldEnvironment:
				n.environment.ambient_light_energy = 1.0
			if n is DirectionalLight3D:
				n.light_energy = 1.7
			elif n is Node3D and not n is Camera3D: # le vrai corps du joueur remplace le modele nu
				n.queue_free()
		_corps_f = load("res://scripts/player/avatar.gd").new()
		_corps_f.ready.connect(_habiller)
		s.add_child(_corps_f)
		var tw := _corps_f.create_tween().set_loops()
		tw.tween_property(_corps_f, "rotation:y", .5, 2.4).set_trans(Tween.TRANS_SINE)
		tw.tween_property(_corps_f, "rotation:y", -.5, 2.4).set_trans(Tween.TRANS_SINE)
	return v

func _habiller() -> void:
	if _corps_f and _corps_f.is_node_ready():
		_corps_f.rig.lod = 0
		_corps_f.set_equip(_corps_f.equip_of(Game.player.inv))

# ------------------------------------------------------------------ volet des recettes
func _volet_recettes() -> Control:
	var v := W.vb(8)
	poser(v, Rect2(1224, 62, 322, 784))
	var h := W.hb(8)
	v.add_child(h)
	h.add_child(W.plein(_exact(W.txt("Recettes", 30, "encre", true), 32), true, false))
	var f := A.bouton(W.btn("Faisable", func(): pass, "", "Onglet"), 21)
	f.toggle_mode = true
	f.button_pressed = faisable
	f.toggled.connect(func(x): faisable = x; _sale = true)
	h.add_child(f)
	var c := W.hb(2)
	v.add_child(c)
	var gr := ButtonGroup.new()
	for k in CATS:
		var b := W.btn("", func(): cat = k[0]; _sale = true, k[2], "Onglet")
		b.toggle_mode = true
		b.button_group = gr
		b.button_pressed = cat == k[0]
		b.custom_minimum_size = Vector2(44, 42)
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.add_theme_constant_override("icon_max_width", 20)
		for e in ["normal", "hover", "pressed", "hover_pressed"]:
			var st: StyleBox = theme.get_stylebox(e, "Onglet").duplicate()
			st.genre = "onglet"
			st.etat = {"normal": 0, "hover": 1}.get(e, 2)
			st.content_margin_left = 6
			st.content_margin_right = 12
			b.add_theme_stylebox_override(e, st)
		b.mouse_entered.connect(func(): bulle(b, [[k[1], 18, "encre"]]))
		b.mouse_exited.connect(func(): bulle_non(b))
		c.add_child(W.plein(b, true, false))
	var ch := W.champ("", "Chercher une recette", func(t): _cherche = W.sans_accent(t); _sale = true, 150)
	ch.clear_button_enabled = true
	v.add_child(ch)
	_liste = W.vb(3)
	v.add_child(W.defile(_liste))
	return v
static func _exact(l: Label, z: int) -> Label:
	l.add_theme_font_size_override("font_size", maxi(17, z))
	return l
func _choisir(i: int) -> void:
	super(i)
	_maj_recette()

# ------------------------------------------------------------------ objet choisi
func _maj_objet() -> void:
	var p := Game.player
	var s = p.inv.at(_vu_ref) if _vu_ref != null else null
	var sig := str(_vu_ref, s)
	if sig == _sig:
		return
	_sig = sig
	W.vider(_corps_objet)
	if s == null:
		return
	var it: Dictionary = Data.items[s.id]
	_corps_objet.add_child(_image(s.id))
	var y := 318.0
	var tz := A.tient(it.n, 40, 322)
	var ti := _exact(W.txt(it.n, 40, "encre", true), roundi(tz))
	_met(ti, Rect2(1224, y, 322, 42))
	var info := W.infos(s.id, s)
	_met(_exact(W.txt("%s, %d exemplaire%s" % [info[1][0], s.n, "s" if s.n > 1 else ""], 16), 16), Rect2(1224, y + 44, 322, 20))
	var v := W.vb(6)
	_met(v, Rect2(1224, 398, 322, 10))
	var alerte := ""
	for e in info.slice(2):
		if e[2] == "mal":
			alerte = e[0]
		elif not String(e[0]).begins_with("Usure") and not String(e[0]).begins_with("Valeur"):
			v.add_child(_exact(W.para(e[0], 18, "encre" if e[2] == "doux" else e[2]), 18))
	if alerte != "":
		var al := W.toile(Vector2(322, 74), func(t: Control):
			var ci := t.get_canvas_item(); A.planche(ci, Rect2(0, 8, 314, 64), "rouge", 8); A.cube_(ci, Rect2(18, 24, 14, 18), "jaune", 4); A.cube_(ci, Rect2(18, 50, 14, 8), "jaune", 4)
			A.ecrit(ci, Vector2(50, 32), alerte, A.tient(alerte, 18, 250, false), Color.WHITE, 0, false))
		v.add_child(al)
	if s.has("dur") or s.get("data") is Dictionary and s.data.has("eau"):
		var eau: bool = not s.has("dur")
		var a: float = s.data.eau if eau else s.dur
		var b: float = maxf(1, it.get("cap", 1) if eau else it.get("dur", 1))
		v.add_child(W.toile(Vector2(322, 60), func(t: Control):
			var ci := t.get_canvas_item(); A.ecrit(ci, Vector2(0, 6), "Eau" if eau else "Solidité", 18, A.BRUN, 0, false); A.ecrit(ci, Vector2(320, 6), "%d / %d" % [ceili(a), int(b)], 18, A.BRUN, 2, false)
			A.cubes(ci, Vector2(0, 36), 12, a / b * 12, 20, "orange" if not eau else "vert", 27)))
	if int(it.get("v", 0)) > 0:
		v.add_child(_exact(W.txt("Valeur : %d pièce%s" % [int(it.v), "s" if it.v > 1 else ""], 16, "doux"), 16))
	var equipe: bool = _vu_ref is String
	var act := {"food": "Manger", "drink": "Boire", "heal": "Se soigner", "armor": "Retirer" if equipe else "Équiper"}.get(it.k, "Prendre en main") as String
	_met(A.bouton(W.btn(act, _agir), 30, "Vert"), Rect2(1224, 714, 322, 60))
	_met(A.bouton(W.btn("Diviser", func(): p.inv.split(_vu_ref)), 26), Rect2(1224, 786, 158, 54)).disabled = equipe or s.n < 2
	_met(A.bouton(W.btn("Jeter", func(): p.drop(_vu_ref)), 26), Rect2(1388, 786, 158, 54))
func _met(c: Control, r: Rect2) -> Control:
	_corps_objet.add_child(c)
	c.position = r.position
	c.custom_minimum_size.x = r.size.x
	c.size = r.size
	return c
func _agir() -> void:
	var p := Game.player
	var s = p.inv.at(_vu_ref)
	if s == null:
		return
	if Data.items[s.id].k in ["food", "drink", "heal", "armor"]:
		p.use(_vu_ref)
		return
	if _vu_ref is int: # l'objet passe dans la barre et dans la main
		if _vu_ref >= 9:
			p.inv.move(_vu_ref, p.slot)
			_choisir_ref(p.slot)
		else:
			p.select(_vu_ref)
	if hud:
		hud.fermer()
func _image(id: String) -> Control: ## ciel, ile et l'objet en relief qui tourne
	var c := Control.new()
	c.mouse_filter = MOUSE_FILTER_IGNORE
	var m := ""
	for d in ["items/", "build/"]:
		if m == "" and Models.has(d + id):
			m = d + id
	c.add_child(W.toile(Vector2(1600, 330), func(t: Control):
		var ci := t.get_canvas_item(); var r := Rect2(1224, 62, 322, 240); Peau.rect(ci, r, Color("#7a4520")); Peau.rect(ci, r.grow_individual(-4, -4, 0, 0), Color("#7cc4ec")); Peau.rect(ci, Rect2(1228, 212, 318, 90), Color("#c4e8f7"))
		for q in [[30, 40, 70, 12], [46, 28, 34, 12], [230, 70, 64, 12], [244, 60, 30, 10]]: Peau.rect(ci, Rect2(r.position + Vector2(q[0], q[1]), Vector2(q[2], q[3])), Color.WHITE)
		A.ile(ci, Rect2(1308, 205, 154, 105), true)
		if m == "": A.objet(ci, id, Rect2(1300, 84, 170, 170))))
	if m == "":
		return c
	var v := SubViewportContainer.new()
	v.stretch = true
	v.mouse_filter = MOUSE_FILTER_IGNORE
	v.position = Vector2(1275, 66)
	v.size = Vector2(220, 212)
	var s := SubViewport.new()
	s.own_world_3d = true
	s.transparent_bg = true
	s.msaa_3d = Viewport.MSAA_4X
	v.add_child(s)
	var n := Models.instance(m)
	var pivot := Node3D.new()
	pivot.add_child(n)
	s.add_child(pivot)
	var bo := AABB()
	for x in n.find_children("*", "MeshInstance3D", true, false):
		var tr: Transform3D = Transform3D.IDENTITY
		var y: Node = x
		while y != n:
			tr = y.transform * tr
			y = y.get_parent()
		bo = tr * x.get_aabb() if bo.size == Vector3.ZERO else bo.merge(tr * x.get_aabb())
	n.position -= bo.get_center()
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = maxf(.05, bo.size.length() * .96)
	s.add_child(cam)
	cam.look_at_from_position(Vector3(1, .8, 1).normalized() * 20, Vector3.ZERO)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-50, 10, 0)
	l.light_energy = 1.6
	s.add_child(l)
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_CLEAR_COLOR
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color("#dfe8f4")
	e.environment.ambient_light_energy = .9
	s.add_child(e)
	pivot.create_tween().set_loops().tween_property(pivot, "rotation:y", TAU, 14).from(0.0)
	c.add_child(v)
	return c

# ------------------------------------------------------------------ rafraichissement
func maj() -> void:
	maj_cases()
	_sale = true
	_habiller()
	_redessine = 0.0
	if _corps_objet and not liste:
		if _vu_ref == null or Game.player.inv.at(_vu_ref) == null:
			_vu_ref = _premier()
		_choisir_ref.call_deferred(_vu_ref)
func _process(dt: float) -> void:
	_temps += dt
	super(dt)
	_redessine -= dt
	if _dessin and (_redessine <= 0 or Game.player.craft_queue): # les jauges changent lentement, la fabrication a chaque image
		_redessine = .25
		_dessin.queue_redraw()
	if _toile_fond:
		_toile_fond.queue_redraw()
func _maj_stats() -> void:
	pass
func _maj_detail() -> void:
	_maj_recette()
func _maj_file() -> void:
	pass
func _maj_recette() -> void:
	if _bf == null:
		return
	_redessine = 0.0
	var p := Game.player
	var r: Dictionary = Data.recipes[choisi] if choisi >= 0 else {}
	var su: bool = not r.is_empty() and p.known(r)
	_bf.text = "Fabriquer" if su or r.is_empty() else "Voir l'arbre"
	for c in _bf.pressed.get_connections():
		_bf.pressed.disconnect(c.callable)
	_bf.pressed.connect(func():
		Sfx.play("valider" if su else "clic")
		if su:
			_fabriquer(1)
		elif hud and not r.is_empty():
			hud.ouvrir("competences", {"id": r.skill}))
	_bf.disabled = r.is_empty() or su and p.craft_why(choisi) != ""
	var m := _max(choisi) if su else 0
	for j in 2:
		var n: int = [5, m][j]
		_bx[j].visible = su and n > 1 and m >= n and (j == 0 or m > 5)
		_bx[j].text = "×%d" % n
		_bx[j].set_meta("n", n)

# ------------------------------------------------------------------ planches et textes
func _planches(t: Control) -> void:
	var ci := t.get_canvas_item()
	var p := Game.player
	A.panneau(ci, Rect2(24, 34, 366, 58), true)
	A.ecrit(ci, Vector2(44, 50), "Ton fermier", 30)
	A.ecrit(ci, Vector2(372, 53), "Niveau %d" % p.level, 25, A.JAUNE, 2)
	Peau.image(ci, A.tx("ile_grande"), Rect2(102, 516, 208, 120), Color(.1, .3, .45, .5))
	Peau.image(ci, A.tx("ile_grande"), Rect2(102, 510, 208, 120))
	for e in PLACES.values() + [["Main", 20, 541]]:
		A.planche(ci, Rect2(e[1] + 4, e[2] + 55, 76, 26), "brun", 6)
		A.ecrit(ci, Vector2(e[1] + 42, e[2] + 57), e[0], 21, Color.WHITE, 1)
	A.panneau(ci, Rect2(24, 706, 366, 158))
	var y := 727.0
	for e in [["Vie", "%d / %d" % [ceili(p.hp), roundi(p.max_hp)]], ["Protection", W.pc(p.armor())], ["Discrétion", W.pc(clampf(1.0 - p.stealth(), 0, 1))], ["Chaleur", "%d °C, %s" % [roundi(p.temp), _climat(p)]], ["Pièces", W.nb(p.gold)]]:
		A.ecrit(ci, Vector2(48, y), e[0], 17, A.BRUN, 0, false)
		A.ecrit(ci, Vector2(368, y), e[1], 17, A.BRUN, 2, false)
		y += 25
	A.panneau(ci, Rect2(436, 34, 716, 58), true)
	A.ecrit(ci, Vector2(456, 50), "Sac à dos", 30)
	var n: int = p.inv.slots.filter(func(x): return x != null).size()
	A.ecrit(ci, Vector2(1044, 53), "%d île%s prise%s sur 36" % [n, "s" if n > 1 else "", "s" if n > 1 else ""], 24, A.CREME, 2)
	_recette(ci, p)
	A.panneau(ci, Rect2(1200, 34, 370, 830))
static func _climat(p: Node) -> String:
	var e: float = p.exposure if p.get("exposure") != null else 0.0
	return "tu gèles" if e < -.45 else "il fait frais" if e < -.15 else "trop chaud" if e > .45 else "il fait bon" if e > .15 else "il fait doux"
func _recette(ci: RID, p: Node) -> void:
	A.panneau(ci, Rect2(436, 596, 716, 268))
	if choisi < 0:
		A.ecrit(ci, Vector2(460, 618), "Aucune recette ne correspond", 32, A.BRUN)
		return
	var r: Dictionary = Data.recipes[choisi]
	var su: bool = p.known(r)
	var ti: String = Data.item_name(r.out) + (" ×%d" % int(r.q) if r.q > 1 else "")
	var w := A.ecrit(ci, Vector2(460, 618), ti, A.tient(ti, 32, 290), A.BRUN)
	var po: String = W.POSTES[r.st] + ", %s" % W.duree(p.craft_time(choisi))
	A.ecrit(ci, Vector2(476 + w, 627), po, A.tient(po, 16, 456 - w, false), A.BRUN if r.st == "" or r.st in p.stations() else Color("#b02a1c"), 0, false)
	Peau.rect(ci, Rect2(460, 656, 668, 124), Color("#1f7fb0"))
	Peau.rect(ci, Rect2(464, 660, 664, 120), Color("#2e9fd0"))
	for q in [[40, 24, 40], [220, 100, 48], [430, 20, 36], [600, 104, 40], [330, 14, 28]]:
		Peau.rect(ci, Rect2(460 + q[0], 656 + q[1], q[2], 4), Color("#4fb9dd"))
	var ing: Array = r["in"].keys()
	var pas := 146.0 if ing.size() <= 3 else 440.0 / ing.size()
	var x0 := 460.0 + (513 - ing.size() * pas) * .5 # le tout centre
	var rx := x0 + ing.size() * pas + 49 # ile du resultat
	var x := x0 + 42
	while x < rx + 23: # pont de planches jusqu'au resultat
		Peau.rect(ci, Rect2(x, 718, 12, 14), Color("#b2743a"))
		Peau.rect(ci, Rect2(x, 718, 12, 3), Color("#e6ab62"))
		x += 16
	Peau.rect(ci, Rect2(x0 + 42, 710, rx + 11 - x0 - 42, 4), Color("#fbe38c"))
	x = x0 + 44
	while x < rx + 13:
		Peau.rect(ci, Rect2(x, 710, 4, 12), Color("#6b3f22"))
		x += 46
	for j in ing.size():
		var a: int = p.inv.count(ing[j])
		var b := int(r["in"][ing[j]])
		var o := x0 + j * pas
		A.ile(ci, Rect2(o, 695, 83.6, 57))
		A.objet(ci, ing[j], Rect2(o + 6, 659, 72, 72))
		A.planche(ci, Rect2(o + 6, 748, 72, 26), "vert" if a >= b else "rouge", 5)
		A.ecrit(ci, Vector2(o + 42, 752), "%d / %d" % [a, b], 16, Color.WHITE, 1, false)
	A.ile(ci, Rect2(rx, 694, 105.6, 72), true)
	A.objet(ci, r.out, Rect2(rx + 11, 657, 84, 84), 1.0 if su else .6)
	var f: Array = p.craft_queue
	if f: # fabrication en cours
		var enc := "En cours : %s%s" % [Data.item_name(f[0].id), ", puis %d autre%s" % [f.size() - 1, "s" if f.size() > 2 else ""] if f.size() > 1 else ""]
		A.ecrit(ci, Vector2(460, 796), enc, A.tient(enc, 17, 320, false), A.BRUN, 0, false)
		A.cubes(ci, Vector2(460, 824), 12, (1.0 - f[0].t / maxf(.01, f[0].total)) * 12, 14, "vert", 20)
		return
	var l1: String = W.infos(r.out)[2][0] if W.infos(r.out).size() > 2 else W.NOMS_GENRES.get(Data.items[r.out].k, "")
	var l2: String = p.craft_why(choisi)
	var m := _max(choisi)
	if not su:
		l2 = "Demande la compétence %s." % Data.skills[r.skill].n
	elif l2 == "":
		l2 = "Assez d'ingrédients pour %d." % m
	var place := 440.0 if not _bx[0].visible else 320.0
	A.ecrit(ci, Vector2(460, 799), l1, A.tient(l1, 17, place, false), A.BRUN, 0, false)
	A.ecrit(ci, Vector2(460, 822), l2, A.tient(l2, 17, place, false), A.BRUN if su and p.craft_why(choisi) == "" else Color("#b02a1c"), 0, false)
