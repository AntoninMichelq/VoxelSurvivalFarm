extends Node
## Menu principal : decor 3D vivant, parties, multijoueur, reglages, aide.
const Peau := preload("res://scripts/ui/skin.gd")
const W := preload("res://scripts/ui/w.gd")
const Hud := preload("res://scripts/ui/hud.gd")
const Archipel := preload("res://scripts/ui/menu_archipel.gd")
const Sobre := preload("res://scripts/ui/menu_sobre.gd")
const PORT_PRIS := "Impossible d'ouvrir la partie aux amis : le port %d est déjà pris, sans doute par une autre partie ouverte sur ce PC."
const ATTENTE := 10.0 ## secondes avant de renoncer a une connexion
const ECRANS := {"partie": preload("res://scripts/ui/partie.gd"), "parties": preload("res://scripts/ui/parties.gd"), "multi": preload("res://scripts/ui/multi.gd"), "reglages": preload("res://scripts/ui/reglages.gd"), "aide": preload("res://scripts/ui/aide.gd")}
var _couche := CanvasLayer.new()
var _racine: Control
var _decor: Node3D
var _decor_i := -1
var _ecran: Control
var ouvert := ""
var _col: Control ## boutons du menu ; le premier prend le focus
var _arch: Control ## menu compose d'un habillage : menu_sobre.gd ou menu_archipel.gd
var _msg := ""
var _msg_t := 0.0
var _mt: Control
var _charge: Control
var _t := 0.0
var _lg: Control
var _amis: Control
var _amis_v: VBoxContainer
var _trouves := {}
var joint := "" ## adresse en cours de connexion
var _joint_t := 0.0
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	Peau.charger()
	add_to_group("ui_peau")
	add_child(_couche)
	Hud.Affichage.appliquer(self)
	Settings.changed.connect(func(): Hud.Affichage.appliquer(self))
	Net.search(true)
	_batir()
	if get_tree().has_meta("menu_msg"):
		message(get_tree().get_meta("menu_msg"))
		get_tree().remove_meta("menu_msg")
	elif Save.abimees and not get_tree().has_meta("abimees_dit"): # une fois par lancement du jeu
		get_tree().set_meta("abimees_dit", true)
		message("La partie « %s » est abîmée : impossible de l'ouvrir." % Save.abimees[0] if Save.abimees.size() == 1 else "%d parties sont abîmées : impossible de les ouvrir." % Save.abimees.size())
func _exit_tree() -> void:
	Net.search(false)
func _batir() -> void:
	if _decor_i != Peau.i:
		if _decor:
			_decor.queue_free()
			_decor = null
		if Peau.s.id != "sobre": # le Sobre a son propre paysage
			_decor = load("res://scripts/ui/decor.gd").new()
			add_child(_decor)
		_decor_i = Peau.i
	if _racine:
		_racine.queue_free()
	_racine = Control.new()
	_racine.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_racine.theme = Peau.theme()
	_racine.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_racine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_couche.add_child(_racine)
	_couche.move_child(_racine, 0)
	_trouves = {}
	_arch = null
	if Peau.s.id == "sobre":
		_arch = Sobre.new()
		_arch.menu = self
		_racine.add_child(_arch)
		_col = _arch.avant
		_messages()
		return
	if Peau.s.id == "archipel":
		_arch = Archipel.new()
		_arch.menu = self
		_racine.add_child(_arch)
		_col = _arch
		_col.get_child(0).grab_focus.call_deferred()
		_messages()
		return
	var logo := W.toile(Vector2(10, 10), _logo)
	logo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_racine.add_child(logo)
	_lg = logo
	_col = W.vb(12)
	_racine.add_child(_col)
	var l := Save.list()
	if l:
		var d: Dictionary = l[0]
		_bouton("Continuer", "%s, jour %d, niveau %d" % [d.slot, int(d.meta.day), int(d.niveau)], "fleche", func(): charger(d.slot))
	_bouton("Nouvelle partie", "", "pousse", ouvrir.bind("partie"))
	if l or Save.abimees:
		_bouton("Parties sauvegardées", "", "sac", ouvrir.bind("parties"))
	_bouton("Multijoueur", "", "groupe", ouvrir.bind("multi"))
	_bouton("Réglages", "", "roue", ouvrir.bind("reglages"))
	_bouton("Aide", "", "parchemin", ouvrir.bind("aide"))
	_bouton("Quitter", "", "porte", func(): get_tree().quit())
	_col.get_child(0).grab_focus.call_deferred()
	_amis_v = W.vb(6)
	_amis = W.carte(_amis_v, "Parties trouvées", "groupe")
	_amis.add_theme_stylebox_override("panel", Peau.style("hud", 0, Vector4(26, 20, 26, 22)))
	_amis.visible = false
	_racine.add_child(_amis)
	for x in _amis.find_children("*", "Label", true, false) + _amis.find_children("*", "TextureRect", true, false):
		(x.add_theme_color_override.bind("font_color", Peau.col("hud")) if x is Label else x.set_modulate.bind(Peau.col("hud"))).call()
	_messages()
func _messages() -> void:
	_mt = W.toile(Vector2(10, 10), _dessine_msg)
	_mt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_racine.add_child(_mt)
	_racine.resized.connect(_placer)
	_placer.call_deferred()
## Bouton d'enseigne : pictogramme, titre et seconde ligne, peints dans la couleur de l'etat.
func _bouton(t: String, s: String, ic: String, f: Callable) -> void:
	var b := W.btn("", f)
	b.custom_minimum_size = Vector2(384, 78 if s != "" else 52)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_col.add_child(b)
	b.draw.connect(func():
		var ci := b.get_canvas_item(); var e := 2 if b.button_pressed else 1 if b.is_hovered() else 0; var c := Color(Peau.s.btn[e]); var y := b.size.y * .5; var g := 46.0 if Peau.s.id in ["cyanotype", "fossile"] else 24.0; Peau.icone(ci, ic, Rect2(g, y - 14, 28, 28), c); var z := 24.0; while Peau.largeur(t, z, Peau.police_bouton()) > 384 - g - 74: z -= .5
		Peau.texte(ci, Vector2(g + 44, y + 9 if s == "" else y + 2), t, z, c, 0, Peau.police_bouton()); if s != "": Peau.texte(ci, Vector2(g + 45, y + 23), s if s.length() < 36 else s.left(34) + "…", 14.5, Color(c, .9)))
func _placer() -> void:
	var z := _racine.size
	if z.x < 10:
		return
	if _arch:
		_arch.placer(z)
		return
	_col.reset_size()
	var h := _col.get_combined_minimum_size().y
	_col.position = Vector2(maxf(42, z.x * .05), minf(z.y * .40, z.y - h - 30))
	_lg.queue_redraw()
func _logo(t: Control) -> void:
	var ci := t.get_canvas_item()
	var n: PackedStringArray = String(ProjectSettings.get_setting("application/config/name")).split(" ", true, 1)
	var f := Peau.police_fenetre()
	var x := maxf(42, t.size.x * .05)
	var dispo := _col.position.y - 34
	var e: Array = {"archipel": ["#ff6a55", "#8edb3a", "#35190a"], "fossile": ["#efe3c6", "#ffc23d", "#14090c"], "cyanotype": ["#f4f9fb", "#f4f9fb", "#0c2f5e"], "cernes": ["#fbf8ee", "#f7941e", "#241409"], "balise": ["#ffd23f", "#f4f2e8", "#14150f"], "rupestre": ["#9a3519", "#231a14", "#f6ecd8"], "patchwork": ["#f2eee4", "#e2a62b", "#1b2947"], "lignes": ["#eb4a98", "#1fc46b", "#0b0d10"], "vitrail": ["#eaf1e4", "#f3b83c", "#0b0a12"], "sachets": ["#d92b22", "#d92b22", "#ffffff"]}.get(Peau.s.id, ["#f2f0ea", "#f2f0ea", "#17191a"])
	var z1 := clampf(dispo * .54, 40, 150) * (1.15 if Peau.s.id == "cyanotype" else .82 if Peau.s.id in ["patchwork"] else 1.0)
	var y := 22 + z1 * .82
	for i in n.size():
		var z := roundi(z1 if i == 0 else z1 * .74)
		var p := Vector2(x, y + (z1 * .84 if i == 1 else 0.0))
		var bord := roundi(z * .22)
		if Peau.s.id == "sachets":
			f.draw_string_outline(ci, p + Vector2(7, 8), n[i], HORIZONTAL_ALIGNMENT_LEFT, -1, z, bord, Color("#1b2a6b"))
		else:
			f.draw_string_outline(ci, p + Vector2(0, z * .06), n[i], HORIZONTAL_ALIGNMENT_LEFT, -1, z, bord, Color(0, 0, 0, .35))
		f.draw_string_outline(ci, p, n[i], HORIZONTAL_ALIGNMENT_LEFT, -1, z, bord, Color(e[2]))
		f.draw_string(ci, p, n[i], HORIZONTAL_ALIGNMENT_LEFT, -1, z, Color(e[i]))
	Peau.texte(ci, Vector2(t.size.x - 16, t.size.y - 14), "Version %s" % Game.VERSION, 14, Color.WHITE, 2, false, 6)
func _process(dt: float) -> void:
	_t += dt
	if _msg_t > 0:
		_msg_t -= dt
		_mt.queue_redraw()
	if joint != "":
		_joint_t += dt
		if _joint_t > ATTENTE:
			var a := joint
			annuler_connexion()
			message("Pas de réponse de %s. Vérifie l'adresse, et que ton ami a bien ouvert sa partie." % a)
	if fposmod(_t, 1.0) < dt: # parties du reseau local, en bas a droite
		var v := {}
		for ip in Net.found:
			if Time.get_ticks_msec() - Net.found[ip].t < 7000:
				v[ip] = [Net.found[ip].nom, Net.found[ip].joueurs, Net.found[ip].get("ver", Game.VERSION), Net.found[ip].get("partie", "")]
		if _arch:
			_arch.parties(v)
			return
		if v != _trouves:
			_trouves = v
			W.vider(_amis_v)
			for ip in v:
				var h := W.hb(12)
				var l := W.txt("%s  %d/%d" % [v[ip][0], v[ip][1], Net.MAX], 18, "hud")
				h.add_child(W.plein(l))
				h.add_child(W.btn("Rejoindre", rejoindre.bind(ip), "", "", 16))
				_amis_v.add_child(h)
		_amis.visible = not v.is_empty() and ouvert == ""
		_amis.custom_minimum_size.x = 340
		_amis.reset_size()
		_amis.position = _racine.size - _amis.size - Vector2(30, 48)
func _dessine_msg(t: Control) -> void:
	if _msg_t <= 0:
		return
	var ci := t.get_canvas_item()
	if Peau.s.id == "sobre":
		var So := Peau.So()
		var li := W.couper(_msg, 19, t.size.x - 88, So)
		var b := Rect2(0, 28, Array(li).reduce(func(m, e): return maxf(m, So.larg(e, 19)), 0.0) + 48, 31 + li.size() * 24)
		b.position.x = (t.size.x - b.size.x) * .5
		So.pave(ci, b, Color(So.PETITE, .94 * minf(1, _msg_t * 2)))
		for i in li.size():
			So.ecrit(ci, Vector2(t.size.x * .5, 44 + i * 24), li[i], 19, Color(So.ENCRE, minf(1, _msg_t * 2)), 1)
		return
	var l := W.couper(_msg, 19, t.size.x - 116)
	var w: float = Array(l).reduce(func(m, e): return maxf(m, Peau.largeur(e, 19)), 0.0) + 76
	var r := Rect2((t.size.x - w) * .5, 24, w, 34 + l.size() * 24)
	Peau.boite(ci, r, "hud")
	for i in l.size():
		Peau.texte(ci, Vector2(t.size.x * .5, 59 + i * 24), l[i], 19, Peau.col("hud"), 1)
## Appele par main.gd (connexion perdue, version differente...).
func message(t: String) -> void:
	_msg = t
	_msg_t = 7.0
	joint = ""
	if _charge:
		_charge.queue_free()
		_charge = null
	if ouvert == "multi" and _ecran.has_method("info"):
		_ecran.info(t, true)
		if Peau.s.id == "sobre":
			_msg_t = .01 # deja ecrit dans l'ecran
	if _racine:
		_racine.visible = true
func repeindre() -> void:
	var o := ouvert
	if _ecran:
		_ecran.queue_free()
		_ecran = null
		ouvert = ""
	_batir()
	if o != "":
		ouvrir.call_deferred(o)
func ouvrir(n: String) -> void:
	if _ecran:
		_ecran.queue_free()
	ouvert = n
	var propre := "res://scripts/ui/sobre_%s.gd" % n
	_ecran = (load(propre) if Peau.s.id == "sobre" and ResourceLoader.exists(propre) else ECRANS[n]).new()
	if _ecran.get("menu") == null and "menu" in _ecran:
		_ecran.menu = self
	_ecran.fermee.connect(func(): _ferme.call_deferred())
	_couche.add_child(_ecran)
	_couche.move_child(_ecran, 1)
	_col.visible = false
	Sfx.play("ouvrir", -2)
func _ferme() -> void:
	if _ecran:
		_ecran.queue_free()
		_ecran = null
	var etait := ouvert
	ouvert = ""
	_col.visible = true
	if joint != "":
		annuler_connexion()
	if etait == "parties" and Peau.s.id != "sobre": # « Continuer » suit les parties supprimees
		_batir()
	if _arch and _arch.has_method("reprendre"):
		_arch.reprendre()
	elif _col.get_child_count():
		_col.get_child(0).grab_focus()
	Sfx.play("fermer", -2)
func _input(e: InputEvent) -> void:
	if e.is_action_pressed("pause") and not e.is_echo() and ouvert != "" and _charge == null:
		if _ecran.get("_attend") != null and _ecran._attend != "":
			return
		_ferme()
		get_viewport().set_input_as_handled()

# ------------------------------------------------------------------ lancement, derriere l'ecran de chargement
func _attendre(f: Callable, echec: String) -> void:
	if _charge:
		return
	_charge = load("res://scripts/ui/chargement.gd").new()
	_charge.seul = true
	_couche.add_child(_charge)
	for i in 3:
		await get_tree().process_frame
	if _arch and _arch.has_method("arreter"):
		_arch.arreter()
	if not f.call():
		Net.search(true)
		message(echec)
func _main() -> Node:
	return get_tree().get_first_node_in_group("main")
func nouvelle(nom: String, graine: int, diff: int, amis: bool) -> void:
	var base := nom.strip_edges().validate_filename().replace(".", " ").strip_edges().left(28)
	if base == "" or base.to_lower().begins_with("invite_") or base.to_lower() == "invite":
		base = "Ma ferme"
	if base.to_upper() in ["CON", "PRN", "AUX", "NUL"] or (base.length() == 4 and base.left(3).to_upper() in ["COM", "LPT"] and base.right(1).is_valid_int()): # noms interdits par Windows
		base = "Ferme " + base
	var s := base
	var n := 2
	var pris := Save.list().map(func(e): return String(e.slot).to_lower()) + Save.abimees.map(func(e): return e.to_lower())
	while s.to_lower() in pris:
		s = "%s %d" % [base, n]
		n += 1
	Settings.put("difficulte", diff)
	Net.search(false)
	_attendre(func(): return _main().new_game(s, graine, amis), PORT_PRIS % Net.PORT)
func charger(slot: String, amis := false) -> void:
	var lisible := false
	for e in Save.list():
		if e.slot == slot:
			lisible = true
			Settings.put("difficulte", clampi(int(e.meta.get("difficulte", 1)), 0, 3))
	if not lisible:
		message("La partie « %s » est illisible : son fichier est abîmé ou a disparu." % slot)
		return
	Net.search(false)
	_attendre(func(): return _main().load_game(slot, amis), PORT_PRIS % Net.PORT)
func rejoindre(ip: String) -> void:
	ip = ip.strip_edges().trim_prefix("http://").trim_suffix("/")
	if ip.count(":") == 1: # « 192.168.1.20:24545 » : le port est toujours le meme
		ip = ip.get_slice(":", 0)
	if joint != "":
		Net.close()
	joint = ip
	_joint_t = 0
	if ouvert == "multi" and _ecran.has_method("info"):
		_ecran.info("Connexion à %s…" % ip, false)
	else:
		message("Connexion à %s…" % ip)
		joint = ip
		_msg_t = ATTENTE
	if ip == "" or not Net.join(ip):
		Net.close()
		message("L'adresse « %s » est introuvable. Elle ressemble à 192.168.1.20." % ip)
func annuler_connexion() -> void:
	joint = ""
	_msg_t = minf(_msg_t, .3)
	Net.close()
