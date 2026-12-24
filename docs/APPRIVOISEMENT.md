# Apprivoisement, compagnons et montures

Chaque espèce du jeu (192) s'apprivoise avec des objets. Une bête apprivoisée devient un compagnon : il suit son maître, se bat pour lui, garde sa maison, et se monte s'il est assez grand. Les bêtes sauvages restent très méchantes : apprivoiser un grand carnivore est un exploit.

## Pour le joueur
1. **Maîtriser.** Une bête inoffensive se laisse approcher si l'on marche lentement ou accroupi, la bonne nourriture en main. Les autres doivent être immobilisées : bola (petites et moyennes, moins de 2,2 m), piège à mâchoires, ou flèches soporifiques, qui remplissent une jauge de sommeil.
2. **Nourrir.** Regarder la bête, son aliment en main, et appuyer sur « interagir ». Chaque bouchée remplit la jauge de confiance ; l'aliment préféré compte double, une ration compte quatre. Elle mâche quelques secondes entre deux bouchées. Si elle se réveille avant la fin, elle perd le tiers de sa confiance et attaque.
3. **Commander.** Le sifflet (dans le sac) donne les ordres de loin : appui bref sur « siffler » : suis-moi ou reste ici ; appui maintenu : roue des ordres (suivre, rester, garder, attaquer la cible visée, libre). Sans sifflet, on commande une bête en lui parlant de près (« interagir »).
4. **Monter.** Poser la selle qui convient, puis « interagir » pour monter ou descendre. Clic gauche : l'attaque de la monture. Clic droit : son coup spécial. Courir : galop. Une monture volante décolle avec « sauter » et descend avec « s'accroupir » ; une monture marine plonge de même. Un arc ou une arbalète en main se tire depuis la selle.
5. **Soigner.** Un compagnon a faim (environ deux jours pleins), mange dans la main ou à la mangeoire, gagne des niveaux en combattant (20 au plus). À zéro point de vie il tombe à terre pour 3 minutes : un bandage ou un repas le relève, sinon il meurt.

## Données (tools/data_dressage.py, exécuté par data.py)
Chaque espèce reçoit : `aime` [aliments], `prefere` (un de plus, compte double), `conf` (confiance à remplir), `torp` (sommeil à remplir), `monte` ("terre", "mer", "air" ou absent), `selle` (objet), `talent` [effet, valeur] (petites espèces : bonus au maître).
Objets : `sifflet`, `bola`, `somnifere`, `fleche_sommeil` (champ `torp`), `ration_viande`, `ration_verte`, `ration_poisson` (champ `ration`: 4), `selle`, `selle_grande`, `selle_mer`, `selle_vol`. Pièce : `mangeoire` (coffre de 8 cases).
Branche de compétences `dressage` : 12 compétences `d_...`. Effets lus par `Game.player.fx(nom)` : `trust` (confiance par bouchée), `tame` (rang de danger maîtrisé : tier <= 1 + tame), `pack` (compagnons actifs : 2 + pack), `pet_dmg`, `pet_hp`, `pet_regen`, `ride` (vitesse des montures).
Place de la selle : `data/sieges.json` (généré par tools/sieges.py d'après les modèles) : espèce -> {`p`: [x, y, z] assise dans le repère de la pièce `body`, `e`: échelle de la selle, `h`: hauteur de l'assise au-dessus de l'origine du corps, au repos}.

## Architecture
### Dressage : scripts/dressage/dressage.gd (Node3D, /root/Main/Partie/Dressage, `Game.dressage`)
L'hôte fait autorité. `fiches` : cid -> fiche, partagé par Save.register("dressage") et par des opérations. Une fiche :
`{cid, kind, nom, maitre (nom du joueur, comme les lits), alpha, v (variante d'alpha), hp, faim 0..100, niv, xp, ordre ("suivre"|"rester"|"garder"|"libre"), poste (Vector3), pos, yaw, selle (objet ou ""), cav (pair qui la monte, 0), id (créature présente dans le monde, 0 si elle dort hors du monde), terre (secondes restantes à terre, 0 si debout)}`
`etats` : id de créature sauvage -> {torp, conf, dort (secondes restantes), entrave (secondes restantes)}, partagé par opérations.
Une fiche proche d'un joueur (moins de 110 m) a sa créature ; loin de tous, elle est retirée et reprend à `poste` ou près du maître. « suivre » : rejoint son maître s'il est à plus de 60 m ou coincé depuis 6 s (jamais sous ses yeux). Maître parti : la bête reste sur place, endormie hors du monde.

Lecture (partout) : `fiche_de(id)`, `miennes()`, `a_moi(f)`, `actifs(nom)`, `max_hp(f)`, `degats(f)`, `gout(kind, item)` -> 0, 1, 2 ou 4, `pourquoi_pas(id, item)` -> texte ou "", `pourquoi_pas_monter(f)`, `talent(effet)`, `titre(c)`.
Demandes (joueur local) : `nourrir(id, item)`, `ordonner(cids, ordre, cible := 0, poste := Vector3.INF)`, `nommer(cid, nom)`, `seller(cid, objet ou "")`, `monter(cid)`, `descendre()`, `relacher(cid)`, `soigner(cid, objet)`, `assommer(id, torp)`, `entraver(id, t)`, `attaque_monture(genre, direction)`.
Opérations réseau (déclarées dans Net.FORMES) : nourrit, assomme, entrave, ordonne, nomme, selle_, monte_, relache, soigne, coup_monture ; réservées à l'hôte : adopte, fiche_maj, bete_etat, fiche_fin.
Événements Game.event : "tame"{kind, cid}, "ride"{kind}, "pack"{n}, "pet_down"{cid}, "pet_dead"{cid}, "pet_level"{cid, niv}. Signal `change(cid)`.

### Cerveaux : scripts/creatures/brain_allie.gd (terre), brain_allie_mer.gd (nageurs et poissons), brain_allie_air.gd (volants et oiseaux)
Créés par `Creatures.cerveau_allie(c, fiche)` quand une bête est adoptée ou revient dans le monde. Ils lisent `ordre`, `poste`, `cible` et agissent : suivre en formation sans gêner le maître, défendre (attaque ce qui a blessé ou chasse le maître ou un autre compagnon), garder un rayon de 22 m, attaquer la cible désignée, fuir à moins de 15 % de vie seulement si inoffensif. Les coups passent par `Creatures.wound(victime, dégâts, auteur)` ; une proie tuée par un compagnon donne butin et expérience au maître et de l'expérience au compagnon. Les sauvages ripostent et peuvent choisir un compagnon pour cible.
Un compagnon n'est jamais blessé par un joueur, un piège, une baliste ou un autre compagnon.

### Monter : scripts/player/monture.gd (Node, `Game.player.monture`)
`Game.player.mount` : cid monté, 0 sinon. **La position du joueur est celle de l'origine de la monture** (au sol pour les marcheurs, au centre pour la mer et l'air). La caméra et le corps du joueur sont relevés jusqu'à l'assise. Le cavalier calcule le déplacement chez lui ; l'hôte pose la créature sur la position du cavalier et la diffuse ; chez le cavalier la créature suit sans retard ; chez les autres, l'avatar du cavalier est posé sur l'assise de la créature affichée. État d'avatar : "monte".
Coup reçu en selle : 35 % pour le cavalier, 65 % pour la monture. Monture à terre ou morte, cavalier mort ou parti : descente forcée.

### Interface
Écran « Compagnons » (touche `compagnons`, L) : liste, fiche, ordres, nom, selle, soin, relâcher. Roue des ordres (touche `siffler`, clic molette). Infos de visée : jauges de sommeil et de confiance, aliments aimés. En selle : vie et souffle de la monture, rappel des touches. Carte : compagnons. Bestiaire : aliments, moyen de l'approcher, monture ou talent.
