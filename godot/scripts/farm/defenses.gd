extends Node
## Defenses : pieges a machoires, cloches d'alarme, braseros que les petits dinosaures n'osent pas approcher. Tout est decide par l'hote.
const REPOS := 40.0 ## secondes entre deux alertes d'une cloche
const SONNERIE := 5.0; const PERIODE := 1.15; const ENTENDU := 70.0 ## duree, balancement, portee du message
const FERME := deg_to_rad(80.0)
const CAPS: Array[String] = ["au nord", "au nord-est", "à l'est", "au sud-est", "au sud", "au sud-ouest", "à l'ouest", "au nord-ouest"]
var s: Node3D
var _pieges := {}; var _cloches := {}; var _braseros := {} ## id -> true ; id -> prochaine ecoute ; id -> [centre, rayon]
var _tenus := {} ## hote : piege -> instant ou la bete se degage
var _sonne := {} ## cloche -> secondes de sonnerie restantes
var _avant := {}; var _tp := 0.0; var _tc := 0.0; var _temps := 0.0; var _dit := -99.0

func inscrire() -> void:
	Net.register_op("piege", _chk_hote, _app_piege); Net.register_op("alarme", _chk_hote, _app_alarme); Net.register_op("arme", _chk_arme, _app_arme)
	s.removed.connect(func(id: int) -> void: for d in [_pieges, _cloches, _braseros, _tenus, _sonne]: d.erase(id))
func _chk_hote(_d: Dictionary, peer: int) -> bool: return Net.is_host() and peer == Net.me()
func change(st: Dictionary, vite: bool) -> void:
	var d: Dictionary = s.def(st.b)
	if d.has("piege"): _pieges[st.id] = true; _machoires(st, vite)
	if d.has("alarme"): _cloches.get_or_add(st.id, 0.0)
	if d.has("scare_petits"): _braseros[st.id] = [st.pos, float(d.scare_petits)]

# ------------------------------------------------------------------ boucle
func _process(dt: float) -> void:
	_temps += dt
	if _sonne: _balance(dt)
	if not Net.is_host() or Game.creatures == null or not Game.running: return
	_tp -= dt; _tc -= dt
	if _tp <= 0 and _pieges: _tp = 0.06; _guette()
	if _tc <= 0 and _cloches: _tc = 0.5; _ecoute()

# ------------------------------------------------------------------ piege a machoires
## Chaque bete terrestre, sur le trajet fait depuis la derniere lecture : les plus rapides ne sautent pas par-dessus.
func _guette() -> void:
	var av := _avant; _avant = {}
	for b: BrainLand in Game.creatures.land.duplicate():
		var c := b.c
		if not is_instance_valid(c) or c.dead or c.def.get("cat", "") in ["mini", "elevage"] or Game.creatures.allie(c.id): continue
		var p := c.pos; var p0: Vector3 = av.get(c.id, p); _avant[c.id] = p
		if b.air or b.perched or b.pris > Game.creatures.clock: continue
		if p0.distance_to(p) > 3.0: p0 = p
		var r := 0.55 + c.radius * 0.4
		for id in s.near(p, r + 1.4):
			var st: Dictionary = s.structures[id]
			if not _pieges.has(id) or st.data.get("ferme", false) or absf(st.pos.y - p.y) > 0.9: continue
			var o := Vector2(st.pos.x, st.pos.z)
			if Geometry2D.get_closest_point_to_segment(o, Vector2(p0.x, p0.z), Vector2(p.x, p.z)).distance_to(o) > r: continue
			_prend(st, b); break
func _prend(st: Dictionary, b: BrainLand) -> void:
	var c := b.c; var t := tenue(st.b, c.height); _tenus[st.id] = Game.creatures.clock + t
	Net.op("piege", {"id": st.id, "cid": c.id}); b.trap(t)
	Net.op("hit", {"id": c.id, "dmg": blessure(st.b, c), "from": st.pos, "why": "piege", "loot": 0.0, "crit": false, "pour": _voisin(st.pos)})
## Duree de la prise : pleine jusqu'a 2,2 m de haut, le temps de la nourrir ou de la finir ; 4 s a 3,5 m, 1,6 s pour un tyrannosaure, moins d'une pour les plus hauts.
func tenue(b: String, haut: float) -> float: return float(s.def(b).piege.hold) * clampf(pow(2.2 / maxf(haut, 0.1), 2.0), 0.06, 1.0)
func blessure(b: String, c: Creature) -> float: return clampf(c.hp - c.max_hp * 0.2, 0.0, float(s.def(b).piege.dmg)) ## les machoires n'achevent pas : un cinquieme de sa vie lui reste
func _voisin(p: Vector3) -> int: ## butin et experience au joueur le plus proche du piege
	var l: Dictionary = Game.players_root.positions() if Game.players_root else {}; var best := Net.me(); var bd := INF
	for k in l: var d: float = l[k].distance_to(p); if d < bd: bd = d; best = k
	return best
func _app_piege(d: Dictionary) -> void:
	if not s.structures.has(d.id): return
	var st: Dictionary = s.structures[d.id]; st.data.ferme = true; s._rafraichit(d.id)
	s.son("piege", st.pos + Vector3.UP * 0.2, 4.0); s.fx._eclats(st.pos + Vector3.UP * 0.25, Color(.62, .64, .68), 10)
func _machoires(st: Dictionary, vite: bool) -> void:
	var a := FERME if st.data.get("ferme", false) else 0.0; var n: Node3D = s.node(st.id)
	for e in [["machoire_a", a], ["machoire_b", -a]]:
		var m := n.find_child(e[0], true, false) as Node3D
		if m == null or is_equal_approx(m.rotation.x, e[1]): continue
		if vite: m.rotation.x = e[1]
		else: create_tween().set_trans(Tween.TRANS_QUAD if a > 0 else Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN if a > 0 else Tween.EASE_OUT).tween_property(m, "rotation:x", e[1], 0.07 if a > 0 else 0.55)
func interact(id: int) -> bool:
	if not s.structures[id].data.get("ferme", false): return s.repair(id)
	Net.op("arme", {"id": id}); return true
func _chk_arme(d: Dictionary, peer: int) -> bool:
	var st: Dictionary = s.structures.get(d.get("id", 0), {})
	if st.is_empty() or not _pieges.has(st.id) or not st.data.get("ferme", false) or not s.a_portee(peer, st.pos): return false
	if Game.creatures and _tenus.get(st.id, 0.0) > Game.creatures.clock: s.dire(peer, "Attends : la bête est encore prise dedans", "mal"); return false
	return true
func _app_arme(d: Dictionary) -> void:
	if not s.structures.has(d.id): return
	s.structures[d.id].data.erase("ferme"); s._rafraichit(d.id); s.son("coup_metal", s.structures[d.id].pos, -8.0, 0.75)

# ------------------------------------------------------------------ cloche d'alarme
func _ecoute() -> void:
	for id in _cloches:
		if _cloches[id] > _temps: continue
		var st: Dictionary = s.structures[id]; var bd := float(s.def(st.b).alarme); var best: Node3D = null; var n := 0
		for c: Node3D in Game.creatures.list.values():
			if not is_instance_valid(c) or c.dead or not c.hunting or not c.def.k in ["biped", "quad", "fly"] or c.def.get("cat", "") == "mini" or Game.creatures.allie(c.id): continue
			var d := Vector2(c.pos.x - st.pos.x, c.pos.z - st.pos.z).length()
			if d > float(s.def(st.b).alarme): continue
			n += 1
			if d <= bd: bd = d; best = c
		if best: _cloches[id] = _temps + REPOS; Net.op("alarme", {"id": id, "k": best.kind, "p": best.pos, "n": n})
func _app_alarme(d: Dictionary) -> void:
	if not s.structures.has(d.id): return
	var st: Dictionary = s.structures[d.id]; _sonne[d.id] = SONNERIE
	if Game.player == null or Game.player.global_position.distance_to(st.pos) > ENTENDU or _temps - _dit < 12.0: return
	_dit = _temps; var v: Vector3 = d.p - Game.player.global_position
	Game.toast.emit("Alerte ! %s en chasse, %s" % [Data.creatures[d.k].n if d.n == 1 else "%d dinosaures" % d.n, CAPS[posmod(roundi(atan2(v.x, -v.z) / (PI / 4)), 8)]], "mal")
func _balance(dt: float) -> void: ## balancement amorti, un coup de battant a chaque extremite
	for id in _sonne.keys():
		var a: float = (SONNERIE - _sonne[id]) / PERIODE * TAU; _sonne[id] -= dt; var b: float = (SONNERIE - _sonne[id]) / PERIODE * TAU
		var n: Node3D = s.node(id); var cl := n.find_child("cloche", true, false) as Node3D if n else null
		if cl: cl.rotation.x = sin(b) * 0.55 * clampf(_sonne[id] / 1.6, 0.0, 1.0)
		if int(a / PI - 0.5) != int(b / PI - 0.5) or a == 0.0: s.son("cloche", s.structures[id].pos + Vector3.UP * 1.4, lerpf(-4.0, 5.0, clampf(_sonne[id] / SONNERIE, 0.0, 1.0)))
		if _sonne[id] <= 0.0:
			if cl: cl.rotation.x = 0.0
			_sonne.erase(id)

# ------------------------------------------------------------------ brasero
func brasier(p: Vector3) -> Array: ## [centre, rayon] du brasero dont la lumiere couvre ce point, [] sinon
	for id in _braseros:
		var e: Array = _braseros[id]
		if absf(p.y - e[0].y) < 6.0 and Vector2(p.x - e[0].x, p.z - e[0].z).length_squared() < e[1] * e[1]: return e
	return []
