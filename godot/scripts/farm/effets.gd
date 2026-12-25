extends Node3D
## Lumieres (nombre limite, les plus proches de la camera), flammes en voxels, eau des arroseurs, barres de vie, eclats, fleches.
const Meubles := preload("meubles.gd")
const LAMPES: Array[int] = [4, 6, 9, 12]; const OMBRES: Array[int] = [0, 1, 2, 2]; const FLAMMES := 8 ## par qualite : lampes allumees a la fois, dont avec ombres portees
var s: Node3D
var sale := true
var _lampes: Array[OmniLight3D] = []; var _flammes: Array[CPUParticles3D] = []; var _jets: Array[CPUParticles3D] = []
var _tetes: Array[Node3D] = []; var _barres := []; var _tirs := []; var _t := 0.0; var _temps := 0.0
const BARRE := "shader_type spatial;render_mode unshaded,depth_test_disabled,shadows_disabled,cull_disabled;instance uniform float r=1.0;instance uniform vec4 c:source_color=vec4(1.0);void vertex(){MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);}void fragment(){vec2 u=UV;float b=step(.02,u.x)*step(u.x,.98)*step(.14,u.y)*step(u.y,.86);float k=floor(u.x*12.0)/12.0;ALBEDO=mix(vec3(.02),k<r?c.rgb:vec3(.09),b);ALPHA=.92;}"

func _ready() -> void:
	for i in LAMPES[3]:
		var l := OmniLight3D.new(); l.light_energy = 0.0; l.omni_range = 11.0; l.omni_attenuation = 1.3; l.visible = false
		l.distance_fade_enabled = true; l.distance_fade_begin = 60.0; l.distance_fade_length = 25.0
		l.shadow_enabled = false; l.shadow_caster_mask = 0xFFFFFFFF & ~Meubles.LUMINAIRE; add_child(l); _lampes.append(l)
	for i in FLAMMES: var f := _particules(Color(1.0, .45, .08), 26, 0.09); f.lifetime = 0.75; f.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS; _feu(f); _flammes.append(f)
	for i in 4:
		var f := _particules(Color(.45, .72, 1.0), 70, 0.05); f.gravity = Vector3(0, -9, 0); f.spread = 38.0; f.initial_velocity_min = 3.5; f.initial_velocity_max = 6.2; f.lifetime = 1.0; f.emission_sphere_radius = 0.05; _jets.append(f)
	var sh := Shader.new(); sh.code = BARRE; var m := ShaderMaterial.new(); m.shader = sh; m.render_priority = 5; var q := QuadMesh.new(); q.size = Vector2(1.1, 0.13)
	for i in 6: var b := MeshInstance3D.new(); b.mesh = q; b.material_override = m; b.visible = false; b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(b); _barres.append({"n": b, "id": 0, "t": 0.0})

func _particules(c: Color, n: int, z: float) -> CPUParticles3D:
	var f := CPUParticles3D.new(); var bm := BoxMesh.new(); bm.size = Vector3.ONE * z; var mt := StandardMaterial3D.new(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.vertex_color_use_as_albedo = true; mt.albedo_color = Color.WHITE; bm.material = mt
	f.mesh = bm; f.amount = n; f.emitting = false; f.direction = Vector3.UP; f.spread = 14.0; f.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var g := Gradient.new(); g.set_color(0, c.lightened(0.45)); g.set_color(1, c.darkened(0.45)); f.color_ramp = g
	var cu := Curve.new(); cu.add_point(Vector2(0, 1)); cu.add_point(Vector2(1, 0.15)); f.scale_amount_curve = cu; add_child(f); return f

func _feu(f: CPUParticles3D) -> void: ## jaune a la base, orange, puis rouge sombre
	((f.mesh as BoxMesh).material as StandardMaterial3D).vertex_color_is_srgb = true
	var g := Gradient.new(); g.set_color(0, Color(1.0, .8, .28)); g.set_color(1, Color(.62, .1, .03)); g.add_point(0.4, Color(1.0, .47, .08)); f.color_ramp = g
func _centre_cam() -> Vector3:
	var c := get_viewport().get_camera_3d()
	return c.global_position if c else Vector3.ZERO
func _process(dt: float) -> void:
	_temps += dt; _t -= dt
	if _t <= 0 or sale: _t = 0.4; sale = false; _repartit()
	for i in _lampes.size():
		var l := _lampes[i]
		if l.visible: l.light_energy = move_toward(l.light_energy, l.get_meta("e", 0.0) * l.get_meta("k", 1.0) * (1.0 + (0.12 * sin(_temps * 9.0 + i * 2.1) + 0.07 * sin(_temps * 23.0 + i)) * l.get_meta("v", 1.0)), dt * 6.0)
	for n in _tetes: if is_instance_valid(n): n.rotation.y += dt * 5.0
	for b in _barres:
		if b.t > 0:
			b.t -= dt
			if b.t <= 0 or not s.structures.has(b.id): b.n.visible = false; b.t = 0.0
	for t in _tirs.duplicate():
		t.k += dt * 55.0 / maxf(1.0, t.a.distance_to(t.b))
		if t.k >= 1.0: t.n.queue_free(); _tirs.erase(t); _eclats(t.b, Color(.6, .1, .08), 10); continue
		t.n.global_position = t.a.lerp(t.b, t.k)
func _repartit() -> void: ## donne lampes, flammes et jets aux constructions les plus proches
	var c := _centre_cam(); var l := []; var a := []; var tenues := {}; var fl := []; var q := clampi(int(Settings.v.qualite), 0, 3)
	for o in _lampes: if o.visible: tenues[o.get_meta("id")] = 0.7 if o.shadow_enabled else 0.85 # un peu d'avance a celles deja servies : rien ne clignote en marchant
	for id in s.near(c, 85.0):
		var st: Dictionary = s.structures[id]; var d: Dictionary = s.def(st.b); var e: float = st.pos.distance_squared_to(c)
		if d.has("light") and s.allume(st):
			l.append([e * tenues.get(id, 1.0), id])
			if Meubles.FLAMME.has(st.b) and e < 2500.0: fl.append([e, id])
		if d.has("water"): a.append([e, id])
	for x in [l, a, fl]: x.sort_custom(func(u, v): return u[0] < v[0])
	var rang := {}; var nb := mini(LAMPES[q], l.size()); var ombres: int = OMBRES[q] if Settings.v.ombres else 0
	for i in nb: rang[l[i][1]] = i
	_attribue(_lampes, rang, _place_lampe)
	for o in _lampes:
		if not o.visible: continue
		var r: Array = l[rang[o.get_meta("id")]]; var v := 0; o.shadow_enabled = rang[r[1]] < ombres and r[0] < 324.0
		for x in l: if s.structures[x[1]].pos.distance_squared_to(s.structures[r[1]].pos) < 90.0: v += 1
		o.set_meta("k", 1.0 / sqrt(1.0 + 0.5 * (v - 1))) # plusieurs lampes dans une piece se partagent la clarte : on garde des ombres et des couleurs chaudes
	rang = {}
	for i in mini(_flammes.size(), fl.size()): rang[fl[i][1]] = i
	_attribue(_flammes, rang, _place_flamme)
	_tetes.clear()
	var arrose: bool = fmod(Game.time, 1.0) < 0.35
	for i in _jets.size():
		_jets[i].emitting = arrose and i < a.size() and a[i][0] < 2500.0
		if _jets[i].emitting:
			var n: Node3D = s.node(a[i][1]); var tete := n.find_child("tete*", true, false) as Node3D
			if tete: _tetes.append(tete)
		if i < a.size(): _jets[i].position = s.structures[a[i][1]].pos + Vector3.UP * s.def(s.structures[a[i][1]].b).size[1]

## Chaque lampe (ou flamme) garde sa construction tant qu'elle reste parmi les elues ; les autres prennent les places libres.
func _attribue(l: Array, elues: Dictionary, pose: Callable) -> void:
	var reste := elues.duplicate()
	for o in l:
		if o.get_meta("id", 0) and reste.erase(o.get_meta("id")): pose.call(o, s.structures[o.get_meta("id")], false)
		else: o.set_meta("id", 0); if o is Light3D: o.visible = false; o.shadow_enabled = false; o.light_energy = 0.0
	for id in reste:
		for o in l: if o.get_meta("id") == 0: o.set_meta("id", id); pose.call(o, s.structures[id], true); break
	for o in l: if o is CPUParticles3D and o.get_meta("id") == 0: o.emitting = false
func _place_lampe(o: OmniLight3D, st: Dictionary, neuve: bool) -> void:
	o.position = st.pos + Basis(Vector3.UP, st.rot) * s.meubles.ampoule(st.b)
	if not neuve: return
	var d: Dictionary = s.def(st.b); var cristal: bool = st.b == "lampe_cristal"; o.visible = true; o.light_energy = 0.0
	o.light_color = Color(.5, .8, 1.0) if cristal else Color(1.0, .62, .28); o.omni_range = 7.0 + 6.0 * d.light; o.set_meta("e", 3.6 * d.light); o.set_meta("v", 0.15 if cristal else 0.4 if st.b in ["lanterne", "lustre"] else 1.0)
func _place_flamme(f: CPUParticles3D, st: Dictionary, neuve: bool) -> void:
	f.position = st.pos; f.rotation.y = st.rot
	if not neuve: return
	var k: float = Meubles.FLAMME[st.b]; f.emission_points = s.meubles.naissances(st.b); f.scale_amount_min = 0.45 + 0.35 * k; f.scale_amount_max = 0.7 + 0.6 * k
	if k < 0.4: f.scale_amount_min = 0.25; f.scale_amount_max = 0.4
	f.initial_velocity_min = 0.35 * k; f.initial_velocity_max = 0.9 * k; f.gravity = Vector3(0, 1.4 * k, 0); f.emitting = true

func _eclats(p: Vector3, c: Color, n: int) -> void:
	if Game.world and Game.world.has_method("burst"): Game.world.burst(p, c, n)
func _teinte(b: String) -> Color:
	var m: String = s.fab.matiere(b)
	if m != "bois": return {"pierre": Color(.42, .41, .39), "brique": Color(.52, .24, .16)}.get(m, Color(.38, .41, .45))
	if b in ["serre", "lampe_cristal"]: return Color(.6, .85, .95)
	return Color(.42, .27, .14)
func gouttes(p: Vector3, _r: float) -> void: _eclats(p + Vector3.UP * 0.35, Color(.35, .6, .95), 14)
func pose(st: Dictionary) -> void:
	_eclats(st.pos + Vector3.UP * 0.2, _teinte(st.b), 8); var n: Node3D = s.node(st.id).get_node("Modele")
	var z := n.scale; n.scale = z * 0.82; create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(n, "scale", z, 0.22)
func casse(st: Dictionary) -> void: ## la construction eclate
	var z: Array = s.def(st.b).size; var bs := Basis(Vector3.UP, st.rot); s.son(s.son_mat("casser", st.b), st.pos + Vector3.UP, 3.0)
	for i in clampi(int(z[0] * z[1]), 2, 9): _eclats(st.pos + bs * Vector3((randf() - .5) * z[0], randf() * z[1], (randf() - .5) * z[2]), _teinte(st.b) * randf_range(.75, 1.2), 14)
func touche(st: Dictionary) -> void:
	_barre(st); _eclats(st.pos + Vector3.UP * minf(1.4, s.def(st.b).size[1] * 0.6), _teinte(st.b), 6); _clignote(st, s.fab.mat_flash, 0.1)
func repare(st: Dictionary) -> void: _barre(st); _eclats(st.pos + Vector3.UP * 0.8, Color(.55, .8, .3), 8)
func _clignote(st: Dictionary, m: Material, d: float) -> void:
	var l: Array = s.node(st.id).get_node("Modele").find_children("*", "MeshInstance3D", true, false)
	for x in l: x.material_override = m
	get_tree().create_timer(d).timeout.connect(func():
		var bon: Material = Models.mat if s.allume(st) else s.fab.mat_eteint
		for x in l: if is_instance_valid(x): x.material_override = bon)
func _barre(st: Dictionary) -> void:
	var c: Dictionary = _barres[0]
	for b in _barres:
		if b.id == st.id: c = b; break
		if b.t < c.t: c = b
	var r: float = clampf(st.hp / st.max, 0.0, 1.0); c.id = st.id; c.t = 4.0; c.n.visible = true
	c.n.position = st.pos + Vector3(0, s.def(st.b).size[1] * (0.62 if s.def(st.b).snap == "wall" else 1.0) + 0.35, 0)
	c.n.set_instance_shader_parameter("r", r); c.n.set_instance_shader_parameter("c", Color(.85, .2, .12).lerp(Color(.45, .85, .3), r))
func fleche(a: Vector3, b: Vector3) -> void:
	var n := MeshInstance3D.new(); n.mesh = Models.mesh("props/fleche"); n.material_override = Models.mat; add_child(n); n.position = a
	if a.distance_to(b) > 0.1: n.look_at_from_position(a, b, Vector3.UP if absf((b - a).normalized().y) < 0.98 else Vector3.RIGHT)
	n.scale = Vector3.ONE * 1.5; _tirs.append({"n": n, "a": a, "b": b, "k": 0.0})
