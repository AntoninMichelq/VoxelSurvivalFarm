extends Node
## Comptoir : prix du jour, commandes speciales, achats. Prix et commandes decoulent de la graine et du jour (memes chez tous).
## UI : shop() -> {day, sell:[{id,n,price,base,trend}], buy:[{id,n,price,left,level,ok,why,desc}], orders:[{i,who,txt,id,n,have,gold,xp,bonus,done}], renew:heures}
##      sell(objet,n) ; buy(article,n) ; deliver(i) ; price(objet) ; signal Game.structures.market_changed
var s: Node3D
var _vendu := {} ## objet -> quantite vendue recemment (fait baisser le prix)
var _achats := {} ## article -> quantite achetee aujourd'hui
var _faites := {} ## numeros des commandes livrees aujourd'hui
var _jour := 0
var cfg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/ventes.json"))

func inscrire() -> void:
	for o in ["sell", "buy", "order"]: Net.register_op(o, Callable(self, "_chk_" + o), Callable(self, "_app_" + o))
	Net.register_op("market_day", func(_d, peer): return Net.is_host() and peer == Net.me(), _app_market_day)
	Save.register("market", func(): return {"vendu": _vendu.duplicate(), "achats": _achats.duplicate(), "faites": _faites.duplicate(), "jour": _jour},
		func(v): _vendu = v.vendu.duplicate(); _achats = v.achats.duplicate(); _faites = v.faites.duplicate(); _jour = v.jour)
	if _jour == 0: _jour = Game.day
	Game.day_passed.connect(_minuit) # pas de fonction anonyme : sans rien du noeud, elle survivrait a la partie et compterait le jour deux fois
func _minuit(j: int) -> void: if Net.is_host(): Net.op("market_day", {"j": j})
func _app_market_day(d: Dictionary) -> void:
	_jour = d.j; _achats.clear(); _faites.clear()
	for i in _vendu.keys():
		_vendu[i] = int(_vendu[i] * 0.4)
		if _vendu[i] <= 0: _vendu.erase(i)
	s.market_changed.emit()

func _alea(sel: String) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new(); r.seed = hash("%d|%d|%s" % [Game.seed_, _jour, sel]); return r
func cours(id: String) -> float: ## multiplicateur du jour, 0,7 a 1,5
	var r := _alea(id); var c := r.randf_range(0.8, 1.25)
	if Data.items[id].k == "food":
		if r.randf() < 0.12: c = r.randf_range(1.35, 1.6)
		elif r.randf() < 0.1: c = 0.65
	return c
func price(id: String, sk := -1.0) -> int:
	if not Data.items.has(id): return 0
	var v: float = Data.items[id].v
	if v <= 0: return 0
	if sk < 0: sk = s.comp("sell")
	return maxi(1, roundi(v * cours(id) / (1.0 + _vendu.get(id, 0) / 80.0) * (1.0 + clampf(sk, 0.0, 0.3))))
static func _pieces(n: int) -> String: return "%d pièce%s" % [n, "s" if n > 1 else ""]
func _pres(peer: int) -> bool:
	var q: Variant = s.pos_joueur(peer)
	if q == null: return false
	for id in s.near(q, s.PORTEE): if s.def(s.structures[id].b).get("shop", false): return true
	return false

func orders() -> Array: ## trois commandes par jour
	var r := _alea("commandes"); var l := []; var pris := {}
	var pot := []
	for c in cfg.commandes: if c.jour <= _jour: pot.append(c)
	var noms: Array = cfg.clients.duplicate()
	for i in 3:
		var c: Dictionary = pot[r.randi() % pot.size()]
		for essai in 8:
			if not pris.has(c.id): break
			c = pot[r.randi() % pot.size()]
		pris[c.id] = true
		var n := r.randi_range(int(c.n[0]), int(c.n[1])); var qui: String = noms.pop_at(r.randi() % noms.size())
		var or_ := roundi(Data.items[c.id].v * n * r.randf_range(1.7, 2.4) / 5.0) * 5 + 5
		var bonus: Dictionary = {}
		if r.randf() < 0.45: var b: Dictionary = cfg.bonus[r.randi() % cfg.bonus.size()]; if b.jour <= _jour: bonus = {b.id: int(b.n)}
		l.append({"i": i, "who": qui, "id": c.id, "n": n, "gold": or_, "xp": 20 + or_ / 3, "bonus": bonus, "done": _faites.has(i), "txt": "%d × %s contre %s" % [n, Data.item_name(c.id), _pieces(or_)]})
	return l
func stock() -> Array: ## articles a acheter aujourd'hui
	var l := []
	for a in cfg.achats:
		var r := _alea("achat" + a.id)
		if r.randf() > a.get("chance", 1.0): continue
		var prix := maxi(1, roundi(a.prix * r.randf_range(0.9, 1.2)))
		l.append({"id": a.id, "n": a.get("nom", Data.item_name(a.id)), "price": prix, "left": int(a.max) - _achats.get(a.id, 0), "level": int(a.get("niveau", 1)), "desc": a.get("desc", "")})
	return l
func shop() -> Dictionary:
	var v := []; var sk: float = s.comp("sell"); var vus := {}
	if Game.player:
		for e in Game.player.inv.slots:
			if e == null or vus.has(e.id): continue
			vus[e.id] = true; var p := price(e.id, sk)
			if p > 0 and _vendable(e.id): v.append({"id": e.id, "n": Game.player.inv.count(e.id), "price": p, "base": int(Data.items[e.id].v), "trend": cours(e.id) / (1.0 + _vendu.get(e.id, 0) / 80.0)})
	var ach := stock(); var niv: int = Game.player.level if Game.player and "level" in Game.player else 1; var pieces: int = Game.player.gold if Game.player else 0
	for a in ach:
		a.why = "Épuisé aujourd'hui" if a.left <= 0 else "Niveau %d requis" % a.level if niv < a.level else "Pas assez de pièces" if pieces < a.price else ""
		if a.why == "" and a.id == "dodo" and Game.player and _nichoir(Game.player.global_position) == 0: a.why = "Il faut un nichoir avec de la place"
		a.ok = a.why == ""
	var cs := orders()
	for c in cs: c.have = Game.player.inv.count(c.id) if Game.player else 0
	return {"day": _jour, "sell": v, "buy": ach, "orders": cs, "renew": 24.0 - Game.time}
func _vendable(id: String) -> bool: return Data.items[id].k in ["mat", "food", "seed", "ammo", "heal", "build"]

func sell(id: String, n: int) -> bool:
	n = mini(n, s.have(id))
	if n <= 0 or not _vendable(id) or price(id) <= 0: return false
	s.engage(id, n); Net.op("sell", {"id": id, "n": n, "sk": s.comp("sell")}); return true
func _chk_sell(d: Dictionary, peer: int) -> bool:
	var id: String = d.get("id", ""); var n := clampi(int(d.get("n", 0)), 0, 9999)
	if n <= 0 or not Data.items.has(id) or not _vendable(id) or not _pres(peer): return false
	var p := price(id, float(d.get("sk", 0.0)))
	if p <= 0: return false
	d.n = n; d.gold = p * n; Net.give(peer, {id: -n}, maxi(1, d.gold / 8), d.gold); return true
func _app_sell(d: Dictionary) -> void:
	_vendu[d.id] = _vendu.get(d.id, 0) + d.n
	if s.moi(d): Sfx.play("argent"); Game.toast.emit("Vendu : %d × %s pour %s" % [d.n, Data.item_name(d.id), _pieces(d.gold)], "bien"); Game.event.emit("sell", {"gold": d.gold, "id": d.id, "n": d.n})
	s.market_changed.emit()

func _article(id: String) -> Dictionary:
	for a in stock(): if a.id == id: return a
	return {}
func _nichoir(p: Vector3) -> int:
	for id in s.near(p, 60.0): if s.structures[id].b == "nichoir" and s.structures[id].data.d < s.enclos.MAX_DODOS: return id
	return 0
var _bloque := 0
func buy(id: String, n := 1) -> bool:
	var a := _article(id)
	if a.is_empty() or Game.player == null or Time.get_ticks_msec() < _bloque: return false
	n = mini(n, a.left)
	if n <= 0: Game.toast.emit("Épuisé aujourd'hui", "mal"); return false
	if Game.player.level < a.level: Game.toast.emit("Niveau %d requis" % a.level, "mal"); return false
	if Game.player.gold < a.price * n: Game.toast.emit("Pas assez de pièces", "mal"); return false
	if not Net.is_host(): _bloque = Time.get_ticks_msec() + 350
	Net.op("buy", {"id": id, "n": n}); return true
func _chk_buy(d: Dictionary, peer: int) -> bool:
	var a := _article(d.get("id", "")); var n := int(d.get("n", 1))
	if a.is_empty() or n <= 0 or n > a.left or not _pres(peer): return false
	if a.id == "dodo":
		var q: Variant = s.pos_joueur(peer); var nid := _nichoir(q)
		if nid == 0: s.dire(peer, "Il faut un nichoir avec de la place", "mal"); return false
		d.n = 1; n = 1; Net.give(peer, {}, 10, -a.price); s.set_data(nid, {"d": int(s.structures[nid].data.d) + 1})
	else: Net.give(peer, {a.id: n}, 0, -a.price * n)
	d.gold = a.price * n; return true
func _app_buy(d: Dictionary) -> void:
	_achats[d.id] = _achats.get(d.id, 0) + d.n
	if s.moi(d): Sfx.play("argent"); Game.event.emit("buy", {"id": d.id, "n": d.n, "gold": d.gold})
	s.market_changed.emit()

func deliver(i: int) -> bool:
	var c: Dictionary = orders()[i]
	if c.done: return false
	if s.have(c.id) < c.n: Game.toast.emit("Il manque %d × %s" % [c.n - s.have(c.id), Data.item_name(c.id)], "mal"); return false
	s.engage(c.id, c.n); Net.op("order", {"i": i}); return true
func _chk_order(d: Dictionary, peer: int) -> bool:
	var i := int(d.get("i", -1))
	if i < 0 or i > 2 or _faites.has(i) or not _pres(peer): return false
	var c: Dictionary = orders()[i]; var o: Dictionary = c.bonus.duplicate(); o[c.id] = o.get(c.id, 0) - c.n
	d.gold = c.gold; d.who = c.who; Net.give(peer, o, c.xp, c.gold); return true
func _app_order(d: Dictionary) -> void:
	_faites[d.i] = true
	if s.moi(d): Sfx.play("argent"); Game.toast.emit("%s : « Merci ! » +%s" % [d.who, _pieces(d.gold)], "bien"); Game.event.emit("sell", {"gold": d.gold}); Game.event.emit("order", {"gold": d.gold})
	s.market_changed.emit()
