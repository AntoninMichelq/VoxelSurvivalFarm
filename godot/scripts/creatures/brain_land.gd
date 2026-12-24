class_name BrainLand extends CreatureBrain
## Betes terrestres : errance en troupeau, reperage, cri, poursuite acharnee, encerclement, assauts, siege des murs.
## Aptitudes portees par les donnees (creatures.json) : leap, charge, spit, tailhit, stomp, roar, swim, embuscade (herbe|eau), perche, meute,
## troupeau, grippe, saigne, venin, souffle (givre|braise), renfort, projette, effroi, regime (carni chasse les autres betes).
enum Mode {REPOS, ERRANCE, GUET, ENQUETE, CHASSE, RECHERCHE, FUITE, AFFUT, PERCHE, PREDATION, REPAS}
var mode := Mode.ERRANCE; var mode_t := 0.0
var dest := Vector3.ZERO; var last_seen := Vector3.ZERO; var last_vel := Vector3.ZERO; var lost := 0.0; var visible := false
var side := 1.0; var slot := 0; var orbit_t := 0.0; var special := 0.0; var roar_t := 12.0; var no_progress := 0.0; var best_d := INF
var free := INF ## distance libre devant (mur)
var yr := 0.0; var air := false; var air_u := 0.0; var air_v := Vector3.ZERO; var air_h := 0.0; var air_y0 := 0.0
var swims := false; var passive := false; var wade := 0.5; var shore := false; var sep := Vector3.ZERO
var turn := 3.0; var accel := 8.0; var tilt_t := 0.0; var want_pitch := 0.0; var want_roll := 0.0; var gy := 0.0; var slope := 0.0
var searcher := 0; var stuck := 0.0; var ledge := 0.0; var fear := Vector3.ZERO; var clear := true; var tier := 0; var flank := 0.0; var engaged := false; var calm_t := 0.0
var siege := 0.0; var by_wall := false; var detour := 0.0 ## temps passe a chercher l'entree
var hide := ""; var lair := Vector3.ZERO; var rustle := 0.0; var patience := 0.0; var boost := 0.0; var sprung := false ## affut
var perched := false; var perch := {} ## arbre occupe
var foe: Creature; var quarry: BrainLand; var hunger := randf_range(20, 80) ## vie entre betes
var held := 0; var grab_hp := 0.0; var tick := 0.0; var special_g := randf_range(1, 4); var called := false; var herded := false; var breath := 0
var pris := 0.0; var wary := 0.0 ## clouee par un piege jusqu'a cet instant ; lassitude au bord d'un brasero
var act_dir := Vector3.ZERO ## en selle : ou vise le cavalier
var tour := 0.0; var duel := 0.0; var retour := 0 ## pas de changement de proie avant cet instant ; duree d'un combat entre betes ; joueur delaisse pour un compagnon
var tease := randf() * TAU ## place dans la ronde
func init() -> void:
	tier = int(d.tier); swims = d.get("swim", false); passive = d.get("passive", false)
	wade = clampf(c.height * .35, .15, 1.1); turn = clampf(5.2 - c.height * .85, 1.7, 5.0); accel = clampf(vmax * (2.2 - c.height * .3), 5.0, 16.0)
	side = 1.0 if randf() < .5 else -1.0; gy = m.h(c.pos.x, c.pos.z); dest = c.pos; mode_t = randf_range(1, 5); special = randf_range(.5, 2.5); roar_t = randf_range(6, 14)
	if d.get("charge", false) and d.get("troupeau", false): special *= .6 # la charge de front vient avant le contact
	if randf() < .4: mode = Mode.REPOS
	hide = d.get("embuscade", "herbe" if c.alpha and c.variant == 2 else "")
	breath = {"givre": 0, "braise": 1}.get(d.get("souffle", ""), -1)
	if allie or herd.has("call"): return
	if d.get("perche", false) and _climb(): return
	if hide != "" and randf() < .8: _hide()
func set_mode(x: Mode, t := 0.0) -> void:
	if mode == Mode.CHASSE and x != Mode.CHASSE: target = 0; engaged = false; siege = 0.0
	mode = x; mode_t = t; stealthy = x in [Mode.AFFUT, Mode.PERCHE]
# --- reflexion
func think(dt: float) -> float:
	if lien == 2: return .4
	mode_t -= dt; special -= dt; special_g -= dt; boost -= dt; shore = false
	if mode in [Mode.AFFUT, Mode.PERCHE]: return _ambush(dt)
	_separate()
	if passive: return _think_passive(dt)
	if mode != Mode.CHASSE: _watch(dt)
	match mode:
		Mode.FUITE:
			var away := flat(c.pos - fear).normalized()
			_go(c.pos + (away if away != Vector3.ZERO else c.fwd()).rotated(Vector3.UP, sin(m.clock * 1.3 + c.id) * .5) * 10.0, vmax)
			if is_instance_valid(foe) and not foe.dead and cd <= 0.0 and act == "" and not m.intouchable(foe) and c.pos.distance_to(foe.pos) < reach() + foe.radius * .5 and randf() < .3:
				want_yaw = yaw_of(foe.pos - c.pos); begin("maul", .4, .9, Vector3.ZERO, d.get("coup", "bite")) # une proie acculee rend les coups
			if mode_t <= 0: set_mode(Mode.ERRANCE, 10.0); foe = null
			return .2
		Mode.PREDATION: return _prey_on(dt)
		Mode.REPAS:
			want_spd = 0.0
			if mode_t <= 0: set_mode(Mode.ERRANCE, 15.0); _roam()
		Mode.REPOS:
			want_spd = 0.0
			if mode_t <= 0:
				if hide != "" and randf() < .5 and _hide(): return .3
				set_mode(Mode.ERRANCE, randf_range(8, 22) * (2.0 if m.night else 1.0)); _roam()
		Mode.ERRANCE:
			var to := flat(dest - c.pos)
			if to.length() < 2.0 + c.radius or mode_t <= 0:
				if randf() < (.15 if m.night else .45): set_mode(Mode.REPOS, randf_range(3, 11))
				else: mode_t = randf_range(8, 20); _roam()
			_go(dest, vmax * .27)
		Mode.GUET:
			want_spd = 0.0; want_yaw = yaw_of(last_seen - c.pos)
			if mode_t <= 0: set_mode(Mode.ENQUETE, 12.0)
		Mode.ENQUETE:
			_go(last_seen, vmax * .5)
			if flat(last_seen - c.pos).length() < 3.0 + c.radius or mode_t <= 0: set_mode(Mode.RECHERCHE, randf_range(6, 11)); dest = c.pos
		Mode.RECHERCHE:
			if flat(dest - c.pos).length() < 2.0 + c.radius or stuck > .8:
				var a := randf() * TAU; dest = last_seen + Vector3(cos(a), 0, sin(a)) * randf_range(4, 15); stuck = 0.0
			_go(dest, vmax * .55)
			if mode_t <= 0: set_mode(Mode.ERRANCE, 15.0); herd.home = c.pos; _roam()
		Mode.CHASSE: return _hunt(dt)
	if mode in [Mode.REPOS, Mode.ERRANCE] and tier > 0 and aware < .05 and d.get("regime", "") == "carni":
		hunger -= dt
		if hunger <= 0.0:
			hunger = randf_range(6, 12); quarry = m.victim(self) if m.hunts < 3 else null
			if quarry: set_mode(Mode.PREDATION, 16.0); begin("cry", 0.0, .4, quarry.c.pos, "cry"); return .1
	return .22 if aware > .05 else (.35 if m.near(c.pos, 70.0) else .8)
func _watch(dt: float) -> void: ## vue + ouie sur chaque joueur
	var best := 0.0; var who: CreaturePrey = null
	for p: CreaturePrey in m.prey.values():
		if c.pos.distance_squared_to(p.pos) > 8100.0: continue
		var g := perceive(p, 1.35 if d.k == "biped" else 1.75)
		if mode == Mode.REPOS: g *= .7
		elif mode in [Mode.REPAS, Mode.PREDATION]: g *= .55 # occupee : le moment de filer
		if g > best: best = g; who = p
	if who:
		aware += best * dt * m.temper; last_seen = who.pos; last_vel = who.vel
		if aware >= 1.0: spot(who.peer, true)
		elif aware > .3 and mode in [Mode.REPOS, Mode.ERRANCE]: set_mode(Mode.GUET, randf_range(.8, 1.8))
	elif not _flaire(dt): aware = maxf(aware - dt * .15, 0.0)
	c.look_at_peer = who.peer if who and aware > .3 else 0
## Un carnivore s'en prend aussi aux compagnons, s'ils ne sont pas trop gros pour lui et pour sa meute.
func _flaire(dt: float) -> bool:
	if d.get("regime", "") != "carni" or m.clock < c.calme or mode in [Mode.REPAS, Mode.PREDATION, Mode.FUITE]: return false
	var bd := float(d.see) * .5; var qui: CreaturePrey = null
	for a in m.allies:
		if int(a.d.tier) > tier + (1 if herd.members.size() > 2 else 0) or (a.d.k in ["fly", "bird"] and a.c.pos.y - a.c.height > c.pos.y + 1.0) or a.d.k in ["swim", "fish"]: continue
		var l := c.pos.distance_to(a.c.pos)
		if l < bd: var q := m.bete(a.c.id); if q and (l < 5.0 or m.line_of_sight(c, q, l)): bd = l; qui = q
	if qui == null: return false
	aware += dt * (.5 + .8 * (1.0 - bd / float(d.see))); last_seen = qui.pos; last_vel = qui.vel
	if aware >= 1.0: spot(qui.peer, true)
	return true
func spot(peer: int, loud: bool) -> void: ## vu ! cri d'alerte puis curee ; peer < 0 : une bete
	var p := m.cible(peer)
	if p == null or passive or (peer > 0 and m.clock < c.calme): return
	var fresh := mode != Mode.CHASSE; stealthy = false; quarry = null; foe = null
	target = peer; aware = 1.5; lost = 0.0; visible = true; last_seen = p.pos; last_vel = p.vel; set_mode(Mode.CHASSE); best_d = INF; no_progress = 0.0; c.look_at_peer = peer
	if not fresh: return
	slot = 0; tour = m.clock + 2.5; duel = 0.0
	for b in m.brains: if b != self and b is BrainLand and b.target == peer and b.c.kind == c.kind: slot += 1
	flank = [0.0, 1.0, -1.0, 1.7, -1.7, 2.4][slot % 6] * randf_range(.8, 1.1)
	m.alerted.append(c)
	if c.alpha and c.variant == 2: loud = false # l'alpha des ombres attaque sans prevenir sa proie, mais ses yeux luisent
	if loud and act == "" and tier > 0 or (loud and act == "" and randf() < .5):
		var big: bool = d.get("roar", false)
		want_yaw = yaw_of(p.pos - c.pos); begin("cry", 0.0, 1.5 if big else clampf(.35 + tier * .12, .35, .8), p.pos, "roar" if big else "cry")
		if big: m.shake_at(c.pos, 60.0, .9); roar_t = randf_range(13, 20)
	m.event_to(peer, "alerted", {"kind": c.kind, "id": c.id})
	if loud: m.call_pack(self, peer)
func heard(p: Vector3, k: float) -> void:
	if lien == 2 or (m.clock < c.calme and not passive): return
	if passive: fear = p; set_mode(Mode.FUITE, 4.0); return
	if mode == Mode.CHASSE: return
	if mode in [Mode.AFFUT, Mode.PERCHE]: patience += 3.0; return
	aware = maxf(aware, minf(.35 + k * .5, .9)); last_seen = p
	set_mode(Mode.GUET, randf_range(.3, .9)); next_think = 0.0
func damaged(peer: int, from: Vector3, part: float) -> void:
	if lien == 2: return
	if passive:
		fear = from
		for b in herd.members: if b is BrainLand: b.fear = from; b.set_mode(Mode.FUITE, 7.0); b.next_think = 0.0
		return
	c.calme = 0.0
	if m.prey.has(peer) and mode != Mode.CHASSE: spot(peer, false); m.call_pack(self, peer); next_think = 0.0
	elif m.prey.has(peer) and peer != target and randf() < .5: target = peer
	var k := clampf(part * 9.0, 0.0, 6.0) / (1.0 + tier * .35)
	if from != Vector3.ZERO and not perched: kb = flat(c.pos - from).normalized() * k
	if act == "call" and part > .04: act = "stun"; act_t = 0.0; act_end = .9; called = randf() < .5; return # l'appel est coupe net
	if part > .28 and tier <= 2 and act in ["bite", "claw", "cry", ""]: act = "stun"; act_t = 0.0; act_end = .35
## Mordue par une autre bete. Un compagnon : la meute riposte. Une sauvage : les faibles fuient en troupeau, les herbivores adultes font front.
func bitten(by: Creature) -> void:
	if perched or lien == 2: return
	if mode == Mode.PREDATION and by.brain is BrainLand and not by.brain.allie and c.hp > c.max_hp * .4: quarry = by.brain; mode_t = maxf(mode_t, 10.0); return # sa proie lui tient tete
	var ami := by.brain != null and by.brain.allie; var fort: bool = not passive and (tier >= int(by.def.tier) or c.height > by.height * .75 or herd.members.size() > 2 or c.alpha)
	if passive or (not ami and (not fort or d.get("regime", "") != "herbi")) or (ami and not fort and tier <= int(by.def.tier) - 2) or (mode != Mode.CHASSE and c.hp < c.max_hp * .2 and not c.alpha):
		if mode == Mode.CHASSE and target > 0: return # rien ne la detourne d'un joueur
		stealthy = false; foe = by
		_disperse(by, false); return
	if target == -by.id: return
	c.calme = 0.0
	if mode == Mode.CHASSE:
		var p := prey()
		if p and (m.clock < tour or ecart(p) < flat(by.pos - c.pos).length() * (.9 if target > 0 else .6)): return
	retour = target if target > 0 else retour
	var neuf := mode != Mode.CHASSE; spot(-by.id, false)
	if target == -by.id: tour = m.clock + 3.0; best_d = INF; no_progress = 0.0; next_think = 0.0
	if neuf and ami: m.call_pack(self, -by.id)
	elif neuf: _disperse(by, true) # une adulte fait front, les autres s'eloignent
func _disperse(by: Creature, sauf_moi: bool) -> void:
	for b in herd.members: if b is BrainLand and b.mode != Mode.CHASSE and not b.perched and not (sauf_moi and b == self): b.fear = by.pos; b.set_mode(Mode.FUITE, 5.0); b.next_think = 0.0; b.foe = by
func effraye(p: Vector3, t: float) -> void: ## un cri terrible
	if perched or lien != 0 or held != 0 or act == "leap": return
	stealthy = false; act = ""; fear = p; foe = null; c.calme = maxf(c.calme, m.clock + t); set_mode(Mode.FUITE, t); aware = 0.0; next_think = 0.0; c.look_at_peer = 0
func assomme(t: float) -> void: act = "stun"; act_t = 0.0; act_end = t; air = false
## Machoires refermees sur une patte : clouee sur place, etourdie d'abord, puis elle mord ce qui passe a portee.
func trap(t: float) -> void: clouer(t); m.capture.piegee(c, t)
func sombre() -> void:
	super(); held = 0; quarry = null; foe = null; sprung = false; herded = false; engaged = false; siege = 0.0; sep = Vector3.ZERO; mode = Mode.REPOS; mode_t = 6.0; want_spd = 0.0
	if air: act = "leap"; act_t = 1.0
	elif perched: _fall_off()
func eveil(p: CreaturePrey) -> void:
	pris = 0.0; next_think = 0.0
	if p and not passive: spot(p.peer, true)
	elif p: super(p)
	else: set_mode(Mode.GUET, 1.2)
func clouer(t: float) -> void:
	if held != 0: _release(m.cible(held))
	pris = m.clock + t; act = "stun"; act_t = 0.0; act_end = minf(t, 1.1); sprung = false; herded = false; spd = 0.0
func _prey_on(_dt: float) -> float: ## poursuite d'une autre bete
	if quarry == null or not is_instance_valid(quarry.c) or quarry.c.dead or (quarry.mode == Mode.CHASSE and quarry.target != -c.id) or mode_t <= 0.0 or c.pos.distance_to(quarry.c.pos) > 65.0:
		if quarry and is_instance_valid(quarry.c) and quarry.c.dead: set_mode(Mode.REPAS, randf_range(9, 16)); hunger = randf_range(90, 170)
		else: set_mode(Mode.ERRANCE, 12.0); hunger = randf_range(25, 60); _roam()
		quarry = null; return .3
	var l := flat(quarry.c.pos - c.pos).length()
	if l < 16.0 and not quarry.mode in [Mode.FUITE, Mode.CHASSE]: quarry.fear = c.pos; quarry.set_mode(Mode.FUITE, 5.0); quarry.next_think = 0.0
	if act != "": return .12
	_go(quarry.c.pos + quarry.c.fwd() * quarry.spd * clampf(l / maxf(vmax, 1.0) * .5, 0.0, .8), vmax * 1.04)
	if l < reach() + quarry.c.radius * .5 and cd <= 0.0: foe = quarry.c; begin("maul", .26 + tier * .04, .7 + tier * .06, Vector3.ZERO, d.get("coup", "bite"))
	return .14
# --- affut : tapie dans les hautes herbes, sous l'eau ou agrippee a un tronc. Le froissement, les bulles ou les feuilles qui tombent la trahissent.
func _hide() -> bool:
	var best := Vector3.INF; var bs := .42
	for i in 9:
		var a := randf() * TAU; var r := 0.0 if i == 0 else randf_range(4, 22); var q := c.pos + Vector3(cos(a), 0, sin(a)) * r; var y := m.h(q.x, q.z)
		var s := 0.0
		if hide == "eau": # assez d'eau pour y disparaitre, mais pres de la rive : dans le profond elle flotte entre deux eaux
			var e := -y - maxf(c.height * .8, .7)
			if swims and y < -.35: s = maxf(1.0 - absf(e) * .5, .5) if e < 0.0 else maxf(1.0 - e * .08, .5)
		elif y > .2: s = m.cover(q)
		if s > bs + .05: bs = s; best = Vector3(q.x, y, q.z)
	if best == Vector3.INF: return false
	lair = best; set_mode(Mode.AFFUT, randf_range(45, 110)); patience = 0.0; stealthy = true; return true
func _climb() -> bool:
	var bd := 18.0
	for e: Dictionary in m.trees(c.pos, 16.0):
		if float(e.h) < 4.5 or float(e.r) > 1.4: continue
		var l := c.pos.distance_to(e.pos)
		if l < bd: bd = l; perch = e
	if perch.is_empty(): return false
	perched = true; stealthy = true; patience = 0.0; set_mode(Mode.PERCHE, 9999.0); perch.y = minf(float(perch.h) * .5, 5.2); return true
func _ambush(dt: float) -> float:
	var p := m.nearest(c.pos, 55.0); rustle -= dt; want_spd = 0.0
	if mode == Mode.PERCHE:
		if randf() < .1 and not m.standing(perch.id): _spring(p); return .2 # l'arbre est tombe
		if p == null: return .8
	elif flat(lair - c.pos).length() > 1.6 and patience < 5.0 and p == null: _go(lair, vmax * .4); return .3
	elif p == null:
		if mode_t <= 0.0: stealthy = false; set_mode(Mode.ERRANCE, 20.0); _roam()
		return .7
	var l := flat(p.pos - c.pos).length(); want_yaw = yaw_of(p.pos - c.pos); c.look_at_peer = p.peer if l < 30.0 else 0
	if rustle <= 0.0 and l < 30.0: rustle = randf_range(1.7, 3.0); m.send_act(c, "affut", c.pos, 1.0 if hide == "eau" and gy < -.2 else (2.0 if mode == Mode.PERCHE else 0.0))
	var near := (7.5 if mode == Mode.PERCHE else 9.0) + c.radius + (2.5 if p.vel.length() > 5.0 else 0.0)
	if l < near and (not p.sheltered or l < 4.0): _spring(p); return .1
	if l < 34.0:
		patience += dt
		if mode == Mode.AFFUT and patience > 7.0 and (hide != "eau" or m.h(p.pos.x, p.pos.z) < 1.0): _go(p.pos, vmax * .36) # rampe vers sa proie
		if patience > 16.0 and mode == Mode.AFFUT: _spring(p)
	return .15
func _spring(p: CreaturePrey) -> void: ## la detente
	stealthy = false; boost = 2.6; sprung = true; special = 0.0; special_g = 0.0
	if p == null: _fall_off(); set_mode(Mode.ERRANCE, 10.0); return
	spot(p.peer, false)
	if flat(p.pos - c.pos).length() < 10.5: begin("leap", .42, 9.0, p.pos, "cry", 0.0)
	else: _fall_off(); begin("cry", 0.0, .35, p.pos, "cry")
func _fall_off() -> void: ## lache le tronc et retombe a son pied
	if not perched: return
	perched = false; air = true; act = "leap"; act_t = 1.0; act_w = 0.0; act_hit = true; air_u = 0.0; air_v = c.fwd() * 2.0; air_h = .1; air_y0 = c.pos.y; act_end = .6
func _roam() -> void:
	if herd.t < m.clock or flat(herd.goal - c.pos).length() < 5.0:
		if randf() < (.75 if m.night else .5) * m.temper: # flaire une proie au loin et derive vers elle
			var near: CreaturePrey = null; var nd := 135.0
			for p: CreaturePrey in m.prey.values():
				var l := c.pos.distance_to(p.pos) * lerpf(1.3, 1.0, p.stealth)
				if l < nd: nd = l; near = p
			if near and nd > 20.0: herd.home = c.pos + flat(near.pos - c.pos).normalized() * minf(nd * .5, 28.0)
		for i in 8:
			var a := randf() * TAU; var g: Vector3 = herd.home + Vector3(cos(a), 0, sin(a)) * randf_range(12, 45)
			var y := m.h(g.x, g.z)
			if (y > .4 or swims) and not m.scared(g) and not (_small() and m.fire(g)): herd.goal = Vector3(g.x, y, g.z); break
		herd.t = m.clock + randf_range(10, 25); herd.home = (herd.home as Vector3).lerp(herd.goal, .35)
	var n := 1.5 + c.radius * 2.0
	dest = herd.goal + Vector3(randf_range(-n, n), 0, randf_range(-n, n)) * (.6 + .25 * herd.members.size())
func _think_passive(_dt: float) -> float:
	var ami := m.capture.appat(c, maxf(float(d.see) * .8, 10.0))
	for p: CreaturePrey in m.prey.values():
		if p == ami: continue
		if c.pos.distance_to(p.pos) < float(d.see) * lerpf(.5, 1.0, p.stealth) * (.55 if p.vel.length() < 2.5 else 1.0): fear = p.pos; mode = Mode.FUITE; mode_t = 2.5
	c.look_at_peer = ami.peer if ami and mode != Mode.FUITE else 0
	if c.look_at_peer: return _curieuse(ami)
	if mode == Mode.FUITE:
		var away := flat(c.pos - fear).normalized()
		if away == Vector3.ZERO: away = Vector3.RIGHT
		_go(c.pos + away.rotated(Vector3.UP, sin(m.clock * 1.7 + c.id) * .6) * 8.0, vmax)
		if mode_t <= 0: set_mode(Mode.ERRANCE, 8)
		return .2
	if mode_t <= 0:
		if randf() < .5: set_mode(Mode.REPOS, randf_range(2, 7)); want_spd = 0.0
		else: set_mode(Mode.ERRANCE, randf_range(4, 9)); _roam()
	if mode == Mode.ERRANCE:
		_go(dest, vmax * .3)
		if flat(dest - c.pos).length() < 1.2: mode_t = 0.0
	else: want_spd = 0.0
	return .4
func _curieuse(p: CreaturePrey) -> float: ## elle vient flairer la main tendue, par a-coups, puis attend
	var to := flat(p.pos - c.pos); var l := to.length(); mode = Mode.GUET; mode_t = .8; want_spd = 0.0
	if l > 1.2 + c.radius and (l < 3.0 + c.radius or sin(m.clock * 1.3 + c.id) > -.35): _go(p.pos, maxf(vmax * .2, minf(vmax * .6, 1.1)))
	if want_spd == 0.0: want_yaw = yaw_of(to)
	return .2
# --- poursuite
func _hunt(dt: float) -> float:
	var p := prey()
	if p == null: set_mode(Mode.RECHERCHE, 6.0); aware = 0.0; c.look_at_peer = 0; return .3
	var dist := ecart(p)
	if m.clock > tour: # change de proie si une autre est bien plus proche ; un joueur l'attire toujours plus qu'une bete
		for q: CreaturePrey in victimes():
			if q == p or q.peer == target: continue
			if ecart(q) < dist * (.85 if q.peer > 0 and target < 0 else .55) and sees(q): p = q; target = q.peer; dist = ecart(p); tour = m.clock + 2.5; best_d = INF; c.look_at_peer = target; break
	if target < 0:
		duel += dt
		if (c.hp < c.max_hp * .22 and not c.alpha and tier < 5) or duel > 50.0 + tier * 8.0 or (duel > 6.0 and dist > 30.0): _lache(p); return .2
		if dist > 7.0 and p.bete and not p.bete.brain.allie and p.bete.brain is BrainLand and p.bete.brain.mode == Mode.FUITE: duel = 0.0; aware = 0.0; set_mode(Mode.GUET, 2.5); return .3 # l'agresseur s'en va : elle se calme
	visible = dist < 7.0 + c.radius or sees(p) or dist < p.noise
	lost = 0.0 if visible else lost + dt
	if lost < 3.0: last_seen = p.pos; last_vel = p.vel # suit encore a l'odeur
	if dist > maxf(95.0, float(d.see) * 2.4) or lost > 26.0 + tier * 4.0:
		set_mode(Mode.RECHERCHE, 5.0); aware = 0.0; c.look_at_peer = 0; return .3
	if lost >= 3.0 and flat(last_seen - c.pos).length() < 3.5 + c.radius: # fouille autour du dernier endroit vu
		var a := randf() * TAU; last_seen = c.pos + (last_vel.normalized() * 6.0 if last_vel.length() > 1 else Vector3.ZERO) + Vector3(cos(a), 0, sin(a)) * randf_range(4, 13)
	engaged = dist < reach() + 2.5
	if act != "": return .12
	if perched:
		if dist < 10.5: begin("leap", .42, 9.0, p.pos, "cry", 0.0)
		else: _fall_off()
		return .1
	if _small():
		var f := m.fire(p.pos)
		if f.is_empty(): f = m.fire(c.pos)
		if f: return _edge(p, dist, f, dt)
		wary = maxf(wary - dt, 0.0)
	# progression : sinon on force le passage
	var goal := p.pos if lost < 3.0 else last_seen
	if dist < best_d - .5: best_d = dist; no_progress = 0.0
	else:
		no_progress += dt; best_d += maxf(flat(p.vel).dot(flat(p.pos - c.pos)) / maxf(dist, .1), 0.0) * dt # seule la fuite de la proie excuse le retard
	var k := 1.0 + (.06 if m.night else 0.0) + (.08 if c.alpha else 0.0) + (.25 if boost > 0.0 else 0.0)
	if tier <= 1 and not allie:
		if m.scared(c.pos): k *= .72
		if m.hot(c.pos): k *= .8
	var run := vmax * k * (.8 if lost >= 3.0 else 1.0)
	var ring: bool = d.get("meute", false) and lost < 1.0 and not shore and not sprung and _ring(p, dist)
	if ring: return .12 # la meute se place d'abord, puis tout le monde attaque
	# un mur entre nous, mais une porte ouverte : les petits entrent par la plutot que de gratter le mur
	if by_wall and tier <= 2 and detour >= 0.0 and m.wall(c.pos, p.pos):
		var o: Vector3 = Game.structures.ouverture(c.pos, p.pos, c.radius * (.6 if d.k == "biped" else 1.0))
		if o != Vector3.INF: detour = detour + dt if detour < 8.0 else -6.0; _go(o, minf(run, 2.0 + flat(o - c.pos).length() * 2.5)); return .1
	else: detour = move_toward(detour, 0.0, dt)
	if _pick_attack(p, dist): return .1
	roar_t -= dt
	if roar_t <= 0 and d.get("roar", false) and dist > reach() * 1.4 and dist < 45.0 and visible:
		roar_t = randf_range(14, 24); begin("cry", 0.0, 1.4, p.pos, "roar"); m.shake_at(c.pos, 55.0, .8); return .1
	# encerclement : la meute deborde par les flancs et se relaie
	if d.get("renfort", false) and not called and visible and dist > 4.5 and c.hp < c.max_hp * .6 and slot_pack() < 3:
		want_yaw = yaw_of(p.pos - c.pos); want_spd = 0.0; begin("call", 0.0, 2.0, p.pos, "appel", 2.0); return .1
	var pack: bool = (d.get("leap", false) or (tier <= 1 and int(d.herd[1]) > 1)) and slot_pack() > 1
	if pack and lost < 1.0:
		var from := flat(c.pos - p.pos); var tight := reach() + 3.2
		if dist > tight + 1.5:
			var axis := flat(herd_center() - p.pos).normalized()
			if axis == Vector3.ZERO: axis = from.normalized()
			goal = p.pos + p.vel * clampf(dist / vmax, 0, 1.2) + axis.rotated(Vector3.UP, flank) * clampf(dist * .6, 3.0, 13.0)
			if absf(flank) < .3 or dist < 5.0: goal = p.pos + p.vel * .5
		elif m.biters_of(target, self) >= 2 + m.difficulty and orbit_t < 1.3:
			orbit_t += dt; goal = p.pos + from.normalized().rotated(Vector3.UP, .8 * signf(flank + .01)) * tight
		else: orbit_t = maxf(orbit_t - dt * .3, 0.0)
	else: goal += p.vel * clampf(dist / maxf(vmax, 1) * .6, 0, 1.0) if lost < 1.0 else Vector3.ZERO
	if dist < reach() * .65 + .3 and absf(p.pos.y - c.pos.y) < c.height + 1.0: # au contact : pivote face a la proie
		want_spd = 0.0; want_yaw = yaw_of(p.pos - c.pos); clear = true
	else: _go(goal, run)
	var perdu := no_progress > 45.0 and siege <= 0.0 and dist > reach() + 4.0
	if shore or perdu: # proie dans l'eau ou en haut d'une falaise : longe l'obstacle en grondant, puis se lasse
		if lost < 3: lost = 0.0
		if no_progress > 3.0 and randf() < dt * .15: want_yaw = yaw_of(p.pos - c.pos); begin("cry", 0.0, .8, p.pos)
		if perdu: set_mode(Mode.ERRANCE, 15.0); aware = 0.0; herd.home = c.pos - flat(p.pos - c.pos).normalized() * 25.0; herd.t = 0.0; _roam()
	return .14 if dist < 30 else .24
## Fin d'un combat entre betes : la plus mal en point s'enfuit, ou toutes deux se lassent. Un joueur en vue redevient la proie.
func _lache(p: CreaturePrey) -> void:
	var de := p.pos; duel = 0.0; aware = 0.0; var j := retour; retour = 0
	if j > 0 and m.prey.has(j) and c.hp > c.max_hp * .3 and c.pos.distance_to(m.prey[j].pos) < 45.0: set_mode(Mode.ERRANCE, 1.0); spot(j, false); return
	c.look_at_peer = 0; fear = de; foe = p.bete; set_mode(Mode.FUITE, randf_range(6.0, 9.0)); hunger = maxf(hunger, 40.0)
func _small() -> bool: return tier <= 1 and not c.alpha and not allie
## Brasero : les petits n'osent pas entrer dans sa lumiere. Ils rodent au bord en grondant, puis se lassent.
func _edge(p: CreaturePrey, dist: float, f: Array, dt: float) -> float:
	var u := flat(c.pos - (f[0] as Vector3)); var l := u.length(); u = u / l if l > .1 else c.fwd(); var r: float = f[1] + 1.0 + c.radius
	special = maxf(special, .8); wary += dt
	if l > f[1] and dist < reach() and _pick_attack(p, dist): return .1
	if wary > 24.0:
		wary = 0.0; aware = 0.0; set_mode(Mode.ERRANCE, 20.0); c.look_at_peer = 0; herd.home = c.pos + u * 30.0; herd.t = 0.0; _roam(); return .3
	if l < r - .7 or l > r + 2.5: _go((f[0] as Vector3) + u * (r + .5), vmax * (1.0 if l < r else .85))
	elif sin(m.clock * .45 + c.id) > -.2: _go((f[0] as Vector3) + u.rotated(Vector3.UP, .28 * side) * (r + .5), vmax * .32)
	else:
		want_spd = 0.0; want_yaw = yaw_of(p.pos - c.pos)
		if randf() < dt * .5: begin("cry", 0.0, .7, p.pos, "cry")
	return .15
## Meute : elle referme d'abord le cercle, s'arrete a distance, jappe, puis donne l'assaut par vagues.
func _ring(p: CreaturePrey, dist: float) -> bool:
	if dist > 19.0 or dist < reach() * .9 + .3 or duel > 12.0: return false
	var who := []
	for b in herd.members: if b.target == target: who.append(b)
	if who.size() < 3: return false
	if herd.get("prey", 0) != target or m.clock > float(herd.raid) + 7.0:
		herd.prey = target; herd.raid = m.clock + 4.0; herd.angle = atan2(c.pos.z - p.pos.z, c.pos.x - p.pos.x)
		m.send_act(c, "cry", c.pos, 0.0)
	if m.clock >= float(herd.raid): return false
	var i := who.find(self); var a: float = float(herd.angle) + TAU * i / who.size() + sin(m.clock * .5) * .2; var q := p.pos + Vector3(cos(a), 0, sin(a)) * (reach() + 4.6 + p.corps)
	_go(q, vmax * .92)
	if flat(q - c.pos).length() < 2.2: want_spd = minf(want_spd, vmax * .25); want_yaw = yaw_of(p.pos - c.pos)
	if i == 0:
		var n := 0
		for b: BrainLand in who:
			var j := who.find(b); var e := float(herd.angle) + TAU * j / who.size(); if flat(p.pos + Vector3(cos(e), 0, sin(e)) * (reach() + 4.6 + p.corps) - b.c.pos).length() < 3.2: n += 1
		if n * 10 >= who.size() * 7 and float(herd.raid) - m.clock > .5: herd.raid = m.clock + .5; m.send_act(c, "cry", c.pos, 2.0)
	return true
func slot_pack() -> int:
	var n := 0
	for b in herd.members: if b.target == target: n += 1
	return n
func herd_center() -> Vector3:
	var s := Vector3.ZERO
	for b in herd.members: s += b.c.pos
	return s / maxi(herd.members.size(), 1)
func _pick_attack(p: CreaturePrey, dist: float) -> bool:
	var to := flat(p.pos - c.pos); var ang := wrapf(yaw_of(to) - c.yaw, -PI, PI); var dy := p.pos.y - c.pos.y; var r := reach()
	# un mur entre nous ?
	var w := m.wall(c.pos, c.pos + to.normalized() * minf(dist, r + c.radius), true) if m.has_builds else false
	if allie and (w or dy > c.height + 1.2): return false # un compagnon ne casse jamais rien
	if w or (dist < r and dy > c.height + 1.2):
		siege += .14
		if w and cd > 0 and siege >= .6 and randf() > .03: want_spd = 0.0; want_yaw = yaw_of(to); return true # s'acharne sur le meme pan
		var smart := c.height < 2.0 and tier <= 2 and (c.id % 5) != 0
		if cd <= 0 and (not smart or siege > 1.2 or no_progress > 2.0 or dist < r * .8):
			if absf(ang) > .5: want_yaw = yaw_of(to); want_spd = 0.0; return true
			begin("wall", .32 + tier * .03, .75 + tier * .1, c.pos + to.normalized() * minf(minf(dist, r * .8), (m.wall_dist(c.pos, to.normalized(), r + c.radius) if w else INF) + .2)); return true
		return false
	if cd > 0: return false
	if m.clock < pris and dist > r: return false
	if dist < r and dy < c.height + 1.2 and dy > -r - 1.0:
		if d.get("tailhit", false) and (absf(ang) > 1.7 or randf() < .4): begin("tail", .45, 1.15); return true
		if d.get("stomp", false) and (randf() < .6 or absf(ang) > 1.0): begin("stomp", .6, 1.5); return true
		if absf(ang) < 1.0:
			if d.get("grippe", false) and special_g <= 0.0 and p.held == 0 and p.monture == null and (p.bete == null or p.bete.radius < c.radius * .8) and absf(ang) < .7 and dy < c.height * .8:
				special_g = randf_range(8, 13); begin("grab", .55 + tier * .03, 9.0, p.pos, "grab"); return true
			var a: String = d.get("coup", "bite")
			if d.has("coup2") and randf() < .35: a = d.coup2
			begin("bite", clampf(.28 + tier * .045, .28, .5), clampf(.28 + tier * .045, .28, .5) + .3 + tier * .06, Vector3.ZERO, a); return true
	if special > 0 or lost > .2 or not visible: return false
	if (d.get("leap", false) or sprung) and dist > r + .8 and dist < 9.5 and absf(ang) < .5 and absf(dy) < 3.0 and spd > vmax * .3:
		special = randf_range(2.6, 5.0); begin("leap", .25, 9.0); return true
	if d.get("charge", false) and dist > 7.0 and dist < 30.0 and absf(ang) < .35 and absf(dy) < 5.0 and not (breath >= 0 and dist < _breath_len()): # a portee de souffle, elle souffle
		special = randf_range(5, 9); herded = false
		var row := [self]
		if d.get("troupeau", false):
			for b in herd.members: if b != self and b is BrainLand and b.target == target and b.act == "" and not b.passive and not b.allie and b.c.pos.distance_to(c.pos) < 22.0: row.append(b)
		if row.size() > 1: # charge en troupeau : tous grattent le sol, puis partent droit devant sur la meme ligne
			for b: BrainLand in row:
				b.special = special + randf(); b.herded = true; b.air_v = to.normalized(); b.want_yaw = yaw_of(to); b.want_spd = 0.0; b.begin("charge", 1.0 + randf() * .25, 9.0, Vector3.ZERO, "gratte", 1.0)
			m.shake_at(c.pos, 40.0, .35)
		else: begin("charge", .6, 9.0)
		return true
	if breath >= 0 and dist > r + 1.8 and dist < _breath_len() + 1.0 and absf(ang) < .45 and absf(dy) < c.height + 1.5:
		special = randf_range(6.5, 10.0); begin("breath", .95, 2.35, Vector3(breath, 0, 0), "souffle"); return true
	if d.get("spit", false) and dist > 5.0 and dist < 17.0 and absf(ang) < .5:
		special = randf_range(3, 5.5); begin("spit", .35, .85, Vector3.ZERO, "crache"); return true
	return false
# --- direction : sonde plusieurs caps, garde le meme cote pour contourner
const FAN: Array[float] = [0.0, .55, -.55, 1.1, -1.1, 1.75, -1.75, 2.5]
func _go(to: Vector3, v: float) -> void:
	var dir := flat(to - c.pos); var dl := dir.length()
	if dl < .3: want_spd = 0.0; return
	dir /= dl; want_spd = v if dl > 2.0 or mode == Mode.CHASSE else v * .5
	var look := clampf(1.2 + c.radius + v * .55, 1.5, 9.0); var chase := mode == Mode.CHASSE
	if chase: look = minf(look, maxf(dl, 1.5))
	elif allie and by_wall: look = minf(look, maxf(dl, .8)) # son chemin est deja trace, le mur d'apres ne compte pas
	free = INF; clear = true
	var walls := by_wall
	if chase and tier >= 3 or (chase and no_progress > 4.0): walls = false # fonce : le mur est attaque, pas contourne
	for i in FAN.size():
		var q := dir.rotated(Vector3.UP, FAN[i] * side)
		if _open(q, look if i < 3 else look * .75, walls, 0.0 if (chase or allie) and i == 0 and look >= dl else c.radius): # un mur juste derriere le but ne gene pas
			if i > 0:
				clear = false
				if i % 2 == 0 and i < 7: side = -side
			want_yaw = yaw_of(q); stuck = 0.0
			if by_wall: free = m.wall_dist(c.pos, dir_of(want_yaw), look + 2.0) - c.radius * .6
			return
	stuck += .3
	if shore: want_spd = 0.0; want_yaw = yaw_of(dir); return
	if by_wall: free = m.wall_dist(c.pos, dir, look + 2.0) - c.radius * .6
	want_yaw = yaw_of(dir); clear = false # coince : force droit devant
func _open(q: Vector3, look: float, walls: bool, marge: float) -> bool:
	var a := c.pos + q * look * .5; var b := c.pos + q * look; var y0 := c.pos.y; var ya := m.h(a.x, a.z); var yb := m.h(b.x, b.z)
	if not swims and (ya < -wade or yb < -wade) and yb < y0: shore = true; return false
	var z := c.pos + q * minf(look * .25, 1.4); var yz := m.h(z.x, z.z) # juste devant : chenal etroit ou ressaut que les sondes lointaines enjambent
	if not swims and yz < -wade and yz < y0: shore = true; return false
	if yz - y0 > 2.0: return false
	var lim := look * (.95 if mode == Mode.CHASSE else .6)
	if ya - y0 > lim * .5 + .5 or yb - y0 > lim + .5: return false
	if mode != Mode.CHASSE and y0 - yb > look * 1.2: return false
	if walls and m.wall(c.pos, b + q * marge): return false
	if mode != Mode.CHASSE and tier <= 1 and not allie and m.scared(b) and not m.scared(c.pos): return false
	if _small() and m.fire(b) and not m.fire(c.pos): return false
	return not m.tree(c.pos + Vector3(0, minf(c.height * .4, 1.0), 0), q, look, c.radius)
func _separate() -> void:
	sep = Vector3.ZERO
	for b in m.land:
		if b == self: continue
		var v := flat(c.pos - b.c.pos); var r := (c.radius + b.c.radius) * (.95 if target == -b.c.id or b.target == -c.id else 1.2); var l := v.length_squared()
		if l < r * r:
			l = sqrt(l); v = v / l if l > .01 else Vector3(randf() - .5, 0, randf() - .5)
			sep += v * (r - l) / r * 7.0 * b.c.radius / (c.radius + b.c.radius) * 2.0
	for p: CreaturePrey in m.prey.values(): # ne marche pas a travers sa proie, ni un compagnon sur son maitre
		if p.monture: continue
		var v := flat(c.pos - p.pos); var r := c.radius * .55 + .4; var l := v.length()
		if l < r and absf(p.pos.y - c.pos.y) < c.height: sep += (v / l if l > .05 else -c.fwd()) * (r - l) * 5.0
	sep = sep.limit_length(3.5)
	by_wall = m.near_builds(c.pos, 9.0 + c.radius)
# --- mouvement
func update(dt: float) -> void:
	cd -= dt
	if lien == 2: # endormie : elle finit seulement sa chute
		if air: _do_act(dt)
		else: act = ""; want_spd = 0.0; want_yaw = c.yaw
		_move(dt); return
	if act != "": _do_act(dt)
	elif mode == Mode.CHASSE and clear and target != 0 and engaged:
		var p := prey()
		if p and want_spd < .1: want_yaw = yaw_of(p.pos - c.pos)
	_move(dt)
func _casse(p: Vector3, r: float, k: float) -> void: if not allie: m.damage_builds(p, r, k)
func _strike(half: float, r: float, k: float, knock: float) -> bool:
	var any := false; var cap := yaw_of(act_dir) if act_dir != Vector3.ZERO and half < PI else c.yaw
	for p: CreaturePrey in victimes():
		var to := flat(p.pos - c.pos); var l := to.length() - p.corps; var dy := p.pos.y - c.pos.y
		if l > r or dy > c.height + 1.2 or dy < -r: continue
		if l > c.radius * .5 and absf(wrapf(yaw_of(to) - cap, -PI, PI)) > half: continue
		if m.has_builds and m.wall(c.pos, p.pos): continue
		hurt(p, k, knock); any = true
	return any
func _breath_len() -> float: return clampf(4.5 + c.height * 2.0, 5.5, 12.0)
func _release(p: CreaturePrey) -> void: ## la proie saisie est relachee, ou recrachee au loin
	held = 0
	if p and p.held == c.id: p.held = 0; m.status(p, "lache", 0.0); m.hurt_prey(c, p, dmg() * .12, 7.0)
	_finish(1.3)
func _finish(k := 1.0) -> void:
	act = ""; sprung = false; herded = false; air = false; cd = float(d.cd) * randf_range(.75, 1.15) * k / (1.0 if allie or target < 0 else m.temper * (1.12 if m.night else 1.0)); next_think = 0.0
	orbit_t = 0.0 if randf() < .5 else orbit_t
func _do_act(dt: float) -> void:
	act_t += dt
	var p := prey(); var to := flat(p.pos - c.pos) if p else (act_dir if act_dir != Vector3.ZERO else c.fwd()); var dist := ecart(p) if p else to.length()
	match act:
		"cry", "stun":
			want_spd = 0.0
			if act == "cry" and p: want_yaw = yaw_of(to)
			if act == "cry" and act_end >= 1.35 and act_t > .8 and not act_hit: # rugissement : qui l'entend de trop pres vacille
				act_hit = true
				if d.get("effroi", false):
					for q: CreaturePrey in victimes(): if q.pos.distance_to(c.pos) < 17.0 and m.can_reach(c.pos, q.pos): m.status(q, "effroi", 2.4, 0.0, c)
			if act_t >= act_end: act = ""; next_think = 0.0
		"bite":
			if act_t < act_w: # elan : avance en visant, esquive possible en sortant de la portee
				if act_t < act_w * .6: want_yaw = yaw_of(to) # visee figee avant l'impact : un pas de cote suffit
				else: want_yaw = c.yaw
				want_spd = vmax * .7 if dist > reach() * .65 else 0.0
			else:
				if not act_hit: act_hit = true; _strike(.62, reach() + .35, 1.0, 3.0 + tier * 1.6)
				want_spd = vmax * .15
				if act_t >= act_end: _finish()
		"maul": # coup porte a une autre bete
			if act_t < act_w:
				if is_instance_valid(foe): want_yaw = yaw_of(foe.pos - c.pos)
				want_spd = vmax * .7
			else:
				want_spd = vmax * .2
				if not act_hit:
					act_hit = true
					if is_instance_valid(foe) and not foe.dead and flat(foe.pos - c.pos).length() < reach() + foe.radius * .6 + .4: m.wound(foe, dmg() * 1.15, c)
				if act_t >= act_end: _finish()
		"grab": # saisie : gueule grande ouverte, puis secoue sa prise. Un pas de cote l'evite ; frapper ou sauter degage.
			if act_t < act_w:
				want_yaw = yaw_of(to) if act_t < act_w * .7 else c.yaw; want_spd = vmax * .7 if dist > reach() * .6 else 0.0
			elif not act_hit:
				act_hit = true; want_spd = 0.0; act_end = act_w + .75
				if p and p.held == 0 and p.monture == null and dist < reach() + .3 and absf(p.pos.y - c.pos.y) < c.height + 1.0 and absf(wrapf(yaw_of(to) - c.yaw, -PI, PI)) < .6 and m.can_reach(c.pos, p.pos):
					held = p.peer; p.held = c.id; p.struggle = 0; grab_hp = c.hp; tick = .5; act_end = act_w + 2.3
					hurt(p, .5, 0.0); m.status(p, "grippe", 2.3, float(c.id))
			elif held != 0:
				want_spd = 0.0; tick -= dt; var q := m.cible(held)
				if q == null: held = 0; _finish(1.2); return
				if tick <= 0.0: tick = .5; m.send_act(c, "secoue", c.pos, 0.0); m.hurt_prey(c, q, dmg() * .16, 0.0)
				if act_t >= act_end or c.hp < grab_hp - c.max_hp * .06 or q.struggle >= 6: _release(q)
			elif act_t >= act_end: _finish(1.1)
		"breath": # souffle : inspire longuement, puis balaie lentement devant lui
			want_spd = 0.0
			if act_t < act_w: want_yaw = yaw_of(to)
			else:
				if not act_hit: act_hit = true; tick = 0.0; m.send_act(c, "jet", Vector3(breath, 0, 0), act_end - act_w)
				want_yaw = c.yaw + clampf(wrapf(yaw_of(to) - c.yaw, -PI, PI), -.35, .35); tick -= dt
				if tick <= 0.0:
					tick = .28; var len := _breath_len()
					for q: CreaturePrey in victimes():
						var e := flat(q.pos - c.pos); var l := e.length() - q.corps
						if l > len + .4 or absf(q.pos.y - c.pos.y) > c.height + 1.8 or (l > c.radius and absf(wrapf(yaw_of(e) - c.yaw, -PI, PI)) > .40) or not m.can_reach(c.pos, q.pos): continue
						m.hurt_prey(c, q, dmg() * .2, .4); m.status(q, "brule" if breath == 1 else "gel", 2.6, 2.0 + tier * .4, c)
					if breath == 1: _casse(c.pos + c.fwd() * len * .6, 2.2, dmg() * .25)
			if act_t >= act_end: _finish(1.2)
		"call":
			want_spd = 0.0; want_yaw = yaw_of(to)
			if act_t >= act_end: called = true; m.reinforce(self, target); _finish(.5)
		"wall":
			want_spd = 0.0
			if act_t >= act_w and not act_hit:
				act_hit = true; _casse(act_to, 1.3 + c.radius * .6, dmg() * (1.2 + tier * .1)); _strike(.9, reach() * .8, .5, 2.0)
			if act_t >= act_end: siege = .6; _finish(.8)
		"tail":
			want_spd = 0.0
			if act_t >= act_w and not act_hit: act_hit = true; _strike(PI, reach() * 1.2, 1.2, 11.0); _casse(c.pos - c.fwd() * reach() * .8, 1.6, dmg() * .6)
			if act_t >= act_end: _finish()
		"stomp":
			want_spd = 0.0
			if act_t >= act_w and not act_hit:
				act_hit = true; var r := reach() * 1.5; m.send_act(c, "boom", c.pos + c.fwd() * c.radius * .6, r); m.shake_at(c.pos, 45.0, .4 if allie else 1.0)
				for q: CreaturePrey in victimes():
					var l := maxf(ecart(q), 0.0)
					if l < r and q.pos.y - m.h(q.pos.x, q.pos.z) < 1.0: hurt(q, lerpf(1.2, .5, l / r), 9.0) # un saut bien place evite l'onde
				_casse(c.pos + c.fwd() * reach() * .7, 3.0, dmg())
			if act_t >= act_end: _finish()
		"spit":
			want_spd = 0.0; want_yaw = yaw_of(to)
			if act_t >= act_w and not act_hit and p == null and act_dir != Vector3.ZERO: act_hit = true; m.send_act(c, "spit", c.pos + act_dir * 12.0, .7) # le cavalier crache dans le vide
			if act_t >= act_w and not act_hit and p:
				act_hit = true; var t := clampf(dist / 17.0, .25, 1.0); var land := p.pos + p.vel * t * .75 + Vector3(0, minf(p.bete.height * .5, 1.5) if p.bete else .9, 0)
				m.send_act(c, "spit", land, t); m.spits.append([m.clock + t, land, c, dmg() * .7])
			if act_t >= act_end: _finish()
		"leap": _leap(dt, p, to, dist)
		"charge": _charge(dt, p, to, dist)
func _leap(dt: float, p: CreaturePrey, to: Vector3, dist: float) -> void:
	if not air and act_t < act_w: want_yaw = yaw_of(to); want_spd = 0.0 if perched else vmax * .4; return
	if not air and act_t < 5.0:
		if p == null:
			if perched: _fall_off()
			else: _finish()
			return
		perched = false; var tof := clampf(dist / 15.0, .38, .62); var land := p.pos + p.vel * tof * .85; var v := flat(land - c.pos); var l := clampf(v.length() - maxf(.5, p.corps + c.radius * .6), .5, 11.0)
		var dir := v.normalized()
		if m.has_builds: l = minf(l, maxf(m.wall_dist(c.pos, dir, l + 1.0) - c.radius, 0.0))
		var e := c.pos + dir * l
		if not swims and m.h(e.x, e.z) < -wade: _finish(.3); return
		air = true; air_u = 0.0; air_v = dir * l / tof; air_h = .5 + l * .14 + maxf(p.pos.y - c.pos.y, 0) * .8; air_y0 = c.pos.y; c.yaw = yaw_of(dir); want_yaw = c.yaw; act_end = tof
	if air:
		air_u = minf(air_u + dt / act_end, 1.0)
		if not act_hit and p and c.pos.distance_to(p.pos + Vector3(0, .5, 0)) < reach() * .8 + .3 + p.corps: act_hit = true; hurt(p, 1.6 if sprung else 1.25, 7.0)
		if air_u >= 1.0: air = false; act_t = 10.0; spd = vmax * .35
		return
	want_spd = 0.0
	if act_t > 10.3: _finish(.8)
func _charge(dt: float, p: CreaturePrey, to: Vector3, dist: float) -> void:
	if act_t < act_w:
		want_spd = 0.0
		if not herded: want_yaw = yaw_of(to); air_v = to.normalized()
		elif act_t < act_w * .5: want_yaw = yaw_of(air_v)
		return
	if air_v == Vector3.ZERO: air_v = c.fwd()
	want_spd = vmax * 1.6; spd = maxf(spd, vmax * .6)
	if p and dist > 4.0 and not herded: air_v = dir_of(rotate_toward(yaw_of(air_v), yaw_of(to), .5 * dt))
	want_yaw = yaw_of(air_v); c.yaw = rotate_toward(c.yaw, want_yaw, 2.5 * dt)
	if act_t - act_w < .1 or int(act_t * 10) != int((act_t - dt) * 10):
		if m.has_builds:
			free = m.wall_dist(c.pos, air_v, 5.0) - c.radius * .7
			if free < .4:
				_casse(c.pos + air_v * (c.radius + 1.0), 2.0, dmg() * 2.5); m.shake_at(c.pos, 20.0, .5); act = "stun"; act_t = 0.0; act_end = 1.0; spd = 0.0; cd = 1.0; return
		if m.tree(c.pos + Vector3(0, 1, 0), air_v, 1.0 + c.radius, c.radius): act = "stun"; act_t = 0.0; act_end = .9; spd = 0.0; return
	if not act_hit and _strike(1.0, c.radius + 1.3, 1.6, 13.0): act_hit = true; act_end = act_t + .35
	if act_t > act_end or act_t > act_w + 2.4 or (p and act_t > act_w + .4 and to.dot(air_v) < -3.0): _finish(.7)
func _cling(dt: float) -> void: ## agrippee au tronc, elle tourne autour pour garder sa proie en vue
	c.yaw = rotate_toward(c.yaw, want_yaw, .7 * dt); var o := c.fwd() * (float(perch.r) + c.radius * .3 + .1); var b: Vector3 = perch.pos
	c.pos = Vector3(b.x + o.x, b.y + float(perch.y), b.z + o.z); c.pitch = lerpf(c.pitch, -.45, minf(dt * 4.0, 1.0)); c.roll = 0.0; c.speed = 0.0; spd = 0.0; c.st = Creature.St.AFFUT; gy = b.y; c.apply_pose()
func _sol(x: float, z: float) -> float: return m.h_exact(x, z) if c.far < 38.0 else m.h(x, z)
func _move(dt: float) -> void:
	if perched and not air: _cling(dt); return
	if air: # bond balistique
		var q := c.pos + air_v * dt; var g := m.h(q.x, q.z); gy = g
		q.y = maxf(lerpf(air_y0, g, air_u) + 4.0 * air_h * air_u * (1.0 - air_u), g); c.pos = q; c.speed = vmax; c.st = Creature.St.CHASSE
		c.pitch = lerpf(.35, -.35, air_u); c.apply_pose(); return
	var prise := m.clock < pris or m.tenue(c.id); var secoue := maxf(0.0, sin(m.clock * 2.9 + c.id)) if prise and act == "" else 0.0
	if prise: want_spd = 0.0; spd = 0.0; kb = Vector3.ZERO; sep = Vector3.ZERO; c.yaw += sin(m.clock * 12.6) * .9 * secoue * dt ## prise au piege ou a la bola : elle se debat
	var diff := wrapf(want_yaw - c.yaw, -PI, PI); var tr := turn * (1.0 if spd < vmax * .7 else .8) * (.28 if act == "breath" and act_t > act_w else .4 if prise else 1.0)
	yr = move_toward(yr, clampf(diff * 5.0, -tr, tr), tr * 7.0 * dt); c.yaw = wrapf(c.yaw + yr * dt, -PI, PI)
	var ws := want_spd * m.lenteur(c) * clampf(1.15 - absf(diff) * .75, .12, 1.0) * clampf(1.0 - slope * .45, .4, 1.1)
	spd = move_toward(spd, ws, accel * dt * (1.6 if ws < spd else 1.0))
	var st := c.fwd() * spd * dt
	if free < INF:
		if free <= 0.0: st = Vector3.ZERO; spd = minf(spd, .5)
		else: free -= spd * dt
	st += (sep + kb) * dt; kb *= maxf(0.0, 1.0 - 6.0 * dt)
	var p := c.pos
	if st.length_squared() > 1e-7:
		if by_wall and m.wall(p, p + st + st.normalized() * c.radius * .55): # jamais a travers une construction
			spd = minf(spd, 1.0); st = sep * dt * .5 if not m.wall(p, p + sep * dt) else Vector3.ZERO
		var n := p + st; var g2 := _sol(n.x, n.z); var ok := true
		if not swims and g2 < -wade and g2 < gy: ok = false; shore = true
		elif g2 - gy > maxf(st.length() * 3.2, .12) + maxf(.25, c.height * .3) + (1.3 if ledge > .4 else 0.0): ok = false # falaise ; un simple ressaut s'enjambe, ou se franchit d'un bond apres un instant
		if ok: p = n; gy = g2; ledge = 0.0
		else: spd *= .5; stuck += dt; ledge += dt
	tilt_t -= dt
	if tilt_t <= 0.0: gy = _sol(p.x, p.z) # sol creuse, ou hauteur approchee prise de loin : sinon chaque pas parait une falaise
	var y := gy; var wet := gy < -.12
	if swims and stealthy and gy < -.3: y = maxf(gy, -c.height * .9)
	elif swims and gy < -c.height * .55: y = -c.height * .55; if want_spd > vmax * .75: spd = minf(spd, vmax * .75)
	p.y = move_toward(lerpf(p.y, y, minf(dt * 14.0, 1.0)), y, spd * dt * minf(1.0 / c.height, 1.0)); c.pos = p # dans une pente, les petites rapides s'enfoncaient jusqu'au dos
	if tilt_t <= 0: # assiette suivant le terrain
		tilt_t = .12; var f := c.fwd(); var r := c.radius * .8; var rt := Vector3(-f.z, 0, f.x)
		var a := m.h(p.x + f.x * r, p.z + f.z * r); var b := m.h(p.x - f.x * r, p.z - f.z * r); slope = clampf((a - b) / (2.0 * r), -1.2, 1.5)
		var k := .75 if d.k == "quad" else .4
		want_pitch = clampf(atan(slope) * k, -.5, .5) if y == gy else 0.0
		want_roll = clampf(atan((m.h(p.x - rt.x * r * .5, p.z - rt.z * r * .5) - m.h(p.x + rt.x * r * .5, p.z + rt.z * r * .5)) / r) * k * .6, -.25, .25) if y == gy else 0.0
	c.pitch = lerpf(c.pitch, want_pitch, minf(dt * 6.0, 1.0)); c.roll = lerpf(c.roll, want_roll - yr * spd * .012, minf(dt * 6.0, 1.0))
	c.speed = spd
	if lien == 2: c.st = Creature.St.DORT
	elif secoue > .35: c.st = Creature.St.ETOURDI
	elif swims and wet and gy < -c.height * .5 and not stealthy: c.st = Creature.St.NAGE
	elif act == "breath": c.st = Creature.St.SOUFFLE
	elif stealthy and spd < vmax * .45: c.st = Creature.St.AFFUT
	elif act == "charge" and act_t > act_w: c.st = Creature.St.CHARGE
	elif spd > vmax * .42: c.st = Creature.St.CHASSE
	elif spd > .15: c.st = Creature.St.MARCHE
	elif act == "stun": c.st = Creature.St.ETOURDI
	elif mode == Mode.REPAS: c.st = Creature.St.BROUTE
	elif mode == Mode.GUET or mode == Mode.CHASSE: c.st = Creature.St.GUET
	elif mode == Mode.REPOS and mode_t > 4.0 and m.night and passive: c.st = Creature.St.DORT
	elif mode == Mode.REPOS and (c.id + int(m.clock * .15)) % 3 == 0 and (passive or d.k == "quad" or c.height < .6): c.st = Creature.St.BROUTE
	else: c.st = Creature.St.REPOS
	c.apply_pose()
