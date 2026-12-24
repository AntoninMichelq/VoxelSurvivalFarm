extends "res://scripts/ui/fenetre.gd"
## Menu de construction des anciens habillages : grille visuelle. Clic : entrer en mode construction avec la piece.
const GROUPES := [["Murs et toits", "maison", ["sol_bois", "mur_bois", "mur_fenetre", "mur_porte", "toit_bois", "escalier_bois", "sol_pierre", "mur_pierre", "mur_pierre_porte"]], ["Postes et confort", "marteau", ["feu_camp", "etabli", "fourneau", "enclume", "cuisine", "coffre", "lit", "torche_pied", "lampe_cristal", "radeau"]], ["Ferme", "pousse", ["epouvantail", "arroseur", "composteur", "nichoir", "comptoir", "puits", "serre"]], ["Défense", "bouclier", ["cloture", "pieux", "baliste"]]]
var _tuiles := {}
func _regler() -> void:
	nom = "construire"
	titre = "Construire"
	icone = "marteau"
	taille = Vector2(1360, 790)
func _construire() -> void:
	corps.add_child(W.para("Clique sur une pièce pour la construire : les matériaux viennent de ton sac et de tes coffres proches. %s la fait tourner, %s la démolit." % [Settings.key_name("tourner"), Settings.key_name("demolir")], 16, "doux"))
	var v := W.vb(12)
	corps.add_child(W.defile(v))
	var vus := []
	for g in GROUPES + [["Autres", "maison", Data.builds.keys().filter(func(b): return not GROUPES.any(func(x): return b in x[2]))]]:
		if g[2].is_empty():
			continue
		var h := W.hb(8)
		h.add_child(W.img(g[1], 22, "accent"))
		h.add_child(W.txt(g[0], 23, "accent", true))
		v.add_child(h)
		var f := HFlowContainer.new()
		for e in ["h_separation", "v_separation"]:
			f.add_theme_constant_override(e, 10)
		v.add_child(f)
		for b in g[2]:
			if not Data.builds.has(b) or b in vus:
				continue
			vus.append(b)
			var t := Button.new()
			t.flat = true
			for e in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
				t.add_theme_stylebox_override(e, StyleBoxEmpty.new())
			t.custom_minimum_size = Vector2(113, 134)
			t.mouse_default_cursor_shape = CURSOR_POINTING_HAND
			t.draw.connect(_dessine.bind(t, b))
			t.pressed.connect(_clic.bind(b))
			t.mouse_entered.connect(func(): t.queue_redraw(); bulle(t, W.info_recette(W.recette_de(b)) if W.recette_de(b) >= 0 else W.infos(b)))
			t.mouse_exited.connect(func(): t.queue_redraw(); bulle_non(t))
			f.add_child(t)
			_tuiles[b] = t
	if _tuiles:
		premier_focus(_tuiles.values()[0])
func maj() -> void:
	for t in _tuiles.values():
		t.queue_redraw()
func _dessine(t: Button, b: String) -> void:
	var ci := t.get_canvas_item()
	var p := Game.player
	var n: int = p.inv.count(b)
	var ch = Game.structures.chantier
	var su: bool = Data.builds[b].sk == "" or p.skills.get(Data.builds[b].sk, 0) > 0
	var c := Vector2(t.size.x, 104)
	Peau.graine = b.length()
	Peau.boite(ci, Rect2(Vector2(9, 0), Vector2(100, 100)), "case", 2 if n > 0 else 1 if t.is_hovered() else 0 if su else 3)
	W.objet(ci, b, Rect2(20, 9 + 100 * Peau.s.obj[0], 78, 78), 1.0 if su else .45, "encre", Color("#c3cf7d") if n > 0 and Peau.s.id == "balise" else Color.WHITE)
	var c0 := Color(Peau.s.case[0])
	var c1 := Color(Peau.s.case[1])
	if Peau.s.id == "balise" and n > 0:
		c0 = c1
		c1 = Color("#1c2a12")
	Peau.devant(ci, Rect2(Vector2(9, 0), Vector2(100, 100)), 2 if n > 0 else 1 if t.is_hovered() else 0 if su else 3)
	if n > 0:
		Peau.texte(ci, Vector2(101, 92), "×%d" % n, 19, c0, 2, false, 6, c1)
	elif not su:
		Peau.icone(ci, "cadenas", Rect2(76, 66, 24, 24), c0, .5 if not Peau.s.clair else 0.0)
	elif ch.permis(b) == "" and ch.manque(b).is_empty():
		Peau.icone(ci, "plus", Rect2(78, 68, 22, 22), Peau.col("bien"), .5)
	var no := Data.item_name(b)
	var z := 15.0
	while Peau.largeur(no, z) > t.size.x + 4 and z > 10:
		z -= .5
	Peau.texte(ci, Vector2(c.x * .5, 121), no, z, Peau.col("encre" if su else "doux"), 1)
	if t.has_focus():
		Peau.boite(ci, Rect2(9, 0, 100, 100), "focus")
func _clic(b: String) -> void:
	var p := Game.player
	if p.inv.count(b) > 0:
		for k in 36:
			if p.inv.slots[k] != null and p.inv.slots[k].id == b:
				p.use(k)
				break
		fermer()
		return
	var sk: String = Data.builds[b].sk
	if sk != "" and p.skills.get(sk, 0) < 1:
		hud.ouvrir("competences", {"id": sk})
		return
	fermer()
	Game.structures.chantier.choisir(b)
