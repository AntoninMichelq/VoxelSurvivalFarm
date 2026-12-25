extends Control
## Menu principal de l'habillage Sobre, d'apres la maquette menu.jpg : du texte sur un paysage, rien d'autre.
## Repere 1600 x 900 : titre et liens a gauche, version en bas a gauche, parties d'amis en bas a droite.
const So := preload("res://scripts/ui/sobre.gd")
const W := preload("res://scripts/ui/w.gd")
const El := preload("res://scripts/ui/sobre_el.gd")
const Scene3D := preload("res://scripts/ui/decor_sobre.gd")
const FOND := "res://ui_assets/fond_menu.jpg"
const X := 96.0
var menu: Node
var avant: Control ## tout ce qui s'efface quand un ecran s'ouvre ; ses premiers enfants sont les liens
var _z := Vector2(1600, 900) ## taille de la fenetre dans le repere
var _fond: TextureRect
var _scene: Node3D
var _amis: Control
var _trouves := {}
var _dernier: Button
var _liens: Array[Button] = []
var _nom: PackedStringArray
var _t := 0.0
func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	_nom = String(ProjectSettings.get_setting("application/config/name")).split(" ", true, 1)
	_fond = TextureRect.new()
	_fond.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_fond.texture = load(FOND)
	_fond.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_fond.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_fond.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_fond)
	avant = W.toile(Vector2.ZERO, _peindre)
	add_child(avant)
	_amis = W.toile(Vector2.ZERO, _peindre_amis)
	_amis.visible = false
	avant.add_child(_amis)
	refaire_liens()
	_animer.call_deferred()
## Aussi appele quand une partie a ete supprimee : « Continuer » suit la plus recente.
func refaire_liens() -> void:
	for b in _liens:
		avant.remove_child(b)
		b.queue_free()
	_liens.clear()
	var l := Save.list()
	var premier: Button
	var rester: Array = []
	if l:
		var d: Dictionary = l[0]
		premier = _lien("Continuer", resume(d), 356, menu.charger.bind(d.slot), true)
		rester = [["Nouvelle partie", menu.ouvrir.bind("partie")], ["Mes parties", menu.ouvrir.bind("parties")]]
	else:
		premier = _lien("Nouvelle partie", "Un monde tout neuf t'attend", 356, menu.ouvrir.bind("partie"), true)
		if Save.abimees:
			rester = [["Mes parties", menu.ouvrir.bind("parties")]]
	rester += [["Multijoueur", menu.ouvrir.bind("multi")], ["Réglages", menu.ouvrir.bind("reglages")], ["Aide", menu.ouvrir.bind("aide")], ["Quitter", func(): get_tree().quit()]]
	var y := 452.0
	var dernier := premier
	for e in rester:
		dernier = _lien(e[0], "", y, e[1], false)
		y += 56
	premier.focus_neighbor_top = premier.get_path_to(dernier)
	dernier.focus_neighbor_bottom = dernier.get_path_to(premier)
	_dernier = premier
	if avant.is_visible_in_tree():
		premier.grab_focus.call_deferred(true) # au clavier tout de suite, sans contour tant qu'on se sert de la souris
static func resume(d: Dictionary) -> String: ## « Jour 4, savane fauve, niveau 10 »
	var b := str(d.meta.get("biome", ""))
	return "Jour %d, %sniveau %d" % [int(d.meta.day), b.left(1).to_lower() + b.substr(1) + ", " if b != "" else "", int(d.niveau)]
func _lien(t: String, sous: String, y: float, f: Callable, fort: bool) -> Button:
	var b := Button.new()
	for e in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
		b.add_theme_stylebox_override(e, StyleBoxEmpty.new())
	b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	var z := 34.0 if fort else 28.0
	var g := 600 if fort else 500
	var w := maxf(So.larg(t, z, g), So.larg(sous, 19) if sous != "" else 0.0)
	b.position = Vector2(X - 16, y - 8)
	b.size = Vector2(w + 32, z * 1.2 + (43 if sous != "" else 16))
	b.pressed.connect(func(): _dernier = b; Sfx.play("valider" if fort else "clic"); f.call())
	for s in [b.focus_entered, b.focus_exited, b.mouse_entered, b.mouse_exited, b.button_down, b.button_up]:
		s.connect(b.queue_redraw)
	b.draw.connect(func():
		var ci := b.get_canvas_item()
		var r := Rect2(Vector2.ZERO, b.size)
		if b.is_hovered() or b.has_focus(true):
			So.pave(ci, r, Color(So.ENCRE, .16 if b.button_pressed else .10))
		if b.has_focus(true):
			So.pave(ci, r, Color(0, 0, 0, 0), So.COIN, 2)
		So.ecrit(ci, Vector2(16, 8), t, z, So.AMBRE if fort else So.ENCRE, 0, g)
		if sous != "":
			So.ecrit(ci, Vector2(16, 52), sous, 19, So.DOUX))
	avant.add_child(b)
	avant.move_child(b, _liens.size())
	_liens.append(b)
	return b
## Appele par le menu a chaque changement de taille.
func placer(z: Vector2) -> void:
	var ech := minf(z.x / 1600, z.y / 900)
	_z = z / ech
	avant.scale = Vector2.ONE * ech
	avant.size = _z
	avant.queue_redraw()
	_poser_amis()
func reprendre() -> void: ## retour d'un ecran : le lien qui l'avait ouvert
	if is_instance_valid(_dernier):
		_dernier.grab_focus(true)
func _peindre(t: Control) -> void:
	var ci := t.get_canvas_item()
	var arret := [[0.0, .86], [480.0, .74], [928.0, 0.0]] # degrade sombre a gauche
	for i in 2:
		var a := Color(.059, .067, .063, arret[i][1])
		var b := Color(a, arret[i + 1][1])
		RenderingServer.canvas_item_add_polygon(ci, PackedVector2Array([Vector2(arret[i][0], 0), Vector2(arret[i + 1][0], 0), Vector2(arret[i + 1][0], _z.y), Vector2(arret[i][0], _z.y)]), PackedColorArray([a, b, b, a]))
	for i in _nom.size():
		So.ecrit(ci, Vector2(X, 96.4 + i * 76), _nom[i], 76, So.ENCRE, 0, 700)
	So.ecrit(ci, Vector2(X, _z.y - 64), "Version %s" % Game.VERSION, 18, So.DOUX)

# ------------------------------------------------------------------ parties d'amis : la fenetre n'existe que s'il y en a
func parties(v: Dictionary) -> void:
	if v == _trouves:
		return
	_trouves = v
	var garde := ""
	for b in _amis.get_children():
		if b.has_focus():
			garde = b.get_meta("ip")
		b.free()
	var j := 0
	for ip in v.keys().slice(0, 3):
		var b := El.btn("Rejoindre", menu.rejoindre.bind(ip), false, 120)
		b.set_meta("ip", ip)
		b.disabled = not ouverte(v[ip])
		_amis.add_child(b)
		b.position = Vector2(216, 60 + j * 72)
		b.size = Vector2(120, 48)
		if ip == garde:
			b.grab_focus()
		j += 1
	if garde != "" and not v.has(garde):
		reprendre()
	_amis.visible = j > 0
	_poser_amis()
func _poser_amis() -> void:
	var n := mini(3, _trouves.size())
	_amis.size = Vector2(360, 64 + 72 * n)
	_amis.position = _z - Vector2(64, 48) - _amis.size
	_amis.queue_redraw()
static func de(nom: String) -> String: ## partie de Léo, partie d'Anna
	return ("d'" if W.sans_accent(nom.left(1)) in ["a", "e", "i", "o", "u", "y"] else "de ") + nom
static func nom_partie(e: Array) -> String: ## e : [hote, joueurs, version, partie]
	return e[3] if e[3] != "" else "Partie " + de(e[0])
static func ouverte(e: Array) -> bool:
	return str(e[2]) == Game.VERSION and int(e[1]) < Net.MAX
static func detail_partie(e: Array) -> String:
	if str(e[2]) != Game.VERSION:
		return "Version %s, pas la tienne" % e[2]
	if int(e[1]) >= Net.MAX:
		return "Complet"
	return "%d joueur%s sur %d" % [e[1], "s" if e[1] > 1 else "", Net.MAX]
func _peindre_amis(t: Control) -> void:
	var ci := t.get_canvas_item()
	So.pave(ci, Rect2(Vector2.ZERO, t.size), So.PETITE)
	So.ecrit(ci, Vector2(24, 16), "Parties d'amis", 18, So.DOUX)
	var j := 0
	for ip in _trouves.keys().slice(0, 3):
		var e: Array = _trouves[ip]
		So.ecrit(ci, Vector2(24, 58 + j * 72), So.court(nom_partie(e), 22, 184, 600), 22, So.ENCRE, 0, 600)
		So.ecrit(ci, Vector2(24, 88 + j * 72), So.court(detail_partie(e), 18, 184), 18, So.DOUX)
		j += 1

# ------------------------------------------------------------------ paysage vivant, derriere l'image figee
func _vivant() -> bool:
	return DisplayServer.get_name() != "headless" and int(Settings.v.qualite) > 0 and not Scene3D.lourd and RenderingServer.get_current_rendering_method() != "gl_compatibility"
func _animer() -> void:
	for i in 4: # le menu s'affiche d'abord, la scene se charge ensuite
		await get_tree().process_frame
		if not is_inside_tree():
			return
	if _vivant() and menu._charge == null:
		_scene = Scene3D.new()
		menu.add_child(_scene)
func arreter() -> void: ## avant une partie : le monde du menu laisse la place
	if is_instance_valid(_scene):
		_fond.modulate.a = 1
		_scene.free()
	_scene = null
func _process(dt: float) -> void:
	if _scene == null:
		return
	if Scene3D.lourd:
		_fond.modulate.a = move_toward(_fond.modulate.a, 1, dt)
		if _fond.modulate.a >= 1:
			arreter()
	elif _scene.pret and _fond.modulate.a > 0:
		_fond.modulate.a = move_toward(_fond.modulate.a, 0, minf(dt, .05) / 1.2)
	_fond.visible = _fond.modulate.a > 0
func _exit_tree() -> void:
	if is_instance_valid(_scene):
		_scene.queue_free()
