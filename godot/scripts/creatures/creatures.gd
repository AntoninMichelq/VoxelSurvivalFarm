class_name Creatures extends Node3D
## Faune : simulation sur l'hote, diffusion compacte ~12 Hz, interpolation chez les invites. API : list, ray, hit, noise, spawn_at, hunting.
signal struck(id: int, peer: int, dmg: float) ## hote : un joueur vient d'etre touche
signal acte(c: Creature, type: String) ## une bete commence une action, chez chacun
const ACTS: Array[String] = ["cry", "roar", "bite", "claw", "headbutt", "wall", "tail", "stomp", "boom", "leap", "charge", "dive", "spit", "splash", "crache", "grab", "secoue", "souffle", "jet", "appel", "affut", "eclat", "decharge", "gratte"]
const ALT_BLOOD := 1.35 ## une proie qui saigne se sent de loin
const NET_DT := 1.0 / 12.0
const Q := 0.02 ## pas de quantification des positions (m)
const REPIT := 20.0 ## secondes pendant lesquelles les betes ignorent un joueur qui vient de reapparaitre
var list := {} ## id -> Creature
var fx: CreatureFx
var spawner: CreatureSpawner
var capture: CreatureCapture ## sommeil, bola, curiosite, bouchees
# --- etat partage par les cerveaux (hote)
var brains: Array[CreatureBrain] = []; var land: Array[CreatureBrain] = []
var prey := {} ## peer -> CreaturePrey (vivants)
var tous := {} ## pareil, joueurs en repit compris : ce que voient leurs compagnons
var allies: Array[CreatureBrain] = []; var escortes := {} ## cerveaux des compagnons ; peer -> marche du maitre (Allie)
var sentier_t := 0.0 ## un seul calcul de chemin a la fois
var betes := {}; var suites := {} ## id -> bete vue comme une proie ; id -> plaies, venin, brulure, gel en cours
var _morts := {}; var _repit := {} ## joueur -> lieu de sa mort ; joueur reapparu -> fin du repit : sans lui, la meute restee sur place le tue sans fin
var eyes := {} ## peer -> derniere position connue, morts compris : qui voit quoi
var alerted: Array = [] ## creatures entrees en chasse depuis la derniere lecture (statistiques, essais)
var spits: Array = []; var clock := 0.0; var night := false; var has_builds := false; var difficulty := 1; var temper := 1.0
var cost_ms := 0.0 ## cout moyen de l'IA par image
var _kinds: Array = []; var _kind_i := {}; var _next := 1; var _queue: Array = []; var _net_t := 0.0; var _tidy := 0.0; var _frame := 0; var _gone := {}; var _los_q := PhysicsRayQueryParameters3D.new()
var _aim := [0, 0] ## derniere creature visee a la tete : [id, ms]
var _herds := 0
var hunts := 0 ## chasses entre dinosaures en cours
var _res := {} ## especes dont les modeles sont charges : kind -> [scenes] ; _wait : en cours de chargement
var _wait := {}; var _rank_t := 0.0
func _ready() -> void:
	fx = CreatureFx.new(); fx.name = "Fx"; add_child(fx)
	_kinds = Data.creatures.keys(); _kinds.sort()
	for i in _kinds.size(): _kind_i[_kinds[i]] = i
	spawner = CreatureSpawner.new(); spawner.m = self
	capture = CreatureCapture.new(); capture.m = self; add_child(capture)
	Net.register_op("hit", _hit_check, _hit_apply)
	Game.event.connect(_on_event)
func _exit_tree() -> void: ## rompt les references croisees troupeau <-> cerveaux
	for b in brains: b.herd = {}
	brains.clear(); land.clear(); allies.clear(); betes.clear(); _queue.clear()
# ------------------------------------------------------------------ interface publique
func ray(from: Vector3, dir: Vector3, dist: float, sauvages := false) -> Dictionary: ## sauvages : les coups et les fleches passent a travers les compagnons
	var best: Creature = null; var bd := dist; var crit := false; dir = dir.normalized()
	for c: Creature in list.values():
		if c.dead or (sauvages and Game.dressage.par_id.has(c.id)): continue
		var h := c.ray_test(from, dir, bd)
		if h >= 0.0: best = c; bd = h; crit = c.ray_crit
	if best == null: return {}
	if crit: _aim = [best.id, Time.get_ticks_msec()]
	return {"kind": "creature", "id": best.id, "pos": from + dir * bd, "dist": bd, "crit": crit}
## dmg : degats definitifs (critique deja compte par l'appelant). why : "joueur", "piege", "baliste"...
func hit(id: int, dmg: float, from: Vector3, why := "joueur") -> void:
	if allie(id): return
	var loot := 0.0
	if Game.player and Game.player.has_method("fx") and why == "joueur": loot = Game.player.fx("loot")
	var crit: bool = _aim[0] == id and Time.get_ticks_msec() - int(_aim[1]) < 250
	Net.op("hit", {"id": id, "dmg": dmg, "from": from, "why": why, "loot": loot, "crit": crit})
func noise(pos: Vector3, radius: float) -> void: ## bruit : attire les dinosaures, fait fuir le reste
	if Net.is_host(): _hear(pos, radius)
	else: _noise.rpc_id(1, pos, radius)
func spawn_at(kind: String, pos: Vector3, alpha := false) -> int: ## hote ; renvoie l'id
	if not Net.is_host() or not Data.creatures.has(kind): return 0
	return _spawn(kind, pos, alpha, new_herd(pos), randi() % 4)
func hunting(peer: int) -> bool: ## une creature pourchasse-t-elle ce joueur ?
	for c: Creature in list.values(): if c.hunting and c.look_at_peer == peer: return true
	return false
# ------------------------------------------------------------------ hote : boucle
func _process(dt: float) -> void:
	if not Game.running or Game.world == null: return
	dt = minf(dt, .1); clock += dt; _rank_t -= dt
	if _rank_t <= 0.0: _rank_t = .25; _ranks()
	has_builds = Game.structures != null and Game.structures.structures.size() > 0
	if Net.is_host():
		var t0 := Time.get_ticks_usec(); _host(dt); cost_ms = lerpf(cost_ms, (Time.get_ticks_usec() - t0) * .001, .05)
	else: _guest(dt)
func _host(dt: float) -> void:
	_frame += 1; difficulty = clampi(int(Settings.v.difficulte), 0, 3); night = Game.is_night()
	temper = [.6, 1.0, 1.2, 1.4][difficulty] * (1.15 if night else 1.0)
	_track(dt); spawner.tick(dt)
	if _queue.size() > 0 and loaded(_queue[0].kind):
		var e: Dictionary = _queue.pop_front(); _spawn(e.kind, e.pos, e.alpha, e.herd, e.v)
	elif _queue.size() > 1 and _frame % 8 == 0: _queue.push_back(_queue.pop_front()) # l'espece suivante est peut-etre deja prete
	var budget := 14
	var all := brains.duplicate() # une bete peut en tuer une autre pendant le parcours
	for i in all.size():
		var b: CreatureBrain = all[(i + _frame) % all.size()]
		if budget > 0 and clock >= b.next_think and b.c.brain == b:
			budget -= 1; var d := b.think(minf(clock - b.last_think, 1.0)); b.last_think = clock; b.next_think = clock + d * randf_range(.85, 1.15)
			b.c.far = far_of(b.c.pos)
	for i in all.size():
		var b: CreatureBrain = all[i]; b.acc += dt
		if b.c.brain != b: continue
		var s := 1 if b.c.far < 45.0 or b.target != 0 or b.allie else (2 if b.c.far < 100.0 else 3)
		if (i + _frame) % s == 0: b.update(b.acc); b.acc = 0.0
	_hunt_flags()
	if spits.size() > 0: _spits()
	if suites.size() > 0: _suites()
	_tidy -= dt
	if _tidy <= 0.0: _tidy = 1.0; _clean()
	if Net.online:
		_net_t -= dt
		if _net_t <= 0.0: _net_t = NET_DT; _broadcast()
## Les plus proches sont animees a chaque image, les autres de moins en moins souvent : le cout reste borne quelle que soit la foule.
func _ranks() -> void:
	var cs := list.values(); var l := PackedVector2Array() # score, indice : tri natif, sans lambda
	for i in cs.size(): var c: Creature = cs[i]; l.append(Vector2(c._cam_d / (1.0 + minf(c.height, 6.0) * .25) * (.6 if c.hunting else 1.0), i))
	l.sort()
	for i in l.size():
		var r := 0 if i < 9 else (1 if i < 20 else (2 if i < 44 else 3)); var c: Creature = cs[int(l[i].y)]; c._rank = r; c.rig.rank = r
## Vrai quand les modeles de l'espece sont en memoire ; sinon lance leur chargement en arriere-plan (jamais d'a-coup en jeu).
func loaded(kind: String) -> bool:
	if _res.has(kind): return true
	var ok := true
	if not _wait.has(kind):
		var l := []
		for e in ["", "_lod1"]:
			var p := "res://models/creatures/%s%s.glb" % [kind, e]
			if ResourceLoader.exists(p): ResourceLoader.load_threaded_request(p); l.append(p)
		_wait[kind] = l
	for p: String in _wait[kind]: if ResourceLoader.load_threaded_get_status(p) == ResourceLoader.THREAD_LOAD_IN_PROGRESS: ok = false
	if not ok: return false
	var got := []
	for p: String in _wait[kind]: got.append(ResourceLoader.load_threaded_get(p))
	_res[kind] = got; _wait.erase(kind); return true
func _track(dt: float) -> void:
	var ps: Dictionary = Game.players_root.positions() if Game.players_root else {}
	for k in tous.keys(): if not ps.has(k): _morts[k] = tous[k].pos; tous.erase(k); prey.erase(k)
	for k in eyes.keys(): if not Net.players.has(k): eyes.erase(k); escortes.erase(k)
	var selles := {}
	for a in allies: if a.fiche.cav != 0: selles[a.fiche.cav] = a.c
	for k in ps:
		eyes[k] = ps[k]
		if _morts.has(k): # releve sur place par un ami : pas de repit
			if ps[k].distance_to(_morts[k]) > .5: _repit[k] = clock + REPIT
			_morts.erase(k)
		var p: CreaturePrey = tous.get(k); var q: Vector3 = ps[k]
		if p == null: p = CreaturePrey.new(); p.peer = k; p.pos = q; tous[k] = p
		var repos := false
		if _repit.has(k):
			if clock < _repit[k]: repos = true
			else: _repit.erase(k)
		if repos: prey.erase(k)
		else: prey[k] = p
		p.monture = selles.get(k); p.corps = p.monture.radius * CORPS if p.monture else 0.0
		var dv := (q - p.pos) / maxf(dt, .001)
		if dv.length() > 60.0: dv = Vector3.ZERO # teleportation
		p.vel = p.vel.lerp(dv, minf(dt * 7.0, 1.0)); p.pos = q; p.ground = h_exact(q.x, q.z)
		p.stealth = clampf(float(Game.players_root.stealth_of(k)), .1, 2.0); p.in_water = p.ground < -.9 and q.y < 1.2
		var v := p.vel.length(); p.noise = 0.0 if v < 1.0 else (4.0 + v * 1.7) * minf(p.stealth, 1.3) * (1.5 if p.in_water else 1.0)
		p.level = int(Game.players_root.level_of(k)) if Game.players_root.has_method("level_of") else (int(Game.player.level) if Game.player else 1)
		if k == Net.me():
			var cam := get_viewport().get_camera_3d(); p.forward = -cam.global_basis.z if cam else Vector3.ZERO
		elif Game.players_root.avatars.has(k): var av: Node3D = Game.players_root.avatars[k]; p.forward = -Basis.from_euler(Vector3(av.pitch, av.yaw, 0)).z
		if p.held != 0 and (not list.has(p.held) or p.monture): p.held = 0
		if _frame % 20 == 0:
			p.sheltered = has_builds and Game.structures.sheltered(q + Vector3(0, 1, 0))
			p.sight = {"brume": .55, "pluie": .85, "orage": .75, "neige": .85, "tempete_sable": .45, "cendres": .65}.get(Game.world.local_weather(q), 1.0)
func _hunt_flags() -> void:
	for p: CreaturePrey in prey.values(): p.hunters = 0; p.biters = 0
	for p: CreaturePrey in betes.values(): p.hunters = 0; p.biters = 0
	hunts = 0
	for b in brains:
		b.c.hunting = b.target != 0 and not b.stealthy
		if b is BrainLand and b.mode == BrainLand.Mode.PREDATION: hunts += 1
		if b.target == 0: continue
		var p := cible(b.target)
		if p: p.hunters += 1; if b is BrainLand and b.engaged: p.biters += 1
func biters_of(peer: int, me: BrainLand) -> int:
	var p := cible(peer); return (p.biters - (1 if me.engaged else 0)) if p else 0
# ------------------------------------------------------------------ hote : betes entre elles
const CORPS := .7 ## part du rayon d'une bete ou ses flancs arretent un coup
## Une bete vue comme une proie : les memes coups servent contre les joueurs et entre betes. null si elle n'est plus la, ou a terre.
func bete(id: int) -> CreaturePrey:
	var v: Creature = list.get(id)
	if v == null or v.dead or v.brain == null or (v.brain.allie and v.brain.fiche.terre > 0.0): return null
	var p: CreaturePrey = betes.get(id)
	if p == null or p.bete != v: p = CreaturePrey.new(); p.bete = v; p.peer = -id; p.corps = v.radius * CORPS; betes[id] = p
	if p.vu == _frame: return p
	p.vu = _frame; p.pos = v.pos - Vector3(0, 0.0 if v.def.k in ["biped", "quad"] else 1.0, 0) # nageurs et volants : visee au centre du corps
	p.vel = v.fwd() * v.speed; p.ground = h(v.pos.x, v.pos.z); p.in_water = v.st == Creature.St.NAGE
	if p.held != 0 and not list.has(p.held): p.held = 0
	return p
func cible(t: int) -> CreaturePrey: ## joueur (t > 0) ou bete (t = -id) ; une monture et son cavalier ne font qu'un
	if t >= 0: return prey.get(t)
	var p := bete(-t); return prey.get(p.bete.brain.fiche.cav, p) if p and p.bete.brain.allie else p
func sauvages(p: Vector3, r: float) -> Array: ## betes qu'un compagnon peut blesser
	var l := []
	for b in brains:
		if b.allie or b.c.pos.distance_to(p) > r + b.c.radius or intouchable(b.c): continue
		var q := bete(b.c.id); if q: l.append(q)
	return l
func intouchable(v: Creature) -> bool: return v.brain != null and v.brain.lien != 0 ## endormie ou entravee : on est en train de l'apprivoiser
func tenue(id: int) -> bool: return betes.has(id) and betes[id].held != 0 ## dans la gueule d'une autre
func lenteur(v: Creature) -> float: return .55 if suites.has(v.id) and suites[v.id].has("gel") else 1.0
## Suites d'un coup sur une bete : plaie, venin et brulure l'usent peu a peu, le gel la ralentit, l'effroi chasse les petites.
func _suite(v: Creature, n: String, t: float, a: float, by: Creature) -> void:
	if v.brain == null: return
	match n:
		"saigne", "venin", "brule", "gel": suites.get_or_add(v.id, {"t": clock + .8})[n] = [clock + t, a, by.id if by else 0]
		"projete": if by: v.brain.kb += CreatureBrain.flat(v.pos - by.pos).normalized() * a * clampf(by.height / v.height, .2, 1.0)
		"effroi": if by and v.height < by.height * .7: v.brain.effraye(by.pos, t)
		"choc": if v.brain is BrainLand: v.brain.assomme(t)
func _suites() -> void:
	for id: int in suites.keys():
		var e: Dictionary = suites[id]; var v: Creature = list.get(id)
		if v == null or v.dead or v.brain == null: suites.erase(id); continue
		if clock < e.t: continue
		e.t = clock + .8; var tot := 0.0; var qui := 0; var quoi := ""
		for n: String in ["saigne", "venin", "brule", "gel"]:
			if not e.has(n): continue
			if n != "gel": tot += e[n][1] * .8; qui = e[n][2]; quoi = n
			if e[n][0] <= clock: e.erase(n)
		if e.size() == 1: suites.erase(id)
		if tot > 0.0: _coup(v, tot, list.get(qui), quoi)
func _coup(v: Creature, dmg: float, by: Creature, suite := "") -> void: ## hote : une bete en blesse une autre
	var o := {"id": v.id, "dmg": dmg, "from": by.pos if by else v.pos, "why": "predateur", "loot": 0.0, "crit": false, "allie": Game.dressage.par_id.get(by.id, 0) if by else 0}
	if suite != "": o.suite = suite
	Net.op("hit", o)
func new_herd(home: Vector3) -> Dictionary: _herds += 1; return {"id": _herds, "home": home, "goal": home, "t": 0.0, "members": []}
func enqueue(kind: String, pos: Vector3, alpha: bool, herd: Dictionary) -> void: _queue.append({"kind": kind, "pos": pos, "alpha": alpha, "herd": herd, "v": randi() % 4}); loaded(kind)
func queued() -> Array: return _queue
func numero() -> int: ## numero libre pour une nouvelle creature
	_next = _next % 65000 + 1
	while list.has(_next): _next = _next % 65000 + 1
	return _next
func allie(id: int) -> bool: return Game.dressage != null and Game.dressage.par_id.has(id) ## un compagnon, pas une bete sauvage
func _spawn(kind: String, pos: Vector3, alpha: bool, herd: Dictionary, v := 0) -> int:
	var c := _make(numero(), kind, alpha, v); c.yaw = randf() * TAU - PI
	var g := h(pos.x, pos.z); var k: String = c.def.k; var ground := k in ["biped", "quad"]
	if ground: pos.y = g
	c.pos = pos
	var b := _cerveau_de(c.def)
	c.brain = b; b.start(c, self, herd); b.last_think = clock; b.next_think = clock + randf() * .3; brains.append(b); c.far = far_of(pos)
	if ground and b is BrainLand: land.append(b)
	c.apply_pose()
	if herd.has("call") and b is BrainLand: b.spot(herd.call, false)
	return c.id
## Compagnons (scripts/dressage) : le cerveau change quand la bete est adoptee, revient dans le monde ou reprend sa liberte.
const ALLIES := {"swim": "mer", "fish": "mer", "fly": "air", "bird": "air"}
func cerveau_allie(c: Creature, f: Dictionary) -> void:
	var b: CreatureBrain = load("res://scripts/creatures/brain_allie%s.gd" % ("_" + ALLIES[c.def.k] if ALLIES.has(c.def.k) else "")).new()
	b.fiche = f; b.allie = true; _cerveau(c, b); c.hurt_by.clear(); suites.erase(c.id)
func cerveau_sauvage(c: Creature) -> void: _cerveau(c, _cerveau_de(c.def))
func _cerveau(c: Creature, b: CreatureBrain) -> void:
	if c.brain: c.brain.gone(); brains.erase(c.brain); land.erase(c.brain); allies.erase(c.brain)
	if b.allie: allies.append(b)
	c.brain = b; b.start(c, self, new_herd(c.pos)); b.last_think = clock; b.next_think = clock; brains.append(b); c.far = far_of(c.pos)
	if b is BrainLand: land.append(b)
func _cerveau_de(d: Dictionary) -> CreatureBrain:
	match "fish" if d.get("derive", false) else String(d.k):
		"fly": return BrainFly.new()
		"swim": return BrainSea.new()
		"bird": return BrainBird.new()
		"fish": return BrainFish.new()
	return BrainLand.new()
func _make(id: int, kind: String, alpha: bool, v: int) -> Creature:
	var c := Creature.new(); add_child(c); c.setup(id, kind, alpha, self, v); list[id] = c
	if allie(id): Game.dressage.accueille(c)
	return c
func remove(c: Creature) -> void: ## retrait silencieux
	_forget(c); c.queue_free()
func _forget(c: Creature) -> void:
	list.erase(c.id); betes.erase(c.id); suites.erase(c.id); _gone[c.id] = Time.get_ticks_msec()
	if c.brain: c.brain.gone(); brains.erase(c.brain); land.erase(c.brain); allies.erase(c.brain); c.brain = null
func _clean() -> void:
	var now := Time.get_ticks_msec()
	for i in _gone.keys(): if now - int(_gone[i]) > 6000: _gone.erase(i)
	if clock > _hc_t or _hc.size() > 90000: _hc.clear(); _hc_t = clock + 25.0 # suit les creusages
	if prey.is_empty(): return
	for c: Creature in list.values():
		var lim: float = {"bird": 125.0, "fish": 72.0}.get(c.def.k, 120.0 if c.def.cat == "mini" else 180.0)
		if far_of(c.pos) > lim and not allie(c.id): remove(c) # les compagnons vont et viennent avec leur fiche
func far_of(p: Vector3) -> float:
	var b := INF
	for q: CreaturePrey in prey.values(): b = minf(b, q.pos.distance_squared_to(p))
	return sqrt(b) if b < INF else 60.0
func near(p: Vector3, d: float) -> bool: return far_of(p) < d
# ------------------------------------------------------------------ hote : monde vu par les cerveaux
var _hc := {} ## hauteurs memorisees aux noeuds d'une grille de 1 m : World.height coute ~20 us
var _hc_t := 0.0
func _node(i: int, j: int) -> float:
	var k := (i + 1048576) * 2097152 + j + 1048576; var v: Variant = _hc.get(k)
	if v == null: v = Game.world.height(float(i), float(j)); _hc[k] = v
	return v
func h(x: float, z: float) -> float: ## approchee, pour les sondes
	var i := floori(x); var j := floori(z); var u := x - i; var w := z - j
	return lerpf(lerpf(_node(i, j), _node(i + 1, j), u), lerpf(_node(i, j + 1), _node(i + 1, j + 1), u), w)
func h_exact(x: float, z: float) -> float: return Game.world.height(x, z)
func biome_open(c: Creature) -> float: ## 1 en terrain degage, moins sous la vegetation dense
	if clock > c.open_t:
		c.open_t = clock + randf_range(3, 6); var b: Dictionary = Game.world.biome_at(c.pos.x, c.pos.z)
		c.open = {"humide": .35, "chaud": .6, "tempere": .7}.get(b.get("clim", ""), 1.0)
	return c.open
func cover(p: Vector3) -> float: ## hautes herbes : 0 rien, 1 on y disparait
	var b: Dictionary = Game.world.biome_at(p.x, p.z); var bio: Variant = Game.world.get("bio")
	if bio == null: return float(b.get("herbe", .7))
	var e: Variant = bio.list[int(b.id)]; return clampf(float(e.grass) * float(e.grass_h) * 1.5 + float(e.tree_d) * .4, 0.0, 1.0)
func trees(p: Vector3, r: float) -> Array: return Game.world.resources_near(p, r, true) if Game.world.has_method("resources_near") else []
func standing(id: int) -> bool: return not Game.world.has_method("hit_info") or not (Game.world.hit_info(id) as Dictionary).is_empty()
func nearest(p: Vector3, d: float) -> CreaturePrey:
	var r: CreaturePrey = null; d *= d
	for q: CreaturePrey in prey.values():
		var l := q.pos.distance_squared_to(p)
		if l < d: d = l; r = q
	return r
func near_builds(p: Vector3, r: float) -> bool: return has_builds and (not Game.structures.has_method("near") or Game.structures.near(p, r).size() > 0)
func solide(c: Creature) -> bool: return not (Game.dressage and Game.dressage.par_id.has(c.id)) or (c.height > 1.6 and not near_builds(c.pos, 3.5)) ## un compagnon ne barre ni une porte ni le chemin de son maitre
func scared(p: Vector3) -> bool: return has_builds and Game.structures.scare_at(p)
func fire(p: Vector3) -> Array: return Game.structures.defenses.brasier(p) if has_builds and "defenses" in Game.structures else [] ## [centre, rayon] du brasero qui couvre ce point
func hot(p: Vector3) -> bool: return has_builds and float(Game.structures.heat_at(p)) > 1.0
func wall(a: Vector3, b: Vector3, coup := false) -> bool: ## une construction coupe-t-elle ce trajet ? (coup : cette attaque)
	if not has_builds: return false
	b.y = maxf(b.y, h(b.x, b.z)) # blocked() sonde a 0,75 m du sol
	return bool(Game.structures.blocked(a, b, coup))
func wall_dist(p: Vector3, dir: Vector3, l: float) -> float: ## distance au premier mur, INF si libre
	if l <= 0.0 or not wall(p, p + dir * l): return INF
	var a := 0.0; var b := l
	for i in 5:
		var q := (a + b) * .5
		if wall(p, p + dir * q): b = q
		else: a = q
	return a
func tree(p: Vector3, dir: Vector3, l: float, r: float) -> bool: ## arbre ou rocher devant
	var sp := get_world_3d().direct_space_state
	if sp == null: return false
	_los_q.collision_mask = 4; _los_q.from = p; _los_q.to = p + dir * l
	if sp.intersect_ray(_los_q).size() > 0: return true
	var o := Vector3(-dir.z, 0, dir.x) * minf(r * .4, .9) * (1.0 if _frame % 2 == 0 else -1.0)
	_los_q.from = p + o; _los_q.to = p + o + dir * l * .8
	return sp.intersect_ray(_los_q).size() > 0
func dessus(p: Vector3, haut: float, bas: float) -> float: ## dessus d'un plancher, d'une marche ou d'une fondation sous ce point, -INF sinon
	_los_q.collision_mask = 2; _los_q.from = p + Vector3(0, haut, 0); _los_q.to = p - Vector3(0, bas, 0); var x := get_world_3d().direct_space_state.intersect_ray(_los_q)
	return x.position.y if x and x.normal.y > .5 else -INF
func terrain_clear(a: Vector3, b: Vector3) -> bool:
	var n := clampi(int(a.distance_to(b) / 6.0), 2, 10)
	for i in range(1, n):
		var q := a.lerp(b, float(i) / n)
		if _node(roundi(q.x * .5) * 2, roundi(q.z * .5) * 2) > q.y: return false
	return true
func line_of_sight(c: Creature, p: CreaturePrey, dist: float) -> bool:
	var a := c.pos + Vector3(0, maxf(c.height * .9, .4), 0); var b := p.pos + Vector3(0, p.bete.height * .7 if p.bete else 1.0 if p.stealth < .6 else 1.45, 0)
	if c.def.k in ["swim", "fish"]: return true
	if not terrain_clear(a, b): return false
	var sp := get_world_3d().direct_space_state
	if dist > 70.0 or sp == null: return true
	_los_q.collision_mask = 6; _los_q.from = a; _los_q.to = b
	if sp.intersect_ray(_los_q).is_empty(): return true
	return false
func call_pack(who: BrainLand, peer: int) -> void:
	var p := cible(peer)
	if p == null: return
	for b: BrainLand in land.duplicate():
		if b == who or b.passive or b.target != 0 or b.allie: continue
		var d := b.c.pos.distance_to(who.c.pos)
		if (b.herd == who.herd and d < 90.0) or (b.c.kind == who.c.kind and d < 55.0): b.spot(peer, false)
		elif d < 38.0 and peer > 0: b.heard(p.pos, .8)
## Le coup d'une bete. En selle, la monture en prend les deux tiers et reste sur ses pattes.
func hurt_prey(c: Creature, p: CreaturePrey, dmg: float, knock: float) -> void:
	if p.bete: wound(p.bete, dmg, c, knock); return
	if p.monture: wound(p.monture, dmg * .65, c, 0.0); dmg *= .35; knock = 0.0
	dmg *= [.5, 1.0, 1.1, 1.35][difficulty] # le joueur applique en plus son propre reglage
	Net.hurt(p.peer, dmg, c.pos, knock, c.killer()); struck.emit(c.id, p.peer, dmg)
## Etat inflige a une proie : saigne, venin, gel, brule, effroi, choc, grippe, projete. Le joueur vise l'applique chez lui (CreatureFx) ; by : l'auteur.
func status(p: CreaturePrey, n: String, t: float, a := 0.0, by: Creature = null) -> void:
	if p.bete: _suite(p.bete, n, t, a, by); return
	if p.monture:
		if n in ["saigne", "venin", "brule"]: _suite(p.monture, n, t, a, by)
		if n != "effroi": return
	p.marks[n] = clock + t; event_to(p.peer, "etat", {"n": n, "t": t, "a": a})
func can_reach(a: Vector3, b: Vector3) -> bool: return not (has_builds and wall(a, b))
## Une bete en blesse une autre. Entre sauvages, ni butin ni experience ; un compagnon gagne pour son maitre. Jamais entre compagnons, ni sur une bete endormie.
func wound(v: Creature, dmg: float, by: Creature, knock := 0.0) -> void:
	if not is_instance_valid(v) or v.dead or not list.has(v.id) or v.brain == null: return
	var ami := by.brain != null and by.brain.allie
	if ami and (v.brain.allie or intouchable(v)): return
	if v.brain.allie and v.brain.fiche.terre > 0.0: return
	_coup(v, dmg, by)
	if v.dead or v.brain == null: return
	if knock > 0.0 and v.brain is BrainLand: v.brain.kb = CreatureBrain.flat(v.pos - by.pos).normalized() * minf(knock * .8, 9.0) * clampf(by.height / v.height, .15, 1.3)
	if v.brain.lien < 2: v.brain.bitten(by)
func victim(b: BrainLand) -> BrainLand: ## proie la plus proche a la portee d'un carnivore
	var best: BrainLand = null; var bd := 46.0
	for o: BrainLand in land:
		if o.allie or o.c.kind == b.c.kind or o.c.alpha or o.target != 0 or o.perched or intouchable(o.c): continue
		var ok: bool = o.passive or (o.d.get("regime", "") == "herbi" and o.tier <= b.tier + (1 if b.herd.members.size() > 2 else 0)) or o.tier <= b.tier - 2
		if not ok: continue
		var l := o.c.pos.distance_to(b.c.pos)
		if l < bd: bd = l; best = o
	return best
## Appel de renforts reussi : alerte tout le voisinage et fait venir deux congeneres de l'horizon.
func reinforce(who: BrainLand, peer: int) -> void:
	var p := cible(peer)
	if p == null: return
	for b: BrainLand in land.duplicate():
		if b == who or b.passive or b.target != 0 or b.allie: continue
		if b.c.pos.distance_to(who.c.pos) < 95.0 and b.d.get("regime", "") == who.d.get("regime", ""): b.spot(peer, false)
	var n := 0
	for b: BrainLand in land: if b.target == peer: n += 1
	if peer < 0: return # contre une bete, ceux d'alentour suffisent
	for i in 2:
		if n + _queue.size() >= 7 or land.size() - Game.dressage.par_id.size() > CreatureSpawner.MAX_DINO + 6: return
		var q := spawner.behind(p, 48.0, 72.0)
		if q == Vector3.INF: return
		var h := new_herd(p.pos); h.call = peer; enqueue(who.c.kind, q, false, h); n += 1
func jab(peer: int) -> void: ## le joueur saisi se debat
	var p: CreaturePrey = prey.get(peer); if p: p.struggle += 1
@rpc("any_peer", "reliable") func _jab() -> void: if multiplayer.is_server(): jab(multiplayer.get_remote_sender_id())
func struggle() -> void: ## joueur local
	if Net.is_host(): jab(Net.me())
	else: _jab.rpc_id(1)
func _on_event(n: String, _d: Dictionary) -> void:
	if n == "eat" and Net.is_host() and prey.has(Net.me()): prey[Net.me()].marks.erase("saigne")
func damage_builds(p: Vector3, r: float, dmg: float) -> void:
	if has_builds: Game.structures.damage_near(p, r, dmg * [.3, 1.0, 1.15, 1.3][difficulty]) # en Paisible, une maison tient bien plus longtemps
func shake_at(p: Vector3, r: float, k: float) -> void:
	for q: CreaturePrey in prey.values():
		var d := q.pos.distance_to(p)
		if d < r: event_to(q.peer, "secousse", {"p": k * (1.0 - d / r)})
func event_to(peer: int, n: String, d: Dictionary) -> void: if peer > 0: Net.event(peer, n, d)
func _hear(p: Vector3, r: float) -> void:
	for b in brains:
		var d := b.c.pos.distance_to(p); var k := .7 if b.c.def.k == "fish" else 1.0
		if d < r * k and b.target == 0 and b.lien == 0 and not b.allie: b.heard(p, 1.0 - d / (r * k))
func _spits() -> void:
	for i in range(spits.size() - 1, -1, -1):
		var s: Array = spits[i]
		if clock < s[0]: continue
		spits.remove_at(i)
		if not is_instance_valid(s[2]) or s[2].brain == null: continue
		for p: CreaturePrey in s[2].brain.victimes():
			if (p.pos + Vector3(0, minf(p.bete.height * .5, 1.5) if p.bete else .9, 0)).distance_to(s[1]) > 1.55 + p.corps: continue
			hurt_prey(s[2], p, s[3], 1.0); event_to(p.peer, "aveugle", {"t": 3.6})
			if s[2].def.get("venin", false): status(p, "venin", 6.0, 1.0 if p.bete else 0.0, s[2])
func peer_pos(peer: int) -> Variant: ## partout, pour le regard des creatures
	if Game.players_root == null: return null
	if peer < 0: return list[-peer].pos if list.has(-peer) else null
	if _pp_frame != Engine.get_process_frames(): _pp_frame = Engine.get_process_frames(); _pp = Game.players_root.positions()
	return _pp.get(peer)
var _pp := {}; var _pp_frame := -1
# ------------------------------------------------------------------ coups et mort
func _hit_check(op: Dictionary, peer: int) -> bool:
	var c: Creature = list.get(op.get("id", 0)); var dmg := float(op.get("dmg", 0))
	if c == null or c.dead or dmg <= 0.0 or not is_finite(dmg): return false
	if peer != Net.me() and (not (prey.has(peer) or _repit.has(peer)) or eyes[peer].distance_to(c.pos) > 140.0): return false
	var ami := allie(c.id)
	if ami and (op.get("why", "") != "predateur" or peer != Net.me() or Game.dressage.fiche_de(c.id).terre > 0.0): return false # un compagnon ne craint que les betes sauvages
	if op.get("why", "joueur") == "joueur": _repit.erase(peer) # il attaque : le repit est fini
	dmg = minf(dmg, 1000.0) * (.65 if c.alpha and c.variant == 3 and op.get("why", "") != "predateur" else 1.0) # l'alpha dore est cuirasse
	if op.get("why", "") == "predateur" and peer != Net.me(): return false
	if peer != Net.me(): op.erase("pour"); op.erase("suite"); op.erase("allie")
	op["dmg"] = dmg; op["hp"] = maxf(c.hp - dmg, 0.0); op["dead"] = op.hp <= 0.0 and not ami; op["loot"] = clampf(float(op.get("loot", 0)), 0.0, 1.0)
	if not op.get("from") is Vector3: op["from"] = c.pos
	return true
func _hit_apply(op: Dictionary) -> void:
	var c: Creature = list.get(op.id)
	if c == null: return
	c.hp = op.hp
	if op.has("suite"): fx.plaie(c, op.suite)
	else: c.play_hit(c.hp / c.max_hp, op.from, op.get("crit", false), op.by == Net.me() and op.why == "joueur")
	if allie(c.id): Game.dressage.touche(c, op)
	if Net.is_host():
		var wild: bool = op.why == "predateur"
		if op.get("allie", 0): Game.dressage.aide(c, op)
		var qui: int = op.get("pour", op.by) # piege : le butin va au joueur le plus proche
		if not wild: c.hurt_by[qui] = float(c.hurt_by.get(qui, 0.0)) + op.dmg
		if wild: pass
		elif op.dead: _reward(c, qui, op.loot)
		elif c.brain.lien < 2: c.brain.damaged(op.by if op.why == "joueur" else 0, op.from, op.dmg / c.max_hp)
	if op.dead: _forget(c); c.die()
func _reward(c: Creature, killer: int, bonus: float) -> void:
	var loot := {}; var k := (1.0 + bonus) * ((2.2 if c.variant == 3 else 1.6) if c.alpha else 1.0)
	for i in c.def.loot:
		var r: Array = c.def.loot[i]; var x := randf_range(float(r[0]), float(r[1]) + .999) if r[0] != r[1] else float(r[0])
		var n := int(floor(x)); var y := n * k; n = int(y) + (1 if randf() < y - int(y) else 0)
		if n > 0: loot[i] = n
	if c.alpha: loot["coeur_alpha"] = 1
	var xp := int(float(c.def.xp) * (3.0 if c.alpha else 1.0))
	Net.give(killer, loot, xp, 0); Net.event(killer, "kill", {"kind": c.kind, "tier": int(c.def.tier), "alpha": c.alpha})
	Game.dressage.partage(c, xp)
	for p in c.hurt_by: # les compagnons de chasse apprennent aussi
		if p != killer and Net.players.has(p) and c.hurt_by[p] > c.max_hp * .1: Net.give(p, {}, int(xp * .6), 0)
	_hear(c.pos, 12.0)
# ------------------------------------------------------------------ reseau
func send_act(c: Creature, type: String, to: Vector3, arg: float) -> void:
	c.play_act(type, to, arg)
	if not Net.online: return
	for p in Net.players:
		if p != Net.me() and eyes.has(p) and (eyes[p] as Vector3).distance_squared_to(c.pos) < 19600.0: _act.rpc_id(p, c.id, ACTS.find(type), to, arg)
@rpc("authority", "reliable") func _act(id: int, type: int, to: Vector3, arg: float) -> void:
	var c: Creature = list.get(id)
	if c and type >= 0 and type < ACTS.size(): c.play_act(ACTS[type], to, arg)
@rpc("any_peer", "unreliable") func _noise(pos: Vector3, radius: float) -> void:
	var p: CreaturePrey = prey.get(multiplayer.get_remote_sender_id())
	if multiplayer.is_server() and p and p.pos.distance_to(pos) < 60.0: _hear(pos, clampf(radius, 0.0, 60.0))
func _broadcast() -> void:
	var order := Net.players.keys(); order.sort()
	for peer in Net.players:
		if peer == Net.me() or not eyes.has(peer) or not multiplayer.get_peers().has(peer): continue
		var o: Vector3 = eyes[peer]; var buf := StreamPeerBuffer.new(); var n := 0
		for c: Creature in list.values():
			var lim: float = {"bird": 100.0, "fish": 55.0}.get(c.def.k, 95.0 if c.def.cat == "mini" else 170.0)
			if c.pos.distance_squared_to(o) > lim * lim: continue
			if n == 0: buf = StreamPeerBuffer.new(); buf.put_float(o.x); buf.put_float(o.z)
			var r := c.pos - Vector3(o.x, 0, o.z)
			buf.put_u16(c.id); buf.put_u16(_kind_i[c.kind]); buf.put_u8(int(c.st) | (16 if c.alpha else 0) | (32 if c.hunting else 0) | (c.variant << 6)) # 17 octets par bete, espece sur 16 bits
			buf.put_16(int(clampf(r.x / Q, -32000, 32000))); buf.put_16(int(clampf(r.y / Q, -32000, 32000))); buf.put_16(int(clampf(r.z / Q, -32000, 32000)))
			buf.put_u8(int(fposmod(c.yaw, TAU) / TAU * 256.0) & 255); buf.put_8(int(clampf(c.pitch * 80.0, -127, 127))); buf.put_8(int(clampf(c.roll * 80.0, -127, 127)))
			buf.put_u8(int(clampf(c.speed * 10.0, 0, 255))); buf.put_u8(order.find(c.look_at_peer) + 1); buf.put_u8(maxi(1, int(c.hp / c.max_hp * 255.0)))
			n += 1
			if n >= 72: _pack.rpc_id(peer, buf.data_array); n = 0
		if n > 0: _pack.rpc_id(peer, buf.data_array)
@rpc("authority", "unreliable_ordered") func _pack(data: PackedByteArray) -> void:
	if not Game.running or data.size() < 8: return
	var b := StreamPeerBuffer.new(); b.data_array = data; var ox := b.get_float(); var oz := b.get_float(); var now := Time.get_ticks_msec() * .001; var made := 0
	var order := Net.players.keys(); order.sort()
	while b.get_available_bytes() >= 17:
		var id := b.get_u16(); var k := b.get_u16(); var f := b.get_u8()
		var p := Vector3(ox + b.get_16() * Q, b.get_16() * Q, oz + b.get_16() * Q); var y := b.get_u8() / 256.0 * TAU; var pi := b.get_8() / 80.0; var ro := b.get_8() / 80.0; var sp := b.get_u8() * .1; var lk := b.get_u8(); var hp := b.get_u8() / 255.0
		if _gone.has(id) or k >= _kinds.size(): continue
		var c: Creature = list.get(id)
		if c and c.kind != _kinds[k]: remove(c); _gone.erase(id); c = null
		if c == null:
			if made >= 2 or not loaded(_kinds[k]): continue
			made += 1; c = _make(id, _kinds[k], f & 16 != 0, f >> 6)
		c.hp = hp * c.max_hp; c.hunting = f & 32 != 0; c.push(now, p, y, pi, ro, sp, f & 15, order[lk - 1] if lk > 0 and lk <= order.size() else 0)
func _guest(dt: float) -> void:
	_tidy -= dt
	if _tidy > 0.0: return
	_tidy = .5; var now := Time.get_ticks_msec()
	for i in _gone.keys(): if now - int(_gone[i]) > 6000: _gone.erase(i)
	for c: Creature in list.values(): if c.seen > 1.6: list.erase(c.id); c.queue_free()
