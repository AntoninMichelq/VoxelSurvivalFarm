class_name Biomes extends RefCounted
## Table des biomes : famille de climat x variante x relief. Chaque combinaison a son nom, sa palette, sa flore, sa brume et ses dangers.
const PAL := 12 ## colonnes de la palette
## relief : [nom, soulevement, collines, bosses, aretes, terrasses 0..1, pas de terrasse, dunes, crevasses, piliers, largeur de crevasse, noyade 0..1, densite de flore, danger]
const RELIEFS := {
	"plaine": ["", 0.0, 3.0, 0.9, 0.0, 0.0, 6.0, 0.0, 0.0, 0.0, 0.1, 0.0, 1.0, 0],
	"vallons": ["Vallons", 2.0, 8.0, 1.8, 0.0, 0.0, 6.0, 0.0, 0.0, 0.0, 0.1, 0.0, 1.1, 0],
	"collines": ["Collines", 6.0, 17.0, 2.4, 0.0, 0.25, 4.0, 0.0, 0.0, 0.0, 0.1, 0.0, 0.95, 0],
	"plateau": ["Hauts plateaux", 17.0, 7.0, 1.4, 0.0, 0.94, 8.0, 0.0, 0.0, 0.0, 0.1, 0.0, 1.0, 0],
	"gradins": ["Gradins", 9.0, 18.0, 1.8, 0.0, 0.96, 3.0, 0.0, 0.0, 0.0, 0.1, 0.0, 0.9, 0],
	"canyon": ["Canyons", 27.0, 9.0, 2.2, 0.0, 0.93, 5.0, 0.0, 30.0, 0.0, 0.17, 0.0, 0.75, 1],
	"pics": ["Pics", 9.0, 12.0, 2.6, 62.0, 0.0, 6.0, 0.0, 0.0, 0.0, 0.1, 0.0, 0.6, 1],
	"dunes": ["Dunes", 3.0, 5.0, 0.5, 0.0, 0.0, 6.0, 9.0, 0.0, 0.0, 0.1, 0.0, 0.6, 0],
	"ilots": ["Îlots", 0.0, 7.5, 1.8, 0.0, 0.0, 4.0, 0.0, 0.0, 0.0, 0.1, 1.0, 1.1, 0],
	"crevasses": ["Crevasses", 13.0, 6.0, 1.5, 0.0, 0.3, 5.0, 0.0, 20.0, 0.0, 0.06, 0.0, 0.85, 1],
	"piliers": ["Piliers", 4.0, 5.0, 1.4, 0.0, 0.4, 4.0, 0.0, 0.0, 34.0, 0.1, 0.0, 0.9, 1],
	"etangs": ["Étangs", 0.0, 4.2, 1.2, 0.0, 0.0, 4.0, 0.0, 0.0, 0.0, 0.1, 0.72, 1.15, 0],
	# reliefs marins
	"m_large": ["", 0.0, 7.0, 2.0, 0.0, 0.0, 6.0, 0.0, 0.0, 0.0, 0.1, 0.0, 1.0, 0],
	"m_recif": ["Récifs", 6.0, 9.0, 3.6, 0.0, 0.3, 2.0, 0.0, 0.0, 6.0, 0.1, 0.0, 1.5, 0],
	"m_fosse": ["Fosses", -14.0, 8.0, 3.0, 0.0, 0.7, 6.0, 0.0, 14.0, 0.0, 0.14, 0.0, 0.5, 1],
	"m_haut": ["Hauts-fonds", 11.0, 8.0, 1.6, 0.0, 0.0, 6.0, 2.0, 0.0, 0.0, 0.1, 0.0, 1.2, 0],
	"m_aiguille": ["Aiguilles", 2.0, 8.0, 2.5, 0.0, 0.4, 4.0, 0.0, 0.0, 26.0, 0.1, 0.0, 1.0, 1],
}
## famille : clim, T 0..1, H 0..1, rare (0 commun, 1 merveille, 2 desolation, 3 mer), degres, fertile, danger, reliefs, arbres {modele:poids}, densite d'arbres, props, densite de props, herbe 0..1, hauteur d'herbe, terre, roche a, roche b, sable, fond, altitude de neige, variantes
## variante : [nom, liaison, herbe a, herbe b, herbe c, feuillage, {surcharges}] ; surcharges : a, da, p, dp, g, terre, ra, rb, sable, fond, neige, acc [type 1 semis 2 fissures 3 plaques, couleur, densite, lueur], f [couleur, densite de brume], t (degres), d (danger), hh
const F := [
["toundra", "froid", .16, .35, 0, -4, .35, 1, ["plaine", "vallons", "etangs", "plateau", "collines"], {"sapin": 1, "bouleau": 1, "mort": .3}, .05, {"herbe": 3, "rocher_mousse": 2, "rocher_a": 2, "fleur_blanche": 2, "buisson_baies": 1.5, "galet": 2, "branche": 1, "filon_charbon": .4}, .42, .62, .5, "5a4a3a", "7d8286", "5f656c", "a89d86", "6c7468", 34, [
	["Toundra rousse", "de la", "a8643a", "b98044", "8a4a34", "c2783c", {}],
	["Toundra aux lichens", "de la", "93a07a", "b7bd8c", "cfd0a4", "9aa870", {"acc": [3, "d8dcb0", .4, 0]}],
	["Toundra fleurie", "de la", "7f9a58", "98ad62", "b48cc0", "86a45c", {"p": {"fleur_blanche": 4, "fleur_bleue": 4, "fleur_rouge": 3, "herbe": 3, "galet": 1.5, "branche": 1, "rocher_mousse": 1}, "dp": .7}],
	["Toundra gelée", "de la", "a9bcc0", "c6d5d8", "8fa7ab", "9fb8b0", {"neige": 9, "t": -10, "f": ["c4d6e4", 1.5], "g": .35, "acc": [2, "bfe4f2", .3, .05]}],
	["Toundra aux mammouths", "de la", "8c8a4e", "a39a58", "71703f", "8f9a4c", {"p": {"os_geant": 1.4, "crane": 1, "herbe_haute": 4, "rocher_a": 2, "buisson_baies": 1, "branche": 1, "galet": 1}, "d": 1}]]],
["taiga", "froid", .24, .62, 0, 1, .5, 1, ["plaine", "vallons", "collines", "plateau", "pics", "crevasses"], {"sapin": 5, "pin": 2, "bouleau": .8}, .5, {"fougere": 3, "herbe": 2, "champignon": 1.4, "rocher_mousse": 2, "buisson_baies": 1.2, "souche": .8, "branche": 2, "galet": 1, "filon_charbon": .4, "filon_fer": .2}, .42, .55, .5, "4d3a2a", "6f7478", "555b61", "a39678", "5e6a5c", 40, [
	["Taïga profonde", "de la", "4c6b3a", "5d7d42", "3c5733", "5f9a55", {}],
	["Taïga argentée", "de la", "7c9584", "93aa94", "647d70", "8fc2ae", {"f": ["bccfd4", 1.6], "neige": 28}],
	["Taïga enneigée", "de la", "9fb3a8", "c9d6d2", "7f9a8c", "79a88e", {"a": {"sapin_neige": 6, "sapin": 1, "mort": .3}, "neige": 4, "t": -8, "g": .22, "f": ["d2dfea", 1.4]}],
	["Taïga d'or", "de la", "9c9a48", "b8a948", "7d7a3a", "e0c24a", {"a": {"bouleau": 5, "sapin": 2}, "acc": [1, "e8c23e", .3, 0]}],
	["Taïga noire", "de la", "39503c", "465e42", "2c3f34", "3e6a50", {"a": {"sapin": 5, "mort": 1.6}, "f": ["66757c", 3.2], "d": 1, "da": .64}],
	["Taïga aux myrtilles", "de la", "5c7a48", "6d8a4a", "5a5a8a", "6aa06a", {"p": {"buisson_baies": 6, "fougere": 2, "branche": 2, "champignon": 1.4, "rocher_mousse": 1, "galet": 1, "filon_charbon": .3, "filon_fer": .25}, "acc": [1, "4a4f9c", .22, 0]}]]],
["glacier", "froid", .05, .5, 0, -16, .1, 2, ["plateau", "crevasses", "pics", "piliers", "gradins", "plaine"], {"sapin_neige": 1, "mort": .6}, .035, {"rocher_neige": 4, "galet": 1, "filon_cristal": .5, "filon_fer": .5, "crane": .2, "branche": .3}, .22, 0.0, .4, "8fa6b4", "9fc4d8", "6fa2c2", "dfe8ee", "7f9aa8", -50, [
	["Glacier bleu", "du", "d8e8f2", "c2dcec", "eef6fb", "a8d0d8", {"acc": [2, "6cc4ee", .5, .25], "ra": "7fc0e2", "rb": "4f94c6"}],
	["Névé éternel", "du", "f0f5fa", "e2eaf2", "ffffff", "b8d0d4", {"neige": -50, "f": ["e4edf5", 2.4]}],
	["Banquise fossile", "de la", "cfe0e6", "b4ccd4", "e0ecf0", "a0c0c0", {"p": {"os_geant": 2, "crane": 1.5, "rocher_neige": 3, "filon_ambre": .6}, "ra": "8fb0bc", "rb": "5e8698"}],
	["Glacier de jade", "du", "c4e6da", "a2d4c4", "e4f4ec", "88d0b4", {"ra": "6cc0a4", "rb": "3f9484", "acc": [2, "5ce0b4", .4, .3]}],
	["Glacier des aurores", "du", "dcd8f0", "c4bce6", "f0ecfb", "b4a8e0", {"ra": "a49ce0", "rb": "7468b8", "p": {"filon_cristal": 2, "rocher_neige": 3, "cristal_geant": 0}, "f": ["cfc8f0", 1.4]}]]],
["foret", "tempere", .5, .62, 0, 14, .85, 0, ["plaine", "vallons", "collines", "plateau", "etangs", "canyon"], {"chene": 4, "bouleau": 2, "erable": .4}, .42, {"herbe": 3, "fougere": 3, "fleur_blanche": 1.4, "fleur_jaune": 1.2, "champignon": 1.5, "buisson": 2, "buisson_baies": 1.4, "branche": 2, "galet": 1, "rocher_mousse": 1.5, "souche": .8, "filon_cuivre": .2, "filon_charbon": .25}, .55, .8, .6, "5b422c", "7e7c74", "63625e", "cdb98a", "79775c", 46, [
	["Forêt des chênes", "de la", "5f8a36", "76a040", "4b7331", "8bbf46", {}],
	["Forêt d'émeraude", "de la", "3f8a4c", "4fa055", "327543", "4fc06c", {"f": ["a8d4b8", 1.5], "da": .5}],
	["Forêt aux bouleaux", "de la", "7a9c44", "92b04c", "658a40", "b4d458", {"a": {"bouleau": 6, "chene": .6}, "da": .55}],
	["Forêt brumeuse", "de la", "5a7a52", "6c8a5c", "49684a", "7aa070", {"f": ["c0ccd0", 5.0], "d": 1, "a": {"chene": 4, "mort": .8, "pin": 1}}],
	["Forêt des clairières", "de la", "83a944", "9dbd4e", "6e9440", "a4cc50", {"da": .16, "g": 1.0, "p": {"fleur_blanche": 3, "fleur_jaune": 3, "fleur_rouge": 2, "herbe_haute": 3, "buisson_baies": 1.5, "branche": 1.5, "galet": 1}, "dp": .75}],
	["Forêt moussue", "de la", "4e7d3a", "62923c", "82a83e", "74a83e", {"a": {"chene": 4, "saule": 1, "mort": .4}, "p": {"rocher_mousse": 5, "fougere": 4, "champignon": 2, "souche": 2, "branche": 1.5}, "acc": [3, "8fbf3c", .5, 0], "ra": "6c7a5a", "rb": "566648"}]]],
["prairie", "tempere", .52, .42, 0, 16, 1.0, 0, ["plaine", "vallons", "collines", "etangs", "gradins"], {"chene": 2, "bouleau": 1, "saule": .3}, .055, {"herbe_haute": 5, "fleur_jaune": 2.5, "fleur_rouge": 2, "fleur_bleue": 1.6, "fleur_blanche": 2, "buisson": .8, "buisson_baies": 1, "galet": 1.3, "branche": 1.2, "rocher_a": .8, "filon_cuivre": .15}, .6, 1.0, .75, "664a2e", "8a867a", "6d6a62", "d8c492", "837d5e", 50, [
	["Prairie verte", "de la", "7dae40", "93c04a", "689a38", "96cc48", {}],
	["Prairie dorée", "de la", "c2aa4a", "d6be58", "a8963e", "c4c050", {"p": {"herbe_haute": 8, "fleur_jaune": 3, "galet": 1.3, "branche": 1, "buisson_baies": .8, "rocher_a": .7}, "hh": 1.0}],
	["Prairie aux coquelicots", "de la", "82a848", "98b850", "c04a34", "98c44c", {"p": {"fleur_rouge": 10, "herbe_haute": 3, "fleur_blanche": 1.5, "galet": 1, "branche": 1, "buisson_baies": .7}, "dp": .85, "acc": [1, "d23c28", .2, 0]}],
	["Prairie bleue", "de la", "6ea268", "82b478", "5c78c0", "84c088", {"p": {"fleur_bleue": 10, "fleur_blanche": 2, "herbe_haute": 3, "galet": 1, "branche": 1, "buisson_baies": .8}, "dp": .85, "acc": [1, "5a74d8", .24, 0]}],
	["Prairie venteuse", "de la", "98b45c", "aec46c", "829e4e", "a8c860", {"a": {"pin": 1, "chene": .6}, "da": .02, "hh": 1.05, "f": ["d0dce0", 1.3]}],
	["Prairie aux menhirs", "de la", "749a4c", "88ac54", "607f44", "88b850", {"p": {"rocher_a": 4, "rocher_mousse": 4, "herbe_haute": 4, "fleur_blanche": 2, "branche": 1, "galet": 1.5, "filon_fer": .4}}]]],
["automne", "tempere", .4, .55, 0, 10, .8, 0, ["plaine", "vallons", "collines", "plateau", "etangs"], {"erable": 6, "bouleau": 1.5, "chene": 1}, .45, {"champignon": 3, "herbe": 3, "buisson_baies": 1.5, "fougere": 2, "branche": 2.4, "souche": 1, "galet": 1, "rocher_mousse": 1}, .5, .7, .55, "5a3d28", "80766a", "665d54", "c8ae80", "746a50", 44, [
	["Érablière de feu", "de l'", "a6793a", "bc8a3e", "c2562a", "e08a3a", {"acc": [1, "d4521e", .5, 0]}],
	["Érablière d'ambre", "de l'", "b0923c", "c8a644", "d28c2a", "e8b440", {"acc": [1, "f0a82c", .5, 0], "a": {"erable": 3, "bouleau": 4}}],
	["Bois pourpres", "des", "7e6a48", "8f7a4e", "7a3448", "a84460", {"acc": [1, "9c2c4a", .5, 0], "a": {"erable": 4, "chene": 3}, "f": ["d2b4b8", 1.6]}],
	["Bois des châtaignes", "des", "8c8242", "a0944a", "74602e", "c09a40", {"a": {"chene": 5, "erable": 2}, "acc": [1, "96602c", .42, 0], "p": {"champignon": 6, "branche": 3, "souche": 2, "fougere": 2, "buisson_baies": 1}}],
	["Bois du premier givre", "des", "9a9a78", "b8b89a", "a45a3a", "c8a070", {"acc": [3, "e6eef2", .34, 0], "t": 0, "f": ["ccd6e0", 2.2], "neige": 24}]]],
["jungle", "chaud", .84, .88, 0, 29, .75, 2, ["plaine", "vallons", "collines", "canyon", "piliers", "etangs", "gradins"], {"jungle": 4, "fougere_arbo": 3, "palmier": 1.4, "bambou": .5}, .62, {"fougere": 5, "herbe_haute": 3, "buisson": 2, "fleur_rouge": 2, "buisson_baies": 1, "champignon": 1, "rocher_mousse": 1.4, "branche": 1.6, "galet": .7, "nid": .15, "filon_cuivre": .25, "filon_ambre": .1}, .75, .9, .8, "5d3c26", "6e705c", "545846", "d2bd86", "64704c", 90, [
	["Jungle primordiale", "de la", "3c8a34", "4ea03c", "2d702e", "56b43c", {}],
	["Jungle émeraude", "de la", "2f9450", "3cab5c", "237a44", "38c468", {"f": ["9cd8b4", 2.0]}],
	["Jungle aux orchidées", "de la", "4f9040", "64a648", "b04a96", "66bc4c", {"p": {"fleur_rouge": 5, "fleur_bleue": 4, "fougere": 4, "buisson": 2, "branche": 1.4, "champi_lumineux": .8}, "acc": [1, "d458b4", .2, 0]}],
	["Jungle étouffante", "de la", "5a7e2e", "6e9236", "46682a", "7aa030", {"f": ["bcc89a", 5.0], "da": .8, "d": 1, "t": 33}],
	["Jungle d'azur", "de la", "2f8078", "3c988c", "256a68", "3cb4a4", {"p": {"champi_lumineux": 2, "fougere": 5, "fleur_bleue": 4, "buisson": 2, "branche": 1.4, "rocher_mousse": 1}, "acc": [1, "4cd8e0", .12, .8]}],
	["Jungle des ruines d'os", "de la", "5c8440", "709a48", "4a6e38", "6eb044", {"p": {"os_geant": 1.6, "crane": 1.2, "nid": .8, "fougere": 4, "herbe_haute": 3, "branche": 1, "filon_ambre": .5}, "d": 2}]]],
["marais", "humide", .55, .92, 0, 17, .7, 2, ["etangs", "ilots", "plaine", "vallons"], {"saule": 3, "mangrove": 2, "mort": 1.2}, .3, {"roseau": 6, "nenuphar": 3, "herbe_haute": 3, "champignon": 2, "fougere": 2, "branche": 1.6, "souche": 1, "rocher_mousse": 1, "filon_charbon": .2}, .7, .85, .8, "43382a", "5e6052", "484b42", "8c8262", "4c4c34", 60, [
	["Marais des brumes", "du", "5c7040", "6d8048", "4a5c38", "7c9850", {"f": ["b4c0b8", 6.0]}],
	["Marais noir", "du", "3e4e36", "4a5a3c", "303e30", "52704a", {"a": {"mort": 3, "mangrove": 2}, "f": ["5a6660", 5.0], "d": 1, "fond": "2c2c24"}],
	["Mangrove rouge", "de la", "6a7c3c", "7c8e44", "a2583a", "a8b048", {"a": {"mangrove": 6, "palmier": .5}, "terre": "7a4430", "fond": "8a5038", "t": 26}],
	["Marais des feux follets", "du", "3f6a58", "4c7a62", "33564c", "58a080", {"p": {"champi_lumineux": 5, "roseau": 4, "nenuphar": 3, "fougere": 2, "branche": 1.4}, "acc": [1, "7cf0c0", .1, 1.4], "f": ["7ca898", 4.0]}],
	["Marais aux nénuphars", "du", "709c4c", "84ae54", "e0a4c0", "94c860", {"p": {"nenuphar": 9, "roseau": 6, "herbe_haute": 2, "fleur_blanche": 2, "branche": 1.2}, "dp": .85}],
	["Tourbière cuivrée", "de la", "8c6e3a", "a08044", "6c4a2e", "a89048", {"terre": "4c3020", "fond": "5a3420", "da": .1, "acc": [3, "b4642c", .3, 0]}]]],
["savane", "chaud", .8, .32, 0, 31, .55, 2, ["plaine", "vallons", "collines", "plateau", "canyon"], {"acacia": 4, "baobab": 1.2}, .1, {"herbe_haute": 7, "buisson": 2, "rocher_a": 1.4, "branche": 1.5, "galet": 1.2, "nid": .3, "crane": .3, "filon_cuivre": .3, "buisson_baies": .5}, .55, .95, .95, "9a5f38", "a87c5a", "8a6046", "dcbc7c", "8c7650", 90, [
	["Savane fauve", "de la", "c49a48", "d6b05a", "a87e3c", "b4b04c", {}],
	["Savane rouge", "de la", "b87844", "c88c50", "9c5434", "a8a044", {"terre": "a0442c", "ra": "b0563a", "rb": "8c3e2c"}],
	["Savane des baobabs", "de la", "bca650", "ccb85e", "9c8c40", "a4b84c", {"a": {"baobab": 4, "acacia": 1}, "da": .09}],
	["Savane verdoyante", "de la", "98a844", "acba50", "7e903c", "a0bc48", {"da": .16, "p": {"fleur_jaune": 3, "herbe_haute": 6, "buisson": 2, "branche": 1.4, "galet": 1, "buisson_baies": 1}}],
	["Savane brûlée", "de la", "6e5236", "7e6040", "4a3a2c", "8c7038", {"a": {"brule": 3, "acacia": 1.4}, "d": 1, "f": ["c8a888", 2.6], "g": .5, "acc": [3, "2c2420", .5, 0], "t": 36}]]],
["desert", "sec", .9, .08, 0, 38, .15, 3, ["dunes", "plaine", "plateau", "canyon", "piliers", "gradins"], {"cactus": 3, "mort": .5}, .055, {"rocher_a": 2, "galet": 2, "crane": .8, "os_geant": .5, "branche": 1, "filon_cuivre": .5, "filon_ambre": .25, "herbe": 1.5}, .3, .06, .5, "c99a5c", "c68f5a", "a8744a", "e6c684", "b89c68", 200, [
	["Désert d'ocre", "du", "dcae62", "e6bc70", "cc9a50", "9ab464", {}],
	["Désert blanc", "du", "ece2cc", "f5eedc", "dcd0b8", "a8c090", {"ra": "e0d6c4", "rb": "c4b8a4", "sable": "f2ead6", "terre": "dcd0b8", "f": ["f0e8d8", 1.4]}],
	["Désert écarlate", "du", "c8683c", "d67a48", "b05030", "94a058", {"ra": "b04c2e", "rb": "8c3822", "sable": "d27848", "terre": "b4522e"}],
	["Désert aux cactus", "du", "d4b070", "dfbf80", "c09c5c", "7cb45c", {"da": .16, "a": {"cactus": 1}, "p": {"fleur_rouge": 2, "galet": 2, "rocher_a": 1.6, "branche": 1, "filon_cuivre": .4}}],
	["Désert des colosses", "du", "cfa468", "dab278", "bb8e54", "98a860", {"p": {"os_geant": 4, "crane": 3, "rocher_a": 1.5, "filon_ambre": 1, "galet": 1.5}, "d": 1}],
	["Désert de verre", "du", "c8c0a0", "d6d0b4", "8cc8bc", "8cb090", {"acc": [2, "7ce0cc", .4, .35], "t": 43, "p": {"filon_cristal": 1.2, "rocher_a": 2, "galet": 2, "filon_ambre": .3}}]]],
["oasis", "chaud", .92, .3, 0, 30, .9, 1, ["etangs", "plaine", "vallons", "dunes"], {"palmier": 5, "acacia": .5}, .22, {"herbe_haute": 4, "roseau": 3, "nenuphar": 1.5, "buisson_baies": 2, "fleur_rouge": 1.5, "galet": 1, "branche": 1.6, "cocotier_fruit": 1.6, "fougere": 1.4}, .6, .7, .8, "a8784a", "b89066", "98714e", "ecd092", "a89464", 200, [
	["Oasis des palmes", "de l'", "7ea844", "98b84e", "d4b46c", "90c84c", {}],
	["Oasis turquoise", "de l'", "68a874", "7cbc84", "dcc48c", "70cc94", {"fond": "7cb8a4", "f": ["bce4dc", 1.2]}],
	["Oasis fleurie", "de l'", "8cac48", "a2bc54", "e07890", "a0cc50", {"p": {"fleur_rouge": 5, "fleur_jaune": 4, "fleur_blanche": 3, "herbe_haute": 2, "branche": 1.4, "cocotier_fruit": 1.2}, "acc": [1, "f090a8", .2, 0]}],
	["Oasis perdue", "de l'", "8c9c4c", "a4ac58", "c8a468", "a8b450", {"a": {"palmier": 3, "mort": 2}, "p": {"os_geant": 1.5, "crane": 1.2, "roseau": 3, "herbe_haute": 3, "cocotier_fruit": 1, "branche": 1.4}, "d": 1}]]],
["badlands", "sec", .72, .16, 0, 30, .2, 3, ["canyon", "gradins", "plateau", "piliers", "crevasses", "collines"], {"mort": 2, "acacia": 1, "cactus": 1}, .04, {"rocher_a": 3, "galet": 2, "crane": .7, "branche": 1, "filon_fer": .8, "filon_cuivre": .8, "filon_charbon": .4, "herbe": 1.4}, .34, .14, .6, "a4603c", "c0683c", "e09c60", "d8a068", "9c6c48", 200, [
	["Terres rayées", "des", "c07a48", "ce8c56", "a8623a", "a8a050", {}],
	["Terres de rouille", "des", "a4502e", "b46038", "8a3c24", "a09040", {"ra": "9c3e22", "rb": "c86c3a"}],
	["Terres peintes", "des", "cc9068", "daa67c", "b0607c", "b4a45c", {"ra": "c4587c", "rb": "ecc890", "terre": "b87858"}],
	["Terres de safran", "des", "d0a03c", "deb24a", "b88430", "b0ac48", {"ra": "cc8c2c", "rb": "8c4c28"}],
	["Terres violettes", "des", "8c6a8c", "9c7c9a", "72527a", "a89cb0", {"ra": "74508c", "rb": "c094b8", "terre": "6c4c6c", "sable": "b498b0", "d": 1}]]],
["bambou", "humide", .66, .7, 0, 21, .8, 1, ["plaine", "vallons", "collines", "piliers", "gradins", "etangs"], {"bambou": 9, "fougere_arbo": .6}, .62, {"fougere": 5, "herbe": 3, "fleur_blanche": 1.4, "rocher_mousse": 2, "champignon": 1.4, "branche": 1.6, "galet": 1, "buisson_baies": .6}, .5, .6, .5, "5c4830", "788070", "5e675a", "ccbc8c", "6c7858", 80, [
	["Bambouseraie de jade", "de la", "5a9a4e", "6cae58", "488242", "7ccc6c", {}],
	["Bambouseraie dorée", "de la", "a4a048", "b8b254", "8a883c", "dcd05c", {}],
	["Bambouseraie noire", "de la", "46664c", "547858", "38543f", "587e6c", {"f": ["7c8c88", 3.6], "d": 1}],
	["Bambouseraie des nuages", "de la", "7aa884", "90ba98", "68946f", "a4dcae", {"f": ["dce6ea", 6.0]}],
	["Bambouseraie rouge", "de la", "8c8a4a", "9c9854", "9c4838", "dc7450", {"acc": [1, "c44c30", .3, 0]}]]],
["sequoias", "tempere", .42, .78, 0, 12, .7, 1, ["plaine", "vallons", "collines", "pics", "canyon"], {"sequoia": 5, "sapin": 1.4, "fougere_arbo": .3}, .2, {"fougere": 7, "champignon": 1.6, "branche": 3, "souche": 1.4, "rocher_mousse": 1.6, "buisson_baies": 1, "galet": .8, "filon_fer": .2}, .7, .6, .6, "6a4028", "7a7468", "5e5a52", "bca680", "6a684c", 70, [
	["Séquoias géants", "des", "5c8040", "6e9248", "8c5c38", "6cae50", {}],
	["Séquoias millénaires", "des", "4a7046", "58824e", "7c4c34", "589c5c", {"f": ["b0c4b4", 3.4], "da": .26}],
	["Séquoias de cuivre", "des", "7c7c3c", "8e8c44", "a85c30", "c49c44", {"acc": [1, "b45c28", .42, 0]}],
	["Séquoias enneigés", "des", "8ca094", "b0c0b4", "74887c", "74a884", {"a": {"sequoia": 4, "sapin_neige": 3}, "neige": 12, "t": -4, "f": ["d0dce4", 2.0]}],
	["Séquoias foudroyés", "des", "5c6a40", "6c7a48", "4c4434", "84a04c", {"a": {"sequoia": 3, "brule": 2, "mort": 1}, "d": 1, "acc": [3, "3a322a", .3, 0]}]]],
["lande", "tempere", .34, .3, 0, 9, .55, 1, ["vallons", "collines", "plateau", "pics", "etangs"], {"pin": 1, "mort": .5, "bouleau": .5}, .035, {"buisson": 5, "fleur_bleue": 3, "rocher_a": 3, "herbe_haute": 3, "rocher_mousse": 2, "branche": 1.3, "galet": 1.6, "buisson_baies": 1.2, "filon_charbon": .4, "filon_fer": .3}, .6, .75, .55, "55402f", "76787a", "5c5e63", "b4a684", "646456", 42, [
	["Lande aux bruyères", "de la", "8a6a8c", "9c7c98", "6a7848", "b488b8", {"acc": [1, "b478c4", .34, 0]}],
	["Lande grise", "de la", "7c8468", "8e9474", "68705c", "94a078", {"f": ["b0b8c0", 3.0]}],
	["Lande aux genêts", "de la", "a49c40", "bcb048", "7c8440", "dcc83c", {"acc": [1, "f0d030", .3, 0], "p": {"fleur_jaune": 6, "buisson": 4, "rocher_a": 2, "herbe_haute": 3, "branche": 1.2, "galet": 1.4, "filon_charbon": .3, "filon_fer": .25}}],
	["Lande des tempêtes", "de la", "5e7460", "6e846c", "4c5e54", "789080", {"f": ["8c98a4", 2.6], "d": 1, "p": {"rocher_a": 6, "rocher_mousse": 3, "herbe_haute": 4, "branche": 1.4, "filon_fer": .5}}],
	["Lande carmin", "de la", "9c4c48", "ac5e54", "783838", "c45c58", {"terre": "50302c"}]]],
["cerisiers", "tempere", .52, .6, 1, 16, .9, 0, ["plaine", "vallons", "collines", "gradins", "etangs", "piliers"], {"cerisier": 7, "erable": .3, "bambou": .5}, .4, {"fleur_blanche": 4, "herbe": 3, "fleur_rouge": 2, "buisson": 1.5, "rocher_mousse": 1.5, "branche": 1.6, "galet": 1, "buisson_baies": 1}, .55, .8, .55, "644634", "86807c", "6a6664", "e2cca8", "7c7c6c", 60, [
	["Vergers roses", "des", "82ae5c", "98c06a", "f2b0c8", "a0cc68", {"acc": [1, "ffc4d8", .55, 0]}],
	["Cerisiers du crépuscule", "des", "8c8c64", "a0a074", "c878a0", "b0a878", {"acc": [1, "e07cb0", .55, 0], "f": ["ecc0d0", 2.6]}],
	["Cerisiers blancs", "des", "94b480", "aac694", "fbeef4", "b4d490", {"acc": [1, "ffffff", .6, 0], "f": ["f0eef4", 1.6]}],
	["Jardins de pétales", "des", "c88ca8", "dca4bc", "f8ccdc", "d490b4", {"g": .9, "acc": [1, "fff0f6", .4, 0]}],
	["Cerisiers des rizières", "des", "6cac64", "80c070", "f0a8c0", "8cd07c", {"a": {"cerisier": 3, "bambou": 3}, "p": {"roseau": 5, "nenuphar": 3, "fleur_blanche": 3, "branche": 1.4, "galet": 1}, "acc": [1, "ffbcd4", .3, 0]}]]],
["champignons", "humide", .5, .85, 1, 15, .8, 2, ["plaine", "vallons", "collines", "crevasses", "piliers", "etangs"], {"champi_geant": 8, "fougere_arbo": .5}, .3, {"champi_lumineux": 4, "champignon": 6, "fougere": 2.4, "herbe": 2, "souche": .8, "branche": 1.6, "rocher_mousse": 1.4, "galet": .7, "filon_ambre": .25}, .65, .45, .5, "4a3448", "6a5c74", "50465c", "a890a4", "5c4c60", 80, [
	["Mycélium géant", "du", "7c6a8c", "8c7c9c", "a48cb0", "a884c0", {"acc": [1, "d8c4ec", .3, .1]}],
	["Champignons d'azur", "des", "4c6c8c", "5c7e9c", "3c587c", "5c9cd0", {"acc": [1, "5cd0ff", .22, 1.8], "f": ["7ca0c4", 3.2]}],
	["Champignons vénéneux", "des", "6c8c3c", "80a044", "9c40a0", "a0d03c", {"acc": [1, "b8f03c", .18, 1.2], "d": 1, "f": ["a0b870", 3.4]}],
	["Champignons de velours", "des", "8c4c50", "9c5c5c", "743c48", "d06c70", {"terre": "4c2830", "acc": [1, "f0b0a0", .25, 0]}],
	["Champignonnière d'argent", "de la", "90989c", "a4acb0", "7c848c", "c8d4dc", {"acc": [1, "f0f8ff", .3, .3], "f": ["c4ccd8", 3.6]}]]],
["cristal", "cristal", .3, .4, 1, 6, .3, 3, ["plaine", "collines", "piliers", "pics", "crevasses", "gradins"], {"cristal_geant": 6, "mort": .4}, .14, {"filon_cristal": 4, "rocher_a": 2, "galet": 1.6, "champi_lumineux": 1.4, "branche": .5, "filon_ambre": .4, "herbe": 1}, .42, .28, .5, "4a4468", "5c548c", "8c80c0", "b8b0d8", "5c5880", 200, [
	["Cristaux d'améthyste", "des", "7058a4", "8468b8", "9c84d0", "b48cf0", {"acc": [2, "c47cff", .4, 1.6]}],
	["Cristaux d'azur", "des", "4c80ac", "5c94c0", "7cb4dc", "7cd0ff", {"ra": "3c6c9c", "rb": "6cacd8", "terre": "3c5470", "acc": [2, "5cd8ff", .4, 1.6]}],
	["Cristaux de rose", "des", "b06c90", "c480a4", "dc9cbc", "ff9cc8", {"ra": "8c4c74", "rb": "d88cb4", "terre": "6c4058", "acc": [2, "ff7cc0", .36, 1.4]}],
	["Cristaux d'émeraude", "des", "3c9070", "4ca484", "6cc4a0", "6cf0b4", {"ra": "2c6c58", "rb": "5cbc94", "terre": "2c4c40", "acc": [2, "4cffac", .36, 1.5]}],
	["Cristaux solaires", "des", "bc9444", "d0a854", "e4c474", "ffdc7c", {"ra": "9c7030", "rb": "dcb05c", "terre": "6c5030", "acc": [2, "ffcc4c", .38, 1.6]}]]],
["volcan", "volcan", .8, .3, 2, 45, .2, 4, ["pics", "crevasses", "plateau", "canyon", "collines", "plaine"], {"brule": 3, "mort": 1}, .07, {"rocher_lave": 5, "filon_fer": 1.4, "filon_charbon": 1.6, "galet": 1.4, "crane": .4, "branche": .6, "filon_ambre": .3, "filon_cristal": .2}, .42, .04, .4, "2c2624", "3c3634", "2a2524", "4c4442", "342e2c", 200, [
	["Terres de lave", "des", "3a3230", "463c38", "2c2624", "6c5c40", {"acc": [2, "ff5a14", .6, 4.0], "f": ["6c4c40", 3.4], "t": 52}],
	["Champs de cendres", "des", "6c6866", "7c7876", "5a5654", "8c8c74", {"f": ["8c8684", 6.0], "acc": [3, "9c9894", .4, 0]}],
	["Forge du monde", "de la", "4c2c26", "5a342c", "3a201e", "8c5838", {"acc": [2, "ff8c1c", .75, 5.0], "ra": "4c241c", "rb": "6c3424", "d": 1, "t": 58, "f": ["7c3c28", 4.0]}],
	["Soufrières", "des", "a8a04c", "bcb45c", "7c7440", "b4b44c", {"ra": "6c6440", "rb": "ccc060", "terre": "7c7038", "f": ["ccc88c", 4.6], "acc": [3, "f0e44c", .4, .15]}],
	["Obsidiennes", "des", "2a2832", "36343e", "1e1c26", "5c5870", {"ra": "1c1a24", "rb": "3c3848", "acc": [2, "8c4cff", .35, 2.0], "p": {"filon_cristal": 1.6, "rocher_lave": 4, "filon_fer": 1, "galet": 1, "branche": .5}}]]],
["ossuaire", "sec", .5, .2, 2, 18, .15, 4, ["plaine", "vallons", "canyon", "piliers", "crevasses"], {"mort": 5, "brule": .6}, .1, {"os_geant": 4, "crane": 4, "rocher_a": 2, "galet": 1.5, "branche": 1.4, "nid": .6, "filon_ambre": .7, "herbe": 1.4}, .5, .2, .5, "6c5c4c", "8c8070", "6c6458", "c4b89c", "746c58", 200, [
	["Cimetière des titans", "du", "948a74", "a49a82", "7c7260", "a8a07c", {}],
	["Vallée des crânes", "de la", "a08c6c", "b09c7a", "84725a", "a89c6c", {"p": {"crane": 9, "os_geant": 2, "galet": 1.5, "branche": 1.2, "filon_ambre": .6}, "f": ["ccbc9c", 2.4]}],
	["Terres mortes", "des", "605c58", "706c66", "4c4844", "84847c", {"f": ["7c7c80", 4.4], "d": 1}],
	["Ossuaire pâle", "de l'", "d4ccbc", "e2dccc", "bcb4a4", "c4c4a8", {"ra": "c4bcac", "rb": "e4dccc", "terre": "b0a48c"}],
	["Bois des pendus", "des", "4c5444", "586050", "3c4238", "6c7c5c", {"da": .4, "f": ["606c6c", 5.0], "d": 1, "g": .5}]]],
["salines", "sec", .75, .2, 2, 33, .1, 2, ["plaine", "gradins", "etangs", "piliers", "dunes"], {"mort": 1}, .012, {"rocher_a": 2, "galet": 2, "crane": .6, "filon_cristal": .7, "branche": .7, "filon_cuivre": .5}, .2, .03, .4, "c8bcb0", "dcd4cc", "b8aca4", "f0ebe4", "c4c0bc", 200, [
	["Désert de sel", "du", "ece8e4", "f6f4f2", "dcd6d2", "c4c8a8", {"acc": [2, "bcb4b0", .5, 0]}],
	["Salines roses", "des", "ecc4c4", "f4d4d0", "d8a4a8", "d0b0a0", {"ra": "d8a0a4", "rb": "f0ccc8", "terre": "d0a09c", "sable": "f4d8d4", "fond": "d890a0", "acc": [2, "fff4f0", .4, 0]}],
	["Miroirs du ciel", "des", "c4d8e4", "d4e4ee", "b0c8d8", "b0c8c0", {"ra": "acc4d4", "rb": "dce8f0", "fond": "a4c8dc", "f": ["dce8f4", 1.8]}],
	["Terrasses de travertin", "des", "e4d4b0", "ecdfc0", "7cc4c0", "c4c090", {"ra": "e0c898", "rb": "f4e8cc", "fond": "7cd0c8", "acc": [3, "f8ecd0", .4, 0]}]]],
["lagon", "mer", .85, .6, 3, 27, .3, 1, ["m_large", "m_recif", "m_haut", "m_aiguille"], {"corail": 5, "palmier": 1}, .3, {"corail_a": 5, "corail_b": 5, "algue": 3, "coquillage": 2, "rocher_a": 1, "cocotier_fruit": .5, "branche": .5}, .8, .25, .5, "c8b48c", "9c8c7c", "c8a894", "f0dcaa", "ecd8a4", 200, [
	["Lagon turquoise", "du", "a8b85c", "bcc868", "e4d49c", "98cc50", {"eau": "2cc4c0"}],
	["Lagon corallien", "du", "b0b860", "c0c870", "e8c8a4", "a0c858", {"ra": "c87c74", "rb": "e8a88c", "dp": 1.0, "fond": "ecccb0", "eau": "34b8d0"}],
	["Lagon aux perles", "du", "b4c484", "c8d494", "f0e8dc", "b0d480", {"fond": "f0e8e0", "sable": "f6eee4", "p": {"coquillage": 9, "corail_a": 3, "algue": 2, "corail_b": 2, "branche": .5}, "eau": "58d0cc"}],
	["Lagon violet", "du", "8ca868", "a0b878", "c8a4c0", "a4c878", {"fond": "c8acc4", "ra": "8c6c9c", "rb": "b48cb8", "eau": "4c8cd0"}]]],
["kelp", "mer", .5, .6, 3, 13, .3, 2, ["m_large", "m_recif", "m_fosse", "m_aiguille"], {"chene": 1, "pin": 1}, .06, {"algue": 10, "rocher_mousse": 2, "coquillage": 1.4, "corail_a": .6, "galet": 1.4, "branche": .8, "filon_fer": .2}, .85, .4, .6, "6c6048", "5c6460", "485050", "cdb98a", "6c7050", 200, [
	["Forêt de varech", "de la", "6c9040", "80a24a", "58783a", "8cb84c", {"eau": "1c7c74"}],
	["Prairies marines", "des", "749848", "88aa54", "5c8040", "94bc50", {"fond": "7c9850", "p": {"algue": 14, "coquillage": 2, "galet": 1}, "eau": "2c8c7c"}],
	["Mer d'émeraude", "de la", "609450", "74a65c", "4c7c44", "80c464", {"fond": "8c8c68", "eau": "1c8868"}],
	["Eaux brunes", "des", "7c803c", "909048", "646834", "a0a044", {"fond": "5c4c34", "eau": "4c6c50", "d": 1}]]],
["large", "mer", .55, .3, 3, 14, .2, 3, ["m_large", "m_fosse", "m_haut", "m_aiguille"], {"pin": 1}, .04, {"rocher_a": 3, "algue": 3, "coquillage": 1, "galet": 1, "os_geant": .5, "branche": .4, "filon_fer": .4, "filon_cristal": .2}, .4, .3, .5, "6c6458", "5c5c64", "44464e", "c8b890", "8c8468", 200, [
	["Grand large", "du", "70904c", "84a058", "5c7844", "90b858", {"eau": "186c9c"}],
	["Mer des abysses", "de la", "607c50", "708c5c", "4c6444", "7ca05c", {"fond": "4c4c50", "eau": "0c4070", "d": 1}],
	["Cimetière des géants marins", "du", "788860", "8c9870", "646f50", "98a868", {"p": {"os_geant": 6, "crane": 3, "algue": 2, "rocher_a": 2, "filon_ambre": .5}, "eau": "24607c", "d": 1}],
	["Mer lumineuse", "de la", "5c8c74", "6c9c84", "4c7864", "74bc98", {"p": {"champi_lumineux": 5, "corail_b": 4, "algue": 3, "filon_cristal": .6}, "acc": [1, "4cf0e0", .14, 2.0], "eau": "14609c"}]]],
["mer_froide", "mer", .12, .5, 3, -6, .1, 3, ["m_large", "m_fosse", "m_haut", "m_recif"], {"sapin_neige": 1}, .04, {"rocher_neige": 4, "algue": 2, "galet": 1, "coquillage": .7, "branche": .3, "os_geant": .3, "filon_cristal": .3}, .4, .1, .4, "7c8c98", "8ca4b0", "6c8898", "d4dce0", "7c8c94", 3, [
	["Mer de glace", "de la", "c8d8dc", "dce8ec", "b0c4cc", "98b8b0", {"eau": "3c88a8"}],
	["Eaux boréales", "des", "9cb4a8", "b4c8bc", "84a094", "84b4a0", {"eau": "2c6c8c"}],
	["Mer des narvals", "de la", "b8c4d4", "ccd8e4", "a0b0c4", "94b0b8", {"eau": "344c84", "fond": "6c748c"}]]],
]
class Biome:
	var id: int; var n: String; var fam: String; var clim: String; var tc: float; var hc: float; var rare: int; var relief: String
	var temp: float; var danger: int; var fertile: float; var flora_k: float
	var p1: Vector4; var p2: Vector4; var p3: Vector4 ## parametres de relief (voir WorldGen)
	var trees: Array = []; var trees_w := PackedFloat32Array(); var tree_d: float
	var props: Array = []; var props_w := PackedFloat32Array(); var prop_d: float
	var grass: float; var grass_h: float; var snow: float
	var col: Array = [] ## couleurs sRGB : herbe a b c, terre, roche a b, sable, fond, neige, accent
	var acc: Array; var leaf: Color; var fog: Color; var fog_d: float; var water: Color
var list: Array[Biome] = []
var fams := {} ## famille -> Array[Array de Biome] par variante
func _init() -> void:
	for f in F:
		var byvar := []
		for v in f[21]:
			var o: Dictionary = v[6]; var row := []
			for r in f[8]:
				row.append(_make(f, v, o, r))
			byvar.append(row)
		fams[f[0]] = byvar
func _make(f: Array, v: Array, o: Dictionary, rk: String) -> Biome:
	var b := Biome.new(); var r: Array = RELIEFS[rk]; var nom: String = v[0]; var de: String = v[1]
	b.id = list.size(); b.fam = f[0]; b.clim = f[1]; b.tc = f[2]; b.hc = f[3]; b.rare = f[4]; b.relief = rk
	b.n = nom if r[0] == "" else "%s %s%s%s" % [r[0], de, "" if de.ends_with("'") else " ", nom]
	b.temp = float(o.get("t", f[5])) - (4.0 if rk in ["pics", "plateau"] else 0.0); b.fertile = f[6]
	b.danger = clampi(int(f[7]) + int(o.get("d", 0)) + int(r[13]), 0, 5); b.flora_k = r[12]
	b.p1 = Vector4(r[1], r[2], r[3], r[4]); b.p2 = Vector4(r[5], r[6], r[7], r[8]); b.p3 = Vector4(r[9], r[10], r[11], 1.0 if f[1] == "sec" else 0.0)
	var a: Dictionary = o.get("a", f[9]); var h := hash(b.n)
	for k in a: if a[k] > 0: b.trees.append(k); b.trees_w.append(a[k])
	var p: Dictionary = o.get("p", f[11])
	for k in p: if p[k] > 0: b.props.append(k); b.props_w.append(p[k])
	b.tree_d = clampf(float(o.get("da", f[10])) * r[12] * (.85 + .3 * float(h % 97) / 97.0), 0, .95); b.prop_d = clampf(float(o.get("dp", f[12])) * (.8 + .2 * r[12]), 0, 1)
	b.grass = clampf(float(o.get("g", f[13])) * (.7 if rk in ["pics", "canyon", "dunes"] else 1.0), 0, 1); b.grass_h = o.get("hh", f[14]); b.snow = o.get("neige", f[20])
	# chaque relief nuance la palette de sa variante
	var dh := (float((h / 97) % 101) / 100.0 - .5) * .035; var dv := (float((h / 9797) % 101) / 100.0 - .5) * .1
	var nu := func(c: Color, k := 1.0) -> Color: return Color.from_hsv(fposmod(c.h + dh * k, 1), c.s, clampf(c.v * (1 + dv * k), 0, 1))
	b.col = [nu.call(Color(v[2])), nu.call(Color(v[3])), nu.call(Color(v[4])), nu.call(Color(o.get("terre", f[15]))), nu.call(Color(o.get("ra", f[16]))), nu.call(Color(o.get("rb", f[17]))), Color(o.get("sable", f[18])), Color(o.get("fond", f[19])).lerp(Color("bcae90"), .0 if f[1] == "mer" else .5), Color("eef3f8"), Color(o.get("acc", [0, "ffffff"])[1])]
	b.leaf = nu.call(Color(v[5]), 1.6); b.acc = o.get("acc", [0, "ffffff", 0.0, 0.0])
	var fo: Array = o.get("f", [Color(v[3]).lerp(Color("c4d6e6"), .8).to_html(false), 1.0]); b.fog = Color(fo[0]); b.fog_d = fo[1]
	b.water = Color(o.get("eau", "1f7f94")) if f[1] == "mer" else Color("23808c").lerp(Color(o.get("fond", f[19])), .28)
	list.append(b)
	return b
## Palette GPU : une ligne par biome (RGBAF lineaire).
func palette() -> ImageTexture:
	var im := Image.create_empty(PAL, list.size(), false, Image.FORMAT_RGBAF)
	for b in list:
		for i in 10:
			var c: Color = b.col[i].srgb_to_linear(); c.a = 1.0; im.set_pixel(i, b.id, c)
		im.set_pixel(10, b.id, Color(b.snow, b.acc[0], b.acc[2], b.acc[3]))
		im.set_pixel(11, b.id, Color(b.grass, 1.15 if b.clim != "sec" else .8, 1.0 if b.fam in ["badlands", "salines"] or b.relief == "canyon" else 0.0, 1.0 if b.clim == "mer" else 0.0))
	return ImageTexture.create_from_image(im)
