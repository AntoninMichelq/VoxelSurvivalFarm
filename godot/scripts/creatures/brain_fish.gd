class_name BrainFish extends CreatureBrain
## Poissons : bancs (cohesion, alignement, separation), fuite ; dmg > 0 : attaque les nageurs ; derive : meduses, qui flottent et brulent au contact.
var v := Vector3.ZERO; var want := Vector3.ZERO; var off := Vector3.ZERO; var panic := 0.0; var phase := randf() * TAU; var low := -2.0; var top := -.3; var drift := false
func init() -> void:
	drift = d.get("derive", false)
	off = Vector3(randf_range(-1, 1), randf_range(-.6, .6), randf_range(-1, 1)) * (1.2 + .1 * int(d.herd[1])); v = c.fwd(); want = v; herd.mid = herd.home; _band(); c.pos.y = clampf(c.pos.y, low, top)
func _band() -> void:
	var g := m.h(c.pos.x, c.pos.z); low = g + .3; top = -.3
	if d.get("deep", false): top = minf(-6.0, g + 6.0)
	if drift: top = -.6 - c.height * .5
	if low > top: low = minf(low, -.12); top = low
func heard(p: Vector3, _k: float) -> void: _flee(p)
func damaged(_p: int, from: Vector3, _k: float) -> void: _flee(from)
func _flee(p: Vector3) -> void:
	if int(d.dmg) == 0 and not drift: panic = randf_range(1.2, 2.4); want = (flat(c.pos - p).normalized() + Vector3(randf() - .5, -.2, randf() - .5) * .7).normalized()
func think(dt: float) -> float:
	_band()
	if herd.members[0] == self:
		var mid: Vector3 = herd.mid; var g: Vector3 = herd.goal
		if herd.t < m.clock or flat(g - mid).length() < 2.0:
			herd.t = m.clock + randf_range(6, 16)
			for i in 6:
				var a := randf() * TAU; var q: Vector3 = herd.home + Vector3(cos(a), 0, sin(a)) * randf_range(4, 22); var y := m.h(q.x, q.z)
				if y < -1.1 and (not d.get("deep", false) or y < -8.0): herd.goal = Vector3(q.x, randf_range(maxf(y + .5, -12.0), -.6), q.z); break
		herd.mid = mid.move_toward(herd.goal, vmax * .32 * dt)
	target = 0
	for p: CreaturePrey in m.prey.values():
		var l := c.pos.distance_to(p.pos + Vector3(0, .7, 0))
		if drift: continue
		if int(d.dmg) == 0 and l < 1.2 and p.in_water and cd <= 0.0 and d.get("venin", false): cd = 4.0; m.status(p, "venin", 5.0, .7) # qui s'y frotte s'y pique
		if int(d.dmg) > 0:
			if p.in_water and l < 16.0: target = p.peer
		elif l < float(d.see) * lerpf(.5, 1.0, p.stealth) * (.55 if p.vel.length() < 1.5 else 1.0): _flee(p.pos)
	if panic <= 0.0 and target == 0:
		var to := (herd.mid as Vector3) + off - c.pos; want = to.limit_length(2.0) * .5
		var b: CreatureBrain = herd.members[randi() % herd.members.size()]
		if b != self and b is BrainFish:
			var s := c.pos - b.c.pos; want += b.v * .15
			if s.length_squared() < .5: want += s.normalized() * .6
	return .25 if m.near(c.pos, 35.0) else .8
func update(dt: float) -> void:
	phase += dt * 3.0; panic -= dt; cd -= dt
	if drift: _float(dt); return
	var sp := vmax * (.45 + .1 * sin(phase)); var go := want
	if panic > 0: sp = vmax * 2.0
	elif target != 0:
		var p := prey()
		if p:
			var to := p.pos + Vector3(off.x * .25, .8 + off.y * .5, off.z * .25) - c.pos; go = to; sp = vmax * 1.9
			if to.length() < 1.1 and cd <= 0: cd = randf_range(.8, 1.4); hurt(p, 1.0, .5); m.send_act(c, "decharge" if d.get("decharge", false) else "bite", p.pos, 1.2); if d.get("decharge", false): cd = 3.0; m.status(p, "choc", .5) # l'anguille foudroie, puis se recharge
			if cd > .5: go = Vector3(sin(phase * 1.3), .1, cos(phase * 1.7))
	if go.length_squared() > .0004: v = v.move_toward(go.normalized() * sp * clampf(go.length() * 1.5, .35, 1.0), vmax * 4.0 * dt)
	var n := c.pos + (v + kb) * dt; kb *= maxf(0.0, 1.0 - 4.0 * dt)
	if m.h(n.x, n.z) > -.45: v = -v; want = flat((herd.home as Vector3) - c.pos).normalized(); n = c.pos
	low = maxf(low, -200.0); n.y = clampf(n.y, low, maxf(top, low)); c.pos = n
	if flat(v).length() > .05: c.yaw = rotate_toward(c.yaw, yaw_of(v), 8.0 * dt)
	c.pitch = lerpf(c.pitch, clampf(atan2(v.y, flat(v).length() + .2), -.6, .6), minf(dt * 5, 1)); c.speed = v.length(); c.st = Creature.St.NAGE; c.apply_pose()
func _float(dt: float) -> void: ## elle pulse : monte, retombe, derive avec sa troupe ; le contact pique
	var pu := maxf(0.0, sin(phase * .55)); var to := (herd.mid as Vector3) + off * 2.0 - c.pos
	v = v.lerp(Vector3(to.x, 0, to.z).limit_length(1.0) * vmax * .35 + Vector3(0, (pu * 1.6 - .62) * vmax * .4 + clampf(to.y * .15, -.2, .2), 0), minf(dt * 1.6, 1.0))
	var n := c.pos + (v + kb) * dt; kb *= maxf(0.0, 1.0 - 4.0 * dt)
	if m.h(n.x, n.z) > -.9: v = -v; n = c.pos
	n.y = clampf(n.y, low, maxf(top, low)); c.pos = n; c.yaw += dt * .15; c.pitch = lerpf(c.pitch, clampf(-v.z * .12, -.3, .3), dt); c.roll = lerpf(c.roll, clampf(v.x * .12, -.3, .3), dt); c.speed = maxf(v.y, 0.0) + .2
	if int(d.dmg) > 0 and cd <= 0.0 and act == "":
		for p: CreaturePrey in m.prey.values():
			if p.in_water and p.pos.distance_to(c.pos) < 1.0 + c.radius + c.height * .35 or (p.in_water and (p.pos + Vector3(0, 1, 0)).distance_to(c.pos) < 1.0 + c.radius): cd = 1.6; hurt(p, 1.0, 2.0); m.send_act(c, "decharge", c.pos, 1.0 + c.radius); if d.get("decharge", false): m.status(p, "choc", .5)
	c.st = Creature.St.NAGE; c.apply_pose()
