extends Node3D
## Fleche ou bola : trajectoire physique, touche creatures, joueurs du decor et constructions ; reste plantee, ou tombe et se ramasse.
var vel := Vector3.ZERO; var dmg := 0.0; var item := "fleche"; var mine := false ## mine : c'est le tireur qui juge les touches
var crit := 0.0; var shooter: Node3D
var _life := 0.0; var _stuck := false; var _grab := false; var _bola: Node3D; var _tour := 16.0; var _dodo := false
func _ready() -> void:
	if item == "bola": _bola = CreatureCapture.bola(); _bola.rotation = Vector3(.25, 0, .15); add_child(_bola); return
	_dodo = Data.items.get(item, {}).get("torp", 0) > 0; var m := MeshInstance3D.new()
	if Models.has("props/fleche"):
		m.mesh = Models.mesh("props/fleche"); var s := m.mesh.get_aabb().size
		if s.y > s.z and s.y > s.x: m.rotation.x = -PI / 2 ## modele dresse : pointe vers -Z
		elif s.x > s.z: m.rotation.y = PI / 2
	else: m.mesh = preload("res://scripts/player/voxbox.gd").build([[Vector3.ZERO, Vector3(.02, .02, .75), "#8a6238"], [Vector3(0, 0, -.4), Vector3(.045, .045, .08), "#9aa0a6"], [Vector3(0, 0, .33), Vector3(.07, .02, .12), "#e8e2d0"]], .02)
	m.material_override = Models.mat; add_child(m); if _dodo: add_child(pointe(m.mesh))
	_face()
## La fiole violette d'une fleche soporifique, a la pointe.
static func pointe(m: Mesh) -> MeshInstance3D:
	var s := m.get_aabb().size; var n: MeshInstance3D = preload("res://scripts/player/voxbox.gd").node([[Vector3.ZERO, Vector3(.05, .05, .09), "#8b5cc8"], [Vector3(0, 0, -.055), Vector3(.03, .03, .03), "#c9a6f0"], [Vector3(0, 0, .055), Vector3(.058, .058, .02), "#5b3f2a"]], .0125)
	n.position.z = -maxf(s.x, maxf(s.y, s.z)) * .5 + .12; return n
func _face() -> void:
	if vel.length() > .1: look_at(global_position + vel, Vector3.UP if absf(vel.normalized().y) < .98 else Vector3.RIGHT)
func _physics_process(dt: float) -> void:
	_life += dt
	if _bola: _vole_bola(dt); return
	if _stuck:
		if _life > 45: queue_free(); return
		if mine and _grab and is_instance_valid(shooter) and not shooter.dead and _life > .6 and shooter.global_position.distance_to(global_position) < 1.8:
			shooter.give_or_drop(item, 1); Sfx.play("ramasser", -8); queue_free()
		return
	if _life > 7: queue_free(); return
	var under: bool = global_position.y < 0 and Game.world.is_water(global_position.x, global_position.z)
	vel.y -= 13.0 * dt
	if under: vel *= exp(-2.2 * dt)
	var step := vel * dt; var len := step.length(); var d := step / maxf(len, .0001); var from := global_position
	var best := len; var what := ""; var info := {}
	if Game.creatures:
		var c: Dictionary = Game.creatures.ray(from, d, len + .25, true)
		if c and c.dist <= best + .25: best = minf(best, c.dist); what = "creature"; info = c
	if Game.structures:
		var s: Dictionary = Game.structures.ray(from, d, len)
		if s and s.get("kind", "") == "structure" and s.dist < best: best = s.dist; what = "bois"
	var w: Dictionary = Game.world.ray(from, d, len)
	if w and w.kind != "eau" and w.dist < best: best = w.dist; what = "sol"
	elif w and w.kind == "eau" and not under: Sfx.at("ploc", w.pos)
	global_position = from + d * best
	if what == "": _face(); return
	_stuck = true; _life = 0
	if what == "creature":
		visible = false; _life = 44.5
		if not mine or not is_instance_valid(shooter): return
		if _dodo: shooter.actions.endort(info, dmg * clampf(vel.length() / 40.0, .6, 1.1))
		else: shooter.actions.strike(info, dmg * clampf(vel.length() / 40.0, .5, 1.15), crit)
	else:
		_grab = randf() < .65; global_position += d * .12; Sfx.at("fleche_plantee" if what == "bois" else "pas_terre", global_position, 0.0)

## La bola tournoie, large comme deux bras : elle s'enroule autour de ce qu'elle touche, sinon elle tombe et attend qu'on la ramasse.
func _vole_bola(dt: float) -> void:
	if _stuck:
		if _life > (150.0 if mine else 90.0): queue_free(); return
		if _life < .5: return
		if mine:
			if is_instance_valid(shooter) and not shooter.dead and shooter.global_position.distance_to(global_position) < 1.9: shooter.give_or_drop("bola", 1); Sfx.play("ramasser", -8); queue_free()
		elif Game.players_root.avatars.values().any(func(a: Node3D) -> bool: return a.global_position.distance_to(global_position) < 1.9): queue_free()
		return
	if _life > 12.0: _stuck = true; _life = 0.0; return
	var under: bool = global_position.y < 0 and Game.world.is_water(global_position.x, global_position.z)
	vel.y -= (3.0 if under else 11.0) * dt; if under: vel *= exp(-2.5 * dt); _tour = maxf(_tour * exp(-2.0 * dt), 1.5)
	_bola.rotate_y(_tour * dt); CreatureCapture.bras(_bola, clampf(-.12 - vel.y * -.02, -.5, .3), 1.0)
	var step := vel * dt; var l := step.length(); var d := step / maxf(l, .0001); var from := global_position; var cote := d.cross(Vector3.UP).normalized() * .3
	if Game.creatures and _tour > 8.0:
		for o: Vector3 in [Vector3.ZERO, cote, -cote]:
			var h: Dictionary = Game.creatures.ray(from + o, d, l + .3, true)
			if h.is_empty(): continue
			var c: Creature = Game.creatures.list[h.id]; var non: String = Game.creatures.capture.bola_non(c)
			if non == "":
				if mine: Game.dressage.entraver(h.id, CreatureCapture.BOLA); if is_instance_valid(shooter): shooter.hand.impact(false)
				queue_free(); return
			if mine and is_instance_valid(shooter): shooter.actions.say(non)
			Sfx.at("bola_prise", h.pos, -9, 1.2); vel = Vector3(-d.x, .8, -d.z) * 1.4; _tour = 6.0; return
	var best := l; var n := Vector3.ZERO; var s: Dictionary = Game.structures.ray(from, d, l + .1) if Game.structures else {}
	if s and s.get("kind", "") == "structure" and s.dist < best + .1: best = maxf(s.dist - .1, 0.0); n = -d
	var w: Dictionary = Game.world.ray(from, d, l + .1)
	if w and w.kind != "eau" and w.dist < best + .1: best = maxf(w.dist - .06, 0.0); n = Vector3.UP
	elif w and w.kind == "eau" and not under: Sfx.at("ploc", w.pos, 3.0, .8)
	global_position = from + d * best
	if n == Vector3.ZERO: return
	Sfx.at("pas_terre", global_position, 4.0, .8)
	if n != Vector3.UP: vel = Vector3(-vel.x * .12, 0, -vel.z * .12); _tour = 5.0; return # contre un mur ou un tronc, elle retombe au pied
	global_position.y = maxf(global_position.y, w.pos.y + .065); _stuck = true; _life = 0.0; _bola.rotation = Vector3(0, _bola.rotation.y, 0); CreatureCapture.bras(_bola, -.02, .8)
