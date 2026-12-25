extends CharacterBody3D
## Joueur local : deplacement, nage, planeur, camera, survie. Outils dans actions.gd, progression dans progress.gd.
signal stats_changed
signal inv_changed
signal slot_changed(i: int)
signal level_up(level: int)
signal died(why: String)
signal respawned
signal prompt_changed(text: String)
signal quest_changed
signal craft_changed
signal damaged(amount: float, from: Vector3) ## indicateur de degats de l'interface
signal hit_landed(dmg: float, crit: bool, pos: Vector3) ## touche confirmee sur une creature
signal fishing_changed(d: Dictionary) ## mini-jeu de peche, voir actions.gd

const Inventory := preload("res://scripts/player/inventory.gd")
const Progress := preload("res://scripts/player/progress.gd")
const Actions := preload("res://scripts/player/actions.gd")
const ViewModel := preload("res://scripts/player/viewmodel.gd")
const Avatar := preload("res://scripts/player/avatar.gd")

const WALK := 4.6; const RUN := 7.6; const CROUCH := 2.3; const SWIM := 3.1; const SWIM_FAST := 5.2
const JUMP := 7.6; const GRAVITY := 20.0; const STEP := .55
const EYE := 1.48; const EYE_CROUCH := .96; const FLOAT := 1.25 ## profondeur des pieds quand on flotte
const BUFF_NAMES := {"chaud": "Bien au chaud", "regen": "Régénération", "force": "Force", "vigueur": "Vigueur", "vitesse": "Vitesse"}

var inv := Inventory.new()
var progress: Node; var actions: Node; var hand: Node3D; var body: Node3D
var cam: Camera3D; var head: Node3D; var shape: CollisionShape3D
# progression, stockee dans progress.gd
var level: int: get = get_level
var xp: int: get = get_xp
var gold: int: get = get_gold, set = set_gold
var points: int: get = get_points
var skills: Dictionary: get = get_skills
var stats: Dictionary: get = get_stats
var biomes: Dictionary: get = get_biomes
var quests_done: int: get = get_quests
var craft_queue: Array: get = get_queue
func get_level() -> int: return progress.level
func get_xp() -> int: return progress.xp
func get_gold() -> int: return progress.gold
func set_gold(v: int) -> void: progress.gold = maxi(0, v); stats_changed.emit()
func get_points() -> int: return progress.points
func get_skills() -> Dictionary: return progress.skills
func get_stats() -> Dictionary: return progress.stats
func get_biomes() -> Dictionary: return progress.biomes
func get_quests() -> int: return progress.quests_done
func get_queue() -> Array: return progress.queue
# survie
var hp := 100.0
var max_hp: float: get = get_max_hp
var hunger := 100.0; var thirst := 100.0; var stam := 100.0; var air := 100.0
var max_stam := 100.0; var max_air := 100.0 ## jauges en pourcentage : les bonus ralentissent la baisse
var temp := 20.0 ## temperature ressentie, en degres
var exposure := 0.0 ## -1 gele .. 0 bien .. 1 brulant
var wet := 0.0
var buffs := {} ## nom -> secondes restantes
var dead := false; var death_why := ""; var spawn_point := Vector3.INF
var slot := 0
var prompt := ""; var target_info := {}
var sheltered := false; var sleeping := false; var _pluie := false; var _abri := 0.0; var _alerte := 0.0
# mouvement
var yaw := 0.0; var pitch := 0.0
var third := false; var state := "repos" ## repos marche course accroupi saut nage plongee plane mort radeau assis monte
var on_ground := true; var swimming := false; var submerged := false; var crouching := false; var running := false; var gliding := false
var raft := 0 ## id du radeau pilote, 0 sinon
var mount := 0; var monture: Node ## compagnon monte (cid), 0 sinon
var douce := false; var _ecart := Vector3.ZERO; var _bras := 1.0 ## chute amortie par la monture ; ecart entre les yeux et leur place, en montant et en descendant ; part deployee du recul de la camera
var assis := 0; var _sit_t := 0.0; var _sit_free := false ## id du siege occupe, 0 sinon
var climbing := false; var _climb_cd := 0.0; var _climb_y := 0.0; var _climb_t := 0.0 ## a l'echelle
var stun := 0.0; var _air_t := 0.0; var _jump_buf := 0.0; var _peak := 0.0
var _eye := EYE; var _smooth := 0.0; var _bob := 0.0; var _bob_amp := 0.0; var _roll := 0.0; var _land := 0.0
var _shake := 0.0; var _kick := Vector2.ZERO; var _step_d := 0.0; var _tp := 0.0; var zoom := 1.0
var _calm := 99.0; var _invuln := 3.0; var _slow := 0.0; var _tick := 0.0; var _hurt_t := 0.0; var _breathless := 0.0
var _ui := false; var _t := 0.0

func _ready() -> void:
	collision_layer = 1; collision_mask = 2 | 4 | 8
	floor_max_angle = deg_to_rad(52); floor_snap_length = .35; safe_margin = .02
	shape = CollisionShape3D.new(); var c := CapsuleShape3D.new(); c.radius = .3; c.height = 1.75; shape.shape = c; shape.position.y = .9; add_child(shape)
	head = Node3D.new(); head.name = "Tete"; add_child(head)
	cam = Camera3D.new(); cam.name = "Camera"; cam.near = .05; cam.far = 1800; cam.fov = Settings.v.fov; head.add_child(cam); cam.current = true; cam.add_child(Models.contour())
	progress = Progress.new(); progress.name = "Progression"; progress.p = self; add_child(progress)
	hand = ViewModel.new(); hand.name = "Main"; hand.p = self; cam.add_child(hand)
	body = Avatar.new(); body.name = "Corps"; body.local = true; add_child(body)
	actions = Actions.new(); actions.name = "Actions"; actions.p = self; add_child(actions)
	monture = preload("res://scripts/player/monture.gd").new(); monture.name = "Monture"; monture.p = self; add_child(monture)
	inv.changed.connect(func(): inv_changed.emit())
	Game.event.connect(_on_event)
	Settings.changed.connect(func(): cam.fov = Settings.v.fov)
	global_position = Vector3.ZERO
	Save.register("player", to_save, from_save, true)
	if not Game.pending.has("player"): _new_game()
	if DisplayServer.get_name() != "headless": Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _new_game() -> void:
	global_position = Game.world.find_spawn() if Game.world else Vector3.ZERO
	spawn_point = global_position
	inv.add("gourde"); inv.slots[0].data = {"eau": 5}
	inv.add("torche"); inv.add("baies", 5)
	hp = max_hp

# ------------------------------------------------------------------ entrees
func _busy() -> bool: return Game.ui_open or dead or sleeping or not Game.running
func _unhandled_input(e: InputEvent) -> void:
	if _busy(): return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var s: float = Settings.v.sensibilite * .01 / zoom
		yaw = wrapf(yaw - e.relative.x * s, -PI, PI)
		pitch = clampf(pitch - e.relative.y * s * (-1.0 if Settings.v.inverser_y else 1.0), -1.55, 1.55)
		hand.sway(e.relative)
	elif e is InputEventMouseButton and e.pressed:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and DisplayServer.get_name() != "headless": Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		var site: Node3D = actions.site()
		if site and site.actif and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]: site._molette(1 if e.button_index == MOUSE_BUTTON_WHEEL_UP else -1)
		elif e.button_index == MOUSE_BUTTON_WHEEL_UP: select(wrapi(slot - 1, 0, 9))
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN: select(wrapi(slot + 1, 0, 9))
	if e.is_action_pressed("vue"): third = not third
	for i in 9: if e.is_action_pressed("case_%d" % (i + 1)): select(i)
	if e.is_action_pressed("jeter"): drop(slot, -1 if Input.is_key_pressed(KEY_CTRL) else 1)

func select(i: int) -> void:
	if actions.site(): actions.site().quitter()
	if i == slot or i < 0 or i > 8: return
	slot = i; actions.cancel(); slot_changed.emit(i); Sfx.play("degaine" if actions.tool() in ["axe", "pick", "sword", "spear"] else "glisser", -5)
func held() -> Variant: return inv.slots[slot]
func held_id() -> String: return inv.slots[slot].id if inv.slots[slot] != null else ""

# ------------------------------------------------------------------ mouvement
static func ground(x: float, z: float) -> float: return Game.world.height(x, z) if Game.world else 0.0
## Le bonus d'endurance (Endurant, Vigueur) rend tout effort moins couteux.
func tire(n: float) -> void: stam = maxf(0, stam - n / (1.0 + progress.fx("stam") + (.4 if buffs.has("vigueur") else 0.0)))
func speed_factor() -> float:
	var f: float = 1.0 + progress.fx("speed") + (.2 if buffs.has("vitesse") else 0.0)
	if hunger <= 0 or thirst <= 0: f *= .75
	elif minf(hunger, thirst) < 15: f *= .9
	if exposure < -.6: f *= .85
	return f * (1.0 - _slow)

func _physics_process(dt: float) -> void:
	if not Game.running or Game.world == null: return
	_t += dt
	var free := not _busy() and stun <= 0
	if sleeping and not dead and not Game.ui_open and (Input.is_action_just_pressed("interagir") or Input.is_action_just_pressed("sauter")): Game.structures.wake()
	stun = maxf(0, stun - dt); _slow = move_toward(_slow, 0, dt * .5); _invuln = maxf(0, _invuln - dt)
	var iv := Input.get_vector("gauche", "droite", "avancer", "reculer") if free else Vector2.ZERO
	var want_jump := free and Input.is_action_pressed("sauter")
	if free and Input.is_action_just_pressed("sauter"): _jump_buf = .14
	_jump_buf -= dt
	var g := ground(position.x, position.z)
	var depth := -position.y ## eau au-dessus des pieds
	var deep := g < -FLOAT + .1
	var was_swim := swimming
	if raft: _raft_move(iv, dt); return
	if assis: _sit_move(iv, dt); return
	if mount: monture.bouge(iv, free, dt); return
	swimming = deep and depth > (FLOAT - .25 if swimming else FLOAT - .12) and not is_on_floor()
	if swimming and not was_swim:
		if velocity.y < -4: Sfx.at("plouf", global_position); _splash(20)
		gliding = false
	var dir := Vector3(iv.x, 0, iv.y).rotated(Vector3.UP, yaw)
	crouching = free and Input.is_action_pressed("accroupir") and not swimming and not dead
	if not crouching and shape.shape.height < 1.5 and test_move(global_transform, Vector3.UP * .6): crouching = true
	var h := 1.15 if crouching else 1.75
	if shape.shape.height != h: shape.shape.height = h; shape.position.y = h * .5 + .03
	var fwd := iv.y < -.3
	running = free and Input.is_action_pressed("courir") and iv.length() > .3 and (fwd or swimming) and not crouching and _breathless <= 0 and not actions.aiming()
	if dead: velocity.x = move_toward(velocity.x, 0, dt * 12); velocity.z = move_toward(velocity.z, 0, dt * 12)
	_climb_cd -= dt; climbing = _climb(iv, dir, dt) if not dead else false
	if climbing: running = false; gliding = false
	elif swimming: _swim(iv, dir, want_jump, depth, dt)
	else: _walk(dir, want_jump, g, depth, dt)
	var before := position
	if on_ground and not swimming and not climbing: _step_up(dt)
	move_and_slide()
	_after_move(before, was_swim, dt)
	var moved := Vector2(position.x - before.x, position.z - before.z).length()
	if moved < 2.0: progress.stats["nage" if swimming else "distance"] += moved
	_footsteps(moved, depth)
	_state(iv)

func _walk(dir: Vector3, want_jump: bool, _g: float, depth: float, dt: float) -> void:
	var sp := (CROUCH if crouching else RUN if running else WALK) * speed_factor()
	if actions.aiming() or actions.guarding: sp *= .55
	if depth > .35: sp *= lerpf(.85, .5, clampf((depth - .35) / .9, 0, 1)) ## patauger
	if on_ground and dir != Vector3.ZERO and position.y <= ground(position.x, position.z) + .06:
		var rise := ground(position.x + dir.x, position.z + dir.z) - position.y
		if rise > .55: sp *= clampf(1.0 - (rise - .55) * .55, .3, 1.0)
		elif rise < -.4: sp *= 1.06
	gliding = not on_ground and want_jump and velocity.y < 0 and _air_t > .35 and inv.worn("cape_plumes") and stam > 0 and not dead
	var acc := 42.0 if on_ground else (9.0 if gliding else 13.0)
	if on_ground and dir == Vector3.ZERO: acc = 34.0
	if gliding: sp = 10.5; dir = (dir * .6 - Basis(Vector3.UP, yaw).z).normalized()
	var hv := Vector3(velocity.x, 0, velocity.z)
	if on_ground or dir != Vector3.ZERO: hv = hv.move_toward(dir * sp, acc * dt)
	velocity.x = hv.x; velocity.z = hv.z
	if on_ground:
		_air_t = 0; _peak = position.y
		velocity.y = -1.0 if is_on_floor() else 0.0
	else:
		_air_t += dt; _peak = maxf(_peak, position.y)
		velocity.y -= GRAVITY * dt * (.82 if want_jump and velocity.y > 0 else 1.15 if velocity.y > 0 else 1.0)
		if gliding: velocity.y = maxf(velocity.y, lerpf(velocity.y, -1.7 - maxf(0, -pitch) * 3.5, 6 * dt)); _peak = position.y; tire(2.2 * dt)
	velocity.y = maxf(velocity.y, -9.0 if douce else -55.0)
	if _jump_buf > 0 and (on_ground or _air_t < .12) and _breathless <= 0 and not dead:
		_jump_buf = 0; _air_t = 1.0; on_ground = false; velocity.y = JUMP * (.9 if crouching else 1.0); tire(5); _calm = minf(_calm, 6); Sfx.play("esquive", -10)
	_depen_slope(dt)

## Echelle : avancer vers elle fait monter, reculer fait descendre, sauter lache prise. En haut, on prend pied tout seul.
const CLIMB := 2.7
func _climb(iv: Vector2, dir: Vector3, dt: float) -> bool:
	if _climb_cd > 0 or stun > 0 or Game.structures == null or not Game.structures.has_method("echelle"): return false
	var e: Dictionary = Game.structures.echelle(position)
	if e.is_empty(): return false
	var face: float = dir.dot(e.vers); var monte := face if absf(face) > .3 else -iv.y ## vers l'echelle : monter ; s'en eloigner : descendre
	if not climbing:
		if face < .45:
			if on_ground or velocity.y > 1.0 or iv == Vector2.ZERO: return false ## on passe devant sans s'accrocher
		if on_ground and position.y > e.haut - .25: return false
	elif on_ground and monte < 0: return false
	if _jump_buf > 0 and climbing:
		_jump_buf = 0; _climb_cd = .45; on_ground = false; _air_t = .3; _peak = position.y
		velocity = -(e.vers as Vector3) * 3.2 + Vector3.UP * 3.2 if monte <= 0 else dir * 2.0 + Vector3.UP * 5.0; return false
	if pitch < -.75 and monte > 0 and position.y > e.bas + .3: monte = -monte ## en regardant vers le bas, avancer fait descendre
	if monte > .5: _climb_t = _climb_t + dt if _climb_y > position.y - .01 else 0.0
	if _climb_t > .15: ## la tete touche une trappe fermee
		_climb_t = -1.0; Game.structures.pousse_trappe(e.id)
	_climb_y = position.y
	if Input.is_action_pressed("accroupir") and not _busy(): monte = -1.6
	var but: Vector3 = e.axe; var v := (but - position) * 9.0; v.y = 0; v = v.limit_length(2.5)
	if position.y >= e.haut - .06 and monte > 0: ## tout en haut : un pas sur le plancher
		velocity = (e.vers as Vector3) * 2.6 + Vector3.UP * (1.6 if position.y < e.haut + .1 else -.4); on_ground = false; _air_t = 0; _peak = position.y; return true
	velocity = Vector3(v.x, monte * CLIMB * (1.0 if stam > 5 else .6), v.z); on_ground = false; _air_t = 0; _peak = position.y; tire(absf(monte) * dt * 1.5)
	_step_d += absf(velocity.y) * dt
	if _step_d > .8: _step_d = 0; Sfx.at("grimpe", global_position, -3)
	return true

## Glissade sur les pentes tres raides.
func _depen_slope(dt: float) -> void:
	if not on_ground or is_on_floor(): return
	var n: Vector3 = Game.world.normal(position.x, position.z)
	if n.y < .5: velocity += Vector3(n.x, 0, n.z) * 26.0 * dt

func _swim(iv: Vector2, dir: Vector3, want_jump: bool, depth: float, dt: float) -> void:
	_air_t = 0; _peak = position.y; on_ground = false
	var under := depth > EYE + .05
	var sp := (SWIM_FAST if running else SWIM) * speed_factor()
	var v := dir * sp
	if iv != Vector2.ZERO and (under or pitch < -.35): ## sous l'eau on suit le regard
		v = (Basis.from_euler(Vector3(pitch, yaw, 0)) * Vector3(iv.x, 0, iv.y)) * sp
	var vy := v.y
	if want_jump: vy = 3.4
	elif Input.is_action_pressed("accroupir") and not _busy(): vy = -3.2
	elif not under: vy = clampf((depth - FLOAT) * 5.0, -1.5, 2.5) + sin(_t * 1.7) * .12 if v.y > -.5 else v.y ## flotter
	elif iv == Vector2.ZERO: vy = .8
	if dead: vy = .5
	if not under and vy > 0 and depth < FLOAT: vy = minf(vy, .2)
	## courant leger de surface, qui porte dans le sens de la nage
	var cur := Vector3(sin(position.z * .021 + _t * .05), 0, cos(position.x * .017)) * .28
	velocity = velocity.lerp(Vector3(v.x, vy, v.z) + cur, 1.0 - exp(-4.5 * dt))
	if _jump_buf > 0 and not under: ## sortie de l'eau : bond vers une berge, un ponton ou un radeau
		var f := Basis(Vector3.UP, yaw) * Vector3.FORWARD
		var edge := ground(position.x + f.x * 1.1, position.z + f.z * 1.1) > -FLOAT + .2 or test_move(global_transform.translated(Vector3.UP * .2), f * .7)
		if edge: _jump_buf = 0; velocity = f * 3.6 + Vector3.UP * 7.4; swimming = false; Sfx.at("plouf", global_position, -8)

## Franchit les petites marches des constructions.
func _step_up(dt: float) -> void:
	var hm := Vector3(velocity.x, 0, velocity.z) * dt
	if hm.length() < .004 or not test_move(global_transform, hm): return
	var up := global_transform.translated(Vector3.UP * STEP)
	if test_move(global_transform, Vector3.UP * STEP): return
	var ahead := hm + hm.normalized() * .12
	if test_move(up, ahead): return
	var k := KinematicCollision3D.new()
	if not test_move(up.translated(ahead), Vector3.DOWN * STEP, k): return
	var rise := STEP - k.get_travel().length()
	if rise > .02 and k.get_normal().y > .6: position.y += rise + .01; _smooth -= rise

func _after_move(before: Vector3, was_swim: bool, dt: float) -> void:
	var g := ground(position.x, position.z)
	## paroi de terrain : on ne grimpe pas une falaise
	if g - position.y > .75 and not swimming and g - ground(before.x, before.z) > .6:
		var gx := ground(position.x, before.z); var gz := ground(before.x, position.z)
		if gx - position.y <= .75: position.z = before.z; velocity.z = 0; g = gx
		elif gz - position.y <= .75: position.x = before.x; velocity.x = 0; g = gz
		else: position.x = before.x; position.z = before.z; velocity.x = 0; velocity.z = 0; g = ground(before.x, before.z)
	var vy := velocity.y
	var was := on_ground
	if swimming:
		if position.y < g + .05: position.y = g + .05; velocity.y = maxf(velocity.y, 0)
		if not was_swim: _smooth = 0
		return
	if position.y <= g + .001:
		if was: _smooth -= g - position.y ## marche de voxel : la camera rattrape en douceur
		position.y = g; velocity.y = maxf(vy, 0) if vy > 0 else 0.0; on_ground = velocity.y <= 0
	elif is_on_floor(): on_ground = true
	elif was and vy <= 0 and position.y - g < STEP: _smooth += position.y - g; position.y = g; on_ground = true
	else: on_ground = false
	_smooth = clampf(_smooth, -.9, .9)
	if on_ground and not was and _air_t > .1: _landed()
	elif not on_ground and was and _air_t == 0: _peak = position.y
	if dt > 0 and position.y < -80: position.y = g + 1

func _landed() -> void:
	var fall := _peak - position.y if not douce else 0.0
	douce = false
	if fall < .4: return
	_land = clampf(fall * .05, .03, .3)
	progress.stats.chute_max = maxf(progress.stats.chute_max, fall)
	Sfx.at(_ground_sound(), global_position, 2.0, .85)
	if fall > 5.0 and position.y > -.6:
		hurt(pow(fall - 4.5, 1.25) * 5.0, Vector3.INF, 0, "Une mauvaise chute")
		_slow = .5
	elif fall > 2: shake(.12)

func _raft_move(iv: Vector2, dt: float) -> void:
	actions.raft_tick(iv, dt)
	velocity = Vector3.ZERO; on_ground = true; swimming = false; running = false; crouching = false; gliding = false; _air_t = 0; _peak = position.y; state = "radeau"

## Assis : on ne bouge plus, l'endurance revient plus vite. Marcher, sauter ou s'accroupir fait lever.
const EYE_SIT := 1.28
func _sit_move(iv: Vector2, dt: float) -> void:
	var t: Transform3D = Game.structures.meubles.place(); _sit_t += dt
	var bouge := iv.length() > .3 or _jump_buf > 0 or (not _busy() and Input.is_action_pressed("accroupir"))
	if not bouge: _sit_free = true ## la touche tenue en arrivant ne compte pas
	if t == Transform3D.IDENTITY or (bouge and _sit_free): lever(Vector3(iv.x, 0, iv.y).rotated(Vector3.UP, yaw)); return
	var k := 1.0 - exp(-14.0 * dt); global_position = global_position.lerp(t.origin, k)
	if _sit_t < .35: yaw = lerp_angle(yaw, t.basis.get_euler().y, k)
	velocity = Vector3.ZERO; on_ground = true; swimming = false; running = false; crouching = false; gliding = false; climbing = false; _air_t = 0; _peak = position.y; state = "assis"
func lever(vers := Vector3.ZERO) -> void: ## quitte le siege, vers une place libre
	if assis == 0: return
	var q: Vector3 = Game.structures.meubles.sortie(vers); assis = 0
	if q != Vector3.INF: global_position = q
	velocity = Vector3.ZERO; _peak = position.y; Net.op("assoit", {})
## Le repos profite du confort des lieux (lit ou feu entoure de tableaux, de trophees...).
func rest() -> float: return 1.0 + (float(Game.structures.meubles.confort) if Game.structures and "meubles" in Game.structures else 0.0)

func _ground_sound() -> String: return "pas_plancher" if raft else Sfx.sol(position, ground(position.x, position.z))
func _footsteps(moved: float, _depth: float) -> void:
	_step_d += moved
	if swimming:
		if _step_d > 2.6: _step_d = 0; Sfx.at("nage", global_position, -5, randf_range(.9, 1.1))
	elif on_ground and _step_d > (2.5 if running else 1.7 if not crouching else 1.4):
		_step_d = 0; Sfx.at(_ground_sound(), global_position, -20.0 if crouching else -6.0 if running else -11.0, randf_range(.92, 1.08))
		if inv.equip.plastron != null and not crouching and Sfx.rigide(inv.equip.plastron.id): Sfx.at("pas_armure", global_position, -4.0 if running else -9.0)
func _splash(n: int) -> void:
	if Game.world.has_method("burst"): Game.world.burst(Vector3(position.x, .1, position.z), Color(.75, .9, 1), n)
func _state(iv: Vector2) -> void:
	state = "mort" if dead else ("plongee" if submerged else "nage") if swimming else "plane" if gliding else "marche" if climbing else "saut" if not on_ground and _air_t > .15 else "accroupi" if crouching else "course" if running else "marche" if iv != Vector2.ZERO else "repos"

# ------------------------------------------------------------------ camera
func shake(a: float) -> void: _shake = minf(1.0, _shake + a * (.45 if mount else 1.0))
func kick(x: float, y: float) -> void: _kick += Vector2(x, y)
func aim_dir() -> Vector3: return -cam.global_basis.z
func eye_pos() -> Vector3: return head.global_position
## Rayon d'action : part des yeux, vise le centre de l'ecran, meme en 3e personne.
func aim_ray() -> Array:
	var f := aim_dir()
	if _tp < .2: return [eye_pos(), f]
	return [eye_pos(), (cam.global_position + f * (cam.position.z + 9.0) - eye_pos()).normalized()]

func _process(dt: float) -> void:
	if not Game.running: return
	if Game.ui_open != _ui:
		_ui = Game.ui_open
		if DisplayServer.get_name() != "headless": Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if _ui else Input.MOUSE_MODE_CAPTURED
		if _ui: actions.cancel()
	_survive(dt)
	var hs := Vector2(velocity.x, velocity.z).length()
	_eye = lerpf(_eye, .35 if dead or sleeping else EYE_SIT if assis else EYE_CROUCH if crouching else EYE, 1 - exp(-11 * dt))
	_smooth = lerpf(_smooth, 0, 1 - exp(-13 * dt))
	_land = lerpf(_land, 0, 1 - exp(-8 * dt))
	_bob_amp = lerpf(_bob_amp, clampf(hs / RUN, 0, 1.1 if mount == 0 else .8) if on_ground and not raft else 0.0, 1 - exp(-8 * dt))
	_bob += hs * dt * (1.75 if mount == 0 else monture.cadence())
	_shake = maxf(0, _shake - dt * 1.7); _kick = _kick.lerp(Vector2.ZERO, 1 - exp(-9 * dt))
	var sh := _shake * _shake
	var side := Basis(Vector3.UP, yaw).x.dot(velocity) / RUN
	_roll = lerpf(_roll, -side * .018 + (sin(_t * .9) * .012 if swimming else 0.0) + (-side * .1 if gliding else 0.0) + (.5 if dead or sleeping else 0.0) if mount == 0 else monture.roulis * .4, 1 - exp(-7 * dt))
	head.position = Vector3(cos(_bob * .5) * .028 * _bob_amp, _eye + _smooth - _land + absf(sin(_bob * .5)) * .055 * _bob_amp - .025 * _bob_amp, 0)
	if mount: monture.tete(dt)
	_ecart *= exp(-9.0 * dt); head.position += _ecart
	head.rotation = Vector3(pitch + _kick.y + sh * .06 * sin(_t * 47), yaw + _kick.x + sh * .06 * sin(_t * 39 + 2), _roll + sh * .07 * sin(_t * 43 + 4))
	_tp = lerpf(_tp, 1.0 if third or dead else 0.0, 1 - exp(-10 * dt))
	_camera_arm(dt)
	zoom = lerpf(zoom, actions.zoom(), 1 - exp(-12 * dt))
	var wide := 1.0 + (.12 * clampf(hs / RUN, 0, 1.2) if running or gliding or (mount and monture.rapide()) else 0.0)
	cam.fov = lerpf(cam.fov, clampf(Settings.v.fov * wide / zoom, 20, 120), 1 - exp(-8 * dt))
	hand.visible = _tp < .25 and not dead
	body.drive(self, dt, _tp > .25)
	if mount and monture.creature(): body.assis_sur(monture.creature(), _ecart)
	submerged = ground(head.global_position.x, head.global_position.z) < 0 and head.global_position.y < -.02

## Monter ou descendre : les yeux glissent d'une place a l'autre.
func decale(o: Vector3) -> void: _ecart = o - head.global_position; if _ecart.length() > 14.0: _ecart = Vector3.ZERO
func _camera_arm(dt: float) -> void:
	if _tp < .02: cam.position = Vector3.ZERO; _bras = 1.0; return
	var o := head.global_position; var b := head.global_basis
	var loin: Vector2 = monture.recul() if mount else Vector2.ZERO
	var want := (b.z * (3.3 + loin.x) + b.y * (.16 + loin.y) + b.x * .55) * _tp
	var k := 1.0; var n := 8 if mount == 0 else 16; var m0 := o.y - ground(o.x, o.z) - .25
	for i in range(1, n + 1):
		var q := o + want * (float(i) / n); var m1 := q.y - ground(q.x, q.z) - .25
		if m1 < 0.0: k = (i - 1 + clampf(m0 / maxf(m0 - m1, .001), 0.0, 1.0)) / n; break
		m0 = m1
	var e := get_world_3d().direct_space_state; var libre := [k, k] # murs, puis arbres
	for i in 2:
		var hit := e.intersect_ray(PhysicsRayQueryParameters3D.create(o, o + want * k, [2, 4][i], [get_rid()])) if k > 0 else {}
		if hit: libre[i] = k * maxf(0, o.distance_to(hit.position) - .25) / maxf(.01, (want * k).length())
	k = minf(libre[0], libre[1]); _bras = minf(libre[0], lerpf(_bras, k, 1 - exp(-(16.0 if k < _bras else 4.0) * dt))); k = _bras # un mur l'arrete net, un tronc en douceur, et elle recule sans a-coup
	cam.position = head.global_basis.inverse() * (want * k)

# ------------------------------------------------------------------ survie
func get_max_hp() -> float: return 100.0 + (progress.fx("hp") if progress else 0.0)
func fx(k: String) -> float: return progress.fx(k)
func _survive(dt: float) -> void:
	if dead: return
	_calm += dt; _hurt_t = maxf(0, _hurt_t - dt)
	for b in buffs.keys():
		buffs[b] -= dt
		if buffs[b] <= 0: buffs.erase(b)
	var need: float = maxf(.3, 1.0 + progress.fx("need")) * [.7, 1.0, 1.15, 1.3][clampi(int(Settings.v.difficulte), 0, 3)]
	var effort := 1.6 if running else 1.0
	hunger = maxf(0, hunger - dt * .062 * need * effort * (1.3 if exposure < -.4 else 1.0))
	thirst = maxf(0, thirst - dt * .085 * need * effort * (1.0 + maxf(0, exposure) * 1.5))
	## endurance
	_breathless -= dt
	if running: tire(dt * (9.0 if swimming else 7.5)); _calm = minf(_calm, 5)
	elif _air_t < .2 and not gliding: stam += dt * (20.0 if hunger > 15 and thirst > 15 else 9.0) * (.6 if exposure < -.5 or swimming else 1.0) * (.5 if actions.guarding else 1.0) * (2.0 if assis else 1.0) * rest()
	stam = clampf(stam, 0, 100)
	if stam <= 0 and _breathless <= 0: _breathless = 1.6
	## souffle
	if submerged:
		var br: float = 28.0 * (1.0 + progress.fx("breath")) * maxf(1.0, inv.armor_sum("breath")) * (2.0 if mount else 1.0) # sa monture nage pour deux
		air = maxf(0, air - dt * 100.0 / br * (1.5 if running else 1.0))
		if air <= 0: _bleed(dt * 9.0, "La noyade")
	else: air = minf(100, air + dt * 45)
	_temperature(dt)
	## degats et regeneration
	if hunger <= 0: _bleed(dt * .6, "La faim")
	if thirst <= 0: _bleed(dt * .9, "La soif")
	if absf(exposure) > .85: _bleed(dt * (absf(exposure) - .7) * 4.0, "Le froid" if exposure < 0 else "La chaleur")
	var r := 0.0
	if hunger > 35 and thirst > 35 and _calm > 7 and absf(exposure) < .6: r = (.55 + (.45 if hunger > 75 and thirst > 75 else 0.0)) * (1.0 + progress.fx("regen")) * rest()
	if buffs.has("regen"): r += 1.2
	if hp > 0 and r > 0: hp = minf(max_hp, hp + r * dt)
	_tick -= dt
	if _tick <= 0: _tick = .2; stats_changed.emit()

func _temperature(dt: float) -> void:
	if Game.world == null: return
	var t: float = Game.world.temperature(global_position)
	var fire := 0.0
	if Game.structures:
		if Game.structures.has_method("heat_at"): fire = Game.structures.heat_at(global_position)
		_abri -= dt
		if _abri <= 0 and Game.structures.has_method("sheltered"): _abri = .5; sheltered = Game.structures.sheltered(global_position); _pluie = Game.world.local_weather(global_position) in ["pluie", "orage"]
	if sheltered: t = lerpf(t, 18.0, .45)
	if actions.torch_lit(): t += 3
	wet = clampf(wet + (dt * .8 if swimming or (mount and submerged) else (dt * .03 if _pluie and not sheltered else -dt * (.02 + fire * .02))), 0, 1)
	t -= wet * (12.0 if t < 26 else 8.0)
	t += fire if t < 24 else 0.0
	temp = lerpf(temp, t, 1 - exp(-dt * .5))
	var warm := inv.armor_sum("warm") + (.7 if buffs.has("chaud") else 0.0)
	var low := 8.0 - warm * 32.0; var high := 34.0 - maxf(0, warm - .25) * 9.0 + (6 if wet > .3 else 0)
	var goal := 0.0
	if temp < low: goal = -clampf((low - temp) / 22.0, .1, 1.0)
	elif temp > high: goal = clampf((temp - high) / 20.0, .1, 1.0)
	exposure = move_toward(exposure, goal, dt * (.02 if absf(goal) > absf(exposure) else .06))

## Perte de vie lente, sans secousse.
func _bleed(d: float, why: String) -> void:
	if dead: return
	hp -= d
	if _t >= _alerte: _alerte = _t + 2.0; damaged.emit(d, Vector3.INF); shake(.1)
	if hp <= 0: _die(why)
func heal(n: float) -> void:
	if not dead: hp = minf(max_hp, hp + n); stats_changed.emit()
func hurt(dmg: float, from := Vector3.INF, knock := 0.0, why := "") -> void:
	if dead or _invuln > 0 or dmg <= 0: return
	var d := dmg * float([.6, 1.0, 1.25, 1.5][clampi(int(Settings.v.difficulte), 0, 3)])
	var has_from: bool = from != Vector3.INF
	lever()
	if has_from:
		d *= 1.0 - minf(.75, inv.armor_sum("def_"))
		for e in inv.EQUIP: if inv.equip[e] != null and inv.equip[e].has("dur"): inv.wear(e)
		var to := (from - global_position); to.y = 0
		if actions.guarding and to.normalized().dot(-Basis(Vector3.UP, yaw).z) > .35 and stam > 8:
			d *= .4; tire(14); knock *= .5; Sfx.play("parade"); hand.recoil(.6)
		if knock > 0 and mount == 0 and to.length() > .01:
			velocity += -to.normalized() * knock + Vector3.UP * minf(5, knock * .45); on_ground = false; _air_t = .2
		var a := Basis(Vector3.UP, -yaw) * to.normalized()
		_kick += Vector2(a.x * .05, .04)
	hp -= d; _calm = 0
	if raft: actions.leave_raft()
	if sleeping: Game.structures.wake() ## un coup reveille
	shake(clampf(d / 45.0, .15, .8)); Sfx.play("blesse")
	actions.interrupt()
	damaged.emit(d, from); stats_changed.emit()
	if hp <= 0: _die(why)

func _die(why: String) -> void:
	if dead: return
	lever()
	hp = 0; dead = true; death_why = why if why != "" else "Tes blessures"
	if raft: actions.leave_raft()
	if sleeping: Game.structures.wake()
	raft = 0; buffs.clear(); actions.cancel(); progress.stats.morts += 1
	Sfx.play("mort_joueur"); shake(.8)
	for q in progress.queue.duplicate(): progress.cancel(0)
	if Settings.v.difficulte > 0:
		var l := inv.dump()
		var nom := str(Net.players[Net.me()].nom)
		if l: Game.players_root.drop_bag(global_position, l, ("Sac d'" if nom.left(1).to_lower() in "aeiouyàâéèêëîïôöùûüœ" else "Sac de ") + nom)
	stats_changed.emit(); died.emit(death_why)
## Reapparition au lit, sinon au point de depart.
func respawn() -> void:
	if not dead: return
	var bed: Variant = Game.structures.respawn_point() if Game.structures and Game.structures.has_method("respawn_point") else null
	if not bed is Vector3:
		bed = Game.world.find_spawn()
		if spawn_point != Vector3.INF and spawn_point.distance_to(bed) > 6.0: Game.toast.emit("Sans lit, tu repars du point de départ", "info")
	spawn_point = bed; global_position = bed
	position.y = maxf(position.y, ground(position.x, position.z))
	_revived(max_hp); hunger = maxf(hunger, 55); thirst = maxf(thirst, 55)
	if inv.slots.all(func(s): return s == null): inv.add("torche"); inv.add("baies", 3)
func revive() -> void: if dead: _revived(max_hp * .35)
func _revived(h: float) -> void:
	dead = false; sleeping = false; hp = h; velocity = Vector3.ZERO; air = 100; stam = 100; exposure = 0; wet = 0; temp = 20; _invuln = 5; _peak = position.y; _calm = 0; pitch = 0; stun = 0
	stats_changed.emit(); respawned.emit()

func _on_event(n: String, d: Dictionary) -> void:
	match n:
		"slept":
			hp = max_hp; stam = 100; exposure = 0; hunger = maxf(5, hunger - 14); thirst = maxf(5, thirst - 18)
			stats_changed.emit()
		"alerted": shake(.06)
		"set_spawn": if d.get("pos") is Vector3: spawn_point = d.pos
		"assis":
			assis = d.id; _sit_t = 0.0; _sit_free = false
			if assis and (dead or raft or sleeping): lever()
		"sleeping": lever(); sleeping = d.get("on", false); velocity = Vector3.ZERO
		"refill": actions.refill()
		"raft": lever(); actions.raft_changed(d.id, d.on)
		"tool_weak": actions.say(actions._need_text(d))

# ------------------------------------------------------------------ interface publique
func receive(items: Dictionary, xp_ := 0, gold_ := 0) -> void:
	for id in items:
		var n := int(items[id])
		if n > 0: give_or_drop(id, n, true)
		elif n < 0: ## l'hote debite un achat, une pose, une graine
			inv.remove(id, mini(-n, inv.count(id)))
			if Game.structures: Game.structures.solde(id, -n)
	if gold_ != 0: progress.gold = maxi(0, progress.gold + gold_); progress.stats.or_gagne += maxi(0, gold_); if gold_ > 0: Sfx.play("argent")
	progress.gain(xp_)
	stats_changed.emit()
## Une pile complete (usure, contenu) rendue par un coffre.
func receive_stack(s: Dictionary) -> void:
	var left := inv.add_slot(s); Sfx.play("ramasser", -8)
	if left > 0: var c := s.duplicate(true); c.n = left; Game.players_root.drop_bag(global_position, [c], Data.item_name(s.id))
func give_or_drop(id: String, n: int, collect := false) -> void:
	if n <= 0 or not Data.items.has(id): return
	var left := inv.add(id, n)
	if collect:
		Game.event.emit("collect", {"id": id, "n": n}); Sfx.play("ramasser", -8, randf_range(.95, 1.1))
	if left > 0:
		Game.toast.emit("Sac plein, posé à terre : %s" % Data.item_name(id), "mal")
		var s := Inventory.make(id, left)
		Game.players_root.drop_bag(global_position, [s], Data.item_name(id))
func learn(id: String) -> bool: return progress.learn(id)
func can_learn(id: String) -> bool: return progress.why_not(id) == ""
func learn_why(id: String) -> String: return progress.why_not(id)
func craft(i: int, times := 1) -> bool: return progress.craft(i, times)
func can_craft(i: int, times := 1) -> bool: return progress.craft_why(i, times) == ""
func craft_why(i: int, times := 1) -> String: return progress.craft_why(i, times)
func craft_time(i: int) -> float: return progress.craft_time(i)
func cancel_craft(k: int) -> void: progress.cancel(k)
func known(r: Dictionary) -> bool: return progress.known(r)
func stations() -> Array: return progress.stations()
func xp_need(l := -1) -> int: return Progress.xp_need(progress.level if l < 0 else l)
func quest() -> Dictionary: return progress.quest()
func quest_progress() -> int: return progress.quest_progress()
func stealth() -> float:
	var s: float = maxf(.2, 1.0 + progress.fx("stealth"))
	if crouching: s *= .5
	elif running or (mount and monture.rapide()): s *= 1.25
	elif Vector2(velocity.x, velocity.z).length() < .5: s *= .85
	if submerged: s *= .35
	if actions.torch_lit() and Game.is_night(): s *= 1.3
	return s
func armor() -> float: return inv.armor_sum("def_")

## Utilise une case : mange, boit, soigne, equipe ou prend en main.
func use(ref: Variant = -1) -> bool:
	if ref is int and ref < 0: ref = slot
	var s = inv.at(ref)
	if s == null or dead: return false
	if ref is String: return equip(ref)
	match Data.items[s.id].k:
		"food", "heal", "drink": return eat(ref)
		"armor": return equip(ref)
	if ref > 8:
		var f := inv.slots.find(null)
		inv.move(ref, f if f >= 0 and f < 9 else slot)
	else: select(ref)
	return true
## Cet aliment apporterait-il quelque chose maintenant ?
func nourrit(it: Dictionary) -> bool: return it.has("buff") or it.f > 0 and hunger <= 97 or it.w > 0 and thirst <= 97 or it.get("h", 0) > 0 and hp < max_hp
func eat(ref: Variant = -1) -> bool:
	if ref is int and ref < 0: ref = slot
	var s = inv.at(ref)
	if s == null or dead: return false
	var it: Dictionary = Data.items[s.id]
	match it.k:
		"drink":
			if int(s.get("data", {}).get("eau", 0)) <= 0: Game.toast.emit("La gourde est vide : remplis-la à l'eau douce", "mal"); return false
			if thirst > 97: return false
			s.data.eau -= 1; thirst = minf(100, thirst + 30); Sfx.play("boire"); inv.changed.emit(); stats_changed.emit()
			return true
		"food":
			if not nourrit(it): Game.toast.emit("Tu n'as plus faim", "info"); return false
			hunger = minf(100, hunger + float(it.f)); thirst = clampf(thirst + float(it.w), 0, 100)
			var h := float(it.get("h", 0))
			if h > 0: heal(h)
			elif h < 0: hp = maxf(1, hp + h); shake(.15); Game.toast.emit("Cru, ça passe mal…", "mal")
		"heal":
			if hp >= max_hp: Game.toast.emit("Tu es en pleine forme", "info"); return false
			heal(float(it.h))
		_: return false
	if it.has("buff"): buffs[it.buff[0]] = maxf(buffs.get(it.buff[0], 0.0), float(it.buff[1]))
	inv.take(ref, 1); Sfx.play("manger" if it.k == "food" else "boire" if it.k == "drink" else "equipe_cuir")
	Game.event.emit("eat", {"id": s.id}) ## referme aussi les plaies, voir CreatureFx
	stats_changed.emit()
	return true
## Equipe une case du sac, ou retire un equipement si on donne son nom.
func equip(ref: Variant) -> bool:
	var ok := false; var id := "" if ref is String or inv.at(ref) == null else str(inv.at(ref).id)
	if ref is String:
		var f := inv.slots.find(null)
		ok = f >= 0 and inv.move(ref, f)
	else:
		var s = inv.at(ref)
		ok = s != null and Data.items[s.id].k == "armor" and inv.move(ref, Data.items[s.id].slot)
	if ok: Sfx.play("equipe_fer" if not ref is String and Sfx.rigide(id) else "equipe_cuir")
	return ok
## Jette n objets d'une case (n < 0 : toute la pile).
func drop(ref: Variant, n := -1) -> void:
	var s = inv.take(ref, n)
	if s == null: return
	if ref is int and ref == slot: actions.cancel() ## la ligne de peche ou l'arc tendu ne restent pas en l'air
	var f := Basis(Vector3.UP, yaw) * Vector3.FORWARD
	Game.players_root.drop_bag(global_position + f * 1.3 + Vector3.UP * .1, [s], Data.item_name(s.id))

func to_save() -> Dictionary:
	var pos := global_position if not dead else (spawn_point if spawn_point != Vector3.INF else global_position)
	if assis: var q: Vector3 = Game.structures.meubles.sortie(); pos = q if q != Vector3.INF else pos
	if mount and not dead: pos = monture.sortie(); pos.y = maxf(ground(pos.x, pos.z), minf(pos.y, 0.0) if monture.genre != "terre" else pos.y) # on reprend a pied, a cote d'elle
	var d := {"pos": pos, "yaw": yaw, "pitch": pitch, "hp": hp if not dead else max_hp, "hunger": hunger, "thirst": thirst, "stam": stam, "exposure": exposure, "wet": wet, "buffs": buffs.duplicate(), "slot": slot, "spawn": spawn_point, "third": third, "inv": inv.to_save(), "mort": dead}
	d.merge(progress.to_save().duplicate(true))
	return d
func from_save(d: Dictionary) -> void:
	progress.from_save(d.duplicate(true))
	inv.from_save(d.get("inv", {}))
	global_position = d.get("pos", Vector3.ZERO); position.y = maxf(position.y, ground(position.x, position.z)); _peak = position.y
	yaw = d.get("yaw", 0.0); pitch = d.get("pitch", 0.0); hp = clampf(d.get("hp", 100.0), 1, max_hp); hunger = d.get("hunger", 100.0); thirst = d.get("thirst", 100.0); stam = d.get("stam", 100.0)
	exposure = d.get("exposure", 0.0); wet = d.get("wet", 0.0); buffs = d.get("buffs", {}).duplicate(); slot = d.get("slot", 0); spawn_point = d.get("spawn", global_position); third = d.get("third", false)
	dead = d.get("mort", false)
	if dead: respawn() ## quitter mort, puis revenir : on reapparait comme avec le bouton
	stats_changed.emit(); slot_changed.emit(slot)
