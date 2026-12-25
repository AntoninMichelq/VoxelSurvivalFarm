extends Node3D
## Tous les joueurs : cree le joueur local, les avatars distants, les sacs au sol et les fleches.
const Player := preload("res://scripts/player/player.gd")
const Avatar := preload("res://scripts/player/avatar.gd")
const Monture := preload("res://scripts/player/monture.gd")
const Projectile := preload("res://scripts/player/projectile.gd")
const ViewModel := preload("res://scripts/player/viewmodel.gd")
const Inventory := preload("res://scripts/player/inventory.gd")
const STATES: Array[String] = ["repos", "marche", "course", "accroupi", "saut", "nage", "plongee", "plane", "mort", "radeau", "assis", "monte"]
const RATE := 1.0 / 15.0
const BAG_LIFE := 72.0 ## heures de jeu avant disparition d'un sac
var local: CharacterBody3D
var avatars := {} ## peer -> Avatar
var bags := {} ## id -> {id, pos, items, n, t}
var _cav := {} ## joueur en selle -> cid de sa monture
var _bag_nodes := {}; var _next := 1; var _ready_peers := {}; var _send := 0.0; var _seq := 0; var _ids: Array = []; var _index := {}; var _bag_mesh: Mesh; var _t := 0.0
func _ready() -> void:
	_ids = Data.items.keys(); for i in _ids.size(): _index[_ids[i]] = i + 1
	_bag_mesh = Formes.garde("sac_pose", func(): # besace dodue, nouee en haut, sangle et boucle
		return Formes.Peau.new().tube([Vector3(0, .05, 0), Vector3(0, .15, 0), Vector3(0, .27, 0), Vector3(0, .35, 0), Vector3(0, .385, 0)], [.17, .235, .21, .11, .062], Color("#8a6038"), 18, .84, Vector3.BACK).tube([Vector3(0, .385, 0), Vector3(0, .405, 0)], [.076, .076], Color("#e2c787"), 14).tube([Vector3(0, .41, 0), Vector3(0, .475, 0)], [.055, .108], Color("#9a6d42"), 14, .8, Vector3.BACK).tube([Vector3(-.07, .15, -.178), Vector3(.07, .15, -.178)], [.075, .075], Color("#6b4526"), 14, .5, Vector3.BACK).boule(Vector3(0, .175, -.222), .024, Color("#f0c84a"), 10).fin())
	Net.register_op("bag_add", _bag_check, _bag_add)
	Net.register_op("bag_take", func(o, peer): return bags.has(o.id) and (not avatars.has(peer) or avatars[peer].pos.distance_to(bags[o.id].pos) < 9.0), _bag_take)
	Net.register_op("bag_gone", func(_o, peer): return peer == Net.me(), func(o): _bag_free(o.id))
	Save.register("bags", func(): return {"l": bags.duplicate(true), "next": _next}, _bags_set)
	local = Player.new(); local.name = "Joueur"; Game.player = local; add_child(local)
	Net.joined.connect(_joined); Net.left.connect(_left)
	Game.dressage.change.connect(_cavaliers); _cavaliers(0)
	Game.hour_passed.connect(_expire)
	if Net.online:
		for p in Net.players: _joined(p)
		if Net.is_host(): _ready_peers[1] = true
		else: _im_ready.rpc_id(1); get_tree().create_timer(15.0).timeout.connect(Net.patience.bind(1, true))

# --- qui est pret a recevoir les positions
@rpc("any_peer", "reliable") func _im_ready() -> void:
	if not multiplayer.is_server(): return
	var q := multiplayer.get_remote_sender_id()
	if not Net.players.has(q): return
	_ready_peers[q] = true; get_tree().create_timer(15.0).timeout.connect(Net.patience.bind(q, true)); Game._sync = 0.0 # son heure a pris du retard pendant le chargement
	_annonce()
func _annonce() -> void:
	if Net.online: for p in _ready_peers: if p != 1: _peers.rpc_id(p, _ready_peers.keys())
@rpc("authority", "reliable") func _peers(l: Array) -> void:
	_ready_peers.clear(); for p in l: _ready_peers[p] = true
func _joined(id: int) -> void:
	if id == Net.me() or avatars.has(id): return
	var a := Avatar.new(); a.peer = id; a.nom = Net.players.get(id, {"nom": "?"}).nom; a.name = "Avatar%d" % id; a.visible = false
	avatars[id] = a; add_child(a)
	if Game.running: Game.toast.emit("%s a rejoint la partie" % a.nom, "info")
func _left(id: int) -> void:
	_ready_peers.erase(id)
	if avatars.has(id): Game.toast.emit("%s est parti" % avatars[id].nom, "info"); avatars[id].queue_free(); avatars.erase(id)
	if Net.is_host(): _annonce.call_deferred() # si plusieurs partent ensemble, on les connait alors tous

# --- etat des joueurs, ~15 fois par seconde
func acted() -> void: _seq = (_seq + 1) % 256
func _process(dt: float) -> void:
	_t += dt
	for id in _bag_nodes:
		var n: Node3D = _bag_nodes[id]
		if n.get_meta("petit", false): n.rotation.y = _t * .8 + id; n.position.y = bags[id].pos.y + .12 + sin(_t * 2 + id) * .04
	if not Net.online or not Game.running or local == null: return
	_send -= dt
	if _send > 0: return
	_send = RATE
	var b := _pack()
	for p in _ready_peers: if p != Net.me(): _state.rpc_id(p, b)
func _pack() -> PackedByteArray:
	var s := StreamPeerBuffer.new(); var p := local
	var o: Vector3 = p.monture.pose().pos if p.mount else p.global_position; s.put_float(o.x); s.put_float(o.y); s.put_float(o.z)
	s.put_16(int(wrapf(p.yaw, -PI, PI) / PI * 32000)); s.put_8(int(clampf(p.pitch / 1.6, -1, 1) * 127))
	s.put_u8(STATES.find(p.state)); s.put_u8(int(clampf(Vector2(p.velocity.x, p.velocity.z).length() * 10, 0, 255)))
	s.put_u8(int(clampf(p.stealth() * 100, 0, 255))); s.put_u8(_seq); s.put_u8(1 if p.dead else 0); s.put_u8(p.level)
	s.put_u16(_index.get(p.held_id(), 0))
	for e in Avatar.equip_of(p.inv): s.put_u16(_index.get(e, 0))
	if p.mount: # en selle : 12 octets de plus
		var m: Node = p.monture; s.put_u32(p.mount); s.put_16(int(wrapf(m.cap, -PI, PI) / PI * 32000)); s.put_8(int(clampf(m.tang * 80.0, -127, 127))); s.put_8(int(clampf(m.roulis * 80.0, -127, 127))); s.put_u8(int(clampf(absf(m.v) * 8.0, 0, 255))); s.put_u8(Monture.ALLURES.find(m.allure)); s.put_u16(Time.get_ticks_msec() % 65536)
	return s.data_array
@rpc("any_peer", "unreliable_ordered", "call_remote", 1) func _state(b: PackedByteArray) -> void:
	var id := multiplayer.get_remote_sender_id(); var a: Node3D = avatars.get(id)
	if a == null or not b.size() in [31, 43]: return
	var s := StreamPeerBuffer.new(); s.data_array = b
	var d := {"pos": Vector3(s.get_float(), s.get_float(), s.get_float())}
	if not d.pos.length() < 1e6: return
	d.yaw = s.get_16() / 32000.0 * PI; d.pitch = s.get_8() / 127.0 * 1.6; d.state = STATES[clampi(s.get_u8(), 0, STATES.size() - 1)]; d.speed = s.get_u8() / 10.0
	d.stealth = s.get_u8() / 100.0; d.seq = s.get_u8(); d.dead = s.get_u8() == 1; a.level = s.get_u8(); d.item = _name(s.get_u16())
	d.equip = [_name(s.get_u16()), _name(s.get_u16()), _name(s.get_u16()), _name(s.get_u16())]
	if b.size() == 43: d.cid = s.get_u32(); d.cap = s.get_16() / 32000.0 * PI; d.tang = s.get_8() / 80.0; d.roulis = s.get_8() / 80.0; d.allant = s.get_u8() / 8.0; d.allure = Monture.ALLURES[clampi(s.get_u8(), 0, Monture.ALLURES.size() - 1)]; d.ms = s.get_u16()
	a.visible = true; a.push(Time.get_ticks_msec() * .001, d)
func _name(i: int) -> String: return _ids[i - 1] if i > 0 and i <= _ids.size() else ""

## Positions des joueurs vivants, joueur local compris.
func positions() -> Dictionary:
	var r := {}
	if local and not local.dead: r[Net.me()] = local.global_position
	for id in avatars: if avatars[id].visible and not avatars[id].dead: r[id] = avatars[id].pos
	return r
func stealth_of(peer: int) -> float:
	if peer == Net.me(): return local.stealth() if local else 1.0
	return avatars[peer].alpha_stealth if avatars.has(peer) else 1.0

func silence(peer: int) -> float: ## secondes depuis la derniere nouvelle d'un joueur
	return Time.get_ticks_msec() * .001 - avatars[peer].entendu if avatars.has(peer) and avatars[peer].visible else 0.0
func level_of(peer: int) -> int: return avatars[peer].level if avatars.has(peer) else local.level if local else 1

# --- cavaliers (docs/APPRIVOISEMENT.md)
func _cavaliers(_cid: int) -> void:
	_cav.clear()
	for f in Game.dressage.fiches.values(): if f.cav: _cav[f.cav] = f.cid
func monture_de(peer: int) -> Creature: ## la creature affichee que monte ce joueur, null sinon
	return Game.creatures.list.get(Game.dressage.fiches.get(_cav.get(peer, 0), {}).get("id", 0)) if _cav.has(peer) else null
## Ou en est la monture de ce joueur, {} s'il n'est pas (ou pas encore) en selle.
func pose(peer: int) -> Dictionary:
	if not _cav.has(peer): return {}
	if peer == Net.me(): return local.monture.pose() if local and local.mount == _cav[peer] else {}
	return avatars[peer].pose() if avatars.has(peer) and avatars[peer].cid == _cav[peer] else {}
func suit(c: Creature) -> bool: ## chez un invite : une monture suit son cavalier, plus fluide que les nouvelles de l'hote
	for peer: int in _cav:
		if monture_de(peer) != c: continue
		var q := pose(peer) if peer != Net.me() else {}
		if q: pose_sur(c, q); c.seen = 0.0; return true
	return false
func pose_sur(c: Creature, q: Dictionary) -> void:
	c.pos = q.pos; c.yaw = q.yaw; c.pitch = q.pitch; c.roll = q.roll; c.speed = q.speed; c.st = q.st
	if q.state in ["vol", "plane"]: c._glide = 5.0 if q.state == "plane" else 0.0
	c.apply_pose()
func porte(c: Creature, peer: int) -> bool: ## hote : pose la bete sous son cavalier ; faux tant qu'il n'a pas pris les renes
	var q := pose(peer)
	if q: pose_sur(c, q)
	return not q.is_empty()
@rpc("authority", "reliable") func _recale(q: Vector3) -> void: if local and local.mount: local.monture.recale(q)

# --- relever un ami
func revive(peer: int) -> void: if avatars.has(peer): _revive.rpc_id(peer)
@rpc("any_peer", "reliable") func _revive() -> void:
	var a: Node3D = avatars.get(multiplayer.get_remote_sender_id())
	if local and local.dead and a and a.pos.distance_to(local.global_position) < 6: local.revive(); Game.toast.emit("%s t'a relevé !" % a.nom, "bien")

# --- fleches
func shoot(pos: Vector3, vel: Vector3, item: String, dmg: float, crit: float) -> void:
	_arrow(pos, vel, item, dmg, crit, true); acted()
	for p in _ready_peers: if p != Net.me(): _shot.rpc_id(p, pos, vel, item)
@rpc("any_peer", "unreliable") func _shot(pos: Vector3, vel: Vector3, item: String) -> void: if avatars.has(multiplayer.get_remote_sender_id()) and pos.length() < 1e6 and vel.length() < 200.0: _arrow(pos, vel, item, 0, 0, false); Sfx.at("bola" if item == "bola" else "arc", pos)
func _arrow(pos: Vector3, vel: Vector3, item: String, dmg: float, crit: float, mine: bool) -> void:
	var a := Projectile.new(); a.vel = vel; a.item = item; a.dmg = dmg; a.crit = crit; a.mine = mine; a.shooter = local; a.position = pos; add_child(a)

# --- sacs et objets au sol (partages)
func drop_bag(pos: Vector3, items: Array, nom: String) -> void: if items: Net.op("bag_add", {"pos": pos, "items": items, "n": nom})
func _bag_check(o: Dictionary, peer: int) -> bool:
	o.items = o.items.slice(0, 40).map(Inventory.propre).filter(func(s): return s != null)
	if o.items.is_empty(): return false
	if avatars.has(peer) and avatars[peer].visible and o.pos.distance_to(avatars[peer].pos) > 40.0: o.pos = avatars[peer].pos
	o.id = _next; _next += 1; o.t = Game.total_hours()
	var g: float = Game.world.height(o.pos.x, o.pos.z); o.pos.y = maxf(maxf(g, -.05), o.pos.y if o.pos.y - g < 12 and _support(o.pos) else g)
	return true
## Un plancher de construction sous le sac ?
func _support(pos: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(pos + Vector3.UP * .5, pos + Vector3.DOWN * .6, 2)
	return not get_world_3d().direct_space_state.intersect_ray(q).is_empty()
func _bag_add(o: Dictionary) -> void:
	_next = maxi(_next, int(o.id) + 1)
	bags[o.id] = {"id": o.id, "pos": o.pos, "items": o.items, "n": o.n, "t": o.t}; _bag_node(bags[o.id])
func _bag_node(b: Dictionary) -> void:
	var m := MeshInstance3D.new(); m.material_override = Models.mat; m.visibility_range_end = 120
	var one: Array = ViewModel.model_for(b.items[0].id) if b.items.size() == 1 else [null]
	if one[0]:
		m.mesh = one[0]; m.scale = Vector3.ONE * one[1] * 1.3; m.set_meta("petit", true)
	else: m.mesh = _bag_mesh; if b.items.size() == 1: m.scale = Vector3.ONE * .6
	m.position = b.pos; add_child(m); _bag_nodes[b.id] = m
func _bag_free(id: int) -> void:
	bags.erase(id)
	if _bag_nodes.has(id): _bag_nodes[id].queue_free(); _bag_nodes.erase(id)
func _bag_take(o: Dictionary) -> void:
	if not bags.has(o.id): return
	var b: Dictionary = bags[o.id]; _bag_free(o.id)
	if o.by != Net.me(): return
	var left: Array = []
	for s in b.items:
		var r: int = local.inv.add_slot(s)
		if r > 0: var c: Dictionary = s.duplicate(true); c.n = r; left.append(c)
	Sfx.play("ramasser")
	if left: Game.toast.emit("Sac plein : il reste des objets à terre", "mal"); drop_bag(b.pos, left, b.n)
	else: Game.toast.emit("Ramassé : %s" % b.n, "info")
func _bags_set(d: Dictionary) -> void:
	_next = d.next
	for id in d.l: bags[id] = d.l[id].duplicate(true); _bag_node(bags[id])
func _expire(_h: int) -> void:
	if not Net.is_host(): return
	for id in bags.keys(): if Game.total_hours() - bags[id].t > BAG_LIFE: Net.op("bag_gone", {"id": id})
## Rayon sur les sacs et les amis a terre.
func ray(from: Vector3, dir: Vector3, dist: float) -> Dictionary:
	var best := {}
	for id in bags:
		var h := _sphere(from, dir, dist, bags[id].pos + Vector3.UP * .22, .38)
		if h >= 0 and (best.is_empty() or h < best.dist): best = {"kind": "sac", "id": id, "name": bags[id].n, "pos": from + dir * h, "dist": h}
	for id in avatars:
		var a: Node3D = avatars[id]
		if not a.dead: continue
		var h := _sphere(from, dir, dist, a.pos + Vector3.UP * .4, .9)
		if h >= 0 and (best.is_empty() or h < best.dist): best = {"kind": "allie", "peer": id, "name": a.nom, "pos": from + dir * h, "dist": h}
	return best
static func _sphere(o: Vector3, d: Vector3, dist: float, c: Vector3, r: float) -> float:
	var m := c - o; var t := m.dot(d)
	if t < 0 or t - r > dist or m.length_squared() - t * t > r * r: return -1.0
	return maxf(0, t - sqrt(r * r - (m.length_squared() - t * t)))
