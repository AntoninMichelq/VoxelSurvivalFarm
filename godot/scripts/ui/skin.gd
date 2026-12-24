extends RefCounted
## Habillages de l'interface : couleurs, polices, disposition du HUD et outils de dessin.
## Les dessins propres a chaque habillage (jauges, horloge, arbre...) sont dans peaux.gd, leurs cadres dans ui_assets/peaux (tools/ui/peaux.mjs).
const DIR := "res://ui_assets/"
static var i := -1 ## indice courant
static var s: Dictionary = {}
static var graine := 0 ## varie le tissu des poches
static var _th: Theme
static var _cache := {}

## Disposition : [ancre x, ancre y, marge x, marge y] ; hot[4] = "h", "v" ou "arc" ; bous[4] = "bande" ou "cadran" ; niv [] = au-dessus de la barre rapide.
## clair : chiffres sombres sur les cases ; case : couleur et contour des chiffres ; obj [decalage y, retrait] : pose de l'objet dans sa case ; mg : marges des fenetres.
const PEAUX: Array[Dictionary] = [
	{"id": "archipel", "n": "Archipel voxel", "d": "Planches, herbe et petites îles : des objets voxel sans cadre.", "fs": .96, "ft": 1.14, "tex": "", "onglets": "haut", "clair": false, "case": ["#ffffff", "#35190a"], "obj": [-.17, .15], "mg": [36, 30, 36, 34], "viseur": "point",
	"encre": "#35190a", "doux": "#7a4520", "accent": "#a3301f", "accent2": "#3f7f1b", "sur": "#fff6dd", "bien": "#2f6a17", "mal": "#b02a1c", "voile": "#0f3a52", "hud": "#35190a", "titre": "#35190a", "barre": "#e34a3b",
	"vie": "#e23b30", "faim": "#e5682a", "soif": "#2f9fe0", "endurance": "#ffd63a", "chaleur": "#ff8a2a", "souffle": "#8fd8ff", "br": ["#4f9a24", "#2f8fc0", "#d9a017", "#c93a2b", "#8d63bd"], "btn": ["#ffffff", "#ffffff", "#ffffff", "#e6e0d6"], "ong": ["#fff3d6", "#35190a", "#35190a"],
	"vit": [0, 1, 0, 0], "vits": [310, 180], "hot": [1, 1, -31, -20, "h"], "bous": [.5, 0, 0, 10, "bande"], "heure": [0, 0, 0, 0], "heures": [420, 96], "but": [0, 0, 0, 92], "niv": [], "notif": [1, .5, -26, 40], "disc": [0, 1, 26, -190], "alerte": [.5, 0, 0, 92]},
	{"id": "fossile", "n": "Le Fossile", "d": "Roche en strates, os d'ivoire et gemmes d'ambre.", "fs": 1.10, "ft": .98, "tex": "strates", "onglets": "haut", "clair": false, "case": ["#fff6e2", "#14090c"], "obj": [0, .13], "mg": [44, 32, 44, 42], "viseur": "os",
	"encre": "#efe8d6", "doux": "#c0a8a0", "accent": "#ffc23d", "accent2": "#ff8a5c", "sur": "#24161b", "bien": "#a9d66a", "mal": "#ff8a6c", "voile": "#0d0709", "hud": "#efe8d6", "titre": "#efe8d6", "barre": "#f7a823",
	"vie": "#f7a823", "faim": "#ffb52e", "soif": "#ffc95a", "endurance": "#e2d2a4", "chaleur": "#ff9a3c", "souffle": "#cfe8ee", "br": ["#a9d66a", "#ffc23d", "#e2d2a4", "#ff8a5c", "#c9a7d8"], "btn": ["#24161b", "#24161b", "#fff3cf", "#a58a88"], "ong": ["#efe8d6", "#fff3cf", "#24161b"],
	"vit": [1, 1, -18, -16], "vits": [340, 226], "hot": [.5, 1, 0, -20, "h"], "bous": [.5, 0, 0, 66, "bande"], "heure": [0, 0, 18, 0], "heures": [330, 112], "but": [0, 0, 18, 116], "niv": [.5, 0, 0, 10], "notif": [1, .5, -20, -60], "disc": [0, 1, 22, -26], "alerte": [1, 0, -20, 84]},
	{"id": "cyanotype", "n": "Cyanotype", "d": "Herbier au soleil : bleu de Prusse au pinceau et silhouettes blanches.", "fs": 1.0, "ft": 1.0, "fen": 1.35, "tex": "aquarelle", "onglets": "droite", "clair": false, "case": ["#ffffff", "#0c2f5e"], "obj": [0, .14], "mg": [54, 34, 50, 62], "viseur": "losange", "mono": "bleu",
	"encre": "#0c2f5e", "doux": "#4d77a3", "accent": "#17498a", "accent2": "#ac1f30", "sur": "#f4f9fb", "bien": "#1f6a78", "mal": "#ac1f30", "voile": "#081d3c", "hud": "#f4f9fb", "titre": "#0c2f5e", "barre": "#ac1f30",
	"vie": "#ffffff", "faim": "#ffffff", "soif": "#ffffff", "endurance": "#ffffff", "chaleur": "#ffffff", "souffle": "#cfe4f5", "br": ["#5d8dc0", "#7fa6c9", "#8fbbe4", "#3f78b4", "#a9c9e6"], "btn": ["#f4f9fb", "#ffffff", "#ffffff", "#5d7fa0"], "ong": ["#0c2f5e", "#0c2f5e", "#f4f9fb"],
	"vit": [0, 1, 16, -14], "vits": [452, 176], "hot": [1, 1, -20, -20, "h"], "bous": [.5, 0, 0, 12, "bande"], "heure": [0, 0, 14, 12], "heures": [360, 156], "but": [1, 0, -16, 14], "niv": [-1], "notif": [1, .5, -20, 0], "disc": [0, 1, 22, -200], "alerte": [.5, 0, 0, 92]},
	{"id": "cernes", "n": "Cernes", "d": "Tranches d'arbre moussues ; tes besoins sont les cernes du bois.", "fs": .98, "ft": 1.10, "tex": "rondins", "onglets": "gauche", "clair": false, "case": ["#ffffff", "#180d06"], "obj": [0, .17], "mg": [48, 32, 48, 58], "viseur": "rond",
	"encre_champ": "#fbf8ee", "encre": "#2a170b", "doux": "#7a4a20", "accent": "#a34a06", "accent2": "#4c6220", "sur": "#fbf8ee", "bien": "#45611a", "mal": "#a82612", "voile": "#140a04", "hud": "#2a170b", "titre": "#2a170b", "barre": "#d8321f",
	"vie": "#d8321f", "faim": "#f7941e", "soif": "#2f97cf", "endurance": "#a9c654", "chaleur": "#f2c12e", "souffle": "#bfe8f2", "br": ["#7f9a35", "#2f97cf", "#f7941e", "#d8321f", "#8a5fa0"], "btn": ["#2a170b", "#2a170b", "#fff6dd", "#4a3018"], "ong": ["#fbf8ee", "#ffffff", "#2a170b"],
	"vit": [0, 1, 6, -6], "vits": [356, 356], "hot": [1, 1, -10, -8, "arc"], "bous": [.5, 0, 0, 12, "cadran"], "heure": [0, 0, 12, 10], "heures": [430, 206], "but": [1, 1, -20, -18], "niv": [-1], "notif": [1, .5, -20, -130], "disc": [0, 1, 372, -20], "alerte": [.5, 0, 0, 186]},
	{"id": "balise", "n": "Balise de ranger", "d": "Boîtier de chantier orange, cadrans et écran à cristaux liquides.", "fs": 1.24, "ft": 1.02, "tex": "lcd", "onglets": "haut", "clair": true, "case": ["#1c2a12", "#c3cf7d"], "obj": [0, .15], "mg": [54, 46, 54, 52], "viseur": "croix", "mono": "lcd",
	"encre": "#1c2a12", "doux": "#46542a", "accent": "#1c2a12", "accent2": "#a82208", "sur": "#c3cf7d", "bien": "#1f4a12", "mal": "#a82208", "voile": "#14150f", "hud": "#1c2a12", "titre": "#1c2a12", "barre": "#1c2a12",
	"vie": "#1c2a12", "faim": "#1c2a12", "soif": "#1c2a12", "endurance": "#1c2a12", "chaleur": "#1c2a12", "souffle": "#1c2a12", "br": ["#1d6b34", "#1f56b0", "#33322d", "#b3201a", "#6b2f7d"], "btn": ["#f4f2e8", "#14150f", "#14150f", "#33322d"], "ong": ["#f4f2e8", "#ffffff", "#14150f"],
	"vit": [0, 1, 8, -8], "vits": [440, 214], "hot": [1, 1, -14, -8, "h"], "bous": [1, 0, -10, 10, "cadran"], "heure": [0, 0, 16, 12], "heures": [322, 96], "but": [0, 0, 16, 112], "niv": [], "notif": [1, .5, -20, 70], "disc": [0, 1, 22, -236], "alerte": [1, 0, -14, 206]},
	{"id": "rupestre", "n": "Peinture rupestre", "d": "Craie soufflée, ocre et charbon : ta main sur la paroi.", "fs": 1.04, "ft": 1.06, "tex": "paroi", "onglets": "gauche", "clair": false, "case": ["#fff6e0", "#231a14"], "obj": [0, .2], "mg": [58, 34, 56, 48], "viseur": "point",
	"encre": "#231a14", "doux": "#6b3a1f", "accent": "#8f2f16", "accent2": "#b5641a", "sur": "#fff6e0", "bien": "#4d5d18", "mal": "#a0220c", "voile": "#1b0d04", "hud": "#231a14", "titre": "#7c2611", "barre": "#9a3519",
	"vie": "#9a3519", "faim": "#9a3519", "soif": "#2f5360", "endurance": "#231a14", "chaleur": "#c67a2b", "souffle": "#5b8a99", "br": ["#5d6b1e", "#c67a2b", "#231a14", "#9a3519", "#6f4a63"], "btn": ["#fff6e0", "#fff6e0", "#fff0cf", "#ece2d2"], "ong": ["#f6ecd8", "#fff6e0", "#fff6e0"],
	"vit": [0, 1, 4, 0], "vits": [420, 226], "hot": [1, 1, -20, -18, "h"], "bous": [.5, 0, 0, 12, "bande"], "heure": [0, 0, 14, 10], "heures": [330, 118], "but": [0, 0, 14, 132], "niv": [1, 0, -14, 12], "notif": [1, .5, -20, 0], "disc": [0, 1, 22, -250], "alerte": [.5, 0, 0, 92]},
	{"id": "patchwork", "n": "Patchwork", "d": "Laine, jean et coutures : des poches bien pleines.", "fs": .94, "ft": .84, "tex": "denim", "onglets": "haut", "clair": false, "case": ["#ffffff", "#1b2947"], "obj": [-.16, .13], "mg": [48, 40, 48, 44], "viseur": "croix",
	"encre": "#1b2947", "doux": "#55617d", "accent": "#a9222c", "accent2": "#1d5441", "sur": "#f2eee4", "bien": "#1d6b4c", "mal": "#b01f2a", "voile": "#0a1022", "hud": "#1b2947", "titre": "#1b2947", "barre": "#a9222c",
	"vie": "#c2303a", "faim": "#df7423", "soif": "#4f78b8", "endurance": "#2f7a5d", "chaleur": "#e2a62b", "souffle": "#9fc4e8", "br": ["#2f7a5d", "#c2303a", "#e2a62b", "#4f78b8", "#8a5fa8"], "btn": ["#ffffff", "#ffffff", "#f3cf7f", "#4a5468"], "ong": ["#f2eee4", "#ffffff", "#1b2947"],
	"vit": [0, 0, 14, 0], "vits": [396, 290], "hot": [1, 1, -20, -46, "h"], "bous": [.5, 0, 0, 84, "bande"], "heure": [.5, 0, 0, 8], "heures": [470, 82], "but": [0, 1, 16, -16], "niv": [1, 1, -20, -8], "notif": [1, .5, -20, 0], "disc": [0, 1, 330, -20], "alerte": [1, 0, -20, 14]},
	{"id": "lignes", "n": "Lignes", "d": "Signalétique de métro : la survie est un réseau bien desservi.", "fs": 1.0, "ft": .98, "tex": "", "onglets": "haut", "clair": true, "case": ["#0b0d10", "#ffffff"], "obj": [0, .12], "mg": [32, 16, 32, 28], "viseur": "croix",
	"encre": "#0b0d10", "doux": "#59616a", "accent": "#0a54e8", "accent2": "#e0001f", "sur": "#ffffff", "bien": "#008a42", "mal": "#d3001d", "voile": "#0b0d10", "hud": "#ffffff", "titre": "#ffffff", "barre": "#e0001f",
	"vie": "#1fc46b", "faim": "#ff6fb2", "soif": "#4c9dff", "endurance": "#ffd500", "chaleur": "#ff8a1f", "souffle": "#8fd8ff", "br": ["#008a42", "#ee6c00", "#0a54e8", "#eb4a98", "#7b3ff2"], "btn": ["#ffffff", "#0b0d10", "#0b0d10", "#7d868f"], "ong": ["#0b0d10", "#0b0d10", "#0b0d10"],
	"vit": [0, 1, 0, 0], "vits": [396, 236], "hot": [.5, 1, 0, -14, "h"], "bous": [.5, 0, 0, 92, "bande"], "heure": [.5, 0, 0, 0], "heures": [600, 88], "but": [0, 0, 0, 14], "niv": [1, 0, 0, 14], "notif": [1, .5, -20, 0], "disc": [0, 1, 16, -250], "alerte": [1, 0, 0, 112]},
	{"id": "vitrail", "n": "Vitrail", "d": "Verre soufflé serti de plomb, rosaces et lancettes.", "fs": 1.10, "ft": 1.08, "tex": "pierre", "onglets": "gauche", "clair": false, "case": ["#fff6e2", "#0b0a12"], "obj": [.02, .2], "mg": [48, 38, 48, 46], "viseur": "losange",
	"encre": "#f4ecd6", "doux": "#a9b8c6", "accent": "#f3b83c", "accent2": "#5b95de", "sur": "#16131f", "bien": "#8fd8a8", "mal": "#ff8078", "voile": "#0b0a12", "hud": "#f4ecd6", "titre": "#f7cd68", "barre": "#c4242f",
	"vie": "#d9303a", "faim": "#e2711f", "soif": "#3f86d2", "endurance": "#3aa566", "chaleur": "#f3b83c", "souffle": "#a9d8ea", "br": ["#3aa566", "#3f86d2", "#f3b83c", "#c4242f", "#8a4fc4"], "btn": ["#16131f", "#ffffff", "#ffffff", "#9aa0b2"], "ong": ["#f4ecd6", "#ffffff", "#16131f"],
	"vit": [0, 1, 0, 0], "vits": [474, 190], "hot": [1, 1, -18, -14, "h"], "bous": [.5, 0, 0, 12, "bande"], "heure": [0, 0, 0, 0], "heures": [440, 178], "but": [0, 0, 14, 188], "niv": [1, 0, 0, 0], "notif": [1, .5, -20, 0], "disc": [0, 1, 22, -200], "alerte": [.5, 0, 0, 92]},
	{"id": "sachets", "n": "Sachets de graines", "d": "Graineterie d'antan : sachets, timbres et réclames qui claquent.", "fs": 1.06, "ft": .84, "fen": 1.0, "tex": "", "onglets": "haut", "clair": true, "case": ["#1b2a6b", "#ffffff"], "obj": [.05, .19], "mg": [46, 48, 54, 46], "viseur": "rond",
	"encre": "#1b2a6b", "doux": "#5d6896", "accent": "#c8231b", "accent2": "#2f8f3e", "sur": "#ffffff", "bien": "#1f7a30", "mal": "#d0221a", "voile": "#141f52", "hud": "#1b2a6b", "titre": "#d92b22", "barre": "#d92b22",
	"vie": "#d92b22", "faim": "#ff8a1f", "soif": "#2f7fd6", "endurance": "#5db34a", "chaleur": "#ffb000", "souffle": "#4c9be8", "br": ["#8fd05b", "#f7a3c3", "#ffcb24", "#f2705c", "#b79be8"], "btn": ["#ffffff", "#1b2a6b", "#1b2a6b", "#5d6896"], "ong": ["#1b2a6b", "#1b2a6b", "#1b2a6b"],
	"vit": [0, 1, 18, -16], "vits": [466, 152], "hot": [1, 1, -20, -20, "h"], "bous": [.5, 0, 0, 12, "bande"], "heure": [0, 0, 14, 10], "heures": [410, 128], "but": [0, 0, 18, 142], "niv": [-1], "notif": [1, .5, -20, 0], "disc": [0, 1, 22, -186], "alerte": [1, 0, -18, 16]},
	{"id": "sobre", "n": "Sobre", "d": "Texte clair sur fond sombre, une seule couleur vive.", "fs": 1.06, "ft": 1.0, "tex": "", "onglets": "haut", "clair": false, "case": ["#f2f0ea", "#000000"], "obj": [0, .1], "mg": [24, 24, 24, 24], "viseur": "croix",
	"encre": "#f2f0ea", "doux": "#b4b6ae", "accent": "#f2f0ea", "accent2": "#f2f0ea", "sur": "#17191a", "bien": "#f2f0ea", "mal": "#ff7a66", "voile": "#111312", "hud": "#f2f0ea", "titre": "#f2f0ea", "barre": "#f2f0ea",
	"vie": "#f2f0ea", "faim": "#f2f0ea", "soif": "#f2f0ea", "endurance": "#f2f0ea", "chaleur": "#f2f0ea", "souffle": "#f2f0ea", "br": ["#f2f0ea", "#f2f0ea", "#f2f0ea", "#f2f0ea", "#f2f0ea"], "btn": ["#f2f0ea", "#f2f0ea", "#f2f0ea", "#b4b6ae"], "ong": ["#b4b6ae", "#f2f0ea", "#f2f0ea"],
	"vit": [0, 1, 0, 0], "vits": [482, 60], "hot": [0.5, 1, 0, -20, "h"], "bous": [0.5, 0, 0, 10, "bande"], "heure": [0, 0, 0, 0], "heures": [420, 96], "but": [0, 0, 0, 92], "niv": [], "notif": [1, 0.5, -26, 40], "disc": [0, 1, 26, -190], "alerte": [0.5, 0, 0, 92]},
]

# ------------------------------------------------------------------ choix et ressources
static func charger() -> void:
	if i < 0:
		appliquer(int(Settings.v.habillage))
static func appliquer(k: int) -> void:
	i = clampi(k, 0, PEAUX.size() - 1)
	s = PEAUX[i]
	_th = null
static func choisir(k: int) -> void:
	appliquer(wrapi(k, 0, PEAUX.size()))
	Settings.put("habillage", i)
	(Engine.get_main_loop() as SceneTree).call_group("ui_peau", "repeindre")
static func P() -> GDScript:
	return load("res://scripts/ui/peaux.gd")
static func So() -> GDScript: ## habillage Sobre, celui par defaut
	return load("res://scripts/ui/sobre.gd")
static func A() -> GDScript: ## dessins de l'habillage Archipel
	return load("res://scripts/ui/archipel.gd")
static func col(k: String, a := 1.0) -> Color:
	if k == "encre_champ" and not s.has(k):
		k = "encre"
	var c := Color(s.get(k, "#ff00ff"))
	c.a = a
	return c
static func branche(k: int) -> Color:
	return Color(s.br[clampi(k, 0, 4)])
static func _res(p: String) -> Resource:
	if not _cache.has(p):
		_cache[p] = load(p) if ResourceLoader.exists(p) else null
	return _cache[p]
static func police(titre := false) -> Font:
	if s.id == "sobre":
		return So().police(600 if titre else 500)
	var f: Font = _res("res://fonts/%s_%s.woff2" % [s.id, "titre" if titre else "texte"])
	return f if f else ThemeDB.fallback_font
static func police_fenetre() -> Font:
	return _res("res://fonts/%s_fenetre.woff2" % s.id) if s.has("fen") else police(true)
static func tex(n: String) -> Texture2D:
	return _res(DIR + "tex/%s.png" % n)
static func ico(n: String) -> Texture2D:
	return _res(DIR + "icones/%s.svg" % n)
static func voxel(n: String) -> Texture2D:
	return _res(DIR + "voxel/%s.png" % n)
static func px(n: float, titre := false) -> int: ## jamais sous 17 : on ne lirait plus
	return maxi(17, roundi(n * (s.ft if titre else s.fs)))
## Icone d'objet telle que l'habillage la montre : silhouette au soleil, pixels d'ecran a cristaux, ou couleurs du jeu.
static func objet_tex(id: String) -> Texture2D:
	var t: Texture2D = Data.icon(id)
	var m: String = s.get("mono", "")
	if t == null:
		return null
	if m == "":
		_cache["o" + id] = t # le dessin direct ne retient pas la texture : la garder en vie
		return t
	var k := m + id
	if not _cache.has(k):
		var im := t.get_image()
		if im.is_compressed():
			im.decompress()
		im.convert(Image.FORMAT_RGBA8)
		im.clear_mipmaps()
		if m == "bleu":
			for y in im.get_height():
				for x in im.get_width():
					var c := im.get_pixel(x, y)
					if c.a > 0:
						var l := clampf(.42 + c.get_luminance() * .95, 0, 1)
						im.set_pixel(x, y, Color(l * .93, minf(1, l * .98), 1.0 - (1.0 - l) * .55, c.a))
		else:
			im.resize(24, 24, Image.INTERPOLATE_BILINEAR)
			var o := Image.create(96, 96, false, Image.FORMAT_RGBA8)
			for y in 24:
				for x in 24:
					var c := im.get_pixel(x, y)
					if c.a < .42:
						continue
					var bord := false
					for d in [[1, 0], [-1, 0], [0, 1], [0, -1]]:
						var u: int = x + d[0]
						var v: int = y + d[1]
						bord = bord or u < 0 or v < 0 or u > 23 or v > 23 or im.get_pixel(u, v).a < .42
					var l := c.get_luminance() * 1.25
					if bord or l < [.22, .52, .66, .38][(x % 2) + (y % 2) * 2]:
						o.fill_rect(Rect2i(x * 4, y * 4, 3, 3), Color("#1c2a12"))
			im = o
		_cache[k] = ImageTexture.create_from_image(im)
	return _cache[k]

# ------------------------------------------------------------------ cadres en neuf tranches
const G := {"fenetre": [110, 28], "hud": [46, 12], "carte": [46, 12], "bouton": [30, 6], "onglet": [30, 6], "champ": [22, 6]} ## marge, debord
## Dessine ui_assets/peaux/<habillage>/<nom>.png (image au double) autour de r.
static func neuf(ci: RID, n: String, r: Rect2, m: float, deb: float, c := Color.WHITE) -> void:
	var t: Texture2D = _res(DIR + "peaux/%s/%s.png" % [s.id, n])
	if t == null:
		return
	var z := r.size + Vector2.ONE * deb * 2
	var k := minf(1.0, minf(z.x, z.y) / (m * 2 + 6))
	r = r.grow(deb * k)
	k *= .5
	RenderingServer.canvas_item_add_set_transform(ci, Transform2D(0, Vector2(k, k), 0, r.position))
	RenderingServer.canvas_item_add_nine_patch(ci, Rect2(Vector2.ZERO, r.size / k), Rect2(Vector2.ZERO, t.get_size()), t.get_rid(), Vector2(m, m) * 2, Vector2(m, m) * 2, RenderingServer.NINE_PATCH_STRETCH, RenderingServer.NINE_PATCH_STRETCH, true, c)
	RenderingServer.canvas_item_add_set_transform(ci, Transform2D.IDENTITY)
static func peau(ci: RID, n: String, r: Rect2, deb: float, c := Color.WHITE) -> void: ## image entiere, pour les cases (60 px + debord de 12)
	image(ci, _res(DIR + "peaux/%s/%s.png" % [s.id, n]), r.grow(deb * r.size.x / 60.0), c)

# ------------------------------------------------------------------ theme Godot
class Boite extends StyleBox:
	var genre := "carte"
	var etat := 0
	func _draw(ci: RID, r: Rect2) -> void:
		load("res://scripts/ui/skin.gd").boite(ci, r, genre, etat)
static func style(genre: String, etat := 0, m := Vector4(12, 8, 12, 8)) -> StyleBox:
	var b := Boite.new()
	b.genre = genre
	b.etat = etat
	b.content_margin_left = m.x
	b.content_margin_top = m.y
	b.content_margin_right = m.z
	b.content_margin_bottom = m.w
	return b
static func theme() -> Theme:
	if _th:
		return _th
	if s.id == "sobre":
		_th = So().theme()
		return _th
	var t := Theme.new()
	_th = t
	t.default_font = police()
	t.default_font_size = px(18)
	t.set_color("font_color", "Label", col("encre"))
	var bt := Vector4(18, 8, 18, 8)
	if s.id == "archipel": # le relief prend le haut et la droite du bouton
		bt = Vector4(16, 14, 24, 6)
	for ty in ["Button", "Onglet", "Rouge", "Vert"]:
		if ty != "Button":
			t.set_type_variation(ty, "Button")
		t.set_font("font", ty, police(police_bouton()))
		var g: String = {"Button": "bouton", "Onglet": "onglet", "Rouge": "rouge", "Vert": "vert"}[ty]
		t.set_stylebox("normal", ty, style(g, 0, bt))
		t.set_stylebox("hover", ty, style(g, 1, bt))
		t.set_stylebox("pressed", ty, style(g, 2, bt))
		t.set_stylebox("hover_pressed", ty, style(g, 2, bt))
		t.set_stylebox("disabled", ty, style(g, 3, bt))
		t.set_stylebox("focus", ty, style("focus", 0, bt))
		for e in [["font_color", 0], ["font_focus_color", 0], ["font_hover_color", 1], ["font_pressed_color", 2], ["font_hover_pressed_color", 2], ["font_disabled_color", 3], ["icon_normal_color", 0], ["icon_focus_color", 0], ["icon_hover_color", 1], ["icon_pressed_color", 2], ["icon_hover_pressed_color", 2], ["icon_disabled_color", 3]]:
			t.set_color(e[0], ty, Color(s.btn[e[1]]) if ty != "Onglet" else Color(s.ong[mini(e[1], 2)]))
		t.set_constant("h_separation", ty, 8)
		t.set_constant("icon_max_width", ty, 24)
	t.set_type_variation("Plat", "Button")
	for e in ["normal", "disabled"]:
		t.set_stylebox(e, "Plat", style("vide", 0, Vector4(8, 6, 8, 6)))
	t.set_stylebox("hover", "Plat", style("survol", 1, Vector4(8, 6, 8, 6)))
	t.set_stylebox("pressed", "Plat", style("survol", 2, Vector4(8, 6, 8, 6)))
	t.set_stylebox("hover_pressed", "Plat", style("survol", 2, Vector4(8, 6, 8, 6)))
	for e in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color", "icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color", "icon_hover_pressed_color"]:
		t.set_color(e, "Plat", col("encre"))
	t.set_color("font_disabled_color", "Plat", col("doux"))
	t.set_stylebox("panel", "PanelContainer", style("carte", 0, Vector4(16, 12, 16, 12)))
	t.set_stylebox("panel", "TooltipPanel", style("vide", 0, Vector4.ZERO))
	for e in ["normal", "read_only"]:
		t.set_stylebox(e, "LineEdit", style("champ", 0, Vector4(12, 7, 12, 7)))
	t.set_stylebox("focus", "LineEdit", style("focus", 0, Vector4(12, 7, 12, 7)))
	t.set_color("font_color", "LineEdit", col("encre_champ"))
	t.set_color("font_placeholder_color", "LineEdit", col("encre_champ", .55))
	t.set_color("caret_color", "LineEdit", col("accent"))
	t.set_color("selection_color", "LineEdit", col("accent", .35))
	for o in ["VScrollBar", "HScrollBar"]:
		t.set_stylebox("scroll", o, style("rail", 0, Vector4(5, 5, 5, 5)))
		t.set_stylebox("scroll_focus", o, style("rail", 0, Vector4(5, 5, 5, 5)))
		for e in [["grabber", 0], ["grabber_highlight", 1], ["grabber_pressed", 2]]:
			t.set_stylebox(e[0], o, style("curseur", e[1], Vector4(5, 5, 5, 5)))
	t.set_stylebox("slider", "HSlider", style("rail", 0, Vector4(4, 6, 4, 6)))
	t.set_stylebox("grabber_area", "HSlider", style("plein", 0, Vector4(4, 6, 4, 6)))
	t.set_stylebox("grabber_area_highlight", "HSlider", style("plein", 1, Vector4(4, 6, 4, 6)))
	var g := _poignee()
	for e in ["grabber", "grabber_highlight", "grabber_disabled"]:
		t.set_icon(e, "HSlider", g)
	return t
static func police_bouton() -> bool: ## ces titres sont trop larges pour des boutons
	return not s.id in ["patchwork", "sachets", "cernes"]
static func _poignee() -> Texture2D:
	var im := Image.create(22, 22, false, Image.FORMAT_RGBA8)
	for y in 22:
		for x in 22:
			var d := Vector2(x - 10.5, y - 10.5)
			var q := d.length()
			match s.viseur:
				"croix":
					q = maxf(absf(d.x) * 1.5, absf(d.y))
				"losange":
					q = absf(d.x) + absf(d.y)
			im.set_pixel(x, y, Color(col("accent") if q < 7.5 else col("encre"), clampf(10.5 - q, 0, 1)))
	return ImageTexture.create_from_image(im)

# ------------------------------------------------------------------ outils de dessin
static func rr(r: Rect2, q: float, n := 6) -> PackedVector2Array:
	q = minf(q, minf(r.size.x, r.size.y) * .5)
	var p := PackedVector2Array()
	for k in 4:
		var c := Vector2(r.end.x - q if k in [0, 3] else r.position.x + q, r.end.y - q if k < 2 else r.position.y + q)
		for j in n + 1:
			p.append(c + Vector2.from_angle((k + float(j) / n) * PI / 2) * q)
	return p
static func coupe(r: Rect2, c: float) -> PackedVector2Array:
	var a := r.position
	var b := r.end
	c = minf(c, minf(r.size.x, r.size.y) * .45)
	return PackedVector2Array([Vector2(a.x + c, a.y), Vector2(b.x - c, a.y), Vector2(b.x, a.y + c), Vector2(b.x, b.y - c), Vector2(b.x - c, b.y), Vector2(a.x + c, b.y), Vector2(a.x, b.y - c), Vector2(a.x, a.y + c)])
static func creux(r: Rect2, q: float, n := 6) -> PackedVector2Array: ## coins rentrants, comme un ticket
	q = minf(q, minf(r.size.x, r.size.y) * .4)
	var p := PackedVector2Array()
	var cs := [r.end, Vector2(r.position.x, r.end.y), r.position, Vector2(r.end.x, r.position.y)]
	for k in 4:
		for j in n + 1:
			p.append(cs[k] + Vector2.from_angle((k + 3.0 - float(j) / n) * PI / 2) * q)
	return p
static func biais(r: Rect2, d: float) -> PackedVector2Array:
	return PackedVector2Array([r.position + Vector2(d, 0), Vector2(r.end.x, r.position.y), r.end - Vector2(d, 0), Vector2(r.position.x, r.end.y)])
static func _h(n: int) -> float:
	return fposmod(sin(float(n) * 127.1 + 311.7) * 43758.5453, 1.0)
static func brut(r: Rect2, amp: float, pas: float, g := 1) -> PackedVector2Array: ## contour irregulier
	var p := PackedVector2Array()
	var k := g * 97
	var cs := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	for e in 4:
		var a: Vector2 = cs[e]
		var b: Vector2 = cs[(e + 1) % 4]
		var n := maxi(2, int(a.distance_to(b) / pas))
		var nn := (b - a).normalized().orthogonal()
		for j in n:
			k += 1
			var f := j / float(n)
			var q := a.lerp(b, f) + nn * (_h(k) - .5) * 2.0 * amp
			if j == 0:
				q = a + (r.get_center() - a).normalized() * amp * 1.6
			p.append(q)
	return p
static func osseux(r: Rect2, k: float) -> PackedVector2Array: ## plaque aux coins renfles
	k = minf(k, minf(r.size.x, r.size.y) * .33)
	var p := PackedVector2Array()
	var cs := [r.position + Vector2(k, k), Vector2(r.end.x - k, r.position.y + k), r.end - Vector2(k, k), Vector2(r.position.x + k, r.end.y - k)]
	for e in 4:
		for j in 9:
			p.append(cs[e] + Vector2.from_angle(deg_to_rad(120 + 210 * j / 8.0 + 90 * e)) * k)
	return p
static func ogive(r: Rect2) -> PackedVector2Array:
	var p := PackedVector2Array()
	var h := r.size.x * .42
	var y := r.position.y + h
	for j in 7:
		var f := j / 6.0
		p.append(Vector2(r.position.x + r.size.x * .5 * (1 - cos(f * PI / 2) ), y - h * sin(f * PI / 2)))
	for j in range(1, 7):
		var f := 1 - j / 6.0
		p.append(Vector2(r.end.x - r.size.x * .5 * (1 - cos(f * PI / 2)), y - h * sin(f * PI / 2)))
	p.append(r.end)
	p.append(Vector2(r.position.x, r.end.y))
	return p
static func rond(c: Vector2, q: float, n := 32) -> PackedVector2Array:
	var p := PackedVector2Array()
	for j in n:
		p.append(c + Vector2.from_angle(TAU * j / n) * q)
	return p
static func goutte(c: Vector2, q: float) -> PackedVector2Array:
	var p := PackedVector2Array([c - Vector2(0, q * 1.75)])
	for j in 19:
		p.append(c + Vector2.from_angle(deg_to_rad(-28 + 236 * j / 18.0)) * q)
	return p
static func remplir(ci: RID, p: PackedVector2Array, c: Color, tx := "", c2 := Color(0, 0, 0, 0)) -> void:
	var net := PackedVector2Array() # deux points confondus font echouer la triangulation
	for v in p:
		if net.is_empty() or v.distance_squared_to(net[-1]) > .01:
			net.append(v)
	while net.size() > 3 and net[0].distance_squared_to(net[-1]) <= .01:
		net.remove_at(net.size() - 1)
	p = net
	if p.size() < 3:
		return
	var cs := PackedColorArray([c])
	var uv := PackedVector2Array()
	var t: Texture2D = tex(tx) if tx != "" else null
	if c2.a > 0:
		var a := INF
		var b := -INF
		for v in p:
			a = minf(a, v.y)
			b = maxf(b, v.y)
		cs.clear()
		for v in p:
			cs.append(c.lerp(c2, (v.y - a) / maxf(b - a, 1)))
	if t:
		var z := t.get_size()
		for v in p:
			uv.append(v / z)
	RenderingServer.canvas_item_add_polygon(ci, p, cs, uv, t.get_rid() if t else RID())
static func tracer(ci: RID, p: PackedVector2Array, c: Color, w := 2.0, ferme := true) -> void:
	if p.size() < 2:
		return
	var q := p.duplicate()
	if ferme:
		q.append(p[0])
		q.append(p[1])
	RenderingServer.canvas_item_add_polyline(ci, q, PackedColorArray([c]), w, true)
static func main_levee(ci: RID, p: PackedVector2Array, c: Color, w := 1.6, g := 1, j := 1.3, passes := 2, ferme := true) -> void: ## crayon ou craie
	for z in passes:
		var q := PackedVector2Array()
		var k := g * 61 + z * 17
		var n := p.size() if ferme else p.size() - 1
		for e in n:
			var a := p[e]
			var b := p[(e + 1) % p.size()]
			var m := maxi(1, int(a.distance_to(b) / 26.0))
			for u in m:
				k += 1
				q.append(a.lerp(b, u / float(m)) + Vector2(_h(k) - .5, _h(k + 500) - .5) * 2 * j)
		if ferme:
			q.append(q[0] + Vector2(3, -2) * j)
		else:
			q.append(p[-1])
		RenderingServer.canvas_item_add_polyline(ci, q, PackedColorArray([Color(c, c.a * (1.0 if z == 0 else .55))]), w, true)
static func hachures(ci: RID, r: Rect2, c: Color, pas := 6.0, w := 2.0, g := 1) -> void:
	var x := r.position.x - r.size.y * .5
	var k := g
	while x < r.end.x:
		k += 1
		var a := Vector2(x + r.size.y * .6 + (_h(k) - .5) * 2, r.position.y)
		var b := Vector2(x + (_h(k + 9) - .5) * 2, r.end.y)
		if a.x > r.end.x:
			var f := (a.x - r.end.x) / maxf(a.x - b.x, .1)
			a = a.lerp(b, f)
		if b.x < r.position.x:
			var f := (r.position.x - b.x) / maxf(a.x - b.x, .1)
			b = b.lerp(a, f)
		if a.x > b.x and b.x < r.end.x:
			RenderingServer.canvas_item_add_line(ci, a, b, c, w, true)
		x += pas
static func rect(ci: RID, r: Rect2, c: Color) -> void:
	RenderingServer.canvas_item_add_rect(ci, r, c)
static func ligne(ci: RID, a: Vector2, b: Vector2, c: Color, w := 2.0) -> void:
	RenderingServer.canvas_item_add_line(ci, a, b, c, w, true)
static func disque(ci: RID, p: Vector2, q: float, c: Color) -> void:
	RenderingServer.canvas_item_add_circle(ci, p, q, c, true)
static func image(ci: RID, t: Texture2D, r: Rect2, c := Color.WHITE, tuile := false) -> void:
	if t:
		RenderingServer.canvas_item_add_texture_rect(ci, r, t.get_rid(), tuile, c)
static func icone(ci: RID, n: String, r: Rect2, c: Color, ombre := 0.0) -> void:
	var t := ico(n)
	if ombre > 0:
		image(ci, t, Rect2(r.position + Vector2(1.5, 2), r.size), Color(0, 0, 0, ombre * c.a))
	image(ci, t, r, c)
## al : 0 gauche, 1 centre, 2 droite ; p = ligne de base ; renvoie la largeur
static func texte(ci: RID, p: Vector2, t: String, z: float, c: Color, al := 0, titre := false, contour := 0, cc := Color(0, 0, 0, .75)) -> float:
	var f := police(titre)
	var fz := px(z, titre)
	var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fz).x
	p.x -= w * al * .5
	if contour > 0:
		f.draw_string_outline(ci, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fz, contour, Color(cc, cc.a * c.a))
	f.draw_string(ci, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fz, c)
	return w
static func largeur(t: String, z: float, titre := false) -> float:
	return police(titre).get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px(z, titre)).x
static func ombre(ci: RID, p: PackedVector2Array, d := Vector2(0, 8), a := .4) -> void:
	for k in 3:
		var q := PackedVector2Array()
		var c := Vector2.ZERO
		for v in p:
			c += v
		c /= p.size()
		for v in p:
			q.append(v + d * (.5 + k * .5) + (v - c).normalized() * k * 3)
		remplir(ci, q, Color(0, 0, 0, a / 3.0))
## Pictogramme qui se vide par le haut.
static func remplie(ci: RID, t: Texture2D, r: Rect2, v: float, plein: Color, vide: Color) -> void:
	if t == null:
		return
	var z := t.get_size()
	v = clampf(v, 0, 1)
	RenderingServer.canvas_item_add_texture_rect_region(ci, Rect2(r.position, Vector2(r.size.x, r.size.y * (1 - v))), t.get_rid(), Rect2(0, 0, z.x, z.y * (1 - v)), vide)
	if v > 0:
		RenderingServer.canvas_item_add_texture_rect_region(ci, Rect2(r.position + Vector2(0, r.size.y * (1 - v)), Vector2(r.size.x, r.size.y * v)), t.get_rid(), Rect2(0, z.y * (1 - v), z.x, z.y * v), plein)
static func arc(ci: RID, c: Vector2, q: float, w: float, a: float, b: float, cc: Color) -> void: ## anneau entre deux angles (radians)
	if absf(b - a) < .005:
		return
	var p := PackedVector2Array()
	var n := maxi(2, int(absf(b - a) * 9))
	for j in n + 1:
		p.append(c + Vector2.from_angle(lerpf(a, b, j / float(n))) * q)
	RenderingServer.canvas_item_add_polyline(ci, p, PackedColorArray([cc]), w, true)

static func _petit(r: Rect2) -> PackedVector2Array: ## les formes ouvragees se croisent en dessous de 16 px
	var q := minf(r.size.x, r.size.y)
	return _forme(r, 4) if q >= 16 else rr(r, minf(4, q * .45) if s.id != "lignes" else 0.0)

# ------------------------------------------------------------------ boites
## genres : fenetre, carte, hud, bouton, case, onglet, champ, bulle, focus, survol, rail, plein, curseur, vide. etats : 0 normal, 1 survol, 2 actif, 3 indisponible.
static func boite(ci: RID, r: Rect2, g: String, e := 0) -> void:
	if g == "vide" or r.size.x < 3 or r.size.y < 3:
		return
	if s.id == "sobre":
		So().boite(ci, r, g, e)
		return
	match g:
		"focus":
			tracer(ci, _forme(r.grow(3), 8), col("sur", .8), 5.0)
			tracer(ci, _forme(r.grow(3), 8), col("accent2"), 2.4)
			return
		"survol":
			remplir(ci, _forme(r, 6), col("accent", .16 if e < 2 else .28))
			return
		"rail":
			remplir(ci, _petit(r), col("encre", .16))
			tracer(ci, _petit(r), col("encre", .35), 1.0)
			return
		"plein":
			remplir(ci, _petit(r), col("accent", .85 + e * .15))
			return
		"curseur":
			remplir(ci, _petit(r.grow(-1)), col("accent", [.6, .85, 1.0][mini(e, 2)]))
			return
	if s.id == "lignes":
		P().boite_lignes(ci, r, g, e)
		return
	if s.id == "archipel":
		A().boite_archipel(ci, r, g, e)
		return
	if g in ["rouge", "vert"]:
		g = "bouton"
	if g == "bulle":
		g = "hud"
	if g == "case":
		peau(ci, "case_%d" % e, r, 12)
		return
	var m: Array = G[g]
	neuf(ci, "%s_%d" % [g, e], r, m[0], m[1])
	if g == "fenetre":
		P().fond_fenetre(ci, r)
## Poche dessinee par-dessus l'objet, pour qu'il en depasse.
static func devant(ci: RID, r: Rect2, e: int) -> void:
	if s.id == "patchwork" and e < 3:
		peau(ci, "poche_%d%s" % [mini(e, 2), ["", "b", "c", "d"][absi(graine) % 4]], r, 12)
static func _forme(r: Rect2, q: float) -> PackedVector2Array:
	match s.id:
		"cernes", "patchwork", "rupestre":
			return rr(r, q * 1.6, 5)
		"fossile":
			return brut(r, 1.2, 18)
		"cyanotype":
			return creux(r, q * .6, 3)
		"vitrail":
			return coupe(r, q * .7)
	return PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
static func _dec(p: PackedVector2Array, d: Vector2) -> PackedVector2Array:
	var q := PackedVector2Array()
	for v in p:
		q.append(v + d)
	return q
static func jauge(ci: RID, r: Rect2, v: float, c: Color) -> void:
	if s.id == "sobre":
		So().jauge(ci, r, v, c)
		return
	P().jauge(ci, r, clampf(v, 0, 1), c)
