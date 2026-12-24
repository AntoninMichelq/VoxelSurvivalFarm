extends RefCounted
## Plans : listes de pieces posees d'un bloc. Six plans prets, et ceux du joueur dans user://plans.json.
## Piece de charpente : {b, c: Vector4i (case de grille.gd), r: quarts de tour} ; autre : {b, p: position locale, a: angle, sol: suit le terrain, sur: rang de la piece qui la porte} ; t : teinte.
const FICHIER := "user://plans.json"; const MAX := 400
var s: Node3D
var _prets := []; var _perso := []

func _init(parent: Node3D) -> void: s = parent; _lit()

func liste() -> Array:
	if _prets.is_empty(): _prets = _modeles()
	return (_perso + _prets).map(func(p): return {"id": p.id, "n": p.n, "d": p.d, "taille": p.taille, "cout": p.cout, "perso": p.perso})
func lire(id: String) -> Dictionary:
	if _prets.is_empty(): _prets = _modeles()
	for p in _perso + _prets: if p.id == id: return p
	return {}
func _plan(id: String, n: String, d: String, l: Array, perso := false) -> Dictionary: return {"id": id, "n": n, "d": d, "l": l, "ctr": centre(l), "cout": cout(l), "taille": taille(l), "perso": perso}
static func types(p: Dictionary) -> Array:
	var o := {}
	for e in p.get("l", []): o[e.b] = true
	return o.keys()
func cout(l: Array) -> Dictionary:
	var o := {}
	for e in l: var c: Dictionary = Data.builds[e.b].cout; for k in c: o[k] = o.get(k, 0) + int(c[k])
	return o
static func centre(l: Array) -> Vector3: ## milieu des pieces de charpente : le plan tourne autour
	var a := Vector2i(99999, 99999); var b := -a
	for e in l: if e.has("c"): a = a.min(Vector2i(e.c.x, e.c.z)); b = b.max(Vector2i(e.c.x, e.c.z))
	return Vector3(a.x + b.x, 0, a.y + b.y) * 0.75 if b.x >= a.x else Vector3.ZERO
func taille(l: Array) -> Array:
	var ctr := centre(l); var u := AABB(Vector3.ZERO, Vector3.ZERO); var un := false
	for e in l:
		var z: Array = Data.builds[e.b].size; var b := place(e, ctr) * AABB(Vector3(-z[0] * .5, 0, -z[2] * .5), Vector3(z[0], z[1], z[2])); if e.has("c") and e.c.w >= 10: b.size.y = 1.5 * _rangs(l, e)
		u = u.merge(b) if un else b; un = true
	return [snappedf(u.size.x, .1), snappedf(u.size.y, .1), snappedf(u.size.z, .1)]
static func _rangs(l: Array, e: Dictionary) -> int: ## cases de toit alignees dans la pente : la hauteur du faitage en depend
	var n := 0; var x: bool = int(e.r) % 2 == 1
	for q in l: if q.has("c") and q.c.w >= 10 and q.c.y == e.c.y and (q.c.z == e.c.z if x else q.c.x == e.c.x): n += 1
	return n
## Fantome du plan entier.
func fantome(p: Dictionary) -> Node3D:
	var n := Node3D.new(); var g := {"yaw": 0.0, "cells": {}, "rots": {}, "noeuds": {}}
	for e in p.l:
		var t := place(e, p.ctr); var v: Node3D
		if e.has("c") and e.c.w >= 10: v = Node3D.new(); g.cells[e.c] = e.b; g.rots[e.c] = t.basis.get_euler().y; g.noeuds[e.c] = v
		else: v = s.fab.visuel(e.b)
		v.transform = t; n.add_child(v)
	s.fab.toits(g); return n
## Place d'une piece dans le repere du plan (origine : dessus du premier sol, au centre).
func place(e: Dictionary, ctr: Vector3) -> Transform3D:
	if e.has("p"): return Transform3D(Basis(Vector3.UP, e.a), e.p - ctr)
	var g := {"o": -ctr, "yaw": 0.0}
	return Transform3D(Basis(Vector3.UP, s.grille.rot_de(g, e.c, e.r * PI / 2, e.b)), s.grille.pos_de(g, e.c))

## Le contenu recu d'un joueur est-il bien forme ?
func sain(l: Variant) -> bool:
	if not l is Array or l.is_empty() or l.size() > MAX: return false
	var vu := {}
	for i in l.size():
		var e: Variant = l[i]
		if not e is Dictionary or not e.get("b") is String or not Data.builds.has(e.b) or Data.builds[e.b].get("raft", false): return false
		if e.has("t") and not e.t is int: return false
		if e.get("c") is Vector4i:
			var k: int = s.grille.couche(e.b)
			if k < 0 or not s.grille._en_place(k, e.c) or absi(e.c.x) > 40 or absi(e.c.z) > 40 or vu.has(e.c) or not e.get("r") is int: return false
			vu[e.c] = true
		elif not e.get("p") is Vector3 or not e.p.is_finite() or e.p.length() > 60 or not e.get("a") is float or not is_finite(e.a): return false
		elif e.get("sur", -1) is not int or e.get("sur", -1) >= l.size(): return false
	return true

## Ou irait le plan vise en pos ? -> {ok, why, pos, rot, o, l: [{b, pos, rot, c, g, sur, t}]}
func verifie(l: Array, pos: Vector3, rot: float) -> Dictionary:
	var r := {"ok": false, "why": "", "pos": pos, "rot": rot, "l": [], "sol": 1.0}
	var ctr := centre(l); var bs := Basis(Vector3.UP, rot); var mn := 1e9; var mx := -1e9; var charpente := false; var ray := 0.0
	for e in l:
		var t := place(e, ctr); ray = maxf(ray, Vector2(t.origin.x, t.origin.z).length())
		if not e.has("c") or e.c.y > 0: continue
		charpente = true; var k := 1.4 if e.c.w in [0, 3] else 0.1
		for i in [-1, 0, 1]: for j in [-1, 0, 1]:
			var p := pos + bs * (t.origin + Vector3(i * k, 0, j * k)); var h: float = s.h(p.x, p.z); mn = minf(mn, h); mx = maxf(mx, h)
	r.pos.y = maxf(mx + 0.16, 0.35) if charpente else s.h(pos.x, pos.z)
	r.o = r.pos - bs * ctr
	if charpente and mn < -1.2: r.why = "L'eau est trop profonde"
	elif charpente and mx - mn > 1.9: r.why = "Terrain trop en pente"
	var g := {"o": r.o, "yaw": rot, "cells": {}, "ancre": {}, "stab": {}, "porte": {}}
	var libre: bool = s.near(pos, ray + 8.0).is_empty()
	if libre and Game.world and Game.world.has_method("resources_near"): libre = Game.world.resources_near(pos, ray + 4.0, true).is_empty()
	for e in l:
		var t := place(e, ctr); var d := {"b": e.b, "pos": r.pos + bs * t.origin, "rot": wrapf(rot + t.basis.get_euler().y, -PI, PI), "c": Vector4i.ZERO, "g": e.has("c"), "sur": e.get("sur", -1), "t": e.get("t", 0)}
		if e.has("c"):
			d.c = e.c; g.cells[e.c] = e.b; d.rot = s.grille.rot_de(g, e.c, rot + e.r * PI / 2, e.b)
			if e.c.y == 0 and e.c.w <= 3 and s.grille._terrain(g, e.c) == "": g.ancre[e.c] = true
		elif e.get("sol", false):
			if Data.builds[e.b].get("chaine", false):
				var ax := Basis(Vector3.UP, d.rot).x * 1.4; var a: float = s.h(d.pos.x - ax.x, d.pos.z - ax.z); var c: float = s.h(d.pos.x + ax.x, d.pos.z + ax.z)
				d.pos.y = (minf(a, c) + s.h(d.pos.x, d.pos.z)) * 0.5
				if absf(a - c) > 1.5: r.why = "Terrain trop en pente"
				if minf(a, c) < -0.4: r.why = "Impossible dans l'eau"
			else: d.pos.y = s.h(d.pos.x, d.pos.z); if d.pos.y < -0.15: r.why = "Impossible dans l'eau"
		r.l.append(d)
	if r.why == "" and not s.grille.stabilise(g).is_empty(): r.why = "Terrain trop en pente" if charpente and mx - mn > 0.6 else "Ce plan ne tient pas debout"
	if r.why == "":
		for d in r.l:
			if not libre or d.g and d.c.y == 0 or not d.g: r.why = _gene(d, libre)
			if r.why != "": break
	r.ok = r.why == ""
	return r
func _gene(d: Dictionary, libre: bool) -> String:
	if not libre: return s.grille._encombre(d.b, d.pos, d.rot, -9, -9)
	if d.pos.y - s.h(d.pos.x, d.pos.z) < 0.7 and s.ferme.occupe(s.grille.boite(d.b, d.pos, d.rot)): return "Des cultures poussent ici"
	if s.grille.couche(d.b) != 0:
		var bo: Array = s.grille.boite(d.b, d.pos, d.rot); var inv := Basis(Vector3.UP, -d.rot)
		for q in s.positions():
			var l: Vector3 = inv * (q - d.pos)
			if absf(l.x) < bo[2] + 0.3 and absf(l.z) < bo[3] + 0.3 and l.y < bo[5] - d.pos.y and l.y > -1.7: return "Quelqu'un est dans le passage"
	return ""

# ------------------------------------------------------------------ plans du joueur
## Releve une construction : tout le batiment et ce qui s'y trouve, ou toute la cloture qui se touche.
func capture(id: int, nom: String) -> Dictionary:
	var st: Dictionary = s.structures.get(id, {})
	if st.is_empty() or st.b == "butin": return {"why": "Vise d'abord une construction"}
	var ids := {}; var o := Vector3.ZERO; var yaw := 0.0
	if st.g == 0 and st.data.get("sur", 0): st = s.structures.get(st.data.sur, st)
	elif st.g == 0 and not s.def(st.b).get("chaine", false): var q: int = s.plancher(st.pos + Vector3.UP * .05); if q: st = s.structures[q]
	if st.g:
		var g: Dictionary = s.grids[st.g]; o = g.o; yaw = g.yaw
		for c in g.cells: ids[g.cells[c]] = true
		for i in ids.keys():
			for j in s.near(s.structures[i].pos, 3.0):
				if ids.has(j): continue
				var m: Dictionary = s.structures[j]
				if m.g != 0 or m.b == "butin": continue
				if m.data.get("sur", 0) == i: ids[j] = true
				elif m.data.get("sur", 0) == 0: var q: int = s.plancher(m.pos + Vector3.UP * .05); if q and s.structures[q].g == st.g: ids[j] = true
	elif s.def(st.b).get("chaine", false):
		o = st.pos; yaw = st.rot; var f := [st.id]; ids[st.id] = true
		while f and ids.size() <= MAX:
			var a: Dictionary = s.structures[f.pop_back()]
			for j in s.near(a.pos, 3.6):
				var m: Dictionary = s.structures[j]
				if not ids.has(j) and m.g == 0 and s.def(m.b).get("chaine", false) and _touche(a, m): ids[j] = true; f.append(j)
	else: return {"why": "Vise un bâtiment ou une clôture"}
	if ids.size() < 2: return {"why": "Il faut au moins deux pièces"}
	if ids.size() > MAX: return {"why": "Cette construction est trop grande (%d pièces au plus)" % MAX}
	var l := []; var rang := {}; var ordre: Array = ids.keys(); ordre.sort(); var inv := Transform3D(Basis(Vector3.UP, yaw), o).affine_inverse()
	var a0 := Vector2i(99999, 99999)
	for i in ordre: rang[i] = rang.size(); var m: Dictionary = s.structures[i]; if m.g: a0 = a0.min(Vector2i(m.c.x, m.c.z))
	a0 = Vector2i(floori(a0.x / 2.0) * 2, floori(a0.y / 2.0) * 2) if st.g else Vector2i.ZERO # la parite des cases compte
	var ctr := Vector3.ZERO
	if st.g == 0: for i in ordre: ctr += inv * s.structures[i].pos / ordre.size()
	for i in ordre:
		var m: Dictionary = s.structures[i]; var e := {"b": m.b}
		if m.g: e.c = Vector4i(m.c.x - a0.x, m.c.y, m.c.z - a0.y, m.c.w); e.r = posmod(roundi((m.rot - yaw) / (PI / 2)), 4)
		else:
			var p: Vector3 = inv * m.pos - Vector3(a0.x * 1.5, 0, a0.y * 1.5) - ctr; e.p = p.snappedf(0.001); e.a = snappedf(wrapf(m.rot - yaw, -PI, PI), 0.0001)
			if m.data.get("sur", 0) and rang.has(m.data.sur): e.sur = rang[m.data.sur]
			elif s.def(m.b).get("chaine", false) or absf(m.pos.y - s.h(m.pos.x, m.pos.z)) < 0.12: e.sol = true
		if m.data.get("t", 0): e.t = int(m.data.t)
		l.append(e)
	nom = nom.strip_edges().left(32); if nom == "": nom = "Mon plan %d" % (_perso.size() + 1)
	var n := 1; while lire("perso_%d" % n): n += 1
	var pl := _plan("perso_%d" % n, nom, "%d pièces, relevé jour %d" % [l.size(), Game.day], l, true); _perso.append(pl); _ecrit(); return pl
func _touche(a: Dictionary, b: Dictionary) -> bool:
	for i in [-1.5, 1.5]: for j in [-1.5, 1.5]:
		var p: Vector3 = a.pos + Basis(Vector3.UP, a.rot).x * i - b.pos - Basis(Vector3.UP, b.rot).x * j
		if Vector2(p.x, p.z).length() < 0.35: return true
	return false
func efface(id: String) -> void: _perso = _perso.filter(func(p): return p.id != id); _ecrit()
func _ecrit() -> void:
	var a := []
	for p in _perso:
		var l := []
		for e in p.l:
			var q: Dictionary = e.duplicate()
			if q.has("c"): q.c = [e.c.x, e.c.y, e.c.z, e.c.w]
			else: q.p = [e.p.x, e.p.y, e.p.z]
			l.append(q)
		a.append({"id": p.id, "n": p.n, "d": p.d, "l": l})
	var f := FileAccess.open(FICHIER, FileAccess.WRITE); if f: f.store_string(JSON.stringify(a))
func _lit() -> void:
	if not FileAccess.file_exists(FICHIER): return
	var a: Variant = JSON.parse_string(FileAccess.get_file_as_string(FICHIER))
	if not a is Array: return
	for p in a:
		if not p is Dictionary or not p.get("l") is Array or not p.has("id"): continue
		var l := []
		for q in p.l:
			if not q is Dictionary: l.clear(); break
			var e := {"b": str(q.get("b", ""))}
			if q.get("c") is Array and q.c.size() == 4: e.c = Vector4i(int(q.c[0]), int(q.c[1]), int(q.c[2]), int(q.c[3])); e.r = int(q.get("r", 0))
			elif q.get("p") is Array and q.p.size() == 3: e.p = Vector3(q.p[0], q.p[1], q.p[2]); e.a = float(q.get("a", 0.0))
			if q.has("sur"): e.sur = int(q.sur)
			if q.get("sol", false): e.sol = true
			if q.has("t"): e.t = int(q.t)
			l.append(e)
		if sain(l): _perso.append(_plan(str(p.id), str(p.get("n", "Mon plan")), str(p.get("d", "")), l, true))

# ------------------------------------------------------------------ plans prets
## Bords d'une case (i, j) : n avant (-Z), s arriere, o gauche (-X), e droite. La face avant regarde dehors.
static func _bord(i: int, j: int, y: int, k: String) -> Array:
	match k:
		"n": return [Vector4i(i * 2, y, j * 2 - 1, 1), 0]
		"s": return [Vector4i(i * 2, y, j * 2 + 1, 1), 2]
		"o": return [Vector4i(i * 2 - 1, y, j * 2, 1), 1]
	return [Vector4i(i * 2 + 1, y, j * 2, 1), 3]
static func _tour(l: Array, nx: int, nz: int, y: int, b: String, sauf := {}) -> void: ## murs du pourtour ; sauf : "i,j,cote" -> autre piece ou ""
	for i in nx: for j in nz: for k in ["n", "s", "o", "e"]:
		if (k == "n" and j > 0) or (k == "s" and j < nz - 1) or (k == "o" and i > 0) or (k == "e" and i < nx - 1): continue
		var t: String = sauf.get("%d,%d,%s" % [i, j, k], b); if t == "": continue
		var e := _bord(i, j, y, k); l.append({"b": t, "c": e[0], "r": e[1]})
static func _dalles(l: Array, nx: int, nz: int, y: int, b: String, sauf := {}) -> void:
	for i in nx: for j in nz: var t: String = sauf.get("%d,%d" % [i, j], b); if t != "": l.append({"b": t, "c": Vector4i(i * 2, y, j * 2, 10 if b.begins_with("toit") else 0), "r": 0})
static func _libre(l: Array, b: String, x: float, y: float, z: float, a := 0.0) -> void: l.append({"b": b, "p": Vector3(x, y, z), "a": a})
func _modeles() -> Array:
	var r := []; var l := []
	_dalles(l, 2, 2, 0, "sol_bois"); _tour(l, 2, 2, 0, "mur_bois", {"0,0,n": "mur_porte", "1,0,e": "mur_fenetre", "0,1,o": "mur_fenetre"}); _dalles(l, 2, 2, 1, "toit_bois"); _libre(l, "lit", 3.75, 0, 3.0, 0.0); _libre(l, "torche_pied", -1.1, 0, 4.0)
	r.append(_plan("cabane", "Cabane", "Quatre murs, un lit et un toit : de quoi passer la première nuit.", l))
	l = [] # maison : rez-de-chaussee en pierre, etage en bois, escalier au fond, dans la travee du milieu : pied et arrivee degages
	var haut: Vector3 = s.fab.sens_pente("escalier_bois"); var tq := 0
	for q in 4: if (Basis(Vector3.UP, q * PI / 2) * haut).x < -0.9: tq = q # il monte vers la gauche
	_dalles(l, 3, 2, 0, "sol_pierre"); _tour(l, 3, 2, 0, "mur_pierre", {"0,0,n": "mur_pierre_porte", "2,0,n": "fenetre_pierre", "0,1,o": "fenetre_pierre", "2,0,e": "fenetre_pierre"})
	l.append({"b": "escalier_bois", "c": Vector4i(2, 0, 2, 3), "r": tq}); _dalles(l, 3, 2, 1, "sol_bois", {"1,1": ""}); _tour(l, 3, 2, 1, "mur_bois", {"0,0,n": "mur_fenetre", "2,0,n": "mur_fenetre", "0,1,o": "mur_fenetre", "2,0,e": "mur_fenetre", "1,1,s": "mur_fenetre"})
	l.append({"b": "garde_bois", "c": Vector4i(2, 1, 1, 1), "r": 0}); l.append({"b": "garde_bois", "c": Vector4i(3, 1, 2, 1), "r": 1}); _dalles(l, 3, 2, 2, "toit_bois")
	r.append(_plan("maison", "Maison à étage", "Rez-de-chaussée en pierre, chambres en bois, six cases au sol.", l))
	l = [] # grange : trois cases de large, faitage dans la longueur
	_dalles(l, 3, 4, 0, "sol_bois"); _tour(l, 3, 4, 0, "mur_bois", {"1,0,n": "portail_bois", "1,3,s": "portail_bois", "0,1,o": "mur_fenetre", "2,2,e": "mur_fenetre", "0,2,o": "mur_fenetre", "2,1,e": "mur_fenetre"})
	for i in 3: for j in 4: l.append({"b": "toit_bois", "c": Vector4i(i * 2, 1, j * 2, 10), "r": 1})
	for z in [1, 3, 5]: for x in [1, 3]: if z != 3: l.append({"b": "pilier_bois", "c": Vector4i(x, 0, z, 2), "r": 0})
	r.append(_plan("grange", "Grange", "Neuf mètres sur douze, deux grands portails : bêtes, récoltes et coffres à l'abri.", l))
	l = [] # tour : plancher, piliers, echelle qui traverse deux trappes, plate-forme a six metres
	_dalles(l, 2, 2, 0, "sol_bois")
	for y in 3: for x in [-1, 1, 3]: for z in [-1, 1, 3]: l.append({"b": "pilier_bois", "c": Vector4i(x, y, z, 2), "r": 0})
	for y in 2: l.append({"b": "trappe_bois", "c": Vector4i(0, y + 1, 0, 0), "r": 0}); l.append({"b": "echelle_bois", "p": Vector3(0, y * 3.0, -0.5), "a": PI, "sur": l.size() - 1})
	_dalles(l, 2, 2, 2, "sol_bois", {"0,0": ""}); _tour(l, 2, 2, 2, "garde_bois"); _dalles(l, 2, 2, 3, "toit_bois")
	r.append(_plan("tour", "Tour de guet", "Une plate-forme couverte à six mètres : on voit venir les dinosaures.", l))
	l = [] # enceinte de 15 m de cote, porte a deux vantaux devant
	for i in 5:
		var u := -6.0 + i * 3.0
		l.append({"b": "palissade_porte" if i == 2 else "palissade", "p": Vector3(u, 0, -7.5), "a": 0.0, "sol": true}); l.append({"b": "palissade", "p": Vector3(u, 0, 7.5), "a": PI, "sol": true})
		l.append({"b": "palissade", "p": Vector3(-7.5, 0, u), "a": PI / 2, "sol": true}); l.append({"b": "palissade", "p": Vector3(7.5, 0, u), "a": -PI / 2, "sol": true})
	r.append(_plan("enceinte", "Enceinte de palissade", "Quinze mètres de côté, une porte à deux vantaux. Elle épouse le terrain.", l))
	l = []
	for i in 4: var u := -4.5 + i * 3.0; l.append({"b": "portillon" if i == 1 else "cloture", "p": Vector3(u, 0, -4.5), "a": 0.0, "sol": true}); l.append({"b": "cloture", "p": Vector3(u, 0, 4.5), "a": PI, "sol": true})
	for i in 3: var u := -3.0 + i * 3.0; l.append({"b": "cloture", "p": Vector3(-6, 0, u), "a": PI / 2, "sol": true}); l.append({"b": "cloture", "p": Vector3(6, 0, u), "a": -PI / 2, "sol": true})
	r.append(_plan("enclos", "Enclos", "Douze mètres sur neuf, avec un portillon, pour les bêtes ou le potager.", l))
	return r
