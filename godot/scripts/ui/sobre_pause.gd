extends "res://scripts/ui/fenetre.gd"
## Pause, en petite fenetre. En solo le jeu s'arrete ; a plusieurs le monde continue.
const El := preload("res://scripts/ui/sobre_el.gd")
const So := preload("res://scripts/ui/sobre.gd")
const Multi := preload("res://scripts/ui/sobre_multi.gd")
var _l: VBoxContainer
func _regler() -> void:
	nom = "pause"
	petite = true
func _construire() -> void:
	corps.custom_minimum_size.x = 352
	corps.add_theme_constant_override("separation", 10)
	corps.add_child(El.txt("Pause", 28, So.ENCRE, 600))
	corps.add_child(_info("Jour %d, %s. Difficulté : %s." % [Game.day, W.heure(Game.time), W.DIFFICULTES[clampi(int(Settings.v.difficulte), 0, 3)][0].to_lower()]))
	var r := El.btn("Reprendre", fermer, true)
	corps.add_child(r)
	r.grab_focus.call_deferred(true)
	corps.add_child(El.btn("Réglages", func(): hud.ouvrir("reglages")))
	if not Game.player.dead:
		corps.add_child(El.btn("Tutoriel", func(): hud.ouvrir("carnet")))
	corps.add_child(El.btn("Aide", func(): hud.ouvrir("aide")))
	var s := El.btn("Enregistrer", func(): pass)
	s.pressed.connect(func():
		s.text = "Partie enregistrée" if Save.write() else "L'enregistrement a échoué"
		await get_tree().create_timer(2.5).timeout
		if is_instance_valid(s):
			s.text = "Enregistrer")
	corps.add_child(s)
	for e in [["Menu principal", false], ["Quitter le jeu", true]]:
		corps.add_child(El.btn(e[0], func(): if not hud.quitter(e[1]): _echec()))
	_l = W.vb(6)
	corps.add_child(_l)
	Net.joined.connect(_amis)
	Net.left.connect(_amis)
	maj()
func _amis(_id: int) -> void:
	maj()
func _echec() -> void:
	W.vider(_l)
	_l.add_child(El.para("La partie n'a pas pu être enregistrée : le disque est peut-être plein. Appuie encore pour quitter sans enregistrer.", 352, 18, So.DANGER))
	_caler()
static func _info(t: String) -> Label:
	return El.para(t, 352, 18)
func maj() -> void:
	if _l == null:
		return
	W.vider(_l)
	if not Net.online:
		_l.add_child(_info("Graine du monde : %d" % Game.seed_))
		return
	_l.add_child(El.trait_())
	_l.add_child(_info("Le monde continue pendant la pause."))
	for id in Net.players:
		_l.add_child(El.txt(So.court(str(Net.players[id].nom), 19, 270, 600) + (" (hôte)" if id == 1 else ""), 19, So.ENCRE, 600))
	if Net.is_host():
		var a: String = Multi.adresse()
		_l.add_child(_info("Tes amis te rejoignent avec l'adresse %s." % a if a != "" else "Aucun réseau trouvé : tes amis ne peuvent pas te rejoindre."))
	if is_node_ready(): # un ami arrive ou part : la fenetre se recentre
		_caler()
