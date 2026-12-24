extends "res://scripts/ui/fenetre.gd"
## Parties sauvegardees : reprendre, ouvrir aux amis, supprimer (en deux clics).
var menu: Node
var _v: VBoxContainer
func _regler() -> void:
	nom = "parties"
	titre = "Parties sauvegardées"
	icone = "sac"
	taille = Vector2(1080, 680)
func _construire() -> void:
	_v = W.vb(10)
	corps.add_child(W.defile(_v))
	_liste()
func _liste() -> void:
	W.vider(_v)
	var l := Save.list()
	for s in Save.abimees:
		_v.add_child(W.para("« %s » : le fichier est abîmé, impossible d'ouvrir cette partie." % s, 18, "doux"))
	if l.is_empty() and Save.abimees.is_empty():
		_v.add_child(W.para("Aucune partie pour l'instant.", 18, "doux"))
		return
	for i in l.size():
		var e: Dictionary = l[i]
		var h := W.hb(10)
		var v := W.vb(2)
		v.add_child(W.txt(e.slot, 22, "accent", true))
		v.add_child(W.txt("Jour %d, %s, niveau %d, %s" % [int(e.meta.day), W.heure(e.meta.time), int(e.niveau), W.DIFFICULTES[clampi(int(e.meta.get("difficulte", 1)), 0, 3)][0].to_lower()], 16))
		v.add_child(W.txt("Graine %d, sauvée le %s" % [int(e.meta.seed), date(e.meta.get("date", ""))], 14, "doux"))
		h.add_child(W.plein(v))
		var sup := W.btn("Supprimer", func(): pass, "", "", 16)
		sup.pressed.connect(_supprimer.bind(sup, e.slot))
		var j := W.btn("Jouer", func(): menu.charger(e.slot), "fleche", "", 18)
		for b in [sup, W.btn("Héberger", func(): menu.charger(e.slot, true), "groupe", "", 16), j]:
			b.size_flags_vertical = SIZE_SHRINK_CENTER
			h.add_child(b)
		_v.add_child(W.carte(h))
		if i == 0:
			premier_focus(j)
static func date(t: String) -> String: ## 2026-12-24 10:05:00 -> 24/12/2026 à 10 h 05
	var p := t.replace("T", " ").split(" ")
	if p.size() < 2:
		return t
	var d := p[0].split("-")
	var h := p[1].split(":")
	return "%s/%s/%s à %d h %s" % [d[2], d[1], d[0], int(h[0]), h[1]] if d.size() == 3 and h.size() >= 2 else t


func _supprimer(sup: Button, slot: String) -> void: ## deux appuis pour confirmer
	if sup.has_meta("sur"):
		Save.remove(slot)
		_liste()
		return
	sup.set_meta("sur", true)
	sup.text = "Vraiment ?"
	await get_tree().create_timer(3).timeout
	if is_instance_valid(sup):
		sup.remove_meta("sur")
		sup.text = "Supprimer"
