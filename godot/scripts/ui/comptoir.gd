extends "res://scripts/ui/fenetre.gd"
## Comptoir : vendre, acheter, commandes du jour (Game.structures.market).
var _v: VBoxContainer
var _a: VBoxContainer
var _c: VBoxContainer
var _or: Label
var _ren: Label
var _sale := false
func _regler() -> void:
	nom = "comptoir"
	titre = "Comptoir"
	icone = "panier"
	taille = Vector2(1460, 780)
func _construire() -> void:
	_or = W.txt("", 24, "titre")
	tete.add_child(W.img("or", 26, "titre"))
	tete.move_child(tete.get_child(-1), 3)
	tete.add_child(_or)
	tete.move_child(_or, 4)
	var h := W.hb(18)
	corps.add_child(W.plein(h))
	_v = W.vb(4)
	_a = W.vb(4)
	_c = W.vb(8)
	for e in [[_v, "Vendre", "or"], [_a, "Acheter", "panier"], [_c, "Commandes du jour", "parchemin"]]:
		h.add_child(W.plein(W.carte(W.defile(e[0]), e[1], e[2])))
	_ren = W.txt("", 16, "doux")
	corps.add_child(_ren)
	Game.structures.market_changed.connect(func(): _sale = true)
	Game.structures.removed.connect(func(i): if i == args.get("id", 0) and is_inside_tree(): fermer()) # demoli pendant qu'on commerce
func maj() -> void:
	_sale = true
func _process(dt: float) -> void:
	super(dt)
	if _sale:
		_sale = false
		_remplir()
func _remplir() -> void:
	var m = Game.structures.market
	var d: Dictionary = m.shop()
	_or.text = W.nb(Game.player.gold)
	_ren.text = "Les prix et les commandes changent dans %s. Vendre beaucoup d'un même produit fait baisser son prix." % W.duree(d.renew * Game.DAY_SECONDS / 24.0)
	for c in [_v, _a, _c]:
		W.vider(c)
	if d.sell.is_empty():
		_v.add_child(W.para("Rien à vendre dans ton sac. Rapporte des récoltes, de la viande ou des minerais.", 16, "doux"))
	d.sell.sort_custom(func(a, b): return a.price * a.n > b.price * b.n)
	for e in d.sell:
		var l := _ligne(e.id, "%s ×%d" % [Data.item_name(e.id), e.n])
		var t := W.hb(5)
		var up: bool = e.trend >= 1.12
		var bas: bool = e.trend <= .88
		t.add_child(W.txt("%d pièce%s" % [e.price, "s" if e.price > 1 else ""], 15, "bien" if up else "mal" if bas else "doux"))
		if up or bas:
			t.add_child(W.txt("prix haut" if up else "prix bas", 14, "bien" if up else "mal"))
		l.get_meta("v").add_child(t)
		for n in [1, 10, e.n]:
			if n == e.n or n < e.n:
				l.add_child(W.btn("Tout" if n == e.n and n != 1 else str(n), func(): m.sell(e.id, n), "", "", 15))
				if n == e.n:
					break
		_v.add_child(l)
	for e in d.buy:
		var l := _ligne(e.id, e.n)
		var v: VBoxContainer = l.get_meta("v")
		v.add_child(W.para(e.why if e.why != "" else (e.desc if e.desc != "" else "Reste %d" % e.left), 14, "mal" if e.why != "" else "doux"))
		var b := W.btn("%d" % e.price, func(): m.buy(e.id, 1), "or", "", 16)
		b.disabled = not e.ok
		b.size_flags_vertical = SIZE_SHRINK_CENTER
		l.add_child(b)
		_a.add_child(l)
	for e in d.orders:
		var v := W.vb(5)
		var h := W.hb(8)
		h.add_child(W.img_objet(e.id, 44))
		var w := W.vb(0)
		h.add_child(W.plein(w))
		w.add_child(W.txt(e.who, 19, "accent", true))
		w.add_child(W.para("%d × %s" % [e.n, Data.item_name(e.id)], 17))
		v.add_child(h)
		var bo := ""
		for k in e.bonus:
			bo += " et %d × %s" % [e.bonus[k], Data.item_name(k)]
		v.add_child(W.para("Offre %d pièces, %d xp%s" % [e.gold, e.xp, bo], 15, "doux"))
		var ok: bool = e.have >= e.n and not e.done
		var b := W.btn("Livrée" if e.done else "Livrer (%d/%d)" % [mini(e.have, e.n), e.n], func(): m.deliver(e.i), "coche" if e.done else "cadeau", "", 16)
		b.disabled = not ok
		v.add_child(b)
		_c.add_child(W.carte(v))
func _ligne(id: String, n: String) -> HBoxContainer:
	var h := W.hb(7)
	var ic := W.img_objet(id, 36)
	ic.mouse_filter = MOUSE_FILTER_STOP
	ic.mouse_entered.connect(func(): if Data.items.has(id): bulle(ic, W.infos(id)))
	ic.mouse_exited.connect(func(): bulle_non(ic))
	h.add_child(ic)
	var v := W.vb(0)
	h.add_child(W.plein(v))
	v.add_child(W.para(n, 16))
	h.set_meta("v", v)
	return h
