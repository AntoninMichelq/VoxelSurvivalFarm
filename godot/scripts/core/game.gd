extends Node
## Etat global de la partie et bus d'evenements.
var VERSION: String = ProjectSettings.get_setting("application/config/version") ## une seule source : project.godot
const DAY_SECONDS := 1200.0 ## duree reelle d'une journee
signal toast(text: String, kind: String) ## kind : info, bien, mal, niveau, biome
signal event(name: String, data: Dictionary) ## evenements de jeu (voir ARCHITECTURE.md)
signal hour_passed(hour: int) ; signal day_passed(day: int)
signal started ; signal stopped
var world: Node3D ; var creatures: Node3D ; var structures: Node3D ; var player: Node3D ; var hud: CanvasLayer ; var players_root: Node3D ; var dressage: Node3D
var seed_ := 0 ; var time := 7.0 ; var day := 1 ; var running := false ; var ui_open := false
var weather := "clair" ## clair, pluie, orage, neige, brume, tempete_sable, cendres (decide par l'hote dans world)
var pending := {} ## instantane a charger (sauvegarde ou rejoint)
var slot := "" ; var _sync := 0.0
func is_night() -> bool: return time < 5.5 or time > 20.5
func total_hours() -> float: return (day - 1) * 24.0 + time
func _process(dt: float) -> void:
	if not running: return
	var h := int(time)
	time += dt * 24.0 / DAY_SECONDS
	if time >= 24.0: time -= 24.0; day += 1; day_passed.emit(day)
	if int(time) != h: hour_passed.emit(int(time))
	if Net.online and Net.is_host():
		_sync -= dt
		if _sync <= 0: _sync = 4.0; _clock.rpc(time, day, weather, int(Settings.v.difficulte))
@rpc("authority", "unreliable_ordered") func _clock(t: float, d: int, w: String, dif: int) -> void: cale(t, d); weather = w; Settings.v.difficulte = clampi(dif, 0, 3)
func cale(t: float, d: int) -> void: ## invite : l'heure de l'hote. Un ecart minime ne compte pas, sinon minuit sonnerait deux fois.
	if absf((d - 1) * 24.0 + t - total_hours()) < .05: return
	var neuf := d > day; time = t; day = d
	if neuf: day_passed.emit(d)
func skip_to(hour: float) -> void: ## dormir (hote)
	if hour <= time: day += 1; day_passed.emit(day)
	time = hour; _sync = 0
	for i in 8: hour_passed.emit(int(time))
