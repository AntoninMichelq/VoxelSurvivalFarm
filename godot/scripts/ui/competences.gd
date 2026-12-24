extends "res://scripts/ui/fenetre.gd"
## Arbre de competences : cinq branches qui montent depuis le sol, sur une seule vue.
const PICTO := {"s_robuste": "vie", "s_endurant": "endurance", "s_estomac": "faim", "s_peche": "poisson", "s_froid": "neige", "s_leger": "oreille", "s_radeau": "drapeau", "s_plongee": "souffle", "s_course": "vitesse", "s_regen": "plus", "s_plane": "feuille", "s_alchimie": "soif",
	"c_force": "epee", "c_cuir": "bouclier", "c_arc": "arc", "c_os": "crane", "c_crit": "oeil", "c_viseur": "loupe", "c_butin": "butin", "c_brute": "marteau", "c_arba": "arc", "c_ecaille": "bouclier", "c_vampire": "patte", "c_alpha": "coeur_alpha",
	"f_base": "main", "f_cuisine": "faim", "f_epouv": "groupe", "f_compost": "feuille", "f_dodo": "patte", "f_eau": "soif", "f_vite": "pousse", "f_chef": "cadeau", "f_arroseur": "pluie", "f_marchand": "or", "f_serre": "soleil",
	"b_bois": "maison", "b_recolte": "pierre", "b_piege": "fleche", "b_metal": "cendres", "b_pierre": "porte", "b_solide": "marteau", "b_fer": "roue", "b_renfort": "bouclier", "b_rapide": "main", "b_baliste": "arc", "b_cristal": "xp",
	"d_confiance": "d_confiance", "d_dompteur": "d_dompteur", "d_sommeil": "d_sommeil", "d_meute": "d_meute", "d_selle": "d_selle", "d_crocs": "d_crocs", "d_mer": "d_mer", "d_grande": "d_grande", "d_cuir": "d_cuir", "d_soin": "d_soin", "d_vol": "d_vol", "d_galop": "d_galop"}
var choisi := ""
var _arbre: Toile2
var _pts: Label
var _detail: VBoxContainer
var _n := {}
var _pas := Vector2(90, 104)
var _eclats: Array = []
var _t := 0.0
class Toile2 extends Control:
	var f: Callable
	func _draw() -> void:
		f.call()
func _regler() -> void:
	nom = "competences"
	titre = "Compétences"
	icone = "arbre"
	taille = Vector2(1500, 800)
func _construire() -> void:
	_pts = W.txt("", 20, "titre")
	tete.add_child(_pts)
	tete.move_child(_pts, 3)
	var h := W.hb(18)
	corps.add_child(W.plein(h))
	_arbre = Toile2.new()
	_arbre.f = _dessine
	h.add_child(W.plein(_arbre))
	_arbre.resized.connect(_ranger)
	_detail = W.vb(8)
	var c := W.carte(_detail)
	c.custom_minimum_size.x = 292
	h.add_child(c)
	for id in Data.skills:
		var b := Button.new()
		b.flat = true
		for e in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
			b.add_theme_stylebox_override(e, StyleBoxEmpty.new())
		b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		b.pressed.connect(_choisir.bind(id))
		b.focus_entered.connect(_choisir.bind(id))
		b.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed and e.double_click: _apprendre())
		b.mouse_entered.connect(func(): bulle(b, _resume(id)))
		b.mouse_exited.connect(func(): bulle_non(b))
		_arbre.add_child(b)
		_n[id] = b
	_choisir(args.get("id", choisi if choisi != "" else "s_robuste"))
func _ranger() -> void:
	var z := _arbre.size
	_pas = Vector2(z.x / 15.8, (z.y - 78) / 5.0)
	var r := minf(_pas.x * .66, _pas.y * .58)
	for id in _n:
		_n[id].size = Vector2(r, r)
		_n[id].position = _centre(id) - Vector2(r, r) * .5
func _centre(id: String) -> Vector2:
	var s: Dictionary = Data.skills[id]
	var b: int = W.BRANCHES.keys().find(s.b)
	return Vector2((b * 3.2 + s.pos[0] + .5) * _pas.x, _arbre.size.y - 66 - (s.pos[1] + .5) * _pas.y)
func _resume(id: String) -> Array:
	var s: Dictionary = Data.skills[id]
	return [[s.n, 21, "accent"], [s.d, 16, "encre"], ["Rang %d/%d" % [Game.player.skills.get(id, 0), int(s.max)], 15, "doux"]]
func _choisir(id: String) -> void:
	choisi = id
	_maj_detail()
	_arbre.queue_redraw()
func _maj_detail() -> void:
	if _detail == null or Game.player == null:
		return
	var p := Game.player
	var s: Dictionary = Data.skills[choisi]
	var rg: int = p.skills.get(choisi, 0)
	W.vider(_detail)
	var h := W.hb(8)
	h.add_child(W.img(W.BRANCHES[s.b][1], 20, "doux"))
	h.add_child(W.txt(W.BRANCHES[s.b][0], 16, "doux"))
	_detail.add_child(h)
	var ti := W.para(s.n, 28, "accent")
	ti.add_theme_font_override("font", Peau.police(true))
	ti.add_theme_font_size_override("font_size", Peau.px(26, true))
	_detail.add_child(ti)
	_detail.add_child(W.para(s.d, 18))
	_detail.add_child(W.toile(Vector2(10, 22), func(t: Control): for k in int(s.max): _pastille(t.get_canvas_item(), Vector2(12 + k * 27, 11), k < rg)))
	if s.fx.size(): # effet actuel et suivant
		for k in s.fx:
			_detail.add_child(W.txt("Maintenant : %s" % _effet(k, s.fx[k] * rg), 16, "doux"))
			if rg < int(s.max):
				_detail.add_child(W.txt("Au rang %d : %s" % [rg + 1, _effet(k, s.fx[k] * (rg + 1))], 16, "bien"))
	var u := Data.recipes.filter(func(r): return r.skill == choisi)
	if u:
		_detail.add_child(W.txt("Recettes débloquées", 16, "doux"))
		var g := HFlowContainer.new()
		_detail.add_child(g)
		for r in u:
			var t := W.img_objet(r.out, 40)
			t.mouse_filter = MOUSE_FILTER_STOP
			t.mouse_entered.connect(func(): bulle(t, W.infos(r.out)))
			t.mouse_exited.connect(func(): bulle_non(t))
			g.add_child(t)
	_detail.add_child(W.esp())
	for e in [["Niveau %d" % int(s.lv), p.level >= int(s.lv)], ["%d point%s" % [int(s.cost), "s" if s.cost > 1 else ""], p.points >= int(s.cost)]] + s.req.map(func(r): return [Data.skills[r].n, p.skills.get(r, 0) > 0]):
		if rg >= int(s.max):
			break
		var l := W.hb(6)
		l.add_child(W.img("coche" if e[1] else "croix", 18, "bien" if e[1] else "mal"))
		l.add_child(W.txt(e[0], 16, "encre" if e[1] else "mal"))
		_detail.add_child(l)
	var b := W.btn("Rang maximum" if rg >= int(s.max) else "Apprendre", _apprendre, "coche" if rg >= int(s.max) else "plus", "", 20)
	b.disabled = not p.can_learn(choisi)
	_detail.add_child(b)
static func _pastille(ci: RID, o: Vector2, on: bool) -> void:
	Peau.disque(ci, o, 10, Peau.col("encre"))
	Peau.disque(ci, o, 7.5, Peau.col("barre") if on else Peau.col("sur").lerp(Peau.col("encre"), .25))
static func _effet(k: String, v: float) -> String:
	match k:
		"hp":
			return "%+d points de vie" % roundi(v)
		"leech":
			return "%d points de vie par proie" % roundi(v)
		"regen":
			return "régénération ×%d" % roundi(1 + v)
		"tame":
			return "danger %d et moins" % roundi(1 + v)
		"pack":
			return "%d compagnons actifs" % roundi(2 + v)
		"pet_regen":
			return "guérison ×%d" % roundi(1 + v)
	return "%+d %% %s" % [roundi(v * 100), {"stam": "d'endurance", "need": "de faim et de soif", "stealth": "de distance de repérage", "breath": "de souffle", "speed": "de vitesse", "dmg": "de dégâts", "crit": "de coups critiques", "bow": "de dégâts à l'arc", "loot": "de butin", "alpha": "contre les alphas", "harvest": "de récolte", "grow": "de vitesse de pousse", "sell": "au prix de vente", "gather": "de ressources", "wear": "d'usure", "build": "de solidité", "craft": "de vitesse de fabrication", "trust": "de confiance", "pet_dmg": "de dégâts", "pet_hp": "de vie", "ride": "de vitesse"}.get(k, "")]
func _apprendre() -> void:
	if not Game.player.learn(choisi):
		Sfx.play("clic", -6, .6)
		return
	var c := _centre(choisi)
	for i in 34:
		var v := Vector2.from_angle(randf() * TAU) * randf_range(60, 260)
		_eclats.append([c, v, randf_range(.5, 1.0), randf_range(2, 5)])
	var b: Control = _n[choisi]
	b.pivot_offset = b.size * .5
	b.scale = Vector2.ONE * 1.35
	create_tween().tween_property(b, "scale", Vector2.ONE, .5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	maj()
func maj() -> void:
	if Game.player == null:
		return
	_pts.text = "%d point%s à dépenser" % [Game.player.points, "s" if Game.player.points > 1 else ""]
	_maj_detail()
	_arbre.queue_redraw()
func _process(dt: float) -> void:
	super(dt)
	_t += dt
	for e in _eclats:
		e[0] += e[1] * dt
		e[1] *= 1 - 3 * dt
		e[1].y += 260 * dt
		e[2] -= dt
	_eclats = _eclats.filter(func(e): return e[2] > 0)
	_arbre.queue_redraw()
func _courbe(a: Vector2, b: Vector2) -> PackedVector2Array:
	var p := PackedVector2Array()
	var h := (a.y - b.y) * .55
	for i in 15:
		p.append(a.bezier_interpolate(a - Vector2(0, h), b + Vector2(0, h), b, i / 14.0))
	return p
func _dessine() -> void:
	var ci := _arbre.get_canvas_item()
	var p := Game.player
	var z := _arbre.size
	var br: Array = W.BRANCHES.keys()
	var P := Peau.P()
	var haut := Rect2(Vector2(0, 0), Vector2(z.x, z.y - 50))
	P.fond_arbre(ci, haut, _t)
	for b in br.size(): # pied de chaque branche : nom, points investis, racines
		var x := (b * 3.2 + 1.5) * _pas.x
		var n := 0
		var tot := 0
		for id in Data.skills:
			if Data.skills[id].b == br[b]:
				n += p.skills.get(id, 0)
				tot += int(Data.skills[id].max)
		var t := "%d/%d" % [n, tot]
		var w := Peau.largeur(W.BRANCHES[br[b]][0], 24, true)
		if _pas.x < 50: # grande interface sur petit ecran : le compte passe dessous
			Peau.texte(ci, Vector2(x, z.y - 26), W.BRANCHES[br[b]][0], 17, Peau.col("encre"), 1, true)
			Peau.texte(ci, Vector2(x, z.y - 6), t, 15, Peau.col("doux"), 1)
		else:
			Peau.icone(ci, W.BRANCHES[br[b]][1], Rect2(x - w * .5 - 44, z.y - 36, 24, 24), Peau.col("encre"))
			Peau.texte(ci, Vector2(x - 12, z.y - 15), W.BRANCHES[br[b]][0], 24, Peau.col("encre"), 1, true)
			Peau.texte(ci, Vector2(x + w * .5 - 2, z.y - 16), t, 15, Peau.col("doux"))
		for id in Data.skills:
			if Data.skills[id].b == br[b] and Data.skills[id].req.is_empty():
				var c := _centre(id)
				P.lien(ci, _courbe(Vector2(lerpf(x, c.x, .35), haut.end.y - 4), c), 2 if p.skills.get(id, 0) > 0 else 1 if p.level >= int(Data.skills[id].lv) else 0, b, _t)
	for id in Data.skills:
		for r in Data.skills[id].req:
			var on: bool = p.skills.get(r, 0) > 0
			var fait: bool = on and p.skills.get(id, 0) > 0
			var c := _courbe(_centre(r), _centre(id))
			P.lien(ci, c, 2 if fait else 1 if on else 0, br.find(Data.skills[id].b), _t)
			if on and not fait and Peau.s.id != "lignes": # la seve monte vers ce qui peut s'ouvrir
				var f := fposmod(_t * .5, 1.0) * 14
				var i := int(f)
				Peau.disque(ci, c[i].lerp(c[mini(i + 1, 14)], f - i), 4.2, Peau.col("barre"))
	for id in _n:
		_noeud(ci, id, P)
	for e in _eclats:
		Peau.disque(ci, e[0], e[3], Color(Peau.col("barre"), minf(1, e[2] * 2)))
func _noeud(ci: RID, id: String, P: GDScript) -> void:
	var p := Game.player
	var s: Dictionary = Data.skills[id]
	var rg: int = p.skills.get(id, 0)
	var b: Control = _n[id]
	var q := b.size.x * b.scale.x
	var c := _centre(id)
	var r := Rect2(c - Vector2(q, q) * .5, Vector2(q, q))
	var peut: bool = p.can_learn(id)
	var ouvert: bool = p.level >= int(s.lv) and s.req.all(func(x): return p.skills.get(x, 0) > 0)
	var e := 2 if rg > 0 else 0 if ouvert else 3
	if peut:
		var f := fposmod(_t * .8 + c.x * .003, 1.0)
		Peau.tracer(ci, Peau.rond(c, q * .56 + f * 13, 30), Color(Peau.col("barre"), .85 * (1 - f)), 2.6)
	var cc: Color = P.noeud(ci, r, e, W.BRANCHES.keys().find(s.b), peut, id == choisi)
	var d := q * .23 if Peau.s.id != "sachets" else q * .27
	var dy: float = -q * .12 if Peau.s.id == "archipel" else q * .06 if Peau.s.id == "sachets" else 0.0
	Peau.icone(ci, PICTO.get(id, "xp"), Rect2(r.position + Vector2(d, d + dy), r.size - Vector2(d, d) * 2), cc)
	if id == choisi:
		Peau.tracer(ci, Peau.rond(c, q * .62, 30), Color(0, 0, 0, .55), 6.0)
		Peau.tracer(ci, Peau.rond(c, q * .62, 30), Color.WHITE if Peau.s.id != "balise" else Color("#1c2a12"), 3.0)
	var y := r.end.y + 13 # etiquette lisible sur n'importe quel fond : rangs ou niveau requis
	if e == 3:
		Peau.icone(ci, "cadenas", Rect2(r.end.x - q * .3, r.end.y - q * .32, q * .3, q * .3), cc)
		if p.level < int(s.lv):
			_etiquette(ci, Vector2(c.x, y), ("%d" if _pas.x < 50 else "Niv. %d") % int(s.lv))
	elif int(s.max) > 1:
		_etiquette(ci, Vector2(c.x, y), "%d/%d" % [rg, int(s.max)])
	elif rg == 0:
		_etiquette(ci, Vector2(c.x, y), "%d pt" % int(s.cost))
func _etiquette(ci: RID, o: Vector2, t: String) -> void:
	var w := Peau.largeur(t, 13) + 14
	var r := Rect2(o.x - w * .5, o.y - 9, w, 18)
	var f := Peau.col("encre")
	var n := Peau.col("sur") if f.get_luminance() < .5 else Color("#16131f")
	if f.get_luminance() > .5:
		f = n
		n = Peau.col("encre")
	Peau.remplir(ci, Peau.rr(r, 5 if Peau.s.id != "lignes" else 0), Color(f, .92))
	Peau.texte(ci, Vector2(o.x, o.y + 5), t, 13, n, 1)
