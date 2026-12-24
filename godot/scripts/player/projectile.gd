extends Node3D
## Fleche : trajectoire physique, touche creatures, joueurs du decor et constructions, reste plantee.
var vel := Vector3.ZERO; var dmg := 0.0; var item := "fleche"; var mine := false ## mine : c'est le tireur qui juge les touches
var crit := 0.0; var shooter: Node3D
var _life := 0.0; var _stuck := false; var _grab := false
func _ready() -> void:
	var m := MeshInstance3D.new()
	if Models.has("props/fleche"):
		m.mesh = Models.mesh("props/fleche"); var s := m.mesh.get_aabb().size
		if s.y > s.z and s.y > s.x: m.rotation.x = -PI / 2 ## modele dresse : pointe vers -Z
		elif s.x > s.z: m.rotation.y = PI / 2
	else: m.mesh = preload("res://scripts/player/voxbox.gd").build([[Vector3.ZERO, Vector3(.02, .02, .75), "#8a6238"], [Vector3(0, 0, -.4), Vector3(.045, .045, .08), "#9aa0a6"], [Vector3(0, 0, .33), Vector3(.07, .02, .12), "#e8e2d0"]], .02)
	m.material_override = Models.mat; add_child(m); _face()
func _face() -> void:
	if vel.length() > .1: look_at(global_position + vel, Vector3.UP if absf(vel.normalized().y) < .98 else Vector3.RIGHT)
func _physics_process(dt: float) -> void:
	_life += dt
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
	if mine and Game.creatures:
		var c: Dictionary = Game.creatures.ray(from, d, len + .25)
		if c and c.dist <= best + .25: best = minf(best, c.dist); what = "creature"; info = c
	if Game.structures:
		var s: Dictionary = Game.structures.ray(from, d, len)
		if s and s.get("kind", "") == "structure" and s.dist < best: best = s.dist; what = "bois"
	var w: Dictionary = Game.world.ray(from, d, len)
	if w and w.kind != "eau" and w.dist < best: best = w.dist; what = "sol"
	elif w and w.kind == "eau" and not under: Sfx.at("plouf", w.pos, -12, 1.6)
	global_position = from + d * best
	if what == "": _face(); return
	_stuck = true; _life = 0
	if what == "creature":
		visible = false; _life = 44.5
		if is_instance_valid(shooter): shooter.actions.strike(info, dmg * clampf(vel.length() / 40.0, .5, 1.15), crit)
	else:
		_grab = randf() < .65; global_position += d * .12; Sfx.at("coup_bois", global_position, -10, 1.4)
