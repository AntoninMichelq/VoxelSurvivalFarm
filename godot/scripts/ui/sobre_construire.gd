extends "res://scripts/ui/fenetre.gd"
## Catalogue de construction : rayons a gauche, pieces au centre, fiche a droite. Le marteau et les plans ont leur rayon.
## Cle d'une case : « f:mur » (une forme, son materiau se choisit en haut), « b:coffre », « p:cabane » (plan), « o:peindre » (outil).
## args : b = piece a montrer, rayon = rayon a ouvrir.
const So := preload("res://scripts/ui/sobre.gd")
const RAYONS := [["structure", "Structure"], ["ouvertures", "Ouvertures"], ["ateliers", "Ateliers"], ["rangement", "Rangement"], ["meubles", "Meubles"], ["eclairage", "Éclairage"], ["decor", "Décor"], ["ferme", "Ferme"], ["defense", "Défense"], ["plans", "Plans"], ["marteau", "Marteau"]]
const MATS := [["bois", "Bois"], ["pierre", "Pierre"], ["brique", "Brique"], ["fer", "Fer"]]
const OUTILS := {
	"marteau": ["Réparer et améliorer", "marteau", "marteau", "Remet à neuf ou renforce la pièce visée. On démolit aussi avec."],
	"deplacer": ["Déplacer", "main", "deplacer", "Prends une pièce et repose-la ailleurs, sans rien payer."],
	"peindre": ["Peindre", "pinceau", "peindre", "Choisis une teinte, puis clique sur les pièces à peindre."],
	"copier": ["Copier", "", "copier", "Reprend la pièce visée, avec son matériau et sa peinture."],
	"reparer_tout": ["Tout réparer autour", "roue", "reparer_tout", "Remet à neuf tout ce qui est abîmé à moins de 12 m."],
	"annuler": ["Annuler la dernière pose", "", "annuler", "Reprend ce que tu viens de poser et te rend tout. Possible pendant une minute."]}
const USAGES := { ## a quoi ca sert ; {champ} reprend la valeur de builds.json
	"sol": "Le plancher. Les murs, les piliers et les meubles se posent dessus.", "mur": "Ferme une pièce et porte l'étage ou le toit.", "mur_bas": "Un mur à mi-hauteur. Rien ne tient dessus.", "pilier": "Soutient un étage ou un toit sans fermer la pièce.", "escalier": "Monte d'un étage.", "garde": "Évite de tomber d'un étage ou d'une terrasse.", "toit": "Met à l'abri. Les pans voisins se rejoignent tout seuls.", "echelle": "Se fixe contre un mur ou sous une trappe.",
	"fenetre": "Laisse entrer la lumière, pas les dinosaures.", "porte": "S'ouvre d'un geste. Un dinosaure doit la casser.", "arche": "Un large passage, toujours ouvert.", "portail": "Deux vantaux, assez large pour une grange.", "trappe": "Un passage dans le plancher. L'échelle se met dessous.",
	"feu_camp": "Cuit la viande et le poisson, éclaire et réchauffe.", "etabli": "Pour fabriquer des outils, un arc ou des tenues. Il en faut un pour bâtir.", "fourneau": "Fond les minerais en lingots, cuit la brique et le verre.", "enclume": "Pour les outils, les armes et les tenues en métal.", "cuisine": "Pour le pain, la soupe et les plats qui donnent des forces.", "radeau": "Se pose sur l'eau. Monte dessus pour ramer.",
	"coffre": "Range {container} piles. Ses matériaux servent à bâtir, jusqu'à 15 m.", "tonneau": "Range {container} piles dans un petit coin.", "etagere": "Range {container} piles, accrochée à un mur.", "armoire": "Range {container} piles : le plus grand des meubles.",
	"lit": "Pour passer la nuit. Tu te réveilles ici si tu meurs.", "table": "Pour un vrai coin repas.", "chaise": "Pour s'asseoir un moment.", "banc": "Pour s'asseoir, dedans ou dehors.", "bibliotheque": "Habille tout un pan de mur.", "tapis": "Habille le sol. On marche dessus.", "cheminee": "Chauffe sur {warm} m, éclaire et cuit comme un feu de camp.",
	"torche_pied": "Éclaire les environs, dedans ou dehors.", "torche_murale": "S'accroche à un mur et éclaire la pièce.", "lanterne": "S'accroche à un mur. Elle éclaire plus loin qu'une torche.", "lustre": "S'accroche sous un étage ou un toit.", "brasero": "Éclaire, réchauffe et éloigne les petits dinosaures sur {scare_petits} m.", "lampe_cristal": "La plus forte des lumières, sans flamme.",
	"panneau": "Écris dessus un nom, une direction ou un avertissement.", "tableau": "S'accroche à un mur.", "banniere": "Une étoffe à accrocher au mur.", "trophee_raptor": "Une tête de raptor à accrocher au mur.", "trophee_trex": "La tête du plus grand des chasseurs. Il faut un grand mur.", "pot_fleurs": "Des fleurs pour l'entrée ou le coin d'une pièce.", "jardiniere": "Un bac de fleurs à poser contre un mur.", "statue_raptor": "Un raptor taillé dans la pierre.",
	"epouvantail": "Tient les dinosaures loin des cultures, sur {scare} m.", "arroseur": "Arrose tout seul les cultures, sur {water} m.", "composteur": "Change les restes en engrais.", "nichoir": "Des dodos s'y installent et pondent.", "comptoir": "Pour vendre tes récoltes et acheter des graines.", "puits": "De l'eau douce pour la gourde et l'arrosoir.", "serre": "Toutes les cultures y poussent, quel que soit le climat.",
	"cloture": "Garde les bêtes au pré. Les panneaux se suivent bout à bout.", "portillon": "Une entrée dans la clôture.", "palissade": "Des troncs serrés, plus hauts qu'un raptor. Ils se suivent bout à bout.", "palissade_porte": "Deux vantaux pour entrer dans l'enceinte.", "pieux": "Blesse les dinosaures qui s'y frottent.", "piege_machoire": "Se referme sur un dinosaure et le retient un moment.", "cloche_alarme": "Sonne quand un dinosaure approche, jusqu'à {alarme} m.", "baliste": "Tire toute seule des flèches sur les dinosaures."}
const FICHIER := "user://construire.cfg"
const X := 1200.0 ## colonne de la fiche
static var rayon := "structure"
static var mat := "bois"
static var choisis := {} ## rayon -> derniere case choisie
static var recents: Array = []
static var _lu := false
static var _vignettes := {} ## plan -> image
var chantier: Node3D
var vise := 0 ## piece devant le joueur a l'ouverture
var vise_loin := 0 ## la meme, vue de plus loin, pour relever un plan
var _cle := ""
var _q := ""
var _trouve := {} ## recherche : forme -> piece dont le nom correspond
var _impose := false ## recherche : le materiau choisi en haut l'emporte
var _tuiles := {}
var _ordre: Array = []
var _postes: Array = []
var _rayons := {}
var _mats := {}
var _teintes: Array = []
var _cases_r: Array = []
var _champ: LineEdit
var _titre: Label
var _defile: ScrollContainer
var _grille: GridContainer
var _papier: Control
var _vue: Maquette
var _vue_de := "?"
var _atelier: Maquette
var _desc: Label
var _mot: Label
var _b1: Button
var _b2: Button
var _b3: Button
var _nom: LineEdit
var _enr: Button
var _efface := false ## on demande confirmation avant d'effacer un plan
var _t := 0.0
var _ecoute := 0.0 ## les reponses du chantier s'affichent dans la fiche
var _reponse := ["", ""]
var _photo := false

# ------------------------------------------------------------------ petite vue 3D, dessinee une fois ; on la tourne en glissant
class Maquette extends TextureRect:
	var sv := SubViewport.new()
	var cam := Camera3D.new()
	var axe := Node3D.new()
	var tour := 0.0
	var _boite := AABB()
	var _n := 0
	func _init() -> void:
		expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		sv.own_world_3d = true
		sv.transparent_bg = true
		sv.msaa_3d = Viewport.MSAA_4X
		sv.render_target_update_mode = SubViewport.UPDATE_DISABLED
		cam.fov = 24
		cam.add_child(Models.contour(1.6))
		var l := DirectionalLight3D.new()
		l.basis = Basis.looking_at(Vector3(-3, -5, 4))
		l.light_energy = 1.3
		var env := WorldEnvironment.new()
		env.environment = Environment.new()
		env.environment.background_mode = Environment.BG_CLEAR_COLOR
		env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.environment.ambient_light_color = Color("#dfe3e6")
		env.environment.ambient_light_energy = .65
		for n in [axe, cam, l, env]:
			sv.add_child(n)
		add_child(sv)
	func _ready() -> void:
		texture = sv.get_texture()
	func montre(n: Node3D) -> void:
		for c in axe.get_children():
			axe.remove_child(c)
			c.queue_free()
		visible = n != null
		if n == null:
			return
		axe.add_child(n)
		_boite = Game.structures.fab._aabb(n, n.transform)
		tour = 0
		cadre()
	func cadre() -> void: ## recule juste assez pour que tout tienne
		sv.size = Vector2i((size * 2).max(Vector2(64, 64)))
		var d := (Basis(Vector3.UP, tour) * Vector3(-.42, .52, -1)).normalized()
		var b := Basis.looking_at(-d)
		var c := _boite.get_center()
		var ty := tan(deg_to_rad(cam.fov * .5)) * .94
		var tx := ty * size.x / maxf(1, size.y)
		var r := .5
		for i in 8:
			var v := b.inverse() * (_boite.get_endpoint(i) - c)
			r = maxf(r, v.z + maxf(absf(v.x) / tx, absf(v.y) / ty))
		cam.transform = Transform3D(b, c + d * r)
		cam.far = r + 200
		_n = 3
	func _process(_dt: float) -> void: ## quelques images de suite : la premiere peut manquer de textures
		if _n > 0:
			_n -= 1
			sv.render_target_update_mode = SubViewport.UPDATE_ONCE
	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
			tour -= e.relative.x * .012
			cadre()

func _regler() -> void:
	nom = "construire"
	titre = "Construire"
	plein_cadre = true

# ------------------------------------------------------------------ memoire : materiau, rayon et pieces recentes
static func _lire() -> void:
	if _lu:
		return
	_lu = true
	var c := ConfigFile.new()
	if c.load(FICHIER) != OK:
		return
	var m = c.get_value("c", "mat", mat)
	mat = m if MATS.any(func(e): return e[0] == m) else "bois"
	var r = c.get_value("c", "rayon", rayon)
	rayon = r if RAYONS.any(func(e): return e[0] == r) else "structure"
	var l = c.get_value("c", "recents", [])
	recents = l.filter(func(b): return Data.builds.has(b)) if l is Array else []
static func _garder() -> void:
	var c := ConfigFile.new()
	c.set_value("c", "mat", mat)
	c.set_value("c", "rayon", rayon)
	c.set_value("c", "recents", recents)
	c.save(FICHIER)
static func _recent(b: String) -> void:
	recents.erase(b)
	recents.push_front(b)
	recents = recents.slice(0, 9)

# ------------------------------------------------------------------ mise en place
func _construire() -> void:
	chantier = Game.structures.chantier
	_lire()
	vise = _visee(chantier.PORTEE_VISEE)
	vise_loin = vise if vise else _visee(24.0)
	_depart()
	_champ = W.champ("", "Chercher", _chercher, 220)
	_champ.text_submitted.connect(func(_x): if _tuiles.has(_cle): _tuiles[_cle].grab_focus())
	_champ.clear_button_enabled = true
	poser(_champ, Rect2(64, 120, 220, 44))
	for i in RAYONS.size():
		var id: String = RAYONS[i][0]
		var b := W.btn("", _rayon.bind(id), "", "Ligne")
		b.toggle_mode = true
		b.draw.connect(_dessine_rayon.bind(b, i))
		_rayons[id] = poser(b, Rect2(64, 180 + i * 50 + (16 if id == "marteau" else 0), 220, 44))
	poser(W.toile(Vector2.ZERO, _traits), Rect2(0, 0, 1600, 900))
	_titre = W.txt("", 24, "encre", true)
	poser(_titre, Rect2(356, 120, 400, 30))
	var x := 1136.0
	for i in range(MATS.size() - 1, -1, -1):
		var m: Array = MATS[i]
		var b := W.btn(m[1], _materiau.bind(m[0]), "", "Ligne")
		b.toggle_mode = true
		var w: float = So.larg(m[1], 19) + 28
		x -= w
		_mats[m[0]] = poser(b, Rect2(x, 114, w, 42))
		x -= 4
	_grille = GridContainer.new()
	for e in ["h_separation", "v_separation"]:
		_grille.add_theme_constant_override(e, 12)
	_defile = ScrollContainer.new()
	_defile.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_defile.follow_focus = true
	_defile.add_child(_grille)
	poser(_defile, Rect2(356, 172, 796, 548))
	for i in 9: # pieces recentes
		var b := _nu(Vector2(64, 64))
		b.draw.connect(_dessine_recent.bind(b, i))
		b.pressed.connect(func(): if i < recents.size(): _aller(recents[i]); _remplir(true))
		b.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed and e.double_click: _agir())
		b.mouse_entered.connect(func(): b.queue_redraw(); if i < recents.size(): bulle(b, [[Data.builds[recents[i]].n, 18, "encre"]]))
		b.mouse_exited.connect(func(): b.queue_redraw(); bulle_non(b))
		_cases_r.append(poser(b, Rect2(356 + i * 70, 772, 64, 64)))
	_nom = W.champ("", "Nom du plan", Callable(), 400)
	_nom.max_length = 32
	_nom.text_submitted.connect(func(_x): _enregistrer())
	poser(_nom, Rect2(356, 788, 400, 48))
	_enr = W.btn("Enregistrer", _enregistrer)
	poser(_enr, Rect2(772, 788, 176, 48))
	_fiche()
	chantier.change.connect(_attend_maj)
	Game.toast.connect(_dit)
	tree_exiting.connect(_garder)
	_remplir(true)
func _fiche() -> void:
	_papier = W.toile(Vector2.ZERO, _dessine_fiche)
	poser(_papier, Rect2(X, 0, 336, 900))
	_vue = Maquette.new()
	poser(_vue, Rect2(X, 104, 336, 200))
	_atelier = Maquette.new()
	poser(_atelier, Rect2(0, 0, 252, 126))
	_atelier.hide()
	_desc = W.para("", 19, "doux")
	_desc.add_theme_constant_override("line_spacing", 1)
	poser(_desc, Rect2(X, 356, 336, 26))
	_mot = W.para("", 18, "doux")
	_mot.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	poser(_mot, Rect2(X, 730, 336, 48))
	for i in chantier.TEINTES.size():
		var b := _nu(Vector2(78, 52))
		b.draw.connect(_dessine_teinte.bind(b, i))
		b.pressed.connect(_teinte.bind(i))
		b.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed and e.double_click: _agir())
		b.mouse_entered.connect(func(): b.queue_redraw(); bulle(b, [[chantier.TEINTES[i][0], 18, "encre"]]))
		b.mouse_exited.connect(func(): b.queue_redraw(); bulle_non(b))
		_teintes.append(poser(b, Rect2(X + (i % 4) * 86, 480 + floori(i / 4.0) * 60, 78, 52)))
	_b1 = W.btn("", _agir, "", "Fort")
	poser(_b1, Rect2(X, 788, 336, 48))
	_b2 = W.btn("", _second.bind(0))
	poser(_b2, Rect2(X, 728, 160, 48))
	_b3 = W.btn("", _second.bind(1))
	poser(_b3, Rect2(X + 176, 728, 160, 48))
## Reprend la ou en etait le chantier : la piece, le plan ou l'outil en main.
func _depart() -> void:
	var b: String = args.get("b", "")
	if _rayon_connu(args.get("rayon", "")):
		rayon = args.rayon
	elif b == "" and chantier.actif:
		match chantier.outil:
			"poser":
				b = chantier.piece
			"plan":
				rayon = "plans"
				choisis.plans = "p:%s" % chantier.plan.get("id", "")
			_:
				rayon = "marteau"
				choisis.marteau = "o:%s" % chantier.outil
	if Data.builds.has(b):
		_aller(b)
func _rayon_connu(r: String) -> bool:
	return RAYONS.any(func(e): return e[0] == r)
func _aller(b: String) -> void: ## rayon, materiau et case d'une piece precise
	var d: Dictionary = Data.builds[b]
	rayon = d.cat
	if d.has("forme"):
		mat = d.mat
	choisis[rayon] = "f:%s" % d.forme if d.has("forme") else "b:%s" % b
	_cle = choisis[rayon]
	if _champ and _q != "":
		_champ.text = ""
		_q = ""
func _visee(d: float) -> int: ## construction devant le joueur
	var a: Node = Game.player.actions
	var h: Dictionary = a.cast(d, false) if a else {}
	return h.id if h.get("kind", "") == "structure" and chantier.infos(h.id) else 0
func _nu(z: Vector2) -> Button: ## bouton sans habit, dessine a la main
	var b := W.btn("", func(): pass)
	for e in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
		b.add_theme_stylebox_override(e, StyleBoxEmpty.new())
	b.custom_minimum_size = z
	for s in [b.focus_entered, b.focus_exited]:
		s.connect(b.queue_redraw)
	return b

# ------------------------------------------------------------------ pieces : ce qu'on sait, ce qu'on a
func _cles(r: String) -> Array:
	if r == "plans":
		return chantier.plans().map(func(p): return "p:%s" % p.id)
	if r == "marteau":
		return OUTILS.keys().map(func(o): return "o:%s" % o)
	var l := []
	for b in Data.builds:
		var d: Dictionary = Data.builds[b]
		if d.cat == r:
			var k := "f:%s" % d.forme if d.has("forme") else "b:%s" % b
			if not k in l:
				l.append(k)
	return l
func _resultats() -> Array:
	_trouve = {}
	if _q == "":
		return _cles(rayon)
	var l := []
	for r in RAYONS:
		if r[0] in ["plans", "marteau"]:
			continue
		for k in _cles(r[0]):
			for b in ([_piece(k)] + Game.structures.fab.par_forme[k.substr(2)].values() if k.begins_with("f:") else [k.substr(2)]):
				if W.sans_accent(Data.builds[b].n).contains(_q):
					if not _impose:
						_trouve[k] = b
					l.append(k)
					break
	return l
func _piece(k: String) -> String: ## piece d'une case, dans le materiau choisi ou le plus proche en dessous
	if k.begins_with("b:"):
		return k.substr(2)
	if not k.begins_with("f:"):
		return ""
	if _trouve.has(k):
		return _trouve[k]
	var f: Dictionary = Game.structures.fab.par_forme[k.substr(2)]
	for i in range(MATS.find_custom(func(e): return e[0] == mat), -1, -1):
		if f.has(MATS[i][0]):
			return f[MATS[i][0]]
	return f.values()[0]
func _court(b: String) -> String: ## « Mur », sans son materiau
	var d: Dictionary = Data.builds[b]
	return d.n.trim_suffix(" en %s" % d.mat) if d.has("mat") else d.n
func _sait(sk: String) -> bool:
	return sk == "" or Game.player.skills.get(sk, 0) > 0
## 0 on peut batir, 1 il manque des materiaux, 2 un poste, 3 une competence
func _etat_de(types: Array, cout: Dictionary) -> int:
	if types.any(func(b): return not _sait(Data.builds[b].sk)):
		return 3
	if types.any(func(b): return Data.builds[b].st != "" and not Data.builds[b].st in _postes):
		return 2
	return 1 if chantier.manque_de(cout) else 0
func _usage(b: String) -> String:
	var d: Dictionary = Data.builds[b]
	var v := {}
	for k in d:
		if d[k] is float or d[k] is int:
			v[k] = W.dec(d[k])
	return USAGES.get(d.get("forme", b), W.usage(d)).format(v)
## Tout ce que la fiche montre pour une case.
func _sujet(k: String) -> Dictionary:
	var o := {"n": "", "d": "", "l": [], "cout": {}, "etat": 0, "sk": "", "types": []}
	var id := k.substr(2)
	match k.left(2):
		"p:":
			var p: Dictionary = chantier.bib.lire(id)
			if p.is_empty():
				return o
			o.n = p.n
			o.d = p.d
			o.cout = p.cout
			o.types = chantier.bib.types(p)
			o.l = [["Taille", "%s × %s m, haut de %s m" % [W.dec(p.taille[0]), W.dec(p.taille[2]), W.dec(p.taille[1])], false], ["Pièces", str(p.l.size()), false]]
			o.perso = p.perso
		"o:":
			var u: Array = OUTILS[id]
			o.n = u[0]
			o.d = u[3]
			_sujet_outil(id, o)
			return o
		_:
			var b := _piece(k)
			o.n = Data.builds[b].n
			o.d = _usage(b)
			o.cout = chantier.cout(b)
			o.types = [b]
			o.l = [["Solidité", str(roundi(Data.builds[b].hp * (1.0 + Game.structures.comp("build")))), false]]
	o.etat = _etat_de(o.types, o.cout)
	var seul: bool = o.types.size() == 1 # une piece montre toujours ce qu'elle demande, un plan seulement ce qui manque
	for b in o.types:
		var sk: String = Data.builds[b].sk
		if sk != "" and (seul or not _sait(sk)):
			o.l.append(["Compétence", Data.skills[sk].n, not _sait(sk)])
			if not _sait(sk):
				o.sk = sk
			break
	for b in o.types:
		var st: String = Data.builds[b].st
		if st != "" and (seul or not st in _postes):
			o.l.append(["Poste", W.POSTES[st], not st in _postes])
			break
	return o
func _sujet_outil(id: String, o: Dictionary) -> void:
	var i: Dictionary = chantier.infos(vise)
	match id:
		"marteau":
			if i:
				o.n = i.n
				o.d = "La pièce devant toi."
				o.l = [["Solidité", "%d / %d" % [ceili(i.hp), roundi(i.max)], i.hp < i.max * .35]]
				if i.reparer:
					o.l.append(["Remettre à neuf", _enumere(i.reparer), not chantier.manque_de(i.reparer).is_empty()])
				if i.ameliorer:
					o.l.append(["Améliorer", MATS.filter(func(m): return m[0] == Data.builds[i.ameliorer.b].mat)[0][1], false])
					o.cout = i.ameliorer.cout
		"deplacer", "copier":
			if i:
				o.l = [["Devant toi", i.n, false]]
		"peindre":
			o.l = [["Teinte", chantier.TEINTES[chantier.teinte][0], false]]
		"reparer_tout":
			var n := 0
			for j in Game.structures.near(Game.player.global_position, 12.0):
				var c: Dictionary = chantier.reparation(j)
				if c:
					n += 1
				for m in c:
					o.cout[m] = o.cout.get(m, 0) + c[m]
			o.l = [["Pièces abîmées", str(n), false]]
			o.nb = n
		"annuler":
			var t := Time.get_ticks_msec() / 1000.0
			o.nb = chantier._piles.filter(func(e): return t - e.t < chantier.DELAI_ANNULER).size()
			o.l = [["Poses à reprendre", str(o.nb), false]]

# ------------------------------------------------------------------ choix
func _rayon(r: String) -> void:
	rayon = r
	if _q != "":
		_champ.text = ""
		_q = ""
	_cle = choisis.get(r, "")
	_remplir()
func _materiau(m: String) -> void:
	mat = m
	_impose = true
	maj()
func _chercher(t: String) -> void:
	_q = W.sans_accent(t.strip_edges())
	_impose = false
	_remplir()
func _choisir(k: String) -> void:
	if k != _cle:
		_efface = false
		_reponse = ["", ""]
	_cle = k
	if _q == "":
		choisis[rayon] = k
	_maj_mats()
	for e in _tuiles.values() + _cases_r:
		e.queue_redraw()
	_maj_fiche()
## Refait les cases du milieu. foyer : le clavier part de la case choisie.
func _remplir(foyer := false) -> void:
	_postes = Game.structures.nearest_station(Game.player.global_position, chantier.PORTEE_POSTE, 40.0)
	W.vider(_grille)
	_tuiles.clear()
	_ordre = _resultats()
	var outils := rayon == "marteau" and _q == ""
	var plans := rayon == "plans" and _q == ""
	_grille.columns = 2 if outils else 3 if plans else 4
	for k in _ordre:
		_tuiles[k] = _tuile(k, Vector2(384, 80) if outils else Vector2(252, 196) if plans else Vector2(186, 192))
	_titre.text = "Recherche" if _q != "" else RAYONS.filter(func(e): return e[0] == rayon)[0][1]
	for b in _cases_r:
		b.visible = not plans and not outils and _cases_r.find(b) < recents.size()
	_defile.size.y = 548 if plans or recents else 664
	_nom.visible = plans
	_enr.visible = plans
	if _tuiles and not _tuiles.has(_cle):
		_cle = choisis.get(rayon, "") if _q == "" else ""
		if not _tuiles.has(_cle):
			_cle = _ordre[0]
	if _tuiles:
		_choisir(_cle)
		for i in _ordre.size(): # vers la gauche, on revient au rayon ouvert
			if i % _grille.columns == 0:
				_tuiles[_ordre[i]].focus_neighbor_left = _tuiles[_ordre[i]].get_path_to(_rayons[rayon])
		_defile.scroll_vertical = 0
		_montre_case.call_deferred(_cle)
		if foyer:
			premier_focus(_tuiles[_cle])
	else:
		_cle = ""
	_maj_mats()
	for r in _rayons:
		_rayons[r].set_pressed_no_signal(r == rayon and _q == "")
		_rayons[r].queue_redraw()
	scene.get_children().map(func(e): e.queue_redraw())
	_maj_fiche()
	if plans:
		_photographier()
func _montre_case(k: String) -> void:
	if _tuiles.has(k) and _defile.is_inside_tree():
		_defile.ensure_control_visible(_tuiles[k])
func _tuile(k: String, z: Vector2) -> Button:
	var b := _nu(z)
	b.draw.connect((_dessine_outil if k.begins_with("o:") else _dessine_plan if k.begins_with("p:") else _dessine_piece).bind(b, k))
	b.pressed.connect(_choisir.bind(k))
	b.focus_entered.connect(_choisir.bind(k))
	b.mouse_entered.connect(b.queue_redraw)
	b.mouse_exited.connect(b.queue_redraw)
	b.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and e.double_click and e.button_index == MOUSE_BUTTON_LEFT or not e is InputEventMouse and e.is_action_pressed("ui_accept"):
			b.accept_event()
			_choisir(k)
			_agir())
	_grille.add_child(b)
	return b
func _teinte(i: int) -> void:
	chantier.teinte = i
	for b in _teintes:
		b.queue_redraw()
	_maj_fiche()

# ------------------------------------------------------------------ actions
func _refus(t := "") -> void:
	Sfx.play("refuser")
	if t != "":
		_reponse = [t, "mal"]
		_maj_fiche()
func _agir() -> void:
	if _cle == "":
		return
	var id := _cle.substr(2)
	if _cle.begins_with("o:"):
		_outil(id)
		return
	var o := _sujet(_cle)
	if o.etat == 3:
		hud.ouvrir("competences", {"id": o.sk})
		return
	if o.etat > 0:
		_refus()
		return
	if _cle.begins_with("p:"):
		chantier.choisir_plan(id)
	else:
		var b := _piece(_cle)
		_recent(b)
		if Data.builds[b].has("mat"):
			mat = Data.builds[b].mat
		chantier.choisir(b)
	fermer()
func _outil(id: String) -> void:
	_ecoute = 2.0
	match id:
		"reparer_tout":
			chantier.reparer_autour()
			return
		"annuler":
			chantier.annuler()
			return
		"copier":
			if vise == 0:
				_refus()
				return
			chantier.copier(vise)
			_recent(chantier.piece)
		"deplacer":
			if vise and not chantier.deplacer(vise):
				return
			if vise == 0:
				chantier.choisir_outil("deplacer")
		_:
			chantier.choisir_outil(id)
	fermer()
func _second(i: int) -> void: ## boutons discrets : reparer et ameliorer la piece devant soi, effacer un plan
	_ecoute = 2.0
	_reponse = ["", ""]
	if _cle.begins_with("p:"):
		if not _efface:
			_efface = true
		else:
			_efface = false
			if i == 0:
				_vignettes.erase(_cle.substr(2))
				chantier.effacer_plan(_cle.substr(2))
				_cle = ""
				_remplir(true)
				return
		_maj_fiche()
		(_b3 if _efface else _b1).grab_focus()
	elif i == 0:
		chantier.reparer(vise)
	else:
		chantier.ameliorer(vise)
func _enregistrer() -> void:
	if vise_loin == 0:
		_refus()
		return
	_ecoute = 1.0
	var id: String = chantier.enregistrer_plan(vise_loin, _nom.text)
	if id == "":
		_refus()
		return
	_vignettes.erase(id)
	_nom.text = ""
	_cle = "p:%s" % id
	_remplir(true)
	_reponse = ["Plan enregistré.", "bien"]
	_maj_fiche()
func _dit(t: String, k: String) -> void:
	if _ecoute > 0 and k in ["mal", "bien", "info"]:
		_reponse = [t, k]
		_attend_maj()
var _sale := false
func _attend_maj() -> void:
	_sale = true

# ------------------------------------------------------------------ mise a jour
func maj() -> void:
	if _papier == null or Game.player == null:
		return
	_postes = Game.structures.nearest_station(Game.player.global_position, chantier.PORTEE_POSTE, 40.0)
	if vise and chantier.infos(vise).is_empty():
		vise = 0
	if vise_loin and chantier.infos(vise_loin).is_empty():
		vise_loin = 0
	if _resultats() != _ordre:
		_remplir()
		return
	for b in _tuiles.values() + _cases_r + _rayons.values():
		b.queue_redraw()
	_maj_mats()
	_maj_fiche()
func _process(dt: float) -> void:
	super(dt)
	_ecoute -= dt
	_t += dt
	if _sale or _t > .6: # les stocks des coffres et les postes bougent aussi sans nous
		_sale = false
		_t = 0
		maj()
func _maj_mats() -> void:
	var formes := _ordre.any(func(k): return k.begins_with("f:"))
	var act: String = Data.builds[_piece(_cle)].get("mat", mat) if _q != "" and _piece(_cle) != "" else mat
	for m in _mats:
		var b: Button = _mats[m]
		b.visible = formes
		b.set_pressed_no_signal(m == act)
		b.add_theme_font_override("font", So.police(600 if m == act else 500))
		var su := _sait(Data.builds["mur_%s" % m].sk)
		b.add_theme_color_override("font_color", Color(So.DOUX, 1.0 if su else .5))
		b.add_theme_color_override("font_focus_color", Color(So.DOUX, 1.0 if su else .5))
func _maj_fiche() -> void:
	if _papier == null:
		return
	_papier.queue_redraw()
	var plein := _cle != ""
	var o := _sujet(_cle) if plein else {"d": "", "etat": 1, "cout": {}, "l": []}
	var outil: String = _cle.substr(2) if _cle.begins_with("o:") else ""
	_desc.text = o.d
	_montre_sujet(outil)
	for b in _teintes:
		b.visible = outil == "peindre"
	_b1.visible = plein and not _efface
	_b1.disabled = false
	_b1.size.x = 336
	_b2.visible = false
	_b3.visible = false
	_b1.theme_type_variation = "Fort"
	var mot := ""
	var mal := false
	if outil:
		match outil:
			"marteau":
				_b1.text = "Prendre le marteau"
				if vise:
					var i: Dictionary = chantier.infos(vise)
					_bouton(_b2, "Réparer", Rect2(X, 728, 160, 48), not i.reparer.is_empty() and chantier.manque_de(i.reparer).is_empty())
					_bouton(_b3, "Améliorer", Rect2(X + 176, 728, 160, 48), not i.ameliorer.is_empty() and _etat_de([i.ameliorer.b], i.ameliorer.cout) == 0)
					if i.ameliorer:
						mot = chantier.permis(i.ameliorer.b)
						mal = mot != ""
			"deplacer":
				_b1.text = "Déplacer cette pièce" if vise else "Choisir une pièce"
			"peindre":
				_b1.text = "Peindre"
			"copier":
				_b1.text = "Copier cette pièce"
				_b1.disabled = vise == 0
				mot = "" if vise else "Mets-toi devant une pièce pour la copier."
			"reparer_tout":
				_b1.text = "Tout réparer"
				_b1.disabled = o.nb == 0
				mot = "" if o.nb else "Tout est en bon état."
			"annuler":
				_b1.text = "Annuler la pose"
				_b1.disabled = o.nb == 0
	elif plein:
		_b1.text = "Construire"
		_b1.disabled = o.etat in [1, 2]
		match o.etat:
			3:
				_b1.text = "Voir dans l'arbre"
				_b1.theme_type_variation = ""
			2:
				mot = "%s." % o.types.map(chantier.permis).filter(func(t): return t != "")[0]
			1:
				var m: Dictionary = chantier.manque_de(o.cout)
				mot = "Il manque %s." % _enumere(m)
			0:
				mot = _assez(o.cout)
		if o.get("perso", false):
			if _efface:
				mot = "Effacer ce plan pour de bon ?"
				mal = false
				_bouton(_b2, "Effacer", Rect2(X, 788, 160, 48))
				_bouton(_b3, "Garder", Rect2(X + 176, 788, 160, 48))
			else:
				_b1.size.x = 208
				_bouton(_b2, "Effacer", Rect2(X + 224, 788, 112, 48))
	if _reponse[0] != "":
		mot = _reponse[0]
		mal = _reponse[1] == "mal"
	if mal and not mot.ends_with("."):
		mot += "."
	_mot.text = mot
	_mot.position.y = 668 if _b2.visible and outil else 730
	_mot.add_theme_color_override("font_color", So.DANGER if mal else So.DOUX)
	_enr.disabled = vise_loin == 0
	_nom.editable = vise_loin != 0
func _bouton(b: Button, t: String, r: Rect2, on := true) -> void:
	b.text = t
	b.position = r.position
	b.custom_minimum_size = r.size
	b.size = r.size
	b.disabled = not on
	b.visible = true
func _enumere(c: Dictionary) -> String: ## « 4 bois et 2 pierres »
	var l: Array = c.keys().map(func(k): return Data.nombre(k, c[k]))
	if l.size() > 3:
		l = l.slice(0, 2) + ["%d autres matériaux" % (l.size() - 2)]
	return l[0] if l.size() == 1 else "%s et %s" % [", ".join(l.slice(0, -1)), l[-1]]
func _assez(c: Dictionary) -> String:
	var n := 9999
	for k in c:
		n = mini(n, floori(chantier.stock(k) / float(c[k])))
	return "Assez pour en faire %s." % ("99 et plus" if n > 99 else str(n)) if n > 1 else "Juste assez pour en faire un seul." if _cle.begins_with("p:") else "Assez pour en faire 1."
func _montre_sujet(outil: String) -> void: ## la vue 3D ne se refait que si son sujet change
	var fab: RefCounted = Game.structures.fab
	var b := _piece(_cle)
	var t := 0
	if outil == "peindre" or outil != "" and vise and not outil in ["reparer_tout", "annuler"]:
		b = Game.structures.structures[vise].b if vise else "mur_bois"
		t = chantier.teinte if outil == "peindre" else int(Game.structures.structures[vise].data.get("t", 0))
	var de := "%s/%d" % [_cle if _cle.begins_with("p:") else b, t]
	if de == _vue_de:
		return
	_vue_de = de
	if _cle.begins_with("p:"):
		var p: Dictionary = chantier.bib.lire(_cle.substr(2))
		_vue.montre(chantier.bib.fantome(p) if p else null)
	elif b != "":
		var n := Node3D.new()
		n.add_child(fab.visuel(b))
		fab.peint(n, {"b": b, "data": {"t": t}})
		_vue.montre(n)
	else:
		_vue.montre(null)
## Vignettes des plans, une par une, gardees d'une ouverture a l'autre.
func _photographier() -> void:
	if _photo or DisplayServer.get_name() == "headless":
		return
	_photo = true
	while true:
		var l := _cles("plans").filter(func(e): return not _vignettes.has(e.substr(2)))
		if l.is_empty():
			break
		var k: String = l[0]
		var id := k.substr(2)
		_vignettes[id] = null
		_atelier.montre(chantier.bib.fantome(chantier.bib.lire(id)))
		_atelier.hide()
		for i in 4:
			await RenderingServer.frame_post_draw
			if not is_inside_tree():
				_vignettes.erase(id)
				return
		var im: Image = _atelier.sv.get_texture().get_image()
		if im:
			_vignettes[id] = ImageTexture.create_from_image(im)
		if _tuiles.has(k):
			_tuiles[k].queue_redraw()
	_atelier.montre(null)
	_photo = false

# ------------------------------------------------------------------ dessins
func _traits(t: Control) -> void:
	var ci := t.get_canvas_item()
	So.trait_v(ci, Vector2(1168, 124), 712)
	So.trait_h(ci, Vector2(64, 686), 220)
	if _q != "":
		So.ecrit(ci, Vector2(370 + So.larg(_titre.text, 24, 600), 124), "%d pièce%s" % [_ordre.size(), "s" if _ordre.size() > 1 else ""] if _ordre else "", 19, So.DOUX)
		if _ordre.is_empty():
			So.ecrit(ci, Vector2(356, 176), "Aucune pièce ne porte ce nom.", 19, So.DOUX)
	if rayon == "plans" and _q == "":
		var i: Dictionary = chantier.infos(vise_loin)
		So.ecrit(ci, Vector2(356, 750), "Garder le bâtiment devant toi comme plan" if i else "Pour garder un bâtiment comme plan, mets-toi devant et rouvre cet écran.", 18, So.DOUX)
	elif recents and (rayon != "marteau" or _q != ""):
		So.ecrit(ci, Vector2(356, 742), "Récentes", 18, So.DOUX)
	var n: int = chantier.coffres(Game.player.global_position).size()
	if n:
		So.ecrit(ci, Vector2(80, 808), "%d coffre%s à portée" % [n, "s" if n > 1 else ""], 18, So.DOUX)
func _dessine_rayon(b: Button, i: int) -> void:
	var ci := b.get_canvas_item()
	var id: String = RAYONS[i][0]
	var on: bool = id == rayon and _q == ""
	So.ecrit(ci, Vector2(16, 9), RAYONS[i][1], 21, So.ENCRE if on else So.DOUX, 0, 600 if on else 500)
	if id == "marteau":
		return
	var l := _cles(id)
	var t := str(l.size())
	if id != "plans":
		var n := 0
		for k in l:
			var f: Array = Game.structures.fab.par_forme[k.substr(2)].values() if k.begins_with("f:") else [k.substr(2)]
			n += 1 if f.any(func(p): return _sait(Data.builds[p].sk)) else 0
		t = "%d sur %d" % [n, l.size()]
	So.ecrit(ci, Vector2(206, 11), t, 18, So.DOUX, 2)
func _fond_case(b: Button, on: bool) -> void:
	So.pave(b.get_canvas_item(), Rect2(Vector2.ZERO, b.size), So.CHOISI if b.is_hovered() else So.CASE, So.COIN, 2 if on else 0)
static func _lignes(t: String, z: float, w: float) -> Array: ## une ou deux lignes
	if So.larg(t, z, 600) <= w or not " " in t:
		return [So.court(t, z, w, 600)]
	var m := t.split(" ")
	var a := m[0]
	var i := 1
	while i < m.size() and So.larg("%s %s" % [a, m[i]], z, 600) <= w:
		a += " " + m[i]
		i += 1
	return [a, So.court(" ".join(m.slice(i)), z, w, 600)]
func _dessine_piece(b: Button, k: String) -> void:
	var ci := b.get_canvas_item()
	var p := _piece(k)
	var o := {"cout": chantier.cout(p), "etat": _etat_de([p], chantier.cout(p))}
	_fond_case(b, k == _cle)
	var l := _lignes(_court(p) if _q == "" else Data.builds[p].n, 19, b.size.x - 24)
	var z := 108.0 if l.size() == 1 else 92.0
	So.image(ci, p, Rect2((b.size.x - z) * .5, 12, z, z), .35 if o.etat == 3 else 1.0)
	var y := 130.0 if l.size() == 1 else 108.0
	for e in l:
		So.ecrit(ci, Vector2(14, y), e, 19, So.DOUX if o.etat == 3 else So.ENCRE, 0, 600)
		y += 22
	if o.etat == 3:
		var lv := int(Data.skills[Data.builds[p].sk].lv)
		So.ecrit(ci, Vector2(14, 157), "Niveau %d" % lv if Game.player.level < lv else "À débloquer", 17, So.DOUX)
		return
	var serre: bool = o.cout.size() > 3
	var x := 9.0 if serre else 11.0
	var q := 22.0 if serre else 26.0
	for m in o.cout:
		var a: bool = chantier.stock(m) >= o.cout[m]
		So.image(ci, m, Rect2(x, 167 - q * .5, q, q))
		x += q + (0.0 if serre else 2.0)
		x += So.ecrit(ci, Vector2(x, 157), str(o.cout[m]), 17, So.ENCRE if a else So.DANGER, 0, 600) + (4 if serre else 12)
func _dessine_plan(b: Button, k: String) -> void:
	var ci := b.get_canvas_item()
	var p: Dictionary = chantier.bib.lire(k.substr(2))
	if p.is_empty():
		return
	_fond_case(b, k == _cle)
	var e := _etat_de(chantier.bib.types(p), p.cout)
	if _vignettes.get(p.id):
		var h := b.size.x * .5
		Peau.image(ci, _vignettes[p.id], Rect2(6, 6, b.size.x - 12, h - 6), Color(1, 1, 1, .4 if e == 3 else 1.0))
	So.ecrit(ci, Vector2(14, 134), So.court(p.n, 19, b.size.x - 28, 600), 19, So.DOUX if e == 3 else So.ENCRE, 0, 600)
	So.ecrit(ci, Vector2(14, 161), "%d pièces" % p.l.size(), 17, So.DOUX)
	if p.perso:
		So.ecrit(ci, Vector2(b.size.x - 14, 161), "À toi", 17, So.DOUX, 2)
func _dessine_outil(b: Button, k: String) -> void:
	var ci := b.get_canvas_item()
	var u: Array = OUTILS[k.substr(2)]
	So.pave(ci, Rect2(0, 8, 64, 64), So.CHOISI if b.is_hovered() else So.CASE, So.COIN, 2 if k == _cle else 0)
	_signe(ci, k.substr(2), Rect2(16, 24, 32, 32))
	So.ecrit(ci, Vector2(78, 16), u[0], 20, So.ENCRE, 0, 600)
	So.ecrit(ci, Vector2(78, 42), "Touche %s" % Settings.key_name(u[2]), 17, So.DOUX)
func _signe(ci: RID, id: String, r: Rect2) -> void: ## pictogramme d'un outil ; deux d'entre eux n'existent pas en image
	var u := r.size.x / 32.0
	match id:
		"copier":
			So.pave(ci, Rect2(r.position + Vector2(10, 3) * u, Vector2(19, 19) * u), Color(0, 0, 0, 0), roundi(3 * u), roundi(2.6 * u))
			So.pave(ci, Rect2(r.position + Vector2(3, 10) * u, Vector2(19, 19) * u), So.ENCRE, roundi(3 * u))
		"annuler":
			var p := PackedVector2Array([Vector2(8, 11)])
			for i in 13:
				p.append(Vector2(19, 18.5) + Vector2.from_angle(lerpf(-PI / 2, PI / 2, i / 12.0)) * 7.5)
			p.append(Vector2(9, 26))
			for i in p.size():
				p[i] = r.position + p[i] * u
			Peau.tracer(ci, p, So.ENCRE, 3.2 * u, false)
			var f := PackedVector2Array([Vector2(2, 11), Vector2(12, 3), Vector2(12, 19)])
			for i in 3:
				f[i] = r.position + f[i] * u
			Peau.remplir(ci, f, So.ENCRE)
		_:
			So.picto(ci, OUTILS[id][1], r)
func _dessine_recent(b: Button, i: int) -> void:
	if i >= recents.size():
		return
	var p: String = recents[i]
	So.case_(b.get_canvas_item(), Rect2(Vector2.ZERO, b.size), {"id": p, "n": 1}, 1 if b.is_hovered() or p == _piece(_cle) else 0)
	if b.has_focus():
		So.boite(b.get_canvas_item(), Rect2(Vector2.ZERO, b.size), "focus", 0)
func _dessine_teinte(b: Button, i: int) -> void:
	var ci := b.get_canvas_item()
	var r := Rect2(Vector2.ZERO, b.size)
	So.pave(ci, r, Color(chantier.TEINTES[i][1]) if i else So.CASE, So.COIN, 1, So.TRAIT)
	if i == 0:
		So.ecrit(ci, Vector2(r.size.x * .5, 15), chantier.TEINTES[0][0], 17, So.ENCRE, 1)
	if i == chantier.teinte or b.has_focus() or b.is_hovered():
		So.pave(ci, r.grow(4 if i == chantier.teinte else 3), Color(0, 0, 0, 0), So.COIN + 3, 2, So.ENCRE if i == chantier.teinte else Color(So.ENCRE, .4))
func _dessine_fiche(t: Control) -> void:
	if _cle == "":
		return
	var ci := t.get_canvas_item()
	var o := _sujet(_cle)
	if not _vue.visible and _cle.begins_with("o:"):
		_signe(ci, _cle.substr(2), Rect2(0, 144, 112, 112))
	var z := 28.0
	while So.larg(o.n, z, 600) > 336 and z > 21:
		z -= 1
	So.ecrit(ci, Vector2(0, 314), So.court(o.n, z, 336, 600), z, So.ENCRE, 0, 600)
	var y := 356.0 + ceilf(So.police().get_multiline_string_size(o.d, HORIZONTAL_ALIGNMENT_LEFT, 336, 19).y) + 20
	for e in o.l:
		var w: float = So.larg(e[0], 19)
		So.ecrit(ci, Vector2(0, y), e[0], 19, So.DOUX)
		So.ecrit(ci, Vector2(336, y), So.court(e[1], 19, 326 - w, 600), 19, So.DANGER if e[2] else So.ENCRE, 2, 600)
		Peau.rect(ci, Rect2(0, y + 30, 336, maxf(1, 1 / (_red * get_window().content_scale_factor))), So.TRAIT) # un pixel plein, meme sur un petit ecran
		y += 38
	if _cle == "o:peindre":
		return
	y += 8
	var bas := 664.0 if _cle.begins_with("o:") else 728.0
	var c: Array = o.cout.keys()
	c.sort_custom(func(a, b): return (chantier.stock(a) < o.cout[a]) and not (chantier.stock(b) < o.cout[b])) # ce qui manque d'abord
	if not _cle.begins_with("p:") and y + c.size() * 48 <= bas + 14:
		for m in c:
			_ligne_cout(ci, Vector2(0, y), m, int(o.cout[m]))
			y += 48
		return
	var place := maxi(2, floori((bas - y) / 46.0) * 2) # deux colonnes ; le reste se compte
	for i in mini(c.size(), place):
		var q := Vector2((i % 2) * 172, y + floori(i / 2.0) * 46)
		if i == place - 1 and c.size() > place:
			So.ecrit(ci, q + Vector2(0, 10), "et %d autres" % (c.size() - i), 18, So.DOUX)
			break
		var m: String = c[i]
		var n: int = chantier.stock(m)
		So.image(ci, m, Rect2(q + Vector2(-2, 1), Vector2(38, 38)))
		So.ecrit(ci, q + Vector2(44, -1), So.court(Data.item_name(m), 17, 120), 17, So.DOUX)
		So.ecrit(ci, q + Vector2(44, 19), "%s / %d" % [W.nb(n), int(o.cout[m])], 18, So.ENCRE if n >= o.cout[m] else So.DANGER, 0, 600)
func _ligne_cout(ci: RID, p: Vector2, m: String, n: int) -> void:
	var sac: int = Game.structures.have(m)
	var tout: int = chantier.stock(m)
	So.image(ci, m, Rect2(p + Vector2(-2, 0), Vector2(42, 42)))
	So.ecrit(ci, p + Vector2(52, 0), Data.item_name(m), 19, So.ENCRE, 0, 600)
	So.ecrit(ci, p + Vector2(52, 22), "Sac %s" % W.nb(sac) + (", coffres %s" % W.nb(tout - sac) if tout > sac else ""), 17, So.DOUX)
	So.ecrit(ci, p + Vector2(336, 9), str(n), 22, So.ENCRE if tout >= n else So.DANGER, 2, 600)
