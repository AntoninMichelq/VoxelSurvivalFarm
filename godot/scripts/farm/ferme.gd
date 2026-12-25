extends Node3D
## Ferme : parcelles de 1 m. Etat identique partout car la pousse avance par l'operation "farm_tick" (heure et pluie donnees par l'hote).
## Actions du joueur local : till(x,z) plant(x,z,graine) water(x,z,grand) fertilize(x,z) harvest(x,z) weed(x,z) ; use_item(hit,objet) les choisit seule.
const BLOC := 8 ## cote d'un bloc d'affichage
const GROUPES := 32
const MAX_PARCELLES := 6000
## Vitesse de pousse : climat de la culture -> climat du biome
const CLIMAT := {
	"tempere": {"tempere": 1.0, "humide": 0.85, "chaud": 0.7, "froid": 0.55, "sec": 0.45, "mer": 0.8, "cristal": 0.6, "volcan": 0.3},
	"chaud": {"chaud": 1.0, "humide": 0.95, "tempere": 0.65, "sec": 0.75, "mer": 0.9, "volcan": 0.6, "cristal": 0.5, "froid": 0.2},
	"froid": {"froid": 1.0, "tempere": 0.9, "humide": 0.7, "mer": 0.6, "cristal": 0.7, "chaud": 0.4, "sec": 0.35, "volcan": 0.2}}
const SECHE := {"tempere": 1.0, "chaud": 1.35, "humide": 0.6, "froid": 0.75, "sec": 1.8, "volcan": 2.0, "mer": 0.9, "cristal": 1.0}
const QUALITE := ["", "en argent", "en or"]
const FEMININ := ["carotte", "pomme_terre", "fraise", "tomate", "citrouille"]
const OCCUPE := "Quelque chose pousse déjà ici"
const TAILLE := {"ble": 0.9, "mais": 1.5, "tomate": 1.2, "piment": 0.8, "fruit_ambre": 1.3}
var s: Node3D
## Vector2i -> {w eau, c culture, g pousse, cs soin cumule, ct duree, f compost, wd herbes, dr secheresse, x fletri, gr bonus, big geante, t heure, v vide depuis}
var plots := {}
var _grp: Array[Dictionary] = [] ## parcelles par groupe de mise a jour
var _geo := {} ## Vector2i -> [position, base] : hauteur du terrain gardee en memoire
var _blocs := {} ## Vector2i -> {n: Node3D, cles: Dictionary}
var _sales := {}; var _couv := {}; var _bio := {}
var _groupe := 0; var _att := 0.0; var _att2 := 0.0; var _raid := {}; var _heure_vue := -1; var _muet := 0; var _deja := ""
var _sol: ArrayMesh; var _sol_loin: ArrayMesh; var _hautes := {}; var _marques: MultiMeshInstance3D

func inscrire() -> void:
	for o in ["till", "plant", "water", "fertilize", "harvest_crop", "weed", "farm_tick", "crows", "eat"]: Net.register_op(o, Callable(self, "_chk_" + o), Callable(self, "_app_" + o))
	for i in GROUPES: _grp.append({})
	_sol = _maille_sol(6, 28); _sol_loin = _maille_loin()
	Save.register("farm", func(): return {"v": 1, "p": plots.duplicate(true)}, _charge)
	Game.hour_passed.connect(_heure)

func _charge(v: Variant) -> void:
	for k in _blocs: _blocs[k].n.queue_free()
	_blocs.clear(); _couv.clear(); _geo.clear(); plots = {}
	for g in _grp: g.clear()
	if v is Dictionary: for k in v.p: _ajoute(k, v.p[k].duplicate())
## Toute creation ou suppression de parcelle passe par ici.
func _ajoute(k: Vector2i, p: Dictionary) -> void:
	plots[k] = p; _grp[_g(k)][k] = p; _salit(k)
	if Game.world and Game.world.has_method("clear_grass"): Game.world.clear_grass(k.x + 0.5, k.y + 0.5, 0.45)
func _enleve(k: Vector2i) -> void: plots.erase(k); _grp[_g(k)].erase(k); _couv.erase(k); _geo.erase(k); _salit(k)
static func _g(k: Vector2i) -> int: return (k.x + k.y * 7) & (GROUPES - 1)
func efface(bo: Array, b: String) -> void: ## une construction recouvre des parcelles vides
	if b == "serre" or plots.is_empty(): return
	var r := int(ceil(maxf(bo[2], bo[3]) * 1.5)) + 1; var c := Vector2i(floori(bo[0].x), floori(bo[0].y))
	for x in range(c.x - r, c.x + r + 1): for z in range(c.y - r, c.y + r + 1):
		if plots.has(Vector2i(x, z)) and _dedans(bo, Vector2(x + 0.5, z + 0.5), 0.35): _enleve(Vector2i(x, z))

# ------------------------------------------------------------------ lecture
static func cle(p: Vector3) -> Vector2i: return Vector2i(floori(p.x), floori(p.z))
func centre(k: Vector2i) -> Vector3: return Vector3(k.x + 0.5, s.h(k.x + 0.5, k.y + 0.5), k.y + 0.5)
func mure(p: Dictionary) -> bool: return p.c != "" and p.g >= 1.0 and not p.x
func couvert(k: Vector2i) -> Dictionary: ## arroseur, serre, epouvantail
	if not _couv.has(k):
		var c := centre(k); var a := false; var e := false
		for id in s.near(c, 22.0):
			var st: Dictionary = s.structures[id]; var d: Dictionary = s.def(st.b)
			if d.has("water") and Vector2(st.pos.x - c.x, st.pos.z - c.z).length() <= d.water + 0.1: a = true
			if d.has("scare") and c.distance_to(st.pos) < d.scare: e = true
		_couv[k] = {"a": a, "e": e, "s": s.dans_serre(c)}
	return _couv[k]
func change(st: Dictionary) -> void: ## une construction apparait ou disparait
	var d: Dictionary = s.def(st.b)
	if d.has("water") or d.has("scare") or d.get("greenhouse", false): _couv.clear()
func biome(k: Vector2i) -> Dictionary:
	if not _bio.has(k):
		var b: Dictionary = Game.world.biome_at(k.x + 0.5, k.y + 0.5) if Game.world else {}
		_bio[k] = {"clim": b.get("clim", "tempere"), "f": clampf(float(b.get("fertile", 0.6)), 0.0, 1.5), "n": b.get("n", "")}
	return _bio[k]
## Pleut-il sur cette parcelle ? Le temps qu'on y voit, pas celui de l'hote : meteo m et heures t viennent de lui, pour un meme resultat partout.
func pleut(k: Vector2i, m: String, t: float) -> bool:
	if not m in ["pluie", "orage", "neige"] or couvert(k).s: return false
	if Game.world and Game.world.has_method("local_weather"): m = Game.world.local_weather(Vector3(k.x + 0.5, 0, k.y + 0.5), m, fmod(t, 24.0))
	return m in ["pluie", "orage"]
func climat(crop: String, k: Vector2i) -> float:
	if couvert(k).s: return 1.15
	var c: String = Data.crops[crop].clim
	return 1.0 if not CLIMAT.has(c) else CLIMAT[c].get(biome(k).clim, 0.5)
func occupe(bo: Array) -> bool: ## une culture sous cette boite ? (parcelles vides : seront effacees)
	var r := int(ceil(maxf(bo[2], bo[3]) * 1.5)) + 1; var c := Vector2i(floori(bo[0].x), floori(bo[0].y))
	for x in range(c.x - r, c.x + r + 1): for z in range(c.y - r, c.y + r + 1):
		var p: Dictionary = plots.get(Vector2i(x, z), {})
		if p and p.c != "" and _dedans(bo, Vector2(x + 0.5, z + 0.5), 0.35): return true
	return false
static func _dedans(bo: Array, q: Vector2, m: float) -> bool:
	var d: Vector2 = q - bo[0]
	return absf(d.dot(bo[1])) < bo[2] + m and absf(d.dot(bo[1].orthogonal())) < bo[3] + m
func ray(from: Vector3, dir: Vector3, dist: float) -> Dictionary:
	if plots.is_empty(): return {}
	var t := 0.0
	while t <= dist:
		var q := from + dir * t; var k := cle(q); var p: Dictionary = plots.get(k, {})
		if p:
			var y: float = s.h(q.x, q.z); var ht := 0.08
			if p.c != "":
				var c := Vector2(q.x - k.x - 0.5, q.z - k.y - 0.5).length()
				if c < (0.38 if not p.big else 0.9): ht = maxf(0.12, TAILLE.get(p.c, 0.7) * clampf(p.g, 0.2, 1.0) * (2.0 if p.big else 1.0))
			if q.y < y + ht: return {"kind": "culture", "x": k.x, "z": k.y, "pos": q, "dist": t, "ripe": mure(p), "crop": p.c, "water": p.w, "growth": minf(p.g, 1.0), "dead": p.x, "weeds": p.wd, "riche": p.f}
		t += 0.12
	return {}
func qualite_prevue(p: Dictionary) -> float: ## 0..1
	return clampf(p.cs / maxf(p.ct, 0.1), 0.0, 1.0) if p.ct > 0 else 0.7
func reste(k: Vector2i) -> float: ## heures de jeu avant maturite, si la terre reste humide
	var p: Dictionary = plots[k]; return maxf(0.0, 1.0 - p.g) * Data.crops[p.c].days * 24.0 / maxf(0.05, _vitesse(k, p))
static func accord(crop: String, m: String) -> String: return m + "e" if crop in FEMININ else m ## « carotte flétrie », « blé flétri »
func info(hit: Dictionary) -> String:
	var k := Vector2i(hit.x, hit.z); var p: Dictionary = plots.get(k, {}); var e: String = s.touche("interagir")
	if p.is_empty(): return ""
	var eau := "Terre détrempée" if p.w > 0.7 else "Terre humide" if p.w > 0.0 else "Terre sèche"
	if p.c == "":
		return "Parcelle labourée%s\n%s%s" % [" et enrichie" if p.f else "", eau, "\n%s Arracher les mauvaises herbes" % e if p.wd > 0.3 else "\nPlante des graines"]
	var t: String = Data.crops[p.c].n + (" (spécimen géant !)" if p.big else "")
	if p.x: return t + " — %s\n%s Arracher" % [accord(p.c, "flétri"), e]
	if p.g >= 1.0: return t + " — à point\n%s Récolter" % e
	t += " — %d %%" % int(p.g * 100) + (" · compost" if p.f else "")
	t += "\n%s" % (eau if p.dr < 12.0 else "A très soif, arrose vite !")
	var cl := climat(p.c, k)
	if cl < 0.75: t += " · climat défavorable"
	if p.w > 0: t += "\nMûr dans environ %s" % s.duree(reste(k))
	if p.wd > 0.3: t += "\n%s Arracher les mauvaises herbes" % e
	return t

# ------------------------------------------------------------------ actions du joueur local
func _dit(t: String, muet := false) -> bool: ## un refus, dit une fois tant que le clic reste enfonce ; muet : l'action a reussi, ce refus-la ne lui repondra pas
	var now := Time.get_ticks_msec()
	if t != "" and not muet and (t != _deja or now > _muet): Game.toast.emit(t, "mal")
	_deja = t; _muet = now + 900; return t == ""
func till(x: int, z: int) -> bool:
	if not _dit(peut_labourer(Vector2i(x, z))): return false
	Net.op("till", {"x": x, "z": z}); return true
func plant(x: int, z: int, graine: String) -> bool:
	var crop: String = Data.items.get(graine, {}).get("crop", graine if Data.crops.has(graine) else ""); var p: Dictionary = plots.get(Vector2i(x, z), {})
	if crop == "" or p.is_empty(): return false
	if p.c != "": return _dit(OCCUPE)
	var c: Dictionary = Data.crops[crop]
	if Game.player and "level" in Game.player and Game.player.level < c.level: return _dit("%s : niveau %d requis" % [c.n, c.level])
	if s.have(c.seed) <= 0: return false
	_dit(OCCUPE, true); s.engage(c.seed, 1); Net.op("plant", {"x": x, "z": z, "crop": crop, "sk": s.comp("grow")}); return true
func water(x: int, z: int, grand := false) -> bool:
	var ok := false
	for k in _zone(Vector2i(x, z), grand): if plots.has(k) and plots[k].w < 0.9: ok = true
	if ok: Net.op("water", {"x": x, "z": z, "big": grand})
	return ok
func fertilize(x: int, z: int) -> bool:
	var p: Dictionary = plots.get(Vector2i(x, z), {})
	if p.is_empty() or p.f or p.x or s.have("compost") <= 0: return false
	s.engage("compost", 1); Net.op("fertilize", {"x": x, "z": z}); return true
func harvest(x: int, z: int) -> bool:
	var p: Dictionary = plots.get(Vector2i(x, z), {})
	if p.is_empty() or p.c == "" or not (mure(p) or p.x): return false
	Net.op("harvest_crop", {"x": x, "z": z, "sk": s.comp("harvest")}); return true
func weed(x: int, z: int) -> bool:
	if plots.get(Vector2i(x, z), {"wd": 0.0}).wd < 0.15: return false
	Net.op("weed", {"x": x, "z": z}); return true
func interact(hit: Dictionary) -> bool:
	return harvest(hit.x, hit.z) or weed(hit.x, hit.z)
func use_item(hit: Dictionary, item: String) -> String:
	var it: Dictionary = Data.items.get(item, {}); var outil: String = it.get("tool", "")
	var k := Vector2i(hit.x, hit.z) if hit.has("x") else cle(hit.get("pos", Vector3.ZERO))
	if hit.get("kind") == "culture":
		if it.get("k") == "seed": return "plant" if plant(k.x, k.y, item) else ""
		if item == "compost": return "fertilize" if fertilize(k.x, k.y) else ""
		if outil == "can": return "water" if water(k.x, k.y, it.tier >= 2) else ""
		if outil == "hoe": return "weed" if weed(k.x, k.y) else ("harvest" if harvest(k.x, k.y) else "")
		return ""
	if hit.get("kind") == "sol" and outil == "hoe": return "till" if till(k.x, k.y) else ""
	if hit.get("kind") == "sol" and it.get("k") == "seed": _dit("Laboure d'abord la terre avec une houe")
	return ""

# ------------------------------------------------------------------ operations
func peut_labourer(k: Vector2i) -> String:
	if plots.has(k): return "Déjà labouré"
	var c := centre(k)
	if c.y < 0.05: return "Trop près de l'eau"
	var mn := c.y; var mx := c.y
	for d in [Vector2(-.5, -.5), Vector2(.5, -.5), Vector2(-.5, .5), Vector2(.5, .5)]: var y: float = s.h(c.x + d.x, c.z + d.y); mn = minf(mn, y); mx = maxf(mx, y)
	if mx - mn > 0.8: return "La pente est trop forte"
	var bo := [Vector2(c.x, c.z), Vector2.RIGHT, 0.42, 0.42, c.y - 1.0, c.y + 1.2]
	for id in s.near(c, 5.0):
		var st: Dictionary = s.structures[id]
		if st.b != "serre" and not (st.g and st.c.y > 0) and s.grille.croise(bo, s.grille.boite(st.b, st.pos, st.rot)): return "Il y a une construction ici"
	if s.arbre_dans(c, 0.0, [0.9, 1.0, 0.9]): return "Un arbre ou un rocher gêne"
	if plots.size() >= MAX_PARCELLES: return "Le monde ne peut pas porter plus de champs"
	return ""
func _k(d: Dictionary, peer: int) -> Variant:
	var k := Vector2i(int(d.get("x", 0)), int(d.get("z", 0)))
	return k if s.a_portee(peer, centre(k)) else null
func _chk_till(d: Dictionary, peer: int) -> bool:
	var k: Variant = _k(d, peer)
	if k == null or peut_labourer(k) != "": return false
	Net.give(peer, {}, 3); d.t = Game.total_hours(); d.w = 1.0 if pleut(k, Game.weather, d.t) else 0.0; return true
func _app_till(d: Dictionary) -> void:
	var k := Vector2i(d.x, d.z)
	_ajoute(k, {"w": d.w, "c": "", "g": 0.0, "cs": 0.0, "ct": 0.0, "f": false, "wd": 0.0, "dr": 0.0, "x": false, "gr": 0.0, "big": false, "t": d.t, "v": 0.0})
	s.degage(centre(k), 0.6); s.son("labourer", centre(k)); _eclats(k, Color(.3, .19, .1), 10)
	if s.moi(d): Game.event.emit("till", {"x": d.x, "z": d.z})
func _chk_plant(d: Dictionary, peer: int) -> bool:
	var k: Variant = _k(d, peer); var p: Dictionary = plots.get(k, {}) if k != null else {}
	if p.is_empty() or p.c != "" or not Data.crops.has(d.get("crop", "")): return false
	d.sk = clampf(float(d.get("sk", 0.0)), 0.0, 0.32); d.t = Game.total_hours()
	Net.give(peer, {Data.crops[d.crop].seed: -1}, 2); return true
func _app_plant(d: Dictionary) -> void:
	var k := Vector2i(d.x, d.z); var p: Dictionary = plots.get(k, {})
	if p.is_empty(): return
	p.merge({"c": d.crop, "g": 0.0, "cs": 0.0, "ct": 0.0, "dr": 0.0, "x": false, "gr": d.sk, "big": false, "t": d.t, "wd": 0.0}, true)
	_salit(k); s.son("planter", centre(k))
	if s.moi(d): Game.event.emit("plant", {"crop": d.crop})
func _zone(k: Vector2i, grand: bool) -> Array:
	if not grand: return [k]
	var r := []
	for x in range(-1, 2): for z in range(-1, 2): r.append(k + Vector2i(x, z))
	return r
func _chk_water(d: Dictionary, peer: int) -> bool:
	var k: Variant = _k(d, peer); d.big = bool(d.get("big", false))
	return k != null and _zone(k, d.big).any(func(q): return plots.has(q))
func _app_water(d: Dictionary) -> void:
	var k := Vector2i(d.x, d.z)
	for q in _zone(k, d.big): if plots.has(q): plots[q].w = 1.0; _salit(q)
	s.son("arroser", centre(k)); s.fx.gouttes(centre(k), 1.3 if d.big else 0.5)
func _chk_fertilize(d: Dictionary, peer: int) -> bool:
	var k: Variant = _k(d, peer); var p: Dictionary = plots.get(k, {}) if k != null else {}
	if p.is_empty() or p.f: return false
	Net.give(peer, {"compost": -1}, 3); return true
func _app_fertilize(d: Dictionary) -> void:
	var k := Vector2i(d.x, d.z)
	if plots.has(k): plots[k].f = true; _salit(k); s.son("planter", centre(k), 0.0, 0.8); _eclats(k, Color(.12, .08, .04), 8)
func _chk_weed(d: Dictionary, peer: int) -> bool:
	var k: Variant = _k(d, peer)
	if k == null or not plots.has(k) or plots[k].wd < 0.1: return false
	Net.give(peer, {"fibre": 1}, 2); return true
func _app_weed(d: Dictionary) -> void:
	var k := Vector2i(d.x, d.z)
	if plots.has(k): plots[k].wd = 0.0; _salit(k); s.son("recolter", centre(k), -3.0); _eclats(k, Color(.25, .45, .12), 8)
func _chk_harvest_crop(d: Dictionary, peer: int) -> bool:
	var k: Variant = _k(d, peer); var p: Dictionary = plots.get(k, {}) if k != null else {}
	if p.is_empty() or p.c == "": return false
	d.crop = p.c
	if p.x: d.n = 0; d.q = 0; Net.give(peer, {"fibre": 1}, 1); return true
	if not mure(p): return false
	var c: Dictionary = Data.crops[p.c]; var sk := clampf(float(d.get("sk", 0.0)), 0.0, 0.3)
	# qualite : le soin compte (eau reguliere, pas d'herbes), puis la terre et le compost
	var soin: float = qualite_prevue(p) * 0.75 + clampf(biome(k).f, 0.0, 1.0) * 0.12 + (0.18 if p.f else 0.0) + sk * 0.3
	var j := randf(); d.q = 2 if j < (soin - 0.62) * 0.75 else 1 if j < (soin - 0.35) * 1.1 else 0
	var n: float = randi_range(int(c.yield_[0]), int(c.yield_[1])) * (1.0 + sk) * [1.0, 1.4, 2.0][d.q] * (5.0 if p.big else 1.0)
	d.n = int(n) + (1 if randf() < n - int(n) else 0)
	var o := {c.item: d.n}; var g := 0.0
	if not c.regrow: g = 1.0 + (0.35 if p.c != "fruit_ambre" else 0.0)
	elif randf() < 0.18: g = 1.0
	var ng := int(g) + (1 if randf() < fmod(g, 1.0) else 0)
	if p.big: ng += 3
	if ng > 0: o[c.seed] = ng
	Net.give(peer, o, int(c.xp * [1.0, 1.25, 1.6][d.q] * (3.0 if p.big else 1.0)))
	return true
func _app_harvest_crop(d: Dictionary) -> void:
	var k := Vector2i(d.x, d.z); var p: Dictionary = plots.get(k, {})
	if p.is_empty(): return
	var c := centre(k); var geante: bool = p.big
	if d.n > 0 and Data.crops[d.crop].regrow: p.g = 0.5; p.big = false; p.cs *= 0.5; p.ct *= 0.5
	else: p.merge({"c": "", "g": 0.0, "cs": 0.0, "ct": 0.0, "f": false, "dr": 0.0, "x": false, "big": false, "v": 0.0}, true)
	_salit(k); s.son("recolter", c); _eclats(k, [Color(.35, .5, .15), Color(.75, .78, .85), Color(1.0, .75, .2)][d.q], 10 if not geante else 40)
	if s.moi(d) and d.n > 0:
		if d.q or geante: Game.toast.emit("%s%s : %d × %s" % ["Récolte géante" if geante else "Récolte", " " + QUALITE[d.q] if d.q else "", d.n, Data.crops[d.crop].n], "bien")
		Game.event.emit("harvest", {"crop": d.crop, "n": d.n, "q": d.q})
func _eclats(k: Vector2i, c: Color, n: int) -> void:
	if Game.world and Game.world.has_method("burst"): Game.world.burst(centre(k) + Vector3.UP * 0.2, c, n)

# ------------------------------------------------------------------ le temps passe
func _process(dt: float) -> void:
	_att2 -= dt
	if _sales:
		var n := 0
		for b in _sales.keys():
			_sales.erase(b); _dessine(b); n += 1
			if n >= 1: break
	if _att2 <= 0: _att2 = 0.15; _surligne()
	if not Net.is_host() or not Game.running: return
	_att -= dt
	if _att <= 0 and plots: _att = 0.4; tique(_groupe); _groupe = (_groupe + 1) % GROUPES
	_raids(dt)
func tique(g: int) -> void: Net.op("farm_tick", {"t": Game.total_hours(), "m": Game.weather, "g": g})
func rattrape() -> void: for g in GROUPES: tique(g)
func _heure(_h: int) -> void:
	var h := int(Game.total_hours())
	if h == _heure_vue: return # au reveil, la meme heure sonne plusieurs fois
	_heure_vue = h
	if Net.is_host() and plots: _tente_corbeaux()
func _chk_farm_tick(_d: Dictionary, peer: int) -> bool: return Net.is_host() and peer == Net.me()
func _app_farm_tick(d: Dictionary) -> void:
	var l: Dictionary = _grp[d.g]
	for k: Vector2i in l.keys():
		var p: Dictionary = l[k]
		if _geo.has(k) and absf(_geo[k][0].y - s.h(k.x + 0.5, k.y + 0.5)) > 0.02: _geo.erase(k); _salit(k) # terrain creuse
		var dt := clampf(d.t - p.t, 0.0, 120.0); p.t = d.t
		if dt <= 0.0: continue
		var avant := _aspect(p)
		var pluie := pleut(k, d.m, d.t)
		while dt > 0.0: avance(k, p, minf(dt, 2.0), pluie); dt -= 2.0
		if p.c == "" and p.v > 150.0: _enleve(k); continue
		if _aspect(p) != avant: _salit(k)
func _aspect(p: Dictionary) -> int: return stade(p) + 10 * int(p.w * 4.99) + 100 * int(p.wd * 5.0) + (1000 if p.x else 0) + (2000 if p.big else 0) + 5000 * int(p.dr / 8.0) + (0 if p.c == "" else 100000 * int(p.g * 12.0))
static func stade(p: Dictionary) -> int: return 3 if p.g >= 1.0 else 2 if p.g >= 0.62 else 1 if p.g >= 0.25 else 0
func _vitesse(k: Vector2i, p: Dictionary) -> float:
	return climat(p.c, k) * (0.8 + 0.4 * minf(biome(k).f, 1.2)) * (1.35 if p.f else 1.0) * (1.0 + p.gr) * (1.0 - 0.5 * p.wd)
## Une tranche de temps (heures). Tout est deterministe.
func avance(k: Vector2i, p: Dictionary, dt: float, pluie: bool) -> void:
	var cv := couvert(k); var evap: float = 0.04 * SECHE.get(biome(k).clim, 1.0) * (0.6 if cv.s else 1.0)
	if cv.a or pluie: p.w = 1.0
	var hum := minf(dt, p.w / evap); p.w = maxf(0.0, p.w - evap * dt)
	if cv.a: p.w = maxf(p.w, 0.8)
	if not cv.s and hum > 0: p.wd = minf(1.0, p.wd + dt * 0.011 * (_hz(k, int(p.t / 24.0)) if p.c != "" else 0.6))
	if p.c == "": p.v += dt; return
	if p.x: return
	p.ct += dt; p.cs += hum - dt * p.wd * 0.6
	if hum < dt: p.dr += (dt - hum) * SECHE.get(biome(k).clim, 1.0)
	else: p.dr = maxf(0.0, p.dr - dt * 3.0)
	if p.g < 1.0:
		p.g += (hum + (dt - hum) * 0.1) * _vitesse(k, p) / (Data.crops[p.c].days * 24.0)
		if p.g >= 1.0:
			p.g = 1.0
			if not Data.crops[p.c].regrow and _hz(k, int(p.t)) < (0.05 if p.f else 0.02): p.big = true
	if p.dr > 60.0: p.x = true; p.big = false
static func _hz(k: Vector2i, n: int) -> float: ## hasard deterministe 0..1
	var v := (k.x * 73856093) ^ (k.y * 19349663) ^ (n * 83492791) ^ (Game.seed_ * 2654435)
	v = (v ^ (v >> 13)) * 1274126177; return ((v ^ (v >> 16)) & 0xffff) / 65535.0

# ------------------------------------------------------------------ corbeaux et petits dinosaures
func _vulnerable(k: Vector2i) -> bool:
	var p: Dictionary = plots.get(k, {})
	return not p.is_empty() and p.c != "" and not p.x and p.g > 0.2 and not couvert(k).e and not couvert(k).s
func _tente_corbeaux() -> void:
	if _raid or Game.time < 6.5 or Game.time > 19.0 or randf() > 0.3: return
	var l := []
	var pos: Array = s.positions() # seulement les champs proches d'un joueur
	for k in plots: if pos.any(func(q): return absf(k.x - q.x) < 60 and absf(k.y - q.z) < 60) and _vulnerable(k): l.append(k)
	if l.size() < 4: return
	var c: Vector2i = l.pick_random(); var cs := [c]
	for k in l: if k != c and (k - c).length() < 4.0 and cs.size() < 4: cs.append(k)
	corbeaux(cs)
func corbeaux(cs: Array) -> void: _raid = {"c": cs, "t": 16.0}; Net.op("crows", {"c": cs})
func _chk_crows(_d: Dictionary, peer: int) -> bool: return Net.is_host() and peer == Net.me()
func _app_crows(d: Dictionary) -> void: s.enclos.corbeaux(d.get("c", []))
func _raids(dt: float) -> void:
	if _raid:
		_raid.t -= dt; var c := centre(_raid.c[0])
		if _raid.t < 11.0 and s.positions().any(func(q): return q.distance_to(c) < 6.5) or couvert(_raid.c[0]).e: _raid = {}; Net.op("crows", {}); return
		if _raid.t <= 0: var cs: Array = _raid.c.filter(_vulnerable); _raid = {}; Net.op("crows", {}); if cs: Net.op("eat", {"c": cs, "why": "corbeaux"})
	_att_dino -= dt
	if _att_dino > 0 or plots.is_empty() or Game.creatures == null: return
	_att_dino = 2.0
	for c in Game.creatures.list.values():
		if not is_instance_valid(c) or c.hp <= 0 or Game.creatures.allie(c.id): continue
		var e: Dictionary = Data.creatures.get(c.kind, {}); var petit: bool = e.get("tier", 0) == 0 and e.get("k") == "biped"
		if not e.get("k") in ["biped", "quad"] or e.get("passive", false) or not petit and randf() > 0.25: continue
		var k := cle(c.global_position)
		if absf(c.global_position.y - centre(k).y) > 2.0: continue
		var l := []
		for q in _zone(k, true): if _vulnerable(q) or (not petit and plots.has(q) and plots[q].c != "" and not couvert(q).s): l.append(q)
		if l and randf() < 0.6: Net.op("eat", {"c": [l.pick_random()], "why": "dino"})
var _att_dino := 0.0
func _chk_eat(d: Dictionary, peer: int) -> bool: return Net.is_host() and peer == Net.me() and d.c.size() > 0
func _app_eat(d: Dictionary) -> void:
	for k in d.c:
		var p: Dictionary = plots.get(k, {})
		if p.is_empty(): continue
		p.g -= 0.45; p.big = false
		if p.g < 0.05: p.merge({"c": "", "g": 0.0, "f": false, "x": false, "cs": 0.0, "ct": 0.0, "dr": 0.0, "v": 0.0}, true)
		_salit(k); _eclats(k, Color(.3, .5, .15), 12)
	var c := centre(d.c[0]); s.son("recolter", c)
	if Game.player and Game.player.global_position.distance_to(c) < 45: Game.toast.emit("Des corbeaux ont picoré tes cultures : pose un épouvantail !" if d.why == "corbeaux" else "Un dinosaure saccage tes cultures !", "mal")

# ------------------------------------------------------------------ dessin
func _salit(k: Vector2i) -> void: _sales[Vector2i(floori(float(k.x) / BLOC), floori(float(k.y) / BLOC))] = true
func _dessine(b: Vector2i) -> void:
	var lots := {} ## cle -> [[Transform3D, Color]]
	var org := Vector3(b.x * BLOC, 0, b.y * BLOC); var y0 := 1e9
	for x in BLOC: for z in BLOC:
		var k := Vector2i(b.x * BLOC + x, b.y * BLOC + z)
		if not plots.has(k): continue
		var p: Dictionary = plots[k]
		if not _geo.has(k):
			var dx: float = s.h(k.x + 1.0, k.y + 0.5) - s.h(k.x, k.y + 0.5); var dz: float = s.h(k.x + 0.5, k.y + 1.0) - s.h(k.x + 0.5, k.y)
			_geo[k] = [centre(k), Basis(Vector3(1, clampf(dx, -.7, .7), 0), Vector3.UP, Vector3(0, clampf(dz, -.7, .7), 1))]
		var c: Vector3 = _geo[k][0] - org
		if y0 > 1e8: y0 = c.y
		c.y -= y0 - (0.04 if couvert(k).s else 0.0)
		var tb: Basis = _geo[k][1]
		var m := lerpf(1.0, 0.42, minf(1.0, p.w * 1.6)); var col := Color(m, m, m * (1.06 if p.w > 0 else 1.0))
		if p.f: col = col * Color(.82, .74, .7)
		lots.get_or_add("sol", []).append([Transform3D(tb, c), col])
		if p.wd > 0.25:
			for i in 1 + int(p.wd * 2.5):
				var a := _hz(k, i + 5) * TAU; var e: float = (0.35 + 0.45 * p.wd) * (0.8 + 0.4 * _hz(k, i + 9))
				lots.get_or_add("props/herbe", []).append([Transform3D(Basis(Vector3.UP, a).scaled(Vector3.ONE * e), c + Vector3(cos(a) * 0.36, 0.05, sin(a) * 0.36)), Color(1.0, 1.0, 0.8)])
		if p.c != "":
			var st := stade(p); var lo: float = [0.0, 0.25, 0.62, 1.0][st]; var hi: float = [0.25, 0.62, 1.0, 1.01][st]
			var e: float = (0.82 + 0.22 * clampf((p.g - lo) / (hi - lo), 0.0, 1.0)) * (0.94 + 0.12 * _hz(k, 3)) * (2.3 if p.big else 1.0)
			var tx := Color.WHITE
			if p.x: tx = Color(0.55, 0.4, 0.22)
			elif p.dr > 8.0: tx = Color.WHITE.lerp(Color(0.95, 0.78, 0.4), clampf((p.dr - 8.0) / 40.0, 0.0, 1.0))
			var bs := Basis(Vector3.UP, roundf(_hz(k, 1) * 4) * PI / 2 + (_hz(k, 2) - 0.5) * 0.5)
			if p.x: bs = Basis(Vector3(1, 0, 0), 0.45) * bs
			lots.get_or_add("crops/%s_%d" % [p.c, st], []).append([Transform3D(bs.scaled(Vector3(e, e * (0.7 if p.x else 1.0), e)), c + Vector3(0, 0.05, 0)), tx])
	var bl: Dictionary = _blocs.get(b, {})
	if lots.is_empty():
		if bl: bl.n.queue_free(); _blocs.erase(b)
		return
	if bl.is_empty(): bl = {"n": Node3D.new(), "m": {}}; add_child(bl.n); _blocs[b] = bl
	bl.n.position = org + Vector3(0, y0, 0)
	if lots.has("sol"): lots["sol_loin"] = lots.sol
	for id in bl.m.keys(): if not lots.has(id): bl.m[id].queue_free(); bl.m.erase(id)
	for id: String in lots:
		var l: Array = lots[id]; var mi: MultiMeshInstance3D = bl.m.get(id)
		if mi == null:
			mi = MultiMeshInstance3D.new(); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = id == "props/herbe"
			mm.mesh = _sol if id == "sol" else _sol_loin if id == "sol_loin" else Models.mesh(id); mi.multimesh = mm
			mi.material_override = Models.mat if id.begins_with("sol") else Models.mat_vent
			if id == "sol": mi.visibility_range_end = 42.0; mi.visibility_range_end_margin = 4.0
			elif id == "sol_loin": mi.visibility_range_begin = 42.0; mi.visibility_range_begin_margin = 4.0; mi.visibility_range_end = 260.0
			else: mi.visibility_range_end = 60.0 if id.begins_with("props") else 150.0
			if id.begins_with("sol"): mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			bl.n.add_child(mi); bl.m[id] = mi
		mi.multimesh.instance_count = l.size()
		for i in l.size(): mi.multimesh.set_instance_transform(i, l[i][0]); mi.multimesh.set_instance_color(i, l[i][1]); if mi.multimesh.use_custom_data: mi.multimesh.set_instance_custom_data(i, Color(.22, .36, .07, 1.0))
## Petites gouttes dorees au-dessus des cultures mures proches et geantes, pointe vers le plant.
func _surligne() -> void:
	if _marques == null:
		_marques = MultiMeshInstance3D.new(); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D
		_marques.material_override = Formes.lueur(1.3)
		mm.mesh = Formes.marque(); _marques.multimesh = mm; _marques.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _marques.top_level = true; add_child(_marques)
	var l: Array[Transform3D] = []
	if Game.player and plots:
		var q: Vector3 = Game.player.global_position; var c := cle(q); var t := Time.get_ticks_msec() * 0.002
		for x in range(c.x - 9, c.x + 10): for z in range(c.y - 9, c.y + 10):
			var k := Vector2i(x, z); var p: Dictionary = plots.get(k, {})
			if p and mure(p): l.append(Transform3D(Basis(Vector3.UP, t).scaled(Vector3(1, 1 + .12 * sin(t * 4.0 + x), 1)), centre(k) + Vector3(0, TAILLE.get(p.c, 0.7) * (2.4 if p.big else 1.0) + 0.3 + 0.05 * sin(t * 2.0 + x), 0)))
	_marques.multimesh.instance_count = l.size()
	for i in l.size(): _marques.multimesh.set_instance_transform(i, l[i])
## Terre labouree : quatre bourrelets ronds par case, raccordes d'une case a l'autre, et quelques mottes.
func _maille_sol(nx: int, nz: int) -> ArrayMesh:
	var r := RandomNumberGenerator.new(); r.seed = 7; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h := func(x: float, z: float) -> float: var c := absf(sin(z * PI * 4.0)); return .014 + .078 * pow(c, .8) * (.9 + .1 * sin(x * TAU * 2.0 + floorf(z * 4.0) * 2.1))
	var som := func(i: int, j: int) -> void:
		var x := i / float(nx); var z := j / float(nz); var y: float = h.call(x, z); var e := .01; var n := Vector3(h.call(x - e, z) - h.call(x + e, z), .02, h.call(x, fposmod(z - e, 1.0)) - h.call(x, fposmod(z + e, 1.0))).normalized()
		st.set_normal(n); st.set_color(Color(.235, .140, .078) * lerpf(.55, 1.22, smoothstep(.015, .085, y))); st.set_uv(Vector2.ZERO); st.add_vertex(Vector3(x - .5, y, z - .5))
	for i in nx: for j in nz: for q in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]: som.call(i + q[0], j + q[1])
	for k in 4: # bords, visibles au bout des rangs
		var m := nz if k < 2 else nx; var n: Vector3 = [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK][k]
		for i in m:
			var u := i / float(m); var v := (i + 1) / float(m); var a := Vector3(float(k), 0, u) if k < 2 else Vector3(u, 0, k - 2.0); var b := Vector3(float(k), 0, v) if k < 2 else Vector3(v, 0, k - 2.0); a.y = h.call(a.x, a.z); b.y = h.call(b.x, b.z); var o := Vector3(-.5, 0, -.5)
			for w in ([a, b, Vector3(b.x, -.12, b.z), a, Vector3(b.x, -.12, b.z), Vector3(a.x, -.12, a.z)] if k in [1, 2] else [b, a, Vector3(a.x, -.12, a.z), b, Vector3(a.x, -.12, a.z), Vector3(b.x, -.12, b.z)]): st.set_normal(n); st.set_color(Color(.235, .140, .078) * .6); st.set_uv(Vector2.ZERO); st.add_vertex(o + w)
	st.index()
	for i in 5: # mottes et cailloux
		var p := Vector3(r.randf_range(-.4, .4), .05, (r.randi_range(0, 3) + .5) * .25 - .5 + r.randf_range(-.06, .06)); var g := Formes.Peau.new().boule(p, r.randf_range(.022, .042), Color(.60, .53, .45) if i == 0 else Color(.52, .36, .24), 6).fin(); st.append_from(g, 0, Transform3D.IDENTITY)
	return st.commit()
static func _quad(st: SurfaceTool, o: Vector3, u: Vector3, w: Vector3, n: Vector3, c: Color, v: float) -> void:
	var q := [o, o + u, o + u + w, o + w]
	if u.cross(w).dot(n) > 0: q.reverse()
	for i in [0, 1, 2, 0, 2, 3]: st.set_normal(n); st.set_color(c); st.set_uv(Vector2(v, 0)); st.add_vertex(q[i])
func _maille_loin() -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 8: _quad(st, Vector3(-0.5, 0.05, -0.5 + i / 8.0), Vector3(1, 0, 0), Vector3(0, 0, 1 / 8.0), Vector3.UP, Color(.235, .140, .078) * (0.62 if i % 2 else 0.95), 0.0833)
	return st.commit()
