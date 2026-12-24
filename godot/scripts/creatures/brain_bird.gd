class_name BrainBird extends CreatureBrain
## Oiseaux : la volee se pose, picore, s'envole a l'approche d'un joueur, d'un dinosaure ou d'un bruit.
var v := Vector3.ZERO; var off := Vector3.ZERO; var spot := Vector3.ZERO; var phase := randf() * TAU; var hop := 0.0; var late := 0.0
func init() -> void:
	if not herd.has("fly"): herd.fly = true; herd.goal = herd.home; herd.t = m.clock + randf_range(2, 25); herd.alt = randf_range(7, 13) * (2.0 if d.get("plane", false) else (.35 if d.get("ras", false) else 1.0)); herd.mid = herd.home; herd.stamp = m.clock
	off = Vector3(randf_range(-4, 4), randf_range(-1, 1.5), randf_range(-4, 4)); c.pos.y = maxf(m.h(c.pos.x, c.pos.z), 0) + float(herd.alt); v = c.fwd() * vmax
func _scatter(from: Vector3) -> void:
	if herd.fly and herd.t > m.clock + 6.0: return
	herd.fly = true; herd.t = m.clock + randf_range(12, 32); herd.peur = m.clock + 5.0; var a := flat((herd.mid as Vector3) - from).normalized().rotated(Vector3.UP, randf_range(-.7, .7)); herd.goal = (herd.mid as Vector3) + a * randf_range(35, 70)
	for b in herd.members: b.late = randf() * .5; b.next_think = 0.0
func heard(p: Vector3, _k: float) -> void: _scatter(p)
func damaged(_p: int, from: Vector3, _k: float) -> void: _scatter(from)
func think(_dt: float) -> float:
	if lien: return .4
	var ami := m.capture.appat(c, 26.0, true) if m.clock > float(herd.get("peur", 0.0)) else null # une main tendue, sans geste brusque : la volee se pose autour
	if ami: herd.fly = false; herd.t = m.clock + 6.0; herd.goal = ami.pos
	if herd.members[0] == self: # le meneur decide pour la volee
		if not herd.fly:
			for p: CreaturePrey in m.prey.values():
				if not m.capture.calme(c, p) and c.pos.distance_to(p.pos) < float(d.see) * lerpf(.5, 1.0, p.stealth) * (.7 if p.vel.length() < 2.5 else 1.2): _scatter(p.pos)
			for b in m.land: if b.spd > 4.0 and b.c.pos.distance_squared_to(c.pos) < 100.0: _scatter(b.c.pos); break
			if herd.t < m.clock: _scatter(c.pos + Vector3(randf() - .5, 0, randf() - .5))
		elif herd.t < m.clock:
			var g: Vector3 = herd.goal; var y := m.h(g.x, g.z)
			if (y > .2 or d.get("mer", false)) and (not d.get("plane", false) or randf() < .15):
				herd.fly = false; herd.t = m.clock + randf_range(15, 60)
				for b in herd.members: b.next_think = 0.0
			else: herd.t = m.clock + 5.0; herd.goal = g + Vector3(randf_range(-30, 30), 0, randf_range(-30, 30))
		elif flat((herd.mid as Vector3) - (herd.goal as Vector3)).length() < 6.0: herd.goal = (herd.home as Vector3) + Vector3(randf_range(-55, 55), 0, randf_range(-55, 55))
	if not herd.fly:
		var q: Vector3 = herd.goal; spot = Vector3(q.x + off.x * 1.1, 0, q.z + off.z * 1.1)
		if not d.get("mer", false) and m.h(spot.x, spot.z) < .1: spot = q + off * .1 # la berge, pas l'eau
		if ami: var u := flat(c.pos - ami.pos); u = (u if u.length() > .1 else c.fwd()).normalized().rotated(Vector3.UP, sin(c.id * 2.4) * .8); spot = ami.pos + u * (1.25 + (c.id % 3) * .4)
		spot.y = _pied(spot)
		if c.st == Creature.St.POSE and not ami and randf() < .35: off += Vector3(randf_range(-.8, .8), 0, randf_range(-.8, .8)); hop = .4
	return .4 if m.near(c.pos, 60.0) else .9
func _pied(p: Vector3) -> float: return maxf(m.h(p.x, p.z), -.02 - c.rig._legh * c.size_) ## le sol, ou l'eau : le ventre flotte, les pattes pendent
func update(dt: float) -> void:
	if lien: m.capture.porte(self, dt); return
	phase += dt
	if herd.members[0] == self and herd.fly: herd.mid = (herd.mid as Vector3).move_toward(herd.goal, vmax * .85 * dt)
	late -= dt
	if not herd.fly or (late > 0.0 and c.st == Creature.St.POSE):
		var to := spot - c.pos; var l := to.length()
		if c.st == Creature.St.POSE or l < .25:
			c.st = Creature.St.POSE; hop = maxf(hop - dt, 0); var pas := clampf(c.rig._legh * c.size_ * 6.0, .4, 1.1); var n := flat(c.pos).move_toward(flat(spot), pas * dt) # petites pattes, petits pas
			c.speed = pas if flat(n - c.pos).length() > .001 else 0.0
			if c.speed > 0 and l > .1: c.yaw = rotate_toward(c.yaw, yaw_of(to), 6 * dt)
			n.y = _pied(n) + sin(hop / .4 * PI) * .12; c.pos = n; c.pitch = lerpf(c.pitch, 0.0, minf(dt * 10, 1)); c.roll = lerpf(c.roll, 0.0, minf(dt * 10, 1)); v = Vector3.ZERO; c.apply_pose(); return
		v = v.move_toward(to.normalized() * minf(vmax, l * 1.6 + .8), vmax * 2.2 * dt)
	else:
		var g := maxf(m.h(c.pos.x, c.pos.z), 0.0); var q := (herd.mid as Vector3) + off * 1.6 + Vector3(cos(phase * .7), 0, sin(phase * .7)) * (9.0 if d.get("plane", false) else 3.0)
		q.y = g + float(herd.alt) + off.y + sin(phase * .5) * 1.5; var to2 := q - c.pos
		v = v.move_toward(to2.normalized() * clampf(to2.length() * 1.2, vmax * .7, vmax * 1.5), vmax * 1.8 * dt)
	c.st = Creature.St.VOL; c.pos += (v + kb) * dt; c.pos.y = maxf(c.pos.y, _pied(c.pos)); kb *= maxf(0.0, 1.0 - 4.0 * dt); var y0 := c.yaw
	if flat(v).length() > .2: c.yaw = rotate_toward(c.yaw, yaw_of(v), 5.0 * dt)
	c.pitch = lerpf(c.pitch, clampf(atan2(v.y, flat(v).length() + .5), -.7, .7), minf(dt * 5, 1)); c.roll = lerpf(c.roll, clampf(wrapf(c.yaw - y0, -PI, PI) / maxf(dt, .001) * .3, -.8, .8), minf(dt * 4, 1))
	c.speed = v.length(); c.apply_pose()
