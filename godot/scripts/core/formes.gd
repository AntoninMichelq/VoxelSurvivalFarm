class_name Formes extends RefCounted
## Petites formes rondes faites par code : boules, gouttes, flammes, etoiles, feuilles, tubes a bouts ronds, nuages, et la main du joueur.
static var _c := {}
const LUEUR := """
shader_type spatial;
render_mode unshaded, shadows_disabled;
stencil_mode write, 1; // une lueur n'a pas de trait noir
uniform float force = 1.0; uniform float onde = 0.0; uniform float coeur = 0.0;
varying vec4 teinte;
void vertex(){
	teinte = COLOR; vec3 w = MODEL_MATRIX[3].xyz;
	float k = max(VERTEX.y + .4, 0.0) * onde; VERTEX.x += sin(TIME * 11.0 + w.x * 9.0 + VERTEX.y * 5.0) * k; VERTEX.z += cos(TIME * 9.0 + w.z * 9.0 + VERTEX.y * 4.0) * k;
}
void fragment(){
	float f = max(dot(normalize(NORMAL), VIEW), 0.0); vec3 c = teinte.rgb; // le coeur plus clair, en deux aplats
	c = mix(c, mix(c, vec3(1.0, .30, .02), .8), coeur * smoothstep(.50, .56, f)); c = mix(c, vec3(1.0, .62, .08), coeur * smoothstep(.80, .85, f));
	if (teinte.a < .5) discard;
	ALBEDO = c * force;
}
"""
const BULLE := """
shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform vec3 teinte : source_color = vec3(.75, .93, 1.0);
void fragment(){ float f = max(dot(normalize(NORMAL), VIEW), 0.0); vec3 h = normalize(NORMAL) - normalize(vec3(-.45, .55, .7)); // cercle net et reflet
	ALBEDO = teinte; ALPHA = max(max(.12, .8 * (1.0 - smoothstep(.42, .52, f))), .95 * step(dot(h, h), .07)) * smoothstep(.4, 1.2, -VERTEX.z); }
"""
const JAUGE := """
shader_type spatial;
render_mode unshaded, depth_test_disabled, shadows_disabled, cull_disabled, fog_disabled;
uniform float forme = 8.5; // longueur sur hauteur
void vertex(){ MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(normalize(INV_VIEW_MATRIX[0].xyz) * length(MODEL_MATRIX[0].xyz), 0.0), vec4(normalize(INV_VIEW_MATRIX[1].xyz) * length(MODEL_MATRIX[1].xyz), 0.0), vec4(normalize(INV_VIEW_MATRIX[2].xyz), 0.0), MODEL_MATRIX[3]); }
float ovale(vec2 p, float r){ p.x = max(abs(p.x) - (forme - 1.0) * .5, 0.0); return length(p) - r; }
void fragment(){
	vec2 p = (UV - .5) * vec2(forme, 1.0); float px = fwidth(p.y), d = ovale(p, .48), x = (p.x + forme * .5 - .16) / (forme - .32);
	vec3 c = x < PART ? TEINTE * (p.y < -.09 ? 1.3 : .95) : (x < RETARD ? vec3(1.0, .90, .62) : vec3(.20, .16, .17));
	ALBEDO = mix(vec3(.09, .06, .08), c, 1.0 - smoothstep(-px, px, ovale(p, .33))); ALPHA = (1.0 - smoothstep(-px, px, d)) * OPACITE;
}
"""
const DOUX := """
shader_type spatial;
render_mode unshaded, shadows_disabled;
stencil_mode write, 1;
global uniform vec4 w_lum; global uniform vec4 w_soleil;
varying vec4 teinte; varying vec3 n;
void vertex(){ teinte = COLOR; n = mat3(MODEL_MATRIX) * NORMAL; }
void fragment(){ // deux tons nets, a la lumiere du jour
	ALBEDO = teinte.rgb * w_lum.rgb * mix(.66, 1.0, smoothstep(-.03, .03, dot(normalize(n), normalize(vec3(w_soleil.x, 1.1, w_soleil.z))) - .15)); }
"""
static func jauge(decl: String, part: String, retard: String, teinte: String, opacite: String) -> String: ## jauge a bouts ronds ; decl declare les valeurs nommees
	return JAUGE.replace("uniform float forme", decl + "uniform float forme").replace("PART", part).replace("RETARD", retard).replace("TEINTE", teinte).replace("OPACITE", opacite)
static func garde(k: String, f: Callable) -> Variant:
	if not _c.has(k): _c[k] = f.call()
	return _c[k]
static func shader(code: String) -> Shader:
	var k := "s%d" % code.hash()
	if not _c.has(k): var s := Shader.new(); s.code = code; _c[k] = s
	return _c[k]
## Matiere d'une particule : lumineuse (coeur : flamme a trois aplats, onde : elle ondule) ou eclairee par le monde.
static func lueur(force := 1.0, coeur := 0.0, onde := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = shader(LUEUR); m.set_shader_parameter("force", force); m.set_shader_parameter("coeur", coeur); m.set_shader_parameter("onde", onde); return m
static func doux() -> ShaderMaterial: return garde("doux", func(): var m := ShaderMaterial.new(); m.shader = shader(DOUX); return m)
# ------------------------------------------------------------------ surfaces
class Peau:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var c := PackedColorArray(); var u := PackedVector2Array(); var ix := PackedInt32Array()
	## Tube de points et de rayons, bouts arrondis ; plat aplatit la section selon `cote`.
	func tube(p: Array, r: Array, col: Color, k := 8, plat := 1.0, cote := Vector3.ZERO, code := 0.0, bouts := 2) -> Peau:
		var q := []; var m := p.size(); var ta := (p[1] - p[0] as Vector3).normalized(); var tb := (p[m - 1] - p[m - 2] as Vector3).normalized() # anneaux : centre, rayon, axe, pente
		for i in range(bouts, 0, -1): var a := PI * .5 * i / bouts; q.append([p[0] - ta * r[0] * sin(a), maxf(r[0] * cos(a), .0001), ta, -sin(a)])
		for i in m:
			var t: Vector3 = (p[mini(i + 1, m - 1)] - p[maxi(i - 1, 0)] as Vector3).normalized(); var l: float = (p[mini(i + 1, m - 1)] - p[maxi(i - 1, 0)] as Vector3).length()
			q.append([p[i], r[i], t, sin(atan((r[maxi(i - 1, 0)] - r[mini(i + 1, m - 1)]) / maxf(l, .0001)))])
		for i in range(1, bouts + 1): var a := PI * .5 * i / bouts; q.append([p[m - 1] + tb * r[m - 1] * sin(a), maxf(r[m - 1] * cos(a), .0001), tb, sin(a)])
		var x := cote if cote != Vector3.ZERO else (Vector3.UP if absf(ta.y) < .9 else Vector3.RIGHT); var o := v.size(); var lin := col.srgb_to_linear()
		for e in q:
			var y: Vector3 = (e[2] as Vector3).cross(x).normalized(); x = y.cross(e[2]).normalized()
			for j in k:
				var a := TAU * j / k; var d := x * cos(a) * plat + y * sin(a); var s: float = e[3]; var nn: Vector3 = (x * cos(a) / plat + y * sin(a)).normalized() * sqrt(maxf(1.0 - s * s, 0.0)) + e[2] * s
				v.append(e[0] + d * e[1]); n.append(nn.normalized()); u.append(Vector2(0, code)); var om: float = .86 + .14 * (nn.y * .5 + .5); c.append(Color(lin.r * om, lin.g * om, lin.b * om))
		for i in q.size() - 1: for j in k: var a := o + i * k + j; var b := o + i * k + (j + 1) % k; ix.append_array([a, a + k, b, b, a + k, b + k])
		return self
	func anneau(o: Vector3, rx: float, rz: float, e: float, col: Color, k := 20) -> Peau: ## bourrelet horizontal
		var l := []; var q := []
		for i in k + 1: var a := TAU * i / k; l.append(o + Vector3(cos(a) * rx, 0, sin(a) * rz)); q.append(e)
		return tube(l, q, col, 7, 1.0, Vector3.UP, 0.0, 1)
	func boule(o: Vector3, r: float, col: Color, k := 8, code := 0.0) -> Peau: return tube([o - Vector3(0, .001, 0), o + Vector3(0, .001, 0)], [r, r], col, k, 1.0, Vector3.ZERO, code, 3)
	func fin() -> ArrayMesh:
		var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_TEX_UV] = u; a[Mesh.ARRAY_INDEX] = ix
		var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return m
# ------------------------------------------------------------------ particules, taille 1, blanches
static func boule() -> ArrayMesh: return garde("boule", func(): return Peau.new().boule(Vector3.ZERO, .5, Color.WHITE).fin())
static func goutte() -> ArrayMesh: ## ronde devant, effilee vers le haut
	return garde("goutte", func(): return Peau.new().tube([Vector3(0, -.05, 0), Vector3(0, .3, 0), Vector3(0, .75, 0), Vector3(0, 1.15, 0)], [.42, .32, .13, .015], Color.WHITE, 7).fin())
static func larme() -> ArrayMesh: ## la meme, queue vers le bas : pour les particules alignees sur leur vitesse
	return garde("larme", func(): return Peau.new().tube([Vector3(0, -1.15, 0), Vector3(0, -.45, 0), Vector3(0, .05, 0)], [.02, .26, .42], Color.WHITE, 6, 1.0, Vector3.ZERO, 0.0, 1).fin())
static func grain() -> ArrayMesh: return garde("grain", func(): return Peau.new().tube([Vector3(0, -.2, 0), Vector3(0, .2, 0)], [.46, .46], Color.WHITE, 7, 1.0, Vector3.ZERO, 0.0, 1).fin()) ## boule tres legere, pour les nuees
static func marque() -> ArrayMesh: return garde("marque", func(): return Peau.new().tube([Vector3(0, -.075, 0), Vector3(0, -.02, 0), Vector3(0, .025, 0)], [.004, .034, .046], Color("#ffc832"), 9).fin())
static func etire(m: Mesh, z: Vector3) -> ArrayMesh:
	var st := SurfaceTool.new(); st.append_from(m, 0, Transform3D(Basis.from_scale(z), Vector3.ZERO)); return st.commit()
static func flamme() -> ArrayMesh:
	return garde("flamme", func(): return Peau.new().tube([Vector3(0, -.12, 0), Vector3(.02, .12, 0), Vector3(.05, .42, 0), Vector3(-.01, .72, 0), Vector3(-.07, 1.0, 0)], [.36, .42, .27, .12, .01], Color.WHITE, 8).fin())
static func bouffee() -> ArrayMesh: ## petit nuage de trois boules
	return garde("bouffee", func(): return Peau.new().boule(Vector3(-.2, -.06, .03), .3, Color.WHITE, 9).boule(Vector3(.2, -.02, -.08), .28, Color.WHITE, 9).boule(Vector3(.02, .16, .02), .32, Color.WHITE, 9).fin())
static func trait_() -> ArrayMesh: ## trait de vitesse : fuseau selon Y
	return garde("trait", func(): return Peau.new().tube([Vector3(0, -.5, 0), Vector3(0, -.25, 0), Vector3.ZERO, Vector3(0, .25, 0), Vector3(0, .5, 0)], [.05, .4, .5, .36, .02], Color.WHITE, 6, 1.0, Vector3.ZERO, 0.0, 1).fin())
static func feuille() -> ArrayMesh:
	return garde("feuille", func(): return Peau.new().tube([Vector3(0, -.5, 0), Vector3(0, -.15, .03), Vector3(0, .2, .04), Vector3(0, .5, 0)], [.02, .3, .24, .01], Color.WHITE, 6, .14, Vector3.BACK, 0.0, 1).fin())
static func etoile(b := 7, creux := .42) -> ArrayMesh: ## etoile d'impact plate, face a Z, branches inegales
	return garde("etoile%d_%d" % [b, creux * 100], func():
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var l := []
		for i in b * 2: var a := TAU * i / (b * 2); l.append(Vector3(sin(a), cos(a), 0) * (creux if i % 2 else (1.0 if i % 4 == 0 else .74)))
		for i in l.size(): for q in [Vector3.ZERO, l[i], l[(i + 1) % l.size()]]: st.set_normal(Vector3.BACK); st.set_color(Color.WHITE); st.set_uv(Vector2.ZERO); st.add_vertex(q)
		return st.commit())
## Nuage dodu : des boules serrees au ventre plat ; g choisit la silhouette.
static func nuage(g: int) -> ArrayMesh:
	return garde("nuage%d" % g, func():
		var r := RandomNumberGenerator.new(); r.seed = 40 + g; var p := Peau.new(); var n: int = [7, 6, 8][g % 3]
		for i in n: # une rangee de grosses boules, plus hautes au milieu, puis des boules plus petites devant, derriere et dessus
			var u := i / float(n - 1) * 2.0 - 1.0; var z := (.085 + .115 * (1.0 - u * u)) * r.randf_range(.85, 1.2); p.boule(Vector3(u * .42, z * .7 + .10 * (1.0 - u * u), r.randf_range(-.07, .07)), z, Color.WHITE, 12)
			if absf(u) < .9: var w := z * r.randf_range(.6, .8); p.boule(Vector3(u * .42 + r.randf_range(-.05, .05), w * .55, (.13 if i % 2 else -.13)), w, Color.WHITE, 10)
		for i in p.v.size(): if p.v[i].y < 0.0: p.v[i].y *= .12; p.n[i] = (p.n[i] * Vector3(.3, 1, .3)).normalized()
		return p.fin())
## Fleche de secours, pointe vers -Z.
static func fleche() -> ArrayMesh:
	return garde("fleche", func():
		var p := Peau.new().tube([Vector3(0, 0, .37), Vector3(0, 0, -.34)], [.011, .011], Color("#8a6238"), 9).tube([Vector3(0, 0, -.33), Vector3(0, 0, -.36), Vector3(0, 0, -.43)], [.013, .027, .002], Color("#aab2ba"), 9)
		for i in 3: var d := Vector3(cos(i * TAU / 3), sin(i * TAU / 3), 0); p.tube([d * .02 + Vector3(0, 0, .23), d * .035 + Vector3(0, 0, .30), d * .03 + Vector3(0, 0, .36)], [.008, .026, .018], Color("#f2ecdc"), 8, .2, d.cross(Vector3.BACK), 0.0, 1)
		return p.fin())
# ------------------------------------------------------------------ feu
static func particules(m: Mesh, n: int, z: float, mt: Material) -> CPUParticles3D:
	var f := CPUParticles3D.new(); f.mesh = m; f.material_override = mt; f.amount = n; f.emitting = false; f.direction = Vector3.UP; f.spread = 14.0; f.scale_amount_min = z * .7; f.scale_amount_max = z * 1.2; f.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.scale_amount_curve = _courbe([Vector2(0, 1), Vector2(1, .3)]); return f
static func _courbe(l: Array) -> Curve:
	var c := Curve.new()
	for p in l: c.add_point(p)
	return c
static func feu() -> CPUParticles3D: ## grosses gouttes de feu qui ondulent, et au-dessus une fumee en bouffees rondes
	var f := particules(flamme(), 13, .2, lueur(.95, 1.0, .12)); f.lifetime = .8; f.spread = 5.0; f.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS; f.scale_amount_curve = _courbe([Vector2(0, .35), Vector2(.25, 1), Vector2(1, .08)])
	var g := Gradient.new(); g.set_color(0, Color(1.0, .40, .05)); g.set_color(1, Color(.85, .12, .03)); f.color_ramp = g
	var h := particules(bouffee(), 9, .3, doux()); h.lifetime = 2.4; h.spread = 7.0; h.gravity = Vector3(.12, .25, 0); h.initial_velocity_min = .5; h.initial_velocity_max = .8; h.emission_sphere_radius = .08; h.angle_max = 360.0; h.scale_amount_curve = _courbe([Vector2(0, .1), Vector2(.35, .8), Vector2(.6, 1), Vector2(1, 0)])
	var i := Gradient.new(); i.set_color(0, Color(.24, .22, .24)); i.set_color(1, Color(.62, .61, .64)); h.color_ramp = i; h.name = "Fumee"; f.add_child(h); return f
# ------------------------------------------------------------------ main du joueur : trois gros doigts et un pouce
const PEAU := Color("#d8935f"); const MANCHE := Color("#22655f"); const REVERS := Color("#368a7f")
## Poing ferme autour d'un manche vertical de rayon g ; poignet vers +Z, pouce du cote -X.
static func poing(g: float) -> ArrayMesh:
	return garde("poing%d" % roundi(g * 500), func():
		var p := Peau.new(); var c := func(a: float, y: float, e: float) -> Vector3: return Vector3(cos(a) * (g + e), y, -sin(a) * (g + e))
		p.tube([Vector3(g + .012, -.006, .066), Vector3(g + .026, .0, .02), Vector3(g + .022, .002, -.012)], [.040, .047, .041], PEAU, 14, .72, Vector3.RIGHT)
		p.tube([Vector3(g * .5 + .012, -.012, .10), Vector3(g + .010, -.008, .055)], [.034, .038], PEAU, 12)
		for i in 3: # doigts : de la jointure, par-devant, jusqu'a la paume
			var y := .036 - .036 * i; var l := []; var k := []
			for j in 9: var a := lerpf(.12, 3.95 - .12 * i, j / 8.0); l.append(c.call(a, y + .004 * sin(a), .017)); k.append(.0205 - .0045 * j / 8.0 - .001 * i)
			p.tube(l, k, PEAU, 10, 1.0, Vector3.ZERO, 0.0, 3); p.boule(c.call(.42, y + .003, .024), .0195, PEAU, 10)
		var t := [] # pouce, par-dessus
		for j in 5: t.append(c.call(lerpf(5.75, 3.85, j / 4.0), .022 + .040 * j / 4.0, .020 + .004 * sin(j / 4.0 * PI)))
		p.tube(t, [.028, .027, .0235, .022, .0195], PEAU, 11, 1.0, Vector3.ZERO, 0.0, 3); return p.fin())
## Main ouverte, paume vers le haut, doigts un peu replies ; poignet vers +Z.
static func paume() -> ArrayMesh:
	return garde("paume", func():
		var p := Peau.new(); p.tube([Vector3(0, -.012, .075), Vector3(0, -.014, .03), Vector3(0, -.012, -.02)], [.036, .052, .050], PEAU, 16, .55, Vector3.UP)
		for i in 3: var x := .036 - .036 * i; p.tube([Vector3(x, -.010, -.045), Vector3(x * 1.12, -.006, -.082), Vector3(x * 1.18, .014, -.108), Vector3(x * 1.15, .036, -.114)], [.0205, .020, .0185, .016], PEAU, 10, 1.0, Vector3.ZERO, 0.0, 3)
		p.tube([Vector3(-.036, -.006, .045), Vector3(-.066, .006, .012), Vector3(-.078, .030, -.010)], [.026, .023, .0185], PEAU, 11, 1.0, Vector3.ZERO, 0.0, 3); return p.fin())
## Avant-bras vers +Z : poignet, revers, manche.
static func bras() -> ArrayMesh:
	return garde("bras", func():
		var p := Peau.new(); p.tube([Vector3(0, 0, -.01), Vector3(0, 0, .10)], [.034, .042], PEAU, 16)
		p.tube([Vector3(0, 0, .098), Vector3(0, 0, .122)], [.060, .061], REVERS, 20, 1.0, Vector3.ZERO, 0.0, 2)
		p.tube([Vector3(0, 0, .12), Vector3(0, 0, .30), Vector3(0, 0, .62)], [.054, .066, .080], MANCHE, 20); return p.fin())
