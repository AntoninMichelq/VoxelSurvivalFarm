extends Control
## Ecran de chargement : reste affiche tant que le sol autour du joueur n'est pas pret.
const Peau := preload("res://scripts/ui/skin.gd")
const W := preload("res://scripts/ui/w.gd")
const Aide := preload("res://scripts/ui/aide.gd")
var fini := false ## seul : affiche par le menu avant la creation des noeuds
var seul := false
var _t := 0.0
var _p := 0.0
var _c: int = randi() % 1000
func _ready() -> void:
	Peau.charger()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	theme = Peau.theme()
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	mouse_filter = MOUSE_FILTER_STOP
	z_index = 100
	process_mode = PROCESS_MODE_ALWAYS
	if get_tree().has_meta("conseil"):
		_c = int(get_tree().get_meta("conseil"))
	else:
		get_tree().set_meta("conseil", _c)
func _process(dt: float) -> void:
	_t += dt
	queue_redraw()
	if seul or fini:
		return
	var pret := true
	if Game.player and Game.world and Game.world.has_method("is_ready_at"):
		var o: Vector3 = Game.player.global_position
		var n := 0
		var l := [Vector3.ZERO, Vector3(40, 0, 0), Vector3(-40, 0, 0), Vector3(0, 0, 40), Vector3(0, 0, -40)]
		for v in l:
			n += int(Game.world.is_ready_at(o + v))
		pret = n == l.size()
		var but := n / float(l.size())
		if not pret and Game.world.has_method("progress"):
			but = clampf(Game.world.progress() * 1.4, but * .6, .94)
		_p = move_toward(_p, but, dt * 1.2)
	else:
		_p = minf(1, _p + dt)
	if (pret and _t > 1.0 and _p > .97) or _t > 45:
		fini = true
		mouse_filter = MOUSE_FILTER_IGNORE # le fondu ne retient pas les clics
		if get_tree().has_meta("conseil"):
			get_tree().remove_meta("conseil")
		var tw := create_tween()
		tw.tween_property(self, "modulate:a", 0.0, .7)
		tw.tween_callback(queue_free)
func _draw() -> void:
	if Peau.s.id == "sobre":
		load("res://scripts/ui/sobre_chargement.gd").dessine(self, _p, _c)
		return
	var ci := get_canvas_item() # une piste de traces avance
	var z := size
	Peau.P().fond_ecran(ci, z, _t)
	var t: Array = Peau.P().ecran_texte()
	var c := z * .5
	var n := 7
	for i in n:
		var a := clampf((_t * 1.6 - i * .5), 0, 1) if seul or _p <= 0 else clampf(_p * n - i + .4, .12, 1)
		var q := c + Vector2((i - (n - 1) * .5) * 74, -70 + (12 if i % 2 else -12))
		Peau.icone(ci, "patte", Rect2(q - Vector2(24, 24), Vector2(48, 48)), Color(t[0], a), .3)
	Peau.texte(ci, c + Vector2(0, 32), "Le monde prend forme", 44, t[0], 1, true, 10 if t[1].a > 0 else 0, t[1])
	Peau.jauge(ci, Rect2(c.x - 210, c.y + 62, 420, 14), _p, Peau.col("barre"))
	var m := preload("res://scripts/ui/sobre_aide.gd").touches(Aide.CONSEILS[_c % Aide.CONSEILS.size()][1])
	var y := z.y - 92
	var l := ""
	var li := []
	for e in m.split(" "):
		if Peau.largeur(l + " " + e, 19) > minf(z.x - 120, 760):
			li.append(l)
			l = e
		else:
			l = (l + " " + e).strip_edges()
	li.append(l)
	var arch: bool = Peau.s.id == "archipel"
	if arch: # le conseil sur une planche : du blanc sur les nuages se lirait mal
		var w: float = li.map(func(e): return Peau.largeur(e, 19)).max() + 56
		Peau.A().planche(ci, Rect2(c.x - w * .5, y - 31, w, li.size() * 27 + 20), "brun", 9)
	for e in li:
		Peau.texte(ci, Vector2(c.x, y), e, 19, t[0], 1, false, 7 if t[1].a > 0 and not arch else 0, t[1])
		y += 27
