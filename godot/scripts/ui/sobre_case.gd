extends "res://scripts/ui/case.gd"
## Case de l'habillage Sobre : bord blanc si elle est choisie, second trait autour quand on y arrive au clavier.
func _draw() -> void:
	var ci := get_canvas_item()
	var r := Rect2(Vector2.ZERO, size)
	var au_clavier := has_focus(true)
	Peau.So().case_(ci, r, contenu(), 2 if actif.is_valid() and actif.call() else 1 if _s or au_clavier else 0, fantome)
	if au_clavier:
		Peau.boite(ci, r, "focus")
