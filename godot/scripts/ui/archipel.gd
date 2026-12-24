extends "res://scripts/ui/skin.gd"
## Dessins de l'habillage Archipel, design « 1 bis » : planches et herbe en voxels de 4 px, iles, cubes, pancartes.
## Mesures prises sur les maquettes en 1600 x 900. Images : ui_assets/archipel (tools/ui/archipel).
const BRUN := Color("#35190a")
const CREME := Color("#ffe3b0")
const JAUNE := Color("#ffd63a")
## face, dessus, cote, veines
const PAL := {"brun": ["#8a522b", "#c98a47", "#54301a", "#7b4825"], "clair": ["#a5673a", "#e0a55c", "#6d3f20", "#96592f"], "vert": ["#3f7f1b", "#8edb3a", "#295610", "#377217"], "vif": ["#4f9a24", "#b4f060", "#2f6212", "#458a1f"],
	"rouge": ["#c93a2b", "#ff8a76", "#8f2419", "#b53124"], "braise": ["#e34a3b", "#ffa695", "#a82717", "#cf3e30"], "jaune": ["#ffd63a", "#fff09a", "#c18a10", "#f2c323"], "gris": ["#8d98a8", "#ccd5e0", "#5f6a7a", "#838e9e"], "nuit": ["#4b2a16", "#6e4326", "#301909", "#43250f"], "orange": ["#e5682a", "#ffa65f", "#ba511b", "#d95f24"], "blanc": ["#ffffff", "#ffffff", "#c9b9a4", "#f1eadf"]}
## partie utile de chaque dessin, de haut en bas (sur 320)
const UTILE := {"vie": [26, 248], "faim": [56, 243], "soif": [25, 291], "chaleur": [71, 320]}
## Texture de l'habillage avec ses mipmaps : les icones restent nettes quand elles sont petites.
static func tx(n: String) -> Texture2D:
	return fine("res://ui_assets/archipel/%s.png" % n)
static func fine(p: String) -> Texture2D:
	var k := "fin:" + p
	if not _cache.has(k):
		var t: Texture2D = load(p) if ResourceLoader.exists(p) else null
		if t:
			var im := t.get_image()
			if im.is_compressed():
				im.decompress()
			im.generate_mipmaps()
			t = ImageTexture.create_from_image(im)
		_cache[k] = t
	return _cache[k]
static func objet(ci: RID, id: String, r: Rect2, a := 1.0) -> void:
	var t := fine("res://icons/%s.png" % id)
	if t:
		image(ci, t, r, Color(1, 1, 1, a))
	else:
		load("res://scripts/ui/w.gd").objet(ci, id, r, a, "encre")
static func img(ci: RID, n: String, r: Rect2, c := Color.WHITE) -> void:
	image(ci, tx(n), r, c)

# ------------------------------------------------------------------ texte : p = coin haut gauche (ou milieu, ou droite), comme dans les maquettes
const MINI := 17.0 ## en dessous, on ne lit plus
static func ligne_base(z: float, titre: bool) -> float:
	var f := police(titre)
	var fz := roundi(z)
	return (z - f.get_ascent(fz) - f.get_descent(fz)) * .5 + f.get_ascent(fz)
static func ecrit(ci: RID, p: Vector2, t: String, z: float, c := Color.WHITE, al := 0, titre := true, contour := false) -> float:
	z = maxf(z, MINI)
	var f := police(titre)
	var fz := roundi(z)
	var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fz).x
	p = Vector2(p.x - w * al * .5, p.y + ligne_base(z, titre)).round()
	if contour:
		f.draw_string_outline(ci, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fz, maxi(4, roundi(z * .2)), Color(BRUN, c.a))
	f.draw_string(ci, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fz, c)
	return w
static func larg(t: String, z: float, titre := true) -> float:
	return police(titre).get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(maxf(z, MINI))).x
static func court(t: String, z: float, w: float) -> String: ## coupe un texte trop long
	if larg(t, z) <= w:
		return t
	while t != "" and larg(t + "…", z) > w:
		t = t.left(-1)
	return t.strip_edges() + "…"
static func tient(t: String, z: float, w: float, titre := true) -> float: ## plus grande taille qui tient dans w
	while z > MINI and larg(t, z, titre) > w:
		z -= 1
	return z

# ------------------------------------------------------------------ planches
static func _poly(ci: RID, c: Color, p: Array) -> void:
	RenderingServer.canvas_item_add_polygon(ci, PackedVector2Array(p), PackedColorArray([c]))
static func _relief(ci: RID, r: Rect2, d: float, dessus: Color, cote: Color) -> void:
	var a := r.position
	var b := r.end
	_poly(ci, dessus, [a, a + Vector2(d, -d), Vector2(b.x + d, a.y - d), Vector2(b.x, a.y)])
	_poly(ci, cote, [Vector2(b.x, a.y), Vector2(b.x + d, a.y - d), Vector2(b.x + d, b.y - d), b])
static func _veines(ci: RID, r: Rect2, c: Color, g: int, n := -1) -> void:
	if n < 0:
		n = clampi(int(r.size.x * r.size.y / 3600.0), 2, 60)
	for k in n:
		var w := 4.0 + 4 * int(_h(g + k * 7) * 6)
		var x := snappedf(_h(g + k * 13 + 1) * maxf(1, r.size.x - w - 8), 4) + 4
		var y := snappedf(_h(g + k * 17 + 2) * maxf(1, r.size.y - 12), 4) + 4
		rect(ci, Rect2(r.position + Vector2(x, y), Vector2(w, 4)), c)
static func planche(ci: RID, r: Rect2, pal := "brun", d := 8.0, ombre_ := false) -> void: ## r = face avant
	var p: Array = PAL[pal]
	if ombre_:
		rect(ci, Rect2(r.position + Vector2(d * .5, d), r.size), Color(BRUN, .35))
	_relief(ci, r, d, Color(p[1]), Color(p[2]))
	rect(ci, r, Color(p[0]))
	_veines(ci, r, Color(p[3]), int(r.size.x) * 3 + int(r.size.y))
static func ardoise(ci: RID, r: Rect2) -> void: ## etiquette grise aux coins entailles
	for q in [r.grow_individual(-6, 0, -6, 0), r.grow_individual(0, -6, 0, -6)]:
		rect(ci, q, Color(PAL.gris[0]))
	_veines(ci, r.grow(-6), Color(PAL.gris[3]), int(r.size.x), 2)
static func herbe(ci: RID, r: Rect2, d := 12.0, g := 0, fleurs := true) -> void: ## tapis pose sur le bord haut de r
	var a := r.position
	_poly(ci, Color("#7cc930"), [a, a + Vector2(d, -d), Vector2(r.end.x + d, a.y - d), Vector2(r.end.x, a.y)])
	var x := 0.0
	var k := g
	while x < r.size.x:
		k += 1
		var w := minf(4.0 + 4 * int(_h(k) * 3), r.size.x - x)
		rect(ci, Rect2(a.x + x, a.y, w, [4, 4, 8, 12][int(_h(k + 91) * 4)]), Color("#5fa926"))
		x += w
	x = 12.0
	while x < r.size.x - 10:
		k += 1
		x += 4 + 4 * int(_h(k) * 11)
		var h: float = [4, 8, 8, 12][int(_h(k + 33) * 4)]
		if x > r.size.x - 8:
			break
		var o := Vector2(a.x + x, a.y - h)
		rect(ci, Rect2(o, Vector2(4, h)), Color("#5fa926"))
		_poly(ci, Color("#8edb3a"), [o, o + Vector2(2, -2), o + Vector2(6, -2), o + Vector2(4, 0)])
		_poly(ci, Color("#437d1c"), [o + Vector2(4, 0), o + Vector2(6, -2), o + Vector2(6, h - 2), o + Vector2(4, h)])
	if fleurs:
		for j in int(r.size.x / 170):
			var o := Vector2(a.x + 30 + snappedf(_h(g + j * 5 + 3) * (r.size.x - 60), 4), a.y - 16 - 4 * int(_h(g + j) * 2))
			rect(ci, Rect2(o - Vector2(4, 0), Vector2(12, 4)), Color.WHITE)
			rect(ci, Rect2(o - Vector2(0, 4), Vector2(4, 12)), Color.WHITE)
			rect(ci, Rect2(o, Vector2(4, 4)), JAUNE)
static func panneau(ci: RID, r: Rect2, sombre := false, d := 12.0, gazon := true, fleurs := true) -> void: ## r = face avant, cadre compris
	var e := 8.0 if sombre else 12.0
	var g := int(r.size.x) + int(r.size.y)
	_relief(ci, r, d, Color("#7cc930") if gazon else Color("#c98a47"), Color("#43230f") if sombre else Color("#7c4a24"))
	rect(ci, r, Color("#6a3c20") if sombre else Color("#f3c581"))
	var i := r.grow(-e)
	if sombre:
		_veines(ci, i, Color("#5d331a"), g)
	else:
		_veines(ci, i, Color("#edbc7a"), g)
		var y := i.position.y + 42
		while y < i.end.y - 8:
			rect(ci, Rect2(i.position.x, y, i.size.x, 4), Color("#e6b06a"))
			y += 48
	var bois := Color("#a4632f")
	for q in [Rect2(r.position, Vector2(r.size.x, e)), Rect2(r.position.x, r.end.y - e, r.size.x, e), Rect2(r.position, Vector2(e, r.size.y)), Rect2(r.end.x - e, r.position.y, e, r.size.y)]:
		rect(ci, q, bois)
	var cl := Color("#c98545")
	var fo := Color("#7a4520")
	rect(ci, Rect2(r.position, Vector2(r.size.x, 4)), cl)
	rect(ci, Rect2(r.position.x, r.position.y, 4, r.size.y), cl)
	rect(ci, Rect2(i.position.x, i.end.y, i.size.x, 4), cl)
	rect(ci, Rect2(r.position.x, r.end.y - 4, r.size.x, 4), fo)
	rect(ci, Rect2(r.end.x - 4, r.position.y, 4, r.size.y), fo)
	rect(ci, Rect2(i.position, Vector2(i.size.x, 4)), fo)
	rect(ci, Rect2(i.position, Vector2(4, i.size.y)), fo)
	var c := e + 4
	for q in [r.position, Vector2(r.end.x - c, r.position.y), Vector2(r.position.x, r.end.y - c), r.end - Vector2(c, c)]:
		rect(ci, Rect2(q, Vector2(c, c)), fo)
		rect(ci, Rect2(q, Vector2(c, 4)), cl)
		rect(ci, Rect2(q, Vector2(4, c)), cl)
	if gazon:
		herbe(ci, r, d, g, fleurs)
static func encart(ci: RID, r: Rect2) -> void: ## creux dans une planche
	rect(ci, r, Color("#7a4520"))
	rect(ci, Rect2(r.position + Vector2(4, 4), r.size - Vector2(4, 4)), Color("#ffdc9f"))
static func pancarte(ci: RID, r: Rect2, pal: String) -> void: ## fleche du menu : la pointe descend en trois marches
	var p: Array = PAL[pal]
	var d := 11.0
	var gr := r.size.y > 70
	var m := 14.0 if gr else 11.0
	var v := 14.0 if gr else 8.0
	for k in [2, 1, 0]:
		_relief(ci, Rect2(r.position + Vector2(0, v * k), Vector2(r.size.x - m * (2 - k), r.size.y - v * 2 * k)), d, Color(p[1]), Color(p[2]))
	for k in 3:
		rect(ci, Rect2(r.position + Vector2(0, v * k), Vector2(r.size.x - m * (2 - k), r.size.y - v * 2 * k)), Color(p[0]))
	_veines(ci, Rect2(r.position, Vector2(r.size.x - m * 2, r.size.y)), Color(p[3]), int(r.size.x))
	for x in [12.0, r.size.x - m * 2 - 8]:
		rect(ci, Rect2(r.position.x + x, r.get_center().y - 4, 8, 8), Color(p[2]))

# ------------------------------------------------------------------ cubes
static func cube_(ci: RID, r: Rect2, pal: String, d := 4.0) -> void:
	var p: Array = PAL[pal]
	_relief(ci, r, d, Color(p[1]), Color(p[2]))
	rect(ci, r, Color(p[0]))
static func cubes(ci: RID, p: Vector2, n: int, plein: float, z := 12.0, pal := "vert", pas := 0.0) -> void: ## rangee de petits cubes ; plein de 0 a n
	pas = pas if pas > 0 else z * 1.35 + .8
	for j in n:
		cube_(ci, Rect2(p + Vector2(j * pas, 0), Vector2(z, z)), pal if j < plein else "nuit", z / 3.4)
static func jauge_plate(ci: RID, r: Rect2, v: float, c: Color) -> void: ## barre de vie toute simple
	rect(ci, r, BRUN)
	rect(ci, Rect2(r.position + Vector2(2, 2), Vector2((r.size.x - 4) * clampf(v, 0, 1), r.size.y - 4)), c)
static func coche(ci: RID, o: Vector2, c := Color.WHITE, k := 1.0) -> void: ## 13 x 12
	for q in [[0, 4, 2, 4], [2, 6, 2, 4], [4, 8, 2, 4], [6, 6, 2, 4], [8, 4, 2, 4], [10, 2, 2, 4], [12, 0, 2, 4]]:
		rect(ci, Rect2(o + Vector2(q[0], q[1]) * k, Vector2(q[2], q[3]) * k), c)
static func plus(ci: RID, o: Vector2, c: Color) -> void: ## 15 x 15
	rect(ci, Rect2(o + Vector2(6, 0), Vector2(3, 15)), c)
	rect(ci, Rect2(o + Vector2(0, 6), Vector2(15, 3)), c)
static func croix(ci: RID, o: Vector2, c: Color) -> void: ## 12 x 12
	for j in 6:
		rect(ci, Rect2(o + Vector2(j * 2, j * 2), Vector2(3, 3)), c)
		rect(ci, Rect2(o + Vector2(10 - j * 2, j * 2), Vector2(3, 3)), c)
static func cadenas(ci: RID, o: Vector2, c := BRUN) -> void: ## 10 x 14
	rect(ci, Rect2(o + Vector2(2, 0), Vector2(6, 2)), c)
	rect(ci, Rect2(o + Vector2(0, 2), Vector2(2, 4)), c)
	rect(ci, Rect2(o + Vector2(8, 2), Vector2(2, 4)), c)
	rect(ci, Rect2(o + Vector2(0, 6), Vector2(10, 2)), c)
	rect(ci, Rect2(o + Vector2(0, 8), Vector2(4, 4)), c)
	rect(ci, Rect2(o + Vector2(6, 8), Vector2(4, 4)), c)
	rect(ci, Rect2(o + Vector2(0, 12), Vector2(10, 2)), c)
static func touche_(ci: RID, p: Vector2, t: String, z := 28.0) -> float: ## touche blanche ; renvoie sa largeur
	var w := maxf(z, larg(t, z * .82) + z * .5)
	cube_(ci, Rect2(p, Vector2(w, z)), "blanc", 4)
	ecrit(ci, p + Vector2(w * .5, z * .1), t, z * .86, BRUN, 1)
	return w + 4

static func bouton(b: Button, z := 26.0, var_ := "") -> Button: ## taille exacte et couleur d'un bouton de scene
	if var_ != "":
		b.theme_type_variation = var_
	b.add_theme_font_size_override("font_size", roundi(z))
	return b

# ------------------------------------------------------------------ fonds plein ecran
static func mer(ci: RID, z: Vector2, t: float) -> void:
	remplir(ci, PackedVector2Array([Vector2.ZERO, Vector2(z.x, 0), z, Vector2(0, z.y)]), Color("#37b3d8"), "", Color("#1f8fb6"))
	for k in int(z.x * z.y / 24000):
		var o := Vector2(_h(k * 3) * z.x, _h(k * 3 + 1) * z.y)
		var w := 14.0 + 18 * _h(k * 3 + 2)
		var a := .55 + .45 * sin(t * .8 + k)
		var c := Color(["#58c6e6", "#259ac0", "#1f8db3"][k % 3], a)
		_poly(ci, c, [o, o + Vector2(w * .55, -w * .28), o + Vector2(w, -w * .28), o + Vector2(w * .45, 0)] if k % 4 else [o, o + Vector2(8, -4), o + Vector2(16, 0), o + Vector2(8, 4)])
static func ciel(ci: RID, z: Vector2, t: float) -> void:
	remplir(ci, PackedVector2Array([Vector2.ZERO, Vector2(z.x, 0), Vector2(z.x, z.y * .55), Vector2(0, z.y * .55)]), Color("#3f9fdc"), "", Color("#7cc4ec"))
	remplir(ci, PackedVector2Array([Vector2(0, z.y * .55), Vector2(z.x, z.y * .55), z, Vector2(0, z.y)]), Color("#7cc4ec"), "", Color("#c4e8f7"))
	var k := maxf(z.x / 1600, z.y / 900)
	for e in [[1, 439, 76, 540, .8], [2, 348, 168, 223, .7], [1, 794, 799, 612, .9], [2, -73, 831, 298, .9], [1, 334, 803, 468, .75], [2, 1188, 42, 186, .7], [2, -32, 424, 167, .6], [1, 1219, 806, 540, .9], [2, 698, 732, 186, .6]]:
		var w: float = e[3]
		var h := w * (81.0 / 360 if e[0] == 1 else 51.0 / 186)
		var x := fposmod(e[1] + 700 + t * (5 - e[3] * .005), 2500.0) - 700
		img(ci, "nuage_%d" % e[0], Rect2(Vector2(x, e[2]) * k, Vector2(w, h) * k), Color(1, 1, 1, e[4]))

# ------------------------------------------------------------------ iles
static func ile(ci: RID, r: Rect2, sel := false, c := Color.WHITE, ombre_ := Color(0, 0, 0, 0)) -> void:
	var t := tx("ile_sel" if sel else "ile")
	if ombre_.a > 0: # reflet plat, 6 px plus bas
		_poly(ci, ombre_, [Vector2(r.position.x, r.position.y + r.size.y * .47 + 6), Vector2(r.get_center().x, r.position.y + 14), Vector2(r.end.x, r.position.y + r.size.y * .47 + 6), Vector2(r.end.x, r.position.y + r.size.y * .68 + 6), Vector2(r.get_center().x, r.end.y + 5), Vector2(r.position.x, r.position.y + r.size.y * .68 + 6)])
	image(ci, t, r, c)
static func case_(ci: RID, r: Rect2, s_: Variant, etat := 0, n := "", fant := "", ombre_ := Color(0, 0, 0, 0)) -> void: ## l'ile occupe le bas de r, l'objet est pose dessus
	var w := r.size.x
	var h := w * .682
	var y := r.end.y - h - 2 - (w * .1 if etat == 2 else 0.0)
	var i := Rect2(r.position.x, y, w, h)
	ile(ci, i, etat == 2, Color("#9aa3ad") if etat == 3 else Color(1.12, 1.12, 1.12) if etat == 1 else Color.WHITE, ombre_)
	if s_ == null:
		if fant != "":
			icone(ci, fant, Rect2(i.get_center() - Vector2(w * .17, w * .3), Vector2(w, w) * .34), Color(BRUN, .4))
	else:
		var q := w * .84
		objet(ci, s_.id, Rect2(i.get_center().x - q * .5, y + h * .34 - q * .72, q, q))
		_etat_objet(ci, Rect2(i.position.x + w * .2, i.end.y - 6, w * .6, 5), s_, 1.0)
		if s_.n > 1:
			ecrit(ci, Vector2(r.end.x + 3, i.end.y - w * .3), str(s_.n), clampf(w * .25, 14, 20), Color.WHITE, 2, false, true)
	if n != "":
		ecrit(ci, r.position + Vector2(1, maxf(0, r.size.y - h - w * .3)), n, clampf(w * .24, 13, 18), Color(1, 1, 1, .92), 0, true, true)
static func _etat_objet(ci: RID, r: Rect2, s_: Dictionary, seuil: float) -> void: ## usure ou eau
	var it: Dictionary = Data.items.get(s_.id, {})
	var v := -1.0
	var c := Color("#4aa8e0")
	if s_.has("dur"):
		v = float(s_.dur) / maxf(1, it.get("dur", 1))
		c = Color("#7cc930") if v > .5 else JAUNE if v > .22 else Color("#ff5b45")
		if v >= 1 or v > seuil:
			return
	elif s_.get("data") is Dictionary and s_.data.has("eau"):
		if seuil < 1:
			return
		v = float(s_.data.eau) / maxf(1, it.get("cap", 1))
	if v >= 0:
		jauge_plate(ci, r, v, c)
static func raccourci(ci: RID, p: Vector2, s_: Variant, sel: bool, n: String) -> void: ## case de la barre rapide, 52 x 41 ; p : coin haut gauche de l'ile non choisie
	p.y -= 6 if sel else 0
	img(ci, "case_sel" if sel else "case", Rect2(p - Vector2(3, 3), Vector2(58, 47.5)))
	if s_ != null:
		objet(ci, s_.id, Rect2(p + Vector2(5, -22), Vector2(42, 42)))
		_etat_objet(ci, Rect2(p + Vector2(11, 38), Vector2(30, 6)), s_, 1.0 if sel else .25)
		if s_.n > 1:
			ecrit(ci, p + Vector2(54, 24), str(s_.n), 18, Color.WHITE, 2, true, true)
	if n != "":
		ecrit(ci, p + Vector2(0, -8), n, 16, Color(1, 1, 1, .9), 0, true, true)

# ------------------------------------------------------------------ affichage permanent
static func vitales(ci: RID, d: Dictionary) -> void: ## quatre objets de 64 px qui se vident ; origine : gauche de l'ecran, 180 px du bas
	var j := 0
	var utile := UTILE.keys()
	if d.monture: # en selle : ma vie et le besoin le plus pressant, puis la monture
		var b := ["faim", "soif", "chaleur"]; b.sort_custom(func(u, v): return absf(d[u] - (.5 if u == "chaleur" else 1.0)) * (2 if u == "chaleur" else 1) > absf(d[v] - (.5 if v == "chaleur" else 1.0)) * (2 if v == "chaleur" else 1))
		utile = ["vie", b[0]]
		image(ci, load("res://icons/creatures/%s.png" % d.monture[0]), Rect2(158, 86, 72, 72))
		jauge_plate(ci, Rect2(238, 118, 96, 12), d.monture[1], Color("#ff5b45") if d.monture[1] < .35 else Color("#7cc930"))
		jauge_plate(ci, Rect2(238, 138, 96, 12), d.monture[2], JAUNE)
		ecrit(ci, Vector2(238, 90), str(d.monture[3]), 24, Color.WHITE, 0, true, true)
	for k in utile:
		var v: float = clampf(d[k], 0, 1)
		var o := Vector2(26 + 68 * j, 94)
		var r := Rect2(o - Vector2(4, 4), Vector2(72, 72))
		var y: float = (UTILE[k][0] + (1 - v) * (UTILE[k][1] - UTILE[k][0])) / 320.0 # part du haut qui est vide
		if v <= 0:
			y = 1
		var coupe_ := (4 + 64 * y) / 72.0 if v < 1 else 0.0
		var alarme: bool = v < .25 or (k == "chaleur" and v > .82)
		if alarme:
			r.position.y -= 1.5 + 1.5 * sin(d.t * 7)
		image(ci, tx("vide_" + k), r)
		var t := tx("jauge_" + k)
		if t and coupe_ < 1:
			var z := t.get_size()
			RenderingServer.canvas_item_add_texture_rect_region(ci, Rect2(r.position + Vector2(0, 72 * coupe_), Vector2(72, 72 * (1 - coupe_))), t.get_rid(), Rect2(0, z.y * coupe_, z.x, z.y * (1 - coupe_)))
		if alarme or not d.discret:
			ecrit(ci, Vector2(o.x + 32, 66), str(d.pv) if k == "vie" else str(roundi(v * 100)), 24, Color("#ffb3a6") if alarme else Color.WHITE, 1, true, true)
		j += 1
	if not d.monture and (d.endurance < .99 or not d.discret):
		jauge_plate(ci, Rect2(30, 164, 260, 9), d.endurance, JAUNE)
	if d.souffle >= 0:
		for e in 10:
			var u := clampf(d.souffle * 10 - e, 0, 1)
			var q := 9.0 * (.55 + .45 * u)
			var o := Vector2(38 + e * 27, 44)
			rect(ci, Rect2(o - Vector2(q + 2, q + 2), Vector2(q + 2, q + 2) * 2), BRUN)
			rect(ci, Rect2(o - Vector2(q, q), Vector2(q, q) * 2), Color("#8fd8ff") if u > .05 else Color("#1f4a63"))
			if u > .05:
				rect(ci, Rect2(o - Vector2(q, q) * .6, Vector2(q, q) * .5), Color.WHITE)
static func heure_(ci: RID, d: Dictionary, a: float) -> void: ## a : visibilite du jour, du biome et du temps
	img(ci, "lune" if d.nuit else "soleil", Rect2(23, 21, 34, 34))
	var w := ecrit(ci, Vector2(64, 26), d.h, 26, Color.WHITE, 0, true, true)
	if a > .01:
		ecrit(ci, Vector2(64 + w + 16, 30), "Jour %d" % d.jour, 21, Color(CREME, a), 0, true, true)
		var x := 28 + ecrit(ci, Vector2(28, 62), d.biome, 21, Color(1, 1, 1, a), 0, true, true)
		ecrit(ci, Vector2(x + 14, 62), "%d °C, %s" % [d.temp, d.etat if d.etat != "" else String(d.meteo_n).to_lower()], 21, Color(CREME, a), 0, true, true)
static func niveau_(ci: RID, z: Vector2, d: Dictionary) -> void:
	var w := ecrit(ci, Vector2(0, 8), "Niveau %d" % d.niv, 24, Color.WHITE, 0, true, true)
	var g := ecrit(ci, Vector2(z.x, 8), load("res://scripts/ui/w.gd").nb(d.or), 22, JAUNE, 2, true, true)
	icone(ci, "or", Rect2(z.x - g - 25, 10, 20, 20), JAUNE, .8)
	var x := w + 14
	var n := int((z.x - g - 38 - x) / 17)
	rect(ci, Rect2(x - 3, 9, n * 17 + 5, 20), BRUN)
	cubes(ci, Vector2(x, 14), n, d.xp * n, 12, "vert", 17)
	if d.points > 0:
		ecrit(ci, Vector2(z.x, -16), "%d point%s à dépenser (%s)" % [d.points, "s" if d.points > 1 else "", Settings.key_name("competences")], 20, JAUNE, 2, true, true)
static func vu(ci: RID, p: Vector2, m: int, u := Vector2.DOWN, pu := 0.0) -> void: ## « Vu ! 38 m » ; p : pointe, u : vers l'animal
	var t := "Vu ! %d m" % m
	var w := maxf(130, larg(t, 26) + 38)
	var r := Rect2((p + Vector2(-w * .5, -52) if u == Vector2.DOWN else p - u * Vector2(w * .5 + 20, 38) - Vector2(w * .5, 19)).round(), Vector2(w, 38))
	_relief(ci, r, 5, Color("#ff8a76"), Color("#8f2419"))
	rect(ci, r, Color("#c93a2b").lerp(Color("#e34a3b"), pu))
	ecrit(ci, Vector2(r.get_center().x, r.position.y + 7), t, 26, Color.WHITE, 1)
	if u == Vector2.DOWN:
		var o := Vector2(p.x - 12, r.end.y).round()
		for q in [[0, 0, 24, 5], [5, 5, 14, 5], [10, 10, 4, 5]]:
			rect(ci, Rect2(o + Vector2(q[0], q[1]), Vector2(q[2], q[3])), Color("#c93a2b"))
	else:
		var n := u.orthogonal()
		_poly(ci, BRUN, [p + u * 5, p - u * 17 + n * 15, p - u * 17 - n * 15])
		_poly(ci, Color("#ff5b45"), [p, p - u * 14 + n * 11, p - u * 14 - n * 11])

# ------------------------------------------------------------------ boites du theme : r = place du controle, relief compris
static func boite_archipel(ci: RID, r: Rect2, g: String, e: int) -> void:
	match g:
		"fenetre":
			panneau(ci, r)
		"sombre":
			panneau(ci, r, true)
		"hud", "bulle":
			panneau(ci, r.grow(-2), false, 8, r.size.y > 34, false)
		"carte":
			rect(ci, r, Color("#c98545"))
			rect(ci, r.grow(-4), Color("#f8d294"))
			rect(ci, Rect2(r.position, Vector2(r.size.x, 4)), Color("#a4632f"))
			rect(ci, Rect2(r.position, Vector2(4, r.size.y)), Color("#a4632f"))
		"champ":
			encart(ci, r)
		"case":
			ile(ci, Rect2(r.position + Vector2(0, r.size.y - r.size.x * .682 - 1), Vector2(r.size.x, r.size.x * .682)), e == 2, Color("#9aa3ad") if e == 3 else Color(1.12, 1.12, 1.12) if e == 1 else Color.WHITE)
		_:
			var pal: String = {"bouton": ["brun", "clair", "vert", "gris"], "rouge": ["rouge", "braise", "braise", "gris"], "vert": ["vert", "vif", "vif", "gris"], "onglet": ["brun", "clair", "jaune", "gris"]}.get(g, ["brun", "clair", "vert", "gris"])[e]
			var d := 8.0 if r.size.y >= 44 else 6.0 if r.size.y > 30 else 4.0
			var f := Rect2(r.position + Vector2(0, d), r.size - Vector2(d, d))
			if e == 2 and g != "onglet": # enfonce
				f = Rect2(f.position + Vector2(2, -2), f.size)
				d -= 2
			planche(ci, f, pal, d)
