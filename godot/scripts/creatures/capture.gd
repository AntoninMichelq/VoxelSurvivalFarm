class_name CreatureCapture extends Node3D
## Betes sauvages qu'on apprivoise : sommeil, bola, curiosite devant la nourriture, bouchees. L'hote decide, tous voient.
## Les jauges vivent dans Game.dressage.etats ; ici elles s'ecoulent, et la bete suit (CreatureBrain.lien).
const LIBRE := 0; const ENTRAVE := 1; const DORT := 2; const ENVOL := 3
const BOLA := 14.0; const HAUT := 2.2 ## duree de la prise ; taille au garrot au-dela de laquelle elle glisse
const REPRISE := 8.0; const BLESSURE := .12 ## secondes sans fleche avant que le sommeil baisse ; part de vie perdue qui reveille
const CALME := 3.0 ## vitesse d'un joueur qui n'effraie pas
const CORDE := "#a8824e"; const PIERRE := ["#8d8a84", "#7b7872", "#99958c"]
var m: Creatures
var _s := {} ## id -> suivi d'une bete : {fleche, qui, nourri, mache, miette, cols, hp, sol, sol_t, vy, corde}
var _zz: Array = []; var _z_mesh: Mesh; var _sync := 0.0; var _q := PhysicsRayQueryParameters3D.new()
func _ready() -> void:
	name = "Capture"; _z_mesh = Formes.garde("zzz", func(): return Formes.Peau.new().tube([Vector3(-.055, .10, 0), Vector3(.06, .10, 0)], [.019, .021], Color("#eef3ff"), 9, 1.0, Vector3.ZERO, 1.0).tube([Vector3(.055, .098, 0), Vector3(-.055, -.028, 0)], [.019, .019], Color("#eef3ff"), 9, 1.0, Vector3.ZERO, 1.0).tube([Vector3(-.06, -.03, 0), Vector3(.06, -.03, 0)], [.021, .019], Color("#eef3ff"), 9, 1.0, Vector3.ZERO, 1.0).fin())
	Game.event.connect(_on_event)
func suivi(id: int) -> Dictionary:
	if not _s.has(id): _s[id] = {"fleche": -99.0, "qui": 0, "nourri": 0, "mache": -99.0, "miette": 0.0, "cols": [], "hp": 0.0, "sol": 0.0, "sol_t": 0.0, "vy": 0.0, "corde": null, "vu": m.clock}
	return _s[id]
# ------------------------------------------------------------------ regles, connues de tous
func duree(c: Creature) -> float: return 55.0 + 14.0 * int(c.def.tier) ## un somme complet
func delai(c: Creature) -> float: return 1.0 + .3 * int(c.def.tier) ## le temps de macher une bouchee
func mache(id: int) -> float: return maxf(0.0, _s[id].mache - m.clock) if _s.has(id) else 0.0 ## secondes avant la prochaine bouchee
func bola_non(c: Creature) -> String: ## "" si une bola peut l'entraver
	if c.def.k in ["swim", "fish"]: return "La bola ne tient pas dans l'eau"
	return "Trop grande pour une bola : endors-la" if float(c.def.h) * (1.35 if c.alpha else 1.0) >= HAUT else ""
static func tenu(peer: int) -> String: ## l'objet qu'un joueur a en main
	if peer == Net.me(): return Game.player.held_id() if Game.player else ""
	var a: Node3D = Game.players_root.avatars.get(peer) if Game.players_root else null
	return a.held if a else ""
## Ce joueur rassure-t-il cette bete ? Lent, une nourriture aimee en main ; ou il vient de la nourrir.
func calme(c: Creature, p: CreaturePrey) -> bool:
	if p.vel.length() > CALME: return false
	if _s.has(c.id) and _s[c.id].nourri == p.peer and m.clock < _s[c.id].mache + 6.0: return true
	var i := tenu(p.peer); return Data.items.has(i) and Game.dressage.gout(c.kind, i) > 0
func appat(c: Creature, r: float, plat := false) -> CreaturePrey: ## le plus proche d'entre eux
	var best: CreaturePrey = null
	for p: CreaturePrey in m.prey.values():
		var v := p.pos - c.pos; if plat: v.y = 0.0
		var l := v.length()
		if l < r and calme(c, p): r = l; best = p
	return best
func bord(p: CreaturePrey, c: Creature) -> Vector3: ## ou un poisson vient chercher sa part : la main du nageur, ou le bord de l'eau
	var a := float(c.id) * 2.4; var q := p.pos + Vector3(cos(a) * .3, .95 + sin(a) * .2, sin(a) * .3) + CreatureBrain.flat(p.forward).normalized() * (.95 + c.radius)
	if p.in_water: return q
	var d := CreatureBrain.flat(c.pos - p.pos).normalized(); q = p.pos
	for i in 14: if m.h(q.x, q.z) > -.8: q += d * .5
	q.y = -.4; return q
# ------------------------------------------------------------------ ce que les operations annoncent (Dressage)
func recu(o: Dictionary) -> void: ## l'etat d'une bete vient de changer
	var c: Creature = m.list.get(o.id)
	if c == null: return
	var s := suivi(o.id)
	if o.has("torp"): # une fleche soporifique
		s.fleche = m.clock; s.qui = o.by
		if o.v.has("dort") and c.st != Creature.St.DORT: m.fx.sommeil(c); c.rig.roar(1.3); c.cry(-7.0, .72)
	elif o.has("t"): # une bola
		s.qui = o.by; _enroule(c, s); Sfx.at("bola_prise", c.pos, 0.0)
func bouchee(c: Creature, o: Dictionary) -> void: ## elle prend, elle mache, les miettes tombent
	var s := suivi(c.id); s.nourri = o.by; s.qui = o.by; s.mache = m.clock + delai(c); s.miette = m.clock + .25; s.cols = _couleurs(o.item)
	if c.st != Creature.St.DORT: c.rig.attack("bite", .5)
	c.mache()
	if c.brain: c.brain.cd = maxf(c.brain.cd, delai(c)) # la gueule pleine, on ne mord pas
func piegee(c: Creature, t: float) -> void: ## hote : machoires refermees sur une patte
	var e: Dictionary = Game.dressage.etats.get(c.id, {}); Net.op("bete_etat", {"id": c.id, "v": {"entrave": maxf(t, e.get("entrave", 0.0))}})
func siffle(peer: int) -> void: ## l'ordre d'un autre joueur s'entend
	var q: Variant = m.peer_pos(peer); if peer != Net.me() and q is Vector3: Sfx.at("sifflet", (q as Vector3) + Vector3(0, 1.6, 0))
func _on_event(n: String, d: Dictionary) -> void:
	if n == "capture": Game.toast.emit(d.t, "mal"); Sfx.play("alerte", -8.0)
# ------------------------------------------------------------------ boucle
func _process(dt: float) -> void:
	if not Game.running or Game.dressage == null: return
	var E: Dictionary = Game.dressage.etats; var hote := Net.is_host(); _sync -= dt; var dire := hote and Net.online and _sync <= 0.0
	if dire: _sync = 4.0
	for id: int in E.keys():
		var c: Creature = m.list.get(id); var e: Dictionary = E[id]; var s := suivi(id)
		if c == null or c.dead or c.is_queued_for_deletion():
			if hote or c != null or m.clock - s.vu > 25.0: E.erase(id)
			continue
		s.vu = m.clock; var mx: float = Game.dressage.torp_max(c)
		if e.dort > 0.0: e.dort = maxf(e.dort - dt, 0.0); e.torp = mx * minf(e.dort / duree(c), 1.0)
		elif e.torp > 0.0 and m.clock - s.fleche > REPRISE: e.torp = maxf(e.torp - mx * dt / 40.0, 0.0)
		e.entrave = maxf(e.entrave - dt, 0.0)
		if hote and c.brain and not Game.dressage.par_id.has(id): _tient(c, e, s)
		if dire and E.has(id) and (e.torp > 0.0 or e.entrave > 0.0): Net.op("bete_etat", {"id": id, "v": e.duplicate()})
	for id: int in _s.keys():
		var s: Dictionary = _s[id]; var c: Creature = m.list.get(id); var e: Dictionary = E.get(id, {})
		if c == null or c.dead: _denoue(s, null); _s.erase(id); continue
		if s.mache > m.clock - .3: _mastique(c, s)
		if s.corde and e.get("entrave", 0.0) <= 0.0: _denoue(s, c)
		elif s.corde: _serre(c, s, e.entrave, dt)
		if e.get("dort", 0.0) > 0.0 and c.st == Creature.St.DORT: _ronfle(c, s)
		elif e.is_empty() and s.mache < m.clock - 8.0: _s.erase(id)
	_flotte_z(dt)
# ------------------------------------------------------------------ hote : le corps suit l'etat
func _tient(c: Creature, e: Dictionary, s: Dictionary) -> void:
	var b := c.brain; var n := DORT if e.dort > 0.0 else ENTRAVE if e.entrave > 0.0 else LIBRE
	if b.lien == ENVOL and n == LIBRE: return
	if n == ENTRAVE and b is BrainLand: b.pris = m.clock + e.entrave
	if n == DORT and c.hp < s.hp - c.max_hp * BLESSURE and b.lien == DORT: e.dort = 0.0; n = ENTRAVE if e.entrave > 0.0 else LIBRE
	if n == b.lien: return
	var avant := b.lien
	if avant == LIBRE or avant == ENVOL: _isole(b)
	b.lien = n; s.vy = 0.0; s.sol_t = 0.0
	if n == DORT: s.hp = c.hp; b.sombre(); return
	var p: CreaturePrey = m.prey.get(s.nourri if s.nourri else s.qui)
	if avant == DORT: # elle ouvre les yeux avant la fin
		Net.op("bete_etat", {"id": c.id, "v": {"torp": 0.0, "dort": 0.0, "conf": e.conf * 2.0 / 3.0}})
		if s.nourri and e.conf > 0.0: Net.event(s.nourri, "capture", {"t": "%s se réveille !" % c.title()})
	if n == ENTRAVE:
		if avant == LIBRE:
			if not b is BrainLand: b.sombre()
			elif b.act != "stun": b.clouer(e.entrave)
			if b is BrainLand and not b.passive and p and b.target == 0: b.spot(p.peer, true)
		return
	if b is BrainFly: b.lien = ENVOL; return # d'abord reprendre de la hauteur
	_libre(c, p)
func _libre(c: Creature, p: CreaturePrey) -> void:
	c.brain.lien = LIBRE; c.brain.eveil(p if p and p.pos.distance_to(c.pos) < 70.0 else null); suivi(c.id).nourri = 0
func _isole(b: CreatureBrain) -> void: ## oiseaux et poissons : le meneur endormi ne fige pas les autres
	if not b.c.def.k in ["bird", "fish"] or b.herd.members.size() < 2: return
	b.herd.members.erase(b); b.herd = b.herd.duplicate(); b.herd.members = [b]
## Betes des airs et des eaux, endormies ou entravees : elles se posent, elles flottent.
func porte(b: CreatureBrain, dt: float) -> void:
	b.cd -= dt; b.kb = Vector3.ZERO
	if b.c.def.k in ["swim", "fish"]: _derive(b, dt)
	elif b.lien == ENVOL: _decolle(b, dt)
	else: _descend(b, dt)
func _derive(b: CreatureBrain, dt: float) -> void: ## remonte doucement et flotte sur le flanc
	var c := b.c; var gros := b is BrainSea; b.v *= exp(-1.1 * dt); var n := c.pos + Vector3(b.v.x, 0, b.v.z) * dt; var haut: float
	if gros: haut = b._clamp_y(c.pos, 0.0)
	else: b._band(); haut = b.top
	if m.h(n.x, n.z) > (-b.thick * 1.6 if gros else -.5): n = c.pos; b.v = Vector3.ZERO
	n.y = move_toward(c.pos.y, haut + sin(m.clock * .9 + c.id) * minf(.05, c.height * .1), (1.5 if gros else .8) * dt)
	c.pos = n; var cote := 1.0 if c.id % 2 else -1.0
	c.pitch = lerpf(c.pitch, 0.0, minf(dt * 1.5, 1.0)); c.roll = lerpf(c.roll, cote * (.5 if gros or c.def.get("derive", false) else .2 if c.rig._corps in ["raie", "recule"] else 1.3) + sin(m.clock * .7 + c.id) * .06, minf(dt * 1.2, 1.0))
	c.yaw += dt * .008 * cote; c.speed = 0.0; c.st = Creature.St.DORT; c.apply_pose()
func _sol(b: CreatureBrain, s: Dictionary) -> float: ## sol, toit ou surface de l'eau sous une bete ailee
	var c := b.c; var g := m.h_exact(c.pos.x, c.pos.z); var pattes := c.rig._legh * c.size_
	if g < -pattes * .5: return maxf(g, -.02 - pattes * (.42 if b.lien == DORT else .8)) # le ventre flotte
	if m.has_builds and m.clock > s.sol_t:
		s.sol_t = m.clock + .15; s.toit = -INF; _q.collision_mask = 2; _q.from = c.pos + Vector3(0, .6, 0); _q.to = Vector3(c.pos.x, g, c.pos.z)
		var r := get_world_3d().direct_space_state.intersect_ray(_q); if r: s.toit = r.position.y
	return maxf(g, s.get("toit", -INF)) if m.has_builds else g
func _descend(b: CreatureBrain, dt: float) -> void:
	var c := b.c; var s := suivi(c.id); var h := c.pos.y - _sol(b, s); var pattes := c.rig._legh * c.size_; var dort := b.lien == DORT
	if h > pattes * 1.15 + .12: # encore en l'air
		if dort: # plane en spirale, de plus en plus bas
			var w := clampf(h / 5.0, .15, 1.0); c.yaw += (.7 if c.id % 2 else -.7) * w * dt; s.vy = move_toward(s.vy, -clampf(h * 1.1, 1.4, 8.0), 9.0 * dt)
			c.pos += (c.fwd() * minf(b.vmax * .5, 6.0) * w + Vector3(0, s.vy, 0)) * dt; c.pitch = lerpf(c.pitch, -.22 * w, minf(dt * 3.0, 1.0)); c.roll = lerpf(c.roll, (.3 if c.id % 2 else -.3) * w, minf(dt * 3.0, 1.0)); c.speed = 4.0
		else: # les ailes prises, elle tombe en se debattant
			s.vy = maxf(s.vy - 13.0 * dt, -15.0); c.pos.y += s.vy * dt; c.roll = sin(m.clock * 13.0) * .5; c.pitch = lerpf(c.pitch, -.5, minf(dt * 4.0, 1.0)); c.speed = 1.0
		c.st = Creature.St.VOL
	else:
		if s.vy < -9.0: m.send_act(c, "affut", c.pos, 0.0)
		s.vy = 0.0; c.pos.y -= clampf(h, -maxf(pattes, .3) * 5.0 * dt, maxf(pattes, .3) * 5.0 * dt)
		c.pitch = lerpf(c.pitch, 0.0, minf(dt * 7.0, 1.0)); c.roll = lerpf(c.roll, 0.0, minf(dt * 7.0, 1.0)); c.speed = 0.0; c.st = Creature.St.DORT if dort else Creature.St.GUET
		if not dort: _debat(b, dt)
	c.apply_pose()
func _debat(b: CreatureBrain, dt: float) -> void: ## clouee au sol, elle se tortille et mord devant elle
	var c := b.c; var t := m.clock * 1.4 + c.id; c.roll = sin(t * 17.0) * .10 * maxf(0.0, sin(t * 2.1)); c.yaw += sin(t * 9.0) * .8 * maxf(0.0, sin(t * 2.1)) * dt
	if int(c.def.dmg) == 0 or b.cd > 0.0: return
	for p: CreaturePrey in m.prey.values():
		var to := p.pos - c.pos; if to.length() > b.reach() + .5 or absf(wrapf(CreatureBrain.yaw_of(to) - c.yaw, -PI, PI)) > .9: continue
		b.cd = float(c.def.cd) * 1.3; m.send_act(c, "bite", p.pos, .45); b.hurt(p, .7, 1.5); return
func _decolle(b: CreatureBrain, dt: float) -> void: ## BrainFly vole au moins a cette hauteur : elle y monte avant de reprendre la chasse
	var c := b.c; var s := suivi(c.id); var h := c.pos.y - _sol(b, s); s.vy = move_toward(s.vy, 4.5 + c.rig._legh * c.size_ * 3.0, 14.0 * dt)
	c.pos += (c.fwd() * minf(s.vy, 4.0) + Vector3(0, s.vy, 0)) * dt; c.pitch = lerpf(c.pitch, .35, minf(dt * 4.0, 1.0)); c.roll = lerpf(c.roll, 0.0, minf(dt * 4.0, 1.0)); c.speed = 3.0; c.st = Creature.St.VOL; c.apply_pose()
	if h > .9 + .36 * c.rig._size * c.size_: b.v = c.fwd() * 4.0 + Vector3(0, s.vy, 0); _libre(c, m.prey.get(s.nourri if s.nourri else s.qui))
# ------------------------------------------------------------------ bola : trois pierres au bout de cordes
static func bola() -> Node3D: ## noeud central et trois brins ; bras(n, angle) les leve ou les laisse pendre
	var n := Node3D.new(); n.add_child(_piece(Formes.garde("bola_noeud", func(): return Formes.Peau.new().boule(Vector3.ZERO, .028, Color("#6e5230"), 10).fin())))
	for i in 3:
		var a := Node3D.new(); a.rotation.y = TAU * i / 3; var b := Node3D.new(); a.add_child(b); n.add_child(a); var l := PackedVector3Array()
		for j in 8: l.append(Vector3(0, .005 * (j % 2), -.02 - .04 * j))
		b.add_child(_piece(Formes.garde("bola%d" % i, func(): return _pierre(Formes.Peau.new().tube(l, [.011, .010, .011, .010, .011, .010, .011, .010], Color(CORDE), 8), Vector3(0, 0, -.36), .062, i).fin())))
	return n
static func _piece(m: Mesh) -> MeshInstance3D: var n := MeshInstance3D.new(); n.mesh = m; n.material_override = Models.mat; return n
static func _pierre(p: Formes.Peau, o: Vector3, g: float, i: int) -> Formes.Peau: ## galet dodu ceint d'une corde
	return p.boule(o, g, Color(PIERRE[i]), 12).boule(o + Vector3(g * .3, g * .22, g * .1), g * .78, Color(PIERRE[(i + 1) % 3]), 10).tube([o - Vector3(0, g * .1, 0), o + Vector3(0, g * .1, 0)], [g * 1.07, g * 1.07], Color(CORDE), 14, 1.0, Vector3.ZERO, 0.0, 1)
static func bras(n: Node3D, angle: float, rayon := 1.0) -> void: ## 0 : a plat, -PI/2 : pendants
	for i in 3: var b: Node3D = n.get_child(i + 1).get_child(0); b.rotation.x = angle; b.scale = Vector3(1, 1, rayon)
## Autour des pattes : une boucle de corde par tour, et les pierres qui finissent leur course contre elle.
func _enroule(c: Creature, s: Dictionary) -> void:
	_denoue(s, null); var r := c.rig; var lo := Vector2(INF, INF); var hi := Vector2(-INF, -INF); var y := .0
	var avant := r._legs.filter(func(l: CreatureRig.Leg) -> bool: return l.front); var l: Array = avant if avant.size() == 2 and not r._insect else r._legs
	var gr := 0.0; var ny := 0.0 # epaisseur d'une patte, hauteur du noeud : a la cheville
	for g: CreatureRig.Leg in l:
		var k := g.ank * .85 if g.ank.y > .04 else Vector3.ZERO; var q := Vector2(g.foot.x + k.x, g.foot.z + k.z); lo = lo.min(q); hi = hi.max(q); y = maxf(y, g.hip.y); ny = maxf(ny, k.y)
		for x: Node3D in [g.b, g.c]: if x is MeshInstance3D and (x as MeshInstance3D).mesh: gr = maxf(gr, minf((x as MeshInstance3D).mesh.get_aabb().size.x, r._hip * .4) * .5)
	var ep := clampf(r._hip * .05, .026, .10)
	if l.is_empty() or r._plan == 2 or r._corps == "serpent": # ailes, ou corps sans pattes : la corde ceint le corps
		var bb: AABB = (r._body as MeshInstance3D).get_aabb() if r._body is MeshInstance3D else AABB(Vector3(-.1, 0, -.1), Vector3(.2, .2, .2)); lo = Vector2(-bb.size.x * .42, -bb.size.z * .22); hi = Vector2(bb.size.x * .42, bb.size.z * .22); y = maxf(r._legh + bb.size.y * .1, .05) * 3.4 if r._plan == 2 else bb.size.y * 1.4; ep = clampf(bb.size.y * .1, .02, .12)
	var ce := (lo + hi) * .5; var ax := (hi - lo) * .5 + Vector2(gr + ep * .8, gr * 1.3 + ep * .8); var o := Node3D.new(); o.position = Vector3(ce.x, ny if ny > 0.0 else y * .30, ce.y); r.add_child(o)
	var tours := []
	for t in 3: # trois tours, legerement decales
		var q := []; var e := []; var n := clampi(int((ax.x + ax.y) * 3.2 / maxf(ep, .03)), 16, 32)
		for i in n + 1: var a := TAU * i / n; q.append(Vector3(cos(a) * ax.x, ep * .18 * float(i % 2), sin(a) * ax.y)); e.append(ep * (.56 if i % 2 else .48))
		var w := _piece(Formes.Peau.new().tube(q, e, Color(CORDE), 7, 1.0, Vector3.UP, 0.0, 1).fin()); w.position.y = (t - 1) * ep * 1.4; w.rotation = Vector3([.10, -.13, .05][t], 0, [-.08, .06, .14][t]); w.scale = Vector3.ONE * .01; o.add_child(w); tours.append(w)
	var pierres := []
	for i in 3:
		var g := ep * 3.4; var w := _piece(_pierre(Formes.Peau.new(), Vector3.ZERO, g * .58, i).tube([Vector3(0, g * .5, 0), Vector3(0, g * 1.35, 0)], [ep * .3, ep * .3], Color(CORDE), 7).fin()); o.add_child(w); pierres.append(w)
	s.corde = o; s.corde_t = 0.0; s.ax = ax; s.tours = tours; s.pierres = pierres; s.ep = ep
func _serre(_c: Creature, s: Dictionary, reste: float, dt: float) -> void:
	s.corde_t += dt; var t: float = s.corde_t; var u := clampf(t / .55, 0.0, 1.0); var lache := clampf(1.0 - reste / 2.0, 0.0, 1.0) # les tours cedent sur la fin
	var tr := sin(m.clock * 1.4 * 9.0) * maxf(0.0, sin(m.clock * 2.9)) * (.5 + lache)
	for i in 3:
		var w: Node3D = s.tours[i]; var k := smoothstep(i * .25, i * .25 + .45, u) * (1.0 + .10 * lache * (i + 1) + .02 * tr); w.scale = Vector3(maxf(k, .01), 1.0 if k > .02 else .01, maxf(k, .01)); w.position.y = (i - 1) * s.ep * (1.4 + 1.5 * lache) + tr * s.ep * .15
		var a := TAU * i / 3.0 + (1.0 - pow(1.0 - u, 2.2)) * TAU * 2.2; var r := lerpf(2.6, 1.12, 1.0 - pow(1.0 - u, 2.0)); var p: Node3D = s.pierres[i]; var pend := smoothstep(.85, 1.0, u)
		p.position = Vector3(cos(a) * s.ax.x * r, -pend * s.ep * 2.8 + tr * s.ep * .2, sin(a) * s.ax.y * r); p.rotation = Vector3(tr * .35, -a, lerpf(1.3, sin(m.clock * 3.0 + i * 2.0) * .12 + tr * .3, pend))
func _denoue(s: Dictionary, c: Creature) -> void: ## la corde cede
	if s.corde == null: return
	if is_instance_valid(s.corde):
		if c: m.fx.burst((s.corde as Node3D).global_position, [m.fx.lin(CORDE), m.fx.lin(PIERRE[0]), m.fx.lin("8f6c3e")], 16, s.ep * .8, 2.2); Sfx.at("equipe_cuir", c.pos, 4.0, .8)
		s.corde.queue_free()
	s.corde = null
# ------------------------------------------------------------------ bouchees et sommeil, a l'image
func _mastique(c: Creature, s: Dictionary) -> void:
	var r: float = s.mache - m.clock
	if r <= 0.0: c.rig.open_jaw(0.0); return
	c.rig.open_jaw((.24 + .22 * sin(m.clock * 10.0)) * smoothstep(0.0, .3, r))
	if m.clock < s.miette: return
	s.miette = m.clock + .32; var g := clampf(c.height * .022, .018, .06); var o := c.head_pos() + c.fwd() * minf(c.radius * .2, .5) - Vector3(0, minf(c.height * .05, .25), 0)
	m.fx.burst(o, s.cols, 8, g, 1.2, c.fwd() * .25)
	if int(s.miette * 3.0) % 2 == 0: c.mache(-9.0)
func _couleurs(item: String) -> Array: ## quelques teintes de l'aliment
	var r := []; var mesh: Mesh = Models.mesh("items/" + item) if Models.has("items/" + item) else null
	var k: Variant = mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR] if mesh and mesh.get_surface_count() else null
	if k: for i in 5: r.append(k[randi() % k.size()])
	return r if r else [m.fx.lin("c9a05a"), m.fx.lin("8f5f34")]
func _ronfle(c: Creature, s: Dictionary) -> void: ## de petits z montent de la tete
	if m.clock < s.get("z", 0.0) or c._cam_d > 40.0 or not c.visible: return
	s.z = m.clock + 1.5; var n := MeshInstance3D.new(); n.mesh = _z_mesh; n.material_override = Models.mat; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n)
	var h := c.head_pos() + Vector3(0, .12 + c.height * .06, 0); n.position = h; n.scale = Vector3.ONE * .01; _zz.append([n, 0.0, h, clampf(.55 + c.height * .22, .6, 2.2), randf_range(-.6, .6)])
func _flotte_z(dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	for i in range(_zz.size() - 1, -1, -1):
		var z: Array = _zz[i]; z[1] += dt; var u: float = z[1] / 2.2; var n: Node3D = z[0]
		if u >= 1.0: n.queue_free(); _zz.remove_at(i); continue
		var k: float = z[3] * smoothstep(0.0, .2, u) * (1.0 - smoothstep(.6, 1.0, u)); n.position = z[2] + Vector3(0, u * z[3] * .8, 0) + (cam.global_basis.x * sin(u * 5.0 + z[4]) * .12 * z[3] if cam else Vector3.ZERO)
		n.basis = (cam.global_basis if cam else Basis.IDENTITY).rotated((cam.global_basis.z if cam else Vector3.BACK).normalized(), z[4] * .5).scaled(Vector3.ONE * maxf(k, .01))
