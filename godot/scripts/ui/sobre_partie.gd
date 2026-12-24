extends "res://scripts/ui/sobre_ecran.gd"
## Nouvelle partie : nom, graine, amis a gauche ; difficulte a droite.
const NOMS := ["Ferme du Vallon", "Camp de la Griffe", "Les Fougères", "Val des Géants", "Le Vieux Baobab", "Ferme des Brumes", "Clos des Raptors", "Rive aux Libellules"]
const DIFFICULTES := [["Paisible", "Les dinosaures frappent moins fort et tu gardes ton sac en mourant."], ["Normal", "L'expérience prévue. Si tu meurs, ton sac reste sur place."], ["Féroce", "Les coups font très mal. Un raptor isolé peut te tuer."], ["Extinction", "Presque aucune seconde chance."]]
var amis := false
var _nom: LineEdit
var _graine: LineEdit
var _diff := 1
func _regler() -> void:
	super()
	nom = "partie"
	titre = "Nouvelle partie"
func _construire() -> void:
	_nom = El.champ(NOMS[randi() % NOMS.size()], "Ma ferme", 28)
	_graine = El.champ("", "Au hasard", 40)
	poser(El.txt("Nom", 19, So.DOUX), Rect2(64, 124, 440, 24))
	poser(_nom, Rect2(64, 154, 440, 48))
	poser(El.txt("Graine du monde", 19, So.DOUX), Rect2(64, 232, 440, 24))
	poser(_graine, Rect2(64, 262, 440, 48))
	poser(El.para("Un mot ou un nombre. La même graine donne toujours le même monde.", 440, 18), Rect2(64, 322, 440, 60))
	poser(El.reglage("Ouvrir aux amis", El.Bascule.new(amis, func(x): amis = x), "Ils pourront te rejoindre tout de suite."), Rect2(64, 404, 440, 65))
	poser(El.fil(712), Rect2(538, 124, 1, 712))
	poser(El.txt("Difficulté", 24, So.ENCRE, 600), Rect2(572, 120, 400, 30))
	var gr := ButtonGroup.new()
	for i in DIFFICULTES.size():
		var d: Array = DIFFICULTES[i]
		var b := El.entree("", func(): _diff = i, gr, i == _diff, Vector2(964, 80), func(ci: RID, q: Button):
			So.ecrit(ci, Vector2(20, 14), d[0], 20, So.ENCRE, 0, 600)
			So.ecrit(ci, Vector2(20, 42), d[1], 19, So.DOUX)
			if q.button_pressed: So.pave(ci, Rect2(q.size.x - 34, q.size.y * .5 - 6, 12, 12), So.ENCRE, 6))
		poser(b, Rect2(572, 168 + i * 88, 964, 80))
	var ok := El.btn("Commencer", _lancer, true)
	poser(ok, Rect2(572, 788, 304, 48))
	poser(El.btn("Annuler", fermer), Rect2(892, 788, 144, 48))
	for c in [_nom, _graine]:
		c.text_submitted.connect(func(_t): _lancer())
	ok.grab_focus.call_deferred(true)
func _lancer() -> void:
	var t := _graine.text.strip_edges()
	var s := randi() % 1000000000 if t == "" else (absi(int(t)) if t.is_valid_int() else absi(hash(t)))
	menu.nouvelle(_nom.text, s, _diff, amis)
