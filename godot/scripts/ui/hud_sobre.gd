extends "res://scripts/ui/hud_vue.gd"
## Affichage en jeu de l'habillage « Sobre ». Toujours visible : l'heure, 4 jauges, 9 raccourcis. Le reste vient en fondu quand il sert.
## Chaque element dessine note sa place (_note) : les voisins et l'oeil des dinosaures l'evitent, voir _ordonner et zones().
## Une rangee est une liste de morceaux : ["touche", texte], ["t", texte, couleur, taille, graisse], ["objet", id, cote], ["picto", nom, couleur], ["jauge", 0..1, couleur, largeur].
const So := preload("res://scripts/ui/sobre.gd")
const LB := 482.0 ## largeur de la barre
const MARGE := 28.0
const ECARTS := {"touche": 11.0, "t": 14.0, "objet": 8.0, "picto": 8.0, "jauge": 10.0}
const FOND_LONG := Color(.059, .067, .063, .78) ## derriere les textes longs (construction)
const SEUIL := .35 ## sous ce niveau, une jauge clignote et affiche son chiffre
## Une couleur par besoin, pour ne jamais les confondre
const TEINTES := {"vie": Color("#ff5d5d"), "faim": Color("#f79a3c"), "soif": Color("#4db4ff"), "temperature": Color("#7ed67c"), "patte": Color("#c79bff"), "souffle": Color("#ffe066"), "air": Color("#8fe9f2")}
const FROID := Color("#a9d4ff"); const CHAUD := Color("#ff8b4a")
const MATIERES := {"bois": "Bois", "pierre": "Pierre", "brique": "Brique", "fer": "Fer"}
const HAUTEURS := {"touches": 42.0, "touches2": 42.0, "titre": 38.0, "etat": 28.0, "peche": 104.0}
const RANGS := {"titre": 0, "etat": 1, "touches": 2, "touches2": 3, "peche": 4}
const AIDES_T := 15.0 ## les aides de construction restent entieres ce temps apres un changement d'outil

var _noms_t := 0.0 ## noms des amis montres quelques secondes a leur arrivee
var _loc := {} ## nom -> [controle, Rect2 dans son repere]
var _z := {} ## nom -> Rect2 a l'ecran, refait a chaque image
var _oeils: Array[Rect2] = []
var _act: Control ## touche et action, etat de ce qui est vise, peche
var _cib: Control ## barre de vie des betes
var _nomt: Control ## objet pris en main
var _chant: Control ## bandeau de construction
var _aides: Control
var _bloc := [] ## rangees montrees sous le viseur
var _bloc_on := false
var _bete := {}
var _bete_t := -9.0
var _main_t := 6.0 ## conseil d'usage de l'objet qu'on vient de prendre
var _vise_id := ""
var _vise_t := 0.0
var _fuite_t := 0.0
var _fuite_c := 0.0
var _quart := -1
var _niv_vu := -1
var _pts_vu := -1
var _bon_vus := {}
var _outil := ""
var _outil_t := 0.0
var _aides_n := 99
var _amis_n := 0
var _signet: Control ## marque-page du tutoriel, a gauche de l'heure
var _raft := false
var _bete_h := 36.0

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	theme = Peau.theme()
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_vis = _pose(Vector2(10, 10), _d_vis)
	_vis.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_cib = _pose(Vector2(560, 100), _d_bete)
	_bous = _pose(Vector2(440, 62), _d_cap)
	_annonce = _pose(Vector2(900, 84), _d_titre)
	_heure = _pose(Vector2(340, 62), _d_temps)
	_signet = preload("res://scripts/tuto/signet.gd").new()
	_signet.vue = self
	add_child(_signet)
	_but = _pose(Vector2(380, 84), _d_objectif)
	_equipe = _pose(Vector2(660, 400), _d_amis)
	_troupe = _pose(Vector2(330, 160), _d_troupe)
	_vit = _pose(Vector2(LB + 34, 62), _d_jauges)
	_hot = _pose(Vector2(LB, 50), _d_cases)
	_niv = _pose(Vector2(330, 32), _d_niv)
	_bonus = _pose(Vector2(520, 70), _d_bon)
	_nomt = _pose(Vector2(500, 30), _d_nom)
	_act = _pose(Vector2(660, 200), _d_action)
	_chant = _pose(Vector2(1100, 90), _d_chantier)
	_aides = _pose(Vector2(460, 330), _d_aides)
	for c in [_cib, _bous, _annonce, _but, _equipe, _niv, _bonus, _nomt, _act, _chant, _aides]:
		c.modulate.a = 0
		c.visible = false
	_notif = W.vb(6)
	_notif.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_notif)
	_disc = W.vb(6)
	_disc.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_disc)
	_msgs = W.vb(4)
	_msgs.mouse_filter = MOUSE_FILTER_IGNORE
	_disc.add_child(_msgs)
	_saisie = W.champ("", "Écris un message", Callable(), 200)
	_saisie.add_theme_stylebox_override("normal", So.plat(Color(So.PETITE, .9), So.COIN, 0, So.ENCRE, Vector4(14, 9, 14, 9)))
	_saisie.max_length = 200
	_saisie.visible = false
	_saisie.text_submitted.connect(func(t): Net.say(t); fermer_saisie())
	_disc.add_child(_saisie)
	_joueurs = Control.new() # la liste des joueurs est la colonne des amis
	_joueurs.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_joueurs)
	resized.connect(_placer)
	_placer()
	Game.toast.connect(_toast)
	Net.chat.connect(_message)
	Net.joined.connect(func(_i): _noms_t = 6.0)
	Game.event.connect(_evenement)
	var p := Game.player
	if p == null:
		return
	p.damaged.connect(_blesse)
	p.hit_landed.connect(func(_d, c, _q): _touche = .22; _crit = c)
	p.fishing_changed.connect(func(d): _peche = d.duplicate())
	p.slot_changed.connect(func(_i): _nom_t = 2.4; _main_t = 4.0; _hot.queue_redraw(); _nomt.queue_redraw())
	p.inv_changed.connect(func(): _hot.queue_redraw(); _chant.queue_redraw())
	p.quest_changed.connect(func(): _but.queue_redraw())
	p.level_up.connect(func(l): annonce("Niveau %d" % l, _points() if Game.player.points > 0 else ""))
	var ch := _site()
	if ch:
		ch.change.connect(func(): _chant.queue_redraw(); _aides.queue_redraw())
	if Game.world and Game.world.has_signal("biome_entered"):
		Game.world.biome_entered.connect(_biome_entre)
	_vie = p.hp / p.max_hp
	_vie_f = _vie
	_niv_vu = p.level
	_pts_vu = p.points
	_quart = int(4.0 * p.xp / maxf(1, p.xp_need()))
	_niv_t = 0
func _site() -> Node3D:
	return Game.structures.chantier if Game.structures and "chantier" in Game.structures else null
func _points() -> String:
	var n: int = Game.player.points
	return "%d point%s à dépenser [%s]" % [n, "s" if n > 1 else "", Settings.key_name("competences")]

# ------------------------------------------------------------------ places
func _x0() -> float:
	return roundf((size.x - LB) * .5)
func _cote() -> float: ## largeur des colonnes de gauche et de droite
	return clampf(size.x * .235, 250, 340)
func _placer() -> void: ## ce qui ne depend que de la taille de l'ecran
	var x := _x0()
	_hot.position = Vector2(x, size.y - 72)
	_vit.position = Vector2(x - 30, size.y - 134)
	_heure.position = Vector2.ZERO
	_niv.position = Vector2(x - 16 - _niv.size.x, size.y - 108)
	_bonus.position = Vector2(x + LB + 16, size.y - 108)
	_nomt.position = Vector2(roundf((size.x - _nomt.size.x) * .5), size.y - 160)
	_cib.position.x = roundf((size.x - _cib.size.x) * .5)
	_bous.size.x = roundf(clampf(size.x - 760, 340, 440))
	_bous.position = Vector2(roundf((size.x - _bous.size.x) * .5), 18)
	_annonce.position.x = roundf((size.x - _annonce.size.x) * .5)
	_equipe.position = Vector2(size.x - MARGE - _equipe.size.x, 20)
	_act.position.x = roundf((size.x - _act.size.x) * .5)
	_chant.position = Vector2(roundf((size.x - _chant.size.x) * .5), size.y - 134 - _chant.size.y)
	_ordonner()
	for c in get_children():
		if c is Control:
			c.queue_redraw()
## Ce qui depend des voisins : rien ne doit se toucher.
func _ordonner() -> void:
	var haut := 20.0 + 68 * _bous.modulate.a
	_cib.position.y = haut
	_annonce.position.y = haut + (_bete_h + 8) * _cib.modulate.a + 12
	_but.position = Vector2(0, 62 + 28 * _lieu_a)
	var bas := size.y - 126
	var bandeau := _zone("chantier")
	# a droite : les amis, mes compagnons, puis les messages, puis les aides de construction
	var amis := _zone("amis")
	var y := amis.end.y + 14 if amis.has_area() else 20.0
	_troupe.size.x = _cote()
	_troupe.position = Vector2(size.x - MARGE - _troupe.size.x, y)
	var tr := _zone("troupe")
	if tr.has_area():
		y = tr.end.y + 14
	var fin := size.y - 200
	_aides.position.x = size.x - MARGE - _aides.size.x
	var ai := _zone("aides")
	var bas_a := bas
	if ai.has_area() and bandeau.has_area() and ai.position.x < bandeau.end.x + 12:
		bas_a = bandeau.position.y - 12
	_aides.position.y = bas_a - _aides.size.y
	var plafond := y + minf(_notif.get_combined_minimum_size().y, 110) + 12
	var titre := _zone("annonce")
	if titre.has_area() and titre.end.x > ai.position.x - 12:
		plafond = maxf(plafond, titre.end.y + 12)
	var n := int((bas_a - plafond - 8) / 34)
	if n != _aides_n:
		_aides_n = n
		_aides.queue_redraw()
	if ai.has_area():
		fin = _zone("aides").position.y - 10
	_notif.custom_minimum_size.x = _cote()
	while _notif.get_child_count() > 1 and _notif.get_combined_minimum_size().y > maxf(fin - y, 40):
		_oter(_notif)
	_notif.size = Vector2(_cote(), 0)
	_notif.position = Vector2(size.x - MARGE - _cote(), y)
	# a gauche : l'objectif, puis la discussion
	var w := _large_disc()
	var bas_d := bandeau.position.y - 12 if bandeau.has_area() and MARGE + w > bandeau.position.x - 12 else bas
	var but := _zone("objectif")
	var haut_d := but.end.y + 16 if but.has_area() else 100.0
	_disc.custom_minimum_size.x = w
	while _msgs.get_child_count() > 1 and _disc.get_combined_minimum_size().y > maxf(bas_d - haut_d, 60):
		_oter(_msgs)
	_disc.size = Vector2(w, 0)
	_disc.position = Vector2(MARGE, bas_d - _disc.get_combined_minimum_size().y)
	_z = {}
	for k in _loc:
		var r := _zone(k)
		if r.has_area():
			_z[k] = r
	if _notif.get_child_count():
		var lw := 0.0
		for l in _notif.get_children():
			lw = maxf(lw, l.get_meta("w", 0.0))
		_z.messages = Rect2(size.x - MARGE - lw, y, lw, _notif.get_combined_minimum_size().y)
	if _msgs.get_child_count() or _saisie.visible:
		_z.discussion = Rect2(_disc.position, _disc.get_combined_minimum_size())
func _large_disc() -> float:
	return roundf(clampf(size.x * .5 - 290, 270, 430))
func _oter(c: Node) -> void:
	var v := c.get_child(0)
	c.remove_child(v)
	v.queue_free()
func _note(n: String, c: Control, r: Rect2) -> void: ## r dans le repere du controle
	_loc[n] = [c, r]
func _zone(n: String) -> Rect2:
	if not _loc.has(n) or not _loc[n][0].visible:
		return Rect2()
	return Rect2(_loc[n][0].position + _loc[n][1].position, _loc[n][1].size)
func zones() -> Dictionary: ## tout ce qui est a l'ecran, yeux compris (essais)
	var o := _z.duplicate()
	for i in _oeils.size():
		o["oeil %d" % i] = _oeils[i]
	return o
func _fondu(c: Control, on: bool, dt: float, vi := 5.0) -> void:
	var a := move_toward(c.modulate.a, 1.0 if on else 0.0, dt * vi)
	if a != c.modulate.a:
		c.modulate.a = a
	var v := a > .004
	if c.visible != v:
		c.visible = v
		c.queue_redraw()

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
	_fuite_t = maxf(0, _fuite_t - dt)
	_fuite_c = maxf(0, _fuite_c - dt)
	if _ann_t <= 0 and _file:
		var e = _file.pop_front()
		_ann = e[0]
		_ann_s = e[1]
		_ann_t = 4.2
		_annonce.queue_redraw()
	_vie = clampf(p.hp / maxf(1, p.max_hp), 0, 1)
	_vie_f = move_toward(_vie_f, _vie, dt * .5) if _vie_f > _vie else _vie
	_coups = _coups.filter(func(c): return _t - c.t < 1.6)
	if _cache:
		return
	_main_t = maxf(0, _main_t - dt)
	var ds: bool = Settings.v.get("discret", true)
	var ch := _site()
	var bati: bool = ch != null and ch.actif
	_t30 -= dt
	_t5 -= dt
	_minuteurs(dt, p, ds, ch if bati else null)
	if _t30 <= 0:
		_t30 = 1 / 30.0
		_vit.queue_redraw()
		if _bous.visible:
			_bous.queue_redraw()
		_regarder(p, ds, bati)
	if _t5 <= 0:
		_t5 = .25
		_temp = p.temp
		_suivre(p)
		_compagnons(.25)
		for c in [_heure, _niv, _bonus, _but, _equipe, _chant]:
			c.queue_redraw()
	_fondu(_bous, hud.reperes or hud.sac_mort is Vector3, dt, 3)
	_fondu(_cib, _t - _bete_t < 1.2, dt)
	_fondu(_annonce, _ann_t > .25, dt, 4)
	_fondu(_but, _but_n >= 0 and (not ds or _but_t > 0 or p.progress.tuto.suivie != ""), dt, 2.5)
	_fondu(_niv, not ds or _niv_t > 0, dt, 3)
	_fondu(_bonus, not p.buffs.is_empty(), dt)
	_fondu(_nomt, _nom_t > 0 and p.held() != null and not bati, dt, 6)
	_fondu(_act, _bloc_on and not p.dead and not sommeil and hud.roue == null, dt, 8)
	_fondu(_chant, bati, dt, 6)
	_fondu(_aides, bati or _selle_t > 0, dt, 6)
	_fondu(_troupe, not _troupe_l.is_empty(), dt, 4)
	_fondu(_equipe, _amis_n > 0 and Net.online, dt, 4)
	_ordonner()
	_vis.queue_redraw()
func _minuteurs(dt: float, p: Node, ds: bool, ch: Node) -> void:
	_niv_t -= dt
	_but_t -= dt
	_lieu_t -= dt
	_vise_t += dt
	if Game.day != _jour:
		_jour = Game.day
		_lieu_t = 8.0
	var a := move_toward(_lieu_a, 1.0 if _lieu_t > 0 or absf(p.exposure) > .45 else 0.0, dt * 2.5)
	if a != _lieu_a:
		_lieu_a = a
		_heure.queue_redraw()
	# niveau : quand on en gagne un, quand les points changent et a chaque quart franchi
	var q := int(4.0 * p.xp / maxf(1, p.xp_need()))
	if p.level != _niv_vu or p.points != _pts_vu or q != _quart:
		_niv_t = maxf(_niv_t, 4.5 if p.level == _niv_vu and p.points <= _pts_vu else 9.0)
		_niv_vu = p.level
		_pts_vu = p.points
		_quart = q
		_niv.queue_redraw()
	var n := _suivi(p)
	if n != _but_n:
		_but_n = n
		_but_t = 12.0
	for b in p.buffs:
		if not _bon_vus.has(b):
			_bon_vus[b] = _t
	for b in _bon_vus.keys():
		if not p.buffs.has(b):
			_bon_vus.erase(b)
	var o: String = ch.outil if ch else ""
	if o != _outil:
		_outil = o
		_outil_t = AIDES_T
		_aides.queue_redraw()
	elif _outil_t > 0:
		_outil_t -= dt
		if _outil_t <= 0 and ds:
			_aides.queue_redraw()
func _suivre(p: Node) -> void: ## quatre fois par seconde : predateurs, amis
	for id in _alertes.keys():
		var c = Game.creatures.list.get(id) if Game.creatures else null
		if c == null or c.dead or _t - _alertes[id].t > 14 and not c.hunting:
			_alertes.erase(id)
	_amis_n = _amis(p).size() if Net.online else 0
func _evenement(n: String, d: Dictionary) -> void:
	super(n, d)
	if n in ["pet_level", "pet_down", "tame", "pet_dead"]:
		_t5 = 0
	if n == "alerted" and _fuite_c <= 0: # rappel de la course, une fois par attaque
		_fuite_t = 4.0
		_fuite_c = 60.0

# ------------------------------------------------------------------ rangees de touches, textes et pictogrammes
static func _ht(h: float) -> float: ## hauteur d'une touche dans une rangee
	return clampf(h - 12, 28, 30)
static func _larg_m(m: Array, h: float) -> float:
	match m[0]:
		"touche":
			return maxf(_ht(h), So.larg(m[1], _ht(h) * .6, 600) + _ht(h) * .72)
		"t":
			return So.larg(m[1], m[3] if m.size() > 3 else 20.0, m[4] if m.size() > 4 else 600)
		"jauge":
			return m[3] if m.size() > 3 else 90.0
		"objet":
			return m[2] if m.size() > 2 else 28.0
	return 20.0
static func _larg_r(r: Array, h := 42.0) -> float:
	var w := 0.0
	for i in r.size():
		w += _larg_m(r[i], h) + (ECARTS[r[i][0]] if i < r.size() - 1 else 0.0)
	return w
## Un texte pose a meme l'image : un halo doux, pour rester net sur la neige, le sable ou l'herbe en plein soleil.
static func _ecrit_o(ci: RID, p: Vector2, t: String, z := 19.0, c := So.ENCRE, al := 0, g := 500) -> float:
	var f := So.police(g)
	var fz := roundi(z)
	var o := p + Vector2(-So.larg(t, z, g) * al * .5, f.get_ascent(fz) + (z * 1.2 - f.get_height(fz)) * .5 + 1)
	for k in [18, 11]:
		f.draw_string_outline(ci, o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fz, k, Color(0, 0, 0, .13 * c.a))
	return So.ecrit(ci, p, t, z, c, al, g, true)
static func _rangee(ci: RID, p: Vector2, r: Array, h := 42.0, ombre := false) -> void: ## p : coin haut gauche, h : hauteur de la rangee
	for m in r:
		var w := _larg_m(m, h)
		match m[0]:
			"touche":
				So.touche(ci, p + Vector2(0, (h - _ht(h)) * .5), m[1], _ht(h))
			"t":
				var z: float = m[3] if m.size() > 3 else 20.0
				var q := p + Vector2(0, (h - z * 1.2) * .5)
				if ombre:
					_ecrit_o(ci, q, m[1], z, m[2] if m.size() > 2 else So.ENCRE, 0, m[4] if m.size() > 4 else 600)
				else:
					So.ecrit(ci, q, m[1], z, m[2] if m.size() > 2 else So.ENCRE, 0, m[4] if m.size() > 4 else 600)
			"jauge":
				So.jauge(ci, Rect2(p.x, p.y + h * .5 - 2, w, 5), m[1], m[2] if m.size() > 2 else So.ENCRE)
			"objet":
				So.image(ci, m[1], Rect2(p.x, p.y + (h - w) * .5, w, w), m[3] if m.size() > 3 else 1.0)
			"picto":
				So.picto(ci, m[1], Rect2(p.x, p.y + h * .5 - 10, 20, 20), m[2] if m.size() > 2 else So.ENCRE)
		p.x += w + ECARTS[m[0]]
## « [E] Ouvrir » devient une touche et un mot.
static func _morceaux(li: String, z := 20.0, g := 600) -> Array:
	var r := []
	while li.strip_edges() != "":
		var a := li.find("[")
		var b := li.find("]", a)
		if a < 0 or b < 0:
			r.append(["t", li.strip_edges(), So.ENCRE, z, g])
			break
		if li.left(a).strip_edges() != "":
			r.append(["t", li.left(a).strip_edges(), So.ENCRE, z, g])
		r.append(["touche", li.substr(a + 1, b - a - 1)])
		li = li.substr(b + 1)
	return r
static func _plier(t: String, z: float, w: float, g := 500) -> PackedStringArray:
	var l := PackedStringArray()
	var c := ""
	for m in t.split(" ", false):
		if c != "" and So.larg(c + " " + m, z, g) > w:
			l.append(c)
			c = m
		else:
			c = (c + " " + m).strip_edges()
	l.append(c)
	return l

# ------------------------------------------------------------------ barre du bas
func _d_cases(c: Control) -> void:
	var p := Game.player
	if p == null:
		return
	for i in 9:
		So.case_(c.get_canvas_item(), Rect2(54 * i, 0, 50, 50), p.inv.slots[i], 2 if i == p.slot else 0, "", true)
	_note("raccourcis", c, Rect2(0, 0, LB, 50))
func _d_jauges(c: Control) -> void: ## les jauges sont a (30, 26) dans ce controle
	var p := Game.player
	if p == null:
		return
	var ci := c.get_canvas_item()
	So.pave(ci, Rect2(30, 26, LB, 32), So.FOND_JEU)
	var bw := (LB - 24 - 3 * 18) / 4.0
	var e := [["vie", _vie_f, str(ceili(p.hp))], ["faim", p.hunger / 100.0, str(ceili(p.hunger))], ["soif", p.thirst / 100.0, str(ceili(p.thirst))], ["temperature", 1.0 - absf(p.exposure), "%d°" % roundi(p.temp)]]
	var mo := _monture()
	if mo: # en selle : ma vie, le besoin le plus pressant, puis la vie et le souffle de la monture
		var b := e.slice(1)
		b.sort_custom(func(u, v): return u[1] < v[1])
		e = [e[0], b[0], ["patte", B.vie(mo), str(ceili(mo.hp))], ["souffle", _souffle(), str(ceili(_souffle() * 100))]]
	for i in 4:
		var x := 42 + i * (bw + 18)
		var bas: bool = (_vie if i == 0 else e[i][1]) < SEUIL
		var k: Color = TEINTES[e[i][0]]
		if e[i][0] == "temperature" and absf(p.exposure) > .2:
			k = k.lerp(FROID if p.exposure < 0 else CHAUD, clampf(absf(p.exposure) * 1.6, 0, 1))
		if bas: # bat doucement vers le clair
			k = k.lerp(Color.WHITE, .5 - .5 * cos(_t * 6.0))
		So.picto(ci, e[i][0], Rect2(x - 1, 32, 20, 20), k)
		var d := 25.0
		if bas:
			d = 28 + So.ecrit(ci, Vector2(x + 23, 31), e[i][2], 19, k, 0, 600)
		So.jauge(ci, Rect2(x + d, 38, bw - d, 8), e[i][1], k)
	var y := 16.0
	var s: float = p.stam / maxf(1, p.max_stam)
	if s < .99:
		_trait_haut(ci, y, s, TEINTES.souffle)
		y -= 10
	if p.air < 99.5:
		var k: Color = So.DANGER if p.air < SEUIL * 100 else TEINTES.air
		So.pave(ci, Rect2(4, 3, 22, 22), So.FOND_JEU)
		So.picto(ci, "souffle", Rect2(6, 5, 18, 18), k)
		_trait_haut(ci, y, p.air / 100.0, k)
		y -= 10
	_note("jauges", c, Rect2(30, y + 10, LB, 48 - y))
func _trait_haut(ci: RID, y: float, v: float, k: Color) -> void:
	So.pave(ci, Rect2(30, y, LB, 6), So.FOND_JEU, 3)
	if v > .01:
		So.pave(ci, Rect2(30, y, maxf(6, LB * clampf(v, 0, 1)), 6), k, 3)
func _d_nom(c: Control) -> void:
	var s = Game.player.held() if Game.player else null
	if s == null:
		return
	var w := So.larg(Data.item_name(s.id), 19, 600) + 24
	var r := Rect2(roundf((c.size.x - w) * .5), 0, w, 30)
	So.pave(c.get_canvas_item(), r, So.FOND_JEU)
	So.ecrit(c.get_canvas_item(), Vector2(c.size.x * .5, 4), Data.item_name(s.id), 19, So.ENCRE, 1, 600)
	_note("nom", c, r)
func _d_niv(c: Control) -> void: ## a gauche des jauges, cale a droite
	var p := Game.player
	if p == null:
		return
	var ci := c.get_canvas_item()
	var r := [["t", "Niveau %d" % p.level, So.ENCRE, 18, 600], ["jauge", p.xp / maxf(1, p.xp_need()), So.ENCRE, 90.0]]
	if p.points > 0:
		r += [["t", "%d point%s" % [p.points, "s" if p.points > 1 else ""], So.AMBRE, 18, 600], ["touche", Settings.key_name("competences")]]
	var bord := 24.0 if p.points <= 0 else 14.0
	r[1][3] = clampf(90 + minf(c.size.x, _x0() - 16 - MARGE) - _larg_r(r, 32) - bord, 30, 90)
	var w := _larg_r(r, 32) + bord
	So.pave(ci, Rect2(c.size.x - w, 0, w, 32), So.FOND_JEU)
	_rangee(ci, Vector2(c.size.x - w + 12, 0), r, 32)
	_note("niveau", c, Rect2(c.size.x - w, 0, w, 32))
func _d_bon(c: Control) -> void: ## a droite des jauges ; le nom du bonus s'affiche au debut
	var p := Game.player
	if p == null or p.buffs.is_empty():
		return
	var ci := c.get_canvas_item()
	var q := Vector2.ZERO
	var l := []
	var libre := minf(c.size.x, size.x - MARGE - c.position.x)
	for noms in [true, false]: # sans les noms s'il faudrait plus de deux rangs
		q = Vector2.ZERO
		l.clear()
		for b in p.buffs:
			var e: Array = W.BONUS.get(b, [b, "plus"])
			var t := "%d:%02d" % [int(p.buffs[b] / 60), int(p.buffs[b]) % 60]
			if noms and _t - _bon_vus.get(b, _t) < 4:
				t = "%s %s" % [e[0], t]
			var r := [["picto", e[1]], ["t", t, So.ENCRE, 18, 600]]
			var w := _larg_r(r, 32) + 22
			if q.x > 0 and q.x + w > libre:
				q = Vector2(0, q.y + 36)
			l.append([Rect2(q, Vector2(w, 32)), r])
			q.x += w + 6
		if q.y < 40:
			break
	var z := Rect2()
	for e in l:
		So.pave(ci, e[0], So.FOND_JEU)
		_rangee(ci, e[0].position + Vector2(10, 0), e[1], 32)
		z = z.merge(e[0])
	_note("bonus", c, z)

# ------------------------------------------------------------------ coin haut gauche : heure, jour, temps qu'il fait, objectif
func _d_temps(c: Control) -> void:
	var p := Game.player
	if p == null:
		return
	var ci := c.get_canvas_item()
	var x: float = 32.0 + _signet.place()
	var w: float = _ecrit_o(ci, Vector2(x, 26), W.heure(Game.time), 20, So.ENCRE, 0, 600)
	var h := 24.0
	if _lieu_a > .01:
		var a := Color(So.ENCRE, _lieu_a)
		w += 16 + _ecrit_o(ci, Vector2(x + w + 16, 27), "Jour %d" % Game.day, 18, a, 0, 500)
		var ex: float = p.exposure
		var t := "%d °C, %s" % [roundi(p.temp), String(METEO.get(Game.world.local_weather(p.global_position) if Game.world else Game.weather, "Clair")).to_lower()]
		if absf(ex) > .45:
			t = "%s, %d °C" % ["Tu gèles" if ex < 0 else "Tu as trop chaud", roundi(p.temp)]
			a = Color(So.DANGER, _lieu_a)
		w = maxf(w, _ecrit_o(ci, Vector2(x, 54), t, 18, a, 0, 500))
		h = 50
	_note("heure", c, Rect2(x, 26, w, h))
func _d_objectif(c: Control) -> void:
	var p := Game.player
	var q: Dictionary = p.progress.tuto.affiche() if p else {}
	if q.is_empty():
		return
	var ci := c.get_canvas_item()
	var l := _plier(q.txt, 19, _cote(), 600)
	var w := 0.0
	for i in l.size():
		w = maxf(w, _ecrit_o(ci, Vector2(32, i * 24), l[i], 19, So.ENCRE, 0, 600))
	var y := l.size() * 24.0
	if int(q.n) > 1:
		var n: int = q.v
		So.pave(ci, Rect2(30, y + 8, 144, 9), So.FOND_JEU, 4)
		So.jauge(ci, Rect2(32, y + 10, 140, 5), n / float(q.n))
		w = maxf(w, 154 + _ecrit_o(ci, Vector2(186, y + 2), "%d sur %d" % [n, int(q.n)], 18, So.ENCRE, 0, 500))
		y += 24
	_note("objectif", c, Rect2(32, 0, w, y))

# ------------------------------------------------------------------ haut de l'ecran : boussole, bete visee, annonces
func _d_cap(c: Control) -> void:
	var p := Game.player
	if p == null or hud == null:
		return
	var ci := c.get_canvas_item()
	var z := c.size
	var m := z.x * .5
	var ech := (m - 14) / deg_to_rad(85)
	So.pave(ci, Rect2(0, 0, z.x, 32), So.FOND_JEU)
	for j in 24:
		var x := wrapf(TAU * j / 24 + p.yaw, -PI, PI) * ech
		if absf(x) > m - 14:
			continue
		var a := clampf((m - 14 - absf(x)) / 40.0, 0, 1)
		if j % 6 == 0:
			So.ecrit(ci, Vector2(m + x, 5), "NESO"[j / 6], 18, Color(So.ENCRE, a), 1, 600)
		else:
			Peau.rect(ci, Rect2(roundf(m + x), 12, 1, 8), Color(So.DOUX, a * .8))
	Peau.rect(ci, Rect2(m - 1, 25, 2, 7), So.ENCRE)
	var pris: Array[Vector2] = []
	var l := _reperes().filter(func(e): return not e[4])
	l.sort_custom(func(a, b): return _rang(a) < _rang(b))
	for e in l:
		var t := "%d m" % roundi(e[1])
		var w: float = 24 + So.larg(t, 17, 600)
		var x := clampf(m + e[0] * ech - w * .5, 0, z.x - w)
		if pris.any(func(o): return x < o.y + 10 and x + w > o.x - 10):
			continue
		pris.append(Vector2(x, x + w))
		Peau.icone(ci, e[2], Rect2(x, 39, 18, 18), So.ENCRE, .7)
		_ecrit_o(ci, Vector2(x + 24, 38), t, 17, So.ENCRE, 0, 600)
	_note("boussole", c, Rect2(Vector2.ZERO, z))
static func _rang(e: Array) -> float: ## le sac d'abord, puis les reperes, les amis et le reste
	return e[1] + {"butin": 0.0, "drapeau": 1e5, "groupe": 2e5}.get(e[2], 3e5)
func _d_bete(c: Control) -> void:
	if _bete.is_empty():
		return
	var ci := c.get_canvas_item()
	var lim := minf(c.size.x, size.x - 2 * (MARGE + _cote() + 16))
	var f: Dictionary = Game.dressage.fiche_de(_bete.id) if Game.dressage else {}
	var niv := "niveau %d" % f.niv if f else ""
	var n := So.court(f.nom if f else _bete.name, 20, lim - 138 - (So.larg(niv, 18) + 14 if f else 0.0), 600)
	var j := clampf(lim - 40 - So.larg(n, 20, 600) - (So.larg(niv, 18) + 14 if f else 0.0), 98, 170)
	var r := [["t", n]] + ([["t", niv, So.DOUX, 18, 500]] if f else []) + [["jauge", _bete.hp / maxf(1, _bete.max), So.ENCRE, j]]
	var l := [r] + (_l_compagnon(f) if f else _l_sauvage(_bete.id, lim))
	var w := 0.0
	for e in l:
		w = maxf(w, _larg_r(e, 36) + 26)
	var h := 36.0 + 30 * (l.size() - 1) + (4 if l.size() > 1 else 0)
	var x := roundf((c.size.x - w) * .5)
	So.pave(ci, Rect2(x, 0, w, h), So.FOND_JEU if l.size() == 1 else FOND_LONG)
	for i in l.size():
		_rangee(ci, Vector2(x + 13 if l.size() == 1 else roundf((c.size.x - _larg_r(l[i], 36)) * .5), i * 30), l[i], 36)
	_bete_h = h
	_note("bete", c, Rect2(x, 0, w, h))
func _d_titre(c: Control) -> void:
	if _ann == "":
		return
	var ci := c.get_canvas_item()
	var x := c.size.x * .5
	var lim := size.x - 2 * maxf(MARGE + _cote() + 16, 346)
	var z := 30.0
	while z > 20 and So.larg(_ann, z, 600) > lim: # certains biomes ont un nom tres long
		z -= 1
	var w: float = _ecrit_o(ci, Vector2(x, (30 - z) * 1.1), _ann, z, So.ENCRE, 1, 600)
	var h := 36.0
	if _ann_s != "":
		var r := _morceaux(_ann_s, 19, 500)
		var wr := _larg_r(r, 36)
		_rangee(ci, Vector2(roundf(x - wr * .5), 36), r, 36, true)
		w = maxf(w, wr)
		h = 72
	_note("annonce", c, Rect2(x - w * .5, 0, w, h))

# ------------------------------------------------------------------ amis : les blesses, ou tous pendant la discussion et quand quelqu'un arrive
func _amis(p: Node) -> Array: ## [nom, vie 0..1, distance ou -1]
	var l := []
	var tous: bool = _saisie.visible or _noms_t > 0
	var av: Dictionary = Game.players_root.avatars if Game.players_root else {}
	var ids := Net.players.keys()
	ids.sort()
	for id in ids:
		var v: float = _vie if id == Net.me() else hud.vies.get(id, 1.0)
		if tous or id != Net.me() and v < .5:
			l.append([So.court(String(Net.players[id].nom), 20, 150, 600) + (" (hôte)" if tous and id == 1 else ""), v, roundi(av[id].pos.distance_to(p.global_position)) if av.has(id) and av[id].visible else -1])
	if not tous:
		l.sort_custom(func(a, b): return a[1] < b[1])
	return l
func _d_amis(c: Control) -> void:
	var p := Game.player
	if p == null or not Net.online:
		return
	var l := _amis(p)
	if l.is_empty(): # en train de disparaitre
		return
	var ci := c.get_canvas_item()
	var rangs := maxi(3, int((size.y * (.36 if _aides.visible else .6) - 20) / 42))
	var tout := Rect2(c.size.x, 0, 0, 0)
	for i in mini(l.size(), rangs):
		var v: float = l[i][1]
		var r := [["t", l[i][0]], ["t", str(ceili(v * 100)), So.DANGER if v < .5 else So.DOUX]]
		if v <= 0:
			r[1][1] = "à terre" + (", %d m" % l[i][2] if l[i][2] >= 0 else "")
		if i == rangs - 1 and l.size() > rangs:
			r = [["t", "et %d autres" % (l.size() - i), So.DOUX, 18, 500]]
		var w := _larg_r(r, 36) + 24
		var q := Rect2(c.size.x - w, i * 42, w, 36)
		So.pave(ci, q, So.FOND_JEU)
		_rangee(ci, q.position + Vector2(12, 0), r, 36)
		tout = tout.merge(q)
	_note("amis", c, tout)

# ------------------------------------------------------------------ sous le viseur : ce qu'on vise et ce qu'on peut faire
func _regarder(p: Node, ds: bool, bati: bool) -> void:
	var i: Dictionary = p.target_info
	if i.get("kind", "") == "creature" and i.has("max"):
		_bete = {"name": i.name, "hp": i.hp, "max": i.max, "id": i.id}
		_bete_t = _t
		_cib.queue_redraw()
	elif _cib.visible and _bete:
		var m = Game.creatures.list.get(_bete.id) if Game.creatures else null
		_bete.hp = m.hp if m and not m.dead else 0.0
		_cib.queue_redraw()
	var k := "%s %s %s %s" % [i.get("kind", ""), i.get("id", ""), i.get("x", ""), i.get("z", "")]
	if k != _vise_id:
		_vise_id = k
		_vise_t = 0
	if bool(p.raft) != _raft:
		_raft = bool(p.raft)
		_main_t = 6.0
	var b := _lire(p, i, ds) if not bati else []
	_bloc_on = not b.is_empty()
	if not _bloc_on:
		return
	var libre := size.y - 168 - (size.y * .5 + 30)
	for o in ["touches2", "etat", "titre"]: # si la place manque, on garde l'action
		if _haut_b(b) > libre and b.size() > 1:
			b = b.filter(func(e): return e[0] != o)
	_act.position.y = roundf(minf(size.y * .5 + minf(106, size.y * .118), size.y - 168 - _haut_b(b)))
	if b != _bloc or b[0][0] == "peche":
		_bloc = b
		_act.queue_redraw()
static func _haut_b(b: Array) -> float: ## deux rangees de touches se rapprochent de 6 px
	if b.is_empty():
		return 0
	var h := 6.0
	for e in b:
		h += HAUTEURS[e[0]] - (6.0 if RANGS[e[0]] in [2, 3] else 0.0)
	if b[0][0] in ["titre", "etat"]:
		h += 4.0 if RANGS[b[-1][0]] in [2, 3] else 2.0
	return h if b[0][0] != "peche" else 104.0
## Rangees [genre, morceaux] : titre, etat, touches, touches2 (secondaires).
func _lire(p: Node, i: Dictionary, ds: bool) -> Array:
	match _peche.get("state", ""):
		"attente":
			return [["etat", [["t", "La ligne est à l'eau", So.ENCRE, 19, 500]]]]
		"touche":
			return [["touches", [["touche", Settings.key_name("attaquer")], ["t", "Ferre !"]]]]
		"lutte":
			return [["peche", []]]
	var b := []
	var g: String = i.get("kind", "")
	var li := Array(String(p.prompt).split("\n", false))
	if g == "" or g == "creature": # rien de vise : le conseil d'usage de l'objet en main ne reste pas
		var tenu: String = p.actions.item().get("k", "")
		var besoin: bool = tenu == "build" or tenu == "food" and p.hunger < 35 or tenu == "drink" and p.thirst < 35 or tenu == "heal" and _vie < .5
		if ds and _main_t <= 0 and not besoin or p.actions._eat >= 0:
			li = li.filter(func(e): return e.contains("[%s]" % Settings.key_name("interagir")) or not e.contains("[")) if g == "creature" else [] # nourrir, parler, monter
	elif g == "eau" and not i.get("fresh", true):
		li.pop_front()
		if p.thirst < 35: # avertir seulement qui a soif
			li.push_front("Eau salée")
	var etats := []
	for e: String in li:
		e = e.strip_edges()
		if e.begins_with("État :"): # deja dit par la jauge
			e = e.get_slice(" — ", 1) if e.contains(" — ") else ""
		if e == "":
			continue
		if e.contains("] Démolir (maintenir)"):
			if _vise_t > 1.0 or not ds:
				b.append(["touches2", _morceaux(e)])
		elif e.contains("["):
			b.append(["touches", _morceaux(e.replace(" — ", ", "))])
		else:
			etats.append(e.replace(" — ", ", ").replace(" · ", ", "))
	var titre := []
	var soif := false
	if g == "culture":
		var pl: Dictionary = Game.structures.ferme.plots.get(Vector2i(i.x, i.z), {})
		var c: String = pl.get("c", "")
		if c == "":
			titre = [["t", String(i.get("name", "Parcelle"))]]
		else:
			titre = [["objet", String(Data.crops[c].get("item", c)), 30.0], ["t", Data.crops[c].n + (" " + Game.structures.ferme.accord(c, "géant") if pl.get("big", false) else "")]]
			if pl.get("x", false):
				titre.append(["t", Game.structures.ferme.accord(c, "flétri"), So.DANGER, 19, 500])
			elif pl.g >= 1.0:
				titre.append(["t", "à point", So.DOUX, 19, 500])
			else:
				titre += [["jauge", pl.g], ["t", "%d %%" % int(pl.g * 100), So.DOUX, 19, 500]]
				soif = pl.get("dr", 0.0) >= 12.0
	elif g in ["ressource", "structure"] and i.has("max") and i.hp < i.max - .5:
		var bas: bool = g == "structure" and i.hp < i.max * SEUIL
		titre = [["t", So.court(String(i.get("name", "")), 20, 260, 600)], ["jauge", i.hp / maxf(1, i.max), So.DANGER if bas else So.ENCRE]]
		if g == "structure":
			titre.append(["t", "%d %%" % roundi(100.0 * i.hp / i.max), So.DANGER if bas else So.DOUX, 19, 500])
	if g == "ressource" and etats: # il manque un outil
		b.push_front(["touches", [["t", etats[0], So.DANGER, 20, 600]]])
	elif etats:
		var t: String = etats[0]
		for e: String in etats.slice(1):
			t += ", " + e.left(1).to_lower() + e.substr(1)
		var l := _plier(t, 18, minf(_act.size.x - 40, size.x * .4))
		for j in range(l.size() - 1, -1, -1):
			b.push_front(["etat", [["t", l[j], So.DANGER if soif else So.DOUX if titre else So.ENCRE, 18, 500]]])
	if titre:
		b.push_front(["titre", titre])
	if b.is_empty() and _fuite_t > 0 and _alertes and not p.running and not p.swimming and p.stam > 20:
		b.append(["touches", [["touche", Settings.key_name("courir")], ["t", "Courir"]]])
	var o := [] # le tri de Godot n'est pas stable
	for r in 4:
		o += b.filter(func(e): return RANGS[e[0]] == r)
	return o
func _d_action(c: Control) -> void:
	if _bloc.is_empty():
		return
	var ci := c.get_canvas_item()
	var m := c.size.x * .5
	if _bloc[0][0] == "peche":
		_d_peche(c, ci, m)
		return
	var seul: bool = _bloc.size() == 1 and _bloc[0][1][0][0] == "touche"
	var w := 0.0
	for e in _bloc:
		w = maxf(w, _larg_r(e[1]))
	w += 20 if seul else 28
	var r := Rect2(roundf(m - w * .5), 0, w, _haut_b(_bloc))
	So.pave(ci, r, So.FOND_JEU if seul else FOND_LONG) # du gris ou du rouge : il faut un fond plus sombre
	var y := 4.0 if _bloc[0][0] in ["titre", "etat"] else 0.0
	for e in _bloc:
		var h: float = HAUTEURS[e[0]]
		_rangee(ci, Vector2(r.position.x + 6 if seul else roundf(m - _larg_r(e[1], h) * .5), y), e[1], h)
		y += h - (6 if h == 42 else 0)
	_note("action", c, r)
func _d_peche(c: Control, ci: RID, m: float) -> void:
	if _peche.get("state", "") != "lutte":
		return
	var r := Rect2(m - 200, 0, 400, 104)
	var x := r.position.x + 20
	So.pave(ci, r, So.FOND_JEU)
	var n := String(_peche.fish)
	So.ecrit(ci, Vector2(x, 13), n.left(1).to_upper() + n.substr(1), 20, So.ENCRE, 0, 600)
	var a := [["touche", Settings.key_name("attaquer")], ["t", "Tirer", So.ENCRE, 19, 500]]
	_rangee(ci, Vector2(x + 360 - _larg_r(a, 38), 6), a, 38)
	var zo: Array = _peche.zone
	var t: float = _peche.tension
	So.pave(ci, Rect2(x, 60, 360, 8), Color(So.ENCRE, .2), 4)
	So.pave(ci, Rect2(x + 360 * zo[0], 60, 360 * (zo[1] - zo[0]), 8), Color(So.ENCRE, .55), 4)
	So.pave(ci, Rect2(x + 354 * t, 52, 6, 24), So.ENCRE if t > zo[0] and t < zo[1] else So.DANGER, 3)
	So.jauge(ci, Rect2(x, 87, 360, 5), _peche.progress)
	_note("action", c, r)

# ------------------------------------------------------------------ plein ecran : bords, coups, viseur, yeux
func _d_vis(c: Control) -> void:
	var p := Game.player
	if p == null:
		return
	var ci := c.get_canvas_item()
	var o := (size * .5).round()
	var rouge := pow(clampf(1 - _vie / .3, 0, 1), .7) * (.75 + .25 * sin(_t * 5)) * .55
	for k in _coups:
		rouge = maxf(rouge, (1 - (_t - k.t) / .7) * .6)
	for e in [[rouge, Color("#b3160a")], [clampf(-p.exposure, 0, 1) * .4, Color("#a8dcff")], [clampf(p.exposure, 0, 1) * .3, Color("#ff7a1a")]]:
		if e[0] > .01:
			_bords(ci, Color(e[1], e[0]))
	_oeils.clear()
	if p.dead or sommeil:
		return
	for k in _coups: # d'ou vient le coup
		if k.de != Vector3.INF:
			var d: Vector3 = k.de - p.global_position
			var a: float = -PI / 2 + atan2(d.x, -d.z) + p.yaw
			Peau.arc(ci, o, 112, 6, a - .36, a + .36, Color(So.DANGER, 1 - (_t - k.t) / 1.6))
	_viseur(ci, o)
	_yeux(ci)
func _viseur(ci: RID, o: Vector2) -> void: ## un point ; un anneau quand on peut agir
	if not Settings.v.get("viseur", true):
		return
	var p := Game.player
	var a: Node = p.actions
	var i: Dictionary = p.target_info
	var ch := _site()
	var bati: bool = ch != null and ch.actif
	var n := Color(0, 0, 0, .45)
	var c := Color(So.ENCRE, .95)
	if a.aiming(): # arc : le cercle se referme
		var r: float = 28 - 19 * a.draw_power()
		Peau.tracer(ci, Peau.rond(o, r, 32), n, 3.5)
		Peau.tracer(ci, Peau.rond(o, r, 32), c, 1.6)
	elif i.has("kind") or bati and ch.cible:
		var k := So.DANGER if i.get("kind", "") == "ressource" and not i.get("ok", true) and int(i.get("tier", 0)) > 0 else c
		Peau.tracer(ci, Peau.rond(o, 8, 24), n, 3.0)
		Peau.tracer(ci, Peau.rond(o, 8, 24), k, 1.5)
	Peau.disque(ci, o, 3.4, n)
	Peau.disque(ci, o, 2.1, c)
	var f: float = ch._demo / .45 if bati else maxf(a._demo / .7, a._hold / 3.0) # touche maintenue : l'arc se remplit
	if a._eat >= 0:
		f = 1.0 - a._eat / {"food": .85, "heal": 1.1}.get(a.item().get("k", ""), .5)
	if f > .02:
		Peau.arc(ci, o, 15, 3, -PI / 2, -PI / 2 + TAU * clampf(f, 0, 1), c)
	if _touche > 0:
		var q := 10 + 20 * (.22 - _touche)
		for d in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			Peau.ligne(ci, o + d * q, o + d * (q + (10 if _crit else 6)), Color(So.ENCRE, _touche / .22), 3.2 if _crit else 2.0)
## Un oeil au-dessus de chaque dinosaure qui t'a vu ; hors champ, au bord de l'ecran, avec sa distance.
func _yeux(ci: RID) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or Game.creatures == null:
		return
	var p := Game.player
	var l := PackedVector2Array() # distance, numero : le tri natif coute vingt fois moins, a chaque image
	for id in _alertes:
		var m = Game.creatures.list.get(id)
		if m and not m.dead and (m.hunting or _t - _alertes[id].t < 2.5):
			l.append(Vector2(m.pos.distance_to(p.global_position), id))
	l.sort()
	var demi := atan(tan(deg_to_rad(cam.fov) * .5) * size.x / size.y)
	for e in l.slice(0, 8):
		if e.x > 90 or _oeils.size() >= 5:
			break
		var m = Game.creatures.list[int(e.y)]
		var h: Vector3 = m.pos + Vector3(0, float(m.height) + .35, 0)
		var d: Vector3 = m.pos - p.global_position
		var a := wrapf(atan2(d.x, -d.z) + p.yaw, -PI, PI)
		var devant := not cam.is_position_behind(h)
		var q := cam.unproject_position(h) if devant else Vector2.ZERO
		if devant and q.x > 30 and q.x < size.x - 30:
			var r := Rect2((q - Vector2(22, 48)).round(), Vector2(44, 44))
			r.position.y = clampf(r.position.y, 14, size.y - 200)
			r = _libre(r)
			if _oeils.any(func(x): return x.grow(2).intersects(r)): # une meute groupee : un seul oeil
				continue
			_oeil(ci, r.get_center())
			_oeils.append(r)
			continue
		var s := 1.0 if a >= 0 else -1.0
		var y := lerpf(size.y * .36, size.y * .6, clampf((absf(a) - demi) / maxf(.1, PI - demi), 0, 1))
		var r := _libre_bord(roundf(y - 22), s)
		if not r.has_area():
			continue
		var o := r.position + Vector2(22 if s > 0 else 36, 22)
		_oeil(ci, o)
		var u := o + Vector2(s * 35, 0)
		Peau.remplir(ci, PackedVector2Array([u, u + Vector2(-s * 7, -7), u + Vector2(-s * 7, 7)]), So.DANGER)
		_ecrit_o(ci, o + Vector2(0, 26), "%d m" % roundi(e.x), 18, So.ENCRE, 1, 600)
		_oeils.append(r)
func _oeil(ci: RID, o: Vector2) -> void:
	Peau.disque(ci, o, 22, So.FOND_JEU)
	So.picto(ci, "oeil", Rect2(o - Vector2(16, 16), Vector2(32, 32)), So.DANGER)
func _gene(r: Rect2) -> Rect2: ## ce que r toucherait
	for n in _z:
		if _z[n].grow(6).intersects(r):
			return _z[n].grow(7)
	return Rect2()
func _libre(r: Rect2) -> Rect2: ## vers le milieu : de cote pour les colonnes, en hauteur pour ce qui est centre
	for k in 8:
		var g := _gene(r)
		if not g.has_area():
			break
		if g.end.x < size.x * .45:
			r.position.x = g.end.x
		elif g.position.x > size.x * .55:
			r.position.x = g.position.x - r.size.x
		elif r.get_center().y < size.y * .5:
			r.position.y = g.end.y
		else:
			r.position.y = g.position.y - r.size.y
	return r
## Place libre pour un oeil au bord (s : 1 a droite, -1 a gauche), a la hauteur y ou au plus pres.
func _libre_bord(y: float, s: float) -> Rect2:
	var secours := Rect2()
	for d in [0, -80, 80, -160, 160, -240]:
		var r := Rect2(size.x - MARGE - 58 if s > 0 else MARGE, y + d, 58, 72) # fleche comprise
		if r.position.y < 90 or r.end.y > size.y - 140 or _oeils.any(func(x): return x.intersects(r)):
			continue
		for k in 3: # sinon juste a cote de ce qui occupe le bord
			var g := _gene(r)
			if not g.has_area():
				if k == 0:
					return r
				if not secours.has_area() and absf(r.get_center().x - size.x * .5) > size.x * .12 and (r.get_center().x > size.x * .5) == (s > 0) and not _oeils.any(func(x): return x.intersects(r)):
					secours = r
				break
			r.position.x = g.position.x - r.size.x if s > 0 else g.end.x
	return secours
# ------------------------------------------------------------------ mode construction : bandeau au-dessus de la barre, touches a droite
func _d_chantier(c: Control) -> void:
	var ch := _site()
	if ch == null or not ch.actif:
		return
	var ci := c.get_canvas_item()
	var l := [] # colonnes [largeur, fonction(x, y)]
	var h := 64.0
	match ch.outil:
		"poser":
			l = [_col_piece(ci, ch.piece, Data.builds[ch.piece].n, _etat_pose(ch))] + _cols_cout(ci, ch, ch.cout(ch.piece))
		"plan":
			if ch.plan.is_empty():
				l = [_col_texte(ci, "Choisis un plan")]
			else:
				var n: int = ch.plan.l.size()
				var t: Array = ["%d pièce%s" % [n, "s" if n > 1 else ""], So.DOUX] if ch.apercu.ok or ch.apercu.why == "" else [ch.apercu.why, So.DANGER]
				l = [_col_piece(ci, "", ch.plan.n, t)] + _cols_cout(ci, ch, ch.plan.cout)
		"deplacer":
			var st: Dictionary = Game.structures.structures.get(ch.porte, {})
			l = [_col_piece(ci, st.b, Data.builds[st.b].n, _etat_pose(ch)) if st else _col_texte(ci, "Vise la pièce à déplacer")]
		"peindre":
			l = [_col_teintes(ci, ch)]
		"marteau":
			var i: Dictionary = ch.infos_cible()
			if i.is_empty():
				l = [_col_texte(ci, "Vise une pièce")]
			else:
				h = 84
				l = _cols_fiche(ci, ch, i)
	var w := 4.0
	for e in l:
		w += e[0] + 24
	var k := minf(1, minf(c.size.x, size.x - 2 * MARGE) / w) # un bandeau trop long pour l'ecran se resserre
	var r := Rect2(roundf((c.size.x - w * k) * .5), c.size.y - h * k, w * k, h * k)
	So.pave(ci, r, FOND_LONG)
	if k < 1:
		RenderingServer.canvas_item_add_set_transform(ci, Transform2D(0, Vector2(k, k), 0, r.position))
	var o := Vector2.ZERO if k < 1 else r.position
	o.x += 14
	for e in l:
		e[1].call(o.x, o.y)
		o.x += e[0] + 24
	if k < 1:
		RenderingServer.canvas_item_add_set_transform(ci, Transform2D.IDENTITY)
	_note("chantier", c, r)
func _etat_pose(ch: Node) -> Array: ## [texte, couleur]
	var w: String = ch.permis(ch.piece) if ch.outil == "poser" else ""
	if w == "" and not ch.apercu.ok:
		w = ch.apercu.why if ch.apercu.why != "" else "Impossible ici"
	if w != "":
		return [w, So.DANGER]
	return ["Solidité %d %%" % roundi(ch.apercu.solidite * 100), So.DANGER if ch.apercu.solidite < .42 else So.DOUX]
func _col_texte(ci: RID, t: String) -> Array:
	return [So.larg(t, 20, 600), func(x: float, y: float): So.ecrit(ci, Vector2(x, y + 20), t, 20, So.ENCRE, 0, 600)]
func _col_piece(ci: RID, id: String, n: String, s: Array) -> Array:
	var d := 58.0 if id != "" else 0.0
	n = So.court(n, 20, 280, 600)
	var t := So.court(s[0], 18, 340)
	var f := func(x: float, y: float) -> void:
		if id != "":
			So.image(ci, id, Rect2(x - 2, y + 8, 48, 48))
		So.ecrit(ci, Vector2(x + d, y + 8), n, 20, So.ENCRE, 0, 600)
		So.ecrit(ci, Vector2(x + d, y + 34), t, 18, s[1])
	return [d + maxf(200, maxf(So.larg(n, 20, 600), So.larg(t, 18))), f] # au moins 200 : le bandeau ne bouge pas a chaque raison
func _cols_cout(ci: RID, ch: Node, cout: Dictionary) -> Array: ## ce qu'il faut et ce qu'on a (sac et coffres proches)
	var o := []
	var cles := cout.keys()
	if cles.size() > 5: # un grand plan : d'abord ce qui manque
		cles.sort_custom(func(a, b): return cout[a] - ch.stock(a) > cout[b] - ch.stock(b))
	for k in cles.slice(0, 5):
		var n := int(cout[k])
		var manque: bool = ch.stock(k) < n
		var t := "tu as %s" % W.nb(ch.stock(k))
		var f := func(x: float, y: float) -> void:
			So.image(ci, k, Rect2(x - 2, y + 13, 38, 38))
			So.ecrit(ci, Vector2(x + 43, y + 9), str(n), 20, So.DANGER if manque else So.ENCRE, 0, 600)
			So.ecrit(ci, Vector2(x + 43, y + 34), t, 17, So.DANGER if manque else So.DOUX)
		o.append([43 + maxf(So.larg(str(n), 20, 600), So.larg(t, 17)), f])
	return o
func _col_teintes(ci: RID, ch: Node) -> Array:
	var n: int = ch.TEINTES.size()
	var f := func(x: float, y: float) -> void:
		So.ecrit(ci, Vector2(x, y + 20), ch.TEINTES[ch.teinte][0], 20, So.ENCRE, 0, 600)
		for i in n:
			var r := Rect2(x + 130 + i * 38, y + 17, 30, 30)
			if i == ch.teinte:
				So.pave(ci, r.grow(4), Color(0, 0, 0, 0), So.COIN + 2, 2)
			So.pave(ci, r, ch.TEINTES[i][1] if i else Color("#a9855a"))
			if i == 0: # naturel : la matiere nue, barree d'un trait
				Peau.ligne(ci, r.position + Vector2(7, 23), r.position + Vector2(23, 7), So.ENCRE, 2)
	return [130 + n * 38 - 4, f]
func _cols_fiche(ci: RID, ch: Node, i: Dictionary) -> Array: ## la piece visee par le marteau
	var n := So.court(i.n, 20, 230, 600)
	var mat: String = MATIERES.get(i.mat, "")
	var f1 := func(x: float, y: float) -> void:
		So.image(ci, i.b, Rect2(x - 2, y + 14, 56, 56))
		So.ecrit(ci, Vector2(x + 66, y + (17 if mat != "" else 30)), n, 20, So.ENCRE, 0, 600)
		if mat != "":
			So.ecrit(ci, Vector2(x + 66, y + 45), mat, 18, So.DOUX)
	var f2 := func(x: float, y: float) -> void:
		for e in [["État", i.hp / maxf(1, i.max), 17], ["Solidité", i.solidite, 45]]:
			var k := So.DANGER if e[1] < SEUIL else So.ENCRE
			So.ecrit(ci, Vector2(x, y + e[2]), e[0], 18, So.DOUX)
			So.jauge(ci, Rect2(x + 72, y + e[2] + 9, 60, 5), e[1], k)
			So.ecrit(ci, Vector2(x + 190, y + e[2]), "%d %%" % roundi(e[1] * 100), 18, k, 2, 600)
	var l := [["Réparer", i.reparer, "En parfait état"]]
	if i.ameliorer:
		l.append(["Améliorer", i.ameliorer.cout, "Gratuit"])
	elif mat != "":
		l.append(["Améliorer", {}, "Déjà au mieux"])
	var w := 0.0
	for e in l:
		w = maxf(w, 96 + _larg_cout(e[1]) if e[1] else So.larg(e[2], 18))
	var f3 := func(x: float, y: float) -> void:
		for j in l.size():
			var e: Array = l[j]
			var o := Vector2(x, y + (17 + j * 28 if l.size() > 1 else 31))
			if e[1].is_empty():
				So.ecrit(ci, o, e[2], 18, So.DOUX)
				continue
			So.ecrit(ci, o, e[0], 18, So.DOUX)
			o.x += 96
			for k in e[1]:
				So.image(ci, k, Rect2(o.x, o.y - 3, 28, 28))
				o.x += 44 + So.ecrit(ci, o + Vector2(32, 0), str(int(e[1][k])), 18, So.DANGER if ch.stock(k) < int(e[1][k]) else So.ENCRE, 0, 600)
	return [[66 + maxf(So.larg(n, 20, 600), 60), f1], [190.0, f2], [w, f3]]
static func _larg_cout(c: Dictionary) -> float:
	var w := -12.0
	for k in c:
		w += 44 + So.larg(str(int(c[k])), 18, 600)
	return w
func _d_aides(c: Control) -> void: ## toutes les touches au debut, puis seulement la premiere et la derniere
	var ch := _site()
	var bati: bool = ch != null and ch.actif
	var l: Array = ch.aides() if bati else _touches_selle()
	if l.is_empty():
		return
	if bati and _outil_t <= 0 and Settings.v.get("discret", true):
		l = [l[0], l[-1]]
	var ci := c.get_canvas_item()
	var kw := 0.0
	var tw := 0.0
	for e in l:
		kw = maxf(kw, _larg_m(["touche", e[0]], 40))
		tw = maxf(tw, So.larg(e[1], 18))
	var n := maxi(2, _aides_n) # la largeur ne depend pas du nombre de lignes : la place libre depend d'elle
	if n < l.size():
		l = l.slice(0, n - 1) + [l[-1]]
	var r := Rect2(c.size.x - kw - tw - 34, c.size.y - l.size() * 34 - 8, kw + tw + 34, l.size() * 34 + 8)
	So.pave(ci, r, FOND_LONG)
	for i in l.size():
		var q := r.position + Vector2(7, 7 + i * 34)
		So.touche(ci, q, l[i][0], 28)
		So.ecrit(ci, q + Vector2(kw + 12, 3), l[i][1], 18)
	_note("aides", c, r)

func _d_troupe(c: Control) -> void:
	if not _troupe_l.is_empty(): # vide : en train de disparaitre
		_note("troupe", c, _vignettes(c))

# ------------------------------------------------------------------ messages et discussion
func _ligne(t: String, ic: String, objet := "", _c := "hud") -> Control:
	while _notif.get_child_count() >= 6:
		_oter(_notif)
	var g := 34.0 if objet != "" or ic in ["croix", "coche", "oeil"] else 0.0
	var wm := _cote() - 24 - g
	var l := _plier(t, 19, wm) if objet == "" else PackedStringArray([t])
	var h := 12 + l.size() * 24.0
	var dessin := func(q: Control) -> void:
		var ci := q.get_canvas_item()
		var tx := l if objet == "" else PackedStringArray([So.court(str(q.get_meta("t")), 19, wm)])
		var w := 0.0
		for e in tx:
			w = maxf(w, So.larg(e, 19))
		w += 24 + g
		q.set_meta("w", w)
		var r := Rect2(q.size.x - w, 0, w, h)
		So.pave(ci, r, So.FOND_JEU)
		if objet != "":
			So.image(ci, objet, Rect2(r.position.x + 7, 3, 30, 30))
		elif g > 0:
			So.picto(ci, ic, Rect2(r.position.x + 12, h * .5 - 9, 18, 18), So.DANGER if ic in ["croix", "oeil"] else So.ENCRE)
		for i in tx.size():
			So.ecrit(ci, Vector2(r.position.x + 12 + g, 6 + i * 24), tx[i], 19)
	var x := W.toile(Vector2(_cote(), h), dessin)
	x.set_meta("t", t)
	x.modulate.a = 0
	_notif.add_child(x)
	return x
func _message(de: String, t: String) -> void:
	while _msgs.get_child_count() >= 7:
		_oter(_msgs)
	var l := RichTextLabel.new()
	l.fit_content = true
	l.scroll_active = false
	l.mouse_filter = MOUSE_FILTER_IGNORE
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_override("normal_font", So.police())
	l.add_theme_font_size_override("normal_font_size", 19)
	l.add_theme_color_override("default_color", So.ENCRE)
	l.add_theme_stylebox_override("normal", So.plat(So.FOND_JEU, So.COIN, 0, So.ENCRE, Vector4(12, 5, 12, 5)))
	l.size_flags_horizontal = SIZE_SHRINK_BEGIN
	l.custom_minimum_size.x = minf(_large_disc(), ceilf(So.larg(de + "  ", 19, 600) + So.larg(t, 19)) + 27)
	l.push_font(So.police(600), 19)
	l.add_text(de + "  ")
	l.pop()
	l.add_text(t)
	_msgs.add_child(l)
	Sfx.play("deposer", -4, 1.2)
	var tw := l.create_tween()
	tw.tween_interval(14)
	tw.tween_property(l, "modulate:a", 0.0, 1.5)
	tw.tween_callback(l.queue_free)
func annoncer() -> void: ## le jour et le temps qu'il fait sont deja sous l'heure
	if Game.world:
		var q: Vector3 = Game.player.global_position
		annonce(Game.world.biome_at(q.x, q.z).get("n", ""))
func ouvrir_saisie() -> void:
	super()
	_t5 = 0
