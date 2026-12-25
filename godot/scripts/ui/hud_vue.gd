extends Control
## Affichage permanent : jauges, barre rapide, boussole, heure, objectif, viseur, cible, alertes, messages, discussion.
const Peau := preload("res://scripts/ui/skin.gd")
const W := preload("res://scripts/ui/w.gd")
const Case := preload("res://scripts/ui/case.gd")
const A := preload("res://scripts/ui/archipel.gd")
const So_ := preload("res://scripts/ui/sobre.gd")
const B := preload("res://scripts/ui/betes.gd")
const METEO := {"clair": "Clair", "pluie": "Pluie", "orage": "Orage", "neige": "Neige", "brume": "Brume", "tempete_sable": "Tempête de sable", "cendres": "Pluie de cendres"}
var hud: Node
var sommeil := false
var _vit: Control
var _hot: Control
var _niv: Control
var _bous: Control
var _heure: Control
var _but: Control
var _vis: Control
var _notif: VBoxContainer
var _bonus: Control
var _disc: VBoxContainer
var _saisie: LineEdit
var _msgs: VBoxContainer
var _joueurs: Control
var _annonce: Control
var _cib_bas := 0.0 ## bas de la fiche de la bete visee
var _alerte: Control
var _equipe: Control
var _troupe: Control ## vignettes de mes compagnons actifs
var _troupe_l: Array = []
var _monte := 0 ## cid de ma monture
var _selle_t := 0.0 ## rappel des touches, juste apres s'etre mis en selle
var _t := 0.0
var _t30 := 0.0
var _t5 := 0.0
var _cache := false
var _vie := 1.0
var _vie_f := 1.0
var _touche := 0.0
var _crit := false
var _coups: Array = []
var _alertes := {}
var _peche := {}
var _biome := {}
var _temp := 0.0
var _nom_t := 0.0
var _file: Array = []
var _ann := ""
var _ann_s := ""
var _ann_t := 0.0
var _xp := 0.0
var _niv_t := 8.0
var _but_t := 14.0
var _but_n := -1
var _xp_vu := -1
var _proche := {}
var _arch := false ## habillage Archipel, version sobre
var _lieu_t := 7.0 ## jour, biome et temps sous l'heure
var _bous_a := 0.0
var _lieu_a := 1.0
var _jour := -1
var _noms_t := 0.0
func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	theme = Peau.theme()
	_arch = Peau.s.id == "archipel"
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	if _arch:
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = MOUSE_FILTER_IGNORE
	var z: Array = Peau.s.vits
	_vis = _pose(Vector2(10, 10), _d_viseur)
	_vis.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var P := Peau.P()
	var hz: Array = Peau.s.heures
	_vit = _pose(Vector2(z[0], z[1]), _d_vitales)
	_hot = _pose(P.barre_taille(), _d_barre)
	_niv = _pose(P.niveau_taille(), _d_niveau)
	_bous = _pose(Vector2(180, 180) if Peau.s.bous[4] == "cadran" else Vector2(560, 70), _d_boussole)
	_heure = _pose(Vector2(hz[0], hz[1]), _d_heure)
	_but = _pose(Vector2(236, 196) if Peau.s.hot[4] == "arc" else Vector2(310, 116), _d_but)
	_bonus = _pose(Vector2(480, 44), _d_bonus) # cinq repas et potions à la fois
	_annonce = _pose(Vector2(900, 130), _d_annonce)
	_alerte = _pose(P.alerte_taille(), _d_alerte)
	_equipe = _pose(Vector2(200, 34 * 8) if not _arch else Vector2(400, 110), _d_equipe)
	_troupe = _pose(Vector2(330, 160), _d_troupe)
	_niv.visible = Peau.s.niv != [-1]
	_notif = W.vb(8)
	_notif.mouse_filter = MOUSE_FILTER_IGNORE
	_notif.alignment = BoxContainer.ALIGNMENT_END
	add_child(_notif)
	_disc = W.vb(4)
	_disc.mouse_filter = MOUSE_FILTER_IGNORE
	_disc.alignment = BoxContainer.ALIGNMENT_END
	add_child(_disc)
	_msgs = W.vb(3)
	_msgs.mouse_filter = MOUSE_FILTER_IGNORE
	_disc.add_child(_msgs)
	_saisie = W.champ("", "Ton message, puis Entrée", Callable(), 420)
	_saisie.max_length = 200
	_saisie.visible = false
	_saisie.text_submitted.connect(func(t): Net.say(t); fermer_saisie())
	_disc.add_child(_saisie)
	_joueurs = _pose(Vector2(260, 40), _d_joueurs)
	_joueurs.visible = false
	resized.connect(_placer)
	_placer()
	Game.toast.connect(_toast)
	Net.chat.connect(_message)
	Game.event.connect(_evenement)
	var p := Game.player
	if p == null:
		return
	for e in [["damaged", _blesse], ["hit_landed", func(_d, c, _q): _touche = .22; _crit = c], ["fishing_changed", func(d): _peche = d.duplicate(); _peche.t0 = _t], ["slot_changed", func(_i): _nom_t = 2.2; _hot.queue_redraw()], ["inv_changed", func(): _hot.queue_redraw()], ["quest_changed", func(): _but.queue_redraw()], ["level_up", func(l): annonce("Niveau %d" % l, "Un point de compétence t'attend : %s" % Settings.key_name("competences"))]]:
		if p.has_signal(e[0]):
			p.connect(e[0], e[1])
	if Game.world and Game.world.has_signal("biome_entered"):
		Game.world.biome_entered.connect(_biome_entre)
	_vie = p.hp / p.max_hp
	_vie_f = _vie
func _pose(z: Vector2, f: Callable) -> Control:
	var t := W.toile(z, f)
	t.size = z
	add_child(t)
	return t
func _ancre(c: Control, a: Array, z := Vector2.ZERO) -> void:
	if z == Vector2.ZERO:
		z = c.size
	c.position = Vector2((size.x - z.x) * a[0] + a[2], (size.y - z.y) * a[1] + a[3]).round()
func _placer() -> void:
	_ancre(_hot, Peau.s.hot)
	_ancre(_heure, Peau.s.heure)
	_ancre(_but, Peau.s.but)
	_ancre(_alerte, Peau.s.alerte)
	if Peau.s.bous[4] == "bande":
		_bous.size.x = clampf(size.x - 720, 430, 560)
		if _bous.size.x < 520 and Peau.s.id in ["lignes", "patchwork"]:
			_bous.size.x = 440
		if Peau.s.id == "vitrail" and size.x < 1400:
			_bous.size.x = 340
	_ancre(_bous, Peau.s.bous)
	if _arch:
		_vit.position = Vector2(0, size.y - 180)
		_niv.position = _hot.position + Vector2(0, -74)
		_notif.size = Vector2(380, 260)
		_ancre(_notif, Peau.s.notif)
		_notif.position.y = minf(_notif.position.y, _niv.position.y - 24 - _notif.size.y) # au-dessus des points a depenser
		_saisie.custom_minimum_size.x = minf(420, size.x * .5 - 250) # ecran etroit : l'invite du milieu garde sa place
		_disc.size = Vector2(minf(430, size.x * .5 - 240), 220)
		_disc.position = Vector2(26, size.y - 190 - _disc.size.y)
		_joueurs.position = Vector2(size.x * .5 - 130, 150)
		_annonce.position = Vector2(size.x * .5 - 450, size.y * .14)
		_bonus.position = Vector2(size.x * .5 - 240, size.y - 66)
		_equipe.position = Vector2(size.x - _equipe.size.x, 0)
		_vit.scale = Vector2.ONE
		if _hot.position.x < 330: # grande interface sur petit ecran : les jauges se serrent
			_vit.scale = Vector2.ONE * maxf(.6, _hot.position.x / 330)
			_vit.position.y = size.y - 180 * _vit.scale.y
		return
	_serrer(_vit, Peau.s.vit, 44 if Peau.s.id == "lignes" else 24)
	if Peau.s.niv == []:
		_niv.position = Vector2(_hot.position.x + (_hot.size.x - _niv.size.x) * .5, _hot.position.y - _niv.size.y - (4 if Peau.s.id != "archipel" else 16))
	elif _niv.visible:
		_ancre(_niv, Peau.s.niv)
	if Peau.s.id == "lignes":
		var f := minf(1, (size.x - _heure.size.x) * .5 / 336.0)
		_niv.scale = Vector2(f, f)
		_niv.position = Vector2(size.x - _niv.size.x * f, 14 if f >= 1 else 0)
	_notif.size = Vector2(380, 260)
	_ancre(_notif, Peau.s.notif)
	_disc.size = Vector2(430, 220)
	var a: Array = Peau.s.disc
	_disc.position = Vector2(a[2], size.y + a[3] - _disc.size.y)
	if _disc.position.x + _disc.size.x > _hot.position.x - 20 and _disc.position.y + _disc.size.y > _hot.position.y - 18: # ecran etroit : au-dessus de la barre rapide
		_disc.position.y = _hot.position.y - 26 - _disc.size.y
	_joueurs.position = Vector2(size.x * .5 - 130, 150)
	_annonce.position = Vector2(size.x * .5 - 450, size.y * .24)
	if Peau.s.hot[4] == "h": # au-dessus de la barre rapide, et du niveau quand il la surmonte
		_bonus.position = Vector2(_hot.position.x + _hot.size.x * .5 - 240, (_niv.position.y - (62 if Peau.s.id in ["archipel", "balise"] else 48)) if Peau.s.niv == [] and _niv.position.y < _hot.position.y else _hot.position.y - 62)
	else:
		_bonus.position = Vector2(size.x * .5 - 240, size.y - 118)
	_equipe.position = Vector2(18, maxf(_but.position.y + 128 if _but.position.y < size.y * .4 and _but.position.x < 200 else size.y * .3, _vit.position.y + _vit.size.y + 10 if Peau.s.vit[1] == 0 else 0.0))
func _serrer(c: Control, a: Array, marge: float) -> void: ## reduit un bloc du bas s'il toucherait la barre rapide
	c.scale = Vector2.ONE
	_ancre(c, a)
	if a[1] != 1: # en haut a gauche : ne pas passer sous le bandeau central
		var g := minf(1.0, (minf(_heure.position.x, _bous.position.x) - a[2] - 8) / c.size.x)
		if g < 1 and a[0] == 0:
			c.scale = Vector2(g, g)
		return
	var libre: float = _hot.position.x - marge - a[2] if a[0] == 0 else size.x - (_hot.position.x + _hot.size.x) - marge + a[2]
	var f := minf(1.0, libre / c.size.x)
	if f < 1:
		c.scale = Vector2(f, f)
		c.position = Vector2(a[2] if a[0] == 0 else size.x + a[2] - c.size.x * f, size.y + a[3] - c.size.y * f)
func masquer(on: bool) -> void: # le panneau ouvert prend toute l'attention
	_cache = on
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0 if on else 1.0, .12)

# ------------------------------------------------------------------ boucle
func _process(dt: float) -> void:
	_t += dt
	var p := Game.player
	if p == null or not Game.running:
		return
	_noms_t = maxf(0, _noms_t - dt)
	_touche = maxf(0, _touche - dt)
	_nom_t = maxf(0, _nom_t - dt)
	_ann_t = maxf(0, _ann_t - dt)
	if _ann_t <= 0 and _file:
		var e = _file.pop_front()
		_ann = e[0]
		_ann_s = e[1]
		_ann_t = 4.2
	_vie = clampf(p.hp / maxf(1, p.max_hp), 0, 1)
	_vie_f = move_toward(_vie_f, _vie, dt * .5) if _vie_f > _vie else _vie
	_coups = _coups.filter(func(c): return _t - c.t < 1.6)
	if _cache:
		return
	_vis.queue_redraw()
	_annonce.position.y = maxf(size.y * (.14 if _arch else .24), _cib_bas) # une fiche de bete visee repousse le titre
	_annonce.queue_redraw()
	_t30 -= dt
	_t5 -= dt
	_discretion(dt)
	if _t30 <= 0:
		_t30 = 1 / 30.0
		_vit.queue_redraw()
		_bous.queue_redraw()
		if _nom_t > 0:
			_hot.queue_redraw()
		_proche = _plus_proche()
		_alerte.visible = not _proche.is_empty() and not _arch
		if _proche:
			_alerte.queue_redraw()
	if _t5 <= 0:
		_t5 = .25
		var q: Vector3 = p.global_position
		_biome = Game.world.biome_at(q.x, q.z)
		_temp = p.temp
		_heure.queue_redraw()
		_niv.queue_redraw()
		_bonus.queue_redraw()
		_but.queue_redraw()
		_joueurs.visible = _saisie.visible and Net.online
		_joueurs.queue_redraw()
		if _equipe.visible != (Net.online and Net.players.size() > 1):
			_noms_t = 6.0
		_equipe.visible = Net.online and Net.players.size() > 1
		_equipe.queue_redraw()
		_compagnons(.25)
		_troupe.position = Vector2(size.x - _troupe.size.x - 18, (118.0 if _equipe.visible and _arch else 16.0) if _arch else _bous.position.y + _bous.size.y + 60)
		for id in _alertes.keys():
			var c = Game.creatures.list.get(id) if Game.creatures else null
			if c == null or c.dead or _t - _alertes[id].t > 14 and not c.get("hunting"):
				_alertes.erase(id)

## Affichage discret : niveau et objectif s'effacent quand rien ne change.
func _discretion(dt: float) -> void:
	var d: bool = Settings.v.get("discret", true)
	_niv_t -= dt
	_but_t -= dt
	var p := Game.player
	if p.xp != _xp_vu:
		_niv_t = (4.5 if _arch else 7.0) if _xp_vu >= 0 or not _arch else 0.0
		_xp_vu = p.xp
	if _arch:
		_lieu_t -= dt
		if Game.day != _jour:
			_jour = Game.day
			_lieu_t = maxf(_lieu_t, 7.0)
		var froid: bool = absf(p.exposure if p.get("exposure") != null else 0.0) > .45
		_lieu_a = move_toward(_lieu_a, 1.0 if not d or _lieu_t > 0 or froid else 0.0, dt * 2)
		if _lieu_a > 0 and _lieu_a < 1:
			_heure.queue_redraw()
		# la boussole ne sert que s'il y a un cap a suivre
		_bous_a = move_toward(_bous_a, 1.0 if not d or hud.reperes or hud.sac_mort is Vector3 else 0.0, dt * 2)
		_bous.modulate.a = _bous_a
	var n := _suivi(p)
	if n != _but_n:
		_but_n = n
		_but_t = 12.0
	var coin: bool = Peau.s.niv != [] and Peau.s.id != "patchwork"
	_niv.modulate.a = move_toward(_niv.modulate.a, 1.0 if not d or coin or _niv_t > 0 or (_nom_t > 0 or p.points > 0) and not _arch or Peau.s.id == "patchwork" else 0.0, dt * 3)
	_but.modulate.a = move_toward(_but.modulate.a, 1.0 if not d or _but_t > 0 or Peau.s.hot[4] == "arc" else 0.0, dt * 2)
func _suivi(p: Node) -> int: ## change quand ce qui est suivi avance (objectif, ou mission du tutoriel) ; -1 : rien
	var q: Dictionary = p.progress.tuto.affiche()
	return hash([q.id, q.v]) if q else -1
func _plus_proche() -> Dictionary: ## la bete en chasse la plus proche
	var p := Game.player
	if Game.creatures == null or p.dead:
		return {}
	var best := {}
	for id in _alertes:
		var c = Game.creatures.list.get(id)
		if c == null or c.dead:
			continue
		var v: Vector3 = c.pos - p.global_position
		var m := v.length()
		if m < 90 and (best.is_empty() or m < best.m):
			best = {"m": roundi(m), "nom": Data.creatures[c.kind].n, "a": wrapf(atan2(v.x, -v.z) + p.yaw, -PI, PI), "t": _t}
	return best

# ------------------------------------------------------------------ compagnons
func _compagnons(dt: float) -> void:
	_troupe_l = [] if Game.dressage == null else Game.dressage.miennes().filter(func(f): return (f.ordre in B.ACTIFS or f.terre > 0.0) and f.cid != Game.player.mount or f.cid == Game.player.mount and not _arch and Peau.s.id != "sobre")
	_troupe_l.sort_custom(func(a, b): return a.cid < b.cid)
	_selle_t = maxf(0, _selle_t - dt)
	if Game.player.mount != _monte:
		_monte = Game.player.mount
		_selle_t = 14.0 if _monte else 0.0
	_troupe.queue_redraw()
func _monture() -> Dictionary: return Game.dressage.fiches.get(_monte, {}) if _monte and Game.dressage else {}
static func _souffle() -> float:
	var s = Game.player.monture.get("souffle") if Game.player.monture else null
	return 1.0 if s == null else clampf(s / 100.0, 0, 1)
func _touches_selle() -> Array: ## [touche, ce qu'elle fait]
	var f := _monture()
	if f.is_empty():
		return []
	var l := [["attaquer", "Attaquer"], ["utiliser", "Manger ou boire" if Game.player.monture.repas() else "Coup spécial"], ["courir", "Aller plus vite"]]
	match Data.creatures[f.kind].get("monte", ""):
		"terre": l += [["sauter", "Sauter"]]
		"mer": l += [["sauter", "Remonter"], ["accroupir", "Plonger"]]
		"air": l += [["sauter", "Prendre de la hauteur"], ["accroupir", "Perdre de la hauteur"]]
	return (l + [["demolir", "Cri"]]).map(func(e): return [Settings.key_name(e[0]), e[1]])
## Portrait, vie dessous ; a terre : le temps qui reste pour la relever. Renvoie la place prise, calee a droite.
func _d_troupe(c: Control) -> void:
	_vignettes(c)
func _rappel(ci: RID) -> void: ## le rappel des touches en selle, sous le viseur
	if _selle_t <= 0: return
	var l := _touches_selle().map(func(e): return _mots("[%s] %s" % e))
	var y := size.y * .5 + 98
	var n := 3 if _arch or size.x > 1100 else 2
	for k in range(0, l.size(), n):
		var r := l.slice(k, k + n)
		var q := Vector2((size.x - r.reduce(func(s, m): return s + m[1] + 14, -14.0)) * .5, y)
		for m in r: _ligne_touches(ci, q, m[0]); q.x += m[1] + 14
		y += 36
func _vignettes(c: Control) -> Rect2:
	var ci := c.get_canvas_item()
	var so: bool = Peau.s.id == "sobre"
	var par := maxi(1, int((c.size.x + 6) / 54))
	var tout := Rect2(c.size.x, 0, 0, 0)
	for i in mini(_troupe_l.size(), par * 2):
		var f: Dictionary = _troupe_l[i]
		var ko: bool = f.terre > 0.0
		var q := Rect2(c.size.x - 48 - (i % par) * 54, (i / par) * 76, 48, 70 if ko else 56)
		if so: So_.pave(ci, q, So_.FOND_JEU)
		else: Peau.rect(ci, q, Color(0, 0, 0, .42))
		Peau.image(ci, B.portrait(f.kind), Rect2(q.position + Vector2(3, 2), Vector2(42, 42)), Color(1, 1, 1, .45 if ko else 1.0))
		var v := B.vie(f)
		if ko:
			var t := "%d:%02d" % [int(f.terre) / 60, int(f.terre) % 60]
			if so: So_.ecrit(ci, q.position + Vector2(24, 46), t, 17, So_.DANGER, 1, 600)
			elif _arch: A.ecrit(ci, q.position + Vector2(24, 46), t, 18, Color("#ff8a76"), 1, true, true)
			else: Peau.texte(ci, q.position + Vector2(24, 64), t, 17, Color("#ff8a76"), 1)
		elif so: So_.jauge(ci, Rect2(q.position + Vector2(5, 47), Vector2(38, 4)), v, So_.DANGER if v < .35 else So_.ENCRE)
		else: Peau.rect(ci, Rect2(q.position + Vector2(5, 47), Vector2(38, 5)), Color(0, 0, 0, .5)); Peau.rect(ci, Rect2(q.position + Vector2(5, 47), Vector2(38 * v, 5)), Color("#ff5b45") if v < .35 else Color("#7cc930"))
		if f.faim < 15.0 and not ko: Peau.icone(ci, "faim", Rect2(q.position + Vector2(30, 3), Vector2(15, 15)), Color("#ff7a66"))
		tout = tout.merge(q)
	return tout

## Sous le nom d'une bete visee : des rangees de morceaux ["t", texte, couleur], ["picto", nom, couleur], ["jauge", part, couleur, largeur], ["objet", id, taille, force].
func _l_compagnon(f: Dictionary) -> Array: ## faim et ordre ; le nom de son maitre s'il n'est pas a moi
	var bas: bool = f.faim < 15.0
	var e: String = B.etat(f) if B.D().a_moi(f) or f.terre > 0 or f.cav else "À %s" % f.maitre
	return [[["picto", "faim", So_.DANGER if bas else So_.DOUX], ["jauge", f.faim / 100.0, So_.DANGER if bas else So_.ENCRE, 70.0], ["t", e, So_.DANGER if f.terre > 0 else So_.DOUX, 18, 500]]]
## Bete sauvage : sommeil et confiance des qu'ils ont commence, aliments quand on peut la nourrir ou qu'on tient de quoi l'apprivoiser.
func _l_sauvage(id: int, lim: float) -> Array:
	var c: Creature = Game.creatures.list.get(id)
	if c == null or c.dead or Game.dressage == null:
		return []
	var et: Dictionary = Game.dressage.etats.get(c.id, {})
	var tenu: String = Game.player.held_id()
	var but: bool = tenu in ["bola", "fleche_sommeil", "somnifere"] or tenu != "" and Game.dressage.gout(c.kind, tenu) > 0 or tenu in ["arc", "arbalete"] and B.compte("fleche_sommeil") > 0
	var pris: bool = et.get("dort", 0.0) > 0 or et.get("entrave", 0.0) > 0 or et.get("conf", 0.0) > 0
	var r := []
	if et.get("dort", 0.0) > 0:
		r += [["picto", "dormir"], ["t", "Dort encore %s" % W.duree(et.dort), So_.DANGER if et.dort < 10 else So_.ENCRE, 18, 500]]
	elif et.get("entrave", 0.0) > 0:
		r += [["picto", "cadenas"], ["t", "Retenue %d s" % ceili(et.entrave), So_.DANGER if et.entrave < 4 else So_.ENCRE, 18, 500]]
	elif et.get("torp", 0.0) > 0:
		r += [["picto", "dormir"], ["jauge", et.torp / Game.dressage.torp_max(c), So_.ENCRE, 80.0]]
	if et.get("conf", 0.0) > 0:
		r += [["picto", "vie"], ["jauge", et.conf / Game.dressage.conf_max(c), So_.ENCRE, 80.0]]
	var l := [r] if r else []
	if but or pris:
		if B.danger(c.kind) > 1 + int(Game.player.fx("tame")):
			l.append([["t", "Trop féroce : Dompteur rang %d" % B.rang(c.kind), So_.DANGER, 18, 500]])
		else:
			var a := B.aliments(c.kind)
			var q := [["t", "Aime", So_.DOUX, 18, 500]]
			for i in a.slice(0, int((lim - 90) / 34)):
				q.append(["objet", i, 26.0, 1.0 if B.compte(i) > 0 else .4])
			l.append(q)
	return l
func _rangees(ci: RID, x: float, y: float, l: Array) -> void: ## anciens habillages : les memes rangees, centrees sur x, au contour
	var ec := func(e: Array, p: Vector2) -> float: return A.ecrit(ci, p, e[1], 20, _vif(e, 2), 0, true, true) if _arch else Peau.texte(ci, p + Vector2(0, 17), e[1], 18, _vif(e, 2), 0, false, 7)
	for r in l:
		var w := -8.0
		for e in r:
			w += 8 + (22.0 if e[0] == "picto" else e[3] if e[0] == "jauge" else e[2] if e[0] == "objet" else A.larg(e[1], 20) if _arch else Peau.largeur(e[1], 18))
		var q := Vector2(roundf(x - w * .5), y)
		for e in r:
			match e[0]:
				"picto": Peau.icone(ci, e[1], Rect2(q + Vector2(0, 1), Vector2(22, 22)), _vif(e, 2), .8); q.x += 30
				"jauge": A.jauge_plate(ci, Rect2(q + Vector2(0, 8), Vector2(e[3], 9)), clampf(e[1], 0, 1), Color("#ff5b45") if _vif(e, 2) != Color.WHITE else Color("#ffd24a")); q.x += e[3] + 8
				"objet": A.objet(ci, e[1], Rect2(q - Vector2(0, 1), Vector2.ONE * e[2]), e[3]); q.x += e[2] + 8
				_: q.x += ec.call(e, q) + 8
		y += 28
static func _vif(e: Array, i: int) -> Color: return Color("#ff9c8a") if e.size() > i and e[i] == So_.DANGER else Color.WHITE

# ------------------------------------------------------------------ dessins, confies a peaux.gd
func _etat() -> Dictionary:
	var p := Game.player
	var need := maxi(1, p.xp_need())
	var f: float = p.xp / float(need)
	_xp = f if absf(f - _xp) > .5 else lerpf(_xp, f, .4)
	var ms = p.get("max_stam")
	var mo := _monture()
	return {"monture": [mo.kind, B.vie(mo), _souffle(), ceili(mo.hp)] if mo else [], "vie": _vie_f, "pv": ceili(p.hp), "faim": p.hunger / 100.0, "soif": p.thirst / 100.0, "chaleur": clampf(.5 + .5 * (p.exposure if p.get("exposure") != null else 0.0), 0, 1), "endurance": _souffle() if mo else clampf(p.stam / (ms if ms else 100.0), 0, 1), "souffle": p.air / 100.0 if p.air < 99.5 else -1.0, "t": _t, "niv": p.level, "xp": clampf(_xp, 0, 1), "or": p.gold, "reste": maxi(0, need - p.xp), "points": p.points, "discret": Settings.v.get("discret", true)}
func _d_vitales(c: Control) -> void:
	if Game.player and _arch:
		A.vitales(c.get_canvas_item(), _etat())
	elif Game.player:
		Peau.P().vitales(c.get_canvas_item(), c.size, _etat())
func _d_alerte(c: Control) -> void:
	if _proche:
		Peau.P().alerte(c.get_canvas_item(), c.size, _proche)
func _d_barre(c: Control) -> void:
	var p := Game.player
	if p == null:
		return
	var ci := c.get_canvas_item()
	var P := Peau.P()
	if _arch:
		for i in 9:
			A.raccourci(ci, Vector2(57 * i, 28), p.inv.slots[i], i == p.slot, "" if Settings.v.discret else str(i + 1))
		var e = p.inv.slots[p.slot]
		if e and _nom_t > 0:
			var nm := Data.item_name(e.id)
			A.ecrit(ci, Vector2(minf(57 * p.slot + 26, c.size.x - A.larg(nm, 21) * .5), -24), nm, 21, Color(1, 1, 1, minf(1, _nom_t * 2)), 1, true, true)
		return
	P.barre_fond(ci, c.size, p.slot)
	if Peau.s.hot[4] == "arc":
		P._rondin(ci, Vector2(250, 238), 134)
	for i in 9:
		Case.dessiner(ci, P.place(i), p.inv.slots[i], 2 if i == p.slot else 0, str(i + 1))
		P.apres_case(ci, P.place(i), i, i == p.slot)
	var s = p.inv.slots[p.slot]
	if s == null or _nom_t <= 0:
		return
	var r: Rect2 = P.place(p.slot)
	var arc: bool = Peau.s.hot[4] == "arc"
	var q := Vector2(r.get_center().x, r.position.y - (12 if Peau.s.id != "archipel" else 6))
	if arc:
		q = Vector2(r.position.x - 10, r.get_center().y + 7)
	var w := Peau.largeur(Data.item_name(s.id), 18) * .5
	if not arc:
		q.x = clampf(q.x, w - 20, c.size.x - w + 12)
	Peau.texte(ci, q, Data.item_name(s.id), 18, Color(1, 1, 1, minf(1, _nom_t * 2)), 2 if arc else 1, false, 8, Color(Peau.s.case[1]) if not Peau.s.clair else Color(0, 0, 0, .8))
func _d_niveau(c: Control) -> void:
	if Game.player == null:
		return
	var d := _etat()
	if _arch:
		A.niveau_(c.get_canvas_item(), c.size, d)
		return
	Peau.P().niveau(c.get_canvas_item(), c.size, d)
	if d.points > 0 and Peau.s.niv == [] and _nom_t <= 0:
		Peau.texte(c.get_canvas_item(), Vector2(c.size.x * .5, 12), "%d point%s à dépenser (%s)" % [d.points, "s" if d.points > 1 else "", Settings.key_name("competences")], 15, Color("#ffe07a"), 1, false, 7)
func _d_heure(c: Control) -> void:
	var p := Game.player
	if p == null:
		return
	var d := _etat()
	var ex: float = p.exposure if p.get("exposure") != null else 0.0
	var meteo: String = Game.world.local_weather(p.global_position) if Game.world else Game.weather
	d.merge({"h": W.heure(Game.time), "t": Game.time, "jour": Game.day, "biome": _biome.get("n", "") if _biome else "", "temp": roundi(_temp), "meteo": meteo if METEO.has(meteo) else "clair", "meteo_n": METEO.get(meteo, "Clair"), "nuit": Game.is_night(), "etat": "" if absf(ex) < .3 else "tu gèles" if ex < 0 else "tu as trop chaud"}, true)
	if _arch:
		A.heure_(c.get_canvas_item(), d, _lieu_a)
		return
	Peau.P().heure(c.get_canvas_item(), c.size, d)
func _d_equipe(c: Control) -> void: ## les amis, toujours visibles
	if not Net.online:
		return
	var ci := c.get_canvas_item()
	if _arch:
		_tetes(ci, c.size.x)
		return
	var y := 0.0
	var av: Dictionary = Game.players_root.get("avatars") if Game.players_root and Game.players_root.get("avatars") is Dictionary else {}
	for id in Net.players:
		if id == Net.me():
			continue
		Peau.texte(ci, Vector2(26, y + 15), Net.players[id].nom, 16, Color.WHITE, 0, false, 7)
		Peau.icone(ci, "groupe", Rect2(2, y + 1, 18, 18), Color("#9be08a"), .8)
		var a = av.get(id)
		var h = a.get("hp") if a else null
		if h != null:
			Peau.jauge(ci, Rect2(26, y + 21, 110, 6), clampf(float(h) / maxf(1, float(a.get("max_hp") if a.get("max_hp") else 100)), 0, 1), Peau.col("barre"))
		y += 34
## Archipel : la tete de chaque ami, sa vie seulement s'il est blesse, son nom quelques secondes a l'arrivee.
func _tetes(ci: RID, w: float) -> void:
	var x := w - 66
	var j := 1
	var l := Net.players.keys()
	l.sort()
	for id in l:
		if id == Net.me():
			continue
		var t: bool = id == 1 or j % 2 == 1
		var r := Rect2(x - 3, 15, 46, 49) if t else Rect2(x - 3, 17, 40, 47.5)
		var v: float = hud.vies.get(id, 1.0)
		A.img(ci, "tete_1" if t else "tete_0", r, Color.WHITE if v > 0 else Color(.45, .45, .5))
		if v <= 0:
			Peau.icone(ci, "crane", Rect2(x + 9, 28, 22, 22), Color("#ff8a76"))
		elif v < .97:
			A.jauge_plate(ci, Rect2(x if t else x - 4, 66, 42, 10), v, Color("#ff5b45") if v < .4 else Color("#7cc930"))
		if _noms_t > 0 or not Settings.v.discret or _saisie.visible:
			A.ecrit(ci, Vector2(x + 20, 80 if j % 2 == 1 else 98), A.court(Net.players[id].nom, 17, 86), 17, Color(1, 1, 1, minf(1, _noms_t) if _noms_t > 0 else 1.0), 1, true, true) # sur deux rangs, un nom sur deux
		j += 1
		x -= 46
func _arc(o: Vector2, q: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for j in 19:
		p.append(o + Vector2.from_angle(PI + PI * j / 18.0) * q)
	return p
func _d_but(c: Control) -> void:
	var p := Game.player
	if p == null:
		return
	var q: Dictionary = p.progress.tuto.affiche()
	if q.is_empty():
		return
	var ci := c.get_canvas_item()
	var n: int = q.v
	if _arch:
		var la := W.couper(q.txt, 22, 252, A)
		Peau.icone(ci, "drapeau", Rect2(28, 6, 22, 22), Peau.A().JAUNE, .8)
		for i in la.size():
			A.ecrit(ci, Vector2(58, 6 + i * 23), la[i], 22, Color.WHITE, 0, true, true)
		var yy := 6.0 + la.size() * 23 + 9
		var nc := clampi(int(q.n), 4, 10)
		Peau.rect(ci, Rect2(55, yy - 5, nc * 17 + 5, 20), Peau.A().BRUN)
		A.cubes(ci, Vector2(58, yy), nc, n / float(q.n) * nc, 12, "vert", 17)
		A.ecrit(ci, Vector2(68 + nc * 17, yy - 6), "%d / %d" % [n, int(q.n)], 21, Peau.A().CREME, 0, true, true)
		return
	var ha := Peau.col("accent") if Peau.s.id not in ["cyanotype", "lignes"] else Peau.col("hud")
	if Peau.s.hot[4] == "arc": # au coeur du rondin
		var lr := W.couper(q.txt, 16, 178)
		var yr := 84.0 - lr.size() * 10
		Peau.icone(ci, "drapeau", Rect2(105, yr - 44, 26, 26), ha)
		for i in lr.size():
			Peau.texte(ci, Vector2(118, yr + i * 20), lr[i], 16, Peau.col("hud"), 1)
		Peau.jauge(ci, Rect2(58, yr + lr.size() * 20, 120, 9), n / float(q.n), Peau.col("barre"))
		Peau.texte(ci, Vector2(118, yr + lr.size() * 20 + 32), "%d / %d" % [n, int(q.n)], 20, Peau.col("hud"), 1, true)
		return
	var l := W.couper(q.txt, 17, 212)
	var h := 52.0 + l.size() * 21
	var y0 := c.size.y - h - 4 if Peau.s.but[1] == 1 else 0.0
	Peau.boite(ci, Rect2(4, y0 + 4, 302, h), "hud")
	Peau.icone(ci, "drapeau", Rect2(24, y0 + 20, 24, 24), ha)
	for i in l.size():
		Peau.texte(ci, Vector2(58, y0 + 37 + i * 21), l[i], 17, Peau.col("hud"))
	var y := y0 + h - 25
	Peau.jauge(ci, Rect2(60, y, 158, 9), n / float(q.n), Peau.col("barre") if Peau.s.id != "cyanotype" else Peau.col("hud"))
	Peau.texte(ci, Vector2(284, y + 11), "%d/%d" % [n, int(q.n)], 15, Peau.col("hud"), 2)
func _d_bonus(c: Control) -> void:
	var p := Game.player
	if p == null or p.buffs.is_empty():
		return
	var ci := c.get_canvas_item()
	var x: float = 240.0 - p.buffs.size() * 48.0
	for b in p.buffs:
		var e: Array = W.BONUS.get(b, [b, "plus"])
		if _arch:
			Peau.icone(ci, e[1], Rect2(x + 8, 8, 24, 24), Peau.A().JAUNE, .8)
			A.ecrit(ci, Vector2(x + 38, 9), "%d:%02d" % [int(p.buffs[b] / 60), int(p.buffs[b]) % 60], 22, Color.WHITE, 0, true, true)
			x += 96
			continue
		Peau.boite(ci, Rect2(x, 2, 90, 38), "hud")
		Peau.icone(ci, e[1], Rect2(x + 11, 11, 20, 20), Peau.col("hud"))
		Peau.texte(ci, Vector2(x + 79, 27), "%d:%02d" % [int(p.buffs[b] / 60), int(p.buffs[b]) % 60], 16, Peau.col("hud"), 2)
		x += 96
func _reperes() -> Array: ## tout ce que la boussole montre : [angle relatif, distance, icone, couleur, alerte]
	var p := Game.player
	var o: Vector3 = p.global_position
	var l := []
	var f := func(x: float, z: float, ic: String, c: Color, al := false): l.append([wrapf(atan2(x - o.x, -(z - o.z)) + p.yaw, -PI, PI), Vector2(x - o.x, z - o.z).length(), ic, c, al])
	for e in hud.points():
		f.call(e.p.x, e.p.y, e.ic, e.c)
	for r in hud.reperes:
		f.call(r.x, r.z, "drapeau", Color(r.c))
	if Net.online:
		var ps: Dictionary = Game.players_root.positions()
		for id in ps:
			if id != Net.me():
				f.call(ps[id].x, ps[id].z, "groupe", Color("#7fd68a"))
	for id in _alertes:
		var c = Game.creatures.list.get(id)
		if c:
			f.call(c.pos.x, c.pos.z, "crane", Color("#ff4a34"), true)
	return l
func _d_boussole(c: Control) -> void:
	var p := Game.player
	if p == null or hud == null:
		return
	var ci := c.get_canvas_item()
	var z := c.size
	var cap: float = -p.yaw
	var h := Peau.col("hud")
	var pts := _reperes()
	var ac := Peau.col("barre")
	if Peau.s.bous[4] == "cadran":
		var o := Vector2(z.x * .5, 88)
		var q := 84.0
		Peau.P().cadran(ci, o, q)
		var bal: bool = Peau.s.id == "balise"
		var cl := Color("#1c2a12") if bal else Color("#f6d59b")
		var ri := q - (21 if bal else 28)
		for j in 24:
			var d := Vector2.from_angle(-PI / 2 + TAU * j / 24 - cap)
			Peau.ligne(ci, o + d * (ri - (8 if j % 6 == 0 else 5)), o + d * (ri - 1), Color(cl, .7), 1.6)
		for j in 4:
			var d := Vector2.from_angle(-PI / 2 + TAU * j / 4 - cap)
			if bal:
				Peau.texte(ci, o + d * (ri - 15) + Vector2(0, 6), "NESO"[j], 17, cl, 1)
			else:
				Peau.disque(ci, o + d * (q - 14), 13, Color("#180d06"))
				Peau.disque(ci, o + d * (q - 14), 11, Color("#f7941e") if j == 0 else Color("#f6d59b"))
				Peau.texte(ci, o + d * (q - 14) + Vector2(0, 6), "NESO"[j], 15, Color("#2a170b"), 1, true)
		if bal: # balayage du radar
			var u := Vector2.from_angle(_t * 1.8)
			for k in 7:
				Peau.ligne(ci, o, o + u.rotated(-k * .07) * ri, Color("#1c2a12", .32 - k * .045), 3.0)
		Peau.remplir(ci, PackedVector2Array([o + Vector2(0, -11), o + Vector2(7, 9), o + Vector2(0, 5), o + Vector2(-7, 9)]), cl if bal else Color("#fbab2f"))
		for e in pts:
			var d := Vector2.from_angle(-PI / 2 + e[0]) * clampf(e[1] * .55, 18, ri - 12)
			var pu := 1.0 + (.18 * sin(_t * 9) if e[4] else 0.0)
			if e[4] and not bal:
				for k in 3:
					var r: float = ri + 32 + k * 9 + 3 * sin(_t * 8)
					Peau.arc(ci, o, r, 3.4, -PI / 2 + e[0] - .28, -PI / 2 + e[0] + .28, Color("#e2321c", .9 - k * .25))
			Peau.disque(ci, o + d, 10 * pu, Color("#e0341b") if e[4] else cl if bal else Color(0, 0, 0, .75))
			Peau.icone(ci, e[2], Rect2(o + d - Vector2(7, 7) * pu, Vector2(14, 14) * pu), Color.WHITE if e[4] else Color("#c3cf7d") if bal else e[3])
		return
	var nu: bool = Peau.s.id == "archipel"
	Peau.P().bande(ci, z)
	if nu:
		h = Color.WHITE
	var oc := Color("#35190a") if nu else Color(0, 0, 0, .8)
	var ep := 7 if nu else 0
	var w := z.x * .5 - 30
	var ech := w / deg_to_rad(80)
	var mid := z.x * .5
	var y0 := -1.0 if Peau.s.id == "lignes" else 1.0
	for j in 24:
		var a := wrapf(TAU * j / 24 - cap, -PI, PI)
		var x := a * ech
		if absf(x) > w:
			continue
		var al := clampf((w - absf(x)) / 50.0, 0, 1)
		if j % 6 == 0:
			Peau.texte(ci, Vector2(mid + x, 32 + y0), "NESO"[j / 6], 24, Color(ac if j == 0 and not nu and Peau.s.id != "cyanotype" else Color("#ffd63a") if j == 0 and nu else h, al), 1, true, ep, oc)
		elif j % 3 == 0:
			Peau.texte(ci, Vector2(mid + x, 30 + y0), ["NE", "SE", "SO", "NO"][j / 6], 15, Color(h, al * .85), 1, false, ep, oc)
		else:
			Peau.ligne(ci, Vector2(mid + x, 18 + y0), Vector2(mid + x, 29 + y0), Color(h, al * .6), 1.8)
	pts.sort_custom(func(a, b): return a[1] > b[1])
	for e in pts:
		var x := clampf(e[0] * ech, -w, w)
		var q := Vector2(mid + x, 45 + y0)
		var r := 12.0 + (2.5 * sin(_t * 9) if e[4] else 0.0)
		Peau.disque(ci, q, r, Color(0, 0, 0, .8) if not e[4] else Color("#d32a18"))
		Peau.icone(ci, e[2], Rect2(q - Vector2(r, r) * .68, Vector2(r, r) * 1.36), e[3] if not e[4] else Color.WHITE)
		if absf(x) < 26 and not e[4]:
			Peau.texte(ci, q + Vector2(0, 26), "%d m" % roundi(e[1]), 14, Color.WHITE, 1, false, 7)
	if not nu:
		Peau.remplir(ci, PackedVector2Array([Vector2(mid - 7, 4), Vector2(mid + 7, 4), Vector2(mid, 14)]), ac if Peau.s.id != "cyanotype" else h)
func _d_viseur(c: Control) -> void:
	var p := Game.player
	if p == null:
		return
	var ci := c.get_canvas_item()
	var o := (size * .5).round()
	var bas := pow(clampf(1 - _vie / .3, 0, 1), .7) * (.75 + .25 * sin(_t * 5)) # vie basse et coups : bords rouges
	var rouge := bas * .55
	for k in _coups:
		rouge = maxf(rouge, (1 - (_t - k.t) / .7) * .65)
	var gel: float = p.exposure if p.get("exposure") != null else 0.0
	for e in [[rouge, Color("#b3160a")], [clampf(-gel, 0, 1) * .5, Color("#a8dcff")], [clampf(gel, 0, 1) * .4, Color("#ff7a1a")]]:
		if e[0] > .01:
			_bords(ci, Color(e[1], e[0]))
	if p.dead or sommeil:
		return
	for k in _coups: # d'ou vient le coup
		if k.de != Vector3.INF:
			var d: Vector3 = k.de - p.global_position
			var a: float = atan2(d.x, -d.z) + p.yaw
			var f: float = 1 - (_t - k.t) / 1.6
			var q := PackedVector2Array()
			for j in 13:
				q.append(o + Vector2.from_angle(-PI / 2 + a + (j / 12.0 - .5) * .9) * 118)
			for j in 13:
				q.append(o + Vector2.from_angle(-PI / 2 + a + (.5 - j / 12.0) * .9) * (118 + 20 * sin(j / 12.0 * PI)))
			Peau.remplir(ci, q, Color(.92, .12, .06, f * .85))
	if _arch:
		_vus(ci, o)
	var noms := []
	for id in _alertes if not _arch else {}: # predateurs hors champ : fleche au bord
		var m = Game.creatures.list.get(id) if Game.creatures else null
		if m == null:
			continue
		var d: Vector3 = m.pos - p.global_position
		var a := wrapf(atan2(d.x, -d.z) + p.yaw, -PI, PI)
		if absf(a) < deg_to_rad(Settings.v.fov * .62):
			continue
		var u := Vector2.from_angle(-PI / 2 + a)
		var q := o + u * Vector2(minf(size.x * .36, 520), minf(size.y * .34, 290))
		var r := 19 + 3 * sin(_t * 8 + id)
		var cc := Color("#ff4a34")
		Peau.remplir(ci, PackedVector2Array([q + u * (r + 15), q + u * (r + 2) + u.orthogonal() * 10, q + u * (r + 2) - u.orthogonal() * 10]), cc)
		Peau.disque(ci, q, r, Color(.1, .02, .01, .8))
		Peau.tracer(ci, Peau.rond(q, r, 24), cc, 2.2)
		Peau.icone(ci, "crane", Rect2(q - Vector2(12, 12), Vector2(24, 24)), cc)
		if noms.any(func(x): return x.distance_to(q) < 110):
			continue # une meute arrive groupee : un seul nom suffit
		noms.append(q)
		Peau.texte(ci, q + Vector2(0, r + 18), "%s, %d m" % [Data.creatures[m.kind].n, roundi(d.length())], 15, Color.WHITE, 1, false, 6)
	_viseur(ci, o)
	_cible(ci)
	_rappel(ci)
	if _peche and _peche.get("state", "") in ["attente", "touche", "lutte"]:
		_pecher(ci, o)
	elif hud.roue: # la roue des ordres est au milieu
		pass
	elif p.prompt != "" and _arch:
		_aide_sobre(ci, o, p)
	elif p.prompt != "":
		_aide(ci, o + Vector2(0, 72), p.prompt)
## Archipel : etiquette au-dessus des betes qui chassent, ou au bord de l'ecran si elles sont hors champ.
func _vus(ci: RID, o: Vector2) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or Game.creatures == null:
		return
	var l := []
	for id in _alertes:
		var m = Game.creatures.list.get(id)
		if m and not m.dead:
			l.append([m.pos.distance_to(Game.player.global_position), m])
	l.sort_custom(func(a, b): return a[0] < b[0])
	var pris: Array[Rect2] = []
	for e in l.slice(0, 5):
		if e[0] > 90:
			break
		var m = e[1]
		var h: Vector3 = m.pos + Vector3(0, float(m.height) + .35, 0)
		var pu := .5 + .5 * sin(_t * 8)
		var derriere := cam.is_position_behind(h)
		var q := Vector2.ZERO if derriere else cam.unproject_position(h)
		if not derriere and Rect2(Vector2(70, 60), size - Vector2(140, 200)).has_point(q):
			var r := Rect2(q - Vector2(70, 56), Vector2(140, 60))
			if pris.any(func(x): return x.intersects(r)): # une meute groupee : une seule etiquette
				continue
			pris.append(r)
			A.vu(ci, q, roundi(e[0]), Vector2.DOWN, pu)
			continue
		var d: Vector3 = m.pos - Game.player.global_position
		var u := Vector2.from_angle(-PI / 2 + wrapf(atan2(d.x, -d.z) + Game.player.yaw, -PI, PI))
		q = o + u * Vector2(minf(size.x * .36, 560), minf(size.y * .34, 300))
		if _ann_t > 0 and q.y < size.y * .14 + 130 and absf(q.x - o.x) < 380: # sous l'annonce
			q.y = size.y * .14 + 130
		var r := Rect2(q - Vector2(80, 40), Vector2(160, 80))
		if pris.any(func(x): return x.intersects(r)):
			continue
		pris.append(r)
		A.vu(ci, q, roundi(e[0]), u, pu)
## Archipel : ce que l'on vise, sans cadre. Une culture montre son objet et ses jours pres du plant.
func _aide_sobre(ci: RID, o: Vector2, p: Node) -> void:
	var l := []
	for li in String(p.prompt).split("\n"):
		if li.strip_edges() != "":
			l.append(li.strip_edges().replace(" — ", ", ").replace(" · ", ", "))
	var i: Dictionary = p.target_info
	if i.get("kind", "") != "culture":
		var y := o.y + 58
		for li in l:
			var m := _mots(li)
			_ligne_touches(ci, Vector2(o.x - m[1] * .5, y), m[0])
			y += 36
		return
	var pl: Dictionary = Game.structures.ferme.plots.get(Vector2i(i.x, i.z), {}) if Game.structures and Game.structures.get("ferme") else {}
	var q := o + Vector2(40, -20)
	var cam := get_viewport().get_camera_3d()
	if cam and i.get("pos") is Vector3 and not cam.is_position_behind(i.pos):
		q = cam.unproject_position(i.pos) + Vector2(44, -24)
	q = Vector2(clampf(q.x, o.x - 60, size.x - 420), clampf(q.y, 120, size.y - 260)).round()
	var c: String = pl.get("c", "")
	var t: String = i.get("name", "Culture")
	if c != "":
		var j: int = int(Data.crops[c].days)
		A.objet(ci, c if ResourceLoader.exists("res://icons/%s.png" % c) else "graine_" + c, Rect2(q, Vector2(40, 40)))
		t = Game.structures.ferme.accord(c, "Flétri") if pl.get("x", false) else "À point" if pl.g >= 1.0 else "%d / %d jours" % [int(pl.g * j), j]
	else:
		Peau.icone(ci, "pousse", Rect2(q + Vector2(6, 6), Vector2(28, 28)), Color("#b4f060"), .8)
		t = "Parcelle prête" if pl.get("w", 0.0) > 0 else "Parcelle sèche"
	A.ecrit(ci, q + Vector2(44, 4), t, 22, Color.WHITE, 0, true, true)
	var y := q.y + 40
	for li in l:
		var soif: bool = String(li).begins_with("A très soif")
		if li.contains("[") or soif or not Settings.v.discret:
			if soif:
				li = "A très soif"
			_ligne_touches(ci, Vector2(q.x + 4, y), _mots(li)[0])
			y += 36
func _mots(li: String) -> Array: ## [[texte, est une touche], ...] et largeur totale
	var m := []
	var w := 0.0
	while li != "":
		var a := li.find("[")
		var b := li.find("]", a)
		if a < 0 or b < 0:
			m.append([li.strip_edges(), false])
			w += A.larg(li.strip_edges(), 24)
			break
		if a > 0 and li.left(a).strip_edges() != "":
			m.append([li.left(a).strip_edges(), false])
			w += A.larg(li.left(a).strip_edges(), 24) + 18
		var k := li.substr(a + 1, b - a - 1)
		m.append([k, true])
		w += maxf(28, A.larg(k, 23) + 14) + 12
		li = li.substr(b + 1)
	return [m, w]
func _ligne_touches(ci: RID, p: Vector2, m: Array) -> void:
	for e in m:
		if e[1]:
			p.x += A.touche_(ci, p + Vector2(0, 4), e[0]) + 8
		else:
			p.x += A.ecrit(ci, p + Vector2(0, 5), e[0], 24, Color.WHITE, 0, true, true) + 18
func _bords(ci: RID, c: Color) -> void:
	var z := size
	var e := z * .16
	var n := Color(c, 0)
	for q in [[Vector2.ZERO, Vector2(z.x, 0), Vector2(z.x - e.x, e.y), e], [Vector2(z.x, 0), z, z - e, Vector2(z.x - e.x, e.y)], [z, Vector2(0, z.y), Vector2(e.x, z.y - e.y), z - e], [Vector2(0, z.y), Vector2.ZERO, e, Vector2(e.x, z.y - e.y)]]:
		RenderingServer.canvas_item_add_polygon(ci, PackedVector2Array(q), PackedColorArray([c, c, n, n]))
func _viseur(ci: RID, o: Vector2) -> void:
	if not Settings.v.get("viseur", true):
		return
	var p := Game.player
	var i: Dictionary = p.target_info
	var c := Color(1, 1, 1, .9)
	var n := Color(0, 0, 0, .55)
	var a = p.get("actions")
	var arc: float = a.draw_power() if a and a.has_method("draw_power") else 0.0
	var k: String = i.get("kind", "")
	if k == "creature":
		c = Color("#ff5a44")
	elif k == "ressource" and not i.get("ok", true) and i.get("need", "") != "main":
		c = Color("#ffb04a")
	if a and a.has_method("aiming") and a.aiming(): # arc : le cercle se referme
		var r := 30 - 20 * arc
		Peau.tracer(ci, Peau.rond(o, r, 32), n, 4.0)
		Peau.tracer(ci, Peau.rond(o, r, 32), c if arc < 1 else Color("#ffe07a"), 2.0)
		Peau.disque(ci, o, 2.2, c)
	elif k in ["ressource", "culture", "structure", "sac", "allie", "eau"]: # icone selon l'action
		var ic: String = {"axe": "marteau", "pick": "marteau", "main": "main"}.get(i.get("need", ""), "main") if k == "ressource" else {"culture": "pousse", "eau": "soif", "allie": "plus"}.get(k, "main")
		Peau.icone(ci, ic, Rect2(o - Vector2(11, 11), Vector2(22, 22)), c, .8)
	else:
		match Peau.s.viseur: # chaque habillage a son viseur
			"rond":
				Peau.tracer(ci, Peau.rond(o, 7, 20), n, 4.5)
				Peau.tracer(ci, Peau.rond(o, 7, 20), c, 2.0)
				Peau.disque(ci, o, 1.8, c)
			"os":
				for d in [Vector2(-1, 0), Vector2(1, 0)]:
					Peau.remplir(ci, PackedVector2Array([o + d * 4, o + d * 14 + Vector2(0, -5), o + d * 14 + Vector2(0, 5)]), n)
					Peau.remplir(ci, PackedVector2Array([o + d * 5.5, o + d * 12.5 + Vector2(0, -3), o + d * 12.5 + Vector2(0, 3)]), c)
					Peau.disque(ci, o, 1.8, c)
			"croix":
				for d in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
					Peau.ligne(ci, o + d * 5, o + d * 13, n, 4.5)
					Peau.ligne(ci, o + d * 5, o + d * 13, c, 2.2)
			"losange":
				var q := PackedVector2Array([o + Vector2(0, -7), o + Vector2(7, 0), o + Vector2(0, 7), o + Vector2(-7, 0)])
				Peau.tracer(ci, q, n, 4.5)
				Peau.tracer(ci, q, c, 2.0)
				Peau.disque(ci, o, 1.6, c)
			_:
				Peau.disque(ci, o, 4.6, n)
				Peau.disque(ci, o, 2.8, c)
	if _touche > 0:
		var cc := Color("#ffe04a") if _crit else Color.WHITE
		for d in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			Peau.ligne(ci, o + d * (9 + 20 * (.22 - _touche)), o + d * (17 + 20 * (.22 - _touche)), Color(cc, _touche / .22), 3.5 if _crit else 2.5)
func _cible(ci: RID) -> void:
	_cib_bas = 0
	var i: Dictionary = Game.player.target_info
	if not i.has("max") or i.get("name", "") == "" or i.kind == "structure" and i.hp >= i.max:
		return
	var y: float = _bous.position.y + _bous.size.y + 8 if Peau.s.bous[0] == .5 else 26.0
	if _alerte.visible and Peau.s.alerte[0] == .5:
		y = maxf(y, _alerte.position.y + _alerte.size.y + 6)
	var x := size.x * .5
	var cr: bool = i.kind == "creature"
	if _arch:
		y = 26.0 + _bous_a * 66
		var lw := 240.0 if cr else 170.0
		A.ecrit(ci, Vector2(x, y), i.name, 26 if cr else 22, Color.WHITE, 1, true, true)
		A.jauge_plate(ci, Rect2(x - lw * .5, y + 32, lw, 12), i.hp / maxf(1, i.max), Color("#ff5b45") if cr else Color("#7cc930"))
		if cr:
			var l := _details(i.id)
			_rangees(ci, x, y + 52, l)
			_cib_bas = y + 60 + 28 * l.size() if l else 0.0
		return
	var w := 300.0 if cr else 210.0
	Peau.texte(ci, Vector2(x, y + 14), i.name, 23 if cr else 18, Color.WHITE, 1, cr, 7)
	Peau.jauge(ci, Rect2(x - w * .5, y + 23, w, 13 if cr else 9), i.hp / maxf(1, i.max), Peau.col("vie") if cr else Peau.col("bien"))
	if cr:
		Peau.texte(ci, Vector2(x, y + 53), "%d/%d" % [maxi(0, ceili(i.hp)), int(i.max)], 17, Color.WHITE, 1, false, 6)
		_rangees(ci, x, y + 64, _details(i.id))
		_cib_bas = y + 72 + 28 * _details(i.id).size()
func _details(id: int) -> Array:
	var f: Dictionary = Game.dressage.fiche_de(id) if Game.dressage else {}
	return [[["t", "Niveau %d" % f.niv]] + _l_compagnon(f)[0]] if f else _l_sauvage(id, 420)
## Texte d'aide : les [Touche] deviennent de vraies touches dessinees.
func _aide(ci: RID, o: Vector2, t: String) -> void:
	for li in t.split("\n"):
		if li.strip_edges() == "":
			continue
		var mo := []
		var w := 0.0
		var r := li
		while r != "":
			var a := r.find("[")
			var b := r.find("]", a)
			if a < 0 or b < 0:
				mo.append([r, false])
				w += Peau.largeur(r, 18)
				break
			if a > 0:
				mo.append([r.left(a), false])
				w += Peau.largeur(r.left(a), 18)
			var k := r.substr(a + 1, b - a - 1)
			mo.append([k, true])
			w += maxf(Peau.largeur(k, 15) + 14, 25.5)
			r = r.substr(b + 1)
		var x := o.x - w * .5
		Peau.rect(ci, Rect2(x - 14, o.y - 22, w + 28, 31), Color(0, 0, 0, .42))
		for m in mo:
			x += W.touche(ci, Vector2(x, o.y - 1), m[0], Color("#ffe9b0")) if m[1] else Peau.texte(ci, Vector2(x, o.y), m[0], 18, Color.WHITE, 0, false, 5)
		o.y += 33
func _pecher(ci: RID, o: Vector2) -> void:
	var y := o.y + 90
	match _peche.state:
		"attente":
			Peau.texte(ci, Vector2(o.x, y), "La ligne est à l'eau. Attends la touche…", 19, Color.WHITE, 1, false, 7)
		"touche":
			Peau.texte(ci, Vector2(o.x, y), "Ferre ! %s" % Settings.key_name("attaquer"), 36 + 4 * sin(_t * 20), Color("#ffe04a"), 1, true, 10)
		"lutte":
			var w := 420.0
			var r := Rect2(o.x - w * .5, y, w, 20)
			var zo: Array = _peche.zone
			Peau.boite(ci, Rect2(r.position - Vector2(30, 50), Vector2(w + 60, 126)), "hud")
			Peau.texte(ci, Vector2(o.x, y - 12), "%s : garde la tension au milieu" % String(_peche.fish).capitalize(), 18, Peau.col("hud"), 1)
			Peau.rect(ci, r, Color(0, 0, 0, .6))
			Peau.rect(ci, Rect2(r.position.x + w * zo[0], y, w * (zo[1] - zo[0]), 20), Peau.col("bien", .8))
			var x: float = r.position.x + w * _peche.tension
			Peau.rect(ci, Rect2(x - 4, y - 6, 8, 32), Color.WHITE)
			Peau.rect(ci, Rect2(x - 2, y - 4, 4, 28), Peau.col("accent"))
			Peau.jauge(ci, Rect2(r.position.x, y + 34, w, 11), _peche.progress, Peau.col("accent"))
func _d_joueurs(c: Control) -> void:
	var ci := c.get_canvas_item()
	var y := 50.0
	var o := c.size.x * .5
	var l := {}
	var w := 260.0
	for id in Net.players:
		l[id] = String(Net.players[id].nom) + (" (hôte)" if id == 1 else "")
		w = maxf(w, Peau.largeur(l[id], 17) + 84)
	Peau.boite(ci, Rect2(o - w * .5, 0, w, 72 + l.size() * 25), "hud")
	Peau.texte(ci, Vector2(o, y - 4), "Joueurs : %d/%d" % [l.size(), Net.MAX], 20, Peau.col("accent"), 1, true)
	for id in l:
		y += 25
		Peau.icone(ci, "groupe", Rect2(o - w * .5 + 28, y - 15, 18, 18), Peau.col("hud"))
		Peau.texte(ci, Vector2(o - w * .5 + 54, y), l[id], 17, Peau.col("hud"))
func _d_annonce(c: Control) -> void:
	if _ann_t <= 0 or _joueurs.visible:
		return
	var ci := c.get_canvas_item()
	var a := clampf(minf((4.2 - _ann_t) * 3, _ann_t * 1.6), 0, 1)
	var x := c.size.x * .5
	var w := Peau.largeur(_ann, 48, true) * .5 + 40
	var cc := Color("#ffe9b8")
	if _arch:
		A.ecrit(ci, Vector2(x, 20), _ann, 44, Color(1, 1, 1, a), 1, true, true)
		if _ann_s != "":
			A.ecrit(ci, Vector2(x, 66), _ann_s, 23, Color(A.CREME, a), 1, true, true)
		return
	Peau.texte(ci, Vector2(x, 62), _ann, 48, Color(cc, a), 1, true, 12)
	for s in [-1, 1]:
		Peau.ligne(ci, Vector2(x + s * w, 46), Vector2(x + s * (w + 110 * a), 46), Color(cc, a * .8), 2.5)
	if _ann_s != "":
		Peau.texte(ci, Vector2(x, 92), _ann_s, 19, Color(1, 1, 1, a), 1, false, 7)

# ------------------------------------------------------------------ evenements
func annonce(t: String, s := "") -> void:
	if _file.size() < 4:
		_file.append([t, s])
func annoncer() -> void:
	if Game.world:
		var q: Vector3 = Game.player.global_position
		annonce(Game.world.biome_at(q.x, q.z).get("n", ""), "Jour %d, %s" % [Game.day, W.heure(Game.time)])
func _biome_entre(b: Dictionary) -> void:
	_lieu_t = 7.0
	var d := int(b.get("danger", 0))
	if hud._pret:
		annonce(b.get("n", ""), ["Terre paisible", "Danger faible", "Reste sur tes gardes", "Dangereux", "Très dangereux", "Territoire des géants"][clampi(d, 0, 5)])
func _evenement(n: String, d: Dictionary) -> void:
	match n:
		"alerted":
			_alertes[d.get("id", 0)] = {"t": _t, "kind": d.get("kind", "")}
		"kill":
			_alertes.erase(d.get("id", -1))
			if Data.creatures.has(d.get("kind", "")) and int(d.get("tier", 0)) > 0:
				_toast("%s abattu%s%s" % [Data.creatures[d.kind].n, "e" if Data.creatures[d.kind].get("f", false) else "", " (alpha !)" if d.get("alpha", false) else ""], "bien")
		"collect":
			_ramasse(d.get("id", ""), int(d.get("n", 1)))
		"tame":
			var k: Dictionary = Data.creatures[d.kind]
			var f: Dictionary = Game.dressage.fiches.get(d.get("cid", 0), {})
			annonce("%s apprivoisé%s" % [k.n, "e" if k.get("f", false) else ""], ("Te suit partout" if f.get("ordre", "") == "suivre" else "Ta troupe est complète, reste ici") + "   [%s] Compagnons" % Settings.key_name("compagnons"))
		"guet": # une bete perchee ou en garde a vu venir quelque chose
			var u: Vector3 = d.get("pos", Vector3.ZERO) - Game.player.global_position
			_vie_ligne(_ligne("%s a vu %s à %d\u00a0m, %s" % [d.get("nom", "Ton guetteur"), _un(d.get("kind", "")), roundi(d.get("dist", u.length())), _cap(u)], "oeil", "", "mal"), 4.5)
func _blesse(_d: float, de: Vector3) -> void:
	_coups.append({"t": _t, "de": de})
static func _un(k: String) -> String:
	return ("une " if Data.creatures.get(k, {}).get("f", false) else "un ") + String(Data.creatures.get(k, {"n": "prédateur"}).n).to_lower()
static func _cap(d: Vector3) -> String: ## « au nord-est »
	return ["au nord", "au nord-est", "à l'est", "au sud-est", "au sud", "au sud-ouest", "à l'ouest", "au nord-ouest"][posmod(roundi(atan2(d.x, -d.z) / (PI / 4)), 8)]
var _ram := {} ## objet -> [ligne, total, fin]
func _ramasse(id: String, n: int) -> void:
	if not Data.items.has(id):
		return
	if _ram.has(id) and is_instance_valid(_ram[id][0]):
		_ram[id][1] += n
		_ram[id][0].set_meta("t", "+%d  %s" % [_ram[id][1], Data.item_name(id)])
		_ram[id][0].queue_redraw()
		_vie_ligne(_ram[id][0], 2.6)
		return
	var l := _ligne("+%d  %s" % [n, Data.item_name(id)], "", id)
	_ram[id] = [l, n]
	_vie_ligne(l, 2.6)
func _ligne(t: String, ic: String, objet := "", c := "hud") -> Control:
	while _notif.get_child_count() >= 6:
		var v := _notif.get_child(0)
		_notif.remove_child(v)
		v.queue_free()
	if _arch: # sans cadre : l'objet et son nom, au ras du bord droit
		var ll := W.couper(t, 22, 340, A) if objet == "" else PackedStringArray([t])
		var lh := 8 + ll.size() * 24.0
		var la := W.toile(Vector2(380, maxf(34, lh)), func(x: Control):
			var ci := x.get_canvas_item(); var tx := ll if objet == "" else PackedStringArray([str(x.get_meta("t"))])
			for i in tx.size(): A.ecrit(ci, Vector2(380, 6 + i * 24), tx[i], 22, Color.WHITE, 2, true, true)
			var g := 380.0; for e in tx: g = minf(g, 380 - A.larg(e, 22))
			if objet != "": A.objet(ci, objet, Rect2(g - 40, 0, 34, 34))
			else: Peau.icone(ci, ic, Rect2(g - 34, 6, 24, 24), {"bien": Color("#b4f060"), "mal": Color("#ff8a76")}.get(c, A.CREME), .8))
		la.set_meta("t", t)
		la.modulate.a = 0
		_notif.add_child(la)
		return la
	var li := W.couper(t, 17, 300) if objet == "" else PackedStringArray([t])
	var h := 20 + li.size() * 21.0
	var l := W.toile(Vector2(380, h), func(x: Control):
		var ci := x.get_canvas_item(); var tx := li if objet == "" else PackedStringArray([str(x.get_meta("t"))]); var w := 0.0; for e in tx: w = maxf(w, Peau.largeur(e, 17))
		var g := 0.0 if Peau.s.notif[0] == 0 else 380 - w - 64; Peau.boite(ci, Rect2(g + 3, 2, w + 58, h - 4), "hud"); if objet != "": W.objet(ci, objet, Rect2(g + 12, 6, 28, 28), 1.0, "hud")
		else: Peau.icone(ci, ic, Rect2(g + 14, h * .5 - 11, 22, 22), Peau.col(c))
		for i in tx.size(): Peau.texte(ci, Vector2(g + 48, 26 + i * 21), tx[i], 17, Peau.col("hud")))
	l.set_meta("t", t)
	l.modulate.a = 0
	_notif.add_child(l)
	return l
func _vie_ligne(l: Control, t: float) -> void:
	if l.has_meta("tw"):
		var o: Tween = l.get_meta("tw")
		if o:
			o.kill()
	var tw := l.create_tween()
	l.set_meta("tw", tw)
	tw.tween_property(l, "modulate:a", 1.0, .15)
	tw.tween_interval(t)
	tw.tween_property(l, "modulate:a", 0.0, .5)
	tw.tween_callback(l.queue_free)
var _dernier := ""
var _dernier_t := -9.0
func _toast(t: String, k := "info") -> void:
	if t == _dernier and _t - _dernier_t < 1.5:
		return
	_dernier = t # annonces plein ecran
	_dernier_t = _t
	if k == "niveau" or k == "biome":
		return
	_vie_ligne(_ligne(t, {"bien": "coche", "mal": "croix"}.get(k, "bulle"), "", {"bien": "bien", "mal": "mal"}.get(k, "accent") if Peau.s.id not in ["cyanotype", "lignes"] else "hud"), 3.6)
func _message(de: String, t: String) -> void:
	while _msgs.get_child_count() >= 7:
		var v := _msgs.get_child(0)
		_msgs.remove_child(v)
		v.queue_free()
	var l := W.para("%s : %s" % [de, t], 17)
	l.add_theme_color_override("font_color", Color.WHITE)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, .8))
	l.add_theme_constant_override("outline_size", 6)
	l.custom_minimum_size.x = minf(420, size.x * .5 - 250)
	_msgs.add_child(l)
	Sfx.play("deposer", -4, 1.2)
	var tw := l.create_tween()
	tw.tween_interval(14)
	tw.tween_property(l, "modulate:a", 0.0, 1.5)
	tw.tween_callback(l.queue_free)
func ouvrir_saisie() -> void:
	_saisie.visible = true
	_saisie.text = ""
	Game.ui_open = true
	_joueurs.visible = Net.online
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_saisie.grab_focus.call_deferred()
func fermer_saisie() -> void:
	if not _saisie.visible:
		return
	_saisie.visible = false
	_saisie.release_focus()
	_joueurs.visible = false
	if hud.ouvert == "":
		Game.ui_open = false
func saisit() -> bool:
	return _saisie.visible
