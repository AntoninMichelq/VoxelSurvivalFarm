extends "res://scripts/ui/fenetre.gd"
## Objectifs, statistiques de la partie et bestiaire.
const B := preload("res://scripts/ui/betes.gd")
const TYPES := {"collect": "main", "craft": "marteau", "place": "maison", "eat": "faim", "skill": "arbre", "till": "pousse", "plant": "pousse", "harvest": "panier", "kill": "epee", "sell": "or", "biomes": "carte", "tame": "patte", "ride": "fleche", "pack": "groupe"}
var _obj: VBoxContainer
var _st: VBoxContainer
var _ch: Control
var _actuel: Control
var _defil: ScrollContainer
func _regler() -> void:
	nom = "journal"
	titre = "Objectifs"
	icone = "parchemin"
	taille = Vector2(1360, 780)
func _construire() -> void:
	var h := W.hb(20)
	corps.add_child(W.plein(h))
	_obj = W.vb(6)
	var g: VBoxContainer = W.plein(W.vb(14))
	g.size_flags_stretch_ratio = 1.7
	h.add_child(g)
	_defil = W.au_clavier(W.defile(_obj))
	_defil.size_flags_stretch_ratio = .8
	g.add_child(_defil)
	var d := W.vb(14)
	h.add_child(W.plein(d))
	_st = W.vb(3)
	d.add_child(W.carte(_st, "Statistiques", "horloge"))
	_ch = HFlowContainer.new()
	for e in ["h_separation", "v_separation"]: _ch.add_theme_constant_override(e, 4)
	for id in Data.creatures: _ch.add_child(_bete(id))
	g.add_child(W.plein(W.carte(W.defile(_ch), "Bestiaire", "patte")))
	premier_focus(_defil)
func maj() -> void:
	var p := Game.player
	if p == null:
		return
	W.vider(_obj)
	var q: int = p.quests_done
	for i in Data.quests.size():
		if i > q + 3 :
			break
		var e: Dictionary = Data.quests[i]
		var fait := i < q
		var c := W.hb(12)
		var v := W.vb(4)
		c.add_child(W.img("coche" if fait else TYPES.get(e.t, "drapeau"), 30 if i == q else 22, "bien" if fait else "accent" if i == q else "doux"))
		c.add_child(W.plein(v))
		v.add_child(W.para(e.txt, 21 if i == q else 17, "doux" if fait or i > q else "encre"))
		if i == q:
			var n: int = p.quest_progress()
			v.add_child(W.toile(Vector2(10, 18), func(t: Control): Peau.jauge(t.get_canvas_item(), Rect2(3, 3, t.size.x - 90, 12), n / float(e.n), Peau.col("accent")); Peau.texte(t.get_canvas_item(), Vector2(t.size.x, 16), "%d/%d" % [n, int(e.n)], 17, Peau.col("encre"), 2)))
			v.add_child(W.txt("Récompense : %d xp%s" % [int(e.xp), " et %d pièces" % int(e.gold) if e.gold else ""], 16, "accent"))
			var k := W.carte(c)
			_actuel = k
			_obj.add_child(k)
		else:
			_obj.add_child(W.marge(c, 16, 2, 8, 2))
	if q + 3 < Data.quests.size() - 1:
		_obj.add_child(W.marge(W.txt("Encore %d objectifs à découvrir" % (Data.quests.size() - q - 4), 15, "doux"), 50, 2))
	elif q >= Data.quests.size():
		_obj.add_child(W.carte(W.para("Tous les objectifs sont atteints. Ce monde est à toi.", 20, "accent")))
	(func(): if is_instance_valid(_actuel): _defil.ensure_control_visible(_actuel)).call_deferred()
	var s: Dictionary = p.stats
	W.vider(_st)
	for e in [["Temps de jeu", W.duree(s.temps)], ["Jour", str(Game.day)], ["Distance parcourue", "%s km" % W.dec(s.distance / 1000.0)], ["À la nage", "%s m" % W.nb(int(s.nage))], ["Dinosaures abattus", W.nb(s.kills)], ["Alphas vaincus", str(s.alphas)], ["Plus belle proie", s.record_kill if s.record_kill != "" else "aucune"], ["Récoltes", W.nb(s.recoltes)], ["Objets fabriqués", W.nb(s.fabriques)], ["Poissons pêchés", W.nb(s.poissons)], ["Plus gros poisson", "%s (%s kg)" % [s.record_poisson_nom, W.dec(s.record_poisson)] if s.record_poisson > 0 else "aucun"], ["Or gagné", W.nb(s.or_gagne)], ["Morts", str(s.morts)]]:
		var l := W.hb(6)
		l.add_child(W.txt(e[0], 17, "doux"))
		l.add_child(W.esp())
		l.add_child(W.txt(e[1], 17))
		_st.add_child(l)
	for b in _ch.get_children(): b.get_child(0).queue_redraw()
static func _n(quoi: String, id: String) -> int: return int(Game.player.progress.counts.get("%s:%s" % [quoi, id], 0))
func _bete(id: String) -> Button: ## son image, ou son ombre tant qu'elle n'est ni prise ni apprivoisee
	var b := W.btn("", func(): pass, "", "Onglet")
	b.custom_minimum_size = Vector2(62, 62)
	b.add_child(W.toile(Vector2(62, 62), func(t: Control):
		var n := _n("kill", id) + _n("fish", id) + _n("tame", id)
		if _vues.has(id): Peau.image(t.get_canvas_item(), B.portrait(id), Rect2(5, 3, 52, 52), Color.WHITE if n else Color(0, 0, 0, .55))
		else: _a_lire.append(id)
		if n: Peau.texte(t.get_canvas_item(), Vector2(58, 58), str(n), 17, Color.WHITE, 2, false, 6)))
	var f := func():
		var n := _n("kill", id) + _n("fish", id) + _n("tame", id)
		var l := [[Data.creatures[id].n if n else "Espèce inconnue", 21, "accent"], [B.approche(id), 17, "encre"], ["Aime : " + ", ".join(B.aliments(id).map(func(o): return Data.item_name(o).to_lower())) + " (préféré : le premier)", 17, "encre"]]
		for e in B.tableau(id): l.append(["%s : %s" % [e[0], e[1].left(1).to_lower() + e[1].substr(1)], 17, "mal" if e[2] else "doux"])
		if n: l.append(["Abattus : %d" % (_n("kill", id) + _n("fish", id)), 17, "doux"])
		bulle(b, l)
	for s in [b.mouse_entered, b.focus_entered]: s.connect(f)
	for s in [b.mouse_exited, b.focus_exited]: s.connect(func(): bulle_non(b))
	return b
var _vues := {}
var _a_lire: Array = []
func _process(dt: float) -> void: ## quelques images a la fois, pour ouvrir sans attendre
	super(dt)
	var t0 := Time.get_ticks_usec()
	while _a_lire and Time.get_ticks_usec() - t0 < 6000:
		var id: String = _a_lire.pop_front()
		B.portrait(id)
		_vues[id] = true
		_ch.get_child(Data.creatures.keys().find(id)).get_child(0).queue_redraw()
