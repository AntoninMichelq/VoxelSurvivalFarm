extends "res://scripts/ui/fenetre.gd"
## Tutoriel : neuf chapitres a gauche, tous ouverts, leurs missions au milieu, a droite ce qui est suivi et les touches.
## Cliquer sur une mission l'affiche sous l'heure ; cliquer encore rend la place a l'objectif. args : chapitre.
const So := preload("res://scripts/ui/sobre.gd")
const El := preload("res://scripts/ui/sobre_el.gd")
const C := preload("res://scripts/tuto/chapitres.gd")
const Vue := preload("res://scripts/ui/hud_sobre.gd")
const GX := 372.0
const GL := 764.0
const FX := 1200.0
const FL := 336.0
static var page := "pas"
var t: Node
var _rangs := {}
var _zone: Control
var _suivi: Control
var _btn: Button

func _regler() -> void:
	nom = "carnet"
	titre = "Tutoriel"
	plein_cadre = true
	sans_cadre = true
func _fond(c: Control) -> void: # ancien habillage : un fond sombre, le reste est identique
	RenderingServer.canvas_item_add_rect(c.get_canvas_item(), Rect2(Vector2.ZERO, c.size), Color(.1, .106, .102))
func _onglets() -> void:
	_onglets_sobre()
func _construire() -> void:
	scene.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t = Game.player.progress.tuto
	if Peau.s.id != "sobre":
		scene.theme = So.theme()
		poser(W.toile(Vector2(1600, 100), _tete_sobre), Rect2(0, 0, 1600, 100)).mouse_filter = MOUSE_FILTER_IGNORE
		poser(W.btn("Fermer", fermer, "", "Plat"), Rect2(1386, 34, 80, 38))
	if C.L.has(args.get("chapitre", "")):
		page = args.chapitre
	elif t.suivie != "":
		page = C.chapitre(t.suivie)
	elif t.pastille and not t.neufs.is_empty():
		page = t.neufs.keys()[-1]
	var gr := ButtonGroup.new()
	var i := 0
	for c: String in C.L:
		var b := El.entree("", _montrer.bind(c), gr, page == c, Vector2(268, 48), _dessine_rang.bind(c))
		b.focus_entered.connect(_montrer.bind(c))
		_rangs[c] = poser(b, Rect2(64, 120 + i * 54, 268, 48))
		i += 1
	poser(W.toile(Vector2(268, 30), func(q: Control): So.ecrit(q.get_canvas_item(), Vector2(16, 0), "%d mission%s sur %d" % [t.faites.size(), "s réussies" if t.faites.size() > 1 else " réussie", t.total()], 18, So.DOUX)), Rect2(64, 128 + i * 54, 268, 30))
	_suivi = poser(W.toile(Vector2(FL, 110), _dessine_suivi), Rect2(FX, 120, FL, 110))
	_btn = El.btn("Suivre mes objectifs", func(): t.suivre(""), false, FL)
	poser(_btn, Rect2(FX, 236, FL, 48))
	t.change.connect(maj)
	t.pastille = false
	_page()
	_rangs[page].grab_focus.call_deferred(true)
func _montrer(c: String) -> void:
	_rangs[c].set_pressed_no_signal(true)
	if c == page:
		return
	page = c
	_page()
	_zone.modulate.a = 0
	_zone.create_tween().tween_property(_zone, "modulate:a", 1.0, .14)
func maj() -> void:
	if _zone == null:
		return
	for c in _rangs:
		_rangs[c].queue_redraw()
	_suivi.queue_redraw()
	_btn.visible = t.suivie != "" and not Game.player.quest().is_empty()
	for b in _zone.get_children():
		b.queue_redraw()
func _dessine_rang(ci: RID, b: Button, c: String) -> void:
	var ici := c == page
	var n: int = t.fini(c)
	var tot: int = C.L[c].m.size()
	var w := So.ecrit(ci, Vector2(16, 12), C.L[c].n, 20, So.ENCRE if ici or b.is_hovered() else So.DOUX, 0, 600 if ici else 500)
	if t.neufs.has(c):
		Peau.disque(ci, Vector2(28 + w, 25), 4.5, So.AMBRE)
	if n == tot:
		So.picto(ci, "coche", Rect2(234, 15, 18, 18), So.DOUX)
	else:
		So.ecrit(ci, Vector2(252, 14), "%d/%d" % [n, tot], 18, So.DOUX, 2)

# ------------------------------------------------------------------ chapitre
func _page() -> void:
	if _zone:
		_zone.queue_free()
	_zone = Control.new()
	_zone.mouse_filter = MOUSE_FILTER_IGNORE
	poser(_zone, Rect2(0, 0, 1600, 900))
	var d: Dictionary = C.L[page]
	var lt := Vue._plier(d.t, 20, GL - 148)
	var tete_ := func(q: Control) -> void:
		var ci := q.get_canvas_item()
		image(ci, d.ic[0], Rect2(-4, 0, 128, 128))
		So.ecrit(ci, Vector2(148, -4), d.n, 28, So.ENCRE, 0, 600)
		for i in lt.size():
			So.ecrit(ci, Vector2(148, 40 + i * 28), lt[i], 20, So.DOUX)
	_mettre(W.toile(Vector2(GL, 150), tete_), Rect2(GX, 120, GL, 150))
	var y := 120.0 + maxf(136, 40 + lt.size() * 28) + 18
	for m in d.m:
		var aide := Vue._plier(C.dit(m[2]), 18, GL - 72)
		var h := 48.0 + aide.size() * 24
		var b := El.entree("", _choisir.bind(m[0]), null, false, Vector2(GL, h), _dessine_mission.bind(m, aide))
		b.toggle_mode = false
		b.mouse_entered.connect(b.queue_redraw)
		b.mouse_exited.connect(b.queue_redraw)
		_mettre(b, Rect2(GX, y, GL, h))
		y += h + 6
	_mettre(W.toile(Vector2(FL, 500), _dessine_touches.bind(d.k)), Rect2(FX, 316, FL, 500))
	t.ouvert(page)
	maj()
func _mettre(c: Control, r: Rect2) -> void:
	_zone.add_child(c)
	c.position = r.position
	c.size = r.size
static func image(ci: RID, id: String, r: Rect2) -> void: ## objet, construction ou bete
	if Data.creatures.has(id):
		Peau.image(ci, Vue_tex.portrait(id), r)
	else:
		So.image(ci, id, r)
class Vue_tex: ## gardee : le dessin direct ne retient pas la texture
	static var l := {}
	static func portrait(id: String) -> Texture2D:
		if not l.has(id):
			l[id] = load("res://icons/creatures/%s.png" % id)
		return l[id]
func _choisir(id: String) -> void:
	if t.faites.has(id):
		return
	t.suivre("" if t.suivie == id else id)
func _dessine_mission(ci: RID, b: Button, m: Array, aide: PackedStringArray) -> void:
	var faite: bool = t.faites.has(m[0])
	var suivie: bool = t.suivie == m[0]
	if suivie:
		So.pave(ci, Rect2(Vector2.ZERO, b.size), So.CHOISI)
	image(ci, m[3], Rect2(8, b.size.y * .5 - 24, 48, 48))
	var fin := GL - 16
	if faite:
		So.picto(ci, "coche", Rect2(fin - 18, 13, 18, 18), So.ENCRE)
		fin -= 30
	elif suivie:
		fin -= So.ecrit(ci, Vector2(fin, 10), "Suivie", 18, So.ENCRE, 2, 600) + 16
	elif b.is_hovered() or b.has_focus(true):
		fin -= So.ecrit(ci, Vector2(fin, 10), "Suivre", 18, So.ENCRE, 2, 600) + 16
	else:
		fin -= So.ecrit(ci, Vector2(fin, 10), "+%d xp" % m[5], 18, So.DOUX, 2) + 16
	var v: int = t.avancee(m[0])
	if not faite and int(m[4]) > 1 and v > 0:
		fin -= So.ecrit(ci, Vector2(fin, 10), "%d sur %d" % [v, m[4]], 18, So.ENCRE, 2) + 16
	So.ecrit(ci, Vector2(68, 9), So.court(C.dit(m[1]), 20, fin - 68, 600), 20, So.DOUX if faite else So.ENCRE, 0, 600)
	for i in aide.size():
		So.ecrit(ci, Vector2(68, 37 + i * 24), aide[i], 18, So.DOUX)

# ------------------------------------------------------------------ colonne de droite
func _dessine_suivi(q: Control) -> void:
	var ci := q.get_canvas_item()
	So.trait_v(ci, Vector2(-32, 4), 712)
	So.ecrit(ci, Vector2.ZERO, "Affiché sous l'heure", 24, So.ENCRE, 0, 600)
	var d: Dictionary = t.affiche()
	var l := Vue._plier(d.txt if d else "Rien pour le moment.", 20, FL)
	for i in l.size():
		So.ecrit(ci, Vector2(0, 40 + i * 26), l[i], 20)
	if t.suivie == "" and d:
		So.ecrit(ci, Vector2(0, 44 + l.size() * 26), "C'est ton objectif en cours.", 18, So.DOUX)
		So.ecrit(ci, Vector2(0, 124), "Clique sur une mission pour", 18, So.DOUX)
		So.ecrit(ci, Vector2(0, 148), "la suivre à la place.", 18, So.DOUX)
func _dessine_touches(q: Control, k: Array) -> void:
	var ci := q.get_canvas_item()
	So.trait_h(ci, Vector2.ZERO, FL)
	So.ecrit(ci, Vector2(0, 20), "Touches", 24, So.ENCRE, 0, 600)
	var y := 62.0
	for e in k:
		var w: float = Vue._larg_m(["touche", Settings.key_name(e[0])], 40)
		var l := Vue._plier(e[1], 19, FL - w - 16)
		So.touche(ci, Vector2(FL - w, y), Settings.key_name(e[0]), 28)
		for i in l.size():
			So.ecrit(ci, Vector2(0, y + 2 + i * 24), l[i], 19, So.DOUX)
		y += 18 + l.size() * 24
