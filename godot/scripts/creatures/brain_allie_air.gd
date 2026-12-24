extends CreatureBrain
## Compagnon : volants et oiseaux (docs/APPRIVOISEMENT.md). Escorte son maitre en vol, se pose pres de lui quand il s'arrete, redecolle quand il s'eloigne.
## Les volants piquent sur l'ennemi, au sol comme en l'air. Les oiseaux ne se battent pas : ils se perchent (les plus petits sur l'epaule), voletent et donnent l'alerte.
enum Pas {APPROCHE, PIQUE, REMONTE}
const GUET := 45.0 ## distance a laquelle un oiseau signale un predateur
var fiche := {}; var al: Allie; var faire := "suivre"
var v := Vector3.ZERO; var au_sol := false; var oiseau := false; var perche := false; var pattes := .3 ## pattes : du centre du corps aux pieds
var haut := 0.0 ## hauteur du corps au-dessus de ses appuis : le rig la reprend quand il plie ou ouvre les ailes
var spot := Vector3.INF; var spot_t := 0.0; var cime := 0.0; var cime_t := 0.0; var ang := randf() * TAU; var sens := 1.0; var alt := 7.0; var tour := 8.0
var pas := Pas.APPROCHE; var pas_t := 0.0; var touche := false; var tourne := false; var vain := 0.0
var ronde := true; var ronde_t := 20.0; var bouge := 0.0; var saut := 0.0; var bec := 0.0; var epaule := 0 ## 0 non, sinon -1 gauche, 1 droite
static var _alertes := {} ## joueur -> [instant, {bete : instant}] : une alerte a la fois pour toute la troupe
func init() -> void:
	allie = true; al = Allie.new(self, fiche); oiseau = d.k == "bird"; pattes = c.rig._legh * c.size_
	perche = oiseau and not d.get("echasse", false) and not d.get("mer", false) and c.rig._size * c.size_ < .56
	sens = 1.0 if c.id % 2 == 0 else -1.0; var gros := c.rig._size * c.size_
	alt = 2.6 + gros if oiseau or d.get("ras", false) else 5.0 + gros * 1.1; tour = clampf(2.0 + gros * 2.2, 2.4, 13.0)
	var g := _appui(c.pos); au_sol = c.pos.y < g + .5 + pattes; v = c.fwd() * c.speed
	if au_sol: c.pos.y = g; spot = c.pos; haut = 0.0
	else: haut = pattes
func dmg() -> float: return Game.dressage.degats(fiche)
func _appui(p: Vector3) -> float: return maxf(m.h_exact(p.x, p.z), (-.02 if d.get("mer", false) else .0) - pattes) ## le sol, ou l'eau : le ventre flotte
func _eau(p: Vector3) -> bool: return m.h(p.x, p.z) < -.05
# ------------------------------------------------------------------ reflexion
func think(dt: float) -> float:
	faire = al.pense(dt); target = al.proie.peer if al.proie else 0
	if faire in ["terre", "monte"]: return .3
	if oiseau: _guette()
	spot_t -= dt
	if spot_t <= 0.0 or spot == Vector3.INF: _choisit_place()
	return .15 if target else .25
func _choisit_place() -> void: ## ou se poser : pres du but, sur un sol degage
	spot_t = randf_range(1.0, 1.6); var b: Vector3 = al.but if faire != "rester" else fiche.poste
	if au_sol and spot != Vector3.INF and flat(b - spot).length() < 1.5 + c.radius * .6: return # deja bien
	spot = Vector3.INF
	for i in 9:
		var q := b + (Vector3.ZERO if i == 0 else dir_of(ang + i * 2.4) * (.8 + c.radius * .4) * i)
		if _posable(q): spot = Vector3(q.x, _appui(q), q.z); return
func _posable(q: Vector3) -> bool:
	if _eau(q) and not d.get("mer", false): return false
	var r := maxf(c.radius, .3); var h := m.h(q.x, q.z)
	for i in 4: var a := i * PI * .5; if absf(m.h(q.x + cos(a) * r, q.z + sin(a) * r) - h) > .25 + r * .7: return false
	if m.near_builds(q, 2.0 + r) and faire != "rester": return false
	return c.height < .7 or m.trees(q, r + .5).is_empty()
# ------------------------------------------------------------------ mouvement
func update(dt: float) -> void:
	cd -= dt; pas_t += dt
	if act != "": _coup(dt)
	if fiche.cav != 0:
		if Game.players_root.porte(c, fiche.cav): v = c.fwd() * c.speed; au_sol = c.st == Creature.St.POSE; haut = 0.0 if au_sol else pattes
		return
	if fiche.terre > 0.0: _tombe(dt); return
	var p := prey()
	if p and not oiseau:
		if au_sol: _decolle()
		_combat(p, dt)
	elif faire == "fuite":
		if au_sol: _decolle()
		var q: Vector3 = al.but; q.y = _appui(q) + alt; _vole(q - c.pos, vmax * 1.2, dt)
	else: vain = 0.0; pas = Pas.APPROCHE; _vie(dt)
	al.avance(dt); c.apply_pose()
## Vole vers go (vecteur) a la vitesse sp ; bas : distance mini du corps au sol ; frein 0..1 : se cabre pour se poser.
func _vole(go: Vector3, sp: float, dt: float, elan := 1.6, bas := -1.0, frein := 0.0) -> void:
	if m.has_builds and v.length() > .5 and m.near_builds(c.pos, 9.0): # un mur devant : elle passe par-dessus
		var o := c.pos - Vector3(0, .75, 0)
		if m.wall(o, o + v.normalized() * (c.radius + v.length() * .45)): go = Vector3(-v.x * .15, vmax, -v.z * .15); sp = vmax * .7
	if go.length() > .01: v = v.move_toward(go.normalized() * sp, vmax * elan * dt)
	c.pos += v * dt; haut = lerpf(haut, pattes, minf(dt * 6.0, 1.0))
	var marge := maxf(bas, haut) if bas >= 0.0 else pattes + .15 + absf(sin(c.pitch)) * c.rig._size * c.size_ * .45
	var g := _appui(c.pos) + marge
	if c.pos.y < g: c.pos.y = maxf(move_toward(c.pos.y, g, 7.0 * dt), g - marge + haut) if bas < 0.0 else g; v.y = maxf(v.y, 0.0)
	var y0 := c.yaw; var h := flat(v).length()
	if h > .35: c.yaw = rotate_toward(c.yaw, yaw_of(v), (6.0 if oiseau else clampf(4.4 - tour * .2, 1.8, 3.8)) * dt)
	c.pitch = lerpf(c.pitch, clampf(atan2(v.y, h + 1.2), -1.1, .7) * (1.0 - frein) + .38 * frein, minf(dt * 5.0, 1.0))
	c.roll = lerpf(c.roll, clampf(wrapf(c.yaw - y0, -PI, PI) / maxf(dt, .001) * .42, -.85, .85) * (1.0 - frein), minf(dt * 3.5, 1.0)); c.speed = v.length(); c.st = Creature.St.VOL
func _decolle() -> void: au_sol = false; epaule = 0; bouge = 0.0; v = c.fwd() * maxf(v.length(), 1.0) + Vector3.UP * (2.2 + pattes * 2.0); c.st = Creature.St.VOL
func _tombe(dt: float) -> void: ## a terre : elle tombe, puis reste couchee
	epaule = 0
	if au_sol: _pose_sol(dt, 0.0); c.st = Creature.St.DORT; c.apply_pose(); return
	_vole(Vector3(v.x * .5, -5.0, v.z * .5), 6.0, dt, 1.2, haut)
	if c.pos.y <= _appui(c.pos) + haut + .02: _touche_sol()
	c.apply_pose()
func _touche_sol() -> void: au_sol = true; v = Vector3.ZERO; c.st = Creature.St.POSE; saut = 0.0; bouge = randf_range(4, 10); c.speed = 0.0
func _pose_sol(dt: float, vit: float) -> void: ## appuis au sol, dans la pente
	haut = move_toward(lerpf(haut, 0.0, minf(dt * 6.0, 1.0)), 0.0, dt * .05); var n := c.pos + c.fwd() * vit * dt; n.y = _appui(n) + haut
	if saut > 0.0: saut = maxf(saut - dt, 0.0); n.y += sin(saut / .4 * PI) * .12
	c.pos = n; c.speed = vit; v = c.fwd() * vit; var pente := 0.0
	if c.height > .8 and not _eau(c.pos): var r := c.radius; var f := c.fwd() * r; pente = clampf(atan2(m.h(c.pos.x + f.x, c.pos.z + f.z) - m.h(c.pos.x - f.x, c.pos.z - f.z), 2.0 * r), -.4, .4)
	c.pitch = lerpf(c.pitch, pente, minf(dt * 6.0, 1.0)); c.roll = lerpf(c.roll, 0.0, minf(dt * 6.0, 1.0))
# ------------------------------------------------------------------ vie tranquille
func _vie(dt: float) -> void:
	var o: String = fiche.ordre; var ma := al.maitre() if o == "suivre" else null; var part := false; var ce: Vector3 = al.but
	if ma:
		var e := al.escorte(ma); ce = ma.pos; var l := flat(ma.pos - c.pos).length(); var vm := flat(ma.vel).length()
		var vole: bool = ma.monture != null and ma.pos.y > ma.ground + 3.0
		part = vole or (ma.in_water and not (d.get("mer", false) and vm < .6)) or l > 14.0 + tour or (e.marche and (l > 7.0 + c.radius or vm > 5.5)) or (not au_sol and e.arret < .8 and vm > .8)
		if epaule: part = part or vm > .9 or ma.in_water
		if perche and not part and _se_perche(ma, e, dt): return
		if part and not au_sol: epaule = 0
	else:
		ce = fiche.poste if o != "libre" else al.but; var l := flat(ce - c.pos).length()
		part = l > (9.0 + tour if o != "rester" or not au_sol else 3.0 + c.radius)
		if o == "garder" and not oiseau: # une ronde en l'air, puis elle se repose
			ronde_t -= dt; if ronde_t <= 0.0: ronde_t = randf_range(18, 30); ronde = not ronde
			part = part or ronde
	if spot == Vector3.INF: part = true
	if au_sol:
		if part: _decolle()
		else: _au_sol(ma, dt)
	elif part: _escorte(ce, ma, dt)
	else: _se_pose(dt)
func _escorte(ce: Vector3, ma: CreaturePrey, dt: float) -> void: ## des cercles au-dessus du maitre, qui avancent avec lui
	var vm := flat(ma.vel) if ma else Vector3.ZERO; var r := tour + (int(fiche.cid) % 3) * tour * .22; var o := flat(c.pos - ce); var l := o.length()
	var g := atan2(o.z, o.x) + sens * (.75 if l < r * 1.6 else .2); var q := ce + vm * .8 + Vector3(cos(g), 0, sin(g)) * r
	var base := maxf(m.h(q.x, q.z), 0.0); if ma: base = maxf(base, ma.pos.y)
	if tour > 5.0 and m.clock > cime_t: # les grands passent au-dessus des arbres
		cime_t = m.clock + 1.3; cime = -99.0; for e: Dictionary in m.trees(ce + vm, r): cime = maxf(cime, e.pos.y + e.h)
	base = maxf(base, minf(cime + c.height * .4, base + 14.0) - alt)
	q.y = base + alt + (int(fiche.cid) % 3) * .8 + sin(m.clock * .5 + fiche.cid) * .7; var go := q - c.pos
	go.y = clampf(go.y, -flat(go).length() * .7 - 1.0, flat(go).length() * .9 + 2.0)
	_vole(go, clampf(vm.length() + vmax * .42 + maxf(l - r * 1.6, 0.0) * .5, vmax * .42, vmax * 1.45), dt)
func _se_pose(dt: float) -> void:
	var to := spot - c.pos; var l := flat(to).length(); var g := _appui(c.pos); var b := c.pos.y - haut - g # hauteur des pattes au-dessus du sol
	if l < .35 + c.radius * .25 and b < .06: _touche_sol(); return
	var y := spot.y + haut + clampf((l - 1.5) * .42, 0.0, alt); var go := Vector3(to.x, y - c.pos.y, to.z); var fr := clampf(1.0 - l / (2.5 + c.radius * 1.5), 0.0, 1.0)
	if l < 1.5: go.y = -maxf(b, .25) * 1.2 - .25
	_vole(go, clampf(go.length() * 1.15 + .35, .55, vmax * .75), dt, 1.6 + fr * 1.6, haut * (1.0 if l < 1.5 else 1.15), fr)
func _au_sol(ma: CreaturePrey, dt: float) -> void: ## elle marche un peu, sautille, picore, regarde son maitre
	bouge -= dt; bec -= dt; var to := flat(spot - c.pos); var l := to.length(); var pied := clampf(pattes * 3.2, .35, 2.2); var vit := 0.0
	if l > .3 + c.radius * .3 and not al.dodo:
		if l > 3.5 + pied * 2.5 or (m.has_builds and m.wall(c.pos, spot)): _decolle(); return
		var e := absf(wrapf(yaw_of(to) - c.yaw, -PI, PI)); c.yaw = rotate_toward(c.yaw, yaw_of(to), (5.0 if oiseau else 1.9) * dt); vit = pied * clampf(1.4 - e, 0.0, 1.0)
		if oiseau and saut <= 0.0 and randf() < dt * 2.0: saut = .4
	elif ma and not al.dodo: # tournee vers lui
		var y := yaw_of(ma.pos - c.pos); if absf(wrapf(y - c.yaw, -PI, PI)) > .9 and flat(ma.pos - c.pos).length() > .8: tourne = true
		if tourne: c.yaw = rotate_toward(c.yaw, y, (4.0 if oiseau else 1.2) * dt); tourne = absf(wrapf(y - c.yaw, -PI, PI)) > .1
	if bouge <= 0.0 and not al.dodo and faire != "rester": # un petit tour d'ailes ou quelques pas
		bouge = randf_range(7, 18); var q: Vector3 = al.but + dir_of(randf() * TAU) * randf_range(.4, 1.2 + c.radius)
		if _posable(q): spot = Vector3(q.x, _appui(q), q.z); spot_t = 4.0; if oiseau and randf() < .5: _decolle(); return
	if oiseau and vit <= 0.0 and bec < -6.0: bec = randf_range(1.5, 3.0); if randf() < .4: bec = -3.0
	_pose_sol(dt, vit); c.st = Creature.St.DORT if al.dodo else (Creature.St.BROUTE if bec > 0.0 and vit <= 0.0 else Creature.St.POSE)
	c.look_at_peer = ma.peer if ma and c.st == Creature.St.POSE else 0
## Les petits oiseaux viennent sur l'epaule du maitre immobile. Renvoie vrai tant qu'il s'en occupe.
func _se_perche(ma: CreaturePrey, e: Dictionary, dt: float) -> bool:
	if not epaule:
		if e.calme < 2.5 or ma.monture or ma.stealth < .6 or al.dodo or flat(ma.pos - c.pos).length() > 9.0: return false
		var pris := []
		for a in m.allies: if a != self and a.fiche.maitre == fiche.maitre and "epaule" in a and a.epaule: pris.append(a.epaule)
		if pris.size() > 1: return false
		epaule = -pris[0] if pris else int(sens)
		if au_sol: au_sol = false; v = Vector3.UP * 2.0
		bec = 0.0; saut = 0.0
	var y := yaw_of(ma.forward) if flat(ma.forward).length() > .05 else c.yaw; var q := ma.pos + Vector3(.215 * epaule, 1.44, .02).rotated(Vector3.UP, y); var to := q - c.pos; var l := to.length()
	if au_sol or l < .07 + haut: # perche
		if not au_sol: _touche_sol()
		haut = lerpf(haut, 0.0, minf(dt * 6.0, 1.0)); c.pos = c.pos.lerp(q + Vector3(0, haut, 0), minf(dt * 14.0, 1.0)); c.yaw = rotate_toward(c.yaw, y + .35 * epaule, 6.0 * dt); c.pitch = lerpf(c.pitch, 0.0, minf(dt * 8.0, 1.0)); c.roll = lerpf(c.roll, 0.0, minf(dt * 8.0, 1.0)); c.speed = 0.0; c.st = Creature.St.POSE; return true
	var go := to + Vector3(0, haut + clampf(flat(to).length() * .5, 0.0, 1.5), 0); _vole(go, clampf(go.length() * 2.2 + .3, .5, vmax * .7), dt, 3.0, 0.0, clampf(1.0 - l, 0.0, 1.0)); return true
# ------------------------------------------------------------------ guet
func _guette() -> void: ## un predateur approche : cri et avertissement au maitre
	var ma := al.maitre()
	if ma == null or c.pos.distance_to(ma.pos) > 60.0: return
	if not _alertes.has(ma.peer) or float(_alertes[ma.peer][0]) > m.clock + 60.0: _alertes[ma.peer] = [-99.0, {}] # une autre partie a remis l'horloge a zero
	var a: Array = _alertes[ma.peer]
	if m.clock < float(a[0]) + 12.0: return
	var best: CreatureBrain = null; var bd := GUET
	for x in m.brains:
		if x == self or not al.hostile(x) or x.c.dead or int(x.d.tier) < 1 or x.d.k in ["swim", "fish"] or m.intouchable(x.c) or m.clock < float(a[1].get(x.c.id, -99.0)) + 60.0: continue
		var l := x.c.pos.distance_to(ma.pos)
		if l < bd: bd = l; best = x
	if best == null or bd < 7.0: return # rien, ou deja sur lui : inutile de le lui dire
	a[0] = m.clock
	for x in m.brains: if x.c.kind == best.c.kind and x.c.pos.distance_to(best.c.pos) < 40.0: a[1][x.c.id] = m.clock # une meute, une seule alerte
	m.send_act(c, "cry", c.pos, 0.0); m.event_to(ma.peer, "guet", {"kind": best.c.kind, "id": best.c.id, "dist": bd, "pos": best.c.pos, "nom": fiche.nom})
	if au_sol and not epaule: _decolle(); spot_t = 0.0
# ------------------------------------------------------------------ combat
func _combat(p: CreaturePrey, dt: float) -> void:
	vain += dt
	if vain > 22.0: vain = 0.0; al.renonce(12.0); return
	var vise := p.bete.pos + Vector3(0, minf(p.bete.height * .6, 2.5) if p.bete.def.k in ["biped", "quad"] else 0.0, 0); var ras: bool = d.get("ras", false); var l := flat(vise - c.pos).length()
	match pas:
		Pas.APPROCHE:
			var r := 6.0 if ras else 13.0; var h := 4.0 if ras else 8.0 + c.height * .4; var o := flat(c.pos - vise); var g := atan2(o.z, o.x) + sens * .7
			var q := vise + flat(p.vel) * .9 + Vector3(cos(g), 0, sin(g)) * r; var s := maxf(m.h(q.x, q.z), 0.0); q.y = clampf(vise.y + h, s + h, s + 28.0)
			_vole(q - c.pos, clampf(flat(p.vel).length() + vmax * .5, vmax * (1.2 if l > 25.0 else .9), vmax * 1.4), dt)
			if cd <= 0.0 and l > (2.0 if ras else 4.0) and l < 30.0 and (c.pos.y - vise.y > h * .55 or vise.y > s + 6.0): pas = Pas.PIQUE; pas_t = 0.0; touche = false; m.send_act(c, "dive", vise, 0.0)
		Pas.PIQUE:
			var to := vise + p.vel * clampf(c.pos.distance_to(vise) / (vmax * 1.7), 0.0, 1.0) * .8 - c.pos
			_vole(Vector3(to.x, to.y * .1, to.z) if pas_t < .3 else to, vmax * (.75 if pas_t < .3 else 1.7), dt, 3.2)
			if pas_t > .3: c.st = Creature.St.PIQUE
			var e := maxf(c.pos.distance_to(vise) - p.corps, 0.0)
			if e < reach() + .6:
				touche = true; vain = 0.0; m.send_act(c, "claw" if c.height > .6 else "bite", vise, .2)
				if m.can_reach(c.pos, p.pos): hurt(p, 1.15, 5.0)
			if touche or pas_t > 4.0 or (e < 4.0 and to.dot(v) < 0.0): pas = Pas.REMONTE; pas_t = 0.0
		Pas.REMONTE:
			_vole(flat(v).normalized() * .75 + Vector3(0, .6, 0), vmax * 1.05, dt, 2.2)
			if c.pos.y > vise.y + (4.0 if ras else 8.0) or pas_t > 3.0: pas = Pas.APPROCHE; pas_t = 0.0; cd = minf(float(d.cd), 4.0) * randf_range(.4, .8)
## Coups commandes par le cavalier : bec ou serres ; rafale d'ailes qui repousse tout autour ; cri.
func coup_monte(genre: String, dir: Vector3) -> void:
	if act != "" or not al.pret(genre, float(d.cd) * .5 if genre == "coup" else 0.0): return
	if genre == "cri": al.cris(); return
	begin(genre, .25 if genre == "coup" else .45, .6, dir, ("bite" if au_sol else "claw") if genre == "coup" else "boom", -1.0 if genre == "coup" else reach() + 3.5)
func _coup(dt: float) -> void:
	act_t += dt
	if act_t >= act_w and not act_hit:
		act_hit = true; var sp := act == "special"; var l := al.devant(act_to, PI if sp else .9, reach() + (3.0 if sp else 1.4))
		l.sort_custom(func(x: CreaturePrey, y: CreaturePrey) -> bool: return ecart(x) < ecart(y))
		for i in l.size(): hurt(l[i], .7 if sp else (1.25 if i == 0 else .5), 9.0 if sp else 4.0)
	if act_t >= act_end: act = ""
