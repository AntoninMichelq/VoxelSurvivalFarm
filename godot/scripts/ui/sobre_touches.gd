extends RefCounted
## Les touches du jeu, rangees par usage : reglages et aide montrent les memes groupes.
const COLONNES := [[["Se déplacer", ["avancer", "reculer", "gauche", "droite", "sauter", "courir", "accroupir", "vue"]], ["Compagnons", ["siffler", "compagnons"]]],
	[["Agir", ["attaquer", "utiliser", "interagir", "jeter", "discuter"]], ["Écrans", ["inventaire", "competences", "carte", "journal", "carnet", "construire"]]],
	[["Construire", ["tourner", "copier", "annuler", "aimant", "demolir"]], ["Marteau", ["marteau", "ameliorer", "deplacer", "peindre", "reparer_tout"]]]]
const NOMS := {"attaquer": "Attaquer, utiliser", "utiliser": "Viser, parer", "accroupir": "S'accroupir, plonger", "sauter": "Sauter, remonter", "gauche": "Gauche", "droite": "Droite", "vue": "Changer de vue", "inventaire": "Sac et fabrication", "competences": "Arbre", "carte": "Carte", "construire": "Pièces à construire", "siffler": "Siffler, ordonner", "compagnons": "Voir la liste", "tourner": "Tourner la pièce", "copier": "Copier la pièce visée", "annuler": "Annuler la pose", "aimant": "Aimant", "demolir": "Démolir (maintenir)", "marteau": "Prendre le marteau", "ameliorer": "Améliorer", "deplacer": "Déplacer", "peindre": "Peindre", "reparer_tout": "Réparer autour"}
static func nom(a: String) -> String:
	return NOMS.get(a, Settings.KEYS[a][0])
## [[titre, [action...]]...] par colonne ; une action ajoutee plus tard au jeu tombe dans « Autres ».
static func colonnes() -> Array:
	var reste := Settings.KEYS.keys()
	var o := []
	for c in COLONNES:
		var l := []
		for g in c:
			var k: Array = g[1].filter(func(a): return Settings.KEYS.has(a))
			for a in k:
				reste.erase(a)
			l.append([g[0], k])
		o.append(l)
	if reste:
		o[0].append(["Autres", reste])
	return o
