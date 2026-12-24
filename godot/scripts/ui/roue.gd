extends Control
## Roue des ordres : la souris ou les touches 1 a 5 choisissent, l'ordre part quand on relache « siffler ». Le jeu continue dessous.
const Peau := preload("res://scripts/ui/skin.gd")
const So := preload("res://scripts/ui/sobre.gd")
const A := preload("res://scripts/ui/archipel.gd")
const B := preload("res://scripts/ui/betes.gd")
const ORDRES := ["suivre", "rester", "garder", "attaquer", "libre"]
const R := 212.0
const TROU := 84.0
var hud: Node
var _i := -1 ## ordre choisi
var _m := Vector2.ZERO ## chemin de la souris depuis l'ouverture
var _qui := [] ## fiches concernees
var _seule := false ## une seule bete : celle que l'on vise
var _cible := 0
var _nom_c := ""
var _t := 0.0
func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	var c := B.visee()
	var f: Dictionary = B.D().fiche_de(c.id) if c else {}
	if B.D().a_moi(f):
		_qui = [f]
		_seule = true
	else:
		_qui = B.proches(B.D().SIFFLE if B.compte("sifflet") else 9.0)
		if c and f.is_empty():
			_cible = c.id
			_nom_c = c.title()
	modulate.a = 0
	create_tween().tween_property(self, "modulate:a", 1.0, .08)
	Sfx.play("clic", -10)
func _input(e: InputEvent) -> void: ## la vue ne tourne pas et la case en main ne change pas tant que la roue est la
	if e is InputEventMouseMotion:
		_m = (_m + e.relative).limit_length(130)
		if _m.length() > 34:
			_choisir(posmod(roundi((_m.angle() + PI / 2) / (TAU / ORDRES.size())), ORDRES.size()))
	elif e is InputEventMouseButton and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		if e.pressed:
			_choisir(posmod((_i if _i >= 0 else (-1 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else 0)) + (1 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1), ORDRES.size()))
	else:
		for k in ORDRES.size():
			if e.is_action_pressed("case_%d" % (k + 1)):
				_m = Vector2.ZERO
				_choisir(k)
				get_viewport().set_input_as_handled()
		return
	get_viewport().set_input_as_handled()
func _choisir(k: int) -> void:
	if k == _i:
		return
	_i = k
	Sfx.play("clic", -12, 1.3)
	queue_redraw()
func _process(dt: float) -> void:
	_t += dt
	if Game.player == null or Game.player.dead or Game.ui_open:
		fermer(false)
	elif _t > .1 and not Input.is_action_pressed("siffler") and DisplayServer.get_name() != "headless": # relachee sans que personne ne le dise
		_t = -9.0
		hud._roue(false)
func fermer(ok := true) -> void: ## ok : donne l'ordre choisi
	if is_queued_for_deletion():
		return
	if ok and _i >= 0:
		_qui = _qui.filter(func(f): return B.D().fiches.has(f.cid))
		if not Game.creatures.list.has(_cible):
			_cible = 0
		var r := B.ordonner(_qui, ORDRES[_i], _cible)
		if r != "":
			Game.toast.emit(r, "mal")
		elif B.compte("sifflet") > 0:
			Game.player.actions.coup_de_sifflet(true)
	hud.roue = null
	queue_free()

# ------------------------------------------------------------------ dessin
func _txt(ci: RID, p: Vector2, t: String, z: float, c: Color, al := 1, gras := false) -> void:
	if Peau.s.id == "sobre": So.ecrit(ci, p, t, z, c, al, 600 if gras else 500)
	elif Peau.s.id == "archipel": A.ecrit(ci, p, t, z, c, al, gras)
	else: Peau.texte(ci, p + Vector2(0, z), t, z, c, al, gras)
func _arc(a0: float, a1: float, r0: float, r1: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for k in 21: p.append(Vector2.from_angle(lerpf(a0, a1, k / 20.0)) * r1)
	for k in 21: p.append(Vector2.from_angle(lerpf(a1, a0, k / 20.0)) * r0)
	return p
func _draw() -> void:
	var ci := get_canvas_item()
	var ar: bool = Peau.s.id == "archipel"
	var fond := Color(.059, .067, .063, .74) if not ar else Color(A.BRUN, .82)
	var clair := So.ENCRE if not ar else Color.WHITE
	var doux := So.DOUX if not ar else A.CREME
	var c := size * .5
	var k := minf(1.0, size.y / 560.0)
	draw_set_transform(c, 0, Vector2(k, k))
	var n := ORDRES.size()
	for i in n:
		var a := -PI / 2 + i * TAU / n
		var g := .018
		var ok: bool = not _qui.is_empty() and (ORDRES[i] != "attaquer" or _cible != 0)
		var p := _arc(a - PI / n + g, a + PI / n - g, TROU, R)
		draw_colored_polygon(p, Color(clair, .92) if i == _i and ok else fond.lightened(.12) if i == _i else fond)
		var o := Vector2.from_angle(a) * (R + TROU) * .5
		var e: Color = (So.SOMBRE if not ar else A.BRUN) if i == _i and ok else clair if ok else Color(doux, .55)
		Peau.icone(ci, B.PICTOS[ORDRES[i]], Rect2(o + Vector2(-15, -30), Vector2(30, 30)), e)
		_txt(ci, o + Vector2(0, 3), B.D().ORDRES[ORDRES[i]], 18, e, 1, true)
		_txt(ci, Vector2.from_angle(a) * (R - 15) - Vector2(0, 10), str(i + 1), 17, Color(e, .75))
	draw_circle(Vector2.ZERO, TROU - 5, Color(fond, .97))
	var l := [str(_qui.size()), "compagnon%s" % ("s" if _qui.size() > 1 else "")] if not _seule else [_qui[0].nom, "niveau %d" % _qui[0].niv]
	if _qui.is_empty():
		l = ["Personne", "autour de toi"]
	var z := 24.0
	while z > 17 and (So.larg(l[0], z, 600) if not ar else A.larg(l[0], z)) > 142: z -= 1
	_txt(ci, Vector2(0, -26), l[0] if (So.larg(l[0], z, 600) if not ar else A.larg(l[0], z)) <= 146 else So.court(l[0], z, 142, 600), z, clair, 1, true)
	_txt(ci, Vector2(0, 4), l[1], 17, doux)
	# la phrase dessous dit ce qui va se passer
	var s: String = "Relâche %s pour annuler" % Settings.key_name("siffler").to_lower() if _i < 0 else ""
	if _i >= 0:
		s = {"suivre": "Te suivre partout", "rester": "Rester là où ils sont", "garder": "Garder cet endroit", "libre": "Se promener autour", "attaquer": "Attaquer : %s" % _nom_c if _cible else "Vise une bête sauvage pour l'attaquer"}[ORDRES[_i]]
		if _qui.size() == 1 and ORDRES[_i] == "rester": s = "Rester là où elle est"
	var w: float = (So.larg(s, 19, 600) if not ar else A.larg(s, 19, false)) + 32
	So.pave(ci, Rect2(-w * .5, R + 16, w, 38), fond)
	_txt(ci, Vector2(0, R + 24), s, 19, clair, 1, not ar)
