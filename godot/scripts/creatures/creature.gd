class_name Creature extends Node3D
## Une creature visible. Chez l'hote son cerveau la deplace ; chez les invites elle suit les paquets recus.
enum St {REPOS, MARCHE, GUET, CHASSE, NAGE, VOL, PIQUE, POSE, DORT, MORT, CHARGE, BROUTE, ETOURDI, AFFUT, SOUFFLE} ## 16 au plus : 4 bits sur le reseau
const Harnais := preload("res://scripts/creatures/harnais.gd")
const DELAY := 0.13 ## retard d'interpolation chez les invites
## Alphas : quatre variantes, chacune avec sa robe et son caractere. [nom, base de la robe, lueur, jauge]
const ALPHAS := [["alpha de braise", Color(.16, .03, .01), Color(1.0, .22, .04), "e0541c"], ["alpha de givre", Color(.55, .74, .86), Color(.25, .75, 1.0), "3aa6d8"], ["alpha des ombres", Color(.035, .02, .06), Color(.62, .12, 1.0), "8a3ad0"], ["alpha doré", Color(.62, .40, .08), Color(1.0, .72, .16), "d8a01e"]]
var id := 0; var kind := ""; var def: Dictionary; var alpha := false; var variant := 0; var size_ := 1.0
var hp := 1.0; var max_hp := 1.0; var dead := false
var pos: Vector3: ## position au sol (repere monde)
	get: return position
	set(v): position = v
var yaw := 0.0; var pitch := 0.0; var roll := 0.0; var speed := 0.0; var st := St.REPOS
var look_at_peer := 0 ## joueur que la tete suit
var height := 1.0; var radius := 1.0 ## demi-encombrement horizontal du corps ; reach_sphere englobe tout
var sphere := 1.0; var center := Vector3.ZERO
var brain: CreatureBrain ## hote seulement
var hurt_by := {} ## peer -> degats
var aides := {} ## compagnon (cid) -> degats ; calme : instant jusqu'auquel une bete relachee ignore les joueurs
var calme := 0.0
var parts := {} ## nom de piece -> Node3D
var rig: CreatureRig
var mgr: Node3D
var hunting := false; var far := 0.0; var open := 1.0; var open_t := 0.0
var _boxes: Array = [] ## [noeud, AABB, tete?]
var _snap: Array = [] ## invites : [temps, pos, yaw, pitch, roll]
var seen := 0.0 ## invites : age du dernier paquet
var _bar: CreatureBar; var _body: AnimatableBody3D; var _shape: CollisionShape3D
var _death := 0.0; var _song := randf_range(2, 14); var _step := 0.0; var _last := Vector3.ZERO; var _vis_t := randf(); var _cam_d := 0.0
var _rank := 0; var _glide := randf() * 7.0; var _fall := 0.0; var _murmur := randf_range(6, 25); var _aile := 0.0
func setup(id_: int, k: String, a: bool, m: Node3D, v := 0) -> void:
	id = id_; kind = k; alpha = a; variant = v; mgr = m; def = Data.creatures[k]; name = "C%d" % id
	size_ = 1.35 if alpha else (randf_range(.94, 1.06) if def.k != "fish" else 1.0)
	max_hp = float(def.hp) * (3.0 if alpha else 1.0); hp = max_hp
	rig = CreatureRig.new(); add_child(rig); rig.setup(k); rig.scale = Vector3.ONE * size_
	if alpha: _alpha_look()
	_measure()
	if def.k in ["biped", "quad"] and height > .8:
		_body = AnimatableBody3D.new(); _body.sync_to_physics = false; _body.collision_layer = 8; _body.collision_mask = 0
		_shape = CollisionShape3D.new(); var cap := CapsuleShape3D.new(); cap.radius = maxf(radius * .42, .18); cap.height = maxf(radius * 2.0, cap.radius * 2.0 + .01); _shape.shape = cap
		_shape.rotation.x = PI / 2; _shape.position = Vector3(0, height * .52, 0); _shape.disabled = true; _body.add_child(_shape); add_child(_body)
	Harnais.suit(self) # selle et collier des compagnons
func retaille(s: float) -> void: ## un compagnon garde sa taille d'une apparition a l'autre
	var k := s / size_; size_ = s; rig.scale = Vector3.ONE * s; height *= k; radius *= k; center *= k; sphere = (sphere - .35) * k + .35
func _alpha_look() -> void: ## yeux ardents et robe marquee
	for n in rig.find_children("*", "MeshInstance3D", true, false): (n as MeshInstance3D).material_overlay = _overlay(variant)
static var _ov := {}
static func _overlay(v: int) -> ShaderMaterial:
	if not _ov.has(v):
		var s := Shader.new()
		s.code = "shader_type spatial;\nrender_mode blend_mix, depth_draw_never, specular_disabled;\nuniform vec3 robe; uniform vec3 lueur; uniform float motif = 0.0;\nvarying vec3 lp;\nvoid vertex(){ lp = VERTEX; }\nvoid fragment(){ float r = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0); float w = motif < .5 ? sin(lp.z * 9.0 + sin(lp.y * 7.0) * 1.4) : motif < 1.5 ? sin(lp.x * 8.0) * sin(lp.y * 8.0 + 1.0) * sin(lp.z * 8.0) * 2.4 : motif < 2.5 ? .8 : sin(lp.y * 14.0 + sin(lp.z * 5.0)); float b = step(.55, w); ALBEDO = robe; EMISSION = lueur * r * (.7 + .3 * sin(TIME * 3.0)); ALPHA = clamp(b * (motif > 1.5 && motif < 2.5 ? .62 : .46) + r * .55, 0.0, .82); }"
		var m := ShaderMaterial.new(); m.shader = s; m.set_shader_parameter("robe", ALPHAS[v][1]); m.set_shader_parameter("lueur", ALPHAS[v][2]); m.set_shader_parameter("motif", float(v)); _ov[v] = m
	return _ov[v]
func _measure() -> void:
	var tot := AABB(); var first := true
	for n in rig.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null: continue
		var bb := mi.mesh.get_aabb(); var nm := String(mi.name)
		parts[nm] = mi; _boxes.append([mi, bb, nm.begins_with("head") or nm.begins_with("jaw")])
		var x := _to_self(mi) * bb
		tot = x if first else tot.merge(x); first = false
	if first: tot = AABB(Vector3(-.3, 0, -.3), Vector3(.6, .6, .6))
	center = tot.get_center(); height = maxf(tot.end.y, .2); sphere = tot.size.length() * .5 + .35
	# encombrement utile : le corps, pas la queue ni les ailes
	var b: Node3D = parts.get("body")
	radius = maxf(((_to_self(b) * (b as MeshInstance3D).mesh.get_aabb()).size.z * .5) if b is MeshInstance3D else tot.size.z * .25, .12)
func _to_self(n: Node3D) -> Transform3D:
	var t := Transform3D(); var x: Node = n
	while x != self and x is Node3D: t = (x as Node3D).transform * t; x = x.get_parent()
	return t
func title() -> String: return ("%s, %s" % [def.n, ALPHAS[variant][0]]) if alpha else String(def.n)
func killer() -> String: return ("Une " if def.get("f", false) else "Un ") + String(def.n).to_lower() + (" alpha" if alpha else "")
func fwd() -> Vector3: return Vector3(-sin(yaw), 0, -cos(yaw))
func head_pos() -> Vector3:
	var h: Node3D = parts.get("head", parts.get("jaw")) # les requins n'ont qu'une machoire
	return h.global_position if h else position + Vector3(0, height * .8, 0)
func apply_pose() -> void:
	transform = Transform3D(Basis.from_euler(Vector3(pitch, yaw, roll)), position)
# --- rendu commun a tous
func _process(dt: float) -> void:
	if Game.world == null: return # partie quittee pendant cette image
	if dead: _dying(dt); return
	if brain == null and not (Game.player and Game.player.monture.suit(self)): _interp(dt)
	_vis_t -= dt; _glide += dt
	if brain and _rank > 2 and _vis_t > 0.0: return # au loin et chez l'hote : le strict necessaire
	if _vis_t <= 0.0:
		_vis_t = .3
		var cam := get_viewport().get_camera_3d(); _cam_d = cam.global_position.distance_to(position) if cam else 0.0
		rig.ground = Game.world.height if _cam_d < 30.0 and def.k in ["biped", "quad"] and st != St.NAGE else Callable()
		if _shape: _shape.disabled = _cam_d > 26.0 or not mgr.solide(self)
		visible = _cam_d < (75.0 if def.k == "fish" else (110.0 if height < .7 else 230.0))
		_sounds(.3)
	rig.speed = speed; rig.state = _rig_state()
	var t: Variant = mgr.peer_pos(look_at_peer) if look_at_peer != 0 else null
	rig.look = (t as Vector3) + Vector3(0, 1.2, 0) if t is Vector3 else Vector3.INF
	if height > 2.0 and _cam_d < 60.0 and def.k in ["biped", "quad"]: _steps()
	elif height > .7 and speed > 4.5 and _cam_d < 38.0 and def.k in ["biped", "quad"] and st != St.NAGE: _galope()
	_last = position
func _rig_state() -> String:
	match st:
		St.MARCHE: return "walk"
		St.GUET: return "alert"
		St.CHASSE: return "run"
		St.NAGE: return "swim"
		St.PIQUE: return "dive"
		St.DORT: return "sleep"
		St.CHARGE: return "charge"
		St.BROUTE: return "eat"
		St.ETOURDI: return "stagger"
		St.AFFUT: return "ambush"
		St.SOUFFLE: return "breath"
		St.VOL: return "glide" if height > .6 and pitch < .12 and fmod(_glide, 7.0) > 4.5 else "fly" # il bat des ailes pour monter
	return "idle"
func _steps() -> void:
	_step += Vector2(position.x - _last.x, position.z - _last.z).length()
	if _step > height * .62:
		_step = 0.0
		if st == St.NAGE: return
		Sfx.at("pas_geant", position, clampf(height * 2.6 - 9.0, -10, 5), clampf(3.0 / height, .6, 1.3))
		var p := clampf((height - 2.0) * .16, 0, .5) * clampf(1.0 - _cam_d / (10.0 + height * 5.0), 0, 1)
		if p > .03: mgr.fx.shake(p + .12)
func _galope() -> void: ## bete moyenne lancee : deux appuis par foulee
	_step += Vector2(position.x - _last.x, position.z - _last.z).length()
	if _step > clampf(height * 1.7, 1.6, 3.2): _step = 0.0; Sfx.at("galop", position, clampf(height * 5.0 - 12.0, -9.0, -2.0), clampf(1.5 - height * .3, .85, 1.3))
func mache(vol := 0.0) -> void: ## mastication, selon la taille
	Sfx.at("mache_petit" if height < .8 else "mache" if height < 2.6 else "mache_geant", head_pos(), vol, clampf(1.18 - height * .06, .8, 1.15))
func _sounds(dt: float) -> void:
	if def.k == "bird":
		_song -= dt
		if _song <= 0.0:
			_song = randf_range(7, 26)
			if _cam_d < 60.0: cry(-1.0)
	elif st not in [St.CHASSE, St.DORT, St.AFFUT]:
		_murmur -= dt
		if _murmur <= 0.0:
			_murmur = randf_range(14, 40) if height > .7 else randf_range(22, 60)
			if _cam_d < 70.0: murmure()
	if st == St.VOL and def.k == "fly" and _cam_d < 60.0: ## grands battements d'ailes
		_aile -= dt
		if _aile <= 0.0: _aile = clampf(.45 + height * .12, .5, 1.5); Sfx.at("ailes", position, clampf(height * 1.2 - 6.0, -8.0, 4.0), clampf(1.5 - height * .09, .6, 1.5))
func murmure() -> void: ## un predateur gronde, les autres appellent doucement
	if (def.get("cri", []) as Array).any(func(x: Variant) -> bool: return x in Sfx.GROGNEURS): Sfx.at("grogne_geant" if height > 2.0 else "grogne", head_pos(), 0.0, clampf(1.25 - height * .1, .75, 1.35))
	else: cry(-9.0, 1.05)
func _assaut(t: float, coup: String, vol := 0.0) -> void: ## avertit au debut du geste, frappe quand il porte
	Sfx.at("assaut_geant" if height > 2.0 else "assaut", head_pos(), clampf(height * 2.0 - 5.0, -5.0, 3.0), clampf(1.35 - height * .12, .78, 1.4))
	_tard(t, coup, vol)
func _tard(t: float, coup: String, vol := 0.0) -> void: get_tree().create_timer(maxf(t, .02), false).timeout.connect(_porte.bind(coup, vol))
func _porte(n: String, vol: float) -> void:
	if not dead and is_inside_tree(): Sfx.at(n, head_pos(), clampf(height * 1.5 - 4.0, -6.0, 3.0) + vol, clampf(1.25 - height * .1, .7, 1.25))
func cry(vol := 0.0, p := 1.0) -> void: ## cri de l'espece : def.cri = [son, hauteur, volume]
	var s: Array = def.get("cri", []); if s.is_empty(): return
	Sfx.at(s[0], head_pos(), float(s[2]) + vol, float(s[1]) * p * (.85 if alpha else 1.0) * randf_range(.95, 1.05))
## Animation d'action, declenchee par l'hote chez tous.
func play_act(type: String, to: Vector3, t: float) -> void:
	if dead: return
	mgr.acte.emit(self, type)
	match type:
		"cry": rig.roar(.8); cry()
		"roar": rig.roar(1.5); cry(3.0)
		"bite", "wall": rig.attack("bite", t / .45 if t > 0.0 else 0.0); _assaut(t, "morsure") # impact du rig a 45 % de la duree
		"claw": rig.attack("claw", t / .45); _assaut(t, "griffe")
		"headbutt": rig.attack("horn", t / .45); cry(-3.0, 1.1); _tard(t, "coup_corne")
		"tail": rig.attack("tail", t / .45); cry(-4.0, 1.1); _tard(t * .5, "queue")
		"stomp": rig.attack("stomp", t / .45); cry(-3.0, .95); _tard(t, "pas_geant", 5.0)
		"boom": mgr.fx.ring(to, t); Sfx.at("pas_geant", to, 8.0, .7)
		"leap": rig.attack("leap", .9); cry(-2.0, 1.2)
		"charge": rig.roar(t); cry(1.0, .9)
		"dive": rig.roar(.4); cry(2.0)
		"spit":
			mgr.fx.spit(head_pos() + fwd() * .3, to, t); Sfx.at("crachat", head_pos(), 2.0)
		"crache": rig.attack("spit", t / .45); cry(-4.0, 1.2)
		"splash": Sfx.at("plouf", position, 2.0, .8)
		"grab": rig.attack("grab", t / .45); cry(-3.0, .8)
		"secoue": rig.attack("shake", .5); Sfx.at("morsure", head_pos(), 0.0, .8)
		"souffle": rig.inhale(t, to.x > .5); cry(-2.0, .6); mgr.fx.gather(self, t, int(to.x))
		"jet": mgr.fx.jet(self, t, int(to.x)); Sfx.at("souffle", head_pos(), 4.0, .75 if to.x > .5 else 1.25)
		"appel": rig.roar(t); cry(5.0, 1.18); mgr.fx.ring(position, 6.0 + height)
		"affut": mgr.fx.rustle(position, height, int(t))
		"eclat": rig.attack("bite", t / .45); _tard(t, "decharge", -6.0); mgr.fx.spark(self, t, false)
		"decharge": mgr.fx.spark(self, t, true); Sfx.at("decharge", position, 3.0, .85)
		"gratte": rig.attack("scrape", t); Sfx.at("creuser", position, 1.0, .7); mgr.fx.rustle(position, height, 0)
func play_hit(ratio: float, from: Vector3, crit: bool, mine := false) -> void:
	rig.hurt_flash()
	if _bar == null:
		_bar = CreatureBar.new(); add_child(_bar); _bar.setup(self); _bar.position = Vector3(0, height + .35 + height * .08, 0)
	_bar.ping(ratio)
	var c := position + Vector3(0, height * .55, 0); var o := (c - from).normalized() if from != Vector3.ZERO else Vector3.ZERO
	mgr.fx.burst(head_pos() if crit else c - o * radius * .5, mgr.fx.colors_of(self), 22 if crit else 12, clampf(height * .035, .03, .11), 3.0, -o * .5, CreatureFx.GOUTTE); mgr.fx.choc(head_pos() if crit else c - o * radius * .7, clampf(height * .16, .16, .55) * (1.4 if crit else 1.0))
	if not mine: Sfx.at("coup_chair", position, 1.0, .85 if crit else 1.0) # l'attaquant l'entend par Actions.strike
func die() -> void:
	if dead: return
	dead = true; _death = 0.0; if _shape: _shape.disabled = true
	rig.speed = 0.0; rig.look = Vector3.INF; rig.die(); cry(0.0, .78)
	if _bar: _bar.ping(0)
func _dying(dt: float) -> void:
	_death += dt
	var g: float = Game.world.height(position.x, position.z) if Game.world else 0.0; var wait := 1.2 if height < .7 else 2.8
	if g < -.2: g = maxf(g, minf(position.y, -.15)) # l'eau porte les cadavres
	if def.k in ["swim", "fish"]: position.y = maxf(minf(position.y + dt * .4, -.2), g)
	elif position.y > g + .05: # tombe du ciel, et ne se defait qu'une fois a terre
		_fall += 14.0 * dt; position.y = maxf(position.y - _fall * dt, g); _death = minf(_death, wait - .8)
	else: _fall = 0.0; position.y = g
	if not def.k in ["biped", "quad"]: pitch = lerpf(pitch, 0.0, minf(dt * 5, 1)); roll = lerpf(roll, 0.0, minf(dt * 5, 1)); apply_pose()
	if _death > wait:
		mgr.fx.dissolve(self); Sfx.at("bruisse", position, -3.0, .7); queue_free()
# --- invites
func push(now: float, p: Vector3, y: float, pi: float, r: float, sp: float, s: int, lk: int) -> void:
	seen = 0.0; speed = sp; st = s as St; look_at_peer = lk
	if _snap.is_empty(): position = p; yaw = y; pitch = pi; roll = r; apply_pose(); _last = p
	_snap.append([now, p, y, pi, r])
	if _snap.size() > 6: _snap.pop_front()
func _interp(dt: float) -> void:
	seen += dt
	if _snap.is_empty(): return
	var t := Time.get_ticks_msec() * .001 - DELAY
	while _snap.size() > 2 and _snap[1][0] <= t: _snap.pop_front()
	var a: Array = _snap[0]
	if _snap.size() == 1: position = position.lerp(a[1], minf(dt * 8, 1)); apply_pose(); return
	var b: Array = _snap[1]; var u := clampf((t - a[0]) / maxf(b[0] - a[0], .001), 0.0, 1.35) # courte extrapolation
	if (a[1] as Vector3).distance_squared_to(b[1]) > 400.0: u = 1.0
	position = (a[1] as Vector3).lerp(b[1], u); yaw = lerp_angle(a[2], b[2], u); pitch = lerpf(a[3], b[3], u); roll = lerpf(a[4], b[4], u)
	apply_pose()
## Tir : distance d'impact ou -1 ; met crit a jour.
var ray_crit := false
func ray_test(from: Vector3, dir: Vector3, dist: float) -> float:
	var c := transform * center; var oc := c - from; var tca := oc.dot(dir)
	if tca < -sphere or tca - sphere > dist or oc.length_squared() - tca * tca > sphere * sphere: return -1.0
	var best := INF; ray_crit = false; var pad := clampf(.16 - height * .05, .03, .12)
	if def.k in ["bird", "fish"]: pad = .16
	for e in _boxes:
		var inv := (e[0] as Node3D).global_transform.affine_inverse(); var lf := inv * from; var ld := (inv.basis * dir); var bb: AABB = (e[1] as AABB).grow(pad)
		var h := _slab(bb, lf, ld)
		if h >= 0.0 and h <= dist:
			if h < best: best = h
			if e[2] and h < best + .25: ray_crit = true
	return best if best < INF else -1.0
static func _slab(b: AABB, o: Vector3, d: Vector3) -> float:
	var t0 := 0.0; var t1 := INF
	for i in 3:
		var lo := b.position[i]; var hi := b.end[i]
		if absf(d[i]) < 1e-7:
			if o[i] < lo or o[i] > hi: return -1.0
			continue
		var a := (lo - o[i]) / d[i]; var c := (hi - o[i]) / d[i]
		if a > c: var s := a; a = c; c = s
		t0 = maxf(t0, a); t1 = minf(t1, c)
		if t0 > t1: return -1.0
	return t0
