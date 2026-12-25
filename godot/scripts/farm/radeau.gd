extends Node
## Radeau : le premier monte pilote, les autres sont passagers.
## Cote joueur : tant que mounted() != 0, se placer chaque image a seat() et appeler drive(gaz, barre, dt) (gaz -1..1, barre -1..1 : droite positive). exit() pour descendre.
const PLACES := [Vector3(0, 0.42, 0.9), Vector3(-0.6, 0.42, -0.5), Vector3(0.6, 0.42, -0.5), Vector3(0, 0.42, -1.2)]
const VMAX := 6.5
var s: Node3D
var _v := 0.0; var _rot := 0.0; var _mien := 0; var _env := 0.0; var _cible := {}; var _t := 0.0

func inscrire() -> void: Net.register_op("board", _chk_board, _app_board)
func enter(id: int) -> void: if _mien == 0: Net.op("board", {"id": id, "on": true})
func exit() -> void: if _mien: Net.op("board", {"id": _mien, "on": false})
func mounted() -> int: return _mien
func is_pilot() -> bool: return _mien != 0 and s.structures[_mien].data.crew[0] == Net.me()
func seat(peer := 0) -> Transform3D: ## place du joueur, en coordonnees du monde
	if peer == 0: peer = Net.me()
	for id in ([_mien] if peer == Net.me() else s.structures.keys()):
		if not s.structures.has(id): continue
		var i: int = s.structures[id].data.get("crew", []).find(peer)
		if i >= 0: return s.node(id).global_transform * Transform3D(Basis(), PLACES[i])
	return Transform3D.IDENTITY
func speed() -> float: return _v
func _chk_board(d: Dictionary, peer: int) -> bool:
	var st: Dictionary = s.structures.get(d.get("id", 0), {})
	if st.is_empty() or not st.data.has("crew"): return false
	var c: Array = st.data.crew.duplicate()
	if d.get("on", false):
		if c.has(peer) or c.size() >= PLACES.size() or not s.a_portee(peer, st.pos): return false
		c.append(peer)
	else: c.erase(peer)
	d.crew = c; return true
func _app_board(d: Dictionary) -> void:
	if not s.structures.has(d.id): return
	s.structures[d.id].data.crew = d.crew
	if d.crew.has(Net.me()):
		if _mien == 0: _mien = d.id; _v = 0.0; _rot = 0.0; s.son("nage", s.structures[d.id].pos, 2.0); s.son("pas_plancher", s.structures[d.id].pos); Game.event.emit("raft", {"id": d.id, "on": true})
	elif _mien == d.id: _descend(d.id)
func _descend(id: int) -> void: _mien = 0; Game.event.emit("raft", {"id": id, "on": false})
func parti(peer: int) -> void: ## hote : un joueur a quitte la partie
	for id in s.structures:
		var c: Array = s.structures[id].data.get("crew", [])
		if c.has(peer): c = c.duplicate(); c.erase(peer); Net.op("board", {"id": id, "crew": c, "on": false})
func drive(gaz: float, barre: float, dt: float) -> void:
	if not is_pilot(): return
	var st: Dictionary = s.structures[_mien]; var n: Node3D = s.node(_mien)
	_v = move_toward(_v, clampf(gaz, -0.4, 1.0) * VMAX, dt * (2.6 if absf(gaz) > 0.05 else 1.2)); _rot = move_toward(_rot, -clampf(barre, -1, 1) * 0.9, dt * 1.8)
	var y: float = n.rotation.y + _rot * dt * clampf(0.35 + absf(_v) / 4.0, 0.0, 1.0); var av := -Basis(Vector3.UP, y).z; var p: Vector3 = st.pos + av * _v * dt
	for k in [-1.0, 0.0, 1.0]: # echouage : la proue doit rester sur l'eau
		var q: Vector3 = p + av * 1.6 * (1.0 if _v >= 0 else -1.0) + Basis(Vector3.UP, y).x * k * 1.0
		if s.h(q.x, q.z) > -0.35: p = st.pos; _v = 0.0; break
	s.deplace(_mien, p, y); _env -= dt
	if _env <= 0: _env = 0.07; if Net.online: _bouge.rpc(_mien, p, y)
@rpc("any_peer", "unreliable_ordered") func _bouge(id: int, p: Vector3, y: float) -> void:
	var st: Dictionary = s.structures.get(id, {}); var q := multiplayer.get_remote_sender_id()
	if st.is_empty() or st.data.get("crew", []).is_empty() or st.data.crew[0] != q or not p.is_finite() or p.distance_to(st.pos) > 12.0: return
	s.deplace(id, p, y)
func _process(dt: float) -> void:
	_t += dt
	if _mien and not s.structures.has(_mien): _descend(_mien)
	for id in _flotte():
		var st: Dictionary = s.structures[id]; var n: Node3D = s.node(id); var mien: bool = id == _mien and is_pilot()
		var p: Vector3 = st.pos + Vector3(0, sin(_t * 1.3 + id) * 0.045, 0)
		n.position = p if mien or n.position.distance_to(p) > 9.0 else n.position.lerp(p, minf(1.0, dt * 9.0))
		n.rotation = Vector3(sin(_t * 0.9 + id) * 0.018, st.rot if mien else lerp_angle(n.rotation.y, st.rot, minf(1.0, dt * 8.0)), cos(_t * 1.1 + id) * 0.02)
var _liste := []
func _flotte() -> Array:
	if Engine.get_process_frames() % 30 == 0 or _liste.any(func(i): return not s.structures.has(i)): _liste = s.structures.keys().filter(func(i): return s.structures[i].b == "radeau")
	return _liste
