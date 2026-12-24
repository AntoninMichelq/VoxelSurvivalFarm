extends "res://scripts/ui/fenetre.gd"
## Mort, en petite fenetre : la cause, le sac, et le bouton pour reapparaitre apres un court delai.
const El := preload("res://scripts/ui/sobre_el.gd")
const So := preload("res://scripts/ui/sobre.gd")
const DELAI := 2.5
var _t := 0.0
var _b: Button
func _regler() -> void:
	nom = "mort"
	petite = true
	fermable = false
func _construire() -> void:
	var p := Game.player
	corps.custom_minimum_size.x = 432
	corps.add_theme_constant_override("separation", 10)
	corps.add_child(El.txt("Tu es mort", 34, So.ENCRE, 700))
	var c: String = p.death_why if p and p.death_why != "" else "Tes blessures"
	corps.add_child(El.para("Cause : %s." % (c.left(1).to_lower() + c.substr(1)).trim_suffix("."), 432, 20, So.ENCRE))
	corps.add_child(El.para("Tu as tenu jusqu'au jour %d. " % Game.day + ("Ton sac est resté sur place, la carte montre où." if int(Settings.v.difficulte) > 0 else "En mode Paisible, tu gardes tes affaires."), 432))
	if Net.online and Net.players.size() > 1:
		corps.add_child(El.para("Un ami tout près peut encore te relever.", 432, 19, So.ENCRE))
	var v := Control.new()
	v.custom_minimum_size.y = 6
	corps.add_child(v)
	_b = El.btn("", func(): Game.player.respawn(), true)
	_b.disabled = true
	corps.add_child(_b)
	_compter(0)
func _process(dt: float) -> void:
	super(dt)
	_compter(dt)
func _compter(dt: float) -> void:
	if _t >= DELAI:
		return
	_t += dt
	_b.text = "Réapparaître dans %d" % maxi(1, ceili(DELAI - _t))
	if _t >= DELAI:
		_b.disabled = false
		_b.text = "Réapparaître"
		_b.grab_focus(true)
