# Interface « Sobre »
Repère de composition : 1600×900.
## Déjà en place
- scripts/ui/sobre.gd : couleurs, polices (500/600/700), `ecrit` (p = coin haut), `pave`, `jauge`, `touche`, `case_`, `picto`, `image`, `trait_h/v`, `court`, thème (boutons : normal = secondaire, variante « Fort » = ambre, un seul par colonne ; « Plat », « Ligne », « Onglet »). Accès : `Peau.So()`.
- fenetre.gd : ouvre tout seul le voile flouté, les onglets et « Fermer ». Un écran composé au pixel met `plein_cadre = true` dans `_regler()` et place ses éléments avec `poser(controle, Rect2(...))` dans `scene` (1600×900) ; sinon `corps` occupe déjà (64,104)-(1536,836). `petite = true` : petite fenêtre centrée à la taille de `corps`.
- hud.gd charge `sobre_<nom du panneau>.gd` s'il existe, sinon l'écran commun . HUD : hud_sobre.gd hérite de hud_vue.gd et redéfinit ses dessins et `_placer`.
- L'ancien habillage Archipel et ses écrans restent intacts.
## Règles
Pas de cadre, pas d'emoji, pas de texte sous 17 px, ambre réservé au bouton principal, à l'onglet actif et à ce qu'on peut acheter ; rouge #ff7a66 réservé au danger et au manque. Icônes de titre et mode d'emploi permanent : à éviter. Textes courts, en français correct. Tout doit marcher à la souris ET au clavier (focus visible), tenir à 1280×720, 1920×1080 et 2560×1080, et avec l'échelle d'interface 0,8 à 1,4. Les données viennent de Game.player / Game.structures comme dans les écrans existants (inventaire.gd, competences.gd, ... : reprends leur logique).

## Tutoriel
- Le carnet (sobre_carnet.gd, touche O, onglet « Tutoriel », bouton du menu pause) : neuf chapitres toujours ouverts. Textes, touches, missions et conseils sont tous dans scripts/tuto/chapitres.gd ; {action} y devient la vraie touche.
- Sous l'heure, une seule ligne : la mission suivie, sinon l'objectif en cours (progress.tuto.affiche()). Jamais les deux.
- Le marque-page (scripts/tuto/signet.gd) pend en haut à gauche. Pastille ambre : une mission vient d'être réussie ou un chapitre devient utile. Elle s'éteint à l'ouverture du carnet. Réglages : signet, conseils.
- Une mission ne reprend pas un objectif de quests.json. Un conseil ne passe qu'une fois et ne redit pas ce que l'écran montre déjà.
