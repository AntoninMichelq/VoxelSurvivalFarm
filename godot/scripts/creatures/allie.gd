class_name Allie extends RefCounted
## Ce que les cerveaux de compagnon (terre, mer, air) ont en commun : ordres, choix de l'ennemi, formation, recharges. Hote seulement.
## INTERFACE. Dans init() du cerveau : `allie = true; al = Allie.new(self, fiche)` (la fiche est posee avant init()). Puis, en premier dans think() :
##   al.pense(dt) -> String, ce qu'il y a a faire maintenant :
##     "terre" a terre, ne bouge plus · "monte" un cavalier la dirige (Game.players_root.porte(c, fiche.cav)) · "combat" attaque al.proie ·
##     "fuite" cours vers al.but, loin de al.danger · "suivre" "rester" "garder" "libre" : va vers al.but a l'allure al.allure (m/s, 0 : tu y es).
##   al.proie, al.danger : CreaturePrey ou null (proie.bete : la Creature visee, proie.peer = -id, proie.corps : rayon a retrancher des distances).
##   al.dodo : se coucher · al.arrive : au repos a sa place · al.bloque : secondes passees sans pouvoir rejoindre son but (al.avance(dt) apres chaque deplacement).
##   al.maitre() -> CreaturePrey ou null (parti ou mort) · al.centre(), al.rayon() : zone tenue selon l'ordre · al.escorte(ma) : cap, allure, piste du maitre.
##   al.renonce(s) : laisse tomber la proie pour s secondes (hors d'atteinte) · al.cris() : fait fuir les petites betes (cri de la monture).
## Coups, dans CreatureBrain : `target = al.proie.peer`, puis prey(), hurt(p, k, recul), m.hurt_prey, m.status marchent sur une bete comme sur un joueur ;
##   victimes() : tous ceux que ce cerveau peut blesser (jamais un joueur, un compagnon ni une bete endormie) ; ecart(p) : distance au flanc de p.
##   m.wound(victime, degats, auteur, recul) ; butin et experience au maitre, experience au compagnon : deja faits par Creatures.
## coup_monte(genre, dir) : `if al.pret(genre): ...` lance la recharge (DELAIS) ; al.devant(dir, demi_angle, portee) : les betes sauvages touchees ;
##   Allie.special_de(def) : le coup special d'une espece terrestre, SPECIAUX : son nom affiche.
const GARDE := 22.0 ## rayon tenu par « garder »
const DELAIS := {"coup": 1.0, "special": 5.0, "cri": 14.0} ## recharge minimale en selle, en secondes
var b: CreatureBrain; var c: Creature; var m: Creatures; var f: Dictionary; var sorte := "" ## "" terre, "mer", "air"
var proie: CreaturePrey; var danger: CreaturePrey; var sur_ordre := false
var but := Vector3.ZERO; var allure := 0.0; var arrive := false; var dodo := false; var bloque := 0.0
var impasse := 0.0 ## jusque-la, aucun chemin vers le maitre : l'attend dehors
var recharges := {} ## genre -> instant ou le coup est pret
var _ordre := ""; var _choix := 0.0; var _t := 0.0; var _place := Vector3.INF; var _ancre := Vector3.INF; var _tp := 0.0; var _refus := {}; var _avant := Vector3.INF
func _init(cerveau: CreatureBrain, fiche: Dictionary) -> void:
	b = cerveau; c = b.c; m = b.m; f = fiche; sorte = Creatures.ALLIES.get(c.def.k, ""); but = c.pos
# ------------------------------------------------------------------ que faire ?
func pense(dt: float) -> String:
	f.pos = c.pos; f.yaw = c.yaw; dodo = false
	if f.terre > 0.0 or f.cav != 0: proie = null; danger = null; bloque = 0.0; return "terre" if f.terre > 0.0 else "monte"
	if f.ordre != _ordre: _ordre = f.ordre; arrive = false; _choix = 0.0; _t = 4.0; _place = Vector3.INF; bloque = 0.0
	_choix -= dt; _t -= dt
	if _choix <= 0.0 or (proie and not valable(proie)): _choix = randf_range(.35, .5); _choisir()
	if proie: bloque = 0.0; arrive = false; return "combat"
	if danger: _fuir(); return "fuite"
	match _ordre:
		"suivre": _suivre()
		"rester": _tenir(f.poste, 1.2 + c.radius * .5)
		_: _flaner()
	return _ordre
func maitre() -> CreaturePrey: return m.tous.get(Game.dressage.pair_de(f)) ## meme juste apres sa reapparition, quand les sauvages l'ignorent
func centre() -> Vector3:
	var ma := maitre() if f.ordre == "suivre" else null
	return ma.pos if ma else (c.pos if f.ordre == "suivre" else f.poste)
func rayon() -> float: return {"suivre": 34.0, "garder": GARDE + 4.0, "libre": 16.0}.get(f.ordre, 11.0)
func craintif() -> bool: return c.def.get("passive", false) or int(c.def.dmg) == 0
func hostile(x: CreatureBrain) -> bool: return not x.allie and not x.d.get("passive", false) and int(x.d.dmg) > 0
## Un ennemi qu'elle a le droit et le moyen d'atteindre.
func valable(p: CreaturePrey) -> bool:
	var v := p.bete
	if not is_instance_valid(v) or v.dead or not m.list.has(v.id) or v.brain == null or v.brain.allie or m.intouchable(v) or float(_refus.get(v.id, 0.0)) > m.clock: return false
	if not atteignable(v): return false
	return v.pos.distance_to(c.pos) < 95.0 if sur_ordre else CreatureBrain.flat(v.pos - centre()).length() < rayon() + 14.0
func atteignable(v: Creature) -> bool:
	var eau: bool = v.def.k in ["swim", "fish"]
	match sorte:
		"mer": return m.h(v.pos.x, v.pos.z) < -.8 and v.pos.y < .6
		"air": return not eau or v.pos.y > -1.6
	if eau: return bool(c.def.get("swim", false)) and v.pos.y > -c.height - 1.0
	return v.pos.y - m.h(v.pos.x, v.pos.z) < c.height + b.reach() + .5 # ni en vol, ni perchee
func renonce(s: float) -> void: ## elle n'arrive pas a l'atteindre
	if proie and proie.bete:
		_refus[proie.bete.id] = m.clock + s
		if sur_ordre: Game.dressage.previent(f, "%s n'arrive pas à atteindre sa cible" % f.nom)
	proie = null; _choix = 0.0
func presse() -> void: _choix = 0.0; b.next_think = 0.0 ## on vient de la mordre : elle reagit tout de suite
func _choisir() -> void:
	var avant := proie; proie = null; danger = null; sur_ordre = false
	if f.get("cible", 0):
		var p := m.bete(f.cible); sur_ordre = true
		if p and valable(p): proie = p; return
		sur_ordre = false; Net.op("fiche_maj", {"cid": f.cid, "v": {"cible": 0}})
	var ma := maitre(); var ce := centre(); var r := rayon(); var best := INF; var pres := INF; var qui: CreaturePrey = null
	for x in m.brains:
		if x.allie or x.c.dead: continue
		var k := _menace(x, ma, ce, r)
		if k <= 0: continue
		var p := m.bete(x.c.id)
		if p == null or not valable(p): continue
		var l := CreatureBrain.flat(x.c.pos - c.pos).length(); var n := 0
		if l < pres: pres = l; danger = p
		for a in m.allies: if a != b and a.target == -x.c.id: n += 1 # elles se partagent les ennemis
		var s := l - k * 5.0 + n * 6.0 / (1.0 + float(x.d.tier)) - (5.0 if avant == p else 0.0)
		if s < best: best = s; qui = p
	if qui == null: danger = null; return
	if not craintif(): proie = qui
	elif _mordille(qui): proie = qui
	elif pres > 12.0 + c.radius: danger = null
## Une inoffensive se defend des petites bestioles, ou quand elle est trop lente pour s'enfuir ; sinon elle file.
func _mordille(p: CreaturePrey) -> bool:
	return c.hp > c.max_hp * .15 and ((int(p.bete.def.tier) == 0 and p.bete.height < c.height * 1.6) or (b.vmax < 3.5 and b.ecart(p) < b.reach() + 1.0))
func _menace(x: CreatureBrain, ma: CreaturePrey, ce: Vector3, r: float) -> int: ## 0 : pas notre affaire
	if x.target == -c.id: return 3
	var l := CreatureBrain.flat(x.c.pos - ce).length()
	if l > r: return 0
	if ma and x.target == ma.peer: return 4 if ma.held == x.c.id else 2
	if x.target < 0: return 2 if f.ordre != "rester" else 0 # un autre compagnon
	if f.ordre == "garder" and l < GARDE and hostile(x) and not x.stealthy: return 1
	return 1 if x.target > 0 and f.ordre in ["suivre", "garder"] and l < r * .6 else 0 # un ami du maitre
func _fuir() -> void: ## derriere le maitre s'il est pres, sinon droit devant
	var ma := maitre(); var de := CreatureBrain.flat(c.pos - danger.pos).normalized()
	if de == Vector3.ZERO: de = c.fwd()
	but = c.pos + de * 9.0; allure = b.vmax; arrive = false
	if ma and CreatureBrain.flat(ma.pos - c.pos).length() < 26.0:
		but = ma.pos + CreatureBrain.flat(ma.pos - danger.pos).normalized() * (5.0 + c.radius)
		if CreatureBrain.flat(but - c.pos).length() < 1.5: allure = 0.0
# ------------------------------------------------------------------ se tenir
func avance(dt: float) -> void: ## a appeler apres chaque deplacement : mesure le temps perdu
	if _avant == Vector3.INF: _avant = c.pos
	if allure <= 0.0 or arrive or proie or danger: bloque = 0.0; _avant = c.pos; return
	if CreatureBrain.flat(c.pos - _avant).length() > 1.2: bloque = maxf(bloque - 2.0, 0.0); _avant = c.pos
	else: bloque += dt
func _tenir(p: Vector3, tol: float) -> void:
	var l := CreatureBrain.flat(p - c.pos).length(); but = p
	if arrive: arrive = l < tol + 1.5
	else: arrive = l < tol * .6 or (l < tol + .6 and bloque > 1.0)
	allure = 0.0 if arrive else clampf(l * .8, b.vmax * .2, b.vmax * .6); dodo = arrive and m.night
func _flaner() -> void: ## garder : une ronde lente ; libre : broute, renifle, tourne autour du poste
	var po: Vector3 = f.poste; var garde := _ordre == "garder"; var r := GARDE * .55 if garde else 12.0; var loin := CreatureBrain.flat(c.pos - po).length()
	if loin > r + 9.0: but = po; arrive = false; allure = b.vmax * .7; return
	if arrive:
		allure = 0.0; dodo = m.night and not garde
		if _t > 0.0 or dodo: return
		for i in 8:
			var a := randf() * TAU; var q := po + Vector3(cos(a), 0, sin(a)) * randf_range(2.0, r); q.y = m.h(q.x, q.z)
			if sorte == "mer" and q.y > -1.6: continue
			if sorte == "" and ((q.y < -.2 and not c.def.get("swim", false)) or absf(q.y - c.pos.y) > 5.0 or (m.has_builds and m.wall(c.pos, q))): continue
			but = q; arrive = false; _t = 14.0; allure = b.vmax * .27; return
		_t = 3.0; return
	if CreatureBrain.flat(but - c.pos).length() < 1.0 + c.radius or _t <= 0.0 or bloque > 2.0: arrive = true; allure = 0.0; bloque = 0.0; _t = randf_range(4.0, 11.0)
	elif allure <= 0.0 or loin <= r: allure = b.vmax * .27
func _suivre() -> void:
	var ma := maitre()
	if ma == null: but = c.pos; allure = 0.0; arrive = true; dodo = m.night; return
	var e := escorte(ma); var v: Vector3 = CreatureBrain.flat(ma.vel) if e.marche else Vector3.ZERO; var vm := v.length()
	var pl := place(e, ma); var l := CreatureBrain.flat(pl - c.pos).length(); var pas := vm > 1.0 and _gene(ma, v)
	if arrive and (pas or l > 2.2 + c.radius * .8): arrive = false; _t = 5.0
	elif not e.marche and not pas and (l < .5 + c.radius * .25 or (l < 1.4 + c.radius * .6 and _t <= 0.0)): arrive = true
	but = pl + v * .7; allure = 0.0
	if arrive: dodo = m.night and e.calme > 9.0; return
	if pas: # il marche sur elle : un pas de cote
		var o := Vector3(-v.z, 0, v.x) / vm; if o.dot(CreatureBrain.flat(c.pos - ma.pos)) < 0.0: o = -o
		but = c.pos + o * (2.0 + c.radius); allure = maxf(vm, b.vmax * .5); return
	var retard := CreatureBrain.flat(pl - c.pos).dot(v / vm) if vm > 1.0 and l < 7.0 else l # devant sa place, elle ralentit au lieu de faire demi-tour
	allure = clampf(vm + (retard - .4) * .9, .0 if vm > 1.0 else minf(1.1, b.vmax), b.vmax * (1.0 if l < 10.0 else 1.15 if l < 22.0 else 1.35))
func _gene(ma: CreaturePrey, v: Vector3) -> bool: ## sur le chemin du maitre
	var to := CreatureBrain.flat(c.pos - ma.pos); var l := to.length(); return l < 2.4 + c.radius + ma.corps and l > .05 and to.dot(v) > l * v.length() * .6
## Marche du maitre, partagee par toute sa troupe : cap suivi, piste de ses pas, temps passe immobile, places de chacun.
func escorte(ma: CreaturePrey) -> Dictionary:
	var e: Dictionary = m.escortes.get(ma.peer, {})
	if e.is_empty(): e = {"t": m.clock, "cap": randf() * TAU, "ancre": ma.pos, "marche": false, "arret": 0.0, "calme": 0.0, "piste": [ma.pos], "dehors": ma.pos, "tp": 0.0, "places": {}}; m.escortes[ma.peer] = e
	var dt: float = m.clock - e.t
	if dt < .08: return e
	e.t = m.clock; var v := CreatureBrain.flat(ma.vel); var vm := v.length()
	if CreatureBrain.flat(ma.pos - e.ancre).length() > 2.8: e.marche = true # deux pas sur place ne derangent personne
	if vm >= .8: e.arret = 0.0; e.calme = 0.0
	else:
		e.arret += dt; e.calme += dt
		if e.arret > .5: e.marche = false
	if e.marche: e.ancre = ma.pos; if vm > 1.0: e.cap = lerp_angle(e.cap, CreatureBrain.yaw_of(v), minf(dt * 2.2, 1.0))
	if CreatureBrain.flat(ma.pos - e.ancre).length() > 14.0: e.ancre = ma.pos # reapparu ailleurs, sans avoir marche
	var pi: Array = e.piste; var l: float = ma.pos.distance_to(pi[-1])
	if l > 14.0: pi.clear()
	if l > 1.0: pi.append(ma.pos); if pi.size() > 110: pi.pop_front()
	if not ma.sheltered and not m.near_builds(ma.pos, 2.5): e.dehors = ma.pos
	if m.clock > e.tp: e.tp = m.clock + 1.0; _ranger(e, 1.3 + (ma.monture.radius if ma.monture else 0.0))
	return e
## Places en eventail derriere le maitre : les petites pres de lui, les grandes plus loin, sans chevauchement ; l'avant reste libre.
func _ranger(e: Dictionary, base: float) -> void:
	var l := []; var pris := []; e.places = {}
	for a in m.allies: if a.fiche.maitre == f.maitre and a.fiche.ordre == "suivre" and a.fiche.terre <= 0.0 and a.fiche.cav == 0: l.append(a)
	l.sort_custom(func(x: CreatureBrain, y: CreatureBrain) -> bool: return x.c.radius < y.c.radius if absf(x.c.radius - y.c.radius) > .05 else x.fiche.cid < y.fiche.cid)
	for a: CreatureBrain in l:
		var enc: float = a.c.radius * 1.1 + .3; var r := base + enc * 1.6; var q := Vector3.ZERO; var ok := false
		while not ok and r < 40.0:
			for i in 9:
				var g: float = PI + ([0.0, .45, -.45, .9, -.9, 1.35, -1.35, 1.8, -1.8][i] + (.22 if pris.size() % 2 else -.22)); q = Vector3(-sin(g), 0, -cos(g)) * r; ok = true
				for o: Array in pris: if q.distance_to(o[0]) < enc + o[1]: ok = false; break
				if ok: break
			r += .7
		pris.append([q, enc]); e.places[a.fiche.cid] = q
## Sa place dans le monde ; refaite quand le maitre a bouge. Jamais dans l'eau si elle ne nage pas, derriere un mur ou devant une porte.
func place(e: Dictionary, ma: CreaturePrey) -> Vector3:
	var o: Vector3 = (e.places.get(f.cid, Vector3(0, 0, 2.5 + c.radius)) as Vector3).rotated(Vector3.UP, e.cap); var p: Vector3 = e.ancre + o; p.y = m.h(p.x, p.z)
	if sorte != "": return p
	if _place != Vector3.INF and _ancre.distance_to(p) < 1.0 and m.clock < _tp: return _place
	_ancre = p; _tp = m.clock + 2.0; _place = p; var dedans := ma.sheltered
	if (dedans and trop_grande()) or (m.clock < impasse and m.wall(c.pos, ma.pos)): _place = _dehors(e); return _place
	if _sur(p, ma): return p
	var r := o.length()
	for i in 7: # la meme place, autrement tournee ou plus pres
		var g: float = [.7, -.7, 1.4, -1.4, 0.0, .9, -.9][i]; var q: Vector3 = e.ancre + o.rotated(Vector3.UP, g) * (1.0 if i < 4 else clampf((1.4 + c.radius) / r, .3, 1.0)); q.y = m.h(q.x, q.z)
		if _sur(q, ma): _place = q; return q
	var pi: Array = e.piste # a defaut, sur ses pas
	for i in range(pi.size() - 1, -1, -1): if ma.pos.distance_to(pi[i]) > r + 1.0: _place = pi[i]; break
	return _place
func _dehors(e: Dictionary) -> Vector3: ## a l'ecart de l'entree par laquelle il est passe
	var d: Vector3 = e.dehors; var o := CreatureBrain.flat(d - e.ancre).normalized(); var q := d + o * (2.0 + c.radius) + Vector3(-o.z, 0, o.x) * (1.0 + c.radius) * (1.0 if int(f.cid) % 2 else -1.0); q.y = m.h(q.x, q.z); return q
func trop_grande() -> bool: return c.height > 2.6 or c.radius > 1.25 ## ne passe pas les portes
func _sur(p: Vector3, ma: CreaturePrey) -> bool:
	if p.y < -.3 and not c.def.get("swim", false): return false
	if absf(p.y - ma.ground) > 2.5: return false
	return not m.near_builds(p, 4.0) or not (m.wall(ma.pos, p) or seuil(p, 1.0 + c.radius))
func seuil(p: Vector3, r: float) -> bool: ## devant une porte ou une arche
	var s: Node3D = Game.structures
	for id: int in s.near(p, r + 1.0):
		var st: Dictionary = s.structures[id]
		if s.def(st.b).snap == "wall" and s.fab.trou(st.b).size != Vector2.ZERO and s.fab.trou(st.b).position.y < .1 and CreatureBrain.flat(st.pos - p).length() < r + .6: return true
	return false
# ------------------------------------------------------------------ monture
func pret(genre: String, delai := 0.0) -> bool: ## vrai si le coup est recharge, et relance sa recharge
	if m.clock < float(recharges.get(genre, 0.0)): return false
	recharges[genre] = m.clock + maxf(delai, float(DELAIS.get(genre, 1.0))) - .12; return true # la marge du reseau
## Coup special en selle, d'apres les aptitudes de l'espece (creatures.json).
const SPECIAUX := {"souffle": "Souffle", "pietine": "Piétinement", "queue": "Coup de queue", "charge": "Charge", "crache": "Crachat", "saisie": "Saisie", "bond": "Bond", "morsure": "Grande morsure"}
static func special_de(d: Dictionary) -> String:
	for e: Array in [["souffle", "souffle"], ["stomp", "pietine"], ["tailhit", "queue"], ["charge", "charge"], ["spit", "crache"], ["grippe", "saisie"], ["leap", "bond"]]: if d.get(e[0], false): return e[1]
	return "morsure"
func devant(dir: Vector3, demi: float, r: float) -> Array[CreaturePrey]:
	var o: Array[CreaturePrey] = []; var y := CreatureBrain.yaw_of(dir) if CreatureBrain.flat(dir).length() > .05 else c.yaw
	for p: CreaturePrey in b.victimes():
		var to := CreatureBrain.flat(p.pos - c.pos)
		if b.ecart(p) < r and absf(p.pos.y - c.pos.y) < c.height + r and (to.length() < c.radius or absf(wrapf(CreatureBrain.yaw_of(to) - y, -PI, PI)) < demi) and m.can_reach(c.pos, p.pos): o.append(p)
	return o
func cris() -> int: ## fait fuir ce qui est nettement plus petit ; renvoie le nombre de fuyardes
	var n := 0; var r := 14.0 + c.height * 2.0
	m.send_act(c, "roar" if c.def.get("roar", false) or c.height > 3.0 else "cry", c.pos, 0.0)
	for x: CreatureBrain in m.brains.duplicate():
		if x.allie or x.c.pos.distance_to(c.pos) > r or m.intouchable(x.c): continue
		if int(x.d.tier) < int(c.def.tier) and x.c.height < c.height * .85 and not x.c.alpha: x.effraye(c.pos, randf_range(5.0, 8.0)); n += 1
	return n
