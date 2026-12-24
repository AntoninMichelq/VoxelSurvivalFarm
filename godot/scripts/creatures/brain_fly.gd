class_name BrainFly extends CreatureBrain
## Pterosaures et grands insectes : cercles en altitude, cri, pique sur la proie, remontee. projette : souleve sa proie et la lache.
enum Mode {CERCLE, APPROCHE, PIQUE, REMONTE}
var mode := Mode.CERCLE; var v := Vector3.ZERO; var want := Vector3.ZERO
var ang := randf() * TAU; var alt := 18.0; var rad := 22.0; var way := 1.0; var lost := 0.0; var hit := false; var t := 0.0; var low := false; var bas := .7; var shy := false ## ras : vole au ras du sol ; shy : inoffensif
func init() -> void:
	shy = d.get("passive", false)
	way = 1.0 if randf() < .5 else -1.0; low = d.get("ras", false); alt = randf_range(3, 7) if low else randf_range(14, 24) + float(d.h); rad = randf_range(6, 12) if low else randf_range(16, 30)
	c.pos = Vector3(c.pos.x, maxf(m.h(c.pos.x, c.pos.z), 0.0) + alt, c.pos.z); v = c.fwd() * vmax * .6; want = v
func damaged(peer: int, from: Vector3, part: float) -> void:
	if shy: herd.home = (herd.home as Vector3) + flat(c.pos - from).normalized() * 30.0; return
	if m.prey.has(peer) and target == 0: _spot(peer)
	v.y -= part * 6.0
	if mode == Mode.PIQUE and part > .2: mode = Mode.REMONTE; t = 0.0
func bitten(by: Creature) -> void: ## un compagnon l'a blesse : il lui rend ses coups
	if shy: herd.home = (herd.home as Vector3) + flat(c.pos - by.pos).normalized() * 30.0; return
	if target == 0: _spot(-by.id)
	elif target != -by.id and randf() < .4: target = -by.id; lost = 0.0; c.look_at_peer = 0
func heard(p: Vector3, _k: float) -> void:
	if shy: herd.home = (herd.home as Vector3) + flat(c.pos - p).normalized() * 25.0
	elif target == 0: herd.home = p; aware = maxf(aware, .5)
func _spot(peer: int) -> void:
	if lien: return
	target = peer; aware = 1.5; lost = 0.0; mode = Mode.APPROCHE; t = 0.0; cd = randf_range(.4, 1.6); c.look_at_peer = peer
	m.alerted.append(c)
	m.send_act(c, "cry", c.pos, 0); m.event_to(peer, "alerted", {"kind": c.kind, "id": c.id})
	for b in herd.members: if b != self and b is BrainFly and b.target == 0 and b.lien == 0: b._spot(peer)
func think(dt: float) -> float:
	if lien: return .4
	if target == 0:
		if herd.t < m.clock: herd.t = m.clock + randf_range(20, 45); herd.home = (herd.home as Vector3) + Vector3(randf_range(-40, 40), 0, randf_range(-40, 40))
		if shy:
			for p: CreaturePrey in m.prey.values(): if c.pos.distance_to(p.pos) < 9.0: herd.home = p.pos + flat(c.pos - p.pos).normalized() * 34.0
			return .5
		var best := 0.0; var who: CreaturePrey
		for p: CreaturePrey in m.prey.values():
			if p.sheltered or m.clock < c.calme: continue
			var g := perceive(p, PI) # il voit tout d'en haut
			if g > best: best = g; who = p
		if who:
			aware += best * dt * .7 * m.temper
			if aware >= 1.0: _spot(who.peer)
		else:
			aware = maxf(aware - dt * .2, 0); var o := rival(float(d.see) * .5)
			if o and int(o.def.tier) <= int(d.tier) + 1 and o.st != Creature.St.NAGE and randf() < dt * .3 * m.temper: _spot(-o.id)
		return .35
	var q := prey()
	if q == null or c.pos.distance_to(q.pos) > 150.0 or lost > 30.0: _drop(); return .5
	lost = 0.0 if sees(q) and not q.sheltered else lost + dt
	return .15
func _drop() -> void: target = 0; aware = 0.0; mode = Mode.CERCLE; c.look_at_peer = 0; herd.home = c.pos
func update(dt: float) -> void:
	if lien: m.capture.porte(self, dt); return
	cd -= dt; t += dt
	var p := prey(); var g := maxf(m.h(c.pos.x, c.pos.z), 0.0); var sp := vmax * .62
	if p == null and target != 0: _drop()
	match mode:
		Mode.CERCLE, Mode.APPROCHE:
			var ce: Vector3 = p.pos if p else herd.home; var r := rad if p == null else (7.0 if low else 17.0); ang += way * sp / r * dt
			var q := ce + Vector3(cos(ang), 0, sin(ang)) * r; q.y = maxf(m.h(q.x, q.z), 0.0) + (alt if p == null else (4.5 if low else 12.0 + d.h * .5))
			if p: sp = vmax * .85; if p.bete: q.y = maxf(q.y, minf(p.pos.y + (4.0 if low else 9.0), maxf(m.h(q.x, q.z), 0.0) + 32.0)) # une proie qui vole se prend aussi de haut
			want = (q - c.pos).limit_length(sp * 1.2)
			var l := flat(p.pos - c.pos).length() if p else 0.0
			if p and cd <= 0 and lost < .5 and not (int(d.tier) <= 1 and m.fire(p.pos)) and l > (3.5 if low else 9.0) and l < 34.0 and c.pos.y - p.pos.y > (2.0 if low else 5.0):
				mode = Mode.PIQUE; t = 0.0; hit = false; m.send_act(c, "dive", p.pos, 0)
		Mode.PIQUE:
			sp = vmax * (.75 if t < .35 else 1.7) # suspension avant le pique : signal d'esquive
			if p:
				var to := p.pos + Vector3(0, 1.0, 0) + p.vel * clampf(c.pos.distance_to(p.pos) / (vmax * 1.7), 0, 1.2) * .75 - c.pos
				if t < .35: want = Vector3(to.x, 0, to.z).normalized() * sp
				elif not hit: want = to.normalized() * sp
				var l := c.pos.distance_to(p.pos + Vector3(0, 1.0, 0))
				if not hit and l < reach() + .5:
					hit = true
					if not (m.has_builds and m.wall(c.pos, p.pos)): hurt(p, 1.0, 8.0)
				if hit or t > 4.0 or (l < 3.5 and to.dot(v) < 0) or c.pos.y < g + bas + .1: mode = Mode.REMONTE; t = 0.0; want = Vector3(v.x, 0, v.z).normalized() * sp * .7 + Vector3(0, sp * .7, 0)
			else: mode = Mode.CERCLE
		Mode.REMONTE:
			sp = vmax * 1.05; want = Vector3(v.x, 0, v.z).normalized() * sp * .75 + Vector3(0, sp * .55, 0)
			if c.pos.y > g + (4.5 if low else 12.0) or t > 4.0:
				mode = Mode.APPROCHE if p else Mode.CERCLE; cd = float(d.cd) * randf_range(.7, 1.3) / m.temper
				ang = atan2(c.pos.z - (p.pos.z if p else herd.home.z), c.pos.x - (p.pos.x if p else herd.home.x))
	if want.length() > .01: v = v.move_toward(want.normalized() * sp, vmax * (3.2 if mode == Mode.PIQUE else 1.3) * dt)
	kb *= maxf(0.0, 1.0 - 4.0 * dt); c.pos += (v + kb) * dt
	bas = .7 + absf(sin(c.pitch)) * c.rig._size * c.size_ * .5; c.pos.y = maxf(c.pos.y, maxf(m.h(c.pos.x, c.pos.z), 0.0) + bas) # en piquant, le bec passe bien plus bas que les pattes
	var y0 := c.yaw
	if flat(v).length() > .3: c.yaw = rotate_toward(c.yaw, yaw_of(v), 3.5 * dt)
	c.pitch = lerpf(c.pitch, clampf(atan2(v.y, flat(v).length()), -1.1, .8), minf(dt * 5, 1)); c.roll = lerpf(c.roll, clampf(wrapf(c.yaw - y0, -PI, PI) / maxf(dt, .001) * .45, -.9, .9), minf(dt * 3, 1))
	c.speed = v.length(); c.st = Creature.St.PIQUE if mode == Mode.PIQUE and t > .35 else Creature.St.VOL; c.apply_pose()
