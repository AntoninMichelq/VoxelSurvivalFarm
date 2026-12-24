extends Node
## Reglages persistants + actions clavier. Touches PHYSIQUES : ZQSD sur AZERTY = WASD sur QWERTY.
signal changed
const PATH := "user://reglages.cfg"
const SOBRE := 10 ## habillage par defaut (skin.gd)
var v := {"qualite": 2, "distance": 1.0, "ombres": true, "volume": 0.8, "musique": 0.5, "sensibilite": 0.25, "fov": 78, "plein_ecran": false, "inverser_y": false, "nom": "Survivant", "difficulte": 1, "vsync": true, "interface": 1.0,
	"habillage": SOBRE, "habillage_v": 0, "effets": 1.0, "ambiance": 1.0, "viseur": true, "discret": true, "auto": true, "echelle": 1.0}
## action -> [libelle, touche physique ou -bouton souris]
const KEYS := {
	"avancer": ["Avancer", KEY_W], "reculer": ["Reculer", KEY_S], "gauche": ["Aller à gauche", KEY_A], "droite": ["Aller à droite", KEY_D],
	"sauter": ["Sauter / remonter", KEY_SPACE], "courir": ["Courir", KEY_SHIFT], "accroupir": ["S'accroupir / plonger", KEY_CTRL],
	"attaquer": ["Attaquer / utiliser l'outil", -MOUSE_BUTTON_LEFT], "utiliser": ["Viser / action secondaire", -MOUSE_BUTTON_RIGHT],
	"interagir": ["Interagir", KEY_E], "inventaire": ["Inventaire et fabrication", KEY_TAB], "competences": ["Arbre de compétences", KEY_K],
	"carte": ["Carte et biomes", KEY_M], "construire": ["Construire", KEY_B], "tourner": ["Tourner la construction", KEY_R],
	"journal": ["Objectifs", KEY_J], "vue": ["Changer de vue", KEY_V], "discuter": ["Discuter", KEY_T], "jeter": ["Jeter", KEY_G], "demolir": ["Démolir", KEY_X],
	"marteau": ["Marteau (réparer, améliorer...)", KEY_H], "ameliorer": ["Marteau : améliorer la pièce", KEY_F], "deplacer": ["Marteau : déplacer la pièce", KEY_Q], "copier": ["Copier la pièce visée", KEY_C],
	"peindre": ["Marteau : peindre", KEY_P], "reparer_tout": ["Marteau : tout réparer autour", KEY_U], "annuler": ["Chantier : annuler la pose", KEY_Z], "aimant": ["Chantier : aimant", KEY_N],
}
func _init() -> void:
	var c := ConfigFile.new()
	if c.load(PATH) == OK:
		for k in v: v[k] = c.get_value("r", k, v[k])
	else: v.qualite = {RenderingDevice.DEVICE_TYPE_DISCRETE_GPU: 2, RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU: 0}.get(RenderingServer.get_video_adapter_type(), 1) # premier lancement
	if int(v.habillage_v) < 2: v.habillage = SOBRE; v.habillage_v = 2 # 0.2 : la nouvelle interface remplace l'ancienne
	for a in KEYS: _bind(a, c.get_value("touches", a, KEYS[a][1]))
	if code_of("carte") == KEY_M: _bind("carte", _lettre(KEY_M))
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
func rebind(a: String, code: int) -> void: _bind(a, code); save(); changed.emit()
func code_of(a: String) -> int:
	var e: InputEvent = InputMap.action_get_events(a)[0]
	return -e.button_index if e is InputEventMouseButton else e.physical_keycode
## Nom affiche de la touche, selon la disposition reelle du clavier.
func key_name(a: String) -> String:
	var c := code_of(a)
	if c == -1: return "Clic gauche"
	if c == -2: return "Clic droit"
	if c < 0: return "Souris %d" % -c
	var k := c
	if DisplayServer.get_name() != "headless": k = DisplayServer.keyboard_get_keycode_from_physical(c)
	return {KEY_SPACE: "Espace", KEY_SHIFT: "Maj", KEY_CTRL: "Ctrl", KEY_TAB: "Tab", KEY_ESCAPE: "Échap"}.get(k, OS.get_keycode_string(k))
func put(k: String, val: Variant) -> void: v[k] = val; save(); changed.emit()
func save() -> void:
	var c := ConfigFile.new()
	for k in v: c.set_value("r", k, v[k])
	for a in KEYS: c.set_value("touches", a, code_of(a))
	c.save(PATH)
