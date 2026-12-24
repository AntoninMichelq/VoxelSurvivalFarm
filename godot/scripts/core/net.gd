extends Node
## Multijoueur ENet, l'hote fait autorite. En solo le meme chemin sert, sans reseau.
## Toute modification PARTAGEE du monde passe par une operation : Net.op("nom", {donnees}).
##   client -> hote : check.call(op, peer) -> bool (peut completer op, ex. tirage du butin) -> apply.call(op) chez tous.
signal joined(id: int); signal left(id: int); signal connected; signal failed(why: String); signal chat(from: String, text: String)
const PORT := 24545; const MAX := 8
var players := {} ## id -> {nom}
var online := false
var _ops := {}
var _udp := PacketPeerUDP.new(); var _beacon := 0.0; var _cherche := false; var found := {} ## ip -> {nom, joueurs, t}
func _ready() -> void:
	multiplayer.peer_connected.connect(func(id): if multiplayer.is_server(): pass)
	multiplayer.peer_disconnected.connect(_gone)
	multiplayer.connected_to_server.connect(func(): _hello.rpc_id(1, Settings.v.nom, Game.VERSION))
	multiplayer.connection_failed.connect(func(): close(); failed.emit("Connexion impossible. Vérifie l'adresse et le pare-feu."))
	multiplayer.server_disconnected.connect(func(): close(); failed.emit("L'hôte a quitté la partie."))
func me() -> int: return multiplayer.get_unique_id() if online else 1
func is_host() -> bool: return not online or multiplayer.is_server()
func host() -> bool:
	var p := ENetMultiplayerPeer.new()
	if p.create_server(PORT, MAX - 1) != OK: return false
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
@rpc("any_peer", "reliable") func _hello(nom: String, ver: String) -> void:
	if not multiplayer.is_server(): return
	var id := multiplayer.get_remote_sender_id()
	if ver != Game.VERSION: _refuse.rpc_id(id, "Ton ami a la version %s du jeu et toi la %s : il faut la même." % [Game.VERSION, ver.left(12)]); return
	players[id] = {"nom": nom.left(20)}
	_welcome.rpc_id(id, var_to_bytes(Save.snapshot(false)).compress(FileAccess.COMPRESSION_GZIP), players)
	for p in players: if p != 1 and p != id: _roster.rpc_id(p, players)
	joined.emit(id)
@rpc("authority", "reliable") func _refuse(why: String) -> void: close(); failed.emit(why)
@rpc("authority", "reliable") func _welcome(data: PackedByteArray, pl: Dictionary) -> void:
	players = pl
	Game.pending = bytes_to_var(data.decompress_dynamic(64_000_000, FileAccess.COMPRESSION_GZIP))
	connected.emit()
	for p in players: if p != me(): joined.emit(p)
@rpc("authority", "reliable") func _roster(pl: Dictionary) -> void:
	for p in pl: if not players.has(p): players[p] = pl[p]; joined.emit(p)
func _gone(id: int) -> void:
	if players.erase(id): left.emit(id)
# --- operations
func register_op(n: String, check: Callable, apply: Callable) -> void: _ops[n] = [check, apply]
func op(n: String, d: Dictionary) -> void:
	if is_host(): _run(n, d, me())
	else: _ask.rpc_id(1, n, d)
@rpc("any_peer", "reliable") func _ask(n: String, d: Dictionary) -> void:
	if multiplayer.is_server() and players.has(multiplayer.get_remote_sender_id()): _run(n, d, multiplayer.get_remote_sender_id())
func _run(n: String, d: Dictionary, peer: int) -> void:
	if not _ops.has(n): return
	d["by"] = peer
	if _ops[n][0].is_valid() and not _ops[n][0].call(d, peer): return
	if online: _do.rpc(n, d)
	_ops[n][1].call(d)
@rpc("authority", "reliable") func _do(n: String, d: Dictionary) -> void:
	if _ops.has(n): _ops[n][1].call(d)
# --- effets sur UN joueur, appeles par l'hote
func give(peer: int, items: Dictionary, xp := 0, gold := 0) -> void:
	if peer == me(): _give(items, xp, gold)
	else: _give.rpc_id(peer, items, xp, gold)
@rpc("authority", "reliable") func _give(items: Dictionary, xp: int, gold: int) -> void:
	if Game.player: Game.player.receive(items, xp, gold)
func hurt(peer: int, dmg: float, from: Vector3, knock := 0.0, why := "") -> void:
	if peer == me(): _hurt(dmg, from, knock, why)
	else: _hurt.rpc_id(peer, dmg, from, knock, why)
@rpc("authority", "reliable") func _hurt(dmg: float, from: Vector3, knock: float, why: String) -> void:
	if Game.player: Game.player.hurt(dmg, from, knock, why)
## evenement libre vers un joueur : Game.event.emit(n, d) chez lui
func event(peer: int, n: String, d := {}) -> void:
	if peer == me(): Game.event.emit(n, d)
	else: _event.rpc_id(peer, n, d)
@rpc("authority", "reliable") func _event(n: String, d: Dictionary) -> void: Game.event.emit(n, d)
func say(t: String) -> void:
	t = t.strip_edges().left(200)
	if t == "": return
	if online: _say.rpc(t)
	chat.emit(Settings.v.nom, t)
@rpc("any_peer", "reliable") func _say(t: String) -> void: chat.emit(players.get(multiplayer.get_remote_sender_id(), {"nom": "?"}).nom, t.left(200))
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
