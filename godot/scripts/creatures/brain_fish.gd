class_name BrainFish extends CreatureBrain
## Poissons : bancs (cohesion, alignement, separation), fuite ; dmg > 0 : attaque les nageurs ; derive : meduses, qui flottent et brulent au contact.
## embuscade : reste colle au fond tant que personne ne passe ; grippe : s'accroche a sa proie.
var v := Vector3.ZERO; var want := Vector3.ZERO; var off := Vector3.ZERO; var panic := 0.0; var phase := randf() * TAU; var low := -2.0; var top := -.3; var drift := false; var hold := 0.0; var vire := 8.0 ## rad/s
var appele := false; var leve := 0.0 ## une nourriture aimee l'attire ; part de sa profondeur qu'un poisson des abysses a remontee
func init() -> void:
	drift = d.get("derive", false)
	off = Vector3(randf_range(-1, 1), randf_range(-.6, .6), randf_range(-1, 1)) * (1.2 + .1 * int(d.herd[1])); v = c.fwd(); want = v; herd.mid = herd.home; _band(); c.pos.y = clampf(c.pos.y, low, top)
func _band() -> float: ## tranche d'eau ou il tient sans toucher le fond ni sortir le dos ; renvoie le fond
	var g := m.h(c.pos.x, c.pos.z); low = g + maxf(.3, c.height - c.center.y * 2.0 + .1); top = -maxf(.3, c.height)
	if d.get("deep", false): top = lerpf(minf(-6.0, g + 6.0), -1.2, leve) # la faim le fait remonter
	if drift: top = -.6 - c.height * .5
	if low > top: low = minf(low, -.12); top = low
	return g
func _echoue(lim: float, o: Vector3) -> bool: ## trop peu d'eau pour sa taille, et de moins en moins
	var g := _band(); return g > minf(lim, (c.center.y - c.height) * 2.0) and g > m.h(o.x, o.z)
func heard(p: Vector3, _k: float) -> void: _flee(p)
func damaged(_p: int, from: Vector3, _k: float) -> void: _flee(from)
func bitten(by: Creature) -> void:
	if int(d.dmg) > 0 and not drift: target = -by.id; next_think = m.clock + 3.0 # il rend morsure pour morsure
	else: _flee(by.pos)
func _flee(p: Vector3) -> void:
	if int(d.dmg) == 0 and not drift: panic = randf_range(1.2, 2.4); want = (flat(c.pos - p).normalized() + Vector3(randf() - .5, -.2, randf() - .5) * .7).normalized()
func think(dt: float) -> float:
	if lien: return .4
	if herd.members[0] == self:
		var mid: Vector3 = herd.mid; var g: Vector3 = herd.goal
		if herd.t < m.clock or flat(g - mid).length() < 2.0:
			herd.t = m.clock + randf_range(6, 16)
			for i in 6:
				var a := randf() * TAU; var q: Vector3 = herd.home + Vector3(cos(a), 0, sin(a)) * randf_range(4, 22); var y := m.h(q.x, q.z)
				if y < -1.1 and (not d.get("deep", false) or y < -8.0): herd.goal = Vector3(q.x, randf_range(maxf(y + .5, -12.0), -.6), q.z); break
		herd.mid = mid.move_toward(herd.goal, vmax * .32 * dt)
	if hold <= 0.0 or prey() == null: target = 0; hold = 0.0
	for p: CreaturePrey in m.prey.values():
		var l := c.pos.distance_to(p.pos + Vector3(0, .7, 0))
		if drift: continue
		if int(d.dmg) == 0 and l < 1.2 and p.in_water and cd <= 0.0 and d.get("venin", false) and not m.capture.calme(c, p): cd = 4.0; m.status(p, "venin", 5.0, .7) # qui s'y frotte s'y pique
		if int(d.dmg) > 0:
			if p.in_water and l < 16.0 and hold <= 0.0: target = p.peer
		elif l < float(d.see) * lerpf(.5, 1.0, p.stealth) * (.55 if p.vel.length() < 1.5 else 1.0) and not m.capture.calme(c, p): _flee(p.pos)
	var ami := m.capture.appat(c, 14.0) if int(d.dmg) == 0 and panic <= 0.0 else null
	appele = ami != null
	if ami: want = (m.capture.bord(ami, c) - c.pos).limit_length(2.0) * .5; return .12 # il vient a la main
	if panic <= 0.0 and target == 0:
		var to := (herd.mid as Vector3) + off - c.pos; want = to.limit_length(2.0) * .5
		if d.has("embuscade"): want.y -= 1.5 # tapie contre le fond
		var b: CreatureBrain = herd.members[randi() % herd.members.size()]
		if b != self and b is BrainFish:
			var s := c.pos - b.c.pos; want += b.v * .15
			if s.length_squared() < .5: want += s.normalized() * .6
	return .25 if m.near(c.pos, 35.0) else .8
func update(dt: float) -> void:
	if lien: m.capture.porte(self, dt); return
	phase += dt * 3.0; panic -= dt; cd -= dt
	if d.has("deep"): leve = move_toward(leve, 1.0 if appele else 0.0, dt * .12); _band()
	if drift: _float(dt); return
	var sp := vmax * (.45 + .1 * sin(phase)); var go := want
	if panic > 0: sp = vmax * 2.0
	elif target != 0:
		var p := prey()
		if p:
			var to := p.pos + Vector3(off.x * .25, .8 + off.y * .5, off.z * .25) - c.pos; go = to; sp = vmax * 1.9
			if to.length() < 1.1 and cd <= 0: cd = randf_range(.8, 1.4); hurt(p, 1.0, .5); m.send_act(c, "decharge" if d.get("decharge", false) else "bite", p.pos, 1.2); if d.get("decharge", false): cd = 3.0; m.status(p, "choc", .5) # l'anguille foudroie, puis se recharge
			if d.get("grippe", false) and hold <= 0.0 and to.length() < 1.1 and cd > .5 and p.held == 0 and randf() < dt * 2.0: hold = 1.6; p.held = c.id; p.struggle = 0; m.status(p, "grippe", hold, float(c.id)); m.send_act(c, "secoue", p.pos, 0.0)
			if hold > 0.0: # accroche : frapper ou se debattre la decroche
				hold -= dt; go = Vector3(v.x, -2.0, v.z)
				if hold <= 0.0 or p.struggle >= 4 or not p.in_water: hold = 0.0; cd = 2.5; p.held = 0; m.status(p, "lache", 0.0)
			elif cd > .5: go = Vector3(sin(phase * 1.3), .1, cos(phase * 1.7))
	nage(go, sp, dt); c.st = Creature.St.NAGE; c.apply_pose()
## File vers go a la vitesse sp, dans sa tranche d'eau. Sert aussi aux compagnons.
func nage(go: Vector3, sp: float, dt: float) -> void:
	if go.length_squared() > .0004: v = v.move_toward(go.normalized() * sp * clampf(go.length() * 1.5, .35, 1.0), vmax * 4.0 * dt)
	var o := c.pos; c.pos += (v + kb) * dt; kb *= maxf(0.0, 1.0 - 4.0 * dt)
	if _echoue(-.45, o): c.pos = o; v = -v; want = flat((herd.home as Vector3) - o).normalized(); _band()
	c.pos.y = clampf(c.pos.y, low, top)
	if flat(v).length() > .05: c.yaw = rotate_toward(c.yaw, yaw_of(v), vire * dt)
	c.pitch = lerpf(c.pitch, clampf(atan2(v.y, flat(v).length() + .2), -.6, .6), minf(dt * 5, 1)); c.speed = v.length()
	if c.sphere > .95: c.pitch = trim(c.pitch, .15) # les longs corps suivent la pente du fond
func _float(dt: float, elan := vmax * .35) -> void: ## elle pulse : monte, retombe, derive avec sa troupe ; le contact pique
	var pu := maxf(0.0, sin(phase * .55)); var to := want * 2.0 if appele else (herd.mid as Vector3) + off * 2.0 - c.pos
	v = v.lerp(Vector3(to.x, 0, to.z).limit_length(1.0) * elan * (2.4 if appele else 1.0) + Vector3(0, (pu * 1.6 - .62) * vmax * .4 + (clampf(to.y, -.6, .6) if appele else clampf(to.y * .15, -.2, .2)), 0), minf(dt * 1.6, 1.0))
	var o := c.pos; c.pos += (v + kb) * dt; kb *= maxf(0.0, 1.0 - 4.0 * dt)
	if _echoue(-.9, o): c.pos = o; v = -v; _band()
	c.pos.y = clampf(c.pos.y, low, top); c.yaw += dt * .15; c.pitch = lerpf(c.pitch, clampf(-v.z * .12, -.3, .3), dt); c.roll = lerpf(c.roll, clampf(v.x * .12, -.3, .3), dt); c.speed = maxf(v.y, 0.0) + .2
	if int(d.dmg) > 0 and cd <= 0.0 and act == "":
		for p: CreaturePrey in m.prey.values():
			if p.in_water and p.pos.distance_to(c.pos) < 1.0 + c.radius + c.height * .35 or (p.in_water and (p.pos + Vector3(0, 1, 0)).distance_to(c.pos) < 1.0 + c.radius): cd = 1.6; hurt(p, 1.0, 2.0); m.send_act(c, "decharge", c.pos, 1.0 + c.radius); if d.get("decharge", false): m.status(p, "choc", .5)
	c.st = Creature.St.NAGE; c.apply_pose()
