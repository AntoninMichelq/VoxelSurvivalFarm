extends RefCounted
## Compagnons et apprivoisement : phrases, comptes et demandes communs aux ecrans, au bestiaire et a l'affichage en jeu.
const W := preload("res://scripts/ui/w.gd")
const So := preload("res://scripts/ui/sobre.gd")
const Competences := preload("res://scripts/ui/competences.gd")
const PICTOS := {"suivre": "ordre_suivre", "rester": "ordre_rester", "garder": "ordre_garder", "attaquer": "ordre_attaquer", "libre": "ordre_libre"}
const ACTIFS := ["suivre", "garder"] ## ordres qui comptent dans la troupe
const MAIN := 9.0 ## soigner, seller, monter
const VISE := 70.0 ## portee de la cible designee
static var _tex := {}
static func D() -> Node3D: return Game.dressage
static func def(k: String) -> Dictionary: return Data.creatures[k]
static func espece(f: Dictionary) -> String: return def(f.kind).n + (" alpha" if f.alpha else "")
static func portrait(k: String) -> Texture2D: ## gardee : le dessin direct ne retient pas la texture
	if not _tex.has(k):
		var p := "res://icons/creatures/%s.png" % k
		_tex[k] = load(p) if ResourceLoader.exists(p) else null
	return _tex[k]
static func miennes() -> Array: ## la troupe d'abord, puis par niveau
	if D() == null: return []
	var l: Array = D().miennes()
	l.sort_custom(func(a, b):
		var x: bool = a.ordre in ACTIFS
		if x != (b.ordre in ACTIFS): return x
		return a.niv > b.niv if a.niv != b.niv else a.cid < b.cid)
	return l
static func presente(f: Dictionary) -> bool: return f.id != 0 and Game.creatures.list.has(f.id)
static func pos(f: Dictionary) -> Vector3: return D().lieu(f)
static func distance(f: Dictionary) -> float: return Game.player.global_position.distance_to(pos(f))
static func portee(f: Dictionary) -> bool: return presente(f) and distance(f) < MAIN
static func ou(f: Dictionary) -> String:
	if Game.player.mount == f.cid: return "en selle"
	return "%d m" % roundi(distance(f)) if presente(f) and distance(f) < 200.0 else "loin"
static func etat(f: Dictionary) -> String:
	if f.terre > 0.0: return "À terre, encore %s" % W.duree(f.terre)
	if f.cav == Net.me() and f.cav: return "Tu la montes"
	if f.cav: return "Montée par %s" % D().nom_de(f.cav)
	if f.get("cible", 0) and Game.creatures.list.has(f.cible): return "Attaque"
	return {"suivre": "Te suit", "rester": "Attend sur place", "garder": "Monte la garde", "libre": "En liberté"}.get(f.ordre, "")
static func vie(f: Dictionary) -> float: return clampf(f.hp / maxf(1.0, D().max_hp(f)), 0.0, 1.0)
static func danger(k: String) -> int: return int(def(k).tier)
static func rang(k: String) -> int: return maxi(0, danger(k) - 1) ## rang de Dompteur requis
static func xp_max(f: Dictionary) -> float: return float(D().besoin(f)) ## experience du niveau en cours
static func vitesse(f: Dictionary) -> float: return float(def(f.kind).spd) * (1.0 + (D().bonus(f, "ride") if def(f.kind).has("monte") else 0.0))
static func monture(k: String) -> String: ## "" si elle ne se monte pas
	return {"terre": "Terrestre", "mer": "Marine", "air": "Volante"}.get(def(k).get("monte", ""), "")
static func talent(k: String) -> String:
	var t: Array = def(k).get("talent", [])
	return "" if t.is_empty() else Competences._effet(t[0], t[1])
## Tableau « apprivoiser » d'une espece : [nom, valeur, manque]
static func tableau(k: String) -> Array:
	var r := rang(k)
	var l := [["Danger", "%d sur 5" % danger(k), false], ["Dompteur", "Rang %d" % r if r else "Pas besoin", r > int(Game.player.fx("tame"))], ["Bouchées", "%d environ" % ceili(float(def(k).conf) / (1.0 + Game.player.fx("trust"))), false]]
	if monture(k) != "":
		l.append(["Monture", monture(k), false])
		l.append(["Selle", Data.item_name(def(k).selle), false])
	else:
		l.append(["Pour toi", talent(k), false])
	return l + [["Apprivoisés", str(int(Game.player.progress.counts.get("tame:" + k, 0))), false]]
static func regime(k: String) -> String: ## d'apres ce qu'elle mange
	var a: Array = def(k).aime; var vert: bool = "ration_verte" in a
	return "Omnivore" if vert and ("ration_viande" in a or "ration_poisson" in a) else "Herbivore" if vert else "Carnivore"
static func douce(k: String) -> bool: return def(k).get("passive", false) or int(def(k).dmg) == 0
static func approche(k: String) -> String:
	if douce(k): return "Approche lentement ou accroupi, sa nourriture en main."
	return "Endors-la aux flèches soporifiques" + (", ou retiens-la avec une bola ou un piège." if float(def(k).h) < 2.2 and not def(k).k in ["swim", "fish"] else ".")
static func aliments(k: String) -> Array: ## le prefere d'abord
	return [def(k).prefere] + def(k).aime.filter(func(i): return i != def(k).prefere)
static func compte(i: String) -> int: return Game.player.inv.count(i)
## Ce qu'apporte un aliment ou un soin : « +36 de faim, +12 % de vie »
static func apport(f: Dictionary, i: String) -> String:
	var g: int = D().gout(f.kind, i); var s: float = D().SOINS.get(i, 0.0); var l := []
	if g: l.append("+%d de faim" % (18 * g))
	l.append("toute sa vie" if s >= 1.0 else "+%d %% de vie" % roundi(100.0 * (s if s > 0.0 else .06 * g)))
	return ", ".join(l)

# ------------------------------------------------------------------ demandes : "" si c'est parti, sinon pourquoi pas
static func ordonner(l: Array, o: String, cible := 0) -> String:
	if l.is_empty(): return "Aucun compagnon ne t'entend"
	if o == "attaquer" and cible == 0: return "Vise la bête à attaquer"
	if l.all(func(f): return f.terre > 0.0): return "Relève-la d'abord : un bandage ou un repas" if l.size() == 1 else "Ils sont à terre"
	if l.size() == 1 and distance(l[0]) > D().SIFFLE + 10.0 and (l[0].id or l[0].ordre != "suivre"): return "%s est trop loin pour t'entendre" % l[0].nom
	if l.size() == 1 and not compte("sifflet") and distance(l[0]) > MAIN: return "Trop loin pour t'entendre : il te faut un sifflet"
	var place: int = D().max_actifs() - D().actifs(D().nom_de(Net.me()))
	if o in ACTIFS and place <= 0 and l.all(func(f): return not f.ordre in ACTIFS): return "Ta troupe est complète : %d compagnons. La compétence Meute l'agrandit" % D().max_actifs()
	D().ordonner(l.map(func(f): return f.cid), o, cible)
	return ""
static func pourquoi_pas_nourrir(f: Dictionary) -> String:
	if not portee(f): return "Trop loin pour la nourrir"
	if f.terre <= 0.0 and f.faim > 97.0 and vie(f) >= 1.0: return "Elle n'a besoin de rien"
	return ""
static func nourrir(f: Dictionary, i: String) -> String:
	if compte(i) == 0: return "Tu n'as pas de %s" % Data.item_name(i).to_lower()
	var r := pourquoi_pas_nourrir(f)
	if r == "": D().soigner(f.cid, i)
	return r
static func pourquoi_pas_seller(f: Dictionary) -> String:
	var s: String = def(f.kind).get("selle", "")
	if s == "": return "Trop petite pour porter une selle"
	if f.cav: return "Descends d'abord"
	if f.selle == "" and compte(s) == 0: return "Il lui faut : %s" % Data.item_name(s).to_lower()
	return "" if portee(f) else "Trop loin pour la seller"
static func seller(f: Dictionary) -> String:
	var r := pourquoi_pas_seller(f)
	if r == "": D().seller(f.cid, def(f.kind).selle if f.selle == "" else "")
	return r
static func pourquoi_pas_monter(f: Dictionary) -> String:
	var r: String = D().pourquoi_pas_monter(f)
	return r if r != "" else "" if portee(f) else "Trop loin pour monter"
static func monter(f: Dictionary) -> String:
	if Game.player.mount == f.cid: D().descendre(); return ""
	var r := pourquoi_pas_monter(f)
	if r == "": D().monter(f.cid)
	return r

# ------------------------------------------------------------------ visee, pour la roue des ordres
static func visee() -> Creature: ## creature sous le viseur, meme loin
	var r: Array = Game.player.aim_ray()
	var h: Dictionary = Game.creatures.ray(r[0], r[1], VISE)
	if h.is_empty(): return null
	for q in [Game.world.ray(r[0], r[1], h.dist, false), Game.structures.ray(r[0], r[1], h.dist) if Game.structures else {}]:
		if not q.is_empty() and float(q.get("dist", r[0].distance_to(q.get("pos", h.pos)))) < h.dist - .3: return null
	return Game.creatures.list.get(h.id)
## Sur la carte : [point, texte, à terre, décalage du nom, qui évite ma flèche]. Celles qui se touchent n'ont qu'une marque : « Croc et 2 autres ».
static func sur_carte(px: Callable) -> Array:
	var l := []
	for f in miennes():
		if f.cid == Game.player.mount: continue
		var p: Vector2 = px.call(Vector2(pos(f).x, pos(f).z)); var i := l.find_custom(func(e): return absf(e[0].y - p.y) < 46.0 and absf(e[0].x - p.x) < 150.0)
		if i < 0: l.append([p, f.nom, f.terre > 0.0, 0])
		else: l[i][3] += 1; l[i][2] = l[i][2] or f.terre > 0.0
	var m: Vector2 = px.call(Vector2(Game.player.global_position.x, Game.player.global_position.z))
	return l.map(func(e): return [e[0], So.court(e[1], 17, 170, 600) + (" et %d autre%s" % [e[3], "s" if e[3] > 1 else ""] if e[3] else ""), e[2], maxf(0.0, m.y - e[0].y) if absf(m.y - e[0].y) < 46.0 and absf(m.x - e[0].x) < 130.0 else 0.0])
static func proches(d := 60.0) -> Array: ## la plus proche d'abord : elle passe avant les autres quand la troupe est complete
	var l := miennes().filter(func(f): return presente(f) and distance(f) < d)
	l.sort_custom(func(a, b): return distance(a) < distance(b))
	return l
