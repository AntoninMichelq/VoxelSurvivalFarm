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
	for i in m.size() if n > 1 else 0: # le nom et ses adjectifs, jamais le complement : « 2 viandes crues », « 2 cristaux », « 2 noyaux »
		if m[i] in ["de", "en", "à", "du", "sur", ":"] or m[i].begins_with("d'"): break
		m[i] = m[i].trim_suffix("al") + "aux" if m[i].ends_with("al") else m[i] if m[i].right(1) in ["s", "x", "z"] else m[i] + ("x" if m[i].ends_with("au") else "s")
	return "%d %s" % [n, " ".join(m)]
func icon(id: String) -> Texture2D:
	var p := "res://icons/%s.png" % id
	return load(p) if ResourceLoader.exists(p) else null
