extends CanvasLayer
## Interface en jeu : affichage permanent (hud_vue.gd), panneaux, touches, exploration de la carte.
const Peau := preload("res://scripts/ui/skin.gd")
const W := preload("res://scripts/ui/w.gd")
const PANNEAUX := {"inventaire": preload("res://scripts/ui/inventaire.gd"), "competences": preload("res://scripts/ui/competences.gd"), "carte": preload("res://scripts/ui/carte.gd"), "journal": preload("res://scripts/ui/journal.gd"), "construire": preload("res://scripts/ui/construire.gd"), "coffre": preload("res://scripts/ui/coffre.gd"), "comptoir": preload("res://scripts/ui/comptoir.gd"), "pause": preload("res://scripts/ui/pause.gd"), "reglages": preload("res://scripts/ui/reglages.gd"), "aide": preload("res://scripts/ui/aide.gd"), "mort": preload("res://scripts/ui/mort.gd"), "ecriteau": preload("res://scripts/ui/sobre_ecriteau.gd"), "compagnons": preload("res://scripts/ui/compagnons.gd"), "carnet": preload("res://scripts/ui/sobre_carnet.gd")}
const ARCHIPEL := {"inventaire": preload("res://scripts/ui/inventaire_archipel.gd"), "competences": preload("res://scripts/ui/arbre_archipel.gd")} ## ecrans composes pour l'habillage par defaut
const VUS := {"inventaire": "inventaire", "competences": "competences", "carte": "carte", "journal": "journal", "construire": "construire", "compagnons": "compagnons", "carnet": "carnet"}
var vies := {} ## ami -> vie de 0 a 1, envoyee par chacun quand elle change
var _vie_dite := -1.0
var _vie_t := 0.0
var explore := {} ## Vector2i (64 m) -> true
var reperes: Array = [] ## {x, z, c}
var sac_mort: Variant = null
var panneau: Control
var ouvert := ""
var _args := {}
var vue: Control
var _nuit: ColorRect
var _charge: Control
var _pret := false
var _t := 0.0
var _saisie := false
func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("ui_peau")
	Peau.charger()
	Affichage.appliquer(self)
	Save.register("carte", _garder, _rendre, true)
	_batir()
	_brancher()
	_charge = load("res://scripts/ui/chargement.gd").new()
	add_child(_charge)
	Game.ui_open = true
func _garder() -> Dictionary:
	return {"explore": explore.keys(), "reperes": reperes.duplicate(true), "sac": sac_mort}
func _rendre(v: Variant) -> void:
	explore.clear()
	for k in v.get("explore", []):
		explore[k] = true
	reperes = v.get("reperes", []).duplicate(true)
	sac_mort = v.get("sac")
func _batir() -> void:
	if vue:
		vue.queue_free()
	vue = load("res://scripts/ui/hud_sobre.gd" if Peau.s.id == "sobre" else "res://scripts/ui/hud_vue.gd").new()
	vue.hud = self
	add_child(vue)
	move_child(vue, 0)
	if _nuit == null:
		_nuit = ColorRect.new()
		_nuit.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_nuit.color = Color(.01, .01, .03, 0)
		_nuit.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_nuit.z_index = 90
		var t := W.toile(Vector2.ZERO, _dessine_nuit)
		t.set_anchors_preset(Control.PRESET_FULL_RECT)
		_nuit.add_child(t)
		add_child(_nuit)
func repeindre() -> void:
	var o := ouvert
	var a := _args
	vue.fermer_saisie()
	_batir()
	if o != "":
		_fermer_panneau()
		ouvrir.call_deferred(o, a)
func _brancher() -> void:
	Game.event.connect(_evenement)
	Settings.changed.connect(func(): Affichage.appliquer(self))
	var p := Game.player
	if p == null:
		return
	for s in ["inv_changed", "quest_changed", "craft_changed"]:
		if p.has_signal(s):
			p.connect(s, _change)
	if p.has_signal("stats_changed"):
		p.stats_changed.connect(_stats)
	if p.has_signal("died"):
		p.died.connect(_mort)
	if p.has_signal("respawned"):
		p.respawned.connect(func(): if ouvert == "mort": fermer())
func _mort(_pourquoi: String) -> void:
	if int(Settings.v.difficulte) > 0:
		sac_mort = Game.player.global_position
	ouvrir.call_deferred("mort")
var _change_attend := false
var _sig := []
func _stats() -> void: ## emis plusieurs fois par seconde : seuls ces changements touchent les panneaux
	var p := Game.player
	var v := [p.level, p.gold, p.points, p.skills.hash()]
	if v != _sig:
		_sig = v
		_change()
func _change() -> void:
	_change_attend = panneau != null
## Reconstruire un panneau pendant un clic ferait perdre ce clic : on attend que le bouton soit relache.
func _rafraichir() -> void:
	if not _change_attend or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		return
	_change_attend = false
	if not is_instance_valid(panneau):
		return
	var f := get_viewport().gui_get_focus_owner()
	var o: Vector2 = f.get_global_rect().get_center() if f is Button else Vector2.INF
	panneau.maj()
	if o == Vector2.INF:
		return
	for k in 2:
		await get_tree().process_frame
	if not is_instance_valid(panneau) or get_viewport().gui_get_focus_owner() != null:
		return
	var mieux: Button = null # le bouton en main a ete reconstruit : on reprend le plus proche
	for b in panneau.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and not b.disabled and b.focus_mode == Control.FOCUS_ALL and (mieux == null or b.get_global_rect().get_center().distance_to(o) < mieux.get_global_rect().get_center().distance_to(o)):
			mieux = b
	if mieux:
		mieux.grab_focus()
func _evenement(n: String, d: Dictionary) -> void:
	match n:
		"open_chest":
			ouvrir("coffre", d)
		"open_shop":
			ouvrir("comptoir", d)
		"open_station":
			ouvrir("inventaire", d)
		"open_sign":
			ouvrir("ecriteau", d)
		"open_pet":
			ouvrir("compagnons", d)
		"roue":
			_roue(d.get("on", false))
		"sleeping":
			_dormir(d.get("on", false))
		"slept":
			_dormir(false)
var roue: Control
func _roue(on: bool) -> void: ## ordres aux compagnons, tant que « siffler » est maintenu
	if not on:
		if roue: roue.fermer()
	elif roue == null and _pret and ouvert == "" and not _dort and Game.dressage and Game.player and not Game.player.dead:
		roue = preload("res://scripts/ui/roue.gd").new()
		roue.hud = self
		add_child(roue)
		move_child(roue, _nuit.get_index())
func _dessine_nuit(t: Control) -> void:
	if not _dort:
		return
	var o := t.size * .5
	Peau.texte(t.get_canvas_item(), o, "Tu dors…", 40, Color("#e8edf7"), 1, true)
	Peau.texte(t.get_canvas_item(), o + Vector2(0, 38), "Appuie sur une touche pour te lever", 17, Color(1, 1, 1, .7), 1)
var _dort := false
func _dormir(on: bool) -> void:
	if on == _dort:
		return
	_dort = on
	if on:
		_fermer_panneau()
	Game.ui_open = on or ouvert != ""
	vue.sommeil = on
	_nuit.get_child(0).queue_redraw()
	create_tween().tween_property(_nuit, "color:a", .93 if on else 0.0, 1.4 if on else 1.8)

# ------------------------------------------------------------------ panneaux
func toggle(n: String, a := {}) -> void:
	if ouvert == n:
		fermer()
	else:
		ouvrir(n, a)
func ouvrir(n: String, a := {}) -> void:
	if not PANNEAUX.has(n) or Game.player == null or (Game.player.dead and not n in ["mort", "pause", "reglages", "aide"]) or _dort:
		return
	var de := ouvert
	_fermer_panneau()
	_args = a.duplicate()
	if n in ["reglages", "aide"] and not _args.has("retour"):
		_args.retour = de if de in ["pause", "mort"] else ""
	ouvert = n
	vue.fermer_saisie()
	panneau = _ecran(n).new()
	panneau.hud = self
	panneau.args = _args
	add_child(panneau)
	move_child(panneau, _nuit.get_index())
	Game.ui_open = true
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	vue.masquer(n != "mort" or true)
	Sfx.play("ouvrir", -2)
	_arret()
## Chaque habillage peut avoir ses propres ecrans : sobre_<nom>.gd pour le sobre, a defaut l'ecran commun.
func _ecran(n: String) -> GDScript:
	var p := "res://scripts/ui/sobre_%s.gd" % n
	if Peau.s.id == "sobre" and ResourceLoader.exists(p):
		return load(p)
	return ARCHIPEL[n] if Peau.s.id == "archipel" and ARCHIPEL.has(n) else PANNEAUX[n]
func _fermer_panneau() -> void:
	if panneau:
		panneau.queue_free()
		panneau = null
	ouvert = ""
	_arret()
func fermer() -> void:
	var r: String = _args.get("retour", "") if ouvert in ["reglages", "aide"] else ""
	var etait := ouvert
	if etait == "mort" and Game.player and Game.player.dead:
		return
	_fermer_panneau()
	_args = {}
	if Game.player and Game.player.dead and etait != "mort":
		ouvrir("mort")
		return
	if r != "":
		ouvrir(r)
		return
	Game.ui_open = false
	vue.masquer(false)
	Sfx.play("coffre_ferme" if etait == "coffre" else "fermer", -2)
	if DisplayServer.get_name() != "headless" and _pret:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
func _arret() -> void:
	get_tree().paused = not Net.online and ouvert in ["pause", "reglages", "aide"]
func quitter(jeu: bool) -> bool: ## faux si la partie n'a pas pu etre enregistree : un second appel quitte quand meme
	var m := get_tree().get_first_node_in_group("main")
	if m == null or not m.enregistre():
		return false
	get_tree().paused = false
	if jeu:
		get_tree().quit()
	else:
		m.stop.call_deferred(false)
	return true
func message(t: String) -> void:
	Game.toast.emit(t, "info")
func _input(e: InputEvent) -> void:
	if not _pret or not Game.running or not e.is_pressed() or e.is_echo():
		return
	if vue.saisit():
		if e.is_action_pressed("pause"):
			vue.fermer_saisie()
			get_viewport().set_input_as_handled()
		return
	var foc := get_viewport().gui_get_focus_owner()
	if foc is LineEdit and not e.is_action("pause"):
		return
	if panneau and panneau.get("_attend") != null and panneau._attend != "":
		return
	if _dort:
		if e is InputEventKey:
			Game.structures.wake()
			get_viewport().set_input_as_handled()
			return
	if e.is_action_pressed("pause"):
		if ouvert != "":
			fermer()
		else:
			ouvrir("pause")
		get_viewport().set_input_as_handled()
		return
	if ouvert in ["pause", "reglages", "aide", "mort"]:
		return
	if e.is_action_pressed("interagir") and ouvert in ["coffre", "comptoir", "inventaire"]:
		fermer()
		get_viewport().set_input_as_handled()
		return
	for a in VUS:
		if e.is_action_pressed(VUS[a]):
			toggle(a) if not (ouvert in ["coffre", "comptoir"]) else fermer()
			get_viewport().set_input_as_handled()
			return
	if ouvert == "" and (e.is_action_pressed("discuter") or (Net.online and e is InputEventKey and e.keycode == KEY_ENTER)):
		vue.ouvrir_saisie()
		get_viewport().set_input_as_handled()

# ------------------------------------------------------------------ exploration et points d'interet
func vu(m: Vector2) -> bool:
	return explore.has(Vector2i((m / 64.0).floor()))
func points() -> Array: ## {p: Vector2, ic, c, n}
	var l := []
	var p := Game.player
	if p == null:
		return l
	if p.spawn_point != Vector3.INF:
		l.append({"p": Vector2(p.spawn_point.x, p.spawn_point.z), "ic": "maison", "c": Color("#7fd68a")})
	if sac_mort is Vector3:
		l.append({"p": Vector2(sac_mort.x, sac_mort.z), "ic": "butin", "c": Color("#ff7a5c")})
	return l
func _process(dt: float) -> void:
	_rafraichir()
	if not Game.running or Game.player == null:
		return
	if not _pret:
		if is_instance_valid(_charge) and _charge.fini:
			_pret = true
			Game.ui_open = ouvert != ""
			vue.annoncer()
		else:
			Game.ui_open = true
		return
	_t -= dt
	if _t > 0:
		return
	_t = .5
	_dire_vie()
	var q: Vector3 = Game.player.global_position
	var k := Vector2i(floori(q.x / 64), floori(q.z / 64))
	for x in range(-2, 3):
		for y in range(-2, 3):
			if x * x + y * y <= 5:
				explore[k + Vector2i(x, y)] = true
	if sac_mort is Vector3 and not Game.player.dead and q.distance_to(sac_mort) < 3.5:
		sac_mort = null
func _exit_tree() -> void:
	get_tree().paused = false
func _dire_vie() -> void: ## la vie de chacun, pour la tete des amis
	if not Net.online:
		return
	var p := Game.player
	var v: float = 0.0 if p.dead else clampf(p.hp / maxf(1, p.max_hp), .01, 1)
	_vie_t -= .5
	if absf(v - _vie_dite) < .01 and _vie_t > 0:
		return
	_vie_dite = v
	_vie_t = 5.0
	var prets = Game.players_root.get("_ready_peers")
	for id in prets if prets is Dictionary else {}:
		if id != Net.me():
			_vie_de.rpc_id(id, v)
@rpc("any_peer", "unreliable") func _vie_de(v: float) -> void:
	vies[multiplayer.get_remote_sender_id()] = clampf(v, 0, 1)

## Reglages d'ecran, partages avec le menu.
class Affichage:
	static func appliquer(n: Node) -> void:
		var w := n.get_window()
		var f: float = clampf(Settings.v.interface, .8, 1.4)
		if not is_equal_approx(w.content_scale_factor, f):
			w.content_scale_factor = f
		if DisplayServer.get_name() == "headless":
			return
		var m := DisplayServer.window_get_mode()
		var plein: bool = m in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]
		if plein != bool(Settings.v.plein_ecran):
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if Settings.v.plein_ecran else DisplayServer.WINDOW_MODE_WINDOWED)
		var vs := DisplayServer.VSYNC_ENABLED if Settings.v.vsync else DisplayServer.VSYNC_DISABLED
		if DisplayServer.window_get_vsync_mode() != vs:
			DisplayServer.window_set_vsync_mode(vs)
