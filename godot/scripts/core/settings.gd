extends Node
## Reglages persistants + actions clavier. Touches PHYSIQUES : ZQSD sur AZERTY = WASD sur QWERTY.
signal changed
const PATH := "user://reglages.cfg"
const SOBRE := 9 ## habillage par defaut (skin.gd)
var v := {"qualite": 2, "distance": 1.0, "ombres": true, "volume": 0.8, "musique": 0.5, "sensibilite": 0.25, "fov": 68, "fov_v": 0, "plein_ecran": false, "inverser_y": false, "nom": "Survivant", "difficulte": 1, "vsync": true, "interface": 1.0,
	"habillage": SOBRE, "habillage_v": 0, "effets": 1.0, "ambiance": 1.0, "viseur": true, "discret": true, "auto": true, "echelle": 1.0, "signet": true, "conseils": true}
## action -> [libelle, touche physique ou -bouton souris]
const KEYS := {
	"avancer": ["Avancer", KEY_W], "reculer": ["Reculer", KEY_S], "gauche": ["Aller à gauche", KEY_A], "droite": ["Aller à droite", KEY_D],
	"sauter": ["Sauter / remonter", KEY_SPACE], "courir": ["Courir", KEY_SHIFT], "accroupir": ["S'accroupir / plonger", KEY_CTRL],
	"attaquer": ["Attaquer / utiliser l'outil", -MOUSE_BUTTON_LEFT], "utiliser": ["Viser / action secondaire", -MOUSE_BUTTON_RIGHT],
	"interagir": ["Interagir", KEY_E], "inventaire": ["Inventaire et fabrication", KEY_TAB], "competences": ["Arbre de compétences", KEY_K],
	"carte": ["Carte et biomes", KEY_M], "construire": ["Construire", KEY_B], "tourner": ["Tourner la construction", KEY_R],
	"journal": ["Objectifs", KEY_J], "carnet": ["Tutoriel", KEY_O], "compagnons": ["Compagnons", KEY_L], "siffler": ["Siffler (maintenir : ordres)", -MOUSE_BUTTON_MIDDLE], "vue": ["Changer de vue", KEY_V], "discuter": ["Discuter", KEY_T], "jeter": ["Jeter", KEY_G], "demolir": ["Démolir", KEY_X],
	"marteau": ["Marteau (réparer, améliorer…)", KEY_H], "ameliorer": ["Marteau : améliorer la pièce", KEY_F], "deplacer": ["Marteau : déplacer la pièce", KEY_Q], "copier": ["Copier la pièce visée", KEY_C],
	"peindre": ["Marteau : peindre", KEY_P], "reparer_tout": ["Marteau : tout réparer autour", KEY_U], "annuler": ["Chantier : annuler la pose", KEY_Z], "aimant": ["Chantier : aimant", KEY_N],
}
func _init() -> void:
	var c := ConfigFile.new()
	if c.load(PATH) == OK:
		for k in v: v[k] = c.get_value("r", k, v[k])
	else: v.qualite = {RenderingDevice.DEVICE_TYPE_DISCRETE_GPU: 2, RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU: 0}.get(RenderingServer.get_video_adapter_type(), 1) # premier lancement
	for a in KEYS: _bind(a, c.get_value("touches", a, origine(a)))
	for a in KEYS: if c.has_section("touches") and not c.has_section_key("touches", a): _loge(a) # action ajoutee depuis
	if int(v.habillage_v) < 2 and code_of("carte") == KEY_M: _bind("carte", origine("carte")) # 0.2 : la carte suit la lettre M
	if int(v.habillage_v) < 3: v.habillage = SOBRE; v.habillage_v = 3 # 0.5 : l'habillage Archipel n'existe plus, chacun retrouve l'interface sobre
	if int(v.fov_v) < 1: # 0.4 : champ resserre ; un choix personnel est garde
		v.fov_v = 1
		if int(v.fov) == 78: v.fov = 68
	for i in 9: _bind("case_%d" % (i + 1), KEY_1 + i)
	_bind("pause", KEY_ESCAPE)
## Position de la touche qui porte cette lettre (en AZERTY, le M n'est pas a sa place du QWERTY).
func _lettre(k: int) -> int:
	if DisplayServer.get_name() == "headless": return k
	for p in [k, KEY_SEMICOLON] + range(KEY_A, KEY_Z + 1): if DisplayServer.keyboard_get_keycode_from_physical(p) == k: return p
	return k
func _bind(a: String, code: int) -> void:
	if InputMap.has_action(a): InputMap.action_erase_events(a)
	else: InputMap.add_action(a)
	var e: InputEvent
	if code < 0:
		e = InputEventMouseButton.new(); e.button_index = -code
	else:
		e = InputEventKey.new(); e.physical_keycode = code
	InputMap.action_add_event(a, e)
## Une nouvelle action ne prend jamais une touche que le joueur a deja choisie pour autre chose.
func _loge(a: String) -> void:
	var pris := KEYS.keys().filter(func(k): return k != a).map(code_of)
	for k in [code_of(a), KEY_I, KEY_Y, KEY_F1, KEY_F2, KEY_F3, KEY_F4]: if not k in pris: _bind(a, k); return
func rebind(a: String, code: int) -> void: _bind(a, code); save(); changed.emit()
func origine(a: String) -> int: return _lettre(KEY_M) if a == "carte" else KEYS[a][1]
func touches_origine() -> void:
	for a in KEYS: _bind(a, origine(a))
	save(); changed.emit()
## Donne une touche a une action, sans jamais la partager : renvoie l'action qui l'avait (elle prend l'ancienne), « ! » si la touche est reservee, sinon rien.
func attribuer(a: String, code: int) -> String:
	if code == KEY_ENTER or code >= KEY_1 and code <= KEY_9: return "!"
	var autre := ""
	for k in KEYS: if k != a and code_of(k) == code: autre = k
	if autre != "": _bind(autre, code_of(a))
	rebind(a, code); return autre
func code_of(a: String) -> int:
	var e: InputEvent = InputMap.action_get_events(a)[0]
	return -e.button_index if e is InputEventMouseButton else e.physical_keycode
## Nom affiche de la touche, selon la disposition reelle du clavier.
const NOMS := {-1: "Clic gauche", -2: "Clic droit", -3: "Clic molette", -8: "Souris 4", -9: "Souris 5", KEY_SPACE: "Espace", KEY_SHIFT: "Maj", KEY_CTRL: "Ctrl", KEY_ALT: "Alt", KEY_TAB: "Tab", KEY_ESCAPE: "Échap", KEY_ENTER: "Entrée",
	KEY_BACKSPACE: "Retour", KEY_DELETE: "Suppr", KEY_INSERT: "Inser", KEY_HOME: "Début", KEY_END: "Fin", KEY_PAGEUP: "Page haut", KEY_PAGEDOWN: "Page bas", KEY_UP: "Haut", KEY_DOWN: "Bas", KEY_LEFT: "Gauche", KEY_RIGHT: "Droite",
	KEY_CAPSLOCK: "Verr. maj", KEY_NUMLOCK: "Verr. num", KEY_SCROLLLOCK: "Arrêt défil", KEY_PRINT: "Impr. écran", KEY_META: "Windows", KEY_KP_ENTER: "Pavé Entrée", KEY_KP_ADD: "Pavé +", KEY_KP_SUBTRACT: "Pavé -", KEY_KP_MULTIPLY: "Pavé *", KEY_KP_DIVIDE: "Pavé /", KEY_KP_PERIOD: "Pavé ,"}
func key_name(a: String) -> String:
	var k := code_of(a)
	if k > 0 and DisplayServer.get_name() != "headless": k = DisplayServer.keyboard_get_keycode_from_physical(k)
	if NOMS.has(k): return NOMS[k]
	if k < 0: return "Souris %d" % -k
	if k >= KEY_KP_0 and k <= KEY_KP_9: return "Pavé %d" % (k - KEY_KP_0)
	return char(k) if k > 32 and k < 256 else OS.get_keycode_string(k)
func put(k: String, val: Variant) -> void: v[k] = val; save(); changed.emit()
func save() -> void:
	var c := ConfigFile.new()
	for k in v: c.set_value("r", k, v[k])
	for a in KEYS: c.set_value("touches", a, code_of(a))
	c.save(PATH)
