# Construction
But : « un système de construction complet ». Données : tools/data_constructions.py (lu par data.py → data/builds.json). 96 pièces.

## Principe
Plus de pièces à fabriquer une par une : le joueur ouvre le catalogue (touche « construire »), choisit une pièce, entre en MODE CONSTRUCTION, vise, clique. Les matériaux (`cout`) sont pris dans le sac puis dans les coffres à moins de 15 m. Conditions : compétence `sk` connue et poste `st` à moins de 40 m. Démolir rend les matériaux (proportionnel aux PV). Les pièces restées en objet dans un vieux sac se posent encore depuis la barre rapide.

## Champs de builds.json
n, cat (structure ouvertures ateliers rangement meubles eclairage decor ferme defense), size [x,y,z] m, hp, cout, sk, st, snap, et selon la pièce :
- forme + mat (bois<pierre<brique<fer) : même forme, matériau supérieur = amélioration sur place.
- snap : floor, wall, roof (grille existante) ; pillar (nouvelle couche 2, coins de cases : x et z impairs) ; echelle (contre un mur, un côté) ; free ; mural (face d'un mur) ; plafond (sous un sol ou un toit).
- chaine : clôture et palissade, se prolongent bout à bout hors grille (comportement actuel de `cloture`). bas : ne porte rien au-dessus. door / double : un ou deux vantaux. trou [l,h] : ouverture de l'arche. grimpe, siege (hauteur d'assise), plat (pas de collision, on marche dessus), container, ecrit (texte), alarme (m), piege {dmg,hold}, scare_petits (m), confort (points de repos près d'un lit ou d'un feu), light, warm, station.

## Modèles (models/build/<id>.glb + icons/<id>.png)
Origine au centre au sol, avant = -Z. mural : dos contre z=+size.z/2, bas du modèle à y=0. plafond : le haut du modèle à y=size.y touche le plafond. Portes : enfant « porte » (pivot charnière) ; doubles : « porte_g » et « porte_d » ; trappe : « porte » pivot sur un bord, ouverture 1,2×1,2 m au centre, l'échelle passe dedans. Piège : enfants « machoire_a », « machoire_b ». Cloche : enfant « cloche ». Toits : même géométrie de pente que toit_bois (fabrique.gd coupe le modèle en deux demi-pans).
Dessin : tools/formes.py (vrais triangles : pavé aux arêtes rondes, prisme biseauté, solide tourné, tuyau, caillou), couleurs nettes par forme. decor_build.py fait la charpente, decor_build2.py le reste, decor_items.py et dressage_items.py les objets. Murs, sols et toits ont une âme pleine sous les planches, pierres et briques : les joints ne laissent pas passer le jour. `python3 tools/decor_build.py` contrôle les dimensions et le nombre de triangles (4000 au plus), `python3 tools/export_decor.py build items icones` exporte.
Toits : deux pans coupés net à z=0 et un enfant « faitage ». fabrique.gd recoupe les triangles au plan z=0 et n'emploie pas le faîtage sur les pans courants. Soubassements : models/build/fondation_<bois|pierre|brique|fer>.glb, dessus à y=0, 1,9 m de haut.
Sens d'ouverture : porte_g charnière x=-1,1 (rotation.y +105° = s'ouvre vers -Z, comme « porte ») ; porte_d charnière x=+1,1 (rotation.y -105°) ; baie libre 2,2 × 2,6 m. Trappe : pivot « porte » en (0 ; 0,2 ; +0,6), rotation.x +100° la relève. Piège : machoire_a (côté -Z) et machoire_b (+Z), à plat = armé ; refermé = rotation.x +80° pour a, -80° pour b. Cloche : pivot en haut, balancer rotation.x. Panneau : planche vierge de 0,9 × 0,45 m, centre (0 ; 1,075), face avant à z=-0,025. Échelles : barreaux vers -Z, dos en +Z.

## API (scripts/farm/chantier.gd, nœud enfant de Structures, `Game.structures.chantier`)
- signal change() : pièce, outil, cible ou stock changé → l'interface se redessine.
- actif: bool ; piece: String ; outil: String ("poser", "marteau", "peindre", "deplacer", "plan") ; cible: int (id visé ou 0) ; apercu: Dictionary {ok, why, solidite 0..1}
- choisir(b) entre en mode avec cette pièce ; choisir_outil(nom) ; quitter() ; annuler() défait la dernière pose (60 s) ; copier(id) prend la pièce visée (matériau compris).
- cout(b)->Dictionary ; manque(b)->Dictionary ({} si tout est là) ; stock(item)->int (sac + coffres proches) ; permis(b)->String ("" ou raison : compétence, poste) ; suivant(b)->String (id du matériau supérieur ou "").
- ameliorer(id), reparer(id), demolir(id), reparer_autour(r:=12), peindre(id, i) ; TEINTES: Array[[nom, Color]] (0 = naturel) ; teinte:int choisie ; tourner(pas) ; aimant:bool.
- infos_cible()->Dictionary {n, mat, hp, max, solidite, reparer:{}, ameliorer:{b, cout}, rendu:{}}
- aides()->Array[[touche, texte]] : lignes d'aide du mode en cours pour l'affichage en jeu.
- plans()->Array[{id, n, d, taille, cout, perso:bool}] ; choisir_plan(id) ; enregistrer_plan(id_structure, nom) ; effacer_plan(id).
- panneau à écrire : Game.event "open_sign"{id, texte} ; ecrire(id, texte). Fait côté jeu (structures.interact émet l'événement, fabrique.ecriteau affiche le texte sur la planche). La saisie est dans scripts/ui/sobre_ecriteau.gd.
- en plus : deplacer(id), infos(id) (comme infos_cible pour n'importe quelle pièce), texte(cout) → « 4 bois, 2 pierre ».
Toutes les mutations passent par Net.op, l'hôte vérifie (matériaux, portée, poste) ; marche à plusieurs ; sauvegarde compatible avec la 0.1.0.
