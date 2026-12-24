extends "res://scripts/ui/fenetre.gd"
## Objectifs, statistiques et bestiaire de l'habillage Sobre.
const So := preload("res://scripts/ui/sobre.gd")
const B := preload("res://scripts/ui/betes.gd")
const Habits := preload("res://scripts/ui/sobre_competences.gd") ## retour a la ligne et objets a info-bulle
const Objet := Habits.Objet
const PAGES := {"objectifs": "Objectifs", "bestiaire": "Bestiaire"}
const FX := 1200.0
const FL := 336.0
const GX := 356.0
const GL := 780.0
## image d'un objectif sans objet precis
const IMAGES := {"till": "houe_pierre", "plant": "graine_ble", "harvest": "ble", "sell": "comptoir", "kill:tier3": "@allosaure", "kill:alpha": "coeur_alpha", "skill": "arbre", "biomes": "carte", "tame": "baies", "ride": "selle", "pack": "sifflet"}
const MILIEUX := {"Tout": [], "Terre": ["dino", "mini", "elevage"], "Air": ["vol", "oiseau"], "Eau": ["mer", "poisson"]}
const CLIMATS := {"tempere": "tempéré", "chaud": "chaud", "humide": "humide", "sec": "sec", "froid": "froid", "mer": "mer", "volcan": "volcan", "cristal": "cristal", "tout": "partout"}
## Ce qu'il faut savoir avant de l'approcher ; les trois premiers qui conviennent sont ecrits.
const MOEURS := [["passive", "Fuit dès qu'on l'approche."], ["embuscade:herbe", "Se tapit dans les hautes herbes."], ["embuscade:eau", "Attend sous l'eau."], ["perche", "Se jette du haut des arbres."], ["meute", "Chasse en meute et t'encercle."], ["troupeau", "Charge avec tout son troupeau."], ["souffle:givre", "Crache du givre."], ["souffle:braise", "Crache des braises."], ["spit", "Crache de loin."], ["decharge", "Envoie des décharges."], ["venin", "Son venin fait effet longtemps."], ["grippe", "Saisit sa proie et la secoue."], ["effroi", "Son rugissement te ralentit."], ["renfort", "Appelle les siens à l'aide."], ["projette", "Ses coups envoient en l'air."], ["charge", "Charge tout droit."], ["stomp", "Fait trembler le sol en piétinant."], ["tailhit", "Balaie de la queue."], ["leap", "Bondit de loin."], ["saigne", "Ses attaques font saigner."], ["plane", "Plane d'arbre en arbre."], ["derive", "Dérive avec le courant."]]
static var page := "objectifs"
static var choisi := ""
static var _milieu := "Tout"
static var _volet := "nature" ## cote de la fiche : nature ou dressage
var _volets := {}
var _rangs := {} ## page -> bouton
var _pages := {} ## page -> Control
var _b_cases := {} ## espece -> Case
var _grille: GridContainer
var _defil: ScrollContainer
var _fiche: Control
var _butin: Control
var _portrait: Control ## a part : la silhouette a sa propre matiere
var _filtres := {}
var _champ: LineEdit
var _rien: Label
var _faits: VBoxContainer
var _faits_n := -1
var _cadre_faits: Control
var _ordre: Array = []
var _lu_a := -1
var _a_lire: Array = [] ## images pas encore lues, quelques-unes par image affichee
static var _silh: ShaderMaterial
static var _tex := {}

## Une espece : son image, ou sa silhouette tant qu'elle n'a pas ete prise.
class Case extends Control:
	var ecran: Control
	var id := ""
	var img: Control
	var _s := false
	func _ready() -> void:
		focus_mode = FOCUS_ALL
		mouse_default_cursor_shape = CURSOR_POINTING_HAND
		img = W.toile(size - Vector2(8, 8), func(t: Control): if ecran._tex.has(id): ecran.portrait(t.get_canvas_item(), id, Rect2(Vector2.ZERO, t.size)))
		img.position = Vector2(4, 4)
		img.size = custom_minimum_size - Vector2(8, 8)
		add_child(img)
		mouse_entered.connect(func(): _s = true; queue_redraw())
		mouse_exited.connect(func(): _s = false; queue_redraw())
		focus_entered.connect(func(): ecran.choisir(id))
	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		So.pave(get_canvas_item(), r, So.CHOISI if _s else So.CASE, So.COIN, 2 if ecran.choisi == id else 0)
	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			if ecran.choisi != id:
				Sfx.play("clic", -6)
			grab_focus(true)
			ecran.choisir(id)
			accept_event()

func _regler() -> void:
	nom = "journal"
	titre = "Objectifs"
	plein_cadre = true
func _construire() -> void:
	scene.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if _silh == null:
		_silh = ShaderMaterial.new()
		_silh.shader = preload("res://scripts/ui/sobre_icone.gdshader")
		_silh.set_shader_parameter("silhouette", true)
	var i := 0
	for k in PAGES:
		var l := Button.new()
		l.theme_type_variation = "Ligne"
		l.toggle_mode = true
		l.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		l.draw.connect(_dessine_rang.bind(l, k))
		l.focus_entered.connect(_montrer.bind(k))
		l.pressed.connect(func(): Sfx.play("clic", -6); _montrer(k))
		_rangs[k] = poser(l, Rect2(64, 128 + i * 56, 220, 48))
		var p := Control.new()
		p.mouse_filter = MOUSE_FILTER_IGNORE
		_pages[k] = poser(p, Rect2(0, 0, 1600, 900))
		i += 1
	_ranger()
	_page_objectifs(_pages.objectifs)
	_page_bestiaire(_pages.bestiaire)
	if Data.creatures.has(args.get("id", "")):
		choisi = args.id
		page = "bestiaire"
	page = args.get("page", page)
	if not Data.creatures.has(choisi):
		choisi = _ordre[0]
		for id in _ordre:
			if connu(id):
				choisi = id
				break
	var p0 := page
	page = ""
	_montrer(p0)
	_rangs[p0].grab_focus.call_deferred(true)
	_voir.call_deferred()
func _voir() -> void: ## la grille ne connait sa place qu'apres la mise en page
	await get_tree().process_frame
	if is_instance_valid(_defil) and _b_cases.has(choisi):
		_defil.ensure_control_visible(_b_cases[choisi])
func _montrer(k: String) -> void:
	for x in _rangs:
		_rangs[x].set_pressed_no_signal(x == k)
		_rangs[x].queue_redraw()
		_pages[x].visible = x == k
	if page == k:
		return
	page = k
	_pages[k].modulate.a = 0
	create_tween().tween_property(_pages[k], "modulate:a", 1.0, .14)
	if k == "bestiaire":
		choisir(choisi)
func maj() -> void:
	if Game.player == null or _pages.is_empty():
		return
	for k in _rangs:
		_rangs[k].queue_redraw()
	for c in _pages.objectifs.get_children():
		c.queue_redraw()
	_maj_faits()
	_maj_cases()
	choisir(choisi)
func _dessine_rang(l: Button, k: String) -> void:
	var ci := l.get_canvas_item()
	var ici := k == page
	So.ecrit(ci, Vector2(16, 12), PAGES[k], 21, So.ENCRE if ici or l.is_hovered() else So.DOUX, 0, 600 if ici else 500)
	var n := [mini(Game.player.quests_done, Data.quests.size()), Data.quests.size()] if k == "objectifs" else [_ordre.filter(connu).size(), _ordre.size()]
	So.ecrit(ci, Vector2(208, 13), "%d sur %d" % n, 18, So.DOUX, 2)
static func _portrait_tex(id: String) -> Texture2D: ## gardee : le dessin direct ne retient pas la texture
	if not _tex.has(id):
		var p := "res://icons/creatures/%s.png" % id
		_tex[id] = load(p) if ResourceLoader.exists(p) else null
	return _tex[id]
func portrait(ci: RID, id: String, r: Rect2) -> void:
	Peau.image(ci, _portrait_tex(id), r)

# ------------------------------------------------------------------ objectifs et statistiques
func _page_objectifs(p: Control) -> void:
	_mettre(p, W.toile(Vector2(GL, 260), _dessine_actuel), Rect2(GX, 120, GL, 230))
	_mettre(p, W.toile(Vector2(GL, 260), _dessine_suite), Rect2(GX, 364, GL, 260))
	_faits = W.vb(0)
	var d := W.defile(_faits)
	_cadre_faits = _mettre(p, d, Rect2(GX - 4, 640, GL + 12, 196))
	_mettre(p, W.toile(Vector2(FL, 712), _dessine_stats), Rect2(FX, 0, FL, 900))
static func _mettre(p: Control, c: Control, r: Rect2) -> Control:
	p.add_child(c)
	c.position = r.position
	c.custom_minimum_size = r.size
	c.size = r.size
	return c
func _image_objectif(ci: RID, q: Dictionary, r: Rect2, a := 1.0) -> void:
	var id: String = q.id if q.id != "" and IMAGES.get("%s:%s" % [q.t, q.id], "") == "" else IMAGES.get("%s:%s" % [q.t, q.id], IMAGES.get(q.t, ""))
	if Data.creatures.has(id.trim_prefix("@")):
		Peau.image(ci, _portrait_tex(id.trim_prefix("@")), r, Color(1, 1, 1, a))
	elif id in ["arbre", "carte"]:
		So.picto(ci, id, r.grow(-r.size.x * .18), Color(So.ENCRE, a))
	else:
		So.image(ci, id, r, a)
static func _gain(q: Dictionary) -> String:
	return "%s d'expérience" % W.nb(int(q.xp)) + (" et %s pièces" % W.nb(int(q.gold)) if q.gold > 0 else "")
func _dessine_actuel(t: Control) -> void:
	var ci := t.get_canvas_item()
	var k: int = Game.player.quests_done
	So.ecrit(ci, Vector2.ZERO, "En cours", 24, So.ENCRE, 0, 600)
	if k >= Data.quests.size():
		So.ecrit(ci, Vector2(0, 60), "Tous les objectifs sont atteints.", 28, So.ENCRE, 0, 600)
		So.ecrit(ci, Vector2(0, 104), "Ce monde est à toi.", 20, So.DOUX)
		return
	var q: Dictionary = Data.quests[k]
	var n: int = Game.player.quest_progress()
	_image_objectif(ci, q, Rect2(-4, 48, 128, 128))
	var l: Array = Habits._habiller(q.txt, 28, GL - 150, 600)
	var y := 62.0 if l.size() == 1 else 46.0
	for e in l:
		So.ecrit(ci, Vector2(148, y), e, 28, So.ENCRE, 0, 600)
		y += 34
	So.ecrit(ci, Vector2(148, y + 6), "Récompense : " + _gain(q), 19, So.DOUX)
	So.jauge(ci, Rect2(148, y + 52, GL - 148 - 110, 6), n / float(q.n))
	So.ecrit(ci, Vector2(GL, y + 43), "%s sur %s" % [W.nb(n), W.nb(int(q.n))], 19, So.ENCRE, 2, 600)
func _dessine_suite(t: Control) -> void:
	var ci := t.get_canvas_item()
	var k: int = Game.player.quests_done + 1
	var tot: int = Data.quests.size()
	if k > tot:
		return
	So.trait_h(ci, Vector2.ZERO, GL)
	if k == tot:
		So.ecrit(ci, Vector2(0, 20), "C'est le dernier objectif.", 20, So.DOUX)
		return
	So.ecrit(ci, Vector2(0, 20), "Ensuite", 24, So.ENCRE, 0, 600)
	if tot - k > 3:
		So.ecrit(ci, Vector2(GL, 24), "et %d autres" % (tot - k - 3) if tot - k > 4 else "et un autre", 19, So.DOUX, 2)
	for i in mini(3, tot - k):
		var q: Dictionary = Data.quests[k + i]
		var y := 64.0 + i * 60
		_image_objectif(ci, q, Rect2(-2, y + 2, 48, 48))
		So.ecrit(ci, Vector2(66, y + 14), q.txt, 20)
		So.ecrit(ci, Vector2(GL, y + 16), "%s xp" % W.nb(int(q.xp)), 18, So.DOUX, 2)
func _maj_faits() -> void: ## du plus recent au plus ancien
	var n := mini(Game.player.quests_done, Data.quests.size())
	if n == _faits_n:
		return
	_faits_n = n
	W.vider(_faits)
	var suite := Data.quests.size() - n - 1 # les objectifs atteints remontent quand il en reste peu
	var y := 640.0 if suite > 2 else 364.0 if suite < 0 else 430.0 if suite == 0 else 460.0 + suite * 60
	_cadre_faits.custom_minimum_size.y = 836 - y
	_cadre_faits.position.y = y
	_cadre_faits.size.y = 836 - y
	if n == 0:
		return
	_faits.add_child(W.toile(Vector2(10, 52), func(t: Control): So.trait_h(t.get_canvas_item(), Vector2.ZERO, GL); So.ecrit(t.get_canvas_item(), Vector2(0, 14), "Atteints", 24, So.ENCRE, 0, 600)))
	for i in n:
		var q: Dictionary = Data.quests[n - 1 - i]
		_faits.add_child(W.toile(Vector2(10, 34), func(t: Control): So.picto(t.get_canvas_item(), "coche", Rect2(2, 7, 18, 18), So.DOUX); So.ecrit(t.get_canvas_item(), Vector2(34, 5), q.txt, 19, So.DOUX)))
func _dessine_stats(t: Control) -> void:
	var ci := t.get_canvas_item()
	var s: Dictionary = Game.player.stats
	So.trait_v(ci, Vector2(-32, 124), 712)
	So.ecrit(ci, Vector2(0, 120), "Statistiques", 24, So.ENCRE, 0, 600)
	var l := [["Temps de jeu", W.duree(s.temps)], ["Jour", str(Game.day)], ["Distance parcourue", "%s km" % W.dec(s.distance / 1000.0)], ["À la nage", "%s m" % W.nb(int(s.nage))], ["Créatures abattues", W.nb(s.kills)], ["Alphas vaincus", str(s.alphas)], ["Plus belle proie", s.record_kill if s.record_kill != "" else "aucune"], ["Récoltes", W.nb(s.recoltes)], ["Objets fabriqués", W.nb(s.fabriques)], ["Poissons pêchés", W.nb(s.poissons)], ["Plus gros poisson", "%s, %s kg" % [s.record_poisson_nom, W.dec(s.record_poisson)] if s.record_poisson > 0 else "aucun"], ["Pièces gagnées", W.nb(s.or_gagne)], ["Morts", str(s.morts)]]
	var y := 172.0
	for e in l:
		_ligne(ci, y, e[0], e[1])
		y += 44
static func _ligne(ci: RID, y: float, a: String, b: String, manque := false) -> void: ## rangee d'un tableau, comme dans l'arbre
	var w := So.ecrit(ci, Vector2(0, y), a, 19, So.DOUX)
	So.ecrit(ci, Vector2(FL, y), So.court(b, 19, FL - w - 12, 600), 19, So.DANGER if manque else So.ENCRE, 2, 600)
	So.trait_h(ci, Vector2(0, y + 33), FL)

# ------------------------------------------------------------------ bestiaire
static func _compte(quoi: String, id: String) -> int:
	return int(Game.player.progress.counts.get("%s:%s" % [quoi, id], 0))
static func pris(id: String) -> int: ## abattus et peches ; les parties d'avant ne gardaient que le plus gros poisson
	return _compte("kill", id) + maxi(_compte("fish", id), 1 if Game.player.stats.record_poisson_nom == Data.creatures[id].n else 0)
static func connu(id: String) -> bool: return pris(id) > 0 or _compte("tame", id) > 0
func _ranger() -> void: ## toujours le meme ordre, pour que chaque silhouette garde sa place
	var fam := ["dino", "elevage", "mini", "vol", "oiseau", "mer", "poisson"]
	_ordre = Data.creatures.keys()
	_ordre.sort_custom(func(a, b):
		var x: Dictionary = Data.creatures[a]
		var y: Dictionary = Data.creatures[b]
		if x.cat != y.cat:
			return fam.find(x.cat) < fam.find(y.cat)
		if x.tier != y.tier:
			return x.tier < y.tier
		return W.sans_accent(x.n) < W.sans_accent(y.n))
func _page_bestiaire(p: Control) -> void:
	var x := GX
	for k in MILIEUX:
		var b := Button.new()
		b.theme_type_variation = "Ligne"
		b.text = k
		b.toggle_mode = true
		b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		b.pressed.connect(func(): Sfx.play("clic", -6); _milieu = k; _filtrer())
		var w := So.larg(k, 19) + 30
		_filtres[k] = _mettre(p, b, Rect2(x, 120, w, 42))
		x += w + 6
	_champ = W.champ("", "Chercher", func(_t): _filtrer(), 240)
	_mettre(p, _champ, Rect2(GX + GL - 26 - 240, 120, 240, 42))
	_grille = GridContainer.new()
	_grille.columns = 10
	for e in ["h_separation", "v_separation"]:
		_grille.add_theme_constant_override(e, 6)
	for id in _ordre:
		var c := Case.new()
		c.ecran = self
		c.id = id
		c.custom_minimum_size = Vector2(70, 70)
		_grille.add_child(c)
		_b_cases[id] = c
	_a_lire = _ordre.filter(func(id): return not _tex.has(id))
	_defil = W.defile(_grille)
	_lu_a = -1
	_mettre(p, _defil, Rect2(GX - 4, 176, GL + 4, 660))
	_rien = W.txt("Aucune espèce de ce nom parmi tes prises.", 19, "doux")
	_mettre(p, _rien, Rect2(GX, 190, GL, 30))
	_fiche = _mettre(p, W.toile(Vector2(FL, 900), _dessine_fiche), Rect2(FX, 0, FL, 900))
	_portrait = _mettre(p, W.toile(Vector2(136, 136), func(t: Control): portrait(t.get_canvas_item(), choisi, Rect2(Vector2.ZERO, t.size))), Rect2(FX - 8, 124, 136, 136))
	for e in [["nature", "Nature"], ["dressage", "Apprivoiser"]]:
		var b := Button.new()
		b.theme_type_variation = "Ligne"
		b.text = e[1]
		b.toggle_mode = true
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		b.pressed.connect(func(): Sfx.play("clic", -6); _volet = e[0]; choisir(choisi))
		_volets[e[0]] = _mettre(p, b, Rect2(FX + 176, 148 + _volets.size() * 48, 160, 42))
	_butin = Control.new()
	_butin.mouse_filter = MOUSE_FILTER_IGNORE
	_mettre(p, _butin, Rect2(FX, 0, FL, 10))
	_filtrer()
func _filtrer() -> void: ## chercher un nom ne revele pas les especes inconnues
	var t := W.sans_accent(_champ.text.strip_edges())
	for k in _filtres:
		_filtres[k].set_pressed_no_signal(k == _milieu)
	var n := 0
	for id in _ordre:
		var c: Dictionary = Data.creatures[id]
		_b_cases[id].visible = (_milieu == "Tout" or c.cat in MILIEUX[_milieu]) and (t == "" or (connu(id) and t in W.sans_accent(c.n)))
		n += int(_b_cases[id].visible)
	_rien.visible = n == 0
	_defil.scroll_vertical = 0
func _process(dt: float) -> void:
	super(dt)
	if _a_lire.is_empty() or page != "bestiaire":
		return
	if _lu_a != _defil.scroll_vertical: # ce qui est a l'ecran d'abord
		_lu_a = _defil.scroll_vertical
		var m := _lu_a + _defil.size.y * .5
		_a_lire.sort_custom(func(a, b): return absf(_b_cases[a].position.y - m) > absf(_b_cases[b].position.y - m))
	var t0 := Time.get_ticks_usec()
	while _a_lire and Time.get_ticks_usec() - t0 < 6000:
		var id: String = _a_lire.pop_back()
		_portrait_tex(id)
		if _b_cases[id].img:
			_b_cases[id].img.queue_redraw()
func _maj_cases() -> void:
	for id in _b_cases:
		var c: Control = _b_cases[id]
		if c.img:
			c.img.material = null if connu(id) else _silh
		c.queue_redraw()
func choisir(id: String) -> void:
	var avant := choisi
	choisi = id
	for k in [avant, id]:
		if _b_cases.has(k):
			_b_cases[k].queue_redraw()
	if _fiche == null or page != "bestiaire":
		return
	_portrait.material = null if connu(id) else _silh
	_portrait.queue_redraw()
	_fiche.queue_redraw()
	W.vider(_butin)
	for k in _volets:
		_volets[k].set_pressed_no_signal(k == _volet)
	if _volet == "dressage":
		_poser_aliments()
		return
	if not connu(id):
		return
	var l: Dictionary = Data.creatures[id].loot
	var i := 0
	for o in l:
		var c: Control = Objet.new()
		c.fen = self
		c.id = o
		c.en_plus = [["De %d à %d par prise" % [int(l[o][0]), int(l[o][1])] if l[o][0] != l[o][1] else "%d par prise" % int(l[o][0]), 17, "encre"]]
		c.position = Vector2(i % 7 * 49 - 2, _y_butin() + 32)
		c.size = Vector2(44, 44)
		_butin.add_child(c)
		i += 1
func _y_aliments() -> float:
	return 284 + _nom(choisi).size() * 35.2 + 18 + Habits._habiller(B.approche(choisi), 20, FL).size() * 28 + 16
func _poser_aliments() -> void:
	var i := 0
	for o in B.aliments(choisi):
		var c: Control = Objet.new()
		c.fen = self
		c.id = o
		c.en_plus = [["Son préféré, compte double" if i == 0 else "Compte quatre fois" if Data.items[o].has("ration") else "", 17, "encre"], ["Dans le sac : %s" % W.nb(B.compte(o)), 17, "doux"]].filter(func(e): return e[0] != "")
		c.position = Vector2(i * 53 - 2, _y_aliments() + 28)
		c.size = Vector2(48, 48)
		_butin.add_child(c)
		if i == 0:
			var h := W.toile(Vector2(16, 16), func(t: Control): So.picto(t.get_canvas_item(), "vie", Rect2(0, 0, 16, 16)))
			h.position = c.position + Vector2(36, -2)
			_butin.add_child(h)
		i += 1
func _moeurs(id: String) -> String:
	var c: Dictionary = Data.creatures[id]
	if not connu(id):
		return ("Pêche-la, abats-la" if c.k == "fish" and c.loot.has("poisson_cru") else "Abats-la") + " ou apprivoise-la pour remplir sa fiche."
	var l := []
	if c.has("regime"):
		l.append({"carni": "Carnivore.", "herbi": "Herbivore."}.get(c.regime, ""))
	for m in MOEURS:
		var k: PackedStringArray = m[0].split(":")
		if l.size() < 3 and c.has(k[0]) and (str(c[k[0]]) == k[1] if k.size() > 1 else bool(c[k[0]])):
			l.append(m[1])
	if c.get("heure", "") == "nuit" and l.size() < 4:
		l.append("Sort la nuit.")
	return " ".join(l)
func _tableau(id: String) -> Array:
	var c: Dictionary = Data.creatures[id]
	var l := []
	if connu(id):
		var pe := pris(id) - _compte("kill", id)
		if _compte("kill", id) > 0 or pe == 0:
			l.append(["Abattus", W.nb(_compte("kill", id))])
		if pe > 0:
			l.append(["Pêchés", W.nb(pe)])
		l.append(["Vie", W.nb(int(c.hp))])
		if int(c.dmg) > 0:
			l.append(["Dégâts", str(int(c.dmg))])
	l.append(["Milieu", ", ".join(c.clim.map(func(x): return CLIMATS.get(x, x)))])
	return l
func _nom(id: String) -> Array:
	return Habits._habiller(Data.creatures[id].n if connu(id) else "Espèce inconnue", 32, FL, 600)
func _y_tableau() -> float:
	var t := _moeurs(choisi)
	return 284 + _nom(choisi).size() * 35.2 + (18 + Habits._habiller(t, 20, FL).size() * 28 if t != "" else 0.0) + 34
func _y_butin() -> float:
	return _y_tableau() + _tableau(choisi).size() * 44 + 8
func _dessine_fiche(t: Control) -> void:
	var ci := t.get_canvas_item()
	So.trait_v(ci, Vector2(-32, 124), 712)
	var y := 284.0
	for l in _nom(choisi):
		So.ecrit(ci, Vector2(0, y - 1.6), l, 32, So.ENCRE, 0, 600)
		y += 35.2
	y += 18
	for l in Habits._habiller(_moeurs(choisi) if _volet == "nature" else B.approche(choisi), 20, FL):
		So.ecrit(ci, Vector2(0, y + 2), l, 20, So.DOUX)
		y += 28
	if _volet == "dressage":
		y = _y_aliments()
		So.ecrit(ci, Vector2(0, y), "Aime" if B.def(choisi).aime.size() < 6 else "Aime, préféré d'abord", 18, So.DOUX)
		y += 98
		for l in B.tableau(choisi):
			_ligne(ci, y, l[0], l[1], l[2])
			y += 44
		return
	y = _y_tableau()
	for l in _tableau(choisi):
		_ligne(ci, y, l[0], l[1])
		y += 44
	if connu(choisi) and not Data.creatures[choisi].loot.is_empty():
		So.ecrit(ci, Vector2(0, _y_butin()), "Butin", 18, So.DOUX)
