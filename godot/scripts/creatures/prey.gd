class_name CreaturePrey extends RefCounted
## Ce que l'hote sait d'un joueur vivant, mis a jour une fois par image et partage par toutes les creatures.
var peer := 0
var bete: Creature ## une bete vue comme une proie (compagnon, ou sauvage visee par un compagnon ; peer vaut alors -id) ; null : un joueur
var corps := 0.0 ## rayon a retrancher des distances : 0 pour un joueur a pied, le flanc de la bete ou de la monture sinon
var monture: Creature ## la bete que ce joueur chevauche
var vu := -1 ## image de la derniere mise a jour (betes)
var pos := Vector3.ZERO
var vel := Vector3.ZERO ## vitesse lissee
var stealth := 1.0 ## multiplicateur de detection (1 = normal, plus petit = plus discret)
var noise := 0.0 ## rayon audible des pas, en metres
var in_water := false ## nage ou flotte (pas de fond sous les pieds)
var level := 1
var forward := Vector3.ZERO ## direction du regard si connue
var sheltered := false
var sight := 1.0 ## ce que le temps qu'il fait autour de lui laisse voir (1 = clair)
var ground := 0.0
var hunters := 0 ## creatures terrestres en chasse
var biters := 0 ## creatures engagees au corps a corps
var marks := {} ## etat -> instant de fin (horloge des creatures)
var held := 0 ## id de la bete qui le tient dans sa gueule
var struggle := 0 ## coups donnes pour se degager
