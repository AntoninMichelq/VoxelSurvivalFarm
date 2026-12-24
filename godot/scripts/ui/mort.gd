extends "res://scripts/ui/fenetre.gd"
## Ecran de mort.
var _t := 0.0
var _b: Button
func _regler() -> void:
	nom = "mort"
	sans_cadre = true
	fermable = false
	taille = Vector2(900, 560)
	voile = .72
func _construire() -> void:
	corps.alignment = BoxContainer.ALIGNMENT_CENTER
	var p := Game.player
	var i := W.img("mort", 110, "mal")
	i.modulate = Color("#ff7a60")
	corps.add_child(i)
	for e in [["Tu es mort", 76, "mal", true], [p.death_why if p and p.death_why != "" else "Tes blessures", 26, "encre", false]]:
		var l := W.txt(e[0], e[1], e[2], e[3], HORIZONTAL_ALIGNMENT_CENTER)
		l.add_theme_color_override("font_color", Color("#ff7a60") if e[1] > 40 else Color("#fff6e2"))
		l.add_theme_color_override("font_outline_color", Color(.05, .02, .02, .9))
		l.add_theme_constant_override("outline_size", 10)
		corps.add_child(l)
	var g := W.carte(W.para(("Tu as survécu jusqu'au jour %d. " % Game.day) + ("Ton sac est resté sur place : retourne le chercher, il est marqué sur la carte." if int(Settings.v.difficulte) > 0 else "En mode Paisible, tu gardes tes affaires."), 19, "encre", HORIZONTAL_ALIGNMENT_CENTER))
	g.size_flags_horizontal = SIZE_SHRINK_CENTER
	g.custom_minimum_size.x = 640
	corps.add_child(g)
	if Net.online and Net.players.size() > 1:
		g.get_child(0).add_child(W.para("Un ami proche peut encore te relever.", 17, "bien", HORIZONTAL_ALIGNMENT_CENTER))
	_b = W.btn("Réapparaître", func(): Game.player.respawn(), "vie", "", 24)
	_b.size_flags_horizontal = SIZE_SHRINK_CENTER
	_b.disabled = true
	corps.add_child(_b)
func _process(dt: float) -> void:
	super(dt)
	if _t >= 2.5:
		return
	_t += dt
	_b.text = "Réapparaître dans %d" % maxi(1, ceili(2.5 - _t))
	if _t >= 2.5:
		_b.disabled = false
		_b.text = "Réapparaître"
		_b.grab_focus()
