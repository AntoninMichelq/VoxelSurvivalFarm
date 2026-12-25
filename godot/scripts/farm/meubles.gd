extends Node
## Meubles vivants : sieges, confort, naissance des flammes et textes d'aide. L'hote decide qui s'assoit, tout le monde le voit.
##  interact(id) ; place(joueur)->Transform3D ; sortie(vers)->Vector3 ; occupe(id) ; note(pos)->points de confort ; confort : bonus de repos du joueur local
const RAYON := 8.0; const POINTS_MAX := 5; const PART := 0.1 ## confort : +10 % de repos par point
const LUMINAIRE := 1 << 18 ## couche d'affichage des luminaires : leur propre lampe ne projette pas leur ombre
## Taille des flammes par type ; elles naissent au bout des langues de feu du modele.
const FLAMME := {"feu_camp": 1.0, "torche_pied": 0.55, "torche_murale": 0.5, "brasero": 1.0, "cheminee": 0.7, "lustre": 0.24}
## Place de l'ampoule, dans le repere du modele, quand « juste au-dessus » ne convient pas.
const AMPOULE := {"feu_camp": Vector3(0, 0.9, 0), "fourneau": Vector3(0, 0.95, -0.95), "torche_murale": Vector3(0, 0.6, -0.25), "lanterne": Vector3(0, 0.2, -0.3), "lustre": Vector3(0, -0.1, 0), "cheminee": Vector3(0, 0.6, -0.8), "brasero": Vector3(0, 1.35, 0), "lampe_cristal": Vector3(0, 1.95, 0)}
var s: Node3D
var assis := {} ## joueur -> {id, i, d} : siege, place, sens (1 vers l'avant du siege, -1 vers l'arriere)
var confort := 0.0 ## 0 a 0,5 pour le joueur local
var _naissances := {}; var _t := 0.0; var _dit := 0.0; var _dit_t := 0.0

func inscrire() -> void:
	Net.register_op("assoit", _chk_assoit, _app_assoit)
	Save.register("assis", func() -> Dictionary: return assis.duplicate(true), func(v: Variant) -> void: if v is Dictionary and not Net.is_host(): assis = v.duplicate(true))
	s.removed.connect(_parti); Net.left.connect(func(p: int) -> void: assis.erase(p))
func change(st: Dictionary, n: Node3D) -> void: ## a chaque nouveau maillage
	if s.def(st.b).has("light"): for m in n.find_children("*", "MeshInstance3D", true, false): m.layers = LUMINAIRE

# ------------------------------------------------------------------ sieges
func places(b: String) -> int: return maxi(1, int(s.def(b).size[0] / 0.7))
func _dossier(b: String) -> bool: return s.def(b).size[1] > s.def(b).siege + 0.2
func _cote(b: String, i: int) -> float: var n := places(b); return (i - (n - 1) * 0.5) * s.def(b).size[0] / n
func occupe(id: int) -> int: ## nombre de personnes assises
	var n := 0
	for p in assis: if assis[p].id == id: n += 1
	return n
func interact(id: int) -> bool:
	if assis.get(Net.me(), {}).get("id", 0) == id: Game.player.lever()
	else: Net.op("assoit", {"id": id})
	return true
func _chk_assoit(d: Dictionary, peer: int) -> bool:
	if not d.has("id"): return assis.has(peer)
	var st: Dictionary = s.structures.get(d.id, {}) if d.id is int else {}; var q: Variant = s.pos_joueur(peer)
	if st.is_empty() or q == null or not s.def(st.b).has("siege") or q.distance_to(st.pos) > 4.5: return false
	var l: Vector3 = Basis(Vector3.UP, -st.rot) * (q - st.pos); var best := -1; var bd := 1e9
	for i in places(st.b):
		if assis.keys().any(func(p: int) -> bool: return p != peer and assis[p].id == st.id and assis[p].i == i): continue
		var e := absf(l.x - _cote(st.b, i))
		if e < bd: bd = e; best = i
	if best < 0: s.dire(peer, "La place est déjà prise", "mal"); return false
	d.i = best; d.d = 1 if _dossier(st.b) or l.z <= 0.0 else -1; return true
func _app_assoit(d: Dictionary) -> void:
	if d.has("id"):
		assis[d.by] = {"id": d.id, "i": d.i, "d": d.d}
		if s.structures.has(d.id): s.son("equipe_cuir", s.structures[d.id].pos, -5.0, 0.9)
	else: assis.erase(d.by)
	if s.moi(d): Game.event.emit("assis", {"id": d.get("id", 0)})
func _parti(id: int) -> void: ## siege detruit ou deplace : tout le monde se leve
	for p in assis.keys():
		if assis[p].id != id: continue
		assis.erase(p)
		if p == Net.me(): Game.event.emit("assis", {"id": 0})
## Ou se trouve un joueur assis : pieds au sol sous le siege, regard vers l'avant. IDENTITY s'il est debout.
func place(peer := 0) -> Transform3D:
	var a: Dictionary = assis.get(peer if peer else Net.me(), {})
	if a.is_empty() or not s.structures.has(a.id): return Transform3D.IDENTITY
	var st: Dictionary = s.structures[a.id]
	return Transform3D(Basis(Vector3.UP, st.rot + (0.0 if a.d > 0 else PI)), st.pos + Basis(Vector3.UP, st.rot) * Vector3(_cote(st.b, a.i), 0, -0.08 if _dossier(st.b) else 0.0))
## Place libre pour se tenir debout a cote du siege, de preference dans la direction voulue. INF si le joueur local n'est pas assis.
func sortie(vers := Vector3.ZERO) -> Vector3:
	var t := place()
	if t == Transform3D.IDENTITY: return Vector3.INF
	var p := libre(t.origin, atan2(-vers.x, -vers.z) if vers.length() > 0.1 else t.basis.get_euler().y, [0.62, 0.9, 1.25])
	return p if p != Vector3.INF else t.origin + Vector3.UP * (s.def(s.structures[assis[Net.me()].id].b).size[1] + 0.05)
## Une place ou tenir debout autour de o, d'abord du cote a0, sans mur entre les deux ; INF s'il n'y en a pas.
func libre(o: Vector3, a0: float, rayons: Array) -> Vector3:
	var e: PhysicsDirectSpaceState3D = s.get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new(); var cap := CapsuleShape3D.new(); cap.radius = 0.31; cap.height = 1.7; q.shape = cap; q.collision_mask = 2 | s.FORMES_ARBRE
	for r: float in rayons:
		for a: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.57, -1.57, 2.2, -2.2, PI]:
			var p := o + Vector3(-sin(a0 + a), 0, -cos(a0 + a)) * r; p.y = _sol(p)
			if absf(p.y - o.y) > 0.7: continue
			q.transform = Transform3D(Basis(), p + Vector3.UP * 0.9)
			var mur := PhysicsRayQueryParameters3D.create(o + Vector3.UP * 1.1, p + Vector3.UP * 1.1, 2)
			if e.intersect_shape(q, 1).is_empty() and e.intersect_ray(mur).is_empty(): return p
	return Vector3.INF
func _sol(p: Vector3) -> float:
	var x: Dictionary = s.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP, p + Vector3.DOWN * 0.9, 2))
	return maxf(s.h(p.x, p.z), x.position.y if x else -1e9)

# ------------------------------------------------------------------ confort
## Points de confort en p : ce qui decore les alentours du meilleur lit ou feu a portee, 0 a 5.
func note(p: Vector3) -> int:
	var best := 0
	for id in s.near(p, RAYON):
		var st: Dictionary = s.structures[id]; var d: Dictionary = s.def(st.b)
		if not (d.get("bed", false) or d.get("station", "") == "feu" and s.allume(st)) or absf(st.pos.y - p.y) > 2.6: continue
		best = maxi(best, _decor(st.pos))
	return best
func _decor(p: Vector3) -> int:
	var n := 0
	for id in s.near(p, RAYON): var st: Dictionary = s.structures[id]; if absf(st.pos.y - p.y) < 3.2: n += int(s.def(st.b).get("confort", 0))
	return mini(n, POINTS_MAX)
func _process(dt: float) -> void:
	_t -= dt; _dit_t -= dt
	if _t > 0 or not Game.running or Game.player == null: return
	_t = 0.5; confort = note(Game.player.global_position) * PART
	if _dit_t <= 0: _dit = 0.0
	if confort > _dit: _dit = confort; _dit_t = 300.0; Game.toast.emit("Un vrai chez-toi : repos +%d %%" % roundi(confort * 100), "bien")

# ------------------------------------------------------------------ feux
## Points d'ou partent les flammes : le plus haut point lumineux du modele sur chaque carre de 8 cm.
func naissances(b: String) -> PackedVector3Array:
	if _naissances.has(b): return _naissances[b]
	var haut := {}; var r := PackedVector3Array(); var sc := Models.scene(s.fab.modele(b)) if Models.has(s.fab.modele(b)) else null
	if sc:
		var n := sc.instantiate()
		for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			for su in m.mesh.get_surface_count():
				var a := m.mesh.surface_get_arrays(su); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
				for i in v.size():
					if uv[i].y < 0.75: continue
					var p := m.position + v[i]; var k := Vector2i(roundi(p.x * 12.0), roundi(p.z * 12.0))
					if not haut.has(k) or haut[k].y < p.y: haut[k] = p
		n.free()
	for k in haut: r.append(haut[k] - Vector3.UP * 0.06)
	if r.is_empty(): r.append(Vector3.UP * (s.def(b).size[1] - 0.06))
	_naissances[b] = r; return r
func ampoule(b: String) -> Vector3: return AMPOULE.get(b, Vector3(0, s.def(b).size[1] + 0.15, 0))

# ------------------------------------------------------------------ textes d'aide
const POSTE := {"etabli": "Fabriquer", "fourneau": "Fondre", "forge": "Forger", "cuisine": "Cuisiner", "feu": "Cuisiner"}
func poste(d: Dictionary) -> String: return POSTE.get(d.station, "Utiliser")
## Lignes d'aide d'une piece, apres son nom ; "" quand son nom suffit. e : touche Interagir.
func aide(st: Dictionary, e: String) -> String:
	var d: Dictionary = s.def(st.b)
	if d.has("siege"):
		if assis.get(Net.me(), {}).get("id", 0) == st.id: return "\n%s Se lever" % e
		return "\nPlace prise" if occupe(st.id) >= places(st.b) else "\n%s S'asseoir : l'endurance revient plus vite" % e
	if d.has("piege"): return "\nRefermé\n%s Réarmer" % e if st.data.get("ferme", false) else "\nArmé : retient le dinosaure qui marche dessus"
	if d.has("alarme"): return "\nSonne si un dinosaure en chasse approche à %d m" % d.alarme
	if d.get("grimpe", false): return "\nAvance dessus pour grimper"
	if d.get("station", "") == "feu": return "\n%s Cuisiner, sans brûler de bois\nRéchauffe les alentours" % e + aide_confort(st)
	if d.has("station"): return "\n%s %s" % [e, poste(d)]
	if d.has("scare_petits"): return "\nRéchauffe, éclaire et tient les petits dinosaures à %d m" % d.scare_petits
	if d.has("confort"): return "\nConfort +%d : repos +%d %% près d'un lit ou d'un feu" % [d.confort, roundi(d.confort * PART * 100)]
	if d.has("light"): return "\nÉclaire les alentours"
	if d.has("dmg"): return "\nBlesse les dinosaures qui s'y frottent"
	if d.get("greenhouse", false): return "\nToutes les cultures y poussent, en toute saison"
	return "\nDécoration" if d.cat in ["meubles", "decor"] else ""
func aide_confort(st: Dictionary) -> String: ## sur un lit ou un feu : ce qu'apporte la decoration autour
	var n := _decor(st.pos)
	return "\nConfort des lieux : repos +%d %%" % roundi(n * PART * 100) if n > 0 else ""
