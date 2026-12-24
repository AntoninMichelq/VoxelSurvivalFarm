extends Node3D
## Decor du menu : une petite ferme en voxels, une bete qui rode, un climat propre a chaque habillage.
const Peau := preload("res://scripts/ui/skin.gd")
const V := .25 ## taille d'un voxel de sol
const N := 184
const LIEUX := {
	"archipel": {"f": "#6cae35", "sol": ["#7fc242", "#8fd04c", "#74b63b"], "haut": "#8ecfee", "bas": "#dff2f8", "sol_c": "#fff1d6", "e": 1.5, "arbres": ["chene", "bouleau", "sapin"], "fleurs": ["fleur_blanche", "herbe", "fleur_blanche", "herbe"], "bete": "tyrannosaure", "h": 48, "brume": .007, "semis": 1300, "loin": 27.0, "vue": [.52, 7.6, 3.4], "cult": ["ble", "ble", "mais", "carotte", "citrouille"]},
	"fossile": {"f": "#a8a04a", "sol": ["#c8873f", "#dba456", "#b06f34"], "haut": "#c98f6a", "bas": "#f3dcb8", "sol_c": "#ffd9a0", "e": 1.45, "arbres": ["cactus", "acacia", "mort"], "fleurs": ["os_geant", "crane", "herbe"], "bete": "allosaure", "h": 30},
	"cyanotype": {"f": "#4f8a78", "sol": ["#5d8a76", "#76a48c", "#4c7768"], "haut": "#7fa6c9", "bas": "#dbe8f1", "sol_c": "#dcebff", "e": 1.05, "arbres": ["sapin", "bouleau", "pin"], "fleurs": ["fleur_bleue", "fougere", "fleur_blanche"], "bete": "carnotaure", "h": 40, "brume": .022},
	"cernes": {"f": "#d9822c", "sol": ["#a38a34", "#c2a23f", "#8a742c"], "haut": "#c3cfd6", "bas": "#f3e4cd", "sol_c": "#ffe2b4", "e": 1.35, "arbres": ["erable", "chene", "bouleau"], "fleurs": ["champignon", "fougere", "fleur_jaune"], "bete": "tyrannosaure", "h": 34},
	"balise": {"f": "#4a9140", "sol": ["#3f7f3c", "#56994a", "#336b33"], "haut": "#8fc0b4", "bas": "#dcebd9", "sol_c": "#f3ffe0", "e": 1.15, "arbres": ["jungle", "palmier", "bambou"], "fleurs": ["fougere", "fleur_rouge", "herbe_haute"], "bete": "dilophosaure", "h": 52, "brume": .016},
	"rupestre": {"f": "#b0a03c", "sol": ["#c39a3c", "#d9b354", "#a98232"], "haut": "#b7a3d6", "bas": "#f8d6b8", "sol_c": "#ffcf96", "e": 1.4, "arbres": ["acacia", "baobab", "acacia"], "fleurs": ["herbe_haute", "herbe", "fleur_jaune"], "bete": "giganotosaure", "h": 20},
	"patchwork": {"f": "#5c8f70", "sol": ["#e6ecf2", "#f7fafc", "#d3dde8"], "haut": "#b9cfe4", "bas": "#f0f5fa", "sol_c": "#fff6ea", "e": 1.0, "arbres": ["sapin_neige", "sapin", "pin"], "fleurs": ["rocher_neige", "branche", "galet"], "bete": "tyrannosaure", "h": 36},
	"lignes": {"f": "#63b544", "sol": ["#62b23c", "#7fcb52", "#55a033"], "haut": "#a8d8f2", "bas": "#f2fafd", "sol_c": "#ffffff", "e": 1.4, "arbres": ["chene", "sapin", "bouleau"], "fleurs": ["fleur_rouge", "fleur_blanche", "herbe"], "bete": "allosaure", "h": 55},
	"vitrail": {"f": "#3f7d63", "sol": ["#2f5a3c", "#3a6b46", "#264c33"], "haut": "#0c1330", "bas": "#33508f", "sol_c": "#9db8ff", "e": .75, "arbres": ["chene", "saule", "sapin"], "fleurs": ["champi_lumineux", "fleur_bleue", "fougere"], "bete": "carnotaure", "h": 42, "nuit": true},
	"sachets": {"f": "#7fbb45", "sol": ["#86bf45", "#a0d45c", "#74ab3a"], "haut": "#bfe0f2", "bas": "#fdeaf1", "sol_c": "#fff3e0", "e": 1.4, "arbres": ["cerisier", "cerisier", "bouleau"], "fleurs": ["fleur_jaune", "fleur_blanche", "fleur_rouge"], "bete": "tyrannosaure", "h": 46}}
var cam := Camera3D.new()
var _t := 0.0
var _bete: Node3D
var _an := 0.0
var _nuages: Array = []
var _g := RandomNumberGenerator.new()
var _l: Dictionary
var _br := FastNoiseLite.new()
var _cri := 4.0
var _joueur: Node3D
func _ready() -> void:
	_g.seed = 12
	_br.seed = 5
	_br.frequency = .035
	_l = LIEUX.get(Peau.s.id, LIEUX.archipel)
	_ciel()
	_sol()
	_ferme()
	_foret()
	_faune()
	add_child(cam)
	cam.fov = 48
	cam.far = 260
	cam.current = true
	_process(0)
func _haut(x: float, z: float) -> float: ## plat au milieu, collines autour, en marches de voxels
	var d := Vector2(x, z + 4).length()
	return snappedf(_br.get_noise_2d(x, z) * lerpf(.25, 5.0, smoothstep(9, 26, d)) + smoothstep(15, 34, d) * 1.6, V)
func _ciel() -> void:
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	var ps := ProceduralSkyMaterial.new()
	ps.sky_top_color = Color(_l.haut)
	ps.sky_horizon_color = Color(_l.bas)
	ps.ground_horizon_color = Color(_l.bas)
	ps.ground_bottom_color = Color(_l.bas).darkened(.2)
	ps.sun_angle_max = 2.0
	ps.sky_curve = .22
	var sk := Sky.new()
	sk.sky_material = ps
	e.sky = sk
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(_l.haut).lerp(Color.WHITE, .3 if not _l.has("nuit") else .1)
	e.ambient_light_energy = .42 if not _l.has("nuit") else .9
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_white = 3.0
	e.fog_enabled = true
	e.fog_light_color = Color(_l.bas)
	e.fog_density = _l.get("brume", .008) * .55
	e.fog_sky_affect = .15
	if int(Settings.v.qualite) >= 2 and RenderingServer.get_current_rendering_method() != "gl_compatibility":
		e.ssao_enabled = true
		e.ssao_radius = 1.2
		e.ssao_intensity = 2.2
	if RenderingServer.get_current_rendering_method() != "gl_compatibility": # le rendu Vulkan sort plus doux
		e.adjustment_enabled = true
		e.adjustment_contrast = 1.16
		e.adjustment_saturation = 1.14
	e.glow_enabled = int(Settings.v.qualite) >= 1
	e.glow_hdr_threshold = 1.2
	var w := WorldEnvironment.new()
	w.environment = e
	add_child(w)
	var s := DirectionalLight3D.new()
	s.light_color = Color(_l.sol_c)
	s.light_energy = _l.e * .8
	s.rotation_degrees = Vector3(-float(_l.h), 38, 0)
	s.shadow_enabled = bool(Settings.v.ombres)
	s.directional_shadow_max_distance = 75
	s.shadow_blur = .8
	add_child(s)
func _sol() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c0 := Color(_l.sol[0]).srgb_to_linear()
	var c1 := Color(_l.sol[1]).srgb_to_linear()
	var c2 := Color(_l.sol[2]).srgb_to_linear()
	var terre := Color("#6d3f20").srgb_to_linear()
	var lab := Color("#5a3519").srgb_to_linear()
	var h := PackedFloat32Array()
	h.resize((N + 1) * (N + 1))
	for z in N + 1:
		for x in N + 1:
			h[z * (N + 1) + x] = _haut((x - N * .5) * V * 1.8, (z - N * .62) * V * 1.8)
	var pas := V * 1.8
	var face := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, k: Color): for v in [a, b, c, a, c, d]: st.set_normal(n); st.set_color(k); st.set_uv(Vector2(V, 0)); st.add_vertex(v)
	for z in N:
		for x in N:
			var y := h[z * (N + 1) + x]
			var o := Vector3((x - N * .5) * pas, y, (z - N * .62) * pas)
			var f := _br.get_noise_2d(x * 7.0, z * 7.0)
			var champ: bool = absf(o.x - 3.2) < 5.0 and absf(o.z + 1.0) < 4.2
			var c := c0.lerp(c1, clampf(f * 2.4, 0, 1)).lerp(c2, clampf(-f * 2.4, 0, 1))
			if champ:
				c = lab if int(floorf(o.z / .9)) % 2 else lab.darkened(.18)
				c = c.lerp(terre, .3)
			face.call(o, o + Vector3(pas, 0, 0), o + Vector3(pas, 0, pas), o + Vector3(0, 0, pas), Vector3.UP, c)
			for e in [[1, 0, Vector3(pas, 0, 0), Vector3(pas, 0, pas), Vector3.RIGHT], [0, 1, Vector3(pas, 0, pas), Vector3(0, 0, pas), Vector3.BACK]]:
				var y2 := h[(z + e[1]) * (N + 1) + x + e[0]]
				if absf(y2 - y) < .01:
					continue
				var p: Vector3 = o + e[2]
				var q: Vector3 = o + e[3]
				var nn: Vector3 = e[4]
				var pb := Vector3(p.x, y2, p.z)
				var qb := Vector3(q.x, y2, q.z)
				if y > y2:
					face.call(q, p, pb, qb, nn, terre.lerp(c, .45))
				else:
					face.call(p, q, qb, pb, -nn, terre.lerp(c, .45))
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	var mt := StandardMaterial3D.new()
	mt.vertex_color_use_as_albedo = true
	mt.roughness = .95
	mt.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.material_override = mt
	add_child(m)
func _semer(id: String, l: Array, vent := true) -> void: ## l : transformations
	if l.is_empty() or not Models.has(id):
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true # sans elles, le rendu de compatibilite multiplie par du noir
	mm.use_custom_data = true
	mm.mesh = Models.mesh(id)
	mm.instance_count = l.size()
	for i in l.size():
		mm.set_instance_transform(i, l[i])
		mm.set_instance_color(i, Color.WHITE)
		var f := Color(_l.f).lightened(_g.randf_range(0, .16)).darkened(_g.randf_range(0, .12)) # le feuillage des modeles attend une teinte
		mm.set_instance_custom_data(i, f.srgb_to_linear())
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = Models.mat_vent if vent else Models.mat
	add_child(n)
func _t3(x: float, z: float, s := 1.0, r := -1.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, r if r >= 0 else _g.randf() * TAU).scaled(Vector3.ONE * s), Vector3(x, _haut(x, z), z))
func _un(id: String, x: float, z: float, r := 0.0, y := 0.0) -> void:
	if Models.has(id):
		var n := Models.instance(id)
		n.position = Vector3(x, _haut(x, z) + y, z)
		n.rotation.y = r
		add_child(n)
func _ferme() -> void:
	var cult: Array = _l.get("cult", ["ble", "citrouille", "carotte", "mais", "tomate"])
	var r := 0
	var z := -4.6
	while z < 2.8:
		var l := []
		var x := -1.4
		while x < 7.9:
			l.append(_t3(x, z, _g.randf_range(.85, 1.1)))
			x += .62
		_semer("crops/%s_3" % cult[(r / 2) % 5], l)
		z += .9
		r += 1
	for i in 6:
		_un("build/cloture", -1.6 + i * 2.0, 4.0)
		_un("build/cloture", -1.6 + i * 2.0, -6.0)
	for i in 4:
		_un("build/cloture", 9.4, 3.0 - i * 2.0 - 1.0, PI / 2)
	_un("build/epouvantail", 6.9, .4, .3)
	_un("build/torche_pied", -2.9, 4.4)
	_un("build/torche_pied", 9.9, 4.6)
	_un("build/puits", 12.4, 1.2)
	_un("build/coffre", -8.9, -4.4, .2)
	_un("build/comptoir", 12.6, -4.2, -PI / 2)
	# cabane de rondins, deux travees sur deux
	var o := Vector3(-13.0, 0, -9.0)
	for i in 2:
		for j in 2:
			_un("build/sol_bois", o.x + i * 2, o.z + j * 2)
			_un("build/toit_bois", o.x + i * 2, o.z + j * 2, 0.0 if j == 1 else PI, 2.6)
	for i in 2:
		_un("build/mur_porte" if i == 1 else "build/mur_fenetre", o.x + i * 2, o.z + 3, 0.0, .1)
		_un("build/mur_bois", o.x + i * 2, o.z - 1, 0.0, .1)
		_un("build/mur_fenetre", o.x + 3, o.z + i * 2, PI / 2, .1)
		_un("build/mur_bois", o.x - 1, o.z + i * 2, PI / 2, .1)
	_joueur = CreatureRig.new()
	add_child(_joueur)
	_joueur.setup("joueur")
	_joueur.position = Vector3(-4.6, _haut(-4.6, 2.2), 2.2)
	if _l.has("vue"):
		_joueur.position = Vector3(-3.2, _haut(-3.2, -2.6), -2.6)
	_joueur.rotation.y = -1.2
	if _l.has("nuit"):
		for q in [Vector3(-2.9, 1.8, 4.4), Vector3(9.9, 1.8, 4.6), Vector3(-10.4, 1.8, -5.0)]:
			var li := OmniLight3D.new()
			li.light_color = Color("#ffb45a")
			li.light_energy = 3.0
			li.omni_range = 9
			li.position = q
			add_child(li)
func _foret() -> void:
	var par := {}
	for k in 150:
		var a := _g.randf() * TAU
		var d := _g.randf_range(_l.get("loin", 17.0), 38 if not _l.has("loin") else 58)
		var x := cos(a) * d
		var z := sin(a) * d * .9 - 6
		if z > 6 or (absf(x) < 15 and z > -13) or (x < -8 and x > -17 and z > -15):
			continue
		var id: String = _l.arbres[_g.randi() % 3]
		if not Models.has("trees/%s_lod0" % id):
			id = "chene"
		if not par.has(id):
			par[id] = []
		par[id].append(_t3(x, z, _g.randf_range(.8, 1.25)))
	for id in par:
		_semer("trees/%s_lod0" % id, par[id])
	if _l.has("vue"): # grand arbre au premier plan, a droite
		_semer("trees/chene_lod0", [_t3(16.5, -5.5, 1.0, .6)])
	for f in _l.fleurs:
		var l := []
		var gros: bool = f in ["os_geant", "crane", "rocher_neige", "rocher_a"]
		for k in (12 if gros else int(_l.get("semis", 420))):
			var x := _g.randf_range(-26, 26)
			var z := _g.randf_range(-20, 13)
			if absf(x - 3.2) < 5.6 and absf(z + 1.0) < 5.4 or absf(x + 12) < 3.6 and absf(z + 8) < 3.6:
				continue
			if gros and absf(x) < 12 and z > -10:
				continue
			l.append(_t3(x, z, _g.randf_range(.8, 1.3)))
		_semer("props/" + f, l)
	for k in 9:
		var id: String = ["nuage_a", "nuage_b", "nuage_c"][k % 3]
		if Models.has("props/" + id):
			var n := Models.instance("props/" + id)
			n.position = Vector3(_g.randf_range(-90, 90), _g.randf_range(26, 44), _g.randf_range(-110, -50))
			n.scale = Vector3.ONE * _g.randf_range(1.0, 2.0)
			add_child(n)
			_nuages.append(n)
func _faune() -> void:
	_bete = CreatureRig.new()
	add_child(_bete)
	_bete.setup(_l.bete if Models.has("creatures/" + str(_l.bete)) else "tyrannosaure")
func _process(dt: float) -> void:
	_t += dt
	var a := sin(_t * .07) * .13
	var o := Vector3(1.0, 2.0, -4.0)
	cam.position = o + Vector3(sin(a + .06) * 19.5, 3.4 + sin(_t * .11) * .35, cos(a + .06) * 19.5)
	cam.look_at(o + Vector3(.6, .35, 0))
	if _l.has("vue"): # plus haut et de biais : la ferme entiere, la cabane a gauche, la bete a droite
		var az: float = _l.vue[0] + a * .5
		cam.position = Vector3(1 + sin(az) * 22, _l.vue[1] + sin(_t * .11) * .35, -4 + cos(az) * 22)
		cam.look_at(Vector3(1.4, _l.vue[2], -4))
	for n in _nuages:
		n.position.x += dt * .9
		if n.position.x > 100:
			n.position.x = -100
	# la bete longe la cloture du fond, s'arrete, rugit vers la ferme et repart
	var cyc := 26.0
	var f := fposmod(_t + 7.0, cyc) / cyc
	var x := 0.0
	var v := 0.0
	var cap := 0.0
	_cri -= dt
	if f < .36:
		x = lerpf(19, 5.5, f / .36)
		v = 13.5 / (cyc * .36)
		cap = PI / 2
	elif f < .5:
		x = 5.5
		cap = lerpf(PI / 2, PI * .86, smoothstep(.36, .41, f))
		if _cri < 0 and f > .41:
			_cri = 12.0
			_bete.roar(2.4)
	elif f < .86:
		x = lerpf(5.5, 19, (f - .5) / .36)
		v = 13.5 / (cyc * .36)
		cap = lerpf(PI * .86, PI * 1.5, smoothstep(.5, .55, f))
	else:
		x = 19
		cap = lerpf(PI * 1.5, PI * 2.5, smoothstep(.86, .95, f))
	_bete.position = Vector3(x, _haut(x, -10.5), -10.5)
	_bete.rotation.y = cap
	_bete.speed = v
	_bete.state = "walk" if v > 0 else "alert"
	_bete.look = _joueur.position + Vector3(0, 1.4, 0)
	_joueur.look = _bete.position + Vector3(0, 2.5, 0)
