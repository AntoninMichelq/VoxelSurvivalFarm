# Voxel Survival Farm

Un jeu de survie et de ferme en petits voxels, avec des dinosaures très méchants. Pour Windows et Linux, seul ou jusqu'à 8.

![Le menu du jeu](docs/images/menu.jpg)

## Télécharger et jouer

**[Télécharger la dernière version](https://github.com/AntoninMichelq/VoxelSurvivalFarm/releases/latest)**

1. Prends le fichier `Windows.zip` ou `Linux.zip`, puis décompresse-le.
2. Lance `VoxelSurvivalFarm.exe` sous Windows, ou `VoxelSurvivalFarm.x86_64` sous Linux. Il n'y a rien à installer.

Si Windows affiche « Windows a protégé votre ordinateur », clique sur « Informations complémentaires », puis « Exécuter quand même » : le jeu n'est pas signé.

Il faut une carte graphique compatible Vulkan. Sinon, le jeu passe en OpenGL.

## Ce qu'il y a dans le jeu

- **Un monde sans fin**, avec 660 biomes, la nuit, la météo et la mer où l'on peut nager.
- **192 espèces** : dinosaures, reptiles volants, bêtes marines, oiseaux, poissons, insectes et mammifères. Les prédateurs attaquent dès qu'ils te voient.
- **Des compagnons** : chaque espèce s'apprivoise, te suit et se bat pour toi. 105 d'entre elles se montent, sur terre, en mer et dans les airs.
- **Une vraie ferme** : labourer, semer, arroser, récolter, cuisiner, vendre, remplir des commandes.
- **Une construction complète** : 97 pièces, 4 matériaux, plans de maison, réparation, peinture, pièges et cloche d'alarme.
- **Un carnet de tutoriel** : 50 missions pour apprendre à jouer, à son rythme.
- **Une progression** avec 58 compétences en 5 branches, des objectifs et un bestiaire.
- **Le multijoueur** sur le même réseau, ou par internet.

| | |
|---|---|
| ![Un utahraptor pour monture](docs/images/monture.jpg) | ![En vol sur un quetzalcoatlus](docs/images/vol.jpg) |
| ![Des compagnons contre un carnotaure](docs/images/compagnons.jpg) | ![Savane](docs/images/savane.jpg) |
| ![Jungle](docs/images/jungle.jpg) | ![Une maison](docs/images/maison.jpg) |
| ![L'intérieur](docs/images/interieur.jpg) | ![Le sac et la fabrication](docs/images/sac.jpg) |
| ![L'arbre de compétences](docs/images/arbre.jpg) | ![L'écran des compagnons](docs/images/troupe.jpg) |
| ![Le carnet de tutoriel](docs/images/tutoriel.jpg) | ![Le mode construction](docs/images/construire.jpg) |

![Quelques-uns des dinosaures](docs/images/creatures.jpg)

## Commandes (clavier AZERTY)

| Touche | Action | Touche | Action |
|---|---|---|---|
| Z Q S D | se déplacer | Souris | regarder |
| Espace | sauter, remonter | Maj | courir |
| Ctrl | s'accroupir, plonger | E | interagir |
| Clic gauche | attaquer, utiliser | Clic droit | viser, se protéger |
| Tab | sac et fabrication | K | arbre de compétences |
| B | construire | J | objectifs et bestiaire |
| M | carte | V | vue à la 3e personne |
| L | compagnons | Clic molette | siffler, maintenir pour les ordres |
| O | carnet de tutoriel | | |

Toutes les touches se changent dans Réglages > Touches.

## Jouer à plusieurs

- **Même réseau** : un joueur choisit Multijoueur, puis Héberger. Sa partie apparaît chez les autres.
- **Par internet** : l'hôte ouvre le port UDP 24545 sur sa box et donne son adresse, ou tout le monde passe par un réseau virtuel comme Tailscale ou ZeroTier.

Tout le monde doit avoir la même version du jeu.

## Ouvrir le projet

Le jeu est fait avec [Godot 4.7.1](https://godotengine.org/download/archive/4.7.1-stable/). Ouvre le dossier `godot/` dans l'éditeur, puis lance la scène principale.

| Dossier | Contenu |
|---|---|
| `godot/` | le projet Godot : scripts, modèles, sons, données |
| `blend/` | les modèles en fichiers Blender |
| `tools/` | les scripts Python qui fabriquent les modèles, les icônes, les sons et les données |
| `docs/` | la description technique des systèmes |

Les éléments tiers et leurs licences sont dans [LICENCES](LICENCES/README.md).
