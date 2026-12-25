extends RefCounted
## Contenu du tutoriel : chapitres et missions. {action} est remplace par la touche actuelle du joueur.
## Une mission n'est jamais l'un des 25 objectifs (data/quests.json) : les objectifs disent quoi faire ensuite, les missions apprennent un geste.
## chapitre : n nom, ic icones, t texte, k touches [action, ce qu'elle fait], m missions.
## mission : [id, texte court (aussi sous l'heure), comment faire, icone, quantite, experience]
const PIECES := 20 ## prime d'un chapitre termine
const L := {
	"pas": {"n": "Premiers pas", "ic": ["torche", "baies", "gourde"],
		"t": "Tu es seul, avec une torche, une gourde et quelques baies. Tout ce qu'il te faut pousse ou traîne autour de toi. Regarde, marche, ramasse. Quand tu es prêt, tes objectifs prennent la suite.",
		"k": [["interagir", "Ramasser, ouvrir, parler"], ["attaquer", "Frapper, utiliser"], ["courir", "Courir"], ["sauter", "Sauter"], ["inventaire", "Sac et fabrication"], ["carte", "Carte"], ["vue", "Changer de vue"]],
		"m": [["courir", "Cours sur 40 m avec {courir}", "Courir use ton endurance. Marche un peu pour la retrouver.", "gallimimus", 40, 10],
			["sac", "Ouvre ton sac avec {inventaire}", "Tes objets et les recettes sont au même endroit.", "cuir", 1, 10],
			["torche", "Prends ta torche en main", "Les touches 1 à 9 ou la molette choisissent un objet de la barre.", "torche", 1, 10],
			["cueillir", "Cueille 3 plantes avec {interagir}", "Buissons, herbes hautes et champignons se cueillent à la main.", "fibre", 3, 10],
			["vue", "Change de vue avec {vue}", "De près, tu vises mieux. De loin, tu vois ce qui arrive derrière toi.", "statue_raptor", 1, 10],
			["repere", "Pose un repère sur la carte ({carte})", "Clique sur la carte. La boussole montre ensuite la direction.", "panneau", 1, 10]]},
	"survivre": {"n": "Survivre", "ic": ["feu_camp", "gourde", "lit"],
		"t": "Surveille ta faim, ta soif et la température. Si l'une d'elles devient rouge, ta vie ne remonte plus, puis elle baisse. Un feu, un toit et un lit suffisent pour passer la nuit. Si tu meurs, ton sac reste sur place.",
		"k": [["interagir", "Boire, dormir, nourrir le feu"], ["attaquer", "Manger, se soigner (maintenir)"], ["inventaire", "Voir tes vêtements"], ["jeter", "Jeter un objet"]],
		"m": [["boire", "Bois de l'eau douce, ou remplis ta gourde", "Vise un lac ou une rivière, puis {interagir}. L'eau de mer ne se boit pas.", "gourde", 1, 15],
			["feu", "Remets du bois dans un feu", "Un feu s'éteint au bout de quelques heures. Vise-le avec du bois en main et clique.", "feu_camp", 1, 15],
			["vetement", "Mets un vêtement", "Le cuir arrête une partie des coups. Un manteau tient chaud.", "plastron_cuir", 1, 20],
			["bandage", "Soigne-toi avec un bandage", "5 fibres en donnent 2. Prends-le en main et maintiens {attaquer}.", "bandage", 1, 15],
			["lit", "Fais d'un lit ton point de retour", "Pose un lit, vise-le, puis {interagir}. Tu y reviendras si tu meurs.", "lit", 1, 20],
			["dormir", "Dors jusqu'au matin", "Couche-toi dans un lit quand il fait nuit. Un coup te réveille.", "tapis", 1, 25]]},
	"combat": {"n": "Se battre", "ic": ["velociraptor", "lance_pierre", "arc"],
		"t": "Un dinosaure attaque dès qu'il te voit. Il prend toujours son élan avant de mordre : c'est le moment de faire un pas de côté. Rester caché vaut souvent mieux que se battre.",
		"k": [["accroupir", "S'accroupir, se cacher"], ["utiliser", "Parer, viser à l'arc"], ["attaquer", "Frapper, tendre l'arc"], ["courir", "Fuir"], ["gauche", "Pas de côté à gauche"], ["droite", "Pas de côté à droite"]],
		"m": [["accroupi", "Avance accroupi sur 15 m avec {accroupir}", "Accroupi, on te repère deux fois moins loin. Encore mieux dans les hautes herbes.", "velociraptor", 15, 15],
			["esquive", "Esquive une attaque d'un pas de côté", "Quand la bête se jette sur toi, pars à gauche ou à droite, jamais en arrière.", "griffe", 1, 30],
			["garde", "Pare un coup avec {utiliser}", "Garde une arme ou un outil en main et fais face. Il n'y a pas de bouclier : ton arme pare.", "epee_cuivre", 1, 25],
			["arc", "Touche une bête avec une flèche", "Maintiens {attaquer} pour tendre l'arc, relâche pour tirer.", "arc", 1, 25],
			["semer", "Sème un dinosaure qui te chasse", "Mets des arbres ou une porte entre vous. Il finit par abandonner.", "dryosaure", 1, 30]]},
	"ferme": {"n": "Cultiver", "ic": ["graine_carotte", "arrosoir", "citrouille"],
		"t": "Laboure, plante, arrose, attends. Une terre sèche fait mal pousser, puis la plante meurt. Bien soignée, elle donne une meilleure récolte, qui se vend plus cher. Chaque culture préfère un climat.",
		"k": [["attaquer", "Labourer, planter, arroser"], ["interagir", "Récolter, désherber"]],
		"m": [["arroser", "Arrose 6 parcelles", "L'arrosoir se fabrique à l'établi avec « Main verte ». Il se remplit dans l'eau douce.", "arrosoir", 6, 20],
			["desherber", "Arrache les mauvaises herbes d'une parcelle", "Elles poussent avec les jours. Vise la parcelle, puis {interagir}.", "fibre", 1, 20],
			["compost", "Enrichis une parcelle avec du compost", "Le composteur change les fibres et les restes en engrais.", "compost", 1, 25],
			["epouvantail", "Pose un épouvantail près d'un champ", "Il éloigne les corbeaux et les dinosaures.", "epouvantail", 1, 25],
			["acheter", "Achète quelque chose au comptoir", "Le comptoir vend des graines que tu ne trouveras pas toutes dehors.", "comptoir", 1, 20]]},
	"construire": {"n": "Construire", "ic": ["mur_bois", "coffre", "marteau_chantier"],
		"t": "Choisis une pièce, vise, clique. Les pièces s'aimantent entre elles. Les matériaux viennent de ton sac et des coffres proches. Avec le marteau, tu répares et tu améliores ce qui est déjà bâti.",
		"k": [["construire", "Choisir une pièce"], ["tourner", "Tourner la pièce"], ["marteau", "Prendre le marteau"], ["ameliorer", "Améliorer"], ["demolir", "Démolir (maintenir)"], ["annuler", "Annuler la pose"], ["utiliser", "Quitter"]],
		"m": [["tourner", "Tourne une pièce, puis pose-la", "{tourner} ou la molette, avant de cliquer.", "escalier_bois", 1, 20],
			["porte", "Ouvre puis ferme une porte", "Vise-la, puis {interagir}. Une porte restée ouverte laisse entrer les dinosaures.", "mur_porte", 2, 15],
			["coffre", "Range quelque chose dans un coffre", "Ce qui est rangé reste à l'abri si tu meurs.", "coffre", 1, 15],
			["reparer", "Répare une pièce abîmée", "{marteau} prend le marteau. Vise la pièce, puis clique.", "marteau_chantier", 1, 25],
			["ameliorer", "Améliore une pièce au marteau", "Bois, pierre, brique, puis fer. Vise la pièce, puis {ameliorer}.", "mur_pierre", 1, 30],
			["demolir", "Démolis une pièce", "Maintiens {demolir}. Tu récupères les matériaux.", "trappe_bois", 1, 15]]},
	"eau": {"n": "Pêcher et nager", "ic": ["canne", "radeau", "thon"],
		"t": "Tu nages dès que l'eau est profonde. Sous l'eau, surveille ton souffle. La mer cache des bêtes énormes : reste près du bord au début. À la pêche, garde le trait dans la zone claire.",
		"k": [["sauter", "Remonter"], ["accroupir", "Plonger"], ["courir", "Nager vite"], ["attaquer", "Lancer, ferrer, tirer"], ["interagir", "Monter sur le radeau"]],
		"m": [["nager", "Nage sur 50 m", "Nager vite use ton endurance. L'eau te refroidit.", "saumon", 50, 15],
			["plonger", "Reste 5 secondes sous l'eau avec {accroupir}", "Ton souffle dure environ 28 secondes. {sauter} pour remonter.", "masque_plongee", 5, 15],
			["pecher", "Attrape un poisson à la ligne", "Clique quand ça mord, puis clique par à-coups pour garder le trait dans la zone claire.", "canne", 1, 30],
			["griller", "Mange un poisson grillé", "Grille-le sur un feu de camp.", "poisson_cuit", 1, 20],
			["radeau", "Embarque sur un radeau", "« Marin » débloque le radeau. Pose-le sur l'eau, vise-le, puis {interagir}.", "radeau", 1, 30]]},
	"betes": {"n": "Apprivoiser et monter", "ic": ["dodo", "sifflet", "selle"],
		"t": "Une bête nourrie finit par te suivre. Commence par un dodo : approche doucement, des baies en main. Les bêtes féroces, il faut d'abord les retenir ou les endormir. Avec une selle, les plus grandes se montent.",
		"k": [["interagir", "Nourrir, seller, monter"], ["siffler", "Suivre ou rester"], ["compagnons", "Voir tes compagnons"], ["attaquer", "En selle : attaquer"], ["utiliser", "En selle : coup spécial"]],
		"m": [["nourrir", "Donne à manger à une bête sauvage", "Vise-la, son aliment en main, puis {interagir}. Son préféré compte double.", "baies", 1, 20],
			["sifflet", "Fabrique un sifflet d'os", "Il faut 2 os et 1 corde.", "sifflet", 1, 15],
			["rappel", "Siffle tes compagnons avec {siffler}", "Un coup de sifflet : ils te suivent, ou ils attendent ici.", "microraptor", 1, 15],
			["ordre", "Donne un ordre : garder, attaquer ou libre", "Maintiens {siffler}, choisis avec la souris, puis relâche.", "utahraptor", 1, 25],
			["selle", "Pose une selle sur un compagnon", "« Sellier » débloque la selle. Prends-la en main, vise la bête, puis {interagir}.", "selle", 1, 30],
			["soigner", "Nourris ou soigne un compagnon", "Prends un repas ou un bandage, vise-le, puis {interagir}.", "ration_verte", 1, 15]]},
	"progres": {"n": "Progresser", "ic": ["pioche_cuivre", "enclume", "lingot_cuivre"],
		"t": "Tout ce que tu fais donne de l'expérience. Chaque niveau donne un point pour l'arbre de compétences. Le cuivre, puis le fer, donnent des outils plus rapides et ouvrent de nouveaux filons.",
		"k": [["competences", "Arbre de compétences"], ["journal", "Objectifs et bestiaire"], ["inventaire", "Recettes"]],
		"m": [["niveau", "Atteins le niveau 5", "Construire, cultiver, pêcher et chasser font tous progresser.", "ambre", 5, 25],
			["savoirs", "Apprends 5 compétences", "Ouvre l'arbre avec {competences}. Rien ne presse : un point ne se perd pas.", "bibliotheque", 5, 25],
			["bestiaire", "Regarde une fiche du bestiaire", "Ouvre {journal}, puis « Bestiaire ». Chaque bête y a ses habitudes et son butin.", "oeuf_dino", 1, 10],
			["forge", "Pose une forge", "« Fondeur » la débloque. Il faut des lingots de cuivre, donc un fourneau.", "enclume", 1, 30],
			["cuivre", "Fabrique un outil en cuivre", "Une pioche en cuivre entame le fer.", "pioche_cuivre", 1, 30],
			["commande", "Honore une commande au comptoir", "Chaque jour, des clients demandent un produit précis et paient mieux.", "pain", 1, 25]]},
	"amis": {"n": "Jouer à plusieurs", "ic": ["banniere", "radeau", "ragout"],
		"t": "Dans le menu, « Multijoueur » héberge ta partie ou rejoint celle d'un ami. Sur le même réseau, elle s'affiche toute seule. Sinon, donne ton adresse. Chacun garde son sac, son niveau et ses missions.",
		"k": [["discuter", "Écrire un message"], ["jeter", "Donner un objet"], ["interagir", "Relever un ami (maintenir)"], ["carte", "Voir où ils sont"]],
		"m": [["ensemble", "Joue avec un ami dans la même partie", "Il faut la même version du jeu. Vous pouvez être huit.", "banniere", 1, 20],
			["message", "Envoie un message avec {discuter}", "Tout le monde le lit, même au loin.", "panneau", 1, 10],
			["donner", "Donne un objet à un ami", "Prends l'objet en main et jette-le avec {jeter}. Ton ami le ramasse.", "viande_cuite", 1, 15],
			["relever", "Relève un ami à terre", "Reste près de lui et maintiens {interagir} trois secondes.", "elixir", 1, 40],
			["nuit", "Passe une nuit tous ensemble", "La nuit passe quand tout le monde est couché.", "lit", 1, 30]]},
}
## Conseils donnes une seule fois, au bon moment.
const CONSEILS := {
	"faim": "Tu commences à avoir faim. Mange des baies, ou grille de la viande sur un feu.",
	"soif": "Tu commences à avoir soif. Bois ta gourde, puis remplis-la dans un lac ou une rivière.",
	"nuit": "La nuit arrive. Reste près d'un feu, ou dors dans un lit.",
	"vu": "Un dinosaure t'a vu. Quand il se jette sur toi, fais un pas de côté.",
	"outil": "Les outils s'usent. Garde de quoi en refaire un dans ton sac.",
	"plein": "Un coffre garde ce qui ne te sert pas tout de suite.",
	"froid": "Le froid finit par blesser. Approche-toi d'un feu, entre sous un toit ou couvre-toi.",
	"chaud": "La chaleur donne soif. Va dans l'eau ou sous un toit.",
	"mort": "Ton sac est resté là où tu es tombé. La boussole et la carte ({carte}) te guident.",
}
static func mission(id: String) -> Array: ## vide si elle n'existe pas (ancienne sauvegarde)
	for c in L.values():
		for m in c.m:
			if m[0] == id: return m
	return []
static func chapitre(id: String) -> String:
	for c in L: if L[c].m.any(func(m): return m[0] == id): return c
	return ""
## « avec {courir} » -> « avec Maj », « avec le clic droit »
static func dit(t: String) -> String:
	for a in Settings.KEYS:
		if t.contains("{%s}" % a):
			var k := Settings.key_name(a); var m := "le " + k.to_lower() if k.begins_with("Clic") else k
			t = (m.left(1).to_upper() + m.substr(1) + t.substr(a.length() + 2)) if t.begins_with("{%s}" % a) else t
			t = t.replace("{%s}" % a, m)
	return t
