extends Node
## Progression du joueur local : xp, niveaux, competences, fabrication, objectifs, statistiques.
const MAX_LEVEL := 60
var p: Node3D
var level := 1; var xp := 0; var gold := 0; var points := 0
var skills := {}
var counts := {} ## cumul "type:cible" -> nombre, sert aux objectifs
var biomes := {} ## id -> nom des biomes decouverts
var stats := {"kills": 0, "distance": 0.0, "nage": 0.0, "morts": 0, "jours": 1, "recoltes": 0, "poissons": 0, "fabriques": 0, "or_gagne": 0, "alphas": 0, "record_tier": -1, "record_kill": "", "record_poisson": 0.0, "record_poisson_nom": "", "chute_max": 0.0, "temps": 0.0}
var quests_done := 0
var queue: Array = [] ## fabrication : {i, id, t, total}
var _fx := {}
var tuto: Node ## missions du tutoriel, scripts/tuto
var _qwait := 0.0
var _stations: Array = []; var _st_t := 0.0

static func xp_need(l: int) -> int: return int(70 + 30 * (l - 1) + 4.5 * pow(l - 1, 2.0))
func _ready() -> void:
	tuto = preload("res://scripts/tuto/tuto.gd").new(); tuto.name = "Tuto"; tuto.p = p; tuto.g = self; add_child(tuto)
	Game.event.connect(_on_event)
	Game.day_passed.connect(func(_d): stats.jours += 1)
	if Game.world and Game.world.has_signal("biome_entered"): Game.world.biome_entered.connect(enter_biome)

func _process(dt: float) -> void:
	if not Game.running: return
	stats.temps += dt
	_st_t -= dt
	if _st_t <= 0: _st_t = .5; _stations = _near()
	_craft_tick(dt)
	_qwait -= dt
	if _qwait <= 0 and quests_done < Data.quests.size(): _quest_tick()

# --- niveaux
func gain(n: int) -> void:
	if n <= 0: return
	xp += n
	while level < MAX_LEVEL and xp >= xp_need(level):
		xp -= xp_need(level); level += 1
		var g := 2 if level % 5 == 0 else 1
		points += g
		if not p.dead: p.hp = p.max_hp
		p.level_up.emit(level)
		Game.toast.emit("Niveau %d ! +%d point%s de compétence" % [level, g, "s" if g > 1 else ""], "niveau")
		Sfx.play("niveau")
	if level >= MAX_LEVEL: xp = mini(xp, xp_need(level))
	p.stats_changed.emit()
func pay(n: int) -> bool:
	if gold < n: return false
	gold -= n; p.stats_changed.emit(); return true

# --- competences
var talents := {} ## bonus des petites betes qui m'accompagnent, mis a jour par Dressage
func fx(k: String) -> float: return _fx.get(k, 0.0) + talents.get(k, 0.0)
func _refresh_fx() -> void:
	_fx.clear()
	for id in skills:
		if Data.skills.has(id):
			for k in Data.skills[id].fx: _fx[k] = _fx.get(k, 0.0) + float(Data.skills[id].fx[k]) * skills[id]
## Raison d'un refus, vide si la competence peut etre apprise.
func why_not(id: String) -> String:
	if not Data.skills.has(id): return "Compétence inconnue"
	var s: Dictionary = Data.skills[id]
	if skills.get(id, 0) >= int(s.max): return "Rang maximum atteint"
	if level < int(s.lv): return "Niveau %d requis" % int(s.lv)
	for r in s.req: if skills.get(r, 0) < 1: return "Il faut d'abord : %s" % Data.skills[r].n
	if points < int(s.cost): return "Il manque %d point%s" % [int(s.cost) - points, "s" if int(s.cost) - points > 1 else ""]
	return ""
func learn(id: String) -> bool:
	if why_not(id) != "": return false
	points -= int(Data.skills[id].cost)
	skills[id] = skills.get(id, 0) + 1
	var before: float = p.max_hp
	_refresh_fx()
	p.hp += maxf(0, p.max_hp - before)
	Sfx.play("competence")
	Game.event.emit("skill", {"id": id})
	p.stats_changed.emit()
	return true

# --- fabrication
func _near() -> Array:
	if Game.structures == null or not Game.structures.has_method("nearest_station"): return []
	var l: Array = Game.structures.nearest_station(p.global_position, 5.0).duplicate()
	if "cuisine" in l and not "feu" in l: l.append("feu")
	return l
func stations() -> Array: return _stations
func known(r: Dictionary) -> bool: return r.skill == "" or skills.get(r.skill, 0) > 0
func craft_why(i: int, times := 1) -> String:
	if i < 0 or i >= Data.recipes.size(): return "Recette inconnue"
	var r: Dictionary = Data.recipes[i]
	if not known(r): return "Compétence requise : %s" % Data.skills[r.skill].n
	if r.st != "" and not r.st in _near():
		return "Il faut être près : %s" % {"feu": "feu de camp", "etabli": "établi", "fourneau": "fourneau", "forge": "forge", "cuisine": "cuisine"}.get(r.st, r.st)
	if not p.inv.has_all(r["in"], times): return "Il manque des ressources"
	if queue.size() + times > 40: return "File de fabrication pleine"
	return ""
func craft_time(i: int) -> float:
	var r: Dictionary = Data.recipes[i]
	return clampf(.8 + float(Data.items[r.out].get("v", 1)) * int(r.q) * .05, .8, 12.0) / (1.0 + fx("craft"))
func craft(i: int, times := 1) -> bool:
	var w := craft_why(i, times)
	if w != "": Game.toast.emit(w, "mal"); return false
	for k in times:
		for m in Data.recipes[i]["in"]: p.inv.remove(m, int(Data.recipes[i]["in"][m]))
		var t := craft_time(i)
		queue.append({"i": i, "id": Data.recipes[i].out, "t": t, "total": t})
	p.craft_changed.emit()
	return true
func cancel(k: int) -> void:
	if k < 0 or k >= queue.size(): return
	var q: Dictionary = queue[k]; queue.remove_at(k)
	for m in Data.recipes[q.i]["in"]: p.give_or_drop(m, int(Data.recipes[q.i]["in"][m]))
	p.craft_changed.emit()
func _craft_tick(dt: float) -> void:
	if queue.is_empty() or p.dead: return
	queue[0].t -= dt
	if queue[0].t > 0: return
	var q: Dictionary = queue.pop_front(); var r: Dictionary = Data.recipes[q.i]
	p.give_or_drop(r.out, int(r.q))
	stats.fabriques += int(r.q)
	Sfx.play(Sfx.poste(r.get("st", ""), true))
	Game.event.emit("craft", {"id": r.out, "n": int(r.q)})
	gain(2 + int(sqrt(float(Data.items[r.out].get("v", 1)) * int(r.q))))
	p.craft_changed.emit()

# --- objectifs et statistiques
func _add(t: String, id: String, n := 1) -> void:
	counts[t + ":"] = counts.get(t + ":", 0) + n
	if id != "": counts[t + ":" + id] = counts.get(t + ":" + id, 0) + n
func _on_event(n: String, d: Dictionary) -> void:
	match n:
		"kill":
			stats.kills += 1
			var c: Dictionary = Data.creatures.get(d.get("kind", ""), {})
			var tier := int(d.get("tier", c.get("tier", 0)))
			_add("kill", d.get("kind", ""))
			for t in range(1, tier + 1): counts["kill:tier%d" % t] = counts.get("kill:tier%d" % t, 0) + 1
			if d.get("alpha", false): stats.alphas += 1; counts["kill:alpha"] = counts.get("kill:alpha", 0) + 1
			if tier > stats.record_tier: stats.record_tier = tier; stats.record_kill = c.get("n", "")
			if fx("leech") > 0 and (tier > 0 or c.get("cat", "") == "dino"): p.heal(fx("leech"))
		"collect", "craft": _add(n, d.get("id", ""), int(d.get("n", 1)))
		"place": _add(n, d.get("b", ""))
		"eat", "skill": _add(n, d.get("id", ""))
		"till": _add(n, "")
		"plant": _add(n, d.get("crop", ""))
		"harvest": _add(n, d.get("crop", "")); stats.recoltes += int(d.get("n", 1))
		"sell": _add(n, "", int(d.get("gold", 0)))
		"tame", "ride": _add(n, d.get("kind", ""))
		"pack": counts["pack:"] = maxi(counts.get("pack:", 0), int(d.get("n", 0)))
		"fish": if d.get("state", "") == "pris": _add(n, d.get("id", "")) ## bestiaire
func enter_biome(b: Dictionary) -> void:
	if not b.has("id") or biomes.has(b.id): return
	biomes[b.id] = b.get("n", "?")
	if biomes.size() > 1: gain(20 + 6 * int(b.get("danger", 0)))
func quest() -> Dictionary: return Data.quests[quests_done] if quests_done < Data.quests.size() else {}
func quest_progress() -> int:
	var q := quest()
	if q.is_empty(): return 0
	var v: int = biomes.size() if q.t == "biomes" else int(counts.get(q.t + ":" + q.id, 0))
	return mini(v, int(q.n))
var _qlast := -1
func _quest_tick() -> void:
	_qwait = .25
	var q := quest(); var v := quest_progress()
	if v != _qlast: _qlast = v; p.quest_changed.emit()
	if v < int(q.n): return
	quests_done += 1; _qlast = -1; _qwait = 1.2
	Game.toast.emit("Objectif atteint : %s" % q.txt, "bien")
	Sfx.play("objectif")
	gold += int(q.gold); stats.or_gagne += int(q.gold)
	gain(int(q.xp))
	p.quest_changed.emit()

const AJOUTS := [12, 16, 18] ## version 0.3 : objectifs de dressage glisses avant ces anciens numeros
func _objectif(n: int, v: int) -> int: return n + (AJOUTS.filter(func(a): return n >= a).size() if v < 2 else 0) ## une partie d'avant reprend au meme objectif
func to_save() -> Dictionary:
	return {"level": level, "xp": xp, "gold": gold, "points": points, "skills": skills, "counts": counts, "biomes": biomes, "stats": stats, "quests_done": quests_done, "quests_v": 2, "queue": queue}
func from_save(d: Dictionary) -> void:
	level = d.get("level", 1); xp = d.get("xp", 0); gold = d.get("gold", 0); points = d.get("points", 0)
	skills = d.get("skills", {}); counts = d.get("counts", {}); biomes = d.get("biomes", {})
	stats.merge(d.get("stats", {}), true); quests_done = _objectif(int(d.get("quests_done", 0)), int(d.get("quests_v", 1))); queue = d.get("queue", [])
	var l := []
	for q in queue: ## les recettes changent d'une version a l'autre : on retrouve la bonne, sinon l'objet est rendu fini
		q.i = Data.recipes.find_custom(func(r): return r.out == q.id)
		if q.i >= 0: l.append(q)
		else: p.give_or_drop.call_deferred(q.id, 1)
	queue = l
	_refresh_fx()
