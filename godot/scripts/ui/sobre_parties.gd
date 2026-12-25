extends "res://scripts/ui/sobre_ecran.gd"
## Mes parties : la liste a gauche, la partie choisie a droite (jouer, heberger, supprimer apres confirmation).
const Menu := preload("res://scripts/ui/menu_sobre.gd")
var _zone: Control
var _choix := ""
var _l: Array = []
var _defil: ScrollContainer
func _regler() -> void:
	super()
	nom = "parties"
	titre = "Mes parties"
func _construire() -> void:
	_liste()
func _liste() -> void:
	for c in [_zone, _defil]:
		if is_instance_valid(c):
			c.queue_free()
	_l = Save.list()
	for s in Save.abimees:
		_l.append({"slot": s, "abimee": true})
	_zone = Control.new()
	_zone.mouse_filter = MOUSE_FILTER_IGNORE
	poser(_zone, Rect2(0, 0, 1600, 900))
	if _l.is_empty():
		var p := El.txt("Aucune partie pour l'instant.", 22)
		_zone.add_child(p)
		p.position = Vector2(64, 124)
		var n := El.btn("Nouvelle partie", func(): menu.ouvrir("partie"), true)
		_zone.add_child(n)
		n.position = Vector2(64, 176)
		n.size = Vector2(304, 48)
		n.grab_focus.call_deferred()
		return
	if not _l.any(func(e): return e.slot == _choix):
		_choix = _l[0].slot
	var v := W.vb(6)
	_defil = defiler(v, Rect2(60, 120, 640, 716))
	var gr := ButtonGroup.new()
	for e in _l:
		var b := El.entree("", _choisir.bind(e.slot), gr, e.slot == _choix, Vector2(0, 72), func(ci: RID, q: Button):
			var quand := jour(e.meta.get("date", "")) if e.has("meta") else ""
			So.ecrit(ci, Vector2(q.size.x - 16, 24), quand, 18, So.DOUX, 2)
			So.ecrit(ci, Vector2(16, 12), So.court(e.slot, 20, q.size.x - 48 - So.larg(quand, 18), 600), 20, So.ENCRE, 0, 600)
			So.ecrit(ci, Vector2(16, 38), So.court(Menu.resume(e), 18, q.size.x - 48 - So.larg(quand, 18)) if e.has("meta") else "Fichier abîmé", 18, So.DOUX if e.has("meta") else So.DANGER))
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		v.add_child(b)
		b.focus_entered.connect(func(): if not b.button_pressed: b.button_pressed = true; _choisir(e.slot))
		if e.slot == _choix:
			b.grab_focus.call_deferred(true)
	_fiche()
func _choisir(slot: String) -> void:
	if slot != _choix:
		_choix = slot
		_fiche()
func _fiche() -> void:
	for c in _zone.get_children():
		_zone.remove_child(c)
		c.queue_free()
	var e: Dictionary = _l.filter(func(x): return x.slot == _choix)[0]
	var met := func(c: Control, r: Rect2) -> void:
		_zone.add_child(c)
		c.position = r.position
		c.size = r.size
	met.call(El.fil(712), Rect2(734, 124, 1, 712))
	var x := 768.0
	met.call(El.txt(So.court(e.slot, 32, 560, 600), 32, So.ENCRE, 600), Rect2(x, 118, 560, 40))
	if e.has("abimee"):
		met.call(El.para("Le fichier de cette partie est abîmé et sa copie de secours aussi : le jeu ne peut plus l'ouvrir.", 560, 20, So.ENCRE), Rect2(x, 184, 560, 90))
		met.call(El.btn("Supprimer", _supprimer.bind(e)), Rect2(x + 432, 788, 128, 48))
		return
	var t := [["Jour", "%d, %s" % [int(e.meta.day), W.heure(e.meta.time)]], ["Niveau", str(int(e.niveau))]]
	if str(e.meta.get("biome", "")) != "":
		t.append(["Biome", e.meta.biome])
	t += [["Difficulté", W.DIFFICULTES[clampi(int(e.meta.get("difficulte", 1)), 0, 3)][0]], ["Graine", str(int(e.meta.seed))], ["Enregistrée le", date(e.meta.get("date", ""))]]
	for i in t.size():
		met.call(El.donnee(t[i][0], t[i][1]), Rect2(x, 184 + i * 42, 560, 42))
	met.call(El.btn("Jouer", func(): menu.charger(e.slot), true), Rect2(x, 788, 272, 48))
	met.call(El.btn("Héberger", func(): menu.charger(e.slot, true)), Rect2(x + 288, 788, 128, 48))
	met.call(El.btn("Supprimer", _supprimer.bind(e)), Rect2(x + 432, 788, 128, 48))
func _supprimer(e: Dictionary) -> void:
	demander("Supprimer « %s » ?" % e.slot, "%sCette partie sera perdue pour toujours." % (Menu.resume(e) + ". " if e.has("meta") else ""), "Garder", "Supprimer", func():
		Save.remove(e.slot)
		Sfx.play("fermer", 0, .8)
		_choix = ""
		if menu._arch and menu._arch.has_method("refaire_liens"):
			menu._arch.refaire_liens()
		_liste())
static func jour(t: String) -> String: ## 24/12/2026
	var d := t.left(10).split("-")
	return "%s/%s/%s" % [d[2], d[1], d[0]] if d.size() == 3 else ""
static func date(t: String) -> String: ## 2026-12-24 10:05:00 -> 24/12/2026 à 10 h 05
	var h := t.replace("T", " ").get_slice(" ", 1).split(":")
	return "%s à %d h %s" % [jour(t), int(h[0]), h[1]] if h.size() >= 2 else jour(t)
