extends Node
## Enchaine menu -> partie -> menu.
var menu: Node ; var root: Node ; var _auto := 0.0
func _ready() -> void:
	add_to_group("main"); add_child(preload("res://scripts/core/fluidite.gd").new())
	Net.failed.connect(func(w): stop(false); if menu and menu.has_method("message"): menu.message(w))
	Net.connected.connect(func(): start_loaded(Game.pending, "invite"))
	get_tree().auto_accept_quit = false
	if "--test" in OS.get_cmdline_user_args(): new_game("test", 12345); return
	show_menu()
func show_menu() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if menu == null: menu = load("res://scripts/ui/menu.gd").new(); add_child(menu)
## host=true ouvre la partie aux autres joueurs
func new_game(slot: String, seed_: int, host := false) -> bool:
	return start_loaded({"meta": {"seed": seed_, "time": 7.0, "day": 1, "weather": "clair", "difficulte": Settings.v.difficulte}}, slot, host)
func load_game(slot: String, host := false) -> bool: return start_loaded(Save.read(slot), slot, host)
func start_loaded(d: Dictionary, slot: String, host := false) -> bool:
	if not d.has("meta"): return false
	if slot != "invite":
		if host:
			if not Net.host(): return false
		else: Net.solo()
	else: d.merge(Save.guest(d.meta.seed), true)
	Game.pending = d; Game.slot = slot; Game.seed_ = d.meta.seed; Game.time = d.meta.time; Game.day = d.meta.day; Game.weather = d.meta.weather
	Settings.v.difficulte = clampi(int(d.meta.get("difficulte", Settings.v.difficulte)), 0, 3) # celle de la partie, ou de l'hote
	if menu: menu.queue_free(); menu = null
	Save.clear()
	root = Node.new(); root.name = "Partie"; add_child(root)
	for e in [["world", "World", "world/world.gd"], ["structures", "Structures", "farm/structures.gd"], ["creatures", "Creatures", "creatures/creatures.gd"], ["players_root", "Players", "player/players.gd"], ["hud", "Hud", "ui/hud.gd"]]:
		var n: Node = load("res://scripts/" + e[2]).new(); n.name = e[1]; Game.set(e[0], n); root.add_child(n)
	Game.pending = {}; Game.running = true; Game.ui_open = false; _auto = 120.0
	Game.started.emit()
	return true
func stop(save := true) -> void:
	if root:
		if save: Save.write()
		Game.running = false; Game.stopped.emit()
		root.queue_free(); root = null; Save.clear()
		for k in ["world", "structures", "creatures", "players_root", "player", "hud"]: Game.set(k, null)
	Net.close(); get_tree().paused = false; show_menu()
func _process(dt: float) -> void:
	if Game.running:
		_auto -= dt
		if _auto <= 0: _auto = 120.0; Save.write()
func _notification(w: int) -> void:
	if w == NOTIFICATION_WM_CLOSE_REQUEST:
		if Game.running: Save.write()
		get_tree().quit()
