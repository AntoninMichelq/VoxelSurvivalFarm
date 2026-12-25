class_name CreatureFx extends Node3D
## Effets des creatures : gouttes, bouffees et etoiles de dessin anime, corps qui part en fumee, crachat, souffle, etincelles, onde de choc, secousse, aveuglement,
## et les etats que leurs coups laissent sur le joueur local (hemorragie, venin, gel, feu, effroi, choc, saisie).
const SHADER := """
shader_type spatial;
render_mode specular_disabled, cull_disabled, shadows_disabled;
stencil_mode write, 1; // pas de trait noir sur des grains
uniform float t = 0.0; uniform float vie = 1.6; uniform float sol = -1000.0; uniform float grav = 11.0; uniform float lueur = 0.0; uniform int forme = 0;
varying vec3 tint;
#include "res://shaders/toon.gdshaderinc"
vec3 axe(vec3 q, mat3 b){ return b[0] * q.x + b[1] * q.y + b[2] * q.z; }
void vertex(){
	tint = COLOR.rgb;
	vec3 v = INSTANCE_CUSTOM.xyz; float k = INSTANCE_CUSTOM.w, tt = max(t - k, 0.0), u = tt / vie;
	vec3 o = MODEL_MATRIX[3].xyz; float r = length(MODEL_MATRIX[0].xyz), al = fract(o.x * 7.3 + o.z * 3.1 + v.x * 5.7);
	float a = t < k ? 1.0 : clamp((1.0 - u) * 2.5, 0.0, 1.0); vec3 d = v * tt - vec3(0.0, .5 * grav * tt * tt, 0.0), vel = v - vec3(0.0, grav * tt, 0.0);
	if (forme == 2) { d = v * (1.0 - exp(-3.2 * tt)) / 3.2 - vec3(0.0, .5 * grav * tt * tt, 0.0); a = t < k ? 0.0 : (.35 + .65 * smoothstep(0.0, .3, u)) * (1.0 - smoothstep(.55, 1.0, u)); } // la bouffee enfle puis fond
	if (forme == 3) a = t < k ? 0.0 : smoothstep(-.15, .22, u) * (1.0 - smoothstep(.6, 1.0, u));
	if (forme == 4) a = t < k ? 0.0 : smoothstep(-.2, .2, u) * (1.0 - u);
	if (forme == 6) a *= .65 + .35 * sin(t * 14.0 + al * 20.0);
	vec3 p = o + d, e = vec3(1.0); mat3 b = mat3(1.0); bool pose = false;
	if (p.y < sol + r * .5) { pose = true; float s = min(tt, .7); p.y = sol + r * .4; p.xz = o.xz + v.xz * s; }
	if (forme == 1 || forme == 7) { // la queue suit la vitesse ; au sol, une petite flaque
		if (pose) { e = vec3(1.5, .35, 1.5); p.y = sol + r * .12; }
		else { float l = length(vel); vec3 y = l > .01 ? -vel / l : vec3(0.0, 1.0, 0.0), x = normalize(cross(y, vec3(.31, .22, .93))); b = mat3(x, y, cross(x, y)); e.y = 1.0 + min(l * .07, 1.1); }
	} else if (forme == 3 || forme == 6) { float g = al * 6.3 + tt * (forme == 3 ? .8 : 2.0), c = cos(g), s = sin(g); vec3 x = INV_VIEW_MATRIX[0].xyz, y = INV_VIEW_MATRIX[1].xyz; b = mat3(x * c + y * s, y * c - x * s, INV_VIEW_MATRIX[2].xyz); p += INV_VIEW_MATRIX[2].xyz * r * .6; }
	else if (forme == 4) { float w = sin(t * 13.0 + al * 20.0 + VERTEX.y * 5.0) * .12 * VERTEX.y; b[1] = vec3(w, 1.0, -w); }
	else { float w = min(tt, 1.2) * (v.x + v.z + al - .5) * (forme == 5 ? 5.0 : 2.0), c = cos(w), s = sin(w); b = mat3(vec3(c, s, 0.0), vec3(-s * c, c * c, s), vec3(s * s, -s * c, c)); }
	mat4 iv = inverse(MODEL_MATRIX);
	VERTEX = (iv * vec4(p + axe(VERTEX * e * r * a, b), 1.0)).xyz; NORMAL = normalize((iv * vec4(axe(NORMAL / e, b), 0.0)).xyz);
}
void fragment(){ if (!FRONT_FACING) NORMAL = -NORMAL; ALBEDO = tint; ROUGHNESS = 1.0; EMISSION = tint * lueur; }
"""
const BLIND := """
shader_type canvas_item;
uniform float force = 0.0;
float h(vec2 p){ return fract(sin(dot(p, vec2(41.3, 289.1))) * 45758.5); }
float n2(vec2 p){ vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void fragment(){
	vec2 q = UV - .5, c = UV * vec2(16.0, 9.0);
	float n = n2(c * .8) * .5 + n2(c * 1.9 + 4.0) * .2, coul = n2(vec2(c.x * 2.2, 3.0)) * .25 * (1.0 - force) * smoothstep(.0, 1.0, UV.y);
	float v = force * .98 - ((1.0 - length(q * vec2(1.25, 1.1)) * 1.25) * .85 + n * .4 - coul); // les bords d'abord, le centre reste trouble
	float m = smoothstep(0.0, .012, v); vec3 col = mix(vec3(.16, .30, .05), vec3(.46, .68, .12), smoothstep(.02, .05, v) * (.7 + .3 * step(.55, n2(c * 1.3 + 9.0))));
	COLOR = vec4(col, m * .97 * smoothstep(0.0, .15, force));
}
"""
const ETATS := """
shader_type canvas_item;
uniform vec4 teinte : source_color = vec4(.5, .0, .0, 1.0); uniform float force = 0.0; uniform float bat = 1.0;
float h(vec2 p){ return fract(sin(dot(p, vec2(41.3, 289.1))) * 45758.5); }
float n2(vec2 p){ vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void fragment(){
	vec2 q = abs(UV - .5) * 2.0;
	float b = pow(max(q.x, q.y), 5.0) + pow(q.x * q.y, 2.0) * .8, o = n2(UV * vec2(14.0, 8.0) + TIME * .15) * .22, x = (b - .34 + o) * 1.1;
	float a = (.5 * smoothstep(.10, .14, x) + .3 * smoothstep(.40, .44, x) + .2 * smoothstep(.75, .8, x)) * force * (.75 + .25 * sin(TIME * 6.0 * bat)); // trois bandes ondulees
	COLOR = vec4(teinte.rgb, a);
}
"""
## formes des grains, puis etat -> [couleur du bord, force, battement, message, cause de mort]
enum {BOULE, GOUTTE, BOUFFEE, CHOC, FEU, FEUILLE, ETINCELLE, TRAIT}
const SUITES := {"saigne": [Color("8a1010"), .75, 1.0, "Tu saignes : mange quelque chose pour refermer la plaie", "Une hémorragie"], "venin": [Color("5f9a14"), .8, .6, "Du venin coule dans tes veines : mange pour le combattre", "Le venin"],
	"gel": [Color("a8dcf6"), .9, .2, "Le froid t'engourdit", "Le froid"], "brule": [Color("ff7a1c"), .95, 2.2, "Tu brûles : saute à l'eau !", "Les flammes"], "effroi": [Color("1a1420"), .9, 1.6, "", ""],
	"choc": [Color("9ff4ff"), 1.0, 4.0, "", ""], "grippe": [Color("5a0a12"), 1.0, 2.5, "Saisi ! Frappe ou saute pour te dégager", ""]}
var _shader: Shader
var _formes: Array[Mesh] = []
var _alive: Array = [] ## [noeud, materiau, age, duree]
var _shots: Array = [] ## [noeud, depart, arrivee, age, duree]
var _pts := {} ## kind -> [[nom de piece, point local, couleur], ...]
var _blind_layer: CanvasLayer; var _blind_mat: ShaderMaterial; var _blind := 0.0
var etats := {} ## etat du joueur local -> [secondes restantes, force]
var _voile: ColorRect; var _voile_mat: ShaderMaterial; var _dit := {}; var _jets: Array = [] ## _jets : [creature, sorte, reste, prochain]
var _goutte := 0.0
func _ready() -> void:
	_shader = Shader.new(); _shader.code = SHADER
	_formes = [Formes.boule(), Formes.goutte(), Formes.bouffee(), Formes.etoile(8, .5), Formes.flamme(), Formes.feuille(), Formes.etoile(4, .3), Formes.trait_()]
	Game.event.connect(_on_event)
func _on_event(n: String, d: Dictionary) -> void:
	if n == "aveugle": _start_blind(float(d.get("t", 3.0)))
	elif n == "secousse": shake(float(d.get("p", .3)))
	elif n == "etat": _subir(String(d.get("n", "")), float(d.get("t", 1.0)), float(d.get("a", 0.0)))
	elif n == "eat": etats.erase("saigne"); if etats.has("venin"): etats.venin[0] *= .4
func _process(dt: float) -> void:
	var i := _alive.size() - 1
	while i >= 0:
		var e: Array = _alive[i]; e[2] += dt; (e[1] as ShaderMaterial).set_shader_parameter("t", e[2])
		if e[2] > e[3]: (e[0] as Node).queue_free(); _alive.remove_at(i)
		i -= 1
	i = _shots.size() - 1
	while i >= 0:
		var s: Array = _shots[i]; s[3] += dt; var u: float = minf(s[3] / s[4], 1.0)
		var p: Vector3 = (s[1] as Vector3).lerp(s[2], u); p.y += sin(u * PI) * 1.1
		(s[0] as Node3D).position = p; (s[0] as Node3D).rotation = Vector3(s[3] * 9, s[3] * 6, 0)
		if u >= 1.0:
			burst(s[2], [lin("9fd32c"), lin("5f8f16"), lin("d9ef6a")], 26, .09, 3.5, Vector3.ZERO, GOUTTE)
			(s[0] as Node).queue_free(); _shots.remove_at(i)
		i -= 1
	i = _jets.size() - 1
	while i >= 0:
		var j: Array = _jets[i]; j[2] -= dt; j[3] -= dt
		if j[2] <= 0.0 or not is_instance_valid(j[0]) or (j[0] as Creature).dead: _jets.remove_at(i)
		elif j[3] <= 0.0: j[3] = .06; _puff(j[0], j[1])
		i -= 1
	_souffrir(dt)
	if _blind > 0.0:
		_blind = maxf(_blind - dt, 0.0)
		_blind_mat.set_shader_parameter("force", clampf(_blind / 2.6, 0.0, .95))
		_blind_layer.visible = _blind > 0.0
# ------------------------------------------------------------------ etats du joueur local
func _subir(n: String, t: float, a: float) -> void:
	var p := Game.player
	if p == null: return
	if n == "lache": etats.erase("grippe"); return
	if n == "projete": # souleve de terre
		if p is CharacterBody3D: p.velocity.y = maxf(p.velocity.y, a); p.set("on_ground", false); p.set("_air_t", .2)
		return
	if not SUITES.has(n): return
	var e: Array = etats.get(n, [0.0, 0.0]); etats[n] = [maxf(e[0], t), maxf(e[1], a)]
	var now := Time.get_ticks_msec(); var txt: String = SUITES[n][3]
	if txt != "" and now - int(_dit.get(n, -99999)) > 40000: _dit[n] = now; Game.toast.emit(txt, "mal")
	if n == "choc": shake(.5)
func _souffrir(dt: float) -> void:
	var p := Game.player
	if etats.is_empty():
		if _voile and _voile.visible: _voile.visible = false
		return
	if p == null or not p is CharacterBody3D or bool(p.get("dead")): etats.clear(); return
	var hard: float = [.6, 1.0, 1.15, 1.3][clampi(int(Settings.v.difficulte), 0, 3)] * (0.0 if float(p.get("_invuln")) > 0.0 else 1.0); var best := ""; var force := 0.0
	for n: String in etats.keys():
		var e: Array = etats[n]; e[0] -= dt
		if e[0] <= 0.0: etats.erase(n); continue
		match n:
			"saigne", "venin", "brule":
				if n == "brule" and bool(p.get("swimming")): etats.erase(n); continue
				if hard > 0.0: p.call("_bleed", dt * float(e[1]) * hard, SUITES[n][4])
				if n == "venin": p.set("_slow", maxf(p.get("_slow"), .16)); p.call("kick", sin(clockf() * 2.3) * dt * .05, cos(clockf() * 1.7) * dt * .035)
			"gel": p.set("_slow", maxf(p.get("_slow"), .42)); p.set("exposure", maxf(float(p.get("exposure")) - dt * .12, -.8))
			"effroi": p.set("_slow", maxf(p.get("_slow"), .45)); if randf() < dt * 7.0: shake(.12)
			"choc": p.set("stun", maxf(p.get("stun"), .1)); if randf() < dt * 12.0: shake(.15)
			"grippe": _tenu(p, int(e[1]))
		var f := float(SUITES[n][1]) * clampf(e[0], 0.0, 1.0)
		if f > force: force = f; best = n
	_goutte -= dt
	if etats.has("saigne") and _goutte <= 0.0: _goutte = .45; burst(p.global_position + Vector3(0, .9, 0), [lin("a01818"), lin("7a0f0f")], 3, .035, 1.0, Vector3.ZERO, GOUTTE)
	if etats.has("brule") and _goutte <= 0.0: _goutte = .12; _rise(p.global_position + Vector3(0, .5, 0), [lin("ff9a2a"), lin("ff5a14"), lin("ffd24a")], 3, .13, 1.6, FEU)
	if best == "": return
	if _voile == null: _make_voile()
	_voile.visible = true; _voile_mat.set_shader_parameter("teinte", SUITES[best][0]); _voile_mat.set_shader_parameter("force", force); _voile_mat.set_shader_parameter("bat", SUITES[best][2])
func clockf() -> float: return Time.get_ticks_msec() * .001
## Tenu dans une gueule : immobilise et tire vers elle, par la vitesse pour ne jamais traverser un mur.
func _tenu(p: CharacterBody3D, id: int) -> void:
	var c: Creature = get_parent().list.get(id)
	if c == null or c.dead: etats.erase("grippe"); return
	p.set("stun", maxf(p.get("stun"), .12)); var to := c.head_pos() + c.fwd() * .25 - Vector3(0, 1.1, 0) - p.global_position
	if not bool(p.get("swimming")): to.y = clampf(to.y, 0.0, .5)
	p.velocity = (to * 7.0).limit_length(7.5)
	if Input.is_action_just_pressed("sauter") or Input.is_action_just_pressed("attaquer"): get_parent().struggle(); shake(.1)
func _make_voile() -> void:
	var l := CanvasLayer.new(); l.layer = 0; add_child(l)
	_voile = ColorRect.new(); _voile.set_anchors_preset(Control.PRESET_FULL_RECT); _voile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s := Shader.new(); s.code = ETATS; _voile_mat = ShaderMaterial.new(); _voile_mat.shader = s; _voile.material = _voile_mat; l.add_child(_voile)
# ------------------------------------------------------------------ souffles, etincelles, froissements
func gather(c: Creature, t: float, kind: int) -> void: ## l'inspiration qui annonce le souffle
	if _far(c.global_position, 80.0): return
	var o := c.head_pos(); var xf: Array[Transform3D] = []; var cc := PackedColorArray(); var cu := PackedColorArray(); var cols := _souffle_cols(kind); var life := maxf(t, .3)
	for i in 34:
		var d := (c.fwd() * randf_range(.4, 1.6) + Vector3(randf() - .5, randf() - .4, randf() - .5) * 1.6) * (1.0 + c.height * .35); var k := randf() * life * .6
		xf.append(Transform3D(Basis.from_scale(Vector3.ONE * randf_range(.03, .08) * (1.0 + c.height * .2)), o + d)); var v := -d / maxf(life - k, .2)
		cc.append(cols[i % cols.size()]); cu.append(Color(v.x, v.y, v.z, k))
	_emit(xf, cc, cu, life, -1000.0, 1.0, 0.0)
func jet(c: Creature, t: float, kind: int) -> void: _jets.append([c, kind, t, 0.0])
func _souffle_cols(kind: int) -> Array: return [lin("ffd24a"), lin("ff8a1e"), lin("ff4a12"), lin("5a4a44")] if kind == 1 else [lin("ffffff"), lin("bfe8ff"), lin("7cc8f4"), lin("dff4ff")]
func _puff(c: Creature, kind: int) -> void:
	var o := c.head_pos() + c.fwd() * (.3 + c.height * .12)
	if _far(o, 90.0): return
	var xf: Array[Transform3D] = []; var cc := PackedColorArray(); var cu := PackedColorArray(); var cols := _souffle_cols(kind); var sp := clampf(4.5 + c.height * 2.0, 5.5, 12.0) / .62
	for i in 8:
		var v := 1.5 * (c.fwd() + Vector3(0, -.06 - clampf((o.y - c.position.y - 1.0) * .07, 0.0, .4), 0)).rotated(Vector3.UP, randf_range(-.34, .34)) * sp * randf_range(.75, 1.05) + Vector3(0, randf_range(-.9, .9), 0)
		xf.append(Transform3D(Basis.from_scale(Vector3.ONE * randf_range(.22, .46) * (.8 + c.height * .14)), o + v * randf() * .05)); cc.append(cols[randi() % cols.size()]); cu.append(Color(v.x, v.y, v.z, 0))
	_emit(xf, cc, cu, .62, _ground(o), .9 if kind == 1 else .4, -1.5 if kind == 1 else 1.5, BOUFFEE)
func _rise(o: Vector3, cols: Array, n: int, size: float, power: float, forme := BOULE) -> void:
	var xf: Array[Transform3D] = []; var cc := PackedColorArray(); var cu := PackedColorArray()
	for i in n:
		xf.append(Transform3D(Basis.from_scale(Vector3.ONE * size * randf_range(.6, 1.3)), o + Vector3(randf() - .5, randf() * .8, randf() - .5) * .7))
		cc.append(cols[i % cols.size()]); cu.append(Color((randf() - .5) * .5, power * randf_range(.6, 1.2), (randf() - .5) * .5, 0))
	_emit(xf, cc, cu, .7, -1000.0, 1.0 if forme == FEU else .3, -1.0, forme)
## Compagnons. Contentement : des etincelles chaudes montent du dos et de la nuque ; force : 1 apprivoisee, moins pour un bon repas.
func contentement(c: Creature, force := 1.0) -> void:
	if _far(c.global_position, 60.0): return
	var xf: Array[Transform3D] = []; var cc := PackedColorArray(); var cu := PackedColorArray(); var s := clampf(c.height * .040, .036, .16); var g := [lin("ffd56a"), lin("ffb03a"), lin("ff8a2a"), lin("fff0c4")]; var n := int(34 * force); var h := c.head_pos() - c.global_position
	for i in n:
		var a := i * 2.4; var u := float(i) / n; var o := Vector3(cos(a), 0, sin(a)) * c.radius * (.35 + .5 * randf()); o.y = c.height * randf_range(.55, .95)
		if i % 3 == 0: o = h + Vector3(cos(a), randf(), sin(a)) * c.height * .16
		xf.append(Transform3D(Basis.from_scale(Vector3.ONE * s * randf_range(.6, 1.4)), c.global_position + o)); cc.append(g[i % 4]); cu.append(Color(cos(a) * .35, randf_range(.5, 1.3) * minf(.3 + c.height * .4, 2.2), sin(a) * .35, 0))
	_emit(xf, cc, cu, 1.3, -1000.0, .7, .5, ETINCELLE)
func sommeil(c: Creature) -> void: ## le somnifere l'emporte : une brume violette glisse de sa tete
	if _far(c.global_position, 60.0): return
	var xf: Array[Transform3D] = []; var cc := PackedColorArray(); var cu := PackedColorArray(); var s := clampf(c.height * .05, .045, .19); var g := [lin("b79bff"), lin("8a63e8"), lin("dccfff")]; var o := c.head_pos(); var r := maxf(c.height * .27, .16)
	for i in 26:
		var a := i * 2.4; var d := Vector3(cos(a), randf_range(-.1, .9), sin(a)); xf.append(Transform3D(Basis.from_scale(Vector3.ONE * s * randf_range(.6, 1.3)), o + d * r)); cc.append(g[i % 3]); cu.append(Color(-sin(a) * r, randf_range(-.05, .3), cos(a) * r, 0))
	_emit(xf, cc, cu, 1.7, _ground(o), .5, .35, BOUFFEE)
func niveau(c: Creature) -> void: ## niveau gagne : deux rubans dores se levent autour d'elle, une etoile apres l'autre
	if _far(c.global_position, 80.0): return
	var xf: Array[Transform3D] = []; var cc := PackedColorArray(); var cu := PackedColorArray(); var s := clampf(c.height * .055, .035, .22); var g := [lin("ffd24a"), lin("ffe9a0"), lin("f5a623")]; var n := 44; var r := c.radius * .85 + .25
	for i in n:
		var a := TAU * i / n; var p := c.global_position + Vector3(cos(a), 0, sin(a)) * r; p.y = maxf(_ground(p), c.global_position.y if c.def.k in ["biped", "quad"] else c.global_position.y - c.height * .5) + s * .5
		xf.append(Transform3D(Basis.from_scale(Vector3.ONE * s * (1.25 if i % 4 == 0 else .8)), p)); cc.append(g[i % 3]); cu.append(Color(-sin(a) * .8 - cos(a) * .25, minf(.35 + c.height * 1.05, 5.0), cos(a) * .8 - sin(a) * .25, .5 * (i % (n / 2)) / (n / 2.0)))
	_emit(xf, cc, cu, 1.15, -1000.0, .7, .6, ETINCELLE)
## Ce qui trahit une bete a l'affut : 0 herbe froissee ou terre grattee, 1 bulles, 2 feuilles qui tombent de l'arbre.
func rustle(pos: Vector3, h: float, kind: int) -> void:
	if _far(pos, 60.0): return
	var o := Vector3(pos.x, maxf(_ground(pos), 0.0), pos.z)
	match kind:
		1: _rise(Vector3(pos.x, -.15, pos.z), [lin("dff2f6"), lin("a8d8e4")], 9, .07, .8); Sfx.at("nage", o, -4.0, .7)
		2:
			var xf: Array[Transform3D] = []; var cc := PackedColorArray(); var cu := PackedColorArray(); var g := [lin("6f9a3a"), lin("4f7a2c"), lin("93b04a")]
			for i in 12: xf.append(Transform3D(Basis.from_scale(Vector3.ONE * randf_range(.13, .22)), pos + Vector3(randf() - .5, randf() * .6, randf() - .5) * 1.8)); cc.append(g[i % 3]); cu.append(Color(randf() - .5, 0, randf() - .5, randf() * .5))
			_emit(xf, cc, cu, 2.4, o.y, 0.0, 1.6, FEUILLE); Sfx.at("bruisse", pos, 0.0, 1.1)
		_:
			var b: Color = Game.world.map_color(pos.x, pos.z).srgb_to_linear() if Game.world and Game.world.has_method("map_color") else lin("6f9a3a")
			burst(o + Vector3(0, .25 + h * .3, 0), [b, b.lightened(.2), b.darkened(.3)], 10, .07, 1.7, Vector3.ZERO, FEUILLE); nuee(o + Vector3(0, .1, 0), .22 + h * .05, 4, [b.lightened(.45), b.lightened(.3)], .7); Sfx.at("bruisse", o, 1.0, .85)
func spark(c: Creature, r: float, boom: bool) -> void: ## decharge electrique et ses etincelles d'annonce
	var o := c.position + Vector3(0, c.center.y, 0)
	if _far(o, 70.0): return
	var xf: Array[Transform3D] = []; var cc := PackedColorArray(); var cu := PackedColorArray(); var g := [lin("e8ffff"), lin("7ce8ff"), lin("4aa8ff")]; var n := 46 if boom else 18
	if boom: choc(o, clampf(r * .35, .5, 2.2), "58c8ff")
	for i in n:
		var d := Vector3(randf() - .5, randf() - .5, randf() - .5).normalized(); var v := d * (r * randf_range(1.4, 2.4) if boom else .7)
		xf.append(Transform3D(Basis.from_scale(Vector3.ONE * randf_range(.16, .34)), o + d * c.radius * (.6 if boom else 1.1))); cc.append(g[i % 3]); cu.append(Color(v.x, v.y, v.z, 0.0 if boom else randf() * .6))
	_emit(xf, cc, cu, .45 if boom else .8, -1000.0, 1.6, 0.0, TRAIT)
func plaie(c: Creature, n: String) -> void: ## une bete qui saigne, brule ou lutte contre le venin seme quelques gouttes
	var o := c.position + Vector3(0, c.height * .5, 0); var t := clampf(c.height * .03, .03, .1)
	match n:
		"brule": _rise(o, [lin("ff9a2a"), lin("ff5a14"), lin("ffd24a")], 5, t * 2.4, 1.6, FEU)
		"venin": _rise(o, [lin("8fd32c"), lin("5f8f16")], 4, t, .9)
		_: burst(o, [lin("a01818"), lin("7a0f0f")], 5, t, 1.2, Vector3.ZERO, GOUTTE)
	if c._bar: c._bar.ping(c.hp / c.max_hp)
func shake(p: float) -> void:
	if Game.player and Game.player.has_method("shake"): Game.player.shake(clampf(p, 0.0, .9))
func _start_blind(t: float) -> void:
	if _blind_layer == null:
		_blind_layer = CanvasLayer.new(); _blind_layer.layer = 0; add_child(_blind_layer)
		var r := ColorRect.new(); r.set_anchors_preset(Control.PRESET_FULL_RECT); r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var s := Shader.new(); s.code = BLIND; _blind_mat = ShaderMaterial.new(); _blind_mat.shader = s; r.material = _blind_mat; _blind_layer.add_child(r)
	_blind = maxf(_blind, t)
func _emit(xf: Array[Transform3D], cols: PackedColorArray, custom: PackedColorArray, life: float, ground: float, glow := 0.0, grav := 11.0, forme := BOULE) -> void:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true
	mm.mesh = _formes[forme]; mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i]); mm.set_instance_color(i, cols[i]); mm.set_instance_custom_data(i, custom[i])
	var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.extra_cull_margin = 8.0
	var m := ShaderMaterial.new(); m.shader = _shader; m.set_shader_parameter("vie", life); m.set_shader_parameter("sol", ground); m.set_shader_parameter("lueur", glow); m.set_shader_parameter("grav", grav); m.set_shader_parameter("forme", forme)
	n.material_override = m; add_child(n); _alive.append([n, m, 0.0, life + 1.6])
func burst(pos: Vector3, cols: Array, n: int, size: float, power: float, dir := Vector3.ZERO, forme := BOULE) -> void:
	if _far(pos, 90.0) or cols.is_empty(): return
	n = ceili(n * .7); size *= 1.9
	var xf: Array[Transform3D] = []; var cc := PackedColorArray(); var cu := PackedColorArray()
	for i in n:
		var s := size * randf_range(.6, 1.3)
		xf.append(Transform3D(Basis.from_scale(Vector3.ONE * s), pos + Vector3(randf() - .5, randf() - .5, randf() - .5) * size * 3.0))
		var v := (Vector3(randf() - .5, randf_range(-.1, .9), randf() - .5) * 1.6 + dir) * power
		cc.append(cols[i % cols.size()]); cu.append(Color(v.x, v.y, v.z, 0))
	_emit(xf, cc, cu, 1.0, _ground(pos), 0.0, 11.0, forme)
func choc(pos: Vector3, z: float, col := "ffb21e") -> void: ## coup porte : etoile blanche et doree, traits qui filent autour
	if _far(pos, 70.0): return
	var cam := get_viewport().get_camera_3d(); var av := (cam.global_position - pos).normalized() * z * .4 if cam else Vector3.ZERO
	_emit([Transform3D(Basis.from_scale(Vector3.ONE * z), pos), Transform3D(Basis.from_scale(Vector3.ONE * z * .6), pos + av)], [lin(col), lin("fffbe6")], [Color(0, 0, 0, 0), Color(0, 0, 0, 0)], .24, -1000.0, 1.0, 0.0, CHOC)
	var xf: Array[Transform3D] = []; var cc := PackedColorArray(); var cu := PackedColorArray()
	for i in 7: var d := Vector3(randf() - .5, randf() - .4, randf() - .5).normalized(); var v := d * z * randf_range(4.0, 6.5); xf.append(Transform3D(Basis.from_scale(Vector3(.3, .3, .3) * z * randf_range(.5, .9)), pos + d * z * .5)); cc.append(lin("fff3c4")); cu.append(Color(v.x, v.y, v.z, 0))
	_emit(xf, cc, cu, .28, -1000.0, .8, 0.0, TRAIT)
func nuee(pos: Vector3, r: float, n: int, cols: Array, vie := .8) -> void: ## bouffees rondes qui s'ecartent en enflant
	var xf: Array[Transform3D] = []; var cc := PackedColorArray(); var cu := PackedColorArray()
	for i in n: var a := TAU * i / n + randf() * .6; var d := Vector3(cos(a), randf_range(-.1, .7), sin(a)); xf.append(Transform3D(Basis.from_scale(Vector3.ONE * r * randf_range(.6, 1.05)), pos + d * r * .35)); cc.append(cols[i % cols.size()]); cu.append(Color(d.x * r * 2.2, d.y * r * 1.6 + .25, d.z * r * 2.2, randf() * .12))
	_emit(xf, cc, cu, vie, -1000.0, .12, -.4, BOUFFEE)
func ring(pos: Vector3, r: float) -> void: ## onde de choc du pietinement
	if _far(pos, 110.0): return
	var xf: Array[Transform3D] = []; var cc := PackedColorArray(); var cu := PackedColorArray(); var n := 36
	var base := Color("8a7350")
	if Game.world and Game.world.has_method("map_color"): base = Game.world.map_color(pos.x, pos.z)
	base = base.srgb_to_linear()
	for i in n:
		var a := TAU * i / n; var d := Vector3(cos(a), 0, sin(a)); xf.append(Transform3D(Basis.from_scale(Vector3.ONE * randf_range(.10, .24)), pos + d * randf_range(.6, 1.4) + Vector3(0, .1, 0)))
		var v := d * r * randf_range(1.1, 1.7) + Vector3(0, randf_range(1.5, 4.0), 0); cc.append(base.darkened(randf() * .35)); cu.append(Color(v.x, v.y, v.z, randf() * .08))
	_emit(xf, cc, cu, 1.1, _ground(pos)); xf.clear(); cc.clear(); cu.clear(); var m := 22; var g := _ground(pos)
	for i in m: # couronne de poussiere
		var a := TAU * i / m; var d := Vector3(cos(a), 0, sin(a)); var z := clampf(r * .22, .5, 1.6) * randf_range(.7, 1.1); xf.append(Transform3D(Basis.from_scale(Vector3.ONE * z), Vector3(pos.x, g + z * .3, pos.z) + d * .8)); cc.append(base.lightened(randf_range(.35, .55))); cu.append(Color(d.x * r * 3.0, .5, d.z * r * 3.0, randf() * .06))
	_emit(xf, cc, cu, .95, -1000.0, 0.0, -.3, BOUFFEE)
func spit(from: Vector3, to: Vector3, t: float) -> void:
	var n := Node3D.new(); add_child(n); n.position = from
	var mat := StandardMaterial3D.new(); mat.albedo_color = Color("a8d92f"); mat.emission_enabled = true; mat.emission = Color("4f7a10")
	for i in 7:
		var m := MeshInstance3D.new(); m.mesh = _formes[BOULE]; m.material_override = mat; m.scale = Vector3.ONE * randf_range(.13, .28)
		m.position = Vector3(randf() - .5, randf() - .5, randf() - .5) * .28; n.add_child(m)
	_shots.append([n, from, to, 0.0, maxf(t, .05)])
## Le cadavre part en boules de ses propres couleurs et en bouffees blanches.
func dissolve(c: Creature) -> void:
	if _far(c.global_position, 110.0): return
	var pts := _sample(c)
	var xf: Array[Transform3D] = []; var cc := PackedColorArray(); var cu := PackedColorArray()
	var size := clampf(c.radius * .19, .045, .45); var inv := c.global_position
	for e in pts:
		var part: Node3D = c.parts.get(e[0])
		if part == null: continue
		var p: Vector3 = part.global_transform * (e[1] as Vector3)
		var out := (p - inv).normalized() * randf_range(.2, 1.2)
		xf.append(Transform3D(Basis.from_scale(Vector3.ONE * size * randf_range(.7, 1.3)), p))
		cc.append(e[2]); cu.append(Color(out.x, randf_range(.4, 2.2), out.z, clampf((p.y - inv.y) / maxf(c.radius, .3), 0, 1) * .22 + randf() * .12))
	if xf.size() > 0: _emit(xf, cc, cu, 1.8, _ground(inv), .5 if c.alpha else 0.0)
	if pts.is_empty(): return
	xf.clear(); cc.clear(); cu.clear(); var z := clampf(c.radius * .52, .2, 2.0)
	for i in 16: # bouffees blanches sur tout le corps
		var e: Array = pts[randi() % pts.size()]; var part: Node3D = c.parts.get(e[0])
		if part == null: continue
		var p: Vector3 = part.global_transform * (e[1] as Vector3); var d := (p - inv).normalized(); xf.append(Transform3D(Basis.from_scale(Vector3.ONE * z * randf_range(.65, 1.15)), p)); cc.append(lin(["fffdf4", "f1e6d2", "ffffff"][i % 3])); cu.append(Color(d.x * z, z * .9, d.z * z, randf() * .15))
	_emit(xf, cc, cu, 1.05, -1000.0, .12, -.3, BOUFFEE)
func colors_of(c: Creature) -> Array:
	var r := []; var pts := _sample(c)
	if pts.is_empty(): return [lin("b5452f"), lin("7a4a30")]
	for i in 5: r.append(pts[randi() % pts.size()][2])
	r.append(lin("a83226")); return r
func _sample(c: Creature) -> Array:
	if _pts.has(c.kind): return _pts[c.kind]
	var out := []; var total := 0; var arrs := []
	for n in c.parts:
		var mi := c.parts[n] as MeshInstance3D
		if mi == null or mi.mesh == null or mi.mesh.get_surface_count() == 0: continue
		var a := mi.mesh.surface_get_arrays(0)
		if a.is_empty() or a[Mesh.ARRAY_VERTEX] == null: continue
		arrs.append([n, a]); total += (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	for e in arrs:
		var v: PackedVector3Array = e[1][Mesh.ARRAY_VERTEX]; var col = e[1][Mesh.ARRAY_COLOR]
		var k := int(ceil(190.0 * v.size() / maxi(total, 1)))
		for i in k:
			var j := randi() % v.size()
			var q: Color = (col as PackedColorArray)[j] if col is PackedColorArray and (col as PackedColorArray).size() > j else Color("8a6a4a")
			out.append([e[0], v[j], Color(q.r, q.g, q.b)])
	_pts[c.kind] = out
	return out
static func lin(h: String) -> Color: return Color(h).srgb_to_linear()
func _ground(p: Vector3) -> float: return Game.world.height(p.x, p.z) if Game.world else 0.0
func _far(p: Vector3, d: float) -> bool:
	var cam := get_viewport().get_camera_3d()
	return cam != null and cam.global_position.distance_squared_to(p) > d * d
