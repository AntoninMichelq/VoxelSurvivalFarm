extends RefCounted
## Habillage « Sobre » (par defaut) : texte clair sur fond sombre, une seule couleur vive, l'ambre. Aucun cadre, aucune image de decor.
## Mesures dans le repere 1600 x 900. Maquettes : design « Nouvelle interface sobre ».
const Peau := preload("res://scripts/ui/skin.gd")
const ENCRE := Color("#f2f0ea")
const DOUX := Color("#b4b6ae")
const SOMBRE := Color("#17191a") ## texte sur ambre ou sur touche claire
const AMBRE := Color("#f0b44c") ## bouton principal, onglet actif, ce qu'on peut acheter. Rien d'autre.
const DANGER := Color("#ff7a66") ## jauge sous 35, ami blesse, dinosaure qui t'a vu, manque. Rien d'autre.
const TRAIT := Color(.949, .941, .918, .14)
const FOND_JEU := Color(.059, .067, .063, .62) ## barres et pastilles posees sur le jeu
const CASE_JEU := Color(.059, .067, .063, .5)
const CASE := Color(.949, .941, .918, .06)
const CHOISI := Color(.949, .941, .918, .10)
const PETITE := Color(.078, .086, .082, .86) ## petite fenetre
const COIN := 6
static var _f := {}

# ------------------------------------------------------------------ polices : 500 texte, 600 demi, 700 titre ; chiffres a largeur fixe
static func police(g := 500) -> Font:
	if not _f.has(g):
		var v := FontVariation.new()
		v.base_font = load("res://fonts/sobre_%s.ttf" % {500: "texte", 600: "demi", 700: "titre"}[g])
		v.opentype_features = {TextServerManager.get_primary_interface().name_to_tag("tnum"): 1}
		_f[g] = v
	return _f[g]
static func larg(t: String, z: float, g := 500) -> float:
	return police(g).get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(z)).x
## Texte dont p est le coin HAUT (comme dans les maquettes). al : 0 gauche, 1 centre, 2 droite. ombre : sur le jeu, sans fond.
static func ecrit(ci: RID, p: Vector2, t: String, z := 19.0, c := ENCRE, al := 0, g := 500, ombre := false) -> float:
	var f := police(g)
	var fz := roundi(z)
	var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fz).x
	p.x -= w * al * .5
	p.y += f.get_ascent(fz) + (z * 1.2 - f.get_height(fz)) * .5
	if ombre:
		f.draw_string_outline(ci, p + Vector2(0, 1), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fz, 5, Color(0, 0, 0, .5 * c.a))
	f.draw_string(ci, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fz, c)
	return w
## Coupe un texte trop long avec des points de suspension.
static func court(t: String, z: float, w: float, g := 500) -> String:
	if larg(t, z, g) <= w:
		return t
	while t.length() > 1 and larg(t + "…", z, g) > w:
		t = t.left(-1).strip_edges()
	return t + "…"

# ------------------------------------------------------------------ boites
static func plat(c: Color, coin := COIN, bord := 0, cb := ENCRE, m := Vector4.ZERO) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(coin)
	if bord > 0:
		s.set_border_width_all(bord)
		s.border_color = cb
	s.content_margin_left = m.x
	s.content_margin_top = m.y
	s.content_margin_right = m.z
	s.content_margin_bottom = m.w
	return s
static func pave(ci: RID, r: Rect2, c: Color, coin := COIN, bord := 0, cb := ENCRE) -> void:
	var k := "%s%d_%d%s" % [c.to_html(), coin, bord, cb.to_html() if bord else ""]
	if not _f.has(k):
		_f[k] = plat(c, coin, bord, cb)
	_f[k].draw(ci, r)
static var reduit := 1.0 ## reduction de l'ecran ouvert (fenetre.gd)
## Epaisseur d'un trait de n pixels, calee sur un nombre entier de pixels reels : en 1280 x 720 un trait de 1 disparaissait une fois sur cinq.
static func fil(n := 1.0) -> float:
	var k := maxf(.2, (Engine.get_main_loop() as SceneTree).root.get_final_transform().get_scale().x * reduit)
	return maxf(1, roundf(n * k)) / k
static func trait_h(ci: RID, p: Vector2, w: float) -> void:
	Peau.rect(ci, Rect2(p, Vector2(w, fil())), TRAIT)
static func trait_v(ci: RID, p: Vector2, h: float) -> void:
	Peau.rect(ci, Rect2(p, Vector2(fil(), h)), TRAIT)
static func jauge(ci: RID, r: Rect2, v: float, c := ENCRE) -> void:
	pave(ci, r, Color(ENCRE, .22), int(r.size.y * .5 + .5))
	v = clampf(v, 0, 1)
	if v > .005:
		pave(ci, Rect2(r.position, Vector2(maxf(r.size.y, r.size.x * v), r.size.y)), c, int(r.size.y * .5 + .5))
static func picto(ci: RID, n: String, r: Rect2, c := ENCRE) -> void:
	Peau.image(ci, Peau.ico(n), r, c)
static func image(ci: RID, id: String, r: Rect2, a := 1.0) -> void: ## icone d'objet
	load("res://scripts/ui/w.gd").objet(ci, id, r, a)
## Touche de clavier : pave clair, texte sombre. p = coin haut gauche. Renvoie la largeur.
static func touche(ci: RID, p: Vector2, t: String, h := 30.0) -> float:
	var z := h * .6
	var w := maxf(h, larg(t, z, 600) + h * .72)
	pave(ci, Rect2(p, Vector2(w, h)), ENCRE)
	ecrit(ci, p + Vector2(w * .5, (h - z * 1.2) * .5), t, z, SOMBRE, 1, 600)
	return w
## Une case. etat : 0 normale, 1 survolee, 2 choisie, 3 indisponible. jeu : posee sur le jeu.
static func case_(ci: RID, r: Rect2, s: Variant, etat := 0, fant := "", jeu := false) -> void:
	var z := r.size.x
	pave(ci, r, CASE_JEU if jeu else CHOISI if etat == 1 else CASE, COIN, 2 if etat == 2 else 0)
	if s == null:
		if fant != "":
			picto(ci, fant, Rect2(r.position + Vector2(z, z) * .32, r.size * .36), Color(DOUX, .45))
		return
	var m := roundf(z * .1)
	image(ci, s.id, r.grow(-m), .4 if etat == 3 else 1.0)
	if s.n > 1:
		var q := 17.0 if z >= 50 else z * .32
		var p := Vector2(r.end.x - 5, r.end.y - q * 1.2 - 1)
		var f := police(600)
		var b := Vector2(p.x - larg(str(int(s.n)), q, 600), p.y + f.get_ascent(roundi(q)) + (q * 1.2 - f.get_height(roundi(q))) * .5)
		f.draw_string_outline(ci, b, str(int(s.n)), HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(q), 5, Color(0, 0, 0, .8))
		f.draw_string(ci, b, str(int(s.n)), HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(q), ENCRE)
	var it: Dictionary = Data.items.get(s.id, {})
	var v := -1.0
	if s.has("dur"):
		v = float(s.dur) / maxf(1, it.get("dur", 1))
	elif s.get("data") is Dictionary and s.data.has("eau"):
		v = float(s.data.eau) / maxf(1, it.get("cap", 1))
	if v >= 0 and (v < 1 or it.has("cap")):
		var b := Rect2(r.position.x + 7, r.end.y - 7, z - 14, 3)
		Peau.rect(ci, b, Color(0, 0, 0, .5))
		Peau.rect(ci, Rect2(b.position, Vector2(b.size.x * clampf(v, 0, 1), 3)), ENCRE if v > .2 else DANGER)
## Genres de skin.gd dessines a plat.
static func boite(ci: RID, r: Rect2, g: String, e: int) -> void:
	match g:
		"focus":
			pave(ci, r.grow(3), Color(0, 0, 0, 0), COIN + 2, 2)
		"survol":
			pave(ci, r, CHOISI if e < 2 else Color(ENCRE, .16))
		"rail":
			pave(ci, r, Color(ENCRE, .22), 3)
		"plein":
			pave(ci, r, ENCRE, 3)
		"curseur":
			pave(ci, r, Color(ENCRE, .5 if e else .3), 4)
		"case":
			pave(ci, r, CHOISI if e == 1 else CASE, COIN, 2 if e == 2 else 0)
		"hud":
			pave(ci, r, FOND_JEU)
		"bulle", "fenetre":
			pave(ci, r, Color(PETITE, .96) if g == "bulle" else PETITE)
		"bouton", "vert", "rouge", "onglet", "champ":
			pave(ci, r, [CHOISI, Color(ENCRE, .16), Color(ENCRE, .22), CASE][mini(e, 3)])
		"carte":
			pass # pas de cadre : les colonnes se separent par un trait

# ------------------------------------------------------------------ theme. Variantes de bouton : « Fort » (ambre, un seul par colonne), « Onglet », « Plat », « Ligne » (rangee d'une liste)
static func theme() -> Theme:
	var t := Theme.new()
	t.default_font = police()
	t.default_font_size = 19
	t.set_color("font_color", "Label", ENCRE)
	var m := Vector4(18, 10, 18, 10)
	var cache := StyleBoxEmpty.new()
	var foc := plat(Color(0, 0, 0, 0), COIN + 2, 2)
	foc.set_expand_margin_all(3)
	for v in ["Button", "Fort", "Vert", "Rouge", "Onglet", "Plat", "Ligne"]:
		if v != "Button":
			t.set_type_variation(v, "Button")
		var fort: bool = v in ["Fort", "Vert", "Rouge"]
		var fonds: Array = [CHOISI, Color(ENCRE, .16), Color(ENCRE, .22), CASE]
		var enc: Array = [ENCRE, ENCRE, ENCRE, Color(DOUX, .7)]
		if fort:
			fonds = [AMBRE, AMBRE.lightened(.18), AMBRE.darkened(.12), CASE]
			enc = [SOMBRE, SOMBRE, SOMBRE, Color(DOUX, .8)]
		elif v in ["Plat", "Ligne"]:
			fonds = [Color(0, 0, 0, 0), CASE, CHOISI, Color(0, 0, 0, 0)]
			m = Vector4(12, 8, 12, 8)
		var i := 0
		for e in ["normal", "hover", "pressed", "disabled"]:
			var st: StyleBox = plat(fonds[i], COIN, 0, ENCRE, m)
			if v == "Onglet":
				st = plat(Color(0, 0, 0, 0), 0, 0, AMBRE, Vector4(0, 2, 0, 8))
				if i == 2:
					st.border_width_bottom = 3
					st.border_color = AMBRE
			t.set_stylebox(e, v, st)
			if e == "pressed":
				t.set_stylebox("hover_pressed", v, st)
			i += 1
		if v == "Onglet":
			enc = [DOUX, ENCRE, ENCRE, Color(DOUX, .5)]
		t.set_stylebox("focus", v, foc)
		t.set_font("font", v, police(500 if v in ["Onglet", "Plat", "Ligne"] else 600))
		t.set_font_size("font_size", v, 22 if v == "Onglet" else 19)
		for e in [["font_color", 0], ["font_focus_color", 0], ["font_hover_color", 1], ["font_pressed_color", 2], ["font_hover_pressed_color", 2], ["font_disabled_color", 3], ["icon_normal_color", 0], ["icon_focus_color", 0], ["icon_hover_color", 1], ["icon_pressed_color", 2], ["icon_hover_pressed_color", 2], ["icon_disabled_color", 3]]:
			t.set_color(e[0], v, enc[e[1]])
		t.set_constant("h_separation", v, 10)
		t.set_constant("icon_max_width", v, 22)
	t.set_stylebox("panel", "PanelContainer", cache)
	t.set_stylebox("panel", "TooltipPanel", cache)
	for e in ["normal", "read_only"]:
		t.set_stylebox(e, "LineEdit", plat(CASE, COIN, 0, ENCRE, Vector4(14, 9, 14, 9)))
	t.set_stylebox("focus", "LineEdit", plat(Color(0, 0, 0, 0), COIN, 2, Color(ENCRE, .7), Vector4(14, 9, 14, 9)))
	t.set_color("font_color", "LineEdit", ENCRE)
	t.set_color("font_placeholder_color", "LineEdit", Color(DOUX, .8))
	t.set_color("caret_color", "LineEdit", ENCRE)
	t.set_color("selection_color", "LineEdit", Color(ENCRE, .25))
	for o in ["VScrollBar", "HScrollBar"]:
		var fin := Vector4(3, 3, 3, 3)
		for e in ["scroll", "scroll_focus"]:
			t.set_stylebox(e, o, plat(Color(0, 0, 0, 0), 3, 0, ENCRE, fin))
		t.set_stylebox("grabber", o, plat(Color(ENCRE, .22), 3, 0, ENCRE, fin))
		t.set_stylebox("grabber_highlight", o, plat(Color(ENCRE, .4), 3, 0, ENCRE, fin))
		t.set_stylebox("grabber_pressed", o, plat(Color(ENCRE, .55), 3, 0, ENCRE, fin))
	var rail := plat(Color(ENCRE, .22), 3, 0, ENCRE, Vector4(0, 3, 0, 3))
	t.set_stylebox("slider", "HSlider", rail)
	for e in ["grabber_area", "grabber_area_highlight"]:
		t.set_stylebox(e, "HSlider", plat(ENCRE, 3, 0, ENCRE, Vector4(0, 3, 0, 3)))
	for e in ["grabber", "grabber_highlight", "grabber_disabled"]:
		t.set_icon(e, "HSlider", _rond(20))
	return t
static func _rond(n: int) -> Texture2D:
	var im := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			im.set_pixel(x, y, Color(ENCRE, clampf(n * .5 - Vector2(x + .5 - n * .5, y + .5 - n * .5).length(), 0, 1)))
	return ImageTexture.create_from_image(im)
