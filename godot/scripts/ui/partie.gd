extends "res://scripts/ui/fenetre.gd"
## Creation d'une partie : nom, graine, difficulte.
const NOMS := ["Ferme du Vallon", "Camp de la Griffe", "Les Fougères", "Val des Géants", "Le Vieux Baobab", "Ferme des Brumes", "Clos des Raptors", "Rive aux Libellules"]
var menu: Node
var amis := false
var _nom: LineEdit
var _graine: LineEdit
var _diff := 1
var _l: Array = []
func _regler() -> void:
	nom = "partie"
	titre = "Nouvelle partie"
	icone = "pousse"
	taille = Vector2(980, 640)
func _construire() -> void:
	var h := W.hb(24)
	corps.add_child(h)
	_nom = W.champ(NOMS[randi() % NOMS.size()], "Nom de la partie")
	_nom.max_length = 28
	_graine = W.champ("", "Au hasard")
	_graine.max_length = 40
	for e in [["Nom de la partie", _nom], ["Graine du monde", _graine]]:
		var v := W.vb(4)
		v.add_child(W.txt(e[0], 17, "doux"))
		v.add_child(e[1])
		h.add_child(W.plein(v, true, false))
	corps.add_child(W.para("Une même graine donne toujours le même monde : partage-la avec tes amis.", 15, "doux"))
	corps.add_child(W.txt("Difficulté", 22, "accent", true))
	var g := GridContainer.new()
	g.columns = 2
	for e in ["h_separation", "v_separation"]:
		g.add_theme_constant_override(e, 12)
	corps.add_child(W.plein(g))
	var gr := ButtonGroup.new()
	for i in W.DIFFICULTES.size():
		var d: Array = W.DIFFICULTES[i]
		var b := W.btn("", func(): _diff = i, "", "Onglet")
		b.toggle_mode = true
		b.button_group = gr
		b.button_pressed = i == 1
		b.custom_minimum_size.y = 92
		g.add_child(W.plein(b))
		b.draw.connect(func():
			var c := Color(Peau.s.ong[2 if b.button_pressed else 1 if b.is_hovered() else 0]); var ci := b.get_canvas_item(); var m := 34.0 if Peau.s.id == "cyanotype" else 18.0; Peau.icone(ci, d[2], Rect2(m, b.size.y * .5 - 19, 38, 38), c); Peau.texte(ci, Vector2(m + 54, 36), d[0], 21, c, 0, true); var l := ""; var y := 57.0
			for mot in d[1].split(" "):
				if Peau.largeur(l + " " + mot, 14.5) > b.size.x - m - 84: Peau.texte(ci, Vector2(m + 54, y), l, 14.5, c); y += 18; l = mot
				else: l = (l + " " + mot).strip_edges()
			Peau.texte(ci, Vector2(m + 54, y), l, 14.5, c))
	var b := W.hb(14)
	corps.add_child(b)
	b.add_child(W.txt("Ouverte aux amis", 17))
	b.add_child(W.bascule(amis, func(x): amis = x))
	b.add_child(W.esp())
	b.add_child(W.btn("Annuler", fermer, "", "", 20))
	var ok := W.btn("Commencer", _lancer, "fleche", "", 20)
	b.add_child(ok)
	_nom.text_submitted.connect(func(_t): _lancer())
	premier_focus(ok)
func _lancer() -> void:
	var t := _graine.text.strip_edges()
	var s := randi() % 1000000000 if t == "" else (absi(int(t)) if t.is_valid_int() else absi(hash(t)))
	menu.nouvelle(_nom.text, s, _diff, amis)
