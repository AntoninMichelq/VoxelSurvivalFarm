extends Node
## Ce que le joueur fait de ses mains : visee, combat, recolte, terre, ferme, peche, construction, interactions.
const Fishing := preload("res://scripts/player/fishing.gd")
const REACH := 3.4; const MELEE := 3.0; const BUILD_REACH := 7.0
var p: Node3D
var fishing: Node3D
var guarding := false
var cd := 0.0; var _sw := {} ## coup en cours : {t, hit, done, fn}
var _draw := 0.0; var _loaded := true; var _reload := 0.0; var _aim := false
var _scan := 0.0; var _hold := 0.0; var _held := false
var _snap := {} ## emplacement de la piece tenue en main
var _demo := 0.0; var _warn := 0.0; var _eat := -1.0
var tgt := {} ## cible visee la plus proche : {kind, pos, dist, ...}
const FLECHES := ["fleche_fer", "fleche", "fleche_sommeil"]
var _fl := ""; var _tour := 0.0 ## fleche choisie, "" : la meilleure ; tours de la bola
var _sif := -1.0; var _roue := false; var _arret: Array = [] ## sifflet : duree de l'appui ; roue des ordres ouverte ; compagnons arretes au dernier coup de sifflet

func _ready() -> void:
	fishing = Fishing.new(); fishing.p = p; add_child(fishing)

func item() -> Dictionary: return Data.items.get(p.held_id(), {})
func tool() -> String: return item().get("tool", "")
func aiming() -> bool: return _aim
func zoom() -> float: return ({"arbalete": 1.9, "bola": 1.12}.get(p.held_id(), 1.45)) if _aim else 1.0
func torch_lit() -> bool: return p.held_id() == "torche" and not p.submerged
func arrow_ready() -> bool: return _loaded and _ammo() != ""
func draw_power() -> float: return _draw
func cancel() -> void:
	_sw = {}; _draw = 0; _aim = false; guarding = false; _eat = -1; _hold = 0; _demo = 0
	if fishing: fishing.stop()
	if site(): site().tenir("", 0.0, false)
	p.hand.stop(); p.hand.draw = 0.0; _held = Input.is_action_pressed("attaquer")
## Un coup recu coupe le repas et relache l'arc.
func interrupt() -> void:
	if _eat >= 0: _eat = -1; p.hand.stop()
	_draw *= .4
func say(t: String) -> void: ## message d'aide, sans repetition
	if _warn > 0: return
	_warn = 1.5; Sfx.play("refuser", -5); Game.toast.emit(t, "mal")

func _physics_process(dt: float) -> void:
	if not Game.running or Game.world == null: return
	cd -= dt; _warn -= dt; _reload -= dt
	var free: bool = not Game.ui_open and not p.dead and not p.sleeping
	_scan -= dt
	if _scan <= 0: _scan = .06; if not (free and site() and site().actif): _look(free)
	_siffle(dt, free)
	if not free:
		_aim = false; guarding = false
		if site(): site().cache(p.dead)
		return
	if p.raft:
		_aim = false; if site(): site().quitter()
		if Input.is_action_just_pressed("interagir"): leave_raft()
		return
	if p.mount: p.monture.mains(dt); return ## en selle, les gestes sont ceux de la monture
	var a := Input.is_action_pressed("attaquer"); var ap := Input.is_action_just_pressed("attaquer")
	if _held: a = false; ap = false; _held = Input.is_action_pressed("attaquer") ## clic qui a ferme un panneau
	var b := Input.is_action_pressed("utiliser"); var bp := Input.is_action_just_pressed("utiliser")
	_tick_swing(dt)
	if _building(dt, ap, a, bp):
		if Input.is_action_just_pressed("interagir"): _interact()
		return
	var it := item(); var k: String = it.get("k", ""); var t := tool()
	guarding = b and t in ["sword", "spear", "axe", "pick"] and _sw.is_empty() and p.stam > 5 and not p.running and not p.swimming
	match t:
		"bow": _bow(a, b, dt)
		"rod": _rod(ap, a, dt)
		"bola": _bola(a, dt)
		_:
			_aim = false
			if a and cd <= 0 and _sw.is_empty(): _primary(it, k, t, ap)
			elif bp and cd <= 0 and _sw.is_empty(): _secondary(k, t)
	if _eat >= 0:
		_eat -= dt
		if not (a or b): _eat = -1; p.hand.stop()
		elif _eat <= 0: _eat = -1; cd = .35; p.eat(p.slot)
	if Input.is_action_just_pressed("interagir"): _interact()
	if Input.is_action_pressed("interagir") and tgt.get("kind", "") == "allie":
		_hold += dt
		if _hold > 3: _hold = 0; Game.players_root.revive(tgt.peer)
	else: _hold = 0
	if Input.is_action_pressed("demolir") and tgt.get("kind", "") == "structure":
		_demo += dt
		if _demo > .7: _demo = 0; Game.structures.remove(tgt.id); p.hand.swing("chop", .5)
	else: _demo = 0

# ------------------------------------------------------------------ visee et texte d'aide
## Premiere cible sur le rayon, tous systemes confondus.
func cast(dist: float, creatures := true) -> Dictionary:
	var r: Array = p.aim_ray(); var from: Vector3 = r[0]; var d: Vector3 = r[1]
	var best := {}
	var l: Array = [Game.world.ray(from, d, dist), Game.players_root.ray(from, d, dist)]
	if Game.structures: l.append(Game.structures.ray(from, d, dist, Game.structures.chantier.porte))
	if creatures and Game.creatures: l.append(Game.creatures.ray(from, d, dist))
	for h: Dictionary in l:
		if h.is_empty(): continue
		if not h.has("dist"): h.dist = from.distance_to(h.pos)
		## une culture ou un sac pose au sol passe devant le sol
		var bias := -.35 if h.kind in ["culture", "sac"] else 0.0
		if best.is_empty() or h.dist + bias < best.dist: best = h
	return best
func fresh(pos: Vector3) -> bool: return Game.world.biome_at(pos.x, pos.z).get("clim", "") != "mer"
func _key(a: String) -> String: return "[%s] " % Settings.key_name(a)
func _look(free: bool) -> void:
	if not free or p.raft:
		tgt = {}
		_set_prompt(_key("interagir") + "Descendre du radeau" if p.raft and free else "", {}); return
	if p.mount: tgt = cast(REACH + .3, false); p.monture.aide(); return
	tgt = cast(maxf(REACH, float(item().get("reach", 0))))
	var l: Array[String] = []; var inf := {}; var bete := _devant()
	if bete: tgt = bete
	elif tool() in ["bow", "bola"] and tgt.get("kind", "") != "creature": # la jauge de sommeil se suit de loin
		var q: Dictionary = Game.creatures.ray(p.aim_ray()[0], p.aim_ray()[1], 45.0)
		if q and (Game.dressage.etats.has(q.id) or _ammo() == "fleche_sommeil" or tool() == "bola"): tgt = q
	match tgt.get("kind", ""):
		"creature":
			var c = Game.creatures.list.get(tgt.id)
			if c:
				inf = {"kind": "creature", "id": tgt.id, "name": Game.dressage.titre(c) if Game.creatures.allie(c.id) else Data.creatures[c.kind].n + (" alpha" if c.alpha else ""), "hp": c.hp, "max": c.max_hp}
				_infos(c, inf); var t := _aide_bete(c, tgt.dist)
				if t != "": l.append(t); inf.aide = true
		"ressource":
			var h: Dictionary = Game.world.hit_info(tgt.id)
			var need: String = h.get("need", "main"); var ok := _tool_ok(h)
			inf = {"kind": "ressource", "id": tgt.id, "name": h.get("n", ""), "hp": h.get("hp", 0), "max": h.get("max", 1), "need": need, "tier": h.get("tier", 0), "ok": ok}
			if need == "main": l.append(_key("interagir") + "Cueillir")
			elif not ok: l.append(_need_text(h) if int(h.get("tier", 0)) > 0 else _key("attaquer") + "Frapper (lent sans le bon outil)")
			else: l.append(_key("attaquer") + ("Abattre" if need == "axe" else "Miner"))
		"structure":
			var s: Dictionary = Game.structures.structures.get(tgt.id, {})
			if s:
				var d: Dictionary = Game.structures.def(s.b)
				inf = {"kind": "structure", "id": tgt.id, "name": d.n, "hp": s.hp, "max": s.get("max", d.hp), "b": s.b}
				l.append_array(_lines(Game.structures.info(tgt), d.n))
				if s.b != "butin": l.append(_key("demolir") + "Démolir (maintenir)   " + _key("marteau") + "Marteau")
		"culture":
			inf = tgt.duplicate(); var t := _lines(Game.structures.info(tgt), ""); inf.name = t.pop_front() if t else "Culture"
			l.append_array(t)
		"sac": inf = {"kind": "sac", "name": tgt.name}; l.append(_key("interagir") + "Prendre : %s" % tgt.name)
		"allie": inf = {"kind": "allie", "name": tgt.name}; l.append(_key("interagir") + "Relever %s (maintenir)" % tgt.name)
		"eau": inf = {"kind": "eau", "fresh": fresh(tgt.pos)}; l.append(_key("interagir") + (("Remplir la gourde" if _flask() >= 0 and p.thirst > 80 else "Boire") if inf.fresh else "Eau salée"))
	if p.assis and l.is_empty(): l.append(_key("interagir") + "Se lever")
	match tool():
		"hoe": if tgt.get("kind", "") == "sol": l.append(_key("attaquer") + "Labourer")
		"shovel": if _fond(tgt).get("kind", "") == "sol": l.append(_key("attaquer") + "Creuser   " + _key("utiliser") + "Remblayer")
		"can": l.append(_key("attaquer") + ("Remplir l'arrosoir" if inf.get("fresh", false) else "Arroser (%d/%d)" % [_water(), int(item().cap)]))
		"rod": if not fishing.active(): l.append(_key("attaquer") + "Lancer la ligne")
		"bow": if p.inv.has("fleche_sommeil"): l.append(_key("tourner") + "%s (%d)" % [Data.item_name(_ammo()), p.inv.count(_ammo())])
		"bola": if not inf.get("aide", false): l.append(_key("attaquer") + "Lancer la bola (maintenir pour l'élan)")
		"whistle": l.append(_key("siffler") + "Suivre ou rester   " + _key("siffler") + "Ordres (maintenir)")
	match item().get("k", ""):
		"build": l = [_key("attaquer") + "Poser   " + _key("tourner") + "Tourner"]; if _snap.get("why", "") != "" and not _snap.get("ok", false): l.append(_snap.why)
		"seed":
			if tgt.get("kind", "") == "sol": l.append("Laboure d'abord la terre avec une houe")
			elif tgt.get("crop", "?") == "": l.append(_key("attaquer") + "Planter")
		"mat": if p.held_id() == "compost" and not tgt.get("riche", true) and not tgt.get("dead", false): l.append(_key("attaquer") + "Enrichir la terre")
		"food": if l.is_empty(): l.append(_key("attaquer") + "Manger (maintenir)")
		"heal": if l.is_empty(): l.append(_key("attaquer") + "Se soigner (maintenir)")
		"drink": if l.is_empty(): l.append(_key("attaquer") + "Boire (%d/%d)" % [_water(), int(item().cap)])
		"armor": if l.is_empty(): l.append(_key("attaquer") + "Équiper")
	_set_prompt("\n".join(l), inf)
func _lines(t: String, title: String) -> Array[String]:
	var l: Array[String] = []; l.assign(Array(t.split("\n", false)))
	if title != "" and l and l[0] == title: l.pop_front()
	return l
func _set_prompt(t: String, inf: Dictionary) -> void:
	p.target_info = inf
	if t != p.prompt: p.prompt = t; p.prompt_changed.emit(t)
func _tool_ok(h: Dictionary) -> bool:
	var need: String = h.get("need", "main")
	return need == "main" or (tool() == need and int(item().get("tier", 0)) >= int(h.get("tier", 0)))
func _need_text(h: Dictionary) -> String:
	var tier := int(h.get("tier", 1)); var n: String = {"axe": "une hache", "pick": "une pioche"}.get(h.need, "un outil")
	return "Il faut %s%s" % [n, ["", "", " en cuivre", " en fer", " en cristal"][clampi(tier, 0, 4)]]
func _water() -> int: var h = p.held(); return int(h.get("data", {}).get("eau", 0)) if h != null else 0
func _flask() -> int:
	for i in p.inv.SIZE:
		var s = p.inv.slots[i]
		if s != null and s.id == "gourde" and int(s.get("data", {}).get("eau", 0)) < int(Data.items.gourde.cap): return i
	return -1

# ------------------------------------------------------------------ coups
func swing(kind: String, dur: float, fn: Callable, cost := 0.0) -> void:
	var tired: bool = p.stam < cost
	if tired: dur *= 1.35; Sfx.play("effort", -3)
	p.tire(cost)
	_sw = {"t": 0.0, "hit": dur * .42, "dur": dur, "done": false, "fn": fn, "tired": tired}
	cd = dur; p.hand.swing(kind, dur); p.body.attack(); Game.players_root.acted()
func _tick_swing(dt: float) -> void:
	if _sw.is_empty(): return
	_sw.t += dt
	if not _sw.done and _sw.t >= _sw.hit: _sw.done = true; _sw.fn.call()
	if _sw.t >= _sw.dur: _sw = {}

func _primary(it: Dictionary, k: String, t: String, just: bool) -> void:
	match t:
		"axe": swing("chop", it.spd, _hit, 4); Sfx.play("balayage", -8, .9)
		"pick": swing("pick", it.spd, _hit, 4); Sfx.play("balayage_lourd", -9)
		"sword": swing("slash", it.spd, _hit, 5); Sfx.play("balayage_epee" if it.spd < .6 else "balayage_lourd", -5)
		"spear": swing("thrust", it.spd, _hit, 5); Sfx.play("balayage_lance", -6)
		"torch": swing("chop", it.spd, _hit, 4); Sfx.play("balayage", -8)
		"hoe": swing("hoe", it.spd, _till, 2); Sfx.play("balayage", -13, .85)
		"shovel": swing("dig", it.spd, _dig.bind(1), 3); Sfx.play("balayage", -13, .8)
		"can": swing("pour", it.spd, _pour, 0)
		_:
			match k:
				"food", "heal", "drink":
					if _eat < 0 and (just or k == "food"): _start_eat()
				"seed": swing("place", .28, _plant)
				"armor": if just: p.equip(p.slot); cd = .4
				"build": pass
				"mat" when p.held_id() == "compost" and tgt.get("kind", "") == "culture": swing("place", .4, _use.bind(false))
				"mat" when tgt.get("kind", "") == "structure" and p.held_id() in ["bois", "pierre", "fibre", "os"]: swing("place", .4, _use.bind(false))
				_: swing("punch", .5, _hit, 3); Sfx.play("balayage", -12, 1.4)
func _secondary(k: String, t: String) -> void:
	if t == "shovel": swing("dig", item().spd, _dig.bind(-1), 3)
	elif k in ["food", "heal", "drink"]: _start_eat()
func _start_eat() -> void:
	if item().k == "heal": Sfx.play("equipe_cuir", -6, 1.15)
	_eat = .85 if item().k == "food" else 1.1 if item().k == "heal" else .5
	p.hand.swing("eat", _eat + .1)

func _hit() -> void:
	var it := item(); var reach := float(it.get("reach", MELEE))
	var h := cast(maxf(reach, REACH))
	if h.get("kind", "") == "creature" and Game.creatures.allie(h.id): # le coup passe a cote d'un compagnon
		h = cast(maxf(reach, REACH), false); var q: Dictionary = Game.creatures.ray(p.aim_ray()[0], p.aim_ray()[1], minf(reach, h.get("dist", 99.0)), true); if q: h = q
	var c := h if h.get("kind", "") == "creature" and h.dist <= reach else {}
	if c.is_empty() and Game.creatures: ## petit cone autour du viseur
		var r: Array = p.aim_ray(); var lim: float = minf(reach, h.get("dist", 99.0) + .3)
		var b := Basis.looking_at(r[1], Vector3.UP if absf(r[1].y) < .98 else Vector3.RIGHT)
		for o: Vector2 in [Vector2(.13, 0), Vector2(-.13, 0), Vector2(0, -.14), Vector2(0, .12), Vector2(.27, 0), Vector2(-.27, 0), Vector2(.2, -.22), Vector2(-.2, -.22), Vector2(0, -.32)]:
			var q: Dictionary = Game.creatures.ray(r[0], (b * Vector3(o.x, o.y, -1)).normalized(), lim, true)
			if q and (c.is_empty() or q.dist < c.dist): c = q; c.crit = false
	if c:
		var d := float(it.get("dmg", 4)) * (.55 if _sw.get("tired", false) else 1.0)
		if tool() == "": d = 5
		strike(c, d * (1.0 + p.fx("dmg")) * (1.25 if p.buffs.has("force") else 1.0), 0)
		_wear(1); return
	match h.get("kind", ""):
		"ressource": _harvest(h)
		"structure": p.hand.impact(true); p.shake(.08); Sfx.at(Game.structures.son_mat("coup", h.b), h.pos, -5)
		"sol": if h.dist < MELEE: p.hand.impact(false); Sfx.at("creuser", h.pos, -12, 1.2); Game.world.burst(h.pos, Game.world.map_color(h.pos.x, h.pos.z), 4)
		"eau": Sfx.at("ploc", h.pos, -2)
## Applique un coup a une creature : critiques, alphas, retour a l'ecran.
func strike(c: Dictionary, dmg: float, extra := 0.0) -> void:
	var n = Game.creatures.list.get(c.id)
	if n == null: return
	if n.alpha: dmg *= 1.0 + p.fx("alpha")
	var crit: bool = c.get("crit", false) or randf() < .04 + p.fx("crit") + extra
	if crit: dmg *= 1.75
	Game.creatures.hit(c.id, dmg, p.global_position, "joueur")
	p._calm = 0
	p.hand.impact(crit); p.shake(.22 if crit else .12); p.hit_landed.emit(dmg, crit, c.pos); Sfx.play("coup_chair", -2 if crit else -5, .85 if crit else 1.05)
func _harvest(h: Dictionary) -> void:
	var i: Dictionary = Game.world.hit_info(h.id)
	if i.is_empty(): return
	p.hand.impact(true); p.shake(.1)
	if i.get("need", "main") == "main": _pick(h.id); return
	if not _tool_ok(i) and int(i.get("tier", 0)) > 0: say(_need_text(i))
	Net.op("harvest", {"id": h.id, "tool": tool() if tool() != "" else "main", "tier": int(item().get("tier", 0)), "power": float(item().get("dmg", 3)) * (1.25 if p.buffs.has("force") else 1.0), "bonus": p.fx("gather")})
	if Game.creatures.has_method("noise"): Game.creatures.noise(h.pos, 16.0)
	_wear(1)
func _pick(id: Variant) -> void:
	Net.op("harvest", {"id": id, "tool": "main", "tier": 0, "power": 10.0, "bonus": p.fx("gather")})
func _wear(n: float) -> void:
	var id: String = p.held_id()
	if p.inv.wear(p.slot, n * maxf(.2, 1.0 + p.fx("wear"))): Sfx.play("casser"); Game.toast.emit("%s : l'outil s'est brisé" % Data.item_name(id), "mal")

# ------------------------------------------------------------------ terre et ferme
func _fond(h: Dictionary) -> Dictionary: ## la pelle atteint le sol sous une eau peu profonde
	if h.get("kind", "") != "eau": return h
	var r: Array = p.aim_ray(); return Game.world.ray(r[0], r[1], REACH + .6, false)
func _dig(way: int) -> void:
	var h := _fond(cast(REACH + .6, false))
	if h.get("kind", "") != "sol": return
	if not Game.world.creusable(h.pos.x, h.pos.z, way): say("Impossible de creuser plus profond ici" if way > 0 else "Impossible de monter plus haut ici"); return
	if way < 0:
		var m := ""
		for e in ["terre", "sable", "argile", "pierre"]: if p.inv.has(e, 4): m = e; break
		if m == "": say("Il faut 4 terre, sable, argile ou pierre"); return
		p.inv.remove(m, 4)
	p.hand.impact(false)
	Net.op("dig", {"x": h.pos.x, "z": h.pos.z, "r": 1.1, "d": .35 * way}); _wear(1)
## Clic d'un objet sur la terre ou une construction : Structures decide de l'action faite.
func _use(strict := true) -> String:
	var h := cast(REACH + .6, false)
	if h.is_empty() or Game.structures == null: return ""
	return Game.structures.use_item(h, p.held_id()) if not strict or h.kind in ["sol", "culture"] else ""
func _till() -> void:
	if _use() == "till": p.hand.impact(false); _wear(1)
func _plant() -> void:
	_use()
func _pour() -> void:
	var h := cast(REACH + .6, false); var s = p.held()
	if s == null: return
	if h.get("kind", "") == "eau":
		if not fresh(h.pos): say("L'eau de mer brûlerait tes cultures : cherche une rivière ou un lac"); return
		s.data = {"eau": int(item().cap)}; p.inv.changed.emit(); Sfx.play("remplir", -2, .9); return
	if _water() <= 0: say("L'arrosoir est vide : remplis-le dans l'eau ou au puits"); return
	if _use() == "water": s.data.eau = _water() - 1; p.inv.changed.emit()
## Puits : boire, remplir gourdes et arrosoirs.
func refill() -> void:
	for s in p.inv.slots: if s != null and Data.items[s.id].has("cap"): s.data = {"eau": int(Data.items[s.id].cap)}
	p.thirst = minf(100, p.thirst + 40); p.inv.changed.emit(); p.stats_changed.emit()

# ------------------------------------------------------------------ interaction
func _interact() -> void:
	if p.raft: leave_raft(); return
	if p.mount and p.monture.interagit(): return
	var b := _devant()
	if b and _soin(b.id): return
	var h := cast(REACH + .3, false)
	if p.assis and h.get("kind", "sol") == "sol": p.lever(); return
	match h.get("kind", ""):
		"sac": Net.op("bag_take", {"id": h.id})
		"structure", "culture": if Game.structures.interact(h): p.hand.swing("place", .3)
		"ressource":
			var i: Dictionary = Game.world.hit_info(h.id)
			if i.get("need", "main") == "main": p.hand.swing("place", .35); _pick(h.id)
			else: say(_need_text(i))
		"eau": _drink(h.pos)
func _drink(pos: Vector3) -> void:
	if not fresh(pos): say("L'eau de mer est salée : cherche une rivière ou un lac"); return
	var f := _flask()
	if f >= 0 and p.thirst > 80:
		p.inv.slots[f].data = {"eau": int(Data.items.gourde.cap)}; p.inv.changed.emit(); Sfx.play("remplir", -2, 1.15); Game.toast.emit("Gourde remplie", "info"); return
	if p.thirst >= 99: return
	p.thirst = minf(100, p.thirst + 16); Sfx.play("boire"); p.stats_changed.emit()

# ------------------------------------------------------------------ betes : nourrir, soigner, seller, monter
## Bete a qui s'adresse « interagir ». Un objet vise passe avant une bete seulement voisine du regard ; une cueillette cede a la bouchee tendue.
func _devant() -> Dictionary:
	var b := _bete(REACH + .3)
	if b.is_empty(): return b
	var h := cast(REACH + .3, false); var c: Creature = Game.creatures.list[b.id]
	if h.is_empty() or h.kind in ["sol", "eau"] or (not b.has("cote") and b.dist <= h.dist): return b
	return b if h.kind in ["ressource", "culture"] and not Game.creatures.allie(b.id) and Game.dressage.gout(c.kind, p.held_id()) > 0 else {}
## Bete a portee de main qui se laisse toucher. L'eau n'arrete pas la main ; les toutes petites sont visees largement.
func _bete(dist: float) -> Dictionary:
	if Game.creatures == null or p.mount: return {}
	var r: Array = p.aim_ray(); var best: Dictionary = Game.creatures.ray(r[0], r[1], dist)
	if best and not _touchable(best.id): return {}
	if best.is_empty():
		var bs := .30
		for c: Creature in Game.creatures.list.values():
			var v: Vector3 = c.transform * c.center - r[0]; var l := v.length()
			if c.dead or l > dist + .2 or c.sphere > 1.4 or not _touchable(c.id): continue
			var a := v.angle_to(r[1]) - .12 / maxf(l, .3)
			if a < bs: bs = a; best = {"kind": "creature", "id": c.id, "pos": r[0] + v, "dist": maxf(l - .1, 0.0), "crit": false, "cote": true}
	if best.is_empty(): return {}
	var d: Vector3 = (best.pos - r[0]).normalized(); var w: Dictionary = Game.world.ray(r[0], d, best.dist, false); var s: Dictionary = Game.structures.ray(r[0], d, best.dist)
	if w and w.kind == "ressource" and Game.world.hit_info(w.id).get("need", "main") == "main": w = {} # un buisson n'arrete pas la main
	return {} if (w and w.dist < best.dist - .25) or (s and s.kind == "structure" and s.dist < best.dist - .1) else best
func _touchable(id: int) -> bool:
	var c: Creature = Game.creatures.list.get(id); return c != null and not c.dead and (Game.creatures.allie(id) or Game.dressage.maitrisee(c))
func _infos(c: Creature, i: Dictionary) -> void: ## ce que l'interface montre d'une bete visee
	var D: Node = Game.dressage; var f: Dictionary = D.fiche_de(c.id); i.aime = c.def.aime; i.prefere = c.def.prefere
	if f: i.merge({"cid": f.cid, "maitre": f.maitre, "mien": D.a_moi(f), "faim": f.faim, "niv": f.niv, "terre": f.terre}); return
	var e: Dictionary = D.etats.get(c.id, {})
	i.merge({"torp": e.get("torp", 0.0), "torp_max": D.torp_max(c), "conf": e.get("conf", 0.0), "conf_max": D.conf_max(c), "dort": e.get("dort", 0.0), "entrave": e.get("entrave", 0.0), "mache": Game.creatures.capture.mache(c.id), "maitrisee": D.maitrisee(c)})
func _aliment(it: String) -> bool: return it != "" and (Data.items[it].k == "food" or Data.items[it].has("ration"))
func _aide_bete(c: Creature, dist: float) -> String:
	var D: Node = Game.dressage; var f: Dictionary = D.fiche_de(c.id); var it: String = p.held_id(); var e := _key("interagir")
	if f:
		if dist > REACH + .3: return ""
		if not D.a_moi(f): return "Compagnon de %s" % f.maitre
		var soin: bool = it != "" and (D.gout(f.kind, it) > 0 or D.SOINS.has(it)) and D.pourquoi_pas_soigner(f, it) == ""
		if f.terre > 0.0: return e + "Relever" if soin else "À terre : il lui faut un bandage ou un repas"
		if it.begins_with("selle"): return e + "Poser la selle" if _va(f, it) else _selle_non(f, it)
		if soin: return e + ("Soigner" if D.SOINS.has(it) else "Nourrir")
		return e + "Monter" if D.pourquoi_pas_monter(f) == "" else e + "Parler, monter, soigner"
	if tool() == "bola":
		var non: String = Game.creatures.capture.bola_non(c); return non if non != "" else _key("attaquer") + "Lancer la bola (maintenir pour l'élan)"
	if dist > REACH + .3 or not _aliment(it) and D.gout(c.kind, it) == 0: return ""
	if not D.maitrisee(c) and D.gout(c.kind, it) == 0: return ""
	var non: String = D.pourquoi_pas(c.id, it)
	if non != "": return non
	if Game.creatures.capture.mache(c.id) > 0.0: return "Elle mâche…"
	return e + "Nourrir : %s%s" % [Data.item_name(it), {2: ", son préféré", 4: ", compte quatre fois"}.get(D.gout(c.kind, it), "")]
func _va(f: Dictionary, selle: String) -> bool: return Data.creatures[f.kind].get("selle", "") == selle and f.selle != selle
func _selle_non(f: Dictionary, selle: String) -> String:
	var v: String = Data.creatures[f.kind].get("selle", "")
	return "Trop petite pour être montée" if v == "" else "Elle porte déjà sa selle" if f.selle == selle else "Il lui faut : %s" % Data.item_name(v).to_lower()
func _soin(id: int) -> bool: ## « interagir » sur une bete ; faux : rien pour elle, l'action va a ce qui est derriere
	var c: Creature = Game.creatures.list[id]; var D: Node = Game.dressage; var f: Dictionary = D.fiche_de(id); var it: String = p.held_id()
	if f.is_empty():
		if not _aliment(it) and (it == "" or D.gout(c.kind, it) == 0): return false
		var non: String = D.pourquoi_pas(id, it)
		if non != "": say(non)
		elif Game.creatures.capture.mache(id) <= 0.0: p.hand.swing("donne", .5); p.body.attack(); Game.players_root.acted(); D.nourrir(id, it)
		return true
	if not D.a_moi(f): say("C'est le compagnon de %s" % f.maitre); return true
	var soin: bool = it != "" and (D.gout(f.kind, it) > 0 or D.SOINS.has(it)) and D.pourquoi_pas_soigner(f, it) == ""
	if soin: p.hand.swing("donne", .5); p.body.attack(); Game.players_root.acted(); D.soigner(f.cid, it)
	elif f.terre > 0.0: say("Il lui faut un bandage ou un repas")
	elif it.begins_with("selle"):
		if _va(f, it): p.hand.swing("place", .45); D.seller(f.cid, it)
		else: say(_selle_non(f, it))
	elif D.pourquoi_pas_monter(f) == "": D.monter(f.cid)
	else: Game.event.emit("open_pet", {"cid": f.cid})
	return true

# ------------------------------------------------------------------ sifflet : appui bref, tous suivent ou restent ; maintenu, la roue des ordres
func _siffle(dt: float, free: bool) -> void:
	if free and Input.is_action_just_pressed("siffler") and not (site() and site().actif): _sif = 0.0
	if _sif < 0.0: return
	var bas := Input.is_action_pressed("siffler"); _sif += dt
	if not p.inv.has("sifflet"):
		_sif = -1.0; say("Il te faut un sifflet : 2 os et 1 corde"); return
	if bas and _sif >= .25 and not _roue and free: _roue = true; Game.event.emit("roue", {"on": true})
	if bas and not p.dead: return
	if _roue: _roue = false; Game.event.emit("roue", {"on": false})
	elif free: _rappel()
	_sif = -1.0
func _rappel() -> void:
	var D: Node = Game.dressage; var tous: Array = D.miennes(); var o: Vector3 = p.global_position; var l := []; var ordre := "rester"
	if tous.is_empty(): say("Tu n'as pas encore de compagnon"); return
	coup_de_sifflet()
	var la: Array = tous.filter(func(f: Dictionary) -> bool: return f.id != 0 and f.terre <= 0.0 and f.cav == 0 and D.lieu(f).distance_to(o) < D.SIFFLE)
	l = la.filter(func(f: Dictionary) -> bool: return f.ordre == "suivre")
	if l: _arret = l.map(func(f: Dictionary) -> int: return f.cid)
	else: # ceux qu'on vient d'arreter d'abord, puis les plus proches, tant qu'il reste de la place
		ordre = "suivre"; l = la.filter(func(f: Dictionary) -> bool: return f.ordre in ["rester", "garder"]); var cote := func(f: Dictionary) -> float: return D.lieu(f).distance_to(o) + (0.0 if f.cid in _arret else 200.0)
		l.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return cote.call(x) < cote.call(y)); l = l.slice(0, maxi(1, D.max_actifs()))
	if l.is_empty(): say("Aucun compagnon à portée de sifflet"); return
	D.ordonner(l.map(func(f: Dictionary) -> int: return f.cid), ordre)
	Game.toast.emit((l[0].nom + (" te suit" if ordre == "suivre" else " t'attend ici")) if l.size() == 1 else "%d compagnons %s" % [l.size(), "te suivent" if ordre == "suivre" else "t'attendent ici"], "info")
func coup_de_sifflet(long := false) -> void: ## le son et le geste ; long : ordre choisi sur la roue
	Sfx.at("sifflet_long" if long else "sifflet", p.eye_pos(), 0.0); p.hand.sifflet(); p.body.attack(); Game.players_root.acted()

# ------------------------------------------------------------------ bola : elle prend de l'elan au-dessus de la tete, puis part
func _bola(a: bool, dt: float) -> void:
	_aim = a and _draw > .15
	if a and cd <= 0.0:
		_draw = minf(1.0, _draw + dt / float(item().spd) * (1.0 if p.stam > 5 else .5)); p.tire(dt * 3.0); p.hand.draw = _draw; _tour += dt * lerpf(1.2, 3.2, _draw)
		if _tour >= 1.0: _tour -= 1.0; Sfx.play("bola", lerpf(-16.0, -6.0, _draw), lerpf(.8, 1.15, _draw))
	elif _draw > 0.0:
		if _draw > .3: _lance_bola(_draw)
		_draw = 0.0; _tour = 0.0; p.hand.draw = 0.0
func _lance_bola(k: float) -> void:
	p.inv.remove("bola", 1); cd = .5; var r: Array = p.aim_ray(); var s := .02 * (1.6 if p.running else 1.0) * (1.6 - k)
	var d: Vector3 = (r[1] + Vector3(randfn(0, s), .03 + randfn(0, s), randfn(0, s))).normalized()
	Game.players_root.shoot(r[0] + d * .6, d * lerpf(13.0, 25.0, k) + p.velocity * .4, "bola", 0.0, 0.0)
	Sfx.play("bola", -2.0, 1.25); Sfx.play("balayage", -6.0, .8); p.hand.swing("lance", .45); p.kick(0, -.02); p.body.attack()
## Une fleche soporifique a touche : elle pique a peine, mais le sommeil gagne ; dans la tete, moitie plus.
func endort(h: Dictionary, torp: float) -> void:
	var c: Creature = Game.creatures.list.get(h.id)
	if c == null or c.dead: return
	var tete: bool = h.get("crit", false); var dmg := minf(minf(4.0, c.max_hp * .04), c.hp - 1.0)
	if Game.dressage.etats.get(c.id, {}).get("dort", 0.0) <= 0.0 and dmg > 0.0: Game.creatures.hit(c.id, dmg, p.global_position, "joueur")
	Game.dressage.assommer(c.id, torp * (1.5 if tete else 1.0)); p._calm = 0
	p.hand.impact(tete); p.hit_landed.emit(maxf(dmg, 0.0), tete, h.pos)

# ------------------------------------------------------------------ arc et arbalete
func _ammo() -> String: ## la fleche choisie avec « tourner », sinon la meilleure
	if _fl != "" and p.inv.has(_fl): return _fl
	for f in FLECHES: if p.inv.has(f): return f
	return ""
func _autre_fleche() -> void:
	var l := FLECHES.filter(func(f: String) -> bool: return p.inv.has(f))
	if l.size() < 2: say("Tu n'as qu'une sorte de flèches" if l else "Tu n'as plus de flèches"); return
	_fl = l[(l.find(_ammo()) + 1) % l.size()]; _draw = 0.0; p.hand.draw = 0.0; Sfx.play("glisser"); Game.toast.emit("%s : %d" % [Data.item_name(_fl), p.inv.count(_fl)], "info")
func _bow(a: bool, b: bool, dt: float) -> void:
	var it := item(); var cross: bool = p.held_id() == "arbalete"
	_aim = b; if Input.is_action_just_pressed("tourner"): _autre_fleche()
	if not _loaded and _reload <= 0: _loaded = true; if cross: Sfx.play("arbalete_arme")
	if _ammo() == "":
		if a: say("Tu n'as plus de flèches")
		_draw = 0; p.hand.draw = 0; return
	if cross:
		p.hand.draw = 1.0 if _loaded else 0.0
		if a and _loaded: _shoot(1.0, 58.0, it)
	elif a and _loaded:
		if _draw <= 0: Sfx.play("arc_tend", -2)
		_draw = minf(1, _draw + dt / float(it.spd) * (1.0 if p.stam > 5 else .5)); p.tire(dt * 3); p.hand.draw = _draw
	elif _draw > 0:
		if _draw > .25: _shoot(_draw, lerpf(16, 44, _draw), it)
		_draw = 0; p.hand.draw = 0
func _shoot(power: float, speed: float, it: Dictionary) -> void:
	var am := _ammo(); p.inv.remove(am, 1); var dodo: float = Data.items[am].get("torp", 0.0)
	if dodo > 0.0 and not p.inv.has(am): say("C'était ta dernière flèche soporifique")
	var r: Array = p.aim_ray(); var d: Vector3 = r[1]
	var spread := (.006 if _aim else .03) * (1.6 if p.running else 1.0)
	d = (d + Vector3(randfn(0, spread), randfn(0, spread), randfn(0, spread))).normalized()
	var dmg: float = (float(it.dmg) + float(Data.items[am].get("dmg", 0))) * lerpf(.35, 1.0, power) * (1.0 + p.fx("dmg") + p.fx("bow")) * (1.25 if p.buffs.has("force") else 1.0)
	if dodo > 0.0: dmg = dodo * lerpf(.4, 1.0, power) * (1.2 if p.held_id() == "arbalete" else 1.0)
	Game.players_root.shoot(r[0] + d * .5 - p.head.global_basis.y * .08, d * speed + p.velocity * .5, am, dmg, power * .08 if power >= 1 else 0.0)
	_loaded = false; _reload = float(it.spd) if p.held_id() == "arbalete" else .35
	Sfx.play("arc" if p.held_id() == "arc" else "arbalete"); p.hand.recoil(.8); p.kick(0, .015); p.body.attack(); _wear(1)
	if Game.creatures.has_method("noise"): Game.creatures.noise(p.global_position, 10.0)
func _rod(ap: bool, a: bool, dt: float) -> void:
	_aim = false
	if fishing.active(): fishing.tick(dt, ap, a); return
	if ap and cd <= 0: swing("cast", .7, func(): var r: Array = p.aim_ray(); fishing.cast(r[0] + r[1], r[1], .7), 2)

# ------------------------------------------------------------------ construction : tout est dans scripts/farm/chantier.gd
func site() -> Node3D: return Game.structures.chantier if Game.structures and "chantier" in Game.structures else null
## Mode construction en cours ? Alors les clics et la molette lui appartiennent.
func _building(dt: float, clic: bool, maintenu: bool, droit: bool) -> bool:
	var c := site()
	if c == null: return false
	if not c.actif:
		if c.raccourcis(tgt.id if tgt.get("kind", "") == "structure" else 0): _sw = {}; return true
		if item().get("k", "") == "build": _snap = c.tenir(p.held_id(), dt, clic)
		elif c.objet: _snap = c.tenir("", dt, false)
		return false
	_aim = false; guarding = false; _eat = -1; _draw = 0
	c.tour(dt, clic, maintenu, droit)
	if c.actif: tgt = {}; _set_prompt("", {})
	return true

# ------------------------------------------------------------------ radeau
func leave_raft() -> void: Game.structures.raft.exit()
func raft_tick(iv: Vector2, dt: float) -> void:
	var r: Node = Game.structures.raft; var seat: Transform3D = r.seat()
	if seat == Transform3D.IDENTITY: return
	r.drive(-iv.y, iv.x, dt)
	var turn: float = seat.basis.get_euler().y
	if _raft_yaw < 99: p.yaw = wrapf(p.yaw + wrapf(turn - _raft_yaw, -PI, PI), -PI, PI)
	_raft_yaw = turn; p.global_position = seat.origin
var _raft_yaw := 999.0
func raft_changed(id: int, on: bool) -> void:
	p.raft = id if on else 0; _raft_yaw = 999.0; cancel()
	if not on: p.velocity = Vector3.UP * 2.5; p.on_ground = false; p.position.y += .15
