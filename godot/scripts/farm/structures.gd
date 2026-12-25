extends Node3D
## Constructions et ferme. L'hote verifie chaque operation, l'applique partout, retire les objets avec Net.give(peer, {objet: -n}).
## API (voir aussi ferme.gd, marche.gd, enclos.gd, radeau.gd) — a appeler chez le joueur :
##  snap(b,pos,rot)->{pos,rot,ok,why} ; place(b,pos,rot)->bool ; remove(id) ; repair(id) ; rot en RADIANS
##  ray(from,dir,dist) ; interact(id ou resultat de ray)->bool ; info(resultat)->String ; use_item(resultat,objet)->String (action faite ou "")
##  nearest_station(pos,dist) ; heat_at(pos) ; sheltered(pos) ; damage_near(pos,r,dmg) ; blocked(de,vers)->id ; scare_at(pos)
##  mode construction, outils, materiaux, plans : chantier.gd (Game.structures.chantier)
##  coffre : chest(id)->Array ; chest_store(id,{id,n,..},case) ; chest_take(id,case,n) ; signal chest_changed(id)
##  comptoir : market.shop() / sell / buy / deliver ; lit : respawn_point() ; radeau : raft.enter / exit / drive / seat
signal chest_changed(id: int)
signal built(id: int)
signal removed(id: int)
signal market_changed
const PORTEE := 9.0; const MAX := 4000
var structures := {} ## id -> {id,b,pos,rot,hp,max,data,g,c}
var grids := {} ## id -> {o,yaw,cells,ancre,stab,porte}
var grille: RefCounted; var fab: RefCounted; var ferme: Node3D; var market: Node; var enclos: Node3D; var raft: Node; var fx: Node3D; var chantier: Node3D; var meubles: Node; var defenses: Node
var _noeuds := {}; var _case := {}; var _nid := 1; var _ngrid := 1
var _dorment := {} ## hote : joueurs couches
var _sleep_id := 0; var _reserve := {}; var _t1 := 0.0; var _open_chest := 0
var _butin := {"n": "Sac de butin", "size": [0.75, 0.55, 0.5], "hp": 9999, "snap": "free", "container": 24}
const FORMES_ARBRE := 4 ## couche 3

func _ready() -> void:
	fab = preload("fabrique.gd").new(self); grille = preload("grille.gd").new(self)
	for e in [["chantier", "Chantier", preload("chantier.gd")], ["fx", "Effets", preload("effets.gd")], ["ferme", "Ferme", preload("ferme.gd")], ["market", "Marche", preload("marche.gd")], ["enclos", "Enclos", preload("enclos.gd")], ["raft", "Radeau", preload("radeau.gd")], ["meubles", "Meubles", preload("meubles.gd")], ["defenses", "Defenses", preload("defenses.gd")]]:
		var n: Node = e[2].new(); n.name = e[1]; n.set("s", self); set(e[0], n); add_child(n)
	for o in ["place", "remove", "damage_build", "door", "bdata", "fuel", "store", "take", "shift", "compost_add", "compost_take", "bed", "sleep", "wake", "slept", "load"]:
		Net.register_op(o, Callable(self, "_chk_" + o), Callable(self, "_app_" + o))
	chest_changed.connect(_garnit); Save.register("structures", _sauve, _charge)
	ferme.inscrire(); market.inscrire(); enclos.inscrire(); raft.inscrire(); meubles.inscrire(); defenses.inscrire()
	Net.left.connect(func(p): _dorment.erase(p); if Net.is_host(): raft.parti(p))
	Game.day_passed.connect(func(_d): market_changed.emit())
	Game.hour_passed.connect(_pluie)

# ------------------------------------------------------------------ outils communs
func def(b: String) -> Dictionary: return _butin if b == "butin" else Data.builds[b]
func h(x: float, z: float) -> float: return Game.world.height(x, z) if Game.world else 0.0
func niveau_mer() -> float: return Game.world.water_level() if Game.world and Game.world.has_method("water_level") else 0.0
func positions() -> Array:
	if Game.players_root and Game.players_root.has_method("positions"): return Game.players_root.positions().values()
	return [Game.player.global_position] if Game.player else []
func pos_joueur(peer: int) -> Variant:
	if peer == Net.me() and Game.player: return Game.player.global_position
	if Game.players_root and Game.players_root.has_method("positions"): return Game.players_root.positions().get(peer)
	return null
func a_portee(peer: int, p: Vector3, r := PORTEE) -> bool:
	var q: Variant = pos_joueur(peer)
	return q != null and q.distance_to(p) <= r
func comp(nom: String) -> float: ## effet de competence du joueur local
	return Game.player.fx(nom) if Game.player and Game.player.has_method("fx") else 0.0
func son_mat(n: String, b: String) -> String: ## coup, casser ou poser selon la matiere de la construction
	var m: String = fab.matiere(b); if n == "coup": return {"bois": "coup_bois", "fer": "coup_metal"}.get(m, "coup_pierre")
	return n if m == "bois" else ("poser_fer" if m == "fer" and n == "poser" else n + "_pierre")
func son(nom: String, p: Vector3, v := 0.0, pitch := 1.0) -> void: Sfx.at(nom, p, v, pitch)
func dire(peer: int, t: String, k := "info") -> void:
	if peer == Net.me(): Game.toast.emit(t, k)
	else: _toast.rpc_id(peer, t, k)
@rpc("authority", "reliable") func _toast(t: String, k: String) -> void: Game.toast.emit(t, k)
func moi(d: Dictionary) -> bool: return d.get("by", 0) == Net.me()
## Combien de cet objet le joueur local peut encore engager (moins ce qui attend la reponse de l'hote).
func have(id: String) -> int:
	if Game.player == null: return 0
	var n: int = Game.player.inv.count(id)
	var t := Time.get_ticks_msec(); var l: Array = _reserve.get(id, [])
	for e in l: if e[1] > t: n -= e[0]
	return maxi(0, n)
func engage(id: String, n: int) -> void: ## reserve le temps de l'aller-retour (invites seulement)
	if Net.is_host(): return
	var t := Time.get_ticks_msec(); var l: Array = _reserve.get(id, []).filter(func(e): return e[1] > t)
	l.append([n, t + 900]); _reserve[id] = l
func solde(id: String, n: int) -> void: ## l'hote vient de debiter : la reserve ne compte plus en double
	var l: Array = _reserve.get(id, [])
	while n > 0 and l: n -= l.pop_front()[0]
func give(peer: int, items: Dictionary, xp := 0, gold := 0) -> void: Net.give(peer, items, xp, gold)
func touche(a: String) -> String: return "[%s]" % Settings.key_name(a)

# ------------------------------------------------------------------ index spatial
func _k(p: Vector3) -> Vector2i: return Vector2i(floori(p.x / 8.0), floori(p.z / 8.0))
func near(p: Vector3, r: float) -> Array[int]:
	var o: Array[int] = []; var a := _k(p - Vector3(r, 0, r)); var b := _k(p + Vector3(r, 0, r)); var r2 := r * r
	for x in range(a.x, b.x + 1): for z in range(a.y, b.y + 1):
		for id in _case.get(Vector2i(x, z), []):
			var q: Vector3 = structures[id].pos
			if (q.x - p.x) ** 2 + (q.z - p.z) ** 2 <= r2: o.append(id)
	return o
func _indexe(st: Dictionary) -> void: _case.get_or_add(_k(st.pos), []).append(st.id)
func _desindexe(st: Dictionary) -> void:
	var k := _k(st.pos)
	if _case.has(k):
		_case[k].erase(st.id)
		if _case[k].is_empty(): _case.erase(k)
func deplace(id: int, p: Vector3, rot: float) -> void: ## radeau
	var st: Dictionary = structures[id]
	if _k(st.pos) != _k(p): _desindexe(st); st.pos = p; _indexe(st)
	st.pos = p; st.rot = rot
func plancher(p: Vector3) -> int: ## sol construit sous ce point
	for id in near(p, 2.3):
		var st: Dictionary = structures[id]
		if st.g == 0 or st.c.w != 0 or absf(st.pos.y + 0.2 - p.y) > 0.35: continue
		var l: Vector3 = Basis(Vector3.UP, -st.rot) * (p - st.pos)
		if absf(l.x) <= 1.51 and absf(l.z) <= 1.51: return id
	return 0
func dans_serre(p: Vector3, seul := 0) -> bool:
	for id in ([seul] if seul else near(p, 4.4)):
		var st: Dictionary = structures[id]
		if st.b != "serre": continue
		var l: Vector3 = Basis(Vector3.UP, -st.rot) * (p - st.pos)
		if absf(l.x) < 2.85 and absf(l.z) < 2.85 and l.y > -0.8 and l.y < 3.4: return true
	return false
func arbre_dans(p: Vector3, rot: float, z: Array) -> bool:
	if Game.world and Game.world.has_method("resources_near"):
		for e in Game.world.resources_near(p, Vector2(z[0], z[2]).length() * 0.5 + 1.2, true):
			var l: Vector3 = Basis(Vector3.UP, -rot) * (e.pos - p)
			if absf(l.x) < z[0] * 0.5 + e.r * 0.7 and absf(l.z) < z[2] * 0.5 + e.r * 0.7 and l.y > -3.0 and l.y < z[1]: return true
		return false
	if not is_inside_tree(): return false
	var q := PhysicsShapeQueryParameters3D.new(); var b := BoxShape3D.new(); b.size = Vector3(z[0] * 0.95, maxf(0.4, z[1] - 0.2), z[2] * 0.95)
	q.shape = b; q.collision_mask = FORMES_ARBRE; q.transform = Transform3D(Basis(Vector3.UP, rot), p + Vector3(0, z[1] * 0.5 + 0.1, 0))
	return not get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()

# ------------------------------------------------------------------ pose et retrait
func snap(b: String, pos: Vector3, rot: float) -> Dictionary: return grille.snap(b, pos, rot)
## Pose un objet « construction » du sac (heritage de la 0.1.0). Les pieces payees en materiaux passent par chantier.poser().
func place(b: String, pos: Vector3, rot: float) -> bool: return pose_objet(b, snap(b, pos, rot))
func pose_objet(b: String, r: Dictionary) -> bool:
	if have(b) <= 0: Game.toast.emit("Il te manque %s" % Data.nombre(b, 1), "mal"); return false
	if not r.ok: Game.toast.emit(r.why, "mal"); return false
	Game.player.inv.remove(b, 1); var d := {"b": b, "sk": comp("build"), "obj": true, "pay": {b: 1}}
	for k in ["pos", "rot", "g", "c", "o", "sur"]: if r.has(k): d[k] = r[k]
	Net.op("place", d); return true
func _chk_place(d: Dictionary, peer: int) -> bool:
	if not Data.builds.has(d.get("b", "")) or not d.get("pos") is Vector3 or not a_portee(peer, d.pos, 13.0): chantier.rembourse(d, peer); return false
	var r: Dictionary = grille.verifie(d.b, d); var why: String = r.why
	if r.ok and structures.size() >= MAX: why = "Trop de constructions dans ce monde"
	if why != "": dire(peer, why, "mal"); chantier.rembourse(d, peer); return false
	if d.get("obj", false):
		if not d.has("pay"): give(peer, {d.b: -1})
		d.erase("pay")
	elif not chantier.paie(d, peer, chantier.cout(d.b), [d.b]): return false
	d.id = _nid; d.sk = clampf(float(d.get("sk", 0.0)), 0.0, 0.6); fixe(d, r, d.b); d.data = _data_neuve(d.b)
	if d.get("obj", false): d.data.obj = true
	if int(d.get("t", 0)) > 0: d.data.t = clampi(int(d.t), 0, chantier.TEINTES.size() - 1)
	if d.get("sur", 0): d.data.sur = d.sur
	chantier._note(peer, {"ids": [d.id]})
	return true
## Recopie un emplacement verifie dans l'operation, et prepare le terrain (hote).
func fixe(d: Dictionary, r: Dictionary, b: String) -> void:
	for k in ["o", "sur"]: d.erase(k)
	d.pos = r.pos; d.rot = r.rot; d.c = r.c; d.g = r.g
	if r.has("sur"): d.sur = r.sur
	if r.g == -1: d.g = _ngrid; d.o = r.o; d.yaw = r.rot
	if Game.world == null or not Game.world.has_method("flatten") or def(b).get("raft", false): return
	if d.g != 0 and d.c.y == 0 and d.c.w == 0:
		if h(d.pos.x, d.pos.z) > 0.1: _aplanit(d.pos, 1.65, d.pos.y + 0.09)
	elif d.g == 0 and (r.get("pente", 0.0) > 0.12 or b == "serre") and def(b).size[0] >= 1.1 and not def(b).get("chaine", false): _aplanit(d.pos, maxf(def(b).size[0], def(b).size[2]) * 0.5 + 0.1, d.pos.y)
func _aplanit(p: Vector3, r: float, y: float) -> void: Net.op("flatten", {"x": p.x, "z": p.z, "r": r, "h": y})
## Buissons, herbes et fleurs sous l'emprise : retires partout (deterministe, sans butin).
func degage(p: Vector3, r: float) -> void:
	var w := Game.world
	if w == null: return
	if w.has_method("clear_grass"): w.clear_grass(p.x, p.z, r)
	if w.has_method("resources_near") and "flora" in w: for e in w.resources_near(p, r): w.flora.take(e.id, Game.total_hours() + 2400.0)
func _data_neuve(b: String) -> Dictionary:
	var d := def(b)
	if d.has("container"):
		var a := []; a.resize(int(d.container)); return {"slots": a}
	if b == "feu_camp": return {"fin": Game.total_hours() + 8.0}
	if d.has("turret"): return {"mun": 0}
	if d.get("nest", false): return {"d": 2, "nour": 4, "aff": 20, "oeufs": 0, "calin": 0}
	if d.get("compost", false): return {"pts": 0, "t0": 0.0, "pret": 0}
	if d.get("raft", false): return {"crew": []}
	return {}
func _app_place(d: Dictionary) -> void:
	_nid = maxi(_nid, d.id + 1)
	_grille_neuve(d)
	var hp: float = def(d.b).hp * (1.0 + d.sk)
	var st := {"id": d.id, "b": d.b, "pos": d.pos, "rot": d.rot, "hp": hp, "max": hp, "data": d.data, "g": d.g, "c": d.c}
	_ajoute(st); _finit([st])
	fx.pose(st); son(son_mat("poser", st.b), st.pos); built.emit(st.id)
	if moi(d): Game.event.emit("place", {"b": d.b, "id": d.id})
func _grille_neuve(d: Dictionary) -> void:
	if d.g > 0 and not grids.has(d.g): grids[d.g] = {"o": d.o, "yaw": d.get("yaw", d.rot), "cells": {}, "stab": {}, "porte": {}, "ancre": {}}; _ngrid = maxi(_ngrid, d.g + 1)
## Deplace une construction en gardant son contenu et son etat.
func replace(d: Dictionary) -> void:
	var st: Dictionary = structures[d.id]; var g0: int = st.g
	fx._eclats(st.pos + Vector3.UP * 0.3, fx._teinte(st.b), 8); _retire(d.id); if grids.has(g0): grille.stabilise(grids[g0]); fab.toits(grids[g0])
	_grille_neuve(d); st.pos = d.pos; st.rot = d.rot; st.c = d.c; st.g = d.g; st.erase("sol"); st.data.erase("sur")
	if d.get("sur", 0): st.data.sur = d.sur
	_ajoute(st); _finit([st]); fx.pose(st); son(son_mat("poser", st.b), st.pos); built.emit(st.id)
func _finit(l: Array) -> void: ## apres une pose : solidite, toits, herbe et parcelles
	var gs := {}
	for st in l:
		if st.g: gs[st.g] = gs.get(st.g, false) or st.c.w >= 10
		if not (st.data.has("crew") or st.data.get("sur", 0) or (st.g and st.c.y > 0)): degage(st.pos, maxf(def(st.b).size[0], def(st.b).size[2]) * 0.5); ferme.efface(grille.boite(st.b, st.pos, st.rot), st.b)
	for g in gs: grille.stabilise(grids[g]); if gs[g]: fab.toits(grids[g])
func refait(id: int) -> void: ## le type a change : nouveau maillage, nouvelles collisions
	var st: Dictionary = structures[id]; _noeuds[id].queue_free(); var n: Node3D = fab.corps(st); add_child(n); _noeuds[id] = n; _rafraichit(id, true); fx.sale = true
	if st.g: grille.stabilise(grids[st.g]); if st.c.w >= 10: fab.toits(grids[st.g])
## Plan bati d'un bloc : l'hote numerote tout, chacun assemble.
func monte_plan(r: Dictionary, d: Dictionary) -> Array:
	var l := []; var n0 := _nid; d.o = r.o; d.rot = r.rot; d.pos = r.pos; d.g = _ngrid if r.l.any(func(e): return e.g) else 0
	for i in r.l.size():
		var e: Dictionary = r.l[i]; var mx: float = def(e.b).hp * (1.0 + d.sk); var da := _data_neuve(e.b)
		if e.sur >= 0: da.sur = n0 + e.sur
		if e.t: da.t = clampi(e.t, 0, chantier.TEINTES.size() - 1)
		l.append({"id": n0 + i, "b": e.b, "pos": e.pos, "rot": e.rot, "hp": mx, "max": mx, "data": da, "g": d.g if e.g else 0, "c": e.c})
		if e.g and e.c.y == 0 and e.c.w == 0 and Game.world and Game.world.has_method("flatten") and h(e.pos.x, e.pos.z) > 0.1: _aplanit(e.pos, 1.65, e.pos.y + 0.09)
	return l
func pose_plan(d: Dictionary) -> void:
	_grille_neuve(d)
	for st in d.st: _nid = maxi(_nid, st.id + 1); _ajoute(st)
	_finit(d.st); son("poser", d.pos, 4.0, 0.8); son("fabriquer", d.pos, 2.0)
	for i in mini(12, d.st.size()): fx.pose(d.st[i * d.st.size() / mini(12, d.st.size())])
	for st in d.st: if structures.has(st.id): built.emit(st.id); if moi(d): Game.event.emit("place", {"b": st.b, "id": st.id})
func _ajoute(st: Dictionary) -> void:
	structures[st.id] = st; _indexe(st)
	if (st.g == 0 or st.c.y == 0) and not st.data.get("sur", 0): if Game.world and Game.world.has_method("clear_grass") and not st.data.has("crew"): Game.world.clear_grass(st.pos.x, st.pos.z, maxf(def(st.b).size[0], def(st.b).size[2]) * 0.5)
	if st.g:
		var g: Dictionary = grids[st.g]; g.cells[st.c] = st.id
		if st.c.y == 0 and st.c.w <= 3 and _touche_sol(st): g.ancre[st.c] = true
	var n: Node3D = fab.corps(st); add_child(n); _noeuds[st.id] = n; meubles.change(st, n)
	_rafraichit(st.id, true); ferme.change(st); fx.sale = true
func _touche_sol(st: Dictionary) -> bool:
	if not st.has("sol"): st.sol = grille._terrain(grids[st.g], st.c) == ""
	return st.sol
func node(id: int) -> Node3D: return _noeuds.get(id)
func _retire(id: int) -> void:
	if not structures.has(id): return
	var st: Dictionary = structures[id]
	_desindexe(st); structures.erase(id); _noeuds[id].queue_free(); _noeuds.erase(id)
	if st.g:
		var g: Dictionary = grids[st.g]; g.cells.erase(st.c); g.ancre.erase(st.c)
		if g.cells.is_empty(): grids.erase(st.g)
	ferme.change(st); fx.sale = true; removed.emit(id)

func remove(id: int) -> void: Net.op("remove", {"id": id})
func _chk_remove(d: Dictionary, peer: int) -> bool:
	var st: Dictionary = structures.get(d.get("id", 0), {})
	if st.is_empty() or st.b == "butin" or not a_portee(peer, st.pos): return false
	if st.data.has("slots") and st.data.slots.any(func(e): return e != null): dire(peer, "Retire d'abord ce qu'il y a dedans", "mal"); return false
	if st.data.get("crew", []).size() > 0: dire(peer, "Quelqu'un est à bord", "mal"); return false
	d.chute = _chute([d.id]); give(peer, _recupere([d.id], d.chute)); d.cause = "demolition"; return true
func _recupere(ids: Array, chute: Array) -> Dictionary: ## ce que rendent des pieces retirees ; ce qui tombe avec est recupere a moitie
	var o := {}
	for i in ids + chute:
		var m := _rendu(structures[i], 1.0 if i in ids else 0.5)
		for k in m: o[k] = o.get(k, 0) + m[k]
	return o
func materiaux(st: Dictionary, part := 1.0) -> Dictionary: ## ce que rend la piece : tout si elle est neuve, en proportion de ses points de vie sinon
	var o := {}; var c: Dictionary = Data.builds[st.b].get("cout", {}) if Data.builds.has(st.b) else {}
	var f: float = part * (1.0 if st.hp >= st.max - 0.5 else clampf(st.hp / st.max, 0.0, 1.0))
	for k in c: var n := int(floorf(c[k] * f + 0.001)); if n > 0: o[k] = n
	return o
func _rendu(st: Dictionary, part := 1.0) -> Dictionary: ## materiaux, plus ce que la piece contient
	var o := materiaux(st, part)
	if st.data.get("mun", 0) > 0: o["fleche"] = o.get("fleche", 0) + st.data.mun
	if st.data.get("oeufs", 0) > 0: o["oeuf"] = st.data.oeufs
	if st.data.has("pret") and compost_pret(st) > 0: o["compost"] = compost_pret(st)
	return o
## Pieces qui s'ecroulent si celles de la liste disparaissent (hote) : par manque de support, posees dessus ou accrochees.
func _chute(ids: Array) -> Array:
	var tot := []; var parti := {}; var gs := {}
	for i in ids: parti[i] = true
	for i in ids: if structures[i].g: gs[structures[i].g] = true
	for k in gs:
		var f: Dictionary = grille.copie(grids[k], parti)
		for c in f.cells: if not f.stab.has(c): parti[f.cells[c]] = true; tot.append(f.cells[c])
	var file: Array = parti.keys()
	while file:
		var st: Dictionary = structures[file.pop_back()]; var dalle: bool = st.g != 0 and st.c.w == 0
		for j in near(st.pos, 4.4):
			var m: Dictionary = structures[j]
			if m.g != 0 or parti.has(j): continue
			if m.data.get("sur", 0) != st.id:
				if not dalle or m.data.get("sur", 0) or absf(m.pos.y - st.pos.y - 0.2) > 0.3 or m.pos.y - h(m.pos.x, m.pos.z) < 0.5: continue
				var l: Vector3 = Basis(Vector3.UP, -st.rot) * (m.pos - st.pos)
				if absf(l.x) >= 1.5 or absf(l.z) >= 1.5: continue
			parti[j] = true; tot.append(j); file.append(j)
	return tot
func _app_remove(d: Dictionary) -> void: efface([d.id], d.get("chute", []), true)
func efface(ids: Array, chute: Array, casse: bool) -> void:
	var g := {}
	for i in ids + chute:
		if not structures.has(i): continue
		var st: Dictionary = structures[i]
		if st.g: g[st.g] = true
		if Net.is_host() and st.data.has("slots") and st.b != "butin": _sac.call_deferred(st.pos, st.data.slots)
		if st.b != "butin":
			if casse or i in chute: fx.casse(st)
			else: fx._eclats(st.pos + Vector3.UP * 0.4, fx._teinte(st.b), 10)
		_retire(i)
	if not casse and ids: son("ramasser", Game.player.global_position if Game.player else Vector3.ZERO, -4.0, 0.8)
	for k in g: if grids.has(k): grille.stabilise(grids[k]); fab.toits(grids[k])
func _sac(p: Vector3, slots: Array) -> void: ## contenu d'un coffre detruit : tombe sur le plancher du dessous, sinon par terre
	if slots.all(func(e): return e == null): return
	var y := maxf(h(p.x, p.z), niveau_mer() if h(p.x, p.z) < 0 else -99.0)
	for id in near(p, 2.3):
		var st: Dictionary = structures[id]; var l: Vector3 = Basis(Vector3.UP, -st.rot) * (p - st.pos)
		if st.g and st.c.w == 0 and absf(l.x) <= 1.51 and absf(l.z) <= 1.51 and l.y > -0.3: y = maxf(y, st.pos.y + 0.2)
	p.y = y
	Net.op("bdata", {"new": {"id": _nid, "b": "butin", "pos": p, "rot": 0.0, "hp": 9999.0, "max": 9999.0, "data": {"slots": slots.duplicate(true)}, "g": 0, "c": Vector4i.ZERO}})

# ------------------------------------------------------------------ degats
func _chk_damage_build(d: Dictionary, peer: int) -> bool:
	if not structures.has(d.get("id", 0)) or structures[d.id].b == "butin": return false
	if peer != Net.me(): return false # seuls l'hote et ses dinosaures abiment les constructions
	var st: Dictionary = structures[d.id]; d.hp = st.hp - degats(st.b, maxf(0.0, float(d.get("dmg", 0.0))))
	if d.hp <= 0: d.chute = _chute([d.id])
	return true
## Ce que la matiere laisse passer d'un coup : un petit dinosaure s'use les griffes sur la pierre, un grand la fend.
const RESISTANCE := {"bois": 0.0, "pierre": 11.0, "brique": 15.0, "fer": 24.0}
func degats(b: String, dmg: float) -> float: return maxf(dmg * 0.06, dmg - RESISTANCE.get(fab.matiere(b), 0.0))
func _app_damage_build(d: Dictionary) -> void:
	if not structures.has(d.id): return
	var st: Dictionary = structures[d.id]; st.hp = d.hp
	if st.hp <= 0: _app_remove(d); return
	fx.touche(st); son(son_mat("coup", st.b), st.pos + Vector3.UP, 2.0)
func damage_near(pos: Vector3, r: float, dmg: float) -> int: ## hote ; renvoie le nombre de constructions touchees
	var l := []
	for id in near(pos, r + 4.5):
		if structures[id].data.get("sur", 0) and def(structures[id].b).snap != "echelle": continue # ce qui est accroche tombe avec son mur
		var d := _dist_boite(structures[id], pos)
		if d <= r and structures[id].b != "butin" and not (structures[id].g and structures[id].c.w == 0 and structures[id].c.y == 0): l.append([d, id])
	l.sort_custom(func(a, b): return a[0] < b[0])
	for i in mini(3, l.size()): Net.op("damage_build", {"id": l[i][1], "dmg": dmg * (1.0 if i == 0 else 0.4)})
	return l.size()
func _dist_boite(st: Dictionary, p: Vector3) -> float:
	var z: Array = def(st.b).size; var l: Vector3 = Basis(Vector3.UP, -st.rot) * (p - st.pos) - Vector3(0, z[1] * 0.5, 0)
	return (l.abs() - Vector3(z[0], z[1], z[2]) * 0.5).max(Vector3.ZERO).length()
func repair(id: int) -> bool: return structures.has(id) and structures[id].hp < structures[id].max - 0.5 and chantier.reparer(id)

# ------------------------------------------------------------------ donnees generiques (hote -> tous)
func set_data(id: int, d: Dictionary) -> void: Net.op("bdata", {"id": id, "d": d})
func _chk_bdata(_d: Dictionary, peer: int) -> bool: return Net.is_host() and peer == Net.me()
func _app_bdata(d: Dictionary) -> void:
	if d.has("new"): _nid = maxi(_nid, d.new.id + 1); _ajoute(d.new.duplicate(true)); return
	if d.has("del"): _retire(d.del); return
	if structures.has(d.id): structures[d.id].data.merge(d.d, true); _rafraichit(d.id)
func _rafraichit(id: int, vite := false) -> void:
	var st: Dictionary = structures[id]; var n: Node3D = _noeuds[id]
	for v in n.get_meta("vantaux", []): # [noeud, collision, angle d'ouverture]
		var o: bool = st.data.get("o", false); var a: Vector3 = v[2] if o else Vector3.ZERO
		v[1].collision_layer = fab.VISEE if o else 2
		if vite: v[0].rotation = a
		else: create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).tween_property(v[0], "rotation", a, 0.45)
	if st.b == "feu_camp": _allume(st)
	enclos.change(st); defenses.change(st, vite)
	if def(st.b).get("ecrit", false): fab.ecriteau(n, st)
	if st.data.has("slots"): chest_changed.emit(id)
func _garnit(id: int) -> void: ## la mangeoire se remplit a vue : paille des le premier aliment, comble a la moitie des cases
	if not structures.has(id) or not def(structures[id].b).has("mange") or not _noeuds.has(id): return
	var n: int = structures[id].data.slots.filter(func(x: Variant) -> bool: return x != null).size()
	for q: Array in [["garni", 1], ["comble", 4]]: var m := _noeuds[id].find_child(q[0], true, false) as Node3D; if m: m.visible = n >= q[1]
func _allume(st: Dictionary) -> void:
	var on := allume(st); var n: Node3D = _noeuds[st.id]
	if n.has_meta("on") and n.get_meta("on") == on: return
	n.set_meta("on", on); fx.sale = true
	for m in n.get_node("Modele").find_children("*", "MeshInstance3D", true, false): m.material_override = Models.mat if on else fab.mat_eteint
func _pluie(_h: int) -> void: ## un feu sans toit brule deux fois plus vite sous la pluie
	if not Net.is_host() or not Game.weather in ["pluie", "orage", "neige"]: return
	for id in structures.keys():
		var st: Dictionary = structures[id]
		if st.b == "feu_camp" and allume(st) and not sheltered(st.pos) and ferme.pleut(ferme.cle(st.pos), Game.weather, Game.total_hours()): set_data(id, {"fin": st.data.fin - 1.0})
func allume(st: Dictionary) -> bool: return st.b != "feu_camp" or st.data.get("fin", 0.0) > Game.total_hours()

# ------------------------------------------------------------------ portes, feu
func _chk_door(d: Dictionary, peer: int) -> bool:
	var st: Dictionary = structures.get(d.get("id", 0), {})
	if st.is_empty() or not def(st.b).get("door", false) or not a_portee(peer, st.pos): return false
	d.o = not st.data.get("o", false); return true
func _app_door(d: Dictionary) -> void:
	if structures.has(d.id): structures[d.id].data.o = d.o; _rafraichit(d.id); son("porte" if d.o else "porte_ferme", structures[d.id].pos + Vector3.UP)
func refuel(id: int, n := 5) -> bool:
	n = mini(n, have("bois"))
	if n <= 0: Game.toast.emit("Il faut du bois pour nourrir le feu", "mal"); return false
	engage("bois", n); Net.op("fuel", {"id": id, "n": n}); return true
func _chk_fuel(d: Dictionary, peer: int) -> bool:
	var st: Dictionary = structures.get(d.get("id", 0), {})
	if st.is_empty() or st.b != "feu_camp" or not a_portee(peer, st.pos): return false
	var now := Game.total_hours(); var fin: float = maxf(now, st.data.fin); var n := mini(clampi(int(d.get("n", 1)), 1, 20), ceili((now + 48.0 - fin) / 1.6))
	if n <= 0: dire(peer, "Le feu a déjà assez de bois"); return false
	d.fin = fin + n * 1.6; give(peer, {"bois": -n}); return true
func _app_fuel(d: Dictionary) -> void:
	if structures.has(d.id): structures[d.id].data.fin = d.fin; _rafraichit(d.id); son("poser", structures[d.id].pos, -4.0, 0.8)

# ------------------------------------------------------------------ coffres
## Aucun dedoublement : la pile quitte l'inventaire AVANT l'envoi, l'hote range et renvoie le reste ; le retrait est servi par l'hote dans l'ordre.
func chest(id: int) -> Array: return structures[id].data.slots if structures.has(id) and structures[id].data.has("slots") else []
## Depose une pile deja RETIREE de l'inventaire par l'appelant. Le reste revient par rendre().
func chest_store(id: int, it: Dictionary, case := -1) -> void: Net.op("store", {"id": id, "it": it.duplicate(true), "to": case})
func _chk_store(d: Dictionary, peer: int) -> bool:
	var it: Variant = Game.player.Inventory.propre(d.get("it"))
	if it == null: return false
	var st: Dictionary = structures.get(d.get("id", 0), {})
	if st.is_empty() or not st.data.has("slots") or st.b == "butin" or not a_portee(peer, st.pos): _rend(peer, it); return false
	var sl: Array = st.data.slots; var mx: int = int(Data.items[it.id].s); var n: int = int(it.n); var seul: bool = it.has("dur") or it.has("data") or mx <= 1
	var ordre: Array = range(sl.size()); var to := int(d.get("to", -1)); var ch := {}
	if to >= 0 and to < sl.size(): ordre.erase(to); ordre.push_front(to)
	if not seul:
		for i in ordre:
			if n > 0 and sl[i] != null and sl[i].id == it.id and sl[i].n < mx and not sl[i].has("data"): var k := mini(n, mx - sl[i].n); ch[i] = {"id": it.id, "n": sl[i].n + k}; n -= k
			elif i == to and sl[i] == null: break
	for i in ordre:
		if n > 0 and sl[i] == null and not ch.has(i): var e: Dictionary = it.duplicate(true); e.n = mini(n, maxi(1, mx)); ch[i] = e; n -= e.n
	if n > 0: var r: Dictionary = it.duplicate(true); r.n = n; _rend(peer, r)
	if ch.is_empty(): dire(peer, "Il n'y a plus de place", "mal"); return false
	d.erase("it"); d.ch = ch; return true
func _app_store(d: Dictionary) -> void:
	if not structures.has(d.id): return
	for i in d.ch: structures[d.id].data.slots[i] = d.ch[i]
	chest_changed.emit(d.id)
	var st: Dictionary = structures[d.id]
	if st.b == "butin" and Net.is_host() and st.data.slots.all(func(e): return e == null): _vide_sac.call_deferred(d.id)
func _vide_sac(id: int) -> void:
	if structures.has(id): Net.op("bdata", {"del": id})
func chest_take(id: int, case: int, n := 999) -> void:
	var sl := chest(id)
	if case < sl.size() and sl[case] != null: Net.op("take", {"id": id, "i": case, "n": mini(n, sl[case].n), "want": sl[case].id})
func _chk_take(d: Dictionary, peer: int) -> bool:
	var st: Dictionary = structures.get(d.get("id", 0), {}); var i := int(d.get("i", -1))
	if st.is_empty() or not st.data.has("slots") or i < 0 or i >= st.data.slots.size() or not a_portee(peer, st.pos): return false
	var e: Variant = st.data.slots[i]
	if e == null or e.id != d.get("want", e.id): return false
	var k := clampi(int(d.get("n", 1)), 1, int(e.n)); var o: Dictionary = e.duplicate(true); o.n = k
	var r: Variant = null
	if e.n > k: r = e.duplicate(true); r.n = e.n - k
	d.ch = {i: r}; _rend(peer, o); return true
func _app_take(d: Dictionary) -> void: _app_store(d)
## Deplace une pile d'une case a l'autre du meme coffre (echange ou reunion), ou trie tout le coffre (de = -1).
func chest_move(id: int, de: int, vers: int) -> void:
	var sl := chest(id)
	if de != vers and de < sl.size() and vers < sl.size() and sl[de] != null: Net.op("shift", {"id": id, "i": de, "to": vers, "want": sl[de].id})
func chest_sort(id: int) -> void: Net.op("shift", {"id": id, "i": -1})
func _chk_shift(d: Dictionary, peer: int) -> bool:
	var st: Dictionary = structures.get(d.get("id", 0), {}); var i := int(d.get("i", -1)); var to := int(d.get("to", -1))
	if st.is_empty() or not st.data.has("slots") or st.b == "butin" or not a_portee(peer, st.pos): return false
	var sl: Array = st.data.slots; d.ch = {}
	if i < 0:
		var tri := _trie(sl)
		for k in sl.size():
			if tri[k] != sl[k]: d.ch[k] = tri[k]
		return not d.ch.is_empty()
	if i >= sl.size() or to < 0 or to >= sl.size() or i == to or sl[i] == null or sl[i].id != d.get("want", sl[i].id): return false
	var a: Dictionary = sl[i].duplicate(true); var b: Variant = sl[to]; var mx: int = int(Data.items[a.id].s)
	if b != null and _reunit(a, b) and b.n < mx:
		var k := mini(a.n, mx - b.n); var c: Dictionary = b.duplicate(true); c.n += k; a.n -= k; d.ch = {to: c, i: a if a.n > 0 else null}
	else: d.ch = {to: a, i: b.duplicate(true) if b != null else null}
	return true
func _app_shift(d: Dictionary) -> void: _app_store(d)
func _reunit(a: Dictionary, b: Dictionary) -> bool: return a.id == b.id and not (a.has("dur") or b.has("dur") or a.has("data") or b.has("data"))
func _trie(sl: Array) -> Array:
	var l: Array = []
	for e in sl:
		if e == null: continue
		var r: Dictionary = e.duplicate(true); var mx: int = int(Data.items[r.id].s)
		for f in l:
			if r.n > 0 and _reunit(r, f) and f.n < mx: var k := mini(r.n, mx - f.n); f.n += k; r.n -= k
		if r.n > 0: l.append(r)
	var rang: Array = Data.items.keys()
	l.sort_custom(func(a, b): return a.n > b.n if a.id == b.id else rang.find(a.id) < rang.find(b.id))
	l.resize(sl.size()); return l
func _rend(peer: int, it: Dictionary) -> void:
	if peer == Net.me(): _recois(it)
	else: _recois.rpc_id(peer, it)
## Une pile arrive chez le joueur local (retrait ou refus), usure et contenu conserves.
@rpc("authority", "reliable") func _recois(it: Dictionary) -> void:
	if Game.player == null: return
	if Game.player.has_method("receive_stack"): Game.player.receive_stack(it); return
	var inv: Object = Game.player.inv
	if it.has("dur") or it.has("data"):
		var sl: Array = inv.slots
		for i in sl.size():
			if sl[i] == null:
				sl[i] = it
				if Game.player.has_signal("inv_changed"): Game.player.emit_signal("inv_changed")
				return
	Game.player.receive({it.id: int(it.n)}, 0, 0)

# ------------------------------------------------------------------ composteur
const COMPOSTABLE := {"fibre": 1, "baies": 2, "champignon": 2, "ble": 2, "carotte": 3, "pomme_terre": 3, "mais": 3, "tomate": 3, "fraise": 3, "piment": 3, "citrouille": 6, "melon": 6, "viande_crue": 4, "poisson_cru": 4, "noix_coco": 2, "plume": 1, "os": 2}
const PTS_COMPOST := 4; const H_COMPOST := 3.0
func compost_pret(st: Dictionary) -> int:
	return int(st.data.pret) + mini(int(st.data.pts) / PTS_COMPOST, int((Game.total_hours() - st.data.t0) / H_COMPOST))
func compost_add(id: int, item: String, n: int) -> bool:
	n = mini(n, have(item))
	if n <= 0 or not COMPOSTABLE.has(item): return false
	engage(item, n); Net.op("compost_add", {"id": id, "item": item, "n": n}); return true
func _compost_norme(st: Dictionary) -> Dictionary: ## met de cote ce qui est deja pret
	var p := compost_pret(st) - int(st.data.pret); var pts: int = int(st.data.pts) - p * PTS_COMPOST
	return {"pret": int(st.data.pret) + p, "pts": pts, "t0": st.data.t0 + p * H_COMPOST if pts >= PTS_COMPOST else Game.total_hours()}
func _chk_compost_add(d: Dictionary, peer: int) -> bool:
	var st: Dictionary = structures.get(d.get("id", 0), {}); var v: int = COMPOSTABLE.get(d.get("item", ""), 0)
	if st.is_empty() or st.b != "composteur" or v == 0 or not a_portee(peer, st.pos): return false
	var e := _compost_norme(st); var n := mini(clampi(int(d.get("n", 1)), 1, 99), int((80 - e.pts) / float(v)))
	if n <= 0: dire(peer, "Le composteur est plein", "mal"); return false
	give(peer, {d.item: -n}); e.pts += n * v; d.d = e; return true
func _app_compost_add(d: Dictionary) -> void: _app_bdata(d); if structures.has(d.id): son("planter", structures[d.id].pos)
func _chk_compost_take(d: Dictionary, peer: int) -> bool:
	var st: Dictionary = structures.get(d.get("id", 0), {})
	if st.is_empty() or st.b != "composteur" or not a_portee(peer, st.pos): return false
	var e := _compost_norme(st)
	if e.pret <= 0: return false
	give(peer, {"compost": e.pret}, e.pret * 2); e.pret = 0; d.d = e; return true
func _app_compost_take(d: Dictionary) -> void: _app_bdata(d); if structures.has(d.id): son("ramasser", structures[d.id].pos)

# ------------------------------------------------------------------ lits et sommeil
func _chk_bed(d: Dictionary, peer: int) -> bool:
	var st: Dictionary = structures.get(d.get("id", 0), {})
	if st.is_empty() or not def(st.b).get("bed", false) or not a_portee(peer, st.pos): return false
	d.nom = nom(peer); return true
func nom(peer: int) -> String: return Net.players.get(peer, {}).get("nom", "?")
func _app_bed(d: Dictionary) -> void:
	for id in structures: if structures[id].data.get("a", {}).has(d.nom): structures[id].data.a.erase(d.nom)
	if structures.has(d.id): structures[d.id].data.get_or_add("a", {})[d.nom] = true
	if moi(d): Game.toast.emit("Tu réapparaîtras à ce lit", "bien"); Game.event.emit("set_spawn", {"pos": respawn_point()})
## Point de reapparition au lit du joueur, ou null.
func respawn_point(peer := 0) -> Variant:
	var n: String = nom(peer) if peer else nom(Net.me())
	for id in structures:
		var st: Dictionary = structures[id]
		if st.data.get("a", {}).has(n):
			var p: Vector3 = meubles.libre(st.pos, st.rot - PI / 2, [1.1, 1.4, 1.8]) # au bord du lit, jamais dans un mur
			return p + Vector3.UP * 0.15 if p != Vector3.INF else st.pos + Vector3.UP * (def(st.b).size[1] + 0.05)
	return null
func peut_dormir() -> bool: return Game.time >= 19.0 or Game.time < 5.5
func _chk_sleep(d: Dictionary, peer: int) -> bool:
	if not _chk_bed(d, peer): return false
	if not peut_dormir(): dire(peer, "Tu ne peux dormir que la nuit (après 19 h)"); return false
	if Game.creatures:
		for c in Game.creatures.list.values():
			if is_instance_valid(c) and not Game.creatures.allie(c.id) and not Data.creatures[c.kind].get("passive", false) and Data.creatures[c.kind].k != "bird" and Data.creatures[c.kind].k != "fish" and c.global_position.distance_to(structures[d.id].pos) < 22.0:
				dire(peer, "Impossible de dormir : un dinosaure rôde tout près", "mal"); return false
	_dorment[peer] = true; return true
func _app_sleep(d: Dictionary) -> void:
	_app_bed(d); if moi(d): _sleep_id = d.id; Game.event.emit("sleeping", {"on": true, "id": d.id})
	if Net.is_host():
		var tot := _vivants(); var n := tot.filter(func(p): return _dorment.has(p)).size()
		if n >= tot.size(): _reveil.call_deferred()
		else: for p in tot: dire(p, "%s dort (%d/%d). Tout le monde doit se coucher." % [d.nom, n, tot.size()])
func _vivants() -> Array:
	if Game.players_root and Game.players_root.has_method("positions"): return Game.players_root.positions().keys()
	return Net.players.keys()
func _reveil() -> void:
	if _dorment.is_empty(): return
	_dorment.clear(); Game.skip_to(6.5); Net.op("slept", {"t": Game.time, "j": Game.day}); ferme.rattrape()
func wake() -> void:
	if _sleep_id: _sleep_id = 0; Game.event.emit("sleeping", {"on": false}); Net.op("wake", {})
func _chk_wake(_d: Dictionary, peer: int) -> bool: return _dorment.erase(peer)
func _app_wake(_d: Dictionary) -> void: pass
func _chk_slept(_d: Dictionary, peer: int) -> bool: return Net.is_host() and peer == Net.me()
func _app_slept(d: Dictionary) -> void:
	if not Net.is_host(): Game.cale(d.t, d.j)
	if _sleep_id: _sleep_id = 0; Game.event.emit("sleeping", {"on": false}); Game.event.emit("slept", {})
	Game.toast.emit("Bonjour ! Jour %d" % Game.day, "bien")

# ------------------------------------------------------------------ baliste : munitions
func _chk_load(d: Dictionary, peer: int) -> bool:
	var st: Dictionary = structures.get(d.get("id", 0), {})
	if st.is_empty() or not st.data.has("mun") or not a_portee(peer, st.pos): return false
	var n := mini(clampi(int(d.get("n", 1)), 1, 99), 60 - int(st.data.mun))
	if n <= 0: dire(peer, "La baliste est pleine"); return false
	give(peer, {def(st.b).turret.ammo: -n}); d.d = {"mun": int(st.data.mun) + n}; return true
func _app_load(d: Dictionary) -> void: _app_bdata(d); if structures.has(d.id): son("poser", structures[d.id].pos)

# ------------------------------------------------------------------ lecture pour les autres systemes
func ray(from: Vector3, dir: Vector3, dist: float, sauf := 0) -> Dictionary: ## sauf : piece prise en main, que le regard traverse
	dir = dir.normalized()
	var r: Dictionary = {}
	var ex: Array[RID] = []
	if sauf and _noeuds.has(sauf):
		ex.append(_noeuds[sauf].get_rid())
		for v in _noeuds[sauf].get_meta("vantaux", []): ex.append(v[1].get_rid())
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * dist, 2 | fab.VISEE, ex); var x := get_world_3d().direct_space_state.intersect_ray(q)
	if x and x.collider.has_meta("sid") and structures.has(x.collider.get_meta("sid")):
		var id: int = x.collider.get_meta("sid")
		r = {"kind": "structure", "id": id, "b": structures[id].b, "pos": x.position, "normal": x.normal, "dist": from.distance_to(x.position)}
	var c: Dictionary = ferme.ray(from, dir, r.get("dist", dist))
	return c if c else r
func nearest_station(pos: Vector3, dist := 4.0, haut := 3.0) -> Array[String]:
	var r: Array[String] = []
	for id in near(pos, dist):
		var st: Dictionary = structures[id]; var k: String = def(st.b).get("station", "")
		if k != "" and not r.has(k) and absf(st.pos.y - pos.y) < haut and allume(st): r.append(k)
	return r
func heat_at(pos: Vector3) -> float:
	var t := 0.0
	for id in near(pos, 7.0):
		var st: Dictionary = structures[id]; var w: float = def(st.b).get("warm", 0.0)
		if w > 0 and allume(st): t += w * 4.0 * clampf(1.0 - (pos.distance_to(st.pos) - 1.5) / 5.5, 0.0, 1.0)
	return minf(t, 26.0)
func sheltered(pos: Vector3) -> bool: ## un toit ou un plancher au-dessus de la tete
	for id in near(pos, 4.4):
		var st: Dictionary = structures[id]
		if st.b == "serre": if dans_serre(pos, id): return true
		if st.g == 0 or st.c.w in [1, 2, 3]: continue
		var l: Vector3 = Basis(Vector3.UP, -st.rot) * (pos - st.pos)
		if absf(l.x) <= 1.55 and absf(l.z) <= 1.55 and st.pos.y + fab.dessous(st, l.z) > pos.y + 0.9: return true # sous un toit pose a meme l'etage, c'est la pente qui compte
	return false
func scare_at(pos: Vector3) -> bool: ## epouvantail, ou feu allume tout pres
	for id in near(pos, 22.0):
		var st: Dictionary = structures[id]; var d := def(st.b)
		if d.has("scare") and pos.distance_to(st.pos) < d.scare: return true
		if st.b == "feu_camp" and allume(st) and pos.distance_to(st.pos) < 7.0: return true
	return false
func blocked(from: Vector3, to: Vector3, coup := false) -> int: ## premiere construction qui barre le chemin ; un coup, lui, passe par-dessus une fondation
	var up := Vector3.UP * 0.75; var ex: Array[RID] = []
	for i in 4:
		var q := PhysicsRayQueryParameters3D.create(from + up, to + up, 2, ex); var x := get_world_3d().direct_space_state.intersect_ray(q)
		if x.is_empty(): return 0
		var id: int = x.collider.get_meta("sid", 0); var st: Dictionary = structures.get(id, {})
		if st and st.g and st.c.w == 0 and st.c.y == 0 and x.normal.y < 0.5: # flanc d'une fondation
			if not coup: return id
			from.y = st.pos.y + 0.2; to.y = from.y
		elif st and not (st.g and st.c.w == 0) and not structures[id].b in ["butin", "radeau"] and not (def(structures[id].b).has("siege") and meubles.occupe(id)): return id
		ex.append(x.rid)
	return 0
## Porte ouverte ou arche par ou une bete de rayon r peut passer de a jusqu'a b : le point a viser, ou INF. Elle se met d'abord en face, puis traverse.
func ouverture(a: Vector3, b: Vector3, r: float) -> Vector3:
	var best := Vector3.INF; var bl := a.distance_to(b) * 2.0 + 6.0
	for id in near(b, 9.0):
		var st: Dictionary = structures[id]; var d := def(st.b)
		if d.snap != "wall" or (d.get("door", false) and not st.data.get("o", false)) or absf(st.pos.y - a.y) > 1.2: continue
		var t: Rect2 = fab.trou(st.b); var jeu := t.size.x * 0.5 - r * 0.6
		if t.size == Vector2.ZERO or t.position.y > 0.1 or jeu < 0.1: continue
		var bs := Basis(Vector3.UP, st.rot); var o: Vector3 = st.pos + bs * Vector3(t.get_center().x, 0, 0); var l := a.distance_to(o) + o.distance_to(b)
		if l >= bl: continue
		var v := bs.inverse() * (a - o); var n := bs * Vector3(0, 0, 1.0 if v.z > 0 else -1.0)
		if blocked(Vector3(o.x, b.y, o.z) - n * 0.6, b): continue # une autre piece
		bl = l; best = o - n * 1.2 if absf(v.x) * 1.2 < jeu * (absf(v.z) + 1.2) else o + n * (1.1 + r)
	return best
func pousse_trappe(id: int) -> void: ## en montant a l'echelle, on ouvre la trappe d'un coup d'epaule
	var t: Dictionary = structures.get(structures.get(id, {}).get("data", {}).get("sur", 0), {})
	if t and def(t.b).snap == "floor" and def(t.b).get("door", false) and not t.data.get("o", false): Net.op("door", {"id": t.id})
## Echelle a portee de main en p (les pieds) : {id, axe (ou se tenir), vers (direction du support), bas, haut} ou {}.
func echelle(p: Vector3) -> Dictionary:
	var best := {}; var bd := 1e9
	for id in near(p, 1.6):
		var st: Dictionary = structures[id]; var d := def(st.b)
		if not d.get("grimpe", false): continue
		var bs := Basis(Vector3.UP, st.rot); var l: Vector3 = bs.inverse() * (p - st.pos)
		if absf(l.x) > d.size[0] * 0.5 + 0.1 or l.z > 0.25 or l.z < -0.85 or l.y < -1.2 or l.y > d.size[1] + 0.25: continue ## on l'attrape a bout de bras, meme pendue un peu haut
		var e := absf(l.z) + (0.5 if l.y > d.size[1] - 0.1 or l.y < -0.35 else 0.0)
		if e < bd: bd = e; best = {"id": id, "axe": st.pos + bs * Vector3(0, 0, -0.42), "vers": bs * Vector3.BACK, "bas": st.pos.y, "haut": st.pos.y + d.size[1]}
	if best: # une autre echelle continue plus haut
		for id in near(best.axe, 1.0): var st: Dictionary = structures[id]; if id != best.id and def(st.b).get("grimpe", false) and absf(st.pos.y - best.haut) < 0.3 and absf(wrapf(st.rot - structures[best.id].rot, -PI, PI)) < 0.2: best.haut = st.pos.y + def(st.b).size[1]
	return best
func is_well(id: int) -> bool: return structures.has(id) and def(structures[id].b).get("well", false)

# ------------------------------------------------------------------ interaction
func interact(cible: Variant) -> bool:
	if cible is Dictionary:
		if cible.get("kind") == "culture": return ferme.interact(cible)
		cible = cible.get("id", 0)
	if not structures.has(cible): return false
	var id: int = cible; var st: Dictionary = structures[id]; var d := def(st.b)
	if d.get("door", false): Net.op("door", {"id": id}); return true
	if d.has("siege"): return meubles.interact(id)
	if d.has("piege"): return defenses.interact(id)
	if d.has("container"): son("coffre_ouvre", st.pos); Game.event.emit("open_chest", {"id": id}); return true
	if d.get("shop", false): Sfx.play("comptoir"); Game.event.emit("open_shop", {"id": id}); return true
	if d.get("bed", false):
		Net.op("sleep" if peut_dormir() else "bed", {"id": id}); return true
	if d.get("well", false): Sfx.play("remplir"); Sfx.play("boire", -3); Game.event.emit("refill", {"id": id}); return true
	if d.get("ecrit", false): Game.event.emit("open_sign", {"id": id, "texte": str(st.data.get("texte", ""))}); return true
	if d.get("nest", false): return enclos.interact(id)
	if d.get("raft", false): raft.enter(id); return true
	if d.has("turret"):
		var n := mini(20, have(d.turret.ammo))
		if n <= 0: Game.toast.emit("Il te faut des flèches pour la baliste", "mal"); return false
		engage(d.turret.ammo, n); Net.op("load", {"id": id, "n": n}); return true
	if d.get("compost", false):
		if compost_pret(st) > 0: Net.op("compost_take", {"id": id}); return true
		if Game.player and compost_add(id, Game.player.held_id(), 12): return true
		for i in ["fibre", "os", "plume", "baies", "champignon", "viande_crue", "poisson_cru", "noix_coco"]: if have(i) > 0: return compost_add(id, i, 12)
		Game.toast.emit("Apporte des fibres, des baies ou des restes", "mal"); return false
	if st.b == "feu_camp" and st.data.fin - Game.total_hours() < 2.5 and have("bois") > 0:
		var eteint := not allume(st); refuel(id)
		if eteint: return true
	if d.has("station"):
		if not allume(st): Game.toast.emit("Le feu est éteint : il faut du bois", "mal"); return false
		son(Sfx.poste(d.station), st.pos); Game.event.emit("open_station", {"st": d.station, "id": id}); return true
	return repair(id)
## Clic avec un objet en main. Renvoie l'action faite : till, plant, water, fertilize, feed, compost, fuel, repair ou "".
## Graines, compost, bois... sont retires par l'hote ; l'usure de la houe et l'eau de l'arrosoir restent au joueur.
func use_item(hit: Dictionary, item: String) -> String:
	if hit.get("kind") != "structure": return ferme.use_item(hit, item)
	var id: int = hit.id; var st: Dictionary = structures.get(id, {})
	if st.is_empty(): return ""
	if st.b == "composteur" and COMPOSTABLE.has(item) and compost_add(id, item, 10): return "compost"
	if st.b == "feu_camp" and item == "bois" and refuel(id): return "fuel"
	if st.b == "nichoir" and enclos.feed(id, item): return "feed"
	if chantier.reparation(id).has(item) and repair(id): return "repair"
	return ""
func info(hit: Dictionary) -> String:
	if hit.is_empty(): return ""
	if hit.get("kind") == "culture": return ferme.info(hit)
	var st: Dictionary = structures.get(hit.get("id", 0), {})
	if st.is_empty(): return ""
	var d := def(st.b); var e := touche("interagir"); var t: String = d.n
	if d.get("door", false): t += "\n%s %s" % [e, "Fermer" if st.data.get("o", false) else "Ouvrir"]
	elif st.b == "butin": t += "\n%s Fouiller" % e
	elif d.has("container"): t += "\n%s Ouvrir (%d/%d)" % [e, st.data.slots.filter(func(x): return x != null).size(), st.data.slots.size()] + ("\nTes compagnons viennent y manger, à %d m à la ronde" % d.mange if d.has("mange") else "")
	elif d.get("shop", false): t += "\n%s Commercer" % e
	elif d.get("bed", false): t += "\n%s %s" % [e, "Dormir" if peut_dormir() else "Choisir comme point de réapparition"] + meubles.aide_confort(st)
	elif d.get("well", false): t += "\n%s Boire et remplir gourde et arrosoir" % e
	elif d.get("ecrit", false): t = (str(st.data.texte) if st.data.get("texte", "") != "" else t) + "\n%s Écrire" % e
	elif d.get("nest", false): t += enclos.info(st)
	elif d.get("raft", false): t += "\n%s Monter à bord" % e
	elif d.has("turret"): t += "\nFlèches : %d/60\n%s Charger" % [st.data.mun, e]
	elif d.get("compost", false):
		var p := compost_pret(st); var reste: int = int(st.data.pts) / PTS_COMPOST - (p - int(st.data.pret))
		t += "\nCompost prêt : %d" % p
		if reste > 0: t += " — en cours : %d (prochain dans %s)" % [reste, duree(H_COMPOST - fposmod(Game.total_hours() - st.data.t0, H_COMPOST))]
		t += "\n%s %s" % [e, "Récolter le compost" if p > 0 else "Ajouter des déchets"]
	elif st.b == "feu_camp":
		var r: float = st.data.fin - Game.total_hours()
		t += "\n%s\n%s %s" % ["Brûle encore %s" % duree(r) if r > 0 else "Éteint", e, "Cuisiner" if r > 0 else "Rallumer avec du bois"] + (meubles.aide_confort(st) if r > 0 else "")
	elif d.has("scare"): t += "\nProtège les cultures sur %d m" % d.scare
	elif d.has("water"): t += "\nArrose tout sur %d m autour" % d.water
	else: t += meubles.aide(st, e)
	if st.hp < st.max - 0.5 and st.b != "butin":
		t += "\nÉtat : %d %%" % roundi(100.0 * st.hp / st.max)
		if t.count(e) == 0: t += " — %s Réparer (%s)" % [e, chantier.texte(chantier.reparation(st.id))]
	return t
static func duree(hh: float) -> String:
	if hh >= 24.0: return "%d j %d h" % [int(hh / 24.0), int(hh) % 24]
	return "%d h" % ceili(hh) if hh >= 1.0 else "moins d'une heure"

func _process(dt: float) -> void:
	_t1 -= dt
	if _t1 > 0: return
	_t1 = 1.0
	if _dorment and Net.is_host(): # celui qui veillait est parti, ou mort : la nuit passe
		var tot := _vivants(); if tot and tot.all(func(p): return _dorment.has(p)): _reveil()
	for id in structures: if structures[id].b == "feu_camp": _allume(structures[id])

# ------------------------------------------------------------------ sauvegarde
func _sauve() -> Variant:
	var l := []; var gr := {}
	for id in structures: l.append(structures[id])
	for g in grids: gr[g] = {"o": grids[g].o, "yaw": grids[g].yaw}
	return {"n": _nid, "ng": _ngrid, "grids": gr, "list": l}.duplicate(true)
func _charge(v: Variant) -> void:
	if not v is Dictionary: return
	for id in structures.keys(): _retire(id)
	grids.clear(); _nid = v.n; _ngrid = v.ng
	for g in v.grids: grids[g] = {"o": v.grids[g].o, "yaw": v.grids[g].yaw, "cells": {}, "stab": {}, "porte": {}, "ancre": {}}
	for st in v.list:
		if st.b == "butin" or Data.builds.has(st.b):
			st = st.duplicate(true)
			if st.data.has("crew") and Net.is_host(): st.data.crew = []
			_ajoute(st)
	for g in grids: grille.stabilise(grids[g]); fab.toits(grids[g])
