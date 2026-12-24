extends "res://scripts/ui/fenetre.gd"
## Coffre ou sac de butin : args.id. Toutes les operations passent par l'hote (structures.chest_store / chest_take).
var id := 0
var _g: GridContainer
func _regler() -> void:
	nom = "coffre"
	titre = "Coffre"
	icone = "butin"
	taille = Vector2(400, 300) # se cale sur les grilles
func _construire() -> void:
	id = args.get("id", 0)
	var s := Game.structures
	if s.structures.has(id):
		tete.get_child(1).text = s.def(s.structures[id].b).n if s.has_method("def") else "Coffre"
	var h := W.hb(26)
	corps.add_child(W.plein(h))
	var a := W.vb(10)
	h.add_child(a)
	a.add_child(W.txt("Contenu", 23, "accent", true))
	_g = GridContainer.new()
	_g.columns = 6
	for e in ["h_separation", "v_separation"]:
		_g.add_theme_constant_override(e, 6)
	a.add_child(_g)
	for i in s.chest(id).size():
		var c = Case.creer(self, i, func(): var l: Array = Game.structures.chest(id); return l[i] if i < l.size() else null, 66, "coffre")
		_g.add_child(c)
		_cases.append(c)
	a.add_child(W.btn("Tout prendre", _tout_prendre, "main"))
	var b := W.vb(10)
	h.add_child(b)
	b.add_child(W.txt("Ton sac", 23, "accent", true))
	b.add_child(grille_sac(60))
	var l := W.hb(10)
	b.add_child(l)
	l.add_child(W.btn("Ranger les objets semblables", _ranger, "coche"))
	l.add_child(W.btn("Trier le sac", func(): Game.player.inv.sort(), "vitesse"))
	b.add_child(W.txt("Maj-clic : envoyer de l'autre côté.  Clic droit : en déplacer la moitié.", 15, "doux"))
	s.chest_changed.connect(func(i): if i == id: maj())
	if s.has_signal("removed"):
		s.removed.connect(func(i): if i == id and is_inside_tree(): fermer())
func maj() -> void:
	maj_cases()
func _process(dt: float) -> void:
	super(dt)
	var s: Dictionary = Game.structures.structures.get(id, {}) if Game.structures else {}
	if not s.is_empty() and Game.player and s.pos.distance_to(Game.player.global_position) > 9:
		fermer()
func _pose(ref: Variant, n: int, vers := -1) -> void:
	var s = Game.player.inv.take(ref, n)
	if s != null:
		Game.structures.chest_store(id, s, vers)
func deposer(d: Dictionary, c: Control) -> void:
	if d.src == "inv" and c.src == "coffre":
		_pose(d.ref, -1, c.ref)
	elif d.src == "coffre" and c.src == "inv":
		Game.structures.chest_take(id, d.ref)
	elif d.src == "coffre":
		Game.structures.chest_move(id, d.ref, c.ref)
	else:
		super(d, c)
func rapide(c: Control) -> void:
	if c.contenu() == null:
		return
	if c.src == "coffre":
		Game.structures.chest_take(id, c.ref)
	else:
		_pose(c.ref, -1)
func utiliser(c: Control) -> void:
	rapide(c)
func diviser(c: Control) -> void:
	var s = c.contenu()
	if s == null:
		return
	if c.src == "coffre":
		Game.structures.chest_take(id, c.ref, ceili(s.n * .5))
	else:
		_pose(c.ref, ceili(s.n * .5))
func _tout_prendre() -> void:
	for i in Game.structures.chest(id).size():
		Game.structures.chest_take(id, i)
func _ranger() -> void:
	var ids := {}
	for e in Game.structures.chest(id):
		if e != null:
			ids[e.id] = true
	for i in range(9, 36):
		var s = Game.player.inv.at(i)
		if s != null and ids.has(s.id):
			_pose(i, -1)
