class_name CreatureBrain extends RefCounted
## Base des cerveaux (hote). think() est appele de temps en temps, update() a chaque pas de mouvement.
var c: Creature; var m: Creatures; var d: Dictionary
var herd: Dictionary ## {id, home:Vector3, members:Array[CreatureBrain], goal:Vector3, t:float}
var spd := 0.0; var want_yaw := 0.0; var want_spd := 0.0; var vmax := 1.0
var next_think := 0.0; var last_think := 0.0; var acc := 0.0
var target := 0; var aware := 0.0; var cd := 0.0
var kb := Vector3.ZERO ## recul
var act := ""; var act_t := 0.0; var act_hit := false; var act_to := Vector3.ZERO; var act_w := 0.0; var act_end := 0.0
var stealthy := false ## a l'affut : ne se signale pas
var lien := 0 ## 0 libre, 1 entravee, 2 endormie, 3 reprend son vol (voir capture.gd)
var allie := false ## compagnon d'un joueur
func start(cr: Creature, mg: Creatures, h: Dictionary) -> void:
	c = cr; m = mg; d = cr.def; herd = h; h.members.append(self); vmax = float(d.spd); want_yaw = c.yaw
	if c.alpha: vmax *= [1.14, 1.0, 1.1, .94][c.variant]
	init()
func init() -> void: pass
func think(_dt: float) -> float: return .5 ## renvoie le delai avant la prochaine reflexion
func update(_dt: float) -> void: pass
func heard(_p: Vector3, _k: float) -> void: pass
func damaged(_peer: int, _from: Vector3, _part: float) -> void: pass
func gone() -> void: herd.members.erase(self); var p := prey(); if p and p.held == c.id: p.held = 0
func bitten(_by: Creature) -> void: pass ## mordue par une autre bete
func sombre() -> void: ## le sommeil ou la bola la prend : elle lache tout
	var p := prey(); if p and p.held == c.id: p.held = 0; m.status(p, "lache", 0.0)
	target = 0; aware = 0.0; act = ""; act_t = 0.0; stealthy = false; c.look_at_peer = 0
func eveil(p: CreaturePrey) -> void: if p: damaged(p.peer, p.pos, 0.0) ## libre de nouveau ; p : qui la nourrissait
func effraye(p: Vector3, _t: float) -> void: heard(p, 1.0) ## un cri terrible : elle s'enfuit si elle le peut
## La proie : un joueur (target > 0) ou une bete (target = -id), vue alors comme un joueur.
func prey() -> CreaturePrey: return m.cible(target)
func ecart(p: CreaturePrey) -> float: return flat(p.pos - c.pos).length() - p.corps ## jusqu'au flanc de la proie
## Tous ceux que ses coups peuvent toucher : joueurs, compagnons debout et la bete qu'elle combat ; pour un compagnon, les sauvages des alentours.
func victimes() -> Array:
	if allie: return m.sauvages(c.pos, 14.0 + c.radius)
	var l: Array = m.prey.values()
	for a in m.allies: if a.fiche.cav == 0: var q := m.bete(a.c.id); if q: l.append(q)
	if target < 0: var p := prey(); if p and not p in l: l.append(p)
	return l
func rival(r: float, eau := false) -> Creature: ## compagnon le plus proche a portee, debout ; eau : seulement ceux qui nagent
	var best: Creature = null
	for i: int in Game.dressage.par_id if Game.dressage else {}:
		var o: Creature = m.list.get(i)
		if o == null or o.dead or (eau and o.st != Creature.St.NAGE) or Game.dressage.fiche_de(i).get("terre", 0.0) > 0.0: continue
		var l := o.pos.distance_to(c.pos) * (3.0 if o.def.k in ["fish", "bird"] else 1.0) # les toutes petites betes attirent peu
		if l < r: r = l; best = o
	return best
func dmg() -> float: return float(d.dmg) * ([1.6, 1.5, 1.7, 1.75][c.variant] if c.alpha else 1.0)
func reach() -> float: return float(d.rng) * (1.25 if c.alpha else 1.0)
## Nageurs : borne le tangage pour que ni le museau ni la queue n'entrent dans le fond.
func trim(p: float, r: float) -> float:
	var l := c.rig._size * c.size_ * .5; var f := c.fwd() * l; var a := c.pos + f; var b := c.pos - f
	var lo := asin(clampf((m.h(a.x, a.z) + r - c.pos.y) / l, -1.0, 1.0)); var hi := asin(clampf((c.pos.y - m.h(b.x, b.z) - r) / l, -1.0, 1.0))
	return clampf(p, lo, hi) if lo <= hi else (lo + hi) * .5
static func flat(v: Vector3) -> Vector3: return Vector3(v.x, 0, v.z)
static func yaw_of(v: Vector3) -> float: return atan2(-v.x, -v.z)
static func dir_of(y: float) -> Vector3: return Vector3(-sin(y), 0, -cos(y))
func begin(a: String, w: float, e: float, to := Vector3.ZERO, net := "", arg := -1.0) -> void:
	act = a; act_t = 0.0; act_hit = false; act_w = w; act_end = e; act_to = to
	m.send_act(c, net if net != "" else a, to, arg if arg >= 0.0 else w)
## Detection d'un joueur par la vue, l'ouie et l'odorat. Renvoie le gain d'attention par seconde.
func perceive(p: CreaturePrey, cone: float) -> float:
	var to := p.pos + Vector3(0, 1.1, 0) - (c.pos + Vector3(0, c.height * .85, 0)); var dist := to.length()
	var see := float(d.see) * (1.15 if c.alpha else 1.0) * p.sight * (.75 + .25 * m.biome_open(c)) * p.stealth
	if m.night: see *= 1.15 if d.get("heure", "") == "nuit" else .8
	var gain := 0.0
	if float(p.marks.get("saigne", 0.0)) > m.clock: see *= m.ALT_BLOOD
	if dist < p.noise: gain = 1.0 + (1.0 - dist / p.noise) * 1.5
	if dist < 2.5 + c.radius: return 6.0
	var ang := absf(wrapf(yaw_of(to) - c.yaw, -PI, PI))
	if ang > cone: see *= .3
	if dist < see and m.line_of_sight(c, p, dist): gain = maxf(gain, 1.6 + 5.5 * (1.0 - dist / see))
	return gain
func sees(p: CreaturePrey) -> bool:
	var dist := c.pos.distance_to(p.pos)
	return dist < float(d.see) * 1.6 * p.sight and m.line_of_sight(c, p, dist)
## Degats sur une proie, plus les suites propres a l'espece : hemorragie, venin, engourdissement, brulure.
func hurt(p: CreaturePrey, k: float, knock: float) -> void:
	m.hurt_prey(c, p, dmg() * k, knock)
	if k < .5: return
	if d.get("saigne", false) and randf() < .5: m.status(p, "saigne", 9.0, .5 + d.tier * .35, c)
	if d.get("venin", false) and randf() < .75: m.status(p, "venin", 7.0, .8 + d.tier * .4, c)
	if d.get("gele", false) or (c.alpha and c.variant == 1): m.status(p, "gel", 2.2, 0.0, c)
	if c.alpha and c.variant == 0: m.status(p, "brule", 2.6, 2.0 + d.tier * .4, c)
	if (d.get("projette", false) or (c.alpha and c.variant == 3)) and knock > 4.0: m.status(p, "projete", .1, 5.5 + minf(d.tier, 4) * .8, c)
