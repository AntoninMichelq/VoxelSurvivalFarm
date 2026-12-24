extends Node3D
## Apprivoisement et compagnons (docs/APPRIVOISEMENT.md). L'hote fait autorite ; fiches et etats sont connus de tous.
signal change(cid: int) ## une fiche a change ; 0 : la liste
const ORDRES := {"suivre": "Suivre", "rester": "Rester ici", "garder": "Garder", "attaquer": "Attaquer", "libre": "Libre"}
const PRES := 110.0; const MAX_FICHES := 24; const NIV_MAX := 20; const A_TERRE := 180.0; const PORTEE := 4.5; const SIFFLE := 90.0
const SOINS := {"bandage": .35, "elixir": 1.0} ## part de vie rendue, hors nourriture
var fiches := {} ## cid -> fiche
var etats := {} ## id de creature sauvage -> {torp, conf, dort, entrave}
var par_id := {} ## id de creature -> cid
var _next := 1; var _tic := 0.0; var _maj := 0.0; var _mache := {}
func _ready() -> void:
	Net.register_op("nourrit", _nourrit_ok, _nourrit); Net.register_op("assomme", _assomme_ok, _etat); Net.register_op("entrave", _entrave_ok, _etat)
	Net.register_op("ordonne", _ordonne_ok, _ordonne); Net.register_op("nomme", _nomme_ok, func(o): _pose(o.cid, {"nom": o.nom}))
	Net.register_op("selle_", _selle_ok, _selle); Net.register_op("monte_", _monte_ok, _monte); Net.register_op("relache", func(o, peer): return _maitre(o.cid, peer), _fin)
	Net.register_op("soigne", _soigne_ok, _soigne); Net.register_op("coup_monture", _coup_ok, func(_o): pass)
	for n in ["adopte", "fiche_maj", "bete_etat", "fiche_fin"]: Net.register_op(n, func(_o, peer): return peer == Net.me(), {"adopte": _adopte, "fiche_maj": func(o): _pose(o.cid, o.v), "bete_etat": _etat, "fiche_fin": _fin}[n])
	Save.register("dressage", func(): return {"f": _a_sauver(), "n": _next}, _charge)
	Net.left.connect(_parti)
func _a_sauver() -> Dictionary: ## hors du monde, une bete n'a ni creature ni cavalier ; un invite, lui, a besoin des vrais numeros
	return fiches.duplicate(true)
func _charge(d: Dictionary) -> void:
	_next = d.n; fiches = d.f.duplicate(true); par_id.clear()
	for f in fiches.values():
		if Net.is_host(): f.id = 0; f.cav = 0
		elif f.id: par_id[f.id] = f.cid
	change.emit(0)
# ------------------------------------------------------------------ lecture
func fiche_de(id: int) -> Dictionary: return fiches.get(par_id.get(id, 0), {})
func nom_de(peer: int) -> String: return Net.players.get(peer, {"nom": ""}).nom
func pair_de(f: Dictionary) -> int: ## le maitre, s'il est la ; 0 sinon
	for p in Net.players: if Net.players[p].nom == f.maitre: return p
	return 0
func a_moi(f: Dictionary) -> bool: return not f.is_empty() and f.maitre == nom_de(Net.me())
func miennes() -> Array: return fiches.values().filter(a_moi)
func actifs(nom: String) -> int: return fiches.values().filter(func(f): return f.maitre == nom and f.ordre in ["suivre", "garder"]).size()
func max_actifs() -> int: return 2 + int(Game.player.fx("pack"))
func bonus(f: Dictionary, e: String) -> float: return float(f.get("fx", {}).get(e, 0.0)) ## competences du maitre, retenues dans la fiche
func max_hp(f: Dictionary) -> float: return float(Data.creatures[f.kind].hp) * (3.0 if f.alpha else 1.0) * (1.0 + .05 * (f.niv - 1)) * (1.0 + bonus(f, "pet_hp")) + 20.0
func degats(f: Dictionary) -> float: ## les plus petites betes mordent quand meme un peu
	return maxf(float(Data.creatures[f.kind].dmg), 2.0) * (1.6 if f.alpha else 1.0) * (1.0 + .05 * (f.niv - 1)) * (1.0 + bonus(f, "pet_dmg")) * (.7 if f.faim < 15.0 else 1.0)
func gout(kind: String, item: String) -> int:
	var d: Dictionary = Data.creatures[kind]
	return 2 if item == d.prefere else 0 if not item in d.aime else int(Data.items[item].get("ration", 1))
func conf_max(c: Creature) -> float: return float(c.def.conf) * (1.6 if c.alpha else 1.0)
func torp_max(c: Creature) -> float: return float(c.def.torp) * (1.5 if c.alpha else 1.0)
func maitrisee(c: Creature) -> bool: ## se laisse nourrir : endormie, entravee, piegee, ou inoffensive
	var e: Dictionary = etats.get(c.id, {})
	return e.get("dort", 0.0) > 0.0 or e.get("entrave", 0.0) > 0.0 or c.def.get("passive", false) or int(c.def.dmg) == 0
func pourquoi_pas(id: int, item: String) -> String: ## "" si cette bete sauvage peut etre nourrie avec cet objet
	var c: Creature = Game.creatures.list.get(id)
	if c == null or c.dead: return "Elle n'est plus là"
	if gout(c.kind, item) == 0: return "Ça ne l'intéresse pas"
	if int(c.def.tier) > 1 + int(Game.player.fx("tame")): return "Trop féroce : apprends la compétence Dompteur"
	if not maitrisee(c): return "Elle te dévorerait : endors-la ou immobilise-la d'abord"
	if miennes().size() >= MAX_FICHES: return "Tu as déjà %d compagnons" % MAX_FICHES
	return ""
func pourquoi_pas_monter(f: Dictionary) -> String:
	var d: Dictionary = Data.creatures[f.kind]
	if not d.has("monte"): return "Trop petite pour être montée"
	if f.selle == "": return "Il lui faut une selle"
	if f.terre > 0.0: return "Elle est à terre"
	if f.cav != 0: return "Quelqu'un la monte déjà"
	return ""
func talent(e: String) -> float: ## bonus des petites betes qui m'accompagnent, la meilleure de chaque effet
	var best := 0.0
	for f in fiches.values():
		if f.ordre != "suivre" or f.terre > 0.0 or not a_moi(f): continue
		var t: Array = Data.creatures[f.kind].get("talent", [])
		if t and t[0] == e and absf(t[1]) > absf(best) and Game.player.global_position.distance_to(f.pos) < 70.0: best = t[1]
	return best
func titre(c: Creature) -> String:
	var f := fiche_de(c.id); return f.nom if f else c.title()
# ------------------------------------------------------------------ demandes du joueur local
func _fx() -> Dictionary:
	var r := {}
	for e in ["pet_dmg", "pet_hp", "pet_regen", "ride"]: r[e] = Game.player.fx(e)
	return r
func nourrir(id: int, item: String) -> void: Net.op("nourrit", {"id": id, "item": item, "trust": Game.player.fx("trust"), "tame": int(Game.player.fx("tame")), "fx": _fx()})
func assommer(id: int, torp: float) -> void: Net.op("assomme", {"id": id, "torp": torp})
func entraver(id: int, t: float) -> void: Net.op("entrave", {"id": id, "t": t})
func ordonner(cids: Array, o: String, cible := 0, poste := Vector3.INF) -> void: Net.op("ordonne", {"cids": cids, "o": o, "cible": cible, "poste": poste if poste != Vector3.INF else Game.player.global_position, "max": max_actifs(), "fx": _fx()})
func nommer(cid: int, nom: String) -> void: Net.op("nomme", {"cid": cid, "nom": nom})
func seller(cid: int, item: String) -> void: Net.op("selle_", {"cid": cid, "item": item})
func monter(cid: int) -> void: Net.op("monte_", {"cid": cid, "on": true})
func descendre() -> void: if Game.player.mount: Net.op("monte_", {"cid": Game.player.mount, "on": false})
func relacher(cid: int) -> void: Net.op("relache", {"cid": cid})
func soigner(cid: int, item: String) -> void: Net.op("soigne", {"cid": cid, "item": item})
func attaque_monture(genre: String, dir: Vector3) -> void: if Game.player.mount: Net.op("coup_monture", {"cid": Game.player.mount, "genre": genre, "dir": dir})
# ------------------------------------------------------------------ hote : verifications
func _maitre(cid: int, peer: int) -> bool: return fiches.has(cid) and fiches[cid].maitre == nom_de(peer)
func _pres(peer: int, p: Vector3, d: float) -> bool: var l: Dictionary = Game.players_root.positions(); return l.has(peer) and (l[peer] as Vector3).distance_to(p) < d
func _nourrit_ok(o: Dictionary, peer: int) -> bool:
	var c: Creature = Game.creatures.list.get(o.id)
	if c == null or c.dead or par_id.has(o.id) or not Data.items.has(o.item) or not _pres(peer, c.pos, PORTEE + c.radius + 1.5): return false
	var g := gout(c.kind, o.item); var now := Time.get_ticks_msec()
	if g == 0 or not maitrisee(c) or int(c.def.tier) > 1 + clampi(o.tame, 0, 4) or now < int(_mache.get(o.id, 0)): return false
	if fiches.values().filter(func(f): return f.maitre == nom_de(peer)).size() >= MAX_FICHES: return false
	_mache[o.id] = now + 1000 + int(c.def.tier) * 300
	var e: Dictionary = etats.get(o.id, {}); o.conf = minf(float(e.get("conf", 0.0)) + g * (1.0 + clampf(o.trust, 0.0, .6)), conf_max(c)); o.plein = o.conf >= conf_max(c)
	return true
func _nourrit(o: Dictionary) -> void:
	if o.by == Net.me(): Game.player.inv.remove(o.item, 1)
	var c: Creature = Game.creatures.list.get(o.id)
	if c == null: return
	_etat({"id": o.id, "v": {"conf": o.conf}}); c.rig.attack("bite", .5); Sfx.at("manger", c.head_pos())
	if o.plein and Net.is_host(): _adopter(c, o.by, o.fx)
func _assomme_ok(o: Dictionary, peer: int) -> bool:
	var c: Creature = Game.creatures.list.get(o.id)
	if c == null or c.dead or par_id.has(o.id) or not _pres(peer, c.pos, 140.0): return false
	var e: Dictionary = etats.get(o.id, {}); var t := minf(float(e.get("torp", 0.0)) + clampf(o.torp, 0.0, 60.0), torp_max(c)); o.v = {"torp": t}
	if t >= torp_max(c): o.v.dort = 55.0 + 14.0 * int(c.def.tier)
	return true
func _entrave_ok(o: Dictionary, peer: int) -> bool:
	var c: Creature = Game.creatures.list.get(o.id)
	if c == null or c.dead or par_id.has(o.id) or c.height > 2.4 or not _pres(peer, c.pos, 60.0): return false
	o.v = {"entrave": clampf(o.t, 0.0, 20.0)}; return true
func _etat(o: Dictionary) -> void:
	if not etats.has(o.id): etats[o.id] = {"torp": 0.0, "conf": 0.0, "dort": 0.0, "entrave": 0.0}
	etats[o.id].merge(o.v, true)
func _adopter(c: Creature, peer: int, fx: Dictionary) -> void: ## hote
	var nom := nom_de(peer); var libre := actifs(nom) < 2
	var f := {"cid": _next, "kind": c.kind, "nom": String(c.def.n), "maitre": nom, "alpha": c.alpha, "v": c.variant, "hp": 0.0, "faim": 70.0, "niv": 1, "xp": 0, "ordre": "suivre" if libre else "rester", "poste": c.pos, "pos": c.pos, "yaw": c.yaw, "selle": "", "cav": 0, "id": c.id, "terre": 0.0, "cible": 0, "fx": fx}
	f.hp = maxf(max_hp(f) * .5, c.hp); Net.op("adopte", {"f": f}); Net.give(peer, {}, int(float(c.def.xp) * 1.5), 0)
func _adopte(o: Dictionary) -> void:
	var f: Dictionary = o.f; fiches[f.cid] = f; _next = maxi(_next, f.cid + 1); par_id[f.id] = f.cid; etats.erase(f.id)
	var c: Creature = Game.creatures.list.get(f.id)
	if c: c.max_hp = max_hp(f); c.hp = f.hp; if Net.is_host(): Game.creatures.cerveau_allie(c, f)
	if a_moi(f): Game.event.emit("tame", {"kind": f.kind, "cid": f.cid}); Sfx.play("niveau", -6.0)
	change.emit(0)
func _ordonne_ok(o: Dictionary, peer: int) -> bool:
	if not ORDRES.has(o.o): return false
	var l := []; var n := actifs(nom_de(peer))
	for cid in o.cids:
		if not cid is int or not _maitre(cid, peer) or cid in l: continue
		if o.o in ["suivre", "garder"] and not fiches[cid].ordre in ["suivre", "garder"]:
			if n >= clampi(o.max, 2, 6): continue
			n += 1
		l.append(cid)
	o.cids = l; return l.size() > 0
func _ordonne(o: Dictionary) -> void:
	for cid in o.cids:
		var v := {"cible": o.cible, "fx": o.fx}
		if o.o != "attaquer": v.ordre = o.o; v.cible = 0
		if o.o in ["rester", "garder"]: v.poste = fiches[cid].pos if o.o == "rester" else o.poste
		_pose(cid, v)
func _nomme_ok(o: Dictionary, peer: int) -> bool: o.nom = o.nom.replace("\n", " ").strip_edges().left(20); return o.nom != "" and _maitre(o.cid, peer)
func _selle_ok(o: Dictionary, peer: int) -> bool:
	if not _maitre(o.cid, peer): return false
	var f: Dictionary = fiches[o.cid]; o.avant = f.selle
	return f.cav == 0 and o.item != f.selle and _pres(peer, f.pos, 9.0) and (o.item == "" or o.item == Data.creatures[f.kind].get("selle", ""))
func _selle(o: Dictionary) -> void:
	if o.by == Net.me():
		if o.item != "": Game.player.inv.remove(o.item, 1)
		if o.avant != "": Game.player.give_or_drop(o.avant, 1)
	_pose(o.cid, {"selle": o.item})
func _monte_ok(o: Dictionary, peer: int) -> bool:
	if not fiches.has(o.cid): return false
	var f: Dictionary = fiches[o.cid]
	if not o.on: return f.cav == peer
	return _maitre(o.cid, peer) and pourquoi_pas_monter(f) == "" and _pres(peer, f.pos, 9.0) and not fiches.values().any(func(q): return q.cav == peer)
func _monte(o: Dictionary) -> void:
	_pose(o.cid, {"cav": o.by if o.on else 0})
	if o.by == Net.me(): Game.player.monture.change(o.cid if o.on else 0)
func _soigne_ok(o: Dictionary, peer: int) -> bool:
	if not _maitre(o.cid, peer): return false
	var f: Dictionary = fiches[o.cid]; var g := gout(f.kind, o.item) if Data.items.has(o.item) else 0; var s: float = SOINS.get(o.item, 0.0)
	if (g == 0 and s == 0.0) or not _pres(peer, f.pos, 9.0) or (f.terre <= 0.0 and f.faim > 97.0 and f.hp >= max_hp(f)): return false
	o.v = {"faim": minf(f.faim + 18.0 * g, 100.0), "hp": minf(f.hp + max_hp(f) * (s if s > 0.0 else .06 * g), max_hp(f)), "terre": 0.0}; return true
func _soigne(o: Dictionary) -> void:
	if o.by == Net.me(): Game.player.inv.remove(o.item, 1)
	_pose(o.cid, o.v); var c: Creature = Game.creatures.list.get(fiches[o.cid].id)
	if c: c.rig.attack("bite", .5); Sfx.at("manger", c.head_pos())
func _coup_ok(o: Dictionary, peer: int) -> bool:
	if not fiches.has(o.cid) or fiches[o.cid].cav != peer or not o.genre in ["coup", "special", "cri"]: return false
	var c: Creature = Game.creatures.list.get(fiches[o.cid].id)
	if c and c.brain and c.brain.has_method("coup_monte"): c.brain.coup_monte(o.genre, o.dir)
	return false # l'animation part par Creatures.send_act
func _pose(cid: int, v: Dictionary) -> void: ## change des champs d'une fiche, chez tous
	if not fiches.has(cid): return
	var f: Dictionary = fiches[cid]
	if v.has("id"): par_id.erase(f.id); if v.id: par_id[v.id] = cid
	f.merge(v, true); var c: Creature = Game.creatures.list.get(f.id)
	if c: c.max_hp = max_hp(f); c.hp = f.hp
	change.emit(cid)
func _fin(o: Dictionary) -> void:
	if not fiches.has(o.cid): return
	var f: Dictionary = fiches[o.cid]; fiches.erase(o.cid); par_id.erase(f.id)
	if f.cav == Net.me(): Game.player.monture.change(0)
	if Net.is_host() and o.get("by", 0) and Game.creatures.list.has(f.id) and not o.get("mort", false): Game.creatures.cerveau_sauvage(Game.creatures.list[f.id])
	change.emit(0)
func _parti(peer: int) -> void:
	if not Net.is_host(): return
	for f in fiches.values(): if f.cav == peer: Net.op("fiche_maj", {"cid": f.cid, "v": {"cav": 0}})
