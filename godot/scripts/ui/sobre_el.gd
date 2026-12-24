extends RefCounted
## Elements des menus de l'habillage Sobre : textes, boutons, reglages. Tailles en pixels du repere 1600 x 900.
const So := preload("res://scripts/ui/sobre.gd")
const W := preload("res://scripts/ui/w.gd")

static func txt(t: String, z := 19, c := So.ENCRE, g := 500, al := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", So.police(g))
	l.add_theme_font_size_override("font_size", z)
	l.add_theme_color_override("font_color", c)
	l.horizontal_alignment = al
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l
static func para(t: String, w := 0.0, z := 19, c := So.DOUX, al := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := txt(t, z, c, 500, al)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_constant_override("line_spacing", 4)
	l.custom_minimum_size.x = w
	return l
## fort : le bouton ambre, un seul par colonne.
static func btn(t: String, f: Callable, fort := false, w := 0.0) -> Button:
	var b := W.btn(t, f, "", "Fort" if fort else "")
	b.add_theme_font_size_override("font_size", 19)
	b.custom_minimum_size = Vector2(w, 48)
	return b
static func champ(t: String, indice: String, long := 0, w := 0.0) -> LineEdit:
	var e := LineEdit.new()
	e.text = t
	e.placeholder_text = indice
	e.max_length = long
	e.caret_blink = true
	e.context_menu_enabled = false
	e.custom_minimum_size = Vector2(w, 48)
	e.add_theme_font_size_override("font_size", 20)
	return e
static func trait_() -> Control:
	return W.toile(Vector2(0, 1), func(t: Control): So.trait_h(t.get_canvas_item(), Vector2.ZERO, t.size.x))
static func fil(h: float) -> Control: ## separation de deux colonnes
	return W.toile(Vector2(1, h), func(t: Control): So.trait_v(t.get_canvas_item(), Vector2.ZERO, t.size.y))
## Ligne d'un tableau : nom a gauche, valeur a droite, trait dessous.
static func donnee(nom: String, val: String, h := 41.0) -> Control:
	return W.toile(Vector2(0, h + 1), func(t: Control):
		var ci := t.get_canvas_item()
		var y := (h - 23) * .5
		So.ecrit(ci, Vector2(0, y), nom, 19, So.DOUX)
		So.ecrit(ci, Vector2(t.size.x, y), So.court(val, 19, t.size.x - So.larg(nom, 19) - 20, 600), 19, So.ENCRE, 2, 600)
		So.trait_h(ci, Vector2(0, h), t.size.x))
## Rangee de reglage : nom, aide courte, commande a droite, trait dessous.
static func reglage(nom: String, c: Control, aide := "") -> Control:
	var v := W.vb(0)
	var h := W.hb(24)
	h.custom_minimum_size.y = 64 if aide != "" else 56
	var g := W.vb(0)
	g.alignment = BoxContainer.ALIGNMENT_CENTER
	g.add_child(txt(nom, 20, So.ENCRE, 600))
	if aide != "":
		g.add_child(txt(aide, 17, So.DOUX))
	h.add_child(W.plein(g, true, false))
	g.size_flags_vertical = Control.SIZE_FILL
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(c)
	v.add_child(h)
	v.add_child(trait_())
	return v
## Bouton sans fond, a gauche : une entree de liste (rubrique, partie). peint : func(ci, bouton) pour un contenu dessine.
static func entree(t: String, f: Callable, groupe: ButtonGroup, choisie: bool, z := Vector2(220, 48), peint := Callable()) -> Button:
	var b := W.btn("" if peint.is_valid() else t, f, "", "Ligne")
	b.toggle_mode = true
	b.button_group = groupe
	b.button_pressed = choisie
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = z
	b.add_theme_font_size_override("font_size", 21)
	for e in ["normal", "hover", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(e, So.plat({"normal": Color(0, 0, 0, 0), "hover": So.CASE}.get(e, So.CHOISI), So.COIN, 0, So.ENCRE, Vector4(16, 8, 16, 8)))
	if peint.is_valid():
		b.draw.connect(func(): peint.call(b.get_canvas_item(), b))
	else:
		b.add_theme_color_override("font_color", So.DOUX)
	return b

## Valeur a choisir dans une courte liste : fleches, molette de clavier gauche et droite, ou clic.
class Choix extends Control:
	var noms: Array
	var i := 0
	var f: Callable
	var _sur := 0 ## -1 ou 1 : cote survole
	func _init(n: Array, k: int, g: Callable, w := 300.0) -> void:
		noms = n
		i = clampi(k, 0, n.size() - 1)
		f = g
		custom_minimum_size = Vector2(w, 44)
		focus_mode = FOCUS_ALL
		mouse_default_cursor_shape = CURSOR_POINTING_HAND
		for s in [focus_entered, focus_exited]:
			s.connect(queue_redraw)
		mouse_exited.connect(func(): _sur = 0; queue_redraw())
	func pas(d: int) -> void:
		i = wrapi(i + d, 0, noms.size())
		queue_redraw()
		Sfx.play("clic", -6)
		f.call(i)
	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseMotion:
			var s := -1 if e.position.x < size.x * .5 else 1
			if s != _sur:
				_sur = s
				queue_redraw()
		elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			pas(-1 if e.position.x < size.x * .5 else 1)
		elif e.is_action_pressed("ui_left", true):
			accept_event()
			pas(-1)
		elif e.is_action_pressed("ui_right", true) or e.is_action_pressed("ui_accept"):
			accept_event()
			pas(1)
	func _draw() -> void:
		var ci := get_canvas_item()
		So.pave(ci, Rect2(Vector2.ZERO, size), So.CASE)
		if has_focus(true):
			So.boite(ci, Rect2(Vector2.ZERO, size), "focus", 0)
		for s in [-1, 1]:
			var c := Vector2(20.0 if s < 0 else size.x - 20.0, size.y * .5)
			draw_polyline(PackedVector2Array([c + Vector2(-3.5 * s, -7), c + Vector2(3.5 * s, 0), c + Vector2(-3.5 * s, 7)]), So.ENCRE if _sur == s else So.DOUX, 2.2, true)
		So.ecrit(ci, Vector2(size.x * .5, (size.y - 23) * .5), So.court(str(noms[i]), 19, size.x - 76, 600), 19, So.ENCRE, 1, 600)

## Oui ou non.
class Bascule extends Button:
	func _init(v: bool, g: Callable) -> void:
		toggle_mode = true
		button_pressed = v
		custom_minimum_size = Vector2(112, 44)
		mouse_default_cursor_shape = CURSOR_POINTING_HAND
		for e in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
			add_theme_stylebox_override(e, StyleBoxEmpty.new())
		toggled.connect(func(x: bool): Sfx.play("clic", -6); queue_redraw(); g.call(x))
	func _draw() -> void:
		var ci := get_canvas_item()
		var y := size.y * .5
		var r := Rect2(size.x - 52, y - 14, 52, 28)
		So.pave(ci, r, So.ENCRE if button_pressed else Color(So.ENCRE, .28 if is_hovered() else .18), 14)
		So.pave(ci, Rect2(r.end.x - 24 if button_pressed else r.position.x + 4, y - 10, 20, 20), So.SOMBRE if button_pressed else So.ENCRE, 10)
		So.ecrit(ci, Vector2(r.position.x - 14, y - 11.5), "Oui" if button_pressed else "Non", 19, So.ENCRE if button_pressed else So.DOUX, 2, 600)

static func glissiere(mi: float, ma: float, pas: float, v: float, fmt: Callable, f: Callable) -> Control:
	var h := W.hb(16)
	var s := HSlider.new()
	s.min_value = mi
	s.max_value = ma
	s.step = pas
	s.value = v
	s.custom_minimum_size = Vector2(232, 28)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.scrollable = false # la molette fait defiler la page, pas le reglage
	s.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for e in [s.focus_entered, s.focus_exited]:
		e.connect(s.queue_redraw)
	s.draw.connect(func(): if s.has_focus(true): So.boite(s.get_canvas_item(), Rect2(Vector2(-4, 0), s.size + Vector2(8, 0)), "focus", 0))
	var l := txt(fmt.call(v), 19, So.ENCRE, 600, HORIZONTAL_ALIGNMENT_RIGHT)
	l.custom_minimum_size.x = 52
	s.value_changed.connect(func(x): l.text = fmt.call(x); f.call(x))
	h.add_child(s)
	h.add_child(l)
	return h
static func defile(c: Control) -> ScrollContainer:
	var s := W.defile(c)
	return s
