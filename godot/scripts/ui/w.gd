extends RefCounted
## Petits elements d'interface communs a tous les ecrans. L'aspect vient toujours de skin.gd.
const Peau := preload("res://scripts/ui/skin.gd")
const GENRES := {"mat": "pierre", "food": "faim", "seed": "pousse", "tool": "marteau", "ammo": "arc", "drink": "soif", "heal": "plus", "armor": "bouclier", "build": "maison"}
const NOMS_GENRES := {"mat": "Matériau", "food": "Nourriture", "seed": "Graines", "tool": "Outil", "ammo": "Munition", "drink": "Boisson", "heal": "Soin", "armor": "Équipement", "build": "Construction"}
const POSTES := {"": "À la main", "feu": "Feu de camp", "etabli": "Établi", "fourneau": "Fourneau", "forge": "Forge", "cuisine": "Cuisine"}
const BRANCHES := {"survie": ["Survie", "vie"], "chasse": ["Chasse", "epee"], "ferme": ["Ferme", "pousse"], "artisanat": ["Artisanat", "marteau"], "dressage": ["Dressage", "dressage"]}
const BONUS := {"force": ["Force", "epee"], "vigueur": ["Vigueur", "endurance"], "vitesse": ["Vitesse", "vitesse"], "regen": ["Régénération", "vie"], "chaud": ["Chaleur", "temperature"]}
const EMPLACEMENTS := {"casque": "Tête", "plastron": "Torse", "jambieres": "Jambes", "cape": "Dos"}
const DIFFICULTES := [["Paisible", "Les dinosaures frappent moins fort et tu gardes ton sac en mourant.", "feuille"], ["Normal", "L'expérience prévue : la nuit fait peur, la ferme rassure.", "patte"], ["Féroce", "Les coups font très mal. Un raptor isolé peut te tuer.", "epee"], ["Extinction", "Presque aucune seconde chance. Pour les traqueurs confirmés.", "crane"]]

## Surface dessinee par une fonction : f.call(controle)
class Toile extends Control:
	var f: Callable
	func _draw() -> void:
		if f.is_valid():
			f.call(self)
static func toile(z: Vector2, f: Callable) -> Toile:
	var t := Toile.new()
	t.f = f
	t.custom_minimum_size = z
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t
static func txt(t: String, z := 18.0, c := "encre", titre := false, al := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", Peau.px(z, titre))
	l.add_theme_color_override("font_color", Peau.col(c))
	l.horizontal_alignment = al
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if titre:
		l.add_theme_font_override("font", Peau.police(true))
	return l
## Titre de fenetre, dans la police d'enseigne de l'habillage.
static func enseigne(t: String, z := 34.0) -> Label:
	var l := txt(t, z, "titre", true)
	l.add_theme_font_override("font", Peau.police_fenetre())
	if Peau.s.has("fen"):
		l.add_theme_font_size_override("font_size", roundi(z * Peau.s.fen))
	return l
static func para(t: String, z := 17.0, c := "encre", al := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := txt(t, z, c, false, al)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l
static func couper(t: String, z: float, w: float, enseigne: GDScript = null) -> PackedStringArray: ## lignes d'au plus w de large
	var l := PackedStringArray()
	var c := ""
	for m in t.split(" "):
		if c != "" and (enseigne.larg(c + " " + m, z) if enseigne else Peau.largeur(c + " " + m, z)) > w:
			l.append(c)
			c = m
		else:
			c = (c + " " + m).strip_edges()
	l.append(c)
	return l
static func btn(t: String, f: Callable, ic := "", var_ := "", z := 18.0) -> Button:
	var b := Button.new()
	b.text = t
	if ic != "":
		b.icon = Peau.ico(ic)
	if var_ != "":
		b.theme_type_variation = var_
	b.add_theme_font_size_override("font_size", Peau.px(z))
	b.pressed.connect(func(): Sfx.play("clic"); f.call())
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return b
static func hb(s := 10) -> HBoxContainer:
	var b := HBoxContainer.new()
	b.add_theme_constant_override("separation", s)
	return b
static func vb(s := 8) -> VBoxContainer:
	var b := VBoxContainer.new()
	b.add_theme_constant_override("separation", s)
	return b
static func plein(c: Control, h := true, v := true) -> Control:
	if h:
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if v:
		c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return c
static func marge(c: Control, l := 8, t := 8, r := 8, b := 8) -> MarginContainer:
	var m := MarginContainer.new()
	for e in [["left", l], ["top", t], ["right", r], ["bottom", b]]:
		m.add_theme_constant_override("margin_" + e[0], e[1])
	m.add_child(c)
	return m
static func esp() -> Control:
	var c := Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c
static func carte(c: Control, titre := "", ic := "") -> PanelContainer:
	var p := PanelContainer.new()
	var v := vb(8)
	if titre != "":
		var h := hb(8)
		if ic != "":
			h.add_child(img(ic, 22, "accent"))
		h.add_child(txt(titre, 22, "accent", true))
		v.add_child(h)
	v.add_child(plein(c))
	p.add_child(v)
	return p
static func img(n: String, z := 24.0, c := "encre") -> TextureRect:
	var t := TextureRect.new()
	t.texture = Peau.ico(n)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(z, z)
	t.modulate = Peau.col(c)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return t
static func defile(c: Control) -> ScrollContainer:
	var s := ScrollContainer.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.follow_focus = true
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var m := marge(c, 4, 4, 12, 4)
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.add_child(m)
	return plein(s)
static func au_clavier(s: ScrollContainer) -> ScrollContainer: ## texte sans bouton : les fleches le font defiler
	s.focus_mode = Control.FOCUS_ALL
	s.gui_input.connect(func(e: InputEvent):
		var y := s.scroll_vertical
		s.scroll_vertical += 48 * (int(e.is_action_pressed("ui_down", true)) - int(e.is_action_pressed("ui_up", true)))
		if s.scroll_vertical != y:
			s.accept_event())
	return s
static func vider(c: Node) -> void:
	for e in c.get_children():
		c.remove_child(e)
		e.queue_free()
static func groupe() -> ButtonGroup:
	return ButtonGroup.new()

## Icone d'objet ; un pictogramme de genre remplace un dessin absent.
static func objet(ci: RID, id: String, r: Rect2, a := 1.0, encre := "encre", teinte := Color.WHITE) -> void:
	var t: Texture2D = Peau.objet_tex(id)
	if t: # sur l'ecran a cristaux, une case active s'inverse
		if Peau.s.id == "balise" and teinte.get_luminance() > .5 and teinte != Color.WHITE:
			Peau.image(ci, t, r, Color(teinte * 6.0, a))
		else:
			Peau.image(ci, t, r, Color(1, 1, 1, a))
	else:
		Peau.icone(ci, GENRES.get(Data.items.get(id, {}).get("k", "mat"), "pierre"), r.grow(-r.size.x * .16), Peau.col(encre, a) if encre != "" else Color(teinte, a))
static func img_objet(id: String, z := 40.0, a := 1.0) -> Toile:
	return toile(Vector2(z, z), func(t: Control): objet(t.get_canvas_item(), id, Rect2(Vector2.ZERO, t.size), a))
static func nb(n: int) -> String: ## 12 400
	var s := str(absi(n))
	var o := ""
	while s.length() > 3:
		o = "\u00a0" + s.right(3) + o
		s = s.left(-3)
	return ("-" if n < 0 else "") + s + o
static func dec(v: float, k := 1) -> String:
	return (("%." + str(k) + "f") % v).rstrip("0").trim_suffix(".").replace(".", ",") if k > 0 else str(roundi(v))
static func pc(v: float) -> String:
	return "%d %%" % roundi(v * 100)
static func duree(s: float) -> String:
	if ceili(s) < 60:
		return "%d s" % ceili(s)
	s = ceilf(s)
	if s < 3600:
		return "%d min %02d" % [int(s / 60), int(s) % 60]
	return "%d h %02d" % [int(s / 3600), int(s / 60) % 60]
static func heure(t: float) -> String:
	return "%d h %02d" % [int(t), int(fposmod(t, 1.0) * 60)]
static func sans_accent(t: String) -> String:
	t = t.to_lower()
	var a := "àâäçéèêëîïôöùûüœ"
	var b := ["a", "a", "a", "c", "e", "e", "e", "e", "i", "i", "o", "o", "u", "u", "u", "oe"]
	for i in a.length():
		t = t.replace(a[i], b[i])
	return t
static func recette_de(id: String) -> int:
	for i in Data.recipes.size():
		if Data.recipes[i].out == id:
			return i
	return -1

## Lignes d'info-bulle d'un objet : [texte, taille, couleur]
static func infos(id: String, s: Variant = null) -> Array:
	var it: Dictionary = Data.items.get(id, {})
	if it.is_empty():
		return [[id, 18, "encre"]]
	var l := [[it.n, 22, "accent"], [NOMS_GENRES.get(it.k, ""), 17, "doux"]]
	var p := Game.player
	match it.k:
		"mat":
			if dressage(id) != "":
				l[1][0] = "Dressage"
				l.append([dressage(id), 17, "encre"])
		"food", "heal":
			var e := []
			if it.get("f", 0):
				e.append("Faim %+d" % int(it.f))
			if it.get("w", 0):
				e.append("Soif %+d" % int(it.w))
			if it.get("h", 0):
				e.append("Vie %+d" % int(it.h))
			if e:
				l.append(["   ".join(e), 17, "bien" if it.get("h", 0) >= 0 else "mal"])
			if it.get("h", 0) < 0:
				l.append(["À cuire avant de manger", 17, "mal"])
			if it.has("buff"):
				l.append(["%s pendant %s" % [BONUS.get(it.buff[0], [it.buff[0]])[0], duree(it.buff[1]).trim_suffix(" 00")], 17, "bien"])
		"tool":
			var bow: bool = it.get("tool") == "bow"
			var v := 1.0 / float(it.spd)
			if not it.tool in ["whistle", "bola"]: l.append(["Dégâts %d   %s coup%s/s" % [int(it.dmg), dec(v), "s" if v >= 2 else ""], 17, "encre"])
			l.append([{"axe": "Abat les arbres", "pick": "Brise roches et filons", "spear": "Longue portée, garde l'ennemi à distance", "hoe": "Laboure la terre", "sword": "Rapide au corps à corps", "shovel": "Creuse et remblaie le sol", "can": "Arrose les cultures", "bow": "Tire des flèches", "rod": "Se lance dans l'eau", "torch": "Éclaire, mais se voit de loin la nuit", "whistle": "Donne tes ordres aux compagnons, même de loin", "bola": "Se lance : retient une bête petite ou moyenne"}.get(it.tool, ""), 17, "doux"])
			if not bow and it.tool in ["axe", "pick"]:
				l.append(["Niveau %d" % int(it.tier), 17, "doux"])
			if it.has("cap"):
				l.append(["Eau : %d/%d" % [int(s.get("data", {}).get("eau", 0)) if s is Dictionary else 0, int(it.cap)], 17, "encre"])
		"drink":
			l.append(["Eau : %d/%d gorgées" % [int(s.get("data", {}).get("eau", 0)) if s is Dictionary else 0, int(it.cap)], 17, "encre"])
		"armor":
			if it.get("def_", 0):
				l.append(["Protection %s" % (dec(it.def_ * 100) + " %"), 17, "encre"])
			if it.get("warm", 0):
				l.append(["Chaleur %s" % (dec(it.warm * 100) + " %"), 17, "encre"])
			if it.get("glide", false):
				l.append(["Permet de planer : maintiens %s en l'air" % Settings.key_name("sauter"), 17, "bien"])
			if it.has("breath"):
				l.append(["Souffle multiplié par %d" % int(it.breath), 17, "bien"])
			l.append(["Se porte : %s" % EMPLACEMENTS.get(it.slot, "").to_lower(), 17, "doux"])
		"seed":
			var c: Dictionary = Data.crops.get(it.crop, {})
			if c:
				l.append(["Mûrit en %d jours, donne %d à %d" % [int(c.days), int(c.yield_[0]), int(c.yield_[1])], 17, "encre"])
				l.append([{"tempere": "Aime les climats tempérés", "chaud": "Aime la chaleur", "froid": "Supporte le froid", "tout": "Pousse partout"}.get(c.clim, ""), 17, "doux"])
				if c.regrow:
					l.append(["Repousse après la récolte", 17, "bien"])
			if c and p and p.level < int(c.level):
				l.append(["Niveau %d requis" % int(c.level), 17, "mal"])
		"build":
			var b: Dictionary = Data.builds.get(id, {})
			if b:
				l.append(["Solidité %d" % int(b.hp), 17, "encre"])
				l.append([usage(b), 17, "doux"])
		"ammo":
			l.append(["Se tire à l'arc, à l'arbalète et à la baliste" if id == "fleche" else "Endort peu à peu la bête touchée : sommeil +%d" % int(it.torp) if it.has("torp") else "Dégâts %+d" % int(it.get("dmg", 0)), 17, "encre"])
	if s is Dictionary and s.has("dur"):
		l.append(["Usure : %d/%d" % [ceili(s.dur), int(it.dur)], 17, "encre" if s.dur > it.dur * .25 else "mal"])
	if int(it.get("v", 0)) > 0:
		l.append(["Valeur : %d pièce%s" % [int(it.v), "s" if it.v > 1 else ""], 17, "doux"])
	return l.filter(func(e): return e[0] != "")
## Rations et selles : a qui elles vont. "" pour tout autre objet.
static func dressage(id: String) -> String:
	if Data.items[id].has("ration"):
		return "Ration pour bêtes : compte quatre bouchées. " + {"ration_viande": "Pour les carnivores.", "ration_verte": "Pour les herbivores et les oiseaux.", "ration_poisson": "Pour les bêtes des mers et du ciel."}.get(id, "")
	if not id.begins_with("selle"):
		return ""
	var l := Data.creatures.values().filter(func(c): return c.get("selle", "") == id)
	l.sort_custom(func(a, b): return a.tier < b.tier if a.tier != b.tier else a.hp < b.hp)
	return "Pour monter un compagnon. Convient à %d espèces : %s…" % [l.size(), ", ".join([l[0], l[l.size() / 2], l[-1]].map(func(c): return String(c.n).to_lower()))]
static func usage(b: Dictionary) -> String:
	if b.get("station", "") == "feu":
		return "Cuisine et réchauffe" if b.get("cat", "") == "ateliers" else "Cuisine et réchauffe, sans brûler de bois"
	if b.has("station"):
		return "Poste de fabrication"
	if b.has("mange"):
		return "Tes compagnons viennent y manger, jusqu'à %d m" % int(b.mange)
	if b.has("container"):
		return "Range %d piles d'objets" % int(b.container)
	if b.get("bed", false):
		return "Pour dormir et réapparaître"
	if b.get("shop", false):
		return "Pour vendre et acheter"
	if b.has("siege"):
		return "S'asseoir : l'endurance revient plus vite"
	if b.has("piege"):
		return "Se referme sur un dinosaure : %d dégâts, le retient %d s" % [int(b.piege.dmg), int(b.piege.hold)]
	if b.has("alarme"):
		return "Sonne si un dinosaure en chasse approche à %d m" % int(b.alarme)
	if b.has("scare_petits"):
		return "Éclaire, réchauffe, tient les petits dinosaures à %d m" % int(b.scare_petits)
	if b.has("confort"):
		return "Repos +%d %% près d'un lit ou d'un feu" % (int(b.confort) * 10)
	if b.get("ecrit", false):
		return "Porte ton message"
	if b.get("grimpe", false):
		return "Se grimpe en avançant dessus"
	if b.get("door", false):
		return "S'ouvre et se ferme" + ("" if b.get("snap", "") == "floor" else ", arrête les dinosaures")
	if b.has("scare"):
		return "Éloigne les dinosaures sur %d m" % int(b.scare)
	if b.has("water"):
		return "Arrose les cultures sur %d m" % int(b.water)
	if b.has("turret"):
		return "Tire toute seule sur %d m" % int(b.turret.range)
	if b.has("dmg"):
		return "Blesse ce qui s'y frotte"
	if b.get("greenhouse", false):
		return "Fait pousser toutes les cultures"
	if b.get("compost", false):
		return "Transforme les déchets en engrais"
	if b.get("nest", false):
		return "Abrite des dodos qui pondent"
	if b.get("well", false):
		return "Donne de l'eau douce"
	if b.get("raft", false):
		return "Navigue sur l'eau"
	if b.has("light"):
		return "Éclaire les environs"
	if b.get("chaine", false): return "Se pose par terre, à la suite des autres, arrête les dinosaures"
	return {"floor": "Se pose au sol et s'aligne", "wall": "S'accroche au bord d'un sol", "roof": "Se pose sur les murs", "pillar": "Se pose au coin d'un sol", "free": "Décoration"}.get(b.get("snap", ""), "")
static func info_recette(i: int) -> Array:
	var r: Dictionary = Data.recipes[i]
	var l := infos(r.out)
	var p := Game.player
	if r.skill != "" and p and not p.known(r):
		l.append(["Compétence requise : %s" % Data.skills[r.skill].n, 17, "mal"])
	l.append([POSTES[r.st], 17, "doux"])
	for m in r["in"]:
		var h: int = p.inv.count(m) if p else 0
		l.append(["%s  %d/%d" % [Data.item_name(m), h, int(r["in"][m])], 17, "encre" if h >= int(r["in"][m]) else "mal"])
	return l

# ------------------------------------------------------------------ lignes de reglage
static func ligne(nom: String, c: Control, aide := "") -> Control:
	var h := hb(16)
	var v := vb(0)
	v.add_child(txt(nom, 18))
	if aide != "":
		v.add_child(para(aide, 17, "doux"))
	h.add_child(plein(v, true, false))
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(c)
	return h
static func choix(noms: Array, i: int, f: Callable, w := 210.0) -> Control:
	var h := hb(4)
	var l := txt(noms[clampi(i, 0, noms.size() - 1)], 18, "encre", false, HORIZONTAL_ALIGNMENT_CENTER)
	l.custom_minimum_size.x = w
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var et := [i]
	var va := func(d: int): et[0] = wrapi(et[0] + d, 0, noms.size()); l.text = noms[et[0]]; f.call(et[0])
	var a := btn("‹", va.bind(-1), "", "", 26)
	var b := btn("›", va.bind(1), "", "", 26)
	for e in [a, b]:
		e.custom_minimum_size = Vector2(72 if Peau.s.id in ["fossile", "cyanotype"] else 46, 40)
	h.add_child(a)
	h.add_child(l)
	h.add_child(b)
	return h
static func glissiere(mi: float, ma: float, pas: float, v: float, fmt: Callable, f: Callable) -> Control:
	var h := hb(12)
	var s := HSlider.new()
	s.min_value = mi
	s.max_value = ma
	s.step = pas
	s.value = v
	s.custom_minimum_size = Vector2(230, 24)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var l := txt(fmt.call(v), 18, "accent", false, HORIZONTAL_ALIGNMENT_RIGHT)
	l.custom_minimum_size.x = 74
	s.value_changed.connect(func(x): l.text = fmt.call(x); f.call(x))
	h.add_child(s)
	h.add_child(l)
	return h
static func bascule(v: bool, f: Callable) -> Button:
	var b := btn("Oui" if v else "Non", func(): pass)
	b.toggle_mode = true
	b.button_pressed = v
	b.custom_minimum_size.x = 92
	b.toggled.connect(func(x): b.text = "Oui" if x else "Non"; f.call(x))
	return b
static func champ(t: String, indice: String, f := Callable(), w := 240.0) -> LineEdit:
	var e := LineEdit.new()
	e.text = t
	e.placeholder_text = indice
	e.custom_minimum_size.x = w
	if f.is_valid():
		e.text_changed.connect(f)
	return e
## Touche de clavier dessinee ; renvoie sa largeur.
static func largeur_touche(t: String, z := 15.0) -> float: return maxf(Peau.largeur(t, z) + 14, z * 1.7)
static func touche(ci: RID, p: Vector2, t: String, c: Color, z := 15.0) -> float:
	var w := largeur_touche(t, z)
	var r := Rect2(p.x, p.y - z * 1.15, w, z * 1.6)
	Peau.remplir(ci, Peau._forme(r, 4), Color(c, .16))
	Peau.tracer(ci, Peau._forme(r, 4), Color(c, .8), 1.4)
	Peau.texte(ci, Vector2(p.x + w * .5, p.y), t, z, c, 1)
	return w
