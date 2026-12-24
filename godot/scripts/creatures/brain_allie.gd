class_name BrainAllie extends BrainLand
## Compagnon : betes terrestres (docs/APPRIVOISEMENT.md). Suit en formation, contourne murs, arbres et falaises, passe les portes ouvertes ;
## se bat avec toutes les attaques de son espece ; porte son cavalier et frappe a son ordre. Les ordres et le choix de l'ennemi sont dans Allie.
var fiche := {}; var al: Allie
var larg := .4 ## demi-largeur du corps : ce qu'une porte doit laisser passer
var _voie: Array[Vector3] = []; var _vt := 0.0; var _ferme := 0.0 ## chemin en cours ; instant du prochain calcul ; jusque-la, aucune issue vers l'ennemi
var _touches := {}; var _porte := false ## betes deja bousculees par cette charge ; un cavalier est en selle
static var _grille := AStarGrid2D.new()
func init() -> void:
	super.init(); hide = ""; mode = Mode.REPOS; al = Allie.new(self, fiche); special = 1.0
	var b: Node3D = c.parts.get("body")
	if b is MeshInstance3D: larg = clampf((c._to_self(b) * (b as MeshInstance3D).mesh.get_aabb()).size.x * .5, .12, 2.2)
func reach() -> float: return maxf(super(), c.radius + .7)
func dmg() -> float: return Game.dressage.degats(fiche)
func heard(_p: Vector3, _k: float) -> void: pass
func damaged(_peer: int, _from: Vector3, _part: float) -> void: pass
func effraye(_p: Vector3, _t: float) -> void: pass
func trap(_t: float) -> void: pass
func bitten(_by: Creature) -> void: if al.proie == null: al.presse()
# ------------------------------------------------------------------ reflexion
func think(dt: float) -> float:
	mode_t -= dt; special -= dt; special_g -= dt; boost = 0.0; shore = false
	var quoi := al.pense(dt)
	if quoi == "terre": _calme(); act = ""; want_spd = 0.0; return .3
	if quoi == "monte":
		if act == "": _calme()
		return .2
	_separate()
	if quoi == "combat": return _combat(dt)
	_calme()
	if act != "": return .12 # finit son geste
	if al.allure <= 0.0: return _repos()
	mode = Mode.ERRANCE; mode_t = 5.0; c.look_at_peer = 0
	_marche(_route(al.but), al.allure); return .12 if quoi == "suivre" and spd > 2.0 else .2
func _calme() -> void: ## plus d'ennemi
	if target == 0: return
	if held != 0: held = 0; act = ""
	var p := prey(); if p and p.held == c.id: p.held = 0
	set_mode(Mode.REPOS, 2.0); target = 0; engaged = false; duel = 0.0; c.look_at_peer = 0; _voie.clear()
func _repos() -> float:
	want_spd = 0.0; _voie.clear()
	if mode != Mode.REPOS: mode = Mode.REPOS; mode_t = randf_range(2, 6); want_yaw = c.yaw
	if al.dodo: c.look_at_peer = 0; return .5
	if mode_t <= 0.0: # regarde son maitre, ou se tourne un peu
		mode_t = randf_range(3, 9); var ma := al.maitre()
		c.look_at_peer = ma.peer if ma and randf() < .5 and ma.pos.distance_to(c.pos) < 14.0 else 0
		if randf() < .4: want_yaw = c.yaw + randf_range(-.9, .9)
	return .3
func _marche(to: Vector3, v: float) -> void:
	_go(to, v)
	if want_spd > 0.0: want_spd = v
# ------------------------------------------------------------------ chemin
## Le prochain point a viser : droit au but si la voie est libre, sinon sur les pas du maitre, sinon par un chemin calcule autour des obstacles.
func _route(to: Vector3) -> Vector3:
	if _libre(c.pos, to): _voie.clear(); return to
	while _voie and (flat(_voie[0] - c.pos).length() < .7 + c.radius * .3 or (_voie.size() > 1 and _libre(c.pos, _voie[1]))): _voie.remove_at(0)
	var tient := _voie.size() > 0 and flat(_voie[-1] - to).length() < 5.0
	if m.clock < _vt and (tient or _voie.is_empty()): return _voie[0] if _voie else to
	if tient and al.bloque < 1.5 and _libre(c.pos, _voie[0]): _vt = m.clock + 1.0; return _voie[0] # le chemin vaut toujours
	if m.clock < m.sentier_t: return _voie[0] if _voie else to # un calcul a la fois
	_vt = m.clock + randf_range(1.2, 1.8); _voie.clear(); var ma := al.maitre()
	if ma and fiche.ordre == "suivre" and al.proie == null and not al.danger:
		var pi: Array = al.escorte(ma).piste
		for i in range(pi.size() - 1, -1, -2):
			if flat(pi[i] - c.pos).length() > 30.0 or not _libre(c.pos, pi[i]): continue
			for j in range(i, mini(i + 24, pi.size())):
				if j > i and m.near_builds(pi[j], 2.0) and not _libre(pi[j - 1], pi[j]): break # il est passe par une porte trop etroite pour elle
				_voie.append(pi[j])
			if _voie.size() > 2 or i == pi.size() - 1: return _voie[0]
			_voie.clear(); break
	m.sentier_t = m.clock + .1; _voie = _sentier(to)
	if m.has_builds and flat(to - c.pos).length() < 26.0 and (_voie.is_empty() or flat(_voie[-1] - to).length() > 2.5 or m.wall(_voie[-1], to)):
		_ferme = m.clock + 4.0
		if ma and al.proie == null and m.wall(c.pos, ma.pos): al.impasse = m.clock + 6.0
	return _voie[0] if _voie else to
func _libre(a: Vector3, b: Vector3) -> bool: ## ni eau, ni falaise, ni mur sur la ligne droite
	var v := flat(b - a); var l := v.length()
	if l < .4: return true
	v /= l; l = minf(l, 34.0); var n := ceili(l / 1.4); var y := m.h(a.x, a.z); var pas := l / n
	for i in range(1, n + 1):
		var q := a + v * pas * i; var g := m.h(q.x, q.z)
		if (not swims and g < -wade and g < y) or g - y > pas * 1.15 + .3 or y - g > pas * 1.8 + .5: return false
		y = g
	if not m.has_builds: return true
	b = a + v * l; var o := Vector3(-v.z, 0, v.x) * minf(larg * .8, .9)
	return not (m.wall(a, b) or m.wall(a + o, b + o) or m.wall(a - o, b - o))
## Chemin sur une grille de 50 cm : relief, arbres et constructions. S'arrete au plus pres du but s'il est hors d'atteinte.
func _sentier(to: Vector3) -> Array[Vector3]:
	const P := .5
	var out: Array[Vector3] = []; var v := flat(to - c.pos); var l := v.length()
	if l > 26.0: to = c.pos + v / l * 26.0; l = 26.0
	var mid := (c.pos + to) * .5; var half := int(clampf(l * .5 + 8.0, 9.0, 20.0)); var i0 := floori(mid.x) - half; var j0 := floori(mid.z) - half; var n := half * 2
	var g := _grille; g.region = Rect2i(0, 0, n * 2, n * 2); g.cell_size = Vector2(P, P); g.offset = Vector2(i0 + P * .5, j0 + P * .5); g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	g.update(); g.fill_solid_region(g.region, false)
	for j in n:
		var a := m._node(i0, j0 + j)
		for i in n:
			var b := m._node(i0 + i + 1, j0 + j); var d2 := m._node(i0 + i, j0 + j + 1)
			if (not swims and a < -wade) or absf(b - a) > 1.35 or absf(d2 - a) > 1.35: g.fill_solid_region(Rect2i(i * 2, j * 2, 2, 2), true)
			a = b
	for e: Dictionary in m.trees(mid, half * 1.42): _plein(g, e.pos, Basis(), Vector2.ONE * (float(e.r) + larg * .5 + .1))
	if m.has_builds:
		var s: Node3D = Game.structures
		for id: int in s.near(mid, half * 1.42 + 2.0):
			var st: Dictionary = s.structures[id]; var d2: Dictionary = s.def(st.b)
			if st.pos.y - c.pos.y > 1.6 or st.pos.y + float(d2.size[1]) < c.pos.y + .45 or not d2.snap in ["wall", "pillar", "free"] or d2.get("plat", false): continue
			var bs := Basis(Vector3.UP, st.rot); var z := Vector2(d2.size[0], d2.size[2]) * .5 + Vector2.ONE * clampf(larg, .3, .55); var t: Rect2 = s.fab.trou(st.b) if d2.snap == "wall" else Rect2()
			if t.size.x > larg * 2.0 + .15 and t.position.y < .1 and t.size.y > c.height * .8 and (not d2.get("door", false) or st.data.get("o", false)): # les montants seulement
				var x0: float = -d2.size[0] * .5; var x1 := t.position.x; var x2 := t.end.x; var x3: float = -x0; var m2 := minf(larg, t.size.x * .5 - .3)
				_plein(g, st.pos + bs * Vector3((x0 + x1) * .5, 0, 0), bs, Vector2((x1 - x0) * .5 + m2, z.y)); _plein(g, st.pos + bs * Vector3((x2 + x3) * .5, 0, 0), bs, Vector2((x3 - x2) * .5 + m2, z.y))
			else: _plein(g, st.pos, bs, z)
	var ca := _case(g, c.pos); var cb := _case(g, to); g.set_point_solid(ca, false)
	for q in g.get_point_path(ca, cb, true): out.append(Vector3(q.x, m.h(q.x, q.y), q.y))
	for i in range(out.size() - 2, 0, -1): if i % 2: out.remove_at(i)
	if out.size() > 1: out.remove_at(0)
	return out
static func _case(g: AStarGrid2D, p: Vector3) -> Vector2i: return Vector2i(((Vector2(p.x, p.z) - g.offset) / g.cell_size).round()).clamp(Vector2i.ZERO, g.region.size - Vector2i.ONE)
static func _plein(g: AStarGrid2D, p: Vector3, bs: Basis, z: Vector2) -> void: ## noircit les cases sous un rectangle tourne
	var r := z.length(); var a := _case(g, p - Vector3(r, 0, r)); var b := _case(g, p + Vector3(r, 0, r)); var inv := bs.inverse()
	for j in range(a.y, b.y + 1): for i in range(a.x, b.x + 1):
		var q := inv * (Vector3(g.offset.x + i * g.cell_size.x, 0, g.offset.y + j * g.cell_size.y) - Vector3(p.x, 0, p.z))
		if absf(q.x) < z.x and absf(q.z) < z.y: g.set_point_solid(Vector2i(i, j), true)
# ------------------------------------------------------------------ combat
func _combat(dt: float) -> float:
	var p := al.proie
	if target != p.peer: # nouvel ennemi
		if held != 0: _release(m.cible(held))
		var neuf := target == 0; target = p.peer; mode = Mode.CHASSE; stealthy = false; best_d = INF; no_progress = 0.0; duel = 0.0; lost = 0.0; visible = true; c.look_at_peer = target; _voie.clear()
		flank = [0.0, 1.0, -1.0, 1.8, -1.8, 2.6][m.biters_of(target, self) % 6]
		if neuf and act == "" and tier > 0 and randf() < .45: want_yaw = yaw_of(p.pos - c.pos); begin("cry", 0.0, .45, p.pos, "cry"); return .12
	duel += dt; last_seen = p.pos; last_vel = p.vel
	var dist := ecart(p); engaged = dist < reach() + 2.5; var to := flat(p.pos - c.pos)
	if act != "": return .1
	var mur := m.has_builds and by_wall and m.wall(c.pos, p.pos)
	if dist < best_d - .5 or (dist < reach() + 1.0 and not mur and p.pos.y - c.pos.y < c.height + 1.2): best_d = minf(dist, best_d); no_progress = 0.0
	else: no_progress += dt
	if no_progress > 9.0: al.renonce(12.0); return .1 # hors d'atteinte
	if mur:
		var q := _route(p.pos)
		if m.clock < _ferme: want_spd = 0.0; want_yaw = yaw_of(to); return .2 # aucune issue : elle fait face au mur, prete a mordre
		_marche(q, vmax); return .12
	if _pick_attack(p, dist): return .1
	roar_t -= dt
	if roar_t <= 0.0 and d.get("roar", false) and dist < 16.0 and dist > reach(): roar_t = randf_range(16, 26); want_yaw = yaw_of(to); begin("cry", 0.0, 1.4, p.pos, "roar"); m.shake_at(c.pos, 40.0, .3); return .1
	var u := -to.normalized()
	if passive and cd > .3: # une inoffensive mordille puis recule
		_marche(c.pos + u.rotated(Vector3.UP, .6 * side) * 5.0, vmax); return .15
	if cd > .45 and p.bete and c.height < p.bete.height * .6 and dist < reach() + 1.0: # la petite harcele la grande : elle mord et s'ecarte
		_marche(p.pos + u.rotated(Vector3.UP, .8 * side) * (p.corps + reach() + 2.2), vmax * .85); return .12
	if dist < reach() * .6 + .25 and absf(p.pos.y - c.pos.y) < c.height + 1.0: want_spd = 0.0; want_yaw = yaw_of(to); clear = true; return .1
	var goal := p.pos + p.vel * clampf(dist / maxf(vmax, 1.0) * .6, 0.0, .9)
	if dist > 4.0 and flank != 0.0: goal = p.pos + u.rotated(Vector3.UP, flank * clampf(dist * .06, .2, .7)) * (p.corps + reach() * .5) # chacune arrive par son cote
	if dist > 9.0 and not _libre(c.pos, goal): goal = _route(p.pos)
	_marche(goal, vmax * (1.1 if dist > 14.0 else 1.0)); return .12
# ------------------------------------------------------------------ mouvement
func _sol(x: float, z: float) -> float: ## le plancher ou les marches, s'il y en a sous ses pattes
	var g := super(x, z)
	if not by_wall: return g
	var y := m.dessus(Vector3(x, c.pos.y, z), .6, 1.2); return maxf(g, y)
func update(dt: float) -> void:
	cd -= dt
	if fiche.cav != 0:
		_porte = true
		if act != "": _do_act(dt)
		if Game.players_root.has_method("porte"): Game.players_root.porte(c, fiche.cav)
		return
	if _porte: _porte = false; act_dir = Vector3.ZERO; act = ""; gy = c.pos.y; spd = 0.0; want_spd = 0.0; want_yaw = c.yaw; yr = 0.0; free = INF; air = false; kb = Vector3.ZERO # on vient de descendre
	if fiche.terre > 0.0: act = ""; air = false; want_spd = 0.0; want_yaw = c.yaw; sep = Vector3.ZERO; _move(dt); c.st = Creature.St.DORT; return
	if act != "": _do_act(dt)
	elif target != 0 and engaged and want_spd < .1:
		var p := prey(); if p: want_yaw = yaw_of(p.pos - c.pos)
	_move(dt); al.avance(dt)
	if al.dodo and al.arrive and spd < .05 and act == "": c.st = Creature.St.DORT
# ------------------------------------------------------------------ en selle
## Attaque commandee par le cavalier. dir : ou il regarde. « special » : le coup propre a l'espece (Allie.special_de).
func coup_monte(genre: String, dir: Vector3) -> void:
	if fiche.terre > 0.0 or (act != "" and act != "cry"): return
	var de := clampf(wrapf(yaw_of(dir) - c.yaw, -PI, PI), -1.0, 1.0); var w := clampf(.28 + tier * .045, .28, .5)
	match genre:
		"cri": if al.pret("cri"): act = ""; al.cris()
		"coup":
			if not al.pret("coup"): return
			var a: String = d.get("coup", "bite"); if d.has("coup2") and randf() < .35: a = d.coup2
			act_dir = dir_of(c.yaw + de); _frappe = [.85, reach() + .5, 1.0, 3.0 + tier * 1.6]; begin("monte", w, w + .3, Vector3.ZERO, a)
		"special":
			if not al.pret("special"): return
			act_dir = dir_of(c.yaw + de)
			match Allie.special_de(d):
				"souffle": begin("breath", .7, 2.1, Vector3(breath, 0, 0), "souffle")
				"pietine": begin("stomp", .6, 1.3)
				"queue": begin("tail", .45, 1.0)
				"crache": _devant(17.0); begin("spit", .35, .8, Vector3.ZERO, "crache")
				"saisie": _devant(reach() + .6); begin("grab", .4, 9.0, c.pos, "grab")
				"charge": _touches = {}; begin("ruee", .3, 1.7, Vector3.ZERO, "charge")
				"bond": _frappe = [.9, reach() + 1.8, 1.7, 9.0]; begin("monte", .32, .8, Vector3.ZERO, "leap", 0.0)
				_: _frappe = [.9, reach() + .7, 1.7, 7.0 + tier]; begin("monte", w + .1, w + .5, Vector3.ZERO, d.get("coup", "bite"))
var _frappe := []
func _devant(r: float) -> void: ## la bete visee par le cavalier
	var bd := r; target = 0
	for p in al.devant(act_dir, .6, r): if ecart(p) < bd: bd = ecart(p); target = p.peer
func _do_act(dt: float) -> void:
	match act:
		"monte": # coup simple, la monture restant aux ordres de son cavalier
			act_t += dt
			if act_t >= act_w and not act_hit: act_hit = true; _strike(_frappe[0], _frappe[1], _frappe[2], _frappe[3])
			if act_t >= act_end: _finish()
		"ruee": # au galop, bouscule chaque bete sur son passage
			act_t += dt
			if act_t >= act_w:
				for p in al.devant(act_dir if spd < 1.0 else c.fwd(), 1.1, c.radius + 1.5): if not _touches.has(p.peer): _touches[p.peer] = true; hurt(p, 1.5, 12.0)
			if act_t >= act_end: _finish()
		"grab" when _porte and act_t >= act_w and not act_hit and prey() == null: _finish()
		_: super(dt)
	if act == "" and _porte: target = 0; act_dir = Vector3.ZERO
