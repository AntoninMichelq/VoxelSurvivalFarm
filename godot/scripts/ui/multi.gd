extends "res://scripts/ui/fenetre.gd"
## Multijoueur : heberger, rejoindre par adresse ou depuis la liste du reseau local.
var menu: Node
var _ip: LineEdit
var _v: VBoxContainer
var _i: Label
var _vu := {"?": 0}
var _t := 0.0
func _regler() -> void:
	nom = "multi"
	titre = "Multijoueur"
	icone = "groupe"
	taille = Vector2(1140, 660)
func _construire() -> void:
	var n := W.hb(12)
	corps.add_child(n)
	n.add_child(W.txt("Ton nom", 18))
	n.add_child(W.champ(Settings.v.nom, "Survivant", func(t): Settings.put("nom", t.strip_edges().left(20) if t.strip_edges() != "" else "Survivant")))
	_i = W.txt("", 17, "accent")
	n.add_child(W.plein(_i))
	var h := W.hb(18)
	corps.add_child(W.plein(h))
	var r := W.vb(10)
	h.add_child(W.plein(W.carte(r, "Rejoindre", "fleche")))
	r.add_child(W.para("Parties du réseau local", 17, "doux"))
	_v = W.vb(6)
	r.add_child(W.defile(_v))
	r.add_child(W.para("Ou l'adresse de ton ami :", 17, "doux"))
	var a := W.hb(8)
	r.add_child(a)
	_ip = W.champ("", "192.168.1.20")
	_ip.text_submitted.connect(func(_x): _aller())
	a.add_child(W.plein(_ip, true, false))
	a.add_child(W.btn("Rejoindre", _aller, "", "", 18))
	var o := W.vb(8)
	h.add_child(W.plein(W.carte(o, "Héberger", "maison")))
	o.add_child(W.para("Jusqu'à %d joueurs. Tes amis te trouvent seuls sur le même réseau. Par Internet, ouvre le port UDP %d de ta box et donne ton adresse." % [Net.MAX, Net.PORT], 16, "doux"))
	var b := W.btn("Nouvelle partie", func(): menu.ouvrir("partie"); menu._ecran.amis = true; menu._ecran.find_children("*", "Button", true, false).filter(func(x): return x.toggle_mode and x.text == "Non").map(func(x): x.button_pressed = true), "pousse", "", 18)
	o.add_child(b)
	premier_focus(b)
	var l := W.vb(6)
	o.add_child(W.defile(l))
	for e in Save.list():
		l.add_child(W.btn("%s (jour %d)" % [e.slot, int(e.meta.day)], func(): menu.charger(e.slot, true), "sac", "", 17))
func info(t: String, mal: bool) -> void:
	_i.text = t
	_i.add_theme_color_override("font_color", Peau.col("mal" if mal else "accent"))
func _aller() -> void:
	var t := _ip.text.strip_edges()
	if t == "":
		info("Écris d'abord une adresse.", true)
		return
	menu.rejoindre(t)
func _process(dt: float) -> void:
	super(dt)
	_t -= dt
	if _t > 0:
		return
	_t = .5
	var v := {}
	for ip in Net.found:
		if Time.get_ticks_msec() - Net.found[ip].t < 7000:
			v[ip] = "%s  (%d/%d)" % [Net.found[ip].nom, Net.found[ip].joueurs, Net.MAX]
	if v == _vu:
		return
	_vu = v
	W.vider(_v)
	if v.is_empty():
		_v.add_child(W.para("Recherche en cours… Aucune partie pour l'instant.", 16, "doux"))
	for ip in v:
		_v.add_child(W.btn(v[ip], func(): menu.rejoindre(ip), "groupe", "", 18))
