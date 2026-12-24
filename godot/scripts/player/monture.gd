extends Node
## Monter une creature : deplacement calcule chez le cavalier, assise, camera, attaques (docs/APPRIVOISEMENT.md).
## La position du joueur est celle de l'origine de la monture : au sol pour les marcheurs, au centre du corps dans l'eau et en vol.
const GRAV := 20.0; const OEIL := .80 ## des fesses aux yeux
const CHUTE_OK := 3.0 ## en vol, plus bas que cela on saute a terre
const FLOTTE := 1.38 ## profondeur des pieds d'un joueur qui flotte
const ALLURES: Array[String] = ["repos", "marche", "galop", "saut", "nage", "vol", "plane", "pique"]
const ETATS := {"repos": Creature.St.REPOS, "marche": Creature.St.MARCHE, "galop": Creature.St.CHASSE, "saut": Creature.St.CHASSE, "nage": Creature.St.NAGE, "vol": Creature.St.VOL, "plane": Creature.St.VOL, "pique": Creature.St.PIQUE}
var p: CharacterBody3D
var souffle := 100.0; var recharge := {"coup": 0.0, "special": 0.0, "cri": 0.0}; var delais := {"coup": 1.0, "special": 6.0, "cri": 14.0}
var genre := "" ## terre, mer, air ; "" a pied
var en_vol := false; var allure := "repos"
var cap := 0.0; var v := 0.0; var vy := 0.0; var tang := 0.0; var roulis := 0.0 ## cap, vitesse vers l'avant (negative en reculant), verticale, assiette
var _c: Creature; var _f := {}; var _d := {} ## creature, fiche et mesures de la monture
var _vr := 0.0; var _sol := 0.0; var _au_sol := true; var _t := 0.0; var _pose_auto := false; var _absente := 0.0; var _dit := {}
var _effort := 0.0; var _repos := 0.0; var _essouffle := false ## souffle depense par seconde, attente avant de recuperer
var _gab := 1.0; var _gab_t := 0.0; var _coince := 0.0; var _heurt := -9.0; var _repere := Vector3.ZERO; var _bati := true; var _pres_t := 0.0; var _formes: Array[CollisionShape3D] = [] ## part du gabarit qui tient ici
var _reste := 0.0 ## hauteur des pattes encore a replier apres l'envol
var _p0 := Vector3.ZERO; var _p1 := Vector3.ZERO; var _c0 := 0.0; var _c1 := 0.0 ## deux derniers pas de physique : l'image glisse de l'un a l'autre
var _a := Vector3.INF ## assise amortie, dans le repere de la creature
var _nv := Vector3.ZERO; var _e := Vector3.ZERO; var _ev := Vector3.ZERO; var _e0 := Vector3.ZERO ## l'image rattrape chaque changement brusque de vitesse (choc, bond) par un ressort : elle n'a jamais d'a-coup
var _t0 := 0.0; var _r0 := 0.0; var _vt := 0.0; var _vro := 0.0; var _sy := 0.0; var _ya := 0.0 ## assiette au pas precedent, et ses vitesses ; vitesse et hauteur du sol suivi
# ------------------------------------------------------------------ mesures d'une espece
static var _sieges := {}; static var _mesures := {}
## Place du cavalier dans le repere de la piece body : data/sieges.json, sinon le dessus du dos.
static func siege(c: Creature) -> Vector3:
	if not _sieges.has(""):
		_sieges[""] = Vector3.ZERO; var f := "res://data/sieges.json"
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(f)) if FileAccess.file_exists(f) else null
		if d is Dictionary: for k in d: var q: Array = d[k].p; _sieges[k] = Vector3(q[0], q[1], q[2])
	if not _sieges.has(c.kind):
		var b := c.rig._body as MeshInstance3D; var o := Vector3(0, .5, 0)
		if b and b.mesh:
			var bb := b.mesh.get_aabb(); var haut := -INF; o.z = bb.get_center().z * .4
			for su in b.mesh.get_surface_count():
				for q: Vector3 in b.mesh.surface_get_arrays(su)[Mesh.ARRAY_VERTEX]: if absf(q.x) < maxf(bb.size.x * .14, .06) and absf(q.z - o.z) < maxf(bb.size.z * .1, .1): haut = maxf(haut, q.y)
			o.y = haut if haut > -INF else bb.end.y
		_sieges[c.kind] = o
	return _sieges[c.kind]
## Assise de la creature affichee, repere monde.
static func assise(c: Creature) -> Transform3D:
	var t := c.rig._body.global_transform; return Transform3D(t.basis.orthonormalized(), t * siege(c))
## Corps au repos, taille comprise, par rapport a l'origine : bas, haut, larg (demi-largeur), av et ar (poitrail et croupe), nez, tete (hauteur), siege, jambes (repliees en vol), env (envergure).
static func mesures(c: Creature) -> Dictionary:
	var k := "%s %.3f" % [c.kind, c.size_]
	if _mesures.has(k): return _mesures[k]
	var r := c.rig; var s := c.size_; var b := r._body; var o := r._b0; var bb := (b as MeshInstance3D).mesh.get_aabb() if b is MeshInstance3D and (b as MeshInstance3D).mesh else AABB(Vector3(-.3, -.3, -.5), Vector3(.6, .6, 1))
	var m := {"bas": (o.y + bb.position.y) * s, "haut": (o.y + bb.end.y) * s, "larg": bb.size.x * .5 * s, "av": -(o.z + bb.position.z) * s, "ar": (o.z + bb.end.z) * s, "siege": (o + siege(c)) * s, "jambes": 0.0, "env": 0.0}
	var h := r._head as MeshInstance3D; m.nez = m.av; m.tete = m.haut
	if h and h.mesh:
		var q := h.position; var x: Node = h.get_parent()
		while x is Node3D and x != b and x != r: q += (x as Node3D).position; x = x.get_parent()
		if x == b: q += o
		m.nez = maxf(m.av, -(q.z + h.mesh.get_aabb().position.z) * s); m.tete = (q.y + h.mesh.get_aabb().position.y) * s
	if String(c.def.k) == "fly": m.jambes = r._legh * s; m.env = r._wspan() * s
	_mesures[k] = m; return m
## Vitesse de croisiere et de pointe d'une fiche (m/s), selon l'espece, l'alpha, l'effet « ride » du maitre et la faim.
static func vitesses(f: Dictionary) -> Vector2:
	var d: Dictionary = Data.creatures[f.kind]; var s := float(d.spd); var k: float = (1.0 + clampf(float(f.get("fx", {}).get("ride", 0.0)), 0.0, .3)) * (.8 if f.get("faim", 100.0) < 10.0 else 1.0)
	if f.get("alpha", false): k *= [1.14, 1.0, 1.1, .94][int(f.get("v", 0)) % 4]
	match d.get("monte", ""):
		"mer": return Vector2(clampf(s * .62, 4.0, 7.5), clampf(s * 1.15, 7.5, 14.5)) * k
		"air": return Vector2(clampf(s * .85, 8.0, 11.5), clampf(s * 1.3, 13.0, 17.0)) * k
	return Vector2(clampf(s * .62, 4.4, 7.2), clampf(s * 1.2, 7.0, 14.0)) * k
## Le plus vite qu'une monture puisse aller, pique compris : l'hote n'accepte pas davantage d'un invite.
static func limite(f: Dictionary) -> float: return vitesses(f).y * (1.7 if Data.creatures[f.kind].get("monte", "") == "air" else 1.12)
## Secondes de recharge d'une attaque ("coup", "special" ou "cri").
static func delai(kind: String, g: String) -> float: return {"special": 6.0, "cri": 14.0}.get(g, clampf(float(Data.creatures[kind].get("cd", 1.2)), 1.0, 2.0))
# ------------------------------------------------------------------ monter, descendre
func creature() -> Creature: return _c if p.mount and is_instance_valid(_c) else null
func change(cid: int) -> void: ## l'hote a dit oui
	if cid == p.mount: return
	if p.mount: _descend()
	if cid: _monte(cid)
func _monte(cid: int) -> void:
	var f: Dictionary = Game.dressage.fiches.get(cid, {}); var c: Creature = Game.creatures.list.get(f.get("id", 0))
	if c == null or c.dead or p.dead: Net.op("monte_", {"cid": cid, "on": false}); return
	if p.raft: p.actions.leave_raft()
	p.lever(); p.actions.cancel(); if p.actions.site(): p.actions.site().quitter()
	var oeil: Vector3 = p.head.global_position
	p.mount = cid; _c = c; _f = f; _d = mesures(c); genre = c.def.monte; cap = c.yaw; tang = c.pitch; roulis = c.roll; v = 0.0; vy = 0.0; _vr = 0.0; _t = 0.0; _reste = 0.0; _absente = 0.0
	_heurt = -9.0; souffle = 100.0; _essouffle = false; _effort = 0.0; _repos = 0.0; _pose_auto = false; _dit = {}; _a = Vector3.INF
	p.global_position = c.pos; p.velocity = Vector3.ZERO; _sol = _sous(c.pos, 1.0)
	en_vol = genre == "air" and c.pos.y > _sol + _d.jambes * .6 + .3; _au_sol = genre != "mer" and not en_vol
	for g in recharge: recharge[g] = 0.0; delais[g] = delai(c.kind, g)
	p.shape.disabled = true; p.collision_mask = 2 | 4; _gab = 1.0; _forme()
	while _gab > .3 and not _tient(): _gab -= .25; _forme() # dans un abri bas ou etroit, le gabarit s'efface jusqu'a la sortie
	recale(c.pos); _c0 = cap; _c1 = cap; _t0 = tang; _r0 = roulis; _vt = 0.0; _vro = 0.0; image(); tete(0.0); p.decale(oeil)
	Sfx.at("monter", c.pos); Game.event.emit("ride", {"kind": c.kind})
func _descend() -> void:
	var oeil: Vector3 = p.head.global_position; var q := sortie(); var haut := en_vol; var eau := genre == "mer" and q.y < -1.0
	p.douce = en_vol # la monture tombee en plein ciel, son cavalier descend sans se briser
	p.mount = 0; genre = ""; en_vol = false; _c = null; _pose_auto = false
	for s in _formes: s.disabled = true
	p.shape.disabled = false; p.collision_mask = 2 | 4 | 8
	p.global_position = q; p.velocity = Vector3.ZERO; p.swimming = eau; p.on_ground = not haut and not eau; p._air_t = 0.0; p._peak = q.y; p._smooth = 0.0; p.state = "nage" if eau else "repos"
	p.head.position = Vector3(0, p.EYE, 0); p.decale(oeil); p.actions._held = Input.is_action_pressed("attaquer"); Sfx.at("poser", q, -10.0, 1.2)
## Une place libre a cote de la monture, d'abord du cote ou l'on regarde : jamais dans un mur, un arbre ou le sol.
func sortie() -> Vector3:
	var o := p.global_position; var h: float = _d.siege.y if not en_vol else 0.0; var cote := 1.0 if wrapf(p.yaw - cap, -PI, PI) >= 0.0 else -1.0
	var e := p.get_world_3d().direct_space_state; var forme := PhysicsShapeQueryParameters3D.new(); var cyl := CapsuleShape3D.new(); cyl.radius = .31; cyl.height = 1.75; forme.shape = cyl; forme.collision_mask = 2 | 4
	for r: float in [_d.larg + .5, _d.larg + 1.0, maxf(_d.av, _d.ar) + .6, _d.larg + 2.0, _d.av + 1.6]:
		for a: float in [1.57, -1.57, 2.1, -2.1, 1.0, -1.0, 2.7, -2.7, PI, 0.0]:
			var q := o + _vers(cap + a * cote) * r; var g := _fond(q)
			if genre == "mer" or (g < -FLOTTE and not en_vol): q.y = g if g > -FLOTTE else clampf(o.y, g + .1, -FLOTTE) if p.submerged else -FLOTTE
			elif en_vol: q.y = maxf(o.y, _sous(q, 2.0))
			else: q.y = _sous(q, minf(1.3, h + .3))
			if genre != "mer" and not en_vol and absf(q.y - o.y) > maxf(1.4, h * .35): continue
			forme.transform = Transform3D(Basis(), q + Vector3.UP * .95)
			if e.intersect_shape(forme, 1): continue
			if e.intersect_ray(PhysicsRayQueryParameters3D.create(o + Vector3.UP * .9, q + Vector3.UP * .9, 2)).is_empty(): return q
	o.y = maxf(o.y, _sous(o, 1.0)) if _fond(o) > -FLOTTE or en_vol else minf(o.y, -FLOTTE); return o
## « Interagir » en selle : descendre. Faux si la touche sert a autre chose.
func interagit() -> bool:
	if _ouvre(): return false
	if en_vol and _haut() > CHUTE_OK: _pose_auto = not _pose_auto; Game.toast.emit("Elle se pose, tiens-toi bien" if _pose_auto else "Elle reprend son vol", "info")
	else: Game.dressage.descendre()
	return true
func _ouvre() -> bool: ## depuis la selle, on pousse une porte et on ramasse un sac
	var h: Dictionary = p.actions.tgt; var s: Dictionary = Game.structures.structures.get(h.get("id", 0), {}) if h.get("kind", "") == "structure" else {}
	return h.get("kind", "") == "sac" or (not s.is_empty() and Game.structures.def(s.b).get("door", false))
func aide() -> void: ## texte sous le viseur, en selle
	var k: String = "[%s] " % Settings.key_name("interagir"); var t := ""
	if _ouvre(): t = k + ("Prendre : %s" % p.actions.tgt.name if p.actions.tgt.kind == "sac" else "Pousser la porte")
	elif _pose_auto: t = "Elle cherche à se poser"
	elif _t < 6.0: t = k + ("Se poser et descendre" if en_vol and _haut() > CHUTE_OK else "Descendre")
	var inf := {}; var a: Node = p.actions
	if a.tool() == "bow": # la jauge de sommeil se suit de loin
		var q: Dictionary = Game.creatures.ray(p.aim_ray()[0], p.aim_ray()[1], 45.0, true); var c: Creature = Game.creatures.list.get(q.id) if q else null
		if c: inf = {"kind": "creature", "id": c.id, "name": c.title(), "hp": c.hp, "max": c.max_hp}; a._infos(c, inf)
	a._set_prompt(t, inf)
# ------------------------------------------------------------------ gabarit et chocs
## A terre, des colonnes suivent le corps, une autre porte le cavalier ; dans l'eau et en vol, des boules.
func _forme() -> void:
	var l := [] ## [avance, bas, haut, rayon]
	var r := clampf(float(_d.larg) * .85, .3, 1.7) * _gab; var g := _garde(); var z: float = _d.jambes
	if not en_vol and genre != "mer":
		var nez: float = lerpf(_d.av, _d.nez, .5) if _d.tete < 3.0 and genre == "terre" else _d.av; var haut := maxf(_d.haut + z, g + .4)
		l = [[-_d.siege.z, g, maxf(_d.siege.y + z + (1.15 if _gab > .9 else .2), g + .4), minf(r, .32)]]
		var x0: float = r - _d.ar * _gab; var x1 := maxf(nez * _gab - r, x0); var n := maxi(1, ceili((x1 - x0) / (r * 1.5)))
		for i in n + 1: l.append([lerpf(x0, x1, float(i) / n), g, haut, r])
	elif genre == "mer":
		r = clampf(minf(_d.larg, (_d.haut - _d.bas) * .5), .3, 1.4) * _gab; l = [[lerpf(_d.av, _d.nez, .6) - r, 0, 0, r], [0.0, 0, 0, r], [r - _d.ar, 0, 0, r]]
	else: r = clampf(_d.env * .17, .45, maxf(.45, _d.jambes * .85)) * _gab; l = [[0.0, 0, 0, r], [_d.nez - r * .6, 0, 0, r * .6]]
	for i in maxi(l.size(), _formes.size()):
		if i >= _formes.size(): var n := CollisionShape3D.new(); p.add_child(n); _formes.append(n)
		_formes[i].disabled = i >= l.size()
		if i >= l.size(): continue
		var e: Array = l[i]; var f: Shape3D
		if e[2] > e[1]: f = CylinderShape3D.new(); f.radius = e[3]; f.height = e[2] - e[1]
		else: f = SphereShape3D.new(); f.radius = e[3]
		_formes[i].shape = f; _formes[i].set_meta("ou", Vector2(e[0], (e[1] + e[2]) * .5))
	_oriente()
func _oriente() -> void:
	var f := _vers(cap)
	for s in _formes: if not s.disabled: var o: Vector2 = s.get_meta("ou"); s.position = f * o.x + Vector3.UP * o.y
func _tient() -> bool: ## rien ne touche le gabarit
	var q := PhysicsShapeQueryParameters3D.new(); q.collision_mask = 2 | 4
	for s in _formes:
		if s.disabled: continue
		q.shape = s.shape; q.transform = Transform3D(Basis(), p.global_position + s.position)
		if p.get_world_3d().direct_space_state.intersect_shape(q, 1): return false
	return true
func _garde() -> float: return clampf(_d.bas * .45, .35, 1.1) ## ce qui est plus bas s'enjambe
## Avance en glissant le long des obstacles ; plat : aucun choc ne souleve la bete.
func _glisse(m: Vector3, plat: bool) -> void:
	var o := p.global_position; var l := m.length() + .05; _pousse(m, plat); var e := p.global_position - o
	if e.length() > l: p.global_position = o + e.limit_length(l) # prise dans un tronc en tournant : elle s'en ecarte sans sauter
func _pousse(m: Vector3, plat: bool) -> void:
	for i in 5:
		var k := p.move_and_collide(m, false, .003, true)
		if k == null: return
		_heurt = _t; var n := k.get_normal()
		if plat: n.y = 0.0
		if n.length() < .15: return
		m = k.get_remainder().slide(n.normalized())
		if plat: m.y = 0.0
		if m.length() < .0005: return
func _sous(q: Vector3, haut: float) -> float: ## relief ou plancher sous ce point ; haut : marche encore franchissable
	var g := _fond(q)
	if _bati:
		var x := p.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3.UP * haut, q + Vector3.DOWN * 40.0, 2))
		if x and x.normal.y > .5: g = maxf(g, x.position.y)
	return g
func _haut() -> float: return p.global_position.y - maxf(_sous(p.global_position, .5), 0.0) - _d.jambes ## hauteur de vol, des pattes au sol
static func _vers(y: float) -> Vector3: return Vector3(-sin(y), 0, -cos(y))
static func _cap_de(b: Vector3) -> float: return atan2(-b.x, -b.z)
static func _fond(q: Vector3) -> float: return Game.world.height(q.x, q.z)
# ------------------------------------------------------------------ mouvement
## Un pas de physique. iv : touches de direction ; libre : le joueur commande (pas de panneau ouvert, pas etourdi).
func bouge(iv: Vector2, libre: bool, dt: float) -> void:
	_t += dt; _pres_t -= dt
	if _pres_t <= 0.0: _pres_t = .2; _bati = not Game.structures.near(p.global_position, 16.0).is_empty()
	for g in recharge: recharge[g] = maxf(0.0, recharge[g] - dt)
	if not _reste_en_selle(dt): return
	var avant := p.global_position; _c0 = cap; _p0 = avant; _t0 = tang; _r0 = roulis
	var but := Vector3(iv.x, 0, iv.y).rotated(Vector3.UP, p.yaw); var vit := vitesses(_f)
	var dem := _demande(iv, but); var court: bool = libre and dem[1] > 0.0 and Input.is_action_pressed("courir") and not _essouffle
	if _pose_auto and iv.y < -.3: _pose_auto = false
	if genre == "mer": _mer(dem, court, libre, vit, dt)
	elif en_vol: _vole(dem, court, libre, vit, dt)
	else: _marche(dem, court, libre, vit if genre == "terre" else Vector2(2.6, 4.2), dt)
	if p.mount == 0: return
	_respire(dt); _gab_t -= dt
	if _gab < 1.0 and _gab_t <= 0.0: # des qu'il y a la place, elle reprend toute sa largeur
		_gab_t = .4; var g := _gab; _gab = minf(1.0, g + .25); _forme()
		if not _tient(): _gab = g; _forme()
	_c1 = cap; _p1 = p.global_position
	p.velocity = (_p1 - avant) / maxf(dt, .001); _ressort(p.velocity, dt); p.on_ground = _au_sol; p.swimming = false; p.running = false; p.crouching = false; p.gliding = false; p.climbing = false; p._air_t = 0.0; p._peak = _p1.y; p.state = "monte"
	p.progress.stats.distance += minf(Vector2(p.velocity.x, p.velocity.z).length() * dt, 2.0)
func _reste_en_selle(dt: float) -> bool:
	var f: Dictionary = Game.dressage.fiches.get(p.mount, {})
	if f.is_empty() or f.cav != Net.me(): change(0); return false
	_absente = 0.0 if creature() else _absente + dt
	var tombee: bool = f.terre > 0.0 or (creature() and _c.dead)
	if not tombee and not p.dead and not p.sleeping and not p.raft and not p.assis and _absente < 2.0 and f.id != 0: return true
	Game.dressage.descendre(); change(0); return false
func _respire(dt: float) -> void:
	if _effort > 0.0: souffle = maxf(0.0, souffle - _effort * dt); _repos = .8
	else:
		_repos -= dt
		if _repos <= 0.0: souffle = minf(100.0, souffle + (11.0 if absf(v) > 1.0 else 16.0) * dt)
	if souffle <= 0.0 and not _essouffle: _essouffle = true; Sfx.at("souffle", p.global_position, -4.0, .8); _dire("souffle", "Elle est à bout de souffle")
	elif souffle > 28.0: _essouffle = false
	_effort = 0.0
## Direction demandee -> [cap vise, sens (1 avance, -1 recule, 0 rien)]. Reculer sans tourner reste toujours possible : on ne reste jamais coince.
func _demande(iv: Vector2, but: Vector3) -> Array:
	if iv.length() < .2: return [cap, 0.0]
	if iv.y > .3 and absf(wrapf(_cap_de(but) - cap, -PI, PI)) > 1.75: return [wrapf(cap - iv.x * .9, -PI, PI), -1.0]
	return [_cap_de(but), 1.0]
## Tourne vers un cap, d'autant plus lentement qu'elle est grande et rapide ; renvoie l'ecart restant.
func _tourne(but: float, tr: float, dt: float) -> float:
	var e := wrapf(but - cap, -PI, PI)
	_vr = move_toward(_vr, clampf(e * 4.5, -tr, tr), tr * 6.0 * dt); cap = wrapf(cap + _vr * dt, -PI, PI); _oriente(); return absf(e)
func _ressort(nv: Vector3, dt: float) -> void:
	const W := 14.0
	_e0 = _e; _ev -= (nv - _nv).limit_length(20.0); _nv = nv; var j := _ev + _e * W; var k := exp(-W * dt); _ev = (_ev - j * W * dt) * k; _e = ((_e + j * dt) * k).limit_length(.5)
func _elan() -> Vector3: return _e0.lerp(_e, _u())
func _penche(pt: float, rl: float, w: float, dt: float) -> void: ## tangage et roulis, par un ressort sans rebond
	_vt += (w * w * (pt - tang) - 2.0 * w * _vt) * dt; tang += _vt * dt; _vro += (w * w * (rl - roulis) - 2.0 * w * _vro) * dt; roulis += _vro * dt
func _obstacle(f: Vector3) -> void: ## un mur ou un arbre en face : elle ralentit avant de le toucher
	if absf(v) < 2.0: return
	var k := p.move_and_collide(f * v * .3, true, .003)
	if k == null: return
	var n := k.get_normal(); n.y = 0.0; var face := -f.dot(n.normalized()) * signf(v)
	if face > .35: v = minf(absf(v), maxf(sqrt(50.0 * k.get_travel().length()), 1.6) / face) * signf(v)
func _contourne(but: float) -> float: ## un mur pris de biais, un tronc : elle le longe au lieu d'y pousser le nez
	var u := _vers(but); var k := p.move_and_collide(u * maxf(absf(v) * .35, .4), true, .003)
	if k == null: return but
	var n := k.get_normal(); n.y = 0.0; n = n.normalized(); var face := -u.dot(n); var corps := k.get_collider() as CollisionObject3D
	return but if face < .2 or face > (.98 if corps and corps.collision_layer & 4 else .9) else _cap_de(u + n * face)
func _marche(dem: Array, court: bool, libre: bool, vit: Vector2, dt: float) -> void:
	var o := p.global_position; var h: float = _d.haut + _d.jambes; var nageuse: bool = _f_def().get("swim", false); var nage := nageuse and _au_sol and _sol < -h * .55; var galop := court and not nage
	var tr := clampf(4.0 / pow(maxf(h, .8), .62), 1.0, 3.6) * lerpf(1.0, .6, clampf(absf(v) / vit.y, 0.0, 1.0)) * (1.0 if _au_sol else .35)
	if dem[1] > 0.0: dem[0] = _contourne(dem[0])
	var e := _tourne(dem[0], tr if dem[1] >= 0.0 else tr * .5, dt); var acc := clampf(15.0 / pow(maxf(h, .8), .65), 4.0, 15.0); var vb := 0.0
	if dem[1] > 0.0: vb = (vit.y if galop else vit.x) * clampf(1.12 - e * .55, .12, 1.0)
	elif dem[1] < 0.0: vb = -clampf(vit.x * .4, 1.3, 2.6)
	var f := _vers(cap); var av := f * (1.0 if v >= 0.0 else -1.0)
	if _au_sol:
		if o.y <= _fond(o) + .3: var l := maxf(1.4, absf(v) * .3); vb *= clampf(1.0 - (_fond(o + av * l) - _fond(o)) / l * .5, .35, 1.12)
		if nage: vb = clampf(vb, -2.0, vit.y * .62)
		elif _sol < -.35: vb *= lerpf(1.0, .6, clampf(-_sol / maxf(h * .5, .5), 0.0, 1.0)) # patauge
		if not nageuse: vb = clampf(vb, -_rive(o, av, acc, h), _rive(o, av, acc, h))
		v = move_toward(v, vb, acc * dt * (1.9 if absf(vb) < absf(v) or vb * v < 0.0 else 1.0))
	if galop and v > vit.x: _effort = 6.2
	if libre and p._jump_buf > 0.0 and _au_sol and not nage:
		p._jump_buf = 0.0
		if genre == "air": _decolle(); return
		if _essouffle or souffle < 8.0: _dire("souffle", "Elle est à bout de souffle")
		else: vy = sqrt(2.0 * GRAV * clampf(1.7 - h * .22, .45, 1.35)); _au_sol = false; souffle -= 8.0; _repos = .8; Sfx.at("balayage", o, -8.0, .7)
	# a plat : murs, arbres, falaises et eau profonde l'arretent
	_obstacle(f); var m := _relief(o, f * v * dt + _ecarte(dt), h); _glisse(m, true); var q := p.global_position; q.y = o.y
	if _refuse(o, q, h): q = o # une glissade ne la jette pas a l'eau
	p.global_position = q; var fait := (q - o).dot(f) / dt
	if absf(fait) < absf(v): v = move_toward(v, fait, maxf(absf(v) * 9.0, 12.0) * dt)
	# coincee entre des troncs : elle rentre les flancs pour se faufiler (jamais pres d'une construction)
	_coince += dt
	if dem[1] == 0.0 or q.distance_to(_repere) > .7: _coince = 0.0; _repere = q
	elif _coince > 1.0:
		_coince = .4
		if _gab > .5 and _t - _heurt < .3 and Game.structures.near(q, _d.av + 4.0).is_empty(): _gab = maxf(.45, _gab - .25); _gab_t = 2.0; _forme()
	# hauteur : le relief sous le poitrail, le ventre et la croupe
	var marche := _garde() + .08; var r: float = maxf((_d.av + _d.ar) * .32, absf(v) * .1); var s0 := _sous(q, marche); _sol = s0; var y := s0 * 3.0; var pte := 0.0
	for i: float in [-1.0, -.5, .5, 1.0]: var x := clampf(_sous(q + f * r * i, marche), s0 - r * absf(i) * 1.2, s0 + r * absf(i) * 1.2); y += x * (3.0 - 2.0 * absf(i)); pte += x * i
	y = clampf(y / 9.0, s0 - minf(.12 * h, .3), s0 + .15); pte /= 2.5 * r
	if nageuse and y < -h * .55: y = -h * .55 + sin(_t * 1.6) * .04
	if _au_sol and q.y - y > marche + absf(v) * dt * 2.0: _au_sol = false; vy = minf(_sy, 0.0)
	var yd := clampf((y - _ya) / dt, -14.0, 14.0); _ya = y
	if _au_sol: # suit le sol par un ressort qui connait la pente : ni retard, ni secousse
		_sy += (144.0 * (y - q.y) + 24.0 * (yd - _sy)) * dt; q.y = maxf(q.y + _sy * dt, s0 - .4)
	else:
		vy = maxf(vy - GRAV * dt, -45.0); var dy := vy * dt
		if dy > 0.0 and p.test_move(p.global_transform, Vector3.UP * dy): vy = 0.0; dy = 0.0
		q.y += dy
		if q.y <= y and vy <= 0.0: # retombe : elle plie, son cavalier ne sent presque rien
			q.y = y; _au_sol = true; _sy = 0.0
			if vy < -5.0: Sfx.at("pas_geant" if h > 1.6 else "pas_herbe", q, clampf(-vy * .5 - 6.0, -8.0, 2.0), .9)
			vy = 0.0
	p.global_position = q
	var k := .4 if _f_def().k == "biped" else .75; var pt := 0.0; var rl := 0.0
	if not _au_sol: pt = clampf(vy * .035, -.22, .25) / maxf(1.0, h * .4)
	elif not nage:
		var lat := f.cross(Vector3.UP) * maxf(_d.larg, .4)
		pt = clampf(atan(pte) * k, -.5, .5); rl = clampf(atan((_sous(q - lat, marche) - _sous(q + lat, marche)) / (2.0 * lat.length())) * k * .6, -.25, .25)
	_penche(pt, rl + _vr * absf(v) * .011, clampf(13.0 / sqrt(maxf(h, .8)), 4.0, 12.0), dt)
	allure = "saut" if not _au_sol else "nage" if nage else "repos" if absf(v) < .2 and absf(_vr) < .15 else "galop" if absf(v) > vit.x * 1.12 else "marche"
func _f_def() -> Dictionary: return Data.creatures[_f.kind]
func _gue(h: float) -> float: return clampf(h * .42, .5, 2.4) ## profondeur ou une bete a encore pied
func _noie(q: Vector3, h: float) -> bool: return _fond(q) < -_gue(h) and _sous(q, _garde() + .1) < -_gue(h)
## Vitesse permise par l'eau devant : elle ralentit d'elle-meme et s'arrete net au bord.
func _rive(o: Vector3, av: Vector3, acc: float, h: float) -> float:
	var l := v * v / (3.0 * acc) + .8; var g := _fond(o)
	for i in range(1, 7):
		var q := o + av * (l * i / 6.0)
		if _fond(q) < g and _noie(q, h): _dire("eau", "Elle refuse d'aller plus loin dans l'eau"); return sqrt(3.0 * acc * l * (i - 1) / 6.0)
	return INF
func _refuse(a: Vector3, b: Vector3, h: float) -> bool: ## eau trop profonde ou paroi entre ces deux points ?
	if a.distance_squared_to(b) < 1e-9: return false
	var g := _fond(b); var g0 := _fond(a)
	if g < g0 and not _f_def().get("swim", false) and _noie(b, h): return true
	if not _au_sol: return g > a.y + _garde()
	var u := (b - a).normalized(); var r := clampf(h * .5, .8, 1.6); return g > a.y - _garde() * .5 and _fond(a + u * r) - g0 > maxf(r * 1.75, _garde() + .15)
func _relief(o: Vector3, m: Vector3, h: float) -> Vector3: ## longe la paroi ou la rive au lieu de buter
	if not _refuse(o, o + m, h): return m
	var t := _niveau(o + m, .5); var n := t * m.dot(t); return n if not _refuse(o, o + n, h) else Vector3.ZERO
static func _niveau(q: Vector3, e: float) -> Vector3: ## direction de la courbe de niveau
	return Vector3(_fond(q - Vector3(0, 0, e)) - _fond(q + Vector3(0, 0, e)), 0, _fond(q + Vector3(e, 0, 0)) - _fond(q - Vector3(e, 0, 0))).normalized()
func _ecarte(dt: float) -> Vector3: ## les grandes betes ne se traversent pas : elles se poussent
	var r := Vector3.ZERO
	for x: Creature in Game.creatures.list.values():
		if x == _c or x.dead or x.height < _d.haut * .5 or absf(x.pos.y - p.global_position.y) > 3.0: continue
		var u := p.global_position - x.pos; u.y = 0.0; var m: float = _d.larg + x.radius * .75
		if u.length() < m and u.length() > .01: r += u.normalized() * (m - u.length()) * 5.0 * dt
	return r.limit_length(3.0 * dt)
func _dire(k: String, t: String) -> void: ## un conseil, pas une litanie
	if _t < float(_dit.get(k, -1.0)): return
	_dit[k] = _t + 9.0; Game.toast.emit(t, "info")
	if k == "eau" and _c: _c.cry(-8.0, 1.2)
# ------------------------------------------------------------------ mer
func _mer(dem: Array, court: bool, libre: bool, vit: Vector2, dt: float) -> void:
	var o := p.global_position; var ep := clampf((_d.haut - _d.bas) * .5, .35, 1.6); var haut := clampf(.12 - _d.siege.y, -ep, -ep * .25); var surf := o.y > haut - .5 # ep : demi-epaisseur ; haut : a la surface, le cavalier est au sec
	var monte := (1.0 if Input.is_action_pressed("sauter") else 0.0) - (1.0 if Input.is_action_pressed("accroupir") else 0.0) if libre else 0.0
	var tr := clampf(3.6 / sqrt(maxf(_d.av + _d.ar, 1.0)), 1.0, 2.6) * lerpf(1.0, .7, clampf(absf(v) / vit.y, 0.0, 1.0)); var e := _tourne(dem[0], tr, dt); var acc := clampf(11.0 / sqrt(maxf(_d.av, .8)), 5.0, 11.0); var vb := 0.0
	if dem[1] > 0.0: vb = (vit.y if court else vit.x) * clampf(1.15 - e * .5, .25, 1.0)
	elif dem[1] < 0.0: vb = -1.8
	if court and v > vit.x: _effort = 5.6
	v = move_toward(v, vb, acc * dt * (1.0 if absf(vb) > absf(v) else .7))
	var a := 0.0 # angle de nage : le regard, ou les touches
	if dem[1] > 0.0 and (p.pitch < -.3 or (not surf and absf(p.pitch) > .12)): a = p.pitch
	a = clampf(a + monte * .75, -1.2, 1.1) if v > 1.0 else 0.0; var f := _vers(cap); var vyb := v * sin(a) if v > 1.0 else monte * 2.8
	if monte == 0.0 and a > -.12 and o.y > haut - 3.5: vyb = maxf(vyb, minf((haut + sin(_t * 1.3) * .05 - o.y) * 3.0, 1.8)) # pres de la surface, elle y remonte d'elle-meme
	vy = move_toward(vy, vyb, acc * 1.6 * dt)
	# jamais a sec : elle freine devant les hauts-fonds et les longe
	var m := f * cos(a) * v * dt; var creux := haut - ep * 1.15; var bout: Vector3 = o + f * signf(v) * (absf(v) * .7 + _d.nez * .6)
	if _fond(bout) > maxf(creux, _fond(o)) and absf(v) > 1.6: v = move_toward(v, 1.6 * signf(v), acc * 3.0 * dt)
	if _echoue(o, m, creux):
		var t := _niveau(o, .8); var l := t * m.dot(t); m = l if not _echoue(o, l, creux) else Vector3.ZERO
		if m == Vector3.ZERO: v = move_toward(v, 0.0, 30.0 * dt); _dire("fond", "Pas assez d'eau par ici")
	_glisse(m + Vector3.UP * vy * dt, false); var q := p.global_position
	if _echoue(o, Vector3(q.x - o.x, 0, q.z - o.z), creux): q = Vector3(o.x, q.y, o.z)
	var y := clampf(q.y, minf(maxf(_fond(q), _fond(q + f * _d.av * .8)) + ep * 1.05, haut), haut)
	if y != q.y: vy = move_toward(vy, 0.0, 40.0 * dt); q.y = lerpf(q.y, y, 1.0 - exp(-14.0 * dt)) if absf(q.y - y) < 1.0 else y
	p.global_position = q; var fait := Vector3(q.x - o.x, 0, q.z - o.z).dot(f) / dt / maxf(cos(a), .35)
	if absf(fait) < absf(v) - .1: v = move_toward(v, fait, maxf(absf(v) * 6.0, 8.0) * dt)
	var pt := clampf(atan2((q.y - o.y) / dt, maxf(absf(v), 2.5)), -.9, .8) if v > .5 else 0.0; var lg := maxf(_d.nez, 1.0)
	pt = maxf(pt, asin(clampf((_fond(q + f * lg * .8) + ep * .6 - q.y) / lg, -1.0, .9))) # ni le museau dans le fond
	_penche(pt, clampf(_vr * .28, -.45, .45) * clampf(absf(v) / 4.0, .2, 1.0), 6.0, dt)
	allure = "nage"; _au_sol = false
static func _echoue(o: Vector3, m: Vector3, creux: float) -> bool: ## pas assez d'eau au bout de ce pas ; revenir vers le large reste permis
	return m.length_squared() > 1e-9 and _fond(o + m) > creux and _fond(o + m) > _fond(o) - .001
# ------------------------------------------------------------------ air
func _decolle() -> void:
	if _essouffle or souffle < 6.0: _dire("souffle", "Elle est à bout de souffle"); return
	if p.test_move(p.global_transform, Vector3.UP * 2.5): _dire("plafond", "Pas la place de décoller ici"); return
	en_vol = true; _au_sol = false; vy = 5.5; souffle -= 5.0; _repos = .8; _reste = _d.jambes; _forme(); Sfx.at("balayage", p.global_position, 0.0, .5)
func _vole(dem: Array, court: bool, libre: bool, vit: Vector2, dt: float) -> void:
	var o := p.global_position; var sol := _sous(o, .5); var eau := sol < -.05; sol = maxf(sol, 0.0); var alt: float = o.y - sol - _d.jambes
	var up := libre and Input.is_action_pressed("sauter"); var down := (libre and Input.is_action_pressed("accroupir")) or _pose_auto; court = court and not down
	if _pose_auto: dem = [cap, 0.0]
	# l'angle suit le regard quand on avance ; un pique prend de la vitesse, la montee en coute
	var a := 0.0; var vb := 0.0
	if dem[1] > 0.0:
		vb = vit.y if court else vit.x
		if absf(p.pitch) > .1: a = clampf(p.pitch - .1 * signf(p.pitch), -1.25, .75)
	elif dem[1] < 0.0: vb = -1.5
	var pret: bool = Game.world.is_ready_at(o + _vers(cap) * maxf(v, 0.0) * 1.6); var pique := a < -.5 and alt > 3.0 and pret
	if not pret: vb = minf(vb, vit.x * .5) # le monde n'est pas encore la : elle ralentit
	if pique: v = minf(v + 11.0 * sin(-a) * dt, vit.y * 1.6)
	else: v = move_toward(v, vb, (6.0 if vb > v else 3.2 if v > vit.y else 4.5) * (2.5 if not pret or (down and alt < 6.0) else 1.0) * dt)
	if down and alt < 8.0: v = minf(v, maxf(2.5 + alt * 1.4, v - 14.0 * dt))
	var e := _tourne(dem[0], clampf(3.4 / sqrt(maxf(_d.env, 1.0)), .95, 1.9) * lerpf(1.35, .85, clampf(v / vit.y, 0.0, 1.0)), dt); if e > .6 and v < 4.0: v = minf(v, 3.0)
	var f := _vers(cap); _obstacle((f * cos(a) + Vector3.UP * sin(a)).normalized()); var vyb := maxf(v, 0.0) * sin(a); var h := v * cos(a)
	if up: vyb = maxf(vyb, 0.0) + 5.0
	elif down: vyb = minf(vyb, 0.0) - (9.0 if _pose_auto else 6.0)
	elif vyb == 0.0 and dem[1] > 0.0 and not court: vyb = -.25 # plane, et perd un peu de hauteur
	if vyb > .5 and _essouffle: vyb = -.8
	elif vyb > .5: _effort = 3.2 * clampf(vyb / 5.0, .3, 1.5)
	if court and v > vit.x * 1.05 and not pique: _effort += 5.0
	if vyb > 0.0: vyb *= clampf((sol + 85.0 - o.y) / 12.0, 0.0, 1.0)
	# relief devant : elle se cabre a temps, et ne passe jamais au travers
	var besoin := -INF; var marge := 0.0 if down else .5 if a < -.1 or v < 4.0 else 2.0 # besoin : montee qu'il faut au moins pour passer partout devant
	for t: float in [.2, .45, .8, 1.3]: besoin = maxf(besoin, (maxf(_fond(o + f * maxf(h, 0.0) * t), 0.0) + _d.jambes + marge - o.y) / t)
	if besoin < .05: besoin = minf(besoin, -.9)
	if besoin > 9.0: v = move_toward(v, 3.0, 22.0 * dt)
	vyb = maxf(vyb, minf(besoin, 11.0))
	if vyb < 0.0: vyb = maxf(vyb, -maxf(alt * 2.4, .9)) # arrondi avant de toucher
	vy = move_toward(vy, vyb, (26.0 if besoin > 0.0 else 14.0) * dt); var dy := vy * dt
	if _reste > 0.0: var k := _reste * (1.0 - exp(-6.0 * dt)); _reste = _reste - k if _reste > .02 else 0.0; dy += k # les pattes se replient sans que le dos s'enfonce
	var m := f * h * dt; var g1: float = maxf(_fond(o + m), 0.0) + _d.jambes * .9
	if _reste == 0.0 and g1 > o.y + dy:
		dy = minf(g1 - o.y, 14.0 * dt)
		if g1 > o.y + dy + 1.2: m = Vector3.ZERO; v = move_toward(v, 0.0, 40.0 * dt)
	_glisse(m + Vector3.UP * dy, false); var q := p.global_position
	var fait := Vector3(q.x - o.x, 0, q.z - o.z).dot(f) / dt; if fait < h - .3 and h > 0.0: v = move_toward(v, maxf(fait, 0.0), maxf(v * 5.0, 8.0) * dt)
	var bas: float = maxf(_sous(q, .5), 0.0) + _d.jambes + (1.0 if eau else 0.0)
	if _reste == 0.0 and q.y < bas: q.y = lerpf(q.y, bas, 1.0 - exp(-12.0 * dt)) if bas - q.y < 1.0 else bas; vy = maxf(vy, 0.0)
	p.global_position = q
	if _reste == 0.0 and q.y <= bas + .12 and vy <= .2:
		if eau and _pose_auto: _pose_auto = false; Game.dressage.descendre()
		elif not eau and ((v < 5.5 and (down or dem[1] <= 0.0)) or _essouffle): _atterrit()
	_penche(clampf(atan2((q.y - o.y) / dt, maxf(v, 5.0)) * .85, -1.05, .75), clampf(_vr * .62, -.85, .85) * clampf(v / 7.0, .15, 1.0), 6.5, dt)
	allure = "pique" if pique and v > vit.x * 1.1 else "plane" if v > 4.0 and vy < .6 and not court else "vol"
func _atterrit() -> void: ## les pattes se tendent : l'origine passe du centre du corps au sol, le dos ne bouge pas
	en_vol = false; _au_sol = true; vy = 0.0; _sy = 0.0; _ya = p.global_position.y; v = clampf(v, 0.0, 3.5); _forme(); Sfx.at("pas_geant", p.global_position, -8.0, 1.1)
	if not _tient(): _gab = .5; _forme()
	if _pose_auto: _pose_auto = false; Game.dressage.descendre()
# ------------------------------------------------------------------ image : creature, assise, camera
func _u() -> float: return clampf(Engine.get_physics_interpolation_fraction(), 0.0, 1.0)
func pose() -> Dictionary: ## ce que lisent les cerveaux chez l'hote
	var x := _elan()
	return {"pos": _p0.lerp(_p1, _u()) + Vector3(x.x, maxf(x.y, -.05) if _au_sol else x.y, x.z), "yaw": lerp_angle(_c0, _c1, _u()), "pitch": lerpf(_t0, tang, _u()), "roll": lerpf(_r0, roulis, _u()), "speed": absf(v), "state": allure, "st": ETATS[allure], "vue": Basis.from_euler(Vector3(p.pitch, p.yaw, 0)) * Vector3.FORWARD}
func suit(c: Creature) -> bool: ## chez un invite, une monture ne suit pas l'hote : elle est ou est son cavalier
	if Net.is_host(): return false
	if c != _c or p.mount == 0: return Game.players_root.suit(c)
	image(); c.seen = 0.0; return true
func image() -> void: if creature(): Game.players_root.pose_sur(_c, pose())
func tete(dt: float) -> void: ## les yeux, au-dessus de l'assise reelle du dos, dont les secousses sont amorties
	if creature() == null: return
	var s := _c.transform.affine_inverse() * assise(_c).origin
	_a = s if _a == Vector3.INF else _a.lerp(s, 1.0 - exp(-(5.0 + 10.0 * _a.distance_to(s)) * dt))
	p.head.position = _c.transform * _a + Vector3.UP * (OEIL + (minf(_elan().y + .05, 0.0) if _au_sol else 0.0)) - p.global_position
func recul() -> Vector2: ## camera a la 3e personne : [distance, hauteur] de plus que pour un joueur a pied
	var l: float = _d.av + _d.ar + _d.larg; return Vector2(clampf(l * .8 + _d.env * .25, .8, 9.0), clampf(l * .16, .2, 1.8))
func cadence() -> float: return 1.75 / clampf(_d.haut, 1.0, 4.0) ## balancement de la main
func rapide() -> bool: return absf(v) > vitesses(_f).x * 1.15
func recale(q: Vector3) -> void: p.global_position = q; _p0 = q; _p1 = q; v = 0.0; vy = 0.0; _ya = q.y; _sy = 0.0; _nv = Vector3.ZERO; _e = _nv; _ev = _nv; _e0 = _nv ## un saut voulu, sans ressort
# ------------------------------------------------------------------ mains : attaques de la monture, arc depuis la selle
func repas() -> bool: ## le clic droit mange ou boit ce qu'on a en main ; un repas inutile ne prive pas du coup special
	var o: Dictionary = p.actions.item(); var k: String = o.get("k", "")
	return p.nourrit(o) if k in ["food", "heal"] else k == "drink" and p.thirst <= 97.0 and p.actions._water() > 0
## Remplace les gestes a pied. L'arc, l'arbalete et la bola gardent leurs clics ; un repas en main se mange du clic droit.
func mains(dt: float) -> void:
	var a: Node = p.actions; var k: String = a.item().get("k", ""); var g := Input.is_action_pressed("attaquer"); var gp := Input.is_action_just_pressed("attaquer"); var d := Input.is_action_pressed("utiliser"); var dp := Input.is_action_just_pressed("utiliser")
	if a._held: g = false; gp = false; a._held = Input.is_action_pressed("attaquer")
	a._tick_swing(dt); a.guarding = false; if a.fishing.active(): a.fishing.stop()
	if a.site() and a.site().actif: a.site().quitter(); a.say("Descends de ta monture pour construire")
	if a.tool() == "bow": a._bow(g, d, dt)
	elif a.tool() == "bola": a._bola(g, dt)
	else:
		a._aim = false
		if gp and k == "build": a.say("Descends de ta monture pour construire")
		elif gp and a.tool() == "rod": a.say("Descends de ta monture pour pêcher")
		elif g and k != "build" and a.tool() != "rod": attaque("coup")
		if dp and not repas(): attaque("special")
		elif dp and a.cd <= 0.0: a._start_eat()
		if a._eat >= 0.0:
			a._eat -= dt
			if not d: a._eat = -1.0; p.hand.stop()
			elif a._eat <= 0.0: a._eat = -1.0; a.cd = .35; p.eat(p.slot)
	if Input.is_action_just_pressed("demolir"): attaque("cri")
	if Input.is_action_just_pressed("interagir"): a._interact()
func attaque(g: String) -> void:
	if recharge[g] > 0.0 or creature() == null or _c.dead: return
	recharge[g] = delais[g]; Game.dressage.attaque_monture(g, p.aim_dir()); p._calm = 0.0
	match g:
		"coup": p.kick(0, -.018); p.hand.recoil(.35)
		"special": p.kick(0, .03); p.shake(.35); p.hand.recoil(.7)
		"cri": p.shake(.5)
	Game.event.emit("coup_monture", {"genre": g, "delai": delais[g]})
