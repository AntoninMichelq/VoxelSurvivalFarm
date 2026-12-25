extends Control
## Une case d'objet : inventaire, equipement ou coffre. Glisser-deposer, clic droit pour diviser, Maj-clic pour transferer, double-clic pour utiliser.
const Peau := preload("res://scripts/ui/skin.gd")
const W := preload("res://scripts/ui/w.gd")
var src := "inv" ## inv | coffre
var ref: Variant = 0
var lire: Callable ## -> case ou null
var fen: Control ## recoit deposer(donnees, case), rapide(case), diviser(case), utiliser(case)
var fantome := "" ## pictogramme d'un emplacement vide
var num := ""
var ombre := Color(0, 0, 0, 0) ## Archipel : ombre de l'ile sur l'eau
var actif: Callable ## -> vrai si la case est choisie
var _s := false
static func creer(f: Control, r: Variant, l: Callable, z := 60.0, source := "inv") -> Control:
	var c = load("res://scripts/ui/case.gd").new()
	c.fen = f
	c.ref = r
	c.lire = l
	c.src = source
	c.custom_minimum_size = Vector2(z, z)
	return c
func _ready() -> void:
	if Peau.s.id == "archipel":
		texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_entered.connect(func(): _s = true; queue_redraw(); _bulle())
	mouse_exited.connect(func(): _s = false; queue_redraw(); fen.bulle_non(self))
	focus_entered.connect(func(): queue_redraw(); if not _s: _bulle())
	focus_exited.connect(func(): queue_redraw(); fen.bulle_non(self))
func contenu() -> Variant:
	return lire.call()
func _bulle() -> void:
	var s = contenu()
	if s != null:
		fen.bulle(self, W.infos(s.id, s))
	elif ref is String:
		fen.bulle(self, [[W.EMPLACEMENTS[ref], 18, "encre"], ["Emplacement d'équipement", 15, "doux"]])
	else:
		fen.bulle_non(self)
func maj() -> void:
	queue_redraw()
	if _s:
		_bulle()
func _draw() -> void:
	if ombre.a > 0:
		Peau.A().case_(get_canvas_item(), Rect2(Vector2.ZERO, size), contenu(), 2 if actif.is_valid() and actif.call() else 1 if _s or has_focus() else 0, num, fantome, ombre)
		return
	dessiner(get_canvas_item(), Rect2(Vector2.ZERO, size), contenu(), 2 if actif.is_valid() and actif.call() else 1 if _s or has_focus() else 0, num, fantome)
	if has_focus():
		Peau.boite(get_canvas_item(), Rect2(Vector2.ZERO, size), "focus")
static func dessiner(ci: RID, r: Rect2, s: Variant, etat := 0, n := "", fant := "") -> void:
	if Peau.s.id == "sobre": # sans numero : la place dans la barre suffit
		Peau.So().case_(ci, r, s, etat, fant)
		return
	if Peau.s.id == "archipel":
		Peau.A().case_(ci, r, s, etat, n, fant)
		return
	Peau.graine = n.unicode_at(0) if n != "" else int(r.position.x)
	Peau.boite(ci, r, "case", etat)
	var z := r.size.x
	var c := Color(Peau.s.case[0])
	var co := Color(Peau.s.case[1])
	if Peau.s.id == "balise" and etat == 2:
		c = Color("#c3cf7d")
		co = Color("#1c2a12")
	var o: Array = Peau.s.obj
	if s != null:
		W.objet(ci, s.id, Rect2(r.position + Vector2(z * o[1], z * (o[1] + o[0])), r.size * (1 - 2 * o[1])), 1.0, "", c if Peau.s.id == "balise" else Color.WHITE)
		Peau.devant(ci, r, etat)
		if s.n > 1:
			Peau.texte(ci, r.end - Vector2(z * .09, z * .10), str(s.n), z * .29, c, 2, false, 5, co)
		var it: Dictionary = Data.items.get(s.id, {})
		var v := -1.0
		var cc := Peau.col("bien")
		if s.has("dur"):
			v = float(s.dur) / maxf(1, it.get("dur", 1))
			cc = Color("#7fc24a") if v > .5 else Color("#e8b02e") if v > .22 else Color("#e2452c")
		elif s.get("data") is Dictionary and s.data.has("eau"):
			v = float(s.data.eau) / maxf(1, it.get("cap", 1))
			cc = Color("#4aa8e0")
		if v >= 0 and (v < 1 or it.has("cap")):
			var b := Rect2(r.position + Vector2(z * .16, z * .86), Vector2(z * .68, maxf(3, z * .06)))
			Peau.rect(ci, b.grow(1.2), Color(0, 0, 0, .75))
			Peau.rect(ci, Rect2(b.position, Vector2(b.size.x * clampf(v, 0, 1), b.size.y)), cc)
	else:
		Peau.devant(ci, r, etat)
		if fant != "":
			Peau.icone(ci, fant, Rect2(r.position + Vector2(z * .27, z * (.27 + o[0])), r.size * .46), Color(c, .5))
	if n != "":
		Peau.texte(ci, r.position + Vector2(z * .09, z * .27), n, z * .22, Color(c, .9), 0, false, 4, Color(co, .8))
func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_LEFT:
			if e.shift_pressed:
				fen.rapide(self)
				accept_event()
			elif e.double_click:
				fen.utiliser(self)
				accept_event()
			elif fen.has_method("choisir_case"):
				fen.choisir_case(self)
		elif e.button_index == MOUSE_BUTTON_RIGHT:
			fen.diviser(self)
			accept_event()
	elif e is InputEventKey and e.pressed and has_focus():
		if e.is_action_pressed("ui_accept"):
			(fen.rapide if e.shift_pressed else fen.utiliser).call(self)
			accept_event()
		for i in 9:
			if e.is_action_pressed("case_%d" % (i + 1)):
				fen.vers_barre(self, i)
				accept_event()
		if e.is_action_pressed("jeter"):
			fen.jeter(self)
			accept_event()
func _process(_d: float) -> void:
	if _s:
		for i in 9:
			if Input.is_action_just_pressed("case_%d" % (i + 1)) and not has_focus():
				fen.vers_barre(self, i)
func _get_drag_data(_p: Vector2) -> Variant:
	var s = contenu()
	if s == null:
		return null
	Sfx.play("glisser")
	var z := size.x
	var t := W.toile(Vector2(z, z), func(c: Control): W.objet(c.get_canvas_item(), s.id, Rect2(Vector2(-z * .5, -z * .5), Vector2(z, z))))
	t.top_level = false
	set_drag_preview(t)
	fen.bulle_non(self)
	return {"case": self, "src": src, "ref": ref, "s": s}
func _can_drop_data(_p: Vector2, d: Variant) -> bool:
	return d is Dictionary and d.has("case") and d.case != self and (not ref is String or Data.items[d.s.id].get("slot", "") == ref)
func _drop_data(_p: Vector2, d: Variant) -> void:
	fen.deposer(d, self)
