class_name BrainSea extends CreatureBrain
## Betes marines : ronde, reperage des nageurs et des radeaux, charge, degagement, retour. embuscade : attend au fond, surgit ; decharge : onde
## electrique annoncee par des etincelles ; grippe : entraine sa proie vers le fond ; passive : s'ecarte des nageurs.
enum Mode {RONDE, CHASSE, DEGAGE}
var mode := Mode.RONDE; var v := Vector3.ZERO; var dest := Vector3.ZERO; var lost := 0.0; var t := 0.0; var thick := .5; var deep := 1.2; var hit := false; var wind := 0.0; var shy := false; var lurk := false; var zap := 0.0; var hold := 0.0; var tick := 0.0; var vire := 2.8; var cote := 0.0; var cote_t := 0.0 ## rad/s
func init() -> void:
	shy = d.get("passive", false); lurk = d.has("embuscade"); zap = randf_range(1, 4)
	thick = clampf(c.height * .9, .35, 1.6); deep = thick + .7; c.pos.y = _clamp_y(c.pos, -3.0); v = c.fwd() * vmax * .3; dest = c.pos
func _clamp_y(p: Vector3, y: float) -> float: ## ni dans le fond, ni hors de l'eau
	var g := m.h(p.x, p.z) + thick
	if c.radius > 2.0: # les plus longues : le museau et la queue non plus
		var f := c.fwd() * c.radius * .9; g = maxf(g, maxf(m.h(p.x + f.x, p.z + f.z), m.h(p.x - f.x, p.z - f.z)) + thick * .6)
	return clampf(y, g, -thick * .75) if g < -thick * .75 else -thick * .75
func heard(p: Vector3, _k: float) -> void:
	if target == 0 and m.h(p.x, p.z) < -.8: dest = Vector3(p.x, -2, p.z); t = 6.0; aware = maxf(aware, .4)
func damaged(peer: int, from: Vector3, part: float) -> void:
	if shy: dest = c.pos + flat(c.pos - from).normalized() * 40.0; t = 7.0; return
	if target == 0 and m.prey.has(peer) and (m.prey[peer] as CreaturePrey).in_water: _spot(peer)
	elif hold > 0.0 and part > .05: _let_go(m.prey.get(target))
	elif part > .15 and mode == Mode.CHASSE: mode = Mode.DEGAGE; t = 1.2
func bitten(by: Creature) -> void: ## un compagnon l'a mordue : elle se retourne contre lui
	if shy: dest = c.pos + flat(c.pos - by.pos).normalized() * 40.0; t = 7.0; return
	if hold > 0.0: _let_go(prey())
	if target == 0: _spot(-by.id)
	elif target != -by.id and randf() < .4: target = -by.id; lost = 0.0; c.look_at_peer = 0
func _let_go(p: CreaturePrey) -> void:
	hold = 0.0; cd = float(d.cd) * 1.6; mode = Mode.DEGAGE; t = 1.6
	if p and p.held == c.id: p.held = 0; m.status(p, "lache", 0.0)
func _spot(peer: int) -> void:
	if lien: return
	stealthy = false
	target = peer; aware = 1.5; lost = 0; mode = Mode.CHASSE; c.look_at_peer = peer; m.send_act(c, "cry", c.pos, 0)
	m.alerted.append(c)
	m.event_to(peer, "alerted", {"kind": c.kind, "id": c.id})
	for b in herd.members: if b != self and b is BrainSea and b.target == 0 and b.lien == 0: b._spot(peer)
func think(dt: float) -> float:
	if lien: return .4
	t -= dt
	if target == 0:
		if t <= 0 or flat(dest - c.pos).length() < 4.0:
			t = randf_range(8, 18)
			for i in 8:
				var a := randf() * TAU; var q: Vector3 = herd.home + Vector3(cos(a), 0, sin(a)) * randf_range(10, 50); var g := m.h(q.x, q.z)
				if g < -deep * 1.6: dest = Vector3(q.x, randf_range(maxf(g + thick, -9.0), -thick), q.z); herd.home = (herd.home as Vector3).lerp(q, .25); break
		stealthy = lurk and aware < 1.0
		if shy:
			for p: CreaturePrey in m.prey.values(): if p.in_water and c.pos.distance_to(p.pos) < 8.0 + c.radius: dest = c.pos + flat(c.pos - p.pos).normalized() * 35.0; t = 6.0
			return .6
		for p: CreaturePrey in m.prey.values():
			if not p.in_water or m.clock < c.calme: continue
			var l := c.pos.distance_to(p.pos)
			if l < float(d.see) * lerpf(.5, 1.0, p.stealth) * p.sight:
				aware += dt * (1.0 + 3.0 * (1.0 - l / float(d.see)) + (1.0 if p.vel.length() > 2.0 else 0.0)) * m.temper
				if aware >= 1.0: _spot(p.peer)
		var o := rival(float(d.see) * .55, true) if target == 0 and aware < .3 else null
		if o and int(o.def.tier) <= int(d.tier) + 1 and randf() < dt * .35 * m.temper: _spot(-o.id)
		if aware < 1.0: aware = maxf(aware - dt * .1, 0)
		return .4
	var q := prey()
	if q == null or c.pos.distance_to(q.pos) > 110.0 or lost > 14.0: target = 0; aware = 0; mode = Mode.RONDE; c.look_at_peer = 0; herd.home = c.pos; return .5
	lost = 0.0 if q.in_water else lost + dt # la proie a rejoint la terre ferme : rode encore un peu
	return .2
func update(dt: float) -> void:
	if lien: m.capture.porte(self, dt); return
	cd -= dt; zap -= dt
	var p := prey(); var sp := vmax * .33; var go := dest - c.pos
	if p == null and mode != Mode.RONDE: mode = Mode.RONDE; hold = 0.0
	if stealthy: sp *= .25; go.y -= 3.0 # rase le fond
	if hold > 0.0 and p: # la proie est entrainee vers le fond ; frapper ou se debattre la libere
		hold -= dt; tick -= dt
		if tick <= 0.0: tick = .55; m.send_act(c, "secoue", c.pos, 0.0); hurt(p, .2, 0.0)
		if hold <= 0.0 or p.struggle >= 6 or not p.in_water: _let_go(p)
	elif act == "zap": # etincelles, puis decharge
		act_t += dt
		if act_t >= .95:
			act = ""; m.send_act(c, "decharge", c.pos, 4.2 + c.radius)
			for q: CreaturePrey in victimes(): if q.in_water and q.pos.distance_to(c.pos) < 4.2 + c.radius: hurt(q, .9, 3.0); m.status(q, "choc", .9)
			cd = float(d.cd); mode = Mode.DEGAGE; t = 1.2
	match mode:
		Mode.CHASSE:
			var aim := p.pos + Vector3(0, .5, 0) + p.vel * clampf(c.pos.distance_to(p.pos) / vmax, 0, 1) * .6; go = aim - c.pos; var l := go.length(); sp = vmax
			if not p.in_water: # tourne le long du rivage
				go = flat(p.pos - c.pos).rotated(Vector3.UP, 1.45); sp = vmax * .45
			elif l < 13.0 and cd <= 0: sp = vmax * 1.45
			elif cd > 0 and l < 14.0: go = go.rotated(Vector3.UP, 1.3); sp = vmax * .7
			var near := (ecart(p) if p.bete else flat(p.pos - c.pos).length()) < reach() + .6 and absf(p.pos.y - c.pos.y) < reach() + .8
			if hold > 0.0: go = Vector3(v.x * .3, -4.0, v.z * .3); sp = vmax * .35
			elif act == "zap": sp = vmax * .3
			elif d.get("decharge", false) and zap <= 0.0 and l < 6.0 + c.radius and p.in_water: zap = randf_range(5, 9); begin("zap", .95, 1.0, c.pos, "eclat")
			elif near and cd <= 0 and p.in_water:
				if wind <= 0.0: wind = .3; m.send_act(c, "bite", p.pos, .3)
				else:
					wind -= dt
					if wind <= 0.0:
						if d.get("grippe", false) and p.bete == null and p.held == 0 and p.pos.y < .1 and randf() < .45:
							p.held = c.id; p.struggle = 0; hold = 2.4; tick = .5; hurt(p, .6, 0.0); m.status(p, "grippe", 2.4, float(c.id)); m.send_act(c, "splash", p.pos, 0); wind = 0.0; return
						hurt(p, 1.0 if p.pos.y < .1 else .6, 5.0)
						if p.bete == null: m.damage_builds(p.pos, 1.8, dmg() * 1.2) # mord aussi le radeau
						m.send_act(c, "splash", p.pos, 0); cd = float(d.cd) * randf_range(.9, 1.5) / m.temper; mode = Mode.DEGAGE; t = randf_range(1.0, 1.8); wind = 0.0
			else: wind = 0.0
		Mode.DEGAGE:
			t -= dt; go = Vector3(v.x, -1.5, v.z); sp = vmax * .95
			if t <= 0: mode = Mode.CHASSE
	nage(go.normalized(), sp, dt); c.st = Creature.St.AFFUT if stealthy else Creature.St.NAGE; c.apply_pose()
## Nage vers dir a la vitesse sp, sans jamais s'echouer ni sortir de l'eau. Sert aussi aux compagnons.
func nage(dir: Vector3, sp: float, dt: float) -> void:
	# evite les hauts-fonds : sonde devant et tourne vers l'eau la plus profonde
	var f := flat(v).normalized(); var look := 2.5 + c.radius + v.length() * .5
	var a := c.pos + f * look
	cote_t -= dt
	if m.h(a.x, a.z) > -deep:
		var l1 := c.pos + f.rotated(Vector3.UP, .9) * look; var r1 := c.pos + f.rotated(Vector3.UP, -.9) * look
		var s := 1.0 if m.h(l1.x, l1.z) < m.h(r1.x, r1.z) else -1.0
		if cote_t <= 0.0: cote = s
		cote_t = .8; s = cote # le cote choisi tient un moment, sinon elle zigzague le long du haut-fond
		dir = (f.rotated(Vector3.UP, s * 1.9) + Vector3(0, .1, 0)).normalized(); sp = minf(sp, vmax * .6)
	elif cote_t > 0.0 and wrapf(yaw_of(dir) - yaw_of(f), -PI, PI) * cote < 0.0: dir = f + Vector3(0, dir.y, 0) # pas de demi-tour aussitot vers ce qu'elle vient d'eviter
	# elle vire dans l'axe du corps, en ralentissant dans les virages serres, au lieu de deraper de travers
	var h := flat(v); var cap := yaw_of(h) if h.length() > .3 else c.yaw; var vers := yaw_of(dir) if flat(dir).length() > .05 else cap; cap = rotate_toward(cap, vers, vire * dt)
	h = dir_of(cap) * move_toward(h.length(), flat(dir).length() * sp * lerpf(1.0, .35, clampf(absf(wrapf(vers - cap, -PI, PI)) / 1.5, 0.0, 1.0)), vmax * 2.0 * dt)
	v = Vector3(h.x, move_toward(v.y, dir.y * sp, vmax * 1.5 * dt), h.z); kb *= maxf(0.0, 1.0 - 4.0 * dt)
	var n := c.pos + (v + kb) * dt
	if m.h(n.x, n.z) > -thick * 1.6: v = -v * .4; n = c.pos
	n.y = _clamp_y(n, n.y); c.pos = n; var y0 := c.yaw
	if flat(v).length() > .2: c.yaw = rotate_toward(c.yaw, yaw_of(v), 3.2 * dt)
	c.pitch = trim(lerpf(c.pitch, clampf(atan2(v.y, flat(v).length() + .1), -.7, .7), minf(dt * 4, 1)), thick * .4); c.roll = lerpf(c.roll, clampf(wrapf(c.yaw - y0, -PI, PI) / maxf(dt, .001) * .2, -.5, .5), minf(dt * 3, 1))
	c.speed = v.length()
