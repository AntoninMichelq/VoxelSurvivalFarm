extends Node3D
## Ce qui vit autour de la ferme : dodos des nichoirs, corbeaux, pieux et balistes.
const MAX_DODOS := 6
const NOURRITURE := {"graine_ble": 2, "graine_carotte": 2, "graine_mais": 2, "graine_tomate": 2, "graine_fraise": 2, "graine_pomme_terre": 2, "baies": 1, "ble": 3, "mais": 4, "carotte": 3, "fraise": 3}
var s: Node3D
var _dodos := {} ## nichoir -> Array[{n, but, t, cou, ...}]
var _corb := []; var _corb_part := false
var _tours := {}; var _pieux := {}; var _nids := {}
var _t := 0.0; var _tp := 0.0

func inscrire() -> void:
	for o in ["nest_feed", "nest_take", "nest_pet"]: Net.register_op(o, _chk_nid.bind(o), _app_nid)
	Net.register_op("turret_fire", func(_d, peer): return Net.is_host() and peer == Net.me(), _app_tir)
	Game.day_passed.connect(_jour)
	s.removed.connect(func(id): _tours.erase(id); _pieux.erase(id); _nids.erase(id); _vide(id))
func change(st: Dictionary) -> void:
	var d: Dictionary = s.def(st.b)
	if d.has("turret"): _tours.get_or_add(st.id, {"cd": 0.0, "yaw": 0.0})
	if d.has("dmg"): _pieux[st.id] = _pieux.get(st.id, {})
	if d.get("nest", false): _nids[st.id] = true; if s.structures.has(st.id): _peuple.call_deferred(st.id)

# ------------------------------------------------------------------ nichoirs
func info(st: Dictionary) -> String:
	var d: Dictionary = st.data; var e: String = s.touche("interagir")
	var hum := "adorent leur fermier" if d.aff >= 75 else "sont heureux" if d.aff >= 45 else "s'habituent à toi" if d.aff >= 15 else "sont malheureux"
	var t := "\n%d/%d dodos, ils %s\nNourriture : %d (%d par jour)" % [d.d, MAX_DODOS, hum, d.nour, d.d]
	if d.oeufs > 0: return t + "\n%s Ramasser %d œuf%s" % [e, d.oeufs, "s" if d.oeufs > 1 else ""]
	return t + ("\n%s Nourrir (graines, baies, blé)" % e if d.nour < _cap(d) else "\n%s Caresser" % e if d.calin < Game.day else "")
func _cap(d: Dictionary) -> int: return 8 + 4 * int(d.d)
func interact(id: int) -> bool:
	var d: Dictionary = s.structures[id].data
	if d.oeufs > 0: Net.op("nest_take", {"id": id}); return true
	var faim: bool = d.nour < _cap(d) # d'abord ce qu'on leur tend, puis ce que le sac a de moins precieux
	if faim: for i in [Game.player.held_id(), "baies", "graine_ble", "graine_carotte", "graine_pomme_terre", "ble", "mais"]: if feed(id, i): return true
	if d.calin < Game.day: Net.op("nest_pet", {"id": id}); return true
	Game.toast.emit("Les dodos roucoulent." + (" Tends-leur des graines, des fruits ou du blé." if faim else ""), "info"); return false
func feed(id: int, item: String) -> bool:
	var d: Dictionary = s.structures[id].data
	if not NOURRITURE.has(item) or d.nour >= _cap(d): return false
	var n := mini(s.have(item), ceili((_cap(d) - d.nour) / float(NOURRITURE[item])))
	if n <= 0: return false
	s.engage(item, n); Net.op("nest_feed", {"id": id, "item": item, "n": n}); return true
func _chk_nid(d: Dictionary, peer: int, o: String) -> bool:
	var st: Dictionary = s.structures.get(d.get("id", 0), {})
	if st.is_empty() or st.b != "nichoir" or not s.a_portee(peer, st.pos, 12.0): return false
	var e: Dictionary = st.data
	match o:
		"nest_feed":
			var v: int = NOURRITURE.get(d.get("item", ""), 0); var n := clampi(int(d.get("n", 1)), 1, 30)
			if v == 0 or e.nour >= _cap(e): return false
			Net.give(peer, {d.item: -n}, 2); d.d = {"nour": mini(_cap(e) + 3, e.nour + v * n)}; d.son = "manger"
		"nest_take":
			if e.oeufs <= 0: return false
			Net.give(peer, {"oeuf": e.oeufs}, 4 * e.oeufs); d.d = {"oeufs": 0}; d.son = "ramasser"
		"nest_pet":
			if e.calin >= Game.day: return false
			d.d = {"calin": Game.day, "aff": mini(100, e.aff + 6)}; d.son = "dodo"
	return true
func _app_nid(d: Dictionary) -> void:
	if not s.structures.has(d.id): return
	s._app_bdata(d); s.son(d.son, s.structures[d.id].pos)
	if d.son != "ramasser": for e in _dodos.get(d.id, []): e.joie = 1.6; e.but = s.structures[d.id].pos + _devant(d.id) * 1.6 + Vector3(randf() - .5, 0, randf() - .5) * 1.8; e.t = 3.0
func _jour(_j: int) -> void: ## hote : oeufs, affection, naissances
	if not Net.is_host(): return
	for id in _nids:
		var e: Dictionary = s.structures[id].data; var nourris := mini(e.d, e.nour); var o := nourris
		for i in nourris: if e.aff >= 60 and randf() < (e.aff - 50) / 100.0: o += 1
		var aff := clampi(e.aff + (5 if nourris == e.d else -12), 0, 100); var n: int = e.d
		if aff >= 70 and n < MAX_DODOS and n >= 2 and nourris == n and randf() < 0.22: n += 1; for p in Net.players: s.dire(p, "Un bébé dodo est né au nichoir !", "bien")
		s.set_data(id, {"nour": e.nour - nourris, "oeufs": mini(e.oeufs + o, 24), "aff": aff, "d": n})
func _devant(id: int) -> Vector3: return Basis(Vector3.UP, s.structures[id].rot) * Vector3(0, 0, -1)
func _peuple(id: int) -> void:
	if not s.structures.has(id): return
	var l: Array = _dodos.get_or_add(id, []); var st: Dictionary = s.structures[id]
	while l.size() > int(st.data.d): l.pop_back().n.queue_free()
	while l.size() < int(st.data.d):
		var n := Models.instance("creatures/dodo"); add_child(n); var a := randf() * TAU
		n.position = st.pos + _devant(id) * 1.8 + Vector3(cos(a), 0, sin(a)) * 1.0; n.position.y = s.h(n.position.x, n.position.z)
		var p := {}
		for nom in ["body", "neck", "head", "thigh_L", "thigh_R", "wing_L", "wing_R"]: p[nom] = n.find_child(nom, true, false)
		var r0 := {}
		for k in p: if p[k]: r0[k] = p[k].rotation
		l.append({"n": n, "but": n.position, "t": randf() * 3.0, "ph": randf() * 9.0, "joie": 0.0, "p": p, "r": r0, "v": 0.0, "bec": 0.0})
func _vide(id: int) -> void:
	for e in _dodos.get(id, []): e.n.queue_free()
	_dodos.erase(id)
func _anime_dodos(dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	for id in _dodos:
		var st: Dictionary = s.structures[id]
		var pres: bool = cam == null or cam.global_position.distance_to(st.pos) < 90.0
		for e in _dodos[id]:
			e.n.visible = pres
			if not pres: continue
			e.t -= dt; e.joie = maxf(0.0, e.joie - dt); e.ph += dt * (3.0 + e.v * 9.0)
			var p: Vector3 = e.n.position; var d: Vector3 = e.but - p; d.y = 0
			if e.t <= 0:
				e.t = randf_range(2.0, 7.0); e.bec = 1.0 if randf() < 0.5 else 0.0
				var a := randf() * TAU; var q: Vector3 = st.pos + Vector3(cos(a), 0, sin(a)) * randf_range(1.6, 5.5); q.y = s.h(q.x, q.z)
				if Game.is_night(): q = st.pos + _devant(id) * 1.3 + Vector3(cos(a), 0, sin(a)) * 0.6; q.y = s.h(q.x, q.z)
				if randf() < 0.6 and q.y > 0.0 and absf(q.y - p.y) < 1.5 and s.blocked(p - Vector3.UP * 0.4, q - Vector3.UP * 0.4) == 0: e.but = q
				if randf() < 0.08: s.son("dodo", p, -6.0, randf_range(0.9, 1.2))
			var va := 0.9 if d.length() > 0.25 else 0.0; e.v = move_toward(e.v, va, dt * 2.0)
			if d.length() > 0.05 and e.v > 0.05:
				p += d.normalized() * e.v * dt; e.n.rotation.y = lerp_angle(e.n.rotation.y, atan2(-d.x, -d.z), dt * 5.0)
			p.y = s.h(p.x, p.z) + absf(sin(e.ph * 2.0)) * 0.12 * minf(1.0, e.joie); e.n.position = p
			_tourne(e, "thigh_L", Vector3(sin(e.ph) * 0.6 * e.v, 0, 0)); _tourne(e, "thigh_R", Vector3(-sin(e.ph) * 0.6 * e.v, 0, 0))
			_tourne(e, "body", Vector3(0, 0, sin(e.ph) * 0.09 * e.v)); var pic: float = e.bec * (1.0 - minf(1.0, e.v * 3.0))
			_tourne(e, "neck", Vector3(-pic * (0.7 + 0.35 * signf(sin(e.ph * 1.7))), 0, 0)); _tourne(e, "head", Vector3(sin(e.ph * 0.4) * 0.1, sin(e.ph * 0.27) * 0.4, 0))
			var b := sin(e.ph * 5.0) * 0.8 * minf(1.0, e.joie); _tourne(e, "wing_L", Vector3(0, 0, b)); _tourne(e, "wing_R", Vector3(0, 0, -b))
static func _tourne(e: Dictionary, k: String, r: Vector3) -> void:
	if e.p.get(k): e.p[k].rotation = e.r[k] + r

# ------------------------------------------------------------------ corbeaux
func corbeaux(cs: Array) -> void: ## [] : ils s'envolent
	if cs.is_empty(): _corb_part = true; return
	for c in _corb: c.n.queue_free()
	_corb.clear(); _corb_part = false
	for i in cs.size() + 1:
		var n := Models.instance("creatures/corbeau"); add_child(n); var p: Vector3 = s.ferme.centre(cs[i % cs.size()]) + Vector3(randf() - .5, 0.12, randf() - .5) * 0.7
		var a := randf() * TAU; n.position = p + Vector3(cos(a) * 22, 14, sin(a) * 22)
		_corb.append({"n": n, "but": p, "ph": randf() * 6.0, "l": n.find_child("wing_L*", true, false), "r": n.find_child("wing_R*", true, false), "fuite": Vector3(cos(a) * 30, 18, sin(a) * 30)})
	s.son("oiseau_3", s.ferme.centre(cs[0]) + Vector3.UP * 6, 2.0, 0.6)
func _anime_corbeaux(dt: float) -> void:
	for c in _corb.duplicate():
		var but: Vector3 = c.but + (c.fuite if _corb_part else Vector3.ZERO); var d: Vector3 = but - c.n.position; c.ph += dt
		var pose := d.length() < 0.15
		if not pose:
			c.n.position = c.n.position.move_toward(but, dt * (11.0 if _corb_part else 7.0)); var y := atan2(-d.x, -d.z)
			if Vector2(d.x, d.z).length() > 0.2: c.n.rotation = Vector3(0, y, 0)
		else: c.n.rotation.x = -0.5 * maxf(0.0, sin(c.ph * 7.0))
		var a := sin(c.ph * 16.0) * 0.8 if not pose else 1.1
		if c.l: c.l.rotation.z = a
		if c.r: c.r.rotation.z = -a
		if _corb_part and pose: c.n.queue_free(); _corb.erase(c)

# ------------------------------------------------------------------ defenses
func _process(dt: float) -> void:
	_anime_dodos(dt)
	if _corb: _anime_corbeaux(dt)
	for id in _tours: # le bati pivote doucement vers la derniere cible
		var n: Node3D = s.node(id)
		if n:
			var t := (n.get_meta("tour") if n.has_meta("tour") else null) as Node3D
			if t == null:
				var m := n.get_node("Modele") as Node3D
				for nom in ["tete*", "tourelle*", "tour*", "arc*", "haut*", "top*"]: if t == null: t = m.find_child(nom, true, false) as Node3D
				if t == null: t = m
				n.set_meta("tour", t)
			t.rotation.y = lerp_angle(t.rotation.y, _tours[id].yaw, dt * 7.0)
	if not Net.is_host() or Game.creatures == null or not Game.running: return
	_t -= dt; _tp -= dt
	if _t <= 0 and _tours: _t = 0.25; _balistes()
	if _tp <= 0 and _pieux: _tp = 0.5; _pique()
func _balistes() -> void:
	for id in _tours.keys():
		var e: Dictionary = _tours[id]; e.cd -= 0.25; var st: Dictionary = s.structures[id]
		if e.cd > 0 or st.data.mun <= 0: continue
		var tu: Dictionary = s.def(st.b).turret; var best: Node3D = null; var bd: float = tu.range; var o: Vector3 = st.pos + Vector3.UP * 1.5
		for cid in Game.creatures.list:
			var c: Node3D = Game.creatures.list[cid]
			if not is_instance_valid(c) or c.hp <= 0 or Game.creatures.allie(cid): continue
			var f: Dictionary = Data.creatures.get(c.kind, {})
			if f.get("passive", false) or f.get("k") in ["bird", "fish"]: continue
			var d := c.global_position.distance_to(o)
			if d < bd and _vue(o, c.global_position + Vector3.UP * float(f.get("h", 1.0)) * 0.5, id): bd = d; best = c; e.cible = cid
		if best == null: continue
		e.cd = 1.8; var v: Vector3 = best.global_position + Vector3.UP * minf(3.0, float(Data.creatures[best.kind].h) * 0.6)
		Net.op("turret_fire", {"id": id, "to": v, "mun": int(st.data.mun) - 1})
		Game.creatures.hit(e.cible, float(tu.dmg), o, "baliste")
func _vue(a: Vector3, b: Vector3, id: int) -> bool:
	var ex: Array[RID] = [s.node(id).get_rid()]
	for i in 5: # les obstacles bas (pieux, clotures) ne genent pas le tir
		var q := PhysicsRayQueryParameters3D.create(a, b, 2 | s.FORMES_ARBRE, ex); var x := get_world_3d().direct_space_state.intersect_ray(q)
		if x.is_empty(): break
		if i == 4 or not s.structures.get(x.collider.get_meta("sid", 0), {"b": ""}).b in ["pieux", "cloture", "epouvantail", "arroseur", "torche_pied"]: return false
		ex.append(x.rid)
	for i in range(1, 8): var p := a.lerp(b, i / 8.0); if s.h(p.x, p.z) > p.y + 0.2: return false
	return true
func _app_tir(d: Dictionary) -> void:
	if not s.structures.has(d.id): return
	var st: Dictionary = s.structures[d.id]; st.data.mun = d.mun; var v: Vector3 = d.to - st.pos
	if _tours.has(d.id): _tours[d.id].yaw = atan2(-v.x, -v.z) - st.rot
	s.fx.fleche(st.pos + Vector3.UP * 1.5, d.to); s.son("arc", st.pos + Vector3.UP, 3.0, 0.7)
func _pique() -> void:
	var now := Time.get_ticks_msec()
	for cid in Game.creatures.list.keys():
		var c: Node3D = Game.creatures.list[cid]
		if not is_instance_valid(c) or c.hp <= 0 or Game.creatures.allie(cid): continue
		var f: Dictionary = Data.creatures.get(c.kind, {})
		if f.get("passive", false) or not f.get("k") in ["biped", "quad"]: continue
		var r: float = 0.5 + float(f.get("h", 1.0)) * 0.3; var p: Vector3 = c.global_position
		for id in s.near(p, r + 1.6):
			if not _pieux.has(id) or _pieux[id].get(cid, 0) > now or s._dist_boite(s.structures[id], p) > r: continue
			_pieux[id][cid] = now + 1200; Game.creatures.hit(cid, float(s.def("pieux").dmg), s.structures[id].pos, "pieux"); Net.op("damage_build", {"id": id, "dmg": 5.0 + float(f.get("tier", 0)) * 2.0})
			if not is_instance_valid(c) or c.hp <= 0: break
