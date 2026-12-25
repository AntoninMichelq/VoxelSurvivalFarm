extends Node3D
## Corps d'un joueur : animation par CreatureRig, objet tenu, equipement porte, nom. Sert aussi de corps local (3e personne et ombre).
const VB := preload("res://scripts/player/voxbox.gd")
const ViewModel := preload("res://scripts/player/viewmodel.gd")
const Harnais := preload("res://scripts/creatures/harnais.gd")
const Monture := preload("res://scripts/player/monture.gd")
const DELAY := .12
## Teintes des tenues par matiere : [principal, detail]
const TINTS := {"cuir": ["#7a4d2b", "#4e2f1a"], "os": ["#d8cfb4", "#8f8468"], "ecaille": ["#3f7d5c", "#25503d"], "cristal": ["#6fd6e8", "#2f8fb0"]}
var local := false; var peer := 0; var nom := ""
var rig: Node3D; var held := "?"; var dead := false; var alpha_stealth := 1.0
var state := "repos"; var speed := 0.0; var yaw := 0.0; var pitch := 0.0; var pos := Vector3.ZERO
var level := 1; var entendu := 0.0; var _snap: Array = []; var _label: Label3D; var _item: MeshInstance3D; var _light: OmniLight3D; var _flame: CPUParticles3D
var _worn := {}; var _eq: Array = ["", "", "", ""]; var _shadow := false; var _seq := -1; var _step := 0.0; var _dead_shown := false; var _hold: Node3D
var cid := 0; var _m := {}; var _sur := Vector3.INF; var _ruse := 0.0 ## en selle : monture annoncee par ce joueur, son assiette ; place sure retenue par l'hote
var _place := Transform3D.IDENTITY; var _monte_t := 1.0 ## passage du sol a la selle
var _heure := 0.0; var _env := -1.0; var _ret := 0.0 ## heure du dernier envoi chez lui (ms) ; ecart entre nos deux horloges
func _ready() -> void:
	_make()
	if not local:
		_label = Label3D.new(); _label.text = nom; _label.billboard = BaseMaterial3D.BILLBOARD_ENABLED; _label.pixel_size = .0045; _label.font_size = 44; _label.outline_size = 12; _label.position.y = 2.15; _label.modulate = Color(1, .96, .85); _label.outline_modulate = Color(.08, .06, .04, .85); _label.visibility_range_end = 70; add_child(_label)
func _make() -> void:
	if rig: rig.queue_free()
	rig = CreatureRig.new(); add_child(rig); rig.setup("joueur"); _dead_shown = false
	_worn = {}; _eq = ["", "", "", ""]; held = "?"
	_item = MeshInstance3D.new(); _item.material_override = Models.mat
	_light = OmniLight3D.new(); _light.light_color = Color(1, .66, .32); _light.light_energy = 2.2; _light.omni_range = 13; _light.visible = false
	_flame = ViewModel.flame(); _flame.emitting = false
	_hold = Node3D.new(); _hold.add_child(_item); _hold.add_child(_light); _hold.add_child(_flame)
	if local: rig.lod = 0
	_shadow = false; if local: _shadow_only(true)
func set_item(id: String) -> void:
	if id == held: return
	held = id
	var m: Array = ViewModel.model_for(id); _item.mesh = m[0]
	var k: String = m[2]; _item.transform = Transform3D.IDENTITY; _hold.transform = Transform3D.IDENTITY
	## la main droite tient tout (le bras se plie seul), sauf l'arc, porte par la gauche
	var h: Node3D = rig.hand(); var to: Node3D = h
	if k == "bow":
		var l := _part("fore_L")
		if l: to = l; _hold.transform = h.transform
	if _hold.get_parent() != (to if id != "" else null):
		if _hold.get_parent(): _hold.get_parent().remove_child(_hold)
		if id != "": to.add_child(_hold)
	if m[0]:
		_item.scale = Vector3.ONE * m[1]
		if not Data.items[id].has("tool"): _item.position = -m[0].get_aabb().get_center() * m[1] + Vector3(0, .06, -.02)
	if k == "spear": _hold.rotation.x = -1.25
	elif k == "shovel": _hold.rotation.x = -2.2
	elif k in ["axe", "pick", "sword", "hoe", "rod"]: _hold.rotation.x = -.35
	_light.visible = id == "torche" and not local; _flame.emitting = id == "torche"
	if m[0]: _flame.position.y = m[0].get_aabb().end.y * m[1] * .8; _light.position.y = _flame.position.y + .1
	if local: _layers()
func set_equip(l: Array) -> void:
	if l == _eq: return
	for i in 4:
		if l[i] == _eq[i]: continue
		for n in _worn.get(i, []): if is_instance_valid(n): n.queue_free()
		_worn[i] = _dress(i, l[i]) if l[i] != "" else []
	_eq = l.duplicate()
	if local: _layers()
func _part(n: String) -> Node3D: return rig.find_child(n, true, false) as Node3D
## Pieces d'armure voxel posees sur les membres (reperes : pivots des articulations du modele joueur).
func _dress(i: int, id: String) -> Array:
	var t: Array = TINTS.get(id.get_slice("_", 1), ["#7a5a3a", "#4a3220"]); var a: String = t[0]; var b: String = t[1]; var r: Array = []
	var glow := .0 if not id.ends_with("cristal") else 1.0
	var add := func(part: String, l: Array) -> void:
		var q := _part(part)
		if q: var m := VB.node(l); q.add_child(m); r.append(m)
	match i:
		0:
			add.call("head", [[Vector3(0, .31, 0), Vector3(.33, .1, .33), a], [Vector3(0, .37, 0), Vector3(.24, .05, .26), b], [Vector3(0, .25, -.155), Vector3(.33, .04, .04), b], [Vector3(-.16, .2, .03), Vector3(.03, .2, .22), a], [Vector3(.16, .2, .03), Vector3(.03, .2, .22), a], [Vector3(0, .2, .16), Vector3(.3, .22, .03), a], [Vector3(0, .4, .02), Vector3(.05, .05, .2), a, glow]])
		1:
			add.call("body", [[Vector3(0, .27, -.125), Vector3(.42, .4, .03), a], [Vector3(0, .27, .125), Vector3(.42, .4, .03), a], [Vector3(-.205, .22, 0), Vector3(.025, .28, .25), b], [Vector3(.205, .22, 0), Vector3(.025, .28, .25), b], [Vector3(0, .3, -.145), Vector3(.09, .22, .02), b, glow]])
			for s: float in [-1.0, 1.0]: add.call("arm_L" if s < 0 else "arm_R", [[Vector3(s * .01, -.03, 0), Vector3(.17, .1, .19), a], [Vector3(s * .01, -.09, 0), Vector3(.155, .03, .175), b]])
		2:
			for s: String in ["L", "R"]:
				var x := -.0 if s == "L" else 0.0
				add.call("thigh_" + s, [[Vector3(x, -.2, 0), Vector3(.2, .3, .22), a], [Vector3(x, -.33, 0), Vector3(.21, .04, .23), b]])
				add.call("shin_" + s, [[Vector3(x, -.13, -.09), Vector3(.17, .24, .03), a], [Vector3(x, .0, -.1), Vector3(.12, .09, .04), b, glow]])
		3:
			if id == "masque_plongee": add.call("head", [[Vector3(0, .17, -.155), Vector3(.24, .11, .04), "#26343c"], [Vector3(0, .17, -.178), Vector3(.2, .075, .012), "#7fd4e6"], [Vector3(.17, .22, -.05), Vector3(.03, .34, .03), "#e0732c"]])
			elif id == "cape_plumes":
				var l: Array = []
				for y in 7: for x in range(-3, 4): l.append([Vector3(x * .07, .42 - y * .1, .22 + y * .008 + absi(x) * -.008), Vector3(.066, .11, .02), ["#b5532f", "#c9713d", "#d99a56", "#e6c284", "#efe3c4", "#5fa89a", "#2f6d6a"][clampi(y + (absi(x) % 2), 0, 6)]])
				add.call("body", l)
			else: add.call("body", [[Vector3(0, .1, .22), Vector3(.5, .85, .05), "#6b4a2f"], [Vector3(0, .49, .06), Vector3(.52, .12, .36), "#cdb994"], [Vector3(0, -.3, .23), Vector3(.52, .06, .07), "#cdb994"]])
	return r
func attack() -> void:
	if rig and not dead: rig.attack({"bow": "bow", "spear": "stab", "can": "use", "rod": "use"}.get(Data.items.get(held, {}).get("tool", ""), "punch" if held == "" else "swing" if Data.items[held].has("tool") else "use"))
func _layers() -> void: _shadow = not _shadow; _shadow_only(not _shadow)
func _shadow_only(on: bool) -> void:
	if on == _shadow: return
	_shadow = on
	for m in rig.find_children("*", "GeometryInstance3D", true, false): m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if on else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_flame.visible = not on
func _anim(dt: float) -> void:
	if dead != _dead_shown:
		if dead: rig.die(); _dead_shown = true
		else: rig.revive(); _dead_shown = false
	if dead: return
	rig.speed = speed
	rig.state = {"marche": "walk", "course": "run", "accroupi": "crouch", "saut": "jump", "nage": "swim", "plongee": "swim", "plane": "jump", "radeau": "idle", "assis": "sit", "monte": "ride", "mort": "dead"}.get(state, "idle")
	rig.rotation.x = lerp_angle(rig.rotation.x, -1.0 if state == "plane" else 0.0, minf(1, dt * 6))
	## a plat dans l'eau, le dos affleure la surface
	rig.position.y = lerpf(rig.position.y, (.38 if speed > .8 else .1) if state == "nage" else 0.0, minf(1, dt * 5))
	var f := global_position + Vector3.UP * 1.6 + Basis.from_euler(Vector3(pitch, yaw, 0)) * Vector3.FORWARD * 6
	rig.look = f if not dead else Vector3.ZERO
	var feu: bool = held == "torche" and state != "plongee" ## l'eau eteint la torche
	if feu != _flame.emitting: _flame.emitting = feu; _light.visible = feu and not local
	if state == "assis" and Game.structures: ## le corps reste face a l'avant du siege, seule la tete tourne
		var t: Transform3D = Game.structures.meubles.place(Net.me() if local else peer)
		if t != Transform3D.IDENTITY: rotation.y = t.basis.get_euler().y

# --- corps du joueur local
func drive(p: Node3D, dt: float, shown: bool) -> void:
	if dead and not p.dead: dead = false; _anim(0.0)
	dead = p.dead; state = p.state; speed = p.velocity.length() if state == "plongee" else Vector2(p.velocity.x, p.velocity.z).length() if p.mount == 0 else 0.0; yaw = p.yaw; pitch = p.pitch
	set_item(p.held_id()); set_equip(equip_of(p.inv)); rotation = Vector3(0, yaw, 0)
	position = Vector3(0, p._smooth, 0)
	_shadow_only(not shown); _anim(dt)
## Assis a califourchon sur l'assise de la creature affichee : jamais a cote, quel que soit le reseau.
func assis_sur(c: Creature, decal := Vector3.ZERO) -> void:
	var t := Monture.assise(c); var b := Basis(t.basis.get_rotation_quaternion().slerp(Quaternion(Vector3.UP, c.yaw), .4))
	rig.ecart = clampf(Monture.mesures(c).larg * .9, .28, .95); rig.assise = Harnais.posture(c.kind); global_transform = Transform3D(b, t.origin - b.y * _bassin() + decal)
func _bassin() -> float: return rig._b0.y + rig._legs[0].hip.y - .30 - .07 ## du dessous des cuisses aux pieds, assis
static func equip_of(inv: RefCounted) -> Array: return inv.EQUIP.map(func(e): return inv.equip[e].id if inv.equip[e] != null else "")

# --- avatar distant
func push(t: float, d: Dictionary) -> void:
	entendu = t
	if d.get("cid", 0) != cid: cid = d.get("cid", 0); _snap.clear(); _sur = Vector3.INF # du sol a la selle, rien a interpoler
	if d.has("ms"): # a l'heure de l'envoi, pas a celle de l'arrivee : les hasards du reseau ne font pas trembler une bete au galop
		var h: float = _env + wrapf(d.ms - fposmod(_env, 65536.0), -32768.0, 32768.0) if _env >= 0.0 else float(d.ms); var r := t - h * .001; _env = h; _ret = r if _snap.is_empty() or absf(r - _ret) > .5 or r < _ret else lerpf(_ret, r, .02); t = h * .001 + _ret
	_snap.append([t, d.pos, d.yaw, d.pitch, d]); if _snap.size() > 8: _snap.pop_front()
	if _snap.size() == 1: pos = d.pos; global_position = pos
	state = d.state; speed = d.speed; dead = d.dead; alpha_stealth = d.stealth
	set_item(d.item); set_equip(d.equip)
	if _seq >= 0 and d.seq != _seq: attack()
	_seq = d.seq
func _process(dt: float) -> void:
	if local or _snap.is_empty(): return
	var ici := Time.get_ticks_msec() * .001; _heure += dt; _heure = ici if absf(ici - _heure) > .1 else lerpf(_heure, ici, .04) # notre horloge avance d'un pas egal, image apres image
	var t := _heure - DELAY - (.05 if cid else 0.0) # une bete au galop va vite : un peu plus de marge contre les paquets en retard
	while _snap.size() > 2 and _snap[1][0] <= t: _snap.pop_front()
	var a: Array = _snap[0]; var b: Array = _snap[mini(1, _snap.size() - 1)]
	var u := clampf((t - a[0]) / maxf(b[0] - a[0], .001), 0, 1.3) if _snap.size() > 1 else 0.0
	var old := pos
	if (a[1] as Vector3).distance_squared_to(b[1]) > 225: u = 1
	pos = (a[1] as Vector3).lerp(b[1], u); yaw = lerp_angle(a[2], b[2], u); pitch = lerpf(a[3], b[3], u)
	global_position = global_position.lerp(pos, 1 - exp(-22 * dt)) if global_position.distance_to(pos) < 8 else pos
	var c: Creature = Game.players_root.monture_de(peer) if Game.players_root else null # nul quand la partie se ferme
	if cid: # l'assiette de sa monture ; chez l'hote, ni vitesse impossible ni saut
		var x: Dictionary = a[4]; var y: Dictionary = b[4]; _m = {"yaw": lerp_angle(x.cap, y.cap, u), "pitch": lerpf(x.tang, y.tang, u), "roll": lerpf(x.roulis, y.roulis, u), "speed": lerpf(x.allant, y.allant, u), "state": x.allure}
		if Net.is_host(): _borne(c, dt)
	_monte_t = minf(_monte_t + dt * 3.5, 1.0) if (c != null) == (_place != Transform3D.IDENTITY) else 0.0
	if c:
		if _monte_t == 0.0: _place = global_transform
		assis_sur(c)
		if _monte_t < 1.0: global_transform = _place.interpolate_with(global_transform, smoothstep(0.0, 1.0, _monte_t))
	else: _place = Transform3D.IDENTITY; rotation = Vector3(0, yaw, 0)
	_anim(dt)
	_step += Vector2(pos.x - old.x, pos.z - old.z).length()
	if _step > (2.5 if state == "course" else 1.7) and state in ["marche", "course"]: _step = 0; Sfx.at(Sfx.sol(pos, Game.world.height(pos.x, pos.z)), pos, -6 if state == "course" else -10, randf_range(.92, 1.08))
	if _label: _label.text = nom + ("\nà terre" if dead else "")
func pose() -> Dictionary: ## voir Players.pose
	if _m.is_empty() or not visible: return {}
	return {"pos": pos, "yaw": _m.yaw, "pitch": _m.pitch, "roll": _m.roll, "speed": _m.speed, "state": _m.state, "st": Monture.ETATS[_m.state], "vue": Basis.from_euler(Vector3(pitch, yaw, 0)) * Vector3.FORWARD}
## L'hote garde la monture d'un invite dans les limites de son espece ; trop loin de ce qu'il pretend, il est ramene.
func _borne(c: Creature, dt: float) -> void:
	if c == null: return
	if _sur == Vector3.INF: _sur = c.pos
	var l := pos - _sur; var h := Vector2(l.x, l.z); var m := (Monture.limite(Game.dressage.fiche_de(c.id)) * 1.25 + 2.0) * dt; _ruse -= dt
	if h.length() > 20.0 and _ruse <= 0.0: _ruse = 1.0; Game.players_root._recale.rpc_id(peer, _sur)
	h = h.limit_length(m); _sur += Vector3(h.x, clampf(l.y, -46.0 * dt, 30.0 * dt), h.y); pos = _sur
func _notification(w: int) -> void:
	if w == NOTIFICATION_PREDELETE and is_instance_valid(_hold) and _hold.get_parent() == null: _hold.free()
