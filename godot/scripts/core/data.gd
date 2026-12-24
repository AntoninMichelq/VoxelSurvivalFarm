extends Node
## Base de donnees du jeu, generee par tools/data.py. Ne pas modifier a l'execution.
var items: Dictionary; var recipes: Array; var builds: Dictionary; var crops: Dictionary
var skills: Dictionary; var creatures: Dictionary; var quests: Array
func _init() -> void:
	items = _load("items"); recipes = _load("recipes"); builds = _load("builds"); crops = _load("crops")
	skills = _load("skills"); creatures = _load("creatures"); quests = _load("quests")
func _load(n: String) -> Variant:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % n))
func item_name(id: String) -> String:
	return items[id].n if items.has(id) else id
func nombre(id: String, n: int) -> String: ## « 2 lingots de fer »
	var m := item_name(id).to_lower().split(" ")
	if n > 1: m[0] = m[0].trim_suffix("al") + "aux" if m[0].ends_with("al") else m[0] if m[0].right(1) in ["s", "x", "z"] else m[0] + "s"
	return "%d %s" % [n, " ".join(m)]
func icon(id: String) -> Texture2D:
	var p := "res://icons/%s.png" % id
	return load(p) if ResourceLoader.exists(p) else null
