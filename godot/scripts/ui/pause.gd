extends "res://scripts/ui/fenetre.gd"
## Pause. En solo le jeu s'arrete ; a plusieurs le monde continue.
var _l: VBoxContainer
func _regler() -> void:
	nom = "pause"
	titre = "Pause"
	icone = "horloge"
	taille = Vector2(760, 560)
	voile = .62
func _construire() -> void:
	var h := W.hb(24)
	corps.add_child(W.plein(h))
	var v := W.vb(10)
	v.custom_minimum_size.x = 300
	h.add_child(v)
	var r := W.btn("Reprendre", fermer, "fleche", "", 21)
	v.add_child(r)
	premier_focus(r)
	v.add_child(W.btn("Réglages", func(): hud.ouvrir("reglages"), "roue", "", 21))
	if not Game.player.dead:
		v.add_child(W.btn("Tutoriel", func(): hud.ouvrir("carnet"), "drapeau", "", 21))
	v.add_child(W.btn("Aide", func(): hud.ouvrir("aide"), "parchemin", "", 21))
	v.add_child(W.btn("Sauvegarder", func(): Game.toast.emit("Partie sauvegardée" if Save.write() else "La sauvegarde a échoué", "bien"), "coche", "", 21))
	v.add_child(W.btn("Menu principal", func(): hud.quitter(false), "maison", "", 21))
	v.add_child(W.btn("Quitter le jeu", func(): hud.quitter(true), "porte", "", 21))
	_l = W.vb(8)
	h.add_child(W.plein(W.carte(_l, "Partie", "drapeau")))
	maj()
func maj() -> void:
	if _l == null:
		return
	W.vider(_l)
	for e in [["Jour", str(Game.day)], ["Heure", W.heure(Game.time)], ["Graine", str(Game.seed_)], ["Difficulté", W.DIFFICULTES[clampi(int(Settings.v.difficulte), 0, 3)][0]]]:
		var x := W.hb(6)
		x.add_child(W.txt(e[0], 17, "doux"))
		x.add_child(W.esp())
		x.add_child(W.txt(e[1], 17))
		_l.add_child(x)
	if not Net.online:
		_l.add_child(W.para("Le temps est arrêté.", 16, "doux"))
		return
	_l.add_child(W.txt("Joueurs", 21, "accent", true))
	for id in Net.players:
		var x := W.hb(6)
		x.add_child(W.img("groupe", 18, "bien"))
		x.add_child(W.txt(Net.players[id].nom + (" (hôte)" if id == 1 else ""), 17))
		_l.add_child(x)
	if Net.is_host():
		var ip := Array(IP.get_local_addresses()).filter(func(a): return a.count(".") == 3 and not a.begins_with("127.") and not a.begins_with("169."))
		_l.add_child(W.para("Tes amis rejoignent avec l'adresse %s (port %d)." % [ip[0] if ip else "de ton PC", Net.PORT], 15, "doux"))
