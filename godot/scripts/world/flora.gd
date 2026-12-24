class_name Flora extends Node3D
## Arbres, rochers, filons, plantes : ressources deterministes par cellule de 32 m, rendu MultiMesh a 3 niveaux, recolte et repousse.
const S := 32.0 ## cellule
const GN := 4 ## cellules par cote de groupe lointain (128 m)
## nom affiche, pv, besoin, rang, butin {objet:[min,max,chance]}, xp, rayon du tronc, hauteur, poussee mini/maxi, matiere (son, couleur), pose : 0 terre 1 partout 2 sous l'eau 3 rive 4 surface de l'eau
const RES := {
	"chene": ["Chêne", 70, "axe", 0, {"bois": [6, 9], "fibre": [0, 2]}, 12, .55, 8, .8, 1.35, "bois", "6b4e34", 0],
	"bouleau": ["Bouleau", 50, "axe", 0, {"bois": [4, 6]}, 9, .3, 9, .8, 1.25, "bois", "e8e4d8", 0],
	"erable": ["Érable", 65, "axe", 0, {"bois": [5, 8]}, 11, .45, 8, .8, 1.3, "bois", "75645a", 0],
	"cerisier": ["Cerisier", 55, "axe", 0, {"bois": [4, 7], "baies": [0, 3]}, 11, .38, 5, .9, 1.45, "bois", "573a34", 0],
	"pin": ["Pin", 65, "axe", 0, {"bois": [6, 9]}, 11, .36, 11, .8, 1.3, "bois", "94593a", 0],
	"sapin": ["Sapin", 65, "axe", 0, {"bois": [6, 9]}, 11, .34, 11, .7, 1.45, "bois", "5a4231", 0],
	"sapin_neige": ["Sapin enneigé", 65, "axe", 0, {"bois": [6, 9]}, 11, .34, 11, .7, 1.4, "bois", "5b473b", 0],
	"sequoia": ["Séquoia géant", 260, "axe", 2, {"bois": [22, 32]}, 45, 1.05, 22, .9, 1.7, "bois", "8a4a2e", 0],
	"palmier": ["Palmier", 50, "axe", 0, {"bois": [4, 6], "noix_coco": [1, 3], "fibre": [1, 3]}, 10, .28, 7, .85, 1.3, "bois", "8d6f4d", 0],
	"jungle": ["Fromager", 150, "axe", 1, {"bois": [12, 18], "fibre": [2, 5]}, 24, .95, 16, .8, 1.3, "bois", "7c6a50", 0],
	"fougere_arbo": ["Fougère arborescente", 40, "axe", 0, {"bois": [2, 4], "fibre": [3, 6]}, 8, .3, 4, .8, 1.5, "bois", "5a4230", 0],
	"bambou": ["Bambou", 30, "axe", 0, {"bois": [3, 5], "fibre": [1, 3]}, 7, .42, 8, .8, 1.35, "bois", "b8c287", 0],
	"acacia": ["Acacia", 60, "axe", 0, {"bois": [5, 7], "fibre": [0, 2]}, 11, .36, 6, .9, 1.4, "bois", "6e5640", 0],
	"baobab": ["Baobab", 200, "axe", 1, {"bois": [16, 24], "fibre": [3, 6]}, 34, 1.6, 9, .9, 1.35, "bois", "97806f", 0],
	"cactus": ["Cactus", 30, "axe", 0, {"fibre": [3, 6], "baies": [1, 3]}, 8, .36, 3, .7, 1.4, "bois", "8fae6c", 0],
	"saule": ["Saule pleureur", 80, "axe", 0, {"bois": [6, 9], "fibre": [2, 5]}, 13, .5, 7, .85, 1.3, "bois", "6b5c46", 3],
	"mangrove": ["Palétuvier", 70, "axe", 0, {"bois": [5, 8], "fibre": [1, 3]}, 12, .8, 5, .85, 1.35, "bois", "6f5443", 3],
	"mort": ["Arbre mort", 35, "axe", 0, {"bois": [3, 6]}, 7, .32, 6, .7, 1.3, "bois", "9d9184", 0],
	"brule": ["Arbre calciné", 35, "axe", 0, {"bois": [1, 3], "charbon": [1, 3]}, 9, .36, 6, .8, 1.3, "bois", "2a211c", 0],
	"champi_geant": ["Champignon géant", 60, "axe", 0, {"champignon": [3, 7], "fibre": [2, 5]}, 13, .55, 6, .7, 1.7, "bois", "e9dfc8", 0],
	"cristal_geant": ["Cristal géant", 220, "pick", 3, {"cristal": [3, 6], "pierre": [2, 5]}, 45, .8, 5, .6, 1.5, "pierre", "b48cf0", 0],
	"corail": ["Grand corail", 30, "pick", 0, {"pierre": [1, 3], "argile": [1, 3]}, 8, .4, 3, .6, 1.5, "pierre", "f08c7c", 2],
	"herbe": ["Touffe d'herbe", 1, "main", 0, {"fibre": [1, 2], "graine_ble": [1, 1, .12]}, 1, 0, .4, .9, 1.4, "plante", "8fb45c", 0],
	"herbe_haute": ["Hautes herbes", 1, "main", 0, {"fibre": [2, 4], "graine_ble": [1, 2, .22], "graine_carotte": [1, 1, .1], "graine_pomme_terre": [1, 1, .1], "graine_mais": [1, 1, .07]}, 2, 0, .8, .8, 1.4, "plante", "9cb85c", 0],
	"fougere": ["Fougère", 1, "main", 0, {"fibre": [2, 3], "graine_tomate": [1, 1, .07]}, 2, 0, .6, .8, 1.6, "plante", "5c9a48", 0],
	"fleur_rouge": ["Fleur rouge", 1, "main", 0, {"fibre": [1, 1], "graine_tomate": [1, 1, .12], "graine_piment": [1, 1, .07]}, 2, 0, .4, .9, 1.4, "plante", "d8402c", 0],
	"fleur_jaune": ["Fleur jaune", 1, "main", 0, {"fibre": [1, 1], "graine_mais": [1, 1, .12], "graine_citrouille": [1, 1, .06]}, 2, 0, .4, .9, 1.4, "plante", "f0c83c", 0],
	"fleur_bleue": ["Fleur bleue", 1, "main", 0, {"fibre": [1, 1], "graine_pomme_terre": [1, 1, .14]}, 2, 0, .4, .9, 1.4, "plante", "5c7ce0", 0],
	"fleur_blanche": ["Fleur blanche", 1, "main", 0, {"fibre": [1, 1], "graine_carotte": [1, 1, .14], "graine_fraise": [1, 1, .06]}, 2, 0, .4, .9, 1.4, "plante", "f4f4ec", 0],
	"buisson": ["Buisson", 14, "main", 0, {"bois": [1, 2], "fibre": [2, 4]}, 3, 0, 1, .8, 1.5, "plante", "6c9a48", 0],
	"buisson_baies": ["Buisson à baies", 8, "main", 0, {"baies": [3, 6], "graine_fraise": [1, 1, .2], "fibre": [0, 2]}, 4, 0, 1, .8, 1.3, "plante", "c83c58", 0],
	"champignon": ["Champignon", 1, "main", 0, {"champignon": [1, 2]}, 2, 0, .3, .9, 1.7, "plante", "d8a87c", 0],
	"champi_lumineux": ["Champignon lumineux", 1, "main", 0, {"champignon": [1, 3], "cristal": [1, 1, .04]}, 4, 0, .5, .8, 1.7, "plante", "6cf0e0", 1],
	"roseau": ["Roseau", 1, "main", 0, {"fibre": [2, 5], "argile": [0, 1]}, 2, 0, 1.4, .8, 1.4, "plante", "a8a860", 3],
	"nenuphar": ["Nénuphar", 1, "main", 0, {"fibre": [1, 2]}, 1, 0, .1, .8, 1.7, "plante", "6cae54", 4],
	"algue": ["Algue", 1, "main", 0, {"fibre": [1, 3]}, 1, 0, 1.6, .8, 2.2, "plante", "4c8c4c", 2],
	"corail_a": ["Corail branchu", 10, "pick", 0, {"pierre": [1, 2], "argile": [0, 1]}, 3, 0, .7, .8, 2.0, "pierre", "f07c9c", 2],
	"corail_b": ["Corail cerveau", 10, "pick", 0, {"pierre": [1, 2], "argile": [0, 2]}, 3, 0, .7, .8, 2.0, "pierre", "f0a850", 2],
	"coquillage": ["Coquillage", 1, "main", 0, {"argile": [1, 1], "ambre": [1, 1, .02]}, 3, 0, .2, .9, 1.6, "pierre", "f4e0cc", 2],
	"rocher_a": ["Rocher", 60, "pick", 0, {"pierre": [5, 9], "silex": [0, 2]}, 9, .75, 1.2, .6, 1.8, "pierre", "8c8a84", 1],
	"rocher_b": ["Rocher", 60, "pick", 0, {"pierre": [5, 9], "silex": [0, 2]}, 9, .75, 1.2, .6, 1.8, "pierre", "8c8a84", 1],
	"rocher_mousse": ["Rocher moussu", 60, "pick", 0, {"pierre": [5, 9], "silex": [0, 2]}, 9, .75, 1.2, .6, 1.8, "pierre", "7c8a6c", 1],
	"rocher_neige": ["Rocher enneigé", 60, "pick", 0, {"pierre": [5, 9], "silex": [0, 2]}, 9, .75, 1.2, .7, 2.2, "pierre", "c4ccd4", 1],
	"rocher_lave": ["Roche de lave", 80, "pick", 1, {"pierre": [4, 8], "charbon": [1, 3], "silex": [0, 2]}, 13, .75, 1.2, .7, 2.0, "pierre", "4c3834", 1],
	"galet": ["Galets", 1, "main", 0, {"pierre": [1, 2], "silex": [1, 1, .45]}, 1, 0, .2, .9, 1.5, "pierre", "9c9890", 1],
	"branche": ["Branche morte", 1, "main", 0, {"bois": [1, 3]}, 1, 0, .2, .9, 1.4, "bois", "7c5c40", 0],
	"souche": ["Souche", 30, "axe", 0, {"bois": [2, 4], "champignon": [0, 2]}, 5, .4, .6, .9, 1.4, "bois", "6c4c34", 0],
	"filon_charbon": ["Filon de charbon", 80, "pick", 1, {"charbon": [3, 6], "pierre": [2, 4]}, 14, .8, 1.2, .9, 1.4, "pierre", "2c2c2e", 1],
	"filon_cuivre": ["Filon de cuivre", 90, "pick", 1, {"minerai_cuivre": [3, 6], "pierre": [2, 4]}, 18, .8, 1.2, .9, 1.4, "pierre", "d8844c", 1],
	"filon_fer": ["Filon de fer", 130, "pick", 2, {"minerai_fer": [3, 6], "pierre": [2, 4]}, 26, .8, 1.2, .9, 1.4, "pierre", "b87c64", 1],
	"filon_cristal": ["Filon de cristal", 200, "pick", 3, {"cristal": [2, 4], "pierre": [2, 4]}, 40, .8, 1.2, .9, 1.4, "pierre", "a88cf8", 1],
	"filon_ambre": ["Filon d'ambre", 150, "pick", 2, {"ambre": [1, 3], "pierre": [2, 4], "graine_fruit_ambre": [1, 1, .1]}, 36, .8, 1.2, .9, 1.4, "pierre", "f0a030", 1],
	"os_geant": ["Ossement géant", 70, "pick", 0, {"os": [4, 9], "croc": [1, 1, .15]}, 14, .7, 2, .9, 1.9, "pierre", "e4dcc4", 1],
	"crane": ["Crâne de dinosaure", 40, "pick", 0, {"os": [2, 5], "croc": [1, 2, .35]}, 9, .5, .9, .9, 1.7, "pierre", "e4dcc4", 1],
	"nid": ["Nid abandonné", 12, "main", 0, {"fibre": [3, 6], "bois": [1, 3], "oeuf": [1, 2, .6], "oeuf_dino": [1, 1, .1]}, 12, 0, .5, .9, 1.3, "plante", "a88c5c", 0],
	"cocotier_fruit": ["Noix de coco", 1, "main", 0, {"noix_coco": [1, 2], "graine_melon": [1, 1, .12]}, 2, 0, .3, .9, 1.2, "bois", "6b4527", 0],
}
## graines rares trouvees selon la famille de biome, en plus du butin de base
const SEEDS := {"automne": "graine_citrouille", "oasis": "graine_melon", "savane": "graine_melon", "desert": "graine_piment", "badlands": "graine_piment", "volcan": "graine_piment", "jungle": "graine_fruit_ambre", "prairie": "graine_fraise"}
const BIG := ["sequoia", "jungle", "baobab", "cristal_geant", "champi_geant", "saule", "chene"]
const SMALL := ["herbe", "fleur_rouge", "fleur_jaune", "fleur_bleue", "fleur_blanche", "champignon", "galet", "branche", "coquillage", "champi_lumineux", "cocotier_fruit"]
class FCell:
	var k: Vector2i; var ready := false; var busy := false; var dirty := false; var stamp := 0
	var ids := PackedInt64Array(); var names := PackedStringArray(); var pos := PackedVector3Array(); var sc := PackedFloat32Array(); var rot := PackedFloat32Array(); var tint: Array[Color] = []
	var at := {} ## id -> rang
	var slot := {} ## id -> [MultiMesh, rang dans le MultiMesh, noeud]
	var nodes: Array = [] ## [MultiMeshInstance3D, nom, arbre?, ombre, tampon, niveau]
	var lod := -1; var key := -1; var shown := false; var full := false; var lo := 0.0; var hi := 0.0
class Group:
	var k: Vector2i; var ready := false; var busy := false; var dirty := false; var nodes: Array = []; var stamp := 0; var near := false
var world: Node3D; var gen: WorldGen; var jobs: Jobs
var cells := {}; var groups := {}; var gone := {} ## id -> heure totale de repousse
var hp := {} ## id -> pv restants (hote et retours)
var r_far := 480.0; var r_near := 112.0; var r_prop := 90.0; var r_small := 46.0; var lods := [15.0, 38.0, 130.0]; var shadows := true
var _p := Vector3(1e9, 0, 0); var _stamp := 0; var _again := false; var _cols := {}; var _ct := 0.0; var _pool: Array = []
var _wind := ShaderMaterial.new(); var _still := ShaderMaterial.new()
func _init() -> void:
	_wind.shader = load("res://shaders/vegetal.gdshader"); _wind.set_shader_parameter("vent", .012); _still.shader = _wind.shader
static func pack(cx: int, cz: int, s: int) -> int: return ((cx + 524288) << 28) | ((cz + 524288) << 8) | s
static func cell_of(id: int) -> Vector2i: return Vector2i((id >> 28) - 524288, ((id >> 8) & 0xfffff) - 524288)
## Contenu d'une cellule (pur, tout fil). what : 1 arbres, 2 plantes et rochers, 3 tout
func make(k: Vector2i, what: int, skip: Dictionary) -> FCell:
	var c := FCell.new(); c.k = k; c.lo = 1e9; c.hi = -1e9; var g := gen; var s := (gen.seed_ >> 3) & 0xffff; var x0 := k.x * S; var z0 := k.y * S
	for pass_ in 2:
		if not (what & (1 << pass_)): continue
		var n := 8 if pass_ == 0 else 10; var st := S / n; var base := 0 if pass_ == 0 else 64
		for j in n:
			for i in n:
				var gx := k.x * n + i; var gz := k.y * n + j; var a := WorldGen.h01(gx, gz, s + 11 + pass_ * 40)
				if a > .95: continue
				var x := x0 + (i + .1 + .8 * WorldGen.h01(gx, gz, s + 12 + pass_ * 40)) * st; var z := z0 + (j + .1 + .8 * WorldGen.h01(gx, gz, s + 13 + pass_ * 40)) * st
				var b: Biomes.Biome = g.bio.list[g.info(x + (a - .5) * 9.0, z).id]
				var tr := pass_ == 0; var d := b.tree_d if tr else b.prop_d * .62
				if b.trees.is_empty() and tr: continue
				if tr: d *= clampf(1.0 + g._nd.get_noise_2d(x, z) * 2.0, .12, 1.9)
				if a > d: continue
				var id := pack(k.x, k.y, base + j * n + i)
				if skip.has(id): continue
				var w := b.trees_w if tr else b.props_w; var sum := 0.0
				for q in w: sum += q
				var r := WorldGen.h01(gx, gz, s + 14 + pass_ * 40) * sum; var m := 0
				while m < w.size() - 1 and r > w[m]: r -= w[m]; m += 1
				var nm: String = b.trees[m] if tr else b.props[m]; var h := g.natural(x, z) # le relief d'origine decide de ce qui pousse, pas les creusages
				if h < -.9 and b.clim != "mer": # fonds des lacs et rivieres
					if tr or WorldGen.h01(gx, gz, s + 17) > .45: continue
					nm = "algue" if a < d * .55 else "galet"
				if b.clim == "mer" and tr and h > .8 and nm == "corail": nm = "palmier"
				var e: Array = RES[nm]; var y := h
				match e[12]:
					0: if h < .55: continue
					2: if h > -.9: continue
					3: if h < -1.1 or (nm == "roseau" and h > .75): continue
					4:
						if h < -1.9 or h > -.15: continue
						y = .02
				if tr and nm in BIG and (gx + gz) & 1: continue
				var sl := maxf(absf(g.natural(x + .8, z) - h), absf(g.natural(x, z + .8) - h)) / .8
				if sl > (1.0 if tr else 1.4) and nm != "cristal_geant": continue
				if tr and h > b.snow + 26.0: continue
				if tr and sl > .35: y -= .25
				var v := WorldGen.h01(gx, gz, s + 15 + pass_ * 40); var sc: float = lerpf(e[8], e[9], v * v if tr else v)
				if e[7] > 1.0 and e[10] == "pierre": y -= .12 * sc
				if e[12] != 4: y += g.height(x, z, h) - h
				var lf := b.leaf; var vr := WorldGen.h01(gx, gz, s + 16 + pass_ * 40)
				var t := lf if tr else lf.lerp(b.col[int(vr * 2.99)], .45)
				if nm == "cristal_geant" or nm == "filon_cristal": t = b.leaf
				t = Color.from_hsv(fposmod(t.h + (vr - .5) * .035, 1), t.s * lerpf(.9, 1.05, v), clampf(t.v * lerpf(.86, 1.14, vr) * (1.12 if tr else 1.0), 0, 1)).srgb_to_linear(); t.a = 1.0
				c.at[id] = c.ids.size(); c.ids.append(id); c.names.append(nm); c.pos.append(Vector3(x, y, z)); c.sc.append(sc); c.rot.append(WorldGen.h01(gx, gz, s + 18) * TAU); c.tint.append(t)
				c.lo = minf(c.lo, y); c.hi = maxf(c.hi, y + e[7] * sc * 1.25)
	return c
static func _put(o: PackedFloat32Array, p: Vector3, s: float, a: float, t: Color) -> void:
	var c := cos(a) * s; var n := sin(a) * s; o.append_array([c, 0.0, n, p.x, 0.0, s, 0.0, p.y, -n, 0.0, c, p.z, 1.0, 1.0, 1.0, 1.0, t.r, t.g, t.b, 1.0])
func _buffers(cs: Array, ox: Vector3) -> Dictionary: ## espece -> [tampon, ids]
	var r := {}
	for c: FCell in cs:
		for i in c.ids.size():
			var n := c.names[i]
			if not r.has(n): r[n] = [PackedFloat32Array(), PackedInt64Array()]
			_put(r[n][0], c.pos[i] - ox, c.sc[i], c.rot[i], c.tint[i]); r[n][1].append(c.ids[i])
	return r
func _skip(k: Vector2i, n: int) -> Dictionary: ## ressources absentes de la zone
	var r := {}
	for id: int in gone:
		var c := cell_of(id)
		if c.x >= k.x and c.y >= k.y and c.x < k.x + n and c.y < k.y + n: r[id] = true
	return r
func update(p: Vector3, dt: float) -> void:
	_ct -= dt; _reduce()
	if _ct <= 0: _ct = .2; _colliders(p)
	if Vector2(p.x - _p.x, p.z - _p.z).length() < 3.0 and not _again: return
	_p = p; _again = false; _stamp += 1; var gs := S * GN; var r := ceili(r_far / gs); var o := Vector2i(floori(p.x / gs), floori(p.z / gs))
	for j in range(-r, r + 1):
		for i in range(-r, r + 1):
			var k := Vector2i(o.x + i, o.y + j); var d := _box(k, gs)
			if d > r_far: continue
			var g: Group = groups.get(k)
			if g == null: g = Group.new(); g.k = k; groups[k] = g
			g.stamp = _stamp; g.near = d < r_near
			if g.near:
				var all := true
				for v in GN: for u in GN: if not _near(Vector2i(k.x * GN + u, k.y * GN + v)): all = false
				for e in g.nodes: e.visible = not all
				for v in GN: for u in GN: _display(cells.get(Vector2i(k.x * GN + u, k.y * GN + v)), all or g.nodes.is_empty())
				if not all: _again = true
			else:
				if (not g.ready or g.dirty) and not g.busy: _far(g, d)
				for e in g.nodes: e.visible = g.ready
				if g.ready: for v in GN: for u in GN: _display(cells.get(Vector2i(k.x * GN + u, k.y * GN + v)), false)
	for k in groups.keys():
		var g: Group = groups[k]
		if g.stamp != _stamp and not g.busy:
			for e in g.nodes: e.queue_free()
			groups.erase(k)
	_heroes()
	for k in cells.keys():
		var c: FCell = cells[k]
		if not c.busy and _box(k, S) > r_near + S * GN + 10.0: _drop(c); cells.erase(k)
func _box(k: Vector2i, s: float) -> float: return maxf(0.0, maxf(absf(_p.x - (k.x + .5) * s), absf(_p.z - (k.y + .5) * s)) - s * .5)
func _near(k: Vector2i) -> bool:
	var c: FCell = cells.get(k)
	if c == null: c = FCell.new(); c.k = k; cells[k] = c
	if not c.busy and (not c.ready or (not c.full and _box(k, S) < r_prop + 10.0)): _build(c)
	return c.ready
func _build(c: FCell) -> void:
	c.busy = true; c.dirty = false; var k := c.k; var sk := _skip(k, 1); var fl := _box(k, S) < r_prop + 14.0; var o := Vector3(k.x * S, 0, k.y * S)
	jobs.add(func() -> Array: var n := make(k, 3 if fl else 1, sk); n.full = fl; _preload(n); return [n, _buffers([n], o)], _built.bind(c), _box(k, S) + 6.0, func() -> bool: return _box(k, S) > r_near + S * GN + 10.0)
func _built(r: Variant, c: FCell) -> void:
	c.busy = false
	if cells.get(c.k) != c: return
	if r == null: _drop(c); cells.erase(c.k); return # trop loin avant d'etre calculee
	var vu := c.shown; for id in c.ids: _hero.erase(id)
	_drop(c); var n: FCell = r[0]; c.ids = n.ids; c.names = n.names; c.pos = n.pos; c.sc = n.sc; c.rot = n.rot; c.tint = n.tint; c.at = n.at; c.lo = n.lo; c.hi = n.hi; c.lod = -1; c.ready = true; c.full = n.full; c.shown = false
	for nm: String in r[1]:
		var mi := _mm(nm, r[1][nm][0], Vector3(c.k.x * S, 0, c.k.y * S), 2, AABB(Vector3(-6, c.lo - 2, -6), Vector3(S + 12, c.hi - c.lo + 6, S + 12))); c.nodes.append([mi, nm, Models.has("trees/%s_lod0" % nm) or not Models.has("props/" + nm), null, r[1][nm][0], -1]); mi.visible = false
		for i in r[1][nm][1].size(): c.slot[r[1][nm][1][i]] = [mi.multimesh, i, c.nodes[-1]]
	if vu: _display(c, true) # sans cela la cellule disparait le temps d'une image
	if c.dirty: _build(c)
	_again = true
## ecrit une ressource dans les maillages de sa cellule : main = le modele, ombre = le maillage d'ombre et le tampon qui sert a le creer
func _pose(c: FCell, id: int, main: bool, ombre: bool, on := true) -> void:
	if not c.slot.has(id): return
	var e: Array = c.slot[id]; var i: int = e[1]; var q: int = c.at[id]
	var t := Transform3D(Basis(Vector3.UP, c.rot[q]).scaled(Vector3.ONE * c.sc[q]), c.pos[q] - Vector3(c.k.x * S, 0, c.k.y * S)) if on else Transform3D(Basis.from_scale(Vector3.ZERO), Vector3(0, -500, 0))
	if main: e[0].set_instance_transform(i, t)
	if not ombre: return
	var n: Array = e[2]; if n[3]: n[3].multimesh.set_instance_transform(i, t)
	for k in 3: var v := Vector4(t.basis.x[k], t.basis.y[k], t.basis.z[k], t.origin[k]); for m in 4: n[4][i * 20 + k * 4 + m] = v[m]
func _mm(nm: String, buf: PackedFloat32Array, o: Vector3, lod: int, box: AABB) -> MultiMeshInstance3D:
	var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_colors = true; m.use_custom_data = true; m.mesh = _mesh(nm, lod); m.instance_count = buf.size() / 20; m.buffer = buf; m.custom_aabb = box
	var mi := MultiMeshInstance3D.new(); mi.multimesh = m; mi.position = o; mi.material_override = _mat(nm); mi.custom_aabb = box; add_child(mi); return mi
## Reduit un modele voxel : reechantillonne sa surface sur une grille div fois plus grossiere que sa taille.
static func coarse(m: Mesh, div: float) -> ArrayMesh:
	var ar := []; for s in m.get_surface_count(): ar.append(m.surface_get_arrays(s))
	return _to_mesh(coarse_arrays(ar, m.get_aabb(), div))
static func _to_mesh(a: Array) -> ArrayMesh:
	if a.is_empty(): return null
	var r := ArrayMesh.new(); r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return r
static func coarse_arrays(src: Array, bb: AABB, div: float, dense := .4) -> Array: ## pur calcul, tout fil
	var vs := maxf(bb.size.y, maxf(bb.size.x, bb.size.z)) / div; var w := {}; var cr := {}
	for a: Array in src:
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var c: PackedColorArray = a[Mesh.ARRAY_COLOR] if a[Mesh.ARRAY_COLOR] else PackedColorArray(); var u: PackedVector2Array = a[Mesh.ARRAY_TEX_UV] if a[Mesh.ARRAY_TEX_UV] else PackedVector2Array(); var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		if c.is_empty(): return []
		for t in range(0, ix.size(), 3):
			var p := v[ix[t]]; var e := v[ix[t + 1]] - p; var f := v[ix[t + 2]] - p; var nn := f.cross(e); var ar := nn.length() * .5
			if ar < 1e-9: continue
			nn = nn / (ar * 2.0) * vs * .25; var n := clampi(ceili(maxf(e.length(), f.length()) / vs), 1, 24); var q := ar / (n * n); var col := c[ix[t]]; var code := u[ix[t]].y if u else 0.0
			for i in n: for j in n - i:
				for h in 2:
					if h == 1 and j >= n - i - 1: continue
					var o := (.333 if h == 0 else .667); var k := Vector3i(((p + e * ((i + o) / n) + f * ((j + o) / n) - nn) / vs).floor())
					w[k] = w.get(k, 0.0) + q; cr[k] = cr.get(k, Vector4.ZERO) + Vector4(col.r, col.g, col.b, code) * q
	var lim := vs * vs * dense
	for k in w.keys(): if w[k] < lim: w.erase(k)
	var V := PackedVector3Array(); var N := PackedVector3Array(); var C := PackedColorArray(); var U := PackedVector2Array(); var I := PackedInt32Array()
	for k: Vector3i in w:
		var x: Vector4 = cr[k] / w[k]; var cc := Color(x.x, x.y, x.z) * 1.12; var uu := Vector2(vs, 1.0 if x.w > .7 else (.5 if x.w > .22 else 0.0)); var o := Vector3(k) * vs
		for f in 6:
			var ax := f >> 1; var sg := 1 if f & 1 else -1; var d := Vector3i.ZERO; d[ax] = sg
			if w.has(k + d) or (ax == 1 and sg < 0 and k.y <= 0): continue
			var a1 := Vector3.ZERO; a1[(ax + 1) % 3] = vs; var a2 := Vector3.ZERO; a2[(ax + 2) % 3] = vs; var b := o + (Vector3(d) * vs if sg > 0 else Vector3.ZERO); var z := V.size(); var sh := 1.0 if ax == 1 and sg > 0 else (.62 if ax == 1 else .88)
			V.append_array([b, b + a1, b + a1 + a2, b + a2]); for r in 4: N.append(Vector3(d)); C.append(Color(cc.r * sh, cc.g * sh, cc.b * sh)); U.append(uu)
			I.append_array([z, z + 2, z + 1, z, z + 3, z + 2] if sg > 0 else [z, z + 1, z + 2, z, z + 2, z + 3])
	if V.is_empty(): return []
	var A := []; A.resize(Mesh.ARRAY_MAX); A[Mesh.ARRAY_VERTEX] = V; A[Mesh.ARRAY_NORMAL] = N; A[Mesh.ARRAY_COLOR] = C; A[Mesh.ARRAY_TEX_UV] = U; A[Mesh.ARRAY_INDEX] = I
	return A
var _low := {}; var _todo := {}
func _coarse(nm: String, src: Mesh, div: float) -> Mesh:
	if _low.has(nm): return _low[nm]
	_todo[nm] = [src, div]; return src # construit plus tard, un par image
func _reduce() -> void:
	if _todo.is_empty(): return
	var nm: String = _todo.keys()[0]; var e: Array = _todo[nm]; _todo.erase(nm); var src: Mesh = e[0]; var ar := []; _low[nm] = src
	for i in src.get_surface_count(): ar.append(src.surface_get_arrays(i))
	jobs.add(coarse_arrays.bind(ar, src.get_aabb(), e[1]), _reduced.bind(nm), 1.0)
func _reduced(a: Array, nm: String) -> void:
	var m := _to_mesh(a)
	if m == null or m.surface_get_array_index_len(0) > _low[nm].surface_get_array_index_len(0) * .7: return
	_low[nm] = m
	for g: Group in groups.values(): for mi in g.nodes: if mi.get_meta("nm") == nm: mi.multimesh.mesh = _low[nm]
	for c: FCell in cells.values():
		for q in c.nodes: if q[1] == nm: c.lod = -1; c.key = -1; q[5] = -1
	_again = true
## prechauffe les modeles dans le fil de travail pour eviter les a-coups
var _warm := {}; var _wm := Mutex.new()
func _preload(c: FCell) -> void:
	for nm in c.names:
		_wm.lock(); var ok := _warm.has(nm); _warm[nm] = _warm.get(nm, null); _wm.unlock()
		if ok: continue
		var r := []
		for p in ["trees/%s_lod2" % nm, "trees/%s_lod1" % nm, "trees/%s_lod0" % nm, "props/" + nm]:
			var f := "res://models/%s.glb" % p
			if ResourceLoader.exists(f): r.append(ResourceLoader.load(f))
		_wm.lock(); _warm[nm] = r; _wm.unlock()
func _mesh(nm: String, lod: int) -> Mesh:
	if lod == 3: var m := _mesh(nm, 2); var b := m.get_aabb().size; return _coarse(nm, m, clampf(maxf(b.y, maxf(b.x, b.z)), 6.0, 17.0))
	if lod == 1 and Models.has("props/" + nm): return _coarse(nm, Models.mesh("props/" + nm), 10.0) if not nm in SMALL else Models.mesh("props/" + nm)
	for l in range(lod, -1, -1): if Models.has("trees/%s_lod%d" % [nm, l]): return Models.mesh("trees/%s_lod%d" % [nm, l])
	return Models.mesh("props/" + nm)
func _mat(nm: String) -> Material:
	var e: Array = RES[nm]; return _wind if e[10] in ["plante", "bois"] and not nm in ["branche", "souche", "nenuphar", "cactus", "baobab"] else _still
func _drop(c: FCell) -> void:
	for e in c.nodes: e[0].queue_free()
	c.nodes.clear(); c.slot.clear(); c.ready = false
func _display(c: FCell, on: bool) -> void:
	if c == null or not c.ready: return
	var d := _box(c.k, S); var l := 1 if d < lods[1] else (2 if d < lods[2] else 3); var pl := 0 if d < 14.0 else 1
	var key := l | (pl << 2) | (int(on) << 3) | (int(d < r_small) << 4) | (int(d < r_prop) << 5) | (int(d < 20.0) << 6)
	if c.lod == l and c.key == key: return
	c.key = key
	for e in c.nodes:
		var mi: MultiMeshInstance3D = e[0]
		if e[2]:
			mi.visible = on
			if c.lod != l:
				mi.multimesh.mesh = _mesh(e[1], l); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows and l == 2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				if l == 1 and shadows and e[3] == null: # ombre portee par un maillage plus leger
					var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_colors = true; m.use_custom_data = true; m.mesh = _mesh(e[1], 2); m.instance_count = mi.multimesh.instance_count; m.buffer = e[4]; m.custom_aabb = mi.custom_aabb
					var sm := MultiMeshInstance3D.new(); sm.multimesh = m; sm.material_override = mi.material_override; sm.custom_aabb = mi.custom_aabb; sm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY; mi.add_child(sm); e[3] = sm
				if e[3]: e[3].visible = l == 1 and shadows
		else:
			var sm: bool = e[1] in SMALL; mi.visible = on and d < (r_small if sm else r_prop); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows and d < 20.0 and not sm else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if e[5] != pl: e[5] = pl; mi.multimesh.mesh = _mesh(e[1], pl) if pl else Models.mesh("props/" + e[1])
	c.lod = l; c.shown = on
## Arbres a moins de lods[0] metres : modele le plus fin, retires de leur cellule.
var _hero := {}; var _hn := {}
func _heroes() -> void:
	var want := {}; var by := {}
	for j in range(floori((_p.z - lods[0]) / S), floori((_p.z + lods[0]) / S) + 1): for i in range(floori((_p.x - lods[0]) / S), floori((_p.x + lods[0]) / S) + 1):
		var c: FCell = cells.get(Vector2i(i, j))
		if c == null or not c.ready or not c.shown: continue
		for q in c.ids.size():
			var id := c.ids[q]; var p := c.pos[q]
			if (id & 255) > 63 or gone.has(id) or Vector2(p.x - _p.x, p.z - _p.z).length() > lods[0]: continue
			want[id] = c
			if not by.has(c.names[q]): by[c.names[q]] = PackedFloat32Array()
			_put(by[c.names[q]], p, c.sc[q], c.rot[q], c.tint[q])
			if _hero.get(id) != c: _pose(c, id, true, false, false)
	for id: int in _hero:
		if want.has(id) or gone.has(id): continue
		var c: FCell = cells.get(cell_of(id))
		if c and c.ready and c == _hero[id]: _pose(c, id, true, false)
	_hero = want
	for nm in _hn: if not by.has(nm): _hn[nm].visible = false
	for nm: String in by:
		if not _hn.has(nm): var mi := MultiMeshInstance3D.new(); mi.multimesh = MultiMesh.new(); mi.multimesh.transform_format = MultiMesh.TRANSFORM_3D; mi.multimesh.use_colors = true; mi.multimesh.use_custom_data = true; mi.multimesh.mesh = _mesh(nm, 0); mi.material_override = _mat(nm); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi); _hn[nm] = mi
		var h: MultiMeshInstance3D = _hn[nm]; h.multimesh.instance_count = by[nm].size() / 20; h.multimesh.buffer = by[nm]; h.custom_aabb = AABB(_p - Vector3(40, 60, 40), Vector3(80, 140, 80)); h.visible = true
func _far(g: Group, d: float) -> void:
	g.busy = true; g.dirty = false; var k := g.k * GN; var sk := _skip(k, GN); var o := Vector3(k.x * S, 0, k.y * S)
	jobs.add(func() -> Array:
		var cs := []; var lo := 1e9; var hi := -1e9
		for v in GN: for u in GN: var c := make(k + Vector2i(u, v), 1, sk); _preload(c); cs.append(c); lo = minf(lo, c.lo); hi = maxf(hi, c.hi)
		return [_buffers(cs, o), lo, hi], _fared.bind(g), d + 30.0, func() -> bool: return g.stamp < _stamp - 2)
func _fared(r: Variant, g: Group) -> void:
	g.busy = false
	if groups.get(g.k) != g: return
	if r == null: return
	for e in g.nodes: e.queue_free()
	g.nodes.clear(); g.ready = true
	for nm: String in r[0]:
		var mi := _mm(nm, r[0][nm][0], Vector3(g.k.x * S * GN, 0, g.k.y * S * GN), 3, AABB(Vector3(-8, r[1] - 2, -8), Vector3(S * GN + 16, r[2] - r[1] + 8, S * GN + 16))); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.visible = false; mi.set_meta("nm", nm); g.nodes.append(mi)
	_again = true
func configure(q: int, dist: float, sh: bool) -> void:
	r_far = minf([190.0, 290.0, 420.0, 640.0][q] * dist, 900.0); r_prop = [40.0, 56.0, 80.0, 110.0][q]; r_small = [18.0, 26.0, 38.0, 54.0][q]; lods = [[6.0, 14.0, 60.0], [14.0, 26.0, 90.0], [23.0, 42.0, 130.0], [36.0, 70.0, 190.0]][q]; r_near = maxf(r_prop, lods[2]) + 4.0; shadows = sh and q > 0
	for c: FCell in cells.values(): c.lod = -1
	_again = true
# --- acces aux ressources
## cellule logique : celle du rendu, sinon calculee a la volee (hote loin du joueur, tests)
var _tmp := {}
func at(k: Vector2i) -> FCell:
	var c: FCell = cells.get(k)
	if c and c.ready and c.full: return c
	if _tmp.has(k): return _tmp[k]
	if _tmp.size() > 64: _tmp.clear()
	c = make(k, 3, _skip(k, 1)); _tmp[k] = c; return c
func info(id: int) -> Dictionary:
	if gone.has(id): return {}
	var c := at(cell_of(id)); var i: int = c.at.get(id, -1)
	if i < 0: return {}
	var e: Array = RES[c.names[i]]; var m := hp_max(c, i)
	return {"id": id, "res": c.names[i], "n": e[0], "hp": hp.get(id, m), "max": m, "need": e[2], "tier": e[3], "pos": c.pos[i], "scale": c.sc[i], "tint": c.tint[i], "rot": c.rot[i], "h": e[7] * c.sc[i], "r": e[6] * c.sc[i], "color": Color(e[11]), "mat": e[10]}
var _abs := {} ## cellules calculees sans tenir compte de ce qui a ete recolte
func absente(id: int) -> Dictionary: ## ou etait une ressource recoltee : {pos, r}
	var k := cell_of(id)
	if not _abs.has(k): if _abs.size() > 16: _abs.clear()
	if not _abs.has(k): _abs[k] = make(k, 3, {})
	var c: FCell = _abs[k]; var i: int = c.at.get(id, -1)
	return {"pos": c.pos[i], "r": RES[c.names[i]][6] * c.sc[i]} if i >= 0 else {}
func hp_max(c: FCell, i: int) -> float: var e: Array = RES[c.names[i]]; return float(e[1]) if e[1] < 20 else roundf(e[1] * c.sc[i])
func near(x: float, z: float, r: float, solid := false) -> Array: ## [{id,pos,r,res}]
	var out := []
	for j in range(floori((z - r) / S), floori((z + r) / S) + 1):
		for i in range(floori((x - r) / S), floori((x + r) / S) + 1):
			var c := at(Vector2i(i, j))
			for q in c.ids.size():
				var p := c.pos[q]; var dx := p.x - x; var dz := p.z - z
				if dx * dx + dz * dz > r * r or gone.has(c.ids[q]): continue
				var e: Array = RES[c.names[q]]
				if solid and e[6] <= 0: continue
				out.append({"id": c.ids[q], "pos": p, "r": e[6] * c.sc[q], "res": c.names[q], "h": e[7] * c.sc[q]})
	return out
func ray(from: Vector3, dir: Vector3, dist: float) -> Dictionary: ## rayon contre des cylindres verticaux
	var to := from + dir * dist; var best := dist; var hit := {}
	for j in range(floori((minf(from.z, to.z) - 1.5) / S), floori((maxf(from.z, to.z) + 1.5) / S) + 1):
		for i in range(floori((minf(from.x, to.x) - 1.5) / S), floori((maxf(from.x, to.x) + 1.5) / S) + 1):
			var c := at(Vector2i(i, j)); var pp := c.pos
			for q in pp.size():
				var p := pp[q]; var ox := from.x - p.x; var oz := from.z - p.z; var t0 := clampf(-(ox * dir.x + oz * dir.z), 0.0, best); var mx := ox + dir.x * t0; var mz := oz + dir.z * t0
				if mx * mx + mz * mz > 7.0: continue
				var e: Array = RES[c.names[q]]; var s := c.sc[q]; var r := maxf(e[6] * s, .30 if e[7] < .5 else .42); var hh := maxf(e[7] * s, .35)
				if e[10] == "bois" and e[7] > 2.0: hh *= .75
				var a := dir.x * dir.x + dir.z * dir.z; var b := ox * dir.x + oz * dir.z; var cc := ox * ox + oz * oz - r * r; var t := 0.0
				if a < 1e-6:
					if cc > 0: continue
				elif cc > 0:
					var disc := b * b - a * cc
					if disc < 0: continue
					t = (-b - sqrt(disc)) / a
					if t < 0: continue
				var y := from.y + dir.y * t
				if y > p.y + hh: # par le dessus
					if dir.y >= 0: continue
					t = (p.y + hh - from.y) / dir.y; var hx := ox + dir.x * t; var hz := oz + dir.z * t
					if hx * hx + hz * hz > r * r: continue
				elif y < p.y - .2: continue
				if t < best and not gone.has(c.ids[q]):
					best = t; var hp_ := from + dir * t; var nn := Vector3(hp_.x - p.x, 0, hp_.z - p.z); hit = {"pos": hp_, "normal": nn.normalized() if nn.length() > .01 else Vector3.UP, "kind": "ressource", "id": c.ids[q], "res": c.names[q], "dist": t}
	return hit
# --- mutations (appelees par les operations de World)
func take(id: int, due: float) -> void: ## disparait partout
	var c := cell_of(id); gone[id] = due; hp.erase(id); _tmp.erase(c); var f: FCell = cells.get(c)
	if f:
		_pose(f, id, true, true, false)
		if f.busy: f.dirty = true
	_far_dirty(c)
	if _hero.has(id): _again = true
	if _cols.has(id): _pool.append(_cols[id]); _cols[id].position.y = -900; _cols.erase(id)
func regrow(ids: Array) -> void:
	for id: int in ids:
		gone.erase(id); var c := cell_of(id); _tmp.erase(c); var f: FCell = cells.get(c)
		if f and f.busy: f.dirty = true
		elif f and f.ready: _build(f)
		_far_dirty(c)
## Le sol a bouge : ce qui pousse dessus suit. A appeler avant (avec {}) puis apres le creusage, avec ce que le premier appel a rendu.
func suit(x: float, z: float, r: float, av: Dictionary) -> Dictionary:
	var o := {}
	for j in range(floori((z - r) / S), floori((z + r) / S) + 1): for i in range(floori((x - r) / S), floori((x + r) / S) + 1):
		var k := Vector2i(i, j); _tmp.erase(k); var c: FCell = cells.get(k)
		if c == null: continue
		if c.busy: c.dirty = true
		if not c.ready: continue
		for q in c.ids.size():
			var p := c.pos[q]; var id := c.ids[q]
			if absf(p.x - x) > r or absf(p.z - z) > r or RES[c.names[q]][12] == 4: continue
			var h := gen.height(p.x, p.z)
			if not av.has(id): o[id] = h; continue
			if h == av[id]: continue
			p.y += h - av[id]; c.pos[q] = p; c.lo = minf(c.lo, p.y); _pose(c, id, not _hero.has(id), true, not gone.has(id)); _again = true
			if _cols.has(id): _cols[id].position.y += h - av[id]
			c.slot[id][2][0].custom_aabb = AABB(Vector3(-6, c.lo - 2, -6), Vector3(S + 12, c.hi - c.lo + 6, S + 12))
			var g: Group = groups.get(Vector2i(floori(float(i) / GN), floori(float(j) / GN))); if g: g.dirty = true
	return o
func _far_dirty(c: Vector2i) -> void:
	var g: Group = groups.get(Vector2i(floori(float(c.x) / GN), floori(float(c.y) / GN)))
	if g: g.dirty = true; if not g.near: _again = true
func _colliders(p: Vector3) -> void:
	var seen := {}
	for e in near(p.x, p.z, 13.0, true):
		seen[e.id] = true
		if _cols.has(e.id): continue
		var b: StaticBody3D
		if _pool: b = _pool.pop_back()
		else: b = StaticBody3D.new(); b.collision_layer = 4; b.collision_mask = 0; var cs := CollisionShape3D.new(); cs.shape = CylinderShape3D.new(); b.add_child(cs); add_child(b)
		var sh: CylinderShape3D = b.get_child(0).shape; sh.radius = e.r; sh.height = maxf(e.h, .5) + 1.0; b.position = e.pos + Vector3(0, sh.height * .5 - 1.0, 0); b.set_meta("id", e.id); _cols[e.id] = b
	for id in _cols.keys(): if not seen.has(id): _pool.append(_cols[id]); _cols[id].position = Vector3(0, -900, 0); _cols.erase(id)
