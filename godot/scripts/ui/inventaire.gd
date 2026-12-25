extends "res://scripts/ui/fenetre.gd"
## Sac, equipement et fabrication. args.st : poste ouvert (liste filtree).
const CATS := [["tout", "Tout", "sac"], ["outil", "Outils", "marteau"], ["arme", "Armes", "epee"], ["armure", "Tenues", "bouclier"], ["repas", "Repas", "faim"], ["mat", "Matières", "pierre"]]
static var cat := "tout"
static var faisable := false
static var choisi := -1
var _liste: VBoxContainer
var _detail: VBoxContainer
var _file: HBoxContainer
var _stats: VBoxContainer
var _cherche := ""
var _lignes := {}
var _sale := true
var _t := 0.0
var _postes: Array = []
var _dernier: Array = []
func _regler() -> void:
	nom = "inventaire"
	titre = "Sac et fabrication"
	icone = "sac"
func _construire() -> void:
	var st: String = args.get("st", "")
	if st != "":
		tete.get_child(1).text = W.POSTES.get(st, "Poste")
		cat = "tout"
		choisi = -1
	var h := W.hb(20)
	corps.add_child(W.plein(h))
	# colonne du personnage
	var g := W.vb(10)
	g.custom_minimum_size.x = 218
	h.add_child(g)
	var e := W.hb(10)
	g.add_child(e)
	var ec := W.vb(8)
	e.add_child(ec)
	for k in Game.player.inv.EQUIP:
		ec.add_child(case_inv(k, 62))
	e.add_child(W.plein(_portrait()))
	_stats = W.vb(4)
	g.add_child(W.plein(W.carte(_stats)))
	# sac
	var m := W.vb(10)
	h.add_child(m)
	m.add_child(grille_sac(56))
	var a := W.hb(10)
	m.add_child(a)
	a.add_child(W.btn("Trier", func(): Game.player.inv.sort(), "vitesse", "", 17))
	a.add_child(W.plein(W.para("Maj-clic : transférer.  Clic droit : diviser.  Double-clic : utiliser.  Touches 1 à 9 : vers la barre.", 14, "doux")))
	m.add_child(W.txt("En cours de fabrication", 20, "accent", true))
	_file = W.hb(8)
	_file.custom_minimum_size.y = 58
	m.add_child(_file)
	# fabrication
	var d := W.vb(8)
	h.add_child(W.plein(d))
	var c := W.hb(4)
	d.add_child(c)
	var gr := ButtonGroup.new()
	for k in CATS:
		var b := W.btn("", func(): cat = k[0]; _sale = true, k[2], "Onglet")
		b.toggle_mode = true
		b.button_group = gr
		b.button_pressed = cat == k[0]
		b.custom_minimum_size = Vector2(46, 40)
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.mouse_entered.connect(func(): bulle(b, [[k[1], 18, "encre"]]))
		b.mouse_exited.connect(func(): bulle_non(b))
		c.add_child(W.plein(b, true, false))
	var r := W.hb(8)
	d.add_child(r)
	var ch := W.champ("", "Chercher une recette", func(t): _cherche = W.sans_accent(t); _sale = true, 150)
	ch.clear_button_enabled = true
	r.add_child(W.plein(ch, true, false))
	var f := W.btn("Faisable", func(): pass, "coche", "Onglet", 16)
	f.toggle_mode = true
	f.button_pressed = faisable
	f.toggled.connect(func(x): faisable = x; _sale = true)
	r.add_child(f)
	_liste = W.vb(3)
	d.add_child(W.defile(_liste))
	_detail = W.vb(6)
	var cd := W.carte(_detail)
	cd.custom_minimum_size.y = 236
	d.add_child(cd)
func _portrait() -> Control:
	var v := SubViewportContainer.new()
	v.stretch = true
	v.custom_minimum_size = Vector2(130, 272)
	v.mouse_filter = MOUSE_FILTER_IGNORE
	if not Models.has("creatures/joueur"):
		return W.toile(Vector2(130, 272), func(t: Control): Peau.icone(t.get_canvas_item(), "main", Rect2(t.size * .5 - Vector2(45, 45), Vector2(90, 90)), Peau.col("doux", .4)))
	var s := SubViewport.new()
	s.own_world_3d = true
	s.transparent_bg = true
	s.msaa_3d = Viewport.MSAA_4X
	v.add_child(s)
	var n := Models.instance("creatures/joueur")
	s.add_child(n)
	var c := Camera3D.new()
	c.position = Vector3(0, 1.0, -3.3)
	c.rotation.y = PI
	c.fov = 36
	s.add_child(c)
	c.add_child(Models.contour(1.2))
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-35, 150, 0)
	l.light_energy = 1.5
	s.add_child(l)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("#cfd8e6")
	env.environment.ambient_light_energy = .7
	s.add_child(env)
	var tw := n.create_tween().set_loops()
	tw.tween_property(n, "rotation:y", .5, 2.4).set_trans(Tween.TRANS_SINE)
	tw.tween_property(n, "rotation:y", -.5, 2.4).set_trans(Tween.TRANS_SINE)
	return v
func maj() -> void:
	maj_cases()
	_sale = true
func _process(dt: float) -> void:
	super(dt)
	if Game.player == null:
		return
	_t -= dt
	if _t <= 0:
		_t = .25
		_maj_stats()
		if Game.player.stations() != _postes:
			_postes = Game.player.stations().duplicate()
			_sale = true
	if _sale:
		_sale = false
		_maj_liste()
		_maj_detail()
		_maj_file()
	for c in _file.get_children():
		c.queue_redraw()
func _maj_stats() -> void:
	var p := Game.player
	W.vider(_stats)
	_stats.add_child(W.txt("Niveau %d" % p.level, 24, "accent", true))
	var l := [["Vie", "%d/%d" % [ceili(p.hp), roundi(p.max_hp)]], ["Protection", W.pc(p.armor())], ["Discrétion", W.pc(clampf(1.0 - p.stealth(), 0, 1))], ["Température", "%d °C" % roundi(p.temp)], ["Pièces", W.nb(p.gold)]]
	for b in p.buffs:
		l.append([W.BONUS.get(b, [b])[0], W.duree(p.buffs[b])])
	for e in l:
		var h := W.hb(4)
		h.add_child(W.txt(e[0], 16, "doux"))
		h.add_child(W.esp())
		h.add_child(W.txt(e[1], 16))
		_stats.add_child(h)
static func categorie(id: String) -> String:
	var it: Dictionary = Data.items[id]
	if it.has("ration"): return "repas" # pour les betes
	if id.begins_with("selle"): return "outil"
	match it.k:
		"tool":
			return "arme" if it.tool in ["spear", "sword", "bow"] else "outil"
		"ammo":
			return "arme"
		"armor":
			return "armure"
		"build":
			return "maison"
		"food", "heal":
			return "repas" if id != "bandage" else "outil"
		"drink":
			return "outil"
	return "mat"
func _visibles() -> Array:
	var p := Game.player
	var l := []
	var st: String = args.get("st", "")
	for i in Data.recipes.size():
		var r: Dictionary = Data.recipes[i]
		if st != "" and r.st != st and not (st == "cuisine" and r.st == "feu"):
			continue
		if cat != "tout" and categorie(r.out) != cat:
			continue
		if _cherche != "" and not W.sans_accent(Data.item_name(r.out)).contains(_cherche):
			continue
		var ok: bool = p.can_craft(i)
		if faisable and not ok:
			continue
		l.append([i, 0 if ok else 1 if p.known(r) else 2])
	l.sort_custom(func(a, b): return a[1] < b[1] or (a[1] == b[1] and a[0] < b[0]))
	return l
func _maj_liste() -> void:
	var l := _visibles()
	if choisi < 0 or not l.any(func(e): return e[0] == choisi):
		choisi = l[0][0] if l else -1
	if l == _dernier and _liste.get_child_count() > 0:
		for b in _liste.get_children():
			if b.get_child_count():
				b.get_child(0).queue_redraw()
		return
	_dernier = l
	W.vider(_liste)
	_lignes.clear()
	if l.is_empty():
		_liste.add_child(W.para("Aucune recette ne correspond. Change de catégorie ou retire le filtre « Faisable ».", 17, "doux"))
		return
	for e in l:
		var i: int = e[0]
		var b := W.btn("", _choisir.bind(i), "", "Plat")
		b.custom_minimum_size.y = 46
		_liste.add_child(b)
		_lignes[i] = b
		var t := W.toile(Vector2.ZERO, _ligne.bind(i))
		t.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		b.add_child(t)
		b.gui_input.connect(func(ev): if ev is InputEventMouseButton and ev.pressed and ev.double_click: _fabriquer(1))
func _choisir(i: int) -> void:
	choisi = i
	_maj_detail()
	for k in _lignes:
		_lignes[k].get_child(0).queue_redraw()
func _ligne(t: Control, i: int) -> void:
	var ci := t.get_canvas_item()
	var r: Dictionary = Data.recipes[i]
	var p := Game.player
	var ok: bool = p.known(r)
	var peut: bool = p.can_craft(i)
	var c := Peau.col("encre" if ok else "doux")
	if i == choisi:
		Peau.boite(ci, Rect2(Vector2.ZERO, t.size), "survol", 2)
	W.objet(ci, r.out, Rect2(6, 4, 38, 38), 1.0 if ok else .45)
	Peau.texte(ci, Vector2(54, 21), Data.item_name(r.out) + ("  ×%d" % int(r.q) if r.q > 1 else ""), 18, c)
	var s: String = "Requiert : %s" % Data.skills[r.skill].n if not ok else W.POSTES[r.st]
	var loin: bool = ok and r.st != "" and not r.st in p.stations()
	Peau.texte(ci, Vector2(54, 39), s, 14, Peau.col("mal") if loin or not ok else Peau.col("doux"))
	Peau.icone(ci, "cadenas" if not ok else "coche" if peut else "moins", Rect2(t.size.x - 34, 12, 22, 22), Peau.col("doux" if not peut else "bien"))
func _maj_detail() -> void:
	W.vider(_detail)
	if choisi < 0:
		return
	var r: Dictionary = Data.recipes[choisi]
	var p := Game.player
	var h := W.hb(12)
	_detail.add_child(h)
	h.add_child(W.img_objet(r.out, 58))
	var v := W.vb(0)
	h.add_child(W.plein(v))
	v.add_child(W.txt(Data.item_name(r.out), 24, "accent", true))
	var inf := W.infos(r.out)
	v.add_child(W.para(inf[2][0] if inf.size() > 3 else inf[1][0], 15, "doux"))
	h.mouse_filter = MOUSE_FILTER_PASS
	h.mouse_entered.connect(func(): bulle(h, W.info_recette(choisi)))
	h.mouse_exited.connect(func(): bulle_non(h))
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 14)
	g.add_theme_constant_override("v_separation", 2)
	_detail.add_child(g)
	for m in r["in"]:
		var a: int = p.inv.count(m)
		var n := int(r["in"][m])
		var li := W.hb(6)
		li.add_child(W.img_objet(m, 28))
		li.add_child(W.txt("%s  %d/%d" % [Data.item_name(m), a, n], 16, "encre" if a >= n else "mal"))
		g.add_child(W.plein(li, true, false))
	_detail.add_child(W.esp())
	var w: String = p.craft_why(choisi)
	var m := _max(choisi)
	if not p.known(r):
		_detail.add_child(W.btn("Voir la compétence : %s" % Data.skills[r.skill].n, func(): hud.ouvrir("competences", {"id": r.skill}), "arbre", "", 17))
		return
	if w != "":
		_detail.add_child(W.para(w, 16, "mal"))
	var b := W.hb(8)
	_detail.add_child(b)
	var f := W.btn("Fabriquer", _fabriquer.bind(1), "marteau")
	f.disabled = w != ""
	b.add_child(W.plein(f, true, false))
	for n in [5, m]:
		if n > 1 and (n == m or m > 5):
			var q := W.btn("×%d" % n, _fabriquer.bind(n))
			q.disabled = n > m
			b.add_child(q)
func _max(i: int) -> int:
	var n: int = 40 - Game.player.craft_queue.size()
	for m in Data.recipes[i]["in"]:
		n = mini(n, Game.player.inv.count(m) / int(Data.recipes[i]["in"][m]))
	return n
func _fabriquer(n: int) -> void:
	if Game.player.craft(choisi, n):
		_sale = true
func _maj_file() -> void:
	W.vider(_file)
	var q: Array = Game.player.craft_queue
	if q.is_empty():
		_file.add_child(W.txt("Rien pour l'instant.", 16, "doux"))
		return
	var l := [] # regroupe les fabrications identiques qui se suivent
	for k in q.size():
		if l and l[-1][0] == q[k].id:
			l[-1][1] += 1
			l[-1][2] = k
		else:
			l.append([q[k].id, 1, k])
	for e in l.slice(0, 8):
		var t := W.toile(Vector2(54, 54), func(c: Control):
			var ci := c.get_canvas_item(); var qq: Array = Game.player.craft_queue; Peau.boite(ci, Rect2(Vector2.ZERO, c.size), "case", 0); W.objet(ci, e[0], Rect2(7, 5, 40, 40))
			if e[1] > 1: Peau.texte(ci, Vector2(49, 48), "×%d" % e[1], 15, Color(Peau.s.case[0]), 2, false, 5, Color(Peau.s.case[1]))
			if e[2] < e[1] and qq: Peau.jauge(ci, Rect2(5, 46, 44, 5), 1.0 - qq[0].t / qq[0].total, Peau.col("accent")))
		t.mouse_filter = MOUSE_FILTER_STOP
		t.mouse_entered.connect(func(): bulle(t, [[Data.item_name(e[0]), 18, "encre"], ["Clic : annuler et récupérer les ressources", 15, "doux"]]))
		t.mouse_exited.connect(func(): bulle_non(t))
		t.gui_input.connect(func(ev): if ev is InputEventMouseButton and ev.pressed: Game.player.cancel_craft(e[2]))
		_file.add_child(t)
