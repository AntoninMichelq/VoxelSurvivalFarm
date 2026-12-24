extends RefCounted
## Aimantation, validation et solidite des constructions.
## Grille d'un batiment : repere {o (dessus du 1er sol), yaw} ; coordonnees c = Vector4i(x, etage, z, couche) en demi-cases de 1,5 m.
## Couches : 0 sol et trappe, 1 mur (une coordonnee impaire), 2 pilier (les deux impaires), 3 escalier, 10 toit.
## Une case contient l'id d'une construction, ou directement son type (String) dans une grille d'essai (plans).
## Hors grille, une piece accrochee (murale, plafond, echelle) garde dans data.sur l'id de celle qui la porte : elles tombent ensemble.
const DEMI := 1.5
const ETAGE := 3.0
const EPS := 0.06
const PLEIN := 12 ## solidite d'une piece posee au sol
const PERTE := {"bois": 4, "pierre": 4, "brique": 3, "fer": 2} ## par plancher en porte-a-faux : bois et pierre 2 cases, brique 3, fer 5
const PERTE_TOIT := {"bois": 2, "pierre": 2, "brique": 2, "fer": 1}
const VOISINS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
const COINS: Array[Vector2i] = [Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]
var s: Node3D
var ignore := 0 ## piece en cours de deplacement : comme si elle n'etait plus la
var _faux := {}; var _faux_g := 0

func _init(parent: Node3D) -> void: s = parent

func couche(b: String) -> int:
	var d: Dictionary = s.def(b)
	if b.begins_with("escalier"): return 3
	if d.get("chaine", false) and not d.get("bas", false): return -1 # la palissade ne tient qu'en terre
	match d.snap:
		"floor": return 0
		"wall": return 1
		"pillar": return 2
		"roof": return 10
	return -1

static func repere(g: Dictionary) -> Transform3D: return Transform3D(Basis(Vector3.UP, g.yaw), g.o)
func grille(gid: int) -> Dictionary: return _faux if gid == _faux_g and gid != 0 else s.grids[gid]
func _type(v: Variant) -> String: return v if v is String else s.structures[v].b
func _mat(b: String) -> String: return s.def(b).get("mat", "bois")
## Fait comme si la piece n'existait pas (deplacement). 0 = fin.
func ignorer(id: int) -> void:
	ignore = id; _faux = {}; _faux_g = 0
	if id and s.structures.has(id) and s.structures[id].g: _faux_g = s.structures[id].g; _faux = copie(s.grids[_faux_g], {id: true})
func copie(g: Dictionary, sans := {}) -> Dictionary:
	var f := {"o": g.o, "yaw": g.yaw, "stab": {}, "porte": {}, "ancre": {}, "cells": {}}
	for c in g.cells: if not sans.has(g.cells[c]): f.cells[c] = g.cells[c]
	for c in g.ancre: if f.cells.has(c): f.ancre[c] = true
	stabilise(f); return f

func pos_de(g: Dictionary, c: Vector4i) -> Vector3:
	var y := c.y * ETAGE
	if c.w == 0: y -= 0.2
	return repere(g) * Vector3(c.x * DEMI, y, c.z * DEMI)

func rot_de(g: Dictionary, c: Vector4i, rot: float, b := "") -> float:
	var rel: float = rot - g.yaw
	if c.w == 0: return g.yaw + (roundf(rel / (PI / 2)) * PI / 2 if b.begins_with("trappe") else 0.0)
	if c.w == 2: return g.yaw
	if c.w == 1:
		var base: float = g.yaw + (PI / 2 if absi(c.x) % 2 == 1 else 0.0)
		return base + (PI if cos(rot - base) < -0.001 else 0.0)
	return g.yaw + roundf(rel / (PI / 2)) * PI / 2

## Point d'entree : ou irait la construction b visee en pos ? -> {pos, rot, ok, why, g, c, sol (solidite 0..1), sur?}
## aimant=false : la piece ignore les batiments voisins et se pose librement.
func snap(b: String, pos: Vector3, rot: float, aimant := true) -> Dictionary:
	if not Data.builds.has(b): return _non(pos, rot, "Construction inconnue")
	var d: Dictionary = s.def(b); var k := couche(b)
	if d.get("raft", false): return _radeau(b, pos, rot)
	match d.snap:
		"mural": return _mural(b, pos, rot, 0, aimant)
		"plafond": return _plafond(b, pos, rot, 0, aimant)
		"echelle": return _echelle(b, pos, rot, 0)
	if k < 0: return _chaine(b, pos, rot, not aimant) if d.get("chaine", false) else _libre(b, pos, rot, aimant)
	var r := _dans_grille(b, k, pos, rot) if aimant or k >= 10 else {}
	if not r.is_empty(): return r
	if d.get("chaine", false): return _chaine(b, pos, rot, not aimant)
	if k >= 10: return _non(pos, rot, "Un toit se pose sur des murs ou des piliers")
	return _nouvelle(b, k, pos, rot)
static func _non(pos: Vector3, rot: float, why: String) -> Dictionary: return {"pos": pos, "rot": rot, "ok": false, "why": why, "g": 0, "c": Vector4i.ZERO, "sol": 0.0}

## Verifie l'emplacement exact propose par un joueur (hote) : d = {pos, rot, g, c, sur}.
func verifie(b: String, d: Dictionary) -> Dictionary:
	var pos: Vector3 = d.pos; var rot := float(d.get("rot", 0.0)); var f: Dictionary = s.def(b); var k := couche(b)
	if not pos.is_finite() or not is_finite(rot): return _non(Vector3.ZERO, 0.0, "Emplacement impossible")
	if not d.get("c") is Vector4i: return snap(b, pos, rot)
	if f.get("raft", false): return _radeau(b, pos, rot)
	var sur: Variant = d.get("sur", 0)
	if f.snap in ["mural", "plafond", "echelle"]:
		if not sur is int or not s.structures.has(sur): return _non(pos, rot, "Le support a disparu")
		return _mural(b, pos, rot, sur, false) if f.snap == "mural" else _plafond(b, pos, rot, sur, false) if f.snap == "plafond" else _echelle(b, pos, rot, sur)
	var gid := int(d.get("g", 0))
	if gid > 0:
		if k < 0 or not s.grids.has(gid): return _non(pos, rot, "Le bâtiment a disparu")
		var c: Vector4i = d.c; var g := grille(gid)
		if not _en_place(k, c): return _non(pos, rot, "Emplacement impossible")
		return _res(g, gid, c, rot, _valide(b, g, gid, c), b)
	if gid == -1 and k >= 0 and k < 10: return _nouvelle(b, k, pos, rot)
	if f.get("chaine", false): return _chaine(b, pos, rot, true)
	return _libre(b, pos, rot, false) if k < 0 else _non(pos, rot, "Emplacement impossible")
static func _en_place(k: int, c: Vector4i) -> bool:
	if c.w != k or c.y < 0 or c.y > 12 or absi(c.x) > 2000 or absi(c.z) > 2000: return false
	var x := absi(c.x) % 2; var z := absi(c.z) % 2
	return x + z == 1 if k == 1 else x + z == 2 if k == 2 else x + z == 0 and (k < 10 or c.y > 0)

## La visee passe par-dessus le bord d'un plancher d'etage avant d'atteindre le sol : c'est ce plancher-la qu'on prolonge.
func bord(from: Vector3, dir: Vector3, fin: float, b: String, rot: float) -> Dictionary:
	if couche(b) != 0 or dir.y > -0.05: return {}
	var vus := {}; var best := {}; var bt := fin - 0.6
	for id in s.near(from, 9.0):
		var gid: int = s.structures[id].g
		if gid == 0 or vus.has(gid): continue
		vus[gid] = true
		var g := grille(gid); var inv := repere(g).affine_inverse(); var l0 := inv * from; var ld := inv.basis * dir
		for n in range(1, ceili(l0.y / 3.0)):
			var t := (n * 3.0 - l0.y) / ld.y
			if t < 0.2 or t > bt: continue
			var q := l0 + ld * t; var c := Vector4i(roundi(q.x / 3.0) * 2, n, roundi(q.z / 3.0) * 2, 0)
			if g.cells.has(c): continue
			var r := verifie(b, {"pos": from + dir * t, "rot": rot, "g": gid, "c": c})
			if not r.ok and not (r.why == "Pas assez de support" and [Vector4i(2, 0, 0, 0), Vector4i(-2, 0, 0, 0), Vector4i(0, 0, 2, 0), Vector4i(0, 0, -2, 0)].any(func(v): return g.cells.has(c + v))): continue
			r.d = Vector2(q.x - c.x * 1.5, q.z - c.z * 1.5).length() * 0.5; best = r; bt = t
	return best
func _dans_grille(b: String, k: int, pos: Vector3, rot: float) -> Dictionary:
	var best := {}; var bd := 2.2; var refus := {}; var rd := 1.2
	if s.def(b).get("chaine", false): bd = 1.0; rd = 0.0
	var vus := {}
	for id in s.near(pos, 6.0):
		var st: Dictionary = s.structures[id]
		if st.g == 0 or vus.has(st.g) or id == ignore: continue
		vus[st.g] = true
		var g := grille(st.g); var l: Vector3 = repere(g).affine_inverse() * pos
		for c in _candidats(k, l):
			var d := _distance(c, l)
			if d >= maxf(bd, rd): continue
			var why := _valide(b, g, st.g, c)
			if why == "" and d < bd: bd = d; best = _res(g, st.g, c, rot, "", b); best.d = d
			elif why != "" and d < rd: rd = d; refus = _res(g, st.g, c, rot, why, b); refus.d = d
	return best if best else refus

func _res(g: Dictionary, gid: int, c: Vector4i, rot: float, why: String, b := "") -> Dictionary:
	return {"pos": pos_de(g, c), "rot": rot_de(g, c, rot, b), "ok": why == "", "why": why, "g": gid, "c": c, "sol": 0.0 if why else (1.0 if c.y == 0 and _terrain(g, c) == "" else valeur(g, c, b, false) / float(PLEIN))}

func _candidats(k: int, l: Vector3) -> Array[Vector4i]:
	var r: Array[Vector4i] = []
	var i0 := roundi(l.x / 3.0); var k0 := roundi(l.z / 3.0); var e0 := roundi(l.y / ETAGE)
	for e in range(maxi(0, e0 - 1), mini(12, e0 + 1) + 1):
		for i in range(i0 - 1, i0 + 2):
			for j in range(k0 - 1, k0 + 2):
				match k:
					1: r.append(Vector4i(i * 2 + 1, e, j * 2, 1)); r.append(Vector4i(i * 2, e, j * 2 + 1, 1))
					2: r.append(Vector4i(i * 2 + 1, e, j * 2 + 1, 2)); if j == k0 - 1: r.append(Vector4i(i * 2 + 1, e, j * 2 - 1, 2))
					10: if e > 0: r.append(Vector4i(i * 2, e, j * 2, 10))
					_: r.append(Vector4i(i * 2, e, j * 2, k))
	return r

## Distance entre le point vise et la boite de la piece, departagee par l'ancre.
func _distance(c: Vector4i, l: Vector3) -> float:
	var a := Vector3(c.x * DEMI, c.y * ETAGE, c.z * DEMI); var h := Vector3(1.5, 0.1, 1.5); var m := a
	if c.w == 0: m.y -= 0.1; a.y -= 0.2
	elif c.w == 1: h = Vector3(0.13, 1.5, 1.5) if absi(c.x) % 2 == 1 else Vector3(1.5, 1.5, 0.13); m.y += 1.5
	elif c.w == 2: h = Vector3(0.2, 1.5, 0.2); m.y += 1.5
	elif c.w == 3: h.y = 1.5; m.y += 1.5
	else: h.y = 0.5; m.y += 0.5
	var q := ((l - m).abs() - h).max(Vector3.ZERO)
	return q.length() + 0.1 * l.distance_to(a)

func _valide(b: String, g: Dictionary, gid: int, c: Vector4i) -> String:
	var why := regle(b, g, c)
	if why: return why
	return _encombre(b, pos_de(g, c), rot_de(g, c, g.yaw, b), gid)
## Regles de la grille seule (sans regarder les obstacles autour).
func regle(b: String, g: Dictionary, c: Vector4i) -> String:
	var cells: Dictionary = g.cells
	if cells.has(c): return "Emplacement déjà occupé"
	if c.w == 0 and cells.has(Vector4i(c.x, c.y - 1, c.z, 3)): return "L'escalier débouche ici"
	if c.w == 3 and cells.has(Vector4i(c.x, c.y + 1, c.z, 0)): return "Un sol bloque le haut de l'escalier"
	if c.w >= 10 and cells.has(Vector4i(c.x, c.y, c.z, 3)): return "Un escalier occupe la place"
	if s.def(b).get("chaine", false) and not _sol_au_bord(cells, c): return "Pas de sol ici"
	if c.y == 0 and c.w <= 3:
		var why := _terrain(g, c)
		if why == "": return ""
		if valeur(g, c, b, false) <= 0: return why
	return "" if valeur(g, c, b, false) > 0 else "Pas assez de support"

func _sol_au_bord(cells: Dictionary, c: Vector4i) -> bool:
	if absi(c.x) % 2 == 1: return cells.has(Vector4i(c.x - 1, c.y, c.z, 0)) or cells.has(Vector4i(c.x + 1, c.y, c.z, 0))
	return cells.has(Vector4i(c.x, c.y, c.z - 1, 0)) or cells.has(Vector4i(c.x, c.y, c.z + 1, 0))

## Le terrain porte-t-il la piece de rez-de-chaussee ?
func _terrain(g: Dictionary, c: Vector4i) -> String:
	var t := repere(g); var mn := 1e9; var mx := -1e9; var o := Vector3(c.x * DEMI, 0, c.z * DEMI)
	var e: float = 0.1 if c.w == 2 or (c.w == 1 and absi(c.x) % 2 == 1) else 1.4
	var f: float = 0.1 if c.w == 2 or (c.w == 1 and absi(c.x) % 2 == 0) else 1.4
	for i in [-1, 0, 1]: for j in [-1, 0, 1]:
		var p := t * (o + Vector3(i * e, 0, j * f)); var h: float = s.h(p.x, p.z)
		mn = minf(mn, h); mx = maxf(mx, h)
	if mx > g.o.y + 0.45: return "Le terrain est trop haut ici"
	if mn < g.o.y - 1.9: return "Le terrain est trop bas ici"
	if mn < -1.2: return "L'eau est trop profonde"
	return ""

# ------------------------------------------------------------------ solidite
func perte(b: String, w: int) -> int: return (PERTE_TOIT if w >= 10 else PERTE).get(_mat(b), 4)
## Solidite qu'aurait la piece b dans cette case : 12 au sol, transmise vers le haut, baisse a chaque plancher en porte-a-faux selon le materiau. 0 = s'ecroule.
func valeur(g: Dictionary, c: Vector4i, b: String, avec_sol := true) -> int:
	if avec_sol and c.y == 0 and g.ancre.has(c): return PLEIN
	var v := 0; var st: Dictionary = g.porte
	match c.w:
		1:
			v = st.get(Vector4i(c.x, c.y - 1, c.z, 1), 0)
			if absi(c.x) % 2 == 1: v = maxi(v, maxi(st.get(Vector4i(c.x - 1, c.y, c.z, 0), 0), st.get(Vector4i(c.x + 1, c.y, c.z, 0), 0)))
			else: v = maxi(v, maxi(st.get(Vector4i(c.x, c.y, c.z - 1, 0), 0), st.get(Vector4i(c.x, c.y, c.z + 1, 0), 0)))
		2:
			v = st.get(Vector4i(c.x, c.y - 1, c.z, 2), 0)
			for n in COINS: v = maxi(v, st.get(Vector4i(c.x + n.x, c.y, c.z + n.y, 0), 0))
		3: v = st.get(Vector4i(c.x, c.y, c.z, 0), 0)
		_:
			if c.w >= 10: v = st.get(Vector4i(c.x, c.y, c.z, 0), 0)
			var p := perte(b, c.w)
			for n in VOISINS:
				v = maxi(v, st.get(Vector4i(c.x + n.x, c.y - 1, c.z + n.y, 1), 0))
				v = maxi(v, st.get(Vector4i(c.x + n.x * 2, c.y, c.z + n.y * 2, c.w), 0) - p)
			for n in COINS: v = maxi(v, st.get(Vector4i(c.x + n.x, c.y - 1, c.z + n.y, 2), 0))
	return v
## Cases que la piece en c peut porter.
static func _portes(c: Vector4i) -> Array[Vector4i]:
	var r: Array[Vector4i] = []; var x := c.x; var y := c.y; var z := c.z
	match c.w:
		0:
			for n in VOISINS: r.append(Vector4i(x + n.x, y, z + n.y, 1)); r.append(Vector4i(x + n.x * 2, y, z + n.y * 2, 0))
			for n in COINS: r.append(Vector4i(x + n.x, y, z + n.y, 2))
			r.append(Vector4i(x, y, z, 3)); r.append(Vector4i(x, y, z, 10))
		1:
			r.append(Vector4i(x, y + 1, z, 1))
			for k in [-1, 1]: for w in [0, 10]: r.append(Vector4i(x + k, y + 1, z, w) if absi(x) % 2 == 1 else Vector4i(x, y + 1, z + k, w))
		2:
			r.append(Vector4i(x, y + 1, z, 2))
			for n in COINS: r.append(Vector4i(x + n.x, y + 1, z + n.y, 0)); r.append(Vector4i(x + n.x, y + 1, z + n.y, 10))
		10: for n in VOISINS: r.append(Vector4i(x + n.x * 2, y, z + n.y * 2, 10))
	return r
## Recalcule la solidite de toute la grille, du plus solide au plus fragile ; renvoie les cases qui ne tiennent plus.
func stabilise(g: Dictionary) -> Array:
	g.stab = {}; g.porte = {}
	var seaux: Array = []
	for i in PLEIN + 1: seaux.append([])
	for c in g.ancre: if g.cells.has(c): seaux[PLEIN].append(c)
	for v in range(PLEIN, 0, -1):
		var l: Array = seaux[v]; var i := 0
		while i < l.size():
			var c: Vector4i = l[i]; i += 1
			if g.stab.has(c): continue
			g.stab[c] = v
			if s.def(_type(g.cells[c])).get("bas", false): continue
			g.porte[c] = v
			for e in _portes(c):
				if not g.cells.has(e) or g.stab.has(e): continue
				var q := v - (perte(_type(g.cells[e]), e.w) if e.w == c.w and e.y == c.y else 0)
				if q > 0: seaux[q].append(e)
	return g.cells.keys().filter(func(c): return not g.stab.has(c))
## Solidite 0..1 d'une construction posee.
func solidite(id: int) -> float:
	var st: Dictionary = s.structures.get(id, {})
	if st.is_empty(): return 0.0
	if st.g: return s.grids[st.g].stab.get(st.c, 0) / float(PLEIN)
	var sur: int = st.data.get("sur", 0)
	return solidite(sur) if sur else 1.0

# ------------------------------------------------------------------ poses
func _nouvelle(b: String, k: int, pos: Vector3, rot: float) -> Dictionary:
	var r := {"pos": pos, "rot": rot, "ok": false, "why": "", "g": -1, "c": Vector4i(0, 0, 0, k), "sol": 1.0}
	var bs := Basis(Vector3.UP, rot); var mn := 1e9; var mx := -1e9; var ex := 0.15 if k == 2 else 1.4; var ez := 0.1 if k in [1, 2] else 1.4
	for i in [-1, 0, 1]: for j in [-1, 0, 1]:
		var p := pos + bs * Vector3(i * ex, 0, j * ez); var h: float = s.h(p.x, p.z)
		mn = minf(mn, h); mx = maxf(mx, h)
	var top := maxf(mx + (0.16 if k in [0, 3] else 0.02), 0.35)
	r.pos.y = top - (0.2 if k == 0 else 0.0)
	r.o = Vector3(pos.x, top, pos.z)
	if k == 1: r.c = Vector4i(0, 0, 1, 1); r.o -= bs * Vector3(0, 0, DEMI)
	elif k == 2: r.c = Vector4i(1, 0, 1, 2); r.o -= bs * Vector3(DEMI, 0, DEMI)
	if mn < -1.2: r.why = "L'eau est trop profonde"
	elif mx - mn > 1.6: r.why = "Terrain trop en pente"
	elif absf(pos.y - mx) > 3.0 and pos.y > mx: r.why = "Vise le sol ou une construction"
	else: r.why = _encombre(b, r.pos, rot)
	r.ok = r.why == ""
	return r

func _radeau(b: String, pos: Vector3, rot: float) -> Dictionary:
	var r := {"pos": Vector3(pos.x, s.niveau_mer() - 0.12, pos.z), "rot": rot, "ok": false, "why": "", "g": 0, "c": Vector4i.ZERO, "sol": 1.0}
	for v in [Vector2.ZERO, Vector2(1.2, 0), Vector2(-1.2, 0), Vector2(0, 1.7), Vector2(0, -1.7)]:
		var p: Vector2 = v.rotated(-rot)
		if s.h(pos.x + p.x, pos.z + p.y) > -0.45: r.why = "Le radeau se pose sur l'eau"
	if r.why == "": r.why = _encombre(b, r.pos, rot)
	r.ok = r.why == ""
	return r

func _libre(b: String, pos: Vector3, rot: float, aimant := true) -> Dictionary:
	var d: Dictionary = s.def(b); var sz := Vector3(d.size[0], d.size[1], d.size[2])
	var r := {"pos": pos, "rot": rot, "ok": false, "why": "", "g": 0, "c": Vector4i.ZERO, "sol": 1.0}
	# pose sur un plancher vise ?
	var top := -1e9; var hx := sz.x * 0.5; var hz := sz.z * 0.5; var on := 0
	for id in s.near(pos, 3.0):
		var st: Dictionary = s.structures[id]
		if st.g == 0 or st.c.w != 0 or id == ignore: continue
		var l: Vector3 = Basis(Vector3.UP, -st.rot) * (pos - st.pos)
		if absf(l.x) <= 1.52 and absf(l.z) <= 1.52 and l.y > -0.6 and l.y < 1.4 and st.pos.y + 0.2 > top: top = st.pos.y + 0.2; on = id
	if on:
		r.sol = solidite(on); r.pos.y = top
		if aimant: _cale(r, on, hx, hz)
		var bs := Basis(Vector3.UP, r.rot); var p0: Vector3 = r.pos
		for i in [-1, 1]: for j in [-1, 1]: # les quatre coins doivent reposer sur un plancher
			var p := p0 + bs * Vector3(i * hx * 0.7, 0, j * hz * 0.7); var q: int = s.plancher(Vector3(p.x, top, p.z))
			if q == 0 or q == ignore: r.why = "Ça dépasse du plancher"
			elif s.def(s.structures[q].b).get("door", false) and not d.get("plat", false): r.why = "Ça bloquerait la trappe"
		if b == "serre" or d.get("well", false): r.why = "À poser directement sur la terre"
	else:
		var bs := Basis(Vector3.UP, rot); var mn := 1e9; var mx := -1e9; var c0: float = s.h(pos.x, pos.z)
		for i in [-1, 0, 1]: for j in [-1, 0, 1]:
			var p := pos + bs * Vector3(i * hx, 0, j * hz); var h: float = s.h(p.x, p.z)
			mn = minf(mn, h); mx = maxf(mx, h)
		r.pos.y = c0
		if mn < -0.15: r.why = "Impossible dans l'eau"
		elif mx - mn > maxf(0.55, 0.32 * maxf(sz.x, sz.z)): r.why = "Terrain trop en pente"
		elif pos.y > mx + 1.6: r.why = "Rien pour soutenir ça ici"
		r.pente = mx - mn
	if r.why == "": r.why = _encombre(b, r.pos, r.rot)
	r.ok = r.why == ""
	return r
## Aligne un meuble sur le batiment : quart de case, et dos ou cote contre le mur tout proche.
func _cale(r: Dictionary, on: int, hx: float, hz: float) -> void:
	var st: Dictionary = s.structures[on]; var g := grille(st.g); var t := repere(g); var l := t.affine_inverse() * (r.pos as Vector3)
	var a := roundf((r.rot - g.yaw) / (PI / 12)) * PI / 12; r.rot = g.yaw + a
	var droit := absf(sin(a * 2.0)) < 0.01; var ax := hx; var az := hz
	if absf(cos(a)) < 0.1: ax = hz; az = hx
	var o := Vector2(st.c.x * DEMI, st.c.z * DEMI); var v := Vector2(l.x, l.z)
	var x := Vector2(snappedf(v.x - o.x, 0.25), snappedf(v.y - o.y, 0.25)) + o
	if droit:
		for n in VOISINS:
			var m := Vector4i(st.c.x + n.x, st.c.y, st.c.z + n.y, 1)
			if not g.cells.has(m): continue
			var ep: float = s.def(_type(g.cells[m])).size[2] * 0.5 + 0.01
			if n.x: var f: float = o.x + n.x * (1.5 - ep - ax); if absf(v.x - f) < 0.35 or (v.x - f) * n.x > 0: x.x = f
			if n.y: var f: float = o.y + n.y * (1.5 - ep - az); if absf(v.y - f) < 0.35 or (v.y - f) * n.y > 0: x.y = f
	r.pos = t * Vector3(x.x, l.y, x.y)

## Cloture, portillon, palissade : bout a bout, par crans de 15 degres. exact : on garde la position donnee.
func _chaine(b: String, pos: Vector3, rot: float, exact := false) -> Dictionary:
	var r := {"pos": pos, "rot": rot, "ok": false, "why": "", "g": 0, "c": Vector4i.ZERO, "sol": 1.0}
	var bd := 3.2; var bout := Vector3.ZERO; var yaw0 := 0.0; var sens := 1.0
	if not exact:
		for id in s.near(pos, 5.0):
			var st: Dictionary = s.structures[id]
			if st.g != 0 or id == ignore or not s.def(st.b).get("chaine", false): continue
			for k in [-1.0, 1.0]:
				var e: Vector3 = st.pos + Basis(Vector3.UP, st.rot).x * DEMI * k
				var d := Vector2(e.x - pos.x, e.z - pos.z).length()
				if d < bd and not _bout_pris(e, id): bd = d; bout = e; yaw0 = st.rot; sens = k
		if bd < 3.2:
			var v := Vector2(pos.x - bout.x, pos.z - bout.z); var y := yaw0 + (PI if sens < 0 else 0.0)
			if v.length() > 0.4: y = yaw0 + roundf((atan2(-v.y, v.x) - yaw0) / (PI / 12)) * PI / 12
			r.pos = bout + Basis(Vector3.UP, y).x * DEMI
			r.rot = wrapf(y + (PI if cos(y - rot) < -0.001 else 0.0), -PI, PI) # la molette choisit la face avant
	var ax := Basis(Vector3.UP, r.rot).x * 1.4; var p: Vector3 = r.pos
	var a: float = s.h(p.x - ax.x, p.z - ax.z); var c: float = s.h(p.x + ax.x, p.z + ax.z); var m: float = s.h(p.x, p.z)
	r.pos.y = (minf(a, c) + m) * 0.5
	if minf(a, minf(c, m)) < -0.4: r.why = "Impossible dans l'eau"
	elif absf(a - c) > 1.5: r.why = "Terrain trop en pente"
	else: r.why = _encombre(b, r.pos, r.rot)
	r.ok = r.why == ""
	return r
func _bout_pris(e: Vector3, sauf: int) -> bool: ## un autre troncon part deja de ce bout
	for id in s.near(e, 2.0):
		var st: Dictionary = s.structures[id]
		if id == sauf or id == ignore or st.g != 0 or not s.def(st.b).get("chaine", false): continue
		for k in [-1.0, 1.0]:
			var q: Vector3 = st.pos + Basis(Vector3.UP, st.rot).x * DEMI * k
			if Vector2(q.x - e.x, q.z - e.z).length() < 0.25: return true
	return false

# ------------------------------------------------------------------ pieces accrochees
func _local(st: Dictionary, p: Vector3) -> Vector3: return Basis(Vector3.UP, -st.rot) * (p - st.pos)
func _accroche(id: int, x: Vector3, rot: float, b: String, why := "") -> Dictionary: ## x : position locale
	var st: Dictionary = s.structures[id]; var r := {"pos": st.pos + Basis(Vector3.UP, st.rot) * x, "rot": wrapf(rot, -PI, PI), "ok": false, "why": why, "g": 0, "c": Vector4i.ZERO, "sur": id, "sol": solidite(id)}
	if why == "": r.why = _encombre(b, r.pos, r.rot, 0, id)
	r.ok = r.why == ""
	return r
func mur_porteur(st: Dictionary) -> bool: ## peut-on y accrocher quelque chose ?
	var d: Dictionary = s.def(st.b)
	return d.snap == "wall" and not d.get("bas", false)
func _mural(b: String, pos: Vector3, rot: float, sur: int, aimant: bool) -> Dictionary:
	var d: Dictionary = s.def(b); var z := Vector3(d.size[0], d.size[1], d.size[2]); var best := 0; var bd := 0.6
	if sur: best = sur if mur_porteur(s.structures[sur]) else 0
	else:
		for id in s.near(pos, 3.0):
			var st: Dictionary = s.structures[id]
			if id == ignore or not mur_porteur(st): continue
			var f: Array = s.def(st.b).size; var l := _local(st, pos); var e: float = (l.abs() - Vector3(1.5, 99, f[2] * 0.5)).max(Vector3.ZERO).length() + maxf(0.0, maxf(-l.y, l.y - f[1]))
			if e < bd: bd = e; best = id
	if best == 0: return _non(pos, rot, "À accrocher sur un mur")
	var m: Dictionary = s.structures[best]; var h: Array = s.def(m.b).size; var l := _local(m, pos); var sg := -1.0 if l.z < 0 else 1.0
	var y := l.y if sur else l.y - z.y * 0.5; var pas := 0.25 if aimant else 0.05
	if not sur: l.x = snappedf(l.x, pas); y = snappedf(y, pas)
	l.x = clampf(l.x, -1.3 + z.x * 0.5, 1.3 - z.x * 0.5) if z.x < 2.6 else 0.0; y = clampf(y, 0.05, maxf(0.05, minf(h[1], 3.0) - z.y - 0.05))
	var why := ""; var o: Rect2 = s.fab.trou(m.b) # x, y, largeur, hauteur de l'ouverture
	if o.size.x > 0 and Rect2(l.x - z.x * 0.5, y, z.x, z.y).intersects(o.grow(-0.02)): why = "Il y a une ouverture ici"
	return _accroche(best, Vector3(l.x, y, sg * (h[2] * 0.5 + z.z * 0.5)), m.rot + (PI if sg > 0 else 0.0), b, why)
func _plafond(b: String, pos: Vector3, rot: float, sur: int, aimant: bool) -> Dictionary:
	var d: Dictionary = s.def(b); var z := Vector3(d.size[0], d.size[1], d.size[2]); var best := 0; var bd := 0.9
	if sur: best = sur
	else:
		for id in s.near(pos, 2.4):
			var st: Dictionary = s.structures[id]
			if id == ignore or st.g == 0 or st.c.y == 0 or not (st.c.w == 0 or st.c.w >= 10): continue
			var l := _local(st, pos)
			if absf(l.x) > 1.52 or absf(l.z) > 1.52: continue
			var e := absf(l.y - s.fab.dessous(st, l.z))
			if e < bd: bd = e; best = id
	if best == 0: return _non(pos, rot, "À accrocher sous un plafond ou un toit")
	var m: Dictionary = s.structures[best]
	if m.g == 0 or m.c.y == 0 or not (m.c.w == 0 or m.c.w >= 10): return _non(pos, rot, "À accrocher sous un plafond ou un toit")
	if s.def(m.b).get("door", false): return _non(pos, rot, "Ça bloquerait la trappe")
	var l := _local(m, pos)
	if not sur: var pas := 0.5 if aimant else 0.1; l.x = snappedf(l.x, pas); l.z = snappedf(l.z, pas)
	l.x = clampf(l.x, -1.4 + z.x * 0.5, 1.4 - z.x * 0.5); l.z = clampf(l.z, -1.4 + z.z * 0.5, 1.4 - z.z * 0.5)
	return _accroche(best, Vector3(l.x, minf(s.fab.dessous(m, l.z - z.x * 0.1), s.fab.dessous(m, l.z + z.x * 0.1)) - z.y, l.z), rot, b)
## Echelle : contre un mur, le bord d'un plancher d'etage, ou dans l'ouverture d'une trappe. Son dos (+Z) touche le support.
func _echelle(b: String, pos: Vector3, rot: float, sur: int) -> Dictionary:
	var e: float = s.def(b).size[2] * 0.5; var best := {}; var bd := 1.7
	for id in ([sur] if sur else s.near(pos, 4.0)):
		var st: Dictionary = s.structures[id]
		if id == ignore: continue
		var l := _local(st, pos); var lx := l.x if sur else snappedf(l.x, 0.5); var cl := [] # [position locale, angle, penalite]
		if mur_porteur(st):
			var f: float = s.def(st.b).size[2] * 0.5; var sg := -1.0 if l.z < 0 else 1.0; var o: Rect2 = s.fab.trou(st.b); var x := clampf(lx, -1.1, 1.1)
			if o.size.x > 0 and o.position.y < 0.3: # porte ou arche : a cote de l'ouverture
				var bord: float = o.end.x + 0.42 if x >= 0 else o.position.x - 0.42
				if absf(bord) > 1.1: continue
				x = bord
			cl.append([Vector3(x, 0, sg * (f + e)), 0.0 if sg < 0 else PI, 0.0])
		elif st.g and st.c.w == 0 and st.c.y > 0:
			if s.def(st.b).get("door", false):
				for k in 4: var a := k * PI / 2; cl.append([Basis(Vector3.UP, a) * Vector3(0, -2.8, 0.6 - e), a, 0.3 - 0.25 * cos(st.rot + a - rot) if not sur else 0.0])
			else:
				var g := grille(st.g)
				for k in 4:
					var a := k * PI / 2; var n := Basis(Vector3.UP, a) * Vector3(0, 0, -1); var v := Basis(Vector3.UP, st.rot - g.yaw) * n; var i := Vector2i(roundi(v.x), roundi(v.z))
					if g.cells.has(Vector4i(st.c.x + i.x * 2, st.c.y, st.c.z + i.y * 2, 0)) or g.cells.has(Vector4i(st.c.x + i.x, st.c.y - 1, st.c.z + i.y, 1)): continue
					var w := Basis(Vector3.UP, -a) * l; cl.append([Basis(Vector3.UP, a) * Vector3(clampf(w.x if sur else snappedf(w.x, 0.5), -1.1, 1.1), -2.8, -1.5 - e), a, 0.1])
		for c in cl:
			var w: Vector3 = l - c[0]; var dd: float = Vector2(w.x, w.z).length() + maxf(0.0, maxf(-w.y - 0.3, w.y - 3.4)) + c[2]
			if dd < bd: bd = dd; best = {"id": id, "x": c[0], "a": st.rot + c[1]}
	if best.is_empty(): return _non(pos, rot, "À poser contre un mur, un plancher d'étage ou sous une trappe")
	var r := _accroche(best.id, best.x, best.a, b)
	if r.ok and s.h(r.pos.x, r.pos.z) > r.pos.y + 0.8: r.ok = false; r.why = "Le terrain est trop haut ici"
	return r

# ------------------------------------------------------------------ obstacles
## Boite au sol : [centre, axe x, demi x, demi z, bas, haut]
func boite(b: String, p: Vector3, rot: float) -> Array:
	var d: Dictionary = s.def(b); var hx: float = d.size[0] * 0.5; var hz: float = d.size[2] * 0.5
	if d.snap == "wall": hx -= 0.2
	return [Vector2(p.x, p.z), Vector2(cos(rot), -sin(rot)), maxf(0.02, hx - EPS), maxf(0.02, hz - EPS), p.y + minf(EPS, d.size[1] * 0.4), p.y + d.size[1] - minf(EPS, d.size[1] * 0.4)]

static func croise(a: Array, b: Array) -> bool:
	if a[5] <= b[4] or b[5] <= a[4]: return false
	var d: Vector2 = b[0] - a[0]
	var ax := [a[1], a[1].orthogonal(), b[1], b[1].orthogonal()]
	for v: Vector2 in ax:
		var ra: float = absf(v.dot(ax[0])) * a[2] + absf(v.dot(ax[1])) * a[3]
		var rb: float = absf(v.dot(ax[2])) * b[2] + absf(v.dot(ax[3])) * b[3]
		if absf(d.dot(v)) >= ra + rb: return false
	return true

## Chevauchements : constructions, joueurs, arbres et rochers, cultures. "" si libre. gid : la grille de la piece ; sur : son support.
func _encombre(b: String, p: Vector3, rot: float, gid := 0, sur := 0) -> String:
	var bo := boite(b, p, rot); var k := couche(b); var ch: bool = s.def(b).get("chaine", false); var plat: bool = s.def(b).get("plat", false)
	for id in s.near(p, 5.5 if b != "serre" else 7.5):
		if id == ignore or id == sur: continue
		var st: Dictionary = s.structures[id]; var e: Dictionary = s.def(st.b)
		if st.g != 0:
			if st.g == gid: continue
			if k < 0 and st.c.w >= 10: continue
		elif e.snap == "echelle" and gid != 0 and s.structures.get(st.data.get("sur", 0), {}).get("g", 0) == gid and k != 1: continue
		elif plat != e.get("plat", false): continue # un tapis passe sous les meubles
		if ch and st.g == 0 and e.get("chaine", false) and p.distance_to(st.pos) > 0.9: continue
		if st.b == "serre" and k < 0 and b != "serre" and s.dans_serre(p, id): continue
		if croise(bo, boite(st.b, st.pos, st.rot)):
			return "Ça chevauche : %s" % e.n.to_lower()
	if k != 0 and k < 10 and not plat and not s.def(b).snap in ["mural", "plafond", "echelle"]:
		var inv := Basis(Vector3.UP, -rot)
		for q in s.positions():
			var l: Vector3 = inv * (q - p)
			if absf(l.x) < bo[2] + 0.3 and absf(l.z) < bo[3] + 0.3 and l.y < bo[5] - p.y and l.y > -1.7: return "Quelqu'un est dans le passage"
	if not s.def(b).snap in ["mural", "plafond"] and s.arbre_dans(p, rot, s.def(b).size): return "Un arbre ou un rocher gêne"
	if b != "serre" and p.y - s.h(p.x, p.z) < 0.7 and s.ferme.occupe(bo): return "Des cultures poussent ici"
	return ""
