extends Node3D
## Mode construction : piece choisie, fantome, outils (marteau, peinture, deplacement, plans) et operations verifiees par l'hote.
## Les materiaux quittent le sac AVANT l'envoi (jamais de dedoublement) ; l'hote complete avec les coffres proches et rend ce qui n'a pas servi.
signal change()
const PORTEE_COFFRES := 15.0; const PORTEE_POSTE := 40.0; const PORTEE_VISEE := 7.5; const DELAI_ANNULER := 60.0; const RABAIS_REPARER := 0.6
const OUTILS: Array[String] = ["poser", "marteau", "peindre", "deplacer", "plan"]
const TEINTES: Array = [["Naturel", Color(1, 1, 1)], ["Chaux", Color(.88, .85, .78)], ["Ocre", Color(.80, .56, .24)], ["Terre cuite", Color(.70, .33, .20)], ["Rouge", Color(.60, .13, .11)], ["Vert sauge", Color(.46, .55, .38)], ["Vert sapin", Color(.13, .30, .20)], ["Bleu ciel", Color(.42, .62, .76)], ["Bleu nuit", Color(.12, .19, .36)], ["Lavande", Color(.56, .47, .68)], ["Gris ardoise", Color(.30, .33, .37)], ["Noir charbon", Color(.10, .10, .11)]]
const BLEU := Color(.30, .66, 1.0, .55); const ORANGE := Color(1.0, .58, .12, .60); const ROUGE := Color(1.0, .20, .16, .55)
var s: Node3D
var actif := false
var piece := ""
var outil := "poser"
var cible := 0
var apercu := {"ok": false, "why": "", "solidite": 0.0}
var teinte := 0
var aimant := true
var rot := 0.0
var bib: RefCounted ## plans.gd
var plan := {} ## plan choisi
var porte := 0 ## piece en cours de deplacement
var objet := "" ## ancienne piece tenue en main (0.1.0) : elle se pose sans materiaux
var _teinte_pose := 0; var _piles := [] ## poses annulables : {ids, t} ou {id, retour, t}
var _fant: Node3D; var _fant_z := AABB(); var _mat: ShaderMaterial; var _snap := {}; var _t := 0.0; var _cd := 0.0; var _demo := 0.0; var _dernier := {}; var _pose_prec := ""
var _surb := 0; var _mat_surb: ShaderMaterial
var _tot := {}; var _tot_t := 0; var _postes := []; var _postes_t := 0; var _sale := false; var _muet := 0.0
var _recents := {} ## hote : joueur -> poses annulables

const FANTOME := "shader_type spatial;render_mode unshaded,depth_prepass_alpha,shadows_disabled;uniform vec4 col:source_color=vec4(.3,.66,1.,.55);uniform float dedans=0.;void fragment(){float l=dot(COLOR.rgb,vec3(.3,.59,.11));float f=pow(1.-abs(dot(normalize(NORMAL),normalize(VIEW))),2.);ALBEDO=col.rgb*(.42+min(l,.5)*1.5+f*.35);ALPHA=min(col.a+f*.25,1.)*mix(1.,.18,dedans)*smoothstep(.2,1.,length(VERTEX));}" ## dedans : la camera est dans le fantome, il s'efface pour ne pas teinter tout l'ecran
const SURBRILLANCE := "shader_type spatial;render_mode unshaded,blend_mix,shadows_disabled,depth_draw_never;uniform vec4 col:source_color=vec4(1.);void fragment(){float f=pow(1.-abs(dot(normalize(NORMAL),normalize(VIEW))),1.5);ALBEDO=col.rgb;ALPHA=col.a*(.16+.5*f+.05*sin(TIME*4.));}"

func _ready() -> void:
	bib = preload("plans.gd").new(s)
	_mat = ShaderMaterial.new(); _mat.shader = Shader.new(); _mat.shader.code = FANTOME
	_mat_surb = ShaderMaterial.new(); _mat_surb.shader = Shader.new(); _mat_surb.shader.code = SURBRILLANCE
	_fant = Node3D.new(); _fant.name = "Fantome"; _fant.visible = false; add_child(_fant)
	for o in ["ameliore", "repare", "deplace_b", "peint", "annule", "plan", "ecrit", "prend"]:
		Net.register_op(o, Callable(self, "_chk_" + o), Callable(self, "_app_" + o))
	s.chest_changed.connect(func(_i): _tot_t = 0; _sale = true)
	s.built.connect(func(_i): _postes_t = 0; _tot_t = 0; _apres_changement())
	s.removed.connect(_parti)
func _parti(i: int) -> void:
	_postes_t = 0; _tot_t = 0
	if i == porte: porte = 0; s.grille.ignorer(0); _montre()
	_apres_changement()
func _apres_changement() -> void:
	_t = 0.0; _sale = true
	if porte: s.grille.ignorer.call_deferred(porte)
func _process(_dt: float) -> void: if _sale: _sale = false; change.emit()

# ------------------------------------------------------------------ choix de la piece et de l'outil
func choisir(b: String) -> void:
	if not Data.builds.has(b): return
	var avant := piece; _lache(); actif = true; outil = "poser"; piece = b; _teinte_pose = 0; plan = {}
	if avant == "" or not _meme_famille(avant, b): _oriente(b)
	_montre(); change.emit()
func choisir_outil(nom: String) -> void:
	if not nom in OUTILS: return
	_lache(); actif = true; outil = nom
	if nom == "poser" and piece == "": piece = "sol_bois"; _oriente(piece)
	if nom == "plan" and plan.is_empty(): var l := plans(); if l: plan = bib.lire(l[0].id)
	_montre(); change.emit()
func quitter() -> void:
	if not actif and objet == "": return
	_lache(); actif = false; objet = ""; plan = {}; _surligne(0); cible = 0; _fant.visible = false; change.emit()
func _lache() -> void: porte = 0; objet = ""; s.grille.ignorer(0); _dernier = {}; _pose_prec = ""
func _meme_famille(a: String, b: String) -> bool: return (s.grille.couche(a) >= 0) == (s.grille.couche(b) >= 0)
func _oriente(b: String) -> void: ## l'avant de la piece fait face au joueur, par crans de 15 degres
	if Game.player: rot = wrapf(snappedf(Game.player.yaw, PI / 12) + (0.0 if s.grille.couche(b) >= 0 else PI), 0, TAU)
func copier(id: int) -> void:
	if not s.structures.has(id) or s.structures[id].b == "butin": return
	var st: Dictionary = s.structures[id]; choisir(st.b); rot = st.rot; _teinte_pose = st.data.get("t", 0); change.emit()
## Un cran : quart de tour pour la charpente, 15 degres pour le reste, retournement pour un mur deja aimante.
func tourner(pas: int) -> void:
	var b := _courante()
	var u := PI / 12
	if outil == "plan" and actif: u = PI / 12 if aimant else PI / 24
	elif b != "":
		var k: int = s.grille.couche(b)
		if k == 1 and _snap.get("g", 0) > 0 or Data.builds[b].get("chaine", false) and _snap.get("ok", false): u = PI
		elif k >= 0 or Data.builds[b].snap == "echelle": u = PI / 2
	rot = wrapf(rot + u * pas, 0, TAU); _t = 0; Sfx.play("clic", -10)
func annuler() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	while _piles and now - _piles[-1].t > DELAI_ANNULER: _piles.clear()
	if _piles.is_empty(): _dire("Rien à annuler"); return
	Net.op("annule", {}) # l'hote renvoie ce qui reste a annuler

# ------------------------------------------------------------------ materiaux
static func _entiers(c: Dictionary) -> Dictionary:
	var o := {}
	for k in c: o[k] = int(c[k])
	return o
func cout(b: String) -> Dictionary: return _entiers(Data.builds[b].get("cout", {})) if Data.builds.has(b) else {}
func coffres(p: Vector3, r := PORTEE_COFFRES) -> Array: ## coffres utilisables, du plus proche au plus loin
	var l := []
	for id in s.near(p, r): var st: Dictionary = s.structures[id]; if st.b != "butin" and st.data.has("slots") and absf(st.pos.y - p.y) < r: l.append([st.pos.distance_squared_to(p), id])
	l.sort_custom(func(a, b): return a[0] < b[0]); return l.map(func(e): return e[1])
func stock(item: String) -> int:
	if Game.player == null: return 0
	var t := Time.get_ticks_msec()
	if _tot_t == 0 or t > _tot_t:
		_tot = {}; _tot_t = t + 500
		for id in coffres(Game.player.global_position): for e in s.structures[id].data.slots: if e != null and not e.has("data") and not e.has("dur"): _tot[e.id] = _tot.get(e.id, 0) + int(e.n)
	return s.have(item) + _tot.get(item, 0)
func manque_de(c: Dictionary) -> Dictionary:
	var o := {}
	for k in c: var n := int(c[k]) - stock(k); if n > 0: o[k] = n
	return o
func manque(b: String) -> Dictionary: return manque_de(cout(b))
func texte(c: Dictionary) -> String: return ", ".join(c.keys().map(func(k): return Data.nombre(k, c[k])))
func _verse(c: Dictionary) -> Dictionary: ## retire du sac ce qui sert ; le complement viendra des coffres
	var o := {}
	for k in c: var n := mini(s.have(k), int(c[k])); if n > 0 and Game.player.inv.remove(k, n): o[k] = n
	return o
func suivant(b: String) -> String:
	var d: Dictionary = Data.builds.get(b, {})
	if not d.has("forme"): return ""
	var l: Array = ["bois", "pierre", "brique", "fer"]; var f: Dictionary = s.fab.par_forme[d.forme]
	for i in range(l.find(d.mat) + 1, 4): if f.has(l[i]): return f[l[i]]
	return ""
## Raison qui empeche de construire cette piece ("" si permis) : competence, puis poste.
func permis(b: String) -> String:
	var d: Dictionary = Data.builds.get(b, {})
	if d.is_empty(): return "Construction inconnue"
	if d.sk != "" and Game.player and Game.player.skills.get(d.sk, 0) < 1: return "Compétence requise : %s" % Data.skills[d.sk].n
	var t := Time.get_ticks_msec()
	if Game.player and t > _postes_t: _postes_t = t + 500; _postes = s.nearest_station(Game.player.global_position, PORTEE_POSTE, 40.0)
	return "" if d.st == "" or d.st in _postes else _poste(d.st)
static func _poste(st: String) -> String: return "Il faut %s à moins de 40 m" % {"etabli": "un établi", "forge": "une forge", "feu": "un feu", "fourneau": "un fourneau", "cuisine": "une cuisine"}.get(st, st)

## Caisse d'une operation, chez l'hote : ce que le joueur a verse, puis les coffres proches.
class Caisse:
	var s: Node3D; var peer: int; var sac := {}; var ids: Array; var ch := {}
	func _init(s_: Node3D, peer_: int, verse: Variant, c: Dictionary) -> void:
		s = s_; peer = peer_
		if verse is Dictionary: for k in verse: if c.has(k) and verse[k] is int and verse[k] > 0: sac[k] = mini(verse[k], 9999)
		var p: Variant = s.pos_joueur(peer); ids = s.chantier.coffres(p, 17.0) if p != null else []
	func _case(id: int, i: int) -> Variant: return ch[id][i] if ch.has(id) and ch[id].has(i) else s.structures[id].data.slots[i]
	func prend(c: Dictionary) -> bool: ## tout ou rien
		var plan := []
		for k in c:
			var n: int = int(c[k]) - sac.get(k, 0)
			for id in ids:
				if n <= 0: break
				for i in s.structures[id].data.slots.size():
					var e: Variant = _case(id, i)
					if n <= 0: break
					if e == null or e.id != k or e.has("data") or e.has("dur"): continue
					var q := mini(n, int(e.n)); n -= q; plan.append([id, i, int(e.n) - q, k])
			if n > 0: return false
		for k in c: sac[k] = maxi(0, sac.get(k, 0) - int(c[k]))
		for e in plan: ch.get_or_add(e[0], {})[e[1]] = {"id": e[3], "n": e[2]} if e[2] > 0 else null
		return true
	func ferme() -> void: ## rend le reste, vide les coffres partout
		if ch: Net.op("prend", {"ch": ch})
		for k in sac: if sac[k] > 0: s._rend(peer, {"id": k, "n": sac[k]})
		sac = {}; ch = {}
func _chk_prend(_d: Dictionary, peer: int) -> bool: return Net.is_host() and peer == Net.me()
func _app_prend(d: Dictionary) -> void:
	for id in d.ch:
		if not s.structures.has(id): continue
		for i in d.ch[id]: s.structures[id].data.slots[i] = d.ch[id][i]
		s.chest_changed.emit(id)
## Verification commune chez l'hote : competence annoncee, poste, materiaux. Rembourse en cas de refus.
func paie(d: Dictionary, peer: int, c: Dictionary, types: Array) -> bool:
	var k := Caisse.new(s, peer, d.get("pay"), c); d.erase("pay"); var why := _refus(d, peer, types)
	if why == "" and not k.prend(c): why = "Il manque des matériaux"
	k.ferme()
	if why != "": s.dire(peer, why, "mal")
	return why == ""
func rembourse(d: Dictionary, peer: int) -> void:
	var v: Variant = d.get("pay"); d.erase("pay")
	if v is Dictionary: for k in v: if Data.items.has(k) and v[k] is int and v[k] > 0: s._rend(peer, {"id": k, "n": v[k]})
func _refus(d: Dictionary, peer: int, types: Array) -> String:
	var p: Variant = s.pos_joueur(peer); var su: Array = d.get("sks", []); d.erase("sks"); var st: Array = []
	if p == null: return "Emplacement impossible"
	for b in types:
		var e: Dictionary = Data.builds[b]
		if e.sk != "" and not (Game.player.skills.get(e.sk, 0) > 0 if peer == Net.me() and Game.player else e.sk in su): return "Compétence requise : %s" % Data.skills[e.sk].n
		if e.st != "":
			if st.is_empty(): st = s.nearest_station(p, PORTEE_POSTE + 3.0, 40.0)
			if not e.st in st: return _poste(e.st)
	return ""
func _savoirs(types: Array) -> Array: ## competences connues parmi celles qu'il faut
	var o := {}
	for b in types: var k: String = Data.builds[b].sk; if k != "" and Game.player.skills.get(k, 0) > 0: o[k] = true
	return o.keys()
func _peut(c: Dictionary, types: Array) -> bool: ## meme controle chez le joueur, avant d'envoyer
	for b in types: var w := permis(b); if w != "": _dire(w); return false
	var m := manque_de(c)
	if m: _dire("Il manque : %s" % texte(m)); return false
	return true

# ------------------------------------------------------------------ outils
func reparation(id: int) -> Dictionary: ## cout pour remettre a neuf
	var st: Dictionary = s.structures.get(id, {}); var o := {}
	if st.is_empty() or st.hp >= st.max - 0.5 or not Data.builds.has(st.b): return o
	var c := cout(st.b); var f: float = (1.0 - st.hp / st.max) * RABAIS_REPARER; var gros := ""
	for k in c:
		var n := roundi(c[k] * f)
		if n > 0: o[k] = n
		if gros == "" or c[k] > c[gros]: gros = k
	if o.is_empty() and gros != "": o[gros] = 1
	return o
func reparer(id: int) -> bool:
	var c := reparation(id)
	if c.is_empty(): _dire("En parfait état", "info"); return false
	var m := manque_de(c)
	if m: _dire("Pour réparer, il manque : %s" % texte(m)); return false
	Net.op("repare", {"ids": [id], "pay": _verse(c)}); return true
func reparer_autour(r := 12.0) -> int:
	if Game.player == null: return 0
	var p: Vector3 = Game.player.global_position; var l := []; var tot := {}; var ab := 0
	for id in s.near(p, minf(r, 20.0)): if reparation(id): l.append([s.structures[id].hp / s.structures[id].max, id])
	l.sort_custom(func(a, b): return a[0] < b[0]); var ids := []
	for e in l:
		var c := reparation(e[1]); var t := tot.duplicate()
		for k in c: t[k] = t.get(k, 0) + c[k]
		if ids.size() >= 200 or manque_de(t): ab += 1; continue
		tot = t; ids.append(e[1])
	if ids.is_empty(): _dire("Il manque des matériaux pour réparer" if ab else "Rien à réparer autour de toi", "mal" if ab else "info"); return 0
	Net.op("repare", {"ids": ids, "pay": _verse(tot)})
	_dire("%d pièce%s réparée%s%s" % [ids.size(), "s" if ids.size() > 1 else "", "s" if ids.size() > 1 else "", ", %d faute de matériaux" % ab if ab else ""], "bien"); return ids.size()
func _chk_repare(d: Dictionary, peer: int) -> bool:
	var p: Variant = s.pos_joueur(peer); var l: Array = d.get("ids", []) if d.get("ids") is Array else []; var ok := {}; var tot := {}
	for id in l.slice(0, 200): for k in reparation(id if id is int else 0): tot[k] = 1
	var k := Caisse.new(s, peer, d.get("pay"), tot); d.erase("pay")
	for id in l.slice(0, 200):
		if not id is int or ok.has(id) or not s.structures.has(id) or p == null or p.distance_to(s.structures[id].pos) > 22.0: continue
		var c := reparation(id)
		if c and k.prend(c): ok[id] = true
	k.ferme(); d.ids = ok.keys(); return not ok.is_empty()
func _app_repare(d: Dictionary) -> void:
	for id in d.ids: if s.structures.has(id): s.structures[id].hp = s.structures[id].max; s.fx.repare(s.structures[id])
	if d.ids and s.structures.has(d.ids[0]): s.son(s.son_mat("poser", s.structures[d.ids[0]].b), s.structures[d.ids[0]].pos)
	_sale = true

## Ameliorer : on paie la piece neuve, l'ancienne est reprise comme a la demolition.
func amelioration(id: int) -> Dictionary: ## {b, cout, rendu} ou {}
	var st: Dictionary = s.structures.get(id, {}); var b := suivant(st.get("b", ""))
	if b == "": return {}
	var c := cout(b); var r: Dictionary = s.materiaux(st)
	for k in c.keys(): var n := mini(c[k], r.get(k, 0)); c[k] -= n; r[k] = r.get(k, 0) - n; if c[k] <= 0: c.erase(k)
	for k in r.keys(): if r[k] <= 0: r.erase(k)
	return {"b": b, "cout": c, "rendu": r}
func ameliorer(id: int) -> bool:
	var a := amelioration(id)
	if a.is_empty():
		if s.structures.has(id): _dire("Cette pièce est déjà au mieux" if s.def(s.structures[id].b).has("forme") else "Cette pièce ne s'améliore pas", "info")
		return false
	if not _peut(a.cout, [a.b]): return false
	Net.op("ameliore", {"id": id, "b": a.b, "pay": _verse(a.cout), "sks": _savoirs([a.b]), "sk": s.comp("build")}); return true
func _chk_ameliore(d: Dictionary, peer: int) -> bool:
	var id: Variant = d.get("id"); var a := amelioration(id if id is int else 0)
	if a.is_empty() or a.b != d.get("b") or not s.a_portee(peer, s.structures[id].pos, 13.0): rembourse(d, peer); return false
	if not paie(d, peer, a.cout, [a.b]): return false
	if a.rendu: s.give(peer, a.rendu)
	d.sk = clampf(float(d.get("sk", 0.0)), 0.0, 0.6); return true
func _app_ameliore(d: Dictionary) -> void:
	if not s.structures.has(d.id): return
	var st: Dictionary = s.structures[d.id]; st.b = d.b; st.max = s.def(d.b).hp * (1.0 + d.sk); st.hp = st.max; st.data.erase("obj")
	s.refait(d.id)
	for j in s.near(st.pos, 4.0): # les pieces accrochees suivent l'epaisseur du nouveau mur
		var m: Dictionary = s.structures[j]
		if m.data.get("sur", 0) != d.id or s.def(m.b).snap == "plafond": continue
		var r: Dictionary = s.grille._mural(m.b, m.pos, m.rot, d.id, false) if s.def(m.b).snap == "mural" else s.grille._echelle(m.b, m.pos, m.rot, d.id)
		if r.has("sur"): m.pos = r.pos; s.node(j).position = r.pos
	s.fx.pose(st); s.son(s.son_mat("poser", st.b), st.pos, 2.0, 0.9); _apres_changement()
	if s.moi(d): Game.event.emit("place", {"b": d.b, "id": d.id})

func demolir(id: int) -> bool:
	if not s.structures.has(id): return false
	s.remove(id); return true

func peindre(id: int, i: int) -> bool:
	if not s.structures.has(id) or i < 0 or i >= TEINTES.size() or s.structures[id].data.get("t", 0) == i: return false
	Net.op("peint", {"id": id, "i": i}); return true
func _chk_peint(d: Dictionary, peer: int) -> bool:
	var st: Dictionary = s.structures.get(d.get("id", 0), {})
	return not st.is_empty() and st.b != "butin" and d.get("i") is int and d.i >= 0 and d.i < TEINTES.size() and s.a_portee(peer, st.pos, 13.0)
func _app_peint(d: Dictionary) -> void:
	if not s.structures.has(d.id): return
	var st: Dictionary = s.structures[d.id]; st.data.t = d.i; s.fab.peint(s.node(d.id), st); s.son("planter", st.pos, -4.0, 1.4)
	if d.i: s.fx._eclats(st.pos + Vector3.UP * minf(1.4, s.def(st.b).size[1] * .6), TEINTES[d.i][1], 8)
	_sale = true

func deplacer(id: int) -> bool: ## prend la piece ; le clic suivant la repose
	if not s.structures.has(id): return false
	var why := _immobile(id)
	if why != "": _dire(why); return false
	if not actif or outil != "deplacer": choisir_outil("deplacer")
	porte = id; rot = s.structures[id].rot; s.grille.ignorer(id); _montre(); Sfx.play("glisser"); change.emit(); return true
func _immobile(id: int) -> String:
	var st: Dictionary = s.structures[id]
	if st.b == "butin": return "Ça ne se déplace pas"
	if st.data.has("crew"): return "Le radeau se déplace en ramant"
	return "" if s._chute([id]).is_empty() else "D'autres pièces tiennent dessus"
func _chk_deplace_b(d: Dictionary, peer: int) -> bool:
	var id: Variant = d.get("id")
	if not id is int or not s.structures.has(id) or not d.get("pos") is Vector3 or not s.a_portee(peer, s.structures[id].pos, 30.0) or not s.a_portee(peer, d.pos, 13.0): return false
	var why := _immobile(id); var st: Dictionary = s.structures[id]
	if why == "":
		var avant: int = s.grille.ignore
		s.grille.ignorer(id); var r: Dictionary = s.grille.verifie(st.b, d); s.grille.ignorer(avant); why = r.why
		if r.ok: s.fixe(d, r, st.b)
	if why != "": s.dire(peer, why, "mal"); return false
	if not d.get("retour", false): _note(peer, {"id": id, "retour": {"id": id, "pos": st.pos, "rot": st.rot, "g": st.g, "c": st.c, "sur": st.data.get("sur", 0), "retour": true}})
	return true
func _app_deplace_b(d: Dictionary) -> void:
	if not s.structures.has(d.id): return
	s.replace(d); _apres_changement()
	if porte == d.id: porte = 0; s.grille.ignorer(0); _montre()

# ------------------------------------------------------------------ pose et annulation
func _note(peer: int, e: Dictionary) -> void: ## hote : ce que chacun peut annuler
	e.t = Time.get_ticks_msec() / 1000.0; var l: Array = _recents.get_or_add(peer, []); l.append(e)
	if l.size() > 40: l.pop_front()
	_envoie_pile(peer)
func _envoie_pile(peer: int) -> void:
	var l: Array = _recents.get(peer, []); var now := Time.get_ticks_msec() / 1000.0
	if peer == Net.me(): _piles = l.duplicate()
	else: _piles_de.rpc_id(peer, l.map(func(e): return now - e.t))
@rpc("authority", "reliable") func _piles_de(ages: Array) -> void:
	var now := Time.get_ticks_msec() / 1000.0; _piles = ages.map(func(a): return {"t": now - float(a)})
func _chk_annule(d: Dictionary, peer: int) -> bool:
	var l: Array = _recents.get(peer, []); var now := Time.get_ticks_msec() / 1000.0
	_envoie_pile.call_deferred(peer)
	while l:
		var e: Dictionary = l.pop_back()
		if now - e.t > DELAI_ANNULER: l.clear(); break
		if e.has("retour"):
			if s.structures.has(e.id): _run_retour.call_deferred(e.retour, peer); return false
			continue
		var ids: Array = e.ids.filter(func(i): return s.structures.has(i))
		if ids.is_empty(): continue
		for i in ids: if s.structures[i].data.has("slots") and s.structures[i].data.slots.any(func(x): return x != null): s.dire(peer, "Retire d'abord ce qu'il y a dedans", "mal"); l.append(e); return false
		d.ids = ids; d.chute = s._chute(ids)
		var obj: Array = ids.filter(func(i): return s.structures[i].data.get("obj", false)); var r: Dictionary = s._recupere(ids.filter(func(i): return not i in obj), d.chute)
		for i in obj: r[s.structures[i].b] = r.get(s.structures[i].b, 0) + 1
		for k in r: s._rend(peer, {"id": k, "n": r[k]})
		return true
	s.dire(peer, "Rien à annuler", "mal"); return false
func _run_retour(r: Dictionary, peer: int) -> void: if s.structures.has(r.id): Net._run("deplace_b", r, peer)
func _app_annule(d: Dictionary) -> void: s.efface(d.ids, d.chute, false)

## Pose la piece courante la ou se trouve le fantome.
func poser() -> bool:
	if not _snap.get("ok", false): _dire(_snap.get("why", "") if _snap.get("why", "") != "" else "Impossible ici"); return false
	if objet: return s.pose_objet(objet, _snap)
	if not _peut(cout(piece), [piece]): return false
	var d := {"b": piece, "pay": _verse(cout(piece)), "sks": _savoirs([piece]), "sk": s.comp("build")}
	if _teinte_pose: d.t = _teinte_pose
	for k in ["pos", "rot", "g", "c", "o", "sur"]: if _snap.has(k): d[k] = _snap[k]
	Net.op("place", d); return true

# ------------------------------------------------------------------ plans
func plans() -> Array: return bib.liste()
func choisir_plan(id: String) -> void:
	var p: Dictionary = bib.lire(id)
	if p.is_empty(): return
	_lache(); actif = true; outil = "plan"; plan = p
	if Game.player: rot = wrapf(snappedf(Game.player.yaw, PI / 12), 0, TAU)
	_montre(); change.emit()
func enregistrer_plan(id_structure: int, nom: String) -> String: ## renvoie l'id du plan, "" si refus
	var r: Dictionary = bib.capture(id_structure, nom)
	if r.has("why"): _dire(r.why); return ""
	_dire("Plan enregistré : %s" % r.n, "bien"); change.emit(); return r.id
func effacer_plan(id: String) -> void:
	bib.efface(id)
	if plan.get("id", "") == id: plan = {}; _montre()
	change.emit()
func poser_plan() -> bool:
	if plan.is_empty() or not _snap.get("ok", false): _dire(_snap.get("why", "") if _snap.get("why", "") != "" else "Impossible ici"); return false
	var ty: Array = bib.types(plan)
	if not _peut(plan.cout, ty): return false
	Net.op("plan", {"l": plan.l, "pos": _snap.pos, "rot": _snap.rot, "pay": _verse(plan.cout), "sks": _savoirs(ty), "sk": s.comp("build")}); return true
func _chk_plan(d: Dictionary, peer: int) -> bool:
	if not d.get("pos") is Vector3 or not d.pos.is_finite() or not is_finite(float(d.get("rot", 0.0))) or not s.a_portee(peer, d.pos, 34.0) or not bib.sain(d.get("l")): rembourse(d, peer); return false
	var r: Dictionary = bib.verifie(d.l, d.pos, d.rot)
	if not r.ok: s.dire(peer, r.why, "mal"); rembourse(d, peer); return false
	if s.structures.size() + d.l.size() > s.MAX: s.dire(peer, "Trop de constructions dans ce monde", "mal"); rembourse(d, peer); return false
	if not paie(d, peer, bib.cout(d.l), bib.types(d)): return false
	d.sk = clampf(float(d.get("sk", 0.0)), 0.0, 0.6); d.st = s.monte_plan(r, d); d.erase("l")
	_note(peer, {"ids": d.st.map(func(e): return e.id)}); return true
func _app_plan(d: Dictionary) -> void: s.pose_plan(d); _apres_changement()

# ------------------------------------------------------------------ panneaux
func ecrire(id: int, t: String) -> void: Net.op("ecrit", {"id": id, "t": t})
func _chk_ecrit(d: Dictionary, peer: int) -> bool:
	var st: Dictionary = s.structures.get(d.get("id", 0), {})
	if st.is_empty() or not s.def(st.b).get("ecrit", false) or not d.get("t") is String or not s.a_portee(peer, st.pos, 13.0): return false
	d.t = d.t.strip_edges().left(120); return true
func _app_ecrit(d: Dictionary) -> void: if s.structures.has(d.id): s._app_bdata({"id": d.id, "d": {"texte": d.t}}); s.son("poser", s.structures[d.id].pos, -4.0, 1.3); _sale = true

# ------------------------------------------------------------------ lecture pour l'interface
func infos_cible() -> Dictionary: return infos(cible)
func infos(id: int) -> Dictionary:
	var st: Dictionary = s.structures.get(id, {})
	if st.is_empty() or st.b == "butin": return {}
	var d: Dictionary = s.def(st.b); var a := amelioration(id)
	return {"id": id, "b": st.b, "n": d.n, "mat": d.get("mat", ""), "hp": st.hp, "max": st.max, "solidite": s.grille.solidite(id), "reparer": reparation(id), "ameliorer": {"b": a.b, "cout": a.cout} if a else {}, "rendu": s.materiaux(st)}
func aides() -> Array:
	var t := func(a: String) -> String: return Settings.key_name(a)
	var l := []
	match outil:
		"poser": l = [[t.call("attaquer"), "Poser (maintenir pour répéter)"], ["Molette", "Tourner"], [t.call("copier"), "Copier la pièce visée"], [t.call("demolir"), "Démolir (maintenir)"], [t.call("annuler"), "Annuler"], [t.call("aimant"), "Aimant : %s" % ("oui" if aimant else "non")], [t.call("marteau"), "Marteau"]]
		"marteau": l = [[t.call("attaquer"), "Réparer"], [t.call("ameliorer"), "Améliorer"], [t.call("demolir"), "Démolir (maintenir)"], [t.call("deplacer"), "Déplacer"], [t.call("copier"), "Copier"], [t.call("peindre"), "Peindre"], [t.call("reparer_tout"), "Tout réparer autour"], [t.call("annuler"), "Annuler"]]
		"peindre": l = [[t.call("attaquer"), "Peindre : %s" % TEINTES[teinte][0]], ["Molette", "Changer de teinte"], [t.call("copier"), "Prendre la teinte visée"], [t.call("marteau"), "Marteau"]]
		"deplacer": l = [[t.call("attaquer"), "Reposer ici"], ["Molette", "Tourner"], [t.call("aimant"), "Aimant : %s" % ("oui" if aimant else "non")]] if porte else [[t.call("attaquer"), "Prendre la pièce visée"], [t.call("marteau"), "Marteau"]]
		"plan": l = [[t.call("attaquer"), "Bâtir d'un bloc"], ["Molette", "Tourner"], [t.call("annuler"), "Annuler"]]
	return l + [[t.call("utiliser"), "Lâcher" if porte else "Quitter"]]
func _dire(t: String, k := "mal") -> void:
	if _muet > 0 and k == "mal": return
	_muet = 0.8 if k == "mal" else 0.0; Game.toast.emit(t, k)

# ------------------------------------------------------------------ boucle : appelee par actions.gd a chaque pas de physique
## Touches communes, meme hors du mode construction. Renvoie vrai si l'une a servi.
func raccourcis(vise: int) -> bool:
	if Input.is_action_just_pressed("marteau"):
		if actif and outil == "marteau": quitter()
		else: choisir_outil("marteau")
		return true
	if Input.is_action_just_pressed("copier") and vise and not (actif and outil == "peindre"): copier(vise); return true
	return false
func tour(dt: float, clic: bool, maintenu: bool, clic_droit: bool) -> void:
	_cd -= dt; _muet -= dt; _t -= dt
	if clic_droit:
		if porte: _lache(); _montre(); change.emit()
		else: quitter()
		return
	if _t <= 0: _t = 0.25 if outil == "plan" else 0.04; _vise()
	if raccourcis(cible): return
	if Input.is_action_just_pressed("tourner"): _molette(1)
	if Input.is_action_just_pressed("aimant"): aimant = not aimant; _t = 0; Sfx.play("clic", -8); change.emit()
	if Input.is_action_just_pressed("annuler"): annuler()
	if Input.is_action_just_pressed("peindre"): choisir_outil("marteau" if outil == "peindre" else "peindre"); return
	if Input.is_action_just_pressed("reparer_tout"): reparer_autour()
	if Input.is_action_just_pressed("copier") and outil == "peindre" and cible: teinte = s.structures[cible].data.get("t", 0); change.emit()
	if cible and porte == 0:
		if Input.is_action_just_pressed("deplacer"): deplacer(cible); return
		if Input.is_action_just_pressed("ameliorer") and ameliorer(cible): _geste()
		if Input.is_action_pressed("demolir"):
			_demo += dt
			if _demo > 0.45: _demo = 0; demolir(cible); _geste()
		else: _demo = 0
	else: _demo = 0
	if not (clic or maintenu) or _cd > 0: return
	match outil:
		"poser":
			if not clic and (not _snap.get("ok", false) or _snap.get("d", 0.0) > 0.75 or _cle(_snap) == _pose_prec): return # maintenu : silencieux, une fois par emplacement
			if poser(): _pose_prec = _cle(_snap); _cd = 0.22; _t = 0; _geste()
		"marteau": if clic and cible and reparer(cible): _cd = 0.3; _geste()
		"peindre": if cible and peindre(cible, teinte): _cd = 0.12; _geste()
		"deplacer":
			if not clic: return
			if porte == 0:
				if cible: deplacer(cible); _cd = 0.25
			elif _snap.get("ok", false):
				var d := {"id": porte}
				for k in ["pos", "rot", "g", "c", "o", "sur"]: if _snap.has(k): d[k] = _snap[k]
				Net.op("deplace_b", d); _cd = 0.3; _geste()
			else: _dire(_snap.get("why", "Impossible ici"))
		"plan": if clic and poser_plan(): _cd = 0.6; _t = 0; _geste()
func _cle(r: Dictionary) -> String: return "%d %s" % [r.g, r.c] if r.get("g", 0) > 0 else "%s" % r.get("pos", Vector3.ZERO).snappedf(0.3)
func _geste() -> void: if Game.player and "hand" in Game.player: Game.player.hand.swing("place", .3); Game.player.body.attack()
## Molette : tourne la piece, ou change de teinte.
func _molette(pas: int) -> void:
	if outil == "peindre" and actif: teinte = wrapi(teinte + pas, 0, TEINTES.size()); Sfx.play("clic", -10); change.emit()
	else: tourner(pas)
func cache(mort := false) -> void: ## panneau ouvert ou joueur a terre
	if mort: quitter()
	elif _fant.visible: _fant.visible = false; _surligne(0)
	_t = 0
## Ancienne piece tenue dans la barre rapide.
func tenir(b: String, dt: float, clic: bool) -> Dictionary:
	if b == "":
		if objet: objet = ""; _fant.visible = false; _snap = {}
		return {}
	_cd -= dt; _muet -= dt; _t -= dt
	if objet != b: objet = b; _montre()
	if Input.is_action_just_pressed("tourner"): tourner(1)
	if _t <= 0: _t = 0.04; _vise()
	if clic and _cd <= 0: _cd = 0.25; if poser(): _t = 0; _geste()
	return _snap

# ------------------------------------------------------------------ visee et fantome
func _courante() -> String:
	if objet: return objet
	if outil == "poser": return piece
	return s.structures[porte].b if outil == "deplacer" and s.structures.has(porte) else ""
func _montre() -> void: ## refait le fantome quand la piece change
	for c in _fant.get_children(): _fant.remove_child(c); c.queue_free()
	_fant.visible = false; _snap = {}; _t = 0; var b := _courante()
	if b != "": var v: Node3D = s.fab.visuel(b); _fant.add_child(v)
	elif actif and outil == "plan" and plan:
		_fant.add_child(bib.fantome(plan))
	_fant_z = s.fab._aabb(_fant, Transform3D.IDENTITY)
	for m in _fant.find_children("*", "MeshInstance3D", true, false): m.material_override = _mat; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
func _vise() -> void:
	var p := Game.player
	if p == null or not p.has_method("aim_ray"): return
	var r: Array = p.aim_ray(); var from: Vector3 = r[0]; var dir: Vector3 = r[1]; var h: Dictionary = p.actions.cast(PORTEE_VISEE, false); var vu := 0
	if h.get("kind", "") == "structure" and s.structures.has(h.id) and s.structures[h.id].b != "butin": vu = h.id
	var b := _courante(); var av: Array = [apercu, cible]
	cible = vu
	if b != "":
		_snap = _cherche(b, from, dir, h)
		apercu = {"ok": _snap.ok, "why": _snap.why, "solidite": _snap.get("sol", 0.0) if _snap.ok else 0.0}
	elif outil == "plan" and actif and plan:
		var q: Vector3 = h.pos if h else from + dir * 12.0
		if h.is_empty(): q.y = s.h(q.x, q.z)
		_snap = bib.verifie(plan.l, q, rot); apercu = {"ok": _snap.ok, "why": _snap.why, "solidite": 1.0 if _snap.ok else 0.0}
	else: _snap = {}; _fant.visible = false; apercu = {"ok": cible > 0, "why": "", "solidite": s.grille.solidite(cible) if cible else 0.0}
	if _snap:
		_fant.visible = true; _fant.global_transform = Transform3D(Basis(Vector3.UP, _snap.rot), _snap.pos)
		_mat.set_shader_parameter("col", ROUGE if not _snap.ok else ORANGE if apercu.solidite < 0.42 else BLEU)
		var cam := get_viewport().get_camera_3d(); _mat.set_shader_parameter("dedans", 1.0 if cam and _fant_z.has_point(_fant.global_transform.affine_inverse() * cam.global_position) else 0.0)
	_surligne(cible if actif and b == "" and outil != "plan" else 0)
	if av[0] != apercu or av[1] != cible: change.emit()
## Essaie le point vise, puis d'autres points du rayon : on peut prolonger un plancher ou un toit dans le vide.
func _cherche(b: String, from: Vector3, dir: Vector3, h: Dictionary) -> Dictionary:
	var fin: float = h.get("dist", PORTEE_VISEE); var pos: Vector3 = h.pos if h else from + dir * 5.0; var eau: bool = Data.builds[b].get("raft", false)
	if h.is_empty(): pos.y = maxf(s.h(pos.x, pos.z), 0.0 if eau else -99.0)
	if aimant and h.get("kind", "") != "structure":
		var e: Dictionary = s.grille.bord(from, dir, fin, b, rot)
		if e: return e
	var r: Dictionary = s.grille.snap(b, pos, rot, aimant)
	if r.ok and (r.g > 0 or h.get("kind", "") == "structure") or not aimant or s.grille.couche(b) < 0 and not r.has("sur") and Data.builds[b].snap in ["free", "wall"]: return r
	var best := {}; var bd := 1.3
	for i in range(1, 6):
		var q := from + dir * minf(fin, i * 1.4)
		if h.is_empty() or q.distance_to(from) < fin - 0.3:
			var e: Dictionary = s.grille.snap(b, q, rot, true)
			if e.ok and (e.g > 0 or e.has("sur")) and e.get("d", 0.6) < bd: bd = e.get("d", 0.6); best = e
	return best if best else r
func _surligne(id: int) -> void: ## piece visee par un outil
	if _surb and s.node(_surb) and (id != _surb): _overlay(_surb, null)
	_surb = id
	if id and s.node(id):
		var st: Dictionary = s.structures[id]; var c := Color(.35, .70, 1.0, 1.0)
		if outil == "marteau": c = Color(1.0, .30, .2).lerp(Color(.45, .95, .55), clampf(st.hp / st.max, 0, 1))
		elif outil == "peindre" and teinte: c = TEINTES[teinte][1]
		_mat_surb.set_shader_parameter("col", c); _overlay(id, _mat_surb)
func _overlay(id: int, m: Material) -> void:
	var n: Node = s.node(id).get_node_or_null("Modele")
	if n: for x in n.find_children("*", "MeshInstance3D", true, false): if x.material_overlay != m: x.material_overlay = m
