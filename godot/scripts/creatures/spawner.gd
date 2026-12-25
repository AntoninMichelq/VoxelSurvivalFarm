class_name CreatureSpawner extends RefCounted
## Peuplement autour de chaque joueur (hote). Chaque biome a SA faune : une liste d'especes tiree une fois pour toutes de la graine et du biome,
## parmi celles qui supportent son climat. La menace (danger, jour, niveau, eloignement, heure), l'altitude et la profondeur choisissent dedans.
var m: Creatures; var _t := 2.0; var _turn := 0; var enabled := true; var _start := Vector3.INF; var _grace := 0.0
const MAX_DINO := 30; const MAX_HERBI := 12; const MAX_MINI := 40; const MAX_BIRD := 38; const MAX_FISH := 52 ## plafonds simultanes, tous joueurs confondus
const ROLES := {"dino": [[0, 2], [1, 4], [2, 4], [3, 4], [4, 3], [5, 2]], "mer": [[0, 3], [1, 3], [2, 3], [3, 3], [4, 2], [5, 2]], "vol": [[0, 2], [1, 2], [2, 2], [3, 1], [4, 1], [5, 1]], "mini": [[0, 6]], "elevage": [[0, 9]], "oiseau": [[0, 5]], "poisson": [[0, 9]]} ## categorie -> [tier, nombre d'especes retenues par biome]
var _pool := {} ## categorie -> tier -> especes
var _last: Array[String] = [] ## dernieres troupes terrestres
var _fauna := {} ## biome -> categorie -> [[espece, affinite], ...]
func _init() -> void:
	for k: String in Data.creatures:
		var d: Dictionary = Data.creatures[k]; var c := cat(k)
		if not _pool.has(c): _pool[c] = {}
		var t := int(d.tier) if ROLES[c].size() > 1 else 0
		if not _pool[c].has(t): _pool[c][t] = []
		_pool[c][t].append(k)
func tick(dt: float) -> void:
	_t -= dt; _grace += dt
	if _t > 0.0 or not enabled or m.prey.is_empty(): return
	_t = .38
	if _start == Vector3.INF: _start = Game.world.find_spawn()
	var ids := m.prey.keys(); _turn += 1; var p: CreaturePrey = m.prey[ids[_turn % ids.size()]]
	var share := clampf(1.0 / ids.size() + .15, .3, 1.0)
	var n := {"dino": 0, "mer": 0, "vol": 0, "oiseau": 0, "poisson": 0, "elevage": 0, "mini": 0, "herbi": 0}; var tot := n.duplicate()
	for c: Creature in m.list.values():
		if m.allie(c.id): continue # les compagnons ne prennent la place de personne
		var k: String = c.def.cat; tot[k] += 1
		if k == "dino" and c.def.get("regime", "") == "herbi" and not c.hunting: # les brouteurs paisibles sont comptes a part
			tot.herbi += 1; if c.pos.distance_squared_to(p.pos) < 32400.0: n.herbi += 1
		if c.pos.distance_squared_to(p.pos) < 32400.0: n[k] += 1
	for e: Dictionary in m.queued(): var k := cat(e.kind); tot[k] += 1; n[k] += 1
	var paix: int = mini(tot.herbi, MAX_HERBI); var big: int = tot.dino + tot.mer + tot.vol - paix; var small: int = tot.mini + tot.elevage
	var b: Dictionary = Game.world.biome_at(p.pos.x, p.pos.z); var danger := float(b.get("danger", 1))
	var pow_ := power(p, danger); var diff: float = [.6, 1.0, 1.2, 1.45][m.difficulty]
	var hours := Game.total_hours() - 7.0; var secs := hours / 24.0 * Game.DAY_SECONDS
	var calm := secs < 150.0; var early := secs < 360.0 and p.level <= 3 # le repit annonce vaut pour tous : les quatre premiers objectifs donnent deja le niveau 3
	var want := clampf((8.0 + danger * 2.0 + minf(Game.day, 8) * .7) * (1.5 if m.night else 1.0) * diff, 4, 26) * share
	if early: want = 5.0
	match _turn / ids.size() % 8:
		0, 3, 6:
			if _turn / ids.size() % 8 == 6 and not early and tot.herbi < MAX_HERBI and n.herbi < 9 * share: _land(p, pow_, early, MAX_HERBI - tot.herbi, true); return
			if not calm and big < MAX_DINO and n.dino - mini(n.herbi, MAX_HERBI) < want: _land(p, pow_, early, MAX_DINO - big)
		1:
			if n.elevage < 7 and tot.elevage < 16: _small(p, "elevage", MAX_MINI - small + 3)
		2:
			if tot.oiseau < MAX_BIRD and n.oiseau < 24 * share + 4: _birds(p)
		4:
			if tot.poisson < MAX_FISH and n.poisson < 44 * share + 4: _fish(p); _t = .2
		5:
			if small < MAX_MINI and n.mini < 22 * share + 1: _small(p, "mini", MAX_MINI - small)
		7:
			if not calm and big < MAX_DINO:
				if n.mer < (3 if danger < 3 else 4): _sea(p, pow_)
				if n.vol < 2 + int(m.night) and not early: _fly(p, pow_)
static func cat(k: String) -> String: ## dino (compte dans le quota), mer, vol, oiseau, poisson, mini (petite bete inoffensive), elevage (dodo)
	var c: String = Data.creatures[k].get("cat", ""); return c if c != "" else {"swim": "mer", "fly": "vol", "bird": "oiseau", "fish": "poisson"}.get(Data.creatures[k].k, "dino")
func power(p: CreaturePrey, danger: float) -> float: ## menace attendue, sur l'echelle des tiers
	var far := Vector2(p.pos.x - _start.x, p.pos.z - _start.z).length()
	return danger * .5 + (Game.day - 1) * .32 + (p.level - 1) * .15 + minf(far / 900.0, 1.8) + (.7 if m.night else 0.0) + [-.6, 0.0, .3, .6][m.difficulty]
func climates(b: Dictionary, sea := false) -> Array:
	var cl: String = b.get("clim", "tempere"); var temp := float(b.get("temp", 18))
	if cl == "cristal": return ["cristal", "tempere", "froid"]
	if cl == "volcan": return ["volcan", "sec"]
	if cl == "mer" or sea: return ["mer", "froid"] if temp < 8 else (["mer", "tempere"] if temp < 19 else ["mer", "chaud", "humide"])
	return [cl]
## Affinite d'une espece avec un biome : 0 impossible, 1 ordinaire, plus haut pour ses terres de predilection.
func affinity(k: String, b: Dictionary, cl: Array) -> float:
	var d: Dictionary = Data.creatures[k]; var w := 0.0
	for c: String in d.clim:
		if c == cl[0]: w = maxf(w, 1.0)
		elif c in cl: w = maxf(w, .5)
		elif c == "tout": w = maxf(w, .55)
	if w <= 0.0: return 0.0
	if d.has("fam"): w *= 3.5 if b.get("fam", "") in d.fam else .45
	return w * float(d.get("poids", 1.0))
## Faune stable du biome : meme graine, meme biome, memes betes. Tirage pondere sans remise, tier par tier, puis deux especes emblematiques.
func fauna(b: Dictionary, sea := false) -> Dictionary:
	var id := int(b.get("id", 0)) * 2 + int(sea)
	if _fauna.has(id): return _fauna[id]
	var r := RandomNumberGenerator.new(); r.seed = hash([Game.seed_, id, "faune"]); var cl := climates(b, sea); var out := {}
	for c: String in ROLES:
		var l := []
		for e: Array in ROLES[c]:
			var o := []
			for k: String in _pool.get(c, {}).get(e[0], []):
				var w := affinity(k, b, cl); var u := r.randf()
				if w <= 0.0: continue
				o.append([k, w, 9.0 if Data.creatures[k].get("commun", false) else pow(u, 1.0 / w)])
			o.sort_custom(func(x: Array, y: Array) -> bool: return x[2] > y[2])
			for i in mini(int(e[1]), o.size()): l.append([o[i][0], clampf(float(o[i][1]), .5, 2.0)])
		if c == "dino" or c == "mer":
			for i in 2: if l.size() > 0: l[r.randi() % l.size()][1] *= 2.6
		out[c] = l
	_fauna[id] = out; return out
func pick(c: String, b: Dictionary, tmin: float, tmax: int, pw: float, sea := false, test := Callable()) -> String:
	var seen := {}; var sum := 0.0; var opts := []
	for x: Creature in m.list.values(): if not m.allie(x.id): seen[x.kind] = int(seen.get(x.kind, 0)) + 1
	for e: Array in fauna(b, sea).get(c, []):
		var k: String = e[0]; var d: Dictionary = Data.creatures[k]; var t := int(d.tier)
		if t > tmax or t < tmin or (test.is_valid() and not test.call(d)): continue
		var hour: String = d.get("heure", ""); var w: float = e[1]
		if ROLES[c].size() > 1:
			w *= .1 + exp(-pow((t - pw * .75) / 1.25, 2.0))
			if t == 5: w *= .45
			if int(seen.get(k, 0)) >= (2 if t >= 4 else 6): w *= .08 # varie les especes
			w *= pow(.4, _last.count(k)) # et ne ramene pas sans cesse la meme troupe a un joueur installe
		elif int(seen.get(k, 0)) > 0: w *= .3
		if hour != "" and (hour == "nuit") != m.night: w *= 0.0 if c == "oiseau" else .12
		sum += w; opts.append([k, sum])
	if sum <= 0.0: return ""
	var r := randf() * sum
	for o: Array in opts: if r <= o[1]: return o[0]
	return ""
static func fits(d: Dictionary, y: float) -> bool: ## altitude supportee
	var a: Array = d.get("alt", []); return a.is_empty() or (y >= float(a[0]) and y <= float(a[1]))
static func deep_ok(d: Dictionary, depth: float) -> bool: ## profondeur d'eau supportee
	var a: Array = d.get("prof", []); return depth >= 1.2 if a.is_empty() else (depth >= float(a[0]) and (a.size() < 2 or depth <= float(a[1])))
func _ring(p: CreaturePrey, a: float, b: float) -> Vector3:
	var t := randf() * TAU; var r := randf_range(a, b)
	if p.vel.length() > 2.0 and randf() < .5: t = atan2(p.vel.z, p.vel.x) + randf_range(-1.1, 1.1); r = randf_range((a + b) * .5, b) # devant le voyageur, au loin
	var q := p.pos + Vector3(cos(t), 0, sin(t)) * r; q.y = m.h(q.x, q.z); return q
func _hidden(q: Vector3, hgt: float, least := 48.0) -> bool: ## personne ne doit voir l'apparition
	for p: CreaturePrey in m.prey.values():
		var to := q + Vector3(0, hgt, 0) - p.pos; var l := to.length()
		if l < least: return false
		if l > (95.0 if hgt < 3.0 else 160.0): continue # au loin, seules les grandes betes se remarquent
		if p.forward != Vector3.ZERO and p.forward.dot(to / l) < .25: continue
		if m.terrain_clear(p.pos + Vector3(0, 1.6, 0), q + Vector3(0, hgt, 0)): return false
	return true
func behind(p: CreaturePrey, a: float, b: float) -> Vector3: ## point de terre ferme hors de vue, pour des renforts
	for i in 14:
		var q := _ring(p, a, b)
		if q.y > .4 and absf(m.h(q.x + 2, q.z) - q.y) < 2.0 and _hidden(q, 1.6, a - 4.0): return q
	return Vector3.INF
func _off_base(q: Vector3, r: float) -> bool:
	if Game.structures == null: return true
	for s: Dictionary in Game.structures.structures.values():
		var o: Vector3 = s.pos
		if absf(o.x - q.x) < r and absf(o.z - q.z) < r: return false
	return true
func _group(kind: String, q: Vector3, n: int, spread: float, alpha_ok: bool, y := INF) -> void:
	var herd := m.new_herd(q); var used := false; var d: Dictionary = Data.creatures[kind]; var wet: bool = d.k in ["swim", "fish"]; var walks: bool = d.k in ["biped", "quad"]
	for i in n:
		var a := randf() * TAU; var o := q + Vector3(cos(a), 0, sin(a)) * spread * sqrt(float(i)); var g := m.h(o.x, o.z)
		if wet and g > -.9 or (walks and g < .1 and not d.get("swim", false)): o = q; g = m.h(o.x, o.z)
		o.y = g if y == INF else y
		var al := alpha_ok and not used and randf() < .05; used = used or al
		m.enqueue(kind, o, al, herd)
func _size(k: String) -> int: var r: Array = Data.creatures[k].herd; return randi_range(int(r[0]), int(r[1]))
func _land(p: CreaturePrey, pw: float, early: bool, room: int, herbi := false) -> void:
	for i in 5:
		var q := _ring(p, 52, 128); var bank := q.y < .5 and q.y > -2.2 # berge : territoire des betes amphibies
		if (q.y < .6 and not bank) or not _hidden(q, 2.0) or not _off_base(q, 42.0): continue
		if absf(m.h(q.x + 2, q.z) - q.y) > 2.0 or absf(m.h(q.x, q.z + 2) - q.y) > 2.0: continue
		var tmax := 0 if early else clampi(int(floor(pw + .75)), 0, 5); var y := q.y
		var k := pick("dino", Game.world.biome_at(q.x, q.z), clampf(pw - 3.6, 0, 2), tmax, pw, false, func(d: Dictionary) -> bool: return (not herbi or d.get("regime", "") == "herbi") and (bool(d.get("swim", false)) if bank else d.get("embuscade", "") != "eau" or y < 4.0) and fits(d, y))
		if k == "": continue
		var h := float(Data.creatures[k].h)
		if h >= 2.0 and not _hidden(q, h * 1.7): continue # h : taille au garrot, la tete depasse
		_last.append(k); if _last.size() > 8: _last.pop_front()
		_group(k, q, mini(_size(k), room), 2.0 + h * 1.4, pw > 1.2); return
func _small(p: CreaturePrey, c: String, room: int) -> void: ## petites betes et dodos, plus pres du joueur
	for i in 4:
		var q := _ring(p, 34, 92); var bank := q.y < .4 and q.y > -1.0; var y := q.y
		if (q.y < .4 and not bank) or room <= 0 or not _hidden(q, .5, 26.0) or not _off_base(q, 25.0): continue
		var k := pick(c, Game.world.biome_at(q.x, q.z), 0, 5, 0, false, func(d: Dictionary) -> bool: return (not bank or bool(d.get("swim", false)) or bool(d.get("rive", false))) and fits(d, y))
		if k == "": continue
		_group(k, q, mini(_size(k), room), 1.6, false); return
func _birds(p: CreaturePrey) -> void:
	var q := _ring(p, 50, 100); var b: Dictionary = Game.world.biome_at(q.x, q.z); var y := q.y; var k := pick("oiseau", b, 0, 5, 0, false, func(d: Dictionary) -> bool: return fits(d, y))
	if k == "" and q.y < 1.0: k = pick("oiseau", b, 0, 5, 0, true)
	if k != "" and _hidden(q, 12.0): _group(k, q, _size(k), 2.0, false, maxf(q.y, 0) + 10.0)
func _fish(p: CreaturePrey) -> void:
	for i in 6:
		var q := _ring(p, 16, 50)
		if q.y > -1.2 or (p.in_water and p.pos.distance_to(q) < 24.0): continue
		var y := q.y; var k := pick("poisson", Game.world.biome_at(q.x, q.z), 0, 5, 0, true, func(d: Dictionary) -> bool: return deep_ok(d, -y))
		if k != "": _group(k, q, _size(k), 1.0, false, randf_range(q.y + .4, -.5)); return
func _sea(p: CreaturePrey, pw: float) -> void:
	for i in 6:
		var q := _ring(p, 45, 120)
		if q.y > -2.6: continue
		var y := q.y; var k := pick("mer", Game.world.biome_at(q.x, q.z), 0, clampi(int(pw) + 2, 2, 5), pw + 1.0 + minf(-q.y / 12.0, 1.5), true, func(d: Dictionary) -> bool: return -y >= 4.5 if not d.has("prof") else deep_ok(d, -y))
		if k == "": continue
		_group(k, q, _size(k), 4.0, pw > 1.2, randf_range(q.y + 1.0, minf(-1.0, q.y * .3))); return
func _fly(p: CreaturePrey, pw: float) -> void:
	var tmax := clampi(int(floor(pw + .75)), 0, 5)
	if tmax < 1: return
	var q := _ring(p, 95, 140); var y := q.y; var k := pick("vol", Game.world.biome_at(q.x, q.z), 0, tmax, pw, q.y < -1.0, func(d: Dictionary) -> bool: return fits(d, y))
	if k != "" and _off_base(q, 42.0): _group(k, q, _size(k), 6.0, pw > 1.2)
