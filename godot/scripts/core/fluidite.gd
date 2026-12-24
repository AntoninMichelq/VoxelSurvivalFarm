extends Node
## Qualite automatique : si l'image ralentit durablement, baisse d'un cran (puis la resolution du monde). Ne remonte jamais seule.
const FENETRE := 6.0 ; const SEUIL := 42.0
var _t := 0.0 ; var _n := 0 ; var _attente := 15.0
func _ready() -> void:
	Settings.changed.connect(_appliquer); _appliquer()
	Game.started.connect(func(): _attente = 20.0; _t = 0; _n = 0)
func _appliquer() -> void:
	var vp := get_viewport(); vp.scaling_3d_scale = clampf(float(Settings.v.echelle) * (.8 if int(Settings.v.qualite) == 0 else 1.0), .4, 1.0)
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if vp.scaling_3d_scale < 1.0 and RenderingServer.get_current_rendering_method() == "forward_plus" else Viewport.SCALING_3D_MODE_BILINEAR
func _process(dt: float) -> void:
	if not Settings.v.auto or not Game.running or get_tree().paused or Game.ui_open or not DisplayServer.window_is_focused(): _t = 0; _n = 0; return
	if _attente > 0: _attente -= dt; return
	if dt > 1.0: return # chargement ponctuel, pas un manque de puissance
	_t += dt; _n += 1
	if _t < FENETRE: return
	var ips := _n / _t; _t = 0; _n = 0
	if ips >= SEUIL: return
	_attente = 8.0
	if int(Settings.v.qualite) > 0: Settings.put("qualite", int(Settings.v.qualite) - 1)
	elif Settings.v.echelle > .61: Settings.put("echelle", snappedf(Settings.v.echelle - .2, .05))
	else: return
	Game.toast.emit("Image allégée pour rester fluide (Réglages > Image)", "info")
