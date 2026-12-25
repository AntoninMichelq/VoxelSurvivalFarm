# Voxel Survival Farm : contrat commun (Godot 4.7.1, GDScript, Forward+)
Jeu de survie à la 1re/3e personne, style dessin animé (formes lisses et rondes, aplats de couleur, trait noir), dinosaures ultra agressifs (ils attaquent dès qu'ils voient le joueur), monde procédural infini avec des centaines de biomes, vraie ferme, arbre de compétences, multijoueur (hôte + amis), Windows et Linux. TOUT texte visible est en FRANÇAIS correct, accents compris. Code en GDScript, commentaires brefs en français.

Projet Godot : `godot/`. Outils Python (modèles, icônes, sons) : `tools/`. À lire d'abord : scripts/core/*.gd, data/*.json (généré par tools/data.py), shaders/voxel.gdshader.
Unités : 1 = 1 m. -Z = avant. Mer à y=0. Joueur haut de 1,8 m. Journée = 20 min.

## Règles
- Performance : viser 60 i/s sur un PC moyen ; travail lourd dans WorkerThreadPool ; MultiMesh pour la végétation.
- Zéro erreur ou avertissement de script à l'exécution.

## Réseau
Hôte autoritaire. Toute mutation partagée : Net.register_op(nom, check(op,peer)->bool sur l'hôte, apply(op) partout) puis Net.op(nom, {...}). op.by = auteur. Une op qu'un invité peut demander doit aussi être décrite dans Net.FORMES (champs et types), sinon l'hôte l'ignore. L'hôte donne objets/xp/or avec Net.give(peer, {item:n}, xp, or), blesse avec Net.hurt(peer, dmg, from, knock, why), prévient un joueur avec Net.event(peer, nom, {}). Un invité qui arrive reçoit Save.snapshot(false) : tout état partagé DOIT être inscrit via Save.register(clé, get, set) dans _ready (set est appelé aussitôt si une donnée attend).
Les noeuds de la partie ont des chemins identiques partout (/root/Main/Partie/World, Structures, Creatures, Players, Hud), donc les @rpc y marchent.

## Interfaces publiques (Game.world, etc.)
### World — scripts/world/world.gd (Node3D), dossiers scripts/world, shaders
- height(x: float, z: float) -> float : sol final (creusages compris), appelable partout, rapide. normal(x,z) -> Vector3.
- biome_at(x,z) -> Dictionary {id:int, n:String, clim:String (tempere|chaud|humide|froid|sec|volcan|mer|cristal), temp:float °C de base, danger:0..5, col:Color, fertile:float}
- water_level() = 0.0 ; is_water(x,z) -> bool (height<−0.15) ; temperature(pos) -> float (biome + heure + météo + altitude)
- find_spawn() -> Vector3 plage/prairie sûre ; is_ready_at(pos)->bool
- ray(from, dir, dist) -> Dictionary {} ou {pos, normal, kind:"sol"|"ressource"|"eau", id, res, dist} ; ressource : res = type.
- Ressources (arbres, rochers, filons, buissons, cristaux) : déterministes par graine, op "harvest" {id, tool, tier, power}. L'hôte suit les PV, tire le butin (Net.give avec xp), la ressource disparaît (arbre qui tombe en voxels, éclats) et repousse après ~3 jours. Déracinage à la main possible pour fibres, baies, champignons (interact). hit_info(id)->{n, hp, max, need:"axe|pick|main", tier}.
- op "dig" {x,z,r,d} : baisse (d>0) ou remonte le sol ; l'hôte donne terre/sable/argile/pierre. flatten(x,z,r) pour les constructions (op "flatten").
- colliders d'arbres/rochers proches du joueur sur la couche 3. Le SOL n'a pas de collider : tout le monde utilise height().
- burst(pos, color, n) : éclats ronds. Ciel, soleil, lune, étoiles, nuages, brouillard, météo, eau sont à World.
- map_color(x,z)->Color pour la carte ; discovered biomes : signal biome_entered(b) pour le joueur local.
### Structures — scripts/farm/structures.gd (Node3D), dossier scripts/farm : constructions + ferme
- structures: Dictionary id->{id,b(type),pos,rot,hp,data} ; nearest_station(pos, dist)->Array[String] des postes ("feu","etabli",...) ; heat_at(pos)->float ; sheltered(pos)->bool (toit) ; light, serre.
- Ops "place" {b,pos,rot}, "remove" {id}, "damage_build" {id,dmg}, "till" {x,z}, "plant" {x,z,crop}, "water" {x,z}, "harvest_crop" {x,z}, "fertilize", "open"/"store" coffres, "sell"/"buy" au comptoir, "sleep".
- snap(b, pos, rot)->Dictionary {pos,rot,ok,why} pour le fantôme de construction. Parcelles sur grille de 1 m, posées sur World.height.
- ray(from,dir,dist)->Dictionary {} | {kind:"structure",id,pos,dist} | {kind:"culture",x,z,pos,dist,ripe:bool,...}. interact(id) : porte, lit, coffre, comptoir, etc. (ouvre l'UI par Game.event). info(hit)->String texte d'aide contextuel.
- damage_near(pos, r, dmg) utilisé par les dinosaures ; blocked(from,to,coup)->id mur (ou flanc de fondation, sauf pour un coup) sur le chemin ou 0 ; ouverture(a,b,rayon)->porte ouverte ou arche par où passer ; scare_at(pos)->bool épouvantail.
### Creatures — scripts/creatures/creatures.gd (Node3D), dossier scripts/creatures
- Simulation sur l'hôte seulement, diffusion ~12 Hz en paquets compacts non fiables, interpolation chez les invités.
- list: Dictionary id->noeud Creature (kind, hp, max_hp, alpha, pos) ; ray(from,dir,dist)->{} | {kind:"creature",id,pos,dist,crit:bool} ; hit(id,dmg,from,why) envoie l'op "hit" ; noise(pos, radius) alerte ; spawn_at(kind,pos,alpha)(hôte).
- Mort : butin et xp au tueur, bouffées et étoiles, Net.event(peer,"kill",{kind,tier,alpha}).
### Player — scripts/player/players.gd (Node3D ; crée le joueur local et les avatars distants), dossier scripts/player
- Game.player (CharacterBody3D) : inv (Inventory), level, xp, gold, points, skills:{id:rang}, hp,max_hp,hunger,thirst,stam,air,temp, buffs ; signaux stats_changed, inv_changed, level_up, died, slot_changed.
- fx(name)->float somme des effets de compétences ; receive(items,xp,gold) ; hurt(dmg,from,knock,why) ; learn(id)->bool ; can_learn(id) ; craft(recipe_index)->bool ; known(recipe)->bool ; use/eat/equip(slot) ; stealth()->float ; peer_positions via Game.players_root.positions()->{peer:Vector3} (vivants), Game.players_root.stealth_of(peer).
- Inventory : slots Array[36] de null|{id,n,dur?,data?} ; 0..8 = barre rapide ; add/remove/count/has/move/split ; equip {casque,plastron,jambieres,cape}.
- quests : quests_done:int, progression de Data.quests[quests_done].
- Tutoriel : progress.tuto (scripts/tuto/tuto.gd), missions propres à chaque joueur, clé personnelle « tuto » de la sauvegarde. Il écoute sans rien décider : Net.fait(n, d) (opération acceptée par l'hôte, d.by = auteur), Game.event, creatures.acte(bête, type). Nouvelle mission : une ligne dans chapitres.gd et un geste(id) dans tuto.gd. Partie d'avant le tutoriel : ce que les compteurs prouvent est coché sans récompense.
### Hud — scripts/ui/hud.gd (CanvasLayer), scripts/ui/menu.gd (menu principal), dossier scripts/ui
- Apparence isolée dans scripts/ui/skin.gd : 10 habillages possibles, changer d'habillage ne touche qu'à ce fichier. L'habillage par défaut est Sobre (sobre.gd, écrans sobre_*.gd). Un réglage ancien qui demandait un autre habillage retombe sur Sobre (settings.gd). toggle(panel) ; panneaux inventaire/fabrication, compétences, carte, objectifs, coffre, comptoir, construction, pause, réglages, discussion, mort. Game.ui_open = vrai quand un panneau est ouvert (le joueur ignore alors ses commandes, souris visible).
### Sfx — scripts/audio/sfx.gd (autoload), sounds/
- play(nom, volume_db:=0, pitch:=1.0) 2D ; at(nom, pos, volume_db:=0, pitch:=1.0) 3D. Ambiances, musique et bruits du corps (faim, froid, souffle court) gérés seuls d'après Game. Son absent = silence, sans erreur. `nom_1`, `nom_2`… sont des variantes tirées au hasard.
- Aides : sol(pos, hauteur du terrain) -> bruit de pas de la matière ; poste(station, fini) -> bruit d'un atelier ; Structures.son_mat("coup"|"casser"|"poser", pièce) -> selon bois, pierre ou fer. Sur un appel 3D de priorité 3 ou plus et proche (assaut, grand cri), musique et ambiances baissent de 7 dB.
- Noms : pas_(herbe terre feuilles bois plancher pierre sable neige eau armure geant), balayage(_epee _lourd _lance), coup_(bois pierre metal chair corne), assaut(_geant) au début d'une attaque puis morsure griffe queue crachat decharge ; atelier : poste_* à l'approche, fait_* et fabriquer à la fin ; interface : survol clic valider refuser onglet glisser deposer ouvrir fermer.
- Cris : 25 familles, réparties et accordées à la taille dans tools/data_cris.py. Fichiers fabriqués par tools/sons_banque.py à partir des prises listées dans LICENCES/SOUNDZA-LICENSE.txt ; `--controle` mesure tout.

## Événements Game.event
"kill"{kind,tier,alpha} "collect"{id,n} "craft"{id,n} "place"{b} "eat"{id} "till"{} "plant"{crop} "harvest"{crop,n} "sell"{gold} "biome"{id,n} "skill"{id} ; UI : "open_chest"{id} "open_shop"{id} "open_station"{st} "slept"{} "alerted"{kind,id} (un dinosaure t'a vu) "fish"{...}

## Modèles (GLB, mesh avec couleurs de sommets + UV codés, voir voxel.gdshader ; passer par l'autoload Models)
- creatures/<id> : hiérarchie d'objets nommés body, neck, head, jaw, tail1..3, thigh_/shin_/foot_/arm_L|R, leg_fl/low_fl (f/b,l/r → leg_fL, low_bR…), wing_/wtip_L|R, fin_fL…, pivots aux articulations. joueur : body, head, arm_L/R, thigh_, shin_.
- trees/<id>_lod0|1|2|3, props/<id> et <id>_loin, crops/<id>_0..3, build/<id> (mur_porte : enfant "porte" pivotant), items/<id>, icons/<item>.png (96 px, transparent).
- Arbres : chene bouleau erable cerisier pin sapin sapin_neige sequoia palmier jungle fougere_arbo bambou acacia baobab cactus saule mangrove mort brule champi_geant cristal_geant corail
- Props : herbe herbe_haute fougere fleur_rouge fleur_jaune fleur_bleue fleur_blanche buisson buisson_baies champignon champi_lumineux roseau nenuphar algue corail_a corail_b coquillage rocher_a rocher_b rocher_mousse rocher_neige rocher_lave galet branche filon_charbon filon_cuivre filon_fer filon_cristal filon_ambre os_geant crane nid cocotier_fruit souche nuage_a nuage_b nuage_c fleche
### Formes — scripts/core/formes.gd (class_name)
- Toutes les petites formes rondes faites par le code : maillages (boule, goutte, flamme, bouffée, étoile, nuage, poing, paume, bras) et matières (lueur, doux, jauge, bulle), gardés une fois créés. `Formes.Peau` assemble des tubes, boules et anneaux de couleur ; `Formes.feu()` donne flammes et fumée.
