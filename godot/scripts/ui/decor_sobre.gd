extends Node3D
## Fond du menu Sobre : un coin de savane pris dans le vrai monde du jeu, un tyrannosaure qui rode, l'herbe au vent,
## un joueur assis sur son banc devant le feu de camp.
## Le menu affiche d'abord ui_assets/fond_menu.jpg, la meme vue figee, puis l'efface quand `pret` devient vrai.
## Trop lent pour la machine : `lourd` devient vrai et le menu revient a l'image.
const GRAINE := 12345
const HEURE := 8.6
const LIEU := Vector3(1624.5, 1.9, -4024.5) ## x, hauteur des yeux, z
const CAP := 1.68
const HAUT := .015 ## la camera regarde un peu au-dessus de l'horizon
const FOV := 66.0 ## vertical, en 16/9
const RONDE := Rect2(6.6, 16.4, 4.8, 3.6) ## ellipse du tyrannosaure vue de la camera : centre (droite, avant) puis rayons
const PAS := 1.35 ## vitesse de marche, m/s
const PAUSES := [.75, .27] ## fractions du tour ou il s'arrete : il fixe la camera, puis l'horizon
const FEU := Vector2(2.7, 6.6) ## feu de camp vu de la camera : droite, avant
const SIEGE := Vector2(4.25, 6.9) ## banc du campeur, tourne vers le feu
const BANC := 34 ## images figees avant de montrer la scene : les textures et l'herbe se posent
static var lourd := false

## Le monde du jeu, avec une vue plus courte ; il ne se regle que si l'image change.
class Monde extends "res://scripts/world/world.gd":
	var _vu := []
	func _configure() -> void:
		var q := clampi(int(Settings.v.qualite), 1, 3)
		var omb: bool = Settings.v.ombres
		if _vu == [q, omb]:
			return
		_vu = [q, omb]
		var vue: float = [0.0, 300.0, 360.0, 440.0][q]
		terrain.configure(vue, [.62, .8, 1.0, 1.2][q], omb)
		flora.configure(q, .75, omb)
		grass.configure(q)
		sky.configure(q, vue, omb)
		sky.sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS # bien moins de geometrie qu'en jeu
		sky.sun.directional_shadow_split_1 = .3
		sky.sun.directional_shadow_max_distance = 70
var cam := Camera3D.new()
var monde: Monde
var bete := CreatureRig.new()
var volants: Array[CreatureRig] = []
var campeur := CreatureRig.new()
var _lampe := OmniLight3D.new()
var pret := false
var _t := 0.0
var _n := 0
var _u: float = PAUSES[0] ## place sur la ronde, 0 a 1 (il la parcourt a rebours)
var _arret := 7.0
var _fixe := true
var _crie := false
var _y := 0.0
var _mes_t := -3.0
var _mes_n := 0
var _lent := 0
func _ready() -> void:
	Game.seed_ = GRAINE
	Game.time = HEURE
	Game.weather = "clair"
	monde = Monde.new()
	monde.name = "Monde"
	monde.focus = Vector3(LIEU.x, 0, LIEU.z)
	add_child(monde)
	add_child(cam)
	cam.current = true
	cam.near = .1
	cam.far = 1200
	seed(7) # meme pose de depart que sur l'image figee
	add_child(bete)
	bete.setup("tyrannosaure")
	bete.ground = monde.height
	for i in 3:
		var v := CreatureRig.new()
		add_child(v)
		v.setup("pteranodon")
		volants.append(v)
	_camp()
	cam.add_child(Models.contour(1.5, true))
	randomize()
	_y = _sol(_place(_u))
	_cadrer()
	_vivre(0)
## Largeur fixe sur les ecrans larges, hauteur fixe sinon : exactement le cadrage de l'image figee.
func _cadrer() -> void:
	var z := Vector2(get_viewport().get_visible_rect().size)
	var large := z.x / maxf(1, z.y) >= 16.0 / 9
	cam.keep_aspect = Camera3D.KEEP_WIDTH if large else Camera3D.KEEP_HEIGHT
	cam.fov = rad_to_deg(2 * atan(tan(deg_to_rad(FOV) * .5) * 16.0 / 9)) if large else FOV
	cam.position = Vector3(LIEU.x, monde.height(LIEU.x, LIEU.z) + LIEU.y + sin(_t * .23) * .05, LIEU.z)
	cam.rotation = Vector3(HAUT + sin(_t * .17) * .004, CAP - sin(_t * .11) * .022, 0)
func _ici(d: Vector2) -> Vector3: ## droite et avant de la camera, vers le monde
	return Vector3(LIEU.x, 0, LIEU.z) + Basis(Vector3.UP, CAP) * Vector3(d.x, 0, -d.y)
func _camp() -> void:
	var f := _ici(FEU)
	var b := _ici(SIEGE)
	f.y = monde.height(f.x, f.z)
	b.y = monde.height(b.x, b.z)
	var cap := atan2(b.x - f.x, b.z - f.z)
	for e in [["build/feu_camp", f, .5], ["build/banc", b, cap]]:
		var n := Models.instance(e[0])
		add_child(n)
		n.position = e[1]
		n.rotation.y = e[2]
	var feu := Formes.feu()
	feu.emission_points = PackedVector3Array([Vector3.ZERO, Vector3(.12, -.03, .06), Vector3(-.11, -.03, .08), Vector3(.02, -.03, -.13)])
	add_child(feu)
	feu.position = f + Vector3.UP * .22
	feu.scale = Vector3.ONE * 1.5
	feu.scale_amount_min = .19
	feu.scale_amount_max = .32
	feu.initial_velocity_min = .35
	feu.initial_velocity_max = .9
	feu.gravity = Vector3(0, 1.4, 0)
	feu.emitting = true
	feu.get_node("Fumee").position.y = .5
	feu.get_node("Fumee").emitting = true
	_lampe.light_color = Color(1, .62, .28)
	_lampe.omni_range = 6
	add_child(_lampe)
	_lampe.position = f + Vector3.UP * .9
	add_child(campeur)
	campeur.setup("joueur")
	campeur.position = b
	campeur.rotation.y = cap
	campeur.state = "sit"
	campeur.look = f + Vector3.UP * .5
	for q in [f, b]: # la place est nette avant que le decor se construise
		for e in monde.flora.near(q.x, q.z, 1.9):
			monde.flora.gone[e.id] = INF
	monde.clear_grass(f.x, f.z, 1.5)
	monde.clear_grass(b.x, b.z, 1.2)
func _place(u: float) -> Vector3: ## un point de la ronde, dans le monde
	var a := u * TAU
	return _ici(RONDE.position + Vector2(cos(a), sin(a)) * RONDE.size)
func _sol(p: Vector3) -> float: ## sol adouci : le corps ne saute pas a chaque marche
	var h := 0.0
	for q in [Vector2.ZERO, Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
		h += monde.height(p.x + q.x, p.z + q.y)
	return h * .2
func _process(dt: float) -> void:
	if not pret:
		if monde.progress() >= 1.0 and monde.jobs.pending() == 0:
			_n += 1
			pret = _n > BANC
		return
	_t += dt
	_vivre(minf(dt, .1))
	_cadrer()
	_mesurer(dt)
func _vivre(dt: float) -> void:
	var oeil := cam.global_position
	_lampe.light_energy = 1.6 + sin(_t * 11.0) * .15 + sin(_t * 17.3) * .12
	if _arret > 0: # il s'arrete ; devant la camera, il la fixe et rugit
		_arret -= dt
		bete.speed = 0
		bete.state = "alert" if _fixe else "idle"
		bete.look = oeil if _fixe and _arret < 5.2 else Vector3.INF
		if _fixe and _arret < 3.6 and not _crie and dt > 0:
			_crie = true
			bete.roar(2.2)
	else:
		var u0 := _u
		_u -= dt * PAS * .002 / maxf(.001, _place(_u).distance_to(_place(_u + .002)))
		bete.speed = PAS
		bete.state = "walk"
		bete.look = Vector3.INF
		for i in 2:
			if u0 > PAUSES[i] and _u <= PAUSES[i]:
				_arret = [7.0, 3.5][i]
				_fixe = i == 0
				_crie = false
		_u = fposmod(_u, 1.0)
	var p := _place(_u)
	var av := _place(_u - .01) - p
	_y = lerpf(_y, _sol(p), 1.0 - exp(-dt * 4))
	bete.position = Vector3(p.x, _y, p.z)
	bete.rotation.y = atan2(-av.x, -av.z)
	for i in volants.size(): # trois pteranodons tournent au loin
		var an := _t * .07 + i * .5
		var c := Vector3(LIEU.x, cam.position.y + 34 + i * 4 + sin(_t * .4 + i) * 1.5, LIEU.z) + Basis(Vector3.UP, CAP) * Vector3(30, 0, -95)
		var r := 34.0 + i * 6
		volants[i].position = c + Vector3(cos(an), 0, sin(an)) * r
		volants[i].rotation = Vector3(0, atan2(sin(an), -cos(an)), .25)
		volants[i].speed = 9
		volants[i].state = "glide" if fposmod(_t * .13 + i * .4, 1) < .7 else "fly"
## Deux mesures de suite sous 28 images par seconde : la scene laisse la place a l'image.
func _mesurer(dt: float) -> void:
	_mes_t += dt
	if _mes_t < 0:
		return
	_mes_n += 1
	if _mes_t < 2.5:
		return
	_lent = _lent + 1 if _mes_n / _mes_t < 28 else 0
	_mes_t = 0
	_mes_n = 0
	if _lent >= 2:
		lourd = true
