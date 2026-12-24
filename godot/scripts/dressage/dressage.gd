extends Node3D
## Apprivoisement et compagnons (docs/APPRIVOISEMENT.md). L'hote fait autorite ; fiches et etats sont connus de tous.
signal change(cid: int) ## une fiche a change ; 0 : la liste
const ORDRES := {"suivre": "Suivre", "rester": "Rester ici", "garder": "Garder", "attaquer": "Attaquer", "libre": "Libre"}
const PRES := 110.0; const MAX_FICHES := 24; const NIV_MAX := 20; const A_TERRE := 180.0; const PORTEE := 4.5; const SIFFLE := 90.0
const LOIN := 25.0; const REJOINT := 60.0; const COINCE := 6.0 ## metres de marge avant de quitter le monde ; distance et temps apres lesquels elle rejoint son maitre
const FAIM := 100.0 / 48.0; const GUERIT := .2; const BOUCHEE := 18.0 ## par heure de jeu (50 s) : deux jours pleins pour avoir faim, cinq heures pour guerir
const SOINS := {"bandage": .35, "elixir": 1.0} ## part de vie rendue, hors nourriture
const FX := {"pet_dmg": .4, "pet_hp": .48, "pet_regen": 1.0, "ride": .18, "pack": 4.0} ## competences du maitre gardees dans la fiche, et leur plus haute valeur
const VIDE := {"nom": "", "maitre": "", "alpha": false, "v": 0, "taille": 1.0, "hp": 1.0, "faim": 70.0, "niv": 1, "xp": 0.0, "ordre": "rester", "poste": Vector3.ZERO, "pos": Vector3.ZERO, "yaw": 0.0, "selle": "", "cav": 0, "id": 0, "terre": 0.0, "cible": 0, "fx": {}}
var fiches := {} ## cid -> fiche
var etats := {} ## id de creature sauvage -> {torp, conf, dort, entrave}
var par_id := {} ## id de creature -> cid
var talents := {} ## effet -> bonus des petites betes qui m'accompagnent, relu par Progress.fx
var _next := 1
var _tic := 0.0; var _n := 0; var _clock := 0.0; var _v := {}; var _cherche := 0 ## hote : cid -> etat passager (voir _passager) ; recherches de place permises pendant ce quart de seconde
var _rayons := {}; var _forme := PhysicsShapeQueryParameters3D.new()
func _ready() -> void:
	Net.register_op("nourrit", _nourrit_ok, _nourrit); Net.register_op("assomme", _assomme_ok, _etat); Net.register_op("entrave", _entrave_ok, _etat)
	Net.register_op("ordonne", _ordonne_ok, _ordonne); Net.register_op("nomme", _nomme_ok, func(o): _pose(o.cid, {"nom": o.nom}))
	Net.register_op("selle_", _selle_ok, _selle); Net.register_op("monte_", _monte_ok, _monte); Net.register_op("relache", _relache_ok, _fin); Net.register_op("savoirs", _savoirs_ok, _savoirs)
	Net.register_op("soigne", _soigne_ok, _soigne); Net.register_op("coup_monture", _coup_ok, func(_o): pass)
	for n in ["adopte", "fiche_maj", "fiches_lot", "mange", "bete_etat", "fiche_fin"]: Net.register_op(n, func(_o, peer): return peer == Net.me(), {"adopte": _adopte, "fiche_maj": func(o): _pose(o.cid, o.v), "fiches_lot": _lot, "mange": _mange, "bete_etat": _etat, "fiche_fin": _fin}[n])
	Save.register("dressage", func(): return {"f": fiches.duplicate(true), "n": _next, "e": etats.duplicate(true), "hote": nom_de(1)}, _charge)
	Net.left.connect(_parti); Game.event.connect(func(n, _d): if n == "skill": _dit_savoirs())
	_forme.shape = CylinderShape3D.new(); _forme.collision_mask = 2 | 4
## Une partie enregistree : ni creature, ni cavalier, ni bete sauvage endormie. Un invite, lui, a besoin des vrais numeros.
func _charge(d: Variant) -> void:
	if not d is Dictionary: return
	var hote := Net.is_host(); fiches = {}; par_id.clear(); _v.clear(); _next = maxi(1, int(d.get("n", 1)))
	for cid in d.get("f", {}):
		var f: Dictionary = VIDE.duplicate(true); f.merge((d.f[cid] as Dictionary).duplicate(true), true)
		if not Data.creatures.has(f.get("kind", "")): continue # espece disparue d'une version a l'autre
		f.cid = cid; _next = maxi(_next, cid + 1); fiches[cid] = f
		if not Data.items.has(f.selle): f.selle = ""
		if hote:
			f.id = 0; f.cav = 0; f.cible = 0
			if f.maitre == d.get("hote", ""): f.maitre = nom_de(1) # l'hote a change de nom depuis : ses betes le reconnaissent
		elif f.id: par_id[f.id] = cid
	if not hote: etats = d.get("e", {}).duplicate(true)
	change.emit(0)
# ------------------------------------------------------------------ lecture
func fiche_de(id: int) -> Dictionary: return fiches.get(par_id.get(id, 0), {})
func nom_de(peer: int) -> String: return Net.players.get(peer, {"nom": ""}).nom
func pair_de(f: Dictionary) -> int: ## le maitre, s'il est la ; 0 sinon
	for p in Net.players: if Net.players[p].nom == f.maitre: return p
	return 0
func previent(f: Dictionary, t: String, k := "info") -> void: ## hote : un mot au maitre, s'il est la
	var q := pair_de(f); if q: Game.structures.dire(q, t, k)
func a_moi(f: Dictionary) -> bool: return not f.is_empty() and f.maitre == nom_de(Net.me())
func miennes() -> Array: return fiches.values().filter(a_moi)
func actifs(nom: String) -> int: return fiches.values().filter(func(f): return f.maitre == nom and f.ordre in ["suivre", "garder"]).size()
func max_actifs() -> int: return 2 + int(Game.player.fx("pack"))
func bonus(f: Dictionary, e: String) -> float: return float(f.get("fx", {}).get(e, 0.0)) ## competences du maitre, retenues dans la fiche
func creature(f: Dictionary) -> Creature: return Game.creatures.list.get(f.get("id", 0)) if Game.creatures else null ## null : hors du monde, ou trop loin pour etre vue
func lieu(f: Dictionary) -> Vector3: var c := creature(f); return c.pos if c else f.pos
func besoin(f: Dictionary) -> int: return int((20.0 + float(Data.creatures[f.kind].xp) * .4) * (1.0 + .3 * (f.niv - 1))) ## experience pour le niveau suivant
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
func pourquoi_pas_soigner(f: Dictionary, item: String) -> String: ## "" si ce compagnon peut prendre cet objet
	if not Data.items.has(item) or (gout(f.kind, item) == 0 and not SOINS.has(item)): return "Ça ne l'intéresse pas"
	if f.terre <= 0.0 and f.hp >= max_hp(f) - .5 and (SOINS.has(item) or f.faim > 97.0): return "%s est en pleine forme" % f.nom if SOINS.has(item) else "%s n'a plus faim" % f.nom
	return ""
func talent(e: String) -> float: return talents.get(e, 0.0) ## bonus des petites betes qui m'accompagnent, la meilleure de chaque effet
func _refais_talents() -> void: ## une fois par seconde : Progress.fx n'a plus qu'a lire
	var r := {}
	if not Game.player.dead:
		for f in fiches.values():
			if f.ordre != "suivre" or f.terre > 0.0 or f.id == 0 or not a_moi(f): continue
			var t: Array = Data.creatures[f.kind].get("talent", [])
			if t and absf(t[1]) > absf(r.get(t[0], 0.0)) and Game.player.global_position.distance_to(lieu(f)) < 70.0: r[t[0]] = float(t[1])
	talents = r; Game.player.progress.talents = r
func titre(c: Creature) -> String:
	var f := fiche_de(c.id); return f.nom if f else c.title()
# ------------------------------------------------------------------ demandes du joueur local
func _fx() -> Dictionary:
	var r := {}
	for e in FX: r[e] = Game.player.fx(e)
	return r
func _dit_savoirs() -> void: ## le maitre a appris quelque chose, ou revient avec plus de competences
	var x := _fx(); if miennes().any(func(f): return f.fx != x): Net.op("savoirs", {"fx": x})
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
	if c == null or c.dead or par_id.has(o.id) or not Data.items.has(o.item) or not _pres(peer, c.transform * c.center, PORTEE + c.sphere): return false
	var g := gout(c.kind, o.item)
	if g == 0 or not maitrisee(c) or int(c.def.tier) > 1 + clampi(o.tame, 0, 4) or Game.creatures.capture.mache(o.id) > .05: return false
	if fiches.values().filter(func(f): return f.maitre == nom_de(peer)).size() >= MAX_FICHES: return false
	var e: Dictionary = etats.get(o.id, {}); o.conf = minf(float(e.get("conf", 0.0)) + g * (1.0 + clampf(o.trust, 0.0, .6)), conf_max(c)); o.plein = o.conf >= conf_max(c)
	return true
func _nourrit(o: Dictionary) -> void:
	if o.by == Net.me(): Game.player.inv.remove(o.item, 1)
	var c: Creature = Game.creatures.list.get(o.id)
	if c == null: return
	_etat({"id": o.id, "v": {"conf": o.conf}}); Game.creatures.capture.bouchee(c, o)
	if o.plein and Net.is_host(): _adopter(c, o.by, o.fx)
func _assomme_ok(o: Dictionary, peer: int) -> bool:
	var c: Creature = Game.creatures.list.get(o.id)
	if c == null or c.dead or par_id.has(o.id) or not _pres(peer, c.pos, 140.0): return false
	var e: Dictionary = etats.get(o.id, {}); var t := minf(float(e.get("torp", 0.0)) + clampf(o.torp, 0.0, 60.0), torp_max(c)); o.v = {"torp": t}
	if t >= torp_max(c) or e.get("dort", 0.0) > 0.0: o.v.dort = Game.creatures.capture.duree(c) * t / torp_max(c) # endormie, une fleche de plus prolonge le somme
	return true
func _entrave_ok(o: Dictionary, peer: int) -> bool:
	var c: Creature = Game.creatures.list.get(o.id)
	if c == null or c.dead or par_id.has(o.id) or Game.creatures.capture.bola_non(c) != "" or not _pres(peer, c.pos, 60.0): return false
	o.v = {"entrave": clampf(o.t, 0.0, CreatureCapture.BOLA)}; return true
func _etat(o: Dictionary) -> void:
	if not etats.has(o.id): etats[o.id] = {"torp": 0.0, "conf": 0.0, "dort": 0.0, "entrave": 0.0}
	etats[o.id].merge(o.v, true)
	if Game.creatures: Game.creatures.capture.recu(o)
func _adopter(c: Creature, peer: int, fx: Dictionary) -> void: ## hote
	fx = _fx_propre(fx); var nom := nom_de(peer); var libre := actifs(nom) < 2 + int(fx.pack); var n := 1; var base := String(c.def.n)
	while fiches.values().any(func(q): return q.maitre == nom and q.nom == (base if n == 1 else "%s %d" % [base, n])): n += 1
	var f := {"cid": _next, "kind": c.kind, "nom": base if n == 1 else "%s %d" % [base, n], "maitre": nom, "alpha": c.alpha, "v": c.variant, "taille": c.size_, "hp": 0.0, "faim": 70.0, "niv": 1, "xp": 0.0, "ordre": "suivre" if libre else "rester", "poste": c.pos, "pos": c.pos, "yaw": c.yaw, "selle": "", "cav": 0, "id": c.id, "terre": 0.0, "cible": 0, "fx": fx}
	f.hp = maxf(max_hp(f) * .5, minf(c.hp, max_hp(f))); Net.op("adopte", {"f": f}); Net.give(peer, {}, int(float(c.def.xp) * 1.5), 0)
func _adopte(o: Dictionary) -> void:
	var f: Dictionary = o.f.duplicate(true); fiches[f.cid] = f; _next = maxi(_next, f.cid + 1); par_id[f.id] = f.cid; etats.erase(f.id)
	var c := creature(f)
	if c: _habille(c, f); if Net.is_host(): Game.creatures.cerveau_allie(c, f)
	if a_moi(f): Game.event.emit("tame", {"kind": f.kind, "cid": f.cid}); Game.event.emit("pack", {"n": miennes().size()}); Sfx.play("apprivoise")
	elif c: Sfx.at("apprivoise", c.pos, -4.0)
	if c: Game.creatures.fx.contentement(c)
	change.emit(0)
func _fx_propre(d: Dictionary) -> Dictionary: ## un invite peut envoyer n'importe quoi
	var r := {}
	for e in FX: r[e] = clampf(float(d[e]), 0.0, FX[e]) if typeof(d.get(e)) in [TYPE_INT, TYPE_FLOAT] else 0.0
	return r
func _savoirs_ok(o: Dictionary, peer: int) -> bool: o.fx = _fx_propre(o.fx); o.nom = nom_de(peer); return true
func _savoirs(o: Dictionary) -> void: for f in fiches.values(): if f.maitre == o.nom: _pose(f.cid, {"fx": o.fx.duplicate()})
## Un ordre se donne a portee de sifflet ; celles qui suivent leur maitre hors du monde sont toujours avec lui.
func _ordonne_ok(o: Dictionary, peer: int) -> bool:
	var la: Dictionary = Game.players_root.positions()
	if not ORDRES.has(o.o) or not la.has(peer): return false
	var q: Vector3 = la[peer]; var b: Creature = Game.creatures.list.get(o.cible)
	if o.o == "attaquer" and (b == null or b.dead or par_id.has(o.cible) or b.pos.distance_to(q) > 140.0): return false
	if not o.poste.distance_to(q) < 60.0: o.poste = q
	o.fx = _fx_propre(o.fx); var l := []; var postes := {}; var nom := nom_de(peer); var n := actifs(nom); var refus := ""; var mx := clampi(o.max, 2, 6)
	for cid in o.cids:
		if not cid is int or not _maitre(cid, peer) or cid in l: continue
		var f: Dictionary = fiches[cid]; var p := lieu(f)
		if p.distance_to(q) > SIFFLE + 10.0 and (f.id or f.ordre != "suivre"): refus = "%s est trop loin pour t'entendre" % f.nom; continue
		if o.o in ["suivre", "garder"] and not f.ordre in ["suivre", "garder"]:
			if n >= mx: refus = "Tu ne peux mener que %d compagnons à la fois" % mx; continue
			n += 1
		l.append(cid); postes[cid] = o.poste if o.o == "garder" else p
	o.cids = l; o.postes = postes
	if refus != "": Game.structures.dire(peer, refus, "mal")
	return l.size() > 0
func _ordonne(o: Dictionary) -> void:
	Game.creatures.capture.siffle(o.by)
	for cid in o.cids:
		var v := {"cible": o.cible, "fx": o.fx.duplicate()}
		if o.o != "attaquer": v.ordre = o.o; v.cible = 0; v.poste = o.postes[cid]
		_pose(cid, v)
func _nomme_ok(o: Dictionary, peer: int) -> bool:
	var t := ""
	for x: String in o.nom: if x.unicode_at(0) >= 32 and x.unicode_at(0) != 127 and not x in "[]": t += x # ni saut de ligne, ni balise
	o.nom = t.strip_edges().left(20).strip_edges(); return o.nom != "" and _maitre(o.cid, peer)
func _selle_ok(o: Dictionary, peer: int) -> bool:
	if not _maitre(o.cid, peer): return false
	var f: Dictionary = fiches[o.cid]; o.avant = f.selle
	return f.cav == 0 and o.item != f.selle and _pres(peer, lieu(f), 9.0) and (o.item == "" or o.item == Data.creatures[f.kind].get("selle", ""))
func _selle(o: Dictionary) -> void:
	if o.by == Net.me():
		if o.item != "": Game.player.inv.remove(o.item, 1)
		if o.avant != "": Game.player.give_or_drop(o.avant, 1)
	_pose(o.cid, {"selle": o.item})
func _monte_ok(o: Dictionary, peer: int) -> bool:
	if not fiches.has(o.cid): return false
	var f: Dictionary = fiches[o.cid]; o.pos = lieu(f)
	if not o.on: return f.cav == peer
	return _maitre(o.cid, peer) and creature(f) != null and pourquoi_pas_monter(f) == "" and _pres(peer, o.pos, 9.0) and not fiches.values().any(func(q): return q.cav == peer)
func _monte(o: Dictionary) -> void: ## a terre, elle garde l'endroit ou on l'a laissee
	_pose(o.cid, {"cav": o.by} if o.on else {"cav": 0, "poste": o.pos, "pos": o.pos})
func _soigne_ok(o: Dictionary, peer: int) -> bool:
	if not _maitre(o.cid, peer): return false
	var f: Dictionary = fiches[o.cid]; var g := gout(f.kind, o.item) if Data.items.has(o.item) else 0; var s: float = SOINS.get(o.item, 0.0)
	if pourquoi_pas_soigner(f, o.item) != "" or not _pres(peer, lieu(f), 9.0) or _clock < float(_passager(f).bouche): return false
	var mx := max_hp(f); _passager(f).bouche = _clock + .8
	o.v = {"faim": minf(f.faim + BOUCHEE * g, 100.0), "hp": minf(f.hp + mx * (s if s > 0.0 else .06 * g), mx), "terre": 0.0}
	if f.terre > 0.0: o.v.hp = maxf(o.v.hp, mx * .25)
	elif g > 0: gagne(f.cid, besoin(f) * .02 * g) # bien soignee, elle progresse aussi
	return true
func _soigne(o: Dictionary) -> void:
	if o.by == Net.me(): Game.player.inv.remove(o.item, 1)
	_pose(o.cid, o.v); var c: Creature = Game.creatures.list.get(fiches[o.cid].id)
	if c: c.rig.attack("bite", .5); c.mache()
func _coup_ok(o: Dictionary, peer: int) -> bool:
	if not fiches.has(o.cid) or fiches[o.cid].cav != peer or not o.genre in ["coup", "special", "cri"]: return false
	var c := creature(fiches[o.cid]); var dir: Vector3 = o.dir.normalized()
	if c and c.brain and c.brain.has_method("coup_monte"): c.brain.coup_monte(o.genre, dir if dir != Vector3.ZERO else c.fwd())
	return false # l'animation part par Creatures.send_act
# ------------------------------------------------------------------ fiches : changements, chez tous
func _maj(cid: int, v: Dictionary) -> void: Net.op("fiche_maj", {"cid": cid, "v": v}) ## hote
func _pose(cid: int, v: Dictionary) -> void:
	if not fiches.has(cid): return
	var f: Dictionary = fiches[cid]; var moi := a_moi(f); var niv: int = f.niv; var cav: int = f.cav
	if v.has("id") and v.id != f.id:
		var o := creature(f); par_id.erase(f.id)
		if o: Game.creatures.remove(o)
		if v.id: par_id[v.id] = cid
	f.merge(v, true); if _v.has(cid): _v[cid].dit.merge(v, true)
	var c := creature(f)
	if c: _habille(c, f)
	if f.cav != cav:
		if cav == Net.me(): Game.player.monture.change(0)
		if f.cav == Net.me(): Game.player.monture.change(cid)
	if moi and f.niv > niv:
		Game.event.emit("pet_level", {"cid": cid, "niv": f.niv}); Game.toast.emit("%s passe au niveau %d" % [f.nom, f.niv], "bien"); if c: Sfx.at("niveau", c.pos, -8.0, 1.2)
	change.emit(cid)
func _lot(o: Dictionary) -> void: for cid in o.l: _pose(cid, o.l[cid])
func accueille(c: Creature) -> void: ## une creature vient d'apparaitre pour une fiche (Creatures._make)
	var f := fiche_de(c.id); if f: _habille(c, f); change.emit(f.cid)
func _habille(c: Creature, f: Dictionary) -> void: ## taille, vie et nom de la fiche
	if absf(c.size_ - f.taille) > .0005: c.retaille(f.taille)
	c.max_hp = max_hp(f); c.hp = f.hp
func _fin(o: Dictionary) -> void: ## relachee, ou morte (mort)
	if not fiches.has(o.cid): return
	var f: Dictionary = fiches[o.cid]; var c := creature(f); var moi := a_moi(f); var ou := lieu(f); var mort: bool = o.get("mort", false); var hote := Net.is_host()
	fiches.erase(o.cid); par_id.erase(f.id); _v.erase(o.cid); _sale()
	if f.cav == Net.me(): Game.player.monture.change(0)
	if f.selle != "" and hote:
		if mort: Game.players_root.drop_bag(ou, [Game.player.Inventory.make(f.selle)], "Selle de %s" % f.nom)
		else: Net.give(o.by, {f.selle: 1})
	if mort:
		if c: Game.creatures._forget(c); c.die()
		if moi: Game.event.emit("pet_dead", {"cid": o.cid, "kind": f.kind, "nom": f.nom}); Game.toast.emit("%s est mort%s" % [f.nom, "e" if Data.creatures[f.kind].get("f", false) else ""], "mal"); Sfx.play("blesse")
	elif c:
		var part: float = c.hp / c.max_hp; c.max_hp = float(c.def.hp) * (3.0 if c.alpha else 1.0); c.hp = maxf(c.max_hp * part, 1.0)
		if hote: _libere(c, Game.players_root.positions().get(o.by, ou))
	change.emit(0)
func _relache_ok(o: Dictionary, peer: int) -> bool: return _maitre(o.cid, peer) and fiches[o.cid].cav in [0, peer]
func _libere(c: Creature, de: Vector3) -> void: ## hote : elle s'eloigne de son ancien maitre et l'ignore un moment
	var m: Creatures = Game.creatures; m.cerveau_sauvage(c); c.calme = m.clock + 45.0; c.aides.clear()
	var b := c.brain; var au := CreatureBrain.flat(c.pos - de).normalized(); if au == Vector3.ZERO: au = c.fwd()
	b.herd.home = c.pos + au * 70.0; b.herd.goal = b.herd.home
	if b is BrainLand: b.fear = de; b.set_mode(BrainLand.Mode.FUITE, 14.0)
	elif b is BrainSea: b.dest = Vector3(b.herd.home.x, c.pos.y, b.herd.home.z); b.t = 16.0
	else: b.damaged(0, de, 0.0)
# ------------------------------------------------------------------ hote : presence dans le monde
func _passager(f: Dictionary) -> Dictionary: ## c : horloge du dernier passage ; h : heure ; coup : dernier coup recu ; p, m, d, t : fenetre pour juger si elle est coincee ; dit : derniers chiffres diffuses
	if not _v.has(f.cid): _v[f.cid] = {"c": _clock, "h": Game.total_hours(), "coup": -99.0, "p": f.pos, "m": Vector3.INF, "d": 0.0, "t": 0.0, "parti": 0.0, "att": 0.0, "bouche": 0.0, "neuf": true, "dit": {"hp": f.hp, "faim": f.faim, "xp": f.xp, "pos": f.pos}}
	return _v[f.cid]
var _a_refaire := true
func _sale() -> void: _a_refaire = true
func _process(dt: float) -> void:
	if not Game.running or Game.player == null: return
	_clock += dt; _tic += dt
	if _tic < .25: return
	var t := _tic; _tic = 0.0; _n += 1
	if Net.is_host():
		var ps: Dictionary = Game.players_root.positions(); _cherche = 1
		for cid: int in fiches.keys(): if (cid + _n) % 4 == 0 and fiches.has(cid): _passe(fiches[cid], ps) # chaque fiche une fois par seconde
		if _n % 8 == 0: _diffuse()
	else:
		for f in fiches.values():
			var c := creature(f); if c: f.pos = c.pos; f.yaw = c.yaw
			if f.terre > 0.0: f.terre = maxf(f.terre - t, .1) # l'hote dira la fin
	if _n == 4: _dit_savoirs()
	if _a_refaire or _n % 4 == 0: _a_refaire = false; _refais_talents()
func _passe(f: Dictionary, ps: Dictionary) -> void:
	var v := _passager(f); var dt := minf(_clock - v.c, 5.0); v.c = _clock
	if f.id and creature(f) == null: _maj(f.cid, {"id": 0}) # retiree par ailleurs
	var c := creature(f); var p := pair_de(f)
	if c: f.pos = c.pos; f.yaw = c.yaw
	if f.cav and not ps.has(f.cav): _maj(f.cid, {"cav": 0, "poste": f.pos}) # cavalier mort ou parti
	if c: _reste(f, v, c, p, ps, dt)
	else: _revient(f, v, p, ps)
	if fiches.has(f.cid): _vit(f, v, dt, p != 0)
## Son creature est la : doit-elle quitter le monde, ou rejoindre son maitre ?
func _reste(f: Dictionary, v: Dictionary, c: Creature, p: int, ps: Dictionary, dt: float) -> void:
	v.neuf = false
	if f.cav or ps.is_empty(): return
	if p == 0: # maitre parti : elle s'endort hors du monde des que personne ne la regarde
		v.parti += dt
		if v.parti > 40.0 or not _vue(c.pos, c.height, ps): v.parti = 0.0; _sort(f)
		return
	v.parti = 0.0
	if _loin(c.pos, ps) > _portee(f) + LOIN: _sort(f); return
	if f.ordre != "suivre" or f.terre > 0.0 or not ps.has(p): v.m = Vector3.INF; return
	var o: Vector3 = ps[p]; var d := CreatureBrain.flat(o - c.pos).length(); v.t += dt
	if v.m == Vector3.INF or c.hunting or d < (40.0 if c.def.k in ["swim", "fish"] else 14.0 + c.radius * 2.0): v.p = c.pos; v.m = o; v.d = d; v.t = 0.0
	var coince: bool = v.t >= COINCE and (c.pos.distance_to(v.p) < 3.0 or (o.distance_to(v.m) < 3.0 and d > v.d - 3.0))
	if v.t >= COINCE and not coince: v.p = c.pos; v.m = o; v.d = d; v.t = 0.0
	if not (coince or (d > REJOINT and (not c.hunting or d > REJOINT + 30.0))) or _clock < v.att or _cherche <= 0 or _vue(c.pos, c.height, ps): return
	_cherche -= 1; v.att = _clock + 3.0
	var q := _cache(f, p, ps, c.height, d > REJOINT)
	if q != Vector3.INF and CreatureBrain.flat(q - o).length() < d - 6.0: _saute(f, c, q, o); v.m = Vector3.INF
## Elle est hors du monde : peut-elle y revenir ?
func _revient(f: Dictionary, v: Dictionary, p: int, ps: Dictionary) -> void:
	if p == 0 or ps.is_empty() or _clock < v.att or _cherche <= 0: return
	var suit: bool = f.ordre == "suivre" and f.terre <= 0.0 and ps.has(p); var ou: Vector3 = f.pos
	if f.terre <= 0.0 and f.ordre in ["rester", "garder"] and (f.ordre == "rester" or f.pos.distance_to(f.poste) > 22.0): ou = f.poste
	var pres: bool = ou.distance_to(ps[p]) < REJOINT if suit else _loin(ou, ps) < _portee(f)
	if not (pres or suit) or not Game.creatures.loaded(f.kind): return # modele lu en arriere-plan
	_cherche -= 1; v.att = _clock + 3.0
	var q := _libre(f, ou) if pres else Vector3.INF
	if q == Vector3.INF and suit: q = _cache(f, p, ps, float(Data.creatures[f.kind].h), true)
	if q != Vector3.INF: _entre(f, q, ps[p] if suit and not pres else Vector3.INF)
func _loin(q: Vector3, ps: Dictionary) -> float:
	var b := INF
	for k in ps: b = minf(b, q.distance_squared_to(ps[k]))
	return sqrt(b)
func _portee(f: Dictionary) -> float: return PRES + (40.0 if float(Data.creatures[f.kind].h) >= 3.0 and Data.creatures[f.kind].k in ["biped", "quad", "fly"] else 0.0) ## une grande bete qui surgit se remarque de plus loin
func _sort(f: Dictionary) -> void: _maj(f.cid, {"id": 0, "pos": f.pos, "yaw": f.yaw})
func _entre(f: Dictionary, q: Vector3, vers: Vector3) -> void:
	var m: Creatures = Game.creatures; var id := m.numero(); f.id = id; par_id[id] = f.cid; f.pos = q
	if vers != Vector3.INF: f.yaw = CreatureBrain.yaw_of(vers - q)
	var c := m._make(id, f.kind, f.alpha, f.v); _rayons[f.kind] = c.radius / c.size_; c.pos = q; c.yaw = f.yaw
	m.cerveau_allie(c, f); c.apply_pose(); _maj(f.cid, {"id": id, "pos": c.pos, "yaw": c.yaw})
func _saute(f: Dictionary, c: Creature, q: Vector3, vers: Vector3) -> void: ## change de place, et de numero : chez les invites, rien ne glisse d'un endroit a l'autre
	var m: Creatures = Game.creatures; m.list.erase(c.id); m._gone[c.id] = Time.get_ticks_msec(); par_id.erase(c.id)
	c.id = m.numero(); c.name = "C%d" % c.id; m.list[c.id] = c; f.id = c.id; par_id[c.id] = f.cid
	c.pos = q; c.yaw = CreatureBrain.yaw_of(vers - q); f.pos = q; f.yaw = c.yaw
	m.cerveau_allie(c, f); c.apply_pose(); _maj(f.cid, {"id": c.id, "pos": c.pos, "yaw": c.yaw})
## Un joueur a-t-il cette bete sous les yeux ? Devant lui, sans relief, arbre ni mur entre les deux.
func _vue(q: Vector3, haut: float, ps: Dictionary) -> bool:
	var lim := 70.0 if haut < 1.0 else (130.0 if haut < 3.0 else 220.0); var sp := get_world_3d().direct_space_state
	for k in ps:
		var o: Vector3 = ps[k] + Vector3(0, 1.6, 0); var to := q + Vector3(0, haut * .6, 0) - o; var l := to.length()
		if l > lim: continue
		if l < 8.0: return true
		if to.dot(_regard(k)) < l * .25 or not Game.creatures.terrain_clear(o, q + Vector3(0, haut, 0)): continue
		for e: float in [.9, .4]:
			var r := PhysicsRayQueryParameters3D.create(o, q + Vector3(0, haut * e, 0), 2 | 4)
			if sp.intersect_ray(r).is_empty(): return true
	return false
func _regard(peer: int) -> Vector3:
	if peer == Net.me(): var cam := get_viewport().get_camera_3d(); return -cam.global_basis.z if cam else Vector3.FORWARD
	var a: Node3D = Game.players_root.avatars.get(peer); return -Basis.from_euler(Vector3(a.pitch, a.yaw, 0)).z if a else Vector3.FORWARD
## Le point q, remis a une hauteur ou cette bete tient : assez d'eau, ou un sol sans pente, ni mur, ni arbre. INF sinon.
func _tient(f: Dictionary, q: Vector3) -> Vector3:
	var m: Creatures = Game.creatures; var d: Dictionary = Data.creatures[f.kind]; var g := m.h_exact(q.x, q.z); var y := g
	var r: float = float(_rayons.get(f.kind, clampf(float(d.h) * .6, .25, 4.0))) * f.taille; var haut := clampf(float(d.h), .5, 6.0)
	match d.k:
		"swim", "fish":
			var fond := 3.4 if d.k == "swim" else 1.4; haut = .8
			if g > -fond: return Vector3.INF
			for i in 4: var a := q + Vector3.RIGHT.rotated(Vector3.UP, i * PI / 2) * (r + 1.0); if m.h(a.x, a.z) > -fond * .7: return Vector3.INF
			y = clampf(q.y if q.y < -.5 else g * .4, g + .6, -.6)
		"fly", "bird": y = maxf(g, 0.0)
		_:
			if g < (-1.2 if d.get("swim", false) else .05): return Vector3.INF
			for i in 4: var a := q + Vector3.RIGHT.rotated(Vector3.UP, i * PI / 2) * maxf(r, .6); if absf(m.h(a.x, a.z) - g) > maxf(r, .6) * .9 + .2: return Vector3.INF
	var p := Vector3(q.x, y, q.z); var cyl: CylinderShape3D = _forme.shape; cyl.radius = maxf(r * .8, .25); cyl.height = haut
	_forme.transform = Transform3D(Basis(), p + Vector3(0, haut * .5 + .15, 0))
	if not get_world_3d().direct_space_state.intersect_shape(_forme, 1).is_empty(): return Vector3.INF
	for e: Dictionary in m.trees(p, r + 2.0): if CreatureBrain.flat(e.pos - p).length() < float(e.r) + r * .6 + .2: return Vector3.INF # loin des joueurs, les arbres n'ont pas de collision
	return p
func _libre(f: Dictionary, q: Vector3) -> Vector3: ## la place libre la plus proche de q
	var o := _tient(f, q)
	if o != Vector3.INF: return o
	for l: float in [1.5, 3.0, 5.0, 8.0, 12.0, 18.0, 28.0]:
		for i in 8:
			o = _tient(f, q + Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 8 + l) * l)
			if o != Vector3.INF: return o
	return Vector3.INF
func _cache(f: Dictionary, p: int, ps: Dictionary, haut: float, loin: bool) -> Vector3: ## une place pres du maitre, hors de vue de tous ; loin : a defaut, de l'autre cote d'un mur
	var o: Vector3 = ps[p]; var dos := -CreatureBrain.flat(_regard(p)).normalized(); var r0: float = 10.0 + float(_rayons.get(f.kind, 1.0)) * 2.0; var repli := Vector3.INF; var k: String = Data.creatures[f.kind].k
	if dos == Vector3.ZERO: dos = Vector3.BACK
	for i in 26:
		var q := _tient(f, o + dos.rotated(Vector3.UP, (randf() - .5) * (2.2 if i < 14 else TAU)) * randf_range(r0, r0 + (16.0 if i < 14 else 44.0)))
		if q == Vector3.INF or _vue(q, haut, ps): continue
		if k in ["swim", "fish", "fly", "bird"]: return q
		if absf(q.y - o.y) > 9.0: continue
		if not Game.creatures.wall(o, q): return q
		if loin: repli = q
	return repli
# ------------------------------------------------------------------ hote : faim, guerison, experience
func _vit(f: Dictionary, v: Dictionary, dt: float, la: bool) -> void:
	var h := Game.total_hours(); var dh := clampf(h - v.h, 0.0, 14.0); v.h = h # une nuit de sommeil compte aussi
	if not la: return # maitre parti : le temps s'arrete pour elle
	if f.terre > 0.0:
		f.terre -= dt
		if f.terre <= 0.0: Net.op("fiche_fin", {"cid": f.cid, "mort": true})
		return
	var mx := max_hp(f); var faim: float = f.faim; if f.faim > 20.0: gagne(f.cid, besoin(f) * dh / 30.0) # la vie commune l'aguerrit un peu
	while dh > 0.0:
		var e := minf(dh, 1.0); dh -= e
		f.faim = maxf(f.faim - e * FAIM * (1.0 if f.id else .6), 0.0)
		if f.faim < 62.0: _cherche_mangeoire(f)
		if f.faim > 15.0 and f.hp < mx and _clock - v.coup > 10.0: f.hp = minf(f.hp + mx * GUERIT * e * (1.0 + bonus(f, "pet_regen")), mx)
		elif f.faim <= 0.0 and f.hp > mx * .3: f.hp = maxf(f.hp - mx * .03 * e, mx * .3) # affamee, elle s'affaiblit sans en mourir
	var c := creature(f); if c: c.hp = f.hp
	for s: float in [25.0, 0.0]: if faim > s and f.faim <= s: Game.structures.dire(pair_de(f), "%s %s" % [f.nom, "a faim" if s > 0.0 else "meurt de faim et s'affaiblit"], "mal")
func gagne(cid: int, n: float) -> void: ## experience d'un compagnon
	if not fiches.has(cid) or not n > 0.0: return
	var f: Dictionary = fiches[cid]
	if f.niv >= NIV_MAX: return
	f.xp += n
	if f.xp < besoin(f): return
	var g: Dictionary = f.duplicate()
	while g.niv < NIV_MAX and g.xp >= besoin(g): g.xp -= besoin(g); g.niv += 1
	if g.niv >= NIV_MAX: g.xp = 0.0
	_maj(cid, {"niv": g.niv, "xp": g.xp, "hp": f.hp if f.terre > 0.0 else minf(f.hp + max_hp(g) - max_hp(f), max_hp(g))})
## Mangeoire (coffre de 8 cases) a portee : elle y prend de quoi manger, le moins precieux d'abord.
func _cherche_mangeoire(f: Dictionary) -> void:
	var s: Node3D = Game.structures; var best := {}; var bv := INF
	for id in s.near(f.pos, 18.0):
		var st: Dictionary = s.structures[id]; var r := float(s.def(st.b).get("mange", 0.0))
		if r <= 0.0 or st.pos.distance_to(f.pos) > r: continue
		for i in st.data.slots.size():
			var e: Variant = st.data.slots[i]; var g := gout(f.kind, e.id) if e != null else 0
			if g > 0 and float(Data.items[e.id].get("v", 1)) / g < bv: bv = float(Data.items[e.id].get("v", 1)) / g; best = {"cid": f.cid, "id": id, "i": i, "g": g}
	if best: Net.op("mange", best)
func _mange(o: Dictionary) -> void:
	if not fiches.has(o.cid) or not Game.structures.structures.has(o.id): return
	var st: Dictionary = Game.structures.structures[o.id]; var e: Variant = st.data.slots[o.i]; var f: Dictionary = fiches[o.cid]; var c := creature(f)
	if e == null: return
	e.n -= 1; if e.n <= 0: st.data.slots[o.i] = null
	Game.structures.chest_changed.emit(o.id); _pose(o.cid, {"faim": minf(f.faim + BOUCHEE * o.g, 100.0)})
	if c: c.rig.attack("bite", .5); c.mache()
# ------------------------------------------------------------------ coups
func touche(c: Creature, o: Dictionary) -> void: ## une bete sauvage a blesse un compagnon (Creatures._hit_apply, chez tous)
	var f := fiche_de(c.id); f.hp = o.hp
	if Net.is_host(): _passager(f).coup = _clock
	if o.hp > 0.0: change.emit(f.cid); return
	f.hp = 0.0; _pose(f.cid, {"terre": A_TERRE, "cav": 0, "cible": 0}); _sale()
	if a_moi(f): Game.event.emit("pet_down", {"cid": f.cid}); Game.toast.emit("%s est à terre ! Vite, un bandage ou un repas" % f.nom, "mal")
func aide(c: Creature, o: Dictionary) -> void: ## hote : un compagnon a blesse une bete sauvage ; s'il la tue, le butin va a son maitre
	if not fiches.has(o.allie): return
	c.aides[o.allie] = float(c.aides.get(o.allie, 0.0)) + float(o.dmg)
	if not o.dead: return
	var p := pair_de(fiches[o.allie]); gagne(o.allie, float(c.def.xp) * .4)
	if p: Game.creatures._reward(c, p, 0.0)
	else: partage(c, int(c.def.xp))
func partage(c: Creature, xp: int) -> void: ## hote : tous les compagnons qui ont pris part au combat apprennent
	for cid in c.aides: if c.aides[cid] > c.max_hp * .08: gagne(cid, xp * .6)
	c.aides.clear()
## Toutes les 2 s, d'un seul message : ce qui a change depuis la derniere fois.
func _diffuse() -> void:
	var l := {}
	for cid in fiches:
		if not _v.has(cid): continue
		var f: Dictionary = fiches[cid]; var d: Dictionary = _v[cid].dit; var e := {}; var mx := max_hp(f)
		if absf(f.hp - d.hp) > mx * .01 or (f.hp >= mx and d.hp < mx): e.hp = f.hp
		if absf(f.faim - d.faim) >= 1.0: e.faim = f.faim
		if absf(f.xp - d.xp) >= maxf(besoin(f) * .02, 1.0): e.xp = f.xp
		if f.pos.distance_squared_to(d.pos) > 9.0: e.pos = f.pos
		if e: l[cid] = e
	if l: Net.op("fiches_lot", {"l": l})
func _parti(peer: int) -> void:
	if not Net.is_host(): return
	for f in fiches.values(): if f.cav == peer: _maj(f.cid, {"cav": 0, "poste": lieu(f)})
