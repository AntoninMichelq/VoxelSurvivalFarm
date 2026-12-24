extends "res://scripts/ui/fenetre.gd"
## Base des ecrans de menu Sobre : colonnes posees dans le repere 1600 x 900 et petite question de confirmation.
const El := preload("res://scripts/ui/sobre_el.gd")
const So := preload("res://scripts/ui/sobre.gd")
var menu: Node
var _attend := "" ## tant qu'il n'est pas vide, Echap ne ferme pas l'ecran (touche attendue, question posee)
var _question: Control
var _avant_question: Control
func _regler() -> void:
	plein_cadre = true
## Contenu qui defile dans un cadre fixe ; la barre n'apparait que s'il deborde.
func defiler(c: Control, r: Rect2) -> ScrollContainer:
	var s := W.defile(c)
	c.get_parent().add_theme_constant_override("margin_top", 0)
	poser(s, r)
	return s
## Question en petite fenetre, par-dessus l'ecran. oui : [texte, action]
func demander(t: String, sous: String, non: String, oui: String, f: Callable) -> void:
	_avant_question = get_viewport().gui_get_focus_owner()
	_attend = "question"
	_question = Control.new()
	_question.mouse_filter = MOUSE_FILTER_STOP
	poser(_question, Rect2(-1600, -900, 4800, 2700)) # couvre aussi les bords d'un ecran large
	_question.add_child(_plein(Color(.03, .035, .032, .6)))
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", So.plat(Color("#1c1f1d"), So.COIN, 0, So.ENCRE, Vector4(32, 28, 32, 28)))
	_question.add_child(p)
	var v := W.vb(12)
	p.add_child(v)
	var titre_ := El.para(t, 456, 24, So.ENCRE)
	titre_.add_theme_font_override("font", So.police(600))
	v.add_child(titre_)
	v.add_child(El.para(sous, 456))
	v.add_child(_vide(8))
	var h := W.hb(16)
	v.add_child(h)
	var b := El.btn(non, repondre.bind(Callable()), false, 220)
	h.add_child(b)
	h.add_child(El.btn(oui, repondre.bind(f), false, 220))
	for x in h.get_children(): # le clavier reste dans la question
		x.focus_neighbor_top = x.get_path()
		x.focus_neighbor_bottom = x.get_path()
		x.focus_next = h.get_child(1 - x.get_index()).get_path()
		x.focus_previous = x.focus_next
	h.get_child(0).focus_neighbor_left = h.get_child(0).get_path()
	h.get_child(1).focus_neighbor_right = h.get_child(1).get_path()
	p.reset_size()
	p.position = (Vector2(4800, 2700) - p.get_combined_minimum_size()) * .5
	p.resized.connect(func(): p.position = ((Vector2(4800, 2700) - p.size) * .5).round())
	b.grab_focus()
func repondre(f: Callable) -> void:
	if _question == null:
		return
	_question.queue_free()
	_question = null
	set_deferred("_attend", "")
	if is_instance_valid(_avant_question):
		_avant_question.grab_focus()
	if f.is_valid():
		f.call()
func _input(e: InputEvent) -> void:
	if _question and e.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		repondre(Callable())
static func _plein(c: Color) -> ColorRect:
	var r := ColorRect.new()
	r.color = c
	r.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	r.mouse_filter = MOUSE_FILTER_IGNORE
	return r
static func _vide(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size.y = h
	c.mouse_filter = MOUSE_FILTER_IGNORE
	return c
