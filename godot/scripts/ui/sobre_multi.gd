extends "res://scripts/ui/sobre_ecran.gd"
## Multijoueur : rejoindre a gauche (reseau local, adresse), heberger a droite.
const Menu := preload("res://scripts/ui/menu_sobre.gd")
var _ip: LineEdit
var _v: VBoxContainer
var _i: Label
var _ok: Button
var _vu := {"?": 0}
var _t := 0.0
var _hote := "" ## partie a ouvrir ; "" = une nouvelle
func _regler() -> void:
	super()
	nom = "multi"
	titre = "Multijoueur"
func _construire() -> void:
	poser(El.txt("Ton nom", 19, So.DOUX), Rect2(64, 124, 440, 24))
	var n := El.champ(Settings.v.nom, "Survivant", 20)
	n.text_changed.connect(func(t): Settings.put("nom", t.strip_edges() if t.strip_edges() != "" else "Survivant"))
	poser(n, Rect2(64, 154, 440, 48))
	poser(El.txt("Rejoindre", 24, So.ENCRE, 600), Rect2(64, 236, 400, 30))
	_v = W.vb(6)
	defiler(_v, Rect2(60, 276, 660, 380))
	_i = El.para("", 640, 19, So.ENCRE)
	_i.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	poser(_i, Rect2(64, 676, 640, 56))
	poser(El.txt("Adresse de ton ami", 19, So.DOUX), Rect2(64, 752, 440, 24))
	_ip = El.champ("", "192.168.1.20", 80)
	_ip.text_submitted.connect(func(_x): _aller())
	poser(_ip, Rect2(64, 788, 440, 48))
	_ok = El.btn("Rejoindre", _aller, true)
	poser(_ok, Rect2(520, 788, 184, 48))
	poser(El.fil(712), Rect2(738, 124, 1, 712))
	var x := 772.0
	poser(El.txt("Héberger", 24, So.ENCRE, 600), Rect2(x, 120, 400, 30))
	poser(El.para("Jusqu'à %d joueurs. Sur le même réseau, tes amis te trouvent tout seuls. Par Internet, ouvre le port UDP %d sur ta box et donne-leur ton adresse." % [Net.MAX, Net.PORT], 764), Rect2(x, 158, 764, 60))
	var l := W.vb(6)
	defiler(l, Rect2(x - 4, 232, 772, 460))
	var gr := ButtonGroup.new()
	var liste := [["", "Nouvelle partie", "Un monde tout neuf"]]
	for e in Save.list():
		liste.append([e.slot, e.slot, Menu.resume(e)])
	if liste.size() > 1:
		_hote = liste[1][0]
	for e in liste:
		var b := El.entree("", func(): _hote = e[0], gr, e[0] == _hote, Vector2(0, 68), func(ci: RID, q: Button):
			So.ecrit(ci, Vector2(16, 10), So.court(e[1], 20, q.size.x - 32, 600), 20, So.ENCRE, 0, 600)
			So.ecrit(ci, Vector2(16, 36), So.court(e[2], 18, q.size.x - 32), 18, So.DOUX))
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		l.add_child(b)
	var a := adresse()
	poser(El.txt("Ton adresse sur ce réseau : %s" % a if a != "" else "Aucun réseau trouvé : tes amis ne pourront pas te rejoindre.", 19, So.DOUX), Rect2(x, 752, 764, 24))
	poser(El.btn("Héberger", _heberger, true), Rect2(x, 788, 304, 48))
	_ip.grab_focus.call_deferred()
static func adresse() -> String:
	var l := Array(IP.get_local_addresses()).filter(func(a): return a.count(".") == 3 and not a.begins_with("127.") and not a.begins_with("169.254."))
	l.sort_custom(func(a, b): return int(a.begins_with("192.168.")) > int(b.begins_with("192.168.")))
	return l[0] if l else ""
func _heberger() -> void:
	if _hote != "":
		menu.charger(_hote, true)
		return
	menu.ouvrir("partie")
	for b in menu._ecran.find_children("*", "Button", true, false):
		if b is El.Bascule:
			b.button_pressed = true
func info(t: String, mal: bool) -> void:
	_i.text = t
	_i.add_theme_color_override("font_color", So.DANGER if mal else So.ENCRE)
	_ok.text = "Rejoindre" if mal or menu.joint == "" else "Annuler"
func _aller() -> void:
	if menu.joint != "":
		menu.annuler_connexion()
		info("Connexion annulée.", false)
		return
	if _ip.text.strip_edges() == "":
		info("Écris d'abord l'adresse de ton ami.", true)
		_ip.grab_focus()
		return
	menu.rejoindre(_ip.text)
func _process(dt: float) -> void:
	super(dt)
	_t -= dt
	if _t > 0:
		return
	_t = .5
	var v := {}
	for ip in Net.found:
		var e: Dictionary = Net.found[ip]
		if Time.get_ticks_msec() - e.t < 7000:
			v[ip] = [e.nom, e.joueurs, e.get("ver", Game.VERSION), e.get("partie", "")]
	if v == _vu:
		return
	_vu = v
	var garde := ""
	for b in _v.find_children("*", "Button", true, false):
		if b.has_focus():
			garde = b.get_meta("ip")
	W.vider(_v)
	if v.is_empty():
		_v.add_child(El.para("Aucune partie trouvée sur ton réseau. La recherche continue.", 0))
	for ip in v:
		var b := El.btn("Rejoindre", menu.rejoindre.bind(ip), false, 136)
		b.set_meta("ip", ip)
		b.disabled = not Menu.ouverte(v[ip])
		var h := W.hb(16)
		h.custom_minimum_size.y = 68
		var g := W.vb(2)
		g.alignment = BoxContainer.ALIGNMENT_CENTER
		g.add_child(El.txt(So.court(Menu.nom_partie(v[ip]), 20, 460, 600), 20, So.ENCRE, 600))
		g.add_child(El.txt(So.court("Chez %s, %s" % [v[ip][0], Menu.detail_partie(v[ip]).left(1).to_lower() + Menu.detail_partie(v[ip]).substr(1)], 18, 460), 18, So.DOUX))
		h.add_child(W.plein(g, true, false))
		g.size_flags_vertical = SIZE_FILL
		b.size_flags_vertical = SIZE_SHRINK_CENTER
		h.add_child(b)
		_v.add_child(h)
		_v.add_child(El.trait_())
		if ip == garde:
			b.grab_focus()
