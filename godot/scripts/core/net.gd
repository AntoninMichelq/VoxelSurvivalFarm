extends Node
## Multijoueur ENet, l'hote fait autorite. En solo le meme chemin sert, sans reseau.
## Toute modification PARTAGEE du monde passe par une operation : Net.op("nom", {donnees}).
##   client -> hote : check.call(op, peer) -> bool (peut completer op, ex. tirage du butin) -> apply.call(op) chez tous.
signal joined(id: int); signal left(id: int); signal connected; signal failed(why: String); signal chat(from: String, text: String)
signal fait(n: String, d: Dictionary) ## operation acceptee par l'hote et appliquee ici (d.by : son auteur)
const PORT := 24545; const MAX := 8
## Ce qu'un invite peut demander, avec un exemple de chaque champ (« ? » : facultatif). Le reste est reserve a l'hote.
const V := Vector3.ZERO; const C := Vector4i.ZERO
const FORMES := {
	"bag_add": {"pos": V, "items": [], "n": ""}, "bag_take": {"id": 0}, "hit": {"id": 0, "dmg": 0.0, "from": V, "why": "", "loot": 0.0, "crit": false},
	"harvest": {"id": 0, "tool": "", "tier": 0, "power": 0.0, "bonus": 0.0}, "dig": {"x": 0.0, "z": 0.0, "r": 0.0, "d": 0.0},
	"place": {"b": "", "pos": V, "rot": 0.0, "g?": 0, "c?": C, "sur?": 0, "sk": 0.0, "pay?": {}, "obj?": false, "sks?": [], "t?": 0}, "deplace_b": {"id": 0, "pos": V, "rot": 0.0, "g?": 0, "c?": C, "sur?": 0},
	"plan": {"l": [], "pos": V, "rot": 0.0, "pay": {}, "sks": [], "sk": 0.0}, "ameliore": {"id": 0, "b": "", "pay": {}, "sks": [], "sk": 0.0}, "repare": {"ids": [], "pay": {}}, "peint": {"id": 0, "i": 0}, "annule": {}, "ecrit": {"id": 0, "t": ""},
	"remove": {"id": 0}, "door": {"id": 0}, "fuel": {"id": 0, "n": 0}, "load": {"id": 0, "n": 0}, "compost_add": {"id": 0, "item": "", "n": 0}, "compost_take": {"id": 0}, "arme": {"id": 0}, "assoit": {"id?": 0}, "board": {"id": 0, "on": false},
	"store": {"id": 0, "it": {}, "to": 0}, "take": {"id": 0, "i": 0, "n": 0, "want": ""}, "shift": {"id": 0, "i": 0, "to?": 0, "want?": ""}, "bed": {"id": 0}, "sleep": {"id": 0}, "wake": {},
	"till": {"x": 0, "z": 0}, "plant": {"x": 0, "z": 0, "crop": "", "sk": 0.0}, "water": {"x": 0, "z": 0, "big": false}, "fertilize": {"x": 0, "z": 0}, "harvest_crop": {"x": 0, "z": 0, "sk": 0.0}, "weed": {"x": 0, "z": 0},
	"sell": {"id": "", "n": 0, "sk": 0.0}, "buy": {"id": "", "n": 0}, "order": {"i": 0}, "nest_feed": {"id": 0, "item": "", "n": 0}, "nest_take": {"id": 0}, "nest_pet": {"id": 0},
	"nourrit": {"id": 0, "item": "", "trust": 0.0, "tame": 0, "fx": {}}, "assomme": {"id": 0, "torp": 0.0}, "entrave": {"id": 0, "t": 0.0}, "ordonne": {"cids": [], "o": "", "cible": 0, "poste": V, "max": 0, "fx": {}}, "nomme": {"cid": 0, "nom": ""},
	"selle_": {"cid": 0, "item": ""}, "monte_": {"cid": 0, "on": false}, "relache": {"cid": 0}, "savoirs": {"fx": {}}, "soigne": {"cid": 0, "item": ""}, "coup_monture": {"cid": 0, "genre": "", "dir": V}}
var players := {} ## id -> {nom}
var online := false
var _ops := {}
var _udp := PacketPeerUDP.new(); var _beacon := 0.0; var _cherche := false; var found := {} ## ip -> {nom, joueurs, t}
func _ready() -> void:
	multiplayer.peer_connected.connect(func(id): if multiplayer.is_server(): _chasse(id, 15.0)) # celui qui ne se presente jamais
	multiplayer.peer_disconnected.connect(_gone)
	multiplayer.connected_to_server.connect(func(): patience(1); _hello.rpc_id(1, Settings.v.nom, Game.VERSION))
	multiplayer.connection_failed.connect(func(): close(); failed.emit("Connexion impossible. Vérifie l'adresse et le pare-feu."))
	multiplayer.server_disconnected.connect(func(): close(); failed.emit("L'hôte a quitté la partie."))
func me() -> int: return multiplayer.get_unique_id() if online else 1
func is_host() -> bool: return not online or multiplayer.is_server()
func host() -> bool:
	var p := ENetMultiplayerPeer.new()
	if p.create_server(PORT, MAX + 2) != OK: return false # trois places de trop, pour repondre « c'est complet »
	multiplayer.multiplayer_peer = p; online = true; players = {1: {"nom": Settings.v.nom}}
	return true
func solo() -> void: online = false; players = {1: {"nom": Settings.v.nom}}
func join(ip: String) -> bool:
	var p := ENetMultiplayerPeer.new()
	if p.create_client(ip.strip_edges(), PORT) != OK: return false
	multiplayer.multiplayer_peer = p; online = true; players = {}
	return true
func close() -> void:
	if multiplayer.multiplayer_peer is ENetMultiplayerPeer: multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new(); online = false; players = {}
## Silence tolere avant de croire l'autre parti : une minute pendant le chargement (l'image peut se figer), 10 a 20 s une fois en jeu.
func patience(id: int, en_jeu := false) -> void:
	if not online or not multiplayer.get_peers().has(id): return
	var p: ENetPacketPeer = multiplayer.multiplayer_peer.get_peer(id)
	if en_jeu: p.set_timeout(16, 8000, 12000)
	else: p.set_timeout(32, 60000, 60000)
@rpc("any_peer", "reliable") func _hello(nom: String, ver: String) -> void:
	if not multiplayer.is_server(): return
	var id := multiplayer.get_remote_sender_id(); var why := ""
	if players.has(id): return
	nom = nom.replace("\n", " ").strip_edges().left(20); if nom == "": nom = "Survivant"
	for q in players.keys(): if q != 1 and players[q].nom == nom and Game.players_root and Game.players_root.silence(q) > 3.0: _coupe(q); _gone(q) # il revient apres un plantage : son double s'efface
	if ver != Game.VERSION: why = "Ton ami a la version %s du jeu et toi la %s : il faut la même." % [Game.VERSION, ver.left(12)]
	elif players.size() >= MAX: why = "La partie est complète : %d joueurs au plus." % MAX
	if why != "": _refuse.rpc_id(id, why); _chasse(id, 2.0); return
	players[id] = {"nom": _unique(nom)}; patience(id)
	_welcome.rpc_id(id, var_to_bytes(Save.snapshot(false)).compress(FileAccess.COMPRESSION_GZIP), players)
	for p in players: if p != 1 and p != id: _roster.rpc_id(p, players)
	joined.emit(id)
func _unique(nom: String) -> String: ## deux joueurs du meme nom partageraient leur lit
	var pris := players.values().map(func(p): return p.nom.to_lower()); var r := nom; var n := 2
	while r.to_lower() in pris: r = "%s %d" % [nom.left(17), n]; n += 1
	return r
func _chasse(id: int, delai: float) -> void: ## coupe la ligne d'un inconnu ou d'un refuse
	get_tree().create_timer(delai).timeout.connect(func(): if multiplayer.get_peers().has(id) and not players.has(id): _coupe(id))
func _coupe(id: int) -> void: (multiplayer as SceneMultiplayer).disconnect_peer(id) # plus rien ne lui est envoye
@rpc("authority", "reliable") func _refuse(why: String) -> void: close(); failed.emit(why)
@rpc("authority", "reliable") func _welcome(data: PackedByteArray, pl: Dictionary) -> void:
	players = pl
	Game.pending = bytes_to_var(data.decompress_dynamic(64_000_000, FileAccess.COMPRESSION_GZIP))
	connected.emit()
	for p in players: if p != me(): joined.emit(p)
	if players.has(me()) and players[me()].nom != Settings.v.nom: Game.toast.emit("Ici, tu t'appelles %s" % players[me()].nom, "info")
@rpc("authority", "reliable") func _roster(pl: Dictionary) -> void:
	for p in players.keys(): if not pl.has(p): _gone(p)
	for p in pl: if not players.has(p): players[p] = pl[p]; joined.emit(p)
func _gone(id: int) -> void:
	if players.erase(id): left.emit(id)
# --- operations
func register_op(n: String, check: Callable, apply: Callable) -> void: _ops[n] = [check, apply]
func op(n: String, d: Dictionary) -> void:
	if is_host(): _run(n, d, me())
	else: _ask.rpc_id(1, n, d)
@rpc("any_peer", "reliable") func _ask(n: String, d: Dictionary) -> void:
	var p := multiplayer.get_remote_sender_id(); var o: Variant = propre(n, d) if multiplayer.is_server() and players.has(p) else null
	if o != null: _run(n, o, p)
## L'operation d'un invite remise en forme : champs connus, du bon type, nombres finis. null si elle ne vaut rien.
static func propre(n: String, d: Dictionary) -> Variant:
	if not FORMES.has(n): return null
	var r := {}
	for k: String in FORMES[n]:
		var c := k.trim_suffix("?"); var v: Variant = d.get(c); var t := typeof(FORMES[n][k])
		if not d.has(c) and c != k: continue
		if v is StringName: v = String(v)
		if t in [TYPE_INT, TYPE_FLOAT] and typeof(v) in [TYPE_INT, TYPE_FLOAT] and _sain(v): v = type_convert(v, t)
		if typeof(v) != t or not _sain(v): return null
		r[c] = v
	return r
static func _sain(v: Variant, fond := 0) -> bool:
	match typeof(v):
		TYPE_NIL, TYPE_BOOL, TYPE_VECTOR4I: return true
		TYPE_INT: return absi(v) < 1 << 52
		TYPE_FLOAT: return absf(v) < 1e7
		TYPE_STRING, TYPE_STRING_NAME: return v.length() <= 400
		TYPE_VECTOR3: return v.length() < 1e6
		TYPE_ARRAY: return fond < 6 and v.size() <= 400 and v.all(func(e): return _sain(e, fond + 1))
		TYPE_DICTIONARY: return fond < 6 and v.size() <= 60 and _sain(v.keys(), fond + 1) and _sain(v.values(), fond + 1)
	return false
func _run(n: String, d: Dictionary, peer: int) -> void:
	if not _ops.has(n): return
	d["by"] = peer
	if _ops[n][0].is_valid() and not _ops[n][0].call(d, peer): return
	if online: _do.rpc(n, d)
	_ops[n][1].call(d); fait.emit(n, d)
@rpc("authority", "reliable") func _do(n: String, d: Dictionary) -> void:
	if Game.running and _ops.has(n): _ops[n][1].call(d); fait.emit(n, d) # avant l'instantane de l'hote, rien ne nous concerne
# --- effets sur UN joueur, appeles par l'hote
func give(peer: int, items: Dictionary, xp := 0, gold := 0) -> void:
	if peer == me(): _give(items, xp, gold)
	elif players.has(peer): _give.rpc_id(peer, items, xp, gold)
@rpc("authority", "reliable") func _give(items: Dictionary, xp: int, gold: int) -> void:
	if Game.player: Game.player.receive(items, xp, gold)
func hurt(peer: int, dmg: float, from: Vector3, knock := 0.0, why := "") -> void:
	if peer == me(): _hurt(dmg, from, knock, why)
	elif players.has(peer): _hurt.rpc_id(peer, dmg, from, knock, why)
@rpc("authority", "reliable") func _hurt(dmg: float, from: Vector3, knock: float, why: String) -> void:
	if Game.player: Game.player.hurt(dmg, from, knock, why)
## evenement libre vers un joueur : Game.event.emit(n, d) chez lui
func event(peer: int, n: String, d := {}) -> void:
	if peer == me(): Game.event.emit(n, d)
	elif players.has(peer): _event.rpc_id(peer, n, d)
@rpc("authority", "reliable") func _event(n: String, d: Dictionary) -> void: Game.event.emit(n, d)
func say(t: String) -> void:
	t = t.strip_edges().left(200)
	if t == "": return
	if online: _say.rpc(t)
	chat.emit(players[me()].nom if players.has(me()) else Settings.v.nom, t)
@rpc("any_peer", "reliable") func _say(t: String) -> void:
	var p := multiplayer.get_remote_sender_id()
	if players.has(p): chat.emit(players[p].nom, t.replace("\n", " ").left(200))
# --- parties visibles sur le reseau local
func search(on: bool) -> void:
	_udp.close(); found.clear(); _cherche = on
	if on: _udp.bind(PORT + 1)
func _process(dt: float) -> void:
	_beacon -= dt
	if online and multiplayer.is_server() and _beacon <= 0:
		_beacon = 2.0
		var u := PacketPeerUDP.new(); u.set_broadcast_enabled(true); u.set_dest_address("255.255.255.255", PORT + 1)
		u.put_packet(JSON.stringify({"vsf": Game.VERSION, "nom": Settings.v.nom, "joueurs": players.size(), "partie": Game.slot}).to_utf8_buffer())
	if _cherche and not _udp.is_bound() and Engine.get_process_frames() % 90 == 0: _udp.bind(PORT + 1) # port tenu par une autre fenetre du jeu : on reessaie
	while _udp.is_bound() and _udp.get_available_packet_count() > 0:
		var s := _udp.get_packet().get_string_from_utf8(); var ip := _udp.get_packet_ip(); var d = JSON.parse_string(s)
		if d is Dictionary and d.has("vsf"): found[ip] = {"nom": str(d.get("nom", "?")).left(20), "joueurs": int(d.get("joueurs", 1)), "partie": str(d.get("partie", "")).left(28), "ver": str(d.vsf).left(12), "t": Time.get_ticks_msec()}
