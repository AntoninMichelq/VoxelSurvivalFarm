extends Control
## Le marque-page : un ruban pendu en haut a gauche, avec la touche du tutoriel. Il descend et porte une pastille quand il y a du nouveau.
const So := preload("res://scripts/ui/sobre.gd")
const X := 32.0
const H := 50.0
const Z := 18.0
var vue: Control
var _bas := 0.0 ## 0 rentre, 1 descendu
var _dit := []
func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
func large() -> float:
	return maxf(28, So.larg(Settings.key_name("carnet"), Z, 600) + 14)
func place() -> float: ## ce que l'heure doit lui laisser
	return large() + 14 if Settings.v.get("signet", true) else 0.0
func _process(dt: float) -> void:
	var p := Game.player
	if p == null or not Game.running:
		return
	var t: Node = p.progress.tuto
	visible = Settings.v.get("signet", true)
	var etat := [t.pastille, Settings.key_name("carnet"), visible]
	_bas = move_toward(_bas, 1.0 if t.pastille else 0.0, dt * 3)
	position = Vector2(X, roundf(-8 + 8 * smoothstep(0, 1, _bas)))
	if etat != _dit:
		_dit = etat
		size = Vector2(large(), H)
		queue_redraw()
		vue._heure.queue_redraw()
	if visible:
		vue._note("signet", self, Rect2(0, 0, large() + 6, H))
func _draw() -> void:
	var ci := get_canvas_item()
	var w := large()
	for e in [[2.0, Color(0, 0, 0, .28)], [0.0, So.ENCRE]]: # un filet sombre le detache de la neige et du ciel
		var b: float = e[0]
		draw_colored_polygon(PackedVector2Array([Vector2(-b, 0), Vector2(w + b, 0), Vector2(w + b, H + b), Vector2(w * .5, H - 9 + b), Vector2(-b, H + b)]), e[1])
	So.ecrit(ci, Vector2(w * .5, 15), Settings.key_name("carnet"), Z, So.SOMBRE, 1, 600)
	if _dit and _dit[0]:
		draw_circle(Vector2(w, 13), 8, So.FOND_JEU, true, -1, true)
		draw_circle(Vector2(w, 13), 6, So.AMBRE, true, -1, true)
