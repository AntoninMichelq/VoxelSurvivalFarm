extends Node
## Tutoriel du joueur local : missions reconnues toutes seules, mission suivie, marque-page, conseils. Noeud enfant de progress.gd.
## Rien ici ne change le monde : les operations acceptees par l'hote (Net.fait) et les evenements du jeu disent ce que le joueur a accompli.
const C := preload("res://scripts/tuto/chapitres.gd")
signal change
var p: Node3D
var g: Node ## progression
var faites := {} ## mission -> true
var comptes := {} ## mission -> avancee, pour celles que progress.gd ne compte pas
var suivie := "" ## mission montree sous l'heure, "" : l'objectif
var neufs := {} ## chapitres avec du nouveau, pas encore relus
var vus := {} ## chapitres deja signales comme utiles
var dits := {} ## conseils donnes
var pastille := false ## sur le marque-page, jusqu'a l'ouverture du carnet
var _connu := false; var _neuve := false; var _pret := false
var _t := 0.0; var _lent := 0.0; var _cons_t := 6.0; var _file: Array = []
# reperes d'une image a l'autre
var _pos := Vector3.INF; var _soif := 100.0; var _eau := -1; var _vue := false; var _reperes := 0; var _piece := ""; var _rot := 0.0; var _tourne := false
var _assauts := {} ## bete -> [instant, ma place, sa place, delai] : attaque en cours contre moi
var _chasse := {}; var _sacs := {}; var _releve := 0; var _releve_t := 0.0

func _ready() -> void:
	_neuve = not Game.pending.has("player")
	Save.register("tuto", _garder, _rendre, true)
	Game.event.connect(_evenement); Game.toast.connect(_message); Net.fait.connect(_fait); Net.chat.connect(_discute)
	if Game.creatures: Game.creatures.acte.connect(_assaut)
	p.damaged.connect(_blesse); p.hit_landed.connect(_touche)
	p.respawned.connect(func(): if Game.hud and Game.hud.sac_mort is Vector3: conseil("mort"))
func _garder() -> Dictionary:
	return {"faites": faites.keys(), "comptes": comptes.duplicate(), "suivie": suivie, "neufs": neufs.keys(), "vus": vus.keys(), "dits": dits.keys(), "pastille": pastille}
func _rendre(v: Variant) -> void:
	if not v is Dictionary: return
	_connu = true
	for e in [["faites", faites], ["neufs", neufs], ["vus", vus], ["dits", dits]]:
		e[1].clear()
		for k in v.get(e[0], []): e[1][k] = true
	comptes = v.get("comptes", {}).duplicate(); pastille = v.get("pastille", false); suivie = v.get("suivie", "")
	if C.mission(suivie).is_empty() or faites.has(suivie): suivie = ""

# ------------------------------------------------------------------ avancee
func quantite(id: String) -> int: return int(C.mission(id)[4])
func avancee(id: String) -> int:
	return quantite(id) if faites.has(id) else mini(quantite(id), _valeur(id))
## Ce que la partie sait deja compter ; le reste est dans `comptes`.
func _valeur(id: String) -> int:
	match id:
		"nager": return int(g.stats.nage)
		"pecher": return int(g.stats.poissons)
		"griller": return _compte("eat:poisson_cuit")
		"bandage": return _compte("eat:bandage")
		"sifflet": return _compte("craft:sifflet")
		"epouvantail": return _compte("place:epouvantail")
		"forge": return _compte("place:enclume")
		"cuivre": return ["hache", "pioche", "houe", "lance", "epee"].reduce(func(n, o): return n + _compte("craft:%s_cuivre" % o), 0)
		"niveau": return g.level
		"savoirs": return g.skills.values().reduce(func(n, r): return n + int(r), 0)
		"vetement": return p.inv.EQUIP.filter(func(e): return p.inv.equip[e] != null).size()
	return int(comptes.get(id, 0))
func _compte(k: String) -> int: return int(g.counts.get(k, 0))
func fini(c: String) -> int: return C.L[c].m.filter(func(m): return faites.has(m[0])).size()
func total() -> int: return C.L.values().reduce(func(n, c): return n + c.m.size(), 0)
## Un geste vient d'etre fait. n : combien de fois, ou combien de metres et de secondes.
func geste(id: String, n := 1.0) -> void:
	if faites.has(id) or not _pret or p.dead: return
	comptes[id] = float(comptes.get(id, 0)) + n
	if comptes[id] >= quantite(id): _reussie(id)
func _reussie(id: String) -> void:
	if faites.has(id) or C.mission(id).is_empty(): return
	var m := C.mission(id); var c := C.chapitre(id); faites[id] = true; comptes.erase(id); neufs[c] = true; pastille = true
	Game.toast.emit("Mission réussie : %s" % C.dit(m[1]), "bien"); Sfx.play("objectif", -4.0)
	var reste: Array = C.L[c].m.filter(func(e): return not faites.has(e[0]))
	if suivie == id: suivie = reste[0][0] if reste else ""
	if reste.is_empty():
		g.gold += C.PIECES; g.stats.or_gagne += C.PIECES
		Game.toast.emit("Chapitre terminé : %s. +%d pièces" % [C.L[c].n, C.PIECES], "bien")
		if c == "pas": conseiller("Tes objectifs prennent la suite. Le reste du tutoriel est là quand tu veux : %s." % Settings.key_name("carnet"))
	g.gain(int(m[5])); change.emit(); p.quest_changed.emit()
func suivre(id: String) -> void: ## "" : revenir aux objectifs
	suivie = id if not faites.has(id) else ""; change.emit(); p.quest_changed.emit()
func ouvert(c: String) -> void: ## le joueur lit ce chapitre
	pastille = false; vus[c] = true
	if neufs.erase(c): change.emit()
## Ce qui s'affiche sous l'heure : la mission suivie, sinon l'objectif en cours. Une seule ligne, jamais les deux.
func affiche() -> Dictionary:
	if suivie != "": return {"id": suivie, "txt": C.dit(C.mission(suivie)[1]), "n": quantite(suivie), "v": avancee(suivie), "mission": true}
	var q: Dictionary = p.quest()
	return {"id": str(p.quests_done), "txt": q.txt, "n": int(q.n), "v": p.quest_progress(), "mission": false} if q else {}

# ------------------------------------------------------------------ debut de partie
func _demarre() -> void:
	_pret = true; _reperes = Game.hud.reperes.size(); _vue = p.third; _eau = _gourdes(); _soif = p.thirst; _pos = p.global_position
	if _connu: return
	_connu = true
	if _neuve: suivie = "courir"; vus["pas"] = true; change.emit(); p.quest_changed.emit(); return
	_reconnait()
	if g.stats.temps > 900.0: for k in C.CONSEILS: dits[k] = true # il connait deja le jeu
	neufs["pas"] = true; pastille = true; change.emit()
	conseiller("Nouveau : un tutoriel avec des missions (%s).%s" % [Settings.key_name("carnet"), " %d sont déjà réussies." % faites.size() if faites.size() > 1 else ""])
## Partie d'une version d'avant : ce qui a manifestement ete fait est coche, sans message ni recompense.
func _reconnait() -> void:
	var D: Array = Game.dressage.miennes() if Game.dressage else []; var lit := false
	for s in Game.structures.structures.values(): if s.data.get("a", {}).has(Net.players[Net.me()].nom): lit = true
	var sur := {"courir": g.stats.distance > 300.0, "sac": g.stats.fabriques > 0, "torche": g.stats.temps > 1800.0, "cueillir": _compte("collect:fibre") + _compte("collect:baies") > 3, "repere": _reperes > 0, "lit": lit,
		"nourrir": _compte("tame:") > 0, "selle": D.any(func(f): return f.get("selle", "") != "")}
	for c in C.L.values(): for m in c.m: if sur.get(m[0], false) or _valeur(m[0]) >= int(m[4]): faites[m[0]] = true
	for c in C.L: if fini(c) == C.L[c].m.size(): vus[c] = true

# ------------------------------------------------------------------ boucle
func _process(dt: float) -> void:
	if not Game.running or Game.hud == null or not Game.hud._pret: return
	if not _pret: _demarre()
	_t += dt; _lent -= dt
	_conseils(dt)
	if p.dead: _pos = p.global_position; _assauts.clear(); return
	_mouvement(dt); _mains(); _esquives(); _secours(dt)
	if _lent <= 0: _lent = .4; _regarde(); _utile()
func _mouvement(dt: float) -> void:
	var d := Vector2(p.global_position.x - _pos.x, p.global_position.z - _pos.z).length(); _pos = p.global_position
	if d < 1.5 and p.mount == 0:
		if p.running and not p.swimming: geste("courir", d)
		if p.crouching and p.on_ground: geste("accroupi", d)
	if p.submerged and p.mount == 0: geste("plonger", dt)
	if p.third != _vue: _vue = p.third; geste("vue")
	if p.held_id() == "torche" and p.slot >= 0 and not Game.ui_open: geste("torche")
func _gourdes() -> int:
	return p.inv.slots.reduce(func(n, s): return n + (int(s.get("data", {}).get("eau", 0)) if s != null and s.id == "gourde" else 0), 0)
func _mains() -> void:
	var eau: bool = p.target_info.get("kind", "") == "eau" and p.target_info.get("fresh", false)
	if eau and p.thirst > _soif + 5.0: geste("boire")
	_soif = p.thirst
	# piece tournee avant d'etre posee : l'angle change alors que la piece reste la meme
	var ch: Node = p.actions.site(); var b: String = "" if ch == null else ch.piece if ch.actif and ch.outil == "poser" else ch.objet
	if b != _piece: _piece = b; _rot = ch.rot if ch else 0.0; _tourne = false
	elif b != "" and absf(wrapf(ch.rot - _rot, -PI, PI)) > .1: _tourne = true
func _regarde() -> void: ## deux fois par seconde : le sac, la carte, les ecrans, et tout ce que la partie compte deja
	var n := _gourdes()
	if n > _eau and _eau >= 0 and p.target_info.get("kind", "") in ["eau", "structure"]: geste("boire")
	_eau = n
	var h: CanvasLayer = Game.hud
	if h.reperes.size() > _reperes: geste("repere")
	_reperes = h.reperes.size()
	if h.ouvert == "inventaire": geste("sac")
	if h.ouvert == "journal" and is_instance_valid(h.panneau) and h.panneau.get("page") == "bestiaire": geste("bestiaire")
	if Net.players.size() > 1: geste("ensemble")
	for id in ["nager", "pecher", "griller", "bandage", "sifflet", "epouvantail", "forge", "cuivre", "niveau", "savoirs", "vetement"]:
		if not faites.has(id) and _valeur(id) >= quantite(id): _reussie(id)
	for id in _chasse.keys(): # une bete qui abandonne, moi vivant
		var c = Game.creatures.list.get(id) if Game.creatures else null
		if c == null or c.dead: _chasse.erase(id)
		elif c.hunting: _chasse[id] = _t
		elif _t - _chasse[id] > 1.5: _chasse.erase(id); if not Game.creatures.allie(id): geste("semer")

# ------------------------------------------------------------------ combat
## Une bete prend son elan contre moi. Au bout du coup : pas touche, et parti de cote, c'est une esquive.
const DELAIS := {"bite": 1.3, "claw": 1.3, "headbutt": 1.3, "grab": 1.6, "tail": 1.5, "stomp": 1.8, "leap": 1.6, "dive": 2.2, "charge": 3.2}
func _assaut(c: Node3D, type: String) -> void:
	if faites.has("esquive") or not DELAIS.has(type) or p.dead or p.mount or Game.creatures.allie(c.id): return
	var v: Vector3 = p.global_position - c.pos; v.y = 0
	if v.length() > (30.0 if type in ["charge", "dive"] else 9.0 + c.radius) or c.fwd().dot(v.normalized()) < .5: return
	if not _assauts.has(c.id): _assauts[c.id] = [_t, p.global_position, c.pos, DELAIS[type]]
func _esquives() -> void:
	for id in _assauts.keys():
		var a: Array = _assauts[id]
		if _t - a[0] < a[3]: continue
		_assauts.erase(id); var axe: Vector3 = a[1] - a[2]; axe.y = 0; var d: Vector3 = p.global_position - a[1]; d.y = 0
		if absf(d.dot(axe.normalized().cross(Vector3.UP))) > 1.0: geste("esquive")
func _blesse(_d: float, de: Vector3) -> void:
	if de == Vector3.INF: return
	_assauts.clear(); var v := de - p.global_position; v.y = 0
	if p.actions.guarding and v.normalized().dot(-Basis(Vector3.UP, p.yaw).z) > .35: geste("garde")
func _touche(_d: float, _c: bool, _q: Vector3) -> void: if p.actions.tool() == "bow": geste("arc")
func _secours(dt: float) -> void: ## relever un ami : la touche tenue, puis il se releve
	var a: Node = p.actions
	if a._hold > 2.0: _releve = a.tgt.get("peer", 0); _releve_t = 4.0
	_releve_t -= dt
	if _releve == 0: return
	var m: Dictionary = Game.players_root.avatars
	if _releve_t <= 0 or not m.has(_releve): _releve = 0
	elif not m[_releve].dead: _releve = 0; geste("relever")

# ------------------------------------------------------------------ ce que dit le jeu
func _evenement(n: String, d: Dictionary) -> void:
	match n:
		"place": if _tourne and _piece != "": geste("tourner"); _tourne = false; _rot = p.actions.site().rot
		"set_spawn": geste("lit")
		"slept":
			geste("dormir"); if Net.players.size() > 1: geste("nuit")
		"buy": geste("acheter")
		"order": geste("commande")
		"refill": geste("boire")
		"raft": if d.get("on", false): geste("radeau")
		"alerted": _chasse[d.get("id", 0)] = _t; conseil("vu"); _signale("combat")
func _fait(n: String, d: Dictionary) -> void: ## operation acceptee par l'hote
	if d.get("by", 0) != Net.me():
		if n == "bag_take" and _sacs.has(d.id): _sacs.erase(d.id); geste("donner")
		return
	match n:
		"harvest": if d.get("tool", "") == "main" and Game.world: geste("cueillir")
		"bag_add": if not p.dead: _sacs[d.id] = true
		"bag_take": _sacs.erase(d.id)
		"fuel": geste("feu")
		"water": geste("arroser")
		"weed": geste("desherber")
		"fertilize": geste("compost")
		"door": geste("porte")
		"store": geste("coffre")
		"repare": geste("reparer")
		"ameliore": geste("ameliorer")
		"remove": geste("demolir")
		"nourrit": geste("nourrir")
		"ordonne": geste("rappel" if d.o in ["suivre", "rester"] else "ordre")
		"selle_": if d.item != "": geste("selle")
		"soigne": geste("soigner")
func _discute(de: String, _x: String) -> void: if Net.players.size() > 1 and de == Net.players.get(Net.me(), {}).get("nom", ""): geste("message")
func _message(t: String, _k: String) -> void: ## deux moments que seul un message annonce
	if t.ends_with("l'outil s'est brisé"): conseil("outil")
	elif t.begins_with("Sac plein"): conseil("plein")

# ------------------------------------------------------------------ chapitres utiles et conseils
func _signale(c: String) -> void: ## la pastille : ce chapitre sert maintenant
	if vus.has(c) or not _pret: return
	vus[c] = true
	if fini(c) < C.L[c].m.size(): neufs[c] = true; pastille = true; change.emit()
func _utile() -> void:
	if p.hunger < 70 or p.thirst < 70 or Game.time > 17.0: _signale("survivre")
	if _compte("craft:houe_pierre") > 0: _signale("ferme")
	if _compte("place:") > 0: _signale("construire")
	if p.swimming or p.held_id() == "canne": _signale("eau")
	if g.level >= 2: _signale("progres")
	if g.level >= 3: _signale("betes")
	if Net.players.size() > 1: _signale("amis")
	if p.hunger < 45: conseil("faim")
	if p.thirst < 45: conseil("soif")
	if Game.time > 18.5 and Game.time < 21.0 and not p.sheltered: conseil("nuit")
	if p.exposure < -.5: conseil("froid")
	elif p.exposure > .5: conseil("chaud")
func conseil(k: String) -> void:
	if dits.has(k) or not _pret or not Settings.v.get("conseils", true): return
	dits[k] = true; conseiller(C.dit(C.CONSEILS[k]))
func conseiller(t: String) -> void: _file.append(t)
func _conseils(dt: float) -> void: ## un a la fois, jamais par-dessus un ecran
	_cons_t -= dt
	if _file.is_empty() or _cons_t > 0 or Game.ui_open or p.dead: return
	_cons_t = 12.0; var v: Control = Game.hud.vue; v._vie_ligne(v._ligne(_file.pop_front(), "bulle"), 9.0)
