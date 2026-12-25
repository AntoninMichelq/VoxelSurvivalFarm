extends Node
## Tout le son du jeu : effets 2D et 3D, ambiances selon le lieu et l'heure, musique adaptative.
##   Sfx.play("clic")   Sfx.at("cri_trex", position, volume_db, hauteur)
## "nom" joue nom.wav ou une variante nom_1, nom_2... au hasard. Un son absent = silence, sans erreur.
const DIR := "res://sounds/"
const NB_2D := 16 ; const NB_3D := 40
const MAX_PAR_NOM := 5 ## voix simultanees d'un meme son
## Portee des sons 3D : prefixe -> [distance de reference, distance maximale, priorite]. Le plus long prefixe gagne.
const PORTEE := {
	"": [6.0, 55.0, 1], "pas_": [3.0, 28.0, 0], "pas_geant": [15.0, 150.0, 2], "coup_": [7.0, 65.0, 1], "coup_pierre": [9.0, 80.0, 1],
	"arbre_tombe": [16.0, 160.0, 2], "casser": [9.0, 80.0, 1], "cloche": [24.0, 180.0, 3], "piege": [10.0, 90.0, 2], "arc": [6.0, 50.0, 1], "tonnerre": [250.0, 4000.0, 3], "plouf": [9.0, 80.0, 1],
	"cri_": [18.0, 170.0, 2], "cri_petit": [7.0, 70.0, 1], "cri_raptor": [15.0, 150.0, 2], "cri_grand": [28.0, 280.0, 3], "cri_trex": [45.0, 480.0, 4], "cri_hadro": [26.0, 260.0, 2], "cri_corne": [24.0, 240.0, 2], "cri_cuirasse": [20.0, 200.0, 2], "cri_sauropode": [34.0, 340.0, 2], "cri_mammouth": [30.0, 300.0, 2],
	"cri_vol": [28.0, 280.0, 2], "cri_mer": [28.0, 260.0, 3], "cri_baleine": [26.0, 240.0, 1], "cri_croco": [18.0, 170.0, 2], "cri_serpent": [9.0, 85.0, 2], "cri_insecte": [8.0, 80.0, 1], "cri_libellule": [6.0, 50.0, 1], "cri_grenouille": [6.0, 55.0, 0], "cri_mouette": [11.0, 110.0, 0], "cri_corbeau": [10.0, 100.0, 0], "cri_chouette": [11.0, 110.0, 0], "cri_canard": [7.0, 65.0, 0], "chevrote": [10.0, 95.0, 1],
	"assaut": [13.0, 110.0, 3], "assaut_geant": [24.0, 200.0, 4], "grogne": [7.0, 60.0, 1], "grogne_geant": [15.0, 130.0, 2], "morsure": [9.0, 70.0, 2], "griffe": [9.0, 70.0, 2], "queue": [12.0, 90.0, 2], "coup_corne": [11.0, 90.0, 2], "crachat": [10.0, 80.0, 2], "decharge": [12.0, 100.0, 2], "ailes": [9.0, 75.0, 1],
	"porte": [6.0, 45.0, 1], "coffre_": [4.0, 28.0, 1], "poste_": [4.0, 28.0, 1], "poser": [6.0, 50.0, 1], "ploc": [5.0, 40.0, 1], "arbalete": [7.0, 60.0, 1], "cri_fauve": [26.0, 260.0, 2], "souffle": [14.0, 130.0, 2], "bruisse": [7.0, 60.0, 2], "oiseau": [9.0, 95.0, 0], "dodo": [6.0, 55.0, 0], "sifflet": [14.0, 130.0, 2], "sifflet_long": [20.0, 180.0, 2], "bola": [4.0, 32.0, 1], "bola_prise": [9.0, 75.0, 2], "selle": [5.0, 40.0, 1], "monter": [5.0, 40.0, 1], "apprivoise": [8.0, 60.0, 2],
	"mache": [5.0, 42.0, 0], "mache_petit": [3.5, 25.0, 0], "mache_geant": [9.0, 80.0, 1], "bete_terre": [16.0, 150.0, 3], "galop": [7.0, 60.0, 0], "blesse": [8.0, 70.0, 2], "mort_joueur": [10.0, 90.0, 2],
}
const INTERFACE := ["clic", "ouvrir", "fermer", "survol", "valider", "refuser", "onglet", "glisser", "deposer", "comptoir", "niveau", "competence", "objectif", "argent", "alerte", "mort_joueur", "apprivoise"]
const AMBIANCES := ["foret", "nuit", "jungle", "vent", "neige", "mer", "sous_eau", "volcan", "pluie", "pluie_toit", "cristal", "ferme", "chute"]
const MUSIQUES := ["menu", "exploration", "ferme", "nuit", "combat"]
## Bruits d'une source posee dans le monde, en boucle : construction -> ambiance.
const SOURCES := {"feu_camp": "amb_feu", "cheminee": "amb_feu", "brasero": "amb_feu", "fourneau": "amb_forge", "arroseur": "amb_arroseur"}
const POSTES := {"feu": ["poste_fourneau", "fait_cuisine"], "fourneau": ["poste_fourneau", "fait_forge"], "forge": ["poste_forge", "fait_forge"], "cuisine": ["poste_cuisine", "fait_cuisine"], "etabli": ["poste_etabli", "fabriquer"]} ## station -> [on s'en approche, objet fini]
const GROGNEURS := ["cri_trex", "cri_grand", "cri_raptor", "cri_fauve", "cri_ours", "cri_loup", "cri_croco"] ## au calme ils grondent au lieu de crier
const GAIN_AMB := 0.75
var underwater := false ## tete sous l'eau (joueur local)
var music := "" ## morceau vise, "" = silence
var _files := {} ## nom -> PackedStringArray des chemins
var _cache := {} ; var _last := {} ## derniere variante jouee
var _p2: Array[AudioStreamPlayer] = [] ; var _p3: Array[AudioStreamPlayer3D] = []
var _born := {} ; var _name := {} ; var _prio := {} ## par lecteur
var _recent := {} ## nom -> [instant ms, position]
var _amb := {} ; var _mus := {} ## nom -> {p, v, to, up, down}
var _fires: Array[AudioStreamPlayer3D] = []
var _heart: AudioStreamPlayer
var _low := {} ## bus -> passe-bas
var _cut := 20000.0 ; var _slow := 0.0 ; var _sea := 0.0 ; var _sea_to := 0.0 ; var _tick := 0
var _chase := 0.0 ; var _sting := 0.0 ; var _farm := 0.0 ; var _hp := -1.0
var _duck := 0.0 ; var _duck_v := 0.0 ; var _faim := 40.0 ; var _froid := 6.0 ; var _halete := 0.0 ## la musique s'efface devant une bete ; bruits du corps
var _want := "" ; var _hold := 0.0 ; var _rest := 0.0 ; var _played := 0.0 ; var _howl := 90.0
var on := true ## faux sans affichage (serveur, tests), sauf option --sons

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	on = DisplayServer.get_name() != "headless" or "--sons" in OS.get_cmdline_user_args()
	_buses()
	if not on: set_process(false); return
	_index()
	for i in NB_2D:
		var p := AudioStreamPlayer.new(); p.bus = &"Effets"; add_child(p); _p2.append(p)
	for i in NB_3D: _p3.append(_new3d())
	for i in 3:
		var f := _new3d(); f.unit_size = 3.5; f.max_distance = 26.0; f.bus = &"Ambiance"; _fires.append(f)
	for a: String in AMBIANCES: _amb[a] = _layer("amb_" + a, &"Ambiance", 0.35, 0.3)
	for m: String in MUSIQUES: _mus[m] = _layer("mus_" + m, &"Musique", 0.3, 0.25)
	_mus.combat.up = 1.6; _mus.menu.up = 0.6; _amb.chute.up = 1.5; _amb.chute.down = 1.2
	get_tree().node_added.connect(_survole)
	_heart = AudioStreamPlayer.new(); _heart.bus = &"Interface"; add_child(_heart)
	Game.event.connect(_on_event)
	Game.started.connect(func() -> void: _chase = 0.0; _farm = 0.0; _rest = 12.0; _hp = -1.0; _slow = 0.0)

func _exit_tree() -> void:
	for p: Node in get_children(): p.call("stop"); p.set("stream", null)
	_cache.clear()
	if on: OS.delay_msec(120) ## laisse le fil audio rendre les lectures en cours avant la fermeture

# --- jouer un son
func has(n: String) -> bool: return _files.has(n)

func play(n: String, volume_db := 0.0, pitch := 1.0) -> void:
	if not on or _too_soon(n, Vector3.INF): return
	var s := _pick(n)
	if s == null: return
	var p := _free_voice(_p2, n, 1) as AudioStreamPlayer
	if p == null: return
	p.stream = s; p.volume_db = volume_db; p.pitch_scale = _vary(n, pitch)
	p.bus = &"Interface" if n in INTERFACE else &"Effets"
	p.play()

func at(n: String, pos: Vector3, volume_db := 0.0, pitch := 1.0) -> void:
	if not on: return
	var r := _reach(n); var loud := db_to_linear(minf(volume_db, 12.0))
	var far: float = r[1] * clampf(loud, 0.3, 2.0)
	if ear().distance_to(pos) > far or _too_soon(n, pos): return
	var s := _pick(n)
	if s == null: return
	var p := _free_voice(_p3, n, r[2]) as AudioStreamPlayer3D
	if p == null: return
	p.stream = s; p.volume_db = volume_db; p.pitch_scale = _vary(n, pitch)
	p.unit_size = r[0]; p.max_distance = far
	p.global_position = pos
	p.play()
	if r[2] >= 3 and not n.begins_with("tonnerre") and ear().distance_to(pos) < far * 0.35: _duck = 1.1 ## une bete qui menace passe devant tout le reste

## Un bouton survole se fait entendre a peine ; un seul branchement pour tous les ecrans.
func _survole(n: Node) -> void:
	if n is BaseButton: n.mouse_entered.connect(func() -> void: if not n.disabled: play("survol"))

## Matiere sous des pieds : construction (bois, pierre, fer), terre labouree, puis terrain du lieu.
func sol(pos: Vector3, fond: float) -> String:
	if pos.y < -0.1 and fond < -0.1: return "pas_eau"
	var s := Game.structures; var w := Game.world
	if pos.y > fond + 0.08 and is_instance_valid(s):
		var x: Dictionary = s.ray(pos + Vector3.UP * 0.5, Vector3.DOWN, 1.3)
		if x.get("kind", "") == "structure": return ("pas_plancher" if str(x.b).begins_with("sol_") or x.b == "radeau" else "pas_bois") if s.fab.matiere(x.b) == "bois" else "pas_pierre"
	if is_instance_valid(s) and s.get("ferme") and s.ferme.plots.has(Vector2i(floori(pos.x), floori(pos.z))): return "pas_terre"
	var clim := str(w.biome_at(pos.x, pos.z).get("clim", "")) if is_instance_valid(w) else ""
	if clim in ["volcan", "cristal"]: return "pas_pierre"
	if clim == "froid": return "pas_neige"
	if pos.y < 0.9 or clim in ["sec", "mer"]: return "pas_sable"
	return "pas_feuilles" if clim == "humide" else "pas_herbe"
func rigide(id: String) -> bool: return ["_os", "_ecaille", "_cristal"].any(func(m: String) -> bool: return id.ends_with(m)) ## armure qui cliquette
func poste(st: String, fini := false) -> String: ## son d'un atelier ; sans atelier, on assemble a la main
	return POSTES[st][1 if fini else 0] if POSTES.has(st) else ("fait_main" if fini else "poste_etabli")

## Position d'ecoute : camera active, sinon joueur.
func ear() -> Vector3:
	var c := get_viewport().get_camera_3d()
	if c: return c.global_position
	return Game.player.global_position if is_instance_valid(Game.player) and Game.player.is_inside_tree() else Vector3.ZERO

func _vary(n: String, pitch: float) -> float:
	return maxf(0.05, pitch * (1.0 if n in INTERFACE else randf_range(0.94, 1.06)))

func _too_soon(n: String, pos: Vector3) -> bool: ## le meme bruit au meme endroit ne se superpose pas a lui-meme
	var t := Time.get_ticks_msec(); var l: Array = _recent.get(n, [])
	if l and t - int(l[0]) < 45 and (pos == l[1] or pos.distance_to(l[1]) < 3.0): return true
	_recent[n] = [t, pos]
	return false

func _reach(n: String) -> Array:
	var best := ""
	for k: String in PORTEE: if n.begins_with(k) and k.length() > best.length(): best = k
	return PORTEE[best]

func _free_voice(pool: Array, n: String, prio: int) -> Node:
	var free: Node = null ; var old: Node = null ; var same: Node = null ; var count := 0
	for p: Node in pool:
		if not p.get("playing"):
			if free == null: free = p
			continue
		if _name[p] == n:
			count += 1
			if same == null or _born[p] < _born[same]: same = p
		if _prio[p] <= prio and (old == null or _prio[p] < _prio[old] or (_prio[p] == _prio[old] and _born[p] < _born[old])): old = p
	var r: Node = same if count >= MAX_PAR_NOM else (free if free else old)
	if r: _born[r] = Time.get_ticks_msec(); _name[r] = n; _prio[r] = prio
	return r

func _pick(n: String) -> AudioStream:
	if not _files.has(n): return null
	var f: PackedStringArray = _files[n]; var i := randi() % f.size()
	if f.size() > 1 and i == int(_last.get(n, -1)): i = (i + 1) % f.size()
	_last[n] = i
	return _load(f[i])

func _load(path: String) -> AudioStream:
	if not _cache.has(path): _cache[path] = load(path) as AudioStream
	return _cache[path]

func _index() -> void:
	var l := ResourceLoader.list_directory(DIR); l.sort()
	for f in l:
		if not f.get_extension() in ["wav", "ogg"]: continue
		var b := f.get_basename(); var cut := b.rfind("_"); var names := [b]
		if cut > 0 and b.substr(cut + 1).is_valid_int(): names.append(b.left(cut))
		for n: String in names:
			var a: PackedStringArray = _files.get(n, PackedStringArray()); a.append(DIR + f); _files[n] = a

func _new3d() -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new(); p.bus = &"Effets"; p.process_mode = Node.PROCESS_MODE_PAUSABLE
	p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	p.attenuation_filter_cutoff_hz = 4500.0; p.attenuation_filter_db = -20.0; p.max_db = 4.0; p.panning_strength = 0.9
	add_child(p)
	return p

# --- bus et volumes
func _buses() -> void:
	for n: String in ["Effets", "Interface", "Ambiance", "Musique"]:
		if AudioServer.get_bus_index(n) < 0:
			AudioServer.add_bus(); AudioServer.set_bus_name(AudioServer.bus_count - 1, n)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, &"Master")
	AudioServer.add_bus_effect(0, AudioEffectHardLimiter.new())
	for n: String in ["Effets", "Ambiance", "Musique"]:
		var f := AudioEffectLowPassFilter.new(); f.cutoff_hz = 20000.0; f.resonance = 0.6
		var b := AudioServer.get_bus_index(n)
		AudioServer.add_bus_effect(b, f); AudioServer.set_bus_effect_enabled(b, 0, false); _low[n] = f
	var r := AudioEffectReverb.new(); r.room_size = 0.72; r.damping = 0.65; r.spread = 0.9; r.hipass = 0.15; r.predelay_msec = 60.0; r.wet = 0.09; r.dry = 1.0
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Effets"), r)
	Settings.changed.connect(_volumes); _volumes()

func _volumes() -> void:
	_duck_v = 0.0
	_vol("Master", float(Settings.v.get("volume", 0.8)))
	_vol("Musique", float(Settings.v.get("musique", 0.5)))
	_vol("Effets", float(Settings.v.get("effets", 1.0))); _vol("Interface", float(Settings.v.get("effets", 1.0)) * 0.8)
	_vol("Ambiance", float(Settings.v.get("ambiance", 1.0)) * GAIN_AMB)

func _vol(bus: String, v: float) -> void:
	var b := AudioServer.get_bus_index(bus)
	AudioServer.set_bus_mute(b, v <= 0.001); AudioServer.set_bus_volume_db(b, linear_to_db(maxf(v, 0.001)))

# --- couches en boucle (ambiances, musiques)
func _layer(file: String, bus: StringName, up: float, down: float) -> Dictionary:
	var p := AudioStreamPlayer.new(); p.bus = bus; add_child(p)
	return {"p": p, "f": file, "v": 0.0, "to": 0.0, "up": up, "down": down}

func _loop(n: String) -> AudioStream:
	var s := _pick(n)
	if s is AudioStreamOggVorbis: s.loop = not n in ["mus_exploration", "mus_ferme"] ## ces deux-la ont une vraie fin
	return s

func _fade(l: Dictionary, dt: float, anywhere: bool) -> void:
	var v: float = l.v; var to: float = l.to
	if v == to: return
	var p: AudioStreamPlayer = l.p
	if to > 0.0 and not p.playing:
		if p.stream == null or not anywhere: p.stream = _loop(l.f) ## une autre version du morceau a chaque retour
		if p.stream == null: l.v = to; return
		p.play(randf() * p.stream.get_length() if anywhere else 0.0)
	v = move_toward(v, to, dt * float(l.up if to > v else l.down)); l.v = v
	if v <= 0.0: p.stop()
	else: p.volume_db = linear_to_db(v)

# --- evenements
func _on_event(n: String, _d: Dictionary) -> void:
	match n:
		"sleeping": if _d.get("on", false): play("dormir")
		"alerted":
			_chase = 22.0
			if _sting <= 0.0: play("alerte"); _sting = 25.0
		"kill": _chase = minf(_chase, 5.0)
		"till", "plant", "harvest": _farm = 45.0

func _process(dt: float) -> void:
	_chase = maxf(0.0, _chase - dt); _sting = maxf(0.0, _sting - dt); _farm = maxf(0.0, _farm - dt)
	_slow -= dt
	if _slow <= 0.0: _slow = 0.4; _observe()
	_choose_music(dt); _efface(dt); _corps(dt)
	for l: Dictionary in _amb.values(): _fade(l, dt, true)
	for l: Dictionary in _mus.values(): _fade(l, dt, false)
	var to := 650.0 if underwater else 20000.0
	if not is_equal_approx(_cut, to):
		_cut = exp(move_toward(log(_cut), log(to), dt * 9.0))
		if absf(_cut - to) < 1.0: _cut = to
		for n: String in _low:
			_low[n].cutoff_hz = maxf(_cut, 1400.0) if n == "Musique" else (maxf(_cut, 5000.0) if n == "Ambiance" else _cut)
			AudioServer.set_bus_effect_enabled(AudioServer.get_bus_index(n), 0, _cut < 19999.0)

## Musique et ambiances baissent le temps d'une menace, puis reviennent en douceur.
func _efface(dt: float) -> void:
	_duck = maxf(0.0, _duck - dt); var to := -7.0 if _duck > 0.0 else 0.0
	if _duck_v == to: return
	_duck_v = move_toward(_duck_v, to, dt * (45.0 if to < _duck_v else 5.0))
	for b: Array in [["Musique", "musique", 0.5, 1.0], ["Ambiance", "ambiance", 1.0, GAIN_AMB]]:
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(b[0]), linear_to_db(maxf(float(Settings.v.get(b[1], b[2])) * b[3], 0.001)) + _duck_v)

## Le corps se plaint : ventre creux, froid, souffle court. Rare et discret, pour prevenir sans lasser.
func _corps(dt: float) -> void:
	var p := Game.player
	if not Game.running or get_tree().paused or not is_instance_valid(p) or p.get("dead") or p.get("sleeping") or underwater: return
	if float(p.hunger) < 25.0: _faim -= dt
	if _faim <= 0.0: _faim = randf_range(45.0, 80.0) if p.hunger > 8.0 else randf_range(25.0, 40.0); play("faim", -7.0)
	if float(p.exposure) < -0.45: _froid -= dt
	if _froid <= 0.0: _froid = randf_range(9.0, 17.0); play("froid", -4.0)
	_halete = maxf(0.0, _halete - dt)
	if float(p.stam) < 12.0 and _halete <= 0.0: _halete = randf_range(2.6, 3.6); play("souffle_court", -6.0)

## Regarde autour du joueur (2 a 3 fois par seconde) et fixe les niveaux vises.
func _observe() -> void:
	var t := {}
	if not Game.running:
		underwater = false; _chase = 0.0; t.foret = 0.3; _heart.stop()
		for f in _fires: f.stop()
		_set_ambience(t)
		return
	var pos := ear(); var w := Game.world; var night := Game.is_night(); var clim := "tempere"
	if is_instance_valid(w) and w.has_method("biome_at"):
		var b: Variant = w.call("biome_at", pos.x, pos.z)
		if b is Dictionary: clim = str(b.get("clim", "tempere"))
	underwater = pos.y < -0.05 and is_instance_valid(w) and w.has_method("is_water") and bool(w.call("is_water", pos.x, pos.z))
	match clim:
		"tempere": t = {"nuit": 0.85} if night else {"foret": 0.85}
		"chaud": t = {"nuit": 0.8, "jungle": 0.15} if night else {"foret": 0.4, "jungle": 0.45}
		"humide": t = {"jungle": 0.5, "nuit": 0.6} if night else {"jungle": 0.95}
		"froid": t = {"neige": 0.8}
		"sec": t = {"vent": 0.65, "nuit": 0.3} if night else {"vent": 0.8}
		"volcan": t = {"volcan": 0.95}
		"cristal": t = {"cristal": 0.8, "vent": 0.15}
		"mer": t = {"mer": 0.7}
	_tick += 1
	if _tick % 3 == 1: _sea_to = _sea_level(w, pos)
	_sea = move_toward(_sea, _sea_to, 0.12)
	t.mer = maxf(float(t.get("mer", 0.0)), _sea * 0.9)
	if clim != "froid" and pos.y > 45.0: t.vent = maxf(float(t.get("vent", 0.0)), clampf((pos.y - 45.0) / 60.0, 0.0, 0.7))
	var meteo: String = w.call("local_weather", pos) if is_instance_valid(w) and w.has_method("local_weather") else Game.weather ## celle d'ici : pas de pluie au desert
	match meteo:
		"pluie", "orage":
			t.pluie = 0.75 if meteo == "pluie" else 1.0
			for a in ["foret", "jungle", "nuit", "neige"]: if t.has(a): t[a] = float(t[a]) * 0.35 ## les betes se taisent
		"neige": t.neige = 1.0
		"tempete_sable": t.vent = 1.0; t.foret = 0.0
		"cendres": t.volcan = maxf(float(t.get("volcan", 0.0)), 0.6)
		"brume": for a: String in t: t[a] = float(t[a]) * 0.7
	var s := Game.structures
	if _farm > 0.0 and not night and float(t.get("pluie", 0.0)) <= 0.0 and clim != "froid": t.ferme = 0.7; t.foret = float(t.get("foret", 0.0)) * 0.7 ## insectes au-dessus des cultures
	if is_instance_valid(s) and s.has_method("sheltered") and bool(s.call("sheltered", pos)):
		var pluie := float(t.get("pluie", 0.0))
		for a: String in t: t[a] = float(t[a]) * (0.2 if a == "pluie" else 0.45)
		t.pluie_toit = pluie
	var pl := Game.player ## l'air siffle en planant, en tombant ou a dos de bete volante
	if is_instance_valid(pl) and not pl.get("dead"):
		var vite: float = (pl.velocity as Vector3).length()
		if pl.gliding or (pl.mount and pl.monture.en_vol): t.chute = clampf(vite / 16.0, 0.25, 0.9)
		elif not pl.on_ground and pl.velocity.y < -9.0: t.chute = clampf((-pl.velocity.y - 9.0) / 14.0, 0.1, 1.0)
	if underwater: t = {"sous_eau": 1.0}
	_set_ambience(t)
	_near_fires(s, pos); _near_crops(s, pos); _hunted(); _heartbeat()
	# cri lointain dans la nuit
	_howl -= 0.4
	if _howl <= 0.0:
		_howl = randf_range(70.0, 200.0) if night else randf_range(200.0, 420.0)
		if not underwater and _chase <= 0.0 and clim != "mer":
			var a := randf() * TAU
			at(["cri_grand", "cri_hadro", "cri_trex", "cri_sauropode", "cri_loup" if night else "cri_corne"][randi() % 5], pos + Vector3(cos(a), 0.1, sin(a)) * randf_range(95.0, 130.0), -6.0, randf_range(0.8, 0.95))

func _set_ambience(t: Dictionary) -> void:
	for a: String in _amb: _amb[a].to = clampf(float(t.get(a, 0.0)), 0.0, 1.0)

func _sea_level(w: Node, pos: Vector3) -> float: ## 0..1 selon la distance a l'eau
	if not is_instance_valid(w) or not w.has_method("is_water"): return 0.0
	var best := 0.0
	for r: Array in [[0.0, 1.0], [10.0, 0.9], [25.0, 0.6], [50.0, 0.3], [85.0, 0.12]]:
		var n := 0
		for i in 8:
			var a := i * TAU / 8.0
			if w.call("is_water", pos.x + cos(a) * r[0], pos.z + sin(a) * r[0]): n += 1
		if n > 0: best = maxf(best, float(r[1]) * minf(1.0, n / 3.0))
	return best * clampf(1.0 - (pos.y - 15.0) / 60.0, 0.2, 1.0)

func _near_fires(s: Node, pos: Vector3) -> void: ## feux, forges et arroseurs les plus proches
	var near := []
	if is_instance_valid(s):
		for id: int in s.near(pos, 26.0):
			var e: Dictionary = s.structures[id]; var d: float = pos.distance_squared_to(e.pos)
			if SOURCES.has(e.b) and d < 676.0 and s.allume(e): near.append([d, e.pos, SOURCES[e.b]])
	near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	near = near.slice(0, _fires.size()); var libres: Array[AudioStreamPlayer3D] = []
	for p in _fires: ## une source deja servie garde son lecteur : rien ne se coupe en marchant
		var i := near.find_custom(func(e: Array) -> bool: return p.playing and p.global_position == e[1] and p.get_meta("son", "") == e[2])
		if i >= 0: near.remove_at(i)
		else: p.stop(); libres.append(p)
	for i in near.size():
		var p := libres[i]; p.stream = _loop(near[i][2])
		if p.stream == null: continue
		p.set_meta("son", near[i][2]); p.global_position = near[i][1]; p.play(randf() * p.stream.get_length())

func _near_crops(s: Node, pos: Vector3) -> void: ## au moins quatre plants autour du joueur : musique de la ferme
	var f: Variant = s.get("ferme") if is_instance_valid(s) else null
	var plots: Variant = f.get("plots") if f is Node else null
	if not plots is Dictionary: return
	var n := 0; var c := Vector2i(floori(pos.x), floori(pos.z))
	for x in range(c.x - 13, c.x + 14): for z in range(c.y - 13, c.y + 14):
		if plots.get(Vector2i(x, z), {}).get("c", "") != "": n += 1
		if n >= 4: _farm = maxf(_farm, 4.0); return

func _hunted() -> void: ## creature en chasse, ou coup recu a l'instant
	var pl := Game.player
	if not is_instance_valid(pl): return
	var hp: Variant = pl.get("hp")
	if hp != null:
		if _hp >= 0.0 and float(hp) < _hp - 2.5 and _chase > 0.0: _chase = maxf(_chase, 14.0)
		_hp = float(hp)
	var c := Game.creatures
	if is_instance_valid(c) and c.has_method("hunting") and bool(c.call("hunting", Net.me())): _chase = maxf(_chase, 7.0)

func _heartbeat() -> void: ## coeur battant quand la vie est basse
	var pl := Game.player; var low := 0.0
	if is_instance_valid(pl) and pl.get("hp") != null and pl.get("max_hp") != null:
		var r := float(pl.get("hp")) / maxf(1.0, float(pl.get("max_hp")))
		if r > 0.0: low = clampf((0.3 - r) / 0.25, 0.0, 1.0)
	if low <= 0.0: _heart.stop(); return
	if not _heart.playing:
		_heart.stream = _pick("coeur"); _heart.volume_db = linear_to_db(0.35 + 0.65 * low); _heart.pitch_scale = 0.9 + 0.25 * low
		if _heart.stream: _heart.play()

# --- musique
func _choose_music(dt: float) -> void:
	var m := "exploration"
	if not Game.running: m = "menu"
	elif _chase > 0.0: m = "combat"
	elif Game.is_night(): m = "nuit"
	elif _farm > 0.0: m = "ferme"
	if m != _want: _want = m; _hold = 0.0
	_hold += dt
	_rest = maxf(0.0, _rest - dt)
	if music != "" and music != "menu" and music != "combat": ## respiration : un morceau, puis un long silence
		_played += dt
		var l: Dictionary = _mus[music]
		if _played > 2.0 and not l.p.playing and has("mus_" + music): _played = 0.0; l.v = 0.0; _rest = randf_range(50.0, 110.0) ## le morceau est fini
		if _played > 235.0: _played = 0.0; _rest = randf_range(45.0, 100.0)
	var quick := m == "combat" or m == "menu"
	if m == music and (quick or _rest <= 0.0): return
	if music == "combat" and m != "menu" and _hold > 1.0: _rest = maxf(_rest, 6.0)
	if not quick and _rest > 0.0: _to_track(""); return
	if quick or _hold > 3.0: _to_track(m)

func _to_track(m: String) -> void:
	if m == music: return
	music = m; _played = 0.0
	for k: String in _mus: _mus[k].to = 1.0 if k == m else 0.0
