extends Control
## Menu de l'habillage Archipel : titre en cubes, pancartes en fleche sur un poteau, tableau des parties d'amis.
## Compose sur une scene de 1600 x 900 mise a l'echelle de la fenetre.
const A := preload("res://scripts/ui/archipel.gd")
const W := preload("res://scripts/ui/w.gd")
var menu: Node
var _ech := 1.0
var _z := Vector2(1600, 900) ## taille de la fenetre, en unites de la scene
var _panneaux: Array = []
var _amis: Control
var _lignes: Control
var _trouves := {}
var _nom_l := ""
var _logo_: Texture2D
func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_TOP_LEFT)
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_nom_l = String(ProjectSettings.get_setting("application/config/name"))
	var f := "res://ui_assets/archipel/logo_%s.png" % _nom_l.to_lower().replace("&", " ").replace("  ", " ").replace("  ", " ").replace(" ", "_")
	if ResourceLoader.exists(f):
		_logo_ = A.fine(f)
	var l := Save.list()
	var y := 424.0
	if l:
		var d: Dictionary = l[0]
		_pancarte("Continuer", "Jour %d, %s" % [int(d.meta.day), d.slot], "rouge", Rect2(84, y, 388, 84), menu.charger.bind(d.slot))
		_pancarte("Nouvelle partie", "", "brun", Rect2(100, y + 103, 340, 45), menu.ouvrir.bind("partie"))
	else:
		_pancarte("Nouvelle partie", "Un monde tout neuf", "rouge", Rect2(84, y, 388, 84), menu.ouvrir.bind("partie"))
	y += 103 + (57 if l else 0)
	if l or Save.abimees:
		_pancarte("Parties sauvegardées", "", "brun", Rect2(80, y, 352, 45), menu.ouvrir.bind("parties"))
		y += 57
	for e in [["Multijoueur", "vert", 92, 290, "multi"], ["Réglages", "brun", 108, 272, "reglages"], ["Aide", "brun", 84, 236, "aide"]]:
		_pancarte(e[0], "", e[1], Rect2(e[2], y, e[3], 45), menu.ouvrir.bind(e[4]))
		y += 57
	_pancarte("Quitter", "", "brun", Rect2(104, y, 226, 45), func(): get_tree().quit())
	_amis = W.toile(Vector2(474, 340), _tableau)
	add_child(_amis)
	_lignes = Control.new()
	_lignes.mouse_filter = MOUSE_FILTER_IGNORE
	_amis.add_child(_lignes)
	var h := A.bouton(W.btn("Héberger ta ferme", menu.ouvrir.bind("multi")), 26, "Rouge")
	_amis.add_child(h)
	h.position = Vector2(26, 228)
	h.size = Vector2(412, 56)
	_remplir()
func _pancarte(t: String, sous: String, pal: String, r: Rect2, f: Callable) -> void:
	var b := Button.new()
	b.flat = true
	for e in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
		b.add_theme_stylebox_override(e, StyleBoxEmpty.new())
	b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	b.focus_mode = FOCUS_ALL
	b.position = r.position - Vector2(0, 11)
	b.size = r.size + Vector2(11, 11)
	b.pressed.connect(func(): Sfx.play("clic", -6))
	b.pressed.connect(f)
	b.mouse_entered.connect(b.grab_focus)
	for s in [b.focus_entered, b.focus_exited, b.button_down, b.button_up]:
		s.connect(b.queue_redraw)
	add_child(b)
	_panneaux.append(b)
	b.draw.connect(func():
		var ci := b.get_canvas_item()
		var q := Rect2(Vector2(10 if b.has_focus() else 0, 13 if b.button_pressed else 11), r.size)
		A.pancarte(ci, q, pal)
		if b.has_focus(): # liseré clair sous la pancarte choisie
			A.rect(ci, Rect2(q.position + Vector2(4, r.size.y - 5), Vector2(r.size.x - 40, 3)), Color(1, 1, 1, .55))
		if sous != "":
			A.ecrit(ci, q.position + Vector2(38, 18), t, 34)
			A.ecrit(ci, q.position + Vector2(38, 52), sous if sous.length() < 36 else sous.left(34) + "…", 16, Color.WHITE, 0, false)
		else:
			A.ecrit(ci, q.position + Vector2(38, r.size.y * .5 - 11), t, 26))
## Appele par le menu a chaque changement de taille.
func placer(z: Vector2) -> void:
	_ech = minf(z.x / 1600, z.y / 900)
	scale = Vector2.ONE * _ech
	size = z / _ech
	_z = size
	position = Vector2.ZERO
	var bas := _z.y - 900 # le poteau et le tableau restent en bas, le titre en haut
	for i in _panneaux.size():
		if not _panneaux[i].has_meta("y"):
			_panneaux[i].set_meta("y", _panneaux[i].position.y)
		_panneaux[i].position.y = _panneaux[i].get_meta("y") + bas * .6
	_amis.position = Vector2(_z.x - 504, _z.y - 340)
	queue_redraw()
func parties(v: Dictionary) -> void:
	if v == _trouves:
		return
	_trouves = v
	_remplir()
func _remplir() -> void:
	for n in _lignes.get_children():
		n.queue_free()
	var j := 0
	for ip in _trouves.keys().slice(0, 2):
		var b := A.bouton(W.btn("Rejoindre", menu.rejoindre.bind(ip)), 22, "Vert")
		_lignes.add_child(b)
		b.position = Vector2(326, 78 + j * 78)
		b.size = Vector2(112, 56)
		j += 1
	_amis.queue_redraw()
func _tableau(t: Control) -> void:
	var ci := t.get_canvas_item()
	for x in [64.0, 380.0]: # poteaux
		A.rect(ci, Rect2(x, 290, 18, 60), Color("#a8683a"))
		A.rect(ci, Rect2(x + 18, 290, 8, 60), Color("#6b3f22"))
	A.panneau(ci, Rect2(0, 0, 462, 300))
	A.ecrit(ci, Vector2(26, 30), "Parties d'amis", 32, A.BRUN)
	var n := _trouves.size()
	if n:
		A.ecrit(ci, Vector2(436, 34), "%d ouverte%s" % [n, "s" if n > 1 else ""], 17, A.BRUN, 2, false)
	else:
		A.ecrit(ci, Vector2(26, 92), "Aucune partie ouverte près de toi.", 18, A.BRUN, 0, false)
		A.ecrit(ci, Vector2(26, 118), "Celles du même réseau s'affichent ici toutes", 16, A.BRUN, 0, false)
		A.ecrit(ci, Vector2(26, 138), "seules. Pour une autre, passe par Multijoueur.", 16, A.BRUN, 0, false)
		for x in 3:
			A.img(ci, "ile_menu", Rect2(40 + x * 140, 168, 66, 52))
	var j := 0
	for ip in _trouves.keys().slice(0, 2):
		var y := 74.0 + j * 78
		var h := ["ami_0", "ami_1"][j % 2] as String
		A.img(ci, "ile_menu", Rect2(28, y + 24, 76, 60))
		var im := A.tx(h)
		var z := im.get_size() * (56.0 / im.get_size().x)
		A.image(ci, im, Rect2(Vector2(66 - z.x * .5, y + 52 - z.y), z))
		var m: Array = _trouves[ip]
		A.ecrit(ci, Vector2(124, y + 6), m[0], A.tient(m[0], 25, 190), A.BRUN)
		A.ecrit(ci, Vector2(124, y + 31), ip, 15, A.BRUN, 0, false)
		A.cubes(ci, Vector2(124, y + 54), Net.MAX, m[1], 12, "vert", minf(17, 136.0 / Net.MAX))
		A.ecrit(ci, Vector2(268, y + 51), "%d/%d" % [m[1], Net.MAX], 17, A.BRUN, 0, false)
		j += 1
func _draw() -> void:
	var ci := get_canvas_item()
	# poteau et ilot, sous les pancartes
	var b := _z.y - 900
	var h: float = _panneaux[0].position.y - 4
	A.img(ci, "ile_menu", Rect2(139, 806 + b, 150, 119))
	A.rect(ci, Rect2(196, h, 27, 868 + b - h), Color("#a8683a"))
	A.rect(ci, Rect2(223, h, 11, 868 + b - h), Color("#6b3f22"))
	A.rect(ci, Rect2(200, h, 38, 11), Color("#6fb52f"))
	if _logo_:
		var z := _logo_.get_size()
		var k := minf(1010 / z.x, 360 / z.y)
		A.image(ci, _logo_, Rect2(Vector2(62, 20 + b * .3), z * k))
	else:
		A.ecrit(ci, Vector2(74, 90 + b * .3), _nom_l, A.tient(_nom_l, 150, 1000), A.JAUNE, 0, true, true)
	A.ecrit(ci, Vector2(_z.x - 24, 25), "Version %s" % Game.VERSION, 17, A.BRUN, 2, false)
