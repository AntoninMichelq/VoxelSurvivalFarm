extends "res://scripts/ui/skin.gd"
## Dessins propres a chaque habillage : jauges vitales, horloge, niveau, alerte, barre rapide, cadran et arbre de competences.
const VITALES := ["vie", "faim", "soif", "chaleur", "endurance"]
const NOMS := {"vie": "Vie", "faim": "Faim", "soif": "Soif", "chaleur": "Chaleur", "endurance": "Souffle", "souffle": "Air"}
const NOIR := Color("#0b0a12")
static func pic(k: String) -> String:
	return {"chaleur": "temperature"}.get(k, k)
static func bas(d: Dictionary, k: String) -> float: ## 0 a 1 : urgence, bat au rythme du coeur
	var v: float = d[k]
	var u: bool = v < .28 or (k == "chaleur" and v > .8)
	return (.5 + .5 * sin(d.t * 7)) if u else 0.0
static func presse(d: Dictionary, k: String) -> bool:
	return d[k] < .4 or (k == "chaleur" and d[k] > .72)
static func nombre(d: Dictionary, k: String) -> String:
	return str(d.pv) if k == "vie" else str(roundi(d[k] * 100))
static func _q(a: Vector2, b: Vector2, c: Vector2, d: Vector2) -> PackedVector2Array:
	return PackedVector2Array([a, b, c, d])
static func bulles(ci: RID, p: Vector2, w: float, v: float) -> void: ## air sous l'eau : dix bulles qui eclatent
	if v < 0:
		return
	for j in 10:
		var u := clampf(v * 10 - j, 0, 1)
		var o := p + Vector2(w * (j + .5) / 10.0, 0)
		var q := minf(9.0, w / 24.0) * (.5 + .5 * u)
		disque(ci, o, q + 1.6, Color(0, .1, .2, .55))
		if u > .05:
			disque(ci, o, q, Color("#9fe0ff"))
			disque(ci, o - Vector2(q, q) * .3, q * .3, Color.WHITE)

# ------------------------------------------------------------------ fenetres
static func fond_fenetre(ci: RID, r: Rect2) -> void:
	match s.id:
		"fossile":
			var p := r.grow(-24)
			image(ci, tex("strates"), p, Color(1, 1, 1, .45), true)
		"cernes":
			var k := 0
			var y := r.position.y + 60
			while y < r.end.y - 50:
				k += 1
				var p := PackedVector2Array()
				for j in 25:
					p.append(Vector2(lerpf(r.position.x + 60, r.end.x - 60, j / 24.0), y + sin(j * .5 + k) * 5 + _h(k * 30 + j) * 2))
				tracer(ci, p, Color("#8d4f1e", .13), 1.6, false)
				y += 24 + _h(k) * 22
		"balise":
			image(ci, tex("lcd"), r.grow(-36), Color(1, 1, 1, 1), true)
			rect(ci, Rect2(r.position + Vector2(36, 36), Vector2(r.size.x - 72, 6)), Color("#1c2a12", .3))
		"rupestre":
			image(ci, tex("paroi"), r.grow(-18), Color(1, 1, 1, .85), true)
		"vitrail":
			image(ci, tex("pierre"), r.grow(-30), Color(1, 1, 1, .55), true)
		"sachets":
			var b := Rect2(r.position + Vector2(18, 34), Vector2(r.size.x - 42, 62))
			rayons(ci, b, Color("#ffc2d8"), Color("#fbb0cc"), 26)
			ligne(ci, Vector2(b.position.x, b.end.y), b.end, col("encre"), 2.4)
static func rayons(ci: RID, b: Rect2, ca: Color, cb: Color, n := 16, dep := Vector2(.5, .7), t := 0.0) -> void:
	rect(ci, b, ca)
	var o := b.position + b.size * dep
	var cadre := _forme2(b)
	for j in n:
		var a := TAU * j / n + t
		var p := PackedVector2Array([o, o + Vector2.from_angle(a) * 3000, o + Vector2.from_angle(a + PI / n) * 3000])
		for m in Geometry2D.intersect_polygons(p, cadre):
			remplir(ci, m, cb)
static func _forme2(r: Rect2) -> PackedVector2Array:
	return _q(r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y))
static func biseau(r: Rect2, d: float) -> PackedVector2Array: ## coin haut droit coupe
	return PackedVector2Array([r.position, Vector2(r.end.x - d, r.position.y), Vector2(r.end.x, r.position.y + d), r.end, Vector2(r.position.x, r.end.y)])
static func boite_lignes(ci: RID, r: Rect2, g: String, e: int) -> void:
	var n := Color("#0b0d10")
	var b := Color.WHITE
	var j := Color("#ffd500")
	match g:
		"fenetre":
			rect(ci, Rect2(r.position + Vector2(0, 10), r.size + Vector2(0, 4)).grow(3), Color(0, 0, 0, .25))
			rect(ci, r, b)
			remplir(ci, biseau(Rect2(r.position, Vector2(r.size.x, 68)), 18), n)
			rect(ci, Rect2(r.position.x, r.end.y - 8, r.size.x, 8), n)
			for k in 4:
				rect(ci, Rect2(r.position.x + r.size.x * k / 4, r.position.y + 68, r.size.x / 4, 5), branche(k))
		"hud", "bulle":
			remplir(ci, biseau(r, minf(16, r.size.y * .3)), Color(n, .96))
		"carte":
			rect(ci, r, Color("#f2f5f6"))
			rect(ci, Rect2(r.position, Vector2(r.size.x, 4)), n)
		"bouton":
			remplir(ci, biseau(r, 10), [n, j, Color("#ffb800"), Color("#d6dbdf")][e])
		"onglet":
			remplir(ci, biseau(r, 9), [Color("#e6eaed"), Color("#c9d1d7"), j][e])
			if e == 2:
				rect(ci, Rect2(r.position.x, r.end.y - 4, r.size.x, 4), n)
		"champ":
			rect(ci, r, b)
			tracer(ci, _forme2(r.grow(-1)), n, 2.4)
		"case":
			rect(ci, r, [b, Color("#fff6bf"), j, Color("#c3cbd2")][e])
			tracer(ci, _forme2(r.grow(-1.2)), n, 2.8)
			for y in [.24, .66]:
				rect(ci, Rect2(r.end.x - 4.5, r.position.y + r.size.y * y, 5, r.size.y * .13), n)
			if e == 3:
				for k in 3:
					rect(ci, Rect2(r.position + r.size * Vector2(.3, .62 + k * .09), Vector2(r.size.x * .4, 2)), Color("#7f8a94"))

# ------------------------------------------------------------------ jauge simple
static func jauge(ci: RID, r: Rect2, v: float, c: Color) -> void:
	var f := Rect2(r.position, Vector2(r.size.x * v, r.size.y))
	match s.id:
		"archipel":
			var n := maxi(5, int(r.size.x / 13))
			rect(ci, r.grow(2.5), Color("#35190a"))
			for j in n:
				var x := r.position.x + r.size.x * j / n
				var w := r.size.x / n - 1.5
				var on := (j + .5) / n <= v
				var k := c if on else Color("#6d3f20")
				rect(ci, Rect2(x, r.position.y, w, r.size.y), k)
				rect(ci, Rect2(x, r.position.y, w, r.size.y * .3), k.lightened(.32 if on else .12))
				rect(ci, Rect2(x, r.end.y - r.size.y * .2, w, r.size.y * .2), k.darkened(.25))
		"fossile":
			_os_plein(ci, r, v, c)
		"cyanotype": # rameau : chaque feuille est un palier
			var blanc := s == null or c.get_luminance() > .5
			var e := Color("#f4f9fb") if blanc else c
			var y := r.get_center().y
			ligne(ci, Vector2(r.position.x, y), Vector2(r.end.x, y), e, 1.6)
			var n := maxi(5, int(r.size.x / 16))
			var h := maxf(5, r.size.y * .8)
			for j in n:
				var x := r.position.x + r.size.x * (j + .15) / n
				var d := -1.0 if j % 2 else 1.0
				var l := r.size.x / n * .95
				var p := PackedVector2Array()
				for k in 9:
					var u := k / 8.0
					p.append(Vector2(x + l * u, y + d * (u * h * .55 + sin(u * PI) * h * .55)))
				for k in range(7, 0, -1):
					var u := k / 8.0
					p.append(Vector2(x + l * u, y + d * (u * h * .55 - sin(u * PI) * h * .12)))
				if (j + .5) / n <= v:
					remplir(ci, p, e)
				tracer(ci, p, e, 1.1)
		"cernes":
			var q := r.size.y * .5
			ligne(ci, r.position + Vector2(q, q), Vector2(r.end.x - q, r.position.y + q), Color("#2b180c"), r.size.y + 5)
			disque(ci, r.position + Vector2(q, q), q + 2.5, Color("#2b180c"))
			disque(ci, Vector2(r.end.x - q, r.position.y + q), q + 2.5, Color("#2b180c"))
			if v > .01:
				remplir(ci, rr(Rect2(r.position, Vector2(maxf(f.size.x, r.size.y), r.size.y)), q), c.lightened(.12), "", c.darkened(.12))
				ligne(ci, r.position + Vector2(q, q * .7), Vector2(maxf(r.position.x + q, f.end.x - q), r.position.y + q * .7), Color(1, 1, 1, .35), 1.6)
		"balise":
			var n := maxi(8, int(r.size.x / 8))
			for j in n:
				rect(ci, Rect2(r.position.x + r.size.x * j / n, r.position.y, r.size.x / n - 2, r.size.y), Color("#1c2a12", 1.0 if (j + .5) / n <= v else .16))
		"rupestre":
			var n := maxi(6, int(r.size.x / (r.size.y * 1.15)))
			for j in n:
				var o := Vector2(r.position.x + r.size.x * (j + .5) / n, r.get_center().y + (_h(j) - .5) * 2)
				var q := r.size.y * (.44 + .08 * _h(j + 9))
				var p := PackedVector2Array()
				for k in 10:
					p.append(o + Vector2.from_angle(TAU * k / 10) * q * (.86 + .28 * _h(k + j * 11)))
				if (j + .5) / n <= v:
					remplir(ci, p, c)
				else:
					tracer(ci, p, Color("#231a14", .65), 1.4)
		"patchwork": # laine tricotee, puis le fil qui pend
			var n := maxi(4, int(r.size.x / 6))
			var h := r.size.y
			remplir(ci, rr(Rect2(r.position, Vector2(maxf(f.size.x, 4), h)), 2), c.darkened(.18))
			for j in int(n * v):
				var x := r.position.x + r.size.x * (j + .5) / n
				ligne(ci, Vector2(x - 2.4, r.position.y + 1.5), Vector2(x, r.end.y - 1.5), c.lightened(.18), 2.2)
				ligne(ci, Vector2(x + 2.4, r.position.y + 1.5), Vector2(x, r.end.y - 1.5), c.lightened(.05), 2.2)
			var p := PackedVector2Array()
			var x0 := f.end.x
			while x0 < r.end.x:
				p.append(Vector2(x0, r.get_center().y + sin((x0 - f.end.x) * .5) * h * .22))
				x0 += 2
			tracer(ci, p, c, 2.0, false)
		"lignes": # ligne de metro, la rame s'arrete au niveau atteint
			var y := r.get_center().y
			var clair: bool = c.get_luminance() > .35
			var g := Color("#7d868f")
			ligne(ci, Vector2(r.position.x, y), Vector2(r.end.x, y), g, 3.0)
			ligne(ci, Vector2(r.position.x, y), Vector2(f.end.x, y), c, maxf(4, r.size.y * .5))
			var n := maxi(2, int(r.size.x / 46))
			for j in n + 1:
				var x := r.position.x + r.size.x * j / n
				disque(ci, Vector2(x, y), 4.0, Color.WHITE if x <= f.end.x + 1 else g)
				if x > f.end.x:
					disque(ci, Vector2(x, y), 2.0, Color("#0b0d10") if clair else Color.WHITE)
			var m := Rect2(clampf(f.end.x - 8, r.position.x, r.end.x - 16), y - 6, 16, 12)
			remplir(ci, coupe(m.grow(2), 4), Color("#0b0d10"))
			remplir(ci, coupe(m, 4), Color.WHITE)
			for k in 2:
				rect(ci, Rect2(m.position.x + 3.5 + k * 5.5, y - 3, 3.4, 5), Color("#0b0d10"))
		"vitrail":
			var n := maxi(5, int(r.size.x / 22))
			rect(ci, r.grow(2.5), NOIR)
			for j in n:
				var z := Rect2(r.position.x + r.size.x * j / n, r.position.y, r.size.x / n - 2, r.size.y)
				var on := (j + .5) / n <= v
				var p := _q(z.position + Vector2(1.5, 0), Vector2(z.end.x, z.position.y), z.end - Vector2(1.5, 0), Vector2(z.position.x, z.end.y))
				remplir(ci, p, c.lightened(.18) if on else Color("#3d4152"), "", c.darkened(.2) if on else Color("#2c2f3c"))
		"sachets":
			rect(ci, r.grow(2), col("encre"))
			rect(ci, r, Color.WHITE)
			if v > .01:
				rect(ci, f, c)
				var x := r.position.x + 7
				while x < f.end.x:
					ligne(ci, Vector2(x, r.position.y), Vector2(x - r.size.y * .6, r.end.y), Color(1, 1, 1, .28), 2.4)
					x += 11
static func _os_plein(ci: RID, r: Rect2, v: float, c: Color) -> void:
	var h := maxf(r.size.y, 8)
	var q := h * .42
	var y := r.get_center().y
	var a := r.position.x + q
	var b := r.end.x - q
	var iv := Color("#efe3c6")
	for e in [[2.4, Color("#14090c")], [0.0, iv]]:
		for x in [a, b]:
			for d in [-1, 1]:
				disque(ci, Vector2(x, y + d * h * .30), q + e[0], e[1])
		rect(ci, Rect2(a, y - h * .32 - e[0], b - a, h * .64 + e[0] * 2), e[1])
	var i := Rect2(a + q * .3, y - h * .19, b - a - q * .6, h * .38)
	rect(ci, i, Color("#0d0709"))
	if v > .01:
		remplir(ci, _forme2(Rect2(i.position, Vector2(i.size.x * v, i.size.y))), c.lightened(.25), "", c.darkened(.2))
		rect(ci, Rect2(i.position, Vector2(i.size.x * v, maxf(1, i.size.y * .22))), Color(1, 1, 1, .45))

# ------------------------------------------------------------------ jauges vitales. d : vie faim soif chaleur endurance (0..1), souffle (ou -1), pv, t, niv, xp, discret
static func vitales(ci: RID, z: Vector2, d: Dictionary) -> void:
	match s.id:
		"fossile":
			boite(ci, Rect2(6, 24, z.x - 12, z.y - 30), "hud")
			texte(ci, Vector2(28, 62), "Vie", 21, col("hud"), 0, true)
			texte(ci, Vector2(z.x - 28, 63), str(d.pv), 27, col("vie").lerp(Color("#ff5a3a"), bas(d, "vie")), 2, true)
			_os_plein(ci, Rect2(24, 74, z.x - 48, 36), d.vie, col("vie").lerp(Color("#ff4a2a"), bas(d, "vie")))
			var x := 66.0
			for k in ["faim", "soif", "chaleur", "endurance"]:
				var c := Vector2(x, 146)
				var cc := col(k).lerp(Color("#ff5a3a"), bas(d, k))
				var iv := Color("#efe3c6")
				var fo := Color("#0d0709")
				match k:
					"faim": # machoire aux dents pointues
						var m := PackedVector2Array([c + Vector2(-34, -14), c + Vector2(-20, -16), c + Vector2(-16, 3), c + Vector2(30, 1), c + Vector2(34, 8), c + Vector2(24, 17), c + Vector2(-24, 17), c + Vector2(-34, 6)])
						tracer(ci, m, fo, 5.0)
						remplir(ci, m, Color("#5c4a42"))
						for e in Geometry2D.intersect_polygons(m, _forme2(Rect2(c.x - 36, c.y - 20, 72 * d[k], 42))):
							remplir(ci, e, cc.lightened(.15), "", cc.darkened(.12))
						for j in 5:
							var t := c + Vector2(-9 + j * 8.5, 3)
							remplir(ci, PackedVector2Array([t, t + Vector2(7, 0), t + Vector2(3.5, -9)]), iv)
					"soif":
						var g := goutte(c + Vector2(0, 5), 15)
						tracer(ci, g, iv, 6.0)
						remplir(ci, g, fo)
						for e in Geometry2D.intersect_polygons(g, _forme2(Rect2(c.x - 20, c.y + 20 - 43 * d[k], 40, 43 * d[k]))):
							remplir(ci, e, cc)
					"chaleur": # ammonite
						for w in [[11.0, iv, 1.0], [6.5, fo, 1.0], [5.5, cc, d[k]]]:
							var p := PackedVector2Array()
							var n := int(44 * w[2])
							for j in n + 1:
								var a := j / 44.0 * TAU * 1.9
								p.append(c + Vector2.from_angle(-a - .4) * (19 - j / 44.0 * 15.5))
							tracer(ci, p, w[1], w[0] * (1.0 if n > 0 else 0.0), false)
					"endurance": # trois griffes
						for j in 3:
							var o := c + Vector2(-15 + j * 15, 0)
							var p := PackedVector2Array([o + Vector2(-5, 17), o + Vector2(-5, -2), o + Vector2(5, -20), o + Vector2(6, 0), o + Vector2(4, 17)])
							tracer(ci, p, fo, 4.0)
							remplir(ci, p, Color("#5c4a42"))
							var u := clampf(d[k] * 3 - j, 0, 1)
							for e in Geometry2D.intersect_polygons(p, _forme2(Rect2(o.x - 9, o.y + 18 - 39 * u, 20, 39 * u))):
								remplir(ci, e, iv.lerp(Color("#ff5a3a"), bas(d, k)))
				texte(ci, Vector2(x, 192), "%s %s" % [["Faim", "Soif", "Temp.", "Élan"][["faim", "soif", "chaleur", "endurance"].find(k)], nombre(d, k)], 15, col("hud"), 1)
				x += 70
			bulles(ci, Vector2(20, 12), z.x - 40, d.souffle)
		"cyanotype": # feuilles d'herbier
			boite(ci, Rect2(4, 22, z.x - 8, z.y - 26), "hud")
			var bl := Color("#f4f9fb")
			for j in 5:
				var k: String = VITALES[j]
				var c := Vector2(54 + j * 86, 78)
				var f := _feuille(k, c)
				var cc := bl.lerp(Color("#ff8a90"), bas(d, k))
				ligne(ci, c + Vector2(0, 28), c + Vector2(2, 44), bl, 2.0)
				remplir(ci, f, Color("#0c2f5e", .7))
				var a := INF
				var b := -INF
				for v in f:
					a = minf(a, v.y)
					b = maxf(b, v.y)
				if d[k] > .02:
					for e in Geometry2D.intersect_polygons(f, _forme2(Rect2(c.x - 40, b - (b - a) * d[k], 80, (b - a) * d[k] + 2))):
						remplir(ci, e, cc)
				tracer(ci, f, cc, 1.8)
				ligne(ci, c + Vector2(0, 28), c + Vector2(0, -20), Color("#17498a", .8), 1.4)
				for m in 3:
					for q in [-1, 1]:
						ligne(ci, c + Vector2(0, 18 - m * 12), c + Vector2(q * (15 - m * 2), 6 - m * 12), Color("#17498a", .6), 1.1)
				texte(ci, Vector2(c.x, 141), nombre(d, k), 19, cc, 1, true)
				texte(ci, Vector2(c.x, 158), NOMS[k] if k != "endurance" else "Élan", 13.5, Color(bl, .85), 1)
			bulles(ci, Vector2(20, 10), 300, d.souffle)
		"cernes": # besoins concentriques, niveau au coeur
			var c := Vector2(158, z.y - 158)
			_rondin(ci, c, 152)
			var l := ["vie", "faim", "soif", "chaleur", "endurance"]
			var a0 := -PI / 2
			var tour := PI * 1.5
			for j in 5:
				var k: String = l[j]
				var q := 132.0 - j * 19
				arc(ci, c, q, 16, a0, a0 + tour, Color("#2b180c"))
				var cc := col(k).lerp(Color.WHITE, bas(d, k) * .5)
				if d[k] > .01:
					arc(ci, c, q, 11, a0, a0 + tour * d[k], cc)
					arc(ci, c, q + 2.5, 2, a0 + .03, a0 + tour * d[k], Color(1, 1, 1, .3))
					var b := c + Vector2.from_angle(a0 + tour * d[k]) * q
					disque(ci, b, 9.5, Color("#2b180c"))
					disque(ci, b, 8, Color("#fff0b8"))
					icone(ci, pic(k), Rect2(b - Vector2(5.5, 5.5), Vector2(11, 11)), cc.darkened(.25))
				texte(ci, c + Vector2(-9, -q + 5.5), "%s %s" % [NOMS[k] if k != "endurance" else "Élan", nombre(d, k)], 14, col("encre"), 2)
			disque(ci, c, 45, Color("#2b180c"))
			arc(ci, c, 40, 7, a0, a0 + TAU, Color("#5b3214"))
			arc(ci, c, 40, 7, a0, a0 + TAU * d.xp, Color("#a9c654"))
			disque(ci, c, 34, Color("#f6d59b"))
			texte(ci, c + Vector2(0, -12), "Niveau", 12, col("encre"), 1)
			texte(ci, c + Vector2(0, 22), str(d.niv), 38, col("encre"), 1, true)
			bulles(ci, c + Vector2(-140, -176), 280, d.souffle)
		"balise": # cadrans a aiguille
			boitier(ci, Rect2(2, 22, z.x - 4, z.y - 24))
			var x := 60.0
			for j in 5:
				var k: String = VITALES[j]
				var q := 45.0 if j == 0 else 37.0
				var c := Vector2(x, 90)
				disque(ci, c + Vector2(0, 3), q + 4, Color("#7a2a05"))
				disque(ci, c, q + 3, Color("#17181a"))
				disque(ci, c, q, Color("#f0eee2"))
				var a0 := PI * .8
				var t := PI * 1.4
				arc(ci, c, q - 6, 7, a0, a0 + t * .28, Color("#e0341b"))
				if k == "chaleur":
					arc(ci, c, q - 6, 7, a0, a0 + t * .28, Color("#2f7fd6"))
					arc(ci, c, q - 6, 7, a0 + t * .75, a0 + t, Color("#e0341b"))
				for m in 11:
					var u := Vector2.from_angle(a0 + t * m / 10.0)
					ligne(ci, c + u * (q - 10), c + u * (q - 3), Color("#14150f"), 2.0 if m % 5 == 0 else 1.1)
				icone(ci, pic(k), Rect2(c + Vector2(-9, q * .28), Vector2(18, 18)), Color("#4b5040"))
				var u := Vector2.from_angle(a0 + t * d[k] + sin(d.t * 23) * .02 * (1 if bas(d, k) > 0 else 0))
				ligne(ci, c - u * 7, c + u * (q - 9), Color("#c9240c"), 3.0)
				disque(ci, c, 5, Color("#14150f"))
				if bas(d, k) > .5:
					tracer(ci, rond(c, q + 1), Color("#ff3b1f"), 3.0)
				f_titre(ci, Vector2(x, 156), "%s %s" % [["Vie", "Faim", "Soif", "Temp.", "Élan"][j], nombre(d, k)], 16, Color("#2a0f03"), 1)
				x += (88.0 if j == 0 else 80.0)
			f_titre(ci, Vector2(26, 188), "Niveau %d" % d.niv, 15, Color("#2a0f03"))
			for j in 16:
				disque(ci, Vector2(118 + j * 15, 183), 5.5, Color("#3a1302"))
				disque(ci, Vector2(118 + j * 15, 183), 4, Color("#ffd23f") if (j + .5) / 16.0 <= d.xp else Color("#7a2a05"))
			f_titre(ci, Vector2(118 + 16 * 15, 188), str(d.niv + 1), 15, Color("#2a0f03"))
			bulles(ci, Vector2(20, 9), 300, d.souffle)
		"rupestre": # la main au pochoir
			var o := Vector2(84, z.y - 84)
			for j in 26:
				disque(ci, o + Vector2.from_angle(j * 2.4) * (58 + 26 * _h(j)), 9 + 9 * _h(j + 40), Color("#8f2f16", .9 if d.vie > .28 else .9 - .3 * bas(d, "vie")))
			disque(ci, o, 72, Color("#8f2f16"))
			for j in 90:
				var a := j * 2.39996
				disque(ci, o + Vector2.from_angle(a) * (68 + 34 * _h(j + 7)), .9 + 1.6 * _h(j + 90), Color("#8f2f16", .75))
			remplie(ci, ico("main"), Rect2(o - Vector2(64, 72), Vector2(128, 128)), d.vie * .92 + .04, Color("#fff6e0"), Color("#d8a487"))
			texte(ci, o + Vector2(2, 40), str(d.pv), 34, Color("#231a14"), 1, true, 0)
			for j in 4:
				var k: String = VITALES[j + 1]
				var y := 48.0 + j * 46
				boite(ci, Rect2(176, y - 24, 224 if j % 2 else 236, 44), "hud")
				icone(ci, pic(k), Rect2(188, y - 16, 28, 28), col(k))
				jauge(ci, Rect2(224, y - 8, 118, 13), d[k], col(k).lerp(Color("#ff5a2a"), bas(d, k)))
				texte(ci, Vector2(388 if j % 2 else 398, y + 6), nombre(d, k), 21, col("encre"), 2, true)
			bulles(ci, Vector2(180, 10), 220, d.souffle)
		"patchwork": # fanions tricotes, pendus a une tringle
			ligne(ci, Vector2(0, 18), Vector2(z.x - 10, 18), Color("#3b2110"), 9.0)
			ligne(ci, Vector2(0, 16.5), Vector2(z.x - 10, 16.5), Color("#a9713a"), 4.0)
			disque(ci, Vector2(z.x - 8, 18), 9, Color("#3b2110"))
			disque(ci, Vector2(z.x - 8, 18), 7, Color("#c2303a"))
			for j in 5:
				var k: String = VITALES[j]
				var x := 10.0 + j * 74
				var w := 64.0
				var c := col(k).lerp(Color.WHITE, bas(d, k) * .4)
				var h: float = 40 + 130 * d[k]
				rect(ci, Rect2(x + 3, 26, w, 86 + maxf(0, h - 40)), Color(0, 0, 0, .25))
				rect(ci, Rect2(x, 22, w, 86), c)
				var by := 108.0
				var hh := maxf(0, h - 40)
				rect(ci, Rect2(x, by, w, hh), c)
				var yy := 24.0
				while yy < by + hh - 3:
					for m in 8:
						var xx := x + 4 + m * 8
						ligne(ci, Vector2(xx - 3, yy), Vector2(xx, yy + 5), c.darkened(.16), 1.7)
						ligne(ci, Vector2(xx + 3, yy), Vector2(xx, yy + 5), c.darkened(.16), 1.7)
					yy += 7
				if hh > 36:
					rect(ci, Rect2(x, by + hh - 26, w, 4), Color("#f2eee4"))
					rect(ci, Rect2(x, by + hh - 16, w, 4), Color("#f2eee4"))
				for m in 5:
					disque(ci, Vector2(x + 7 + m * 12.5, 20), 4.5, c.darkened(.25))
				if d[k] < .97:
					var p := PackedVector2Array()
					var yf := by + hh
					for m in 34:
						p.append(Vector2(x + w - 6 + sin(m * .8) * 4.5, yf + m * minf(3.4, (246 - yf) / 34.0)))
					tracer(ci, p, c.darkened(.1), 2.6, false)
					disque(ci, p[-1], 4, c)
				disque(ci, Vector2(x + w * .5, 48), 21, c.darkened(.35))
				disque(ci, Vector2(x + w * .5, 48), 19, Color("#f2eee4"))
				icone(ci, pic(k), Rect2(x + w * .5 - 13, 35, 26, 26), c.darkened(.12))
				boite(ci, Rect2(x + 2, 70, w - 4, 36), "champ")
				texte(ci, Vector2(x + w * .5, 87), nombre(d, k), 18, col("encre"), 1)
				texte(ci, Vector2(x + w * .5, 100), NOMS[k] if k != "endurance" else "Élan", 11.5, col("encre"), 1)
			bulles(ci, Vector2(8, 268), 340, d.souffle)
		"lignes": # quatre lignes et leurs terminus
			remplir(ci, biseau(Rect2(0, 22, z.x, z.y - 22), 18), Color("#0b0d10", .97))
			var dest := ["Infirmerie", "Fringale", "Gosier sec", "Tout doux", "Bout de souffle"]
			for j in 5:
				var k: String = VITALES[j]
				var y := 42.0 + j * 39
				var c := col(k)
				remplir(ci, coupe(Rect2(14, y - 9, 30, 30), 5), c.lerp(Color.WHITE, bas(d, k) * .7))
				icone(ci, pic(k), Rect2(20, y - 3, 18, 18), Color("#0b0d10"))
				var l := texte(ci, Vector2(56, y + 3), NOMS[k], 14, Color.WHITE)
				var ds: String = dest[j]
				if k == "chaleur":
					ds = "Glaglagla" if d[k] < .35 else "Fournaise" if d[k] > .65 else ds
				texte(ci, Vector2(66 + l, y + 3), "vers " + ds, 12, Color("#aab2b9"))
				jauge(ci, Rect2(60, y + 8, z.x - 136, 10), d[k], c)
				texte(ci, Vector2(z.x - 14, y + 16), nombre(d, k), 24, Color.WHITE.lerp(Color("#ff5a5a"), bas(d, k)), 2, true)
			bulles(ci, Vector2(14, 10), 300, d.souffle)
		"vitrail": # rosaces
			var p := PackedVector2Array([Vector2(-4, 26), Vector2(20, 40), Vector2(130, 52), Vector2(190, 118), Vector2(330, 144), Vector2(z.x - 30, 170), Vector2(z.x, z.y + 4), Vector2(-4, z.y + 4)])
			remplir(ci, p, Color("#8e1a2a", .92))
			tracer(ci, p, NOIR, 5.0)
			for q in [[Vector2(20, 40), Vector2(0, 90)], [Vector2(130, 52), Vector2(110, 80)], [Vector2(190, 118), Vector2(180, 190)], [Vector2(330, 144), Vector2(320, 190)], [Vector2(0, 160), Vector2(60, 190)]]:
				ligne(ci, q[0], q[1], NOIR, 3.0)
			for j in 5:
				var k: String = VITALES[j]
				var q := 66.0 if j == 0 else 41.0
				var c := Vector2(80, 108) if j == 0 else Vector2(194 + (j - 1) * 76, 138)
				_rosace(ci, c, q, d[k], col(k), 20 if j == 0 else 14, bas(d, k))
				icone(ci, pic(k), Rect2(c - Vector2(q, q) * .42, Vector2(q, q) * .84), NOIR)
				icone(ci, pic(k), Rect2(c - Vector2(q, q) * .36, Vector2(q, q) * .72), col(k).lightened(.25))
				var w := 50.0 if j == 0 else 38.0
				_verre(ci, Rect2(c.x - w * .5, c.y + q - 14, w, 25 if j == 0 else 21), Color("#eaf1e4"))
				texte(ci, Vector2(c.x, c.y + q + (5 if j == 0 else 2)), nombre(d, k), 18 if j == 0 else 14.5, NOIR, 1)
			bulles(ci, Vector2(200, 82), 260, d.souffle)
		"sachets": # bocaux sur timbres
			for j in 5:
				var k: String = VITALES[j]
				var r := Rect2(4 + j * 92, 22, 86, z.y - 28)
				boite(ci, r, "hud")
				var f := Rect2(r.position + Vector2(9, 9), Vector2(r.size.x - 18, r.size.y - 38))
				rect(ci, f, [Color("#c5eba2"), Color("#ffe07a"), Color("#ffc2d8"), Color("#ffc9a8"), Color("#cfe4fb")][j])
				var o := Vector2(f.get_center().x, f.get_center().y + 2)
				var pot := rr(Rect2(o.x - 20, o.y - 24, 40, 52), 8)
				remplir(ci, _dec(pot, Vector2(3, 3)), Color(col("encre"), .5))
				remplir(ci, pot, Color.WHITE)
				if d[k] > .02:
					for e in Geometry2D.intersect_polygons(rr(Rect2(o.x - 17, o.y - 21, 34, 46), 6), _forme2(Rect2(o.x - 20, o.y + 25 - 44 * d[k], 40, 44 * d[k]))):
						remplir(ci, e, col(k).lerp(Color.WHITE, bas(d, k) * .6))
				tracer(ci, pot, col("encre"), 2.4)
				rect(ci, Rect2(o.x - 17, o.y - 31, 34, 9), col("encre"))
				icone(ci, pic(k), Rect2(o - Vector2(12, 8), Vector2(24, 24)), Color.WHITE, .5)
				ligne(ci, Vector2(o.x - 13, o.y - 14), Vector2(o.x - 13, o.y + 16), Color(1, 1, 1, .7), 2.4)
				texte(ci, Vector2(r.position.x + 12, r.end.y - 14), ["Vie", "Faim", "Soif", "Temp.", "Élan"][j], 14, col("encre"))
				texte(ci, Vector2(r.end.x - 11, r.end.y - 13), nombre(d, k), 21 if nombre(d, k).length() < 3 else 17, col("encre").lerp(Color("#e0201a"), bas(d, k)), 2, true)
			bulles(ci, Vector2(12, 10), 300, d.souffle)
static func f_titre(ci: RID, p: Vector2, t: String, z: float, c: Color, al := 0) -> void:
	texte(ci, p, t, z, c, al, true)
static func _feuille(k: String, c: Vector2) -> PackedVector2Array:
	var p := PackedVector2Array()
	match k:
		"vie":
			for j in 33:
				var a := TAU * j / 32.0
				p.append(c + Vector2(sin(a) * 27 * (1 - .28 * cos(a)) , cos(a) * 26 + 2 - (7 if absf(sin(a)) < .05 and cos(a) < 0 else 0)))
		"faim":
			for j in 7:
				p.append(c + Vector2(8 + 7 * (j % 2) - j * .6, 28 - j * 9))
				if j == 6:
					p.append(c + Vector2(0, -38))
					for m in 7:
						p.append(c + Vector2(-(8 + 7 * ((6 - m) % 2) - (6 - m) * .6), 28 - (6 - m) * 9))
		"soif":
			p.append(c + Vector2(0, 28))
			for j in 13:
				var a := -PI * .06 - PI * .88 * j / 12.0
				p.append(c + Vector2(0, 4) + Vector2.from_angle(a) * (34 if j != 6 else 20))
		"chaleur":
			for j in 25:
				var a := PI / 2 - TAU * j / 25.0
				p.append(c + Vector2(cos(a) * 24, sin(a) * 29) * (1.12 if j % 3 == 1 else .82))
		_:
			for j in 9:
				p.append(c + Vector2(sin(j / 8.0 * PI) * 15 + (3 if j % 2 else 0), 28 - j * 8))
				if j == 8:
					for m in range(1, 8):
						p.append(c + Vector2(-sin(m / 8.0 * PI) * 15 - (3 if m % 2 else 0), -36 + m * 8))
	return p
static func _rondin(ci: RID, c: Vector2, q: float, bois := Color("#eebd78")) -> void:
	remplir(ci, _dec(rond(c, q + 3, 40), Vector2(0, 6)), Color(0, 0, 0, .35))
	var e := PackedVector2Array()
	for j in 54:
		e.append(c + Vector2.from_angle(TAU * j / 54.0) * (q + 2 + 4 * _h(j + int(q))))
	remplir(ci, e, Color("#2c1a0f"))
	for j in 40:
		var u := Vector2.from_angle(TAU * j / 40.0 + .05)
		ligne(ci, c + u * (q - 4), c + u * (q + 2), Color("#6b452a"), 2.2)
	disque(ci, c, q - 6, Color("#4a2912"))
	disque(ci, c, q - 8.5, bois.lightened(.18))
	disque(ci, c, q * .72, bois)
	disque(ci, c, q * .40, bois.darkened(.10))
	var n := int(q / 13)
	for j in n:
		var r := q - 14 - j * 12.5
		if r > 5:
			tracer(ci, rond(c + Vector2(_h(j) - .5, _h(j + 5) - .5) * 2, r, 36), Color("#8d4f1e", .22), 1.2)
	for a0 in [.6 + q * .01, 3.4 + q * .01]:
		for j in 14:
			var a: float = a0 + j * .045 * 60 / maxf(q, 40)
			disque(ci, c + Vector2.from_angle(a) * (q + 1), 3.4 + 2 * _h(j), [Color("#4c6220"), Color("#7f9a35"), Color("#b3c65a")][j % 3])
static func boitier(ci: RID, r: Rect2) -> void: ## coque orange nue
	remplir(ci, _dec(rr(r, 16), Vector2(0, 5)), Color(0, 0, 0, .35))
	remplir(ci, rr(r, 16), Color("#3a1302"))
	remplir(ci, rr(r.grow(-2), 15), Color("#f0833a"), "", Color("#c9541c"))
	tracer(ci, rr(r.grow(-6), 12), Color("#ffb27a", .7), 1.8)
	for k in 4:
		var c := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)][k] as Vector2
		var sx := 1.0 if k in [0, 3] else -1.0
		var sy := 1.0 if k < 2 else -1.0
		var p := PackedVector2Array()
		for v in [Vector2(-3, 32), Vector2(-3, 8), Vector2(8, -3), Vector2(32, -3), Vector2(26, 7), Vector2(13, 7), Vector2(7, 13), Vector2(7, 26)]:
			p.append(c + v * Vector2(sx, sy))
		remplir(ci, p, Color("#1b1c1a"))
		tracer(ci, p, Color("#0c0d0b"), 1.4)
static func lcd(ci: RID, r: Rect2, c := Color("#b2be6e")) -> void:
	remplir(ci, rr(r.grow(5), 7), Color("#17181a"))
	remplir(ci, rr(r, 3), c)
	if c == Color("#b2be6e"):
		image(ci, tex("lcd"), r, Color.WHITE, true)
	rect(ci, Rect2(r.position, Vector2(r.size.x, 4)), Color(0, 0, 0, .22))
static func _rosace(ci: RID, c: Vector2, q: float, v: float, cc: Color, n: int, u := 0.0) -> void:
	disque(ci, c, q + 3, NOIR)
	for j in n:
		var a := -PI / 2 + TAU * (j + .06) / n
		var b := -PI / 2 + TAU * (j + .94) / n
		var on := (j + .5) / n <= v
		var k := cc.lightened(.1 + .12 * (j % 2)).lerp(Color.WHITE, u * .6) if on else Color("#3d4152").darkened(.12 * (j % 2))
		remplir(ci, _q(c + Vector2.from_angle(a) * q * .76, c + Vector2.from_angle(a) * q, c + Vector2.from_angle(b) * q, c + Vector2.from_angle(b) * q * .76), k)
	disque(ci, c, q * .72, Color("#3f86d2"))
	for j in 3:
		remplir(ci, PackedVector2Array([c, c + Vector2.from_angle(j * 2.1 + .3) * q * .71, c + Vector2.from_angle(j * 2.1 + .85) * q * .71, c + Vector2.from_angle(j * 2.1 + 1.35) * q * .71]), Color("#5b95de"))
		ligne(ci, c, c + Vector2.from_angle(j * 2.1 + .3) * q * .72, NOIR, 2.0)
		ligne(ci, c, c + Vector2.from_angle(j * 2.1 + 1.35) * q * .72, NOIR, 2.0)
static func _verre(ci: RID, r: Rect2, c: Color) -> void:
	var p := _q(r.position + Vector2(3, 0), Vector2(r.end.x, r.position.y + 1), r.end - Vector2(2, 0), Vector2(r.position.x, r.end.y - 1))
	remplir(ci, p, c.lightened(.12), "", c.darkened(.08))
	tracer(ci, p, NOIR, 3.2)

# ------------------------------------------------------------------ heure et lieu. d : h, t, jour, biome, temp, meteo, meteo_n, nuit, etat, niv, xp, or
static func _ajuste(t: String, z: float, w: float, titre := false) -> float:
	while largeur(t, z, titre) > w and z > 9:
		z -= .5
	return z
static func heure(ci: RID, z: Vector2, d: Dictionary) -> void:
	var h := col("hud")
	var l2: String = "%d °C, %s" % [d.temp, d.etat if d.etat != "" else d.meteo_n.to_lower()]
	var ct: Color = Color("#2f8fd6") if d.etat == "tu gèles" else Color("#e2451c") if d.etat != "" else h
	match s.id:
		"fossile": # etiquettes d'ivoire pendues a une ficelle
			var p := PackedVector2Array()
			for j in 17:
				p.append(Vector2(j * 20, 8 + sin(j / 16.0 * PI) * 12))
			tracer(ci, p, Color("#24161b"), 4.0, false)
			tracer(ci, p, Color("#d9c79a"), 2.0, false)
			for e in [[Rect2(2, 34, 124, 72), "Jour %d" % d.jour, d.h], [Rect2(138, 34, 188, 72), d.biome, l2]]:
				var r: Rect2 = e[0]
				var q := brut(r, 1.4, 20, int(r.position.x))
				ligne(ci, Vector2(r.get_center().x, 18), Vector2(r.get_center().x, 42), Color("#d9c79a"), 2.0)
				remplir(ci, _dec(q, Vector2(1, 4)), Color(0, 0, 0, .4))
				remplir(ci, q, Color("#fbf6e8"), "", Color("#d2c4a6"))
				tracer(ci, q, Color("#24161b"), 2.2)
				disque(ci, Vector2(r.get_center().x, 43), 4.5, Color("#24161b"))
				f_titre(ci, Vector2(r.position.x + 13, 72), e[1], _ajuste(e[1], 20, r.size.x - 24, true), Color("#24161b"))
				texte(ci, Vector2(r.position.x + 13, 93), e[2], _ajuste(e[2], 15, r.size.x - 24), Color("#4a3336") if d.etat == "" else ct.darkened(.2))
		"cyanotype": # le pissenlit perd ses graines avec le jour
			boite(ci, Rect2(4, 4, z.x - 8, z.y - 8), "hud")
			var o := Vector2(66, 62)
			var n := 20
			var f := fposmod((d.t - 6) / 24.0, 1.0)
			var p := PackedVector2Array()
			for j in 9:
				p.append(o + Vector2(j * -.6, j * 9.5))
			tracer(ci, p, h, 3.0, false)
			for j in n:
				var u := Vector2.from_angle(-PI / 2 + TAU * j / n)
				if j / float(n) >= f:
					ligne(ci, o + u * 7, o + u * 30, h, 1.3)
					for m in [-.35, 0, .35]:
						ligne(ci, o + u * 30, o + u * 30 + u.rotated(m) * 10, h, 1.1)
				else:
					disque(ci, o + u * 40, 1.5, Color(h, .5))
			disque(ci, o, 8, h)
			f_titre(ci, Vector2(126, 40), d.h, 27, h)
			texte(ci, Vector2(126, 61), "Jour %d, %s" % [d.jour, l2], _ajuste("Jour %d, %s" % [d.jour, l2], 15, 214), h if d.etat == "" else Color("#ffb3b8"))
			var f2 := police_fenetre()
			f2.draw_string(ci, Vector2(126, 88), d.biome, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(minf(22, 214.0 / maxf(1, f2.get_string_size(d.biome, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x) * 22)), h)
			f_titre(ci, Vector2(126, 114), "Niveau %d" % d.niv, 16, h)
			texte(ci, Vector2(z.x - 24, 114), "%d po" % d.or, 15, h, 2)
			jauge(ci, Rect2(126, 120, z.x - 152, 16), d.xp, h)
		"cernes":
			var o := Vector2(98, 98)
			_rondin(ci, o, 90)
			arc(ci, o, 72, 11, 0, TAU, Color("#2b180c"))
			arc(ci, o, 72, 7, PI, TAU, Color("#f2c12e"))
			arc(ci, o, 72, 7, 0, PI, Color("#3b5a9a"))
			var a: float = PI + TAU * fposmod((d.t - 6) / 24.0, 1.0)
			disque(ci, o + Vector2.from_angle(a) * 72, 13, Color("#2b180c"))
			disque(ci, o + Vector2.from_angle(a) * 72, 10.5, Color("#dfe6f5") if d.nuit else Color("#fbab2f"))
			f_titre(ci, o + Vector2(0, -12), "Jour %d" % d.jour, 25, h, 1)
			texte(ci, o + Vector2(0, 14), d.h, 21, h, 1)
			texte(ci, o + Vector2(0, 36), "%d °C" % d.temp, 16, ct.darkened(.2) if d.etat != "" else h, 1)
			texte(ci, Vector2(200, 62), d.biome, _ajuste(d.biome, 26, 226, true), Color("#fbf8ee"), 0, true, 10, Color("#241409"))
			texte(ci, Vector2(201, 86), d.etat if d.etat != "" else d.meteo_n, 17, Color("#fbf8ee"), 0, false, 7, Color("#241409"))
			icone(ci, "or", Rect2(200, 96, 18, 18), Color("#ffcf3f"), .7)
			texte(ci, Vector2(223, 111), str(d.or), 17, Color("#fbf8ee"), 0, false, 7, Color("#241409"))
		"balise":
			boitier(ci, Rect2(2, 2, z.x - 4, z.y - 6))
			lcd(ci, Rect2(18, 16, z.x - 36, z.y - 38))
			texte(ci, Vector2(28, 41), d.h, 23, h)
			texte(ci, Vector2(z.x - 28, 39), "Jour %d" % d.jour, 17, h, 2)
			texte(ci, Vector2(28, 63), d.biome, _ajuste(d.biome, 17, 158), h)
			texte(ci, Vector2(z.x - 28, 63), "%d °C" % d.temp if d.etat == "" else "%s !" % d.etat.capitalize(), 16, h if d.etat == "" else Color("#a82208"), 2)
			icone(ci, d.meteo, Rect2(z.x * .5 + 2, 25, 17, 17), h)
		"rupestre":
			boite(ci, Rect2(2, 2, z.x - 20, z.y - 8), "hud")
			var o := Vector2(66, 62)
			for j in 13:
				var a := PI + PI * j / 12.0
				disque(ci, o + Vector2.from_angle(a) * Vector2(42, 36), 2.0, Color("#231a14"))
			var f := fposmod((d.t - 6) / 12.0, 1.0)
			var q := o + Vector2.from_angle(PI + PI * f) * Vector2(42, 36)
			disque(ci, q, 17, Color("#f6ecd8"))
			icone(ci, "lune" if d.nuit else "soleil", Rect2(q - Vector2(14, 14), Vector2(28, 28)), Color("#9a3519") if not d.nuit else Color("#231a14"))
			main_levee(ci, PackedVector2Array([o + Vector2(-48, 4), o + Vector2(48, 4)]), Color("#231a14"), 3.0, 3, 1.2, 2, false)
			f_titre(ci, Vector2(124, 44), d.h, 27, Color("#9a3519"))
			texte(ci, Vector2(125, 66), "Jour %d, %d °C" % [d.jour, d.temp], 18, h if d.etat == "" else ct)
			texte(ci, Vector2(24, 94), d.biome + (" : " + d.etat if d.etat != "" else ""), _ajuste(d.biome + (" : " + d.etat if d.etat != "" else ""), 18, z.x - 66), h)
		"patchwork":
			var b := PackedVector2Array([Vector2(4, 6), Vector2(z.x - 4, 6), Vector2(z.x - 18, 40), Vector2(z.x - 4, 74), Vector2(4, 74), Vector2(18, 40)])
			remplir(ci, _dec(b, Vector2(0, 5)), Color(0, 0, 0, .35))
			remplir(ci, b, Color.WHITE, "denim")
			_points(ci, PackedVector2Array([Vector2(26, 13), Vector2(z.x - 26, 13)]), Color("#e2a62b"))
			_points(ci, PackedVector2Array([Vector2(26, 67), Vector2(z.x - 26, 67)]), Color("#e2a62b"))
			icone(ci, "lune" if d.nuit else "soleil", Rect2(38, 26, 30, 30), Color("#f3cf7f"))
			icone(ci, d.meteo, Rect2(z.x - 68, 26, 30, 30), Color("#f2eee4"))
			f_titre(ci, Vector2(z.x * .5, 37), d.biome, _ajuste(d.biome, 21, z.x - 160, true), Color("#f2eee4"), 1)
			texte(ci, Vector2(z.x * .5, 58), "Jour %d, %s, %s" % [d.jour, d.h, "%d °C" % d.temp if d.etat == "" else d.etat], 16, Color("#f2eee4") if d.etat == "" else Color("#ffb37a"), 1)
		"lignes": # la journee est une ligne avec ses arrets
			var p := PackedVector2Array([Vector2(0, 0), Vector2(z.x, 0), Vector2(z.x, z.y - 18), Vector2(z.x - 18, z.y - 2), Vector2(18, z.y - 2), Vector2(0, z.y - 18)])
			remplir(ci, p, Color.WHITE)
			var e := Color("#0b0d10")
			texte(ci, Vector2(26, 27), d.biome, _ajuste(d.biome, 17, 250), e)
			texte(ci, Vector2(z.x * .5 + 10, 27), "Jour %d, %s" % [d.jour, l2], _ajuste("Jour %d, %s" % [d.jour, l2], 14, 180), Color("#59616a") if d.etat == "" else ct.darkened(.15))
			f_titre(ci, Vector2(z.x - 24, 30), d.h, 24, e, 2)
			var x0 := 40.0
			var x1 := z.x - 40
			var f := fposmod((d.t - 5) / 24.0, 1.0)
			ligne(ci, Vector2(x0, 48), Vector2(x1, 48), Color("#aab2b9"), 4.0)
			ligne(ci, Vector2(x0, 48), Vector2(lerpf(x0, x1, f), 48), e, 6.0)
			for a in [[0.0, "Aube"], [7 / 24.0, "Midi"], [15 / 24.0, "Soir"], [17.5 / 24.0, "Nuit"], [1.0, "Aube"]]:
				var x := lerpf(x0, x1, a[0])
				disque(ci, Vector2(x, 48), 7.5, e if a[0] <= f else Color("#7d868f"))
				disque(ci, Vector2(x, 48), 4.5, Color.WHITE)
				texte(ci, Vector2(x, 71), a[1], 12.5, e, 1)
			var m := Rect2(lerpf(x0, x1, f) - 13, 39, 26, 18)
			remplir(ci, coupe(m.grow(2), 5), e)
			remplir(ci, coupe(m, 5), Color("#ffd500"))
			for k in 2:
				rect(ci, Rect2(m.position.x + 6 + k * 8, 44, 5, 7), e)
		"vitrail":
			var p := PackedVector2Array([Vector2(-4, -4), Vector2(226, -4), Vector2(176, 40), Vector2(190, 110), Vector2(120, 176), Vector2(36, 168), Vector2(-4, 190)])
			remplir(ci, p, Color("#1d4aa3", .94))
			tracer(ci, p, NOIR, 5.0)
			for q in [[Vector2(160, 0), Vector2(120, 60)], [Vector2(176, 40), Vector2(120, 70)], [Vector2(190, 110), Vector2(140, 100)], [Vector2(120, 176), Vector2(110, 120)], [Vector2(0, 40), Vector2(50, 60)], [Vector2(36, 168), Vector2(60, 130)]]:
				ligne(ci, q[0], q[1], NOIR, 3.0)
			var o := Vector2(94, 86) # vingt eclats pour la journee
			disque(ci, o, 73, NOIR)
			var f := fposmod((d.t - 6) / 24.0, 1.0)
			for j in 20:
				var a := -PI / 2 + TAU * (j + .07) / 20
				var b := -PI / 2 + TAU * (j + .93) / 20
				remplir(ci, _q(o + Vector2.from_angle(a) * 56, o + Vector2.from_angle(a) * 70, o + Vector2.from_angle(b) * 70, o + Vector2.from_angle(b) * 56), Color("#f3b83c") if (j + .5) / 20.0 <= f else Color("#3f6fb8"))
			disque(ci, o, 52, Color("#c97c14") if not d.nuit else Color("#1d2f6e"))
			arc(ci, o, 26, 50, 0, PI, Color("#7f1220"))
			icone(ci, "lune" if d.nuit else "soleil", Rect2(o + Vector2(-15, -47), Vector2(30, 30)), Color("#fbdd8c"))
			_verre(ci, Rect2(o.x - 48, o.y - 16, 96, 34), Color("#eaf1e4"))
			f_titre(ci, o + Vector2(0, 9), d.h, 22, NOIR, 1)
			tracer(ci, rond(o, 53), NOIR, 3.0)
			var zb := _ajuste(d.biome, 22, 210, true)
			_verre(ci, Rect2(196, 28, largeur(d.biome, zb, true) + 34, 40), Color("#eaf1e4"))
			f_titre(ci, Vector2(212, 56), d.biome, zb, NOIR)
			var t := "Jour %d, %s" % [d.jour, l2]
			var zt := _ajuste(t, 15, 200)
			_verre(ci, Rect2(194, 76, largeur(t, zt) + 34, 32), Color("#2c2f3c"))
			texte(ci, Vector2(210, 98), t, zt, h if d.etat == "" else Color("#ffb08a"))
		"sachets": # cocarde de comice
			var p := PackedVector2Array([Vector2(60, 16), Vector2(z.x - 22, 16), Vector2(z.x - 6, 32), Vector2(z.x - 6, 82), Vector2(z.x - 22, 98), Vector2(60, 98)])
			remplir(ci, _dec(p, Vector2(4, 5)), Color("#1b2a6b", .5))
			remplir(ci, p, Color.WHITE)
			tracer(ci, p, h, 2.6)
			rect(ci, Rect2(66, 22, z.x - 90, 42), Color("#ffc2d8"))
			rect(ci, Rect2(66, 64, z.x - 78, 27), h)
			var f := police_fenetre()
			var w := f.get_string_size(d.biome, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
			f.draw_string(ci, Vector2(124, 51), d.biome, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(24 * minf(1, (z.x - 150) / w)), h)
			texte(ci, Vector2(124, 83), "Jour %d, %s" % [d.jour, "%d °C" % d.temp if d.etat == "" else d.etat], 16, Color.WHITE if d.etat == "" else Color("#ffcb24"))
			texte(ci, Vector2(z.x - 26, 83), d.h, 17, Color("#ffcb24"), 2)
			var o := Vector2(62, 58)
			for e in [-1, 1]:
				remplir(ci, PackedVector2Array([o + Vector2(e * 6, 20), o + Vector2(e * 30, 24), o + Vector2(e * 34, 68), o + Vector2(e * 22, 58), o + Vector2(e * 12, 70)]), Color("#f7a3c3"))
				tracer(ci, PackedVector2Array([o + Vector2(e * 6, 20), o + Vector2(e * 30, 24), o + Vector2(e * 34, 68), o + Vector2(e * 22, 58), o + Vector2(e * 12, 70)]), h, 2.0)
			for j in 18:
				disque(ci, o + Vector2.from_angle(TAU * j / 18) * 42, 9.5, h)
			for j in 18:
				disque(ci, o + Vector2.from_angle(TAU * j / 18) * 42, 7.8, Color("#d92b22") if j / 18.0 < d.xp else Color.WHITE)
			disque(ci, o, 41, Color("#d92b22"))
			disque(ci, o, 33, h)
			disque(ci, o, 31, Color("#ffcb24"))
			f_titre(ci, o + Vector2(0, 13), str(d.niv), 40, h, 1)
			rect(ci, Rect2(118, 102, 150, 22), Color.WHITE)
			tracer(ci, _forme2(Rect2(118, 102, 150, 22)), h, 1.8)
			texte(ci, Vector2(128, 118), "%d pièces" % d.or, 14, h)
static func cube(ci: RID, o: Vector2, q: float, c: Color) -> void: ## petit voxel isometrique
	var a := o + Vector2(0, -q)
	var b := o + Vector2(q, -q * .5)
	var d := o + Vector2(q, q * .5)
	var e := o + Vector2(0, q)
	var f := o + Vector2(-q, q * .5)
	var g := o + Vector2(-q, -q * .5)
	tracer(ci, PackedVector2Array([a, b, d, e, f, g]), Color("#35190a"), 5.0)
	remplir(ci, _q(a, b, o, g), c.lightened(.35))
	remplir(ci, _q(g, o, e, f), c)
	remplir(ci, _q(b, d, e, o), c.darkened(.22))
static func _points(ci: RID, p: PackedVector2Array, c: Color, w := 2.0, l := 7.0, v := 5.0) -> void: ## couture : tirets le long d'une ligne brisee
	for j in p.size() - 1:
		var a := p[j]
		var b := p[j + 1]
		var t := a.distance_to(b)
		var u := (b - a) / maxf(t, .01)
		var x := 0.0
		while x < t:
			ligne(ci, a + u * x, a + u * minf(t, x + l), c, w)
			x += l + v

# ------------------------------------------------------------------ niveau, au-dessus de la barre rapide ou dans son coin. d : niv, xp, or, points, reste
static func niveau_taille() -> Vector2:
	return {"archipel": Vector2(508, 34), "fossile": Vector2(500, 56), "rupestre": Vector2(292, 92), "patchwork": Vector2(588, 30), "lignes": Vector2(330, 84), "vitrail": Vector2(330, 170)}.get(s.id, Vector2(588, 30))
static func niveau(ci: RID, z: Vector2, d: Dictionary) -> void:
	match s.id:
		"fossile": # gouttes d'ambre sur un fil
			boite(ci, Rect2(4, 2, z.x - 8, z.y - 4), "hud")
			f_titre(ci, Vector2(26, 38), str(d.niv), 26, col("accent"))
			f_titre(ci, Vector2(z.x - 26, 38), str(d.niv + 1), 22, col("doux"), 2)
			ligne(ci, Vector2(56, 24), Vector2(z.x - 62, 24), Color("#d9c79a"), 1.6)
			for j in 18:
				var c := Vector2(70 + j * (z.x - 146) / 17.0, 34)
				var g := goutte(c, 7)
				var u := clampf(d.xp * 18 - j, 0, 1)
				remplir(ci, g, Color("#0d0709"))
				if u > .1:
					remplir(ci, g, Color("#ffdc6b"), "", Color("#d9780f"))
					tracer(ci, g, Color("#6b2f05") if u > .1 else Color("#8d6a68"), 1.3)
		"rupestre":
			boite(ci, Rect2(4, 2, z.x - 8, z.y - 6), "hud")
			f_titre(ci, Vector2(40, 60), str(d.niv), 42, Color("#9a3519"), 1)
			f_titre(ci, Vector2(74, 34), "Niveau", 18, col("encre"))
			for j in 10:
				var x := 82 + j * 19.0
				var y := 46.0 + (3 if j % 2 else -3)
				var c := Color("#9a3519") if (j + .5) / 10.0 <= d.xp else Color("#231a14", .35)
				for u in [Vector2(-9, 0), Vector2(-6, -7), Vector2(-6, 7)]:
					ligne(ci, Vector2(x + 6, y), Vector2(x + 6, y) + u, c, 3.0)
			texte(ci, Vector2(74, 74), "%d pièces" % d.or, 16, col("encre"))
			texte(ci, Vector2(z.x - 24, 74), "%d XP" % d.reste, 15, col("doux"), 2)
		"patchwork": # fermeture eclair
			rect(ci, Rect2(0, 0, z.x, z.y), Color("#1b2947"))
			_points(ci, PackedVector2Array([Vector2(4, 3), Vector2(z.x - 4, 3)]), Color("#e2a62b"), 1.6)
			boite(ci, Rect2(6, 3, 92, 24), "champ")
			texte(ci, Vector2(52, 21), "Niv. %d" % d.niv, 15, col("accent"), 1)
			var x0 := 106.0
			var x1 := z.x - 100
			var f := lerpf(x0, x1 - 26, d.xp)
			var x := x0
			while x < x1:
				var on := x < f
				ligne(ci, Vector2(x, 15 + (-3 if int(x) % 12 < 6 else 3) - 5), Vector2(x, 15 + (-3 if int(x) % 12 < 6 else 3) + 5), Color("#e8c25a") if on else Color("#4a4030"), 3.0)
				x += 6
			remplir(ci, rr(Rect2(f, 5, 24, 20), 4), Color("#c9d1dc"))
			rect(ci, Rect2(f + 6, 11, 12, 8), Color("#1b2947"))
			icone(ci, "or", Rect2(z.x - 90, 7, 16, 16), Color("#f3cf7f"))
			texte(ci, Vector2(z.x - 8, 21), str(d.or), 16, Color("#f2eee4"), 2)
		"lignes":
			remplir(ci, _q(Vector2(18, 0), Vector2(z.x, 0), Vector2(z.x, z.y), Vector2(0, z.y)), Color("#0b0d10", .97))
			remplir(ci, coupe(Rect2(28, 12, 34, 34), 6), Color("#ffd500"))
			f_titre(ci, Vector2(45, 38), str(d.niv), 23, Color("#0b0d10"), 1)
			jauge(ci, Rect2(76, 23, z.x - 148, 12), d.xp, Color("#ffd500"))
			tracer(ci, coupe(Rect2(z.x - 54, 13, 34, 32), 6), Color.WHITE, 2.4)
			f_titre(ci, Vector2(z.x - 37, 37), str(d.niv + 1), 20, Color.WHITE, 1)
			texte(ci, Vector2(28, 69), "%d pièces" % d.or, 14, Color.WHITE)
			texte(ci, Vector2(z.x - 20, 69), "encore %d XP" % d.reste, 14, Color.WHITE, 2)
		"vitrail":
			var p := PackedVector2Array([Vector2(z.x + 4, -4), Vector2(130, -4), Vector2(176, 40), Vector2(160, 112), Vector2(236, 168), Vector2(z.x + 4, 180)])
			remplir(ci, p, Color("#1d4aa3", .94))
			tracer(ci, p, NOIR, 5.0)
			for q in [[Vector2(176, 40), Vector2(240, 60)], [Vector2(160, 112), Vector2(220, 100)], [Vector2(236, 168), Vector2(250, 130)]]:
				ligne(ci, q[0], q[1], NOIR, 3.0)
			var o := Vector2(z.x - 82, 84)
			_rosace(ci, o, 66, d.xp, Color("#f3b83c"), 24)
			disque(ci, o, 47, Color("#3f86d2"))
			tracer(ci, rond(o, 48), NOIR, 3.0)
			texte(ci, o + Vector2(0, 17), str(d.niv), 50, Color("#f4ecd6"), 1, true, 8, NOIR)
			_verre(ci, Rect2(20, 26, 128, 34), Color("#2c2f3c"))
			f_titre(ci, Vector2(84, 50), "Niveau %d" % d.niv, 18, Color("#f4ecd6"), 1)
			var t := "%d pièces" % d.or
			_verre(ci, Rect2(14, 68, 128, 30), Color("#eaf1e4"))
			texte(ci, Vector2(78, 89), t, 15, NOIR, 1)
		_:
			var w := Color.WHITE
			var ct := Color(0, 0, 0, .8)
			var y := z.y - 11
			var a := texte(ci, Vector2(2, y + 8), "Niv. %d" % d.niv, 18, w, 0, false, 7, ct)
			var o := texte(ci, Vector2(z.x - 2, y + 8), str(d.or), 18, w, 2, false, 7, ct)
			icone(ci, "or", Rect2(z.x - o - 25, y - 8, 18, 18), Color("#ffd257"), .7)
			var r := Rect2(a + 14, y - 3, z.x - a - o - 56, 8)
			if s.id == "balise":
				remplir(ci, rr(r.grow(5), 4), Color("#17181a"))
				rect(ci, r.grow(2), Color("#b2be6e"))
			jauge(ci, r, d.xp, col("accent"))

# ------------------------------------------------------------------ barre rapide
static func place(j: int) -> Rect2: ## position de la case j dans son cadre
	match s.hot[4]:
		"v":
			return Rect2(3, j * 66, 60, 60)
		"arc":
			var a := deg_to_rad(202 + 15.4 * j) - deg_to_rad(34)
			var c := Vector2(270, 246)
			return Rect2(c + Vector2.from_angle(a) * 210 - Vector2(26, 26), Vector2(52, 52))
	return Rect2(j * 66, 0, 60, 60)
static func barre_taille() -> Vector2:
	if s.id == "archipel":
		return Vector2(508, 70)
	return {"arc": Vector2(400, 372), "v": Vector2(66, 588)}.get(s.hot[4], Vector2(588, 60))
static func barre_fond(ci: RID, z: Vector2, sel: int) -> void:
	match s.id:
		"fossile":
			boite(ci, Rect2(-16, -12, z.x + 32, z.y + 24), "hud")
			ligne(ci, Vector2(-4, -2), Vector2(z.x + 4, -2), Color("#d9c79a", .8), 1.8)
		"balise": # ceinture a outils
			rect(ci, Rect2(-12, 12, z.x + 40, z.y), Color("#1d2018"))
			rect(ci, Rect2(-12, 12, z.x + 40, 4), Color("#4b5040"))
			_points(ci, PackedVector2Array([Vector2(-8, 20), Vector2(z.x + 14, 20)]), Color("#8b8a7c"), 1.4)
			for j in 9:
				remplir(ci, rr(Rect2(place(j).position - Vector2(3, 3), Vector2(66, 66)), 6), Color("#0c0d0b") if j != sel else Color("#3a1302"))
				remplir(ci, rr(Rect2(place(j).position - Vector2(1, 1), Vector2(62, 62)), 5), Color("#b2be6e") if j != sel else Color("#e2692a"))
		"patchwork":
			rect(ci, Rect2(-14, 22, z.x + 28, z.y - 14), Color(0, 0, 0, .3))
			image(ci, tex("denim"), Rect2(-14, 18, z.x + 28, z.y - 14), Color.WHITE, true)
			_points(ci, PackedVector2Array([Vector2(-10, 23), Vector2(z.x + 10, 23)]), Color("#e2a62b"), 1.8)
		"lignes": # la rame
			var e := Color("#0b0d10")
			for c in [-1, 1]:
				var x := -4.0 if c < 0 else z.x + 4
				var p := PackedVector2Array([Vector2(x, -4), Vector2(x + c * 20, -4), Vector2(x + c * 34, 34), Vector2(x + c * 36, z.y + 2), Vector2(x, z.y + 2)])
				remplir(ci, p, Color.WHITE)
				tracer(ci, p, e, 3.0)
				remplir(ci, _q(Vector2(x + c * 5, 6), Vector2(x + c * 17, 6), Vector2(x + c * 25, 30), Vector2(x + c * 5, 30)), e)
				rect(ci, Rect2(x + (c - 1) * .5 * 12 + c * 18, 42, 12, 6), Color("#ffd500") if c > 0 else Color("#e0001f"))
			rect(ci, Rect2(-6, -4, z.x + 12, z.y + 6), e)
			ligne(ci, Vector2(-40, z.y + 9), Vector2(z.x + 40, z.y + 9), e, 3.0)
			for j in 12:
				disque(ci, Vector2(-16 + j * (z.x + 32) / 11.0, z.y + 5), 5, e)
		"cernes":
			pass
static func apres_case(ci: RID, r: Rect2, j: int, sel: bool) -> void: ## petit plus sous chaque case de la barre rapide
	if s.id == "vitrail" and sel:
		remplir(ci, PackedVector2Array([Vector2(r.get_center().x - 6, r.position.y - 13), Vector2(r.get_center().x + 6, r.position.y - 13), Vector2(r.get_center().x, r.position.y - 6)]), Color("#fbdd8c"))
	if s.id == "cernes" and j == 0:
		pass

# ------------------------------------------------------------------ cadran de boussole : renvoie [couleur des graduations, couleur des lettres]
static func cadran(ci: RID, c: Vector2, q: float) -> void:
	match s.id:
		"cernes":
			_rondin(ci, c, q)
			disque(ci, c, q - 24, Color("#180d06"))
			disque(ci, c, q - 27, Color("#3a2210"))
		"balise":
			remplir(ci, _dec(rond(c, q + 2), Vector2(0, 6)), Color(0, 0, 0, .35))
			for j in 4:
				var u := Vector2.from_angle(PI / 4 + j * PI / 2)
				ligne(ci, c + u * (q - 4), c + u * (q + 4), Color("#1b1c1a"), 22.0)
			disque(ci, c, q, Color("#3a1302"))
			disque(ci, c, q - 2.5, Color("#e2692a"))
			tracer(ci, rond(c, q - 6), Color("#ffb27a", .7), 2.0)
			disque(ci, c, q - 14, Color("#17181a"))
			disque(ci, c, q - 19, Color("#b2be6e"))
			for k in [.33, .66]:
				tracer(ci, rond(c, (q - 19) * k), Color("#1c2a12", .5), 1.4)
			ligne(ci, c - Vector2(q - 20, 0), c + Vector2(q - 20, 0), Color("#1c2a12", .35), 1.2)
			ligne(ci, c - Vector2(0, q - 20), c + Vector2(0, q - 20), Color("#1c2a12", .35), 1.2)
static func bande(ci: RID, z: Vector2) -> void: ## fond de la boussole en bande
	match s.id:
		"archipel":
			pass
		"lignes":
			rect(ci, Rect2(10, 4, z.x - 20, 34), Color("#0b0d10", .92))
		_:
			boite(ci, Rect2(4, 2, z.x - 8, 42), "hud")

# ------------------------------------------------------------------ alerte : « T'a vu ! ». d : nom, m, a (angle relatif), t
static func alerte_taille() -> Vector2:
	return {"fossile": Vector2(350, 118), "cyanotype": Vector2(360, 110), "cernes": Vector2(300, 80), "balise": Vector2(190, 80), "rupestre": Vector2(430, 110), "patchwork": Vector2(320, 130), "lignes": Vector2(330, 116), "vitrail": Vector2(230, 200), "sachets": Vector2(330, 164)}.get(s.id, Vector2(260, 100))
static func fleche(ci: RID, o: Vector2, a: float, q: float, c: Color, bord := Color(0, 0, 0, 0)) -> void:
	var p := PackedVector2Array()
	for v in [Vector2(0, -1), Vector2(.8, 0), Vector2(.32, 0), Vector2(.32, .9), Vector2(-.32, .9), Vector2(-.32, 0), Vector2(-.8, 0)]:
		p.append(o + v.rotated(a) * q)
	if bord.a > 0:
		tracer(ci, p, bord, 5.0)
	remplir(ci, p, c)
static func alerte(ci: RID, z: Vector2, d: Dictionary) -> void:
	var l := "%s à %d m" % [d.nom, d.m]
	var x := z.x * .5
	var pu := .5 + .5 * sin(d.t * 8)
	match s.id:
		"fossile":
			boite(ci, Rect2(24, 6, z.x - 30, z.y - 12), "hud")
			f_titre(ci, Vector2(54, 58), "T'a vu !", 38, Color("#ffb59a"))
			texte(ci, Vector2(55, 86), l, 18, col("hud"))
			for j in 4:
				var o := Vector2(z.x - 104 + j * 25, 14)
				var p := PackedVector2Array([o + Vector2(16, -8), o + Vector2(12, 34), o + Vector2(-10, 92), o + Vector2(0, 38)])
				remplir(ci, p, Color("#ff8a5c"), "", Color("#c22a18"))
				tracer(ci, p, Color("#24161b"), 1.6)
			fleche(ci, Vector2(20, 60), d.a, 15 + 2 * pu, Color("#ff5a3a"), Color("#24161b"))
		"cyanotype":
			var o := Vector2(60, 54)
			remplir(ci, brut(Rect2(8, 4, 104, 100), 6, 12, 5), Color.WHITE, "aquarelle")
			icone(ci, "patte", Rect2(o - Vector2(42, 42), Vector2(84, 84)), Color("#f4f9fb"))
			remplir(ci, brut(Rect2(104, 18, z.x - 112, 72), 3, 12, 8), Color("#ac1f30"))
			f_titre(ci, Vector2(124, 54), "T'a vu !", 30, Color.WHITE)
			texte(ci, Vector2(125, 77), l, 16, Color.WHITE)
			fleche(ci, Vector2(z.x - 32, 52), d.a, 15, Color.WHITE)
		"cernes":
			texte(ci, Vector2(x, 36), "T'a vu !", 38, Color("#ffd45e").lerp(Color("#ff7a4a"), pu), 1, true, 12, Color("#241409"))
			texte(ci, Vector2(x, 62), l, 19, Color("#fbf8ee"), 1, false, 8, Color("#241409"))
		"balise":
			boitier(ci, Rect2(2, 2, z.x - 4, z.y - 6))
			lcd(ci, Rect2(16, 14, z.x - 32, z.y - 32), Color("#ff6a45").lerp(Color("#ff9a70"), pu))
			texte(ci, Vector2(25, 36), "T'a vu ! %d m" % d.m, 18, Color("#2a0500"))
			texte(ci, Vector2(25, 54), d.nom, _ajuste(d.nom, 14, z.x - 76), Color("#2a0500"))
			fleche(ci, Vector2(z.x - 32, 40), d.a, 11, Color("#2a0500"))
		"rupestre":
			boite(ci, Rect2(4, 4, z.x - 8, z.y - 8), "hud")
			icone(ci, "crane", Rect2(26, 22, 66, 66), Color("#9a3519"))
			f_titre(ci, Vector2(112, 54), "T'a vu !", 34, Color("#9a3519"))
			texte(ci, Vector2(113, 82), l, 20, col("encre"))
			fleche(ci, Vector2(z.x - 46, 54), d.a, 22 + 3 * pu, Color("#9a3519"))
		"patchwork":
			boite(ci, Rect2(92, 26, z.x - 96, 84), "hud")
			f_titre(ci, Vector2(136, 62), "T'a vu !", 24, Color("#a9222c"))
			texte(ci, Vector2(137, 80), "%d m" % d.m, 17, col("encre"))
			texte(ci, Vector2(137, 97), d.nom, _ajuste(d.nom, 14, 126), col("encre"))
			var p := PackedVector2Array([Vector2(16, 14), Vector2(66, 4), Vector2(116, 14), Vector2(114, 70), Vector2(66, 122), Vector2(18, 70)])
			remplir(ci, _dec(p, Vector2(0, 5)), Color(0, 0, 0, .35))
			remplir(ci, p, Color("#c2303a"))
			_points(ci, PackedVector2Array([Vector2(22, 20), Vector2(66, 11), Vector2(110, 20), Vector2(108, 67), Vector2(66, 112), Vector2(24, 67), Vector2(22, 20)]), Color("#f3cf7f"), 2.0)
			icone(ci, "crane", Rect2(38, 28, 56, 56), Color("#f2eee4"))
			fleche(ci, Vector2(z.x - 32, 66), d.a, 14, Color("#a9222c"))
		"lignes":
			rect(ci, Rect2(0, 6, z.x, 30), Color("#0b0d10"))
			remplir(ci, coupe(Rect2(12, 11, 20, 20), 4), Color("#ffd500"))
			icone(ci, "crane", Rect2(14, 13, 16, 16), Color("#0b0d10"))
			texte(ci, Vector2(42, 27), "Perturbation : %s" % d.nom, _ajuste("Perturbation : %s" % d.nom, 15, z.x - 56), Color.WHITE)
			rect(ci, Rect2(0, 36, z.x, 70), Color("#e0001f").lerp(Color("#ff2a3f"), pu))
			f_titre(ci, Vector2(16, 72), "T'a vu ! %d m" % d.m, 30, Color.WHITE)
			texte(ci, Vector2(17, 94), "Cause : voyageur appétissant", 14, Color.WHITE)
			fleche(ci, Vector2(z.x - 34, 70), d.a, 18, Color.WHITE)
		"vitrail":
			var o := Vector2(x, 78)
			for j in 16:
				var u := Vector2.from_angle(TAU * j / 16)
				var v := u.orthogonal()
				var p := PackedVector2Array([o + u * 58 + v * 12, o + u * (76 + 6 * pu), o + u * 58 - v * 12])
				remplir(ci, p, Color("#c4242f") if j % 2 else Color("#d9483f"))
				tracer(ci, p, NOIR, 2.6)
			disque(ci, o, 60, NOIR)
			disque(ci, o, 57, Color("#7c1a34"))
			for j in 8:
				ligne(ci, o + Vector2.from_angle(j * PI / 4) * 24, o + Vector2.from_angle(j * PI / 4) * 58, NOIR, 2.4)
			var e := PackedVector2Array()
			for j in 13:
				e.append(o + Vector2(-46 + 92 * j / 12.0, -26 * sin(j / 12.0 * PI)))
			for j in range(11, 0, -1):
				e.append(o + Vector2(-46 + 92 * j / 12.0, 26 * sin(j / 12.0 * PI)))
			remplir(ci, e, Color("#f3b83c"))
			tracer(ci, e, NOIR, 3.4)
			remplir(ci, PackedVector2Array([o + Vector2(0, -24), o + Vector2(7, 0), o + Vector2(0, 24), o + Vector2(-7, 0)]), NOIR)
			var t := "T'a vu ! %d m" % d.m
			var w := largeur(t, 23, true) + 36
			_verre(ci, Rect2(x - w * .5, 134, w, 38), Color("#eaf1e4"))
			f_titre(ci, Vector2(x, 161), t, 23, Color("#9a1424"), 1)
			fleche(ci, Vector2(x, 188), d.a, 12, Color("#d9303a"), NOIR)
		"sachets":
			var r := Rect2(8, 8, z.x - 18, z.y - 22)
			rect(ci, Rect2(r.position + Vector2(5, 6), r.size), col("encre"))
			rect(ci, r, Color.WHITE)
			tracer(ci, _forme2(r), col("encre"), 2.4)
			rect(ci, Rect2(16, 16, z.x - 34, 32), col("encre"))
			f_titre(ci, Vector2(x - 2, 39), "Avis de danger", 21, Color.WHITE, 1)
			rayons(ci, Rect2(16, 48, z.x - 34, 86), Color("#ffcb24"), Color("#ed711a"), 14, Vector2(.5, .6), d.t * .3)
			texte(ci, Vector2(x - 2, 90), "T'a vu !", 40, Color("#d92b22"), 1, true, 12, Color.WHITE)
			rect(ci, Rect2(x - 118, 104, 232, 25), col("encre"))
			texte(ci, Vector2(x - 14, 122), l, _ajuste(l, 16, 180), Color.WHITE, 1)
			fleche(ci, Vector2(x + 96, 117), d.a, 9, Color("#ffcb24"))

# ------------------------------------------------------------------ arbre de competences
static func fond_arbre(ci: RID, r: Rect2, t: float) -> void:
	match s.id:
		"fossile":
			remplir(ci, brut(r, 7, 40, 3), Color("#0d0709", .75))
			tracer(ci, brut(r, 7, 40, 3), Color("#8d6a68"), 2.0)
			for j in range(1, 8):
				ligne(ci, r.position + Vector2(r.size.x * j / 8.0, 6), r.position + Vector2(r.size.x * j / 8.0, r.size.y - 6), Color("#e2d2a4", .13), 1.2)
			for j in range(1, 5):
				ligne(ci, r.position + Vector2(6, r.size.y * j / 5.0), r.position + Vector2(r.size.x - 6, r.size.y * j / 5.0), Color("#e2d2a4", .13), 1.2)
		"cyanotype":
			remplir(ci, brut(r, 5, 16, 3), Color.WHITE, "aquarelle")
		"cernes":
			var c := r.get_center()
			for j in 9:
				var f := 1.0 - j * .11
				var p := PackedVector2Array()
				for k in 49:
					p.append(c + Vector2.from_angle(TAU * k / 48.0) * r.size * .5 * f * (1 + .012 * sin(k * 3 + j)))
				if j == 0:
					remplir(ci, p, Color("#f6d59b", .8))
				else:
					tracer(ci, p, Color("#8d4f1e", .28), 2.0)
		"balise":
			for j in 5:
				ligne(ci, Vector2(r.position.x, r.position.y + r.size.y * j / 5.0), Vector2(r.end.x, r.position.y + r.size.y * j / 5.0), Color("#1c2a12", .10), 1.0)
		"rupestre":
			image(ci, ico("crane"), Rect2(r.get_center() - Vector2(170, 190), Vector2(340, 340)), Color("#9a3519", .10))
		"patchwork": # quadrillage d'hexagones de jean
			image(ci, tex("denim"), r, Color.WHITE, true)
			var q := 46.0
			var y := 0
			while y * q * 1.5 < r.size.y + q:
				var x := 0
				while x * q * 1.732 < r.size.x + q:
					var o := r.position + Vector2(x * q * 1.732 + (q * .866 if y % 2 else 0.0), y * q * 1.5)
					if r.grow(-q).has_point(o):
						tracer(ci, _hex(o, q - 7), Color("#a9b6d6", .22), 1.2)
					x += 1
				y += 1
			_points(ci, PackedVector2Array([r.position + Vector2(8, 8), Vector2(r.end.x - 8, r.position.y + 8), r.end - Vector2(8, 8), Vector2(r.position.x + 8, r.end.y - 8), r.position + Vector2(8, 8)]), Color("#e2a62b"), 2.2, 10, 6)
		"lignes":
			var p := PackedVector2Array([Vector2(r.position.x + r.size.x * .46, r.position.y), Vector2(r.position.x + r.size.x * .49, r.position.y + r.size.y * .4), Vector2(r.position.x + r.size.x * .47, r.position.y + r.size.y * .7), Vector2(r.position.x + r.size.x * .5, r.end.y)])
			tracer(ci, p, Color("#cfe4f2"), 34.0, false)
		"vitrail": # quatre lancettes, une par branche
			for b in 4:
				var w := r.size.x / 4.0
				var q := Rect2(r.position.x + b * w + 5, r.position.y, w - 10, r.size.y)
				var o := ogive(q)
				remplir(ci, o, NOIR)
				var i := ogive(q.grow(-5))
				var c := branche(b)
				remplir(ci, i, c.darkened(.55), "", c.darkened(.75))
				for k in 16:
					var a := q.position + Vector2(_h(k + b * 40), .12 + .88 * _h(k + b * 40 + 9)) * q.size
					var e := a + Vector2.from_angle(_h(k + b * 7) * TAU) * 90
					for m in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([a, e]), i):
						tracer(ci, m, Color(NOIR, .8), 2.4, false)
				tracer(ci, i, c.darkened(.15), 1.6)
		"sachets":
			for b in 4:
				var w := r.size.x / 4.0
				var q := Rect2(r.position.x + b * w + 5, r.position.y, w - 10, r.size.y)
				rect(ci, Rect2(q.position + Vector2(4, 5), q.size), col("encre"))
				rect(ci, q, branche(b))
				rayons(ci, q.grow(-5), branche(b), branche(b).lightened(.16), 16, Vector2(.5, .95))
				tracer(ci, _forme2(q), col("encre"), 2.4)
static func _hex(c: Vector2, q: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for j in 6:
		p.append(c + Vector2.from_angle(PI / 6 + j * PI / 3) * q)
	return p
## Lien entre deux noeuds. e : 0 ferme, 1 ouvert, 2 acquis ; b : branche.
static func lien(ci: RID, p: PackedVector2Array, e: int, b: int, t: float) -> void:
	match s.id:
		"fossile":
			tracer(ci, p, Color("#24161b"), 8.0, false)
			tracer(ci, p, Color("#8d6a68") if e == 0 else Color("#efe8d6"), 5.0 if e else 2.4, false)
			if e:
				_points(ci, p, Color("#24161b"), 1.8, 5, 5)
				if e == 2:
					tracer(ci, p, Color("#f7a823", .85), 5.0, false)
					_points(ci, p, Color("#6b2f05"), 1.8, 5, 5)
		"cyanotype": # tiges et petites feuilles
			tracer(ci, p, Color("#f4f9fb", 1.0 if e == 2 else .75 if e else .35), 4.6 if e == 2 else 2.6 if e else 1.6, false)
			if e:
				for j in range(2, p.size() - 2, 3):
					var u := (p[j + 1] - p[j]).normalized()
					var d := 1.0 if j % 2 else -1.0
					var a := p[j]
					var q := a + u.rotated(d * .9) * 16
					var n := (q - a).orthogonal() * .28
					remplir(ci, _q(a, a.lerp(q, .5) + n, q, a.lerp(q, .5) - n), Color("#8fbbe4", .9 if e == 2 else .5))
		"cernes":
			if e == 0:
				_points(ci, p, Color("#2b180c", .6), 3.4, 2, 9)
			else:
				tracer(ci, p, Color("#2b180c"), 11.0 if e == 2 else 8.0, false)
				tracer(ci, p, Color("#f7941e") if e == 2 else Color("#fbf8ee"), 6.0 if e == 2 else 3.4, false)
		"balise": # piste de circuit
			var c := Color("#1c2a12", 1.0 if e else .45)
			var m := PackedVector2Array([p[0], Vector2(p[0].x, (p[0].y + p[-1].y) * .5), Vector2(p[-1].x, (p[0].y + p[-1].y) * .5), p[-1]])
			if e == 0:
				_points(ci, m, c, 2.4, 3, 6)
			else:
				tracer(ci, m, c, 8.0 if e == 2 else 3.0, false)
				if e == 2:
					_points(ci, m, Color("#c3cf7d"), 2.6, 7, 6)
		"rupestre":
			var n := 0
			for j in p.size() - 1:
				for k in 2:
					n += 1
					var o := p[j].lerp(p[j + 1], k * .5) + Vector2(_h(n) - .5, _h(n + 30) - .5) * 3
					disque(ci, o, (4.6 if e == 2 else 3.2) * (.8 + .4 * _h(n + 9)), Color("#9a3519") if e == 2 else Color("#231a14", .8 if e else .3))
		"patchwork":
			tracer(ci, p, Color("#0a1022", .5), 6.0, false)
			_points(ci, p, Color("#e2a62b") if e == 2 else Color("#f2eee4", .9 if e else .35), 4.0 if e == 2 else 2.4, 10, 6)
		"lignes":
			var c := branche(b)
			var y := (p[0].y + p[-1].y) * .5
			var dx := p[-1].x - p[0].x
			var m := PackedVector2Array([p[0], p[-1]])
			if absf(dx) > 6:
				var a := minf(absf(dx) * .5, absf(p[0].y - p[-1].y) * .42)
				m = PackedVector2Array([p[0], Vector2(p[0].x, y + a), Vector2(p[0].x + signf(dx) * a, y), Vector2(p[-1].x - signf(dx) * a, y), Vector2(p[-1].x, y - a), p[-1]])
			if e == 2:
				tracer(ci, m, c, 11.0, false)
			elif e == 1:
				tracer(ci, m, c, 11.0, false)
				tracer(ci, m, Color.WHITE, 5.0, false)
			else:
				tracer(ci, m, Color("#aab2b9"), 9.0, false)
				_points(ci, m, Color.WHITE, 5.0, 4, 5)
		"vitrail":
			tracer(ci, p, NOIR, 13.0, false)
			tracer(ci, p, Color("#a2622c") if e else Color("#3a3038"), 7.0 if e else 5.0, false)
			if e == 2:
				tracer(ci, p, Color("#e9b050"), 3.0, false)
		"sachets":
			tracer(ci, p, col("encre"), 8.0 if e else 4.0, false)
			tracer(ci, p, Color.WHITE if e else Color("#cfd6e4"), 4.6 if e else 1.6, false)
			if e == 2:
				_points(ci, p, Color("#d92b22"), 4.6, 6, 7)
static func _para(p: PackedVector2Array, d: float) -> PackedVector2Array:
	var q := PackedVector2Array()
	for j in p.size():
		q.append(p[j] + (p[mini(j + 1, p.size() - 1)] - p[maxi(j - 1, 0)]).normalized().orthogonal() * d)
	return q
## Fond d'un noeud ; renvoie la couleur du pictogramme. e : 0 disponible, 2 acquis, 3 verrouille.
static func noeud(ci: RID, r: Rect2, e: int, b: int, peut: bool, choisi: bool) -> Color:
	var c := r.get_center()
	var q := r.size.x * .5
	var br := branche(b)
	match s.id:
		"cyanotype":
			if e == 2:
				for j in 12:
					var u := Vector2.from_angle(TAU * j / 12)
					var n := u.orthogonal() * q * .18
					remplir(ci, _q(c + u * q * .5, c + u * q * .95 + n, c + u * q * 1.25, c + u * q * .95 - n), Color("#f4f9fb"))
				disque(ci, c, q * .78, Color("#0c2f5e"))
				return Color("#f4f9fb")
			if e == 0:
				disque(ci, c, q * .95, Color("#f4f9fb"))
				disque(ci, c, q * .84, Color("#17498a"))
				return Color("#f4f9fb")
			disque(ci, c, q * .84, Color("#0c2f5e", .8))
			tracer(ci, rond(c, q * .84), Color("#8fbbe4", .6), 1.4)
			return Color("#8fbbe4")
		"cernes":
			disque(ci, c + Vector2(0, 3), q + 3, Color(0, 0, 0, .3))
			disque(ci, c, q + 3, Color("#180d06"))
			disque(ci, c, q, Color("#f7941e") if e == 2 else Color("#fbf8ee") if e == 0 else Color("#6e3f1c"))
			disque(ci, c, q - 5, Color("#3a2210") if e == 2 else Color("#e2a75f") if e == 0 else Color("#8a5a2c"))
			return Color("#ffd884") if e == 2 else Color("#2a170b", 1.0 if e == 0 else .6)
		"rupestre":
			if e == 2:
				remplir(ci, brut(r, 4, 12, int(c.x)), Color("#9a3519"))
				return Color("#fff6e0")
			remplir(ci, brut(r.grow(-1), 4, 12, int(c.x)), Color("#fff6e0", .92 if e == 0 else .35))
			if e == 0:
				tracer(ci, brut(r.grow(-3), 3, 12, int(c.x)), Color("#231a14"), 2.0)
				return Color("#231a14", 1.0 if e == 0 else .6)
		"patchwork":
			var h := _hex(c, q * 1.16)
			remplir(ci, _dec(h, Vector2(0, 4)), Color(0, 0, 0, .35))
			remplir(ci, h, br if e == 2 else br.lerp(Color("#f2eee4"), .55) if e == 0 else Color("#9aa3b5"))
			var i := _hex(c, q * .98)
			i.append(i[0])
			_points(ci, i, Color("#f3cf7f") if e == 2 else Color("#ffffff", .9 if e == 0 else .5), 2.0, 6, 4)
			if e == 2:
				tracer(ci, h, Color("#e2a62b"), 4.0)
				disque(ci, c, q * .66, Color("#1b2947") if e == 2 else Color("#f2eee4") if e == 0 else Color("#a9b1bd"))
				return Color("#f2eee4") if e == 2 else br.darkened(.3) if e == 0 else Color("#66718a")
		"lignes":
			if e == 3:
				rect(ci, r.grow(-q * .16), Color("#7d868f"))
				rect(ci, r.grow(-q * .16 - 3), Color.WHITE)
				return Color("#7d868f")
			disque(ci, c, q, Color("#0b0d10"))
			disque(ci, c, q - 3, br)
			if e == 0:
				disque(ci, c, q - 9, Color.WHITE)
				return Color("#0b0d10")
			return Color.WHITE
		"vitrail":
			if e == 3:
				var p := PackedVector2Array([c + Vector2(0, -q), c + Vector2(q, 0), c + Vector2(0, q), c + Vector2(-q, 0)])
				remplir(ci, p, Color("#2c2f3c"))
				tracer(ci, p, NOIR, 4.0)
				return Color("#7d8296")
			if e == 2:
				for j in 10:
					disque(ci, c + Vector2.from_angle(TAU * j / 10) * q * .98, q * .33, NOIR)
				for j in 10:
					disque(ci, c + Vector2.from_angle(TAU * j / 10) * q * .98, q * .33 - 2.6, Color("#fbdd8c"))
			disque(ci, c, q, NOIR)
			disque(ci, c, q - 3, Color("#f3b83c") if e == 0 else br)
			disque(ci, c, q - 6.5, NOIR)
			disque(ci, c, q - 8.5, br.lightened(.15) if e == 2 else br.darkened(.45))
			return Color("#fff6e2") if e == 0 or b != 2 else NOIR
		"sachets":
			boite(ci, r, "case", 2 if choisi else [0, 0, 1, 3][e])
			return Color("#1b2a6b") if e != 3 else Color("#8a94bd")
		"balise":
			rect(ci, r, Color("#c3cf7d", .9))
			boite(ci, r, "case", e if e != 2 else 2)
			return Color("#c3cf7d") if e == 2 else Color("#1c2a12", 1.0 if e == 0 else .5)
	boite(ci, r, "case", e)
	return Color("#24161b") if e == 2 else Color("#ffdc6b") if e == 0 else Color("#24161b")

# ------------------------------------------------------------------ grand fond (chargement, menu sans decor)
static func fond_ecran(ci: RID, z: Vector2, t: float) -> void:
	if s.id == "archipel":
		A().ciel(ci, z, t)
		return
	var r := Rect2(Vector2.ZERO, z)
	match s.id:
		"lignes":
			rect(ci, r, Color.WHITE)
			for b in 4:
				var y := z.y * (.14 + .06 * b)
				var x := z.x * (.62 + .07 * b)
				tracer(ci, PackedVector2Array([Vector2(-20, y), Vector2(x, y), Vector2(x + 90, y + 90), Vector2(x + 90, z.y + 20)]), branche(b), 16.0, false)
		"sachets":
			rayons(ci, r, Color("#f7a3c3"), Color("#ffc2d8"), 22, Vector2(.5, .62), t * .04)
		"balise":
			remplir(ci, _forme2(r), Color("#e2692a"), "", Color("#b8480f"))
			image(ci, tex("lcd"), r.grow(-34), Color.WHITE, true)
			tracer(ci, _forme2(r.grow(-30)), Color("#17181a"), 10.0)
		"cyanotype":
			rect(ci, r, Color("#f3f8fb"))
			remplir(ci, brut(r.grow(-22), 7, 16, 2), Color.WHITE, "aquarelle")
		_:
			rect(ci, r, col("voile"))
			image(ci, tex(s.tex), r, Color.WHITE if s.id != "paroi" else Color(.9, .9, .9), true)
static func ecran_texte() -> Array: ## couleur du texte sur fond_ecran, et son contour
	return {"archipel": [Color.WHITE, Color("#35190a")], "lignes": [Color("#0b0d10"), Color(1, 1, 1)], "sachets": [Color("#d92b22"), Color.WHITE], "balise": [Color("#1c2a12"), Color(0, 0, 0, 0)], "rupestre": [Color("#7c2611"), Color("#f6ecd8")], "cernes": [Color("#fbf8ee"), Color("#241409")]}.get(s.id, [Color("#f4ecd6"), Color(0, 0, 0, .7)])
