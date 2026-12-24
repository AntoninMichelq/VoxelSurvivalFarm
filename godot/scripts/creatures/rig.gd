class_name CreatureRig
extends Node3D
## Charge un modele de creature (ou le joueur) et l'anime en procedural : pas en cinematique inverse
## cales sur la vitesse, regard, machoire, queue a retard, ailes, nage, attaques, chute.
## Origine : au sol entre les pieds (marcheurs, oiseaux poses), au centre du corps (en vol, dans l'eau). Avant = -Z.

signal step(pos: Vector3, side: int)      ## un pied touche le sol
signal attack_hit(type: String)           ## instant de l'impact d'une attaque
signal died_down                          ## le corps vient de toucher le sol

const G := 9.81
const ALIAS := {"headbutt": "horn", "tir": "bow", "estoc": "stab", "coup": "swing"}
const DUREE := {"bite": .62, "tail": .95, "horn": .75, "claw": .60, "stomp": 1.25, "leap": .80, "spit": .70, "charge": .75, "swing": .42, "stab": .36, "bow": .70, "punch": .34, "use": .45, "grab": .9, "shake": .5, "scrape": 1.0}

class Leg:
	var a: Node3D; var b: Node3D; var c: Node3D      # cuisse, jambe, pied (ou null)
	var hip: Vector3; var foot: Vector3              # hanche (repere du corps) et appui au repos (repere du rig)
	var la: float; var lb: float; var pa: float; var pb: float; var pc0 := 0.0; var side: float
	var ank: Vector3                                 # cheville par rapport a l'appui
	var toe := 0.0; var ux := 0.0; var f0: Vector3; var wide := false # longueur des doigts devant l'appui ; ecart lateral et place du pied vus de la hanche ; patte de reptile, ecartee du corps
	var off := 0.0; var off_run := 0.0; var front := false; var x := 0
	var ra := 0.0; var rb := 0.0; var rc := 0.0; var rz := 0.0; var down := true; var gy := 0.0

var speed := 0.0                          ## vitesse reelle au sol, dans l'air ou dans l'eau (m/s)
var state := "idle"                       ## idle alert walk run charge attack roar swim fly glide sleep eat stagger dead jump crouch sit
var look := Vector3.INF                   ## cible mondiale du regard
var move_dir := Vector2(0, -1)            ## direction locale du deplacement (x, z) : pas chasses, marche arriere
var crouch := false                       ## joueur accroupi
var lod := -1                             ## -1 : automatique selon la camera ; 0 complet .. 3 minimal
var rank := 0                             ## rang impose par la foule : 0 a chaque image .. 3 rarement
var ground := Callable()                  ## facultatif : func(x, z) -> float, hauteur du sol, pour poser chaque pied
var kind := ""
var model: Node3D

var _plan := 0                            # 0 bipede, 1 quadrupede, 2 volant, 3 reptile marin, 4 poisson, 5 humain
var _n := {}; var _legs: Array[Leg] = []; var _H := 1.0; var _hip := 1.0; var _dmax := .5; var _size := 1.0; var _reach := 1.0; var _hv := 0.0; var _drop := 0.0; var _belly := 0.0; var _hlen := 1.0; var _lift := 0.0; var _dos := false ## ventre au-dessus du sol, longueur cou-tete, redressement qui garde la tete hors du sol, meurt sur le dos
var _body: Node3D; var _neck: Node3D; var _neck2: Node3D; var _head: Node3D; var _jaw: Node3D
var _tail: Array[Node3D] = []; var _tr := PackedFloat32Array(); var _arm: Array[Node3D] = [null, null]; var _fore: Array[Node3D] = [null, null]
var _wing: Array[Node3D] = [null, null]; var _wtip: Array[Node3D] = [null, null]; var _fin: Array[Node3D] = []
var _b0: Vector3; var _legh := 0.0; var _hand: Node3D; var _dodo := false; var _ptero := false; var _colibri := false
var _def := {}; var _main := "bite"; var _horned := false; var _wader := false; var _long := false ## lus dans creatures.json
var _corps := ""; var _insect := false; var _side := 0.0; var _nk := 0.0 ## corps hors norme : serpent, reptile, crabe, insecte, scorpion, mille, meduse, recule, raie, dresse, anguille, papillon, libellule
var _t := 0.0; var _ph := 0.0; var _acc := 0.0; var _tick := 0; var _lod := 0; var _lodt := 0.0; var _seed := 0.0
var _v := 0.0; var _run := 0.0; var _move := 0.0; var _yaw0 := 0.0; var _turn := 0.0; var _pos0 := Vector3.INF; var _vy := 0.0
var _ly := 0.0; var _lp := 0.0; var _jh := 0.0; var _jx := 0.0
var _wsleep := 0.0; var _weat := 0.0; var _wroar := 0.0; var _wstag := 0.0; var _wswim := 0.0; var _wfly := 0.0; var _wglide := 0.0; var _wjump := 0.0; var _wcharge := 0.0; var _wcrouch := 0.0; var _wsit := 0.0; var _wdive := 0.0; var _sc := 1.0; var _holding := false
var _atype := ""; var _at := 1.0; var _adur := .6; var _ahit := true; var _aside := 1.0; var _pstate := ""; var _roart := 0.0; var _breath := 0.0; var _wamb := 0.0; var _winh := 0.0; var _wexh := 0.0; var _shk := 0.0; var _scr := 0.0
var _dead := -1.0; var _dside := 1.0; var _thud := false; var _jolt := 0.0; var _joltv := 0.0; var _flash := 0.0; var _mat: ShaderMaterial; var _shared: Material
var _mesh_hi: Array[Mesh] = []; var _mesh_lo: Array[Mesh] = []; var _mi: Array[MeshInstance3D] = []; var _lo := false; var _sh := true

func setup(k: String) -> void:
	if model: model.queue_free()
	kind = k; _n.clear(); _legs.clear(); _tail.clear(); _fin.clear(); _mi.clear(); _mesh_hi.clear(); _mesh_lo.clear(); _mat = null
	_dead = -1.0; _lo = false; _hand = null; _pos0 = Vector3.INF; _arm = [null, null]; _fore = [null, null]; _wing = [null, null]; _wtip = [null, null]
	_seed = randf() * 100.0; _t = _seed; _ph = randf(); _tick = randi() % 60
	model = Models.instance("creatures/" + k)
	if k != "joueur": # sans parametres par instance : leur reserve est comptee (256 pieces en OpenGL) et une centaine de betes l'epuiserait
		for m: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false): m.material_override = _robe()
	add_child(model)
	for m: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		_n[String(m.name)] = m; _mi.append(m); _mesh_hi.append(m.mesh); _shared = m.material_override
	_body = _n.get("body"); _neck = _n.get("neck"); _neck2 = _n.get("neck2"); _head = _n.get("head"); _jaw = _n.get("jaw")
	if _body == null: _body = model
	for i in range(1, 5):
		if _n.has("tail%d" % i): _tail.append(_n["tail%d" % i])
	_tr.resize(_tail.size() * 2 + 2); _tr.fill(0.0)
	for s in 2:
		var l: String = "LR"[s]
		_arm[s] = _n.get("arm_" + l); _fore[s] = _n.get("fore_" + l); _wing[s] = _n.get("wing_" + l); _wtip[s] = _n.get("wtip_" + l)
		for q in "fb":
			if _n.has("fin_%s%s" % [q, l]): _fin.append(_n["fin_%s%s" % [q, l]])
	_plan = 0
	if _n.has("leg_fL"): _plan = 1
	elif _n.has("wing_L"): _plan = 2
	elif _n.has("fin_bL"): _plan = 3
	elif _n.has("fin_fL"): _plan = 4
	elif _n.has("fore_L"): _plan = 5
	_def = Data.creatures.get(k, {}); _main = ALIAS.get(_def.get("coup", "bite"), _def.get("coup", "bite")); _horned = _main == "horn"; _wader = _def.get("echasse", false); _long = _plan == 1 and _neck2 != null
	_dodo = _plan == 2 and _def.get("k", "") == "biped"; _ptero = _n.has("wing_L") and _jaw != null and _neck != null and not _wader and not _dodo; _colibri = _def.get("vibre", false)
	_b0 = _body.position; _legh = 0.0
	_corps = _def.get("corps", ""); _insect = _corps in ["insecte", "crabe", "scorpion", "mille"]; _side = 0.0; move_dir = Vector2(0, -1)
	match _plan:
		0: _add_leg("thigh_L", "shin_L", "foot_L", 0.0, 0.0); _add_leg("thigh_R", "shin_R", "foot_R", .5, .5)
		2, 5:
			_add_leg("thigh_L", "shin_L", "", 0.0, 0.0); _add_leg("thigh_R", "shin_R", "", .5, .5)
		1:
			_add_leg("leg_bL", "low_bL", "", 0.0, 0.0); _add_leg("leg_fL", "low_fL", "", .22, .52); _add_leg("leg_bR", "low_bR", "", .5, .14); _add_leg("leg_fR", "low_fR", "", .72, .66)
	if _insect: # pattes en deux groupes opposes
		for l in _legs: l.off = .5 if l.front == (l.side > 0.0) else 0.0; l.off_run = l.off
	_hip = 0.0; var hmin := 1e9
	for l in _legs: _hip = maxf(_hip, l.hip.y + _b0.y - l.foot.y); hmin = minf(hmin, l.hip.y + _b0.y - l.foot.y)
	if _legs.is_empty(): _hip = 1.0
	_dmax = .50 * hmin if hmin < 1e8 else 1.0
	if _plan == 0: _dmax = .56 * hmin
	if _plan == 5: _dmax = .44 * hmin
	if _plan == 1: _dmax = .42 * hmin
	var tight := 1e9      # patte la moins pliable : fixe l'abaissement du bassin a l'ecart maximal
	for l in _legs:
		var v := l.hip.y + _b0.y - l.foot.y - l.ank.y; var q := (l.la + l.lb) / v
		if q < tight: tight = q; _reach = (l.la + l.lb) * .992; _hv = v
	if _plan == 2 and not _legs.is_empty(): _legh = -_legs[0].foot.y
	_drop = 0.0
	if _plan == 2:
		for l in _legs: l.foot.y = 0.0      # pose : le corps est remonte de _legh, l'appui est au sol
	var bb := AABB(); var first := true
	for m in _mi:
		var x := _rel(m) * m.get_aabb(); bb = x if first else bb.merge(x); first = false
	_size = maxf(bb.size.z, bb.size.x if _plan != 2 else bb.size.z); _H = _hip if _plan < 2 or _plan == 5 else _size
	_lift = 0.0; _hlen = _size * .3; _belly = _hip; _dos = false
	if _plan < 2 and _body is MeshInstance3D:
		var b := (_body as MeshInstance3D).get_aabb(); _belly = maxf(b.position.y + _b0.y, 0.0); _dos = _plan == 1 and _corps != "scorpion" and (_insect or b.size.x > b.size.y * (1.0 if _corps == "reptile" else 1.2))
		if _head is MeshInstance3D: _hlen = maxf(absf(_head.position.z) + (_head as MeshInstance3D).get_aabb().size.z * .6, .05)
	if k == "joueur": tint(Color(.20, .47, .44))
	_animate(0.0)

static var _peau: ShaderMaterial
func _robe() -> ShaderMaterial: ## materiau commun a toutes les betes
	if _peau == null:
		var s := Shader.new(); s.code = Models.mat.shader.code.replace("instance uniform", "uniform"); _peau = Models.mat.duplicate(); _peau.shader = s
	return _peau
func _rel(m: Node3D) -> Transform3D:
	var t := m.transform; var p := m.get_parent()
	while p != self and p is Node3D: t = p.transform * t; p = p.get_parent()
	return t

## Milieu des bouts de pattes d'un insecte, dans le repere du tibia.
static var _soles := {}
func _sole(n: String, m: MeshInstance3D) -> Vector3:
	var k := kind + n
	if not _soles.has(k):
		var b := m.get_aabb(); var o := Vector3.ZERO; var i := 0
		if m.mesh and m.mesh.get_surface_count() > 0:
			for v: Vector3 in m.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]: if v.y < b.position.y + b.size.y * .1 + .005: o += v; i += 1
		_soles[k] = o / i if i > 0 else b.get_center()
	return _soles[k]
func _add_leg(a: String, b: String, c: String, off: float, off_run: float) -> void:
	if not _n.has(a): return
	var l := Leg.new(); l.a = _n[a]; l.b = _n[b]; l.c = _n.get(c); l.off = off; l.off_run = off_run; l.x = _legs.size()
	l.hip = l.a.position; l.side = signf(l.hip.x); l.front = a.begins_with("leg_f")
	var knee := l.hip + l.b.position; var low: MeshInstance3D = l.c if l.c else l.b; var bx := low.get_aabb(); var an: Vector3
	if l.c:
		an = knee + l.c.position; l.foot = Vector3(an.x, 0, an.z + _b0.z - (an.y + _b0.y) * .85)
	else:
		an = knee + Vector3(0, bx.position.y, 0); an.z = l.hip.z if _plan != 2 else knee.z
		if _plan == 1: an.z = knee.z + bx.position.z + bx.size.z * .56
		if _plan == 5: an.z = knee.z
		l.foot = an + _b0
		if _plan == 1: # patte ecartee : la semelle n'est pas sous le genou
			if _insect: var so := _sole(b, low); an.x = knee.x + so.x; an.z = knee.z + so.z
			else: an.x += bx.get_center().x
			l.foot.x = an.x; l.foot.z = an.z + _b0.z
		if _plan == 1 or _plan == 5: l.foot.y = 0.0; an.y = -_b0.y
	l.ank = an + _b0 - l.foot; l.ux = an.x - l.hip.x; l.f0 = an - l.hip; l.wide = _plan == 1 and absf(l.ux) > .55 * absf(l.f0.y)
	if l.c: l.toe = maxf(0.0, l.foot.z - (an.z + _b0.z + bx.position.z))
	var va := knee - l.hip; var vb := an - knee
	l.la = Vector2(va.y, va.z).length(); l.lb = Vector2(vb.y, vb.z).length(); l.pa = atan2(va.z, va.y); l.pb = atan2(vb.z, vb.y)
	var d := an - l.hip; l.pc0 = 1.0 if wrapf(l.pa - atan2(d.z, d.y), -PI, PI) >= 0.0 else -1.0
	# sens du pli : genou vers l'avant (-Z), coude des pattes avant vers l'arriere
	if _plan == 5: l.pc0 = 1.0
	elif _plan == 1: l.pc0 = -1.0 if l.front else 1.0
	_legs.append(l)

# ------------------------------------------------------------------ commandes
## type : bite (devient corne, queue, griffes ou pietinement selon l'espece), tail, horn, charge, claw, stomp, leap, spit ;
## joueur : swing, stab, punch, bow, use. dur > 0 impose la duree.
func attack(type := "bite", dur := 0.0) -> void:
	if _dead >= 0.0: return
	type = ALIAS.get(type, type)
	if type == "roar": roar(1.6); return
	if _plan == 5 and not type in ["stab", "punch", "bow", "use"]: type = "swing"
	elif type == "bite" and _main == "stomp": type = "stomp"
	_atype = type; _adur = dur if dur > 0.0 else float(DUREE.get(type, .6)) * (1.0 if _plan == 5 else clampf(.75 + _H * .13, .8, 1.35)); _at = 0.0; _ahit = false; _aside = -_aside
func attacking() -> bool: return _at < 1.0
func roar(dur := 2.0) -> void: _roart = dur
## Inspiration avant un souffle ; l'expiration dure tant que state vaut "breath".
func inhale(dur: float, _hot := false) -> void: _breath = dur
func hurt_flash() -> void:
	_flash = 1.0; _joltv += 5.0 if _H < 2.0 else 3.0
	if _mat == null:
		_mat = (_shared as ShaderMaterial).duplicate() if _shared is ShaderMaterial else null
	if _mat:
		for m in _mi: m.material_override = _mat
		_mat.set_shader_parameter("flash", 1.0)
func die() -> void:
	if _dead >= 0.0: return
	_dead = 0.0; state = "dead"; _dside = 1.0 if randf() < .5 else -1.0; _thud = false; _at = 1.0; _roart = 0.0
func revive() -> void: _dead = -1.0; state = "idle"
## 0 ferme .. 1 grand ouvert, maintenu jusqu'au prochain appel
func open_jaw(x: float) -> void: _jx = clampf(x, 0.0, 1.0)
## Point d'attache de l'outil (main droite) : +Y suit le manche vers le haut, -Z est l'avant (tranchant) quand l'avant-bras est a l'horizontale.
func hand() -> Node3D:
	if _hand == null:
		var f: Node3D = _fore[1]
		if f == null: f = _arm[1] if _arm[1] else (_head if _head else self)
		_hand = Node3D.new(); _hand.name = "Main"; f.add_child(_hand)
		if _fore[1]: _hand.position = Vector3(-.008, -.300, -.030); _hand.basis = Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP)
	return _hand
## Teinte de la veste du joueur (parties teintables)
func tint(c: Color) -> void:
	for m in _mi: m.set_instance_shader_parameter("teinte", c)
func head_pos() -> Vector3: return _head.global_position if _head else global_position + Vector3(0, _H, 0)
func length() -> float: return _size
func height() -> float: return _H

# ------------------------------------------------------------------ boucle
func _process(dt: float) -> void:
	if model == null: return
	_acc += dt; _tick += 1; _lodt -= dt
	if _lodt <= 0.0: _lodt = .3 + randf() * .1; _pick_lod(); _sc = maxf(global_transform.basis.y.length(), .01); _holding = _hand != null and _hand.find_children("*", "MeshInstance3D", true, false).any(func(m: MeshInstance3D) -> bool: return m.mesh != null)
	var every: int = [1, 2, 4, 10][_lod]
	if _tick % every != 0: return
	var d := minf(_acc, .25); _acc = 0.0
	if _dead > 4.0 and _flash <= 0.0: return      # cadavre immobile
	_animate(d)

func _pick_lod() -> void:
	var l := lod; var d := 0.0
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam: d = cam.global_position.distance_to(global_position)
	if l < 0:
		var h := maxf(_size * .45, .5)
		l = 0 if d < 16.0 + 7.0 * h else (1 if d < 38.0 + 10.0 * h else (2 if d < 85.0 + 14.0 * h else 3))
		if cam and l < 2 and d > 3.0 * _size + 4.0 and not cam.is_position_in_frustum(global_position + Vector3(0, _H * .6, 0)): l = 2
	_lod = clampi(maxi(l, rank) if lod < 0 else l, 0, 3)
	var lo := d > 22.0 + 9.0 * _H if lod < 0 else lod >= 2
	if lo != _lo: _swap(lo)
	var sh := _lod < 3
	if sh != _sh:
		_sh = sh
		for m in _mi:
			if m.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sh else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## Maillage lointain : memes pieces en voxels deux fois plus gros
static var _lod_cache := {}
func _swap(lo: bool) -> void:
	_lo = lo
	if lo and _mesh_lo.is_empty():
		if not _lod_cache.has(kind):
			var t := {}; var ps: PackedScene = Models.scene("creatures/%s_lod1" % kind) if Models.has("creatures/%s_lod1" % kind) else null
			if ps:
				var n := ps.instantiate()
				for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false): t[String(m.name)] = m.mesh
				n.free()
			_lod_cache[kind] = t
		for i in _mi.size(): _mesh_lo.append(_lod_cache[kind].get(String(_mi[i].name), _mesh_hi[i]))
	for i in _mi.size(): _mi[i].mesh = _mesh_lo[i] if lo else _mesh_hi[i]

func _ap(a: float, b: float, k: float, dt: float) -> float: return lerpf(a, b, 1.0 - exp(-k * dt))

func _animate(dt: float) -> void:
	_t += dt
	var st := state
	if st == "dead" and _dead < 0.0: die()
	if st != _pstate:
		if st == "attack" and _at >= 1.0: attack()
		_pstate = st
	if _flash > 0.0:
		_flash = maxf(0.0, _flash - dt * 5.0)
		if _mat:
			_mat.set_shader_parameter("flash", _flash)
			if _flash <= 0.0:
				for m in _mi: m.material_override = _shared
	_joltv += (-_jolt * 160.0 - _joltv * 14.0) * minf(dt, .03); _jolt += _joltv * minf(dt, .03)
	# vitesse de rotation et verticale mesurees
	if is_inside_tree() and dt > 0.0:
		var y := global_rotation.y; var p := global_position
		if _pos0 != Vector3.INF:
			_turn = _ap(_turn, clampf(wrapf(y - _yaw0, -PI, PI) / dt, -4.0, 4.0), 7.0, dt); _vy = _ap(_vy, clampf((p.y - _pos0.y) / dt, -12.0, 12.0), 6.0, dt)
		_yaw0 = y; _pos0 = p
	_v = _ap(_v, absf(speed) / _sc, 9.0, dt)
	_move = _ap(_move, 1.0 if _v > .08 else 0.0, 9.0, dt)
	var fr := _v * _v / (G * _hip)
	_run = _ap(_run, smoothstep(.35, 1.1, fr), 6.0, dt)
	_wsleep = _ap(_wsleep, 1.0 if st == "sleep" else 0.0, 2.5, dt); _weat = _ap(_weat, 1.0 if st == "eat" else 0.0, 4.0, dt)
	_roart = maxf(0.0, _roart - dt); _wroar = _ap(_wroar, 1.0 if st == "roar" or _roart > 0.0 else 0.0, 7.0, dt)
	_wstag = _ap(_wstag, 1.0 if st == "stagger" else 0.0, 9.0, dt); _wswim = _ap(_wswim, 1.0 if st == "swim" else 0.0, 5.0, dt)
	_wjump = _ap(_wjump, 1.0 if st == "jump" else 0.0, 11.0, dt); _wcharge = _ap(_wcharge, 1.0 if st == "charge" else 0.0, 6.0, dt); _wcrouch = _ap(_wcrouch, 1.0 if st == "crouch" or crouch else 0.0, 10.0, dt)
	_wsit = _ap(_wsit, 1.0 if st in ["sit", "ride"] else 0.0, 9.0, dt)
	_breath = maxf(0.0, _breath - dt); _wamb = _ap(_wamb, 1.0 if st == "ambush" else 0.0, 3.0, dt); _winh = _ap(_winh, 1.0 if st == "breath" and _breath > 0.0 else 0.0, 5.0, dt); _wexh = _ap(_wexh, 1.0 if st == "breath" and _breath <= 0.0 else 0.0, 12.0, dt)
	var env := smoothstep(0.0, .12, _at) * (1.0 - smoothstep(.75, 1.0, _at)) if _at < 1.0 else 0.0
	_shk = sin(_t * 27.0) * env * float(_atype == "shake"); _scr = env * float(_atype == "scrape")
	if _plan == 2 and not _dodo:
		var pique := st == "dive" and _corps == ""; _wglide = _ap(_wglide, 1.0 if st == "glide" or pique else 0.0, 3.0, dt); _wdive = _ap(_wdive, 1.0 if pique else 0.0, 4.0, dt) # un insecte ne replie pas ses ailes
		_wfly = _ap(_wfly, 0.0 if st in ["idle", "walk", "run", "alert", "sleep", "eat", "crouch", "dead"] else 1.0, 6.0, dt)
	if _at < 1.0:
		_at = minf(1.0, _at + dt / _adur)
		if not _ahit and _at >= .45: _ahit = true; attack_hit.emit(_atype)
	if _dead >= 0.0: _dead += dt
	_own = 1.0 - smoothstep(.02, .15, absf(global_rotation.x) + absf(global_rotation.z)) if _plan in [2, 3, 4] and is_inside_tree() else 1.0
	_look(dt)
	if _corps == "crabe" or _corps == "recule": # le crabe court de cote ; le calmar file manteau en tete, et se retourne pour regarder ou saisir
		var file := _move * float(_at >= 1.0); _side = _ap(_side, (PI * (1.0 - file) if _corps == "recule" else (1.45 if _seed > 50.0 else -1.45) * file) * float(_dead < 0.0), 6.0, dt); model.rotation.y = _side; move_dir = Vector2(sin(_side), -cos(_side))
	match _plan:
		0: _biped(dt)
		1: if _corps == "serpent": _snake(dt)
		else: _quad(dt)
		2: _flyer(dt)
		3: _marine(dt)
		4: if _corps == "meduse": _jelly(dt)
		else: _fish(dt)
		5: _human(dt)

## -1 elan, +1 frappe, 0 repos
func _strike() -> float:
	if _at >= 1.0: return 0.0
	if _at < .30: return -smoothstep(0.0, .30, _at)
	if _at < .46: return -1.0 + 2.0 * smoothstep(.30, .46, _at)
	return 1.0 - smoothstep(.55, 1.0, _at)
func _bite_jaw() -> float:
	if _at >= 1.0: return 0.0
	if _atype == "shake": return .14
	if _atype == "grab": return smoothstep(.05, .30, _at) * (1.0 - .86 * smoothstep(.41, .47, _at))
	if _at < .40: return smoothstep(.05, .32, _at)
	return 1.0 - smoothstep(.41, .47, _at)

func _look(dt: float) -> void:
	var ty := 0.0; var tp := 0.0
	if look != Vector3.INF and look != Vector3.ZERO and _head and _lod < 2 and _dead < 0.0 and is_inside_tree():
		var o := global_transform.affine_inverse() * look; var hp := Vector3(0, _b0.y + (_neck.position.y if _neck else 0.0), _b0.z + (_neck.position.z if _neck else 0.0))
		if _plan == 5: hp = Vector3(0, 1.6, 0)
		var d := o - hp; var yaw := atan2(-d.x, -d.z)
		if absf(yaw) < 2.4: ty = clampf(yaw, -1.15, 1.15); tp = clampf(atan2(d.y - (_H * .25 if _plan < 2 else 0.0), Vector2(d.x, d.z).length()), -.85, .8)
	elif _plan < 3 and _wsleep < .1 and _move < .3 and _lod < 2:      # coups d'oeil au repos
		var k := sin(_t * .37 + _seed) + sin(_t * .23 + _seed * 2.0); ty = clampf(k * .9, -1.0, 1.0) * .55; tp = sin(_t * .31 + _seed) * .10
	_ly = _ap(_ly, ty, 6.0, dt); _lp = _ap(_lp, tp, 6.0, dt)

func _set_jaw(x: float, amax := .72) -> void:
	if _jaw == null: return
	_jh = x; _jaw.rotation.x = -clampf(maxf(x, _jx), 0.0, 1.0) * amax

## Queue : chaque segment suit le precedent avec retard. base = lacet impose, sway = balancement, lift = releve
func _drive_tail(dt: float, base: float, sway: float, lift: float, rate: float) -> void:
	var n := _tail.size()
	if n == 0: return
	var y := base - _turn * .16
	for i in n:
		_tr[i] = _ap(_tr[i], y, 11.0 - i * 2.0, dt) if dt > 0.0 else y; y = _tr[i]
		_tail[i].rotation = Vector3(lift * (1.0 - .35 * i) + sin(_t * 1.1 + _seed - i * .7) * .025, _tr[i] + sin(rate - i * .85) * sway * (.7 + .3 * i), 0)

# ------------------------------------------------------------------ pas
func _advance(dt: float) -> PackedFloat32Array:
	## fait avancer la phase ; renvoie [demi-appui, part d'appui, hauteur de pas]
	var g := maxf(_v, absf(_turn) * _hip * .45)
	var fr := g * g / (G * _hip); var stride := maxf(2.3 * pow(maxf(fr, .0001), .3), .75) * _hip
	if _plan == 2: stride = minf(stride, 2.2 * _hip)
	var duty := lerpf(.64, .42, _run); var d := stride * duty * .5
	if _insect: # petits pas presses, jamais de galop
		var w := 1e9
		for l in _legs:
			w = minf(w, absf(l.f0.x))
			if _corps == "crabe": # de cote, le pas est borne par l'allonge de la patte
				var k := Vector2(l.b.position.x, l.b.position.y); var e := k.length() + (Vector2(l.f0.x, l.f0.y) - k).length(); w = minf(w, maxf(sqrt(maxf(e * e * .99 - l.f0.y * l.f0.y, 0.0)) - absf(l.f0.x), absf(l.f0.x) * .24) / .36)
		var m1 := .36 * w; stride = maxf(clampf(g / 3.0, m1, m1 * 3.85), g / 13.0)
		if g > .05: _ph = fposmod(_ph + dt * g / stride, 1.0)
		return PackedFloat32Array([minf(stride * .26, m1 * 1.2) * clampf(_v / maxf(g, .01), 0.0, 1.0), .52, _hip * .22 * clampf(g * 3.0, 0.0, 1.0)])
	stride = minf(stride, _dmax * 9.0) # foulee au plus longue que ce que la patte peut suivre : au-dela le pied glisserait
	d = stride * duty * .5
	if d > _dmax: d = _dmax; duty = 2.0 * d / stride
	if g > .05: _ph = fposmod(_ph + dt * g / stride * (1.0 if speed >= 0.0 else -1.0), 1.0)
	d *= clampf(_v / maxf(g, .01), 0.0, 1.0)
	_drop = clampf(_hv - sqrt(maxf(_reach * _reach - d * d, .01 * _hv * _hv)), 0.0, .16 * _hv) if _plan != 0 else 0.0
	var m := clampf(g / (.25 * sqrt(_hip)), 0.0, 1.0)
	return PackedFloat32Array([d, duty, _hip * lerpf(.10, .24, _run) * m])

func _place(gait: PackedFloat32Array, extra_y := 0.0, front_lift := 0.0, spread := 0.0) -> void:
	var inv := _body.transform.affine_inverse(); var bp := _body.rotation.x; var d := gait[0]; var duty := gait[1]; var lift := gait[2]
	var gt := global_transform if ground.is_valid() and _lod == 0 and is_inside_tree() else Transform3D.IDENTITY
	for l in _legs:
		var p := fposmod(_ph + lerpf(l.off, l.off_run, _run), 1.0); var s := 0.0; var h := 0.0; var fp := 0.0
		if p < duty:
			var u := p / duty; s = lerpf(d, -d, u); fp = -smoothstep(.62, 1.0, u) * .75 * lift / (_hip * .2)
			if not l.down:
				l.down = true
				if lift > .02 * _hip and _lod < 2 and is_inside_tree(): step.emit(global_transform * Vector3(l.foot.x, 0, l.foot.z - s), int(l.side))
		else:
			l.down = false
			var u := (p - duty) / (1.0 - duty); s = lerpf(-d, d, u * u * (3.0 - 2.0 * u)); h = sin(PI * pow(u, .8)) * lift; fp = (-.75 * (1.0 - smoothstep(0.0, .75, u)) + .22 * sin(PI * smoothstep(.5, 1.0, u))) * lift / (_hip * .2)
		var t := l.foot + Vector3(move_dir.x * s + l.side * spread * _hip, h + extra_y + l.toe * sin(maxf(-fp, 0.0)) * .9, move_dir.y * s) # le talon se leve sur la pointe des doigts
		if _plan == 0: t.z -= .24 * _hip * _wsleep; fp += .42 * _wsleep # couche : pieds ramenes devant, sous le ventre
		if l.front: t.y += front_lift * _hip; t.z -= front_lift * _hip * .3
		if gt != Transform3D.IDENTITY:
			var w := gt * Vector3(t.x, 0, t.z); l.gy = lerpf(l.gy, clampf(float(ground.call(w.x, w.z)) - gt.origin.y, -.35 * _hip, .35 * _hip), .35); t.y += l.gy
		_ik(l, inv, t, fp, bp)

## Pattes d'insecte : la hanche pivote a plat vers l'appui, cuisse et tibia se plient dans ce plan pour en garder la distance et la hauteur.
func _sweep(gait: PackedFloat32Array) -> void:
	var inv := _body.transform.affine_inverse()
	for l in _legs:
		var p := fposmod(_ph + l.off, 1.0); var s := 0.0; var h := 0.0; l.down = p < gait[1]
		if l.down: s = lerpf(1.0, -1.0, p / gait[1])
		else: var u := (p - gait[1]) / (1.0 - gait[1]); s = lerpf(-1.0, 1.0, u * u * (3.0 - 2.0 * u)); h = sin(PI * u)
		var q := inv * (l.foot + Vector3(move_dir.x * s * gait[0] - l.f0.x * absf(move_dir.x) * .14, h * gait[2], move_dir.y * s * gait[0])) - l.hip; var kx := l.b.position.x * l.side; var ky := l.b.position.y; var fx := l.f0.x * l.side; var fy := l.f0.y; var fz := l.f0.z; var tx := q.x * l.side
		var x := sqrt(maxf(tx * tx + q.z * q.z - fz * fz, .0001)); var la := Vector2(kx, ky).length(); var lb := Vector2(fx - kx, fy - ky).length()
		var ph := atan2(q.y, x); var D := clampf(Vector2(x, q.y).length(), absf(la - lb) + .002, (la + lb) * .999); var a0 := atan2(ky, kx)
		var a := ph + signf(a0 - atan2(fy, fx)) * acos(clampf((la * la + D * D - lb * lb) / (2.0 * la * D), -1.0, 1.0)); var c := atan2(D * sin(ph) - la * sin(a), D * cos(ph) - la * cos(a)) - atan2(fy - ky, fx - kx)
		l.ra = 0.0; l.rb = 0.0; l.rz = l.side * wrapf(a - a0, -PI, PI); l.a.rotation = Vector3(0, l.side * wrapf(atan2(fz, x) - atan2(q.z, tx), -PI, PI), l.rz); l.b.rotation = Vector3(0, 0, l.side * wrapf(c, -PI, PI) - l.rz)
func _ik(l: Leg, inv: Transform3D, t: Vector3, fp: float, bp: float) -> void:
	# pied : tourne autour de l'appui (levee du talon), la cheville est la cible des deux os
	var an := l.ank
	if l.c and fp != 0.0: var c := cos(fp); var s := sin(fp); an = Vector3(an.x, an.y * c - an.z * s, an.y * s + an.z * c)
	var q := inv * (t + an) - l.hip
	if l.wide: # cuisse a l'horizontale : elle pivote a plat pour avancer, se leve de cote pour la hauteur
		var side := signf(l.f0.x); var A := Vector2(l.f0.x, l.f0.y).length(); var u := asin(clampf(q.y / A, -1.0, 1.0)); var phi := atan2(l.f0.y, l.f0.x)
		l.rz = wrapf((u if side > 0.0 else -PI - u) - phi, -PI, PI); var x := A * cos(l.rz + phi); var B := Vector2(x, l.f0.z).length(); var v := asin(clampf(q.z / B, -.8, .8)); var psi := atan2(l.f0.z, x)
		l.ra = 0.0; l.rb = 0.0; l.a.rotation = Vector3(0, wrapf(psi - v if x > 0.0 else psi - PI + v, -PI, PI), l.rz); l.b.rotation.x = 0.0; return
	var dy := -sqrt(maxf(q.x * q.x + q.y * q.y - l.ux * l.ux, .0001)) # ecart lateral rendu par le roulis de la hanche, sans changer la hauteur du pied
	var dd := sqrt(dy * dy + q.z * q.z); var L := clampf(dd, absf(l.la - l.lb) * 1.02 + .001, (l.la + l.lb) * .9985)
	var ph := atan2(q.z, dy); var al := acos(clampf((l.la * l.la + L * L - l.lb * l.lb) / (2.0 * l.la * L), -1.0, 1.0))
	var a := ph + l.pc0 * al; var ky := l.la * cos(a); var kz := l.la * sin(a); var b := atan2(L * sin(ph) - kz, L * cos(ph) - ky)
	l.ra = wrapf(a - l.pa, -PI, PI); var wb := wrapf(b - l.pb, -PI, PI); l.rb = wrapf(wb - l.ra, -PI, PI); l.rz = clampf(wrapf(atan2(q.y, q.x) - atan2(dy, l.ux), -PI, PI), -.5, .5); l.rc = fp - bp - wb
	l.a.rotation = Vector3(l.ra, 0, l.rz); l.b.rotation.x = l.rb
	if l.c: l.c.rotation.x = l.rc

func _limp(dt: float, a: float, b: float, c: float, z := 0.0) -> void:
	for l in _legs:
		var j := .18 * sin(l.x * 2.1 + _seed); var w := sin(_t * 9.0 + l.x) * .12 * maxf(0.0, 1.0 - _dead * .8) if _dead >= 0.0 else 0.0
		l.ra = _ap(l.ra, a + j + w, 5.0, dt); l.rb = _ap(l.rb, b - j, 5.0, dt); l.rc = _ap(l.rc, c, 5.0, dt); l.rz = _ap(l.rz, -l.side * z, 5.0, dt)
		l.a.rotation = Vector3(l.ra, 0, l.rz); l.b.rotation = Vector3(l.rb, 0, lerpf(l.b.rotation.z, 0.0, 1.0 - exp(-5.0 * dt)))
		if l.c: l.c.rotation.x = l.rc

## Point le plus bas d'une piece, dans le repere du rig (0 = sol).
func _low(n: Node3D) -> float:
	if not n is MeshInstance3D: return 1e9
	var t := _rel(n); var b := (n as MeshInstance3D).get_aabb(); var e := b.size * .5; var c := t * (b.position + e)
	return c.y - absf(t.basis.x.y) * e.x - absf(t.basis.y.y) * e.y - absf(t.basis.z.y) * e.z
## Pose le cadavre sur le sol au lieu de l'y enfoncer, puis releve la tete si elle s'y plante.
func _lie(dt: float, roll: float) -> void:
	var lo := _low(_body)
	for t in _tail: lo = minf(lo, _low(t))
	_body.position.y -= lo * smoothstep(0.0, .25, _dead) if lo < 0.0 else 0.0
	if _neck == null: return
	_raise(dt, .32); var back := cos(roll) < -.5; _neck.rotation.x = clampf(_neck.rotation.x - (_lift if back else 0.0), -1.4, 1.0); _neck.rotation.y = (0.0 if back else -signf(roll) * _lift) + _dside * .10
## Tete dans le sol : redresse le cou peu a peu, juste ce qu'il faut.
func _raise(dt: float, top := .7) -> void: _lift = clampf(_lift - minf(_low(_head), _low(_jaw) if _jaw else 1e9) / _hlen * minf(dt * 7.0, 1.0), 0.0, top)

## Chute sur le flanc : rebond a l'impact. Renvoie l'angle de roulis 0..1
func _fall(r: float) -> float:
	var T := .45 + .12 * sqrt(_hip); var u := _dead / T
	if u >= 1.0 and not _thud: _thud = true; died_down.emit()
	if u < 1.0: return u * u * (1.0 - r) + u * r * u
	var v := (u - 1.0) * 2.2; return 1.0 - .07 * absf(sin(v * PI)) * exp(-v * 2.2)

# ------------------------------------------------------------------ bipedes (theropodes)
func _biped(dt: float) -> void:
	var H := _hip
	if _dead >= 0.0:
		var f := _fall(.4); _body.rotation = Vector3(-.12 * sin(minf(f, 1.0) * PI), 0, _dside * f * 1.52)
		_body.position = _b0 + Vector3(-_dside * f * H * .15, lerpf(0.0, -_b0.y, f), 0); _limp(dt, -.35, .55, .25)
		for a in _arm: if a: a.rotation = a.rotation.lerp(Vector3(.5, 0, 0), 1.0 - exp(-4.0 * dt))
		if _neck: _neck.rotation = _neck.rotation.lerp(Vector3(-.22, _neck.rotation.y, 0), 1.0 - exp(-4.0 * dt)); _lie(dt, _body.rotation.z); _head.rotation = _head.rotation.lerp(Vector3(-.12, _dside * .15, 0), 1.0 - exp(-4.0 * dt))
		_set_jaw(_ap(_jh, .35, 4.0, dt)); _drive_tail(dt, _dside * -.05 * (1.0 - f), 0.0, -.04, 0.0); return
	var g := _advance(dt); var k := _strike(); var w := TAU * _ph; var br := sin(_t * (1.5 + _run * 4.0) / sqrt(maxf(H, .4)) * 1.3)
	var bob := cos(2.0 * (w - PI * g[1])) * H * lerpf(.012, -.045, _run) * _move; var sway := sin(w - PI * g[1] + PI * .5)
	var bite := k if _atype in ["bite", "grab"] else 0.0; var claw := k if _atype == "claw" else 0.0; var horn := k if _atype in ["horn", "charge"] else 0.0; var spit := k if _atype == "spit" else 0.0; var leap := k if _atype == "leap" else 0.0
	var tailk := k if _atype == "tail" else 0.0; var fwd := maxf(bite, 0.0) * .22 + maxf(claw, 0.0) * .12 + minf(bite + claw + horn, 0.0) * .06 + maxf(horn, 0.0) * .30 + maxf(leap, 0.0) * .1
	var shake := sin(_t * 38.0) * _wroar; var air := maxf(_wjump, maxf(leap, 0.0)); var trem := sin(_t * 23.0) * .03 * _wstag
	var pit := -.05 * _move - .16 * _run + .12 * _wroar - .30 * _weat - .10 * maxf(bite, 0.0) + .10 * maxf(-bite, 0.0) - .16 * _wcharge - .20 * _scr + .10 * _wamb + .14 * _winh - .10 * _wexh + .22 * air - .30 * maxf(horn, 0.0) + _jolt * .35 + br * .008 + .20 * _wswim + sin(2.0 * w) * .02 * _run
	var low := .045 * _run + .02 * _move + .10 * _weat + .07 * maxf(-k, 0.0) * float(_at < 1.0) + .05 * _wroar + minf(.60, _belly / H) * _wsleep + .04 * _wcharge + minf(.34, _belly / H * .8) * _wamb + .05 * _scr + .04 * _wexh
	_body.rotation = Vector3(pit, _shk * .16 + sway * .06 * _move * (1.0 - _run * .5) - tailk * .6 + trem, sway * .045 * _move - _turn * .07 * _run + _jolt * .2 + trem * 2.0)
	_body.position = _b0 + Vector3(sway * -.035 * H * _move * (1.0 - _run * .6), bob - low * H + br * .006 * H, -fwd * H); _body.scale = Vector3(1.0 + br * .012 + .05 * _winh, 1.0 + br * .008 + .03 * _winh, 1.0)
	if _wswim > .5 or air > .6:
		var c := sin(w) if _wswim < .5 else sin(_t * 5.0)
		for l in _legs:
			var q := c * l.side * (.55 if _wswim > .5 else .05); l.ra = _ap(l.ra, .35 + q if _wswim > .5 else .75 + q, 9.0, dt); l.rb = _ap(l.rb, -.35 - q * .6 if _wswim > .5 else -.45, 9.0, dt); l.rc = _ap(l.rc, -.5 if _wswim > .5 else .35, 9.0, dt)
			l.a.rotation = Vector3(l.ra, 0, 0); l.b.rotation.x = l.rb; l.c.rotation.x = l.rc
	else: _place(g, 0.0, 0.0, .03 * _wroar + .04 * _wsleep)
	# cou et tete : stabilises, regard reparti
	var hy := _ly * (1.0 - _wsleep) * (1.0 - _weat); var hp := _lp * (1.0 - _wsleep) * (1.0 - _weat) * (1.0 - _wroar); var down := _wcharge + .8 * _scr + .55 * _wamb + .35 * _run * float(_horned) * _move
	var np := -pit * .75 + hp * .45 + .20 * _wroar - .62 * _weat + .30 * maxf(-bite, 0.0) - .20 * maxf(bite, 0.0) + .25 * maxf(-spit, 0.0) - .25 * maxf(spit, 0.0) - .55 * down - .45 * maxf(-horn, 0.0) + .35 * maxf(horn, 0.0) * 0.0 - .35 * maxf(horn, 0.0) - .55 * _wsleep + .42 * _winh - .30 * _wexh + sin(2.0 * w + .6) * .035 * _move + sin(_t * 3.1) * .05 * _weat + br * .012
	if _neck:
		if _wsleep + _weat + _wamb + _scr + float(_at < 1.0) + _wroar > .3 or _lift > .01: _raise(dt); np += _lift
		_neck.rotation = Vector3(np, hy * .55 - _turn * -.10 + _wsleep * .75 - sway * .06 * _move, 0)
		_head.rotation = Vector3(-pit * .25 + hp * .55 + .22 * _wroar - .30 * _weat - .20 * maxf(-bite, 0.0) + .12 * maxf(bite, 0.0) - .20 * maxf(-horn, 0.0) - .55 * maxf(horn, 0.0) + .15 * down + .45 * _wsleep * .4 + shake * .02 + _jolt * .4, hy * .45 + _wsleep * .55 + sin(_t * 30.0) * .10 * smoothstep(.46, .56, _at) * (1.0 - smoothstep(.56, .95, _at)) * float(_atype == "bite") + _shk * .55 + trem * 3.0, sin(_t * .7 + _seed) * .05 + _ly * -.12 + shake * .03 + sin(_t * 2.6) * .08 * _weat)
	var jaw := maxf(_bite_jaw() if _atype in ["bite", "grab", "shake"] else 0.0, maxf(_wroar * (.92 + shake * .08), .22 * _winh + .85 * _wexh)); jaw = maxf(jaw, maxf(spit, 0.0) * .9); jaw = maxf(jaw, maxf(.10 + .05 * br, 0.0) * (.5 + _run) * (1.0 - _wsleep)); jaw = maxf(jaw, _weat * (.25 + .25 * sin(_t * 7.0)))
	jaw = maxf(jaw, .45 * _wstag); _set_jaw(jaw if not (_atype == "bite" and _at > .43 and _at < .75) else 0.0)
	for s in 2:
		if _arm[s] == null: continue
		var sd := s * 2.0 - 1.0; var c2 := k if _atype in ["claw", "leap"] else 0.0
		if s == int(_aside > 0.0) and _atype == "claw": c2 = clampf(c2 * 1.25, -1.0, 1.0)
		var up := maxf(-c2, 0.0) * 1.35 - maxf(c2, 0.0) * .55 if _atype != "leap" else maxf(c2, 0.0) * 1.1
		_arm[s].rotation = Vector3(.10 * br + sin(w + s * PI) * .18 * _move + .45 * _run * .5 + .5 * _wroar * .5 + up + 1.1 * _wsleep + .35 * maxf(_weat, _wamb), sd * -.25 * maxf(c2, 0.0), sd * (.06 + .25 * _wroar + .35 * maxf(-c2, 0.0) + .05 * sin(_t * 1.3 + s)))
	_drive_tail(dt, sway * -.05 * _move + tailk * .55 + bite * -.04 * _aside + _wsleep * .32, .035 + .055 * _move - .02 * _run, pit * -.30 + .03 + .05 * _run + .05 * _wroar - .04 * _wsleep + maxf(bite, 0.0) * .05 + bob / H * 1.2, w if _move > .3 else _t * .9)

# ------------------------------------------------------------------ quadrupedes
func _quad(dt: float) -> void:
	var H := _hip; var long := _long
	if _dead >= 0.0:
		var f := _fall(.4); _body.rotation = Vector3(0, 0, _dside * f * (3.0 if _dos else (.2 if _corps == "scorpion" else 1.50))); _body.position = _b0 + Vector3(0, lerpf(0.0, -_b0.y, f), 0); _limp(dt, .12, -.15, 0.0, .7 * float(_insect) if _dos else (-.6 if _corps == "scorpion" else 0.0)) # les betes plates finissent sur le dos
		var z := 1.0 - exp(-3.0 * dt); _neck.rotation = _neck.rotation.lerp(Vector3(-.65 if long else -.15, _neck.rotation.y, 0), z); _lie(dt, _body.rotation.z); _head.rotation = _head.rotation.lerp(Vector3(-.2, 0, 0), z)
		if _neck2: _neck2.rotation = _neck2.rotation.lerp(Vector3(-.35, 0, 0), z)
		_set_jaw(_ap(_jh, .3, 4.0, dt)); _drive_tail(dt, 0.0, 0.0, -.05, 0.0); return
	var g := _advance(dt); var k := _strike(); var w := TAU * _ph; var br := sin(_t * (1.2 + _run * 3.0) / sqrt(maxf(H, .5)) * 1.4)
	var tk := k if _atype == "tail" else 0.0; var hk := k if _atype in ["horn", "charge"] else 0.0; var bite := k if _atype in ["bite", "spit", "grab", "claw"] else 0.0; var stomp := k if _atype == "stomp" else 0.0
	var crawl := 1.0 if _corps == "reptile" else 0.0; var calm := .15 if _insect else 1.0 - .75 * crawl; var spin := TAU * _at * float(crawl > 0.0 and _atype == "shake" and _at < 1.0) # le crocodile tourne sur lui-meme avec sa prise
	_nk = _ap(_nk, _turn, 2.2, dt); if _insect: tk *= .0 if _corps == "scorpion" else 1.0
	var rear := maxf(-stomp, 0.0) + (.35 * _wroar if long else .0); var bob := cos(2.0 * w) * H * lerpf(.008, .03, _run) * _move * calm; var sway := sin(w + .6) * calm; var wav := sin(w) * crawl * maxf(_move, _wswim); var trem := sin(_t * 22.0) * .03 * _wstag
	var pit := .30 * rear + sin(w + .8) * .07 * _run * _move - .05 * maxf(hk, 0.0) - .05 * _wcharge - .06 * _scr + .10 * _winh - .05 * _wexh + .05 * _wroar - .06 * _weat + _jolt * .22 + br * .004 - .07 * maxf(stomp, 0.0)
	var low := .005 + .02 * _move + (_drop / H) * (1.0 - _wsleep) + minf(.52, _belly / H) * _wsleep + .05 * maxf(-hk, 0.0) + .05 * absf(tk) + .04 * _wcharge + minf(.30, _belly / H * .9) * _wamb + .05 * _scr
	if _corps == "mille": pit = 0.0 # long comme il est, le moindre tangage lui plante la queue dans le sol
	if _insect: low = .02 + minf(.30, _belly / H * .9) * maxf(_wamb, _wsleep) + .08 * absf(k) * float(_at < 1.0)
	if crawl > 0.0: _shk = 0.0
	_body.rotation = Vector3(pit * lerpf(1.0, calm, .6), _shk * .14 + sway * .025 * _move + wav * .13 - tk * .55 * _aside + trem, sway * .03 * _move * (1.0 - _run * .5) + _jolt * .14 + trem - _turn * .04 * _run + spin)
	_body.position = _b0 + Vector3(sway * -.02 * H * _move, bob - low * H + rear * .12 * H + .35 * H * sin(spin * .5), -(maxf(hk, 0.0) * .28 + maxf(bite, 0.0) * .12 + minf(hk, 0.0) * .10) * H); _body.scale = Vector3(1.0 + br * .012, 1.0 + br * .008, 1.0)
	if _wswim > .5:
		for l in _legs: var q := sin(_t * 4.5 + l.off * TAU) * .5; l.ra = _ap(l.ra, q, 9.0, dt); l.rb = _ap(l.rb, -.35 - q * .5, 9.0, dt); l.a.rotation = Vector3(l.ra, 0, 0); l.b.rotation = Vector3(l.rb, 0, 0)
	elif _insect: _sweep(g)
	else: _place(g, 0.0, rear * .42, .05 * absf(tk) + .10 * _wsleep)
	var hy := _ly * (1.0 - _wsleep) * (1.0 - _weat) * (1.0 - absf(tk) * .6); var hp := _lp * (1.0 - _wsleep) * (1.0 - _weat) * .8; var down := _wcharge + _scr + .3 * _wamb + (.6 * _run * _move if _horned else 0.0)
	var np := -pit * .8 + hp * .4 - .34 * down - .34 * maxf(-hk, 0.0) + .42 * maxf(hk, 0.0) + .22 * _wroar + .12 * maxf(-bite, 0.0) - .22 * maxf(bite, 0.0) - (.30 if long else .42) * _weat - .30 * _wsleep + .30 * _winh - .16 * _wexh + sin(2.0 * w) * .03 * _move + br * .010
	if long: hy *= .6
	if _insect: np = .10 * br + .30 * maxf(-k, 0.0) - .35 * maxf(k, 0.0) + .30 * _wroar - .30 * _weat - .20 * _wsleep # pinces levees puis abattues
	if _wsleep + _weat + _wamb + _scr + float(_at < 1.0) + _wroar > .3 or _lift > .01: _raise(dt); np += _lift
	_neck.rotation = Vector3(np, hy * .5 * (.5 if _insect else 1.0) + _turn * .08 + _nk * .10 * float(long) - wav * .16 + _wsleep * .35 + _shk * .3 * float(_insect), 0)
	if _neck2: _neck2.rotation = Vector3(np * .5 + sin(2.0 * w - .8) * .02 * _move + sin(_t * .45 + _seed * 1.3) * .03, hy * .5 + _nk * .16 + sin(_t * .6 + _seed) * .05, 0) # un tres long cou part dans le virage avant le corps
	_head.rotation = Vector3(hp * .5 - .25 * down - .30 * maxf(-hk, 0.0) + .38 * maxf(hk, 0.0) + .20 * _wroar - (-.35 if long else .28) * _weat - (.0 if not long else -.35) * _wsleep + _jolt * .3 + sin(_t * 36.0) * .015 * _wroar, hy * .45 + _shk * .5 + trem * 3.0, sin(_t * .6 + _seed) * .05 + sin(_t * 2.3) * .06 * _weat)
	var jaw := maxf(maxf(_bite_jaw() if _atype in ["bite", "spit", "grab", "shake"] else 0.0, maxf(_wroar * .9, .2 * _winh + .85 * _wexh)), maxf(.06 * br, 0.0) + .25 * _run); jaw = maxf(jaw, _weat * (.25 + .25 * sin(_t * 6.0))); _set_jaw(jaw, .55)
	match _corps:
		"mille": _drive_tail(dt, 0.0, .05 + .11 * _move, 0.0, _t * (1.2 + 6.0 * _move)); return
		"scorpion": var sk := k if _atype == "tail" else 0.0; _drive_tail(dt, sin(_t * 1.4 + _seed) * .10, .03, .10 * maxf(-sk, 0.0) - .34 * maxf(sk, 0.0) - .04 * _wroar + .05 * br, _t); return
	_drive_tail(dt, sway * -.04 * _move + tk * .52 * _aside + _wsleep * .22 - wav * .10, .045 + .04 * _move + crawl * (.12 * _move + .16 * _wswim), pit * -.35 - .03 * _wsleep + (.10 * absf(tk)), (w if _move > .3 else _t * .8) if _wswim < .5 else _t * 4.5)
# ------------------------------------------------------------------ serpents : une onde court de la tete a la queue, la tete reste droite
func _snake(dt: float) -> void:
	var L := _size; var k := _strike(); var bite := maxf(k, 0.0); var cock := maxf(-k, 0.0); var z := 1.0 - exp(-4.0 * dt)
	if _dead >= 0.0:
		var f := _fall(.2); _body.rotation = Vector3(0, 0, _dside * f * 2.9); _body.position = _b0 + Vector3(0, sin(minf(f, 1.0) * PI) * L * .05, 0); _neck.rotation = _neck.rotation.lerp(Vector3(-.15, _dside * .5, 0), z); _raise(dt, 1.5); _neck.rotation.x = -.15 - _lift; _head.rotation = _head.rotation.lerp(Vector3(0, _dside * .4, 0), z); _set_jaw(_ap(_jh, .5, 4.0, dt))
		for i in _tail.size(): _tail[i].rotation = _tail[i].rotation.lerp(Vector3(0, .5 * sin(i * 1.9 + _seed), 0), z)
		return
	var hz := clampf(.35 + _v / L * 1.1, .35, 2.6); _ph = fposmod(_ph + dt * hz * maxf(_move, .12), 1.0); var w := TAU * _ph; var m := maxf(_move, _wswim); var br := sin(_t * 1.6)
	var coil := maxf(_wamb, _wsleep) * (1.0 - _move); var up := clampf(.18 * (1.0 - _move) + .35 * _wroar + .30 * float(state == "alert") + .55 * cock, 0.0, .8) * (1.0 - _wsleep) * (1.0 - .6 * _wamb)
	var by := sin(w) * .22 * m + _shk * .35; var ny := sin(w + 1.15) * .30 * m + .5 * coil
	_body.rotation = Vector3(0, by, _shk * .5); _body.position = _b0 + Vector3(sin(w - .6) * .012 * L * m, br * .0015 * L, (cock * .05 - bite * .16) * L)
	_neck.rotation = Vector3(up - .30 * bite - .25 * _weat, ny * (1.0 - .7 * bite), 0)
	_head.rotation = Vector3(-up * .85 + .20 * cock + .15 * bite + _lp * .5 * (1.0 - m), -(by + ny) * .92 + _ly * .7 * (1.0 - _wsleep) + _shk * .5, sin(_t * .9 + _seed) * .05)
	_set_jaw(maxf(maxf(_bite_jaw(), _wroar), _wexh), .95)
	for i in _tail.size(): _tail[i].rotation = Vector3(0, (sin(w - 1.15 * (i + 1)) * (.42 - .03 * i)) * m - _turn * .10 + coil * (.95 + .12 * i) + sin(_t * .7 - i) * .03, _shk * .3)

# ------------------------------------------------------------------ volants
func _flyer(dt: float) -> void:
	var W := _size; var span := 1.0
	if _dead >= 0.0:
		var f := minf(1.0, _dead * 2.0); var z := 1.0 - exp(-5.0 * dt); _body.rotation = _body.rotation.lerp(Vector3(.1, 0, PI * (.5 if _dodo else .92) * _dside), z); _body.position = _b0.lerp(Vector3.ZERO, f)
		if _neck: _neck.rotation = _neck.rotation.lerp(Vector3(-.1 if _dodo else -.9 * maxf(atan2(_head.position.y, -_head.position.z), 0.0), _neck.rotation.y, 0), z)
		_head.rotation = _head.rotation.lerp(Vector3(-.9 * maxf(atan2(_jaw.position.y, -_jaw.position.z), 0.0) if _neck == null and _jaw else (.9 if _wader else .1), 0, 0), z) # cou couche dans l'axe du corps
		_lie(dt, _body.rotation.z)
		if f >= 1.0 and not _thud: _thud = true; died_down.emit()
		for s in 2:
			var sd := s * 2.0 - 1.0; if _wing[s]: _wing[s].rotation = _wing[s].rotation.lerp(Vector3(0, -sd * .35, -sd * .15), .15)
			if _wtip[s]: _wtip[s].rotation = _wtip[s].rotation.lerp(Vector3(0, -sd * .7, -sd * .1), .15)
		_limp(dt, 1.0, -1.2, 0.0); return
	var fl := _wfly; var gr := 1.0 - fl; var k := _strike(); var g := _advance(dt) if gr > .3 else PackedFloat32Array([0.0, .6, 0.0]); var w := TAU * _ph
	# battement : rafales puis plane pour les grands
	var hz := 15.0 if _colibri else (17.0 if _corps == "libellule" else (4.6 if _corps == "papillon" else 3.5 / pow(maxf(_wspan(), .3), .68))); var bout := 1.0
	if not _colibri and _corps == "" and _wspan() > 1.05: bout = smoothstep(-.35, .15, sin(_t * .9 + _seed) + clampf(_vy * .5, -.6, 1.2) + (1.0 if _v < 3.0 else 0.0))
	var flap := maxf(bout, float(_at < 1.0)) * (1.0 - _wglide); _acc_flap += dt * hz * (1.0 + clampf(_vy * .06, -.2, .5)); var fp := _acc_flap * TAU
	var amp := (.95 if _colibri else (.34 if _corps == "libellule" else (1.15 if _corps == "papillon" else .62))) * lerpf(.06, 1.0, flap); var up := sin(fp) * amp + .10 + .06 * (1.0 - flap); var tip := sin(fp - 1.05) * amp * .75 - .10 * flap + .05 * (1.0 - flap)
	var bank := clampf(_turn * .35, -.8, .8) * _own; var climb := clampf(_vy / maxf(_v, 3.0), -.7, .7) * _own; var bite := maxf(k, 0.0)
	var stand := (lerpf(.42, .14, _wsleep) if _ptero else (.10 if not _dodo else 0.0)); var eat := _weat * gr; var peck := maxf(0.0, sin(_t * 5.0)) * eat; var br := sin(_t * 2.6)
	var bodyp := fl * (climb * .5 - .10 * bite + (.55 if _colibri and _v < 1.5 else 0.0)) + gr * (stand - .55 * eat * (.8 + .3 * peck) - .1 * _move) + _jolt * .4
	_body.rotation = Vector3(bodyp, sin(w) * .06 * gr * _move, fl * bank + gr * sin(w) * .06 * _move)
	_body.position = _b0 + Vector3(0, gr * (_legh * (.985 - (.66 if _ptero else .55) * _wsleep) - _drop + absf(sin(w)) * .05 * _legh * _move + br * .004) - fl * sin(fp) * amp * .035 * _wspan(), -.10 * W * bite)
	if _dodo: _body.position.y = _b0.y - _drop - _hip * .55 * _wsleep + absf(sin(w)) * .05 * _hip * _move + br * .003
	for s in 2:
		var sd := s * 2.0 - 1.0
		if _wing[s] == null: continue
		if _dodo: _wing[s].rotation = Vector3(0, 0, sd * (.10 + .55 * absf(sin(_t * 17.0)) * maxf(_run, float(_at < 1.0)))); continue
		var a := Vector3(cos(fp) * .16 * flap, -sd * .10 * (1.0 - flap), sd * up); var b := Vector3(0, -sd * (.10 + .22 * maxf(0.0, cos(fp)) * flap), sd * tip)
		a.y -= sd * .75 * _wdive; b.y -= sd * .95 * _wdive      # ailes rabattues en pique
		var fa: Vector3; var fb: Vector3
		if _ptero: fb = Vector3(0, -sd * 2.45, sd * .10); fa = _poignet(s, sd, g, bodyp) if gr > .02 else Vector3(-stand, sd * .35, -sd * .95)      # poignets au sol, doigt d'aile replie
		elif _corps == "libellule": fa = Vector3(0, -sd * .16, -sd * .06); fb = Vector3(0, -sd * .06, -sd * .05)      # une libellule posee garde les ailes etalees
		else: fa = Vector3(.25, -sd * 1.28, -sd * .42); fb = Vector3(0, -sd * .22, 0)
		_wing[s].rotation = fa.lerp(a, fl); _wtip[s].rotation = fb.lerp(b, fl)
		if not _ptero and _corps != "libellule": var c := lerpf(.62, 1.0, fl); _wing[s].scale = Vector3(c, 1, lerpf(.72, 1.0, fl)); _wtip[s].scale = Vector3(lerpf(.60, 1.0, fl), 1, 1)
	if gr > .5: _place(g)
	else:
		var fwd := bite * 1.6 + _wdive * .9      # serres en avant pendant l'attaque
		for l in _legs: l.ra = _ap(l.ra, -1.15 + fwd * 1.3, 8.0, dt); l.rb = _ap(l.rb, -.25 if _wader or _ptero else .9, 8.0, dt); l.a.rotation = Vector3(l.ra, 0, 0); l.b.rotation.x = l.rb
	var stab := -bodyp * .9; var hy := _ly * (1.0 - _wsleep); var hp := _lp * (1.0 - _weat) * (1.0 - _wsleep); var stepb := sin(2.0 * w) * .10 * gr * _move
	if _neck:
		var fln := -1.05 * fl if _wader else 0.0
		_neck.rotation = Vector3(stab * .5 + fln - 1.9 * eat * float(_wader) - .5 * eat * float(not _wader) + .35 * maxf(-k, 0.0) - .35 * bite + stepb * .5 + .3 * gr * float(_ptero), hy * .4, 0); _head.rotation = Vector3(stab * .5 - fln * .95 - .3 * eat + .25 * bite - .45 * gr * float(_ptero) + hp * .5, hy * .6 + _wsleep * 1.2, sin(_t * .8 + _seed) * .06)
	else: _head.rotation = Vector3(stab + hp * .6 - .7 * eat * (.6 + .5 * peck) + stepb, hy + _wsleep * 1.9, sin(_t * .9 + _seed) * .10 * gr)
	_set_jaw(maxf(maxf(_bite_jaw(), _wroar), .7 * _weat * maxf(0.0, sin(_t * 9.0))), .45)
	if _ptero and _tail: _lift = clampf(_lift - (_low(_tail[-1]) - .01 * W) / W * minf(dt * 7.0, 1.0), 0.0, .5) if gr > .5 else _ap(_lift, 0.0, 5.0, dt) # une longue queue traine au ras du sol, jamais dessous
	for t in _tail: t.rotation = Vector3(-.10 * climb - .10 * bodyp + sin(fp + .8) * .05 * flap * fl + (.0 if _dodo or _lift > .0 else -.12 * gr) - (_lift if t == _tail[0] else 0.0), sin(_t * 1.7) * .05 - _turn * .10, bank * -.3 * fl)
## Pterosaure a quatre pattes : ouvre l'aile repliee juste assez pour que le poignet touche le sol ; en marchant il avance et se pose comme un pied.
var _pz := [.95, .95]
static var _poignets := {} ## espece -> bout du poignet, dans le repere de l'aile droite
func _poignet(s: int, sd: float, g: PackedFloat32Array, bp: float) -> Vector3:
	var w := _wing[s]; var t := _wtip[s]
	if not _poignets.has(kind): # sommet le plus bas de l'aile repliee
		var x := Transform3D(Basis.from_euler(Vector3(bp, 0, 0)) * Basis.from_euler(Vector3(-bp, sd * .35, -sd * .95)), Vector3.ZERO); var tt := Transform3D(Basis.from_euler(Vector3(0, -sd * 2.45, sd * .10)), t.position); var bas := 1e9; var o := Vector3.ZERO
		for e: Array in [[w, Transform3D.IDENTITY], [t, tt]]:
			for v: Vector3 in (e[0] as MeshInstance3D).mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
				var q: Vector3 = (e[1] as Transform3D) * v; var y := (x * q).y; if y < bas: bas = y; o = q
		_poignets[kind] = Vector3(o.x * sd, o.y, o.z)
	var p: Vector3 = _poignets[kind]; p.x *= sd; var u := fposmod(_ph + (.25 if s == 0 else .75), 1.0); var a := 0.0; var h := 0.0
	if u < g[1]: a = lerpf(1.0, -1.0, u / g[1])
	else: var q := (u - g[1]) / (1.0 - g[1]); a = lerpf(-1.0, 1.0, q * q * (3.0 - 2.0 * q)); h = sin(PI * q) * g[2]
	var fx := -bp + a * g[0] / p.length(); var b := Basis.from_euler(_body.rotation); var y0 := _body.position.y + (b * w.position).y
	for i in 3: # deux ou trois pas de secante suffisent, l'angle varie peu d'une image a l'autre
		var z: float = _pz[s]; var y1 := y0 + (b * (Basis.from_euler(Vector3(fx, sd * .35, -sd * z)) * p)).y - h; var y2 := y0 + (b * (Basis.from_euler(Vector3(fx, sd * .35, -sd * (z + .02))) * p)).y - h
		_pz[s] = clampf(z - y1 * .02 / minf(y2 - y1, -.0001), .1, 1.5)
	return Vector3(fx, sd * .35, -sd * _pz[s])
var _own := 1.0                           # 0 si le parent incline deja la creature
var _acc_flap := 0.0; var _sp := -1.0
func _wspan() -> float:
	if _sp < 0.0:
		_sp = 1.0
		if _wing[1] and _wtip[1]: _sp = 2.0 * (_wing[1].position.x + _wtip[1].position.x + (_wtip[1] as MeshInstance3D).get_aabb().size.x)
	return _sp

# ------------------------------------------------------------------ eau
func _marine(dt: float) -> void:
	var long := _neck != null; var L := _size
	if _dead >= 0.0:
		_body.rotation = _body.rotation.lerp(Vector3(.05, 0, PI * .95 * _dside), 1.0 - exp(-1.3 * dt)); _set_jaw(.4); _drive_tail(dt, 0.0, .02, -.08, _t)
		for f in _fin: f.rotation = f.rotation.lerp(Vector3(.1, 0, 0), .05)
		return
	var hz := clampf(.22 + _v / L * .55, .22, 1.5); _ph += dt * hz; var w := _ph * TAU; var k := _strike(); var bite := maxf(k, 0.0); var bank := clampf(_turn * .45, -.7, .7) * _own; var climb := clampf(_vy / maxf(_v, 2.0), -.8, .8) * _own; var m := clampf(_v / (L * .5), .25, 1.0)
	var und := (.0 if long else .075) * m
	_body.rotation = Vector3(climb * .45 + (sin(w) * .035 if long else sin(w * .5) * .02) + _jolt * .2, sin(w) * und + _shk * .22, bank + sin(w * .5) * .03); _body.position = _b0 + Vector3(0, sin(w * (1.0 if long else .5)) * .012 * L, -(bite * .10 + minf(k, 0.0) * .04) * L)
	for i in _fin.size():
		var f := _fin[i]; var sd := signf(f.position.x); var fr := f.position.z < 0.0; var q := w + (0.0 if fr else 1.9)
		f.rotation = Vector3(cos(q) * .38 * m, -sd * (.12 + (0.0 if long else .35 * m)), sd * (sin(q) * (.62 if long else .28) * m + .05))
	var hy := _ly * .9 - _body.rotation.y; var hp := _lp - climb * .45
	if long:
		var c := sin(_t * .9 + _seed) * .10; _neck.rotation = Vector3(hp * .4 + .22 * maxf(-k, 0.0) - .15 * bite + sin(w - .6) * .03, hy * .4 + c - _aside * .4 * minf(k, 0.0), 0); _neck2.rotation = Vector3(hp * .3 - .10 * maxf(-k, 0.0), hy * .35 - c * .6 + _aside * .25 * minf(k, 0.0), 0); _head.rotation = Vector3(hp * .3, hy * .3 + sin(_t * 26.0) * .10 * bite, sin(_t * 21.0) * .10 * bite)
	else: _head.rotation = Vector3(hp * .5 + .16 * maxf(-k, 0.0), hy * .5 + sin(_t * 20.0) * .13 * smoothstep(.46, .56, _at) * (1.0 - smoothstep(.6, 1.0, _at)), sin(_t * 16.0) * .10 * bite)
	_set_jaw(maxf(maxf(_bite_jaw(), _wroar), .07 + .05 * sin(_t * 1.3)), .78)
	_drive_tail(dt, 0.0, .07 if long else (.34 if _corps == "anguille" else .15 + .10 * m), -climb * .12, w - 1.0)

func _fish(dt: float) -> void:
	var L := _size
	if _dead >= 0.0: _body.rotation = _body.rotation.lerp(Vector3(0, _body.rotation.y, PI * _dside), 1.0 - exp(-3.0 * dt)); _set_jaw(.5); return
	var shark := _jaw != null; var hz := clampf((.9 if not shark else .45) + _v / L * .55, .4, 6.0); _ph += dt * hz; var w := _ph * TAU; var m := clampf(.35 + _v / L * .4, .35, 1.0); var k := _strike(); var bite := maxf(k, 0.0)
	var climb := clampf(_vy / maxf(_v, .6), -.8, .8) * _own; var flat := .75 if shark else (.12 if _corps in ["raie", "dresse", "recule"] else 1.0)
	_body.rotation = Vector3(climb * .6 + .10 * maxf(-k, 0.0) * float(shark), -sin(w) * .10 * m * flat - _turn * -.05 + sin(_t * 24.0) * .12 * smoothstep(.46, .56, _at) * (1.0 - smoothstep(.6, 1.0, _at)), clampf(_turn * .25, -.6, .6) + sin(_t * 1.7 + _seed) * .04 + _jolt * .3)
	_body.position = _b0 + Vector3(sin(w) * .012 * L * m, sin(_t * 1.3 + _seed) * .012 * L, -bite * .12 * L)
	_tail[0].rotation.y = sin(w - .9) * .26 * m * flat - _turn * .10
	if _tail.size() > 1: _tail[1].rotation.y = sin(w - 1.9) * .46 * m * flat - _turn * .10
	for f in _fin: var sd := signf(f.position.x); f.rotation = Vector3(sin(_t * 5.0 + sd) * .10, sd * (-.15 + sin(_t * 6.0 + _seed) * .22 * (1.3 - m)) * flat, sd * (.10 + sin(_t * 4.3 + _seed) * .16 * flat))
	if _corps == "raie": # vol sous l'eau : les ailes battent lentement, la queue traine
		var q := sin(_t * clampf(1.6 + _v * .8, 1.6, 5.0) + _seed); var e := sin(_t * clampf(1.6 + _v * .8, 1.6, 5.0) + _seed - .9)
		for f in _fin: f.rotation = Vector3(e * .12, 0, signf(f.position.x) * (q * .42 + .06))
		_body.position.y += -q * .02 * L
	elif _corps == "recule":
		var q := maxf(0.0, sin(_t * (2.2 + _v) + _seed)); for t in _tail: t.rotation = Vector3(sin(_t * 1.8 + _seed) * .10, 0, 0); t.scale = Vector3(1.0 - .16 * q, 1.0 - .16 * q, 1.0 + .10 * q)
	elif _corps == "dresse":
		for t in _tail: t.rotation = Vector3(sin(_t * 1.3 + _seed) * .16, 0, 0)
	if shark: _set_jaw(maxf(_bite_jaw(), .10 + .04 * sin(_t * 1.5)), .75)
func _jelly(dt: float) -> void: ## meduse : l'ombrelle se contracte vite, se relache lentement, les filaments suivent
	var L := _size
	if _dead >= 0.0: _body.scale = _body.scale.lerp(Vector3(1.15, .45, 1.15), 1.0 - exp(-2.0 * dt)); return
	_ph = fposmod(_ph + dt * clampf(2.2 / sqrt(maxf(L, .3)), .5, 2.0) * (.7 + .5 * _move), 1.0); var p := smoothstep(0.0, .28, _ph) * (1.0 - smoothstep(.28, 1.0, _ph)); var u := _ph * TAU
	_body.scale = Vector3(1.06 - .20 * p, .95 + .16 * p, 1.06 - .20 * p); _body.position = _b0 + Vector3(0, p * .06 * L, 0); _body.rotation = Vector3(sin(_t * .5 + _seed) * .10 - .15 * _move, sin(_t * .13 + _seed) * .5, cos(_t * .41 + _seed) * .10)
	for i in _tail.size(): _tail[i].rotation = Vector3(sin(u - 1.0 - i * .8) * .12 + .20 * _move, 0, sin(_t * .9 + i + _seed) * .10); _tail[i].scale = Vector3(1, 1.0 + .10 * sin(u - 1.2), 1)
	for f in _fin: var sd := signf(f.position.x); f.rotation = Vector3(sin(u - 1.4) * .10 + .20 * _move, 0, sd * (.10 - .26 * p + sin(_t * .8 + sd) * .06))

# ------------------------------------------------------------------ joueur
var assise := Vector3.ZERO ## en selle : cuisse, ecart, genou (data/sieges.json) ; ZERO : posture deduite de « ecart »
var ecart := .4 ## cavalier : ouverture des cuisses
func _human(dt: float) -> void:
	if _dead >= 0.0:
		var f := _fall(.3); _body.rotation = Vector3(.25 * sin(minf(f, 1.0) * PI), 0, _dside * f * 1.50); _body.position = _b0 + Vector3(0, lerpf(0.0, -_b0.y + .17, f), 0); _limp(dt, .25, -.45, 0.0)
		for s in 2: _arm[s].rotation = _arm[s].rotation.lerp(Vector3(.6 - .5 * s, 0, (s * 2.0 - 1.0) * .25), 1.0 - exp(-5.0 * dt)); _fore[s].rotation = _fore[s].rotation.lerp(Vector3(.5, 0, 0), 1.0 - exp(-5.0 * dt))
		_head.rotation = _head.rotation.lerp(Vector3(-.1, .2, _dside * .2), 1.0 - exp(-5.0 * dt)); return
	var g := _advance(dt); var w := TAU * _ph; var br := sin(_t * (1.7 + 2.5 * _run)); var sw := _wswim; var air := _wjump * (1.0 - sw); var walk := _move * (1.0 - sw); var cr := _wcrouch * (1.0 - sw); var sway := sin(w - PI * g[1] + PI * .5)
	var stp := cos(w - PI * g[1]); var k := _strike() if _atype != "bow" else 0.0; var strafe := absf(move_dir.x)
	var bob := cos(2.0 * (w - PI * g[1])) * lerpf(.016, -.035, _run) * walk; var swm := clampf(_v / 1.2, 0.0, 1.0) * sw; var lay := _wsleep
	var pit := -.04 * walk - .20 * _run * walk - .38 * cr - .08 * maxf(k, 0.0) + .06 * maxf(-k, 0.0) + _jolt * .3 - 1.28 * swm - .15 * sw + 1.5 * lay + .05 * air; var yaw := stp * -.10 * walk * (1.0 - strafe) + k * .32 + _ly * .15
	_body.rotation = Vector3(pit, yaw, sway * .025 * walk - _turn * .03 * _run + _jolt * .12 + sin(_t * 14.0) * .05 * _wstag + sin(_t * 4.4) * .12 * swm)
	_body.position = _b0 + Vector3(sway * -.018 * walk, bob - .012 * walk - _drop * walk - .30 * cr - .30 * _wsit - .78 * lay + br * .003 - .10 * (_wstag) + sin(_t * 2.0) * .03 * sw, .08 * cr - .04 * maxf(k, 0.0))
	if state != "ride" and _legs[0].b.rotation.z != 0.0: for l in _legs: l.b.rotation.z = 0.0
	if _wsit > .4 and state == "ride": ## a califourchon : cuisses ouvertes selon la largeur du dos, tibias a la verticale
		var q := assise if assise != Vector3.ZERO else Vector3(1.05, ecart, -1.15) # posture propre a chaque selle
		for l in _legs: l.ra = _ap(l.ra, q.x, 13.0, dt); l.rb = _ap(l.rb, q.z, 13.0, dt); l.a.rotation = Vector3(l.ra, 0, l.side * q.y); l.b.rotation = Vector3(l.rb, 0, -l.side * ecart * .8 if assise == Vector3.ZERO else 0.0)
	elif _wsit > .4: ## cuisses a plat, jambes pendantes
		for l in _legs: l.ra = _ap(l.ra, 1.42 + .03 * l.side, 13.0, dt); l.rb = _ap(l.rb, -1.46, 13.0, dt); l.a.rotation = Vector3(l.ra, 0, l.side * .05); l.b.rotation.x = l.rb
	elif sw > .5 or air > .5 or lay > .5:
		for l in _legs:
			var c := sin(_t * (9.0 if swm > .4 else 5.0)) * l.side; var ra := lerpf(.25 + c * .35, .05 + c * .30, swm) if sw > .5 else (.85 - .5 * float(l.side > 0.0) if air > .5 else .04 * l.side); var rb := lerpf(-.6 + c * .3, -.22 - c * .20, swm) if sw > .5 else (-1.0 - .1 * l.side if air > .5 else -.05)
			l.ra = _ap(l.ra, ra, 13.0, dt); l.rb = _ap(l.rb, rb, 13.0, dt); l.a.rotation = Vector3(l.ra, 0, 0); l.b.rotation.x = l.rb
	else: _place(g, 0.0, 0.0, .03 * cr)
	var hold := 1.0 if _holding else 0.0
	for s in 2:
		var sd := s * 2.0 - 1.0; var c := stp * sd; var ax := c * lerpf(.42, .85, _run) * walk + .05 * br * (1.0 - walk) + .10 * cr; var fx := .14 + (.30 + .95 * _run) * walk + maxf(c, 0.0) * .25 * walk + .35 * cr; var az := sd * (.07 + .05 * _run * walk + .55 * air + .02 * br); var ay := 0.0
		if hold > 0.0 and s == 1: ax = lerpf(ax, .22 + ax * .35, .8); fx = maxf(fx, .95)
		ax += air * .5; fx += air * .4
		if sw > .01:
			var q := _t * 4.4 + s * PI; var free := 2.6 + sin(q) * 1.35 if sin(q + .8) > -2.0 else 0.0; var tread := .85 + .15 * sin(_t * 4.0); ax = lerpf(ax, lerpf(tread, free, swm), sw); fx = lerpf(fx, lerpf(.7 + .3 * sin(_t * 4.0 + 1.0), .25 + .55 * maxf(0.0, cos(q)), swm), sw); az = lerpf(az, sd * lerpf(.55 + .35 * sin(_t * 4.0 + .8), .10, swm), sw)
		ax = lerpf(lerpf(ax, .05, lay), .42 + .02 * br, _wsit); fx = lerpf(fx, .95, _wsit); az = lerpf(az, sd * .02, _wsit)
		if _weat > .01 and s == 1: ax = lerpf(ax, .95 + .06 * sin(_t * 8.0), _weat); fx = lerpf(fx, 1.95 + .12 * sin(_t * 8.0), _weat); ay = lerpf(ay, .45, _weat)
		if _at < 1.0:
			var e := 1.0 - smoothstep(.75, 1.0, _at); var i := smoothstep(0.0, .12, _at) * e
			match _atype:
				"swing", "use":
					var z := .6 if _atype == "use" else 1.0
					if s == 1: ax = lerpf(ax, 1.35 - k * 1.05 * z, i); fx = lerpf(fx, .85 - k * .55, i); ay = lerpf(ay, .18 + maxf(k, 0.0) * .35, i); az = lerpf(az, .10, i)
					else: ax = lerpf(ax, .35 + k * .3, i * .7)
				"stab", "punch":
					if s == (1 if _atype == "stab" or _aside > 0.0 else 0): ax = lerpf(ax, .55 + k * .95, i); fx = lerpf(fx, 1.35 - k * 1.2, i); az = lerpf(az, 0.0, i)
				"bow":
					var dr := smoothstep(.1, .44, _at) * (1.0 - smoothstep(.45, .52, _at))
					if s == 0: ax = lerpf(ax, 1.52, i); fx = lerpf(fx, .05, i); ay = lerpf(ay, .12, i)
					else: ax = lerpf(ax, 1.40, i); fx = lerpf(fx, .9 + 1.1 * dr, i); ay = lerpf(ay, .55 - .75 * dr, i)
		if s == 1 or _atype == "bow": ax += _lp * .5 * float(_at < 1.0)
		_arm[s].rotation = Vector3(ax - pit * .5 * (1.0 - swm) * (1.0 - lay), ay, az); _fore[s].rotation = Vector3(fx, 0, 0)
	_head.rotation = Vector3(-pit * (.75 if swm < .5 else .62) * (1.0 - lay) + _lp * .8 - .12 * _weat, _ly * .8 - yaw * .8, -_body.rotation.z * .6)
