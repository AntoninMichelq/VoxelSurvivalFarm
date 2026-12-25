extends Node3D
## Mini-jeu de peche : lancer, attendre la touche, ferrer, puis garder la tension dans la zone verte.
## data (envoye a l'interface) : {state, tension 0..1, zone:[bas, haut], progress 0..1, fish, kg}
var p: Node3D
var state := "" ## "" vol attente touche lutte
var data := {}
var _bob: MeshInstance3D; var _line := MeshInstance3D.new(); var _im := ImmediateMesh.new()
var _v := Vector3.ZERO; var _t := 0.0; var _pull := 0.0; var _pt := 0.0; var _fish := ""; var _kg := 0.0; var _nib := 0.0; var _emit := 0.0
func _ready() -> void:
	top_level = true; global_transform = Transform3D.IDENTITY
	_bob = MeshInstance3D.new(); _bob.material_override = Models.mat; _bob.mesh = Formes.garde("bouchon", func(): return Formes.Peau.new().tube([Vector3(0, -.03, 0), Vector3(0, .0, 0), Vector3(0, .022, 0)], [.030, .062, .066], Color("#c8362c"), 14).tube([Vector3(0, .030, 0), Vector3(0, .055, 0), Vector3(0, .085, 0)], [.066, .054, .020], Color("#f2ecdc"), 14).tube([Vector3(0, .09, 0), Vector3(0, .15, 0)], [.011, .009], Color("#3a2a1c"), 8).fin()); add_child(_bob)
	_line.mesh = _im; var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(.92, .92, .88); _line.material_override = m; add_child(_line)
	visible = false
var _cric := 0.0 ## cliquetis du moulinet
func active() -> bool: return state != ""
func cast(from: Vector3, dir: Vector3, power: float) -> void:
	state = "vol"; _t = 0; _bob.global_position = from; _v = dir * lerpf(7, 15, power) + Vector3.UP * 3; visible = true; Sfx.play("balayage_lance", -6, .8); _send()
func stop(result := "", more := {}) -> void:
	if state == "": return
	state = ""; visible = false; data = {"state": result if result != "" else "fin"}; data.merge(more)
	p.fishing_changed.emit(data); Game.event.emit("fish", data)
func _send() -> void:
	data = {"state": state, "tension": data.get("tension", .4), "zone": [.35, .72], "progress": data.get("progress", 0.0), "fish": Data.creatures[_fish].n if _fish != "" and state == "lutte" else "", "kg": _kg}
	p.fishing_changed.emit(data)
## Poissons possibles selon le climat du biome et la profondeur.
static func choose(b: Dictionary, deep: bool, night: bool) -> String:
	var l: Array = []; var clim: String = b.get("clim", "mer")
	for id in Data.creatures:
		var c: Dictionary = Data.creatures[id]
		if c.k != "fish" or not c.loot.has("poisson_cru"): continue # meduses et autres : rien a pecher
		var w := 0
		if clim in c.clim: w = 6
		elif "tout" in c.clim: w = 2 if deep else 1
		elif clim == "mer": w = 2
		if c.get("deep", false): w = 5 if deep and night else 0
		for i in w: l.append(id)
	return l.pick_random() if l else "truite"
func tick(dt: float, pressed: bool, held: bool) -> void:
	_t += dt
	var b := _bob.global_position
	match state:
		"vol":
			_v.y -= 14 * dt; b += _v * dt
			var g: float = p.ground(b.x, b.z)
			if b.y <= maxf(g, 0):
				if g > -.25: b.y = g; _bob.global_position = b; Game.toast.emit("La ligne doit tomber dans l'eau", "mal"); stop(); return
				b.y = 0; state = "attente"; _t = 0; _nib = randf_range(3.0, 9.0) * (.7 if p._pluie else 1.0)
				Sfx.at("ploc", b, 2); if Game.world.has_method("burst"): Game.world.burst(b, Color(.8, .92, 1), 6)
				_send()
		"attente":
			b.y = sin(_t * 2.2) * .02 - (.05 if fmod(_t, 1.7) > 1.55 and _nib - _t < 3 else 0.0)
			if pressed: stop(); return
			if _t > _nib:
				state = "touche"; _t = 0; Sfx.at("poisson", b, 3); Game.toast.emit("Ça mord ! Ferre !", "bien"); p.shake(.1); _send()
				if Game.world.has_method("burst"): Game.world.burst(b, Color(.8, .92, 1), 10)
		"touche":
			b.y = -.16 + sin(_t * 26) * .05
			if pressed:
				state = "lutte"; _t = 0
				_fish = choose(Game.world.biome_at(b.x, b.z), p.ground(b.x, b.z) < -7, Game.is_night())
				var big := float(Data.creatures[_fish].loot.poisson_cru[1]); _kg = snappedf(big * randf_range(.6, 2.2) * (1.0 + pow(randf(), 4) * 2), .1)
				data = {"tension": .5, "progress": .25}; _pull = 0; _pt = 0; _send()
			elif _t > 1.1: Game.toast.emit("Trop tard, il est parti", "mal"); stop("rate"); return
		"lutte":
			_pt -= dt
			var hard := clampf(.5 + _kg * .12, .5, 1.5); _cric -= dt * (1.0 if held else 0.0)
			if _cric <= 0: _cric = .42; Sfx.play("moulinet", -4, lerpf(.85, 1.25, data.tension))
			if _pt <= 0: _pt = randf_range(.4, 1.1); _pull = randf_range(-.35, .75) * hard
			var ten: float = data.tension + ((.95 if held else -.85) + _pull * .8) * dt
			var ok := ten > .35 and ten < .72
			var prog: float = data.progress + (.24 / hard if ok else -.16) * dt
			data.tension = clampf(ten, 0, 1); data.progress = prog
			var to: Vector3 = p.global_position - b; to.y = 0
			var side := to.normalized().cross(Vector3.UP)
			b += side * sin(_t * 2.3) * dt * 1.4; b.y = -.08 + sin(_t * 17) * .04
			if to.length() > 3.0 and ok: b += to.normalized() * dt * 1.6
			_emit -= dt
			if _emit <= 0: _emit = .05; _send()
			if ten >= 1: Game.toast.emit("La ligne a cassé", "mal"); Sfx.play("arc", 0, 1.5); p.actions._wear(5); stop("rate"); return
			if prog <= 0: Game.toast.emit("Le poisson s'est échappé", "mal"); stop("rate"); return
			if prog >= 1: _catch(); return
	_bob.global_position = b
	if p.global_position.distance_to(b) > 32: stop(); return
	_im.clear_surfaces(); _im.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	var a: Vector3 = p.hand.tip() if p.hand.visible else p.eye_pos(); var sag := .1 if state == "lutte" else .5
	for i in 13:
		var k := i / 12.0; _im.surface_add_vertex(a.lerp(b + Vector3.UP * .14, k) + Vector3.DOWN * sin(k * PI) * sag)
	_im.surface_end()
func _catch() -> void:
	var c: Dictionary = Data.creatures[_fish]; var n := maxi(1, int(c.loot.poisson_cru[1])) + (1 if _kg > 4 else 0)
	var s: Dictionary = p.stats; s.poissons += 1
	var record := _kg > float(s.record_poisson)
	if record: s.record_poisson = _kg; s.record_poisson_nom = c.n
	Game.toast.emit("%s de %s kg !%s" % [c.n, str(_kg).replace(".", ","), " Nouveau record !" if record else ""], "bien")
	p.receive({"poisson_cru": n}, 12 + int(_kg * 4), 0)
	if randf() < .06: p.receive({["ambre", "cristal", "os", "cuir"].pick_random(): 1}, 5, 0); Game.toast.emit("Un trésor était pris dans la ligne !", "bien")
	p.actions._wear(1)
	Sfx.at("poisson", _bob.global_position, 5.0, .8); stop("pris", {"id": _fish, "fish": c.n, "kg": _kg, "n": n})
