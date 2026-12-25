extends Node3D
## Bras et objet tenu en vue subjective. Joue anticipation, impact et recul ; actions.gd donne le tempo.
const SHOULDER := Vector3(.5, -.62, .22)
const REST := Vector3(.31, -.265, -.55)
const MAIN := 1.12 ## taille de la main
const TAILLE := .86 ## outils un peu reduits : l'arme ne remplit pas l'ecran
const COUCHE := 1 << 17 ## bras et objet tenu : la torche ne les brule pas de sa lumiere
const PRISES := {"arbalete": Vector3(0, -.075, .06), "canne": Vector3(0, -.14, 0), "sifflet": Vector3(0, -.13, 0)} ## point tenu, si ce n'est pas l'origine du modele
var p: Node3D
var _rig := Node3D.new(); var _pivot := Node3D.new(); var _item := MeshInstance3D.new(); var _arm: MeshInstance3D; var _main := MeshInstance3D.new(); var _douce := OmniLight3D.new()
var light := OmniLight3D.new(); var _flame: CPUParticles3D
var id := "?"; var _kind := ""; var _len := .6
var _anim := ""; var _u := 1.0; var _dur := .5; var _freeze := 0.0; var _alt := false
var _sway := Vector2.ZERO; var _rec := 0.0; var _equip := 1.0; var _t := 0.0; var draw := 0.0; var _vel := Vector3.ZERO
var _arrow := MeshInstance3D.new(); var _fiole: MeshInstance3D; var _bola: Node3D; var _sif := MeshInstance3D.new(); var _bt := 0.0; var _poign := Vector3(.018, -.012, .10)

func _ready() -> void:
	add_child(_rig); _rig.add_child(_pivot); _pivot.add_child(_item); _rig.position = REST
	_arm = MeshInstance3D.new(); _arm.mesh = Formes.bras(); _arm.material_override = Models.mat; _main.material_override = Models.mat; _main.scale = Vector3.ONE * MAIN; _rig.add_child(_main); _main.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_arm)
	_arrow.mesh = Models.mesh("props/fleche") if Models.has("props/fleche") else Formes.fleche(); _arrow.material_override = Models.mat; _arrow.visible = false; _pivot.add_child(_arrow)
	_item.material_override = Models.mat; _item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _arm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _arrow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fiole = preload("res://scripts/player/projectile.gd").pointe(_arrow.mesh); _fiole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _arrow.add_child(_fiole)
	_bola = CreatureCapture.bola(); _bola.visible = false; _rig.add_child(_bola); for n in _bola.find_children("*", "MeshInstance3D", true, false): n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sif.material_override = Models.mat; _sif.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _sif.visible = false; _rig.add_child(_sif)
	light.light_color = Color(1, .66, .32); light.light_energy = 3.4; light.omni_range = 16; light.omni_attenuation = 1.1; light.shadow_enabled = Settings.v.qualite >= 2; light.visible = false; p.head.add_child.call_deferred(light); light.position = Vector3(.3, .1, -.5)
	_flame = flame(); _pivot.add_child(_flame); _flame.emitting = false
	light.light_cull_mask &= ~COUCHE; _douce.light_color = Color(1, .72, .42); _douce.light_energy = .9; _douce.omni_range = 2.0; _douce.light_cull_mask = COUCHE; light.add_child(_douce)
	for n: MeshInstance3D in find_children("*", "MeshInstance3D", true, false): n.layers = COUCHE

## Flamme de torche : gouttes de feu qui montent en ondulant.
static func flame() -> CPUParticles3D:
	var f := CPUParticles3D.new(); f.mesh = Formes.flamme(); f.material_override = Formes.lueur(1.05, 1.0, .10)
	f.amount = 9; f.lifetime = .5; f.direction = Vector3.UP; f.spread = 8; f.gravity = Vector3(0, .5, 0); f.initial_velocity_min = .10; f.initial_velocity_max = .28
	f.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; f.emission_sphere_radius = .02; f.scale_amount_min = .06; f.scale_amount_max = .11; f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var c := Curve.new(); c.add_point(Vector2(0, .45)); c.add_point(Vector2(.25, 1)); c.add_point(Vector2(1, .1)); f.scale_amount_curve = c
	var g := Gradient.new(); g.set_color(0, Color(1, .42, .06)); g.set_color(1, Color(.95, .16, .04)); f.color_ramp = g
	return f
## Epaisseur du manche a la hauteur du point tenu : [centre, rayon].
static var _ep := {}
static func manche(m: Mesh, o: Vector3) -> Array:
	var cle := "%d %s" % [m.get_instance_id(), o]
	if _ep.has(cle): return _ep[cle]
	var a := m.surface_get_arrays(0); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] else PackedInt32Array(range(v.size())); var lo := Vector2(INF, INF); var hi := -lo
	for i in ix.size():
		var p_ := v[ix[i]]; var q := v[ix[i - 2 if i % 3 == 2 else i + 1]]
		if (p_.y < o.y) == (q.y < o.y): continue
		var x := p_.lerp(q, (o.y - p_.y) / (q.y - p_.y)); var z := Vector2(x.x, x.z)
		if z.distance_to(Vector2(o.x, o.z)) < .085: lo = lo.min(z); hi = hi.max(z)
	if lo.x > hi.x: lo = Vector2(o.x, o.z); hi = lo
	var c := (lo + hi) * .5; _ep[cle] = [Vector3(c.x, o.y, c.y), clampf((hi.x - lo.x + hi.y - lo.y) * .25, .012, .05)]; return _ep[cle]

## Choisit le modele affiche pour un objet : [mesh, echelle, genre].
static func model_for(item: String) -> Array:
	if item == "" or not Data.items.has(item): return [null, 1.0, ""]
	var it: Dictionary = Data.items[item]
	var path := ("build/" if it.k == "build" else "items/") + item
	if not Models.has(path): return [null, 1.0, it.get("tool", it.k)]
	var m := Models.mesh(path); var s := m.get_aabb().size; var big := maxf(s.x, maxf(s.y, s.z))
	var k: String = it.get("tool", it.k)
	var target := .26 if it.k == "build" else .34 if item.begins_with("selle") else .2 if it.k != "tool" else .2 if k == "whistle" else clampf(big, .35, 1.7)
	return [m, target / maxf(big, .01), k]

func set_item(item: String) -> void:
	id = item; _equip = 0.0; _anim = ""; _u = 1; draw = 0
	var m := model_for(item); _item.mesh = m[0]; _kind = m[2]
	_item.transform = Transform3D.IDENTITY; _main.transform = Transform3D(Basis.from_scale(Vector3.ONE * MAIN), Vector3.ZERO); var g := .014
	var ouverte: bool = m[0] and Data.items[item].k != "tool"; _poign = Vector3(0, -.012, .095) if ouverte else Vector3(.018, -.012, .10)
	if m[0]:
		var bb: AABB = m[0].get_aabb(); var e: float = m[1] * (.9 if ouverte else 1.3 if _kind == "whistle" else TAILLE); _len = bb.size.y * e; _item.scale = Vector3.ONE * e
		if ouverte: var c := bb.get_center(); _item.position = Vector3(-c.x, -bb.position.y, -c.z) * e + Vector3(0, .012, -.035)
		else:
			var q := [PRISES.get(item, Vector3.ZERO), .02] if _kind in ["can", "bola", "whistle"] else manche(m[0], PRISES.get(item, Vector3.ZERO)); g = q[1] * e; _item.position = -q[0] * e
			if _kind == "can": _main.basis = Basis(Vector3(0, 1, 0), Vector3(0, 0, 1), Vector3(1, 0, 0)).rotated(Vector3.BACK, -.45).scaled(Vector3.ONE * MAIN) # la main se pose sur l'anse, pouce vers soi
			elif _kind in ["spear", "shovel"]: _main.basis = Basis(Vector3.UP, 2.3).scaled(Vector3.ONE * MAIN) # par-dessous, paume vers le ciel
	_main.mesh = Formes.paume() if ouverte else Formes.poing(snappedf(g / MAIN, .002))
	_flame.position = Vector3(0, _item.mesh.get_aabb().end.y * _item.scale.y * .72 if _item.mesh else .3, 0)

func sway(rel: Vector2) -> void: _sway = (_sway + rel * .0005).limit_length(.06)
func recoil(a: float) -> void: _rec = minf(1.2, _rec + a)
func swing(kind: String, dur: float) -> void: _anim = kind; _dur = dur; _u = 0; _alt = not _alt
func stop() -> void: _anim = ""; _u = 1
func sifflet() -> void: ## la main porte le sifflet a la bouche, meme s'il etait dans le sac
	if _sif.mesh == null: var m := model_for("sifflet"); _sif.mesh = m[0]; if m[0]: _sif.basis = Basis(Vector3.RIGHT, 1.25).scaled(Vector3.ONE * m[1]); _sif.position = Vector3(0, .055, .02) - _sif.basis * m[0].get_aabb().get_center()
	swing("siffle", .8)
## Arret sur image tres court au moment du choc.
func impact(hard: bool) -> void: _freeze = .07 if hard else .035; _rec = minf(1.0, _rec + (.5 if hard else .25))

func _process(dt: float) -> void:
	if p == null: return
	if p.held_id() != id: set_item(p.held_id())
	light.visible = p.actions.torch_lit(); _flame.emitting = light.visible ## l'eau l'eteint
	if not visible: return
	_t += dt
	_equip = minf(1, _equip + dt * 4.5); _sway = _sway.lerp(Vector2.ZERO, 1 - exp(-9 * dt)); _rec = lerpf(_rec, 0, 1 - exp(-10 * dt))
	if _freeze > 0: _freeze -= dt
	elif _u < 1: _u = minf(1, _u + dt / _dur)
	var bob: float = p._bob; var amp: float = p._bob_amp
	var lv: Vector3 = p.head.global_basis.inverse() * p.velocity
	_vel = _vel.lerp(lv, 1 - exp(-6 * dt))
	var pos := REST + Vector3(cos(bob * .5) * .018 * amp - _sway.x - _vel.x * .003, -absf(sin(bob * .5)) * .022 * amp + _sway.y - clampf(_vel.y, -8, 8) * .004 + sin(_t * 1.6) * .003, 0)
	var rot := Vector3(-.1 + _sway.y * 2, .12 - _sway.x * 2.4, -.05 + cos(bob * .5) * .02 * amp)
	var base := _base_pose()
	pos += base[0]; rot += base[1]
	if p.running and _u >= 1: pos += Vector3(-.03, -.05, .03); rot += Vector3(.25, .35, .15)
	if p.swimming and not p.actions.aiming(): var s := sin(_t * 2.6); pos += Vector3(.05 * s, -.05, -.04 * cos(_t * 2.6)); rot += Vector3(0, .3 * s, 0)
	if p.actions.guarding: pos += Vector3(-.2, .1, .06); rot += Vector3(.1, .2, 1.05)
	var a := _curve(); pos += a[0]; rot += a[1]
	var e := 1 - pow(1 - _equip, 3); pos.y -= (1 - e) * .4; rot.x -= (1 - e) * .8
	pos.z += _rec * .07; rot.x += _rec * .22
	_rig.position = pos; _rig.rotation = rot
	## l'avant-bras relie toujours le poignet a l'epaule, hors champ
	var w := _rig.transform * (_main.transform * _poign); var to := (SHOULDER - w).normalized(); var x := Vector3.UP.cross(to).normalized()
	_arm.transform = Transform3D(Basis(x, to.cross(x), to), w)
	if light.visible: light.light_energy = 2.5 + sin(_t * 13) * .15 + sin(_t * 23.7) * .12
	_sif.visible = _anim == "siffle" and _u < 1; _item.visible = _kind != "bola" and not _sif.visible; _bola.visible = _kind == "bola" and not _sif.visible and not (_anim == "lance" and _u > .3 and _u < 1)
	if _bola.visible: # pend au bout du bras ; avec l'elan, elle s'ouvre et tourne au-dessus de la tete
		var k := smoothstep(0.0, .35, draw); _bt += dt * lerpf(3.0, 19.0, draw) * k; _bola.basis = _rig.global_basis.inverse() * p.global_basis * Basis.from_euler(Vector3(.16 * k, _bt, 0)); CreatureCapture.bras(_bola, lerpf(-1.45 + sin(_t * 2.1) * .04 - clampf(_vel.length() * .02, 0, .2), .03, k), .9)
	_arrow.visible = _kind == "bow" and p.actions.arrow_ready() and not _sif.visible; _fiole.visible = p.actions._ammo() == "fleche_sommeil"
	_arrow.position = Vector3(0, .06, -.25 + draw * .22)

func _base_pose() -> Array:
	match _kind:
		"axe", "pick", "hoe": return [Vector3(0, .02, 0), Vector3(-.35, .42, -.1)]
		"sword": return [Vector3(0, -.01, 0), Vector3(-.5, .1, -.25)]
		"spear": return [Vector3(0, .02, .1), Vector3(-1.32, .1, 0)]
		"shovel": return [Vector3(-.04, -.02, -.12), Vector3(-1.95, .1, .5)]
		"torch": return [Vector3(.02, .02, -.02), Vector3(-.2, 0, -.12)]
		"bow":
			var z: float = clampf((p.zoom - 1.0) * 2.2, 0, 1)
			return [Vector3(-.24 * z, .07 * z, -.02 + draw * .05), Vector3(.02, -.12 * (1 - z), -.35 * (1 - z))]
		"rod": return [Vector3(0, 0, .02), Vector3(-.55, .05, 0)]
		"can": return [Vector3(0, .03, 0), Vector3(0, .2, 0)]
		"bola": var k := smoothstep(0.0, .5, draw); return [Vector3(lerpf(-.02, -.06, k), lerpf(.20, .52, k), lerpf(-.10, -.22, k)), Vector3(.1, .1, 0)]
		"whistle": return [Vector3(-.05, .09, -.02), Vector3(.25, .7, 0)]
	return [Vector3.ZERO, Vector3(.1, .2, 0)] if id != "" else [Vector3(0, .05, 0), Vector3(.25, .15, 0)]

## Anticipation (0-.3), frappe (.3-.45), retour (.45-1) : le choc tombe a .42.
func _curve() -> Array:
	if _anim == "" or _u >= 1: return [Vector3.ZERO, Vector3.ZERO]
	var w := smoothstep(0, .3, _u) * (1 - smoothstep(.3, .42, _u)) ## elan
	var h := smoothstep(.3, .42, _u) * (1 - smoothstep(.5, 1.0, _u)) ## frappe
	var s := 1.0 if _alt else -1.0
	match _anim:
		"chop": return [Vector3(.06, .16, .08) * w + Vector3(-.2, .02, -.18) * h, Vector3(.85, -.25, -.35) * w + Vector3(-1.15, .35, .55) * h]
		"pick": return [Vector3(0, .22, .1) * w + Vector3(-.16, -.02, -.2) * h, Vector3(1.15, 0, -.1) * w + Vector3(-1.2, .2, .15) * h]
		"slash": return [Vector3(.12 * s, .1, .06) * w + Vector3(-.32 * s, 0, -.2) * h, Vector3(.35, -.7 * s, -.5 * s) * w + Vector3(-.7, 1.0 * s, 1.15 * s) * h]
		"thrust": return [Vector3(.02, .02, .22) * w + Vector3(-.14, .06, -.5) * h, Vector3(.08, 0, 0) * w + Vector3(-.12, .05, 0) * h]
		"dig": return [Vector3(0, .12, .1) * w + Vector3(-.12, -.12, -.24) * h, Vector3(-.2, 0, 0) * w + Vector3(.5, .1, 0) * h]
		"hoe": return [Vector3(0, .2, .06) * w + Vector3(-.12, -.12, -.16) * h, Vector3(.95, 0, 0) * w + Vector3(-1.0, .15, .1) * h]
		"punch": return [Vector3(.04, .02, .12) * w + Vector3(-.2, .12, -.32) * h, Vector3(-.1, 0, 0) * w + Vector3(.1, .3, .3) * h]
		"pour":
			var k := smoothstep(0, .3, _u) * (1 - smoothstep(.7, 1, _u)); return [Vector3(-.12, .06, -.08) * k, Vector3(-.75, .2, .1) * k]
		"eat":
			var k := smoothstep(0, .2, _u) * (1 - smoothstep(.85, 1, _u)); return [Vector3(-.26, .12 + sin(_u * 38) * .018, .16) * k, Vector3(.5 + sin(_u * 38) * .08, .4, .3) * k]
		"cast": return [Vector3(.05, .12, .14) * w + Vector3(-.1, 0, -.12) * h, Vector3(1.1, 0, -.1) * w + Vector3(-.5, .1, 0) * h]
		"lance": return [Vector3(.05, .30, .10) * (1 - smoothstep(0, .3, _u)) + Vector3(-.22, .12, -.34) * h, Vector3(.5, 0, 0) * w + Vector3(-.9, .2, .2) * h]
		"siffle": var k := smoothstep(0, .22, _u) * (1 - smoothstep(.75, 1, _u)); return [Vector3(-.29, .10, .12) * k, Vector3(.10, -.10, .05) * k]
		"donne": var k := smoothstep(0, .35, _u) * (1 - smoothstep(.6, 1, _u)); return [Vector3(-.17, .10, -.26) * k, Vector3(-.25, .15, .12) * k]
		"place": return [Vector3(-.1, -.06, -.2) * (w + h), Vector3(-.3, 0, 0) * (w + h)]
	return [Vector3.ZERO, Vector3.ZERO]
func tip() -> Vector3:
	return _item.global_transform * (Vector3(0, _item.mesh.get_aabb().end.y, _item.mesh.get_aabb().position.z) if _item.mesh else Vector3(0, .3, -.4))
