extends "res://scripts/ui/fenetre.gd"
## Petite fenetre pour ecrire sur un panneau. L'apercu montre la planche telle qu'elle sera : ce qui n'y tient pas ne s'ecrit pas.
## args : id du panneau, texte actuel.
const MAX := 80
const PLANCHE := Vector2(409, 204.5) ## 0,9 x 0,45 m, dans le repere du texte (0,0022 m, voir ecriteau() dans fabrique.gd)
const TEXTE := Vector2(380, 190)
const CORPS := [84, 68, 56, 46, 38, 32, 26]
const COUPE := TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
var _champ: LineEdit
var _apercu: Control
var _reste: Label
var _ok: Button
var _avant := ""
var _police: Font
var _attend_e := true ## la touche qui a ouvert la fenetre ne doit pas s'ecrire dans le champ
func _regler() -> void:
	nom = "ecriteau"
	titre = "Écrire sur le panneau"
	icone = "pinceau"
	taille = Vector2(540, 470)
	petite = true
func _construire() -> void:
	_police = load("res://fonts/archipel_titre.woff2")
	_avant = str(args.get("texte", ""))
	_apercu = W.toile(PLANCHE * 1.15, _dessine)
	_apercu.size_flags_horizontal = SIZE_SHRINK_CENTER
	corps.add_child(_apercu)
	_champ = W.champ(_avant, "Ton texte", _change, PLANCHE.x * 1.15)
	_champ.max_length = MAX
	_champ.text_submitted.connect(func(_x): _ecrire())
	corps.add_child(_champ)
	var h := W.hb(16)
	corps.add_child(h)
	_reste = W.txt("", 17, "doux")
	_reste.size_flags_vertical = SIZE_SHRINK_CENTER
	h.add_child(W.plein(_reste, true, false))
	var non := W.btn("Annuler", fermer)
	_ok = W.btn("Écrire", _ecrire, "", "Fort")
	for b in [non, _ok]:
		b.custom_minimum_size = Vector2(136, 48)
		h.add_child(b)
	_change(_champ.text)
func _tient(t: String, z: int) -> bool:
	var q := _police.get_multiline_string_size(t, HORIZONTAL_ALIGNMENT_CENTER, TEXTE.x, z, -1, COUPE)
	return q.y <= TEXTE.y and q.x <= TEXTE.x
var _bon := ""
func _change(t: String) -> void:
	if not _tient(t, CORPS[-1]): # trop long pour la planche : on revient a ce qui tenait
		var c := _champ.caret_column - (t.length() - _bon.length())
		_champ.text = _bon
		_champ.caret_column = maxi(0, c)
		Sfx.play("clic", -8, .6)
		t = _bon
	_bon = t
	var vide := t.strip_edges() == ""
	_reste.text = "%d sur %d" % [t.length(), MAX]
	_ok.text = "Effacer" if vide and _avant != "" else "Écrire"
	_ok.disabled = vide and _avant == ""
	_apercu.queue_redraw()
func _ecrire() -> void:
	if _ok.disabled:
		return
	var t := _champ.text.strip_edges()
	if t != _avant:
		Game.structures.chantier.ecrire(int(args.get("id", 0)), t)
	fermer()
func _process(dt: float) -> void:
	super(dt)
	if _attend_e and not Input.is_action_pressed("interagir"):
		_attend_e = false
		_champ.grab_focus()
		_champ.caret_column = _champ.text.length()
	if not Game.structures.structures.has(int(args.get("id", 0))): # demoli pendant qu'on ecrit
		fermer()
func _dessine(t: Control) -> void:
	var ci := t.get_canvas_item()
	var So := Peau.So()
	So.pave(ci, Rect2(Vector2.ZERO, t.size), Color("#c79f6c"), 6)
	var s := _bon.strip_edges()
	if s == "":
		return
	var z: int = CORPS[-1]
	for e in CORPS:
		if _tient(s, e):
			z = e
			break
	var k := t.size.x / PLANCHE.x # memes coupures que sur la planche, dessinees plus grand
	var p := TextParagraph.new()
	p.break_flags = COUPE
	p.width = TEXTE.x
	p.add_string(s, _police, z)
	var h := _police.get_height(z) * k
	var y := (t.size.y - h * p.get_line_count()) * .5 + _police.get_ascent(z) * k
	for i in p.get_line_count():
		var q := p.get_line_range(i)
		_police.draw_string(ci, Vector2(0, y + h * i), s.substr(q.x, q.y - q.x).strip_edges(), HORIZONTAL_ALIGNMENT_CENTER, t.size.x, roundi(z * k), Color(.13, .07, .03))
