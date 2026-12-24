extends "res://scripts/ui/fenetre.gd"
## Aide : commandes actuelles et conseils de survie.
const CONSEILS := [["patte", "Les dinosaures attaquent dès qu'ils te voient. Accroupis-toi, reste dans les hautes herbes et évite la torche la nuit."], ["faim", "Mange, bois à l'eau douce et reste au chaud. L'eau de mer ne se boit pas."], ["maison", "Un toit protège de la pluie. Les murs retiennent les petits prédateurs, pas longtemps les grands."], ["pousse", "Laboure avec une houe, plante, arrose chaque jour. Le comptoir achète tes récoltes."], ["arbre", "Chaque niveau donne un point de compétence. Beaucoup de recettes se débloquent dans l'arbre."], ["dormir", "Dors la nuit dans un lit : tu y réapparaîtras si tu meurs."], ["epee", "Garder {utiliser} avec une arme de mêlée pare une partie des coups."], ["groupe", "À plusieurs, garde {interagir} enfoncé près d'un ami tombé pour le relever."], ["patte", "Pour apprivoiser une bête, retiens-la avec une bola ou endors-la avec des flèches soporifiques, puis donne-lui ce qu'elle aime ({interagir})."], ["groupe", "{compagnons} montre tes compagnons. Avec un sifflet, {siffler} les appelle ; maintiens pour choisir un ordre."], ["vie", "Un compagnon à terre se relève avec un bandage ou un repas, dans les trois minutes."]]
func _regler() -> void:
	nom = "aide"
	titre = "Aide"
	icone = "parchemin"
	taille = Vector2(1240, 740)
func _construire() -> void:
	var h := W.hb(20)
	corps.add_child(W.plein(h))
	var g := W.vb(5)
	for a in Settings.KEYS:
		var l := W.hb(8)
		l.add_child(W.txt(Settings.KEYS[a][0], 16))
		l.add_child(W.esp())
		l.add_child(W.txt(Settings.key_name(a), 16, "accent"))
		g.add_child(l)
	for e in [["Choisir une case de la barre", "1 à 9, molette"], ["Pause, fermer un panneau", "Échap"]]:
		var l := W.hb(8)
		l.add_child(W.txt(e[0], 16))
		l.add_child(W.esp())
		l.add_child(W.txt(e[1], 16, "accent"))
		g.add_child(l)
	var d := W.au_clavier(W.defile(g))
	h.add_child(W.plein(W.carte(d, "Commandes", "clavier")))
	var c := W.vb(12)
	for e in CONSEILS:
		var l := W.hb(12)
		l.add_child(W.img(e[0], 28, "accent"))
		l.add_child(W.para(preload("res://scripts/ui/sobre_aide.gd").touches(e[1]), 17))
		c.add_child(l)
	h.add_child(W.plein(W.carte(W.defile(c), "Conseils de survie", "feuille")))
	premier_focus(d)
