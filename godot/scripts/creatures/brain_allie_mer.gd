extends CreatureBrain
## Compagnon : nageurs et poissons (docs/APPRIVOISEMENT.md). Escorte un nageur, un radeau ou un cavalier ; maitre a terre : l'attend au bord, bien visible ;
## garde une baie ; attaque ce qui menace. Il ne quitte jamais l'eau. corps : un cerveau sauvage de la meme famille, qui ne sert qu'a nager.
var fiche := {}; var al: Allie; var faire := "suivre"
var corps: CreatureBrain; var petit := false; var fond := 1.5; var tour := 1.0 ## poisson ; profondeur qu'il lui faut ; rayon de ses cercles
var ancre := Vector3.ZERO ## point d'eau autour duquel il tourne
var direct := false; var piste: Array[Vector3] = [] ## rien ne le separe du point voulu ; sinon, le chemin a suivre jusqu'a l'ancre
var vu := Vector3.INF; var vu_t := 0.0 ## point deja cherche
const VOISINS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]
var sens := 1.0; var recul := 0.0; var wind := 0.0; var vain := 0.0; var off := Vector3.ZERO; var phase := randf() * TAU
func init() -> void:
	off = Vector3(randf_range(-.6, .6), randf_range(-.5, .3), randf_range(-.6, .6)); allie = true; al = Allie.new(self, fiche); petit = d.k == "fish"; var y := c.pos.y
	if petit: corps = BrainFish.new(); vmax = maxf(vmax, 4.6) # il doit suivre un bon nageur
	else: corps = BrainSea.new()
	corps.c = c; corps.m = m; corps.d = d.duplicate(); corps.d.erase("deep"); corps.vmax = vmax if not d.get("derive", false) else float(d.spd); corps.act = "compagnon"; corps.herd = {"home": c.pos, "mid": c.pos, "goal": c.pos, "t": 0.0, "members": [corps]}; corps.init()
	if petit: corps.vire = clampf(8.5 - c.rig._size * c.size_ * 1.5, 2.0, 8.0); fond = clampf(maxf(c.height * 2.2, c.radius * 2.0), .9, 3.0); tour = .9 + off.x * .5; c.pos.y = clampf(y, corps.low, corps.top)
	else: # les plus longs touchent vite le fond du museau
		fond = maxf(corps.deep * 1.35, float(d.h) * .32); tour = 1.8 + c.radius * 1.3; corps.vire = clampf(3.3 - c.radius * .5, 1.5, 2.8); c.pos.y = corps._clamp_y(c.pos, y)
	ancre = c.pos; sens = 1.0 if c.id % 2 == 0 else -1.0
func gone() -> void: super(); corps.herd = {}
func dmg() -> float: return Game.dressage.degats(fiche)
# ------------------------------------------------------------------ trouver son chemin par l'eau
func _profond(q: Vector3) -> bool: return m.h(q.x, q.z) < -fond
func _ample(q: Vector3) -> bool: ## assez d'eau pour y tourner en rond sans raser les hauts-fonds
	var r := tour + c.radius * .6 + .4 if petit else Vector2(tour, 3.0 + c.radius).length(); var lim: float = -fond * .85 if petit else -corps.deep
	for i in 6: var a := i * TAU / 6.0; if m.h(q.x + cos(a) * r, q.z + sin(a) * r) > lim: return false
	return true
func _libre(a: Vector3, b: Vector3) -> bool: ## de l'eau assez profonde tout du long
	var n := ceili(flat(b - a).length() / 3.5)
	if n > 14: return false
	for i in range(1, n + 1): if not _profond(a.lerp(b, float(i) / n)): return false
	return true
func _vers(w: Vector3) -> void: ## le chemin jusqu'au point voulu, ou jusqu'a l'eau la plus proche de lui
	direct = _libre(c.pos, w) and _ample(w)
	if direct: ancre = w; piste.clear(); vu = Vector3.INF; return
	while piste.size() > 1 and (_libre(c.pos, piste[1]) or flat(piste[0] - c.pos).length() < 2.0 + c.radius): piste.pop_front()
	if m.clock < vu_t or (vu != Vector3.INF and flat(w - vu).length() < 3.0): return
	vu = w; vu_t = m.clock + .7; var k := Vector2i.ZERO; var de := {k: k}; var file: Array[Vector2i] = [k]; var best := k; var bd := INF; var n := 0 # l'eau s'etend de case en case, par 4 m
	var mi := (c.pos + w) * .5; var large := flat(w - c.pos).length() * .5 + 22.0
	while n < file.size() and n < 500:
		k = file[n]; n += 1; var q := _case(k); var l := flat(w - q).length()
		if l < bd - .3 and _ample(q): bd = l; best = k
		if l < 4.0: break
		for u in VOISINS:
			if de.has(k + u): continue
			de[k + u] = k; q = _case(k + u); if _profond(q) and flat(q - mi).length() < large: file.append(k + u)
	piste.clear(); ancre = _case(best)
	while best != Vector2i.ZERO: piste.push_front(_case(best)); best = de[best]
func _case(k: Vector2i) -> Vector3: return Vector3(c.pos.x + k.x * 4.0, 0, c.pos.z + k.y * 4.0)
# ------------------------------------------------------------------ reflexion
func think(dt: float) -> float:
	faire = al.pense(dt); target = al.proie.peer if al.proie else 0
	if faire in ["terre", "monte"]: return .3
	var ma := al.maitre()
	if target: _vers(al.proie.bete.pos)
	else: _vers(ma.pos if faire == "suivre" and ma and not (ma.in_water and not petit and al.escorte(ma).marche) else al.but)
	return .15 if target else .25
func update(dt: float) -> void:
	cd -= dt; recul -= dt; phase += dt * .5
	if act != "": _coup(dt)
	if fiche.cav != 0: # la bete suit son cavalier
		if Game.players_root.porte(c, fiche.cav): corps.v = c.fwd() * c.speed
		return
	if fiche.terre > 0.0: _flotte(dt); return
	var p := prey()
	if p: _combat(p, dt)
	elif faire == "fuite": _nage(_a_flot(al.but if direct else (piste[0] if piste else ancre), _surface()) - c.pos, vmax * 1.3, dt)
	else: vain = 0.0; _balade(dt)
	al.avance(dt); c.st = Creature.St.NAGE; c.apply_pose()
func _nage(go: Vector3, sp: float, dt: float) -> void:
	if petit and corps.drift: corps.phase += dt * 3.0; corps.herd.mid = c.pos + go; corps._float(dt, minf(sp, 6.5))
	elif petit:
		corps.nage(_longe(go), sp, dt); var l: float = c.rig._size * c.size_ * .5
		if l > .7: # une grande raie releve le nez au-dessus de la pente
			var f := c.pos + c.fwd() * l; var y := m.h(f.x, f.z) + .25 - sin(c.pitch) * l; if y > c.pos.y: c.pos.y = move_toward(c.pos.y, minf(y, corps.top), 2.5 * dt)
	else: corps.nage((go.normalized() + _serre()).limit_length(1.0), sp, dt)
func _serre() -> Vector3: ## les grosses betes de la troupe s'ecartent l'une de l'autre
	var s := Vector3.ZERO
	for a in m.allies:
		if a == self or a.get("petit") != false or a.c.def.k != "swim": continue
		var o: Vector3 = c.pos - a.c.pos; var r: float = (c.radius + a.c.radius) * 1.25 + .8; var l := o.length()
		if l < r: s += (Vector3(o.x, o.y * .4, o.z).normalized() if l > .2 else c.basis.x * sens) * (1.0 - l / r) * 2.2
	return s
func _longe(go: Vector3) -> Vector3: ## un poisson glisse le long du haut-fond au lieu de buter dessus
	var h := flat(go); if h.length() < .3: return go
	var f: Vector3 = h.normalized() * (.5 + c.radius + corps.v.length() * .3)
	if _profond(c.pos + f): return go
	for g: float in [.7, 1.4, 2.2]:
		for s: float in [sens, -sens]: if _profond(c.pos + f.rotated(Vector3.UP, g * s)): sens = s; return f.rotated(Vector3.UP, g * s) + Vector3(0, .2, 0)
	return go
func _a_flot(q: Vector3, y: float) -> Vector3: return Vector3(q.x, y, q.z)
func _surface() -> float: return corps.top if petit else -corps.thick * 1.05
func _balade(dt: float) -> void:
	var ma := al.maitre() if fiche.ordre == "suivre" else null; var mouille := ma != null and ma.in_water; var vm := flat(ma.vel).length() if mouille else 0.0
	var y := _surface() + off.y * c.height * .4
	if mouille: y = ma.pos.y + (.8 + off.y if petit else .9) if petit or ma.pos.y < -2.4 else y # il plonge avec lui
	if mouille and petit and direct: # le banc tourne autour du nageur et file avec lui
		var a := phase * sens * .9 + float(fiche.cid) * 2.4; var r := 1.5 + .28 * (int(fiche.cid) % 5) + ma.corps; var q := ma.pos + Vector3(cos(a) * r, 0, sin(a) * r) + flat(ma.vel) * .35; q.y = y
		var go := q - c.pos; _nage(go, clampf(vm + go.length() * 1.4, .7, vmax * 1.5), dt); return
	if mouille and direct and al.escorte(ma).marche: # a son flanc, ou il la voit
		var e := al.escorte(ma); var o: Vector3 = e.places.get(fiche.cid, Vector3(0, 0, 3)); o = Vector3((1.0 if (o.x if absf(o.x) > .1 else sens) > 0.0 else -1.0) * maxf(absf(o.x), 1.3 + c.radius * .8 + ma.corps), 0, o.z * .5 - c.radius * .2)
		var q := ma.pos + o.rotated(Vector3.UP, e.cap) + flat(ma.vel) * .6; q.y = y; var go := q - c.pos
		_nage(go if flat(go).length() > 1.0 else flat(ma.vel) + go * .5, maxf(al.allure, vm if flat(go).length() < 1.0 else 1.2), dt); return
	if piste.size() > 1: _nage(_a_flot(piste[0], y) - c.pos, vmax * clampf(flat(ancre - c.pos).length() / 14.0, .9, 1.7 if petit else 1.4), dt); return
	# sinon il tourne doucement autour de son ancre, pres de la surface
	var r := tour; var ce := ancre; var lent := maxf(vmax * .2, .7)
	if mouille and direct: r = r * 1.3 + 1.5 + ma.corps + (int(fiche.cid) % 3) * (.4 + c.radius * .5) # autour du nageur, sans le toucher
	var o := flat(c.pos - ce); var l := o.length(); var g := atan2(o.z, o.x) + sens * (.8 if l < r * 1.7 else .25); var q := ce + Vector3(cos(g), 0, sin(g)) * r; q.y = y
	_nage(q - c.pos, clampf(lent + (l - r * 1.7) * .7, lent, vmax * (1.3 if l > 15.0 else .8)), dt)
func _flotte(dt: float) -> void: ## a terre : ventre en l'air a la surface, jusqu'a ce qu'on le releve
	corps.v = corps.v.lerp(Vector3.ZERO, minf(dt * 1.5, 1.0)); c.pos += flat(corps.v) * dt; c.speed = 0.0
	c.pos.y = move_toward(c.pos.y, maxf(-c.height * .25, m.h(c.pos.x, c.pos.z) + c.height * .4), dt * .6); c.roll = lerp_angle(c.roll, 2.7 * sens, minf(dt * 1.2, 1.0)); c.pitch = lerpf(c.pitch, 0.0, minf(dt * 2.0, 1.0)); c.st = Creature.St.DORT; c.apply_pose()
# ------------------------------------------------------------------ combat
func _combat(p: CreaturePrey, dt: float) -> void:
	vain += dt
	if vain > 14.0: vain = 0.0; al.renonce(12.0); return # hors d'atteinte
	var to := p.bete.pos + p.vel * clampf(c.pos.distance_to(p.pos) / vmax, 0.0, 1.0) * .5 - c.pos; var l := to.length(); var e := ecart(p)
	if petit:
		if e < .7 and cd <= 0.0:
			cd = randf_range(.8, 1.4); recul = .5; vain = 0.0; hurt(p, 1.0, .5); m.send_act(c, "decharge" if d.get("decharge", false) else "bite", p.pos, 1.2 if d.get("decharge", false) else .3)
		_nage(to if recul <= 0.0 else Vector3(sin(phase * 5.0), .1, cos(phase * 6.0)), vmax * 1.5, dt); return
	var sp := vmax * (1.4 if l < 14.0 else 1.2); var go := to if direct or l < 12.0 else _a_flot(piste[0] if piste else ancre, c.pos.y) - c.pos
	if recul > 0.0: go = Vector3(corps.v.x, -1.2, corps.v.z); sp = vmax * .95; wind = 0.0
	elif e < reach() + .5 and absf(to.y) < reach() + 1.0 and cd <= 0.0:
		if wind <= 0.0: wind = .3; m.send_act(c, "bite", p.pos, .3)
		else:
			wind -= dt
			if wind <= 0.0: wind = 0.0; vain = 0.0; hurt(p, 1.0, 4.0); m.send_act(c, "splash", p.pos, 0); cd = float(d.cd) * randf_range(.8, 1.2); recul = randf_range(.7, 1.2)
	else:
		wind = 0.0
		if cd > 0.0 and l < 10.0: go = go.rotated(Vector3.UP, 1.3 * sens); sp = vmax * .8
	_nage(go, sp, dt)
## Coups commandes par le cavalier : morsure ; prise secouee (grippe) ou coup de queue qui balaie tout autour ; cri.
func coup_monte(genre: String, dir: Vector3) -> void:
	if act != "" or not al.pret(genre, float(d.cd) * .6 if genre == "coup" else 0.0): return
	if genre == "cri": al.cris(); return
	act_to = dir; var prise: bool = genre == "special" and d.get("grippe", false)
	begin(genre, .3 if genre == "coup" else .4, .6, dir, "bite" if genre == "coup" else ("grab" if prise else "splash"))
func _coup(dt: float) -> void:
	act_t += dt
	if act_t >= act_w and not act_hit:
		act_hit = true; var special := act == "special"; var prise: bool = special and d.get("grippe", false); var l := al.devant(act_to, PI if special and not prise else .9, reach() + (2.0 if special else .8))
		l.sort_custom(func(x: CreaturePrey, y: CreaturePrey) -> bool: return ecart(x) < ecart(y))
		for i in l.size():
			if prise and i > 0: break
			hurt(l[i], (2.4 if prise else 1.2) if special else (1.2 if i == 0 else .5), 2.0 if prise else 6.0)
		if prise and l: m.send_act(c, "secoue", c.pos, 0.0)
	if act_t >= act_end: act = ""
