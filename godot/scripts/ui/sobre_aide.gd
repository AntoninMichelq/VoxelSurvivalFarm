extends "res://scripts/ui/sobre_ecran.gd"
## Aide : cinq sujets courts et la liste des touches. {action} est remplace par la touche actuelle.
const Touches := preload("res://scripts/ui/sobre_touches.gd")
static var page := "Débuter"
const SUJETS := {
	"Débuter": [
		["Premières minutes", "Ramasse du bois, de la pierre et des fibres. Ouvre le sac ({inventaire}) et fabrique une hache, puis une lance."],
		["Manger et boire", "Grille la viande sur un feu de camp. L'eau douce se boit, l'eau de mer non."],
		["Froid et nuit", "Un feu, un toit et des vêtements te réchauffent. Dors dans un lit : la nuit passe, et tu y réapparais si tu meurs."],
		["Argile et minerais", "L'argile se creuse à la pelle, au ras de l'eau. Une pioche en pierre suffit au cuivre et au charbon. Le fer demande une pioche en cuivre : cherche-le plus loin, dans les séquoias ou dans la plupart des taïgas et des landes."],
		["Progresser", "Chaque niveau donne un point à dépenser dans l'arbre ({competences}). Beaucoup d'outils et de pièces s'y débloquent."],
		["Si tu meurs", "Ton sac reste sur place. La carte ({carte}) montre où aller le chercher."],
		["Objectifs", "Suis-les ({journal}) : ils mènent de ta première hache à ta ferme."]],
	"Dinosaures": [
		["Être vu", "Ils attaquent dès qu'ils te voient. Avance accroupi ({accroupir}), reste dans les hautes herbes et range ta torche la nuit."],
		["Embuscade", "Certains guettent dans l'herbe, dans l'eau ou dans les arbres. Une herbe qui remue toute seule te prévient."],
		["Charge", "La bête gratte le sol, puis fonce tout droit, parfois avec tout son troupeau. Écarte-toi au dernier moment : contre un arbre ou un mur, elle reste sonnée."],
		["Prise", "Une gueule grande ouverte annonce une prise. Fais un pas de côté. Si tu es pris, frappe et saute pour te dégager."],
		["Souffle et crachat", "Certains inspirent longuement avant de souffler du feu ou du givre : passe sur leur côté. Un crachat t'aveugle quelques secondes. Si tu brûles, saute à l'eau."],
		["Queue et piétinement", "Ne reste pas derrière une bête à queue armée. Quand un géant lève la patte, saute pour éviter l'onde."],
		["Blessures", "Manger referme une plaie qui saigne et affaiblit le venin."],
		["Se défendre", "Garder {utiliser} avec une arme de mêlée pare une partie des coups. Un cri d'appel fait venir du renfort : n'attends pas qu'il arrive."]],
	"Compagnons": [
		["Approcher", "Une bête inoffensive se laisse approcher doucement, sa nourriture en main."],
		["Retenir ou endormir", "Les autres attaquent. Retiens-les avec une bola ou un piège à mâchoires, ou endors-les à l'arc avec des flèches soporifiques."],
		["Nourrir", "Vise-la, son aliment en main, puis {interagir}. Son préféré compte double, une ration quatre fois. Si elle se réveille trop tôt, elle attaque."],
		["Donner des ordres", "Avec un sifflet dans le sac, {siffler} : suis-moi ou reste ici. Maintiens pour choisir : suivre, rester, garder, attaquer, libre. Sans sifflet, parle-lui de près."],
		["Monter", "Pose sa selle, puis {interagir}. Le clic gauche attaque, le clic droit donne le coup spécial. L'arc et l'arbalète se tirent en selle."],
		["Soigner", "Un compagnon a faim : nourris-le ou bâtis une mangeoire. S'il tombe, tu as trois minutes pour le relever avec un bandage ou un repas."],
		["Les retrouver", "{compagnons} ouvre leur liste, et la carte ({carte}) montre où ils sont."]],
	"Construire": [
		["Choisir une pièce", "{construire} ouvre toutes les pièces. Choisis, vise, clique. Les matériaux viennent de ton sac et des coffres à moins de 15 m."],
		["Bien placer", "La molette ou {tourner} tourne la pièce. {aimant} coupe l'aimant, {annuler} annule la pose, {copier} reprend la pièce visée."],
		["Solidité", "Ce qui dépasse dans le vide finit par ne plus tenir. Pose des piliers, ou passe au fer : il porte le plus loin."],
		["Marteau", "{marteau} pour réparer, déplacer, peindre, ou améliorer une pièce : bois, pierre, brique, puis fer."],
		["Démolir", "Maintiens {demolir}. Tu récupères les matériaux, moins si la pièce est abîmée."],
		["Plans", "Un plan bâtit une cabane ou une tour d'un seul bloc. Tu peux enregistrer tes propres constructions."]],
	"Pièges et défenses": [
		["Palissade et pieux", "La palissade arrête les petits et ralentit les grands. Les pieux blessent ce qui s'y frotte."],
		["Piège à mâchoires", "Il blesse et retient la bête qui marche dessus, sans la tuer : dix secondes pour les petites, une seule pour un géant. De quoi la finir, ou la nourrir pour l'apprivoiser. Réarme-le avec {interagir}."],
		["Cloche d'alarme", "Elle sonne quand un dinosaure en chasse approche à moins de 45 m."],
		["Brasero", "Sa lumière tient les petits dinosaures à distance."],
		["Baliste", "Elle tire toute seule jusqu'à 32 m. Garde-la chargée en flèches."],
		["Épouvantail", "Il éloigne les dinosaures de tes champs."]],
	"Ferme et amis": [
		["Cultiver", "Laboure avec une houe, plante une graine, arrose chaque jour. Chaque culture a son climat préféré."],
		["Vendre", "Le comptoir de vente achète tes récoltes et vend des graines."],
		["Aller plus vite", "L'arroseur arrose tout seul, le composteur donne de l'engrais, la serre fait tout pousser."],
		["Jouer à plusieurs", "Dans Multijoueur, héberge ta partie. Tes amis te trouvent sur le même réseau, ou tapent ton adresse. Il faut la même version du jeu."],
		["Relever un ami", "Garde {interagir} enfoncé près de lui avant qu'il ne réapparaisse."]],
	"Touches": []}
var _zone: Control
func _regler() -> void:
	super()
	nom = "aide"
	titre = "Aide"
func _construire() -> void:
	var gr := ButtonGroup.new()
	var i := 0
	for p: String in SUJETS:
		var b := El.entree(p, _aller.bind(p), gr, page == p)
		poser(b, Rect2(64, 124 + i * 56, 220, 48))
		if page == p:
			b.grab_focus.call_deferred(true)
		i += 1
	_page()
func _aller(p: String) -> void:
	page = p
	_page()
static func touches(t: String) -> String: ## {carte} -> M
	for a in Settings.KEYS:
		if t.contains("{%s}" % a):
			var k := Settings.key_name(a)
			t = t.replace("{%s}" % a, "le " + k.to_lower() if k.begins_with("Clic") else k)
	return t.left(1).to_upper() + t.substr(1)
func _page() -> void:
	if is_instance_valid(_zone):
		_zone.queue_free()
	if page == "Touches":
		_liste_touches()
		return
	var v := W.vb(22)
	_zone = defiler(v, Rect2(352, 126, 860, 710))
	W.au_clavier(_zone)
	for e in SUJETS[page]:
		var g := W.vb(4)
		g.add_child(El.txt(e[0], 22, So.ENCRE, 600))
		g.add_child(El.para(touches(e[1]), 0, 20))
		v.add_child(g)
func _liste_touches() -> void:
	var h := W.hb(44)
	_zone = defiler(h, Rect2(352, 116, 1188, 720))
	var i := 0
	for c in Touches.colonnes():
		var v := W.vb(0)
		h.add_child(W.plein(v, true, false))
		for g in c:
			if v.get_child_count():
				v.add_child(_vide(26))
			v.add_child(El.txt(g[0], 24, So.ENCRE, 600))
			v.add_child(_vide(6))
			for a in g[1]:
				v.add_child(El.donnee(Touches.nom(a), Settings.key_name(a), 43))
		if i == 0:
			v.add_child(_vide(26))
			v.add_child(El.txt("Fixes", 24, So.ENCRE, 600))
			v.add_child(_vide(6))
			for e in [["Choisir un objet", "1 à 9, molette"], ["Pause, fermer", "Échap"]]:
				v.add_child(El.donnee(e[0], e[1], 43))
		i += 1
